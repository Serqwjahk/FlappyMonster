-- tools/tests/showcase_rules — LAS MINICINEMÁTICAS en el juego real (2026-12-18, el usuario; src/ui/Showcase.lua,
-- docs/design/signs-and-switch-order.md), con la Fábrica Criogénica:
--   cartel       el cartel IMPORTANTE del muelle: cerca, ARRIBA la abre; el MUNDO SE PARA (un enemigo no se mueve); la
--                cámara va a la caseta del tejado, se queda y vuelve al jugador; captura showcase_cartel.png
--   interruptor  el Activador de la caseta enciende el cañón del muelle (Congelador `power`, `reveal`): la cámara va a
--                enseñarlo con el MUNDO EN MARCHA (se le ve disparar), el jugador quieto e intocable (`reading`) y, al
--                acabar, otra vez normal; el mar se hiela; captura showcase_interruptor.png
--   arrecife_globo, playa_rebotes, cumbres_escarcha, bosque_interruptores  los carteles importantes de la revisión: se
--                abren y la cámara pasa por todos sus puntos (captura showcase_<nivel>.png)
--   cerrojo      un Activador de los cerrojos de 1-3 enseña sus bloques del portón (revealBlocks)
--   coger_tactil ARRIBA pulsado con el dedo (Input.VirtualPad: la pulsación se gasta al leerla) coge lo que hay al lado,
--                aunque el estado la lea antes para ver si hay un cartel importante (2026-12-22: en el móvil no cogía)
--   tools/tests/run.sh showcase_rules
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
love.filesystem.load('game_main.lua')()
local gameLoad = love.load
local T = TILE_PX

