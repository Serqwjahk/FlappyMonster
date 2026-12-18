-- Decoraciones de la MENTE DEL ESPEJO (docs/design/mente-del-espejo.md): ROTURAS DE ESTÁTICA — trozos de la imagen
-- "rotos", ruido gris que parpadea con bordes rasgados. Van en los tres planos: Delante (el plano de la cámara, por
-- encima de todo), Detrás (entre el escenario y los personajes) y el plano de fondo ("plane": "bg"). FLOTAN: no se
-- apoyan en ningún bloque (`floats`), así que nunca se caen con él. Solo dibujo; no chocan ni hacen daño.
-- Sprites: assets/images/fx/mirror/tear_*-Sheet.png, de tools/art/fx/make_mirror_mind.py (6 cuadros, ×4).
local DecoFx = require 'src/world/decorations/DecoFx'
local SpriteStrip = require 'src/fx/SpriteStrip'

local CAT = 'Espejo'
local FPS = 11
local SIZES = { small = 16, wide = 48, tall = 12, big = 64 }

local strips = {}
local function strip(k)
    if strips[k] == nil then
        local ok, s = pcall(SpriteStrip.load, 'assets/images/fx/mirror/tear_' .. k .. '-Sheet.png', SIZES[k])
        strips[k] = ok and s or false
    end
    return strips[k]
end

local function tear(k, label, placement, preview)
    return {
        name = 'mirror_tear_' .. k, label = label, placement = placement, category = CAT, floats = true,
        editor = { previewScale = preview },
        loadAssets = function() strip(k) end,
        update = function(d, dt) DecoFx.update(d, dt) end,
        draw = function(d, sx, sy)
            local s = strip(k)
            if not s then return end
            -- (un cuadro al azar estable por tiempo y sitio: parpadea, y dos roturas no van a la par)
            local f = (math.floor((d.animT or 0) * FPS + (d.phase or 0) * 97) * 7) % s.count + 1
            DecoFx.sheet(d, sx, sy, s, f, { alpha = 0.88 })
        end,
    }
end

return {
    tear('small', 'Rotura de estática', 'sub', 1.6),
    tear('wide', 'Rotura de estática ancha', 'cell', 0.6),
    tear('tall', 'Rotura de estática alta', 'cell', 0.7),
    tear('big', 'Rotura de estática grande', 'cell', 0.4),            -- (2026-12-18: "más estática y más grande")
}
