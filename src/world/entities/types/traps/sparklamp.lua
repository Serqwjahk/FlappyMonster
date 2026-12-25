-- FAROL DE CHISPAS (solo niveles Flappy; docs/design/flappy-zone-2-swamp.md, la etapa 3): chatarra del Monstruo Malvado, una
-- lámpara colgada de una cadena desde arriba. Cada `every` s (× `trapPace`), con algún jugador a menos de T.RANGE casillas, parpadea
-- T.AIM_T s (aviso) y suelta chispas T.SPARK_T s: quien esté a T.HURT casillas pierde 1 y toda BURBUJA DE GAS a T.GAS casillas se
-- enciende y explota (traps/gasbubble.lua: ignite). La ráfaga la revienta (`diesToSpecial`).
-- Estados: 'idle' → 'aim' → 'spark' → 'idle'. Arte: assets/images/world/flappy/sparklamp-Sheet.png (3 cuadros 16x16, ×4) y
-- spark-Sheet.png (2 cuadros 32x32, ×4); tools/art/world/make_flappy_swamp.py.
local Entity = require 'src/world/entities/base/Entity'
local Boss   = require 'src/world/entities/base/Boss'

local Lamp = Entity.extend(Entity, { debugColor = { 1, 0.9, 0.3 },
    hitbox = { outerW = 0.8, outerH = 0.8, innerW = 0.7, innerH = 0.7 } })
local T = { AIM_T = 0.7, SPARK_T = 0.5, HURT = 0.9, GAS = 1.7, RANGE = 20, EVERY = 3 }
Lamp.T = T
Lamp.wantsLevel = true         -- (la cadena llega hasta lo primero sólido de encima)
local HIT = { 1, 0, 0, 0, 0 }
local SCALE, FW = 4, 16
local img, quads, sparkImg, sparkQuads
function Lamp.loadAssets()
    if img then return end
    img = love.graphics.newImage('assets/images/world/flappy/sparklamp-Sheet.png')
    img:setFilter('nearest', 'nearest')
    quads = {}
    for i = 1, 3 do quads[i] = love.graphics.newQuad((i - 1) * FW, 0, FW, FW, img:getDimensions()) end
    sparkImg = love.graphics.newImage('assets/images/world/flappy/spark-Sheet.png')
    sparkImg:setFilter('nearest', 'nearest')
    sparkQuads = {}
    for i = 1, 2 do sparkQuads[i] = love.graphics.newQuad((i - 1) * 32, 0, 32, 32, sparkImg:getDimensions()) end
end
function Lamp.sizePx() return FW * SCALE, FW * SCALE end

function Lamp:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state, self.deadTimer = 'idle', 0
    self.waitT = 1 + (tonumber(self.props.first) or 0)
end
function Lamp:canBeStomped() return false end
function Lamp:canBeKnocked() return false end
function Lamp:isObstacle() return false end
function Lamp:interact() return nil end

function Lamp:near(level)
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and math.abs(pa.x - self.x) <= T.RANGE * TILE_PX then return true end
    end
    return false
end

local function touches(self, pa)
    if self.state ~= 'spark' then return false end
    local b = pa:getInnerBounds()
    local dx = math.max(b.x - self.x, 0, self.x - b.x - b.w)
    local dy = math.max(b.y - self.y, 0, self.y - b.y - b.h)
    return dx * dx + dy * dy <= (T.HURT * TILE_PX) ^ 2
end
local function strike(self, pa) Boss.strike(pa, HIT, pa.x >= self.x and 1 or -1, require('src/player/DamageSource').of(self)) end
function Lamp:updateCustom(dt, level)
    if not level or not self.alive then return true end
    self.deadTimer = self.deadTimer + dt
    self:touching(level, touches, strike)
    if self.state == 'idle' then
        if not self:near(level) then return true end
        self.waitT = self.waitT - dt
        if self.waitT <= 0 then
            self.state, self.deadTimer = 'aim', 0
            Sound.play('clawServo', 1.4)
        end
    elseif self.state == 'aim' then
        if self.deadTimer >= T.AIM_T then
            self.state, self.deadTimer = 'spark', 0
            Sound.play('lampSpark')
            Entity.emitFx('sparks', self.x, self.y)
        end
    elseif self.state == 'spark' then
        for _, e in ipairs(level.liveEntities or {}) do
            if e.alive and e.ignite and e.state ~= 'reserve' and (e.x - self.x) ^ 2 + (e.y - self.y) ^ 2 <= (T.GAS * TILE_PX) ^ 2 then e:ignite() end
        end
        if self.deadTimer >= T.SPARK_T then
            self.state, self.deadTimer = 'idle', 0
            self.waitT = math.max(0.4, (tonumber(self.props.every) or T.EVERY) - T.AIM_T - T.SPARK_T)
        end
    end
    return true
end

function Lamp:render(camX, camY)
    if not self.alive or Entity.SPECIAL_DEATH[self.state] then return end
    local x, y = math.floor(self.x - camX), math.floor(self.y - camY)
    love.graphics.setColor(0.16, 0.16, 0.2, 1)
    if not self.topY then
        self.topY = 0
        for r = self.row - 1, 1, -1 do
            if self.levelRef and self.levelRef:getDef(self.col, r).collision == 'solid' then self.topY = r * TILE_PX; break end
        end
    end
    for cy = math.floor(self.topY - camY), y - 32, 16 do                                  -- (la cadena, hasta arriba)
        love.graphics.rectangle('fill', x - 4, cy, 8, 8)
        love.graphics.rectangle('fill', x - 2, cy + 8, 4, 8)
    end
    local f = 1
    if self.state == 'spark' then f = 3 elseif self.state == 'aim' then f = math.floor(self.deadTimer * 12) % 2 + 1 end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, quads[f], x, y, 0, SCALE, SCALE, FW / 2, FW / 2)
    if self.state == 'spark' then
        love.graphics.draw(sparkImg, sparkQuads[math.floor(self.deadTimer * 16) % 2 + 1], x, y, 0, SCALE, SCALE, 16, 16)
    end
end

return {
    name = 'sparklamp', label = 'Farol de chispas', category = 'Flappy', flappyOnly = true, pace = 'trapPace', diesToSpecial = true,
    description = 'Solo niveles Flappy: cuelga de una cadena; cada pocos segundos parpadea y suelta chispas (−1 si estás al lado) que hacen '
               .. 'explotar las burbujas de gas cercanas. La ráfaga lo revienta.',
    class = Lamp, debris = { material = 'metal' },
    defaults = { movement = 'static' }, hide = 'all',
    props = {
        { key = 'every', kind = 'number', label = 'Cada (s)', group = 'Farol', default = T.EVERY, min = 1.8, max = 10, step = 0.2 },
        { key = 'first', kind = 'number', label = 'Primera (s)', group = 'Farol', default = 0, min = 0, max = 10, step = 0.2,
          help = 'Segundos de más hasta la primera (para desfasar varios)' },
    },
    editor = { sprite = 'assets/images/world/flappy/sparklamp-Sheet.png', frameW = FW },
}
