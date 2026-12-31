-- src/world/entities/Entities.lua
-- Catálogo de entidades del nivel (enemigos, NPCs...). Juego, servidor y
-- editor hacen require de este módulo.
--
-- ── Añadir una entidad nueva (receta) ────────────────────────────────────────
--  1. Crea src/world/entities/types/<categoría>/<nombre>.lua (enemies, bosses, traps, mechanisms, items, directors):
--       local Entity = require 'src/world/entities/base/Entity'
--       local Bat = Entity.extend(Entity, { walkFps = 8, walkFrames = 2 })
--       function Bat.loadAssets() ... end        -- sprites
--       function Bat.sizeImage() return img end  -- tamaño de la hitbox
--       function Bat:render(camX, camY) ... end
--       return { name='bat', label='Murcielago', category='Enemigos', class=Bat,
--                defaults = { movement='fly', speed=90 },    -- props comunes
--                props = { ... },                            -- props propias
--                editor = { sprite='assets/...png' } }
--  2. Añade "<categoría>/<nombre>" a TYPES abajo.
--  Listo: se puede colocar en el editor con todas sus propiedades (movimiento,
--  ruta, hostilidad, puntos...) y funciona en un jugador y online.
--
-- JEFES: heredan de entities/Boss.lua (vida, golpes, muerte, red) y se
-- colocan dentro de una zona de jefe (world/BossZones.lua). Ver types/mirror.lua.
--
-- Propiedades comunes a todas: EntityTypes.COMMON. Comportamiento común y
-- hooks para comportamiento propio: entities/Entity.lua. Reglas de combate:
-- entities/Interactions.lua.

local EntityTypes  = require 'src/world/entities/base/EntityTypes'
local Interactions = require 'src/world/entities/base/Interactions'
local Props        = require 'src/world/entities/base/Props'
local Seen         = require 'src/world/systems/Seen'

