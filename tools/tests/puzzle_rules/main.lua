-- tools/tests/puzzle_rules — LAS SALAS DE PUZLES (docs/design/puzzle-rooms.md), caso a caso. Los de reglas, en salas hechas
-- a mano con el paso de verdad (Sim.step) y un jugador real con mandos de prueba; los de la pantalla, con el juego entero.
--   muro_*       el muro agrietado (`breakBy = ram`) se rompe embistiéndolo por los cuatro lados; `cols` = su ancho
--   el Aplastador, EMPUJADO (una casilla cada vez): cabezazo, culetazo, lado, una_a_una, atraviesa, dos_juntos, quieto
--   …y LANZADO por su Activador: lanza_4 (las 4 direcciones), otra_vez, ladrillos, golpe, encima, dos, lento, enemigos
--   tools/tests/run.sh puzzle_rules     (CASE=nombre: solo ese; SHOT=1 guarda capturas en <save>/)
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
love.filesystem.load('game_main.lua')()
local gameLoad = love.load
local T = TILE_PX
local DT = 1 / 60
local SW_OFF = 14
local SHOT = os.getenv('SHOT') == '1'

local Level = require 'src/world/level/Level'
local Entities = require 'src/world/entities/Entities'
local Interactions = require 'src/world/entities/base/Interactions'
local PlayerAdventure = require 'src/player/PlayerAdventure'
local Sim = require 'src/world/systems/Sim'
local stub = require('src/network/Protocol').newInputStub()

