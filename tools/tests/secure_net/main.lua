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
--   abierto     el cliente del juego contra un servidor que no sabe saludar (sigue sin cifrar a los 3 s; con STRICT, no), un
--               impostor (nunca) y un paquete tocado a media partida (se corta)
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
    check('abierto', not r.secure and not r.lost and r.plain == 1 and r.t and r.t > 2.8 and r.t < 4.5 and r.why == 'timeout' and r.line == 'SEC no',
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
