-- src/world/systems/Riders.lua
-- LO QUE VA ENCIMA de una plataforma que se mueve (entidades; los jugadores van solos: `standBody`): se mueve con ella
-- lo mismo que ella. Lo usan el Teleférico (mechanisms/cablecar.lua) y el Pez globo que se monta (balloonfish.lua).
--   local _, ents = Weight.stack(pieza, level, dueño)     lo de encima, ANTES de moverla
--   Riders.carry(level, ents, dx, dy)                     después: lo que se movió
local Riders = {}
local T = TILE_PX

function Riders.carry(level, ents, dx, dy)
    for _, e in ipairs(ents or {}) do
        -- (de lado: si hay un bloque delante no pasa — la plataforma sale de debajo y se cae —; lo que ya va solo con el
        -- cuerpo que pisa — `ridesMoving`: la Caja — no)
        if dx ~= 0 and not e.ridesMoving then
            local hw, hh = (e.outerW or T) / 2, (e.outerH or T) / 2
            local edge = e.x + (dx > 0 and hw or -hw) + dx
            if not (level:collisionAt(edge, e.y - hh + 4) or level:collisionAt(edge, e.y + hh - 4)) then e.x = e.x + dx end
        end
        if dy ~= 0 then
            local hh = (e.outerH or T) / 2
            if dy > 0 or not level:collisionAt(e.x, e.y - hh + dy) then e.y = e.y + dy end
        end
    end
end

return Riders
