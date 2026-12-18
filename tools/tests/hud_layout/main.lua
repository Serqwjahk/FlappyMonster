-- tools/tests/hud_layout — EL HUD SIN PISARSE (0.5.204, docs/design/ux-round-2026-11.md «HUD layout pass»; el usuario:
-- la barra del jefe tapaba los puntos y el aviso de la muerte iba pegado a ellos). Con el juego real, escenas con TODO
-- el HUD a la vez — pelea de jefe (barra del jefe y la del jugador), vidas, linterna (nivel a oscuras), estrellas,
-- botón de pausa (ratón), el aviso de la muerte, ¡CORRE! de la persecución, ¡RESACA!, el HUD de Flappy y su bolsa —
-- se dibujan a 960, 1280 y 1600 de ancho; cada elemento apunta su rectángulo (src/ui/HudRects.lua) y ninguno puede
-- pisar a otro ni salirse de la pantalla. Capturas <save>/hud_<escena>_<ancho>.png.
-- Y la INTRO DE LA MENTE DEL ESPEJO (caso espejo_intro): estática, zoom, mirar a los lados, y luego el juego.
--   tools/tests/run.sh hud_layout
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
love.filesystem.load('game_main.lua')()
local gameLoad = love.load

local fails = 0
local function check(name, ok, msg)
    print(('%-14s %s  %s'):format(name, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

local WIDTHS = { 960, 1280, 1600 }

-- Un nivel en marcha, ya en la pelea del jefe (si tiene), sin tarjeta ni cuenta atrás
local function scene(level, o)
    o = o or {}
    gStateMachine:change('adventure', { level = 'assets/levels/' .. level .. '.json', returnTo = 'free_play',
                                         atBoss = o.boss, powerups = o.powerups })
    local st = gStateMachine:_top()
    if st.introScene then st.introScene:finish(); st.introScene = nil end
    st.card, st.startCd, st.startGoT = nil, nil, nil
    st.player.invT = 999
    if o.boss then
        for _ = 1, 1200 do
            st:update(1 / 60)
            local z = st.level.bossZones and st.level.bossZones[1]
            if z and z.state == 'fight' then break end
        end
        st.bossFightT = 5
    end
    st.player.hp = math.max(1, st.player.hpMax - 1)                  -- (le falta vida: se ve su barra)
    st.stats.starsTotal, st.stats.stars = 3, 1                      -- (las estrellas del nivel, arriba)
    st.deathCause, st.deathShowT = { kind = 'spikes' }, 0.5         -- (el aviso de la muerte, a la vista)
    if o.prep then o.prep(st) end
    return st
end

-- Dibuja la escena a cada ancho y mira los rectángulos
local function measure(name, st)
    local HudRects = require 'src/ui/HudRects'
    local W0 = WINDOW_W
    local bad, seen = {}, {}
    for _, w in ipairs(WIDTHS) do
        WINDOW_W = w
        local cv = love.graphics.newCanvas(w, WINDOW_H)
        love.graphics.setCanvas(cv); love.graphics.clear(0, 0, 0, 1)
        st:render()
        love.graphics.setCanvas()
        cv:newImageData():encode('png', ('hud_%s_%d.png'):format(name, w))
        local L = HudRects.list()
        for _, r in ipairs(L) do seen[r.name] = true end
        for i = 1, #L do
            local a = L[i]
            if a.x < 0 or a.y < 0 or a.x + a.w > w or a.y + a.h > WINDOW_H then
                bad[#bad + 1] = ('%d: %s fuera (%d,%d %dx%d)'):format(w, a.name, a.x, a.y, a.w, a.h)
            end
            for j = i + 1, #L do
                local b = L[j]
                if a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h then
                    bad[#bad + 1] = ('%d: %s pisa %s'):format(w, a.name, b.name)
                end
            end
        end
    end
    WINDOW_W = W0
    local names = {}
    for k in pairs(seen) do names[#names + 1] = k end
    table.sort(names)
    return bad, table.concat(names, ',')
end

local function case(name, level, o, want)
    local st = scene(level, o)
    local bad, names = measure(name, st)
    local missing = {}
    for _, n in ipairs(want or {}) do if not names:find(n, 1, true) then missing[#missing + 1] = n end end
    check(name, #bad == 0 and #missing == 0, ('[%s]%s: %s'):format(names, #missing > 0 and (' faltan ' .. table.concat(missing, ',')) or '',
        #bad == 0 and 'nada se pisa' or table.concat(bad, ' · ')))
end

function love.load(a)
    gameLoad(a)
    for _, cb in ipairs({ 'mousemoved', 'mousepressed', 'mousereleased', 'wheelmoved', 'touchpressed',
                          'touchmoved', 'touchreleased', 'focus' }) do love[cb] = function() end end
    love.audio.setVolume(0)
    Input.lastDevice = 'mouse'                                      -- (el botón de pausa a la vista)
    -- 1. pelea a oscuras: jefe, vida, vidas, linterna, estrellas, pausa, aviso de la muerte
    case('jefe_oscuro', 'gruta_del_farol', { boss = true }, { 'score', 'lives', 'light', 'collect', 'pause', 'boss', 'players', 'death' })
    -- 2. pelea normal (otra isla, otro jefe)
    case('jefe', 'reino_gummy', { boss = true }, { 'score', 'lives', 'collect', 'pause', 'boss', 'players', 'death' })
    -- 3. la persecución del Espejo: ¡CORRE! arriba
    case('corre', 'huida_del_espejo', { prep = function(st)
        local au = st.level.autoScroll
        if au then au.state = 'run' end
        st.level._chase, st.level._runAt = true, love.timer.getTime() - 2
    end }, { 'score', 'lives', 'collect', 'run', 'death' })
    -- 4. la resaca: ¡RESACA! bajo las barras de la pelea
    case('resaca', 'cala_resaca', { boss = true, prep = function(st)
        local f = (st.level.floods or {})[1]
        if f then f.alertAt, f.undertow = love.timer.getTime() - 1, 1 end
    end }, { 'score', 'boss', 'undertow' })
    -- 5. un nivel Flappy con su jefe: corazones, cargas y la bolsa de los power-ups
    case('flappy', 'valle_redcoptero', { boss = true, prep = function(st)
        st.powerups = st.powerups or { items = function() return { { id = 'shield', count = 2 } } end }
    end }, { 'score', 'flappy', 'bag', 'death' })
    -- 6. ACCESIBILIDAD: los símbolos para daltónicos sobre los bloques y activadores ON / OFF (captura hud_simbolos_*)
    require('src/core/Settings').cbSymbols = true
    case('simbolos', 'valle_soleado', { prep = function(st)
        local c0 = math.floor(st.player.x / TILE_PX) + 2
        local r0 = math.floor(st.player.y / TILE_PX) - 1
        local TT = require 'src/world/tiles/TileTypes'
        for i, n in ipairs({ 'switchblock_on', 'switchblock_on_x', 'switchblock_off', 'switchblock_off_x', 'switch_on', 'switch_off' }) do
            st.level:setTileRaw(c0 + i, r0, require('src/world/tiles/TileCodec').encode(TT.byName[n].id))
        end
        st.camX = math.max(0, (c0 + 3) * TILE_PX - WINDOW_W / 2)
        st.camY = math.max(0, (r0 - 1) * TILE_PX - WINDOW_H / 2)
        st.camFrozen = true
    end }, { 'score' })
    require('src/core/Settings').cbSymbols = false
    -- 7. LA INTRO DE LA MENTE DEL ESPEJO (src/states/adventure/MirrorIntro.lua): sin tarjeta ni cuenta atrás; estática a
    --    toda la pantalla que se disipa, zoom cerca del monstruo que mira a los lados, sin HUD; el mundo congelado
    --    mientras dura y, al acabar (~8 s), zoom normal y el juego en marcha. Capturas hud_espejo_intro_<s>.png
    do
        gStateMachine:change('adventure', { level = 'assets/levels/mente_espejo.json', returnTo = 'free_play' })
        local st = gStateMachine:_top()
        local has = st.mirrorIntro ~= nil and not st.card and not st.startCd
        local x0, faces, t, shots = st.player.x, {}, 0, {}
        local function shot(tag)
            local cv = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
            love.graphics.setCanvas(cv); love.graphics.clear(0, 0, 0, 1); st:render(); love.graphics.setCanvas()
            cv:newImageData():encode('png', ('hud_espejo_intro_%s.png'):format(tag)); shots[#shots + 1] = tag
        end
        local marks = { [12] = '0_2', [132] = '2_2', [240] = '4_0', [372] = '6_2' }
        local zoomed, frozen = false, true
        for f = 1, 560 do
            st:update(1 / 60); t = t + 1 / 60
            if st.mirrorIntro then
                if st.zoom.k > 2 then zoomed = true end
                faces[st.player.facing] = true
                if math.abs(st.player.x - x0) > 0.5 then frozen = false end
            end
            if marks[f] then shot(marks[f]) end
            if f == 520 then shot('9_0') end
        end
        local done = st.mirrorIntro == nil and st.zoom.k == 1
        -- (y SALTÁNDOLA con el salto: también vuelve el zoom — con el salto, el zoom ×2,4 se quedaba para siempre —)
        gStateMachine:change('adventure', { level = 'assets/levels/mente_espejo_jefe.json', returnTo = 'free_play' })
        local st2 = gStateMachine:_top()
        for f = 1, 200 do
            if f == 90 then Input.VirtualPad.pressed['jump'] = true end          -- (un salto, como en el juego)
            st2:update(1 / 60)
            Input.VirtualPad.pressed['jump'] = nil
        end
        local skipped = st2.mirrorIntro == nil and st2.zoom.k == 1
        done = done and skipped
        check('espejo_intro', has and zoomed and frozen and faces[1] and faces[-1] and done,
            ('sin tarjeta ni cuenta atrás=%s · zoom cerca=%s · congelado y quieto=%s · mira a los dos lados=%s · al acabar, '
             .. 'zoom normal y en marcha (también saltándola)=%s · capturas %s'):format(tostring(has), tostring(zoomed), tostring(frozen),
                tostring(faces[1] and faces[-1] or false), tostring(done), table.concat(shots, ',')))
    end
    -- 7b. LAS RAREZAS DE LA MENTE DEL ESPEJO (2026-12-18), en el nivel de verdad y ya jugando: la SOMBRA del monstruo
    --    (col 76), el Crabby que ANDA HACIA ATRÁS (col 89), los cuadros negros en AMALGAMA y los sucesos de la pantalla
    --    — la fila que se desliza, la visión doble, una ráfaga de estática — (src/fx/MirrorMind.lua, MirrorMind.trigger);
    --    luego el RECUERDO EQUIVOCADO (el mortero de la col 45, forzado) y los FOTOGRAMAS PERDIDOS (la ráfaga de la 34).
    --    Capturas hud_espejo_rarezas_<n>.png. Pasa si el jugador es el Espejo (`mirrorPlayer`), la intro NO es el ensayo
    --    y hay sombras vivas
    do
        local MM, MK = require 'src/fx/MirrorMind', require 'src/fx/MirrorMarks'
        gStateMachine:change('adventure', { level = 'assets/levels/mente_espejo.json', returnTo = 'free_play' })
        local st = gStateMachine:_top()
        local notPractice = st.mirrorIntro ~= nil and not st.mirrorIntro.practice
        st.mirrorIntro = nil; st.zoom:to(1, 0)
        local shots = {}
        local function shot(tag)
            local cv = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
            love.graphics.setCanvas(cv); love.graphics.clear(0, 0, 0, 1); st:render(); love.graphics.setCanvas()
            cv:newImageData():encode('png', ('hud_espejo_rarezas_%s.png'):format(tag)); shots[#shots + 1] = tag
        end
        local function goTo(col, row)
            local p = st.player
            p.x, p.y, p.vx, p.vy = (col - 0.5) * TILE_PX, (row - 0.5) * TILE_PX, 0, 0
            p.invT = 99
            for _ = 1, 45 do st:update(1 / 60) end
        end
        goTo(80, 15)
        local shadows = 0
        for _, e in ipairs(st.enemies) do if e.typeName == 'mirror_shadow' and e.alive then shadows = shadows + 1 end end
        shot('1_sombra')
        MM.trigger('row'); MM.trigger('ghost'); MM.trigger('burst')
        for _ = 1, 20 do st:update(1 / 60) end
        shot('2_sucesos')
        goTo(42, 13)
        MK.WRONG_FORCE = true
        shot('3_recuerdo')
        MK.WRONG_FORCE = nil
        local wrongAs
        for _, e in ipairs(st.enemies) do
            if e.odd == 'wrongmem' and e.col == 45 then wrongAs = e._mmPuppet and e._mmPuppet.typeName end
        end
        check('espejo_rarezas', notPractice and st.player.mirrorSkin and shadows >= 10 and wrongAs and wrongAs ~= 'mortar',
            ('el Espejo de protagonista=%s · la intro de siempre (no el ensayo)=%s · sombras vivas %d · el mortero de la '
             .. 'col 45 se ve como %s · capturas %s'):format(tostring(st.player.mirrorSkin), tostring(notPractice), shadows,
                tostring(wrongAs), table.concat(shots, ',')))
    end
    -- 8. SIGUE SIN SALIR (`nextLevel`): al acabar la Mente del Espejo empieza El otro lado (la última pelea), con la
    --    misma pantalla de vuelta; probando desde el editor, no
    do
        gStateMachine:change('adventure', { level = 'assets/levels/mente_espejo.json', returnTo = 'free_play' })
        local st = gStateMachine:_top()
        st.mirrorIntro = nil
        st:win()
        for _ = 1, math.ceil((st.WIN_TIME or 3) * 60) + 30 do gStateMachine:update(1 / 60) end
        local nx = gStateMachine:_top()
        local ok = nx ~= st and nx.levelPath == 'assets/levels/mente_espejo_jefe.json' and nx.returnTo == 'free_play'
        check('espejo_sigue', ok, ('al acabar la Mente del Espejo: %s (vuelta a %s)'):format(tostring(nx and nx.levelPath), tostring(nx and nx.returnTo)))
    end
    -- 9. LA PELEA AL REVÉS (El otro lado: el jugador es el Espejo — src/player/PlayerMirror.lua —): en la zona, tras la
    --    entrada del Monstruo, ESPECIAL lo rompe y aparece en el espejo flotante sobre él; arriba, cómo se ataca y la
    --    recarga (BossHud.drawMirror). Capturas hud_espejo_pelea.png (el espejo, la marca, el jugador invertido, la ayuda)
    --    y hud_espejo_pelea_2.png (2,5 s después: El Monstruo, con su filo claro)
    do
        gStateMachine:change('adventure', { level = 'assets/levels/mente_espejo_jefe.json', returnTo = 'free_play' })
        local st = gStateMachine:_top()
        -- (la intro: el Espejo ENSAYA ser el monstruo — anda, salta, doble salto, ground pound, se ríe — y ya es el Espejo;
        --  capturas hud_espejo_ensayo_<s>.png)
        local seen, x0, ensayo = {}, st.player.x, st.mirrorIntro ~= nil and st.mirrorIntro.practice == true
        local marks = { [150] = '2_5', [252] = '4_2', [290] = '4_8', [375] = '6_2' }
        for f = 1, 60 * 9 do
            st:update(1 / 60)
            local p = st.player
            if st.mirrorIntro then
                if p.vy < -200 then seen.jump = true end
                if p.gpPhase then seen.gp = true end
                if math.abs(p.x - x0) > 40 then seen.walk = true end
                if p.mirrorSkin then seen.skin = true end
            end
            if marks[f] then
                local cv = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
                love.graphics.setCanvas(cv); love.graphics.clear(0, 0, 0, 1); st:render(); love.graphics.setCanvas()
                cv:newImageData():encode('png', ('hud_espejo_ensayo_%s.png'):format(marks[f]))
            end
        end
        check('espejo_ensayo', ensayo and seen.walk and seen.jump and seen.gp and seen.skin and st.mirrorIntro == nil and st.zoom.k == 1,
            ('el Espejo ensaya: anda=%s salta=%s ground pound=%s · ya invertido=%s · al acabar, en marcha=%s · capturas hud_espejo_ensayo_*.png'):format(
                tostring(seen.walk), tostring(seen.jump), tostring(seen.gp), tostring(seen.skin), tostring(st.mirrorIntro == nil and st.zoom.k == 1)))
        local foe
        for _, e in ipairs(st.enemies or {}) do if e.mirrorFoe then foe = e end end
        st.player.x = 18 * TILE_PX
        local fight = false
        for _ = 1, 60 * 12 do
            st:update(1 / 60)
            if st.player:mirrorFoe(st.level) then fight = true; break end
        end
        for _ = 1, 30 do st:update(1 / 60) end
        Input.VirtualPad.pressed['special'] = true
        st:update(1 / 60)
        Input.VirtualPad.pressed['special'] = nil
        for _ = 1, 30 do st:update(1 / 60) end
        local portal = st.player.mm ~= nil and st.player.mm.st == 'portal'
        local cv = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
        love.graphics.setCanvas(cv); love.graphics.clear(0, 0, 0, 1); st:render(); love.graphics.setCanvas()
        cv:newImageData():encode('png', 'hud_espejo_pelea.png')
        local hint, charge = false, false
        for _, r in ipairs(require('src/ui/HudRects').list()) do
            if r.name == 'mirror_hint' then hint = true elseif r.name == 'mirror_charge' then charge = true end
        end
        for _ = 1, 150 do st:update(1 / 60) end                     -- (2,5 s después: la caída y lo que hace él)
        love.graphics.setCanvas(cv); love.graphics.clear(0, 0, 0, 1); st:render(); love.graphics.setCanvas()
        cv:newImageData():encode('png', 'hud_espejo_pelea_2.png')
        check('espejo_pelea', foe ~= nil and fight and portal and hint and charge,
            ('El Monstruo=%s · la pelea empieza=%s · ESPECIAL → en el espejo=%s · la ayuda=%s y la recarga=%s · capturas hud_espejo_pelea(_2).png'):format(
                tostring(foe ~= nil), tostring(fight), tostring(portal), tostring(hint), tostring(charge)))
    end
    print(fails == 0 and 'TODO OK' or (fails .. ' FALLOS'))
    love.event.quit(fails == 0 and 0 or 1)
end
