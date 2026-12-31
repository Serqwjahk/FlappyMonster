-- src/ui/CollectHud.lua
-- LO RECOGIDO EN EL NIVEL, mientras se juega (0.5.200, docs/design/ux-round-2026-11.md): estrellas «★ 2/5» y, en las
-- etapas Flappy, flappies liberados «jaula 1/3», arriba en el centro (las esquinas son de la puntuación, las vidas, la
-- pausa y la vida del jefe). Solo dibujo; nada se guarda hasta terminar el nivel (regla 7).
--   CollectHud.draw(stars, starsTotal, cages, cagesTotal)   (lo que sea 0 de total no sale)
local CollectHud = {}
local star, cage, cageQ
local S = 3

local function art()
    if star then return end
    star = love.graphics.newImage('assets/images/items/star.png'); star:setFilter('nearest', 'nearest')
    cage = love.graphics.newImage('assets/images/items/cage/cage-Sheet.png'); cage:setFilter('nearest', 'nearest')
    cageQ = love.graphics.newQuad(0, 0, 23, 24, cage:getDimensions())
end

CollectHud.warm = art                   -- (al cargar el nivel: src/world/level/LevelWarm.lua)

-- (sin tablas ni textos nuevos por fotograma: los textos se rehacen solo cuando cambia la cuenta)
local sKey, sText, cKey, cText

local function count(key, text, n, total)
    local k = n * 65536 + total
    if k ~= key then text = n .. '/' .. total end
    return k, text
end

local function drawPart(img, q, sc, pw, ph, text, x, y, font)
    local iy = y + math.floor((48 - ph) / 2)
    love.graphics.setColor(0, 0, 0, 0.5)
    if q then love.graphics.draw(img, q, x + 3, iy + 3, 0, sc, sc) else love.graphics.draw(img, x + 3, iy + 3, 0, sc, sc) end
    love.graphics.setColor(1, 1, 1, 1)
    if q then love.graphics.draw(img, q, x, iy, 0, sc, sc) else love.graphics.draw(img, x, iy, 0, sc, sc) end
    x = x + pw + 8
    local ty = y + math.floor((48 - font:getHeight()) / 2)
    love.graphics.setColor(0, 0, 0, 0.7); love.graphics.print(text, x + 2, ty + 2)
    love.graphics.setColor(1, 1, 1, 1); love.graphics.print(text, x, ty)
    return x + font:getWidth(text)
end

function CollectHud.draw(stars, starsTotal, cages, cagesTotal)
    local hasS, hasC = (starsTotal or 0) > 0, (cagesTotal or 0) > 0
    if not hasS and not hasC then return end
    art()
    if hasS then sKey, sText = count(sKey, sText, stars, starsTotal) end
    if hasC then cKey, cText = count(cKey, cText, cages, cagesTotal) end
    local font = FONT_MED
    love.graphics.setFont(font)
    local gap, w = 28, 0
    if hasS then w = w + 13 * S + 8 + font:getWidth(sText) end
    if hasC then w = w + 23 * 2 + 8 + font:getWidth(cText) + (hasS and gap or 0) end
    local x, y = require('src/ui/HudRects').place('collect', math.floor((WINDOW_W - w) / 2), 18, w, 48)
    if hasS then x = drawPart(star, nil, S, 13 * S, 13 * S, sText, x, y, font) + gap end
    if hasC then drawPart(cage, cageQ, 2, 23 * 2, 24 * 2, cText, x, y, font) end
end

return CollectHud
