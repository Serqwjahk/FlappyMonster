-- ¿SE PUEDEN HACER? Los dos logros de números inventados que se ganan en un nivel (docs/design/achievements.md § Numbers
-- to check), jugados en su nivel de verdad, con el juego entero y con botones:
--   * `sin_rival`: el DOBLE de puntos que el rival en Normal, en el bonus de La Cima. Al jugador lo lleva el mismo bot.
--   * `a_ciegas`: el Templo del Eco (5-4, oscuro) entero SIN encender la linterna, con su puzle: tocar la campana, subir por
--     la nave hasta el Activador de la otra punta, darle antes de los 22 s, y pasar la puerta que abre el eco. Como una
--     persona: si algo le da o no llega, lo intenta otra vez (hasta TRIES)
-- LOG=1: por dónde va
return function(T)
    local A = require 'src/achievements/Achievements'
    local Bot = require 'src/ai/Bot'
    local Run, Save, Worlds = require 'src/story/Run', require 'src/story/Save', require 'src/story/Worlds'
    local PX, LOG = TILE_PX, os.getenv('LOG')
    local TRIES = 20

    T.fast = 8
    for i = 1, 3 do Save.delete(i) end
    T.reset()
    local d = Run.open(1, 'normal')
    d.lives = 30                                                  -- (los intentos de la prueba, sin Game Over)
    local at = {}
    for w = 1, Worlds.count() do for k, n in ipairs(Worlds.nodes(w)) do d.done[n.id] = true; at[n.id] = { w, k } end end
    local function enter(w, k)
        gStateMachine:change('story_map', { world = w, node = k }); T.frames(2)
        local m = T.top()
        if k == #Worlds.nodes(w) + 1 then m:_play() else m:_start(w, k) end
        return T.level()
    end

    -- ── El duelo ──────────────────────────────────────────────────────────────
    do
        local w
        for i = 1, Worlds.count() do if Worlds.get(i).bonus == 'la_cima' then w = i end end
        local best, me, it = '', 0, 0
        for try = 1, 4 do                                         -- (cada duelo es otro: como una persona, repite si no le sale)
            local st = enter(w, #Worlds.nodes(w) + 1)
            local pa, rival = st.player, st.bonus.bot
            local bot = Bot.new(pa, rival.nav, { mortal = true, firstDelay = 0 })
            local function step(p, dt, level) p.update = nil; bot:step(dt, level, rival.pa); p.update = step end      -- (el bot decide los botones)
            pa.update = step
            T.untilTrue(function() return st.bonus.over end, 80)
            me, it = st.score, st.bonus.botScore
            T.untilTrue(function() return T.top() ~= st end, 15)
            best = best .. (' %d-%d'):format(me, it)
            if me >= 2 * it then break end
        end
        T.check('sin_rival', it > 0 and me >= 2 * it and A.has('sin_rival'),
            ('la_cima, Normal:%s, logro %s'):format(best, tostring(A.has('sin_rival'))))
    end

    -- ── El templo, a oscuras ──────────────────────────────────────────────────
    local st = enter(at.templo_del_eco[1], at.templo_del_eco[2])
    local L, pa = st.level, st.player
    local bell, door
    for _, e in ipairs(st.enemies) do
        if e.col == 60 and e.row == 45 then bell = e elseif e.col == 63 and e.row == 45 then door = e end
    end
    local lit = false
    local KEYS = { 'move_left', 'move_right', 'run', 'crouch', 'jump' }
    local function log(name, ok)
        if LOG then print(('   %-12s %s  c%.1f r%.1f  campana %s %.1f  puerta %s'):format(name, ok and 'sí' or 'NO',
            pa.x / PX + 1, pa.y / PX + 1, bell.state, bell.t or 0, door.state)) end
    end
    local function free() for _, k in ipairs(KEYS) do T.hold(k, nil) end end
    -- mantiene `on` hasta que se cumpla `done` (`hop`: salta cada vez que pisa; agachado se avanza a saltitos)
    local function hold(name, on, done, secs, hop)
        for _, k in ipairs(on) do T.hold(k, true) end
        local ok = T.untilTrue(function()
            lit = lit or pa.lightOn
            if hop and pa.onGround then T.press('jump') end
            return done()
        end, secs)
        free(); log(name, ok)
        return ok
    end
    -- anda hasta la columna `c` (sin saltar)
    local function walk(c, done, secs)
        local x = (c - 0.5) * PX
        return T.untilTrue(function()
            T.hold('move_right', pa.x < x - 6); T.hold('move_left', pa.x > x + 6)
            return (math.abs(pa.x - x) <= 8 and pa.onGround) or (done and done())
        end, secs or 1.5), free()
    end
    -- de un salto doble, a la casilla (c, r): desde la columna `from` y, con carrerilla, saltando en `edge`
    local function climb(c, r, from, edge)
        local x, second = (c - 0.5) * PX, false
        T.untilTrue(function() return pa.onGround end, 1.5)
        if from then walk(from); T.frames(3) end
        T.hold('run', true)
        if edge then
            T.hold('move_left', true)                            -- (todas las carrerillas son hacia la izquierda)
            T.untilTrue(function() return pa.x <= (edge - 0.5) * PX end, 1.5)
        end
        T.press('jump')
        local ok = T.untilTrue(function()
            T.hold('jump', true)
            T.hold('move_right', pa.x < x - 12); T.hold('move_left', pa.x > x + 12)
            if not second and pa.vy > -40 and not pa.onGround then
                second = true; T.hold('jump', nil); T.frames(1); T.press('jump')
            end
            return pa.onGround and pa.vy >= 0 and math.floor(pa.y / PX) + 1 == r
        end, 2.5)
        free(); log('sube a ' .. c .. ',' .. r, ok)
        return ok
    end
    local function over() return pa.dying or bell.state ~= 'listen' end
    local function left(c, done) return function() return pa.x < c * PX or (done or over)() end end

    -- graba el eco: de la campana al Activador (8, 25) por la nave y el corredor de la fila 28
    local function record()
        if pa.x < 58 * PX then hold('vuelve', { 'move_right' }, function() return pa.x > 60.5 * PX end, 25, true) end      -- (a saltitos: hay un cajón)
        walk(62, nil, 5)                                         -- (si ya está debajo, hay que apartarse para que cuente otra vez)
        walk(60, function() return bell.state == 'listen' end, 3)
        if not hold('campana', {}, function() return bell.state == 'listen' end, 1) then return false end
        hold('a la nave', { 'move_left', 'run' }, left(54.4), 3, true)
        for _, q in ipairs({ { 52.6, 43 }, { 50, 42 }, { 55, 39, 51.2 }, { 50, 36, 53.6 }, { 55, 33, 51.2 }, { 49, 30, 55, 53.2 }, { 42, 28, 47, 45.7 } }) do
            if over() or not climb(q[1], q[2], q[3], q[4]) then return false end
        end
        hold('corredor', { 'move_left', 'run' }, left(32.4), 4)
        hold('túneles', { 'move_left', 'run', 'crouch' }, left(15), 12, true)
        if over() or not climb(9, 28, nil, 13.6) then return false end
        climb(8, 28)                                             -- (la cabeza da en el Activador)
        hold('suena', {}, over, 25)
        return bell.echo ~= nil
    end

    hold('atrio', { 'move_right' }, function() return pa.x > 33.4 * PX end, 20)
    hold('hueco', { 'move_right', 'crouch' }, function() return pa.x > 43 * PX end, 20, true)
    local through, tries = false, 0
    while not through and tries < TRIES do
        tries = tries + 1
        T.untilTrue(function() return bell.state ~= 'listen' end, 25)
        T.untilTrue(function() return not pa.dying and pa.onGround end, 6)
        if LOG then print('  intento ' .. tries .. ', vidas ' .. tostring(pa.lives or st.lives)) end
        if record() then
            hold('a la puerta', { 'move_right' }, function() return pa.x > 61.4 * PX end, 3)
            through = hold('se abre', {}, function() return door.state == 'open' end, 24)
                and hold('pasa', { 'move_right' }, function() return pa.x > 65 * PX end, 6)
        end
    end
    -- el santuario: el Activador (70, 42) tiende el puente, y a la meta
    local bridge = tries
    while through and T.top() == st and bridge < 2 * TRIES do
        bridge = bridge + 1
        T.untilTrue(function() return not pa.dying and pa.onGround end, 6)
        if pa.x < 74 * PX then walk(70, nil, 4); climb(70, 45); log('puente ' .. tostring(L:getDef(76, 46).solid), true) end
        hold('a la meta', { 'move_right', 'run' }, function() return T.top() ~= st or pa.dying or st.won end, 14)
        T.untilTrue(function() return T.top() ~= st or pa.onGround and not st.won end, 12)
    end
    T.untilTrue(function() return T.top() ~= st end, 15)
    T.check('a_ciegas', through and not lit and A.has('a_ciegas'),
        ('templo_del_eco sin linterna: %s, %d intentos, logro %s'):format(through and 'puerta pasada' or 'no pasó la puerta', tries, tostring(A.has('a_ciegas'))))
end
