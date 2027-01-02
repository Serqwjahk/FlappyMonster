-- src/network/secure/SecureLink.lua
-- UNA CONEXIÓN CIFRADA: se saluda (Noise NK), y luego sella lo que sale y abre lo que llega. No sabe de sockets: la lleva
-- libs/sock.lua (`client.link`), y las partidas y las actualizaciones no cambian ni un mensaje.
--   SecureLink.client(host, claves?)       el juego: empieza ya las cuentas en un hilo; `claves` = ServerKeys.forHost(host)
--   SecureLink.server(claves, backend?)    el servidor: claves = { { secret, public }, … }
--   link.state   'hello' | 'open' | 'failed'      link.err  'server_key' | 'tampered' | 'timeout' | 'thread' | 'no_key' | 'broken'
--   link.ms      lo que tardó el saludo desde que se conectó
--   link:seal(bytes, canal) → paquete       link:unseal(paquete, canal) → bytes | nil
-- SALUDO: mensajes de siempre, por el canal fiable: `sec_hello { v, m, key }` → `sec_ok { m }`, o `sec_no {}` (no tengo esa
-- clave) y el cliente prueba la siguiente. DESPUÉS, todo: 4 bytes con el número de paquete k (el menor primero) + lo sellado;
-- cada canal y sentido lleva su cuenta y se sella con n = 2k + canal (nunca se repite). Son 20 bytes más por paquete.
-- El canal fiable exige k consecutivos (si no, alguien ha tocado algo: se corta); el de estado, solo que crezcan (uno perdido
-- o atrasado es lo normal; uno que no se abre no cuenta y ya está).
local Noise = require 'src/network/secure/Noise'

-- STRICT: solo cifrado. false = versión A (docs/design/online-encryption-plan.md): si el servidor no contesta al saludo, el
-- cliente sigue SIN cifrar, y el servidor atiende a los juegos viejos. Una clave que no es la suya no se acepta nunca.
-- (FM_TEST_STRICT: las pruebas; solo puede volverlo más estricto)
local SecureLink = { VERSION = 1, STRICT = false or os.getenv('FM_TEST_STRICT') ~= nil,
                     HELLO_MAX = 5, HANDSHAKE_MAX = 6,        -- (s para saludarse: si se puede seguir sin cifrar, y con STRICT)
                     TRIES = 4, QUEUE_MAX = 256 }
local Link = { QUEUE_MAX = SecureLink.QUEUE_MAX }; Link.__index = Link

local char, byte, floor = string.char, string.byte, math.floor
local MAX_K = 2 ^ 32 - 1

local function new(B) return setmetatable({ state = 'hello', B = B or Noise.LUA, sk = { [0] = 0, 0 }, rk = { [0] = 0, 0 }, spent = 0 }, Link) end

function Link:fail(err)
    if self.state == 'failed' then return end
    -- (¿otro servidor, un paquete tocado… o este aparato, que hace mal las cuentas? Solo se mira cuando ya ha fallado. Sin esto
    -- un aparato así diría siempre «no es nuestro servidor» y no podría ni bajar su propio arreglo)
    if self.isClient and (err == 'server_key' or err == 'tampered') and not Noise.check(self.B) then err = 'broken' end
    self.state, self.err = 'failed', err
    self.send, self.recv, self.early = nil, nil, nil
    self:close()
end
local function opened(self, send, recv)
    self.send, self.recv = send, recv
    self.state, self.ms = 'open', self.t0 and (love.timer.getTime() - self.t0) * 1000
    self.worker = nil
end

-- ── El cliente ────────────────────────────────────────────────────────────────
-- Las cuentas del saludo: en su hilo, o (sin hilos) en una corrutina, en el sitio
local function threadWorker(keys)
    local ok, thread = pcall(love.thread.newThread, 'src/network/secure/HandshakeThread.lua')
    if not ok or not thread then return nil end
    local fs = love.filesystem
    local version = fs and (fs.read('version.txt') or ''):match('^%s*(.-)%s*$') or ''
    local overlayBase = (UPDATE_MODE == 'overlay' and version ~= '') and ('update/slots/' .. version .. '/') or false
    local inp, out = love.thread.newChannel(), love.thread.newChannel()
    thread:start(inp, out, keys, overlayBase)
    return {
        tell = function(t) inp:push(t) end,
        poll = function()
            local t = out:pop()
            if t == nil and thread:getError() then return { fail = 'thread', why = thread:getError() } end
            return t
        end,
    }
