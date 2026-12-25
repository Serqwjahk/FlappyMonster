-- CHORRO DE FRÍO (solo niveles Flappy; docs/design/flappy-zone-5-tundra.md): una boca de hielo en un pilar que, a ratos y avisando, echa
-- un chorro (base/Spurt): no quita vida, CONGELA (systems/FlightIce). La ráfaga lo atraviesa.
-- Arte: assets/images/world/flappy/frostjet-Sheet.png (6 cuadros 16x16 hacia abajo: raíz, medio, punta, y otra vez) y frostvent.png (la
-- boca, 16x16, hacia abajo), ×4; make_flappy_tundra.py.
local Entity = require 'src/world/entities/base/Entity'
local Spurt  = require 'src/world/entities/base/Spurt'

local Jet = Entity.extend(Spurt, { debugColor = { 0.5, 0.8, 1 } })
Jet.HW = 22
Jet.WARN_T, Jet.OUT_T, Jet.GROW_T = 0.8, 1.1, 0.2
Jet.warnSound = 'frostWarn'
Jet.voices = { out = Spurt.outVoice('frostLoop') }          -- (suena lo que dura el chorro y con lo que sale: src/audio/Voices.lua)

local strip, vent
function Jet.loadAssets()
    local SS = require 'src/fx/SpriteStrip'
    strip = strip or SS.load('assets/images/world/flappy/frostjet-Sheet.png', 16)
    vent = vent or SS.load('assets/images/world/flappy/frostvent.png', 16)
end

-- Congela en el paso del JUGADOR (PlayerFlight), para que el cliente en línea también lo prediga
function Jet:grab(pa, level, again)
    return (again or require('src/world/systems/Seen').now(level, self, self.touches, pa)) and require('src/world/systems/FlightIce').freeze(pa)
end

function Jet:render(camX, camY)
    if not self:onScreen(camX) then return end
    Jet.loadAssets()
    local now, st = love.timer.getTime(), self.state
    local f = math.floor(now * 10) % 2
    if st == 'out' then
        love.graphics.setColor(1, 1, 1, 0.85)
        self:drawOut(strip, f * 3, self:reach(), camX, camY)
    elseif st == 'warn' then                               -- (un vaho corto que crece)
        love.graphics.setColor(1, 1, 1, 0.6)
        self:drawOut(strip, f * 3, 20 + 36 * self.deadTimer / Jet.WARN_T, camX, camY)
    end
    love.graphics.setColor(1, 1, 1, 1)
    self:drawBase(vent.image, camX, camY)
end

return {
    name = 'frostjet', label = 'Chorro de frío', category = 'Flappy', flappyOnly = true, pace = 'trapPace',
    description = 'Solo niveles Flappy: sale de un pilar a ratos (avisa con vaho) y te congela en un bloque: caes hasta romperlo machacando. '
               .. 'Se pone en la primera casilla que ocupa, pegado a su pilar.',
    class = Jet,
    defaults = { movement = 'static' }, hide = 'all', inBlockOk = true,
    props = Spurt.props('Chorro'),
    editor = { sprite = 'assets/images/world/flappy/frostvent.png', frameW = 16 },
}
