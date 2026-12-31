-- tools/tests/secure_net — LA CONEXIÓN CIFRADA (docs/design/online-encryption-plan.md), sin abrir el juego:
--   vectores    ChaCha20-Poly1305 y X25519 dan lo que publican sus RFC (vectors.json)
--   sellar      lo sellado se abre igual, de 0 B a 64 KB; con otro número, otro contexto o un bit cambiado, no; entradas malas: nil
--   azar        32 bytes del sistema, siempre distintos; y la mezcla de reserva (sin azar del sistema), también
--   noise       el saludo Noise NK byte a byte con los vectores de cacophony; con otra clave, otro prólogo o un bit cambiado, no
--   enlace      dos extremos ya saludados, sin red: 500 mensajes por los dos canales y en los dos sentidos llegan enteros
--   orden       un paquete de estado atrasado se ignora; uno fiable repetido o fuera de su canal cierra
--   alterado    un bit cambiado: en el canal fiable cierra, en el de estado ese paquete no cuenta
--   clave       el servidor con otra clave → 'server_key'; con la de REPUESTO, abre al segundo intento
--   claves_reales  el servidor de verdad nunca se acepta con la clave de pruebas; en git no hay ninguna clave secreta más
--   red         con sock y sockets de verdad: 200 mensajes de 1 B a 60 KB, un cliente sin cifrar en el mismo servidor, un impostor
--               (con libsodium, además, nativo contra Lua)
--   abierto     el cliente del juego contra un servidor que no sabe saludar (sigue sin cifrar a los 5 s; con STRICT, no), un
--               impostor (nunca) y un paquete tocado a media partida (se corta)
--   autoprueba  un aparato o un libsodium que hace mal las cuentas se distingue de un impostor
--   presupuesto cuántos saludos se atienden por dirección
--   mala_red    un intermediario UDP que pierde el 10 %, retrasa, desordena y corta 4,5 s: ninguna alarma falsa
--   llave       la llave del servidor: se hace con permisos 600 y sin pisar otra, el de verdad no arranca sin ella ni con otra,
--               y la secreta no sale en lo que escriben los programas
--   guiones     tools/server_key.sh y tools/deploy_server.sh con un `ssh` de mentira: las llaves en su sitio, la copia cifrada, y el
--               despliegue no para el servicio si la llave falta o es otra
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

-- Dos extremos sin red: lo que uno manda para saludar se le da al otro
local SecureLink, DEV
local function devKey()
    SecureLink = SecureLink or require 'src/network/secure/SecureLink'
    DEV = DEV or { secret = hex(love.filesystem.read('dev_key.txt'):match('%x+')), public = require('src/network/secure/ServerKeys').DEV }
    return DEV
end
local function newKey() local s = require('src/network/secure/Random').bytes(32); return { secret = s, public = require('src/network/secure/X25519').base(s) } end
local function shake(c, s)
    local t0, sent = love.timer.getTime(), 0
    c:connected()
    while c.state == 'hello' and love.timer.getTime() - t0 < 8 do
        c:poll()
        local ev, d = c:take()
        if ev then sent = sent + 1; c:control(s:control(ev, d)) else love.timer.sleep(0.002) end
    end
    return c.state, sent
end
local function linked(keys, publics)
    devKey()
    local c = SecureLink.client('localhost', publics or { DEV.public })
    local s = SecureLink.server(keys or { DEV })
    local state, sent = shake(c, s)
    return c, s, state, sent
end

case('enlace', function()
    local c, s, state = linked()
    check('enlace', state == 'open' and s.state == 'open' and c.ms and c.ms >= 0, ('se saludan: %s / %s, %.1f ms'):format(state, s.state, c.ms or -1))
    local bad = 0
    for i = 1, 500 do
        local from, to = i % 3 == 0 and s or c, i % 3 == 0 and c or s
        local ch, m = i % 2, data(i * 13 % 1500)
        local p = from:seal(m, ch)
        if #p ~= #m + 20 or to:unseal(p, ch) ~= m then bad = bad + 1 end
    end
    check('enlace', bad == 0 and c.state == 'open' and s.state == 'open', '500 mensajes por los dos canales y en los dos sentidos: ' .. bad .. ' mal')
    check('enlace', c:seal('hola', 0) ~= c:seal('hola', 0), 'lo mismo dos veces no viaja igual')
    SecureLink.INLINE = true
    c, s, state = linked()
    SecureLink.INLINE = nil
    check('enlace', state == 'open' and s:unseal(c:seal('hola', 0), 0) == 'hola', 'sin hilos (las cuentas, en el sitio): también se saludan')
    c = SecureLink.client('localhost', {})
    check('enlace', c.state == 'failed' and c.err == 'no_key', 'sin ninguna clave que aceptar: ' .. tostring(c.err))
end)

