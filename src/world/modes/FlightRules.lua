-- src/world/modes/FlightRules.lua
-- Lo que comparten los modos de las etapas FLAPPY en línea (modes/flight.lua, last.lua, crown.lua): contar golpes y vidas de cada uno,
-- llegar a la meta y la cuenta atrás que abre el primero. (La cámara va a la misma velocidad para todos: llegan casi a la vez.)
local L = require 'src/core/Lang'

local R = { GRACE = 10 }                     -- (segundos que quedan desde que llega el primero)

-- ¿Cuenta en esta ronda? (quien entró con ella en marcha solo mira)
function R.inPlay(ps) return not ps.late end

function R.start(m)
    m.data.arrived = 0
    for _, ps in pairs(m.players) do ps.hits, ps.lost, ps.lastHp, ps.wasDying = 0, 0, ps.pa.hp, false end
end

-- Golpes y vidas perdidas desde la última vez que se miró (como los cuenta un jugador, AdventureState: el golpe que mata es
-- la vida, no otro golpe más). Devuelve los nuevos: golpes, vidas
function R.count(ps)
    local pa, hits, lost = ps.pa, 0, 0
    if ps.finished or ps.isSpectator then return 0, 0 end
    if pa.dying then
        if not ps.wasDying then lost = 1 end
    elseif pa.hp < (ps.lastHp or pa.hpMax or pa.hp) then
        hits = (ps.lastHp or pa.hpMax) - pa.hp
    end
    ps.hits, ps.lost = (ps.hits or 0) + hits, (ps.lost or 0) + lost
    ps.wasDying, ps.lastHp = pa.dying, pa.hp
    return hits, lost
end

-- `ps` llega a la meta. pts: sus puntos, si el modo va de puntos (su cartel los dice)
function R.arrive(m, ps, pts)
    m.data.arrived = m.data.arrived + 1
    ps.finished, ps.isSpectator = true, true
    if m.data.arrived == 1 then m.data.deadline = m.time + R.GRACE end
    m.event({ type = 'finish', playerId = ps.id, pts = pts, grace = m.data.arrived == 1 and R.GRACE or nil })
end

-- ¿Se acabó? Cuando ha llegado todo el que sigue volando o GRACE s después del primero
function R.over(m)
    if m.data.arrived == 0 then return end
    local flying = false
    for _, ps in pairs(m.players) do if not ps.finished and not ps.isSpectator then flying = true; break end end
    if not flying then return 'all_finished' end
    if m.time >= m.data.deadline then return 'time_up' end
end

-- La cuenta atrás en el hud del servidor (centésimas) y en el panel de arriba
function R.cd(m) return m.data.deadline and math.max(0, math.floor((m.data.deadline - m.time) * 100 + 0.5)) or nil end

function R.hurryLine(md)
    if not md.cd then return end
    local secs = md.cd / 100
    return L('mode.flight.hurry'), secs <= 5, string.format('%d.%d', math.floor(secs), math.floor(secs * 10) % 10)
end

-- Una etapa sin jefe (los jefes son en cooperativo)
function R.stage(info)
    if (info.finish or 0) == 0 then return false, L('mode.why.no_finish') end
    if (info.bosses or 0) > 0 then return false, L('mode.why.boss_stage') end
    return true
end

-- Por puntos: quien llega, delante de quien no; a igualdad, menos golpes; si siguen iguales, compartida
function R.sortPoints(entries)
    table.sort(entries, function(a, b)
        if a.finished ~= b.finished then return a.finished end
        if a.score ~= b.score then return a.score > b.score end
        if (a.hits or 0) ~= (b.hits or 0) then return (a.hits or 0) < (b.hits or 0) end
        return (a.order or 0) < (b.order or 0)
    end)
end
function R.rankPoints(entries)
    R.sortPoints(entries)
    local top, n = entries[1], 0
    if not (top and top.finished) then return end
    for _, e in ipairs(entries) do
        e.winner = e.finished and e.score == top.score and (e.hits or 0) == (top.hits or 0)
        if e.winner then n = n + 1 end
    end
    if n > 1 then return 'mode.flight.tie_all', true end
    local second = entries[2]
    if second and second.finished and second.score == top.score then return 'mode.flight.tie_hits', false end
end

function R.reasonText(reason)
    if reason == 'all_finished' then return 'mode.flight.all_finished' end
    if reason == 'time_up' then return 'mode.race.time_up' end
    if reason == 'all_out' then return 'mode.flight.all_out' end
end

return R