local fails = 0
local function check(name, ok, msg)
    print(('%-12s %s  %s'):format(name, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

local function shot(st, file)
    local cv = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
    love.graphics.setCanvas(cv); love.graphics.clear(0, 0, 0, 1); st:render(); love.graphics.setCanvas()
    cv:newImageData():encode('png', file)
end

local function scene(level)
    gStateMachine:change('adventure', { level = 'assets/levels/' .. (level or 'fabrica_criogenica') .. '.json', returnTo = 'free_play' })
    local st = gStateMachine:_top()
    if st.introScene then st.introScene:finish(); st.introScene = nil end
    st.card, st.startCd, st.startGoT = nil, nil, nil
    return st
end

local function place(st, col, row)
    st.player.x, st.player.y, st.player.vx, st.player.vy = (col - 0.5) * T, row * T - 60, 0, 0
    st.camSnap = true
    for _ = 1, 30 do st:update(1 / 60) end
end

-- Un fotograma con ARRIBA recién pulsado (el Input real: se sustituye su `pressed` ese fotograma)
local function pressUp(st)
    local real = Input.pressed
    Input.pressed = function(a) return a == 'grab' end
    st:update(1 / 60)
    Input.pressed = real
end

local function find(st, typ, col)
    for _, e in ipairs(st.enemies) do if e.def.name == typ and e.col == col then return e end end
end

function love.load(a)
    gameLoad(a)
    for _, cb in ipairs({ 'mousemoved', 'mousepressed', 'mousereleased', 'wheelmoved', 'touchpressed',
                          'touchmoved', 'touchreleased', 'focus' }) do love[cb] = function() end end
    love.audio.setVolume(0)

    -- ── 1 · el cartel importante del muelle ─────────────────────────────────────────────────────────────────────
    do
        local st = scene()
        place(st, 126, 25)
        shot(st, 'showcase_prompt.png')                                  -- (al lado: solo el botón y el «!»)
        local g = find(st, 'gummy_ice', 147)
        local gx = g and g.x
        pressUp(st)
        local opened = st.showcase ~= nil and not st.showcase.live
        local hutX = 99 * T - WINDOW_W / 2 - T / 2
        local nearHut, still, t, shotDone = math.huge, true, 0, false
        while st.showcase and t < 12 do
            st:update(1 / 60); t = t + 1 / 60
            nearHut = math.min(nearHut, math.abs(st.camX - math.max(0, hutX)))
            if g and g.x ~= gx then still = false end
            if not shotDone and st.showcase and st.showcase.phase == 'hold' then shot(st, 'showcase_cartel.png'); shotDone = true end
        end
        for _ = 1, 30 do st:update(1 / 60) end
        local back = math.abs(st.camX - math.max(0, math.min(st.level.widthPx - WINDOW_W, st.player.x - WINDOW_W / 2))) < 2 * T
        check('cartel', opened and nearHut < T and still and t < 12 and back,
            ('ARRIBA la abre=%s (mundo parado) · la cámara llega a la caseta (a %.0f px) · el Gummy quieto=%s · dura %.1f s · vuelve al jugador=%s · capturas showcase_prompt.png, showcase_cartel.png'):format(
                tostring(opened), nearHut, tostring(still), t, tostring(back)))
    end

    -- ── 2 · el Activador de la caseta enciende el cañón del muelle y la cámara lo enseña ─────────────────────────
    do
        local st = scene()
        place(st, 99, 8)
        local gun = find(st, 'cryo', 129)
        st.level:hitTile(99, 5, 'head')                                  -- (el cabezazo al Activador)
        st:update(1 / 60)
        local live = st.showcase ~= nil and st.showcase.live == true
        local reading = st.player.reading == true
        local px0 = st.player.x
        local safe = st.player:hurt(1) == false
        local fired, t, shotDone, nearGun = false, 0, false, math.huge
        while st.showcase and t < 12 do
            st:update(1 / 60); t = t + 1 / 60
            if gun and gun.state == 'fire' then
                fired = true
                if not shotDone then shot(st, 'showcase_interruptor.png'); shotDone = true end
            end
            nearGun = math.min(nearGun, math.abs(st.camX - (gun.x - WINDOW_W / 2)))
        end
        local moved = math.abs(st.player.x - px0) > 2
        local after = st.player.reading == nil
        for _ = 1, 60 do st:update(1 / 60) end
        local iced = st.level:getDef(135, 26).thinIce ~= nil or st.level:getDef(133, 26).thinIce ~= nil
        -- otra vez el Activador: ya no se enseña (solo la primera vez)
        st.level:hitTile(99, 5, 'head'); st:update(1 / 60)
        local once = st.showcase == nil
        check('interruptor', live and reading and safe and not moved and fired and nearGun < T and after and once,
            ('minicinemática con el mundo en marcha=%s · jugador quieto=%s e intocable=%s · el cañón dispara mientras=%s · la cámara en él (a %.0f px) · al acabar normal=%s · el mar helado=%s · la 2.ª vez no se enseña=%s · captura showcase_interruptor.png'):format(
                tostring(live), tostring(reading and not moved), tostring(safe), tostring(fired), nearGun, tostring(after), tostring(iced), tostring(once)))
    end

    -- ── 3 · los carteles importantes de la revisión (docs/design/signs-and-switch-order.md § 5): cada uno se abre con
    --        ARRIBA y la cámara llega a cada uno de sus puntos; captura showcase_<nivel>.png en el primero ───────────
    for _, c in ipairs({ { 'arrecife_globo', 102, 10 }, { 'playa_rebotes', 126, 17 }, { 'cumbres_escarcha', 132, 11 },
                         { 'bosque_interruptores', 115, 21 }, { 'playa_rebotes', 85, 14, '_cabana' }, { 'rio_revuelto', 143, 13 },
                         { 'el_teleferico', 70, 7 }, { 'tempanos_a_la_deriva', 43, 15 }, { 'cavernas_cristal', 161, 33 }, { 'observatorio_estelar', 64, 4 } }) do   -- (los seis últimos: salidas secretas)
        local st = scene(c[1])
        place(st, c[2], c[3])
        local sign
        for _, e in ipairs(st.enemies) do if e.def.name == 'hint' and e.col == c[2] and e.row == c[3] then sign = e end end
        pressUp(st)
        local sc = st.showcase
        local want = sc and #sc.points or 0
        local hit, t, shotDone = {}, 0, false
        while st.showcase and t < 15 do
            st:update(1 / 60); t = t + 1 / 60
            local s2 = st.showcase
            if s2 and s2.phase == 'hold' then
                hit[s2.i] = true
                if not shotDone then shot(st, 'showcase_' .. c[1] .. (c[4] or '') .. '.png'); shotDone = true end
            end
        end
        local n = 0
        for _ in pairs(hit) do n = n + 1 end
        check(c[1] .. (c[4] or ''), sign ~= nil and sign.props.important and sc ~= nil and n == want and want > 0,
            ('cartel importante=%s · se abre=%s · puntos vistos %d de %d · %.1f s · captura showcase_%s.png'):format(
                tostring(sign and sign.props.important), tostring(sc ~= nil), n, want, t, c[1] .. (c[4] or '')))
    end

    -- ── 4 · un cerrojo de 1-3: su Activador (en las copas) enseña sus bloques del portón, lejos ──────────────────
    do
        local st = scene('bosque_interruptores')
        place(st, 53, 12)
        st.level:hitTile(53, 10, 'head'); st:update(1 / 60)
        local live = st.showcase ~= nil and st.showcase.live == true
        local near, t = math.huge, 0
        while st.showcase and t < 10 do
            st:update(1 / 60); t = t + 1 / 60
            near = math.min(near, math.abs(st.camX - math.max(0, math.min(st.level.widthPx - WINDOW_W, 118.5 * T - WINDOW_W / 2))))
            if st.showcase and st.showcase.phase == 'hold' and not st._shot then shot(st, 'showcase_cerrojo.png'); st._shot = true end
        end
        check('cerrojo', live and near < T,
            ('el Activador del cerrojo enseña sus bloques=%s · la cámara llega al portón (a %.0f px) · captura showcase_cerrojo.png'):format(
                tostring(live), near))
    end

    -- ── 5 · ARRIBA en el MÓVIL coge (2026-12-22, el usuario: no cogía nada): la pulsación táctil se gasta al leerla y
    -- el estado la leía para ver si había un cartel importante que leer; ahora se la pasa al jugador (grabQueued) ────
    do
        local st = scene('pradera_explosiva')
        local bomb
        for _, e in ipairs(st.enemies) do if e.def.name == 'bombobject' and e.col == 24 then bomb = e end end
        st.player.x, st.player.y, st.player.vx, st.player.vy = bomb.x - 1.0 * T, bomb.y - 40, 0, 0
        st.camSnap = true
        for _ = 1, 30 do st:update(1 / 60) end
        local reach = require('src/world/systems/Carry').reachable(st.player, st.enemies) ~= nil
        if os.getenv('TRACE') then print('jugador', st.player.x, st.player.y, st.player.onGround, 'bomba', bomb.x, bomb.y, bomb.state) end
        Input.VirtualPad.pressed.grab = true                         -- (el dedo en la cruceta, ARRIBA: TouchControls)
        for _ = 1, 3 do st:update(1 / 60) end
        local held = st.player.carrying == bomb
        check('coger_tactil', reach and held,
            ('pradera_explosiva, al lado de una bomba: a su alcance=%s · ARRIBA con el dedo (VirtualPad) la coge=%s'):format(
                tostring(reach), tostring(held)))
    end

    print(fails == 0 and 'TODO OK' or (fails .. ' FALLOS'))
    love.event.quit(fails == 0 and 0 or 1)
end
