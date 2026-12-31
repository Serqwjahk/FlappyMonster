-- src/network/secure/X25519.lua
-- X25519 (RFC 7748): de dos claves, una propia secreta y otra ajena pública, el mismo secreto en los dos lados. Lua puro.
--   X.base(secreta32) → pública32        X.dh(secreta32, pública32) → secreto32, o nil si sale todo ceros o la entrada no vale
-- Como TweetNaCl: números de 16 trozos de 16 bits con signo; los productos no llegan a 2^44, exactos en un número de Lua.
-- Hace siempre las mismas operaciones, sin un `if` que dependa de la clave.
local floor, byte, char = math.floor, string.byte, string.char

local X = {}

local function gf(a) local o = {}; for i = 1, 16 do o[i] = a and a[i] or 0 end return o end

local function carry(o)
    local c = 0
    for i = 1, 16 do
        local v = o[i] + c
        c = floor(v / 65536)
        o[i] = v - c * 65536
    end
    o[1] = o[1] + 38 * c
end

-- p y q se cambian si b = 1 (b = 0: se queda igual, con las mismas cuentas)
local function swap(p, q, b)
    for i = 1, 16 do
        local t = b * (p[i] - q[i])
        p[i], q[i] = p[i] - t, q[i] + t
    end
end

local function add(o, a, b) for i = 1, 16 do o[i] = a[i] + b[i] end end
local function sub(o, a, b) for i = 1, 16 do o[i] = a[i] - b[i] end end

local T = {}
local function mul(o, a, b)
    local t = T
    for i = 1, 31 do t[i] = 0 end
    local b1, b2, b3, b4, b5, b6, b7, b8 = b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8]
    local b9, b10, b11, b12, b13, b14, b15, b16 = b[9], b[10], b[11], b[12], b[13], b[14], b[15], b[16]
    for i = 1, 16 do
        local v = a[i]
        t[i], t[i + 1], t[i + 2], t[i + 3] = t[i] + v * b1, t[i + 1] + v * b2, t[i + 2] + v * b3, t[i + 3] + v * b4
        t[i + 4], t[i + 5], t[i + 6], t[i + 7] = t[i + 4] + v * b5, t[i + 5] + v * b6, t[i + 6] + v * b7, t[i + 7] + v * b8
        t[i + 8], t[i + 9], t[i + 10], t[i + 11] = t[i + 8] + v * b9, t[i + 9] + v * b10, t[i + 10] + v * b11, t[i + 11] + v * b12
        t[i + 12], t[i + 13], t[i + 14], t[i + 15] = t[i + 12] + v * b13, t[i + 13] + v * b14, t[i + 14] + v * b15, t[i + 15] + v * b16
    end
    for i = 1, 15 do o[i] = t[i] + 38 * t[i + 16] end
    o[16] = t[16]
    carry(o); carry(o)
end

-- 1 / a (a ^ (2^255 - 21))
local function invert(o, a)
    local c = gf(a)
    for i = 253, 0, -1 do
        mul(c, c, c)
        if i ~= 2 and i ~= 4 then mul(c, c, a) end          -- (el exponente es fijo: no dice nada de la clave)
    end
    for i = 1, 16 do o[i] = c[i] end
end

local function unpackKey(s)
    local o = {}
    for i = 1, 16 do o[i] = byte(s, 2 * i - 1) + byte(s, 2 * i) * 256 end
    o[16] = o[16] % 32768
    return o
end

local function pack(n)
    local m, t = {}, gf(n)
    carry(t); carry(t); carry(t)
    for _ = 1, 2 do
        m[1] = t[1] - 0xffed
        for i = 2, 15 do
            local c = floor(m[i - 1] / 65536) % 2
            m[i] = t[i] - 0xffff - c
            m[i - 1] = m[i - 1] % 65536
        end
        m[16] = t[16] - 0x7fff - floor(m[15] / 65536) % 2
        local b = floor(m[16] / 65536) % 2
        m[15] = m[15] % 65536
        swap(t, m, 1 - b)
    end
    local out = {}
    for i = 1, 16 do local v = t[i] % 65536; out[i] = char(v % 256, floor(v / 256)) end
    return table.concat(out)
end

local A24 = gf(); A24[1], A24[2] = 0xdb41, 1

function X.dh(secret, public)
    if type(secret) ~= 'string' or type(public) ~= 'string' or #secret ~= 32 or #public ~= 32 then return nil end
    local z = { byte(secret, 1, 32) }
    z[1] = z[1] - z[1] % 8
    z[32] = z[32] % 64 + 64
    local x = unpackKey(public)
    local a, b, c, d, e, f = gf(), gf(x), gf(), gf(), gf(), gf()
    a[1], d[1] = 1, 1
    for i = 254, 0, -1 do
        local r = floor(z[floor(i / 8) + 1] / 2 ^ (i % 8)) % 2
        swap(a, b, r); swap(c, d, r)
        add(e, a, c); sub(a, a, c); add(c, b, d); sub(b, b, d)
        mul(d, e, e); mul(f, a, a); mul(a, c, a); mul(c, b, e)
        add(e, a, c); sub(a, a, c); mul(b, a, a); sub(c, d, f)
        mul(a, c, A24); add(a, a, d); mul(c, c, a); mul(a, d, f)
        mul(d, b, x); mul(b, e, e)
        swap(a, b, r); swap(c, d, r)
    end
    invert(c, c); mul(a, a, c)
    local out = pack(a)
    local any = 0
    for i = 1, 32 do any = any + byte(out, i) end
    return any ~= 0 and out or nil
end

local NINE = '\9' .. ('\0'):rep(31)
function X.base(secret) return X.dh(secret, NINE) end

return X