local TYPES = { 'enemies/gummy', 'enemies/crabby', 'traps/spikefall', 'traps/glowbomb', 'traps/netshot', 'items/star', 'items/flapcharge', 'items/cage', 'mechanisms/crackwall', 'items/extralife', 'items/checkpoint',
                'enemies/mortar', 'traps/rainspike', 'directors/spikerain', 'mechanisms/trampoline', 'enemies/crabbytramp',
                'mechanisms/flood', 'mechanisms/pointarea', 'mechanisms/bosswall', 'bosses/mirror', 'bosses/mirror_hero', 'bosses/miniboss1', 'bosses/megacrabby', 'enemies/pufferfish', 'mechanisms/bossglass', 'enemies/bomb', 'items/bombobject',
                'traps/cryo', 'bosses/snowboss', 'mechanisms/phaseblock', 'enemies/crabby_ice', 'bosses/megacrabby_ice', 'enemies/gummy_ice', 'bosses/megagummy', 'bosses/giantpuffer', 'bosses/gianthopper', 'bosses/groovecrab', 'enemies/gloomy', 'bosses/megagloomy', 'enemies/hopper',
                'enemies/gummy_magma', 'enemies/crabby_fortress', 'enemies/gummy_cave', 'enemies/gummy_fortress',
                'enemies/crabby_river', 'enemies/crabby_lava', 'enemies/crabby_cave', 'bosses/mirrorchase', 'items/apple',
                'directors/bossdrops', 'directors/crabmashup', 'items/box', 'mechanisms/scale', 'enemies/gust', 'items/seed', 'mechanisms/blizzard', 'mechanisms/geyser',
                'enemies/beetle', 'bosses/giantbeetle', 'enemies/rollbug', 'enemies/balloon', 'enemies/gummy_jungle', 'enemies/crabby_jungle',
                'enemies/mole', 'enemies/piranha', 'enemies/carnivoreplant', 'enemies/penguin',
                'mechanisms/iceberg', 'traps/avalanche', 'mechanisms/cablecar', 'mechanisms/door',
                'enemies/scorpion', 'bosses/giantscorpion', 'bosses/carnqueen', 'bosses/tifon', 'bosses/netcopter', 'traps/netlauncher', 'items/snowball_ball', 'items/hint',
                'mechanisms/metronome', 'traps/clapspikes', 'mechanisms/beatspring', 'traps/orbitstars', 'bosses/metrogolem', 'bosses/orrery',
                'enemies/gummy_star', 'enemies/crabby_star', 'items/helmet', 'mechanisms/bubbles', 'mechanisms/timerswitch', 'mechanisms/gravityzone', 'items/thundercrate', 'mechanisms/conveyor',
                'items/key', 'items/spikebox', 'mechanisms/dispenser', 'items/powerup', 'items/flagthief',
                'mechanisms/mirror_shadow', 'mechanisms/void', 'mechanisms/echobell', 'mechanisms/freezehole',
                'mechanisms/balloonfish', 'items/pump',
                'traps/gasbubble', 'traps/vine', 'traps/sparklamp',   -- (el gas del Pantano, Flappy: 2026-12-21)
                'traps/swampspit', 'bosses/swampsucker', 'items/mote',
                'mechanisms/sandstorm', 'traps/sandfall', 'traps/mirage', 'traps/sandshot', 'bosses/sandblaster',
                'traps/snowbranch', 'traps/resin', 'traps/logchute', 'traps/sawblade', 'traps/loglob', 'bosses/pinechopper',   -- (la Taiga, Flappy zona 4: 2026-12-23)
                'traps/icespike', 'traps/frostjet', 'traps/iceshot', 'traps/searchlight', 'mechanisms/whiteout',
                'mechanisms/lightcrystal', 'traps/snowlob', 'bosses/icebreaker',   -- (la Tundra, Flappy zona 5: 2026-12-23)
                'mechanisms/swell', 'mechanisms/quarry', 'traps/leapfish', 'traps/waterspout', 'traps/cannonball', 'traps/gunboat',
                'bosses/armatoste',   -- (el Océano, Flappy zona 6: 2026-12-23)
                'mechanisms/exitgate', 'traps/junklob', 'traps/flakshell',   -- (la reja de salida, Flappy: 2026-12-23)
                'mechanisms/crusher', 'mechanisms/roomreset', 'mechanisms/plate',
                'mechanisms/trailgummy', 'mechanisms/burrow', 'mechanisms/popblock', 'mechanisms/turnarrow', 'traps/popspikes',   -- (el Aplastador y el botón de reinicio, las salas de puzles: 2026-12-24)
                'mechanisms/launcher', 'mechanisms/grate',   -- (los de la Jungla: 2026-12-25)
                'mechanisms/corner', 'mechanisms/magnet' }   -- (los de la Fortaleza y la Costa Helada: 2026-12-25)
                          --          -- (el Desierto, Flappy zona 3: 2026-12-23)
                          --       -- (el jefe del Pantano, Flappy: Plan 6)
                    -- (el pez globo que se monta y su inflador: 2026-12-21)
                  -- (el agujero que se congela y la Campana del Eco: 2026-12-20) (el vacío: 2026-12-19) (la sombra del monstruo, la Mente del Espejo: 2026-12-18)   -- (la llave, el bloque de pinchos y la tubería: 2026-12-16)

-- Un archivo puede definir varios tipos (p. ej. el trampolín en sus 4 direcciones)
for _, name in ipairs(TYPES) do
    local d = require('src/world/entities/types/' .. name)
    if d[1] then for _, def in ipairs(d) do EntityTypes.register(def) end
    else EntityTypes.register(d) end
end

