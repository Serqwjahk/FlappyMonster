-- src/fx/Sight.lua
-- Las GAFAS (power-up `sight`, docs/design/flappy-powerups-zones-3-6.md): ¿se ve lo que hay de VERDAD? Solo dibujo: lo preguntan
-- lo que engaña (types/traps/mirage.lua: en contorno) y lo que tapa (tormenta y cortinas de arena: casi transparentes).
-- La partida no cambia nunca por esto. (Flappy es de un jugador; con varios, contaría solo el de esta pantalla.)
local Sight = { VEIL = 0.2 }           -- × la opacidad de lo que tapa, con las gafas puestas

function Sight.on(level)
    for _, pa in ipairs(level and level.players or {}) do
        if pa.hasEffect and pa:hasEffect('sight') and not pa.dying then return true end
    end
    return false
end

function Sight.veil(level) return Sight.on(level) and Sight.VEIL or 1 end

return Sight
