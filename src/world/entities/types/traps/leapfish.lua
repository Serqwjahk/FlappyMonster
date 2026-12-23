-- PEZ SALTARÍN (solo niveles Flappy con mar; docs/design/flappy-zone-6-ocean.md): cada `rest` s borbotea en el agua (WARN_T, avisa) y salta en
-- arco: sube `len` casillas y cae `span` más allá (− = hacia la izquierda). Tocarlo: -1. La ráfaga lo tumba un rato. El reloj y los estados
-- son los de lo que sale a ratos (base/Spurt); aquí, su arco. Sale de la superficie de AHORA: con la ola alta, llega más arriba.
-- Arte: assets/images/world/flappy/leapfish-Sheet.png (2 cuadros de 20x14, hacia la derecha), ×4; make_flappy_ocean.py.
local Entity = require 'src/world/entities/base/Entity'
local Boss   = require 'src/world/entities/base/Boss'
local Spurt  = require 'src/world/entities/base/Spurt'
local Mud    = require 'src/world/systems/FlightMud'

local Fish = Entity.extend(Spurt, { debugColor = { 1, 0.7, 0.4 } })
Fish.WARN_T, Fish.OUT_T, Fish.BROKEN = 0.7, 1.25, 4
Fish.HW, Fish.HH = 26, 18
Fish.warnSound, Fish.outSound = 'fishBubbles', 'fishLeap'
Fish.breaks, Fish.wantsLevel = true, true
Fish.HIT = { 1, 240, -160, 0.25, 0 }
local S, FW = 4, 20
local strip
function Fish.loadAssets() strip = strip or require('src/fx/SpriteStrip').load('assets/images/world/flappy/leapfish-Sheet.png', FW) end

function Fish:waterAt(x)
    local lv = self.levelRef
    return lv and lv.mud and Mud.surfaceY(lv, x) or self.row * TILE_PX
end
-- Dónde está a los k (0-1) del salto → x, y, cuánto sube (− = cae)
function Fish:arc(k)
    local x0 = (self.col - 0.5) * TILE_PX
    local x = x0 + (self.props.span or -2) * TILE_PX * k
    return x, self:waterAt(x) + 20 - self:full() * 4 * k * (1 - k), 1 - 2 * k
end
function Fish:box()
    if self.state ~= 'out' then
        local x = self:arc(0)
        return { x = x - 1, y = -1e4, w = 0, h = 0 }
    end
    local x, y = self:arc(self.deadTimer / self.OUT_T)
    return { x = x - self.HW, y = y - self.HH, w = self.HW * 2, h = self.HH * 2 }
end
Fish.burstBounds = Fish.box
function Fish:onTouch(pa)
    Boss.strike(pa, Fish.HIT, (self.props.span or -2) < 0 and -1 or 1, require('src/player/DamageSource').of(self, 'body'))
end
function Fish:onSpecialHit()
    if self.state ~= 'out' then return false end
    local x, y = self:arc(self.deadTimer / self.OUT_T)
    self.state, self.deadTimer = 'broken', 0
    Sound.play('waterSplash')
    Entity.emitFx('water_splash', x, y)
    return true
end
function Fish:updateCustom(dt, level)
    local was = self.state
    Spurt.updateCustom(self, dt, level)
    if self.state ~= was and (self.state == 'out' or was == 'out' and self.state == 'rest') then
        local x = self:arc(self.state == 'out' and 0 or 1)
        Entity.emitFx('water_splash', x, self:waterAt(x))
    end
    return true
end
function Fish:render(camX, camY)
    if self.state == 'warn' then                       -- los borbotones
        local x = self:arc(0)
        local y, t = self:waterAt(x), self.deadTimer
        for i = 0, 4 do
            local k = (t * 2.2 + i * 0.23) % 1
            local r = 4 + 4 * (i % 2)
            love.graphics.setColor(0.09, 0.24, 0.42, 1)
            love.graphics.rectangle('fill', math.floor(x - 30 + i * 13 - camX) - 2, math.floor(y - k * 34 - camY) - 2, r + 4, r + 4)
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.rectangle('fill', math.floor(x - 30 + i * 13 - camX), math.floor(y - k * 34 - camY), r, r)
        end
        love.graphics.setColor(1, 1, 1, 1)
        return
    end
    if self.state ~= 'out' then return end
    Fish.loadAssets()
    local x, y, up = self:arc(self.deadTimer / self.OUT_T)
    local d = (self.props.span or -2) < 0 and -1 or 1
    -- (la cabeza por delante: a octavos de vuelta)
    local a = -math.floor(up * 1.6 * 4 / math.pi + 0.5) * math.pi / 4
    love.graphics.setColor(1, 1, 1, 1)
    strip:draw(math.floor(self.deadTimer * 10) % 2 + 1, math.floor(x - camX), math.floor(y - camY), a * d, S * d, S)
end

return {
    name = 'leapfish', label = 'Pez saltarín', category = 'Flappy', flappyOnly = true, class = Fish, awake = true, pace = 'trapPace',
    description = 'Solo niveles Flappy con mar: borbotea y salta del agua en arco. Quita 1; la ráfaga lo tumba un rato.',
    hide = 'all', defaults = { movement = 'static' }, inBlockOk = true,
    props = {
        { key = 'len', kind = 'number', label = 'Salta (casillas)', group = 'Pez', default = 5, min = 1, max = 10, step = 0.5 },
        { key = 'span', kind = 'number', label = 'Cae a (casillas; − = izquierda)', group = 'Pez', default = -2, min = -8, max = 8, step = 0.5 },
        { key = 'rest', kind = 'number', label = 'Espera (s)', group = 'Pez', default = 1.4, min = 0.3, max = 10, step = 0.1 },
        { key = 'first', kind = 'number', label = 'Adelantado (s)', group = 'Pez', default = 0, min = 0, max = 10, step = 0.1 },
    },
    editor = { sprite = 'assets/images/world/flappy/leapfish-Sheet.png', frameW = FW },
}
