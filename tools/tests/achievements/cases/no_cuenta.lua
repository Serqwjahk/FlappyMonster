-- LO QUE NO CUENTA: Juego Libre (y su contrarreloj y su partida contra el bot), Boss Rush, el nivel que se prueba en el
-- editor, la prueba de jefes, el film test y el fondo del menú terminan un nivel sin que salga ningún logro y sin que nadie
-- escuche lo que pasa en él (Facts.sink)
return function(T)
    local A = require 'src/achievements/Achievements'
    local Facts = require 'src/core/Facts'
    T.reset()
    local bad, done = {}, {}
    local function check(what, st)
        if not st then bad[#bad + 1] = what .. ' (no entra en el nivel)'; return end
        if Facts.sink then bad[#bad + 1] = what .. ' (escucha)' end
        if st.bonus then st.score, st.bonus.botScore, st.bonus.t = 40, 10, 1e6 else st:win('finish') end
        if not T.untilTrue(function() return T.top() ~= st end, 20) then bad[#bad + 1] = what .. ' (no termina)' end
        T.frames(4)
        local n = A.sum()
        if n > 0 then bad[#bad + 1] = what .. (' (%d logros)'):format(n); T.reset() else done[#done + 1] = what end
    end
    -- Juego Libre: una carrera, un jefe, una arena, una etapa Flappy y el Boss Rush
    local function free(tab, match)
        gStateMachine:change('free_play'); T.frames(3)
        local fp = T.top()
        fp:_setTab(tab); T.frames(3)
        for i = 1, #fp.files do
            local info = fp:info(i)
            if info and not info.broken and match(info) then fp:_play(i); return T.level() end
        end
    end
    local function named(id) return function(i) return i.path and i.path:match('([^/]+)%.json$') == id end end
    check('carrera libre', free('race', named('valle_soleado')))
    check('jefe libre', free('boss', named('reino_gummy')))
    check('arena libre', free('race', named('isla_flotante')))
    check('etapa Flappy libre', free('flappy', named('valle_pilares_1')))
    check('boss rush', free('boss', function(i) return i.rush end))
    -- el editor, el film test y la prueba de jefes, con lo que les pasan al nivel
    local function play(args) gStateMachine:change('adventure', args); return T.level() end
    check('editor', play({ level = 'assets/levels/valle_soleado.json', fromEditor = true }))
    local items = require('src/states/menu/FilmTestState').items()
    for _, it in ipairs(items) do if it.id == 'boss_reino_gummy' then it.go(); check('film test', T.level()) end end
    check('prueba de jefes', play({ level = 'assets/levels/reino_gummy.json', returnTo = 'title', difficulty = 'xtra', lives = 1, noCard = true,
                                    onFinish = function() gStateMachine:change('title') end }))
    -- el fondo del menú: la escena llega a su meta
    gStateMachine:change('main_menu'); T.wait(0.3)
    local MenuScene = require 'src/ui/menu/MenuScene'
    MenuScene.reset(1)
    local sc = MenuScene.current()
    sc.st:win('finish')
    T.untilTrue(function() return sc.reason ~= nil end, 10)
    T.frames(3)
    local n = A.sum() - (A.has('director_tecnico') and 1 or 0)              -- (ese es justo mirarlo llegar: caso `menus`)
    if n > 0 or Facts.sink or not sc.reason then bad[#bad + 1] = ('fondo del menú (%d, %s)'):format(n, tostring(sc.reason)) else done[#done + 1] = 'fondo del menú' end
    T.check('no_cuenta', #bad == 0 and #done == 9, table.concat(done, ', ') .. (#bad > 0 and ' · mal: ' .. table.concat(bad, ', ') or ''))
    T.reset()
end
