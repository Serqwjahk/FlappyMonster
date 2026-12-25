-- LA REJA (docs/design/puzzle-rooms-jungle.md): barrotes por los que el JUGADOR no pasa y todo lo demás sí: el Gummy del camino, los Aplastadores
-- (empujados o lanzados), las cajas, los enemigos y lo que disparan. Desde su casilla, `height` casillas hacia arriba.
-- Es un cuerpo sólido con el gancho `passes(quién)` (Level:bodyAt, PlayerCollision): una entidad pasa; un jugador, o quien no dice quién es, no.
-- Arte: assets/images/mechanisms/grate/ (tools/art/world/make_jungle_puzzle.py).
local Entity = require 'src/world/entities/base/Entity'

local Grate = Entity.extend(Entity, { debugColor = { 0.75, 0.6, 0.35 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
Grate.solidFull = true

local T, S = TILE_PX, GUMMY_SCALE

function Grate.sizePx() return T, T end
function Grate:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.rows = math.max(1, math.floor(tonumber(self.props.height) or 3))
    self.x, self.y = (self.col - 0.5) * T, (self.row - self.rows / 2) * T
    self.outerW, self.outerH = T, self.rows * T
    self.innerW, self.innerH = self.outerW, self.outerH
end
function Grate:getOuterBounds(into) return Entity.box(into, self.x - T / 2, self.y - self.rows * T / 2, T, self.rows * T) end
function Grate:getInnerBounds(into) return self:getOuterBounds(into) end
function Grate:isSolidBody() return self.alive end
function Grate:passes(who) return who ~= nil and who.def ~= nil end
function Grate:isObstacle() return false end          -- (los que andan no se dan la vuelta: la cruzan)
function Grate:isGhost() return true end              -- (no se toca como un enemigo: solo choca)
function Grate:interact() return nil end
function Grate:canBeStomped() return false end
function Grate:canBeKnocked() return false end
function Grate:canBeLaunched() return false end
function Grate:canFreeze() return false end
function Grate:canBeEaten() return false end
function Grate:updateCustom() return true end
function Grate:netAtRest() return true end
function Grate:netRest() end

local sheet
local function drawAt(frame, x, y, k)
    sheet = sheet or require('src/fx/SpriteStrip').load('assets/images/mechanisms/grate/grate-Sheet.png', 16)
    love.graphics.setColor(1, 1, 1, 1)
    sheet:draw(frame, x, y, 0, k, k)
end
function Grate:render(camX, camY)
    local x, top = math.floor(self.x - camX), self.row - self.rows + 1
    for r = top, self.row do
        drawAt(r == top and 1 or r == self.row and 3 or 2, x, math.floor((r - 0.5) * T - camY), S)
    end
end

return {
    name = 'grate', label = 'Reja de paso', category = 'Mecanismos', class = Grate,
    description = 'Barrotes que solo paran al jugador: el Gummy del camino, los Aplastadores, las cajas y los enemigos la cruzan. '
               .. 'Sube desde su casilla las que diga su alto.',
    defaults = { movement = 'static' }, hide = 'all',
    props = {
        { key = 'height', kind = 'int', label = 'Alto (casillas)', group = 'Reja', default = 3, min = 1, max = 12, step = 1,
          help = 'Desde su casilla hacia arriba' },
    },
    editor = { draw = function(x, y, s) drawAt(2, x + s / 2, y + s / 2, s / 16) end },
}
