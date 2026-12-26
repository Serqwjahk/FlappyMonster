-- AL TERMINAR UN NIVEL, de verdad: los mapas de la historia y de Flappy lanzan el nivel, el arnés lo acaba y se mira qué
-- logros salen (esos y ninguno más). A medias, nada; pero sus muertes quedan apuntadas (`fails`)
return function(T)
    local A = require 'src/achievements/Achievements'
    local C = require 'src/achievements/Catalog'
    local Run, Save, Worlds = require 'src/story/Run', require 'src/story/Save', require 'src/story/Worlds'
    local FlappyRun, FlappySave, Zones = require 'src/flappy/FlappyRun', require 'src/flappy/FlappySave', require 'src/flappy/Zones'
    local function clean()
        for i = 1, 3 do Save.delete(i); FlappySave.delete(i) end
        for _, f in ipairs({ 'story.sav', 'story.sav.bak' }) do love.filesystem.remove(f) end
        Run.close(); FlappyRun.close(); T.reset()
    end
    local function got()
        local out = {}
        for _, r in ipairs(C.LIST) do if A.has(r.id) then out[#out + 1] = r.id end end
        return table.concat(out, ' ')
    end
    local function win(st) st:win('finish'); T.untilTrue(function() return T.top() ~= st end, 20) end

    -- ── la historia ──
    clean()
    local d = Run.open(1, 'easy')
    local function map(w, k)
        gStateMachine:change('story_map', { world = w, node = k }); T.frames(2)
        T.top():_start(w, k)
        return T.level()
    end
    local st = map(1, 1)
    win(st)
    local r1, scr = got(), T.name()
    T.check('un_nivel', r1 == 'sin_rasguno' and scr == 'StoryResultsState', ('al terminar un nivel sin golpes: %s, en %s'):format(r1, scr))
    -- a medias: ni un logro, pero la muerte se apunta; reintentar y dejarlo, también; terminarlo borra la cuenta
    T.reset()
    st = map(1, 2)
    local id = Worlds.nodes(1)[2].id
    st.player:die(nil, true); T.untilTrue(function() return st.stats.deaths == 1 and not st.respawning end, 10)
    st:retryNow(); T.frames(2)
    local f1 = (d.fails or {})[id]
    st = T.level()
    st.stats.deaths = 3
    gStateMachine:change('story_map'); T.frames(2)
    local f2, none = (d.fails or {})[id], got()
    st = map(1, 2)
    st.stats.deaths, st.stats.hits = 5, 1
    win(st)
    local f3 = (Save.load(1).fails or {})[id]
    T.check('a_medias', f1 == 2 and f2 == 5 and none == '' and got() == 'terco' and f3 == nil,
        ('muerte + reintentar: %s; otra visita: %s; logros a medias: «%s»; terminado con 10 en total: «%s», cuenta %s'):format(tostring(f1), tostring(f2), none, got(), tostring(f3)))
    -- GAME OVER: lo ganado sigue, y un nivel con nota cuenta para su isla aunque deje de estar superado; el bonus, el último
    T.reset()
    for _, n in ipairs(Worlds.nodes(1)) do d.done[n.id] = true; d.best[n.id] = d.best[n.id] or { rating = 60, grade = 'C', score = 1 } end
    d.done[Worlds.get(1).boss], d.best[Worlds.get(1).boss] = nil, nil             -- (va por este mundo: el Game Over es suyo)
    d.lives = 1; Run.save()
    A.unlock('fin_easy', true)
    st = map(1, 1)
    st.player:die(nil, true); T.untilTrue(function() return st.dead and st.deadTimer > 0.9 end, 10)
    T.press('confirm'); T.untilTrue(function() return T.top() ~= st end, 5)
    local over = not d.done[Worlds.nodes(1)[1].id] and A.has('fin_easy') and (d.fails or {})[Worlds.nodes(1)[1].id] == 1
    d.done[Worlds.get(1).boss] = true                                    -- (el jefe, vencido: el bonus se abre)
    gStateMachine:change('story_map', { world = 1, node = #Worlds.nodes(1) + 1 }); T.frames(2)
    T.top():_play()
    st = T.level()
    local BonusMatch = require 'src/story/BonusMatch'
    local isBonus = st.bonus ~= nil
    st.score, st.bonus.botScore, st.bonus.t = 40, 20, 1e6
    T.untilTrue(function() return T.top() ~= st end, 20)
    T.check('bonus', over and isBonus and got() == 'isla_pradera fin_easy sin_rival jefe_megagummy', ('game over conserva=%s; ganar el bonus al final: %s'):format(tostring(over), got()))

    -- los dos tramos de la Mente del Espejo son UN nivel: un golpe en el primero cuenta; la nota no cambia
    T.reset()
    d = Run.open(2, 'easy')
    local mw, mk
    for w = 1, Worlds.count() do
        for k, s in ipairs(Worlds.secrets(w)) do if s.id == 'mente_espejo' then mw, mk = w, #Worlds.nodes(w) + (Worlds.bonus(w) and 1 or 0) + k end end
    end
    local function mind(hits)
        local s1 = map(mw, mk)
        s1.stats.hits = hits
        s1:win('finish'); T.untilTrue(function() return T.top() ~= s1 end, 20)
        local s2 = T.level()
        local second = s2.levelPath:match('mente_espejo_jefe') ~= nil
        local r = s2:result()
        win(s2)
        return second, r.hits, r.allHits
    end
    d.lives = 5
    local sec, h, ah = mind(1)
    local g1 = got()
    mind(0)
    T.check('dos_tramos', sec and h == 0 and ah == 1 and g1 == 'jefe_mirror_hero' and got() == 'jefe_mirror_hero jefe_intocable',
        ('golpes del segundo %s, en total %s; con un golpe antes: %s; sin ninguno: %s'):format(tostring(h), tostring(ah), g1, got()))

    -- las estrellas de los dos tramos: todas las del primero (el segundo no tiene) dan el logro; con una menos, no. La nota no cambia
    local function stars(missing)
        T.reset()
        local s1 = map(mw, mk)
        local total = s1.stats.starsTotal
        s1.stats.stars, s1.stats.hits = total - missing, 1
        s1:win('finish'); T.untilTrue(function() return T.top() ~= s1 end, 20)
        local s2 = T.level()
        local r = s2:result()
        win(s2)
        return A.has('todas_estrellas'), total, r.stars, r.starsTotal
    end
    local all, total, rs, rt = stars(0)
    local less = stars(1)
    T.check('dos_tramos_estrellas', total > 0 and all and not less and rs == 0 and rt == 0,
        ('%d en el primero: con todas %s, con una menos %s; para la nota siguen siendo %d de %d'):format(total, tostring(all), tostring(less), rs, rt))

    -- ── Flappy ──
    clean()
    local f = FlappyRun.open(1, 'normal')
    local function stage(z, k)
        gStateMachine:change('flappy_map', { world = z, node = k }); T.frames(2)
        T.top():_play()
        return T.level()
    end
    st = stage(1, 1)
    local motes = st:result().motesTotal
    win(st)
    local s1 = got()
    T.reset()
    for _, n in ipairs(Zones.nodes(1)) do
        f.done[n.id] = true
        local _, cages = FlappyRun.rescuedCount(n.id)
        f.rescued[n.id] = {}; for i = 1, cages do f.rescued[n.id][i] = true end
    end
    st = stage(1, #Zones.nodes(1))
    st.stats.hits = 1
    win(st)
    T.check('flappy', motes > 0 and s1 == 'vuelo_limpio' and got() == 'jefe_netcopter zona_valle primera_jaula',
        ('una etapa sin golpes (%d motas): %s; el jefe con todas las jaulas: %s'):format(motes, s1, got()))

    -- ── el tutorial: al llegar a la meta, no al salir ──
    clean()
    gStateMachine:change('adv_mode_select'); T.wait(0.5)
    T.top().list.items[1].go(); st = T.level()
    gStateMachine:change(st.returnTo); T.wait(0.5)
    local left = got()
    T.top().list.items[1].go(); st = T.level()
    win(st)
    local back = T.name()
    local t1 = got()
    T.reset()
    gStateMachine:change('tutorial_offer', { state = 'main_menu' }); T.wait(0.5)
    T.top():_play(); st = T.level()
    win(st); T.wait(0.3)
    T.check('tutorial', left == '' and t1 == 'tutorial' and back == 'AdventureModeSelectState' and got() == 'tutorial' and T.name() == 'TitleState',
        ('al salir: «%s»; en la meta: «%s» y vuelve a %s; ofrecido al empezar: «%s» y sigue en %s'):format(left, t1, back, got(), T.name()))
    clean()
end
