-- CHATARRA QUE CAE (solo niveles Flappy; docs/bosses/armatoste.md § El duelo): súbdito de RESERVA del Armatoste. Es el tronco lanzado del
-- Talapinos (traps/loglob.lua: sube, avisa con su marca y cae) con los trozos de la máquina que acaba de perder: salen de la cantera. Quita 1.
-- Arte: assets/images/bosses/armatoste/parts.png (4 trozos de 16x16), ×4; tools/art/bosses/make_armatoste.py.
local Entity = require 'src/world/entities/base/Entity'
local Log    = require('src/world/entities/types/traps/loglob').class

local Junk = Entity.extend(Log, { debugColor = { 0.6, 0.6, 0.7 } })
Junk.HW, Junk.HH = 28, 26
Junk.MARK = { { 0.11, 0.13, 0.15 }, { 0.85, 0.91, 0.95 }, { 0.66, 0.27, 0.23 } }

local img, pairs4
function Junk.loadAssets()
    if img then return end
    img = love.graphics.newImage('assets/images/bosses/armatoste/parts.png')
    img:setFilter('nearest', 'nearest')
    pairs4 = {}
    for i = 1, 4 do
        local q = love.graphics.newQuad((i - 1) * 16, 0, 16, 16, img:getDimensions())
        pairs4[i] = { q, q }
    end
end
-- (qué trozo: sale de dónde cae, igual en todas partes)
function Junk:look() Junk.loadAssets(); return img, pairs4[math.floor(self.x0 / 48) % 4 + 1], 8, 8 end
function Junk:onWarn() Sound.play('clang', 1.3) end
function Junk:land(level, what)
    local x, y = self:loadPos()
    Sound.play(what == 'umbrella' and 'umbrellaTap' or 'ballBreak')
    Entity.emitFx('sparks', x, y)
end

return {
    name = 'junklob', label = 'Chatarra que cae', category = 'Flappy', flappyOnly = true, pace = 'bossPace',
    description = 'Solo niveles Flappy: trozos del Armatoste que caen donde dice su marca. Te quita 1; el paraguas los para y la ráfaga los rompe.',
    class = Junk,
    defaults = { movement = 'static' }, hide = 'all',
    props = {},
    editor = { sprite = 'assets/images/bosses/armatoste/parts.png', frameW = 16 },
}
