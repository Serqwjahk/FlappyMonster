-- EL ÚLTIMO EN VOLAR (etapas FLAPPY en línea, sin jefe: docs/design/flappy-online.md). UNA vida cada uno (con sus corazones de siempre):
--   · quien se queda solo en el aire gana (fin genérico `last_standing`, server/srv/sim.lua);
--   · si llegan varios a la meta: más corazones; a igualdad, menos golpes; si siguen iguales, victoria compartida;
--   · si caen todos, gana quien más aguantó (a la vez: compartida).
-- Los puntos no cuentan: en su sitio, el marcador dice cuántos quedan (counter), y en los resultados no salen (noScore).
local L = require 'src/core/Lang'
local Rules = require 'src/world/modes/FlightRules'

-- Los que siguen (volando o ya en la meta), de los que empezaron
local function standing(m)
    local n, of = 0, 0
    for _, ps in pairs(m.players) do
        if Rules.inPlay(ps) then
            of = of + 1
            if ps.finished or not ps.isSpectator then n = n + 1 end
        end
    end
    return n, of
end

return {
    -- Textos: assets/lang, claves mode.last.*
    id = 'last', game = 'flappy', icon = 'last',
    color = { 1.0, 0.5, 0.42 }, button = 'orange',
    noScore = true,
    triggers = { 'finish' },

    requires = function(info)
        if (info.finish or 0) == 0 then return false, L('mode.why.no_finish') end
        if (info.bosses or 0) > 0 then return false, L('mode.why.boss_stage') end
        return true
    end,

    hudLine = function(md) return Rules.hurryLine(md) end,
    counter = function(md) return L('mode.last.counter'), (md.n or 0) .. '/' .. (md.of or 0) end,

    start = function(m)
        Rules.start(m)
        for _, ps in pairs(m.players) do if Rules.inPlay(ps) then ps.pa.lives = 1 end end
    end,

    onTrigger = function(m, ps, name)
        if name ~= 'finish' or ps.finished then return end
        Rules.count(ps)                       -- (un golpe de este mismo paso)
        Rules.arrive(m, ps)
    end,

    tick = function(m)
        for _, ps in pairs(m.players) do
            Rules.count(ps)
            if not ps.isSpectator then ps.pa.lives = math.min(1, ps.pa.lives) end       -- (una vida recogida no da otra oportunidad)
        end
        local fell = {}
        for _, ps in pairs(m.players) do
            if Rules.inPlay(ps) and ps.isSpectator and not ps.finished and not ps.air then ps.air = m.time; fell[#fell + 1] = ps end
        end
        if #fell > 0 then
            table.sort(fell, function(a, b) return (a.idx or 0) < (b.idx or 0) end)
            local left = standing(m)
            for _, ps in ipairs(fell) do m.event({ type = 'flyer_out', playerId = ps.id, left = left }) end
        end
        return Rules.over(m)
    end,

    hud = function(m)
        local n, of = standing(m)
        return { n = n, of = of, cd = Rules.cd(m) }
    end,

    rank = function(m, entries)
        local function air(e) return e.air or math.huge end        -- (sin caer: por delante de quien cayó)
        local function same(a, b)
            if a.finished ~= b.finished then return false end
            if a.finished then return (a.hp or 0) == (b.hp or 0) and (a.hits or 0) == (b.hits or 0) end
            return air(a) == air(b)
        end
        table.sort(entries, function(a, b)
            if a.finished ~= b.finished then return a.finished end
            if a.finished then
                if (a.hp or 0) ~= (b.hp or 0) then return (a.hp or 0) > (b.hp or 0) end
                if (a.hits or 0) ~= (b.hits or 0) then return (a.hits or 0) < (b.hits or 0) end
            elseif air(a) ~= air(b) then return air(a) > air(b) end
            return (a.order or 0) < (b.order or 0)
        end)
        local top, second = entries[1], entries[2]
        if not top or not (top.finished or second) then return end  -- (a solas y sin llegar: no gana nadie)
        local n = 0
        for _, e in ipairs(entries) do
            e.winner = same(e, top)
            if e.winner then n = n + 1 end
        end
        if n > 1 then return 'mode.tie_all', true end
        if top.finished and second and second.finished then
            return (top.hp or 0) ~= (second.hp or 0) and 'mode.last.by_hearts' or 'mode.last.by_hits', false
        end
    end,

    -- La segunda línea de cada jugador en los resultados: con qué llegó, o cuánto voló
    detail = function(e)
        if e.finished then return L('mode.last.detail', { hearts = e.hp or 0, hits = e.hits or 0 }) end
        if e.air then return L('mode.last.detail_out', { t = math.floor(e.air) }) end
        return L('mode.last.detail_air')
    end,

    reasonText = function(reason)
        if reason == 'all_finished' then return 'mode.flight.all_finished' end
        if reason == 'time_up' then return 'mode.race.time_up' end
        if reason == 'all_out' then return 'mode.last.all_out' end
        if reason == 'last_standing' then return 'mode.last.last_standing' end
    end,
}
