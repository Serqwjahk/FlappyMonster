-- LAS DE FUERA DEL NIVEL: perder contra el bot, terminar un nivel de madrugada, los créditos enteros, el monstruo del menú que
-- llega a su meta y abrir esta pantalla 10 veces; y lo más parecido que no las da
return function(T)
    local A = require 'src/achievements/Achievements'
    local Run, Save, Worlds = require 'src/story/Run', require 'src/story/Save', require 'src/story/Worlds'
    local MenuScene = require 'src/ui/menu/MenuScene'
    local bad, n = {}, 0
    local function same(what, a, b) n = n + 1; if a ~= b then bad[#bad + 1] = ('%s: %s en vez de %s'):format(what, tostring(a), tostring(b)) end end
    local function clean() for i = 1, 3 do Save.delete(i) end; Run.close(); T.reset() end
    clean()
    T.fast = 4

    -- ── La hora a la que se termina un nivel ──
    local d = Run.open(1, 'easy')
    local realHour = A.hour
    local function finish(h)
        A.hour = function() return h end
        gStateMachine:change('story_map', { world = 1, node = 1 }); T.frames(2)
        T.top():_start(1, 1)
        local st = T.level()
        if not h then gStateMachine:change('title'); T.frames(2); return A.has('madrugada') end
        st:win('finish'); T.untilTrue(function() return T.top() ~= st end, 20)
        return A.has('madrugada')
    end
    for _, h in ipairs({ 1, 5, 14, 23 }) do same('a las ' .. h, finish(h), false) end
    same('a las 2', finish(2), true)
    T.reset(); same('a las 4', finish(4), true)
    A.hour = realHour
    same('la hora del aparato', T.hour(), tonumber(os.date('%H')))

    -- ── El duelo contra el bot: ganado no, a medias no, perdido sí ──
    T.reset()
    for _, nd in ipairs(Worlds.nodes(1)) do d.done[nd.id] = true end
    local function bonus(mine, his)
        gStateMachine:change('story_map', { world = 1, node = #Worlds.nodes(1) + 1 }); T.frames(2)
        T.top():_play()
        local st = T.level()
        if not mine then gStateMachine:change('title'); T.frames(2); return A.has('tostadora') end
        st.score, st.bonus.botScore, st.bonus.t = mine, his, 1e6
        T.untilTrue(function() return T.top() ~= st end, 20)
        return A.has('tostadora')
    end
    same('ganar al bot', bonus(40, 20), false)
    same('dejarlo a medias', bonus(nil), false)
    same('perder', bonus(10, 30), true)

    -- ── Los créditos ──
    T.reset()
    local function film(id, args, hold)
        args.film = args.film or id
        gStateMachine:change('story_film', args); T.frames(3)
        local st = T.top()
        if hold then T.hold('jump', true); T.untilTrue(function() return T.top() ~= st end, 5); T.hold('jump', nil)
        else st.film.t = st.film.tl.total - 0.5; T.untilTrue(function() return T.top() ~= st end, 5) end
        return T.top() ~= st and A.has('creditos')
    end
    local function back() gStateMachine:change('title') end
    same('saltarlos', film('credits', { onDone = back }, true), false)
    same('otra película', film('intro', { onDone = back }), false)
    for _, it in ipairs(require('src/states/menu/FilmTestState').items()) do
        if it.id == 'credits' then
            it.go(); T.frames(3)
            local st = T.top(); st.film.t = st.film.tl.total - 0.5
            T.untilTrue(function() return T.top() ~= st end, 5)
        end
    end
    same('en la prueba de películas', A.has('creditos'), false)
    same('enteros', film('credits', { onDone = back }), true)

    -- ── El monstruo del menú: se rinde, no; llega a la meta, sí; donde lo tapan los ladrillos o el panel, no ──
    T.reset()
    for _, name in ipairs({ 'free_play', 'story_slots', 'sound_test', 'debug_menu', 'online_login' }) do
        gStateMachine:change(name, {}); T.wait(0.3)
        MenuScene.reset(1)
        local sc = MenuScene.current()
        sc.st:win('finish')
        T.untilTrue(function() return sc.reason ~= nil end, 10)
        T.frames(3)
        same('llega sin que se vea, en ' .. name, sc.reason == 'meta' and not A.has('director_tecnico'), true)
    end
    T.reset()
    gStateMachine:change('main_menu'); T.wait(0.3)
    MenuScene.reset(1)
    MenuScene.current().t = 1e6
    T.untilTrue(function() return MenuScene.current().reason ~= nil end, 5)
    same('se le acaba el tiempo', A.has('director_tecnico'), false)
    MenuScene.reset(1)
    local sc = MenuScene.current()
    sc.st:win('finish')
    T.untilTrue(function() return sc.reason ~= nil end, 10)
    T.frames(3)
    same('llega a la meta', sc.reason == 'meta' and A.has('director_tecnico'), true)

    -- ── Abrir la pantalla de logros ──
    T.reset()
    for i = 1, 10 do
        gStateMachine:change('achievements'); T.frames(2)
        if i == 9 then same('nueve veces', A.has('no_cuenta'), false) end
        if i < 10 then gStateMachine:change('title'); T.frames(2) end
    end
    same('diez veces', A.has('no_cuenta'), true)
    gStateMachine:change('title'); T.frames(2)
    A.load()
    same('y se guarda', A.progress('no_cuenta'), 10)
    clean()
    T.check('menus', #bad == 0, #bad == 0 and ('%d comprobaciones'):format(n) or table.concat(bad, ' · '))
end
