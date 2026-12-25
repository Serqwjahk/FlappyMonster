-- LA FLECHA (docs/design/puzzle-rooms.md § 7): se pone en la casilla vacía de encima del suelo y manda al Gummy del camino hacia
-- donde apunta cuando la pisa andando (él la busca: TrailGummy:turnAt, justo en su centro, igual a cualquier FPS). Nadie más le
-- hace caso. Con su Activador en ON apunta al revés: sigue a la señal, no a sus cambios (nada que recordar ni que reiniciar).
-- Arte: assets/images/mechanisms/turnarrow/ (tools/art/world/make_trailgummy.py). Sonido: tools/sounds/trailgummy.py.
local Entity = require 'src/world/entities/base/Entity'

local Arrow = Entity.extend(Entity, { debugColor = { 0.4, 0.7, 1 },
    hitbox = { outerW = 0.8, outerH = 0.6, innerW = 0.01, innerH = 0.01 } })

local T, S = TILE_PX, GUMMY_SCALE

function Arrow.sizePx() return T, T end
function Arrow:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.facing = self.props.dir == 'left' and -1 or 1
    self.state, self.deadTimer = 'rest', 0
end
function Arrow:isGhost() return true end
function Arrow:interact() return nil end
function Arrow:canBePushed() return false end
function Arrow:netAtRest() return self.facing == (self.props.dir == 'left' and -1 or 1) end
function Arrow:netRest() self:init() end

-- Hacia dónde manda ahora: 1 (derecha) o -1
function Arrow:dirNow(level)
    local d = self.props.dir == 'left' and -1 or 1
    return level:signal(self.props.id or 1) and -d or d
end

function Arrow:updateCustom(dt, level)
    self.deadTimer = self.deadTimer + dt
    local d = self:dirNow(level)
    if d ~= self.facing then
        self.facing = d
        Sound.play('arrowFlip')
        Entity.emitFx('sparks', self.x, self.y)
    end
    return true
end

local sheet
local function drawAt(frame, x, y, k, dir)
    sheet = sheet or require('src/fx/SpriteStrip').load('assets/images/mechanisms/turnarrow/turnarrow-Sheet.png', 16)
    love.graphics.setColor(1, 1, 1, 1)
    sheet:draw(frame, x, y, 0, k * dir, k)
end
function Arrow:render(camX, camY)
    drawAt(math.floor(self.deadTimer * 3) % 2 + 1, math.floor(self.x - camX), math.floor(self.y - camY), S, self.facing)
end

return {
    name = 'turnarrow', label = 'Flecha', category = 'Mecanismos', class = Arrow, pace = false,
    description = 'El Gummy del camino que la pisa se va hacia donde apunta (los demás no le hacen caso). Conectada a un Activador, en ON '
               .. 'apunta al revés. Colócala en la casilla vacía de encima del suelo.',
    defaults = { movement = 'static' }, hide = 'all',
    activatable = true,
    props = {
        { key = 'dir', kind = 'enum', label = 'Apunta hacia', group = 'Flecha', default = 'right',
          options = { { value = 'right', label = 'Derecha' }, { value = 'left', label = 'Izquierda' } } },
    },
    editor = { draw = function(x, y, s) drawAt(1, x + s / 2, y + s / 2, s / 16, 1) end },
}
