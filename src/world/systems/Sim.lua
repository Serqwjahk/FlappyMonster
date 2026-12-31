-- src/world/systems/Sim.lua
-- El PEGAMENTO de la simulación que comparten un jugador (AdventureState) y el servidor (server/srv/sim.lua): las
-- piezas del paso que antes eran dos copias a mano, y desde 0.5.185 EL ORDEN DEL PASO (Sim.step): antes cada bucle
-- llevaba el suyo y lo que funcionaba en un jugador podía ir distinto online. Las REGLAS siguen en su sitio
-- (Interactions, BossZones, AutoScroll...).
local Entities   = require 'src/world/entities/Entities'
local Push       = require 'src/world/systems/Push'
local AutoScroll = require 'src/world/systems/AutoScroll'
local BossZones  = require 'src/world/systems/BossZones'
local Difficulty = require 'src/core/Difficulty'
local OddMinds   = require 'src/world/systems/OddMinds'
local Interactions = require 'src/world/entities/base/Interactions'
local Prof       = require 'src/core/Prof'         -- (el desglose del medidor de rendimiento: apagado, no hace nada)
local Carry      = require 'src/world/systems/Carry'
local PointAreas = require 'src/world/systems/PointAreas'
local TimerSwitch = require 'src/world/systems/TimerSwitch'
local Rooms      = require 'src/world/systems/Rooms'

local Sim = {}

Sim.TIME_LIMIT = 600        -- s: el límite de un nivel; al llegar, mueren todos con todas sus vidas
-- El límite de ESTE nivel: el suyo (`timeLimit` en el JSON: niveles de prueba cortos, 0.5.215) o el de siempre
function Sim.limitOf(level) return (level and level.timeLimit) or Sim.TIME_LIMIT end

-- Antes de mover a los jugadores: los cuerpos sólidos (jefes, cajas, platillos) y lo que sopla
function Sim.bodies(level, entities)
    -- (listas propias del paso, reutilizadas: el bot pone las suyas en solidBodies / pushers y no se tocan)
    level._solidBuf = Entities.solidBodies(entities, level._solidBuf)
    level._pushBuf = Push.collect(entities, level._pushBuf)
    level.solidBodies, level.pushers = level._solidBuf, level._pushBuf
    level.bodiesGen = (level.bodiesGen or 0) + 1                  -- (el índice por franjas de Level:bodyAt se rehace)
end

-- Dónde reaparece quien murió: con cámara automática, en el centro de lo que se ve; en una zona de jefe con el suelo
-- roto, en un sitio firme de la zona; si no, su punto de control (lo deja como estaba)
function Sim.respawnPoint(level, pa)
    local rx, ry = AutoScroll.respawnPoint(level)
    if not rx then rx, ry = BossZones.respawnPoint(level, pa) end
    if not rx then rx, ry = AutoScroll.stopSpawn(level, pa.spawnX) end      -- (cámara automática ya parada: no se vuelve atrás)
    if rx then pa.spawnX, pa.spawnY = rx, ry end
end

-- LAS ENTIDADES ESPERAN AL JUGADOR (el usuario, 2026-12-16; docs/entities/overview.md § Waking up): lo colocado en el
-- nivel no empieza a moverse ni a hacer sus ciclos hasta que un jugador se acerca (antes, los icebergs que lleva el
-- viento y demás llegaban "gastados"). Despierta cuando un jugador está a menos de WAKE_X casillas en horizontal y
-- WAKE_Y en vertical (más que media pantalla: se despierta antes de verse). No duermen: lo que
-- nace durante la partida (proyectiles, súbditos), las de Entity:alwaysAwake() y nada hasta el primer paso CON jugadores
-- (las pruebas que simulan sin jugador lo tienen todo despierto). El primer paso las actualiza todas una vez (lo que preparan en su primer update).
-- Lo mismo en un jugador y en el servidor (este es el paso de los dos); el cliente online solo dibuja lo que llega.
Sim.WAKE_X, Sim.WAKE_Y = 18, 12

local function nearAPlayer(e, players)
    local wx, wy = Sim.WAKE_X * TILE_PX, Sim.WAKE_Y * TILE_PX
    for _, pa in ipairs(players) do
        if e.room and pa.room == e.room then return true end         -- (una sala de puzle despierta entera: Rooms)
        if math.abs((pa.x or 0) - (e.x or 0)) <= wx and math.abs((pa.y or 0) - (e.y or 0)) <= wy then return true end
    end
    return false
end

