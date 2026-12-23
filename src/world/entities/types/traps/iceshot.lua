-- TIRO DE HIELO (solo niveles Flappy; docs/design/flappy-zone-5-tundra.md): súbdito de RESERVA del foco (traps/searchlight.lua) y del
-- Rompehielos. Es un escupitajo del Chupaciénagas (traps/swampspit.lua: estados, choque con pilares y mar, un golpe de -1) que va recto,
-- en cualquier dirección, a donde estaba lo que vio la luz. La ráfaga lo rompe; un pilar o un cristal lo para.
-- Arte: assets/images/world/flappy/iceshot-Sheet.png (3 cuadros 10x10: dos de vuelo, roto), ×4; make_flappy_tundra.py.
local Entity = require 'src/world/entities/base/Entity'
local Spit   = require('src/world/entities/types/traps/swampspit').class

local Shot = Entity.extend(Spit, { debugColor = { 0.6, 0.9, 1 },
    hitbox = { outerW = 0.8, outerH = 0.8, innerW = 0.7, innerH = 0.7 } })
Shot.SPD = 430
local S, FW = 4, 10
function Shot.sizePx() return FW * S, FW * S end

local strip
function Shot.loadAssets() strip = strip or require('src/fx/SpriteStrip').load('assets/images/world/flappy/iceshot-Sheet.png', FW) end

-- Ya en la boca (appearAt): recto hacia (tx, ty). `bx0, bx1` = la zona (se rompe al salir)
function Shot:shoot(tx, ty, bx0, bx1, spd)
    local dx, dy = tx - self.x, ty - self.y
    local d = math.max(1, math.sqrt(dx * dx + dy * dy))
    self:launch('log', dx < 0 and -1 or 1, nil, nil, nil, bx0, bx1)       -- ('log': recto, sin gravedad, la ráfaga se para en él)
    self.vx, self.vy = dx / d * (spd or Shot.SPD), dy / d * (spd or Shot.SPD)
end

function Shot:splat()
    self.state, self.deadTimer = 'splat', 0
    Entity.emitFx('ice_shatter', self.x, self.y)
    Sound.play('iceTink')
end
function Shot:onSpecialHit()
    if self.state ~= 'fly' then return false end
    self:splat()
    return true
end

function Shot:render(camX, camY)
    if not self.alive then return end
    Shot.loadAssets()
    love.graphics.setColor(1, 1, 1, 1)
    strip:draw(self.state == 'splat' and 3 or math.floor(self.deadTimer * 12) % 2 + 1, math.floor(self.x - camX), math.floor(self.y - camY), 0, S, S)
end

return {
    name = 'iceshot', label = 'Tiro de hielo', category = 'Flappy', flappyOnly = true, pace = 'bossPace',
    description = 'Solo niveles Flappy: lo dispara un foco (o el Rompehielos) a quien ilumina. Quita 1; un pilar lo para y la ráfaga lo rompe.',
    class = Shot,
    defaults = { movement = 'static' }, hide = 'all',
    props = {},
    editor = { sprite = 'assets/images/world/flappy/iceshot-Sheet.png', frameW = FW },
}
