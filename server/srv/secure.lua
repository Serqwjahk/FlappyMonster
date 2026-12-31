-- server/srv/secure.lua
-- El CIFRADO del lado del servidor: quién hace las cuentas (libsodium si está instalada; si no, los módulos Lua del juego).
--   Secure.native() → backend de libsodium, o nil          Secure.backend(log) → el que haya, y lo dice en el registro
--   Secure.keys(raíz) → las claves del servidor, o nil
-- backend = { seal, open, base, dh, random }: como los de Lua (src/network/secure/Noise.lua)
local Secure = {}

local native                                                     -- (nil = sin mirar, false = no hay)
local function load()
    local okF, ffi = pcall(require, 'ffi')
    if not okF then return false end
    pcall(ffi.cdef, [[
        int sodium_init(void);
        void randombytes_buf(void *buf, size_t size);
        int crypto_scalarmult_curve25519(unsigned char *q, const unsigned char *n, const unsigned char *p);
        int crypto_scalarmult_curve25519_base(unsigned char *q, const unsigned char *n);
        int crypto_aead_chacha20poly1305_ietf_encrypt(unsigned char *c, unsigned long long *clen, const unsigned char *m, unsigned long long mlen,
            const unsigned char *ad, unsigned long long adlen, const unsigned char *nsec, const unsigned char *npub, const unsigned char *k);
        int crypto_aead_chacha20poly1305_ietf_decrypt(unsigned char *m, unsigned long long *mlen, unsigned char *nsec, const unsigned char *c,
            unsigned long long clen, const unsigned char *ad, unsigned long long adlen, const unsigned char *npub, const unsigned char *k);
    ]])
    local lib
    for _, name in ipairs({ os.getenv('FM_SODIUM') or 'sodium', 'libsodium.so.26', 'libsodium.so.23' }) do      -- (FM_SODIUM: su ruta, si no está en su sitio)
        local ok, l = pcall(ffi.load, name)
        if ok then lib = l; break end
    end
    if not lib or lib.sodium_init() < 0 then return false end
    local U8 = ffi.typeof('uint8_t[?]')
    local npub, len, floor = U8(12), ffi.new('unsigned long long[1]'), math.floor
    local function nonce(n) for i = 4, 11 do npub[i] = n % 256; n = floor(n / 256) end return npub end
    return {
        name = 'nativo',
        seal = function(key, n, ad, plain)
            local out = U8(#plain + 16)
            lib.crypto_aead_chacha20poly1305_ietf_encrypt(out, len, plain, #plain, ad, #ad, nil, nonce(n), key)
            return ffi.string(out, #plain + 16)
        end,
        open = function(key, n, ad, sealed)
            if type(sealed) ~= 'string' or #sealed < 16 then return nil end
            local out = U8(math.max(1, #sealed - 16))
            if lib.crypto_aead_chacha20poly1305_ietf_decrypt(out, len, nil, sealed, #sealed, ad, #ad, nonce(n), key) ~= 0 then return nil end
            return ffi.string(out, #sealed - 16)
        end,
        base = function(secret) local q = U8(32); lib.crypto_scalarmult_curve25519_base(q, secret); return ffi.string(q, 32) end,
        dh = function(secret, public)
            if type(public) ~= 'string' or #public ~= 32 then return nil end
            local q = U8(32)
            if lib.crypto_scalarmult_curve25519(q, secret, public) ~= 0 then return nil end
            return ffi.string(q, 32)
        end,
        random = function(n) local b = U8(n); lib.randombytes_buf(b, n); return ffi.string(b, n) end,
    }
end

function Secure.native()
    if native == nil then native = load() end
    return native or nil
end

-- Las claves del servidor: { { secret, public }, … }, o nil (no se cifra). En las pruebas (FM_SERVER o FM_PORT), la de tools/tests
function Secure.keys(root)
    if not (os.getenv('FM_SERVER') or os.getenv('FM_PORT')) then return nil end
    local f = io.open((root or '.') .. '/tools/tests/secure_net/dev_key.txt', 'r')
    local h = f and f:read('*a'):match('%f[%x](' .. ('%x'):rep(64) .. ')%f[%X]')
    if f then f:close() end
    if not h then return nil end
    local secret = h:gsub('%x%x', function(x) return string.char(tonumber(x, 16)) end)
    return { { secret = secret, public = require('src/network/secure/ServerKeys').DEV } }
end

function Secure.backend(log)
    local B = Secure.native()
    if not B then
        B = require('src/network/secure/Noise').LUA
        B.name = 'Lua'
    end
    if log then log('Cifrado: ' .. B.name .. (B.name == 'Lua' and ' (sin libsodium: más lento)' or ' (libsodium)')) end
    return B
end

return Secure