case('orden', function()
    local c, s = linked()
    local p = {}; for i = 1, 4 do p[i] = c:seal('e' .. i, 1) end
    check('orden', s:unseal(p[1], 1) == 'e1' and s:unseal(p[3], 1) == 'e3' and s:unseal(p[2], 1) == nil and s:unseal(p[4], 1) == 'e4' and s.state == 'open', 'estado 1, 3, 2, 4: el 2 se ignora y sigue')
    check('orden', s:unseal(p[4], 1) == nil and s.state == 'open', 'uno de estado repetido se ignora')
    local r = c:seal('f1', 0)
    check('orden', s:unseal(r, 0) == 'f1' and s:unseal(r, 0) == nil and s.state == 'failed' and s.err == 'tampered', 'uno fiable repetido: cierra')
    check('orden', s:unseal(c:seal('f2', 0), 0) == nil and not pcall(s.seal, s, 'x', 0), 'cerrado, ni abre ni sella')
    c, s = linked()
    check('orden', s:unseal(c:seal('e1', 1), 0) == nil and s.state == 'failed', 'uno de estado como si fuera fiable: nil')
    c, s = linked()
    c:seal('perdido', 0)
    check('orden', s:unseal(c:seal('f2', 0), 0) == nil and s.state == 'failed', 'falta uno fiable: cierra')
end)

case('alterado', function()
    local c, s = linked()
    local slipped, m = 0, c:seal('estado', 1)
    for i = 1, #m do if s:unseal(flip(m, i), 1) then slipped = slipped + 1 end end
    check('alterado', slipped == 0 and s.state == 'open' and s:unseal(m, 1) == 'estado', 'estado, un bit en cualquier byte: ese no cuenta, y el bueno entra después')
    for _, x in ipairs({ '', 'abc', ('x'):rep(19) }) do s:unseal(x, 1) end
    check('alterado', s.state == 'open', 'estado, paquetes cortos: se ignoran')
    slipped = 0
    for i = 1, 26 do
        c, s = linked(); m = c:seal('fiable', 0)
        if s:unseal(flip(m, i), 0) or s.state ~= 'failed' then slipped = slipped + 1 end
    end
    check('alterado', slipped == 0, 'fiable, un bit en cualquier byte: cierra')
end)

case('clave', function()
    local spare, other = newKey(), newKey()
    devKey()
    local c, _, state = linked({ other })
    check('clave', state == 'failed' and c.err == 'server_key', ('el servidor tiene otra clave: %s, %s'):format(state, tostring(c.err)))
    local _, s, st, sent = linked({ spare }, { DEV.public, spare.public })
    check('clave', st == 'open' and s.state == 'open' and sent == 2, ('con la de repuesto: %s, en %d intentos'):format(st, sent))
    -- (dice que tiene la clave, pero no la tiene: contesta cualquier cosa)
    c = SecureLink.client('localhost', { DEV.public }); c:connected()
    local t0 = love.timer.getTime(); local ev
    repeat c:poll(); ev = c:take(); love.timer.sleep(0.002) until ev or love.timer.getTime() - t0 > 5
    c:control('sec_ok', { m = data(48) })
    repeat c:poll(); love.timer.sleep(0.002) until c.state ~= 'hello' or love.timer.getTime() - t0 > 8
    check('clave', c.state == 'failed' and c.err == 'server_key', ('un impostor que dice tenerla: %s, %s'):format(c.state, tostring(c.err)))
    -- (basura en el saludo: el servidor no se cae ni abre)
    s = SecureLink.server({ DEV })
    local quiet = true
    for _, d in ipairs({ false, 7, {}, { v = 1 }, { v = 1, key = 5, m = 5 }, { v = 1, key = DEV.public:sub(1, 8), m = 'corto' }, { v = 1, key = DEV.public:sub(1, 8), m = data(48) } }) do
        local ok, r = pcall(s.control, s, 'sec_hello', d)
        quiet = quiet and ok and r ~= 'sec_ok'
    end
    check('clave', quiet and s.state ~= 'open', 'saludos con basura: sin error y sin abrir (' .. s.state .. ')')
end)

