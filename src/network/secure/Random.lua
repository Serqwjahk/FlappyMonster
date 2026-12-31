-- src/network/secure/Random.lua
-- Bytes al azar para las claves de una conexión: los del SISTEMA. Una Switch homebrew puede no darlos a Lua: allí se MEZCLAN
-- varias fuentes (el reloj con sus decimales, lo que tarda un bucle corto, direcciones de memoria y una semilla guardada que
-- cambia cada vez). Con la mezcla sería más fácil adivinar la clave de ESA conexión; comprobar quién es el servidor, no.
--   Random.bytes(n) → bytes, 'system' | 'mixed'          Random.mixed(n): la mezcla, siempre (y las pruebas)
-- Sirve también en un hilo (pide los módulos de LÖVE que usa).
require 'love.data'; require 'love.timer'; require 'love.filesystem'

local Random = { SEED_FILE = 'net_seed.bin' }

local function urandom(n)
    local f = io and io.open and io.open('/dev/urandom', 'rb')
    if not f then return nil end
    local b = f:read(n); f:close()
    return b and #b == n and b or nil
end

local adv                                                       -- (Windows: RtlGenRandom, la de siempre)
local function windows(n)
    local okF, ffi = pcall(require, 'ffi')
    if not okF or ffi.os ~= 'Windows' then return nil end
    if adv == nil then
        pcall(ffi.cdef, 'unsigned char SystemFunction036(void *buf, unsigned long len);')
        local ok, lib = pcall(ffi.load, 'advapi32'); adv = ok and lib or false
    end
    if not adv then return nil end
    local buf = ffi.new('uint8_t[?]', n)
    return adv.SystemFunction036(buf, n) ~= 0 and ffi.string(buf, n) or nil
end

local sha = function(s) return love.data.hash('sha256', s) end
local pool
local function stir()
    local t = { pool or '', love.filesystem.read(Random.SEED_FILE) or '', tostring(os.time()), tostring({}), tostring(function() end), tostring(coroutine.create(function() end)) }
    for i = 1, 64 do
        local t0, k = love.timer.getTime(), 0
        for j = 1, 200 + i do k = (k * 31 + j) % 65521 end
        t[#t + 1] = ('%.17g %.17g %s'):format(t0, love.timer.getTime() - t0, tostring({}))
    end
    pool = sha(table.concat(t, '|'))
    love.filesystem.write(Random.SEED_FILE, sha(pool .. 'semilla'))
end

function Random.mixed(n)
    stir()
    local out = {}
    for i = 1, math.ceil(n / 32) do out[i] = sha(pool .. 'salida' .. i) end
    pool = sha(pool .. 'sigue')                                  -- (lo dado no se puede volver a sacar de lo que queda)
    return table.concat(out):sub(1, n), 'mixed'
end

function Random.bytes(n)
    local b = urandom(n) or windows(n)
    if b then return b, 'system' end
    return Random.mixed(n)
end

return Random
