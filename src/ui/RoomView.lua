-- src/ui/RoomView.lua
-- LA CÁMARA DE UNA SALA DE PUZLE (el usuario, 2026-12-24: «en cada sala la cámara tiene que estar centrada para solo
-- capturar lo importante, con ajuste de zoom para que solo se vea lo que debe verse»): la sala del jugador entera,
-- centrada, tan grande como quepa (entre ×MIN y ×MAX); lo de fuera, tapado en negro. La reja de la sala que se acaba de
-- cerrar (Rooms.close), si la toca, queda a la vista. Una sala que ni a ×MIN cabe se sigue al jugador sin salir de ella. Al
-- cambiar de sala, el encuadre se desliza de una a otra; fuera de las salas, la cámara de siempre.
-- Solo dibujo: la cámara de siempre (st.camX, camY) sigue calculándose por debajo y la simulación no se entera.
-- Cómo: el encuadre es un rectángulo del mundo. La escena se dibuja en un lienzo propio de tamaño FIJO por nivel, en el que
-- caben todas sus salas, con WINDOW_W/H cambiadas mientras dura (`with`; el editor hace lo mismo con su zoom), y se pone
-- en pantalla a escala (`push` … `pop`).
--   local v = RoomView.new()
--   v:update(dt, level, pa, { camX=, camY=, near=bool, snap=bool })   near: la cámara de un cartel (se acerca, sin salir)
--   v:active()            ¿manda? (si no, todo como siempre)
--   v:with(fn, ...)       ejecuta fn con WINDOW_W/H = el tamaño del lienzo
--   v:canvas()            el lienzo de la escena; v:corner() → camX, camY con los que dibujarla
--   v:push() … v:pop()    a su sitio y tamaño en la pantalla; v:drawBars() = lo de fuera, tapado
--   v:point(wx, wy)       dónde queda en la pantalla un punto del mundo; v:rect() → x0, y0, x1, y1 que se ven
local Rooms = require 'src/world/systems/Rooms'
local Sky = require 'src/fx/Sky'

local RoomView = {}
RoomView.__index = RoomView

RoomView.MIN, RoomView.MAX = 0.5, 1.5
RoomView.TIME = 0.6              -- s de una sala a otra
RoomView.FOLLOW = 6              -- (sala enorme: lo deprisa que la cámara alcanza al jugador)

function RoomView.new() return setmetatable({ r = { 0, 0, 0, 0 }, t = 0 }, RoomView) end

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function fit(w, h) return clamp(math.min(WINDOW_W / w, WINDOW_H / h), RoomView.MIN, RoomView.MAX) end
local function ease(u) u = clamp(u, 0, 1); return u * u * (3 - 2 * u) end

-- Lo que se encuadra de una sala (px): ella, dentro del nivel, y las rejas cerradas que la tocan
local function frameOf(level, rm)
    local c0, r0 = math.max(1, rm.col), math.max(1, rm.row)
    local c1, r1 = math.min(level.tileW, rm.col + rm.w - 1), math.min(level.tileH, rm.row + rm.h - 1)
    local a0, b0, a1, b1 = c0, r0, c1, r1
    for _, o in ipairs(level.rooms) do
        for _, g in ipairs(o ~= rm and o.gates or {}) do
            local c, r = g[1], g[2]
            if c >= c0 - 1 and c <= c1 + 1 and r >= r0 - 1 and r <= r1 + 1 then
                a0, b0, a1, b1 = math.min(a0, c), math.min(b0, r), math.max(a1, c), math.max(b1, r)
            end
        end
    end
    return (a0 - 1) * TILE_PX, (b0 - 1) * TILE_PX, a1 * TILE_PX, b1 * TILE_PX
end

-- Una ventana de largo `len` dentro de [a, b], centrada en `at`
local function window(a, b, len, at)
    if len >= b - a then return a, b end
    local p = clamp(at - len / 2, a, b - len)
    return p, p + len
end

-- El encuadre que toca ahora
function RoomView:target(level, rm, pa, o)
    local x0, y0, x1, y1 = frameOf(level, rm)
    local k = o.near and math.max(1, fit(x1 - x0, y1 - y0)) or fit(x1 - x0, y1 - y0)
    local cx, cy = self.fx, self.fy
    if o.near then cx, cy = o.camX + WINDOW_W / 2, o.camY + WINDOW_H / 2 end
    x0, x1 = window(x0, x1, WINDOW_W / k, cx)
    y0, y1 = window(y0, y1, WINDOW_H / k, cy)
    return x0, y0, x1, y1
end

-- El tamaño del lienzo: en él caben el encuadre de cualquier sala (con una reja a cada lado) y el de siempre
function RoomView:measure(level)
    if self.level == level and self.forW == WINDOW_W and self.forH == WINDOW_H then return end
    local k = 1
    for _, rm in ipairs(level.rooms) do k = math.min(k, fit((rm.w + 2) * TILE_PX, (rm.h + 2) * TILE_PX)) end
    self.level, self.forW, self.forH = level, WINDOW_W, WINDOW_H
    self.W, self.H = math.ceil(WINDOW_W / k), math.ceil(WINDOW_H / k)
end