case('claves_reales', function()
    local SK, X = require 'src/network/secure/ServerKeys', require 'src/network/secure/X25519'
    devKey()
    local has = false
    for _, h in ipairs({ SK.REAL_HOST, SK.REAL_HOST:upper(), SK.REAL_HOST .. '.' }) do for _, k in ipairs(SK.forHost(h, true)) do has = has or k == SK.DEV end end
    check('claves_reales', not has and SK.REAL_HOST == 'djvemo.net.pe', 'el servidor de verdad, nunca con la clave de pruebas (ni con FM_SERVER puesto)')
    check('claves_reales', #SK.forHost('localhost', false) == #SK.forHost(SK.REAL_HOST, false) and SK.forHost('localhost', true)[1] == SK.DEV, 'la de pruebas, solo con FM_SERVER')
    check('claves_reales', X.base(DEV.secret) == SK.DEV, 'la de pruebas y su mitad secreta casan')
    -- (todo lo que en git parezca una clave de 32 bytes: ¿es la secreta de alguna de las públicas?)
    local public, found, n = { [SK.DEV] = true, [SK.MAIN or 0] = true, [SK.SPARE or 0] = true }, {}, 0
    local f = io.popen("git grep --untracked -oIE '[0-9a-fA-F]{64,}' 2>/dev/null")
    for line in f:lines() do
        local file, h = line:match('^(.-):(%x+)$')
        if h and #h == 64 then n = n + 1; if public[X.base(hex(h)) or ''] then found[#found + 1] = file end end
    end
    f:close()
    table.sort(found)
    check('claves_reales', table.concat(found, ' ') == 'tools/tests/secure_net/dev_key.txt', ('de %d candidatas en git, son secretas nuestras las de: %s'):format(n, table.concat(found, ' ')))
end)

case('red', function()
    local sock, bitser, P = require 'libs/sock', require 'libs/bitser', require 'src/network/Protocol'
    devKey()
    package.path = 'server/?.lua;' .. package.path
    local native = require('srv.secure').native()
    local combos = { { 'Lua con Lua' } }
    if native then combos[2] = { 'nativo con Lua', native }; combos[3] = { 'Lua con nativo', nil, native } else print('red          --     sin libsodium aquí: no se prueba el nativo') end
    local port = 23000 + love.math.random(0, 900)
    for ci, combo in ipairs(combos) do
        port = port + 1
        local server = sock.newServer('127.0.0.1', port, 8, P.CHANNELS)
        server:setSerialization(bitser.dumps, bitser.loads)
        server.maxPacketSize = 100000
        server.linkFactory = function() return SecureLink.server({ DEV }, combo[2]) end
        local opened, got, plain, dropped = 0, {}, 0, 0
        server:on('secure', function(_, cl) opened = opened + 1; cl:send('hola', {}) end)      -- (llega mientras el hilo del cliente acaba)
        server:on('eco', function(d, cl) if cl.link then got[#got + 1] = d.i end; if not cl.link then plain = plain + 1 end; cl:send('eco', d) end)
        server.onLinkFailed = function() dropped = dropped + 1 end
        local function client(keys)
            local c = sock.newClient('127.0.0.1', port, P.CHANNELS)
            c:setSerialization(bitser.dumps, bitser.loads)
            if keys then c.link = SecureLink.client('localhost', keys, combo[3]) end
            c:connect()
            return c
        end
        local function run(secs, stop, ...)
            local t0, cs = love.timer.getTime(), { ... }
            while love.timer.getTime() - t0 < secs do
                server:update(); for _, c in ipairs(cs) do c:update() end
                if stop() then return true end
                love.timer.sleep(0.001)
            end
        end
        local a, b, evil = client({ DEV.public }), client(nil), client({ newKey().public })
        local early = 0
        local ready, back, wrong, plainBack, fake = false, 0, 0, 0, nil
        a:on('secure', function() ready = true end)
        a:on('hola', function() early = early + (ready and 1 or 0) end)
        a:on('eco', function(d) back = back + 1; if d.s ~= data(d.n) or d.i ~= back then wrong = wrong + 1 end end)
        b:on('eco', function() plainBack = plainBack + 1 end)
        evil:on('secure_failed', function(e) fake = e end)
        run(8, function() return ready and fake end, a, b, evil)
        check('red', ready and a.link.state == 'open' and opened == 1, ('%s: se saludan por sockets en %.0f ms'):format(combo[1], a.link.ms or -1))
        check('red', fake == 'server_key' and evil.link.state == 'failed', 'el que espera otra clave no sigue: ' .. tostring(fake))
        local held = evil:send('eco', { i = 0 })
        b:send('eco', { i = 1, n = 3, s = data(3) })
        local i = 0
        run(20, function()
            if i < 200 and i - back < 12 then i = i + 1; local n = math.max(1, math.floor(60000 * (i / 200) ^ 4)); a:send('eco', { i = i, n = n, s = data(n) }) end
            return back >= 200 and plainBack >= 1
        end, a, b, evil)
        check('red', early == 1, 'lo que el servidor manda nada más abrirse llega, y después de `secure`')
        check('red', back == 200 and wrong == 0 and #got == 200, ('200 mensajes de 1 B a 60 KB, ida y vuelta: %d, %d mal'):format(back, wrong))
        check('red', plainBack == 1 and plain == 1 and held == false, 'uno sin cifrar habla con el mismo servidor; el que falló no manda nada en claro')
        -- (alguien mete un paquete en claro en una conexión ya cifrada: ni se lee, y se corta)
        local before = #got
        a.connection:send(bitser.dumps({ 'eco', { i = 999, n = 1, s = 'x' } }), 0, 'reliable')
        run(2, function() return dropped > 0 end, a)
        check('red', #got == before and dropped == 1, 'un paquete en claro en una conexión cifrada: ni se lee, y se avisa para cortarla')
        for _, c in ipairs({ a, b, evil }) do c:disconnectNow() end
        server:update(); server:destroy()
    end
end)

-- Un aparato (o un libsodium) que hace mal las cuentas: no es un impostor
case('autoprueba', function()
    local Noise = require 'src/network/secure/Noise'
    package.path = 'server/?.lua;' .. package.path
    local Secure = require 'srv.secure'
    devKey()
    check('autoprueba', Noise.check() == true, 'las cuentas de aquí dan lo publicado')
    local function broken(field, fn) local B = {}; for k, v in pairs(Noise.LUA) do B[k] = v end; B[field] = fn(B[field]); return B end
    for _, f in ipairs({ 'dh', 'base', 'seal' }) do
        check('autoprueba', Noise.check(broken(f, function(real) return function(...) local r = real(...); return r and flip(r, #r) end end)) == false, 'con `' .. f .. '` mal: lo ve')
    end
    check('autoprueba', Noise.check(broken('open', function() return function() return nil end end)) == false, 'con `open` mal: lo ve')
    check('autoprueba', Noise.check(broken('dh', function() return function() error('no existe') end end)) == false, 'con una que da error: lo ve, sin error')
    -- el cliente, sin hilos para poder estropear sus cuentas
    local real = Noise.LUA.dh
    SecureLink.INLINE = true
    Noise.LUA.dh = function(...) local r = real(...); return r and flip(r, 1) end
    local c, sv = SecureLink.client('localhost', { DEV.public }), nil
    Noise.LUA.dh = real
    sv = SecureLink.server({ DEV })
    c:connected(); sv:connected()
    Noise.LUA.dh = function(...) local r = real(...); return r and flip(r, 1) end
    c:poll()
    local ev, d = c:take()
    Noise.LUA.dh = real
    local rep, m = sv:control(ev, d)
    Noise.LUA.dh = function(...) local r = real(...); return r and flip(r, 1) end
    c:control(rep, m); c:poll()
    local err, may = c.err, c:mayGoOpen()
    Noise.LUA.dh = real; SecureLink.INLINE = nil
    check('autoprueba', c.state == 'failed' and err == 'broken' and may == true, ('un aparato que las hace mal: %s, puede seguir sin cifrar (versión A)=%s'):format(tostring(err), tostring(may)))
    -- el servidor: si las de libsodium no cuadran, las de Lua
    local said = {}
    local native = Secure.native
    Secure.native = function() return broken('seal', function(s) return function(...) return flip(s(...), 1) end end) end
    local B = Secure.backend(function(t) said[#said + 1] = t end)
    Secure.native = native
    check('autoprueba', B == Noise.LUA and table.concat(said, ' '):find('libsodium', 1, true) ~= nil, 'el servidor con un libsodium que falla: usa Lua y lo dice')
end)

-- Cuántos saludos se atienden por dirección (cada uno cuesta cuentas al servidor)
case('presupuesto', function()
    package.path = 'server/?.lua;' .. package.path
    local ok = require('srv.secure').limiter(2, 20)
    local n = 0
    for _ = 1, 100 do if ok('1.1.1.1', 10) then n = n + 1 end end
    local other = ok('2.2.2.2', 10)
    local later = 0
    for _ = 1, 100 do if ok('1.1.1.1', 13) then later = later + 1 end end
    check('presupuesto', n == 20 and other and later == 6, ('de golpe %d de 100; otra dirección, sí=%s; a los 3 s, %d más'):format(n, tostring(other), later))
    for i = 1, 5000 do ok('x' .. i, 14) end
    ok('fin', 100)
    check('presupuesto', select(2, ok('fin', 100)) <= 2, 'no guarda para siempre a los que ya no vienen')
    -- por la red: el que se pasa no recibe respuesta, y el servidor no hace cuentas
    local sock, bitser, P = require 'libs/sock', require 'libs/bitser', require 'src/network/Protocol'
    devKey()
    local port, made = 26500 + love.math.random(0, 400), 0
    local server = sock.newServer('127.0.0.1', port, 8, P.CHANNELS)
    server:setSerialization(bitser.dumps, bitser.loads)
    server.linkFactory = function() made = made + 1; return SecureLink.server({ DEV }) end
    server.allowHello = function() return false end
    local c = sock.newClient('127.0.0.1', port, P.CHANNELS)
    c:setSerialization(bitser.dumps, bitser.loads)
    c.link = SecureLink.client('localhost', { DEV.public }); c:connect()
    local t0 = love.timer.getTime()
    while love.timer.getTime() - t0 < 0.7 do server:update(); c:update(); love.timer.sleep(0.002) end
    check('presupuesto', made == 0 and c.link.state == 'hello', 'por la red: ni se contesta ni se hacen cuentas')
    c:disconnectNow(); server:update(); server:destroy()
end)

-- Una RED MALA de verdad, por debajo del cifrado: un intermediario que pierde, retrasa y desordena paquetes UDP, y un corte de 4.5 s
case('mala_red', function()
    local socket, sock, bitser, P = require 'socket', require 'libs/sock', require 'libs/bitser', require 'src/network/Protocol'
    devKey()
    local now, rng = love.timer.getTime, love.math.newRandomGenerator(tonumber(os.getenv('SEED')) or 7)
    local base = 27000 + (tonumber(os.getenv('FM_TEST_SLOT')) or 0) * 2 + love.math.random(0, 50) * 200
    local SP, PP = base, base + 1
    local server = sock.newServer('127.0.0.1', SP, 32, P.CHANNELS)
    server:setSerialization(bitser.dumps, bitser.loads)
    server.maxPacketSize = 100000
    server.linkFactory = function() return SecureLink.server({ DEV }) end
    local broken, seen, holes = {}, 0, 0
    server.onLinkFailed = function(_, err) broken[#broken + 1] = 'servidor: ' .. tostring(err) end
    server:on('r', function(d, cl) cl:send('r', d) end)
    server:on('u', function(d, cl)
        if d.n > seen + 1 then holes = holes + 1 end
        seen = math.max(seen, d.n)
        cl:setSendChannel(1); cl:setSendMode('unreliable'); cl:send('u', d)
    end)
    local front, backs, q, lost, cut = socket.udp(), {}, {}, 0, false
    front:setsockname('127.0.0.1', PP); front:settimeout(0)
    local function push(fn)
        if cut or rng:random() < 0.10 then lost = lost + 1; return end
        q[#q + 1] = { at = now() + 0.06 * (0.7 + 0.6 * rng:random()), fn = fn }
    end
    local function step()
        server:update()
        while true do
            local d, ip, port = front:receivefrom()
            if not d then break end
            local b = backs[port]
            if not b then b = { s = socket.udp() }; b.s:setsockname('127.0.0.1', 0); b.s:settimeout(0); backs[port] = b end
            push(function() b.s:sendto(d, '127.0.0.1', SP) end)
        end
        for port, b in pairs(backs) do
            while true do local d = b.s:receive(); if not d then break end; push(function() front:sendto(d, '127.0.0.1', port) end) end
        end
        local i, t = 1, now()
        while i <= #q do if q[i].at <= t then table.remove(q, i).fn() else i = i + 1 end end
    end
    local open, fell, slow = 0, 0, 0
    local function client()
        local c = sock.newClient('127.0.0.1', PP, P.CHANNELS)
        c:setSerialization(bitser.dumps, bitser.loads)
        c.link = SecureLink.client('localhost', { DEV.public })
        c:on('secure', function(l) open, slow = open + 1, math.max(slow, l.ms) end)
        c:on('secure_failed', function(err) if err == 'timeout' then fell = fell + 1 else broken[#broken + 1] = 'cliente: ' .. tostring(err) end end)
        c:connect()
        c:setTimeout(1000, 40000, 60000)
        return c
    end
    -- (con más paciencia que el juego: con esta red ENet corta a veces por su cuenta a los 10 s, igual con cifrado que sin él, y
    -- aquí se mira que la CUENTA de los paquetes aguanta)
    server:on('connect', function(_, cl) cl.connection:timeout(1000, 40000, 60000) end)
    local many = {}
    for i = 1, 16 do many[i] = client() end
    local t0 = now()
    while now() - t0 < 10 and open + fell < #many do step(); for _, c in ipairs(many) do c:update() end; love.timer.sleep(0.001) end
    check('mala_red', open >= #many - 2 and #broken == 0, ('16 saludos con el 10 %% perdido y ~120 ms: %d abiertos (el más lento, %.1f s), %d no llegaron a tiempo'):format(open, slow / 1000, fell))
    for i = 2, #many do many[i]:disconnectNow() end
    local a = many[1]
    if a.link.state ~= 'open' then a = many[2] and client(); local t = now(); while now() - t < 6 and a.link.state == 'hello' do step(); a:update(); love.timer.sleep(0.001) end end
    local sentR, gotR, sentU, gotU, order, lastR, lastU = 0, 0, 0, 0, true, 0, 0
    a:on('r', function(d) gotR = gotR + 1; order = order and d.n == gotR end)
    a:on('u', function() gotU = gotU + 1 end)
    t0 = now()
    while now() - t0 < 40 do
        local t = now() - t0
        cut = t > 3 and t < 7.5
        if t < 11 and t - lastU > 1 / 30 then lastU, sentU = t, sentU + 1; a:setSendChannel(1); a:setSendMode('unreliable'); a:send('u', { n = sentU, pad = data(sentU % 9 == 0 and 1500 or 40) }) end
        if t < 11 and t - lastR > 0.25 then lastR, sentR = t, sentR + 1; a:send('r', { n = sentR, pad = data(sentR % 9 == 0 and 3000 or 30) }) end
        if t > 11 and gotR == sentR then break end
        step(); a:update(); love.timer.sleep(0.001)
    end
    check('mala_red', holes > 2 and lost > 100 and gotU > 0 and gotU < sentU, ('se perdieron de verdad: %d paquetes tirados, %d huecos en la cuenta del estado, %d de %d de vuelta'):format(lost, holes, gotU, sentU))
    check('mala_red', #broken == 0 and a.link.state == 'open' and gotR == sentR and order,
        ('con un corte de 4,5 s: sigue abierta, los %d fiables llegan todos y en orden (%d), ninguna alarma falsa%s'):format(sentR, gotR, broken[1] and ': ' .. broken[1] or ''))
    a:disconnectNow(); server:update(); server:destroy()
end)

-- El cliente de verdad (NetworkClient) contra servidores que no son lo que espera
case('abierto', function()
    local sock, bitser, P = require 'libs/sock', require 'libs/bitser', require 'src/network/Protocol'
    local SK, Lang, now = require 'src/network/secure/ServerKeys', require 'src/core/Lang', love.timer.getTime
    local NC = require 'src/network/NetworkClient'
    devKey()
    local port = 24000 + love.math.random(0, 900)
    -- (con `mode`: 'viejo' no conoce el saludo, 'impostor' tiene otra clave, 'mudo' no contesta a nada, 'corta' cambia un paquete)
    local function try(mode, strict, keys, secs)
        port = port + 1
        local server = sock.newServer('127.0.0.1', port, 8, P.CHANNELS)
        server:setSerialization(bitser.dumps, bitser.loads)
        if mode == 'impostor' then server.linkFactory = function() return SecureLink.server({ newKey() }) end end
        if mode == 'bueno' or mode == 'corta' or mode == 'mudo' then server.linkFactory = function() return SecureLink.server({ DEV }) end end
        local r = { hello = 0, plain = 0 }
        server:on('hello', function(d, cl)
            r.hello = r.hello + 1
            if not cl.link then r.plain = r.plain + 1 end
            if mode ~= 'mudo' then cl:send('login_success', { id = 'x', name = d.name }) end
            if mode == 'corta' then local p = cl.link:seal(cl:__pack('room_list', {}), 0); cl.connection:send(flip(p, #p), 0, 'reliable') end
        end)
        SK.forHost = function() return keys end
        SecureLink.STRICT = strict
        NC:on('login_success', function() r.t = r.t or now() - r.t0 end)
        NC:on('connection_lost', function(d) r.lost, r.t = d.msg, now() - r.t0 end)
        r.t0 = now()
        local last = r.t0
        NC:connect('127.0.0.1', port, 'Prueba')
        while now() - r.t0 < secs and not r.lost and not (r.t and (mode ~= 'corta')) do server:update(); local n = now(); NC:update(n - last); last = n; love.timer.sleep(0.002) end
        r.secure, r.why, r.line = NC:isSecure(), NC.insecureWhy, NC:secureLine()
        NC:disconnect(); NC:update(0); server:update(); server:destroy()
        return r
    end
    local forHost, D = SK.forHost, { DEV.public }
    local r = try('bueno', false, D, 8)
    check('abierto', r.secure and r.hello == 1 and r.plain == 0 and tostring(r.line):match('^SEC %d+ ms · [%d.]+ ms/s$'), ('un servidor de los nuestros: cifrada, "%s"'):format(tostring(r.line)))
    r = try('viejo', false, D, 9)
    check('abierto', not r.secure and not r.lost and r.plain == 1 and r.t and r.t > 4.8 and r.t < 6.5 and r.why == 'timeout' and r.line == 'SEC no',
        ('un servidor que no sabe saludar: a los %.1f s sigue sin cifrar (%s)'):format(r.t or -1, tostring(r.why)))
    r = try('viejo', true, D, 9)
    check('abierto', r.lost == Lang('err.insecure') and r.hello == 0 and r.t > 5.5 and r.t < 7.5, ('...y con STRICT no: a los %.1f s, "%s"'):format(r.t or -1, tostring(r.lost)))
    r = try('impostor', false, D, 9)
    check('abierto', r.lost == Lang('err.server_key') and r.hello == 0, ('un impostor: nunca se sigue, ni sin STRICT: "%s"'):format(tostring(r.lost)))
    r = try('bueno', false, {}, 9)
    check('abierto', not r.secure and r.plain == 1 and r.t and r.t < 1 and r.why == 'no_key', ('sin ninguna clave que aceptar: enseguida y sin cifrar (%s)'):format(tostring(r.why)))
    r = try('bueno', true, {}, 9)
    check('abierto', r.lost == Lang('err.insecure') and r.hello == 0, '...y con STRICT no')
    r = try('corta', false, D, 9)
    check('abierto', r.lost == Lang('err.insecure') and r.plain == 0, ('alguien toca un paquete a media partida: se corta y no sigue sin cifrar: "%s"'):format(tostring(r.lost)))
    r = try('mudo', false, D, 9)
    check('abierto', r.lost == Lang('err.connect_timeout') and r.t < 8, ('un servidor que no contesta a nada: a los %.1f s, "%s"'):format(r.t or -1, tostring(r.lost)))
    SK.forHost, SecureLink.STRICT = forHost, false
end)

-- La llave del servidor (server/srv/secure.lua): quién la hace, quién la lee, y que no salga nunca por ningún sitio
case('llave', function()
    package.path = 'server/?.lua;' .. package.path
    local Secure, SK = require 'srv.secure', require 'src/network/secure/ServerKeys'
    local X = require 'src/network/secure/X25519'
    local dir = os.tmpname(); os.remove(dir)
    local path = dir .. '/uno/dos.key'
    local function sh(cmd) local f = io.popen(cmd .. ' 2>&1'); local s = f:read('*a'); f:close(); return s end
    local function read(p) local f = io.open(p, 'r'); local s = f and f:read('*a'); if f then f:close() end; return s end
    -- hacerla: permisos solo para su dueño, y no pisa una que ya esté
    local public, err = Secure.genkey(path)
    local file = read(path) or ''
    local secret = file:match('%f[%x](' .. ('%x'):rep(64) .. ')%f[%X]')
    check('llave', secret and public == show(X.base(hex(secret))) and sh('ls -l ' .. path):match('^%-rw%-%-%-%-%-%-%-') ~= nil, 'se hace, con permisos 600, y devuelve la pública')
    local again, why = Secure.genkey(path)
    check('llave', again == nil and why ~= nil and read(path) == file, 'no pisa una que ya está: ' .. tostring(why))
    os.execute(': > ' .. dir .. '/vacia.key')
    check('llave', Secure.genkey(dir .. '/vacia.key') ~= nil and #(read(dir .. '/vacia.key') or '') > 64, 'una vacía (se cortó a medias) sí se hace')
    check('llave', Secure.genkey('/dev/null/no/puede.key') == nil, 'donde no se puede: nil, sin error')
    -- quién usa cuál (`env`: las variables de entorno)
    local function load(env, headless, port) return Secure.keys({ root = '.', headless = headless, port = port, env = function(n) return env[n] end }) end
    local main, spare = SK.MAIN, SK.SPARE
    SK.MAIN, SK.SPARE = hex(public), nil
    local k, e = load({ HOME = dir .. '/nadie' }, true, 22122)
    check('llave', k == nil and tostring(e):find('server_key', 1, true) ~= nil, 'el de verdad sin llave no arranca, y dice cómo se hace: ' .. tostring(e))
    k, e = load({ HOME = dir .. '/nadie', FM_SERVER = 'localhost' }, true, 22122)
    check('llave', k and k[1].public == SK.DEV and X.base(k[1].secret) == SK.DEV, 'en las pruebas (FM_SERVER), la de pruebas')
    k = load({ HOME = dir .. '/nadie', FM_PORT = '22250' }, true, 22250)
    check('llave', k and k[1].public == SK.DEV, '...y en otro puerto (FM_PORT)')
    k = load({ HOME = dir .. '/nadie' }, false, 22122)
    check('llave', k and k[1].public == SK.DEV, '...y con ventana (en casa)')
    k, e = load({ FM_SERVER_KEY = path }, true, 22122)
    check('llave', k and k[1].public == hex(public) and k[1].secret == hex(secret), 'el de verdad con la suya: arranca con ella')
    SK.MAIN = newKey().public
    k, e = load({ FM_SERVER_KEY = path }, true, 22122)
    check('llave', k == nil and e ~= nil, 'con una que el juego no acepta no arranca: ' .. tostring(e))
    SK.SPARE = hex(public)
    k = load({ FM_SERVER_KEY = path }, true, 22122)
    check('llave', k ~= nil, '...y con la de repuesto, sí')
    SK.MAIN, SK.SPARE = main, spare
    local bad = dir .. '/mala.key'
    local f = io.open(bad, 'w'); f:write('esto no es una llave\n'); f:close()
    k, e = load({ FM_SERVER_KEY = bad }, true, 22122)
    check('llave', k == nil and e ~= nil, 'un archivo que no es una llave: no arranca: ' .. tostring(e))
    -- los programas de verdad: `--genkey` y `--pubkey` solo dicen la pública; el servidor sin llave se va y no ocupa el puerto
    local CLEAN = 'env -u FM_PORT -u FM_SERVER -u FM_SERVER_KEY -u FM_TEST_SLOT '
    local out1 = sh(CLEAN .. 'timeout 20 love server --genkey ' .. dir .. '/tres.key; echo rc=$?')
    local sec3 = (read(dir .. '/tres.key') or ''):match('%f[%x](' .. ('%x'):rep(64) .. ')%f[%X]')
    local pub3 = sec3 and show(X.base(hex(sec3)))
    local out2 = sh(CLEAN .. 'timeout 20 love server --pubkey ' .. dir .. '/tres.key; echo rc=$?')
    local out3 = sh(CLEAN .. 'HOME=' .. dir .. '/nadie timeout 20 love server --headless; echo rc=$?')
    local out4 = sh(CLEAN .. 'FM_SERVER_KEY=' .. dir .. '/tres.key timeout 20 love server --headless; echo rc=$?')
    check('llave', pub3 and out1:find('publica ' .. pub3, 1, true) and out1:find('rc=0') and out2:find('publica ' .. pub3, 1, true) and out2:find('rc=0'), '--genkey y --pubkey dicen la pública')
    check('llave', out3:find('rc=1') and out3:find('server_key.sh', 1, true) and not out3:find('rc=124'), 'love server --headless sin llave: se va solo y dice qué hacer')
    check('llave', out4:find('rc=1') and not out4:find('rc=124'), '...y con una que el juego no conoce, también')
    local all = out1 .. out2 .. out3 .. out4
    check('llave', sec3 and not all:lower():find(sec3, 1, true) and not all:find(hex(sec3), 1, true), 'la secreta no sale por ningún sitio')
    for _, p in ipairs({ '/uno/dos.key', '/tres.key', '/mala.key', '/vacia.key', '/uno', '' }) do os.remove(dir .. p) end
end)

-- Los guiones de la llave y del despliegue, sin salir de aquí: `ssh`, `systemctl`, `ss` y `sleep` son de mentira (en PATH)
case('guiones', function()
    package.path = 'server/?.lua;' .. package.path
    local d = os.tmpname(); os.remove(d)
    local function sh(cmd) local f = io.popen(cmd .. ' 2>&1'); local s = f:read('*a'); f:close(); return s end
    local function read(p) local f = io.open(p, 'r'); local s = f and f:read('*a'); if f then f:close() end; return s end
    local function put(p, s, exe) local f = assert(io.open(p, 'w')); f:write(s); f:close(); if exe then os.execute('chmod +x ' .. p) end end
    os.execute(('mkdir -p %s/bin %s/srv %s/mac %s/repo/src/network/secure'):format(d, d, d, d))
    -- (ssh: se come las opciones y el nombre, y ejecuta lo demás con la casa del "servidor")
    put(d .. '/bin/ssh', ('#!/bin/bash\nwhile [ $# -gt 0 ]; do case "$1" in -o) shift 2;; -*) shift;; *) shift; break;; esac; done\nexport HOME=%s/srv; cd; exec bash -c "$*"\n'):format(d), true)
    put(d .. '/bin/systemctl', ('#!/bin/bash\necho "$@" >> %s/systemctl.log\n'):format(d), true)
    put(d .. '/bin/ss', '#!/bin/bash\necho "UNCONN 0 0 *:22122 *:*"\n', true)
    put(d .. '/bin/sleep', '#!/bin/bash\n', true)
    put(d .. '/clave', 'una clave de prueba\n')
    local env = ('env -u FM_PORT -u FM_SERVER -u FM_SERVER_KEY -u FM_TEST_SLOT -u SSH_AUTH_SOCK HOME=%s/mac PATH=%s/bin:"$PATH" FM_SSH_HOST=mentira FM_SSH_PASSFILE=/no '):format(d, d)
    -- server_key.sh: las dos llaves, la copia cifrada y las públicas en ServerKeys.lua (aquí, en una copia)
    local keysFile = d .. '/repo/ServerKeys.lua'
    local src = read('src/network/secure/ServerKeys.lua'):gsub('MAIN  = [^\n]*', 'MAIN  = nil,', 1):gsub('SPARE = [^\n]*', 'SPARE = nil,', 1)
    put(keysFile, src)
    local cmd = 'echo s | ' .. env .. 'FM_KEY_PASSFILE=' .. d .. '/clave FM_KEYS_FILE=' .. keysFile .. ' tools/server_key.sh; echo rc=$?'
    local out = sh(cmd)
    local main, spare = read(d .. '/srv/.config/flappy-server/noise.key') or '', read(d .. '/mac/.config/flappy-server/spare.key') or ''
    local HEX = '%f[%x](' .. ('%x'):rep(64) .. ')%f[%X]'
    local m, s = main:match(HEX), spare:match(HEX)
    local X = require 'src/network/secure/X25519'
    local got = read(keysFile)
    check('guiones', out:find('rc=0') and m and s and got:find("MAIN  = hex('" .. show(X.base(hex(m or ''))) .. "')", 1, true) and got:find("SPARE = hex('" .. show(X.base(hex(s or ''))) .. "')", 1, true),
        'server_key.sh: la del servidor allí, la de repuesto aquí, y las públicas en ServerKeys.lua' .. (out:find('rc=0') and '' or ': ' .. out:sub(-300)))
    local enc = d .. '/mac/.config/flappy-server/main.key.enc'
    local back = sh(('openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 -pass file:%s/clave -in %s'):format(d, enc))
    check('guiones', back == main and #main > 64 and not (read(enc) or ''):find(m or 'x', 1, true), 'la copia de la del servidor, cifrada, y se recupera')
    check('guiones', out:find('comprobada', 1, true) ~= nil, '...y comprobada: abrirla da la misma llave')
    local perms = sh('ls -l ' .. enc .. ' ' .. d .. '/mac/.config/flappy-server/spare.key ' .. d .. '/srv/.config/flappy-server/noise.key')
    check('guiones', select(2, perms:gsub('%-rw%-%-%-%-%-%-%-', '')) == 3, 'las tres, con permisos 600')
    local out2 = sh(cmd)
    check('guiones', out2:find('rc=0') and read(d .. '/srv/.config/flappy-server/noise.key') == main and read(keysFile) == got, 'otra vez: no cambia nada')
    check('guiones', m and s and not (out .. out2):find(m, 1, true) and not (out .. out2):find(s, 1, true), 'ninguna secreta sale en la pantalla')
    check('guiones', not sh('ls ' .. d .. '/srv'):find('fm_key'), 'no deja restos en el servidor')
    -- deploy_server.sh: mira la llave ANTES de parar nada. (el "servidor": un repo que apunta a este, con lo que hay ahora)
    os.execute(('(cd %s/repo && git init -q . && mkdir -p server tools src/network && rm -rf src/network/secure) >/dev/null 2>&1'):format(d))
    local root = sh('pwd'):gsub('%s+$', '')
    os.execute(('cp -R %s/server/main.lua %s/server/conf.lua %s/server/srv %s/repo/server/ && cp -R %s/src/network/secure %s/repo/src/network/ && cp %s/repo/ServerKeys.lua %s/repo/src/network/secure/ServerKeys.lua'):format(root, root, root, d, root, d, d, d))
    os.execute(('(cd %s/repo && git checkout -q -b master 2>/dev/null; git add server src && git -c user.name=x -c user.email=x@x commit -qm x && git clone -q . ../srv/FlappyMonsterOnLain) >/dev/null 2>&1'):format(d))
    local allow = 'FM_ALLOW_LUA=1 '                              -- (aquí no hay libsodium)
    local function deploy() os.remove(d .. '/systemctl.log'); local o = sh(env .. allow .. 'tools/deploy_server.sh; echo rc=$?'); return o, (read(d .. '/systemctl.log') or ''):find('stop') ~= nil end
    local o1, stop1 = deploy()
    check('guiones', stop1 and o1:find('llave: MAIN', 1, true), 'deploy_server.sh con la llave puesta: sigue' .. (stop1 and '' or ': ' .. o1:sub(-300)))
    if not require('srv.secure').native() then
        allow = ''
        local o0, stop0 = deploy()
        check('guiones', not stop0 and o0:find('rc=1') and o0:find('libsodium', 1, true), '...sin libsodium en el servidor: no para el servicio, y dice qué instalar')
        allow = 'FM_ALLOW_LUA=1 '
    end
    os.rename(d .. '/srv/.config/flappy-server/noise.key', d .. '/srv/guardada')
    local o2, stop2 = deploy()
    check('guiones', not stop2 and o2:find('rc=1') and o2:find('server_key.sh', 1, true), '...sin llave: no para el servicio, y lo dice')
    os.execute('mkdir -p ' .. d .. '/srv/.config/flappy-server')
    put(d .. '/srv/.config/flappy-server/noise.key', ('ab'):rep(32) .. '\n')
    local o3, stop3 = deploy()
    check('guiones', not stop3 and o3:find('rc=1'), '...con otra llave: tampoco')
    check('guiones', not (o1 .. o2 .. o3):find(m or 'x', 1, true) and not (o1 .. o2 .. o3):find(('ab'):rep(32), 1, true), 'ni aquí sale la secreta')
    if d:match('^/tmp/lua_%w+$') or d:match('^/var/') then os.execute('rm -rf ' .. d) end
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
