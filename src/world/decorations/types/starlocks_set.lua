-- Decoraciones de LAS ESCLUSAS ESTELARES (los niveles de puzles de la Isla Estelar; docs/design/puzzle-rooms-starway.md) y el GRAN
-- TELESCOPIO del Observatorio (8-3). Sprites: assets/images/world/decorations/starlocks/, de tools/art/world/make_starlocks.py.
-- No chocan ni hacen daño.
--   al fondo: Manómetro (cuelga del techo, 2 casillas), Rueda de esclusa (2), Boya amarrada (4, se mece), Cohete en su plataforma (5,5), Bandera del Gummy (2, ondea)
--   el telescopio: por delante, `great_telescope` (12 x 4 casillas de tubo; su costado se abre cuando entras), y detrás, su interior.
--             Su ancla es la casilla de la columna 7 del tubo, tres filas por debajo de él: los dos, en la misma. Los ladrillos por los que
--             se anda (el techo, el suelo y el fondo) los pone el nivel, justo debajo del dibujo
local DecoFx = require 'src/world/decorations/DecoFx'

-- (sus animaciones, por nombre: assets/anim/world/decorations/starlocks.json)
local function A(n) return DecoFx.anim('world/decorations/starlocks', n) end

local function base(def)
    def.category, def.placement, def.layer = 'Estelar', 'cell', def.layer or 'back'
    def.update = def.update or function(d, dt) DecoFx.update(d, dt) end
    return def
end
-- (en el plano de fondo: ni es una plataforma ni un mando, y no debe parecerlo)
local function behind(name, label, preview, margin, draw)
    return base { name = name, label = label, plane = 'bg', cullMargin = margin, editor = { previewScale = preview },
        draw = draw or function(d, sx, sy) DecoFx.sheet(d, sx, sy, A(name)) end }
end

-- El hueco del tubo (px desde el ancla): de la lente a la boca, y sus dos filas
local T = TILE_PX
local IN = { x0 = -5.5 * T, y0 = -6 * T, x1 = 5.75 * T, y1 = -4 * T }

return {
    base {
        name = 'hanging_gauge', label = 'Manómetro', hang = true, plane = 'bg', cullMargin = 3,
        description = 'Cuelga del techo de su casilla y baja dos casillas. La aguja tiembla.',
        editor = { previewScale = 0.5, previewLift = 60 },
        draw = function(d, sx, sy) DecoFx.sheet(d, sx, sy, A('hanging_gauge'), nil, { hang = true }) end,
    },
    behind('lock_wheel', 'Rueda de esclusa', 0.42, 2),
    behind('moored_buoy', 'Boya amarrada', 0.26, 4, function(d, sx, sy) DecoFx.wave(d, sx, sy, A('moored_buoy'), nil, 1.4, 0.8) end),
    behind('launch_pad', 'Cohete en su plataforma', 0.19, 4),
    behind('moon_flag', 'Bandera del Gummy', 0.45, 2),
    base {
        name = 'great_telescope_in', label = 'Gran telescopio (interior)', floats = true, cullMargin = 9,
        description = 'La chapa de dentro, detrás del jugador. En la misma casilla que el gran telescopio.',
        editor = { previewScale = 0.07 },
        draw = function(d, sx, sy) DecoFx.sheet(d, sx, sy, A('great_telescope_in')) end,
    },
    base {
        name = 'great_telescope', label = 'Gran telescopio', layer = 'front', floats = true, cullMargin = 9,
        description = 'Un tubo de 12 x 4 casillas por el que se anda: su costado se abre cuando entras. Los ladrillos de debajo los pone el nivel.',
        editor = { previewScale = 0.07 },
        update = function(d, dt, viewer) DecoFx.opened(d, dt, viewer, IN.x0, IN.y0, IN.x1, IN.y1) end,
        draw = function(d, sx, sy)
            DecoFx.sheet(d, sx, sy, A('great_telescope'))
            local shut = 1 - (d.open or 0)
            if shut > 0 then DecoFx.sheet(d, sx, sy, A('great_telescope_side'), nil, { alpha = shut }) end
        end,
    },
}
