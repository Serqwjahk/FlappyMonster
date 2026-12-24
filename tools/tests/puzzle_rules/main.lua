-- tools/tests/puzzle_rules — LAS SALAS DE PUZLES (docs/design/puzzle-rooms.md), caso a caso. Los de reglas, en salas hechas
-- a mano con el paso de verdad (Sim.step) y un jugador real con mandos de prueba; los de la pantalla, con el juego entero.
--   muro_*       el muro agrietado (`breakBy = ram`) se rompe embistiéndolo por los cuatro lados; `cols` = su ancho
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