-- Y LO QUE QUEDA MUY ATRÁS SE DUERME OTRA VEZ, tal como está (rendimiento en consola, 2026-12-31: al final de un nivel todo lo que
-- se había pasado seguía andando — Cavernas de Cristal: 28 estrellas y 19 enemigos a pantallas de distancia —). No vuelve a su
-- sitio ni se reinicia: sigue donde estaba cuando un jugador se acerca (WAKE_X / WAKE_Y). Solo ENEMIGOS y cosas de coger
-- COLOCADOS en el nivel, de los que ya podían dormir (ni `alwaysAwake`, ni conectados, ni de una sala), tranquilos (andando o
-- quietos: ni muriendo, ni helados, ni volando por los aires), sin nadie que los lleve ni un cuerpo que se mueva debajo, y con
-- todos los jugadores lejos también de su SITIO. Mecanismos y trampas no: una plataforma tiene que volver a por quien la espera.
-- Se mira de vez en cuando (NAP_EVERY pasos; cada una en el suyo).
Sim.NAP_X, Sim.NAP_Y, Sim.NAP_EVERY = 30, 22, 32

local function canNap(e)
    local d = e.def
    if not d or e.room or e.renderShots or e.shotsLive then return false end
    if e.napState then return true end                 -- (un tipo que dice en qué estado puede dormirse: la sombra, la caja)
    return d.category == 'Enemigos' or (d.category == 'Objetos' and d.pickup ~= nil and not e.carryable)
end
local function napTime(e, level, players)
    if not e.alive or e.carriedBy or e.odd or e.launchedPrev then return false end
    local st = e.state
    if st ~= 'walk' and st ~= 'idle' and st ~= e.napState then return false end
    local wx, wy = Sim.NAP_X * TILE_PX, Sim.NAP_Y * TILE_PX
    local hx, hy = ((e.col or 0) - 0.5) * TILE_PX, ((e.row or 0) - 0.5) * TILE_PX
    for i = 1, #players do
        local px, py = players[i].x or 0, players[i].y or 0
        if math.abs(px - e.x) < wx and math.abs(py - e.y) < wy then return false end
        if math.abs(px - hx) < wx and math.abs(py - hy) < wy then return false end
    end
    if e.flying or not (e.moving or e.napState) then return true end
    return e.onGround ~= false and not level:bodyAt(e.x, e.y + (e.outerH or TILE_PX) / 2 + 4, e)
end

-- Un paso de las entidades, cada una a su ritmo (la dificultad). `emit(x, y)` pone de dónde salen sus sonidos (nil al
-- acabar); `prune` quita las que murieron (salvo los súbditos de reserva de un jefe, que él reutiliza)
-- ENTERRADAS (2026-12-16, la arena sospechosa): lo colocado DENTRO de un bloque que entierra (`buries` en su tile)
-- empieza fuera de juego — como una de reserva: alive = false, estado 'buried' (así no se dibuja, no choca, no se coge
-- y el cliente online lo ve igual) — hasta que el bloque se rompe (Level:unbury, desde breakTile). Se mira una vez, en
-- el primer paso.
function Sim.buryOne(level, e)
    if not (e.col and e.row and e.alive) then return end
    local d = level:getDef(e.col, e.row)
    if d and d.buries then e.buried, e.buriedState, e.alive, e.state = true, e.state, false, 'buried' end
end
function Sim.buryPlaced(level, entities)
    level.buryReady = true
    for _, e in ipairs(entities) do Sim.buryOne(level, e) end
end

function Sim.stepEntities(level, entities, dt, emit, prune)
    level.liveEntities = entities                    -- (obstáculos entre entidades)
    require('src/world/entities/base/Entity').newStep(entities)   -- (las listas por capacidad, de nuevo: Entity.liveWith)
    if not level.buryReady then Sim.buryPlaced(level, entities) end
    local players = level.players
    local active = players and #players > 0
    local turn = (level.napTurn or 0) + 1
    level.napTurn = turn
    for i = #entities, 1, -1 do
        local e = entities[i]
        if e.naps and active and not e.dormant and (turn + i) % Sim.NAP_EVERY == 0 and napTime(e, level, players) then
            e.dormant = true
        end
        if e.dormant and active and nearAPlayer(e, players) then e.dormant = false end
        if not e.dormant and not e.buried then       -- (dormida se queda dormida aunque no haya nadie: todos muertos)
            if emit then emit(e.x, e.y) end
            if e.odd or level.mirror then OddMinds.update(e, level, Difficulty.dt(e, dt))   -- (la mente del espejo: sus rarezas)
            elseif not (e.stepSkip and e:stepSkip(level)) then e:update(Difficulty.dt(e, dt), level) end   -- (`stepSkip`: quieta y sin nada que hacer, no cuesta)
            if prune and not e.alive and not e.summonOf then table.remove(entities, i) end
        end
    end
    if emit then emit(nil, nil) end
    -- (el primer paso con jugadores: desde ahora duerme lo colocado que está lejos)
    if active and not level.wakeReady then
        level.wakeReady = true
        for _, e in ipairs(entities) do
            if not (e.alwaysAwake and e:alwaysAwake(level)) then
                e.naps = canNap(e)
                if not nearAPlayer(e, players) then e.dormant = true end
            end
        end
    end
