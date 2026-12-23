-- BOLA DE ARENA (solo niveles Flappy; docs/bosses/sandblaster.md): súbdito de RESERVA del Sopladunas, que la dispara por el
-- ventilador al soplar, recta hacia donde estaba el jugador. Es un escupitajo del Chupaciénagas (traps/swampspit.lua: estados, choque
-- con pilares, zona y arena, un golpe de −1) que va recto como su tronco: aquí solo su puntería, su aspecto y su ruido al romperse.
-- Arte: assets/images/bosses/sandblaster/ball-Sheet.png (3 cuadros 10x10: dos de vuelo y deshecha), ×6; tools/art/bosses/make_sandblaster.py.
local Entity = require 'src/world/entities/base/Entity'
local Spit   = require('src/world/entities/types/traps/swampspit').class

local Shot = Entity.extend(Spit, { debugColor = { 0.95, 0.8, 0.5 },
    hitbox = { outerW = 0.7, outerH = 0.7, innerW = 0.6, innerH = 0.6 } })
Shot.SPD, Shot.VY_MAX = 460, 170                         -- px/s de lado; lo que sube o baja como mucho
local S, FW = 6, 10

local img, quads
function Shot.loadAssets()
    if img then return end
    img = love.graphics.newImage('assets/images/bosses/sandblaster/ball-Sheet.png')
    img:setFilter('nearest', 'nearest')
    quads = {}
    for i = 1, 3 do quads[i] = love.graphics.newQuad((i - 1) * FW, 0, FW, FW, img:getDimensions()) end
end

-- Ya en la boca (appearAt): hacia `dir`, apuntando a (tx, ty) si queda por delante
function Shot:fire(dir, tx, ty, bx0, bx1)
    self:launch('log', dir, nil, nil, nil, bx0, bx1)      -- ('log': recta, sin gravedad, la ráfaga se para en ella)
    self.vx, self.vy = self.facing * Shot.SPD, 0
    local ahead = tx and (tx - self.x) * self.facing or 0
    if ahead > TILE_PX then
        self.vy = math.max(-Shot.VY_MAX, math.min(Shot.VY_MAX, (ty - self.y) / (ahead / Shot.SPD)))
    end
end

function Shot:splat()
    self.state, self.deadTimer = 'splat', 0
    Entity.emitFx('sand_splash', self.x, self.y)
    Sound.play('sandSplat')
end
function Shot:onSpecialHit()
    if self.state ~= 'fly' then return false end
    self:splat()
    return true
end

function Shot:render(camX, camY)
    if not self.alive then return end
    local f = (self.state == 'splat') and 3 or (math.floor(self.deadTimer * 10) % 2 + 1)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, quads[f], math.floor(self.x - camX), math.floor(self.y - camY), 0, S, S, FW / 2, FW / 2)
end

return {
    name = 'sandshot', label = 'Bola de arena', category = 'Flappy', flappyOnly = true, pace = 'bossPace',
    description = 'Solo niveles Flappy: la dispara el Sopladunas al soplar. Va recta hacia donde estabas, te quita 1 y la ráfaga la rompe.',
    class = Shot,
    defaults = { movement = 'static' }, hide = 'all',
    props = {},
    editor = { sprite = 'assets/images/bosses/sandblaster/ball-Sheet.png', frameW = FW },
}
