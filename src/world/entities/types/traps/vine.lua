-- LIANA con un TRONCO en la punta (solo niveles Flappy: docs/design/flappy-zone-2-swamp.md, la etapa 3): cuelga de su casilla
-- (el centro de arriba) y se balancea como un péndulo: ángulo = swing · sin(2π (t / period + phase)). El tronco quita 1 al que toca; la
-- liana no hace nada. La RÁFAGA que toca la liana o el tronco la CORTA: el tronco cae (ya no hace daño) y se hunde en el lodo.
-- Todo el movimiento sale de un reloj propio (`swingAt(t)`: el piloto de flappy_flight mira así dónde estará).
-- Estados: 'swing' → 'fall' → fuera. Arte: assets/images/world/flappy/vine-Sheet.png (3 cuadros 16x16, ×4: eslabón, hoja,
-- tronco; tools/art/world/make_flappy_swamp.py).
local Entity = require 'src/world/entities/base/Entity'
local Boss   = require 'src/world/entities/base/Boss'
local Mud    = require 'src/world/systems/FlightMud'

local Vine = Entity.extend(Entity, { debugColor = { 0.4, 0.8, 0.3 },
    hitbox = { outerW = 0.8, outerH = 0.8, innerW = 0.7, innerH = 0.7 } })

local SCALE, FW = 4, 16
local GRAV = 1500                 -- px/s² del tronco cortado
local HIT = { 1, 0, 0, 0, 0 }     -- (volando no hay empuje: Knockback)
Vine.LOG_R = 26                   -- px del radio del tronco

local img, quads
function Vine.loadAssets()
    if img then return end
    img = love.graphics.newImage('assets/images/world/flappy/vine-Sheet.png')
    img:setFilter('nearest', 'nearest')
    quads = {}
    for i = 1, 3 do quads[i] = love.graphics.newQuad((i - 1) * FW, 0, FW, FW, img:getDimensions()) end
end
function Vine.sizePx() return FW * SCALE, FW * SCALE end

function Vine:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state, self.deadTimer, self.t = 'swing', 0, 0
    self.ax, self.ay = (self.col - 0.5) * TILE_PX, (self.row - 1) * TILE_PX
    self.x, self.y = self:swingAt(0)
end

-- Dónde está el tronco en su segundo t
function Vine:swingAt(t)
    local p = self.props
    local a = math.rad(p.swing or 40) * math.sin(2 * math.pi * (t / (p.period or 2.8) + (p.phase or 0)))
    local L = (p.rows or 4) * TILE_PX
    return self.ax + math.sin(a) * L, self.ay + math.cos(a) * L
end

function Vine:canBeStomped() return false end
function Vine:canBeKnocked() return false end
function Vine:isObstacle() return false end
function Vine:isGhost() return true end            -- (el golpe lo da updateCustom)
function Vine:interact() return nil end

-- Lo que toca la ráfaga: la liana entera, no solo el tronco (PlayerFlight:updateBursts)
function Vine:burstBounds()
    local x0, x1 = math.min(self.ax, self.x - Vine.LOG_R), math.max(self.ax, self.x + Vine.LOG_R)
    return { x = x0, y = self.ay, w = x1 - x0, h = self.y + Vine.LOG_R - self.ay }
end
function Vine:onSpecialHit()
    if self.state ~= 'swing' then return false end
    self.state, self.vy, self.deadTimer = 'fall', 0, 0
    Sound.play('vineCut')
    for i = 1, 4 do Entity.emitFx('gas_puff', self.ax + (self.x - self.ax) * i / 5, self.ay + (self.y - self.ay) * i / 5) end
    return true
end

local function touches(self, pa) return self.state == 'swing' and Boss.overlap(self:getInnerBounds(), pa:getInnerBounds()) end
local function strike(self, pa) Boss.strike(pa, HIT, pa.x >= self.x and 1 or -1, require('src/player/DamageSource').of(self)) end
function Vine:updateCustom(dt, level)
    if not self.alive then return true end
    if self.state == 'fall' then
        self.vy = self.vy + GRAV * dt
        self.y = self.y + self.vy * dt
        local bottom = level and (level.mud and Mud.surfaceY(level) or level.heightPx + TILE_PX) or 0
        if level and self.y >= bottom then
            if level.mud then Sound.play('mudSplat', 0.8); Entity.emitFx('mud_splash', self.x, bottom) end
            self.alive = false
        end
        return true
    end
    self.t = self.t + dt
    self.x, self.y = self:swingAt(self.t)
    self:touching(level, touches, strike)
    return true
end

function Vine:render(camX, camY)
    if not self.alive then return end
    love.graphics.setColor(1, 1, 1, 1)
    if self.state == 'swing' then
        local L = (self.props.rows or 4) * TILE_PX
        local n = math.floor(L / 24)
        for i = 0, n - 1 do
            local k = i / n
            love.graphics.draw(img, quads[(i % 4 == 2) and 2 or 1], math.floor(self.ax + (self.x - self.ax) * k - camX),
                math.floor(self.ay + (self.y - self.ay) * k - camY), 0, SCALE, SCALE, FW / 2, 4)
        end
    end
    love.graphics.draw(img, quads[3], math.floor(self.x - camX), math.floor(self.y - camY), 0, SCALE, SCALE, FW / 2, FW / 2)
end

return {
    name = 'vine', label = 'Liana con tronco', category = 'Flappy', flappyOnly = true, pace = 'trapPace',
    description = 'Solo niveles Flappy: un tronco que se balancea colgado de una liana (−1 al tocarlo). Se pasa en el momento justo, o '
               .. 'la ráfaga corta la liana y el tronco cae.',
    class = Vine,
    defaults = { movement = 'static' }, hide = 'all',
    props = {
        { key = 'rows', kind = 'int', label = 'Largo (casillas)', group = 'Liana', default = 4, min = 1, max = 9, step = 1 },
        { key = 'swing', kind = 'int', label = 'Balanceo (grados)', group = 'Liana', default = 40, min = 0, max = 75, step = 5,
          help = 'A cada lado de la vertical' },
        { key = 'period', kind = 'number', label = 'Ida y vuelta (s)', group = 'Liana', default = 2.8, min = 1.6, max = 8, step = 0.2 },
        { key = 'phase', kind = 'number', label = 'Desfase (0-1)', group = 'Liana', default = 0, min = 0, max = 1, step = 0.05,
          help = 'Para que varias no vayan a la vez' },
    },
    editor = { draw = function(x, y, s)
        Vine.loadAssets()
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, quads[3], x, y, 0, s / FW, s / FW)
    end },
}
