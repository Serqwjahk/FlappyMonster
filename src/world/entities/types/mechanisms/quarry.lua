-- LA CANTERA (solo niveles Flappy con mar; docs/bosses/armatoste.md): un ÁREA donde el mar se acaba (`drySea(x)`: systems/FlightMud) y se ve
-- la costa de la isla fortaleza con su cantera, abierta por abajo. Ahí manda el borde de abajo de siempre (el del Valle: -1 y bote). Es la
-- arena del Armatoste: él acaba cayendo dentro. Solo se dibuja; no toca a nadie.
-- Arte: assets/images/world/flappy/quarry.png (320x82, ×4, una pantalla de ancho; los lados son la orilla, su suelo en la fila 44) — tools/art/world/make_quarry.py.
local Entity = require 'src/world/entities/base/Entity'

local Q = Entity.extend(Entity, { debugColor = { 0.8, 0.6, 0.4 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
Q.wantsLevel = true
local S, SHORE = 4, 1                                    -- SHORE: casillas de orilla a cada lado, donde aún hay mar
function Q.sizePx() return TILE_PX, TILE_PX end
function Q:init()
    self.moving, self.flying = false, true
    self.vx, self.vy, self.state = 0, 0, 'idle'
end
function Q:canBeStomped() return false end
function Q:canBeKnocked() return false end
function Q:canFreeze() return false end
function Q:isObstacle() return false end
function Q:isGhost() return true end
function Q:interact() return nil end
function Q:onSpecialHit() return false end
function Q:updateCustom() return true end
function Q:range()
    local c = self.corner or self.props.corner or { col = self.col + 19 }
    return (math.min(self.col, c.col) - 1) * TILE_PX, math.max(self.col, c.col) * TILE_PX
end
function Q:drySea(x)
    local x0, x1 = self:range()
    return x > x0 + SHORE * TILE_PX and x < x1 - SHORE * TILE_PX
end
-- Se dibuja detrás de todo lo del nivel. Siempre ×4: si el área es más ancha que el dibujo, se REPITE el centro del pozo
-- (MID0..MID1, columnas de arte: un múltiplo de los 16 px de la textura), nunca se estira
local MID0, MID1 = 120, 200
local img, quads
function Q:renderBack(camX, camY)
    img = img or love.graphics.newImage('assets/images/world/flappy/quarry.png')
    img:setFilter('nearest', 'nearest')
    local x0, x1 = self:range()
    local lv = self.levelRef
    local bottom = math.max(lv and lv.heightPx or 704, camY + WINDOW_H)
    love.graphics.setColor(1, 1, 1, 1)
    local iw, ih = img:getDimensions()
    if not quads then
        quads = { left = love.graphics.newQuad(0, 0, MID0, ih, iw, ih), mid = love.graphics.newQuad(MID0, 0, MID1 - MID0, ih, iw, ih),
                  right = love.graphics.newQuad(MID1, 0, iw - MID1, ih, iw, ih) }
    end
    local y = math.floor(bottom - ih * S - camY)
    local xl, xr = math.floor(x0 - camX), math.floor(x1 - camX) - (iw - MID1) * S
    local x = xl + MID0 * S
    while x < xr do love.graphics.draw(img, quads.mid, x, y, 0, S, S); x = x + (MID1 - MID0) * S end
    love.graphics.draw(img, quads.left, xl, y, 0, S, S)
    love.graphics.draw(img, quads.right, xr, y, 0, S, S)
end
function Q:render() end

return {
    name = 'quarry', label = 'Cantera', category = 'Flappy', flappyOnly = true, class = Q, awake = true,
    description = 'Solo niveles Flappy con mar: un área sin mar, la costa de la isla con su cantera. Es la arena del Armatoste.',
    hide = 'all', defaults = { movement = 'static' }, inBlockOk = true,
    props = {
        { key = 'corner', kind = 'point', label = 'Esquina (el ancho)', group = 'Área',
          default = function(d) return { col = (d.col or 1) + 19, row = d.row or 1 } end,
          help = 'Arrastra la cajita en el mapa: solo cuenta la columna' },
    },
}
