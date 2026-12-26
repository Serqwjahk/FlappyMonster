-- LAS DE LA CAMPAÑA FLAPPY: la carga plena, la raqueta, los 16 power-ups, la tienda (comprar, el especial de cada una) y la
-- historia del mercader, por donde pasan de verdad: volando en una etapa y con los botones de la tienda; y lo que no las da
return function(T)
    local A = require 'src/achievements/Achievements'
    local Credit = require 'src/achievements/Credit'
    local FlappyRun, FlappySave, Zones = require 'src/flappy/FlappyRun', require 'src/flappy/FlappySave', require 'src/flappy/Zones'
    local Powerups = require 'src/world/powerups/Powerups'
    local Banner = require 'src/ui/AchievementBanner'
    local PX = TILE_PX
    local bad, n = {}, 0
    local function same(what, a, b) n = n + 1; if a ~= b then bad[#bad + 1] = ('%s: %s en vez de %s'):format(what, tostring(a), tostring(b)) end end
    local function clean() for i = 1, 3 do FlappySave.delete(i) end; FlappyRun.close(); T.reset() end
    T.fast = 4

    -- una sala volando: sin cámara automática, el jugador donde se le pone
    local function flight(ents, counts, inv)
        local tiles = {}
        for r = 1, 11 do tiles[r] = {}; for c = 1, 40 do tiles[r][c] = 0 end end
        love.filesystem.write('arena_logros.json', require('libs/json').encode({ name = 'arena', width = 40, height = 11, playerStart = { 6, 5 }, tiles = tiles,
            entities = ents or {}, foliage = {}, vents = {}, flappy = true, background = 'valley' }))
        gStateMachine:change('adventure', { level = 'arena_logros.json', returnTo = 'title', noCard = true, counts = counts, powerups = inv })
        local st = T.level()
        return st, st.player
    end

    -- ── El ataque especial: con 4 cargas no, con 5 sí; en juego libre tampoco ──
    clean()
    local function special(charge, counts)
        local st, pa = flight(nil, counts)
        pa.charge = charge; T.press('special'); T.frames(3)
        local fired = (pa.charge or 0) == 0
        gStateMachine:change('title'); T.frames(2)
        return fired and A.has('carga_plena')
    end
    same('con 4 cargas', special(4, 'flappy'), false)
    same('con 5, donde no cuenta', special(5, nil), false)
    same('con 5 cargas', special(5, 'flappy'), true)

    -- ── La raqueta: el foco se rompe con su propio tiro; con una ráfaga del jugador no es lo mismo ──
    local function lamp(racket)
        local st, pa = flight({ { type = 'searchlight', col = 18, row = 1, props = { mount = 'up', swing = 30, period = 4 } } }, 'flappy')
        local e
        for _, o in ipairs(st.enemies) do if o.typeName == 'searchlight' then e = o end end
        if not racket then e:onSpecialHit(1, pa, 1) end
        local down = T.untilTrue(function()
            if racket then pa:grantEffect('racket'); pa.x, pa.y, pa.vx, pa.vy = 17.5 * PX, 5 * PX, 0, -200; pa.hp = pa.hpMax end
            return not e.alive or e.SPECIAL_DEATH[e.state] or e.state == 'dead' or e.state == 'broken'
        end, 20)
        T.frames(3)
        gStateMachine:change('title'); T.frames(2)
        return down
    end
    same('un foco roto con la ráfaga', lamp(false) and A.has('raqueta'), false)
    same('un foco roto con su tiro', lamp(true) and A.has('raqueta'), true)

    -- ── Los 16 power-ups, con las teclas de la rueda ──
    T.reset()
    local list, at = Powerups.forMode('flappy'), 1
    same('power-ups de Flappy', #list, 16)
    local st, pa = flight(nil, 'flappy', { items = function() return list[at] and { { id = list[at].id, count = 1 } } or {} end, spend = function() return true end })
    local before
    for i = 1, #list do
        at = i
        pa.charge = 0; pa.x, pa.y, pa.vx, pa.vy, pa.hp = 6 * PX, 5 * PX, 0, 0, pa.hpMax
        pa.shield, pa.decoy, pa.effects = false, nil, nil
        T.press('wheel_1'); T.frames(2)
        if i == #list - 1 then before = A.progress('catalogo') end
    end
    same('usados 15', before, 15)
    same('usados los 16', A.has('catalogo'), true)
    gStateMachine:change('title'); T.frames(2)
    T.reset()
    A.out('story').mark('powerups', 'heart')
    same('uno usado en Aventura', A.progress('catalogo'), 0)

    -- ── La tienda ──
    clean()
    local d = FlappyRun.open(1, 'normal')
    local function shop(z, sel)
        gStateMachine:change('flappy_shop', { zone = z, selected = sel })
        local s = T.top()
        T.untilTrue(function() return not s.anim:busy() end, 5)
        return s
    end
    local s = shop(1, 1)
    d.wallet = 0
    T.press('confirm'); T.press('confirm')
    same('sin puntos', A.has('segundo_cliente'), false)
    d.wallet = 1e6
    T.press('confirm'); T.press('nav_down'); T.press('confirm')              -- (CANCELAR)
    same('cancelar', A.has('segundo_cliente'), false)
    s = shop(1, 2); T.press('confirm'); T.press('confirm')                    -- (uno que rota)
    same('comprar', A.has('segundo_cliente'), true)
    same('uno que rota no es el de la tienda', A.progress('solo_aqui'), 0)
    for z = 1, 6 do
        d.inventory = {}
        s = shop(z, 1); T.press('confirm'); T.press('confirm')
        if z == 5 then same('cinco tiendas', A.progress('solo_aqui'), 5) end
    end
    same('las seis tiendas', A.has('solo_aqui'), true)
    local before9
    -- la historia del mercader: hablándole; el capítulo 10 es el último
    s = shop(1, 1); s:_pick(0)
    T.untilTrue(function()
        if s:_talking() then s:_talk() end
        if (d.shopStory or 0) == 9 and not before9 then before9 = A.progress('historia_mercader') end
        if (d.shopStory or 0) >= 10 then return true end
        T.press('confirm')
    end, 60)
    same('nueve capítulos', before9, 9)
    same('los diez', A.has('historia_mercader'), true)

    -- ── Lo ya oído en las partidas de antes: una vez, callado ──
    local function credit(k)
        T.reset()
        for i = 1, 3 do FlappySave.delete(i) end
        local data = FlappyRun.open(1, 'easy')
        data.shopStory = k; FlappyRun.save(); FlappyRun.close()
        while Banner.current and Banner.current() do T.frames(5) end
        Credit.run()
        return A.has('historia_mercader'), A.progress('historia_mercader')
    end
    local h9, p9 = credit(9)
    same('de antes, nueve', h9, false); same('de antes, nueve: lleva', p9, 9)
    same('de antes, los diez', (credit(10)), true)
    clean()
    love.filesystem.remove('arena_logros.json')
    T.check('flappy', #bad == 0, #bad == 0 and ('%d comprobaciones'):format(n) or table.concat(bad, ' · '))
end