local fails = 0
local function check(case, ok, msg)
    print(('%-14s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

-- ── Salas a mano ────────────────────────────────────────────────────────────────────────────────────────────────────
-- Las reglas corren con Input y Sound de prueba (los globales se cambian mientras dura el caso)
local played = {}
local function count(n) played[n] = (played[n] or 0) + 1 end
local soundStub = setmetatable({ play = count, playAt = count }, { __index = function() return function() end end })

-- Sala W x H: suelo (fila H), techo (fila 1) y paredes; `blocks` = { {c, r[, tile]}, ... }
local function room(W, H, ents, blocks, links, rooms)
    local tiles = {}
    for r = 1, H do
        local row = {}
        for c = 1, W do row[c] = (r == 1 or r == H or c == 1 or c == W) and 1 or 0 end
        tiles[r] = row
    end
    for _, b in ipairs(blocks or {}) do tiles[b[2]][b[1]] = b[3] or 1 end
    local level = Level.fromData({ name = 't', width = W, height = H, playerStart = { 2, H - 1 },
                                   tiles = tiles, entities = ents or {}, links = links, rooms = rooms })
    local es = {}
    for i, pl in ipairs(level.entities) do
        local e = Entities.create(pl)
        if e then e.placeIdx = i; es[#es + 1] = e end
    end
    level.liveEntities, level.players = es, {}
    for _, e in ipairs(es) do if e.wantsLevel then e.levelRef = level end end
    return level, es
end

local function clearInput() for k in pairs(stub.state) do stub.state[k] = false end end
-- Un jugador con los PIES en y (px)
local function player(level, x, feet)
    clearInput()
    local pa = PlayerAdventure:new(x, feet - 60)
    level.players[#level.players + 1] = pa
    local b = pa:getOuterBounds()
    pa.y = pa.y + feet - (b.y + b.h)
    return pa
end

-- `secs` s del paso de verdad (el mismo que AdventureState y el servidor); `dt` opcional; `each()` true = corta
local function step(level, es, secs, each, dt)
    dt = dt or DT
    local h = { prune = true }
    h.players = function()
        for _, pa in ipairs(level.players) do pa:update(dt, level); Interactions.run(pa, es, {}) end
    end
    h.interactions = function() for _, pa in ipairs(level.players) do Interactions.run(pa, es, {}) end end
    for _ = 1, math.max(1, math.floor(secs / dt + 0.5)) do
        Sim.step(level, es, dt, h)
        if each and each() then return true end
    end
end

local function cx(c) return (c - 0.5) * T end                          -- (centro de una casilla)

-- Dibujo de una sala (SHOT=1): bloques y entidades, en <save>/<file>
local function shot(level, es, file)
    if not SHOT then return end
    local cv = love.graphics.newCanvas(level.tileW * T, level.tileH * T)
    love.graphics.setCanvas(cv); love.graphics.clear(0.3, 0.42, 0.34, 1)
    level:render(0, 0)
    for _, e in ipairs(es) do if e.alive then e:render(0, 0) end end
    for _, pa in ipairs(level.players) do pa:render(0, 0) end
    love.graphics.setCanvas()
    cv:newImageData():encode('png', file)
    print('guardado ' .. love.filesystem.getSaveDirectory() .. '/' .. file)
end

local cases, ORDER = {}, {}
local function case(name, fn) cases[name] = fn; ORDER[#ORDER + 1] = name end

-- ── El muro agrietado ───────────────────────────────────────────────────────────────────────────────────────────────
local function wall(col, row, rows, cols)
    return { type = 'crackwall', col = col, row = row, props = { breakBy = 'ram', rows = rows, cols = cols } }
end

-- Algo quieto de una casilla que embiste (cualquier entidad vale: ramInto es de la base)
local function rammer(level, es, col, row)
    local e = Entities.create({ type = 'gummy', col = col, row = row, props = {} })
    e.outerW, e.outerH = T, T
    function e:getOuterBounds() return { x = (col - 1) * T, y = (row - 1) * T, w = T, h = T } end
    es[#es + 1] = e
    return e
end

case('muro_vertical', function()
    for _, d in ipairs({ { dir = -1, row = 6, name = 'desde abajo' }, { dir = 1, row = 4, name = 'desde arriba' } }) do
        local level, es = room(12, 9, { wall(5, 5, 1, 3) })
        local ram = rammer(level, es, 7, d.row)
        local got = ram:ramInto(level, d.dir, 8, 'y')
        check('muro_vertical', got == true and es[1].state == 'broken', ('%s: %s, muro %s'):format(d.name, tostring(got), es[1].state))
    end
    local level, es = room(12, 9, { wall(5, 5, 1, 3) })
    local got = rammer(level, es, 7, 7):ramInto(level, -1, 8, 'y')
    check('muro_vertical', got == false and es[1].state == 'intact', 'a dos casillas no lo toca')
end)

case('muro_ancho', function()
    local level, es = room(12, 9, { wall(5, 5, 1, 3) })
    local b = es[1]:getOuterBounds({})
    check('muro_ancho', b.x == 4 * T and b.y == 4 * T and b.w == 3 * T and b.h == T,
          ('su caja: %d,%d de %dx%d'):format(b.x, b.y, b.w, b.h))
    local pa = player(level, cx(7), 3 * T)
    step(level, es, 1)
    local pb = pa:getOuterBounds()
    check('muro_ancho', pa.onGround and math.abs(pb.y + pb.h - 4 * T) <= 1, ('de pie en su tercera columna: pies en %.0f'):format(pb.y + pb.h))
end)

case('muro_igual', function()
    local level, es = room(12, 9, { wall(5, 8, 3) })
    local b = es[1]:getOuterBounds({})
    check('muro_igual', b.x == 4 * T and b.y == 5 * T and b.w == T and b.h == 3 * T, 'sin `cols`, la caja de siempre')
    check('muro_igual', rammer(level, es, 4, 7):ramInto(level, 1, 8) == true and es[1].state == 'broken', 'y de lado se rompe como siempre')
end)

-- ── El Aplastador, empujado ─────────────────────────────────────────────────────────────────────────────────────────
local function crusher(col, row, dir, id) return { type = 'crusher', col = col, row = row, props = { dir = dir, id = id } } end
local DROP, BRICK, BOMB_ROCK = 10, 12, require('src/world/tiles/TileCodec').encode(71)

-- ¿Está quieto y justo en el centro de su casilla?
local function centred(e) return e.x == cx(e.cc) and e.y == cx(e.cr) end
local function where(e) return ('(%s,%s) %s'):format(tostring(e.cc), tostring(e.cr), tostring(e.state)) end

local function headbutt(level, es, secs)
    stub.state.jump, stub.state.jump_pressed = true, true
    step(level, es, secs or 0.5)
    clearInput()
end
-- (de pie: salta y, arriba, ground pound)
local function pound(level, es)
    stub.state.jump, stub.state.jump_pressed = true, true
    step(level, es, 0.25)
    clearInput()
    stub.state.crouch_pressed = true
    step(level, es, 0.9)
    clearInput()
end

case('cabezazo', function()
    local level, es = room(16, 10, { crusher(8, 6) }, { { 8, 9 } })
    player(level, cx(8), 8 * T)
    headbutt(level, es)
    check('cabezazo', es[1].cr == 5 and es[1].cc == 8 and centred(es[1]), 'sube una casilla: ' .. where(es[1]))
    local level2, es2 = room(16, 10, { crusher(8, 6) }, { { 8, 9 } })
    level2.canBreak = false
    player(level2, cx(8), 8 * T)
    headbutt(level2, es2)
    check('cabezazo', es2[1].cr == 6, 'en el cliente online no se mueve solo')
end)

case('culetazo', function()
    local level, es = room(16, 10, { crusher(8, 6) })
    local pa = player(level, cx(8), 5 * T)
    step(level, es, 0.2)
    pound(level, es)
    check('culetazo', es[1].cr == 7 and centred(es[1]) and pa.onGround and pa.standBody == es[1],
          ('baja una casilla: %s; el jugador, encima: %s'):format(where(es[1]), tostring(pa.standBody == es[1])))
end)

case('lado', function()
    -- (una plataforma bajo las columnas 5-7: el jugador anda por ella contra su costado)
    local function scene()
        local level, es = room(16, 10, { crusher(8, 6) }, { { 5, 7 }, { 6, 7 }, { 7, 7 } })
        local pa = player(level, 7 * T - 22, 6 * T)
        step(level, es, 0.2)
        return level, es, pa
    end
    local level, es, pa = scene()
    stub.state.right = true
    step(level, es, 0.15)
    local early = es[1].cc == 8 and es[1].state == 'rest'
    local pose = (pa.pushPoseT or 0) > 0
    step(level, es, 0.3)
    clearInput()
    step(level, es, 0.3)
    check('lado', early and es[1].cc == 9 and es[1].cr == 6 and centred(es[1]),
          ('antes de 0,2 s quieto: %s; después, una casilla: %s'):format(tostring(early), where(es[1])))
    check('lado', pose, 'con la pose de empujar')
    -- (0,1 s tocándolo, soltar, 0,1 s: no se suma)
    local l2, e2 = scene()
    for _ = 1, 4 do
        stub.state.right = true; step(l2, e2, 0.12); clearInput(); step(l2, e2, 0.1)
    end
    check('lado', e2[1].cc == 8, 'a toques cortos no se mueve')
    -- (en el aire: cayendo a su lado con la dirección pulsada)
    local l3, e3 = room(16, 30, { crusher(8, 15) })
    local p3 = player(l3, 7 * T - 22, 10 * T)
    stub.state.right = true
    step(l3, e3, 2, function() return p3.onGround end)
    clearInput()
    check('lado', e3[1].cc == 8, 'desde el aire, nunca')
end)

case('una_a_una', function()
    local floor = {}
    for c = 3, 14 do floor[#floor + 1] = { c, 7 } end
    local level, es = room(16, 10, { crusher(8, 6) }, floor)
    player(level, 6 * T, 6 * T)
    step(level, es, 0.2)
    stub.state.right = true
    local ok, seen, last = true, {}, 8
    step(level, es, 2.2, function()
        local e = es[1]
        if e.state == 'rest' and not centred(e) then ok = false end
        if e.cc ~= last then
            if e.cc ~= last + 1 then ok = false end
            last = e.cc; seen[#seen + 1] = e.cc
        end
    end)
    clearInput()
    check('una_a_una', ok and #seen >= 3, ('empujando sin parar, casilla a casilla: %s'):format(table.concat(seen, ' ')))
end)

case('atraviesa', function()
    local level, es = room(16, 10, { crusher(8, 6) }, { { 8, 9 }, { 8, 5, DROP } })
    player(level, cx(8), 8 * T)
    headbutt(level, es)
    check('atraviesa', es[1].cr == 5, 'sube a través de una plataforma: ' .. where(es[1]))
    -- lo que lo para: piedra, puerta, caja y otro Aplastador (encima de él)
    for name, setup in pairs({
        piedra = { { crusher(8, 6) }, { { 8, 9 }, { 8, 5 } } },
        puerta = { { crusher(8, 6), { type = 'door', col = 8, row = 5, props = { id = 5, height = 1 } } }, { { 8, 9 } } },
        caja   = { { crusher(8, 6), { type = 'box', col = 8, row = 5 } }, { { 8, 9 } } },
        otro   = { { crusher(8, 6), crusher(8, 5) }, { { 8, 9 } } },
    }) do
        played = {}
        local l2, e2 = room(16, 10, setup[1], setup[2])
        player(l2, cx(8), 8 * T)
        headbutt(l2, e2, 0.4)
        check('atraviesa', e2[1].cr == 6 and e2[1].state == 'rest' and centred(e2[1]) and played.crusherStuck == 1,
              ('%s lo para: %s, sonido sordo ×%d'):format(name, where(e2[1]), played.crusherStuck or 0))
    end
    -- (empujando de lado sin parar contra algo: un solo golpe sordo)
    played = {}
    local l3, e3 = room(16, 10, { crusher(8, 6) }, { { 5, 7 }, { 6, 7 }, { 7, 7 }, { 9, 6 } })
    player(l3, 6 * T, 6 * T)
    step(l3, e3, 0.1)
    stub.state.right = true
    step(l3, e3, 2)
    clearInput()
    check('atraviesa', e3[1].cc == 8 and played.crusherStuck == 1, ('empujar 2 s contra un tope suena ×%d'):format(played.crusherStuck or 0))
end)

case('dos_juntos', function()
    local function moved(es) return (es[1].cr ~= 6 and 1 or 0) + (es[2].cr ~= 6 and 1 or 0) end
    for _, off in ipairs({ -3, 0, 3 }) do
        local level, es = room(18, 10, { crusher(8, 6), crusher(9, 6) }, { { 8, 9 }, { 9, 9 } })
        player(level, 8 * T + off, 8 * T)
        headbutt(level, es, 0.4)
        local l2, e2 = room(18, 10, { crusher(8, 6), crusher(9, 6) })
        player(l2, 8 * T + off, 5 * T)
        step(l2, e2, 0.2)
        pound(l2, e2)
        check('dos_juntos', moved(es) == 1 and moved(e2) == 1, ('centrado en la junta %+d px: cabezazo mueve %d, ground pound mueve %d')
              :format(off, moved(es), moved(e2)))
    end
end)

case('dibujo', function()
    if not SHOT then return end
    local level, es = room(16, 10, { crusher(4, 5, 'right'), crusher(6, 5, 'left'), crusher(8, 5, 'up'), crusher(10, 5, 'down'),
                                     crusher(12, 5, 'right'), wall(14, 9, 3), wall(4, 7, 1, 3) }, { { 7, 7 }, { 8, 7 } })
    player(level, cx(8), 9 * T)
    step(level, es, 0.2)
    es[2].state, es[2].deadTimer = 'slide', 0; es[5].stuckT = 0.2
    shot(level, es, 'puzzle_rules.png')
end)

case('quieto', function()
    local level, es = room(16, 10, { crusher(8, 9), { type = 'gust', col = 5, row = 9 }, { type = 'conveyor', col = 8, row = 9, props = {} } })
    step(level, es, 5)
    check('quieto', es[1].cc == 8 and es[1].cr == 9 and centred(es[1]), 'ni el viento ni una cinta lo mueven: ' .. where(es[1]))
    local l2, e2 = room(16, 10, { crusher(8, 4) })
    step(l2, e2, 3)
    check('quieto', e2[1].cr == 4 and centred(e2[1]), 'y en el aire no cae')
end)

-- ── El Aplastador, lanzado ──────────────────────────────────────────────────────────────────────────────────────────
-- Su Activador está siempre en (3,3) y va conectado al id 1 (hay más de uno: {3,3} → 1, {5,3} → 2)
local LINKS = { { col = 3, row = 3, to = 1 }, { col = 5, row = 3, to = 2 } }
local function withSwitches(blocks)
    local b = { { 3, 3, SW_OFF }, { 5, 3, SW_OFF } }
    for _, x in ipairs(blocks or {}) do b[#b + 1] = x end
    return b
end
local function fire(level, id) level:hitTile(id == 2 and 5 or 3, 3, 'head') end

-- (Aplastador en (10,10); muro agrietado a 4 casillas; piedra a 7)
local FOUR = {
    { dir = 'right', wall = function() return wall(14, 11, 3) end, stone = { 17, 10 }, stop = { 16, 10 } },
    { dir = 'left',  wall = function() return wall(6, 11, 3) end,  stone = { 3, 10 },  stop = { 4, 10 } },
    { dir = 'up',    wall = function() return wall(9, 6, 1, 3) end, stone = { 10, 3 }, stop = { 10, 4 } },
    { dir = 'down',  wall = function() return wall(9, 14, 1, 3) end, stone = { 10, 17 }, stop = { 10, 16 } },
}
local function launchFour(name, dt)
    for _, d in ipairs(FOUR) do
        local level, es = room(20, 20, { crusher(10, 10, d.dir, 1), d.wall() }, withSwitches({ d.stone }), LINKS)
        step(level, es, 0.5, nil, dt)
        fire(level)
        step(level, es, 0.3, nil, dt)
        local warned = es[1].state == 'angry' and es[1].cc == 10 and es[1].cr == 10
        step(level, es, 1.2, nil, dt)
        local e = es[1]
        check(name, warned and es[2].state == 'broken' and e.state == 'rest' and centred(e) and e.cc == d.stop[1] and e.cr == d.stop[2],
              ('%s: avisa %s, muro %s, para en %s'):format(d.dir, tostring(warned), es[2].state, where(e)))
    end
end
case('lanza_4', function() launchFour('lanza_4') end)
case('lento', function() launchFour('lento', 1 / 20) end)

case('otra_vez', function()
    local level, es = room(20, 12, { crusher(8, 8, 'right', 1) }, withSwitches(), LINKS)
    local e = es[1]
    step(level, es, 0.5)
    check('otra_vez', e.state == 'rest' and e.cc == 8, 'al empezar no sale solo')
    fire(level); step(level, es, 2)
    local first = e.cc == 19 and e.state == 'rest'
    e.cc, e.x = 8, cx(8)                                                  -- (recolocado)
    fire(level); step(level, es, 2)                                       -- (ON → OFF)
    check('otra_vez', first and e.cc == 19 and e.state == 'rest', 'se lanza al pasar a ON y otra vez al pasar a OFF')
    fire(level, 2); step(level, es, 1)
    check('otra_vez', e.cc == 19 and (played.crusherAngry or 0) == 2, 'el Activador de otro no le hace nada')
end)

case('ladrillos', function()
    local level, es = room(20, 12, { crusher(6, 8, 'right', 1) }, withSwitches({ { 9, 8, BRICK }, { 10, 8, BRICK }, { 11, 8, BRICK }, { 15, 8, BOMB_ROCK } }), LINKS)
    step(level, es, 0.5); fire(level); step(level, es, 2)
    local left = 0
    for c = 9, 11 do if level:getDef(c, 8).name == 'breakable' then left = left + 1 end end
    check('ladrillos', left == 0 and level:getDef(15, 8).name == 'bomb_rock' and es[1].cc == 14,
          ('rompe los tres (quedan %d); la roca de bomba lo para: %s'):format(left, where(es[1])))
    -- (contra su propio Activador: no lo golpea)
    local l2, e2 = room(20, 12, { crusher(9, 3, 'left', 1) }, withSwitches(), LINKS)
    step(l2, e2, 0.5); fire(l2); step(l2, e2, 2)
    check('ladrillos', e2[1].cc == 6 and l2:getDef(5, 3).name == 'switch_off', 'un Activador lo para y no cambia: ' .. where(e2[1]))
end)

case('golpe', function()
    local level, es = room(24, 12, { crusher(5, 11, 'right', 1) }, withSwitches(), LINKS)
    local pa = player(level, cx(12), 11 * T)
    step(level, es, 0.5)
    local hp, maxStep, x0 = pa.hp, 0, pa.x
    fire(level)
    step(level, es, 2.5, function() maxStep = math.max(maxStep, math.abs(pa.x - x0)); x0 = pa.x end)
    check('golpe', hp - pa.hp == 1 and not pa.dying and maxStep <= 24 and es[1].cc == 23,
          ('quita %d; el jugador nunca salta de sitio (máx. %.0f px por paso); él sigue: %s'):format(hp - pa.hp, maxStep, where(es[1])))
end)

case('encima', function()
    local level, es = room(16, 12, { crusher(5, 11, 'right', 1) }, withSwitches(), LINKS)
    local pa = player(level, 15 * T - 24, 11 * T)                         -- (pegado a la pared: donde se para)
    step(level, es, 0.5)
    local hp, maxStep, x0 = pa.hp, 0, pa.x
    fire(level)
    step(level, es, 3, function() maxStep = math.max(maxStep, math.abs(pa.x - x0)); x0 = pa.x end)
    local e = es[1]
    check('encima', e.cc == 15 and e.state == 'settle' and hp - pa.hp == 1 and maxStep <= 24 and not pa.dying,
          ('para donde está el jugador y espera sin ser sólido: %s, quita %d, salto máx. %.0f px'):format(where(e), hp - pa.hp, maxStep))
    stub.state.left = true
    step(level, es, 1)
    clearInput()
    step(level, es, 0.3)
    check('encima', e.state == 'rest' and pa.x < 14 * T and hp - pa.hp == 1, 'al salir el jugador vuelve a ser sólido: ' .. where(e))
    stub.state.right = true
    step(level, es, 1.5)
    clearInput()
    local b = pa:getOuterBounds()
    check('encima', b.x + b.w <= 14 * T + 1, 'y ya no se atraviesa')
end)

case('dos', function()
    local function scene() return room(22, 12, { crusher(4, 8, 'right', 1), crusher(10, 8, 'up', 2), wall(16, 9, 3) }, withSwitches(), LINKS) end
    local level, es = scene()
    step(level, es, 0.5); fire(level); step(level, es, 2)
    check('dos', es[1].cc == 9 and es[2].cc == 10 and es[3].state == 'intact', 'B estorba: A para a su lado ' .. where(es[1]))
    local l2, e2 = scene()
    step(l2, e2, 0.5); fire(l2, 2); step(l2, e2, 1.5); fire(l2, 1); step(l2, e2, 2)
    check('dos', e2[2].cr == 2 and e2[3].state == 'broken' and e2[1].cc == 21, 'con B lanzado antes, A rompe el muro: ' .. where(e2[1]))
    -- (los dos a la vez, de frente)
    local l3, e3 = room(22, 12, { crusher(4, 8, 'right', 1), crusher(17, 8, 'left', 2) }, withSwitches(), LINKS)
    step(l3, e3, 0.5); fire(l3, 1); fire(l3, 2); step(l3, e3, 2)
    check('dos', e3[2].cc - e3[1].cc == 1 and centred(e3[1]) and centred(e3[2]), ('de frente, uno junto al otro: %s %s'):format(where(e3[1]), where(e3[2])))
end)

case('enemigos', function()
    local level, es = room(24, 12, { crusher(5, 11, 'right', 1), { type = 'gummy', col = 12, row = 11, props = { movement = 'static' } } },
                           withSwitches(), LINKS)
    step(level, es, 0.5)
    local g, flew = es[2], false
    fire(level)
    step(level, es, 2, function() if g.state == 'stunned' or g.state == 'dead_fling' then flew = true end end)
    check('enemigos', flew and es[1].cc >= 22, ('el Gummy sale despedido: %s; él no se para: %s'):format(tostring(flew), where(es[1])))
end)

function love.load(a)
    gameLoad(a)
    for _, cb in ipairs({ 'mousemoved', 'mousepressed', 'mousereleased', 'wheelmoved', 'touchpressed',
                          'touchmoved', 'touchreleased', 'focus' }) do love[cb] = function() end end
    love.audio.setVolume(0)
    local only = os.getenv('CASE')
    local realInput, realSound = Input, Sound
    for _, n in ipairs(ORDER) do
        if not only or only == n then
            played = {}
            Input, Sound = stub, soundStub
            local ok, err = xpcall(cases[n], debug.traceback)
            Input, Sound = realInput, realSound
            if not ok then check(n, false, 'error: ' .. tostring(err)) end
        end
    end
    print(fails == 0 and 'TODO OK' or ('FALLOS: ' .. fails))
    love.event.quit(fails == 0 and 0 or 1)
end
