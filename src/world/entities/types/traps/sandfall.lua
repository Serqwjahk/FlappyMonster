-- CORTINA DE ARENA (solo niveles Flappy; docs/design/flappy-zone-3-desert.md): desde su casilla (la de arriba a la izquierda) cae un
-- chorro de arena de `cols` × `rows` casillas que EMPUJA HACIA ABAJO a quien lo cruza (systems/Push: `pushAt`), sin quitar vida, y
-- tapa lo que hay detrás. No para siempre: 'rest' (nada) → 'warn' (un hilillo, WARN_T s) → 'pour'. No es viento: el ANCLA no la
-- quita (el PARAGUAS, sí). Nada de golpe (el usuario, 2026-12-23): la arena ENTRA cayendo desde arriba y, al acabar, el final del chorro cae también;
-- `span()` dice lo que cubre ahora, y empuja solo ahí. Las GAFAS la aclaran (src/fx/Sight.lua). Todo sale de su reloj (igual en todas partes).
-- Arte: assets/images/world/flappy/sandfall-Sheet.png (3 cuadros de 16x16, ×4: chorro A, chorro B, hilillo; se repite);
-- tools/art/world/make_flappy_desert.py.
local Entity = require 'src/world/entities/base/Entity'
local Sight  = require 'src/fx/Sight'

local Fall = Entity.extend(Entity, { debugColor = { 0.95, 0.8, 0.5 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })

local S, FW = 4, 16
Fall.fallsFromAbove = true         -- (el PARAGUAS la para: systems/Push)
Fall.WARN_T = 0.7                  -- s del hilillo antes de caer
Fall.PUSH   = 900                  -- px/s del chorro (Push: acelera al doble de esto; era 500: el usuario, 2026-12-23, que sea una amenaza)
Fall.JAG_MAX = 56                  -- px que se retrasa como mucho la punta de una tira (solo dibujo)
Fall.RUN    = 1100                 -- px/s a los que bajan el principio y el final del chorro
local FLOW  = 460                  -- px/s a los que corre el dibujo

local img, quads, strips
function Fall.loadAssets()
    if img then return end
    img = love.graphics.newImage('assets/images/world/flappy/sandfall-Sheet.png')
    img:setFilter('nearest', 'nearest')
    quads, strips = {}, {}
    for i = 1, 3 do
        quads[i] = love.graphics.newQuad((i - 1) * FW, 0, FW, FW, img:getDimensions())
        strips[i] = {}
        for k = 0, 3 do strips[i][k] = love.graphics.newQuad((i - 1) * FW + k * 4, 0, 4, FW, img:getDimensions()) end   -- (tiras de 4 px: puntas desiguales)
    end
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

-- Lo que cubre el chorro ahora, de arriba abajo (px del nivel; abajo <= arriba: nada). `pourT` / `endT` = s desde que empezó / acabó
function Fall:span()
    if not self.pourT then return self.y0, self.y0 end
    return math.min(self.y1, self.y0 + (self.endT or 0) * Fall.RUN), math.min(self.y1, self.y0 + self.pourT * Fall.RUN)
end

function Fall:pushAt(x, y)
    if x < self.x0 or x >= self.x1 then return nil end
    local a, b = self:span()
    if y < a or y >= b then return nil end
    return 0, Fall.PUSH
end

function Fall:updateCustom(dt, level)
    self.levelRef = level
    self.deadTimer = self.deadTimer + dt
    if self.pourT then self.pourT = self.pourT + dt end
    if self.endT then
        self.endT = self.endT + dt
        if self.y0 + self.endT * Fall.RUN >= self.y1 + Fall.JAG_MAX then self.pourT, self.endT = nil, nil end
    end
    local limit = (self.state == 'rest' and (self.props.rest or 1.6)) or (self.state == 'warn' and Fall.WARN_T) or (self.props.pour or 1.8)
    if self.deadTimer >= limit then
        self.deadTimer = self.deadTimer - limit
        self.state = (self.state == 'rest' and 'warn') or (self.state == 'warn' and 'pour') or 'rest'
        if self.state == 'rest' then self.endT = self.deadTimer end
        if self.state == 'pour' then
            self.pourT, self.endT, self.fell = self.deadTimer, nil, true
            for _, pa in ipairs(level.players or {}) do
                if math.abs(pa.x - self.x0) < 9 * TILE_PX then Sound.play('sandPour'); break end
            end
        end
    end
    return true
end

-- Red: si ya ha caído alguna vez (al empezar descansa sin nada que acabar de caer)
function Fall:netPack() return { self.fell and 1 or 0 } end
function Fall:netApply(a, b) self.fell = b[1] == 1 end
-- Cliente en línea: el principio y el final del chorro salen del estado y su reloj
function Fall:afterNet()
    local t, rest = self.deadTimer, self.props.rest or 1.6
    if self.state == 'pour' then self.pourT, self.endT = t, nil return end
    if not self.fell then self.pourT, self.endT = nil, nil return end
    self.endT = self.state == 'rest' and t or rest + t
    self.pourT = (self.props.pour or 1.8) + self.endT
    if self.y0 + self.endT * Fall.RUN >= self.y1 + Fall.JAG_MAX then self.pourT, self.endT = nil, nil end
end

function Fall:debugBoxes()
    return { { x = self.x0, y = self.y0, w = self.x1 - self.x0, h = self.y1 - self.y0, kind = 'area' } }
end

-- Una tira (la k de la casilla de ancho) de `y0` a `y1`, con el dibujo corriendo hacia abajo
local C = require 'src/ui/Clip'
local function strip(f, k, x, y0, y1, off)
    if y1 <= y0 then return end
    C.push(x, y0, 4 * S, y1 - y0)
    local T = TILE_PX
    for y = y0 - (y0 - off) % T, y1, T do love.graphics.draw(img, strips[f][k], x, y, 0, S, S) end
    C.pop()
end
local JAG = { [0] = 0, 40, 16, 56, 24, 48, 8, 32 }        -- px que se retrasa cada tira: el principio y el final, desiguales

function Fall:render(camX, camY)
    local x0, x1 = math.floor(self.x0 - camX), math.floor(self.x1 - camX)
    if x1 < 0 or x0 > WINDOW_W then return end
    -- el hilillo: baja al avisar y se queda por debajo del chorro hasta que este llega al fondo
    local thin = (self.state == 'warn' and self.deadTimer) or (self.state == 'pour' and self.deadTimer + Fall.WARN_T)
    if not thin and not self.pourT then return end
    local lim = math.floor(self.y1 - camY)
    local function at(y, k) return math.min(lim, math.max(math.floor(self.y0 - camY), math.floor((y - k - camY) / S) * S)) end
    local off = math.floor((love.timer.getTime() * FLOW) % TILE_PX / S) * S
    local veil = Sight.veil(self.levelRef)
    local n = 0
    for x = x0, x1 - 1, 4 * S do
        local jag = JAG[(n * 3) % 8]
        -- (sin recortar al fondo: cada punta llega a su tiempo)
        local top = at(self.y0 + (self.endT or 0) * Fall.RUN, self.endT and jag or 0)
        local bottom = at(self.y0 + (self.pourT or 0) * Fall.RUN, jag)
        if thin then
            love.graphics.setColor(1, 1, 1, veil)
            strip(3, n % 4, x, bottom, at(self.y0 + thin * Fall.RUN, 0), off)
        end
        if self.pourT then
            love.graphics.setColor(1, 1, 1, 0.94 * veil)
            strip(math.floor(n / 4) % 2 + 1, n % 4, x, top, bottom, off)
        end
        n = n + 1
    end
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
