-- CORTINA DE ARENA (solo niveles Flappy; docs/design/flappy-zone-3-desert.md): desde su casilla (la de arriba a la izquierda) cae un
-- chorro de arena de `cols` × `rows` casillas que EMPUJA HACIA ABAJO a quien lo cruza (systems/Push: `pushAt`), sin quitar vida, y
-- tapa lo que hay detrás. No para siempre: 'rest' (nada) → 'warn' (un hilillo, WARN_T s) → 'pour'. No es viento: el ANCLA no la
-- quita. Las GAFAS la aclaran (src/fx/Sight.lua). Todo sale de su reloj (igual en todas partes).
-- Arte: assets/images/world/flappy/sandfall-Sheet.png (3 cuadros de 16x16, ×4: chorro A, chorro B, hilillo; se repite);
-- tools/art/world/make_flappy_desert.py.
local Entity = require 'src/world/entities/base/Entity'
local Sight  = require 'src/fx/Sight'

local Fall = Entity.extend(Entity, { debugColor = { 0.95, 0.8, 0.5 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })

local S, FW = 4, 16
Fall.WARN_T = 0.7                  -- s del hilillo antes de caer
Fall.PUSH   = 500                  -- px/s del chorro (Push: acelera al doble de esto)
local RUN   = 460                  -- px/s a los que corre el dibujo

local img, quads
function Fall.loadAssets()
    if img then return end
    img = love.graphics.newImage('assets/images/world/flappy/sandfall-Sheet.png')
    img:setFilter('nearest', 'nearest')
    quads = {}
    for i = 1, 3 do quads[i] = love.graphics.newQuad((i - 1) * FW, 0, FW, FW, img:getDimensions()) end
end
function Fall.sizePx() return TILE_PX, TILE_PX end

function Fall:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state, self.deadTimer = 'rest', self.props.first or 0
    self.x0, self.y0 = (self.col - 1) * TILE_PX, (self.row - 1) * TILE_PX
    self.x1, self.y1 = self.x0 + (self.props.cols or 2) * TILE_PX, self.y0 + (self.props.rows or 11) * TILE_PX
end

function Fall:canBeStomped() return false end
function Fall:canBeKnocked() return false end
function Fall:canFreeze() return false end
function Fall:isObstacle() return false end
function Fall:isGhost() return true end
function Fall:interact() return nil end
function Fall:onSpecialHit() return false end

function Fall:pushAt(x, y)
    if self.state ~= 'pour' or x < self.x0 or x >= self.x1 or y < self.y0 or y >= self.y1 then return nil end
    return 0, Fall.PUSH
end

function Fall:updateCustom(dt, level)
    self.levelRef = level
    self.deadTimer = self.deadTimer + dt
    local limit = (self.state == 'rest' and (self.props.rest or 1.6)) or (self.state == 'warn' and Fall.WARN_T) or (self.props.pour or 1.8)
    if self.deadTimer >= limit then
        self.deadTimer = self.deadTimer - limit
        self.state = (self.state == 'rest' and 'warn') or (self.state == 'warn' and 'pour') or 'rest'
        if self.state == 'pour' then
            for _, pa in ipairs(level.players or {}) do
                if math.abs(pa.x - self.x0) < 9 * TILE_PX then Sound.play('sandPour'); break end
            end
        end
    end
    return true
end

function Fall:debugBoxes()
    return { { x = self.x0, y = self.y0, w = self.x1 - self.x0, h = self.y1 - self.y0, kind = 'area' } }
end

function Fall:render(camX, camY)
    if self.state == 'rest' then return end
    local T, t = TILE_PX, self.deadTimer
    local x0, x1 = math.floor(self.x0 - camX), math.floor(self.x1 - camX)
    if x1 < 0 or x0 > WINDOW_W then return end
    local y0 = math.floor(self.y0 - camY)
    -- (hasta dónde ha bajado al empezar, y el final que se va soltando)
    local bottom = self.y1 - self.y0
    if self.state == 'warn' then bottom = math.min(bottom, t * 1100) end
    local y1 = y0 + bottom
    local off = math.floor((love.timer.getTime() * RUN) % T / S) * S
    local pour = self.state == 'pour'
    love.graphics.setColor(1, 1, 1, (pour and 0.94 or 1) * Sight.veil(self.levelRef))
    local C = require 'src/ui/Clip'
    C.push(x0, y0, x1 - x0, y1 - y0)
    local n = 0
    for x = x0, x1 - 1, T do
        for y = y0 - T + off, y1, T do love.graphics.draw(img, quads[pour and (n % 2 + 1) or 3], x, y, 0, S, S) end
        n = n + 1
    end
    C.pop()
    love.graphics.setColor(1, 1, 1, 1)
end

return {
    name = 'sandfall', label = 'Cortina de arena', category = 'Flappy', flappyOnly = true,
    description = 'Solo niveles Flappy: un chorro de arena que cae a ratos (con un hilillo de aviso) y empuja hacia abajo a quien lo '
               .. 'cruza; no quita vida. Desde su casilla hacia la derecha y hacia abajo.',
    class = Fall,
    defaults = { movement = 'static' }, hide = 'all', inBlockOk = true,
    props = {
        { key = 'cols', kind = 'int', label = 'Ancho (casillas)', group = 'Cortina', default = 2, min = 1, max = 8, step = 1 },
        { key = 'rows', kind = 'int', label = 'Alto (casillas)', group = 'Cortina', default = 11, min = 1, max = 30, step = 1 },
        { key = 'pour', kind = 'number', label = 'Cae (s)', group = 'Cortina', default = 1.8, min = 0.5, max = 10, step = 0.1 },
        { key = 'rest', kind = 'number', label = 'Descansa (s)', group = 'Cortina', default = 1.6, min = 0.3, max = 10, step = 0.1,
          help = 'Más los 0,7 s del hilillo que avisa' },
        { key = 'first', kind = 'number', label = 'Adelantada (s)', group = 'Cortina', default = 0, min = 0, max = 10, step = 0.1,
          help = 'Para que varias no vayan a la vez' },
    },
    editor = { draw = function(x, y, s)
        Fall.loadAssets()
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, quads[1], x, y, 0, s / FW, s / FW)
    end },
}
