-- SALAS PEQUEÑAS para los casos de «quién mató a quién»: un nivel de datos, sus entidades y un jugador de verdad
-- (PlayerAdventure), sin el estado del nivel. Los hechos que cuenta la simulación (src/core/Facts.lua) se apuntan en `log`.
local Level     = require 'src/world/level/Level'
local Entities  = require 'src/world/entities/Entities'
local TileCodec = require 'src/world/tiles/TileCodec'
local PA        = require 'src/player/PlayerAdventure'
local Carry     = require 'src/world/systems/Carry'
local Sim       = require 'src/world/systems/Sim'
local Core      = require 'src/world/entities/base/BombCore'
local okF, Facts = pcall(require, 'src/core/Facts')
if not okF then Facts = {} end                       -- (aún sin ellos: los casos fallan, no se rompen)

local A = { DT = 1 / 60, Facts = Facts }
local UP = { present = true, dir = TileCodec.DIR_UP }
A.SPIKES = TileCodec.encode(0, false, { nil, nil, UP, UP })

-- Una sala de W × H con suelo y paredes; `put` = { { col, fila, tile }, … }; `ents` = colocaciones. → level, entidades, jugador
function A.room(W, H, put, ents)
    local tiles = {}
    for r = 1, H do
        tiles[r] = {}
        for c = 1, W do tiles[r][c] = (r == H or c == 1 or c == W) and 1 or 0 end
    end
    for _, p in ipairs(put or {}) do tiles[p[2]][p[1]] = p[3] end
    local level = Level.fromData({ name = 'test', width = W, height = H, playerStart = { 2, H - 1 }, tiles = tiles, entities = ents or {} })
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    for _, e in ipairs(es) do e.levelRef = level end
    level.liveEntities, level.players = es, {}
    local pa = PA:new(1.5 * TILE_PX, (H - 1.5) * TILE_PX)
    return level, es, pa
end

function A.add(level, type, x, y, props)
    local e = Entities.create({ type = type, col = 3, row = 3, props = props or {} })
    e.levelRef, e.x, e.y = level, x, y
    if e.state == 'reserve' or not e.alive then e:appearAt(x, y) end
    table.insert(level.liveEntities, e)
    return e
end

-- `n` pasos de las entidades (las mismas que en la partida: Sim.stepEntities); `each()` en cada uno → corta con true
function A.step(level, n, each)
    level.buryReady, level.wakeReady = true, true
    for _ = 1, n do
        Sim.stepEntities(level, level.liveEntities, A.DT, nil, false)
        if each and each() then return true end
    end
end

-- Escucha los hechos mientras corre `fn` → la lista { name, by, data }
function A.listen(fn)
    local log = {}
    Facts.sink = function(name, by, data) log[#log + 1] = { name = name, by = by, data = data } end
    local ok, err = xpcall(fn, debug.traceback)
    Facts.sink = nil
    if not ok then error(err, 0) end
    return log
end
function A.kills(log, e)
    local out = {}
    for _, f in ipairs(log) do if f.name == 'kill' and (not e or f.data.type == e.typeName) then out[#out + 1] = f end end
    return out
end

-- El jugador hace algo de verdad (las reglas de Interactions y de Carry)
local function contact(level, pa) Entities.interactions.run(pa, level.liveEntities, {}) end
function A.fallOn(level, pa, e, phase)
    pa.gpLanded, pa.gpPhase, pa.gpT, pa.onGround = false, phase, 0, false
    pa.x, pa.vx, pa.vy = e.x, 0, 420
    local b = e:getInnerBounds()
    local h = pa:getOuterBounds().h
    pa.y = b.y - h / 2 + 3; pa.prevY = pa.y - 7
    contact(level, pa)
    pa.gpPhase = nil
end
-- (el impacto de un ground pound a `dx` px de e, con los pies a su altura)
function A.poundNear(level, pa, e, dx)
    local b = e:getOuterBounds()
    local h = pa:getOuterBounds().h
    pa.x, pa.y = e.x + (dx or 0), b.y + b.h - h / 2
    pa.vx, pa.vy, pa.onGround, pa.gpPhase, pa.gpLanded, pa.gpZoneDone = 0, 0, true, nil, true, false
    pa.invT = 9
    local reaches = Entities.interactions.poundReaches(pa, e)       -- (¿lo alcanza?)
    contact(level, pa)
    pa.gpLanded = false
    return reaches
end
-- (coge algo y lo lanza; sale desde (x, y) hacia `dir`)
function A.throw(level, pa, e, x, y, dir)
    pa.facing = dir
    Carry.pickUp(pa, e)
    Carry.throw(pa, e)
    e.x, e.y = x, y
end
function A.bomb(level, x, y, fuse)
    local b = A.add(level, 'bombobject', x, y)
    b.props.fuseTime = fuse or 0.05
    return b
end
A.Carry, A.Core = Carry, Core

-- ¿Muerto? (no «explotando»: una bomba que estalla no la ha vencido nadie)
local GONE = { dead = true, dead_fling = true, dead_burst = true, gone = true }
function A.dead(e) return GONE[e.state] == true or (not e.alive and e.state ~= 'exploding') end
return A
