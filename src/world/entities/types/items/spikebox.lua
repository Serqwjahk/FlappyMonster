-- EL PINCHO SUELTO (tipo `spikebox`; el id no cambia: está en los niveles y en las tuberías). 2026-12-16, el usuario:
-- «darle física a algunos objetos, por ejemplo pinchos» — obstáculos que las cintas traen hacia el jugador y hay que
-- saltar —. Primero fue una caja de hierro con pinchos; el usuario: «no pincha y no se ve como pinchos reales: más
-- simple pero eficaz, un pincho individual con física». Ahora: UNA PÚA como las del suelo sobre una base de hierro.
-- Es una Caja pequeña (cae, las cintas la llevan, el aire la empuja) que NO se coge, NO se rompe al caer ni contra una
-- pared (solo en lava, explosiones o fuera del nivel) y PINCHA a quien la toca, por cualquier lado: hay que saltarla.
-- Suele salir de una Tubería dispensadora (`dispenser`). Arte: assets/images/items/spikebox/spikebox.png (10x11,
-- tools/art/items/make_factory_items.py).
local Entity   = require 'src/world/entities/base/Entity'
local SmallBox = require('src/world/entities/types/items/box')[2].class

local SB = Entity.extend(SmallBox, { debugColor = { 0.85, 0.85, 0.9 } })
SB.carryable = false
SB.BREAK_LAND, SB.BREAK_WALL = math.huge, math.huge      -- (de hierro: caer o chocar no la rompe)
function SB:canBeCarried() return false end

local S = GUMMY_SCALE
function SB.sizePx() return 10 * S, 11 * S end           -- (el dibujo: 10x11, poco más que la púa del suelo, 8x8)

-- La zona que pincha, AJUSTADA A LA PÚA (el usuario: «la hitbox era aún más grande, cuadrada»): dos cajas en escalera —
-- la punta, estrecha, y la parte ancha de abajo —, dentro del dibujo y sin margen
local HB = { { effect = 'hurt', part = 'spikes' }, { effect = 'hurt', part = 'spikes' } }
function SB:getHazardBoxes()
    if not self.alive or self.state ~= 'rest' then return nil end
    local x0, y0 = self.x - 5 * S, self.y - 5.5 * S          -- (esquina de arriba a la izquierda del dibujo)
    local tip, base = HB[1], HB[2]
    tip.x, tip.y, tip.w, tip.h = x0 + 3 * S, y0, 4 * S, 5 * S        -- (columnas 3-6, filas 0-4)
    base.x, base.y, base.w, base.h = x0 + 1 * S, y0 + 5 * S, 8 * S, 6 * S   -- (columnas 1-8, filas 5-10)
    return HB
end

-- (la Caja no hace nada al tocarla — su choque es de la física del jugador —: el pincho sí, con su zona de peligro.
-- Antes heredaba ese `interact` vacío y por eso NO pinchaba)
local function overlap(a, b) return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h end
function SB:interact(pa)
    local hb = self:getHazardBoxes()
    if not hb then return nil end
    local pob = pa:getOuterBounds()
    for i = 1, #hb do if overlap(pob, hb[i]) then return 'hurt', nil, 'hazard', hb[i] end end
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
    name = 'spikebox', label = 'Pincho suelto', category = 'Objetos', class = SB, debris = { material = 'metal' },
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
