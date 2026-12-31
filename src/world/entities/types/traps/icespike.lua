-- PINCHO DE HIELO (solo niveles Flappy; docs/design/flappy-zone-5-tundra.md): crece de golpe desde un pilar, a ratos y avisando
-- (base/Spurt). Quita 1. La ráfaga lo rompe unos segundos; no cae de arriba: el paraguas no lo para.
-- Arte: assets/images/world/flappy/icespike-Sheet.png (3 cuadros 16x16 hacia abajo: raíz, medio, punta) e icesocket.png (su costra), ×4; make_flappy_tundra.py.
local Entity = require 'src/world/entities/base/Entity'
local Boss   = require 'src/world/entities/base/Boss'
local Spurt  = require 'src/world/entities/base/Spurt'

local Spike = Entity.extend(Spurt, { debugColor = { 0.7, 0.9, 1 } })
Spike.HW = 18
Spike.breaks = true
Spike.TIP = 28                       -- (16 los tapa su costra)
Spike.HIT = { 1, 220, -140, 0.2, 0 }
Spike.warnSound, Spike.outSound = 'iceCreak', 'iceShoot'

local strip, socket
function Spike.loadAssets()
    local SS = require 'src/fx/SpriteStrip'
    strip = strip or SS.load('assets/images/world/flappy/icespike-Sheet.png', 16)
    socket = socket or SS.load('assets/images/world/flappy/icesocket.png', 16)
end

function Spike:onTouch(pa)
    local b = self:box()
    Boss.strike(pa, Spike.HIT, pa.x < b.x + b.w / 2 and -1 or 1, require('src/player/DamageSource').of(self, 'body'))
end

function Spike:render(camX, camY)
    if not self:onScreen(camX) then return end
    Spike.loadAssets()
    love.graphics.setColor(1, 1, 1, 1)
    local st = self.state
    local px = st == 'out' and math.max(Spike.TIP, self:reach()) or st == 'warn' and Spike.TIP + 16 or st == 'rest' and Spike.TIP or 4
    local shake = st == 'warn' and (math.floor(love.timer.getTime() * 24) % 2 == 0 and 4 or -4) or 0
    self:drawOut(strip, 0, px, camX, camY, shake)
    self:drawBase(socket.image, camX, camY)
end

return {
    name = 'icespike', near = true, label = 'Pincho de hielo', category = 'Flappy', flappyOnly = true, pace = 'trapPace',
    description = 'Solo niveles Flappy: sale de un pilar a ratos (avisa: asoma y tiembla) y quita 1. La ráfaga lo rompe. Se pone en la primera '
               .. 'casilla que ocupa, pegado a su pilar.',
    class = Spike,
    defaults = { movement = 'static' }, hide = 'all', inBlockOk = true,
    props = Spurt.props('Pincho'),
    editor = { sprite = 'assets/images/world/flappy/icespike-Sheet.png', frameW = 16 },
}
