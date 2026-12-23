-- MOTA DE MAGIA (solo niveles Flappy; el usuario, 2026-12-23): 25 puntos y nada más — lo que atrae el IMÁN DE PUNTOS, que
-- hasta 0.6.22 no tenía qué atraer en la campaña —. Van en arcos de 5-6 que piden desviarse (tools/levelgen/flappy_lib.py
-- `Course:motes`). NO cuentan para la nota (`graded = false`: AdventureState): son dinero, no parte de la etapa.
-- Arte: assets/images/items/mote.png (tools/art/items/make_flappy_items.py).
local Entity = require 'src/world/entities/base/Entity'

local Mote = Entity.extend(Entity, { deadDuration = 0.3, debugColor = { 1, 0.9, 0.4 } })
local SCALE = 4
local img
function Mote.loadAssets()
    if img then return end
    img = require('src/fx/Anim').part('assets/images/items/mote.png')
    if img.setFilter then img:setFilter('nearest', 'nearest') end
end
function Mote.sizePx() return 16 * SCALE, 16 * SCALE end

function Mote:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state = 'idle'
    self.phase = self.col * 0.5                     -- (el arco ondula de una mota a la siguiente)
end

function Mote:updateCustom(dt) self.animT = self.animT + dt; return true end
function Mote:canBeStomped() return false end

function Mote:render(camX, camY)
    local x = math.floor(self.x - camX)
    local y = math.floor(self.y - camY + math.sin(love.timer.getTime() * 4 - self.phase) * 4)
    local a, s = 1, 1
    if self.state == 'dead' then
        local k = math.min(1, self.deadTimer / 0.3)
        a, s = 1 - k, 1 + k
    end
    love.graphics.setColor(1, 1, 1, a)
    img:show(x, y, 0, SCALE * s, SCALE * s, 8, 8)
    love.graphics.setColor(1, 1, 1, 1)
end

return {
    name = 'mote', label = 'Mota de magia', category = 'Flappy', flappyOnly = true,
    description = 'Solo niveles Flappy: +25 puntos (para la tienda). No cuenta para la nota. La atrae el imán de puntos.',
    class = Mote,
    pickup = { score = 25 }, graded = false,
    hide = { 'movement', 'attach', 'speed', 'startDir', 'patrol', 'turnAtEdges', 'bobAmp', 'pauses',
             'onTouch', 'stompable', 'points', 'dropOnSight', 'detectRange' },
    editor = { sprite = 'assets/images/items/mote.png' },
}
