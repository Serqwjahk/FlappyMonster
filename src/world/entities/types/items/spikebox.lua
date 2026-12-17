-- EL BLOQUE DE PINCHOS (2026-12-16, el usuario: «darle física a algunos objetos, por ejemplo pinchos» — obstáculos que
-- las cintas traen hacia el jugador y hay que saltar): una caja de hierro con pinchos por los cuatro lados. Es una Caja
-- pequeña (cae, las cintas la llevan, el aire la empuja, se rompe en pinchos / lava / fuera del nivel) que NO se coge y
-- PINCHA a quien la toca, por cualquier lado (también encima: hay que saltarla, no pisarla). Suele salir de una Tubería
-- dispensadora (`dispenser`). Arte: assets/images/items/spikebox/spikebox.png (tools/art/items/make_factory_items.py).
local Entity   = require 'src/world/entities/base/Entity'
local SmallBox = require('src/world/entities/types/items/box')[2].class

local SB = Entity.extend(SmallBox, { debugColor = { 0.85, 0.85, 0.9 } })
SB.carryable = false
function SB:canBeCarried() return false end

local S = GUMMY_SCALE
function SB.sizePx() return 14 * S, 14 * S end

-- Sus pinchos: una zona de daño un poco más grande que la caja (rozarla ya pincha)
function SB:getHazardBoxes()
    if not self.alive or self.state ~= 'rest' then return nil end
    local b, m = self:getOuterBounds(), 3
    return { { x = b.x - m, y = b.y - m, w = b.w + 2 * m, h = b.h + 2 * m, effect = 'hurt', part = 'spikes' } }
end

local img
function SB:render(camX, camY)
    if not self.alive or self.state ~= 'rest' then return end
    img = img or love.graphics.newImage('assets/images/items/spikebox/spikebox.png')
    img:setFilter('nearest', 'nearest')
    local w, h = img:getWidth() * S, img:getHeight() * S
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, math.floor(self.x - camX - w / 2 + 0.5), math.floor(self.y - camY - h / 2 + 0.5 + S), 0, S, S)
end

return {
    name = 'spikebox', label = 'Bloque de pinchos', category = 'Objetos', class = SB,
    description = 'Caja de hierro con pinchos: cae y la llevan las cintas como una caja, pero NO se coge y pincha a quien '
               .. 'la toca (también por encima). Se rompe en pinchos, lava o fuera del nivel.',
    hazardPart = 'spikes',
    defaults = { movement = 'static', respawn = 5 },
    props = {
        { key = 'respawn', kind = 'number', label = 'Reaparece tras (s)', group = 'Bloque de pinchos', default = 5, min = 0, max = 60,
          step = 0.5, help = 'Roto, vuelve a su sitio tras este tiempo; 0 = no vuelve (los que suelta una tubería)' },
    },
    editor = { sprite = 'assets/images/items/spikebox/spikebox.png' },
}
