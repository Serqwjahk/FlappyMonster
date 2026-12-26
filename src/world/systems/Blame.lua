-- src/world/systems/Blame.lua
-- DE QUIÉN ES una muerte (docs/gameplay/achievements.md): qué jugador está detrás de un arma o de un empujón, y con qué causa
-- muere un enemigo. Solo apunta (campos de la entidad que no viajan por red) y cuenta el hecho `kill` (src/core/Facts.lua):
-- no cambia ninguna regla ni la nota del nivel (Entity.onKill sigue igual).
--   Blame.own(e, pa)      un ARMA: lanzada, pateada o encendida por pa, hasta que lo haga otro (nil: de nadie)
--   Blame.mark(e, pa)     una VÍCTIMA empujada o lanzada por pa: le dura HOLD s (la cuenta Entity:update)
--   Blame.of(e)           → su dueño, o quien la empujó hace menos de HOLD s; nil
--   Blame.kill(e, { cause, by, group }, method, ...)   llama a e[method](e, ...) con ese final
--   Blame.told(e, cause)  (Entity, al morir) cuenta el hecho 'kill': by, { type, cause, group }
-- Causas: stomp pound shatter blast thunder roll beetle snowball plant lava spikes void block special goal. `group` = lo
-- que comparten las muertes de un mismo golpe: una explosión, una patada del Rodillo.
-- Sin final dado: la causa es lo último mortal que encontró la entidad (`doom`: Entity:onDeadlyGround, feetInLava, inVoid,
-- fellOut, onVoid) y el autor, Blame.of.
local Facts = require 'src/core/Facts'

local Blame = { HOLD = 3 }

function Blame.own(e, pa) e.blameOwner = pa end
function Blame.mark(e, pa) if pa then e.blamePush, e.blameT = pa, Blame.HOLD end end
function Blame.of(e) return e and (e.blameOwner or e.blamePush) or nil end
function Blame.clear(e) e.blameOwner, e.blamePush, e.blameT, e.doom = nil, nil, nil, nil end
function Blame.tick(e, dt)
    e.blameT = e.blameT - dt
    if e.blameT <= 0 then e.blamePush, e.blameT = nil, nil end
end

local fated, fate               -- (quién está muriendo ahora con un final dado, y cuál)
function Blame.kill(e, f, method, ...)
    local e0, f0 = fated, fate
    fated, fate = e, f
    e[method](e, ...)
    fated, fate = e0, f0
end

function Blame.told(e, cause)
    if not Facts.sink or e.counted then return end                              -- (ya vencido antes de reiniciar su sala)
    if not (e.def and e.def.category == 'Enemigos' and not e.def.boss) then return end
    if fated == e then
        -- (congelado: romperle el hielo de un pisotón es `shatter`; con otra cosa, esa cosa)
        if cause == 'shatter' and fate.cause ~= 'stomp' and fate.cause ~= 'pound' then cause = fate.cause end
        Facts.tell('kill', fate.by, { type = e.typeName, cause = cause == 'shatter' and cause or fate.cause or cause, group = fate.group })
    else
        Facts.tell('kill', Blame.of(e), { type = e.typeName, cause = cause or e.doom })
    end
end

return Blame
