-- El CASCO (`helmet`, 2026-12-07, el usuario: docs/design/new-objects-2026-12.md § 1). Solo donde lo pone el
-- diseñador del nivel (los Gummies con casco NO lo sueltan: para matarlos hay que romperlo con un ground pound).
-- Es un objeto de mano (base/HandItem.lua): se CARGA (ARRIBA) y, MANTENIENDO AGACHADO WEAR_HOLD s, SE LO PONE. Puesto:
-- para UN golpe de lo que sea y lo que le cae en la cabeza rebota (src/player/PlayerHelmet.lua). Vuelve a su sitio cuando
-- ya no existe: perdido en pinchos, lava o fuera del nivel, o roto (o muerto quien lo llevaba) si estaba puesto.
-- Arte: el MISMO casco del Gummy (assets/images/enemies/gummy/casco.png), a GUMMY_SCALE.
local Entity   = require 'src/world/entities/base/Entity'
local HandItem = require 'src/world/entities/base/HandItem'

local Helmet = Entity.extend(HandItem, { debugColor = { 0.95, 0.75, 0.2 } })

local S = GUMMY_SCALE
local ART_X, ART_Y, ART_W, ART_H = 1, 1, 13, 6     -- (px de casco.png con pintura: la caja del objeto)

function Helmet.sizePx() return ART_W * S, ART_H * S end
function Helmet:canUse(pa) return pa:canWear() end
function Helmet:applyTo(pa) pa:wearHelmet() end
function Helmet:activeOn(pa) return pa.helmet == true end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
local img, quad
function Helmet:render(camX, camY)
    if not self:shown() then return end
    if not img then
        img = love.graphics.newImage('assets/images/enemies/gummy/casco.png')
        img:setFilter('nearest', 'nearest')
        quad = love.graphics.newQuad(ART_X, ART_Y, ART_W, ART_H, img:getDimensions())
    end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, quad, math.floor(self.x - camX - ART_W * S / 2 + 0.5),
                       math.floor(self.y - camY - ART_H * S / 2 + 0.5), 0, S, S)
end

return {
    name = 'helmet', label = 'Casco', category = 'Objetos', class = Helmet, debris = { material = 'metal' },
    description = 'Casco para el jugador: se carga (ARRIBA) y, con él en las manos, se pone manteniendo agachado. '
               .. 'Para un golpe de lo que sea y lo que cae en la cabeza rebota.',
    defaults = { movement = 'static', respawn = 5 },
    props = {
        { key = 'respawn', kind = 'number', label = 'Reaparece tras (s)', group = 'Casco', default = 5, min = 1, max = 60, step = 0.5,
          help = 'Perdido (pinchos, lava, fuera del nivel) o roto: vuelve a su sitio tras este tiempo. Puesto, espera a romperse' },
    },
    editor = { sprite = 'assets/images/enemies/gummy/casco.png' },
}