-- Enemigos hechos con DATOS (assets/enemies/*.json, del editor de enemigos): se registran después, por el orden
-- de su índice. Ver entities/base/DataEnemy.lua.
require('src/world/entities/base/DataEnemy').registerAll(EntityTypes)

local Entities = {
    types        = EntityTypes,
    interactions = Interactions,
    props        = Props,
}

-- Entidades con cuerpo sólido para los jugadores (p. ej. jefes): el juego lo
-- pone en level.solidBodies antes de mover a los jugadores.
-- PLANO DE FONDO: lo que una entidad dibuja DETRÁS de los bloques del nivel (después del cielo), con
-- `renderBack(camX, camY)` — p. ej. el escenario y el público de El Groove. Solo dibujo (un jugador y cliente online)
-- Lo que va POR ENCIMA de todo — también de la oscuridad —: `e:renderOverlay(camX, camY, viewer, dt)` (el bocadillo
-- del cartel de ayuda). `viewer` = el jugador de este aparato. Lo dibujan los estados de nivel después de Darkness.
function Entities.renderOverlays(list, camX, camY, viewer, dt)
    for _, e in pairs(list or {}) do
        if e.alive ~= false and e.renderOverlay then e:renderOverlay(camX, camY, viewer, dt) end
    end
end

-- El nivel de la PREDICCIÓN del cliente en línea (OnlineAdventureState, la prueba flappy_net): en los niveles Flappy el paso del jugador
-- pregunta a las entidades vivas (lo que agarra, tira de él o mueve el mar), y aquí son las que se dibujan
function Entities.linkClient(level, list)
    if not level.flappy then return end
    local live = {}
    for i = 1, #level.entities do if list[i] then live[#live + 1] = list[i] end end
    level.liveEntities = live
    level.rewind = function(pa, e) local h = pa.resim and pa.stepH; return h and h.seen and h.seen[e] or nil end
end
-- LO QUE MUEVE EL SITIO (viento, arena, tirón, olas) cambia con el tiempo, y la predicción REPITE los pasos que el servidor aún no ha
-- confirmado: cada uno, con lo que había la primera vez (como `level.rewind` en el servidor: systems/Seen). Con el viento de ahora para
-- todos salían 2-10 px de corrección en cada curva de una tormenta (0.6.53). `seen` = lo guardado de ese paso, que se rellena
local MOVERS = { 'pushAt', 'pullAt', 'seaLift' }
function Entities.rememberMovers(level, x, seen)
    seen = seen or {}
    for _, name in ipairs(MOVERS) do
        for _, e in ipairs(Seen.having(level, name)) do
            if e.alive and (e.seenFar or math.abs(e.x - x) < 1400) then seen[e] = Seen.copy(e, seen[e]) else seen[e] = nil end
        end
    end
    return seen
end
-- …y su paso por fotograma: lo que un tipo calcula solo en el cliente (`clientStep(level, pa, dt)`; pa = el jugador de este aparato)
function Entities.clientStep(level, list, pa, dt)
    for _, e in pairs(list) do if e.clientStep then e:clientStep(level, pa, dt) end end
end

function Entities.renderBack(list, camX, camY)
    for _, e in pairs(list or {}) do
        if e.alive and e.renderBack then e:renderBack(camX, camY) end
    end
end

-- PIEZAS: una entidad puede aportar varios cuerpos con `bodyParts()` (tablas con getOuterBounds, solidFull, alive,
-- owner y, si quiere, `oneway` = solo se pisa desde arriba): los platillos de la Balanza, las hojas de la Semilla.
-- CUERPOS QUE SE MUEVEN (`moves = true`): aquí se mide cuánto se movieron desde la vez anterior (`stepDx`, `stepDy`;
-- un jugador y servidor: una vez por paso; el cliente: una vez por fotograma, aproximado) y quien está de pie encima
-- se mueve con ellos (PlayerAdventure: `standBody`; las entidades, el que los mueve).
local TB = {}
local function track(o)
    local b = o:getOuterBounds(TB)
    local dx, dy = b.x - (o.lastBX or b.x), b.y - (o.lastBY or b.y)
    if math.abs(dx) > 48 or math.abs(dy) > 48 then dx, dy = 0, 0 end      -- (un salto de sitio no arrastra a nadie)
    o.stepDx, o.stepDy, o.lastBX, o.lastBY = dx, dy, b.x, b.y
end
-- (out: una lista que se vacía y se reutiliza — Sim.bodies y el cliente pasan la del nivel —)
function Entities.solidBodies(list, out)
    if out then for i = #out, 1, -1 do out[i] = nil end else out = {} end
    for _, e in pairs(list) do
        if e.isSolidBody and e:isSolidBody() then out[#out+1] = e end
        if e.bodyParts and e.alive then
            for _, p in ipairs(e:bodyParts()) do if p.alive ~= false then out[#out+1] = p end end
        end
    end
    for _, o in ipairs(out) do
        if o.moves then track(o) end
        -- (CUALQUIER cuerpo sólido: cuánto se movió — `bodyDx` —; quien está metido en él sale hacia donde lo empuja
        --  y, sin sitio, queda aplastado: PlayerCollision. D3 de docs/design/boss-balance-2026-12-r2.md)
        local b = o:getOuterBounds(TB)
        local dx = b.x - (o.lastPX or b.x)
        o.bodyDx, o.lastPX = (math.abs(dx) <= 48) and dx or 0, b.x
    end
    return out
end

-- Crea la instancia de una colocación ya normalizada (Level la normaliza).
function Entities.create(placement)
    local t = EntityTypes.get(placement.type)
    if not t then return nil end
    local e = t.class.create(t.class, placement)
    -- De reserva (súbditos de un jefe): fuera de juego hasta que lo activen
    if e and placement.reserve and e.makeReserve then e:makeReserve(placement.summonKey) end
    return e
end

return Entities