end
local function inlineWorker(keys)
    local list = {}
    local co = coroutine.create(require 'src/network/secure/HandshakeThread')
    local function go(...)
        if coroutine.status(co) == 'dead' then return end
        local ok, err = coroutine.resume(co, ...)
        if not ok then list[#list + 1] = { fail = 'thread', why = err } end
    end
    local started = false
    return {
        tell = function(t) go(t) end,
        poll = function()
            if not started then started = true; go(keys, coroutine.yield, function(t) list[#list + 1] = t end) end
            return table.remove(list, 1)
        end,
    }
end

function SecureLink.client(host, keys, backend)
    local self = new(backend)
    keys = keys or require('src/network/secure/ServerKeys').forHost(host)
    if #keys == 0 then self.state, self.err = 'failed', 'no_key'; return self end
    self.isClient = true
    self.worker = not SecureLink.INLINE and love.thread and threadWorker(keys) or inlineWorker(keys)
    return self
end

-- La conexión de red está hecha: desde aquí se cuenta el saludo
function Link:connected() self.t0 = self.t0 or love.timer.getTime() end

-- Cada fotograma: recoge lo que haya hecho el hilo
function Link:poll()
    if self.state ~= 'hello' or not self.worker then return end
    local t = self.worker.poll()
    if t then
        if t.fail then
            if t.why then print('[cifrado] ' .. tostring(t.why)) end
            return self:fail(t.fail)
        elseif t.send then return opened(self, t.send, t.recv)
        else self.greeting = { v = SecureLink.VERSION, m = t.m, key = t.key } end
    end
    if self.t0 and love.timer.getTime() - self.t0 > (SecureLink.STRICT and SecureLink.HANDSHAKE_MAX or SecureLink.HELLO_MAX) then self:fail('timeout') end
end

-- El mensaje de saludo que toca mandar (nil: ninguno todavía)
function Link:take()
    if self.state ~= 'hello' or not self.t0 or not self.greeting then return nil end
    local g = self.greeting
    self.greeting = nil; self.asked = true
    return 'sec_hello', g
end

-- Un mensaje de saludo que llega. En el servidor devuelve la respuesta: evento, datos
function Link:control(event, d)
    if self.state ~= 'hello' then return nil end
    if self.isClient then
        if not self.asked then return nil end                        -- (contesta sin que se le pregunte: nada)
        if event == 'sec_ok' then
            self.asked, self.early = false, {}                       -- (desde aquí, lo que llegue ya viene cifrado)
            self.worker.tell({ m = type(d) == 'table' and type(d.m) == 'string' and d.m or '' })
        elseif event == 'sec_no' then
            self.asked = false
            self.worker.tell({ no = true })
        end
        return nil
    end
    if event ~= 'sec_hello' then return nil end
    self.tries = (self.tries or 0) + 1
    if self.tries > SecureLink.TRIES then self:fail('server_key'); return nil end
    if type(d) == 'table' and d.v == SecureLink.VERSION and type(d.key) == 'string' and type(d.m) == 'string' then
        for _, k in ipairs(self.keys) do
            if k.public:sub(1, 8) == d.key then
                local hs = Noise.responder(k.secret, k.public, self.B)
                if not hs:read(d.m) then break end
                local m = hs:write('')
                local keys = hs:split()
                opened(self, keys.send, keys.recv)
                return 'sec_ok', { m = m }
            end
        end
    end
    return 'sec_no', {}
end

-- ¿Se puede seguir sin cifrar tras este fallo? (versión A: solo si el servidor no sabe saludar o no hay con qué)
function Link:mayGoOpen()
    return not SecureLink.STRICT and (self.err == 'timeout' or self.err == 'thread' or self.err == 'no_key' or self.err == 'broken')
end

-- Suelta el hilo (al cerrar la conexión)
function Link:close()
    if self.worker then self.worker.tell({ stop = true }); self.worker = nil end
end

-- ── El servidor ───────────────────────────────────────────────────────────────
function SecureLink.server(keys, backend)
    local self = new(backend)
    self.keys = keys
    self:connected()
    return self
end

-- ── Los dos: sellar y abrir ───────────────────────────────────────────────────
function Link:seal(bytes, channel)
    assert(self.state == 'open', 'conexión cifrada sin abrir')
    assert(channel == 0 or channel == 1, 'canal que no se cifra')
    local t = love.timer.getTime()
    local k = self.sk[channel]
    if k >= MAX_K then self:fail('tampered'); error('demasiados paquetes en una conexión') end
    self.sk[channel] = k + 1
    local p = char(k % 256, floor(k / 256) % 256, floor(k / 65536) % 256, floor(k / 16777216)) .. self.B.seal(self.send, 2 * k + channel, '', bytes)
    self.spent = self.spent + love.timer.getTime() - t
    return p
end

function Link:unseal(p, channel)
    if self.state ~= 'open' then return nil end
    local t = love.timer.getTime()
    local bytes
    if type(p) == 'string' and #p >= 20 and (channel == 0 or channel == 1) then
        local a, b, c, d = byte(p, 1, 4)
        local k = a + b * 256 + c * 65536 + d * 16777216
        if channel == 0 and k == self.rk[0] or channel == 1 and k >= self.rk[1] then
            bytes = self.B.open(self.recv, 2 * k + channel, '', p:sub(5))
            if bytes then self.rk[channel] = k + 1 end               -- (la cuenta solo la mueve uno auténtico)
        end
    end
    self.spent = self.spent + love.timer.getTime() - t
    if not bytes and channel ~= 1 then self:fail('tampered') end
    return bytes
end

return SecureLink
