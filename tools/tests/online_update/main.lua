-- tools/tests/online_update — la DESCARGA de una actualización de verdad contra el servidor LOCAL (run.sh lo arranca;
-- él publica la versión del repo en server/published): el Updater del juego pide el manifiesto, compara, baja por
-- trozos lo que cambia, comprueba el SHA-256 de cada archivo y lo instala en update/slots/<versión>/.
--  · los archivos que este arnés no tiene (game.lua, version.txt) se bajan;
--  · además se fuerza a bajar los BIG archivos más grandes (como si hubieran cambiado), para pasar por el límite de
--    ancho de banda del servidor (2 MB/s por cliente): tiene que acabar, y no más rápido que el límite;
--  · cada archivo bajado tiene el hash del manifiesto; lo que no cambia se copia.
--
--  · todo eso va CIFRADO (`cifrada`); después, contra el mismo servidor o contra uno de mentira en el arnés:
--    `vieja` un juego sin cifrar baja lo mismo · `impostor` otro servidor, con otra clave y código cambiado: no se baja ni se
--    escribe nada · `cortada` la conexión se rompe a medias: no se instala nada y el siguiente arranque lo consigue ·
--    `sin_red` sin servidor, al título en el tiempo de siempre
--
--   tools/tests/run.sh online_update            (BIG=6 por defecto; ONLY=1: solo la descarga · OPEN=1: sin cifrar · NOJIT=1: como una Switch)
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
local fs = love.filesystem
local Updater = require 'src/update/Updater'
local SK = require 'src/network/secure/ServerKeys'
if os.getenv('NOJIT') and jit then jit.off() end
local forHost = SK.forHost
if os.getenv('OPEN') then SK.forHost = function() return {} end end

