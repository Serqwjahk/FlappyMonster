-- src/world/systems/OddMinds.lua
-- LAS RAREZAS de la Mente del Espejo (docs/design/mente-del-espejo.md): cómo actúan "raro" los recuerdos del Espejo.
-- Cualquier enemigo o trampa las lleva con su prop `odd` (Entity.create la copia en `e.odd`); este módulo envuelve su
-- paso en Sim.stepEntities (el paso compartido: un jugador y servidor; regla de oro 2, en la BASE y genérico):
--   'mimic'   REFLEJO: imita al jugador AL REVÉS. Desde que lo ve cerca, su x es la de su sitio menos lo que el jugador
--             se ha movido desde entonces (si el jugador va a la derecha, él va a la izquierda), sin meterse en bloques
--             y como mucho MIMIC_RANGE de su sitio; mira al revés que el jugador; si anda y el jugador salta, salta.
--   'rewind'  DISCO RAYADO: cada REWIND_T s vuelve, con un chasquido, a donde estaba al empezar la vuelta (posición,
--             velocidad, mirando a dónde), como una aguja que salta atrás. Lo que hace entre medias es lo suyo.
--   'watch'   NO LO MIRES: solo se mueve mientras el jugador más cercano le da la ESPALDA; si lo mira (de frente y a
--             menos de WATCH_X / WATCH_Y), se queda congelado en su sitio. Tocarlo sigue haciendo lo de siempre.
-- Sin love.graphics ni Sound: los avisos (el chasquido) van por `level.onOdd(e, que)`, si quien juega lo pone.
local OddMinds = {}

local T = TILE_PX or 64
OddMinds.MIMIC_RANGE = 6 * T
OddMinds.MIMIC_SEE   = 12 * T
OddMinds.REWIND_T    = 2.6
OddMinds.WATCH_X     = 13 * T
OddMinds.WATCH_Y     = 7 * T

local function nearest(level, e)
    local best, bd
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and not pa.dead then
            local d = math.abs(pa.x - e.x) + math.abs(pa.y - e.y) * 1.5
            if not bd or d < bd then best, bd = pa, d end
        end
    end
    return best
end

-- ¿cabe su caja de cuerpo con el centro en (x, y)? (bloques y cuerpos sólidos: lo que pisan las entidades)
local function fits(level, e, x, y)                               -- (sin tablas: se llama varias veces por paso)
    local hw, hh = e.outerW / 2 - 2, e.outerH / 2 - 2
    for i = -1, 1 do
        local px = x + i * hw
        if level:entitySolidAt(px, y - hh, e) or level:entitySolidAt(px, y, e) or level:entitySolidAt(px, y + hh - 2, e) then
            return false
        end
    end
    return true
end

local function mimic(e, level, dt)
    e:update(dt, level)
    local pa = nearest(level, e)
    if not pa or not e.alive or e.state == 'dead' then return end
    if not e.mmAnchor then
        if math.abs(pa.x - e.x) > OddMinds.MIMIC_SEE then return end
        e.mmAnchor, e.mmPlayer = e.x, pa.x                         -- (desde aquí, su reflejo)
    end
    local target = e.mmAnchor - (pa.x - e.mmPlayer)
    target = math.max(e.mmAnchor - OddMinds.MIMIC_RANGE, math.min(e.mmAnchor + OddMinds.MIMIC_RANGE, target))
    -- (hacia el objetivo, a trozos de como mucho medio cuerpo: se para en la pared que encuentre)
    local step = math.max(2, e.outerW / 2)
    local x = e.x
    while math.abs(target - x) > 0.5 do
        local nx = x + math.max(-step, math.min(step, target - x))
        if not fits(level, e, nx, e.y) then break end
        x = nx
    end
    e.vx = (x - e.x) / math.max(dt, 1e-6)
    e.x = x
    if pa.facing then e.facing = -pa.facing end
    -- salta con él (solo lo que anda por el suelo)
    local jumping = (pa.vy or 0) < -200 and not pa.onGround
    if jumping and not e.mmJumped and e.onGround and not e.flying then
        e.vy, e.onGround = pa.vy * 0.85, false
    end
    e.mmJumped = jumping
end

local function rewind(e, level, dt)
    if not e.mmRec then
        e.mmRec = { x = e.x, y = e.y, vx = e.vx, vy = e.vy, facing = e.facing, baseY = e.baseY, t = 0 }
    end
    e:update(dt, level)
    local r = e.mmRec
    r.t = r.t + dt
    if r.t >= OddMinds.REWIND_T and e.alive and e.state ~= 'dead' and not (e.isGhost and e:isGhost()) then
        e.x, e.y, e.vx, e.vy, e.facing, e.baseY = r.x, r.y, r.vx or 0, r.vy or 0, r.facing, r.baseY
        r.t = 0
        e.mmSkipT = 0.15                                             -- (para el dibujo: un instante de estática)
        if level.onOdd then level.onOdd(e, 'skip') end
    end
    if e.mmSkipT then e.mmSkipT = e.mmSkipT > dt and e.mmSkipT - dt or nil end
end

local function watched(e, level)
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and not pa.dead then
            local dx, dy = e.x - pa.x, e.y - pa.y
            if math.abs(dx) < OddMinds.WATCH_X and math.abs(dy) < OddMinds.WATCH_Y and dx * (pa.facing or 1) > 0 then
                return true
            end
        end
    end
    return false
end

local function watch(e, level, dt)
    local frozen = e.alive and e.state ~= 'dead' and watched(e, level)
    e.mmFrozen = frozen or nil
    if not frozen then e:update(dt, level) end
end

local STEP = { mimic = mimic, rewind = rewind, watch = watch }

-- El paso de una entidad con rareza (en lugar de e:update); sin rareza conocida, su paso de siempre
function OddMinds.update(e, level, dt)
    local f = STEP[e.odd]
    if f then f(e, level, dt) else e:update(dt, level) end
end

return OddMinds