function RoomView:update(dt, level, pa, o)
    if not (level.rooms and level.rooms[1]) then self.on = false; return end
    self:measure(level)
    local f = (o.snap or not self.fx) and 1 or math.min(1, RoomView.FOLLOW * dt)
    self.fx = (self.fx or pa.x) + (pa.x - (self.fx or pa.x)) * f
    self.fy = (self.fy or pa.y) + (pa.y - (self.fy or pa.y)) * f
    local rm = pa.room or Rooms.at(level, pa.x, pa.y)
    -- (otra sala, otra reja, o la cámara de un cartel: el encuadre sale de donde estaba)
    local key = rm and (tostring(rm) .. (level.roomNow == rm and '!' or '') .. (o.near and '+' or '')) or nil
    local r = self.r
    if o.snap or self.on == nil then
        self.t, self.key = RoomView.TIME, key
    elseif key ~= self.key then
        if not self.on then r[1], r[2], r[3], r[4] = o.camX, o.camY, o.camX + WINDOW_W, o.camY + WINDOW_H end
        self.from, self.t, self.key = { r[1], r[2], r[3], r[4] }, 0, key
    end
    self.t = math.min(RoomView.TIME, self.t + dt)
    local x0, y0, x1, y1
    if rm then x0, y0, x1, y1 = self:target(level, rm, pa, o)
    else x0, y0, x1, y1 = o.camX, o.camY, o.camX + WINDOW_W, o.camY + WINDOW_H end
    local u = ease(self.t / RoomView.TIME)
    if u < 1 and self.from then
        local a = self.from
        x0, y0 = a[1] + (x0 - a[1]) * u, a[2] + (y0 - a[2]) * u
        x1, y1 = a[3] + (x1 - a[3]) * u, a[4] + (y1 - a[4]) * u
    end
    r[1], r[2], r[3], r[4] = x0, y0, x1, y1
    self.on = rm ~= nil or u < 1
end

function RoomView:active() return self.on == true end
function RoomView:rect() local r = self.r; return r[1], r[2], r[3], r[4] end
function RoomView:scale() local r = self.r; return fit(r[3] - r[1], r[4] - r[2]) end
-- (en píxeles enteros del mundo: pixel art)
local function centre(r) return math.floor((r[1] + r[3]) / 2 + 0.5), math.floor((r[2] + r[4]) / 2 + 0.5) end
function RoomView:corner()
    local cx, cy = centre(self.r)
    return cx - math.floor(self.W / 2), cy - math.floor(self.H / 2)
end
function RoomView:point(wx, wy)
    local cx, cy = centre(self.r)
    local k = self:scale()
    return math.floor(WINDOW_W / 2) + (wx - cx) * k, math.floor(WINDOW_H / 2) + (wy - cy) * k
end

-- UN lienzo para todas (como src/fx/SceneCanvas.lua): uno por entrada en el nivel se acumulaba en la memoria de vídeo — el
-- recolector de Lua no la ve —. Con otro tamaño se hace otro y se suelta el viejo, con su pareja del filo
local shared
function RoomView:canvas()
    if not shared or shared:getWidth() ~= self.W or shared:getHeight() ~= self.H then
        if shared then require('src/fx/Edge').forget(shared); shared:release() end
        shared = love.graphics.newCanvas(self.W, self.H)
    end
    return shared
end

-- (lo que se ve del lienzo con esta escala, centrado: ahí se coloca el fondo — Sky.view —. A ×1, justo la pantalla, y así al
--  soltar la cámara de la sala no se mueve nada; a otra escala, 1 px de sobra a cada lado por el redondeo)
function RoomView:visible()
    local k = self:scale()
    local function len(n) return math.abs(k - 1) < 1e-6 and n or math.ceil(n / k) + 2 end
    local v = self.view or {}
    self.view = v
    v.w, v.h = len(WINDOW_W), len(WINDOW_H)
    v.x, v.y = math.floor(self.W / 2) - math.floor(v.w / 2), math.floor(self.H / 2) - math.floor(v.h / 2)
    return v
end

function RoomView:with(fn, ...)
    local w, h, before = WINDOW_W, WINDOW_H, Sky.view
    Sky.view = self:visible()
    WINDOW_W, WINDOW_H = self.W, self.H
    local ok, a, b = pcall(fn, ...)
    WINDOW_W, WINDOW_H, Sky.view = w, h, before
    if not ok then error(a, 0) end
    return a, b
end

function RoomView:push()
    local k = self:scale()
    love.graphics.push()
    love.graphics.translate(math.floor(WINDOW_W / 2), math.floor(WINDOW_H / 2))
    love.graphics.scale(k, k)
    love.graphics.translate(-math.floor(self.W / 2), -math.floor(self.H / 2))
end
function RoomView:pop() love.graphics.pop() end

function RoomView:drawBars()
    local r, W, H = self.r, WINDOW_W, WINDOW_H
    local x0, y0 = self:point(r[1], r[2])
    local x1, y1 = self:point(r[3], r[4])
    x0, y0, x1, y1 = math.floor(x0 + 0.5), math.floor(y0 + 0.5), math.floor(x1 + 0.5), math.floor(y1 + 0.5)
    love.graphics.setColor(0, 0, 0, 1)
    -- (de sobra por fuera: el zoom de la meta y el temblor)
    if x0 > 0 then love.graphics.rectangle('fill', -W, -H, W + x0, H * 3) end
    if x1 < W then love.graphics.rectangle('fill', x1, -H, W * 2, H * 3) end
    if y0 > 0 then love.graphics.rectangle('fill', -W, -H, W * 3, H + y0) end
    if y1 < H then love.graphics.rectangle('fill', -W, y1, W * 3, H * 2) end
    love.graphics.setColor(1, 1, 1, 1)
end

return RoomView
