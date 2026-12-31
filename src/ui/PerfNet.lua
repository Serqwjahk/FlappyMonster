-- src/ui/PerfNet.lua
-- EL MONITOR EN RED (menú de depuración → MONITOR; `perfMonitor` en options.cfg): ver en un PC, en la misma red, lo que mide el
-- medidor (src/ui/PerfOverlay.lua) mientras se juega en la consola. El PC (tools/perf_monitor.py) manda «hola» por UDP al
-- puerto PORT cada 2 s; mientras lo haga, se le contesta un JSON cada medio segundo. Solo salen medidas: no acepta órdenes, no
-- hace caso a nada que no sea «hola», y apagado (lo normal) no abre ningún puerto. No usa el servidor del juego.
local json = require 'libs/json'
local PerfNet = { PORT = 7991 }

local FORGET, MAX_PEERS = 5, 4        -- s sin «hola» para dejar de mandarle; cuántos PC a la vez
local udp, failed
local peers = {}                      -- { ip, port, seen }

local function open()
    if udp or failed then return udp end
    local ok, socket = pcall(require, 'socket')
    local s = ok and socket.udp()
    if not s or not s:setsockname('*', PerfNet.PORT) then
        if s then s:close() end
        failed = true                 -- (sin red o puerto ocupado: no se reintenta hasta apagarlo y encenderlo)
        return nil
    end
    s:settimeout(0)
    udp = s
    return s
end

function PerfNet.stop()
    if udp then udp:close() end
    udp, failed = nil, nil
    for i = #peers, 1, -1 do peers[i] = nil end
end

local function hello(ip, port, now)
    for _, p in ipairs(peers) do if p.ip == ip and p.port == port then p.seen = now; return end end
    if #peers < MAX_PEERS then peers[#peers + 1] = { ip = ip, port = port, seen = now } end
end

-- Cada medio segundo del medidor: atiende los «hola» y manda `data()` (solo se prepara si alguien mira)
function PerfNet.step(data)
    local s = open()
    if not s then return end
    local now = love.timer.getTime()
    for _ = 1, 16 do
        local msg, ip, port = s:receivefrom()
        if not msg then break end
        if msg == 'hola' then hello(ip, port, now) end
    end
    for i = #peers, 1, -1 do if now - peers[i].seen > FORGET then table.remove(peers, i) end end
    if not peers[1] then return end
    local ok, txt = pcall(json.encode, data())
    if not ok then return end
    for _, p in ipairs(peers) do s:sendto(txt, p.ip, p.port) end
end

return PerfNet
