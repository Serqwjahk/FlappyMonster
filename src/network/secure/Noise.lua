-- src/network/secure/Noise.lua
-- EL SALUDO: Noise_NK_25519_ChaChaPoly_SHA256 (especificación Noise rev. 34, §§ 5 y 7), los dos lados; no sabe nada de la red.
--   → e, es      quien saluda (el juego) ya conoce la clave pública del servidor: solo quien tenga la secreta puede contestar
--   ← e, ee      y de las dos claves de usar y tirar salen las de la conexión: una grabación no se puede abrir después
--   Noise.initiator(públicaServidor, backend?, e?, prólogo?) → hs
--   Noise.responder(secreta, pública, backend?, e?, prólogo?) → hs       (`e` fija y prólogo, solo para los vectores)
--   hs:write(carga) → mensaje · hs:read(mensaje) → carga, o nil (alterado, otra clave… el saludo se ha acabado)
--   hs:split() → { send, recv, hash }     tras los dos mensajes; el `send` de un lado es el `recv` del otro
-- backend = { seal, open, base, dh, random }: los de Lua si no se dice (el servidor pone los nativos: server/srv/secure.lua).
require 'love.data'
local bit = require 'bit'
local CP = require 'src/network/secure/ChaChaPoly'
local X = require 'src/network/secure/X25519'

local Noise = { NAME = 'Noise_NK_25519_ChaChaPoly_SHA256', PROLOGUE = 'FM-SEC-1' }
Noise.LUA = { seal = CP.seal, open = CP.open, base = X.base, dh = X.dh,
              random = function(n) return (require('src/network/secure/Random').bytes(n)) end }

local function sha(s) return love.data.hash('sha256', s) end

local function xorAll(s, v) return (s:gsub('.', function(c) return string.char(bit.bxor(c:byte(), v)) end)) end
local function hmac(key, s)
    key = key .. ('\0'):rep(64 - #key)                           -- (aquí siempre mide 32)
    return sha(xorAll(key, 0x5c) .. sha(xorAll(key, 0x36) .. s))
end
local function hkdf(ck, ikm)
    local t = hmac(ck, ikm)
    local a = hmac(t, '\1')
    return a, hmac(t, a .. '\2')
end

local HS = {}; HS.__index = HS

local function mixHash(hs, s) hs.h = sha(hs.h .. s) end
local function mixKey(hs, secret) hs.ck, hs.k = hkdf(hs.ck, secret); hs.n = 0 end
local function sealHash(hs, plain)
    local c = hs.B.seal(hs.k, hs.n, hs.h, plain); hs.n = hs.n + 1
    mixHash(hs, c)
    return c
end
local function openHash(hs, c)
    local p = hs.B.open(hs.k, hs.n, hs.h, c); hs.n = hs.n + 1
    if p then mixHash(hs, c) end
    return p
end

local function new(role, serverPublic, backend, e, prologue)
    local hs = setmetatable({ role = role, rs = serverPublic, B = backend or Noise.LUA, fixedE = e, step = 1 }, HS)
    hs.h = Noise.NAME                                            -- (mide 32 justos: es su propio resumen)
    hs.ck = hs.h
    mixHash(hs, prologue or Noise.PROLOGUE)
    mixHash(hs, serverPublic)                                    -- (el «antes de empezar» de NK: ← s)
    return hs
end
function Noise.initiator(serverPublic, backend, e, prologue) return new('i', serverPublic, backend, e, prologue) end
function Noise.responder(secret, public, backend, e, prologue)
    local hs = new('r', public, backend, e, prologue)
    hs.s = secret
    return hs
end

function HS:write(payload)
    local first = self.step == 1
    assert(first == (self.role == 'i') and self.step <= 2, 'saludo fuera de turno')
    self.step = self.step + 1
    self.e = self.fixedE or self.B.random(32)
    local pub = self.B.base(self.e)
    mixHash(self, pub)
    mixKey(self, assert(self.B.dh(self.e, first and self.rs or self.re), 'clave que no vale'))
    return pub .. sealHash(self, payload or '')
end

function HS:read(msg)
    local first = self.step == 1
    if self.failed or first ~= (self.role == 'r') or self.step > 2 then return nil end
    self.step, self.failed = self.step + 1, true                 -- (hasta que cuadre todo)
    if type(msg) ~= 'string' or #msg < 48 then return nil end
    self.re = msg:sub(1, 32)
    mixHash(self, self.re)
    local secret = self.B.dh(first and self.s or self.e, self.re)
    if not secret then return nil end
    mixKey(self, secret)
    local payload = openHash(self, msg:sub(33))
    if payload then self.failed = nil end
    return payload
end

function HS:split()
    assert(self.step == 3 and not self.failed, 'el saludo no ha terminado')
    local a, b = hkdf(self.ck, '')
    self.e, self.s, self.ck, self.k = nil, nil, nil, nil
    if self.role == 'i' then return { send = a, recv = b, hash = self.h } end
    return { send = b, recv = a, hash = self.h }
end

return Noise
