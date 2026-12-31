-- tools/tests/lib/garbage_profile.lua — BASURA POR FUNCIÓN (docs/testing/performance.md): envuelve las funciones de
-- los módulos de src/ ya cargados y cuenta los KB de Lua que crea cada una SIN contar las que llama. El envoltorio no
-- crea nada (las devoluciones pasan por varargs). Hay que medir con el recolector PARADO (si no, sus pasadas
-- restan). Lo usan el arnés perf (GARB=1) y el servidor (FM_PERF=2).
--   local G = require 'tools/tests/lib/garbage_profile'
--   G.wrap([extra])          envuelve (una vez); extra = { {tabla, 'prefijo.'}, ... } otras tablas de funciones (el
--                            servidor pasa la suya, S: server/srv/*.lua no son módulos de src/)
--   G.meter(f)               antes de wrap: otro contador en vez de los KB (perf INSTR=2: las instrucciones de CPU,
--                            instr_counter.lua); el coste del propio envoltorio se mide y se descuenta
--   G.reset()                pone a cero
--   G.top(n, per)            → { {nombre, KB / per}, ... } las n que más crean
local G = {}
local garb, stack, calls = {}, {}, {}
local wrapped = false
local read = function() return collectgarbage('count') end
local inner, outer = 0, 0              -- (lo que cuesta el envoltorio: a la función envuelta y a quien la llama)
function G.meter(f) read = f end

function G.wrap(extra)
    if wrapped then return end
    wrapped = true
    local seen = {}
    local function wrapTable(t, prefix)
        if seen[t] then return end
        seen[t] = true
        for k, f in pairs(t) do
            if type(f) == 'function' and type(k) == 'string' then
                local key = prefix .. k
                local function finish(c0, ...)
                    local used = read() - c0
                    local child = stack[#stack]
                    stack[#stack] = nil
                    garb[key] = (garb[key] or 0) + used - child - inner
                    calls[key] = (calls[key] or 0) + 1
                    if #stack > 0 then stack[#stack] = stack[#stack] + used + outer end
                    return ...
                end
                t[k] = function(...)
                    stack[#stack + 1] = 0
                    return finish(read(), f(...))
                end
            end
        end
    end
    if read() ~= collectgarbage('count') then      -- (otro contador: cuánto cuesta envolver, con una función vacía)
        local t = { nada = function() end }
        t.muchas = function() for _ = 1, 2000 do t.nada() end end
        wrapTable(t, '')
        t.muchas()
        inner = garb.nada / 2000
        outer = garb.muchas / 2000
        garb, calls = {}, {}
    end
    for name, m in pairs(package.loaded) do
        if type(name) == 'string' and name:match('^src/') and type(m) == 'table' then
            local short = name:match('[^/]+$')
            wrapTable(m, short .. '.')
            local mt = getmetatable(m)
            if mt and type(mt.__index) == 'table' then wrapTable(mt.__index, short .. ':') end
        end
    end
    for _, x in ipairs(extra or {}) do wrapTable(x[1], x[2]) end
    -- Las CLASES de las entidades no son módulos (cada tipo devuelve su definición y la clase va en `def.class`):
    -- sin esto su basura (render, update...) se cargaba a quien las llama (p. ej. AdventureState._renderScene).
    -- Se envuelve la clase de cada tipo y su cadena de padres (Entity, Crawler, Boss...), con el nombre del tipo.
    local ET = package.loaded['src/world/entities/base/EntityTypes']
    if ET and ET.byName then
        for name, def in pairs(ET.byName) do
            local cls = def.class
            while type(cls) == 'table' and not seen[cls] do
                wrapTable(cls, name .. ':')
                local mt = getmetatable(cls)
                cls = mt and (type(mt.__index) == 'table' and mt.__index or mt) or nil
            end
        end
    end
end

function G.reset() garb, calls = {}, {} end

function G.top(n, per)
    local l = {}
    for k, v in pairs(garb) do l[#l + 1] = { k, v / (per or 1), (calls[k] or 0) / (per or 1) } end
    table.sort(l, function(a, b) return a[2] > b[2] end)
    local out = {}
    for i = 1, math.min(n, #l) do out[i] = l[i] end
    return out
end

return G
