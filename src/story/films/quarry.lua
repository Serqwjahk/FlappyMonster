-- src/story/films/quarry.lua
-- EL FONDO DE LA CANTERA de la isla fortaleza, donde cayó el Monstruo Malvado: el decorado (assets/story/sets/cantera.json, con los
-- bloques del nivel `cantera_dinamita`) y dónde está cada cosa. Lo comparten el final de la campaña Flappy (`alive`) y la intro de Aventura
-- (`salvage`): los trozos del Armatoste y ÉL están en el MISMO sitio en las dos.
--   Q.draw(set, sx, sy, o)    sx, sy = la sacudida. o: gone[i] = ese trozo ya no está · behind() · front() (delante de los escombros) ·
--                             lights · glow (como en Stage.drawSet)
local Stage = require 'src/story/Stage'
local K = require 'src/story/films/common'
local Evil = require 'src/story/films/evil'

local Q = { GROUND = 640, EVIL_X = 850 }
Q.EVIL_Y = Q.GROUND - 8 * Evil.S                     -- (de pie en el fondo)
Q.CLAW_X = 560
Q.SHIP_X = 700                                       -- donde construye la nave
Q.PIECES = { { 1, 300 }, { 2, 1130 }, { 3, 420 }, { 4, 980 }, { 5, 240 } }           -- { trozo, x }: del 3 al 5, los de delante

function Q.draw(set, sx, sy, o)
    Stage.drawSet(set, K.CAMX + sx, K.CAMY + sy, function()
        for _, i in ipairs({ 2, 4, 1, 3, 5 }) do
            if not (o.gone and o.gone[i]) then Evil.piece(i, Q.PIECES[i][2], Q.GROUND) end
        end
        if o.behind then o.behind() end
        Evil.rubble(150, Q.GROUND, 2)
        Evil.rubble(960, Q.GROUND, 2)
        if o.front then o.front() end
    end, o.lights, o.glow)
end
return Q
