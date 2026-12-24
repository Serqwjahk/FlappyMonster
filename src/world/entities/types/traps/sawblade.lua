-- SIERRA de la serrería (solo niveles Flappy; docs/design/flappy-zone-4-taiga.md): un disco que va y viene por un raíl de `tiles` casillas
-- desde la suya, hacia abajo (`axis` 'v') o a la derecha ('h'), frenando en las puntas. Tocarla quita 1. No cae de arriba: el
-- paraguas no la para, y la ráfaga la atraviesa. Su sitio sale solo de su reloj (`deadTimer`): igual en todas partes.
-- Arte: assets/images/world/flappy/sawblade-Sheet.png (3 cuadros 24x24: girando) y sawrail.png (16x16, se repite), ×4;
-- tools/art/world/make_flappy_taiga.py.
local Entity = require 'src/world/entities/base/Entity'
local Boss   = require 'src/world/entities/base/Boss'

local Saw = Entity.extend(Entity, { debugColor = { 1, 0.4, 0.4 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
Saw.R   = 36                               -- px del radio que corta (el disco, 44)
Saw.HIT = { 1, 240, -160, 0.2, 0 }
Saw.HEAR = 6

local S = 4
local img, quads, rail
function Saw.loadAssets()
    if img then return end
    img = love.graphics.newImage('assets/images/world/flappy/sawblade-Sheet.png')
    rail = love.graphics.newImage('assets/images/world/flappy/sawrail.png')
    img:setFilter('nearest', 'nearest'); rail:setFilter('nearest', 'nearest')
    quads = {}
    for i = 1, 3 do quads[i] = love.graphics.newQuad((i - 1) * 24, 0, 24, 24, img:getDimensions()) end
end
function Saw.sizePx() return TILE_PX, TILE_PX end

function Saw:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state, self.deadTimer = 'run', self.props.first or 0
    self.x0, self.y0 = (self.col - 0.5) * TILE_PX, (self.row - 0.5) * TILE_PX
end
function Saw:canBeStomped() return false end
function Saw:canBeKnocked() return false end
function Saw:canFreeze() return false end
function Saw:isObstacle() return false end
function Saw:isGhost() return true end
function Saw:interact() return nil end
function Saw:onSpecialHit() return false end

-- El centro del disco (px del nivel); `speed` = lo más rápido que va (a mitad del raíl)
function Saw:bladePos()
    local len = ((self.props.tiles or 4) - 1) * TILE_PX
    local k = len > 0 and (0.5 - 0.5 * math.cos(self.deadTimer * 2 * (self.props.speed or 200) / len)) * len or 0
    if self.props.axis == 'h' then return self.x0 + k, self.y0 end
    return self.x0, self.y0 + k
end

local function touches(self, pa)
    local x, y = self:bladePos()
    local b = pa:getInnerBounds()
    local dx = x - math.max(b.x, math.min(b.x + b.w, x))
    local dy = y - math.max(b.y, math.min(b.y + b.h, y))
    return dx * dx + dy * dy < Saw.R * Saw.R
end
local function strike(self, pa)
    local x, y = self:bladePos()
    local src = require('src/player/DamageSource').of(self, 'body')
    src.x, src.y = x, y
    if Boss.strike(pa, Saw.HIT, pa.x < x and -1 or 1, src) then
        Sound.play('sawCut')
        Entity.emitFx('sparks', x, y)
    end
end
function Saw:updateCustom(dt, level)
    self.deadTimer = self.deadTimer + dt
    local x = self:bladePos()
    self.buzzT = (self.buzzT or 0) - dt
    self:touching(level, touches, strike)
    for _, pa in ipairs(level and level.players or {}) do
        if self.buzzT <= 0 and not pa.dying and pa.alive ~= false and math.abs(pa.x - x) < Saw.HEAR * TILE_PX and not touches(self, pa) then
            self.buzzT = 1.1
            Sound.play('sawBuzz')
        end
    end
    return true
end

function Saw:debugBoxes()
    local x, y = self:bladePos()
    return { { x = x - Saw.R, y = y - Saw.R, w = Saw.R * 2, h = Saw.R * 2, kind = 'hurt' } }
end

function Saw:render(camX, camY)
    local T, n, h = TILE_PX, self.props.tiles or 4, self.props.axis == 'h'
    local x0, y0 = math.floor(self.x0 - camX), math.floor(self.y0 - camY)
    if x0 > WINDOW_W + T or x0 + (h and n or 1) * T < -T then return end
    love.graphics.setColor(1, 1, 1, 1)
    for i = 0, n - 1 do
        love.graphics.draw(rail, x0 + (h and i * T or 0), y0 + (h and 0 or i * T), h and -math.pi / 2 or 0, S, S, 8, 8)
    end
    local x, y = self:bladePos()
    love.graphics.draw(img, quads[math.floor(self.deadTimer * 18) % 3 + 1], math.floor(x - camX), math.floor(y - camY), 0, S, S, 12, 12)
end

return {
    name = 'sawblade', label = 'Sierra', category = 'Flappy', flappyOnly = true,
    description = 'Solo niveles Flappy: un disco que va y viene por su raíl. Tocarlo quita 1; ni la ráfaga ni el paraguas lo paran.',
    class = Saw,
    defaults = { movement = 'static' }, hide = 'all', inBlockOk = true,
    props = {
        { key = 'axis', kind = 'enum', label = 'Raíl', group = 'Sierra', default = 'v',
          options = { { value = 'v', label = 'Vertical' }, { value = 'h', label = 'Horizontal' } } },
        { key = 'tiles', kind = 'int', label = 'Largo (casillas)', group = 'Sierra', default = 4, min = 1, max = 20, step = 1 },
        { key = 'speed', kind = 'number', label = 'Velocidad (px/s)', group = 'Sierra', default = 200, min = 40, max = 600, step = 20 },
        { key = 'first', kind = 'number', label = 'Adelantada (s)', group = 'Sierra', default = 0, min = 0, max = 10, step = 0.1 },
    },
    editor = { draw = function(x, y, s)
        Saw.loadAssets()
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, quads[1], x, y, 0, s / 24, s / 24)
    end },
}
