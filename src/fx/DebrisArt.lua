-- src/fx/DebrisArt.lua
-- DE QUÉ SON LOS TROZOS de lo que se rompe (0.6.65; el usuario: «hay cosas que se rompen pero sueltan partículas del
-- bloque rompible y no de lo que se rompió»): los trozos se RECORTAN del dibujo de verdad de lo roto y los colores de
-- las migas y el polvo salen de sus píxeles, así un tipo nuevo ya se rompe bien sin escribir nada. Solo dibujo.
--   DebrisArt.ofTile(def)   un tipo de tile (su textura)
--   DebrisArt.ofLook(key)   una entidad: 'tipo' o 'tipo:variante' (Entity:debrisKey; es lo que viaja online)
--   → { img, path, scale, w, h (px de pantalla), bits = { [8|12|16] = quads, long = quads }, pal = colores, mat = material }, o nil
-- Una entidad usa su `editor.sprite` (primer cuadro) y el material piedra; su definición lo cambia con
--   debris = { image, x, y, w, h (el cuadro), scale (4), material ('wood', 'metal'…), variants = { <variante> = { lo mismo } } }
-- La variante de un tipo con arte por isla es la isla (en la ruta, 'pradera' se cambia por ella).
local TileTypes = require 'src/world/tiles/TileTypes'
local Materials = require 'src/world/tiles/Materials'

local DebrisArt = {}
local SIZES = { 8, 12, 16 }              -- px de pantalla de los trozos (2-4 px de arte)
local LONG_W, LONG_H = 20, 8             -- …y los de las astillas
local OPAQUE = 0.7                       -- (un trozo casi vacío no se ve: al menos esta parte pintada)
local DARK = 0.17                        -- (los contornos no cuentan para los colores)

-- Los recortes de sw x sh px de imagen dentro del cuadro que están pintados
local function cut(data, iw, ih, fx, fy, fw, fh, sw, sh)
    local out = {}
    for y = fy, fy + fh - sh, sh do
        for x = fx, fx + fw - sw, sw do
            local n = 0
            for j = y, y + sh - 1 do
                for i = x, x + sw - 1 do
                    local _, _, _, a = data:getPixel(i, j)
                    if a > 0.5 then n = n + 1 end
                end
            end
            if n >= sw * sh * OPAQUE then out[#out + 1] = love.graphics.newQuad(x, y, sw, sh, iw, ih) end
        end
    end
    return out
end

-- Los colores que más se repiten (hasta 4), del más al menos visto
local function palette(data, fx, fy, fw, fh)
    local count, list = {}, {}
    for y = fy, fy + fh - 1 do
        for x = fx, fx + fw - 1 do
            local r, g, b, a = data:getPixel(x, y)
            if a > 0.5 and math.max(r, g, b) > DARK then
                local k = math.floor(r * 15 + 0.5) * 256 + math.floor(g * 15 + 0.5) * 16 + math.floor(b * 15 + 0.5)
                local e = count[k]
                if not e then e = { r, g, b, n = 0, k = k }; count[k] = e; list[#list + 1] = e end
                e.n = e.n + 1
            end
        end
    end
    table.sort(list, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.k < b.k end)
    local pal = {}
    for i = 1, math.min(4, #list) do pal[i] = { list[i][1], list[i][2], list[i][3] } end
    return pal
end

local function build(path, fx, fy, fw, fh, scale)
    if not (path and love.filesystem.getInfo(path)) then return nil end
    local ok, data = pcall(love.image.newImageData, path)
    if not ok then return nil end
    local iw, ih = data:getDimensions()
    fx, fy = fx or 0, fy or 0
    fw, fh = math.min(fw or iw, iw - fx), math.min(fh or ih, ih - fy)
    local img = require('src/fx/Anim').image(path)
    img:setFilter('nearest', 'nearest')
    local art = { img = img, path = path, scale = scale, w = fw * scale, h = fh * scale, bits = {}, pal = palette(data, fx, fy, fw, fh) }
    local function px(s) return math.max(1, math.floor(s / scale + 0.5)) end
    for _, s in ipairs(SIZES) do
        local q = cut(data, iw, ih, fx, fy, fw, fh, px(s), px(s))
        if #q > 0 then art.bits[#art.bits + 1] = q end
    end
    art.long = cut(data, iw, ih, fx, fy, fw, fh, px(LONG_W), px(LONG_H))
    return art
end

local tiles = {}
function DebrisArt.ofTile(def)
    if not def then return nil end
    local a = tiles[def]
    if a == nil then
        local tex = def.texture or (def.skin and def.skin.body)
        a = false
        if tex and tex.image and love.filesystem.getInfo(tex.image) then
            -- (`span`: el dibujo cubre varias casillas; `frames`: una tira, su primer cuadro)
            local img = require('src/fx/Anim').image(tex.image)
            local fw = img:getWidth() / (tex.frames or 1)
            a = build(tex.image, 0, 0, fw, nil, TILE_PX * (tex.span or 1) / fw) or false
        end
        if a then a.mat, a.pal = def.mat, TileTypes.debris(def) end        -- (los colores a mano de un tile mandan)
        tiles[def] = a
    end
    return a or nil
end

local looks = {}
function DebrisArt.ofLook(key)
    local a = looks[key]
    if a == nil then
        local name, var = key:match('^([^:]+):?(.*)$')
        local def = name and require('src/world/entities/base/EntityTypes').get(name)
        a = false
        if def then
            local base, ed = def.debris or {}, def.editor or {}
            local d = base.variants and base.variants[var] or base
            local path, own = d.image or base.image or ed.sprite, d.image or base.image
            if path and var ~= '' then
                local isle = path:gsub('pradera', var)
                if love.filesystem.getInfo(isle) then path = isle end
            end
            a = build(path, d.x, d.y, d.w or (not own and ed.frameW) or nil, d.h, d.scale or base.scale or GUMMY_SCALE) or false
            if a then
                a.mat = Materials.get(d.material or base.material or 'stone')
                if #a.pal == 0 then a.pal = a.mat.debris end
            end
        end
        looks[key] = a
    end
    return a or nil
end

return DebrisArt
