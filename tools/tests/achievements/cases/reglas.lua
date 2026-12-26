-- LAS CONDICIONES (src/achievements/Checks.lua), con partidas y resultados inventados: justo por debajo de cada límite, en
-- él y pasado; y cada fila mira solo lo de su modo
return function(T)
    local C = require 'src/achievements/Catalog'
    local Checks = require 'src/achievements/Checks'
    local Save, FlappySave = require 'src/story/Save', require 'src/flappy/FlappySave'
    local Worlds, Zones = require 'src/story/Worlds', require 'src/flappy/Zones'
    local Collect, Shards = require 'src/story/Collect', require 'src/story/Shards'
    local bad, n, used = {}, 0, {}
    -- `want`: true / false; `what`: el caso, para el informe
    local function is(id, what, ctx, want)
        n = n + 1
        used[id] = used[id] or {}; used[id][want] = true
        local row = C.get(id)
        local got = row and Checks.met(row, ctx)
        if (got == true) ~= want then bad[#bad + 1] = ('%s, %s: %s'):format(id, what, tostring(got)) end
    end
    local function story(diff, f) local d = Save.new(diff or 'easy'); if f then f(d) end; return { campaign = 'story', data = d } end
    local function flight(diff, f) local d = FlappySave.new(diff or 'easy'); if f then f(d) end; return { campaign = 'flappy', data = d } end
    local function fin(d, id, rating, grade) d.done[id] = true; d.best[id] = { rating = rating or 70, grade = grade or 'B', score = 1 } end

    -- islas: todos sus niveles, el jefe y el bonus GANADO (y solo la suya)
    for w = 1, Worlds.count() do
        local W, nodes = Worlds.get(w), Worlds.nodes(w)
        local id = 'isla_' .. W.id
        local function all(d) for _, k in ipairs(nodes) do fin(d, k.id) end; d.bonus[W.bonus] = { won = true } end
        is(id, 'entera', story('easy', all), true)
        is(id, 'sin ganar el bonus', story('easy', function(d) all(d); d.bonus[W.bonus] = { played = 2 } end), false)
        is(id, 'sin el jefe', story('easy', function(d) all(d); d.done[W.boss], d.best[W.boss] = nil, nil end), false)
        is(id, 'tras un Game Over (queda su nota)', story('easy', function(d) all(d); for _, k in ipairs(nodes) do d.done[k.id] = nil end end), true)
        is('isla_' .. Worlds.get(w % Worlds.count() + 1).id, 'con otra entera', story('easy', all), false)
    end
    -- la historia, por dificultad: la suya o más
    local ORDER = require('src/core/Difficulty').ORDER
    for i, have in ipairs(ORDER) do
        for k, want in ipairs(ORDER) do
            is('fin_' .. want, 'acabada en ' .. have, story(have, function(d) fin(d, 'ruta_del_espejo') end), i >= k)
        end
    end
    is('fin_easy', 'sin acabar', story('xtra', function(d) fin(d, 'huida_del_espejo') end), false)
    -- jefes: cada uno, el suyo (y es de verdad un nivel de su campaña con jefe)
    for _, r in ipairs(C.ALL) do
        if r.check == 'level' then
            local mk, other = r.mode == 'flappy' and flight or story, r.mode == 'flappy' and story or flight
            is(r.id, 'vencido', mk('easy', function(d) fin(d, r.arg) end), true)
            is(r.id, 'sin vencer', mk('easy', function(d) fin(d, 'valle_soleado') end), false)
            is(r.id, 'en la otra campaña', other('easy', function(d) fin(d, r.arg) end), false)
            local known = r.mode == 'flappy' and Zones.find(r.arg) or select(2, Worlds.worldOf(r.arg)) == 'story'
            local j = require('libs/json').decode(love.filesystem.read(Worlds.path(r.arg)))
            local boss = #(j.bossZones or {}) > 0 or j.nextLevel ~= nil
            if not known or not boss then bad[#bad + 1] = r.id .. ': ' .. r.arg .. ' no es un nivel con jefe de su campaña' end
        end
    end
    is('jefe_furia', 'un jefe en Xtra', story('xtra', function(d) fin(d, 'guarida_cangrejo_rey') end), true)
    is('jefe_furia', 'un jefe en Extremo', story('extreme', function(d) fin(d, 'reino_gummy') end), false)
    is('jefe_furia', 'Xtra sin jefe', story('xtra', function(d) fin(d, 'valle_soleado') end), false)
    -- notas
    local levels = {}
    for w = 1, Worlds.count() do for _, k in ipairs(Worlds.nodes(w)) do levels[#levels + 1] = k.id end end
    local function grades(s, a) return story('easy', function(d) for i = 1, s + a do fin(d, levels[i], i <= s and 96 or 90, i <= s and 'S' or 'A') end end) end
    is('diez_s', '9 S y 5 A', grades(9, 5), false); is('diez_s', '10 S', grades(10, 0), true)
    for _, k in ipairs({ { 'isla_nota', story, Worlds.nodes(2) }, { 'zona_nota', flight, Zones.nodes(2) } }) do
        local function avg(v, miss) return k[2]('easy', function(d) for i, nd in ipairs(k[3]) do if i ~= miss then fin(d, nd.id, v) end end end) end
        is(k[1], 'media 85', avg(85), true); is(k[1], 'media 84', avg(84), false); is(k[1], 'media 100 sin el primero', avg(100, 1), false)
    end
    is('isla_nota', 'una zona Flappy', flight('easy', function(d) for _, nd in ipairs(Zones.nodes(1)) do fin(d, nd.id, 100) end end), false)
    -- salidas secretas
    local exits = {}
    for _, e in ipairs(Worlds.allSecrets()) do if e.exit then exits[#exits + 1] = e.level end end
    local function found(k) return story('easy', function(d) for i = 1, k do d.found[exits[i]] = true end; d.done.isla_del_groove = true end) end
    is('salida_1', 'ninguna', found(0), false); is('salida_1', 'una', found(1), true)
    is('salida_todas', '12', found(12), false); is('salida_todas', 'todas', found(#exits), true)
    -- (los secretos que NO se abren por una salida no cuentan)
    is('salida_1', 'un secreto sin salida', story('easy', function(d) d.found.isla_del_groove = true end), false)
    -- puzles y la Colección
    for _, p in ipairs(Collect.puzzles()) do
        is('puzle_' .. p.world, 'todas sus piezas', story('easy', function(d) for _, c in ipairs(p.pieces) do d.collect[c.id] = true end end), true)
        is('puzle_' .. p.world, 'menos una', story('easy', function(d) for i, c in ipairs(p.pieces) do if i > 1 then d.collect[c.id] = true end end end), false)
    end
    for _, diff in ipairs({ 'easy', 'xtra' }) do
        local function museum(miss)
            return story(diff, function(d)
                fin(d, 'ruta_del_espejo')
                for _, c in ipairs(Collect.LIST) do d.collect[c.id] = true end
                for _, s in ipairs(Shards.ORDER) do for _, id in ipairs(Shards.ids(s, Shards.isXtra(diff))) do d.shards[id] = true end end
                for _, f in ipairs(Collect.FILMS) do d.films[f] = true end
                if miss == 'item' then d.collect[Collect.LIST[1].id] = nil elseif miss == 'film' then d.films.mind = nil
                elseif miss == 'shard' then for _, id in ipairs(Shards.ids(Shards.ORDER[2], Shards.isXtra(diff))) do d.shards[id] = nil end
                elseif miss == 'end' then d.done.ruta_del_espejo = nil end
            end)
        end
        is('coleccion', 'todo', museum(), true)
        for _, m in ipairs({ 'item', 'film', 'shard', 'end' }) do is('coleccion', 'falta: ' .. m, museum(m), false) end
    end
    -- (la cuenta es la de la pantalla de la Colección)
    do
        local Run = require 'src/story/Run'
        local St = require('src/states/story/StoryCollectionState')
        local ctx = story('easy', function(d) d.films.chase = true; d.shards[tostring(Shards.ORDER[1])] = true; for i = 1, 5 do d.collect[Collect.LIST[i].id] = true end end)
        Run.slot, Run.data = nil, ctx.data
        local st, h, t = St:new(), 0, 0
        st:enter({})
        for _, tab in ipairs({ 'items', 'shards', 'puzzles', 'films' }) do local a, b = st:countOf(tab); h, t = h + a, t + b end
        local mh, mt = Collect.museum(ctx.data)
        Run.close()
        T.check('museo', h == mh and t == mt and h > 0, ('la pantalla cuenta %d / %d y el logro %d / %d'):format(h, t, mh, mt))
    end
    -- Flappy: la campaña por dificultad, las zonas con sus jaulas, la primera
    local FD = FlappySave.DIFFICULTIES
    for i, have in ipairs(FD) do for k, want in ipairs(FD) do
        is('vuelo_' .. want, 'acabada en ' .. have, flight(have, function(d) fin(d, 'oceano_armatoste') end), i >= k)
    end end
    is('vuelo_easy', 'sin el último jefe', flight('hard', function(d) fin(d, 'oceano_3') end), false)
    local FlappyRun = require 'src/flappy/FlappyRun'
    for z = 1, Zones.count() do
        local function zone(miss)
            return flight('easy', function(d)
                for _, nd in ipairs(Zones.nodes(z)) do
                    if miss ~= 'jefe' or not nd.boss then fin(d, nd.id) end
                    local _, cages = FlappyRun.rescuedCount(nd.id, d)
                    d.rescued[nd.id] = {}
                    for i = 1, cages do if not (miss == 'jaula' and i == 1) then d.rescued[nd.id][i] = true end end
                end
            end)
        end
        local id = 'zona_' .. Zones.get(z).id
        is(id, 'todo', zone(), true); is(id, 'sin una jaula de cada etapa', zone('jaula'), false); is(id, 'sin el jefe', zone('jefe'), false)
    end
    is('primera_jaula', 'ninguna', flight('easy', function(d) d.rescued.pantano_1 = {} end), false)
    is('primera_jaula', 'una', flight('easy', function(d) d.rescued.pantano_1 = { [7] = true } end), true)

    -- lo de UN nivel
    local function res(mk, level, r, extra)
        local ctx = mk('easy', function(d) fin(d, level) end)
        ctx.level = level
        ctx.result = { hits = 0, deaths = 0, allHits = 0, allDeaths = 0, lives = 3, hp = 3, stars = 0, starsTotal = 0, motes = 0, motesTotal = 0, resets = 0 }
        ctx.summary = { rating = 60, grade = 'C', fails = 0 }
        for k, v in pairs(r or {}) do ctx.result[k] = v end
        for k, v in pairs(extra or {}) do if k == 'fails' or k == 'rating' then ctx.summary[k] = v else ctx[k] = v end end
        return ctx
    end
    for _, k in ipairs({ { 'sin_rasguno', story, 'valle_soleado' }, { 'vuelo_limpio', flight, 'pantano_1' }, { 'jefe_intocable', story, 'reino_gummy' }, { 'jefe_intocable', flight, 'valle_redcoptero' } }) do
        local boss = k[1] == 'jefe_intocable' or nil
        is(k[1], 'limpio', res(k[2], k[3], { boss = boss }), true)
        is(k[1], 'un golpe', res(k[2], k[3], { boss = boss, hits = 1, allHits = 1 }), false)
        is(k[1], 'una muerte', res(k[2], k[3], { boss = boss, deaths = 1, allDeaths = 1 }), false)
        is(k[1], 'un golpe en la primera mitad', res(k[2], k[3], { boss = boss, allHits = 1 }), false)
    end
    is('sin_rasguno', 'nivel con jefe', res(story, 'reino_gummy', { boss = true }), false)
    is('sin_rasguno', 'etapa Flappy', res(flight, 'pantano_1'), false)
    is('sin_rasguno', 'partida bonus', res(story, 'isla_flotante', { won = true, score = 5, botScore = 4 }, { bonus = true }), false)
    is('jefe_intocable', 'nivel sin jefe', res(story, 'valle_soleado'), false)
    is('vuelo_limpio', 'nivel de Aventura', res(story, 'valle_soleado'), false)
    for _, k in ipairs({ { 'todas_estrellas', story, 'valle_soleado', 'stars' }, { 'todas_motas', flight, 'valle_pilares_1', 'motes' } }) do
        local tot = k[4] .. 'Total'
        is(k[1], 'no hay ninguna', res(k[2], k[3]), false)
        is(k[1], '4 de 5', res(k[2], k[3], { [k[4]] = 4, [tot] = 5 }), false)
        is(k[1], '5 de 5', res(k[2], k[3], { [k[4]] = 5, [tot] = 5 }), true)
    end
    is('por_los_pelos', 'última vida y un corazón', res(story, 'valle_soleado', { lives = 1, hp = 1 }), true)
    is('por_los_pelos', 'última vida, dos corazones', res(story, 'valle_soleado', { lives = 1, hp = 2 }), false)
    is('por_los_pelos', 'dos vidas, un corazón', res(story, 'valle_soleado', { lives = 2, hp = 1 }), false)
    is('a_ciegas', 'a oscuras sin linterna', res(story, 'templo_del_eco', { dark = true }), true)
    is('a_ciegas', 'con linterna', res(story, 'templo_del_eco', { dark = true, lit = true }), false)
    is('a_ciegas', 'de día', res(story, 'valle_soleado'), false)
    is('puzle_a_la_primera', 'a la primera', res(story, 'corral_aplastador', { rooms = true }), true)
    is('puzle_a_la_primera', 'un reinicio', res(story, 'corral_aplastador', { rooms = true, resets = 1 }), false)
    is('puzle_a_la_primera', 'una muerte', res(story, 'corral_aplastador', { rooms = true, deaths = 1 }), false)
    is('puzle_a_la_primera', 'sin salas', res(story, 'valle_soleado'), false)
    local function duel(a, b, won) return res(story, 'isla_flotante', { won = won, score = a, botScore = b }, { bonus = true }) end
    is('sin_rival', '20 a 10', duel(20, 10, true), true); is('sin_rival', '19 a 10', duel(19, 10, true), false)
    is('sin_rival', 'perdida', duel(20, 10, false), false)
    is('sin_rival', 'un nivel', res(story, 'valle_soleado', { score = 900 }), false)
    for _, k in ipairs({ { story, 'valle_soleado' }, { flight, 'pantano_1' } }) do
        is('terco', '9 muertes', res(k[1], k[2], { deaths = 4 }, { fails = 5 }), false)
        is('terco', '10 en varias visitas', res(k[1], k[2], { deaths = 3 }, { fails = 7 }), true)
        is('terco', '10 antes', res(k[1], k[2], {}, { fails = 10 }), true)
        is('drama', 'nota 25', res(k[1], k[2], {}, { rating = 25 }), false)
        is('drama', 'nota 24', res(k[1], k[2], {}, { rating = 24 }), true)
    end
    is('drama', 'una partida bonus', res(story, 'isla_flotante', { won = true, score = 1, botScore = 0 }, { bonus = true, rating = 10 }), false)
    -- el tutorial: solo lo suyo
    local tut = { campaign = 'tutorial', level = 'tutorial', result = res(story, 'valle_soleado', { stars = 2, starsTotal = 2, lives = 1, hp = 1 }).result }
    for _, r in ipairs(C.LIST) do if r.kind == 'P' then is(r.id, 'en el tutorial', tut, r.id == 'tutorial') end end
    is('tutorial', 'en la historia', res(story, 'valle_soleado'), false)

    -- cada fila de progreso tiene su condición y se ha visto que se cumple y que no
    for _, r in ipairs(C.ALL) do
        if r.kind == 'P' and r.step <= C.STEP then
            local u = used[r.id] or {}
            if not (u[true] and u[false]) then bad[#bad + 1] = r.id .. ' sin probar las dos caras' end
        end
    end
    T.check('reglas', #bad == 0, ('%d casos, %d mal%s'):format(n, #bad, #bad > 0 and ': ' .. table.concat(bad, ' · ', 1, math.min(6, #bad)) or ''))
end