end

-- El impacto del ground pound de `pa` empuja a los OTROS jugadores que alcanza (Interactions.poundReaches).
-- `each(o, fn)` opcional: cómo hacerlo (el servidor, con el sonido a nombre de nadie y desde el empujado)
function Sim.poundPlayers(pa, others, each)
    if not pa.gpLanded then return end
    for _, o in ipairs(others) do
        if o ~= pa and not o.dying and Interactions.poundReaches(pa, o) then
            local push = function() o:knockback(o.x >= pa.x and 1 or -1) end
            if each then each(o, push) else push() end
        end
    end
end

-- ── EL PASO: uno, en el mismo orden para un jugador (AdventureState) y para el servidor (server/srv/sim.lua) ───────
-- Es el orden que ya tenía el servidor (el que obliga el juego en red: cada jugador choca con lo que VEÍA justo al
-- moverse, y otra vez cuando ya se movieron las entidades). Lo que es solo de uno de los dos va en `h` (ganchos):
--   1  h.floods()                    el agua de las inundaciones (un jugador: su reloj; el servidor: el del tick)
--   2  Sim.bodies                    cuerpos sólidos y lo que sopla
--   3  h.players()                   mover a los jugadores; cada uno, al moverse: oxígeno, 1ª PASADA de choques con
--                                    las entidades y las metas. Devolver 'stop' corta el paso (el bonus terminó)
--   4  Carry.step                    coger / lanzar (level.players)
--   4b Rooms.step                  salas de puzle: en cuál está cada jugador; al entrar, h.roomEnter(pa, sala)
--   5  level:update                  ON/OFF pendientes, hielo fino, bloques golpeados, burbujas
--   5b TimerSwitch                   la cuenta del Botón temporizador y las estrellas que coge cada jugador:
--                                    h.timerStars(pa, { {x, y}, ... }) (puntos y efectos de cada uno)
--   6  Sim.stepEntities              las entidades (h.emit: de dónde salen sus sonidos; h.prune: quitar las muertas)
--   7  h.afterEntities()             (opcional; el servidor: daño de prueba, la historia para compensar el lag)
--   8  PointAreas.update             zonas de puntos: h.zonePlayers() quién cuenta, h.zonePoints(pa, pts)
--   9  h.bosses()                    las zonas de jefe (llegadas, inicio y fin de cada pelea)
--  10  h.autoScroll()                la cámara automática
--  11  h.interactions()              2ª PASADA de choques: una entidad que se movió alcanza a un jugador quieto
--  12  Rooms.finish                  lo que cambia la lista de objetos y espera al final (el ensayo de la Campana del Eco)
-- Devuelve false si h.players cortó el paso.
function Sim.step(level, entities, dt, h)
    if h.floods then h.floods() end
    if level.rooms and level.rooms[1] and not level.roomsReady then Rooms.capture(level, entities) end   -- (antes de que nada cambie)
    Sim.bodies(level, entities)
    Prof.start('jugador')
    local stop = h.players() == 'stop'
    Prof.stop('jugador')
    if stop then return false end
    Carry.step(level, level.players or {}, entities)
    Rooms.step(level, level.players or {}, entities, h.roomEnter)
    Prof.start('nivel')
    level:update(dt)
    Prof.stop('nivel')
    if level.timerSw then
        TimerSwitch.update(level, dt)
        for _, pa in ipairs(level.players or {}) do
            local got = TimerSwitch.collect(level, pa)
            if got and h.timerStars then h.timerStars(pa, got) end
        end
    end
    Prof.start('entidades')
    Sim.stepEntities(level, entities, dt, h.emit, h.prune)
    Prof.stop('entidades')
    if h.afterEntities then h.afterEntities() end
    if h.zonePlayers then PointAreas.update(level, dt, h.zonePlayers(), h.zonePoints) end
    if h.bosses then h.bosses() end
    if h.autoScroll then h.autoScroll() end
    Prof.start('choques')
    if h.interactions then h.interactions() end
    Prof.stop('choques')
    Rooms.finish(level, entities)
    return true
end

return Sim
