-- RAMA NEVADA (solo niveles Flappy; docs/design/flappy-zone-4-taiga.md): sale de un pino (2 casillas; el tronco, a su lado `side`) con
-- un montón de nieve. Al pasarle cerca por debajo tiembla y lo suelta (base/Dropper). No quita vida: se te queda ENCIMA
-- (`pa.snowLoad` = aleteos para sacudírsela: PlayerFlight), te hunde y casi no te deja subir; lo de abajo es lo que hace daño.
-- Arte: assets/images/world/flappy/snowbranch-Sheet.png (2 cuadros 32x16: con nieve, sin ella) y snowclump-Sheet.png (2 de 24x12:
-- cayendo, deshecha), ×4; tools/art/world/make_flappy_taiga.py.
local Entity  = require 'src/world/entities/base/Entity'
local Dropper = require 'src/world/entities/base/Dropper'

local Branch = Entity.extend(Dropper, {})
Branch.REACH = 2.3                  -- casillas a los lados a las que la suelta
Branch.LOAD  = 4                    -- aleteos para sacudírsela
Branch.SHOVE = 420                  -- px/s hacia abajo del golpe
Branch.DY    = 0

local S = 4
local img, quads, clump, cq
function Branch.loadAssets()
    if img then return end
    img = love.graphics.newImage('assets/images/world/flappy/snowbranch-Sheet.png')
    clump = love.graphics.newImage('assets/images/world/flappy/snowclump-Sheet.png')
    img:setFilter('nearest', 'nearest'); clump:setFilter('nearest', 'nearest')
    quads, cq = {}, {}
    for i = 1, 2 do
        quads[i] = love.graphics.newQuad((i - 1) * 32, 0, 32, 16, img:getDimensions())
        cq[i] = love.graphics.newQuad((i - 1) * 24, 0, 24, 12, clump:getDimensions())
    end
end

function Branch:wantsDrop(level) return self:playerNear(level, Branch.REACH) end
function Branch:onWarn()
    Sound.play('branchCreak')
    Entity.emitFx('snow_drip', self.x0, self.y0 + 16)
end
function Branch:reload()
    if not Dropper.reload(self) then return false end
    Entity.emitFx('snow_puff', self.x0, self.y0)             -- (le cae nieve encima: no aparece de la nada)
    return true
end
function Branch:onPlayer(pa)
    if not pa.flight then return false end
    pa.snowLoad = Branch.LOAD
    pa.vy = math.max(pa.vy, Branch.SHOVE)
    return true
end
Branch.grab = Dropper.catch           -- (se queda encima: lo mira el paso del jugador)
function Branch:land(level, what)
    local x, y = self:loadPos()
    Sound.play((what == 'player' or what == 'body') and 'snowThump' or what == 'umbrella' and 'umbrellaTap' or 'snowDrop')
    Entity.emitFx('snow_puff', x, y + self.HH)
end

function Branch:render(camX, camY)
    local x, y = math.floor(self.x0 - camX), math.floor((self.row - 0.5) * TILE_PX - camY)
    if x > WINDOW_W + 100 or x < -100 then return end
    local st = self.state
    local flip = self.props.side == 'left' and -1 or 1
    love.graphics.setColor(1, 1, 1, 1)
    local full = st == 'ready' or st == 'warn'
    -- (al soltar la nieve, la rama da un latigazo hacia arriba)
    local up = (st == 'fall' and self.deadTimer < 0.15) and -8 or 0
    love.graphics.draw(img, quads[full and 1 or 2], x, y + self:shakeX() + up, 0, S * flip, S, 16, 8)
    if st == 'fall' or st == 'hit' then
        local lx, ly = self:loadPos()
        if st == 'hit' then love.graphics.setColor(1, 1, 1, 1 - self.deadTimer / self.HIT_T) end
        love.graphics.draw(clump, cq[st == 'fall' and 1 or 2], math.floor(lx - camX), math.floor(ly - camY), 0, S, S, 12, 6)
        love.graphics.setColor(1, 1, 1, 1)
    end
end

return {
    name = 'snowbranch', near = true, label = 'Rama nevada', category = 'Flappy', flappyOnly = true,
    description = 'Solo niveles Flappy: al pasar por debajo suelta su nieve. No quita vida: te hunde y pesa hasta que te la sacudes '
               .. 'aleteando. Ocupa 2 casillas y sale de un tronco.',
    class = Branch,
    defaults = { movement = 'static' }, hide = 'all', inBlockOk = true,
    props = {
        { key = 'side', kind = 'enum', label = 'El tronco, a la', group = 'Rama', default = 'right',
          options = { { value = 'right', label = 'Derecha' }, { value = 'left', label = 'Izquierda' } } },
    },
    editor = { draw = function(x, y, s)
        Branch.loadAssets()
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, quads[1], x, y, 0, s / 16, s / 16)
    end },
}
