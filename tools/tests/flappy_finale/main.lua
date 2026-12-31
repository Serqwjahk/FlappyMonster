-- tools/tests/flappy_finale — EL FINAL DE LA CAMPAÑA FLAPPY con el juego real (docs/design/flappy-final-boss-rework.md): la última etapa
-- acaba cuando el Monstruo Malvado cae a la cantera, su película, los resultados y el aviso de que Aventura se ha abierto.
--   pelicula      la 1ª vez: al caer (no antes), destello y la película, sin tocar la meta; luego los resultados y el aviso
--   repetida      ya terminada: al caer, la celebración y los resultados, sin película ni aviso
--   meta_cerrada  tocar la meta mientras cae no acaba nada; al aterrizar, sí
--   muriendo      si el jugador muere justo al vencerlo, reaparece y la etapa acaba igual
--   intocable     desde su último golpe nada le quita vida
--   limite        ni el límite de tiempo del nivel, mientras él cae
--   juego_libre   sin campaña: al caer, la celebración, sin película; y con `endOnBoss` (la prueba de jefes) tampoco acaba antes
--   aviso         la pantalla: el regalo, el candado, los dos botones (a dónde lleva cada uno); capturas en tres anchos y dos idiomas
--   cerrado       el juego cerrado antes de verlo: sale al abrir el menú principal, una vez
--   reintentar    REINTENTAR en los resultados de la 1ª vez: otra vez el jefe, y el aviso sigue pendiente
--   nuevo         la marca NUEVO de AVENTURA, hasta entrar; quien ya la tenía abierta no ve ni aviso ni marca
--   tools/tests/run.sh flappy_finale [CASE=pelicula,aviso]
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
love.filesystem.load('game_main.lua')()
local gameLoad, gameUpdate, gameDraw = love.load, love.update, love.draw
local ORDER = { 'pelicula', 'repetida', 'meta_cerrada', 'muriendo', 'intocable', 'limite', 'juego_libre', 'aviso', 'cerrado', 'reintentar', 'nuevo' }
local PREV = os.getenv('HOME') .. '/FlappyMonster_pruebas/final_flappy/'
local only
if os.getenv('CASE') then only = {}; for c in os.getenv('CASE'):gmatch('[%w_]+') do only[c] = true end end

