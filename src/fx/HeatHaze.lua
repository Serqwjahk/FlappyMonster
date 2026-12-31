-- src/fx/HeatHaze.lua
-- EL AIRE ONDULA SOBRE LO CALIENTE (0.5.317; el usuario: «expande el shader de distorsión por calor a todas las fuentes de
-- calor considerables, especialmente las que hagan daño, y solo en un área coherente a su alrededor»). SOLO dibujo: cada
-- pantalla lo suyo. Cada fotograma se pinta una MÁSCARA pequeña con lo caliente que se ve y la escena ondula solo ahí, más
-- cuanto más cerca; sin nada caliente a la vista no hay pasada. La misma onda que bajo la lava (src/fx/LavaView.lua).
-- QUIÉN da calor, como datos:
--   · un TILE: `heat = { r = px, a = fuerza, dy = px }` en su definición (la lava), por cada casilla con la cara de arriba
--     al aire — el calor sube —; uno falso ondula como el que imita (si no, se notaría)
--   · una DECORACIÓN: `heat = { r, a, dy, len = function(d) }` en su tipo (len: un chorro de ese largo hacia abajo)
--   · una ENTIDAD: `e:heats()` → { { x, y, r, heat = fuerza }, ... } en el mundo (las bolas del mortero, los planetas ascua)
--   · un ESTALLIDO: HeatHaze.BURSTS[efecto de partículas] (Particles.emit avisa)
--   HeatHaze.apply(canvas, level, camX, camY, ents) → el lienzo con la onda (o el mismo)
--   HeatHaze.build(level, camX, camY, ents) → cuántas fuentes; HeatHaze.maskCanvas() (las pruebas)
local Shaders = require 'src/fx/Shaders'

local HeatHaze = { RESIST = 0.35, DS = 8 }

-- La onda, en px, para el punto p del mundo (bloques de 4 px, como el arte): compartida con LavaView
HeatHaze.WAVE = [[
    vec2 heatWave(vec2 p, float time) {
        return vec2(sin(p.y * 0.045 + time * 5.0) * 5.0 + sin(p.y * 0.13 + time * 8.0 + p.x * 0.01) * 3.0,
                    cos(p.x * 0.030 + time * 3.0) * 4.0);
    }
]]
Shaders.define('heat_haze', HeatHaze.WAVE .. [[
    extern Image mask;
    extern float time;
    extern vec2 size;
    extern vec2 cam;
    extern float k;
    vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
        float h = Texel(mask, uv).r * k;
        vec2 p = floor((uv * size + cam) / 4.0) * 4.0;
        vec2 q = clamp(uv + floor(heatWave(p, time) * h * 0.6 + 0.5) / size, 0.0, 1.0);
        return Texel(t, q) * c;
    }
]])

