-- src/network/secure/ChaChaPoly.lua
-- ChaCha20-Poly1305 (RFC 8439): cifra y sella un trozo de bytes. Lua puro: sirve igual sin compilador (Switch) y sin FFI.
--   CP.seal(clave32, n, contexto, texto) → texto cifrado .. sello de 16 bytes
--   CP.open(clave32, n, contexto, sellado) → el texto, o nil si algo no cuadra (nunca un error: llega de la red)
-- `n` = un número entero < 2^53 que NUNCA se repite con la misma clave; va como en Noise: 4 bytes a cero y 8 con el número.
-- El contexto se comprueba pero no viaja. sealNonce / openNonce: lo mismo con los 12 bytes a mano (los vectores del RFC).
local bit = require 'bit'
local band, bor, bxor, rol, lsh, rsh = bit.band, bit.bor, bit.bxor, bit.rol, bit.lshift, bit.rshift
local byte, char, sub, rep, floor, concat = string.byte, string.char, string.sub, string.rep, math.floor, table.concat

local CP = {}

local function word(s, i)
    local a, b, c, d = byte(s, i, i + 3)
    return bor(a, lsh(b, 8), lsh(c, 16), lsh(d, 24))
end
local function chars(w) return band(w, 255), band(rsh(w, 8), 255), band(rsh(w, 16), 255), rsh(w, 24) end
local function str4(a, b, c, d)
    local a1, a2, a3, a4 = chars(a)
    local b1, b2, b3, b4 = chars(b)
    local c1, c2, c3, c4 = chars(c)
    return char(a1, a2, a3, a4, b1, b2, b3, b4, c1, c2, c3, c4, chars(d))
end

-- ── ChaCha20 ──────────────────────────────────────────────────────────────────
-- El bloque `ctr`: 16 palabras. Las sumas crecen sin recortar (nunca pasan de 2^38): bxor las devuelve a 32 bits
local function block(k0, k1, k2, k3, k4, k5, k6, k7, ctr, n0, n1, n2)
    local x0, x1, x2, x3 = 0x61707865, 0x3320646e, 0x79622d32, 0x6b206574
    local x4, x5, x6, x7, x8, x9, x10, x11 = k0, k1, k2, k3, k4, k5, k6, k7
    local x12, x13, x14, x15 = ctr, n0, n1, n2
    for _ = 1, 10 do
        x0 = x0 + x4; x12 = rol(bxor(x12, x0), 16); x8 = x8 + x12; x4 = rol(bxor(x4, x8), 12)
        x0 = x0 + x4; x12 = rol(bxor(x12, x0), 8);  x8 = x8 + x12; x4 = rol(bxor(x4, x8), 7)
        x1 = x1 + x5; x13 = rol(bxor(x13, x1), 16); x9 = x9 + x13; x5 = rol(bxor(x5, x9), 12)
        x1 = x1 + x5; x13 = rol(bxor(x13, x1), 8);  x9 = x9 + x13; x5 = rol(bxor(x5, x9), 7)
        x2 = x2 + x6; x14 = rol(bxor(x14, x2), 16); x10 = x10 + x14; x6 = rol(bxor(x6, x10), 12)
        x2 = x2 + x6; x14 = rol(bxor(x14, x2), 8);  x10 = x10 + x14; x6 = rol(bxor(x6, x10), 7)
        x3 = x3 + x7; x15 = rol(bxor(x15, x3), 16); x11 = x11 + x15; x7 = rol(bxor(x7, x11), 12)
        x3 = x3 + x7; x15 = rol(bxor(x15, x3), 8);  x11 = x11 + x15; x7 = rol(bxor(x7, x11), 7)
        x0 = x0 + x5; x15 = rol(bxor(x15, x0), 16); x10 = x10 + x15; x5 = rol(bxor(x5, x10), 12)
        x0 = x0 + x5; x15 = rol(bxor(x15, x0), 8);  x10 = x10 + x15; x5 = rol(bxor(x5, x10), 7)
        x1 = x1 + x6; x12 = rol(bxor(x12, x1), 16); x11 = x11 + x12; x6 = rol(bxor(x6, x11), 12)
        x1 = x1 + x6; x12 = rol(bxor(x12, x1), 8);  x11 = x11 + x12; x6 = rol(bxor(x6, x11), 7)
        x2 = x2 + x7; x13 = rol(bxor(x13, x2), 16); x8 = x8 + x13; x7 = rol(bxor(x7, x8), 12)
        x2 = x2 + x7; x13 = rol(bxor(x13, x2), 8);  x8 = x8 + x13; x7 = rol(bxor(x7, x8), 7)
        x3 = x3 + x4; x14 = rol(bxor(x14, x3), 16); x9 = x9 + x14; x4 = rol(bxor(x4, x9), 12)
        x3 = x3 + x4; x14 = rol(bxor(x14, x3), 8);  x9 = x9 + x14; x4 = rol(bxor(x4, x9), 7)
    end
    return x0 + 0x61707865, x1 + 0x3320646e, x2 + 0x79622d32, x3 + 0x6b206574, x4 + k0, x5 + k1, x6 + k2, x7 + k3,
           x8 + k4, x9 + k5, x10 + k6, x11 + k7, x12 + ctr, x13 + n0, x14 + n1, x15 + n2