local fails, press, realInput, co, waitN, fast, shotQ, current, each = 0, {}, nil, nil, 0, 1, {}, '', nil
local function check(ok, msg)
    print(('%-13s %s  %s'):format(current, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end
local function frames(n) waitN = n or 1; coroutine.yield() end
local function wait(s) frames(math.floor(s * 60 + 0.5)) end
local function untilTrue(f, s) for _ = 1, (s or 5) * 60 do if f() then return true end; frames(1) end return f() end
local function push(a, s) press[a] = true; wait(s or 0.05) end
local function shot(name) shotQ[#shotQ + 1] = name; local f = fast; fast = 1; frames(3); fast = f end
local function resize(w, h) love.window.setMode(w, h, { resizable = true, vsync = 0 }); love.resize(w, h); frames(2) end
local function top() return gStateMachine:_top() end
local function name()
    for k, v in pairs(package.loaded) do if type(k) == 'string' and k:match('^src/states/') and v == getmetatable(top()) then return k:match('[^/]+$') end end
    return '?'
end

local Save, FlappySave, FlappyRun, Zones, Campaign, L
local LEVEL = 'assets/levels/oceano_armatoste.json'
local function clean()
    each = nil
    for i = 1, 3 do Save.delete(i); FlappySave.delete(i) end
    for _, f in ipairs({ 'story.sav', 'story.sav.bak' }) do love.filesystem.remove(f) end
    FlappyRun.close()
    L.set('es')
end
-- Una partida con todo hecho menos el jefe final (`done`: también él)
local function save(done)
    clean()
    local d = FlappyRun.open(1, 'normal')
    for z = 1, Zones.count() do
        local ns = Zones.nodes(z)
        for k, n in ipairs(ns) do if done or z < Zones.count() or k < #ns then d.done[n.id] = true end end
    end
    d.world, d.node = Zones.count(), #Zones.nodes(Zones.count())
    FlappyRun.save()
    return d
end
local function ready()
    local Transition = require 'src/ui/menu/Transition'
    if not untilTrue(function() return name() == 'AdventureState' and not Transition.active() end, 12) then return nil end
    local st = top()
    st.card, st.introScene, st.startCd = nil, nil, nil
    frames(2)
    return st
end
local function fromMap()
    local z = Zones.count()
    gStateMachine:change('flappy_map', { world = z, node = #Zones.nodes(z) }); frames(2)
    top():_play()
    return ready()
end
-- Lo mete en la arena, deja pasar la entrada y vence a la máquina y a él: queda en su último golpe ('dying_hold')
local function beat(st)
    local z, boss = st.level.bossZones[1], nil
    for _, e in ipairs(st.enemies) do if e.def.name == 'armatoste' then boss = e end end
    local a = st.level.autoScroll
    a.state, a.x = 'run', z.x0 - 30
    st.player.x, st.player.y = z.x0 + 300, 300
    -- (aletea para quedarse a media altura)
    each = function() if top() == st and st.player.y > 330 and st.player.vy > -60 then press.jump = true end end
    fast = 8
    local function hurtAll() boss:stall(); boss.inv, boss.hp = 0, 1; boss:damage(boss.hp) end
    st.player:grantInvulnerability(60)
    local ok = untilTrue(function() return z.state == 'fight' and boss.state == 'stand' end, 20)
    if ok then boss:onFakeDefeat() end                                  -- (la máquina: sus dos mitades, en armatoste_rules)
    ok = ok and untilTrue(function() return boss.state == 'd_idle' end, 20)
    st.player.invT = 0
    if ok then hurtAll() end
    fast = 1
    check(ok and boss.state == 'dying_hold', ('la pelea llega a su último golpe: %s'):format(boss.state))
    return boss, z
end
local function finishFilm() if name() == 'StoryFilmState' then top():_finish(); wait(0.2) end end
local function results(retry)
    if name() ~= 'StoryResultsState' then return end
    top().t = 999; top():_continue(retry); wait(0.3)
end

local cases = {}
function cases.pelicula()
    save()
    local st = fromMap()
    local boss, z = beat(st)
    local early, landT, t = false, nil, 0
    untilTrue(function()
        t = t + 1 / 60
        if boss.landed and boss.state == 'fleeing' and not landT then landT = t; shot('cae') end
        if top() ~= st and not landT then early = true end
        return top() ~= st
    end, 15)
    local s = name()
    check(not early and landT and s == 'StoryFilmState' and top().film.name == 'flappy_ending' and t - landT < 1.2 and not st.won and st.player.x < z.x1,
        ('cae a los %.1f s y %.2f s después empieza %s (sin meta ni «nivel superado»)'):format(landT or -1, t - (landT or 0), s))
    check(FlappyRun.isDone(Zones.nodes(6)[4].id) and Save.global().adventure == true and Campaign.newsPending(), 'la etapa, hecha; Aventura, abierta y por anunciar')
    finishFilm()
    local r = name(); results()
    check(r == 'StoryResultsState' and name() == 'AdventureUnlockedState', ('luego %s y %s'):format(r, name()))
end
function cases.repetida()
    save(true); Campaign.unlockAdventure()
    local st = fromMap()
    local boss = beat(st)
    local won = untilTrue(function() return st.won or top() ~= st end, 15)
    check(won and st.won and boss.landed and top() == st, 'al caer, la celebración en la propia arena')
    untilTrue(function() return top() ~= st end, 6)
    local r = name(); results()
    check(r == 'StoryResultsState' and name() == 'FlappyMapState', ('sin película ni aviso: %s → %s'):format(r, name()))
end
function cases.meta_cerrada()
    save()
    local st = fromMap()
    local boss = beat(st)
    untilTrue(function() return boss.state == 'fleeing' end, 8)
    local gx, gy
    for r = 1, st.level.tileH do for c = 1, st.level.tileW do if st.level:getDef(c, r).trigger == 'finish' then gx, gy = (c - 0.5) * TILE_PX, (r - 0.5) * TILE_PX end end end
    st.player.x, st.player.y, st.player.vy = gx, math.min(gy, 400), 0
    local ob = st.player:getOuterBounds()
    local touch = st.level:triggerInBox(ob.x, ob.y, ob.w, ob.h, 'finish')
    frames(5)
    check(touch and top() == st and not st.won and not st.endingT and not boss.landed, 'en la meta mientras él cae: no acaba nada')
    untilTrue(function() return top() ~= st end, 8)
    check(boss.landed and name() == 'StoryFilmState', 'al aterrizar, la película: ' .. name())
end
function cases.muriendo()
    local d = save(); d.lives = 5
    local st = fromMap()
    local boss = beat(st)
    st.player.invT = 0
    st.player:die(nil, true); each = nil
    local landedDying = false
    untilTrue(function() if boss.landed and st.player.dying then landedDying = true end return top() ~= st end, 20)
    check(name() == 'StoryFilmState' and st.stats.deaths == 1, ('muere al vencerlo (aterriza con él muriendo: %s) y acaba igual: %s, %d muerte'):format(tostring(landedDying), name(), st.stats.deaths))
end
function cases.intocable()
    save()
    local st = fromMap()
    local boss = beat(st)
    frames(1)                                                    -- (lo venció la prueba, fuera del paso del nivel)
    local hp, n = st.player.hp, 0
    untilTrue(function()
        if top() ~= st then return true end
        if not st.player.dying and not st.endingT then st.player:hurt(1, 0, 0); n = n + 1 end
        return false
    end, 15)
    check(n > 100 and st.player.hp == hp and st.stats.deaths == 0, ('%d golpes desde el último suyo: %d → %d de vida'):format(n, hp, st.player.hp))
end
function cases.limite()
    save()
    local st = fromMap()
    beat(st); frames(1)
    local limit = require('src/world/systems/Sim').limitOf(st.level)
    local lives = st.player.lives
    st.levelTime = limit - 0.05
    local died = false
    untilTrue(function() died = died or st.player.dying; return top() ~= st end, 15)
    check(not died and st.player.lives == lives and name() == 'StoryFilmState', ('a 0,05 s del límite de tiempo mientras cae: vidas %d → %d, %s'):format(lives, st.player.lives, name()))
end
function cases.juego_libre()
    clean()
    for _, mode in ipairs({ 'libre', 'prueba' }) do
        local res
        gStateMachine:change('adventure', { level = LEVEL, returnTo = 'main_menu', endOnBoss = mode == 'prueba', onFinish = function(r) res = r; gStateMachine:change('main_menu') end })
        local st = ready()
        local boss = beat(st)
        local early = false
        untilTrue(function() if st.won and not boss.landed then early = true end return top() ~= st end, 15)
        check(res ~= nil and st.won and not early and not st.endingT, mode .. ': acaba al caer, con su celebración y sin película')
    end
end

local function open(args) gStateMachine:change('adventure_unlocked', args or { back = 'flappy_map', map = { world = 6, node = 4 } }); frames(2); return top() end
function cases.aviso()
    save(true); Campaign.finished()
    check(Campaign.newsPending() and Campaign.isNew(), 'terminar la campaña lo deja por anunciar y con la marca')
    for _, lang in ipairs({ 'es', 'en' }) do
        L.set(lang)
        for _, w in ipairs({ 960, 1600, 1280 }) do
            resize(w, 720)
            local s = open()
            if w == 1280 and lang == 'es' then
                for i, t in ipairs({ 0.35, 1.0, 1.9, 2.35, 2.9, 3.6 }) do
                    untilTrue(function() return s.t >= t end, 6); shot('aviso_' .. i)
                end
            end
            untilTrue(function() return s:ready() end, 8); wait(0.6)
            local over
            for _, r in ipairs(s:boxes()) do if r.x < 0 or r.y < 0 or r.x + r.w > WINDOW_W or r.y + r.h > WINDOW_H then over = r.id end end
            check(not over, ('%s a %d: todo cabe (%s)'):format(lang, w, tostring(over)))
            shot(('aviso_%s_%d'):format(lang, w))
        end
    end
    L.set('es')
    -- una pulsación al principio salta la animación sin elegir; la siguiente elige
    local s = open()
    push('confirm', 0.1); push('confirm', 0.1); push('confirm', 0.1)
    check(top() == s and not s.left and not s:ready(), 'pulsando deprisa no se elige sin querer')
    wait(0.6)
    check(top() == s and s:ready() and not Campaign.newsPending(), 'la primera pulsación salta la animación')
    push('nav_right'); check(s.sel == 2, '→ elige LUEGO'); push('confirm', 1.2)
    check(name() == 'FlappyMapState' and Campaign.isNew(), 'LUEGO → el mapa Flappy: ' .. name())
    s = open(); push('confirm', 0.8); push('confirm', 1.4)
    check(name() == 'StorySlotState' and top().c.id == 'story' and not Campaign.isNew(), 'EMPEZAR → las partidas de Aventura: ' .. name())
    s = open(); push('confirm', 0.8)
    local r = s:buttons()[2]
    s:touchpressed('d', r.x + r.w / 2, r.y + r.h / 2); wait(1.2)
    check(name() == 'FlappyMapState', 'con el dedo, LUEGO: ' .. name())
end
function cases.cerrado()
    save(true); Campaign.finished()
    gStateMachine:change('title'); wait(2.5)
    check(name() == 'TitleState', 'en el título no sale')
    push('confirm', 1.5)
    local first = name()
    if first == 'AdventureUnlockedState' then push('confirm', 0.8); push('nav_right'); push('confirm', 1.2) end
    check(first == 'AdventureUnlockedState' and name() == 'TitleState' and top().menu, ('al abrir el menú: %s; LUEGO → %s'):format(first, name()))
    gStateMachine:change('main_menu'); wait(1.2)
    check(name() == 'TitleState', 'y no vuelve a salir')
end
function cases.reintentar()
    save()
    local st = fromMap()
    beat(st); untilTrue(function() return top() ~= st end, 15)
    finishFilm(); results(true)
    local s2 = ready()
    check(s2 and s2.levelPath == LEVEL and not s2.bossFilm and Campaign.newsPending(), 'REINTENTAR: otra vez el jefe, ya sin película, y el aviso pendiente')
    gStateMachine:change('main_menu'); wait(1.2)
    check(name() == 'AdventureUnlockedState', 'sale en el menú: ' .. name())
end
function cases.nuevo()
    save(true); Campaign.finished(); Campaign.newsSeen()
    gStateMachine:change('main_menu', { select = 'adventure' }); wait(1.2)
    local function mark() for _, it in ipairs(top().list.items) do if it.id == 'adventure' then return it.badge end end end
    local before = mark(); shot('nuevo')
    push('confirm', 1.0)
    local into = name()
    gStateMachine:change('main_menu'); wait(0.5)
    check(before == 'menu.new' and into == 'AdventureModeSelectState' and mark() == nil, ('la marca %s hasta entrar en %s; luego %s'):format(tostring(before), into, tostring(mark())))
    -- quien ya la tenía abierta (terminó antes de haber candado, o la abrió con otra partida)
    save(true)
    gStateMachine:change('main_menu'); wait(1.0)
    local a, m = name(), mark()
    Campaign.finished()
    gStateMachine:change('main_menu'); wait(1.0)
    check(a == 'TitleState' and m == nil and name() == 'TitleState' and mark() == nil, 'con Aventura ya abierta: ni aviso ni marca')
end

function love.load(a)
    gameLoad(a)
    love.audio.setVolume(0)
    love.window.setVSync(0)
    realInput = Input
    Save, FlappySave, FlappyRun = require 'src/story/Save', require 'src/flappy/FlappySave', require 'src/flappy/FlappyRun'
    Zones, Campaign, L = require 'src/flappy/Zones', require 'src/flappy/Campaign', require 'src/core/Lang'
    os.execute('mkdir -p "' .. PREV .. '"')
end
local function nextCase()
    while #ORDER > 0 do
        current = table.remove(ORDER, 1)
        if not only or only[current] then print('— ' .. current); fast = 1; co = coroutine.create(cases[current]); return end
    end
    clean()
    print(fails == 0 and 'RESULTADO: OK' or ('RESULTADO: %d FALLOS'):format(fails))
    love.event.quit(fails == 0 and 0 or 1)
    co = false
end
local function tick()
    if co == false then return end
    if each then each() end
    local now = press; press = {}
    Input = setmetatable({ pressed = function(a) return now[a] or false end, down = function(a) return now[a] or false end, update = function() end },
                         { __index = realInput, __newindex = realInput })
    gameUpdate(1 / 60)
    Input = realInput
    waitN = waitN - 1
    if waitN > 0 then return end
    if not co or coroutine.status(co) == 'dead' then nextCase(); return end
    local ok, err = coroutine.resume(co)
    if not ok then check(false, tostring(err)); print(debug.traceback(co)) end
end
function love.update() for _ = 1, fast do tick() end end
function love.draw()
    gameDraw()
    if #shotQ > 0 then
        local n = table.remove(shotQ, 1)
        love.graphics.captureScreenshot(function(img)
            local f = io.open(PREV .. n .. '.png', 'wb')
            if f then f:write(img:encode('png'):getString()); f:close() end
        end)
    end
end
