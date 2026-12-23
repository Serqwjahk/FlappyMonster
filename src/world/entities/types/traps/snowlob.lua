-- BOLA DE NIEVE del mortero (solo niveles Flappy; docs/bosses/icebreaker.md): súbdito de RESERVA del Rompehielos. Es el tronco lanzado del
-- Talapinos (traps/loglob.lua: sube, avisa con su marca y cae) con otro oficio: no quita vida, CONGELA (systems/FlightIce).
-- Arte: assets/images/world/flappy/snowlob-Sheet.png (2 cuadros 14x14), ×4; tools/art/bosses/make_icebreaker.py.
local Entity = require 'src/world/entities/base/Entity'
local Log    = require('src/world/entities/types/traps/loglob').class

local Ball = Entity.extend(Log, { debugColor = { 0.85, 0.93, 1 } })
Ball.HW, Ball.HH = 24, 24
Ball.FW = 14
Ball.MARK = { { 0.1, 0.19, 0.31 }, { 0.91, 0.98, 1 }, { 0.29, 0.58, 0.77 } }

local img, quads
function Ball.loadAssets()
    if img then return end
    img = love.graphics.newImage('assets/images/world/flappy/snowlob-Sheet.png')
    img:setFilter('nearest', 'nearest')
    quads = {}
    for i = 1, 2 do quads[i] = love.graphics.newQuad((i - 1) * Ball.FW, 0, Ball.FW, Ball.FW, img:getDimensions()) end
end
function Ball:look() Ball.loadAssets(); return img, quads, Ball.FW / 2, Ball.FW / 2 end

function Ball:onWarn() Sound.play('snowLand') end
function Ball:onPlayer(pa) require('src/world/systems/FlightIce').freeze(pa); return true end
function Ball:land(level, what)
    local x, y = self:loadPos()
    Sound.play(what == 'umbrella' and 'umbrellaTap' or 'iceTink')
    Entity.emitFx('snow_puff', x, y)
end

return {
    name = 'snowlob', label = 'Bola de nieve lanzada', category = 'Flappy', flappyOnly = true, pace = 'bossPace',
    description = 'Solo niveles Flappy: la dispara el mortero del Rompehielos y cae donde dice su marca. Congela; el paraguas la para y la ráfaga la deshace.',
    class = Ball,
    defaults = { movement = 'static' }, hide = 'all',
    props = {},
    editor = { sprite = 'assets/images/world/flappy/snowlob-Sheet.png', frameW = Ball.FW },
}
