-- LA LLAVE (2026-12-16, el usuario; docs/gameplay/carry-and-push.md § The key): se coge y se lanza como la Caja pequeña
-- (es una de ellas: hereda cargarla, lanzarla, su peso y el aire) pero NUNCA se rompe; perdida en lava o fuera del
-- nivel vuelve a su sitio. Una Puerta con `source = 'key'` se abre si la toca: llevada por un jugador que llega a
-- ella o lanzada contra ella; la llave se GASTA (desaparece). Suele estar ENTERRADA en arena sospechosa (tile
-- `sus_sand`: Sim.buryPlaced / Level:unbury), pero vale suelta.
-- Arte: assets/images/items/key/key.png (tools/art/items/make_key.py), 12x12 a ×4.
local Entity   = require 'src/world/entities/base/Entity'
local SmallBox = require('src/world/entities/types/items/box')[2].class

local Key = Entity.extend(SmallBox, { debugColor = { 1, 0.85, 0.2 } })
Key.isKey = true

local S = GUMMY_SCALE
function Key.sizePx() return 12 * S, 12 * S end

-- No se rompe: un golpe fuerte no le hace nada; solo lo que la saca del nivel (lava, caerse) la devuelve a su sitio
function Key:breakApart(quiet)
    if quiet then return SmallBox.breakApart(self, true) end
end
function Key:onBlastHit() end

-- Abre una puerta: se gasta (fuera del juego para siempre; online, el cliente lo ve por alive = false)
function Key:useUp(door)
    self.used = true
    if self.carriedBy then self.carriedBy.carrying = nil end
    self.carriedBy, self.carrierIdx = nil, 0
    self.alive, self.state = false, 'used'
    self:breakFx(true)                        -- (suena la puerta)
end

local img
function Key:render(camX, camY)
    if self.state == 'gone' or self.state == 'used' or self.state == 'buried' then return end   -- (enterrada: no se ve)
    img = img or love.graphics.newImage('assets/images/items/key/key.png')
    img:setFilter('nearest', 'nearest')
    local w, h = img:getWidth() * S, img:getHeight() * S
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, math.floor(self.x - camX - w / 2 + 0.5), math.floor(self.y - camY - h / 2 + 0.5), 0, S, S)
end

return {
    name = 'key', label = 'Llave', category = 'Objetos', class = Key, debris = { material = 'metal' },
    description = 'Se coge (ARRIBA) y se lanza como una caja pequeña; no se rompe. Abre la Puerta con LLAVE que '
               .. 'toque (llevada o lanzada) y se gasta. Ponla dentro de arena sospechosa para esconderla.',
    defaults = { movement = 'static', respawn = 2 },
    props = {
        { key = 'respawn', kind = 'number', label = 'Vuelve a su sitio tras (s)', group = 'Llave', default = 2, min = 1, max = 30,
          step = 0.5, help = 'Si se cae del nivel o a la lava' },
    },
    editor = { sprite = 'assets/images/items/key/key.png', frameW = 12 },
}
