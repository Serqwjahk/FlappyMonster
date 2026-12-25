-- EL BLOQUE ESQUINA (el usuario, 2026-12-25; docs/design/puzzle-rooms-fortress.md): se coloca como un Aplastador — casilla a casilla: base/CellBlock.lua —
-- y GIRA al que entra embistiendo por una de sus dos bocas: sale por la otra. Así se le construye el camino antes de lanzarlo.
-- Su forma (`open`) es fija: la pregunta es siempre DÓNDE va, nunca hacia dónde mira. Por detrás es una pared, y también si nada más salir hay
-- algo sólido: el Aplastador para antes de entrar (lo decide él: Crusher:cornerAhead). Con uno dentro no se mueve.
-- Arte: assets/images/mechanisms/corner/ (tools/art/world/make_corner.py). Sonido: cornerTurn (tools/sounds/crusher.py), lo pone el Aplastador.
local Entity = require 'src/world/entities/base/Entity'
local CellBlock = require 'src/world/entities/base/CellBlock'

local Corner = Entity.extend(CellBlock, { debugColor = { 0.4, 0.8, 1 } })
local T, S = TILE_PX, GUMMY_SCALE
local SHAPES = { ['up-right'] = 1, ['up-left'] = 2, ['down-left'] = 3, ['down-right'] = 4 }        -- (su cuadro)
local BACK = { left = 'right', right = 'left', up = 'down', down = 'up' }

function Corner:init()
    CellBlock.init(self)
    self.open = SHAPES[self.props.open] and self.props.open or 'up-right'
    self.a, self.b = self.open:match('(%a+)%-(%a+)')
end

-- El que viene hacia `run` entra por la boca contraria: por dónde sale (nil = ahí no hay boca)
function Corner:turn(run)
    local mouth = BACK[run]
    if mouth == self.a then return self.b elseif mouth == self.b then return self.a end
end

function Corner:canMove(level)
    for _, e in ipairs(level.liveEntities or {}) do
        if e ~= self and e.alive and e.cc == self.cc and e.cr == self.cr then return false end
    end
    return true
end

-- (detrás de todo: el Aplastador se ve pasar por dentro)
local sheet
local function drawAt(frame, x, y, k)
    sheet = sheet or require('src/fx/SpriteStrip').load('assets/images/mechanisms/corner/corner-Sheet.png', 16)
    love.graphics.setColor(1, 1, 1, 1)
    sheet:draw(frame, x, y, 0, k, k)
end
function Corner:renderBack(camX, camY) drawAt(SHAPES[self.open], math.floor(self.x - camX) + self:shakeX(), math.floor(self.y - camY), S) end
function Corner:render(camX, camY) if EDITOR_VIEW then self:renderBack(camX, camY) end end        -- (el editor solo dibuja `render`)

return {
    name = 'corner', label = 'Bloque esquina', category = 'Mecanismos', class = Corner,
    description = 'Se empuja como un Aplastador (cabezazo: sube; ground pound: baja; andando: de lado). Un Aplastador lanzado que entra por una '
               .. 'de sus dos bocas sale por la otra; por los otros dos lados es una pared.',
    defaults = { movement = 'static' }, hide = 'all',
    props = {
        { key = 'open', kind = 'enum', label = 'Bocas', group = 'Bloque esquina', default = 'up-right',
          options = { { value = 'up-right', label = 'Arriba y derecha' }, { value = 'up-left', label = 'Arriba e izquierda' },
                      { value = 'down-left', label = 'Abajo e izquierda' }, { value = 'down-right', label = 'Abajo y derecha' } },
          help = 'Por dónde se entra y se sale. El jugador no puede girarlo' },
    },
    editor = { draw = function(x, y, s) drawAt(1, x + s / 2, y + s / 2, s / 16) end },
}
