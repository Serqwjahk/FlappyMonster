-- LA REJA DE SALIDA (solo niveles Flappy; el usuario, 2026-12-23: donde el camino se parte en dos, por el fácil se llegaba al otro lado y se
-- abría la jaula desde detrás; «una pared de salida que se abre sola cuando pasas por toda la zona»; docs/gameplay/flappy-campaign.md):
-- barrotes de `rows` casillas de alto, desde su casilla hacia arriba, al final de una ruta partida. Sólida (como el muro agrietado) y para la
-- ráfaga. Se abre SOLA cuando un jugador llega por DENTRO: a la izquierda de ella, a `reach` casillas o menos y a su altura; la piedra que
-- parte las rutas hace el resto (a ese sitio solo se llega por la entrada). No se vuelve a cerrar. Por fuera no la abre nada.
-- La luz de su candado: roja, cerrada; verde, abierta. Por fuera, cerca, un bocadillo dice por dónde se abre (solo dibujo).
-- Las pone flappy_lib.Course.write en cada ruta partida con jaula (lo mira flappy_campaign `rejas`).
-- Arte: assets/images/world/flappy/exitgate-Sheet.png (tools/art/items/make_flappy_items.py): barrotes, candado rojo y candado verde, 16x16.
local Entity = require 'src/world/entities/base/Entity'
local Bubble = require 'src/ui/HintBubble'

local Gate = Entity.extend(Entity, { debugColor = { 0.6, 0.65, 0.75 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
Gate.solidFull = true

local T = TILE_PX
local OPEN_T = 0.35                     -- s que tarda en esconderse (deja de estorbar al momento)
local LEFT = 20                         -- px de barrotes que quedan a la vista, abierta
local HINT = 5                          -- casillas por fuera a las que sale el aviso
local img, quads
function Gate.loadAssets()
    if img then return end
    img = love.graphics.newImage('assets/images/world/flappy/exitgate-Sheet.png')
    img:setFilter('nearest', 'nearest')
    quads = {}
    for i = 1, 3 do quads[i] = love.graphics.newQuad((i - 1) * 16, 0, 16, 16, 48, 16) end
end
function Gate.sizePx() return T, T end

function Gate:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    local rows = math.max(1, math.floor(tonumber(self.props.rows) or 4))
    self.x0, self.x1 = (self.col - 1) * T, self.col * T
    self.y0, self.y1 = (self.row - rows) * T, self.row * T
    self.x, self.y = (self.x0 + self.x1) / 2, (self.y0 + self.y1) / 2
    self.outerW, self.outerH = T, self.y1 - self.y0
    self.innerW, self.innerH = self.outerW, self.outerH
    self.state = 'shut'
end

function Gate:getOuterBounds(into) return Entity.box(into, self.x0, self.y0, T, self.y1 - self.y0) end
function Gate:getInnerBounds(into) return self:getOuterBounds(into) end
function Gate:isSolidBody() return self.alive and self.state == 'shut' end
function Gate:isObstacle() return self:isSolidBody() end
function Gate:canBeStomped() return false end
function Gate:isGhost() return true end            -- (no se toca como un enemigo: solo choca)
function Gate:canBeKnocked() return false end
function Gate:canFreeze() return false end
function Gate:netAtRest() return self.state == 'shut' end
function Gate:netRest() self.state = 'shut' end

function Gate:updateCustom(dt, level)
    if self.state ~= 'shut' then self.deadTimer = self.deadTimer + dt return true end
    local reach = (tonumber(self.props.reach) or 5) * T
    for _, pa in ipairs(level and level.players or {}) do
        if not pa.dying and pa.alive ~= false and pa.x < self.x0 and pa.x >= self.x0 - reach and pa.y > self.y0 and pa.y < self.y1 then
            self.state, self.deadTimer = 'open', 0
            Sound.play('doorOpen', 1.25)
            break
        end
    end
    return true
end

-- Cerrada, la ráfaga se para en ella
function Gate:onSpecialHit()
    if self.state ~= 'shut' then return false end
    Sound.play('headBump')
    return true
end

function Gate:render(camX, camY)
    local h = self.y1 - self.y0
    local k = self.state == 'shut' and 0 or math.min(1, (self.deadTimer or 0) / OPEN_T)
    -- (se esconde en el techo; si arriba tiene piedra — una galería de abajo —, por el borde de abajo)
    local dy = math.floor((h - LEFT) * k) * (self.y0 <= 0 and -1 or 1)
    local x = math.floor(self.x0 - camX)
    love.graphics.setColor(1, 1, 1, 1)
    for y = self.y0, self.y1 - 1, T do
        love.graphics.draw(img, quads[1], x, math.floor(y - camY) + dy, 0, T / 16, T / 16)
    end
    local ly = self.y0 <= 0 and self.y0 or self.y1 - T
    if k < 1 then ly = ly + (h - T) / 2 * (self.y0 <= 0 and 1 or -1) * (1 - k) end
    love.graphics.draw(img, quads[self.state == 'shut' and 2 or 3], x, math.floor(ly - camY), 0, T / 16, T / 16)
end

function Gate:renderOverlay(camX, camY, viewer, dt)
    local near = self.state == 'shut' and viewer and not viewer.dying and viewer.x > self.x1 and viewer.x < self.x1 + HINT * T
                 and viewer.y > self.y0 - T and viewer.y < self.y1 + T or false
    self.show = Bubble.fade(self.show, near, dt)
    if (self.show or 0) <= 0 then return end
    local mid = self.y - camY
    Bubble.draw(self, 'flappy.gate_hint', nil, nil, self.x - camX, mid - 32, mid + 32, self.show, near)
end

return {
    name = 'exitgate', label = 'Reja de salida', category = 'Flappy', flappyOnly = true,
    description = 'Barrotes sólidos al final de una ruta partida: paran la ráfaga y se abren solos cuando alguien llega por dentro (desde la izquierda, a su altura). Por fuera no se abren.',
    class = Gate,
    defaults = { movement = 'static' }, hide = 'all',
    props = {
        { key = 'rows', kind = 'int', label = 'Alto (casillas)', group = 'Reja', default = 4, min = 1, max = 11, step = 1,
          help = 'Desde la casilla de la entidad hacia arriba' },
        { key = 'reach', kind = 'int', label = 'Se abre a (casillas)', group = 'Reja', default = 5, min = 1, max = 12, step = 1,
          help = 'A qué distancia, por dentro, la abre un jugador' },
    },
    editor = { draw = function(x, y, s)
        Gate.loadAssets()
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, quads[1], x, y, 0, s / 16, s / 16)
        love.graphics.draw(img, quads[2], x, y, 0, s / 16, s / 16)
    end },
}
