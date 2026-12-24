-- VUELO LIMPIO (el modo de las etapas FLAPPY en línea: docs/design/flappy-online.md, «Points»). Todos vuelan la etapa entera
-- y gana quien junta más puntos, que salen de NO recibir golpes y de los premios, no del tiempo (la cámara va a la misma
-- velocidad para todos: llegarían casi a la vez):
--   · el vuelo limpio: se empieza con CLEAN en el marcador y cada golpe quita HIT y cada vida LIFE, hasta gastarlos. Una sola cuenta,
--     la de siempre arriba (el usuario, 2026-12-24: «no tienes 2 lugares diferentes que muestran "puntaje" diferente»);
--   · abrir una jaula: CAGE para quien la abre (las motas, las cargas y las máquinas dan lo de siempre).
-- Quien llega va delante de quien no; llegar primero no da nada. A igualdad de puntos, menos golpes; si siguen igual, la
-- victoria es compartida. Acaba cuando ha llegado todo el que sigue volando o GRACE s después del primero.
-- La etapa de un JEFE, en COOPERATIVO (variante `boss`, textos mode.flight.boss.*, como la Carrera): los mismos puntos, pero ganan
-- todos los que llegan a la meta; quien se queda solo tiene que llegar igual.
-- `hits` y `cages` de cada jugador van también en los resultados (server/srv/sim.lua buildResults).
local L = require 'src/core/Lang'
local Rules = require 'src/world/modes/FlightRules'

local CLEAN, HIT, LIFE, CAGE = 500, 75, 150, 200

-- Lo que un golpe o una vida quita de los puntos: nunca más de lo que queda del vuelo limpio (las motas y las jaulas no se pierden)
local function charge(m, ps)
    local hits, lost = Rules.count(ps)
    local cost = math.min(ps.clean or 0, HIT * hits + LIFE * lost)
    if cost <= 0 then return end
    ps.clean, ps.score = ps.clean - cost, ps.score - cost
    m.event({ type = 'score', playerId = ps.id, delta = -cost, x = math.floor(ps.pa.x or 0), y = math.floor((ps.pa.y or 0) - 40) })
end

return {
    -- Textos: assets/lang, claves mode.flight.*
    id = 'flight', game = 'flappy', icon = 'flight',
    color = { 1.0, 0.82, 0.3 }, button = 'yellow',
    lastStanding = false,                    -- (quedarse solo volando no basta: hay que llegar)
    variant = function(info) return (info.bosses or 0) > 0 and 'boss' or nil end,

    hudLine = function(md, v)
        if md.cd then return Rules.hurryLine(md) end
        if v == 'boss' then return L('mode.flight.boss.together'), false end
    end,
    triggers = { 'finish' },

    requires = function(info)
        if (info.finish or 0) > 0 then return true end
        return false, L('mode.why.no_finish')
    end,

    start = function(m)
        Rules.start(m)
        m.data.cages = {}
        for _, e in ipairs(m.enemies) do if e.def and e.def.name == 'cage' then table.insert(m.data.cages, e) end end
        for _, ps in pairs(m.players) do ps.cages, ps.clean, ps.score = 0, CLEAN, (ps.score or 0) + CLEAN end
    end,

    onTrigger = function(m, ps, name)
        if name ~= 'finish' or ps.finished then return end
        charge(m, ps)                         -- (un golpe de este mismo paso)
        Rules.arrive(m, ps, ps.score)
    end,

    tick = function(m)
        for _, ps in pairs(m.players) do charge(m, ps) end
        for i = #m.data.cages, 1, -1 do
            local e = m.data.cages[i]
            if e.openedBy then
                table.remove(m.data.cages, i)
                for _, ps in pairs(m.players) do
                    if ps.pa == e.openedBy then
                        ps.cages, ps.score = (ps.cages or 0) + 1, ps.score + CAGE
                        m.event({ type = 'score', playerId = ps.id, delta = CAGE, x = math.floor(e.x), y = math.floor(e.y - 40) })
                    end
                end
            end
        end
        return Rules.over(m)
    end,

    hud = function(m) return { cd = Rules.cd(m) } end,

    rank = function(m, entries)
        table.sort(entries, function(a, b)
            if a.finished ~= b.finished then return a.finished end
            if a.score ~= b.score then return a.score > b.score end
            if (a.hits or 0) ~= (b.hits or 0) then return (a.hits or 0) < (b.hits or 0) end
            return (a.order or 0) < (b.order or 0)
        end)
        if #(m.level and m.level.bossZones or {}) > 0 then
            for _, e in ipairs(entries) do e.winner = e.finished end
            return
        end
        local top, n = entries[1], 0
        if not (top and top.finished) then return end
        for _, e in ipairs(entries) do
            e.winner = e.finished and e.score == top.score and (e.hits or 0) == (top.hits or 0)
            if e.winner then n = n + 1 end
        end
        if n > 1 then return 'mode.flight.tie_all', true end
        local second = entries[2]
        if second and second.finished and second.score == top.score then return 'mode.flight.tie_hits', false end
    end,

    -- La segunda línea de cada jugador en los resultados
    detail = function(e)
        return L('mode.flight.detail', { hits = e.hits or 0, cages = e.cages or 0 })
    end,

    reasonText = function(reason)
        if reason == 'all_finished' then return 'mode.flight.all_finished' end
        if reason == 'time_up' then return 'mode.race.time_up' end
        if reason == 'all_out' then return 'mode.flight.all_out' end
    end,
}
