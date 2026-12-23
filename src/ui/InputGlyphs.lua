-- src/ui/InputGlyphs.lua
-- ICONOS DE BOTONES (0.5.195): la imagen del botón de una acción en el aparato que se usa, para dibujarla dentro de un
-- texto (los carteles de ayuda, src/world/entities/types/items/hint.lua). Sale del nombre del botón (Input.label), así
-- sigue a A/B intercambiados y a cualquier cambio de teclas. Arte: assets/images/ui/glyphs/ (tools/art/ui/make_input_glyphs.py).
-- Con el dedo no hay icono (nil): el texto lleva el nombre del botón de la pantalla y ese botón se ilumina
-- (TouchControls.highlight).
--   local img = InputGlyphs.get('jump')   → Image o nil
local G = {}

local RichText = require 'src/ui/RichText'          -- (la tabla nombre → icono, una sola)

local cache = {}
local function image(name)
    local im = cache[name]
    if im == nil then
        local ok, res = pcall(love.graphics.newImage, 'assets/images/ui/glyphs/' .. name .. '.png')
        im = ok and res or false
        if im then im:setFilter('nearest', 'nearest') end
        cache[name] = im
    end
    return im or nil
end

function G.nameFor(action)
    if Input.lastDevice == 'touch' then return nil end
    local key = (Input.label(action) or ''):match('^%[(.-)%]$')
    if not key then return nil end
    local t = Input.usingPad() and RichText.PAD or RichText.PC
    local names = t[key] or t[key:lower()]
    return names and names[1]
end

function G.get(action)
    local n = G.nameFor(action)
    return n and image(n) or nil
end

return G