local fails = 0
local function check(name, ok, msg)
    print(('%-10s %s  %s'):format(name, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

local function wipe(path)
    local info = fs.getInfo(path)
    if not info then return end
    if info.type == 'directory' then for _, it in ipairs(fs.getDirectoryItems(path)) do wipe(path .. '/' .. it) end end
    fs.remove(path)
end

local BIG = tonumber(os.getenv('BIG')) or 6
local u, t, tries, forced, dlStart, dlEnd = nil, 0, 0, {}, nil, nil
local rest, wasSecure, busy = nil, nil, 0

function love.load()
    wipe('update')
end

local function finish()
    print(fails == 0 and 'TODO OK' or (fails .. ' FALLOS'))
    wipe('update')
    love.event.quit(fails == 0 and 0 or 1)
end

-- ── Los demás casos (corrutina: cada `yield`, un cuadro) ─────────────────────
local function sha(d) return love.data.encode('string', 'hex', love.data.hash('sha256', d)) end
local function follow(up, secs, server, onStep)
    local t0, last = love.timer.getTime(), love.timer.getTime()
    while love.timer.getTime() - t0 < secs do
        local now = love.timer.getTime()
        if server then server:update() end
        local s = up:update(now - last); last = now
        if onStep then onStep(up, s) end
        if s == 'done' or s == 'failed' or s == 'uptodate' then break end
        coroutine.yield()
    end
    return up.status, love.timer.getTime() - t0
end
-- Un servidor de mentira que publica `files` = { [ruta] = contenido } y contesta igual cifrado que sin cifrar
local PORT0 = 25000 + love.math.random(0, 900)
local function fakeServer(keys, files, onGet)
    local sock, bitser, P = require 'libs/sock', require 'libs/bitser', require 'src/network/Protocol'
    PORT0 = PORT0 + 1
    local sv = sock.newServer('127.0.0.1', PORT0, 8, P.CHANNELS)
    sv:setSerialization(bitser.dumps, bitser.loads)
    sv.maxPacketSize = 200000
    sv.linkFactory = function() return require('src/network/secure/SecureLink').server(keys) end
    sv.manifests, sv.gets = 0, 0
    sv:on('upd_manifest', function(_, cl)
        sv.manifests = sv.manifests + 1
        local list = {}
        for p, d in pairs(files) do list[#list + 1] = { p, #d, sha(d) } end
        cl:send('upd_manifest', { version = '99.0.0', files = list })
    end)
    sv:on('upd_get', function(d, cl)
        sv.gets = sv.gets + 1
        if onGet and onGet(sv, d, cl) then return end
        cl:send('upd_chunk', { path = d.path, offset = d.offset, data = files[d.path]:sub(d.offset + 1, d.offset + Updater.CHUNK) })
    end)
    return sv
end
local function slots() return #fs.getDirectoryItems('update/slots') end
local function others()
    local DEVKEY = { secret = (io.open('tools/tests/secure_net/dev_key.txt'):read('*a'):match('%f[%x](' .. ('%x'):rep(64) .. ')%f[%X]')
        :gsub('%x%x', function(h) return string.char(tonumber(h, 16)) end)), public = SK.DEV }
    -- un juego viejo, sin cifrar
    wipe('update')
    SK.forHost = function() return {} end
    local up, link = Updater.new('localhost', tonumber(os.getenv('FM_PORT')) or 22122), false
    follow(up, 40, nil, function(x, s)
        link = link or (x.client and x.client.link ~= nil)
        if s == 'hashing' and not x._f then x._f = true; for i, f in ipairs(x.files) do if f.path:match('%.ogg$') then x.known[f.path] = 'cambiado'; break end end end
    end)
    local n, bad = 0, 0
    for _, f in ipairs(up.files or {}) do
        if f.download then n = n + 1; local d = fs.read('update/slots/' .. up.version .. '/' .. f.path); if not d or sha(d) ~= f.hash then bad = bad + 1 end end
    end
    check('vieja', up.status == 'done' and not link and n > 0 and bad == 0, ('sin cifrar: %s, %d archivos, %d mal'):format(up.status, n, bad))
    SK.forHost = forHost
    -- un impostor: otra clave, y código cambiado
    local X, R = require 'src/network/secure/X25519', require 'src/network/secure/Random'
    local sec = R.bytes(32)
    local evil = { ['game.lua'] = 'error("código cambiado")', ['version.txt'] = '99.0.0' }
    for _, k in ipairs({ { 'otra clave', { secret = sec, public = X.base(sec) } }, { 'dice que es la nuestra', { secret = sec, public = SK.DEV } } }) do
        wipe('update')
        local sv = fakeServer({ k[2] }, evil)
        up = Updater.new('127.0.0.1', PORT0)
        local s, secs = follow(up, 12, sv)
        check('impostor', s == 'failed' and up.err == 'server_key' and sv.manifests == 0 and sv.gets == 0 and slots() == 0,
            ('%s: %s (%s) en %.1f s; pedido: %d, escrito: %d'):format(k[1], s, tostring(up.err), secs, sv.manifests + sv.gets, slots()))
        sv:destroy()
    end
    -- se rompe a medias (alguien cambia un trozo), y el siguiente arranque
    wipe('update')
    local good = { ['game.lua'] = ('-- bueno\n'):rep(12000), ['version.txt'] = '99.0.0' }
    local cut = true
    local sv = fakeServer({ DEVKEY }, good, function(sv, d, cl)
        if not cut or sv.gets < 2 then return false end
        local p = cl.link:seal(cl:__pack('upd_chunk', { path = d.path, offset = d.offset, data = 'x' }), 0)
        cl.connection:send(p:sub(1, -2) .. string.char((p:byte(-1) + 1) % 256), 0, 'reliable')
        return true
    end)
    up = Updater.new('127.0.0.1', PORT0)
    local s = follow(up, 12, sv)
    local mf = fs.getInfo('update/slots/99.0.0/.manifest.lua') ~= nil
    local why = up.err
    cut = false
    local up2 = Updater.new('127.0.0.1', PORT0)
    local s2 = follow(up2, 12, sv)
    check('cortada', s == 'failed' and why == 'tampered' and not mf and s2 == 'done' and fs.read('update/slots/99.0.0/game.lua') == good['game.lua'],
        ('un trozo cambiado: %s (%s), instalada=%s; al volver a arrancar: %s'):format(s, tostring(why), tostring(mf), s2))
    -- un servidor que no sabe saludar (versión A): sigue sin cifrar y lo apunta
    sv.linkFactory = nil
    wipe('update')
    up = Updater.new('127.0.0.1', PORT0)
    local s3, secs3 = follow(up, 12, sv)
    local log = fs.read('update/boot.log') or ''
    check('sin_saludo', s3 == 'done' and secs3 < 8 and log:find('sin cifrar') ~= nil, ('%s en %.1f s; update/boot.log: "%s"'):format(s3, secs3, log:match('[^\n]*sin cifrar[^\n]*') or '-'))
    sv:destroy()
    -- sin servidor
    wipe('update')
    up = Updater.new('127.0.0.1', PORT0 + 50)
    local s4, secs4 = follow(up, 12)
    check('sin_red', s4 == 'failed' and secs4 < 6.5, ('%s en %.1f s (como siempre: 6)'):format(s4, secs4))
end

function love.update(dt)
    t = t + dt
    if rest then
        local ok, err = coroutine.resume(rest)
        if not ok then print('Error: ' .. tostring(err)); fails = fails + 1 end
        if coroutine.status(rest) == 'dead' then rest = nil; finish() end
        return
    end
    if t > 240 then check('descarga', false, 'no acabó en 240 s (estado ' .. tostring(u and u.status) .. ')'); return finish() end
    -- El servidor tarda en publicar (hashea el repo en un hilo): se reintenta hasta que tenga versión
    if not u or (u.status == 'failed' and not u.files) then
        if u and tries > 0 and u.err and not u.err:find('publicada') and not u.err:find('respuesta') then
            check('descarga', false, 'falló: ' .. tostring(u.err)); return finish()
        end
        if t < (nextTry or 0) then return end
        nextTry = t + 1
        u, tries = Updater.new('localhost', (tonumber(os.getenv('FM_PORT')) or 22122)), tries + 1
        return
    end
    local b0 = love.timer.getTime()
    local s = u:update(dt)
    if s == 'downloading' then busy = math.max(busy, love.timer.getTime() - b0); wasSecure = u.client and u.client.link and u.client.link.state == 'open' or false end
    -- Recién llegado el manifiesto: los BIG más grandes cuentan como cambiados (se bajarán)
    if s == 'hashing' and not u._forced then
        u._forced = true
        local list = {}
        for _, f in ipairs(u.files) do list[#list + 1] = f end
        table.sort(list, function(a, b) return a.size > b.size end)
        for i = 1, math.min(BIG, #list) do u.known[list[i].path] = 'cambiado'; forced[list[i].path] = list[i] end
    end
    if s == 'downloading' and not dlStart then dlStart = t end
    if (s == 'installing' or s == 'done') and dlStart and not dlEnd then dlEnd = t end
    -- (sin versión publicada todavía —el servidor aún hashea el repo, ~100 MB—: se reintenta arriba en el siguiente
    -- cuadro; antes este fallo cortaba la prueba en el mismo cuadro y el reintento no llegaba a hacerse nunca)
    if s == 'failed' and not u.files and u.err and (u.err:find('publicada') or u.err:find('respuesta')) then return end
    if s == 'failed' then check('descarga', false, 'falló: ' .. tostring(u.err)); return finish() end
    if s == 'done' then
        dlEnd = dlEnd or t
        local slot = 'update/slots/' .. u.version .. '/'
        local bad, got, nForced, copied = {}, 0, 0, 0
        for _, f in ipairs(u.files) do
            if f.download then
                local ok, data = pcall(fs.read, slot .. f.path)
                local h = ok and data and love.data.encode('string', 'hex', love.data.hash('sha256', data))
                if h ~= f.hash then bad[#bad + 1] = f.path else got = got + 1 end
                if forced[f.path] then nForced = nForced + 1 end
            elseif f.copy then copied = copied + 1 end
        end
        local mb, secs = u.bytesTotal / 1048576, math.max(0.01, dlEnd - dlStart)
        check('descarga', #bad == 0 and got > 0 and nForced == math.min(BIG, #u.files) and fs.getInfo(slot .. '.manifest.lua') ~= nil,
            ('versión %s: %d archivos bajados (%d forzados) y comprobados, %d mal%s; manifiesto guardado=%s'):format(
             u.version, got, nForced, #bad, #bad > 0 and (' (' .. bad[1] .. ')') or '', tostring(fs.getInfo(slot .. '.manifest.lua') ~= nil)))
        check('limite', mb / secs <= 2.6 and mb > 2,
            ('%.1f MB en %.1f s = %.2f MB/s (límite del servidor 2 MB/s por cliente); el peor cuadro, %.0f ms'):format(mb, secs, mb / secs, busy * 1000))
        check('cifrada', wasSecure == (os.getenv('OPEN') == nil), 'bajó por la conexión cifrada: ' .. tostring(wasSecure))
        if os.getenv('ONLY') then return finish() end
        rest = coroutine.create(others)
    end
end

function love.draw()
    love.graphics.print(('%s  %.1f / %.1f MB'):format(tostring(u and u.status), (u and u.bytesDone or 0) / 1048576,
        (u and u.bytesTotal or 0) / 1048576), 20, 20)
end
