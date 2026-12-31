-- src/fx/Snowfall.lua
-- Nieve cayendo por todo el nivel (JSON "snow": true; editor: pestaña Nivel →
-- Clima). SOLO dibujo: no choca con nada ni afecta al juego. Los copos viven
-- alrededor de la cámara (siempre hay nieve donde se mira) y tienen tres
-- "profundidades": los de lejos, pequeños, lentos y más tenues; los de cerca,
-- grandes y rápidos. Se mecen con un viento suave.
-- Sprites: assets/images/fx/snowflakes.png (4 cuadros de 7x7), generados por
-- tools/art/world/make_snow_sprites.py.
--   Snowfall.render(level, camX, camY)   (delante de todo, antes del HUD)

local RectBatch = require 'src/fx/RectBatch'

local Snowfall = {}
local batch, batchImg
local COUNT = 90
-- profundidad: { escala, velocidad, alfa, su animación del conjunto fx: cada cuadro es una FORMA de copo posible }
local LAYERS = {
    { s = 1, vy = { 28, 45 },  a = 0.55, anim = 'flake_far' },
    { s = 2, vy = { 50, 80 },  a = 0.8,  anim = 'flake_mid' },
    { s = 3, vy = { 85, 130 }, a = 0.95, anim = 'flake_near' },
}

local function spawn(f, camX, camY, top)
    local L = LAYERS[math.random(#LAYERS)]
    f.layer = L
    f.frame = math.random(require('src/fx/Anim').clip('fx', L.anim).count)        -- (una de sus formas, al azar)
    f.x = camX - 60 + math.random() * (WINDOW_W + 120)
    f.y = top and (camY - 20 - math.random() * 60) or (camY - 20 + math.random() * (WINDOW_H + 40))
    f.vy = L.vy[1] + math.random() * (L.vy[2] - L.vy[1])
    f.sway, f.phase = 10 + math.random() * 22, math.random() * 6.28
end

function Snowfall.render(level, camX, camY)
    if not level.snow then return end
    local dt = math.min(0.05, love.timer.getDelta())
    local list = level._snow
    if not list then
        list = {}
        for i = 1, COUNT do list[i] = {}; spawn(list[i], camX, camY, false) end
        level._snow = list
    end
    local now = love.timer.getTime()
    local wind = 12 + 10 * math.sin(now * 0.3)
    local Anim, last = require 'src/fx/Anim', nil
    for i = 1, #LAYERS do LAYERS[i].clip = Anim.clip('fx', LAYERS[i].anim) end
    -- (los 90 copos, en un lote: son todos de la misma imagen — src/fx/RectBatch.lua —)
    local img = LAYERS[1].clip.recs[1].image
    if not img then return end
    if batchImg ~= img then batch, batchImg = RectBatch.new(img, COUNT), img end
    batch:begin()
    local floor, sin, W, H = math.floor, math.sin, WINDOW_W, WINDOW_H
    for i = 1, #list do
        local f = list[i]
        f.y = f.y + f.vy * dt
        f.x = f.x + wind * dt * f.layer.s * 0.6
        local x = f.x + sin(now * 1.3 + f.phase) * f.sway
        -- Fuera de la vista (cayó, o la cámara se movió): vuelve arriba / al otro lado
        if f.y > camY + H + 20 then spawn(f, camX, camY, true)
        elseif x < camX - 80 then f.x = f.x + W + 140
        elseif x > camX + W + 80 then f.x = f.x - W - 140
        elseif f.y < camY - 120 then spawn(f, camX, camY, false) end
        local L = f.layer
        if L ~= last then
            last = L
            batch:color(1, 1, 1, L.a)
        end
        local px, py = floor(x - camX), floor(f.y - camY)
        if px > -20 and px < W + 20 and py > -20 and py < H + 20 then
            local rec = L.clip.recs[f.frame]
            batch:add(rec.quad, px, py, 0, L.s, L.s, 0.5 * rec.w, 0.5 * rec.h)
        end
    end
    batch:draw()
    love.graphics.setColor(1, 1, 1, 1)
end

return Snowfall
