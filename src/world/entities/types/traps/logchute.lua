-- RAMPA DE TRONCOS (solo niveles Flappy; docs/design/flappy-zone-4-taiga.md): en lo alto de la serrería, 2 casillas de ancho. A su ritmo
-- (`rest` s) un tronco asoma y tiembla (aviso) y cae a plomo (base/Dropper): quita 1 y te tira hacia abajo. La ráfaga lo parte.
-- Arte: assets/images/world/flappy/logchute.png (32x16) y falllog-Sheet.png (2 cuadros 28x10, rueda), ×4; make_flappy_taiga.py.
local Entity  = require 'src/world/entities/base/Entity'
local Boss    = require 'src/world/entities/base/Boss'
local Dropper = require 'src/world/entities/base/Dropper'

local Chute = Entity.extend(Dropper, { debugColor = { 0.7, 0.5, 0.3 } })
Chute.WARN_T = 0.8
Chute.REST   = 0.05                 -- (lo que espera va en 'ready': `rest`)
Chute.HW, Chute.HH = 50, 17
Chute.DY     = 14
Chute.HIT    = { 1, 0, 260, 0.2, 0 }        -- vida, empujón (vx, vy), s sin control, s aturdido
Chute.HEAR   = 9                    -- casillas a las que se oye

local S = 4
local img, logImg, lq
function Chute.loadAssets()
    if img then return end
    img = love.graphics.newImage('assets/images/world/flappy/logchute.png')
    logImg = love.graphics.newImage('assets/images/world/flappy/falllog-Sheet.png')
    img:setFilter('nearest', 'nearest'); logImg:setFilter('nearest', 'nearest')
    lq = {}
    for i = 1, 2 do lq[i] = love.graphics.newQuad((i - 1) * 28, 0, 28, 10, logImg:getDimensions()) end
end

function Chute:near(level) return level and self:playerNear(level, Chute.HEAR) end
function Chute:wantsDrop() return self.deadTimer >= (self.props.rest or 1.4) end
function Chute:onWarn(level) if self:near(level) then Sound.play('logKnock') end end
function Chute:onPlayer(pa)
    return Boss.strike(pa, Chute.HIT, 1, require('src/player/DamageSource').of(self, 'body'))
end
function Chute:land(level, what)
    local x, y = self:loadPos()
    if what == 'umbrella' then Sound.play('umbrellaTap')
    elseif what == 'burst' then Sound.play('vineCut')
    elseif self:near(level) then Sound.play('logCrack') end
    Entity.emitFx('log_chips', x, y)
end

function Chute:render(camX, camY)
    local x, y = math.floor(self.x0 - camX), math.floor((self.row - 0.5) * TILE_PX - camY)
    if x > WINDOW_W + 100 or x < -100 then return end
    local st = self.state
    love.graphics.setColor(1, 1, 1, 1)
    if st == 'warn' or st == 'fall' then
        local lx, ly = self:loadPos()
        -- (al avisar asoma poco a poco por debajo de la rampa)
        local out = st == 'warn' and -math.floor((1 - math.min(1, self.deadTimer / 0.3)) * 8) * S or 0
        local f = st == 'fall' and math.floor(self.deadTimer * 12) % 2 + 1 or 1
        love.graphics.draw(logImg, lq[f], math.floor(lx - camX) + self:shakeX(), math.floor(ly - camY) + out, 0, S, S, 14, 5)
    end
    love.graphics.draw(img, x, y, 0, S, S, 16, 8)
end

return {
    name = 'logchute', label = 'Rampa de troncos', category = 'Flappy', flappyOnly = true,
    description = 'Solo niveles Flappy: cada cierto tiempo asoma un tronco (aviso) y cae; quita 1. La ráfaga lo parte. Ocupa 2 casillas; '
               .. 'ponla en la fila de arriba.',
    class = Chute,
    defaults = { movement = 'static' }, hide = 'all', inBlockOk = true,
    props = {
        { key = 'rest', kind = 'number', label = 'Entre troncos (s)', group = 'Rampa', default = 1.4, min = 0.4, max = 10, step = 0.1,
          help = 'Más los 0,8 s de aviso y lo que tarda en caer' },
        { key = 'first', kind = 'number', label = 'Adelantada (s)', group = 'Rampa', default = 0, min = 0, max = 10, step = 0.1,
          help = 'Para que varias no vayan a la vez' },
    },
    editor = { draw = function(x, y, s)
        Chute.loadAssets()
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, x, y, 0, s / 16, s / 16)
    end },
}