-- Estallidos: radio (px), fuerza y lo que tarda en irse (s)
HeatHaze.BURSTS = {
    bomb_blast = { 190, 1, 0.7 }, boss_blast = { 120, 0.8, 0.5 }, boss_big_blast = { 300, 1, 1.0 }, mortar_blast = { 80, 0.7, 0.35 },
}
local bursts = {}
function HeatHaze.burst(kind, x, y)
    local b = HeatHaze.BURSTS[kind]
    if not b then return end
    if #bursts >= 12 then table.remove(bursts, 1) end
    bursts[#bursts + 1] = { x = x, y = y, r = b[1], a = b[2], life = b[3], t0 = love.timer.getTime() }
end

local mask, halo
local count, view = 0, { 0, 0 }
function HeatHaze.maskCanvas() return mask end

local function blob(x, y, r, a)
    local cx, cy = view[1], view[2]
    if a <= 0.01 or x + r < cx or x - r > cx + WINDOW_W or y + r < cy or y - r > cy + WINDOW_H then return end
    count = count + 1
    love.graphics.setColor(a, a, a, 1)
    love.graphics.draw(halo, x - r, y - r, 0, r / 32, r / 32)
end

local ViewCells = require 'src/world/level/ViewCells'
local TileTypes
local function heatOf(def)
    if not def then return nil end
    if def.heat then return def.heat end
    local m = def.mimics and TileTypes.byName[def.mimics]
    return m and m.heat
end
-- ¿Hay en el nivel algún tile caliente? (una vez por nivel: los demás no miran sus casillas)
local function hasHotTiles(level)
    if level._hotTiles == nil then
        level._hotTiles = false
        for r = 1, level.tileH or 0 do
            for c = 1, level.tileW or 0 do
                if heatOf(level:getDef(c, r)) then level._hotTiles = true; return true end
            end
        end
    end
    return level._hotTiles
end

-- Una casilla caliente con aire encima
local function hotTop(level, c, r)
    if not heatOf(level:getDef(c, r)) then return false end
    local up = level:getDef(c, r - 1)
    return not heatOf(up) and up.collision ~= 'solid'
end

function HeatHaze.build(level, camX, camY, ents)
    TileTypes = TileTypes or require 'src/world/tiles/TileTypes'
    local w, h = math.ceil(WINDOW_W / HeatHaze.DS), math.ceil(WINDOW_H / HeatHaze.DS)
    if not halo then
        halo = love.graphics.newImage('assets/images/fx/light_halo.png')
        halo:setFilter('nearest', 'nearest')
    end
    if not mask or mask:getWidth() ~= w or mask:getHeight() ~= h then
        mask = love.graphics.newCanvas(w, h)
        mask:setFilter('linear', 'linear')
    end
    count, view[1], view[2] = 0, camX, camY
    local T, now = TILE_PX, love.timer.getTime()
    local prev = love.graphics.getCanvas()
    love.graphics.push('all')
    love.graphics.origin()
    love.graphics.setScissor()
    love.graphics.setShader()
    love.graphics.setCanvas(mask)
    love.graphics.clear(0, 0, 0, 1)
    love.graphics.setBlendMode('add')
    love.graphics.scale(1 / HeatHaze.DS, 1 / HeatHaze.DS)
    love.graphics.translate(-camX, -camY)
    if hasHotTiles(level) then
        -- (una casilla de más por los lados y tres por debajo: su calor sube hasta la pantalla)
        local c0, c1 = math.max(1, math.floor(camX / T) - 1), math.min(level.tileW, math.floor((camX + WINDOW_W) / T) + 3)
        local r0, r1 = math.max(1, math.floor(camY / T)), math.min(level.tileH, math.floor((camY + WINDOW_H) / T) + 3)
        local cells, n = ViewCells.get(level, 'heat', c0, c1, r0, r1, hotTop)
        for i = 1, n, 2 do
            local c, r = cells[i], cells[i + 1]
            local H = heatOf(level:getDef(c, r))
            blob((c - 0.5) * T, (r - 1) * T + (H.dy or 0), H.r, H.a or 1)
        end
    end
    for _, d in ipairs(level.decorations or {}) do
        local H = d.def and d.def.heat
        if H and not d.fallen then
            local len = H.len and H.len(d) or 0
            local y0 = d.y + (H.dy or 0)
            if d.x + H.r > camX and d.x - H.r < camX + WINDOW_W and y0 + len + H.r > camY and y0 - H.r < camY + WINDOW_H then
                for y = y0, y0 + len, H.r do blob(d.x, y, H.r, H.a or 1) end
            end
        end
    end
    for _, e in pairs(ents or {}) do
        if e.alive ~= false and e.heats then
            for _, L in ipairs(e:heats() or {}) do blob(L.x, L.y - L.r * 0.2, L.r, L.heat or 1) end
        end
    end
    for i = #bursts, 1, -1 do
        local b = bursts[i]
        local u = (now - b.t0) / b.life
        if u >= 1 or u < 0 then table.remove(bursts, i)
        else blob(b.x, b.y - 40 * u, b.r * (0.6 + 0.4 * u), b.a * (1 - u)) end
    end
    love.graphics.pop()
    love.graphics.setCanvas(prev)
    return count
end

local canvas
local SIZE, CAM = { 1, 1 }, { 0, 0 }
function HeatHaze.apply(src, level, camX, camY, ents)
    if (level._lavaK or 0) > 0.95 then return src end             -- (bajo la lava ya ondula toda la pantalla)
    local sh = Shaders.get('heat_haze')
    if not sh or HeatHaze.build(level, camX, camY, ents) == 0 then return src end
    local pa = level._lavaWho
    local k = (pa and pa.fireResist and pa:fireResist()) and HeatHaze.RESIST or 1
    if require('src/core/Settings').flashes == false then k = k * 0.4 end        -- (sin destellos: ondula menos)
    local w, h = src:getDimensions()
    if not canvas or canvas:getWidth() ~= w or canvas:getHeight() ~= h then canvas = love.graphics.newCanvas(w, h) end
    local prev = love.graphics.getCanvas()
    love.graphics.push('all')
    love.graphics.origin()
    love.graphics.setScissor()
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0, 0, 0, 0)
    SIZE[1], SIZE[2], CAM[1], CAM[2] = w, h, math.floor(camX), math.floor(camY)
    sh:send('mask', mask)
    sh:send('time', love.timer.getTime() % 1000)
    sh:send('size', SIZE)
    sh:send('cam', CAM)
    sh:send('k', k)
    love.graphics.setShader(sh)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setBlendMode('replace', 'premultiplied')
    love.graphics.draw(src, 0, 0)
    love.graphics.pop()
    love.graphics.setCanvas(prev)
    return canvas
end

return HeatHaze
