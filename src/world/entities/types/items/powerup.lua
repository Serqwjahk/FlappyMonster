-- POWER-UP SUELTO en un nivel (0.5.317, el usuario: «añade el powerup de resistencia al fuego»): se coge al tocarlo y hace
-- efecto al momento (Aventura no tiene inventario aún: docs/design/powerups.md). Cuáles: los del catálogo con
-- `pickup = true` (src/world/powerups/Powerups.lua; prop `power`). Vuelve a su sitio a los `respawn` s (0 = no vuelve): así
-- un paso de lava que lo necesita nunca se queda sin salida. El efecto lo da Interactions.run (pa:grantEffect), igual en un
-- jugador y en el servidor; lo que dura viaja en el estado propio (Protocol). Arte: assets/images/items/powerup_<id>.png
-- (tools/art/ui/make_powerups.py).
local Entity   = require 'src/world/entities/base/Entity'
local Powerups = require 'src/world/powerups/Powerups'

local Item = Entity.extend(Entity, { deadDuration = 0.35, debugColor = { 1, 0.6, 0.2 } })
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
function Item:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state = 'idle'
    self.phase = (self.col * 0.43 + self.row * 0.59) % (math.pi * 2)
end

function Item:updateCustom() return true end
function Item:canBeStomped() return false end

local GLOW = { fire_resist = { 1, 0.5, 0.15 } }
function Item:lights()
    if self.state ~= 'idle' then return nil end
    return self:oneLight(self.x, self.y, 90, GLOW[self:power()] or GLOW.fire_resist, 0.35, 3)
end

function Item:render(camX, camY)
    if self.state == 'gone' then return end
    local a, s = 1, 1
    if self.state == 'dead' then
        local k = math.min(1, (self.deadTimer or 0) / 0.35)
        a, s = 1 - k, 1 + k * 0.8
    end
    local t = love.timer.getTime() + (self.phase or 0)
    love.graphics.setColor(1, 1, 1, a)
    love.graphics.draw(image(self:power()), math.floor(self.x - camX), math.floor(self.y - camY + math.sin(t * 2.4) * 5), 0,
                       SCALE * s, SCALE * s, 6, 6)
    love.graphics.setColor(1, 1, 1, 1)
end

local LABEL = { fire_resist = 'Resistencia al fuego' }
local opts = {}
for _, p in ipairs(Powerups.LIST) do if p.pickup then opts[#opts + 1] = { value = p.id, label = LABEL[p.id] or p.id } end end

return {
    name = 'powerup', label = 'Power-up', category = 'Objetos',
    description = 'Coleccionable que hace efecto al cogerlo. Resistencia al fuego: 20 s sin que quemen ni la lava ni el fuego '
               .. '(los pinchos, los golpes y las explosiones, sí). Vuelve a su sitio al rato.',
    class = Item,
    pickup = { power = true },
    defaults = { respawn = 10 },                         -- (la reaparición de la base: Entity:finishDeath)
    hide = { 'movement', 'attach', 'speed', 'startDir', 'patrol', 'turnAtEdges', 'bobAmp', 'pauses',
             'onTouch', 'stompable', 'points', 'dropOnSight', 'detectRange' },
    props = {
        { key = 'power', kind = 'enum', label = 'Cuál', group = 'Power-up', default = 'fire_resist', options = opts },
    },
    editor = { sprite = path('fire_resist') },
}
