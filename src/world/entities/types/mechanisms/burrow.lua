-- LA MADRIGUERA FINAL (docs/design/puzzle-rooms.md § 7): adonde tiene que llegar el Gummy del camino de su misma sala. Es una
-- FUENTE (campo `source` del tipo: Level:setSource): cuando él entra se enciende para siempre y enciende lo que tenga
-- conectado (la puerta de salida). Nadie más la enciende. El reinicio de su sala la vacía.
-- Arte: assets/images/mechanisms/trailgummy/burrow-Sheet.png (tools/art/world/make_trailgummy.py).
local Entity = require 'src/world/entities/base/Entity'

local Burrow = Entity.extend(Entity, { debugColor = { 0.4, 0.9, 0.6 },
    hitbox = { outerW = 0.9, outerH = 0.6, innerW = 0.01, innerH = 0.01 } })

local T, S = TILE_PX, GUMMY_SCALE

function Burrow.sizePx() return T, T end
function Burrow:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.state, self.deadTimer = 'empty', 0
end
function Burrow:isGhost() return true end
function Burrow:interact() return nil end
function Burrow:canBePushed() return false end
function Burrow:updateCustom(dt) self.deadTimer = self.deadTimer + dt; return true end
function Burrow:netAtRest() return self.state == 'empty' end
function Burrow:netRest() self.state = 'empty' end

-- Un Gummy del camino entra → false si ya hay otro dentro
function Burrow:arrive(gummy, level)
    if self.state == 'solved' then return false end
    self.state, self.deadTimer = 'solved', 0
    Sound.play('trailHome')
    Entity.emitFx('signal', (self.col - 1) * T, (self.row - 1) * T)
    level:setSource(self.col, self.row, true, true)
    return true
end

function Burrow:onRoomReset(level) level:setSource(self.col, self.row, false) end

-- (cuadros: 2 vacía, 3 con él dentro; el 1 es la de salida: trailgummy)
local sheet
local function drawAt(frame, x, y, k)
    sheet = sheet or require('src/fx/SpriteStrip').load('assets/images/mechanisms/trailgummy/burrow-Sheet.png', 16)
    love.graphics.setColor(1, 1, 1, 1)
    sheet:draw(frame, x, y, 0, k, k)
end
function Burrow:renderBack(camX, camY)
    drawAt(self.state == 'solved' and 3 or 2, math.floor(self.x - camX), math.floor(self.y - camY), S)
end
function Burrow:render(camX, camY) if EDITOR_VIEW then self:renderBack(camX, camY) end end      -- (el editor solo dibuja `render`)

return {
    name = 'burrow', label = 'Madriguera final', category = 'Mecanismos', class = Burrow,
    description = 'Adonde tiene que llegar el Gummy del camino de su sala. Cuando entra se queda encendida: conéctala como un Activador '
               .. '(herramienta Conectar, K) a la puerta de salida.',
    defaults = { movement = 'static' }, hide = 'all',
    source = true,
    editor = { draw = function(x, y, s) drawAt(2, x + s / 2, y + s / 2, s / 16) end },
}
