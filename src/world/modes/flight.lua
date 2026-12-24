-- VUELO LIMPIO (el modo de las etapas FLAPPY en línea: docs/design/flappy-online.md, «Points»). Todos vuelan la etapa entera
-- y gana quien junta más puntos, que salen de NO recibir golpes y de los premios, no del tiempo (la cámara va a la misma
-- velocidad para todos: llegarían casi a la vez):
--   · el vuelo limpio, al llegar a la meta: CLEAN, menos HIT por golpe y LIFE por vida perdida (nunca menos de 0);
--   · abrir una jaula: CAGE para quien la abre (las motas, las cargas y las máquinas dan lo de siempre).
-- Quien llega va delante de quien no; llegar primero no da nada. A igualdad de puntos, menos golpes; si siguen igual, la
-- victoria es compartida. Acaba cuando ha llegado todo el que sigue volando o GRACE s después del primero.
-- La etapa de un JEFE, en COOPERATIVO (variante `boss`, textos mode.flight.boss.*, como la Carrera): los mismos puntos, pero ganan
-- todos los que llegan a la meta; quien se queda solo tiene que llegar igual.
-- `hits` y `cages` de cada jugador van también en los resultados (server/srv/sim.lua buildResults).
local L = require 'src/core/Lang'

local CLEAN, HIT, LIFE, CAGE = 500, 75, 150, 200
local GRACE = 10

local function cleanOf(ps) return math.max(0, CLEAN - HIT * (ps.hits or 0) - LIFE * (ps.lost or 0)) end

-- Golpes y vidas perdidas desde la última vez que se miró (como los cuenta un jugador, AdventureState: el golpe que mata es
-- la vida, no otro golpe más)
local function count(ps)
    local pa = ps.pa
    if ps.finished or ps.isSpectator then return end
    if pa.dying then
        if not ps.wasDying then ps.lost = (ps.lost or 0) + 1 end
    elseif pa.hp < (ps.lastHp or pa.hpMax or pa.hp) then
        ps.hits = (ps.hits or 0) + (ps.lastHp or pa.hpMax) - pa.hp
    end
    ps.wasDying, ps.lastHp = pa.dying, pa.hp
end

return {
    -- Textos: assets/lang, claves mode.flight.*
    id = 'flight', game = 'flappy', icon = 'flight',
    color = { 1.0, 0.82, 0.3 }, button = 'yellow',
    lastStanding = false,                    -- (quedarse solo volando no basta: hay que llegar)
    GRACE = GRACE,
    variant = function(info) return (info.bosses or 0) > 0 and 'boss' or nil end,

    hudLine = function(md, v, me)
        if md.cd then
            local secs = md.cd / 100
            return L('mode.flight.hurry'), secs <= 5, string.format('%d.%d', math.floor(secs), math.floor(secs * 10) % 10)
        end
        if v == 'boss' then return L('mode.flight.boss.together'), false end
        return L('mode.flight.clean', { n = md.c and md.c[me] or CLEAN }), false
    end,
    triggers = { 'finish' },

    requires = function(info)
        if (info.finish or 0) > 0 then return true end
        return false, L('mode.why.no_finish')
    end,

    start = function(m)
        m.data.arrived, m.data.cages = 0, {}
        for _, e in ipairs(m.enemies) do if e.def and e.def.name == 'cage' then table.insert(m.data.cages, e) end end
        for _, ps in pairs(m.players) do ps.hits, ps.cages, ps.lost, ps.lastHp = 0, 0, 0, ps.pa.hp end
    end,

    onTrigger = function(m, ps, name)
        if name ~= 'finish' or ps.finished then return end
        count(ps)                             -- (un golpe de este mismo paso)
        local clean = cleanOf(ps)
        m.data.arrived = m.data.arrived + 1
        ps.score = (ps.score or 0) + clean
        ps.finished, ps.isSpectator = true, true
        if m.data.arrived == 1 then m.data.deadline = m.time + GRACE end
        m.event({ type = 'finish', playerId = ps.id, clean = clean, grace = m.data.arrived == 1 and GRACE or nil })
    end,

    tick = function(m)
        for _, ps in pairs(m.players) do count(ps) end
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
        if m.data.arrived > 0 then
            local flying = false
            for _, ps in pairs(m.players) do if not ps.finished and not ps.isSpectator then flying = true; break end end
            if not flying then return 'all_finished' end
            if m.time >= m.data.deadline then return 'time_up' end
        end
    end,

    -- (c: lo que le queda a cada uno de su vuelo limpio, por su número de jugador)
    hud = function(m)
        local out = { c = {} }
        for _, ps in pairs(m.players) do if ps.idx then out.c[ps.idx] = cleanOf(ps) end end
        if m.data.deadline then out.cd = math.max(0, math.floor((m.data.deadline - m.time) * 100 + 0.5)) end
        return out
    end,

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
