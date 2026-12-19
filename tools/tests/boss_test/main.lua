-- tools/tests/boss_test — la PRUEBA DE EQUILIBRIO DE JEFES (love . --bosstest: src/story/BossTest.lua) y su grabación
-- (src/core/BossRecorder.lua), sin una persona: arranca como `--bosstest <LEVEL> easy` y recorre los caminos de un intento
--   1 (fácil)   un bot pelea un rato; luego el jefe recibe golpes hasta caer → 'win' y pasa a Normal
--   2 (normal)  el jugador pierde todas las vidas → la pantalla de Game Over → 'gameover' y pasa a Difícil
--   3 (difícil) PAUSA 1 s (el reloj de la grabación no avanza) y F8 → 'skipped'
--   4 (extremo) F8 → 'skipped'
--   5 (xtra)    el jugador recibe golpes: el director de ayudas debe decidir y tirar comida; F9 → 'skipped_boss' y el
--               siguiente intento es el SIGUIENTE jefe en fácil
--   6           F8 y se cierra (love.quit → nada a medias)
-- Al final lee session.json y cada .jsonl.gz y comprueba lo que debe haber. Línea final "boss_test OK" o "FALLA …".
--   tools/tests/run.sh boss_test LEVEL=assets/levels/cala_resaca.json
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
local LEVEL = os.getenv('LEVEL') or 'reino_gummy'
LEVEL = LEVEL:match('([^/]+)$'):gsub('%.json$', '')
arg = { '--bosstest', LEVEL, 'easy' }
love.filesystem.load('game_main.lua')()
local gameLoad, gameUpdate, gameKey, gameQuit = love.load, love.update, love.keypressed, love.quit
local P = require 'src/network/Protocol'
local stub = P.newInputStub()
local fails = {}
local function fail(m) fails[#fails + 1] = m; print('FALLA ' .. m) end

-- borrar las sesiones de antes (carpeta de guardado del arnés)
local function rmrf(p)
    local info = love.filesystem.getInfo(p)
    if not info then return end
    if info.type == 'directory' then for _, f in ipairs(love.filesystem.getDirectoryItems(p)) do rmrf(p .. '/' .. f) end end
    love.filesystem.remove(p)
end

local t, phaseT, attempt, done = 0, 0, 0, false
local last = {}
local BossTest = require 'src/story/BossTest'
local Difficulty = require 'src/core/Difficulty'
BossTest.FIXED_ORDER = true            -- (las dificultades en orden: el arnés espera fácil → xtra; el juego las desordena)
local BossRecorder = require 'src/core/BossRecorder'
local sessionDir

function love.load(a)
    rmrf('bosstest')
    gameLoad(a)
    love.audio.setVolume(0)
end

local function st() return gameLoad and gStateMachine:_top() end
local function bossOf(s)
    for _, e in ipairs((s and s.enemies) or {}) do if e.def and e.def.boss and e.alive then return e end end
end

local function check()
    -- la sesión
    local dirs = love.filesystem.getDirectoryItems('bosstest')
    if #dirs ~= 1 then fail('sesiones: ' .. #dirs); return end
    sessionDir = 'bosstest/' .. dirs[1]
    local raw = love.filesystem.read(sessionDir .. '/session.json') or ''
    local json = require 'libs/json'
    local ok, S = pcall(json.decode, raw)
    if not ok then fail('session.json no se lee: ' .. tostring(S)); return end
    local want = { 'win', 'gameover', 'skipped', 'skipped', 'skipped_boss', 'skipped' }
    local wantDiff = { 'easy', 'normal', 'hard', 'extreme', 'xtra', 'easy' }
    print(('plan: %d intentos'):format(#S.plan))
    -- (sin FIXED_ORDER: las dificultades de cada jefe salen desordenadas, las cinco, con su rank 1-5 — D2 —)
    BossTest.FIXED_ORDER = false
    local shuffled = BossTest.plan(nil, nil, 12345)
    BossTest.FIXED_ORDER = true
    local per, moved = {}, false
    for _, p in ipairs(shuffled) do
        per[p.file] = per[p.file] or {}
        per[p.file][#per[p.file] + 1] = p
    end
    local fives = true
    for _, list in pairs(per) do
        local seen = {}
        for k, p in ipairs(list) do
            seen[p.diff] = true
            if p.rank ~= k then fives = false end
            if p.diff ~= Difficulty.ORDER[k] then moved = true end
        end
        local n = 0
        for _ in pairs(seen) do n = n + 1 end
        if n ~= 5 or #list ~= 5 then fives = false end
    end
    if not (fives and moved) then fail('el plan desordenado: cinco dificultades por jefe con rank=' .. tostring(fives) .. ', desordenadas=' .. tostring(moved)) end
    if not S.codeVersion or S.plan[1].rank ~= 1 then fail('session.json sin codeVersion o sin rank') end
    for i, w in ipairs(want) do
        local r = S.results[i]
        if not r then fail('falta el resultado ' .. i)
        else
            print(('  %d  %-24s %-8s %-13s t=%-6s golpes al jefe %d, recibidos %d, muertes %d, comida %d, tiradas %s'):format(
                r.n, r.file, r.diff, r.summary.outcome, tostring(r.summary.gameT), r.summary.bossHits, r.summary.playerHits,
                r.summary.deaths, r.summary.food, json.encode(r.summary.drops)))
            if r.summary.outcome ~= w then fail(('intento %d: %s, se esperaba %s'):format(i, r.summary.outcome, w)) end
            if r.diff ~= wantDiff[i] then fail(('intento %d: dificultad %s, se esperaba %s'):format(i, r.diff, wantDiff[i])) end
            if i <= 5 and r.file ~= LEVEL .. '.json' then fail('intento ' .. i .. ' en ' .. r.file) end
            if i == 6 and r.file == LEVEL .. '.json' then fail('F9 no pasó al jefe siguiente') end
        end
    end
    -- cada archivo
    for i, r in ipairs(S.results) do
        if i > #want then break end              -- (el 7.º: cerrado nada más empezar, vacío)
        local gz = love.filesystem.read(sessionDir .. '/' .. r.data)
        if not gz then fail('falta ' .. r.data)
        else
            local txt = love.data.decompress('string', 'gzip', gz)
            local kinds, n, bad, pauseT, resumeT = {}, 0, 0, nil, nil
            for line in txt:gmatch('[^\n]+') do
                n = n + 1
                local okl, rec = pcall(json.decode, line)
                if not okl then bad = bad + 1
                else
                    kinds[rec.ev] = (kinds[rec.ev] or 0) + 1
                    if rec.ev == 'pause' then pauseT = rec.t end
                    if rec.ev == 'resume' then resumeT = rec.t end
                end
            end
            local ks = {}
            for k, c in pairs(kinds) do ks[#ks + 1] = k .. '=' .. c end
            table.sort(ks)
            print(('  %s: %d líneas (%d KB comprimido) %s'):format(r.data, n, math.floor(#gz / 1024), table.concat(ks, ' ')))
            if bad > 0 then fail(r.data .. ': ' .. bad .. ' líneas que no son JSON') end
            for _, k in ipairs({ 'meta', 'attach', 'p', 'z', 'full', 'end' }) do
                if not kinds[k] then fail(r.data .. ': sin ' .. k) end
            end
            if i == 1 then
                for _, k in ipairs({ 'b', 'bhit', 'zone', 'st', 'in' }) do if not kinds[k] then fail('intento 1: sin ' .. k) end end
            end
            if i == 2 and not (kinds.death and kinds.death >= 1) then fail('intento 2: sin muertes') end
            if i == 3 then
                if not (pauseT and resumeT) then fail('intento 3: sin pausa / reanudar')
                elseif resumeT - pauseT > 0.05 then fail(('intento 3: la pausa grabó %.2f s'):format(resumeT - pauseT)) end
            end
            if i == 5 then
                if not kinds.phit then fail('intento 5: sin golpes al jugador') end
                if not kinds.need then fail('intento 5: el director de ayudas no decidió nada') end
                if not kinds.drop then fail('intento 5: el director de ayudas no tiró nada') end
                if not (r.summary.drops and (r.summary.drops.food or 0) >= 1) then fail('intento 5: el resumen no cuenta la comida tirada') end
            end
        end
    end
end

function love.update(dt)
    if done then return end
    t, phaseT = t + dt, phaseT + dt
    local s = st()
    -- ¿empezó otro intento?
    local rec = BossRecorder.current
    if rec and rec ~= last.rec then
        last.rec, attempt, phaseT, last.hurtN, last.killed, last.paused = rec, attempt + 1, 0, 0, nil, nil
        print(('[%5.1f] intento %d'):format(t, attempt))
    end
    -- un bot sencillo: se acerca al jefe y salta
    local inp = stub.state
    inp.left, inp.right, inp.jump, inp.jump_pressed = false, false, false, false
    local boss = s and s.player and bossOf(s)
    if boss and s.player then
        local d = boss.x - s.player.x
        if math.abs(d) > 3 * TILE_PX then inp.right, inp.left = d > 0, d < 0 end
        if math.floor(t * 2) % 3 == 0 then inp.jump = true; inp.jump_pressed = math.floor(t * 20) % 10 == 0 end
    end
    Input = setmetatable({ pressed = stub.pressed, down = stub.down }, { __index = package.loaded['input'] })
    gameUpdate(dt)
    s = st()
    local pa = s and s.player
    local fighting = boss and boss.zone and boss.zone.state == 'fight'
    if attempt == 1 and fighting and phaseT > 10 and boss.alive and boss.hp > 0 and boss.inv <= 0 then
        boss.hp = math.min(boss.hp, 1)
        local inv0 = boss.isVulnerable
        boss.isVulnerable = function() return true end
        boss:damage(1, 'stomp')
        boss.isVulnerable = inv0
    elseif attempt == 2 and fighting and phaseT > 4 and pa and not pa.dying and not s.dead then
        pa.invT = 0
        pa:die(nil, true)
    elseif attempt == 2 and s and s.dead and s.deadTimer > 1 and s.onGameOver then
        s.onGameOver()
    elseif attempt == 3 and fighting and phaseT > 3 and not last.paused then
        last.paused = true
        gStateMachine:push('pause')
        last.pauseAt = t
    elseif attempt == 3 and last.paused == true and t - last.pauseAt > 1 then
        last.paused = 'done'
        gStateMachine:pop()
        last.f8At = t + 0.5
    elseif attempt == 3 and last.f8At and t > last.f8At then
        last.f8At = nil
        love.keypressed('f8')
    elseif attempt == 4 and phaseT > 1 then
        love.keypressed('f8')
    elseif attempt == 5 and fighting and pa and not pa.dying then
        -- (dos golpes seguidos, sin esperar a la invulnerabilidad: vida baja y "le cuesta" → el director tira comida)
        if phaseT > 3 and last.hurtN < 6 and pa.hp > 1 and (not last.hurtAt or t - last.hurtAt > 0.3) then
            last.hurtN, last.hurtAt = last.hurtN + 1, t
            pa.invT = 0
            pa:hurt(1, require('src/player/DamageSource').of(boss, 'body'))
        end
        if phaseT > 12 then love.keypressed('f9') end
    elseif attempt == 6 and phaseT > 1 then
        love.keypressed('f8')
        love.quit()
        done = true
        check()
        print(#fails == 0 and 'boss_test OK' or ('FALLA boss_test: ' .. #fails .. ' problemas'))
        love.event.quit(#fails == 0 and 0 or 1)
    end
    if t > 400 then fail('tiempo agotado en el intento ' .. attempt); done = true; love.event.quit(1) end
end