end

local function keyWords(key) return word(key, 1), word(key, 5), word(key, 9), word(key, 13), word(key, 17), word(key, 21), word(key, 25), word(key, 29) end

-- `s` con el chorro de la clave encima, desde el bloque 1 (el 0 es la clave del sello)
local function crypt(key, n0, n1, n2, s)
    local len = #s
    if len == 0 then return '' end
    local k0, k1, k2, k3, k4, k5, k6, k7 = keyWords(key)
    local pad = (64 - len % 64) % 64
    if pad > 0 then s = s .. rep('\0', pad) end
    local out, n, ctr = {}, 0, 0
    for i = 1, len, 64 do
        ctr = ctr + 1
        local x0, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, x11, x12, x13, x14, x15 = block(k0, k1, k2, k3, k4, k5, k6, k7, ctr, n0, n1, n2)
        out[n + 1] = str4(bxor(x0, word(s, i)), bxor(x1, word(s, i + 4)), bxor(x2, word(s, i + 8)), bxor(x3, word(s, i + 12)))
        out[n + 2] = str4(bxor(x4, word(s, i + 16)), bxor(x5, word(s, i + 20)), bxor(x6, word(s, i + 24)), bxor(x7, word(s, i + 28)))
        out[n + 3] = str4(bxor(x8, word(s, i + 32)), bxor(x9, word(s, i + 36)), bxor(x10, word(s, i + 40)), bxor(x11, word(s, i + 44)))
        out[n + 4] = str4(bxor(x12, word(s, i + 48)), bxor(x13, word(s, i + 52)), bxor(x14, word(s, i + 56)), bxor(x15, word(s, i + 60)))
        n = n + 4
    end
    local res = concat(out)
    return pad > 0 and sub(res, 1, len) or res
end

-- ── Poly1305 ──────────────────────────────────────────────────────────────────
-- 16 bytes (4 palabras) en 6 trozos de 22 bits: los productos suman menos de 2^51, enteros exactos en un número de Lua
local L22 = 0x3fffff
local C22 = 1 / 4194304
local function limbs(w0, w1, w2, w3)
    return band(w0, L22), bor(rsh(w0, 22), lsh(band(w1, 0xfff), 10)), bor(rsh(w1, 12), lsh(band(w2, 3), 20)),
           band(rsh(w2, 2), L22), bor(rsh(w2, 24), lsh(band(w3, 0x3fff), 8)), rsh(w3, 14)
end

