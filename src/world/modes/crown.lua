-- LA CORONA (etapas FLAPPY en línea, sin jefe: docs/design/flappy-mode-crown.md). Una corona flota delante; quien la lleva gana
-- RATE puntos por segundo y GOAL si cruza la meta con ella. Gana quien junta más puntos (como en Vuelo limpio, quien llega va delante):
--   · se COGE tocándola cuando está suelta;
--   · se ROBA dándole a quien la lleva con el ataque especial (onBurst): pasa a quien disparó, sin daño ni empujón, y durante SAFE s
--     nadie se la quita;
--   · se CAE con un golpe, atrapado (gas, resina, hielo, lodo) o al morir; quien la perdió espera WAIT s para volver a cogerla.
-- La corona suelta va con la VENTANA de la cámara (`ox` = px desde su borde: así se ve quieta y cada cliente la pone sola en su
-- sitio) y a la altura del hueco que viene (la del piloto), para que nunca quede dentro de un pilar.
-- El dibujo: src/fx/CrownView.lua. Los puntos, una sola cuenta: el marcador de siempre.
local L = require 'src/core/Lang'
local Rules = require 'src/world/modes/FlightRules'

local RATE, GOAL, SAFE, WAIT = 10, 100, 1.5, 1
local OPEN = 3                     -- s desde que se empieza hasta que se puede coger (en la fila de salida, el primero la tiene más cerca)
local GRAB = 56                    -- px: a esta distancia se coge
local BURST_R = 22                 -- el radio de una ráfaga (PlayerFlight)
local START, SIDE = 0.55, 0.18     -- dónde flota al empezar y lo más cerca de los lados que se queda (parte de la ventana)
local GLIDE, TOP = 170, 90         -- px/s a los que sube y baja hacia el hueco; px que deja arriba y abajo

local function trapped(pa) return pa.gasBubble or pa.resin or pa.iceBlock or pa.inMud end
local function window(m) return m.level and m.level.autoScroll or { x = 0, W = 1280 } end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

local function tell(m, how, to, from, x, y)
    m.event({ type = 'crown', how = how, playerId = to and to.id, from = from and from.id, x = math.floor(x), y = math.floor(y) })
end

local function give(m, ps, how, from)
    local c = m.data.crown
    c.by, c.safe, c.acc = ps, m.time + SAFE, 0
    tell(m, how, ps, from, ps.pa.x, ps.pa.y)
end

-- La pierde: se queda flotando donde estaba (dentro de la ventana)
local function drop(m)
    local c, a = m.data.crown, window(m)
    local ps = c.by
    c.by, c.wait, c.waitT = nil, ps, m.time + WAIT
    c.ox = clamp((ps.pa.x or 0) - a.x, a.W * SIDE, a.W * (1 - SIDE))
    c.y = clamp(ps.pa.y or 0, TOP, (m.level.heightPx or 720) - TOP)
    tell(m, 'drop', nil, ps, a.x + c.ox, c.y)
end

-- Lo que le ha pasado a `ps` desde la última vez: golpes contados y, si la llevaba, si se le cae
local function look(m, ps)
    local hits, lost = Rules.count(ps)
    if m.data.crown.by == ps and not ps.finished and (hits > 0 or lost > 0 or ps.isSpectator or ps.pa.dying or trapped(ps.pa)) then drop(m) end
end

return {
    -- Textos: assets/lang, claves mode.crown.*
    id = 'crown', game = 'flappy', icon = 'crownmode',
    color = { 0.8, 0.62, 1.0 }, button = 'purple',
    lastStanding = false,
    ownCrown = true,                         -- (la corona del anfitrión, sobre su nombre, no sale en la partida: confundiría)

    requires = Rules.stage,
    triggers = { 'finish' },

    hudLine = function(md, _, me, name)
        if md.cd then return Rules.hurryLine(md) end
        if not md.cr then return L('mode.crown.loose'), false end
        if md.cr == me then return L('mode.crown.mine'), false end
        return L('mode.crown.of', { name = name and name(md.cr) or '?' }), false
    end,

    start = function(m)
        Rules.start(m)
        for _, ps in pairs(m.players) do ps.crownT = 0 end
        m.data.crown = { ox = window(m).W * START, y = (m.level and m.level.heightPx or 720) * 0.45, safe = 0, acc = 0 }
    end,

    onTrigger = function(m, ps, name)
        if name ~= 'finish' or ps.finished then return end
        look(m, ps)                           -- (un golpe de este mismo paso)
        if m.data.crown.by == ps then
            ps.score = ps.score + GOAL
            m.event({ type = 'score', playerId = ps.id, delta = GOAL, x = math.floor(ps.pa.x), y = math.floor(ps.pa.y - 40) })
        end
        Rules.arrive(m, ps, ps.score)
    end,

    -- Una ráfaga de `ps` avanza (server/main.lua): ¿le da a quien la lleva, donde lo veía quien disparó? → true: se acaba ahí
    onBurst = function(m, ps, b)
        local c = m.data.crown
        local by = c.by
        if not by or by == ps or by.finished or m.time < c.safe or ps.isSpectator or trapped(ps.pa) then return end
        local x, y = by.pa.x, by.pa.y
        if m.seenAt then x, y = m.seenAt(ps, by) end
        local o = require('src/player/PlayerAdventure').outerBoxAt(x, y)
        if b.x + BURST_R <= o.x or b.x - BURST_R >= o.x + o.w or b.y + BURST_R <= o.y or b.y - BURST_R >= o.y + o.h then return end
        give(m, ps, 'steal', by)
        return true
    end,

    tick = function(m, dt)
        local c, a = m.data.crown, window(m)
        for _, ps in pairs(m.players) do look(m, ps) end
        if c.by and m.players[c.by.id] ~= c.by then drop(m) end              -- (se fue de la partida)
        if c.by then
            if not c.by.finished then
                c.acc = c.acc + RATE * dt
                local n = math.floor(c.acc + 1e-6)
                c.acc, c.by.score, c.by.crownT = c.acc - n, c.by.score + n, c.by.crownT + dt
            end
        else
            local want = clamp(require('src/ai/FlappyPilot').target(m.level, a.x + c.ox), TOP, (m.level.heightPx or 720) - TOP)
            c.y = c.y + clamp(want - c.y, -GLIDE * dt, GLIDE * dt)
            local best, bd
            for _, ps in pairs(m.time >= OPEN and m.players or {}) do
                local pa = ps.pa
                if not ps.isSpectator and not pa.dying and not trapped(pa) and not (c.wait == ps and m.time < c.waitT) then
                    local dx, dy = pa.x - a.x - c.ox, pa.y - c.y
                    local d = dx * dx + dy * dy
                    if d <= GRAB * GRAB and (not bd or d < bd) then best, bd = ps, d end
                end
            end
            if best then give(m, best, 'take') end
        end
        return Rules.over(m)
    end,

    -- cr = quién la lleva (su número); sf = a salvo; suelta: ox (desde el borde de la ventana), y; wt = aún no se puede coger
    hud = function(m)
        local c = m.data.crown
        local out = { cd = Rules.cd(m) }
        if c.by then
            out.cr = c.by.idx
            if m.time < c.safe then out.sf = 1 end
        else out.ox, out.y = math.floor(c.ox + 0.5), math.floor(c.y + 0.5)
            if m.time < OPEN then out.wt = 1 end
        end
        return out
    end,

    rank = function(_, entries) return Rules.rankPoints(entries) end,

    detail = function(e) return L('mode.crown.detail', { t = math.floor(e.crown or 0), hits = e.hits or 0 }) end,

    reasonText = Rules.reasonText,
}
