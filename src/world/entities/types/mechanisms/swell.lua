-- OLEAJE del Océano (solo niveles Flappy con `"mud": "sea"`; docs/design/flappy-zone-6-ocean.md): un ÁREA donde el mar sube y baja, siempre
-- con el mismo ritmo. No es nada que toque al jugador: levanta la superficie (`seaLift(x)`, que suma systems/FlightMud) y con ella todo
-- lo que flota (los barcos) y a quien esté dentro.
--   `kind` 'tide'  toda el área a la vez: baja un rato, sube, se queda arriba, baja          'roll'  lomas que avanzan hacia la izquierda
-- `rows` = lo que sube, en casillas; `period` = s de una vuelta (en 'roll', de una loma a la siguiente). Por los lados se allana
-- (EDGE casillas): nunca hay un escalón. Una línea de espuma dice hasta dónde llega (y se enciende cuando va a subir).
-- La altura sale solo de su reloj (`deadTimer`, que viaja): igual en todas partes.
local Entity = require 'src/world/entities/base/Entity'
local Mud    = require 'src/world/systems/FlightMud'

local Swell = Entity.extend(Entity, { debugColor = { 0.3, 0.6, 1 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
Swell.EDGE = 2.5
Swell.LOW, Swell.UP, Swell.HIGH = 0.38, 0.17, 0.28           -- partes de la vuelta: abajo, subiendo, arriba (el resto, bajando)
Swell.LAMBDA = 11                                            -- casillas de loma a loma
Swell.WARN = 0.8                                             -- s antes de subir que se enciende la línea
Swell.wantsLevel = true
Swell.seenFar = true                                         -- (un área: cuenta esté donde esté su esquina — systems/Seen —)

function Swell.sizePx() return TILE_PX, TILE_PX end
function Swell:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state, self.deadTimer = 'idle', self.props.first or 0
end
function Swell:canBeStomped() return false end
function Swell:canBeKnocked() return false end
function Swell:canFreeze() return false end
function Swell:isObstacle() return false end
function Swell:isGhost() return true end
function Swell:interact() return nil end
function Swell:onSpecialHit() return false end

function Swell:range()
    local c = self.corner or self.props.corner or { col = self.col + 10 }
    return (math.min(self.col, c.col) - 1) * TILE_PX, math.max(self.col, c.col) * TILE_PX
end
local function smooth(k) k = math.max(0, math.min(1, k)); return k * k * (3 - 2 * k) end
-- 0-1: la marea en el momento t
function Swell:tideAt(t)
    local k = (t / (self.props.period or 5)) % 1
    if k < Swell.LOW then return 0 end
    k = k - Swell.LOW
    if k < Swell.UP then return smooth(k / Swell.UP) end
    k = k - Swell.UP
    if k < Swell.HIGH then return 1 end
    return 1 - smooth((k - Swell.HIGH) / (1 - Swell.LOW - Swell.UP - Swell.HIGH))
end
function Swell:edgeK(x)
    local x0, x1 = self:range()
    return smooth(math.min(x - x0, x1 - x) / (Swell.EDGE * TILE_PX))
end
-- px que levanta el mar en `x`, dentro de `dt` s (sin él, ahora)
function Swell:seaLift(x, dt)
    -- (fuera de su área, nada: casi todas las preguntas — el mar se dibuja por columnas y cada una pregunta a todas las olas)
    local c = self.corner or self.props.corner
    local a, b = self.col, c and c.col or self.col + 10
    if a > b then a, b = b, a end
    if x <= (a - 1) * TILE_PX or x >= b * TILE_PX then return 0 end
    local e = self:edgeK(x)
    if e <= 0 then return 0 end
    local t, k = self.deadTimer + (dt or 0)
    if self.props.kind == 'roll' then
        local s = math.sin(2 * math.pi * (x / (Swell.LAMBDA * TILE_PX) + t / (self.props.period or 5)))
        k = s > 0 and s * s * (3 - 2 * s) or 0
    else k = self:tideAt(t) end
    return (self.props.rows or 2) * TILE_PX * k * e
end

function Swell:updateCustom(dt, level)
    local k0 = self:tideAt(self.deadTimer + Swell.WARN)
    self.deadTimer = self.deadTimer + dt
    if self.props.kind ~= 'roll' and k0 == 0 and self:tideAt(self.deadTimer + Swell.WARN) > 0 and level then
        local x0, x1 = self:range()
        for _, pa in ipairs(level.players or {}) do
            if not pa.dying and pa.x > x0 - 6 * TILE_PX and pa.x < x1 then Sound.play('swellUp'); break end
        end
    end
    return true
end

-- La línea de espuma, a la altura de la cresta
function Swell:render(camX, camY)
    local lv = self.levelRef
    if not lv then return end
    camX, camY = math.floor(camX), math.floor(camY)
    local x0, x1 = self:range()
    local base = Mud.surfaceY(lv)
    local soon = self.props.kind ~= 'roll' and self:tideAt(self.deadTimer) < 1 and self:tideAt(self.deadTimer + Swell.WARN) > 0
    local on = soon and math.floor(love.timer.getTime() * 8) % 2 == 0
    for x = math.max(x0, camX - camX % 32), math.min(x1, camX + WINDOW_W), 32 do
        local e = self:edgeK(x + 8)
        if e > 0.35 then
            local y = math.floor((base - (self.props.rows or 2) * TILE_PX * e - camY) / 4) * 4
            love.graphics.setColor(0.09, 0.24, 0.42, 0.55)
            love.graphics.rectangle('fill', x - camX - 4, y - 4, 24, 12)
            love.graphics.setColor(1, on and 0.88 or 1, on and 0.4 or 1, on and 1 or 0.8)
            love.graphics.rectangle('fill', x - camX, y, 16, 4)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

return {
    name = 'swell', label = 'Oleaje', category = 'Flappy', flappyOnly = true, class = Swell, awake = true, pace = 'trapPace',
    description = 'Solo niveles Flappy con mar: un área donde el mar sube y baja con un ritmo fijo. Una línea de espuma dice hasta dónde llega. '
               .. 'Arrastra la esquina para el ancho.',
    hide = 'all', defaults = { movement = 'static' }, inBlockOk = true,
    props = {
        { key = 'corner', kind = 'point', label = 'Esquina (el ancho)', group = 'Área',
          default = function(d) return { col = (d.col or 1) + 10, row = d.row or 1 } end,
          help = 'Arrastra la cajita en el mapa: solo cuenta la columna' },
        { key = 'kind', kind = 'enum', label = 'Se mueve', group = 'Oleaje', default = 'tide',
          options = { { value = 'tide', label = 'Todo a la vez (marea)' }, { value = 'roll', label = 'En lomas que avanzan' } } },
        { key = 'rows', kind = 'number', label = 'Sube (casillas)', group = 'Oleaje', default = 2, min = 0.5, max = 4, step = 0.5 },
        { key = 'period', kind = 'number', label = 'Cada (s)', group = 'Oleaje', default = 5, min = 2, max = 12, step = 0.5 },
        { key = 'first', kind = 'number', label = 'Adelantado (s)', group = 'Oleaje', default = 0, min = 0, max = 12, step = 0.1 },
    },
}
