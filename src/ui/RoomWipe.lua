-- src/ui/RoomWipe.lua
-- La TRANSICIÓN del reinicio de una sala de puzle: dos bancos de bloques con cara de Aplastador se cierran desde los lados,
-- columna a columna, un instante tapan toda la pantalla (`onCovered`, una vez: ahí se reinicia la sala) y se abren.
--   self.roomWipe = RoomWipe.new(onCovered);  w:update(dt);  w:draw();  w.done = acabó
-- El ancho y el alto se miran al dibujar (la pantalla puede cambiar). Arte: assets/images/ui/transition/crushers.png
-- (tools/art/world/make_crusher.py). El sonido (roomReset) lo pone quien la empieza: sus golpes van con las columnas.
local RoomWipe = {}
RoomWipe.__index = RoomWipe

local CLOSE_T, HOLD_T, OPEN_T = 0.4, 0.2, 0.4
local BLOCK, SCALE = 64, 4
RoomWipe.TIME = CLOSE_T + HOLD_T + OPEN_T

function RoomWipe.new(onCovered)
    return setmetatable({ t = 0, onCovered = onCovered, done = false }, RoomWipe)
end

function RoomWipe:update(dt)
    self.t = self.t + dt
    -- (tapada del todo: aunque el fotograma sea largo, nunca se salta el cambio ni se hace dos veces)
    if self.t >= CLOSE_T and self.onCovered then
        local fn = self.onCovered
        self.onCovered = nil
        fn()
    end
    if self.t >= RoomWipe.TIME - 1e-6 then self.done = true end
end

-- Cuánto está cerrada: 0 abierta, 1 tapada
function RoomWipe:closed()
    if self.t < CLOSE_T then return self.t / CLOSE_T end
    if self.t < CLOSE_T + HOLD_T then return 1 end
    return math.max(0, 1 - (self.t - CLOSE_T - HOLD_T) / OPEN_T)
end

-- Hasta dónde llega cada banco (px desde su lado): a golpes, una columna cada vez
function RoomWipe:reach(width)
    local n = math.ceil(width / 2 / BLOCK)
    local k = self:closed() * n
    local whole = math.floor(k)
    return math.floor((whole + math.min(1, (k - whole) * 2)) * BLOCK / SCALE + 0.5) * SCALE, n
end

local img, quads
function RoomWipe:draw()
    if not img then
        img = love.graphics.newImage('assets/images/ui/transition/crushers.png')
        img:setFilter('nearest', 'nearest')
        quads = {}
        for i = 1, 3 do quads[i] = love.graphics.newQuad((i - 1) * 16, 0, 16, 16, img:getDimensions()) end
    end
    local reach, n = self:reach(WINDOW_W)
    if reach <= 0 then return end
    love.graphics.setColor(1, 1, 1, 1)
    for i = 1, n do                                          -- (i = 1: la columna de delante)
        for r = 0, math.ceil(WINDOW_H / BLOCK) - 1 do
            local face = (i + r) % 2 == 0 and 1 or (i + 2 * r) % 3 == 0 and 3 or 2
            local y = r * BLOCK
            love.graphics.draw(img, quads[face], reach - i * BLOCK, y, 0, SCALE, SCALE)
            love.graphics.draw(img, quads[face], WINDOW_W - reach + (i - 1) * BLOCK, y, 0, SCALE, SCALE)
        end
    end
end

return RoomWipe