-- El sello de `msg` (largo múltiplo de 16: seal lo rellena) con la clave r, s
local function poly(r0w, r1w, r2w, r3w, s0, s1, s2, s3, msg)
    local r0, r1, r2, r3, r4, r5 = limbs(band(r0w, 0x0fffffff), band(r1w, 0x0ffffffc), band(r2w, 0x0ffffffc), band(r3w, 0x0ffffffc))
    -- (lo que pasa de 2^132 vuelve × 20: 2^132 = 4 · 2^130 y 2^130 = 5)
    local t1, t2, t3, t4, t5 = r1 * 20, r2 * 20, r3 * 20, r4 * 20, r5 * 20
    local h0, h1, h2, h3, h4, h5 = 0, 0, 0, 0, 0, 0
    for i = 1, #msg, 16 do
        local m0, m1, m2, m3, m4, m5 = limbs(word(msg, i), word(msg, i + 4), word(msg, i + 8), word(msg, i + 12))
        h0, h1, h2, h3, h4, h5 = h0 + m0, h1 + m1, h2 + m2, h3 + m3, h4 + m4, h5 + m5 + 262144        -- (+ 2^128)
        local d0 = h0 * r0 + h1 * t5 + h2 * t4 + h3 * t3 + h4 * t2 + h5 * t1
        local d1 = h0 * r1 + h1 * r0 + h2 * t5 + h3 * t4 + h4 * t3 + h5 * t2
        local d2 = h0 * r2 + h1 * r1 + h2 * r0 + h3 * t5 + h4 * t4 + h5 * t3
        local d3 = h0 * r3 + h1 * r2 + h2 * r1 + h3 * r0 + h4 * t5 + h5 * t4
        local d4 = h0 * r4 + h1 * r3 + h2 * r2 + h3 * r1 + h4 * r0 + h5 * t5
        local d5 = h0 * r5 + h1 * r4 + h2 * r3 + h3 * r2 + h4 * r1 + h5 * r0
        local c = floor(d0 * C22); h0 = d0 - c * 4194304; d1 = d1 + c
        c = floor(d1 * C22); h1 = d1 - c * 4194304; d2 = d2 + c
        c = floor(d2 * C22); h2 = d2 - c * 4194304; d3 = d3 + c
        c = floor(d3 * C22); h3 = d3 - c * 4194304; d4 = d4 + c
        c = floor(d4 * C22); h4 = d4 - c * 4194304; d5 = d5 + c
        c = floor(d5 * C22); h5 = d5 - c * 4194304
        h0 = h0 + c * 20
        c = floor(h0 * C22); h0 = h0 - c * 4194304; h1 = h1 + c
    end
    -- Acabar: el resto exacto de dividir por 2^130 - 5 (el trozo de arriba solo tiene 20 bits)
    for _ = 1, 2 do
        local c = floor(h5 / 1048576); h5 = h5 - c * 1048576; h0 = h0 + c * 5
        c = floor(h0 * C22); h0 = h0 - c * 4194304; h1 = h1 + c
        c = floor(h1 * C22); h1 = h1 - c * 4194304; h2 = h2 + c
        c = floor(h2 * C22); h2 = h2 - c * 4194304; h3 = h3 + c
        c = floor(h3 * C22); h3 = h3 - c * 4194304; h4 = h4 + c
        c = floor(h4 * C22); h4 = h4 - c * 4194304; h5 = h5 + c
    end
    -- (h + 5 - 2^130: si no es negativo, ese es el resto; se elige sin un `if`: el tiempo no dice cuál fue)
    local g0 = h0 + 5; local c = floor(g0 * C22); g0 = g0 - c * 4194304
    local g1 = h1 + c; c = floor(g1 * C22); g1 = g1 - c * 4194304
    local g2 = h2 + c; c = floor(g2 * C22); g2 = g2 - c * 4194304
    local g3 = h3 + c; c = floor(g3 * C22); g3 = g3 - c * 4194304
    local g4 = h4 + c; c = floor(g4 * C22); g4 = g4 - c * 4194304
    local g5 = h5 + c; local k = floor(g5 / 1048576); g5 = g5 - k * 1048576
    local q = 1 - k
    h0, h1, h2, h3, h4, h5 = h0 * q + g0 * k, h1 * q + g1 * k, h2 * q + g2 * k, h3 * q + g3 * k, h4 * q + g4 * k, h5 * q + g5 * k
    -- + s, en palabras de 32 bits
    local w0 = h0 + (h1 % 1024) * 4194304
    local w1 = floor(h1 / 1024) + (h2 % 1048576) * 4096
    local w2 = floor(h2 / 1048576) + h3 * 4 + (h4 % 256) * 16777216
    local w3 = floor(h4 / 256) + (h5 % 262144) * 16384
    w0 = w0 + s0 % 4294967296
    w1 = w1 + s1 % 4294967296 + floor(w0 / 4294967296)
    w2 = w2 + s2 % 4294967296 + floor(w1 / 4294967296)
    w3 = w3 + s3 % 4294967296 + floor(w2 / 4294967296)
    return str4(bit.tobit(w0 % 4294967296), bit.tobit(w1 % 4294967296), bit.tobit(w2 % 4294967296), bit.tobit(w3 % 4294967296))
