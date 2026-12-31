-- server/srv/secure.lua
-- El CIFRADO del lado del servidor: quién hace las cuentas (libsodium si está instalada; si no, los módulos Lua del juego).
--   Secure.native() → backend de libsodium, o nil          Secure.backend(log) → el que haya, y lo dice en el registro
--   Secure.keys{ root, headless, port } → las claves con las que arranca, o nil y por qué
--   Secure.genkey(archivo) → la pública de una llave nueva      Secure.command(args) → `--genkey` / `--pubkey`
--   Secure.limiter(porSegundo, deGolpe) → ok(quién, ahora)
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

-- ── La llave ──────────────────────────────────────────────────────────────────
-- Un archivo de texto con 64 cifras hexadecimales, fuera del repositorio y solo para su dueño. NUNCA se escribe en el
-- registro, en la pantalla ni en un error: de aquí solo sale la pública.
local function unhex(h) return (h:gsub('%x%x', function(x) return string.char(tonumber(x, 16)) end)) end
local function tohex(s) return (s:gsub('.', function(c) return ('%02x'):format(c:byte()) end)) end
local function quote(s) return "'" .. s:gsub("'", "'\\''") .. "'" end

function Secure.keyPath(env)
    env = env or os.getenv
    return env('FM_SERVER_KEY') or ((env('HOME') or '.') .. '/.config/flappy-server/noise.key')
end

-- { secret, public } del archivo, o nil y por qué
local function readKey(path)
    local f = io.open(path, 'r')
    if not f then return nil, 'no hay llave en ' .. path end
    local h = (f:read('*a') or ''):match('%f[%x](' .. ('%x'):rep(64) .. ')%f[%X]')
    f:close()
    if not h then return nil, path .. ' no es una llave' end
    local secret = unhex(h)
    return { secret = secret, public = require('src/network/secure/X25519').base(secret) }
end

-- Las claves con las que arranca el servidor: { { secret, public } }, o nil y por qué (y entonces no arranca).
-- o = { root, headless, port, env? }. El de verdad es `--headless` en el puerto 22122 sin FM_PORT ni FM_SERVER: solo con su
-- llave, y solo si es una de las que acepta el juego. Los demás (pruebas, con ventana en casa) usan la de pruebas.
function Secure.keys(o)
    local env = o.env or os.getenv
    local SK = require 'src/network/secure/ServerKeys'
    if not o.headless or o.port ~= 22122 or env('FM_PORT') or env('FM_SERVER') then
        local k, err = readKey(o.root .. '/tools/tests/secure_net/dev_key.txt')
        if not k then return nil, err end
        return { k }
    end
    local k, err = readKey(Secure.keyPath(env))
    if not k then return nil, err .. '. Se hace con tools/server_key.sh (para probar en casa: FM_PORT=22122 love server --headless)' end
    if k.public ~= SK.MAIN and k.public ~= SK.SPARE then
        return nil, 'la llave de ' .. Secure.keyPath(env) .. ' no es ninguna de las que acepta el juego (src/network/secure/ServerKeys.lua)'
    end
    return { k }
end

-- Hace una llave nueva en `path` y devuelve la pública; nunca pisa un archivo que ya esté
function Secure.genkey(path)
    local f = io.open(path, 'r')
    if f then
        local some = f:read(1); f:close()
        if some then return nil, 'ya hay un archivo en ' .. path .. ': no se toca' end
        os.remove(path)                                          -- (vacío: otra vez se cortó a medias)
    end
    local dir = path:match('^(.*)/[^/]*$')
    -- (creado vacío y ya con sus permisos ANTES de escribir nada; `noclobber`: si aparece otro mientras, tampoco se pisa)
    local made = os.execute('umask 077; ' .. (dir and dir ~= '' and 'mkdir -p ' .. quote(dir) .. ' && ' or '') .. 'set -C && : > ' .. quote(path))
    f = (made == 0 or made == true) and io.open(path, 'r+')
    if not f then return nil, 'no se pudo crear ' .. path end
    local bytes, from = require('src/network/secure/Random').bytes(32)
    if from == 'mixed' then f:close(); os.remove(path); return nil, 'este sistema no da números al azar de fiar: no se hace' end
    f:write('# La llave SECRETA del servidor de Flappy Monster: no se copia, no se enseña, no se sube a ningún sitio\n', tohex(bytes), '\n')
    f:close()
    return tohex(require('src/network/secure/X25519').base(bytes))
end

-- `love server --genkey [archivo]` y `love server --pubkey [archivo]`: devuelve true si era uno de ellos (ya contestado) y el código
function Secure.command(args)
    for i, a in ipairs(args) do
        if a == '--genkey' or a == '--pubkey' then
            local path = args[i + 1] or Secure.keyPath()
            local public, err
            if a == '--genkey' then public, err = Secure.genkey(path)
            else
                local k
                k, err = readKey(path)
                public = k and tohex(k.public)
            end
            if not public then print('ERROR: ' .. err); return true, 1 end
            local SK = require 'src/network/secure/ServerKeys'
            local which = SK.MAIN and public == tohex(SK.MAIN) and 'MAIN' or SK.SPARE and public == tohex(SK.SPARE) and 'SPARE' or 'ninguna'
            print('publica ' .. public)
            print('del juego ' .. which)
            print('cifrado ' .. (Secure.native() and require('src/network/secure/Noise').check(Secure.native()) and 'nativo' or 'Lua'))
            return true, 0
        end
    end
    return false
end

-- (antes de usarlo se comprueba con valores conocidos: un libsodium que fallara dejaría fuera a todos. nil: ni el Lua cuadra)
function Secure.backend(log)
    local LUA = require('src/network/secure/Noise').LUA
    local check = require('src/network/secure/Noise').check
    local B, note = Secure.native(), ' (libsodium)'
    if B and not check(B) then B, note = nil, ' (libsodium está, pero NO da los valores publicados: no se usa)'
    elseif not B then note = ' (sin libsodium: más lento)' end
    if not B then B = check(LUA) and LUA or nil; if B then B.name = 'Lua' end end
    if log and B then log('Cifrado: ' .. B.name .. note) end
    return B
end

-- Tantas veces por segundo y dirección (con `burst` de golpe). ok(quién, ahora) → ¿se atiende?, a cuántos recuerda
function Secure.limiter(rate, burst)
    local who, count, swept = {}, 0, 0
    return function(ip, now)
        if now - swept > burst / rate then                       -- (los que ya tienen el cupo entero otra vez: fuera)
            swept = now
            for k, w in pairs(who) do if now - w.t > burst / rate then who[k] = nil; count = count - 1 end end
        end
        local w = who[ip]
        if not w then w = { n = burst, t = now }; who[ip] = w; count = count + 1 end
        w.n, w.t = math.min(burst, w.n + (now - w.t) * rate), now
        if w.n < 1 then return false, count end
        w.n = w.n - 1
        return true, count
    end
end

return Secure
