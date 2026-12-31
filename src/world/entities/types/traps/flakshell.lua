-- PROYECTIL QUE ESTALLA (solo niveles Flappy; docs/bosses/armatoste.md): súbdito de RESERVA del Armatoste. Es una bala de cañón
-- (traps/cannonball.lua: choque, ráfaga y raqueta, los suyos) que va a un punto MARCADO desde que sale y allí estalla en PIECES balas de vida
-- corta (las pone la reserva del mismo dueño). Rota antes de llegar (ráfaga, raqueta, o contra alguien), no estalla.
-- Arte: assets/images/world/flappy/flakshell-Sheet.png (2 cuadros 12x12) y flakmark-Sheet.png (3 de 18x18), ×4; make_armatoste_machine.py.
local Entity = require 'src/world/entities/base/Entity'
local Ball   = require('src/world/entities/types/traps/cannonball').class
local Racket = require 'src/world/systems/Racket'

local Flak = Entity.extend(Ball, { debugColor = { 0.9, 0.4, 0.2 } })
Flak.PIECES, Flak.SPD, Flak.LIFE = 6, 280, 0.85
local S, FW, MW = 4, 12, 18
local strip, mark
function Flak.loadAssets()
    Ball.loadAssets()
    local Strip = require 'src/fx/SpriteStrip'
    strip = strip or Strip.load('assets/images/world/flappy/flakshell-Sheet.png', FW)
    mark = mark or Strip.load('assets/images/world/flappy/flakmark-Sheet.png', MW)
end

-- Ya en la boca (appearAt): llega a (tx, ty) en `t` s y estalla; `turn` = hacia dónde sale el primer trozo (radianes)
function Flak:fuse(tx, ty, t, turn)
    local d = math.sqrt((tx - self.x) ^ 2 + (ty - self.y) ^ 2)
    self:shoot(tx, ty, nil, nil, math.max(60, d / t))
    self.tx, self.ty, self.fuseT, self.turn = tx, ty, t, turn or 0
end
function Flak:burst(level)
    local o = Racket.ownerOf(level, self)
    self:splat()
    Sound.play('flakBurst')
    Entity.emitFx('bomb_blast', self.x, self.y)
    for i = 1, o and Flak.PIECES or 0 do
        local b = o:freeMinion(level, 'cannonball')
        if b then
            local a = self.turn + i * 2 * math.pi / Flak.PIECES
            b:appearAt(self.x, self.y)
            b:shoot(self.x + math.cos(a) * 100, self.y + math.sin(a) * 100, nil, nil, Flak.SPD, Flak.LIFE)
        end
    end
end
function Flak:updateCustom(dt, level)
    if level and self.alive and self.state == 'fly' and not self.returned and self.fuseT and self.deadTimer + dt >= self.fuseT then
        self.x, self.y = self.tx, self.ty
        self:burst(level)
        return true
    end
    return Ball.updateCustom(self, dt, level)
end

-- Red: adónde va (0 = ya no va a estallar)
function Flak:netPack()
    local on = self.state == 'fly' and not self.returned and self.tx
    return { on and math.floor(self.tx) or 0, on and math.floor(self.ty) or 0 }
end
function Flak:netApply(a, b)
    if type(b) ~= 'table' then return end
    self.tx, self.ty = (b[1] or 0) ~= 0 and b[1] or nil, b[2]
end
function Flak:render(camX, camY)
    if not self.alive then return end
    if self.state == 'splat' then return Ball.render(self, camX, camY) end
    Flak.loadAssets()
    love.graphics.setColor(1, 1, 1, 1)
    if self.tx and not self.returned then
        mark:draw(math.floor(self.deadTimer * 9) % 3 + 1, math.floor(self.tx - camX), math.floor(self.ty - camY), 0, S, S)
    end
    strip:draw(math.floor(self.deadTimer * 12) % 2 + 1, math.floor(self.x - camX), math.floor(self.y - camY), 0, S, S)
end

return {
    name = 'flakshell', label = 'Proyectil que estalla', category = 'Flappy', flappyOnly = true, pace = 'bossPace',
    description = 'Solo niveles Flappy: lo dispara el Armatoste a un sitio marcado y allí estalla en seis balas. Te quita 1; la ráfaga lo rompe antes.',
    class = Flak,
    defaults = { movement = 'static' }, hide = 'all',
    props = {},
    editor = { sprite = 'assets/images/world/flappy/flakshell-Sheet.png', frameW = FW },
}
