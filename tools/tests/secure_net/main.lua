-- tools/tests/secure_net — LA CONEXIÓN CIFRADA (docs/design/online-encryption-plan.md), sin abrir el juego:
--   vectores    ChaCha20-Poly1305 y X25519 dan lo que publican sus RFC (vectors.json)
--   sellar      lo sellado se abre igual, de 0 B a 64 KB; con otro número, otro contexto o un bit cambiado, no; entradas malas: nil
--   azar        32 bytes del sistema, siempre distintos; y la mezcla de reserva (sin azar del sistema), también
--   noise       el saludo Noise NK byte a byte con los vectores de cacophony; con otra clave, otro prólogo o un bit cambiado, no
--   coste       lo que cuesta SIN compilador (una Switch no lo tiene): va aparte en la batería (`solo:`)
--   tools/tests/run.sh secure_net     (CASE=nombre[,otro]: solo esos; sin CASE, todos menos `coste`)
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
local json = require 'libs/json'
local V = json.decode(love.filesystem.read('vectors.json'))

local fails = 0
local function check(case, ok, msg)
    print(('%-12s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end
local cases, ORDER, ALONE = {}, {}, { coste = true }
local function case(name, fn) cases[name] = fn; ORDER[#ORDER + 1] = name end

local function hex(s) return (s:gsub('%x%x', function(h) return string.char(tonumber(h, 16)) end)) end
local function show(s) return s and (s:gsub('.', function(c) return ('%02x'):format(c:byte()) end)) or 'nil' end
-- `s` con un bit cambiado en el byte i
local function flip(s, i)
    local b = s:byte(i)
    return s:sub(1, i - 1) .. string.char(b % 2 == 0 and b + 1 or b - 1) .. s:sub(i + 1)
end
local function data(n)
    local t = {}
    for i = 1, n do t[i] = string.char((i * 7 + math.floor(i / 256)) % 256) end
    return table.concat(t)
end
local KEY = hex('808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f')

case('vectores', function()
    local CP, X = require 'src/network/secure/ChaChaPoly', require 'src/network/secure/X25519'
    local v = V.rfc8439
    local s = CP.sealNonce(hex(v.key), hex(v.nonce), hex(v.ad), hex(v.plain))
    check('vectores', show(s) == v.cipher .. v.tag, 'RFC 8439 § 2.8.2: el texto y su sello')
    for _, q in ipairs(V.poly1305.casos) do check('vectores', show(CP.poly1305(hex(q.key), hex(q.data))) == q.tag, 'RFC 8439 § A.3, vector ' .. q.n .. ' (acarreos)') end
    local w = V.rfc7748
    for i, q in ipairs(w.dh) do check('vectores', show(X.dh(hex(q.k), hex(q.u))) == q.out, 'RFC 7748 § 5.2, vector ' .. i) end
    check('vectores', show(X.base(hex(w.alice.secret))) == w.alice.public and show(X.base(hex(w.bob.secret))) == w.bob.public, 'RFC 7748 § 6.1: las dos claves públicas')
    check('vectores', show(X.dh(hex(w.alice.secret), hex(w.bob.public))) == w.shared and show(X.dh(hex(w.bob.secret), hex(w.alice.public))) == w.shared, '...y el secreto común, igual en los dos lados')
    local k, u = hex(w.iterado.inicio), hex(w.iterado.inicio)
    for i = 1, 1000 do
        k, u = X.dh(k, u), k
        if i == 1 then check('vectores', show(k) == w.iterado['1'], 'RFC 7748 § 5.2, repetido 1 vez') end
    end
    check('vectores', show(k) == w.iterado['1000'], 'RFC 7748 § 5.2, repetido 1000 veces')
end)

case('sellar', function()
    local CP, X = require 'src/network/secure/ChaChaPoly', require 'src/network/secure/X25519'
    for _, n in ipairs({ 0, 1, 15, 16, 17, 63, 64, 65, 1200, 65536 }) do
        local s = CP.seal(KEY, 7, 'ad', data(n))
        check('sellar', #s == n + 16 and CP.open(KEY, 7, 'ad', s) == data(n), n .. ' bytes')
        check('sellar', not CP.open(KEY, 8, 'ad', s) and not CP.open(KEY, 7, 'xx', s) and not CP.open(KEY, 7, 'ad', flip(s, 1))
              and not CP.open(KEY, 7, 'ad', flip(s, #s)), n .. ' alterado')
    end
    -- (el número pasa de 32 bits sin repetirse: 4 bytes a cero y 8 con el número, el menor primero)
    local big = 5 * 2 ^ 32 + 7
    local nonce = '\0\0\0\0' .. string.char(7, 0, 0, 0, 5, 0, 0, 0)
    check('sellar', CP.seal(KEY, big, '', 'hola') == CP.sealNonce(KEY, nonce, '', 'hola') and CP.seal(KEY, 7, '', 'hola') ~= CP.seal(KEY, big, '', 'hola'), 'un número de más de 32 bits')
    check('sellar', CP.open(KEY, 7, '', 'corto') == nil and X.dh(KEY, ('\0'):rep(32)) == nil, 'entradas malas: nil, sin error')
    check('sellar', X.dh(KEY, 'corta') == nil and X.dh('corta', KEY) == nil and CP.open(KEY, 7, '', nil) == nil, 'claves de otro tamaño o nada: nil, sin error')
end)

case('azar', function()
    local Random = require 'src/network/secure/Random'
    local function distinct(how, wanted)
        local seen, same, source = {}, 0, nil
        for _ = 1, 1000 do
            local b; b, source = how(32)
            if #b ~= 32 or seen[b] then same = same + 1 end
            seen[b] = true
        end
        check('azar', same == 0 and source == wanted, ('1000 de 32 bytes, todos distintos; de dónde: %s'):format(tostring(source)))
    end
    distinct(Random.bytes, 'system')
    distinct(Random.mixed, 'mixed')
    check('azar', #Random.bytes(1) == 1 and #Random.bytes(100) == 100 and #Random.mixed(100) == 100, 'del tamaño que se pida')
    -- (la semilla guardada cambia cada vez: dos arranques con el mismo reloj no dan lo mismo)
    local a = love.filesystem.read(Random.SEED_FILE); Random.mixed(32)
    check('azar', a and #a == 32 and love.filesystem.read(Random.SEED_FILE) ~= a, 'la semilla guardada se cambia en cada uso')
end)

case('noise', function()
    local Noise, X, Random = require 'src/network/secure/Noise', require 'src/network/secure/X25519', require 'src/network/secure/Random'
    local CP = require 'src/network/secure/ChaChaPoly'
    local v = V.noise_nk
    local i = Noise.initiator(hex(v.init_remote_static), nil, hex(v.init_ephemeral), hex(v.init_prologue))
    local r = Noise.responder(hex(v.resp_static), hex(v.init_remote_static), nil, hex(v.resp_ephemeral), hex(v.resp_prologue))
    for n, m in ipairs(v.messages) do
        if n > 2 then break end
        local from, to = n == 1 and i or r, n == 1 and r or i
        local out = from:write(hex(m.payload))
        check('noise', show(out) == m.ciphertext and to:read(out) == hex(m.payload), 'mensaje ' .. n .. ' del saludo')
    end
    local a, b = i:split(), r:split()
    check('noise', show(a.hash) == v.handshake_hash and show(b.hash) == v.handshake_hash, 'el resumen del saludo, igual en los dos lados')
    local k = { [a] = 0, [b] = 0 }
    for n = 3, #v.messages do                                     -- (por turnos: el que saluda, el que responde...)
        local m, from, to = v.messages[n], n % 2 == 1 and a or b, n % 2 == 1 and b or a
        local out = CP.seal(from.send, k[from], '', hex(m.payload))
        check('noise', show(out) == m.ciphertext and CP.open(to.recv, k[from], '', out) == hex(m.payload), 'mensaje ' .. n .. ', ya cifrado')
        k[from] = k[from] + 1
    end
    -- con claves nuevas
    local secret = Random.bytes(32); local public = X.base(secret)
    local function pair(pub, prologue) return Noise.initiator(pub or public, nil, nil, prologue), Noise.responder(secret, public) end
    local c, s = pair()
    local got = s:read(c:write('hola')); local back = c:read(s:write('qué tal'))
    local cs, ss = c:split(), s:split()
    check('noise', got == 'hola' and back == 'qué tal' and cs.send == ss.recv and cs.recv == ss.send and cs.send ~= cs.recv and cs.hash == ss.hash, 'con claves nuevas: los dos se entienden')
    local c2, s2 = pair(); s2:read(c2:write('')); s2:write('')
    check('noise', s2:split().send ~= ss.send, 'cada conexión, otras claves')
    c, s = pair(X.base(Random.bytes(32)))
    check('noise', s:read(c:write('')) == nil, 'con la clave de otro servidor: nil')
    c, s = pair(nil, 'FM-SEC-2')
    check('noise', s:read(c:write('')) == nil, 'con otro prólogo: nil')
    local bad = 0
    for at = 1, 48 do c, s = pair(); if s:read(flip(c:write(''), at)) then bad = bad + 1 end end
    for at = 1, 48 do c, s = pair(); s:read(c:write('')); if c:read(flip(s:write(''), at)) then bad = bad + 1 end end
    check('noise', bad == 0, 'un bit cambiado en cualquier byte de los dos mensajes: nil (se colaron ' .. bad .. ')')
    c, s = pair()
    check('noise', s:read('') == nil and s:read(('x'):rep(31)) == nil and s:read(nil) == nil, 'mensajes cortos o nada: nil, sin error')
end)

case('coste', function()
    if jit then jit.off() end
    local CP, X = require 'src/network/secure/ChaChaPoly', require 'src/network/secure/X25519'
    local now = love.timer.getTime
    local kb = data(1024)
    local t0 = now(); for i = 1, 200 do CP.seal(KEY, i, '', kb) end
    local seal = (now() - t0) / 200 * 1000
    t0 = now(); for _ = 1, 10 do X.base(KEY) end
    local dh = (now() - t0) / 10 * 1000
    check('coste', seal <= 0.5 and dh <= 30, ('sin compilador: sellar 1 KB, %.2f ms (tope 0.5); una clave, %.1f ms (tope 30)'):format(seal, dh))
end)

function love.load()
    local only = os.getenv('CASE')
    for _, n in ipairs(ORDER) do
        if only and (',' .. only .. ','):find(',' .. n .. ',', 1, true) or not only and not ALONE[n] then
            local ok, err = xpcall(cases[n], debug.traceback)
            if not ok then check(n, false, 'error: ' .. tostring(err)) end
        end
    end
    print(fails == 0 and 'TODO OK' or ('FALLOS: ' .. fails))
    love.event.quit(fails == 0 and 0 or 1)
end
