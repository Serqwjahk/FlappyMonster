-- Decoraciones del CAMPANARIO HUNDIDO (los niveles de puzles de las Cuevas; docs/design/puzzle-rooms-caves.md): un campanario que se
-- tragó la cueva. Sprites: assets/images/world/decorations/belfry/, de tools/art/world/make_belfry.py. No chocan ni hacen daño.
--   al fondo: Armazón del campanario (5,5 casillas), Lo alto de una torre (3,5), Campana caída (2)
--   celda:    Soga cortada (cuelga y se mece)
local DecoFx = require 'src/world/decorations/DecoFx'

-- (sus animaciones, por nombre: assets/anim/world/decorations/belfry.json)
local function A(n) return DecoFx.anim('world/decorations/belfry', n) end

local function base(def)
    def.category, def.placement, def.layer = 'Cueva', 'cell', 'back'
    def.update = def.update or function(d, dt) DecoFx.update(d, dt) end
    return def
end
-- (siempre en el plano de fondo: ni es una plataforma ni una campana que suene, y no debe parecerlo)
local function behind(name, label, preview, margin)
    return base { name = name, label = label, plane = 'bg', cullMargin = margin, editor = { previewScale = preview },
        draw = function(d, sx, sy) DecoFx.sheet(d, sx, sy, A(name)) end }
end

return {
    behind('belfry_frame', 'Armazón del campanario', 0.17, 4),
    behind('belfry_top', 'Lo alto de una torre', 0.25, 3),
    behind('broken_bell', 'Campana caída', 0.42, 2),
    base {
        name = 'cut_rope', label = 'Soga cortada', hang = true,
        description = 'Cuelga del techo de su casilla y baja dos casillas y media.',
        editor = { previewScale = 0.36, previewLift = 96 },
        draw = function(d, sx, sy) DecoFx.wave(d, sx, sy, A('cut_rope'), nil, 0.6, 0.7, { hang = true }) end,
    },
}
