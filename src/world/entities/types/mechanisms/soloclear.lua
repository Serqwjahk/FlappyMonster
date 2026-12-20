-- QUITAR EN UN JUGADOR (`soloclear`, 2026-12-20; la Senda del Dosel, docs/design/progression-ideas.md § 8): un ÁREA (se
-- coloca en su esquina de arriba a la izquierda y se arrastra la de abajo a la derecha) cuyas casillas se VACÍAN al
-- empezar el nivel EN UN JUGADOR (AdventureState → onSoloStart). Online (servidor y cliente) y en el fondo del menú no
-- hace nada: lo de dentro se queda. Para lo que solo debe existir online: el puente del río de la Senda del Dosel (en
-- una carrera, una sola semilla para todos sería una pelea; en un jugador el río sin puente es el reto).
-- No se ve en la partida y nunca se envía.
local Entity = require 'src/world/entities/base/Entity'

local Clear = Entity.extend(Entity, { debugColor = { 0.9, 0.4, 0.9 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })

function Clear.loadAssets() end
function Clear.sizePx() return TILE_PX, TILE_PX end

local function cells(col, row, p)
    local c = p.corner or {}
    return col, row, math.max(col, c.col or col), math.max(row, c.row or row)
end

function Clear:init() self.moving, self.flying, self.vx, self.vy, self.state = false, true, 0, 0, 'idle' end

function Clear:onSoloStart(level)
    local c0, r0, c1, r1 = cells(self.col, self.row, self.props)
    for r = r0, r1 do
        for c = c0, c1 do level:setTileRaw(c, r, TILE_EMPTY) end
    end
end

function Clear:isObstacle() return false end
function Clear:isGhost() return true end
function Clear:canBeStomped() return false end
function Clear:canBeKnocked() return false end
function Clear:canBePushed() return false end
function Clear:canFreeze() return false end
function Clear:canBeEaten() return false end
function Clear:interact() return nil end
function Clear:collect() return false end
function Clear:onBlastHit() end
function Clear:updateCustom() return true end
function Clear:netAtRest() return true end
function Clear:netRest() end
function Clear:render() end

-- Editor: el área, en magenta (como el Vacío)
function Clear.drawEditorOverlay(props, cx, cy, zoom, ctx)
    if not ctx then return end
    local T = ctx.t
    local col = math.floor((cx + ctx.camX) / T) + 1
    local row = math.floor((cy + ctx.camY) / T) + 1
    local c0, r0, c1, r1 = cells(col, row, props)
    local x0, y0 = (c0 - 1) * T - ctx.camX, (r0 - 1) * T - ctx.camY
    local x1, y1 = c1 * T - ctx.camX, r1 * T - ctx.camY
    love.graphics.setColor(0.9, 0.4, 0.9, 0.25)
    love.graphics.rectangle('fill', x0, y0, x1 - x0, y1 - y0)
    love.graphics.setColor(0.9, 0.4, 0.9, 0.9)
    love.graphics.setLineWidth(2 / zoom)
    love.graphics.rectangle('line', x0, y0, x1 - x0, y1 - y0)
    love.graphics.push()
    love.graphics.translate(x0, y1 + 4 / zoom); love.graphics.scale(1 / zoom)
    love.graphics.setColor(0, 0, 0, 0.6); love.graphics.print('Solo online (en un jugador se vacía)', 1, 1)
    love.graphics.setColor(0.95, 0.5, 0.95, 1); love.graphics.print('Solo online (en un jugador se vacía)', 0, 0)
    love.graphics.pop()
    love.graphics.setColor(1, 1, 1, 1)
end

local function drawIcon(x, y, s)
    love.graphics.setColor(0.9, 0.4, 0.9, 1)
    love.graphics.rectangle('line', x + 3, y + 3, s - 6, s - 6)
    love.graphics.line(x + 3, y + 3, x + s - 3, y + s - 3)
    love.graphics.setColor(1, 1, 1, 1)
end

return {
    name = 'soloclear', label = 'Quitar en un jugador', category = 'Mecanismos', class = Clear,
    description = 'Un área cuyas casillas se VACÍAN en un jugador (al empezar). Online se quedan: para lo que solo debe '
               .. 'existir online (el puente de la Senda del Dosel).',
    defaults = { movement = 'static' }, hide = 'all',
    inBlockOk = true,          -- (zona: cubre bloques)
    props = {
        { key = 'corner', kind = 'point', label = 'Esquina inferior derecha', group = 'Área',
          default = function(d) return { col = (d.col or 1) + 4, row = d.row or 1 } end,
          help = 'Arrastra la cajita en el mapa. La casilla de la entidad es la esquina superior izquierda' },
    },
    editor = { draw = drawIcon },
}
