-- BALA DE CAÑÓN (solo niveles Flappy; docs/design/flappy-zone-6-ocean.md): súbdito de RESERVA del barco cañonero (traps/gunboat.lua), del
-- Armatoste y de la espuma ciega (mechanisms/whiteout.lua: entonces es un TABLÓN de los que arrastra el viento, `plank`). Un tiro como el de
-- hielo (traps/iceshot.lua): recto en cualquier dirección (`shoot`), y además en arco (`lobTo`). Quita 1; un pilar la para, la ráfaga la
-- rompe y la RAQUETA la devuelve.
-- Arte: assets/images/world/flappy/cannonball-Sheet.png (5 cuadros de 12x12: dos de la bala, el estallido, dos del tablón), ×4;
-- make_flappy_ocean.py.
local Entity = require 'src/world/entities/base/Entity'
local Shot   = require('src/world/entities/types/traps/iceshot').class
local Spit   = require('src/world/entities/types/traps/swampspit').class

local Ball = Entity.extend(Shot, { debugColor = { 0.3, 0.3, 0.4 },
    hitbox = { outerW = 0.7, outerH = 0.7, innerW = 0.6, innerH = 0.6 } })
local S, FW = 4, 12
function Ball.sizePx() return FW * S, FW * S end
local strip
function Ball.loadAssets() strip = strip or require('src/fx/SpriteStrip').load('assets/images/world/flappy/cannonball-Sheet.png', FW) end

-- (`life`: s hasta deshacerse sola — los trozos de un proyectil que estalla: traps/flakshell.lua —; nil = hasta que toque algo)
function Ball:shoot(tx, ty, bx0, bx1, spd, life)
    self.plank, self.lifeT = false, life
    Shot.shoot(self, tx, ty, bx0, bx1, spd)
end
function Ball:updateCustom(dt, level)
    if self.lifeT and self.state == 'fly' and not self.returned and self.deadTimer >= self.lifeT then self.state, self.deadTimer = 'splat', 0 end
    return Shot.updateCustom(self, dt, level)
end
-- En arco hasta (tx, ty) con la cima en `apex`: cae de arriba (el paraguas la para)
function Ball:lobTo(tx, ty, apex, bx0, bx1)
    self.plank, self.lifeT = false, nil
    self:launch('mud', tx < self.x and -1 or 1, tx, ty, apex, bx0, bx1)
    self.kind, self.g, self.falls = 'log', Spit.T.G, true
end
function Ball:splat()
    self.state, self.deadTimer = 'splat', 0
    Entity.emitFx('sparks', self.x, self.y)
    Sound.play('ballBreak')
end
function Ball:netPack() return { self.plank and 1 or 0 } end
function Ball:netApply(a, b) if type(b) == 'table' then self.plank = b[1] == 1 end end
function Ball:render(camX, camY)
    if not self.alive then return end
    Ball.loadAssets()
    love.graphics.setColor(1, 1, 1, 1)
    local f = self.state == 'splat' and 3 or math.floor(self.deadTimer * 12) % 2 + (self.plank and 4 or 1)
    strip:draw(f, math.floor(self.x - camX), math.floor(self.y - camY), 0, S, S)
end

return {
    name = 'cannonball', label = 'Bala de cañón', category = 'Flappy', flappyOnly = true, pace = 'bossPace',
    description = 'Solo niveles Flappy: la dispara un barco cañonero (o el Armatoste). Quita 1; un pilar la para y la ráfaga la rompe.',
    class = Ball,
    defaults = { movement = 'static' }, hide = 'all',
    props = {},
    editor = { sprite = 'assets/images/world/flappy/cannonball-Sheet.png', frameW = FW },
}
