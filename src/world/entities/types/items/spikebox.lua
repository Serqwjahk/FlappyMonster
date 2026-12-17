-- EL PINCHO SUELTO (tipo `spikebox`; el id no cambia: está en los niveles y en las tuberías). 2026-12-16, el usuario:
-- «darle física a algunos objetos, por ejemplo pinchos» — obstáculos que las cintas traen hacia el jugador y hay que
-- saltar —. Primero fue una caja de hierro con pinchos; el usuario: «no pincha y no se ve como pinchos reales: más
-- simple pero eficaz, un pincho individual con física». Ahora: UNA PÚA como las del suelo sobre una base de hierro.
-- Es una Caja pequeña (cae, las cintas la llevan, el aire la empuja) que NO se coge, NO se rompe al caer ni contra una
-- pared (solo en lava, explosiones o fuera del nivel) y PINCHA a quien la toca, por cualquier lado: hay que saltarla.
-- Suele salir de una Tubería dispensadora (`dispenser`). Arte: assets/images/items/spikebox/spikebox.png (12x12,
-- tools/art/items/make_factory_items.py).
local Entity   = require 'src/world/entities/base/Entity'
local SmallBox = require('src/world/entities/types/items/box')[2].class

local SB = Entity.extend(SmallBox, { debugColor = { 0.85, 0.85, 0.9 } })
SB.carryable = false
SB.BREAK_LAND, SB.BREAK_WALL = math.huge, math.huge      -- (de hierro: caer o chocar no la rompe)
function SB:canBeCarried() return false end

local S = GUMMY_SCALE
function SB.sizePx() return 12 * S, 12 * S end

-- La zona que pincha: toda la púa y un poco más (rozarla ya pincha)
local HB = { { effect = 'hurt', part = 'spikes' } }
function SB:getHazardBoxes()
    if not self.alive or self.state ~= 'rest' then return nil end
    local b, m, h = self:getOuterBounds(), 3, HB[1]
    h.x, h.y, h.w, h.h = b.x - m, b.y - m, b.w + 2 * m, b.h + 2 * m
    return HB
end

-- (la Caja no hace nada al tocarla — su choque es de la física del jugador —: el pincho sí, con su zona de peligro.
-- Antes heredaba ese `interact` vacío y por eso NO pinchaba)
local function overlap(a, b) return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h end
function SB:interact(pa)
    local hb = self:getHazardBoxes()
    if hb and overlap(pa:getOuterBounds(), hb[1]) then return 'hurt', nil, 'hazard', hb[1] end
    return nil
end

local img
function SB:render(camX, camY)
    if not self.alive or self.state ~= 'rest' then return end
    img = img or love.graphics.newImage('assets/images/items/spikebox/spikebox.png')
    img:setFilter('nearest', 'nearest')
    local w, h = img:getWidth() * S, img:getHeight() * S
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, math.floor(self.x - camX - w / 2 + 0.5), math.floor(self.y - camY - h / 2 + 0.5), 0, S, S)
end

return {
    name = 'spikebox', label = 'Pincho suelto', category = 'Objetos', class = SB,
    description = 'Una púa de hierro suelta: cae y la llevan las cintas como una caja, pero NO se coge y pincha a quien '
               .. 'la toca (hay que saltarla). Solo se rompe en lava, con explosiones o fuera del nivel.',
    hazardPart = 'spikes',
    defaults = { movement = 'static', respawn = 5 },
    props = {
        { key = 'respawn', kind = 'number', label = 'Reaparece tras (s)', group = 'Pincho suelto', default = 5, min = 0, max = 60,
          step = 0.5, help = 'Roto, vuelve a su sitio tras este tiempo; 0 = no vuelve (los que suelta una tubería)' },
    },
    editor = { sprite = 'assets/images/items/spikebox/spikebox.png' },
}
