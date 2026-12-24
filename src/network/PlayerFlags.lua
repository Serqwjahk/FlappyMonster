-- src/network/PlayerFlags.lua
-- El ESTADO VISUAL de un jugador que ven los demás, en un número (Protocol.PF_*; el campo 6 de su entrada en la foto). Las dos mitades
-- juntas: `pack` la usa el servidor (server/srv/broadcast.lua) y `read`, el cliente (OnlineAdventureNet → OnlinePlayer:applyData).
-- Para añadir uno: su PF_ en Protocol (y VERSION + 1), una línea en cada mitad y su dibujo en OnlinePlayer:_renderBody.
local P = require 'src/network/Protocol'
local Flags = {}

-- ps = el jugador en la partida del servidor (isSpectator, finished); pa = su simulación
function Flags.pack(ps, pa)
    local f = 0
    if ps.isSpectator then f = f + P.PF_SPECTATOR end
    if ps.finished    then f = f + P.PF_FINISHED  end
    if (pa.stunT or 0) > 0 then f = f + P.PF_STUNNED end
    if pa.dying then return f + P.PF_DYING end                  -- (muriendo, nada de lo de abajo se ve)
    if (pa.hurtT or 0) > 0 then f = f + P.PF_HURT end
    if (pa.invT or 0) > 0 then f = f + P.PF_INVULN end
    if (pa.squashT or 0) > 0 then f = f + P.PF_SQUASH end
    if (pa.iceT or 0) > 0 or pa.iceBlock then f = f + P.PF_ICE end               -- (iceBlock: volando)
    if pa.lightOn then f = f + P.PF_LIGHT end
    if pa.gulped and (pa.gulpKind or 0) == 0 then f = f + P.PF_GULP end          -- (atrapado por una pinza: se ve)
    if pa.helmet then f = f + P.PF_HELMET end                                    -- (el CASCO: PlayerHelmet.lua)
    if pa:fireResist() then f = f + P.PF_FIREPROOF end
    if pa.reading then f = f + P.PF_READ end                                     -- (viendo una minicinemática)
    if (pa.snowLoad or 0) > 0 then f = f + P.PF_SNOW end
    if pa.resin then f = f + (pa.resin.props.side == 'left' and P.PF_RESIN_L or P.PF_RESIN) end
    return f
end

-- Los campos de OnlinePlayer:applyData, puestos en `into`
function Flags.read(f, into)
    local function has(bit) return P.band(f, bit) ~= 0 end
    into.dying, into.isSpectator, into.finished = has(P.PF_DYING), has(P.PF_SPECTATOR), has(P.PF_FINISHED)
    into.stunned, into.hurt, into.invuln, into.squashed = has(P.PF_STUNNED), has(P.PF_HURT), has(P.PF_INVULN), has(P.PF_SQUASH)
    into.iced, into.lightOn, into.gulped, into.helmet = has(P.PF_ICE), has(P.PF_LIGHT), has(P.PF_GULP), has(P.PF_HELMET)
    into.fireproof, into.reading, into.snowed = has(P.PF_FIREPROOF), has(P.PF_READ), has(P.PF_SNOW)
    into.stuck = (has(P.PF_RESIN) and 1) or (has(P.PF_RESIN_L) and -1) or false     -- (hacia dónde tiene el tronco)
    return into
end

return Flags
