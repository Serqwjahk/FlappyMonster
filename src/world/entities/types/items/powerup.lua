-- POWER-UP en un nivel (0.5.317; de mano desde 0.5.333, el usuario: «cargables y usables similar al casco»): se coge con
-- ARRIBA, se lleva y MANTENIENDO AGACHADO se usa (base/HandItem.lua: también se lanza, y la Boca de piedra lo acepta como
-- pago). Cuáles: los del catálogo con `pickup = true` (src/world/powerups/Powerups.lua; prop `power`). Solo hay uno a la
-- vez: vuelve a su sitio cuando se destruye o cuando se acaba su efecto. Lo que dura viaja en el estado propio (Protocol).
-- Arte: assets/images/items/powerup_<id>.png (tools/art/ui/make_powerups.py).
local Entity   = require 'src/world/entities/base/Entity'
local HandItem = require 'src/world/entities/base/HandItem'
local Powerups = require 'src/world/powerups/Powerups'

local Item = Entity.extend(HandItem, { debugColor = { 1, 0.6, 0.2 } })
local SCALE = 4
local imgs = {}
local function path(id) return 'assets/images/items/powerup_' .. id .. '.png' end
local function image(id)
    if not imgs[id] then
        imgs[id] = love.graphics.newImage(path(id))
        imgs[id]:setFilter('nearest', 'nearest')
    end
    return imgs[id]
end
function Item.sizePx() return 12 * SCALE, 12 * SCALE end

function Item:power() return self.props.power or 'fire_resist' end
function Item:applyTo(pa)
    pa:grantEffect(self:power())
    pa.puff = 1.15
    Sound.play('checkpoint', 1.2)
    Entity.emitFx('fire_puff', pa.x, pa.y)
end
function Item:activeOn(pa) return pa:hasEffect(self:power()) and not pa.dying end

local GLOW = { fire_resist = { 1, 0.5, 0.15 } }
function Item:lights()
    if not self:shown() then return nil end
    return self:oneLight(self.x, self.y, 90, GLOW[self:power()] or GLOW.fire_resist, 0.35, 3)
end

function Item:render(camX, camY)
    if not self:shown() then return end
    -- (quieto en el suelo bota un poco: se ve que se coge)
    local bob = self.state == 'rest' and math.floor(math.abs(math.sin(love.timer.getTime() * 2.4 + self.col)) * 6) or 0
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(image(self:power()), math.floor(self.x - camX + 0.5), math.floor(self.y - camY + 0.5) - bob, 0, SCALE, SCALE, 6, 6)
end

local LABEL = { fire_resist = 'Resistencia al fuego' }
local opts = {}
for _, p in ipairs(Powerups.LIST) do if p.pickup then opts[#opts + 1] = { value = p.id, label = LABEL[p.id] or p.id } end end

return {
    name = 'powerup', label = 'Power-up', category = 'Objetos',
    description = 'Se coge (ARRIBA) y, con él en las manos, se usa manteniendo agachado. Resistencia al fuego: 20 s sin que '
               .. 'quemen ni la lava ni el fuego (los pinchos, los golpes y las explosiones, sí). Vuelve cuando se acaba.',
    class = Item,
    defaults = { movement = 'static', respawn = 5 },
    props = {
        { key = 'power', kind = 'enum', label = 'Cuál', group = 'Power-up', default = 'fire_resist', options = opts },
        { key = 'respawn', kind = 'number', label = 'Reaparece tras (s)', group = 'Power-up', default = 5, min = 1, max = 60, step = 0.5,
          help = 'Perdido (pinchos, lava, fuera del nivel) o usado y ya acabado su efecto: vuelve a su sitio tras este tiempo' },
    },
    editor = { sprite = path('fire_resist') },
}