end

-- (solo el sello, con su clave de 32 bytes: los vectores del RFC con los acarreos raros)
function CP.poly1305(key, msg) local r0, r1, r2, r3, s0, s1, s2, s3 = keyWords(key); return poly(r0, r1, r2, r3, s0, s1, s2, s3, msg) end

local function pad16(s) local r = #s % 16; return r == 0 and s or s .. rep('\0', 16 - r) end
local function len8(n) return char(n % 256, floor(n / 256) % 256, floor(n / 65536) % 256, floor(n / 16777216) % 256, 0, 0, 0, 0) end

local function tagOf(key, n0, n1, n2, ad, cipher)
    local k0, k1, k2, k3, k4, k5, k6, k7 = keyWords(key)
    local r0, r1, r2, r3, s0, s1, s2, s3 = block(k0, k1, k2, k3, k4, k5, k6, k7, 0, n0, n1, n2)
    return poly(bxor(r0, 0), bxor(r1, 0), bxor(r2, 0), bxor(r3, 0), bxor(s0, 0), bxor(s1, 0), bxor(s2, 0), bxor(s3, 0),
                pad16(ad) .. pad16(cipher) .. len8(#ad) .. len8(#cipher))
end

-- (los dos sellos se comparan enteros: el tiempo no dice en qué byte difieren)
local function same16(a, b)
    local d = 0
    for i = 1, 16 do d = bor(d, bxor(byte(a, i), byte(b, i))) end
    return d == 0
end

local function sealW(key, n0, n1, n2, ad, plain)
    local cipher = crypt(key, n0, n1, n2, plain)
    return cipher .. tagOf(key, n0, n1, n2, ad, cipher)
end
local function openW(key, n0, n1, n2, ad, sealed)
    if type(sealed) ~= 'string' or #sealed < 16 or #key ~= 32 then return nil end
    local cipher = sub(sealed, 1, -17)
    if not same16(tagOf(key, n0, n1, n2, ad, cipher), sub(sealed, -16)) then return nil end
    return crypt(key, n0, n1, n2, cipher)
end

function CP.sealNonce(key, nonce, ad, plain) return sealW(key, word(nonce, 1), word(nonce, 5), word(nonce, 9), ad, plain) end
function CP.openNonce(key, nonce, ad, sealed) return openW(key, word(nonce, 1), word(nonce, 5), word(nonce, 9), ad, sealed) end
function CP.seal(key, n, ad, plain) return sealW(key, 0, n % 4294967296, floor(n / 4294967296), ad, plain) end
function CP.open(key, n, ad, sealed) return openW(key, 0, n % 4294967296, floor(n / 4294967296), ad, sealed) end

return CP
