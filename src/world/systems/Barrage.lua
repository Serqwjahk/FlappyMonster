-- src/world/systems/Barrage.lua
-- DIBUJOS DE BALAS: cientos de balas que NO son entidades. Cada dibujo es una fórmula: dónde está cada bala sale de unos pocos números (qué
-- dibujo, cuándo empezó, desde dónde, su semilla), así que en línea solo viajan esos y el servidor y cada cliente ven lo mismo
-- (docs/bosses/armatoste.md § El duelo; docs/design/flappy-final-boss-rework.md). Quien las lanza (`o`) lleva:
--   o.orbT   su reloj, UNO para todos sus dibujos y un número suelto: systems/Seen lo echa atrás para juzgar con lo que veía cada jugador
--   o.orbs   { { kind, t0, x, y, seed, dens, p1, p2, n, cut, gone }, … }
-- Reglas: una bala TENUE no hace daño (las que acaban de nacer; las que se deshacen); solo cuenta la caja pequeña del jugador (la pide quien
-- pregunta); la que toca a alguien se rompe (`gone`). `dens` = cuántas (modificador `bossOrbs` de la dificultad).
-- La prueba de que siempre hay un camino: armatoste_rules CASE=camino. Simulación compartida; solo Barrage.draw toca love.graphics.
local Barrage = { MAX = 3, R = 11, SAFE = 128, FADE = 0.3 }
local cos, sin, floor, ceil, max, min, pi = math.cos, math.sin, math.floor, math.ceil, math.max, math.min, math.pi

-- Los números de cada dibujo (px, s, rad/s)
local T = {
    REACH = 860,
    spiral  = { ARMS = 6, V = 165, EVERY = 0.24, TURN = 0.5, T = 3.8 },
    curtain = { V = 185, GAP_T = 1.05, SPREAD = 0.75, COL = 74, HOLE = 3, STEP = 2, FALL = 760, UP = 95 },
    cross   = { SPD = 820, STEP = 58, GROUP = 3, WAIT = 0.45, V = 165, AGAIN = 0.75, FAR = 760, AWAY = 24 },
    storm   = { V = 155, T = 7, ARMS = 6, ARMS2 = 5, TURN = 0.42, EVERY = 0.24, RING = 20 },
}
Barrage.T = T
Barrage.KINDS = { 'spiral', 'curtain', 'cross', 'storm' }                    -- (el número viaja en la red: solo se añade al final)
local NUM = {}
for i, k in ipairs(Barrage.KINDS) do NUM[k] = i end

-- ── Las balas de un dibujo en el instante t, en estas listas (sin tablas nuevas) ──
local X, Y, LIVE, ID, n, gone = {}, {}, {}, {}, 0, nil
local function put(i, x, y, live)
    if gone and gone[i] then return end
    n = n + 1
    X[n], Y[n], LIVE[n], ID[n] = x, y, live, i
end
-- Azar de la semilla: el mismo en todas partes (0..1)
local function rnd(seed, i) return ((seed * 7919 + (i + 1) * 104729 + seed * i * 31) % 9973) / 9973 end
Barrage.rnd = rnd
local function count(k, b) return max(2, floor(k * (b.dens or 1) + 0.5)) end

-- BRAZOS: una bala por brazo cada `every`, girando; de cada ocho, dos faltan: por ahí se puede cruzar
local function arms(b, t, base, dur, num, turn, phase, v, every)
    if t < 0 then return end
    for k = max(0, ceil((t - T.REACH / v) / every)), floor(min(t, dur) / every) do
        if k % 8 < 6 then
            local r, a = v * (t - k * every), phase + turn * k * every
            for j = 0, num - 1 do
                local aa = a + j * 2 * pi / num
                put(base + k * num + j, b.x + cos(aa) * r, b.y + sin(aa) * r, r >= Barrage.SAFE)
            end
        end
    end
end
-- RUEDA: todas a la vez
local function ring(b, t, base, num, phase, v)
    local r = v * t
    if t < 0 or r > T.REACH then return end
    for j = 0, num - 1 do
        local a = phase + j * 2 * pi / num
        put(base + j, b.x + cos(a) * r, b.y + sin(a) * r, r >= Barrage.SAFE)
    end
end

local P = {}
-- LA ESPIRAL: hay que ir girando con los brazos
P.spiral = {
    life = function() return T.spiral.T + T.REACH / T.spiral.V end,
    fill = function(b, t)
        local s = T.spiral
        arms(b, t, 0, s.T, count(s.ARMS, b), b.seed % 2 == 0 and s.TURN or -s.TURN, rnd(b.seed, 1) * 2 * pi, s.V, s.EVERY)
    end,
}
-- LA CORTINA: `n` filas que caen, cada una con dos huecos (a media arena uno de otro) que se van corriendo a los lados. p1, p2 = los bordes de la arena.
-- Salen de él, tenues, y van a su sitio arriba del todo; solo hacen daño cuando ya caen
function Barrage.holes(b, row)                                             -- → col del primer hueco, del segundo, cuántas mide, cuántas columnas
    local s = T.curtain
    local cols = floor((b.p2 - b.p1) / s.COL) + 1                             -- (de pared a pared)
    local hole = b.dens < 1 and s.HOLE + 1 or s.HOLE
    local last, half = floor(cols / 2) - hole, floor(cols / 2)
    local g = floor(rnd(b.seed, 0) * (last + 1))
    local dir = rnd(b.seed, 50) < 0.5 and -1 or 1
    for i = 1, row do
        local step = 1 + floor(rnd(b.seed, i) * s.STEP)
        if rnd(b.seed, 20 + i) < 0.3 then dir = -dir end
        if g + dir * step < 0 or g + dir * step > last then dir = -dir end
        g = g + dir * step
    end
    return g, g + half, hole, cols
end
P.curtain = {
    life = function(b) local s = T.curtain; return b.n * s.GAP_T + s.SPREAD + s.FALL / s.V end,
    fill = function(b, t)
        local s = T.curtain
        for row = 0, b.n - 1 do
            local age = t - row * s.GAP_T
            if age >= 0 and age < s.SPREAD + s.FALL / s.V then
                local g, g2, hole, cols = Barrage.holes(b, row)
                local k = min(1, age / s.SPREAD)
                k = k * (2 - k)
                local off = ((b.p2 - b.p1) - (cols - 1) * s.COL) / 2
                for c = 0, cols - 1 do
                    if (c < g or c >= g + hole) and (c < g2 or c >= g2 + hole) then
                        put(row * 32 + c, b.x + (b.p1 + off + c * s.COL - b.x) * k, b.y - s.UP * k + max(0, age - s.SPREAD) * s.V, age >= s.SPREAD)
                    end
                end
            end
        end
    end,
}
-- LA CRUZ: las deja por su camino, de (x, y) a (p1, p2), y un momento después se abren a los dos lados, por grupos; con n = 2, otra vez, al revés
function Barrage.crossOpens(b)
    local dx, dy = b.p1 - b.x, b.p2 - b.y
    return math.sqrt(dx * dx + dy * dy) / T.cross.SPD + T.cross.WAIT
end
P.cross = {
    life = function(b) local s = T.cross; return Barrage.crossOpens(b) + (b.n - 1) * s.AGAIN + s.FAR / s.V end,
    fill = function(b, t)
        local s = T.cross
        local dx, dy = b.p1 - b.x, b.p2 - b.y
        local L = max(1, math.sqrt(dx * dx + dy * dy))
        dx, dy = dx / L, dy / L
        local open, many = Barrage.crossOpens(b), floor(L / s.STEP)
        for w = 0, b.n - 1 do
            local out = max(0, t - open - w * s.AGAIN) * s.V
            if out < s.FAR then
                for i = 0, many do
                    local d = i * s.STEP
                    if t >= d / s.SPD then
                        local side = (floor((i + b.seed % s.GROUP) / s.GROUP) + w) % 2 == 0 and 1 or -1
                        put(w * 64 + i, b.x + dx * d - dy * out * side, b.y + dy * d + dx * out * side, out >= s.AWAY)
                    end
                end
            end
        end
    end,
}
-- LA TORMENTA: brazos, ruedas y brazos al revés con más ruedas. Todas igual de despacio: ninguna alcanza a otra
P.storm = {
    life = function() return T.storm.T end,
    fill = function(b, t)
        local s = T.storm
        local d, ph = b.seed % 2 == 0 and 1 or -1, rnd(b.seed, 1) * 2 * pi
        local m = count(s.RING, b)
        ring(b, t, 900, m, ph, s.V)
        arms(b, t - 0.5, 0, 2.0, count(s.ARMS, b), d * s.TURN, ph, s.V, s.EVERY)
        for i = 0, 2 do ring(b, t - 2.9 - i * 0.6, 200 + i * 40, m, ph + (i % 2) * pi / m, s.V) end
        arms(b, t - 4.6, 400, 1.8, count(s.ARMS2, b), -d * s.TURN, ph + 1, s.V, s.EVERY)
        ring(b, t - 5.5, 600, m, ph, s.V)
    end,
}

-- Las balas de `b` en el instante t de su vida: cuántas, y las listas (se reutilizan: usarlas antes de volver a llamar)
function Barrage.fill(b, t)
    n, gone = 0, b.gone
    if t >= 0 then P[b.kind].fill(b, t) end
    gone = nil
    return n, X, Y, LIVE, ID
end
function Barrage.life(b) return P[b.kind].life(b) end

-- ── Quien las lanza ───────────────────────────────────────────────────────────
function Barrage.reset(o) o.orbs, o.orbT = {}, 0 end
-- Las filas de la cortina y las veces que se abre la cruz: una más donde hay más balas, una menos donde hay menos
function Barrage.times(num, dens) return max(1, num + (dens > 1 and 1 or dens < 1 and -1 or 0)) end
function Barrage.start(o, kind, x, y, p1, p2, num)
    if #o.orbs >= Barrage.MAX then table.remove(o.orbs, 1) end
    local dens = require('src/core/Difficulty').k('bossOrbs')
    local b = { kind = kind, t0 = o.orbT, x = floor(x), y = floor(y), seed = math.random(1, 9999), dens = dens,
                p1 = floor(p1 or 0), p2 = floor(p2 or 0), n = Barrage.times(num or 1, dens), gone = {} }
    o.orbs[#o.orbs + 1] = b
    return b
end
-- Se deshacen todas: tenues, y fuera
function Barrage.cut(o) for _, b in ipairs(o.orbs or {}) do b.cut = b.cut or o.orbT end end
function Barrage.step(o, dt)
    if #o.orbs == 0 then return end
    o.orbT = o.orbT + dt
    for i = #o.orbs, 1, -1 do
        local b = o.orbs[i]
        if o.orbT - b.t0 >= Barrage.life(b) then b.cut = b.cut or o.orbT end
        if b.cut and o.orbT - b.cut >= Barrage.FADE then table.remove(o.orbs, i) end
    end
end
-- La primera bala que toca la caja `box` ahora: el dibujo, su número y dónde está (lo pregunta Seen.by)
function Barrage.hit(o, box)
    local R = Barrage.R
    local x0, x1, y0, y1 = box.x, box.x + box.w, box.y, box.y + box.h
    for _, b in ipairs(o.orbs) do
        if not b.cut then
            local m = Barrage.fill(b, o.orbT - b.t0)
            for i = 1, m do
                local x, y = X[i], Y[i]
                if LIVE[i] and x > x0 - R and x < x1 + R and y > y0 - R and y < y1 + R then
                    local dx, dy = x - max(x0, min(x1, x)), y - max(y0, min(y1, y))
                    if dx * dx + dy * dy < R * R then return b, ID[i], x, y end
                end
            end
        end
    end
end

-- ── Red ───────────────────────────────────────────────────────────────────────
-- El reloj, cuántos dibujos, y de cada uno sus números y las balas rotas
function Barrage.pack(o, out)
    out[#out + 1] = floor(o.orbT * 100 + 0.5)
    out[#out + 1] = #o.orbs
    for _, b in ipairs(o.orbs) do
        for _, v in ipairs({ NUM[b.kind], floor(b.t0 * 100 + 0.5), b.x, b.y, b.seed, floor(b.dens * 100 + 0.5), b.p1, b.p2, b.n,
                             b.cut and floor(b.cut * 100 + 0.5) or -1 }) do out[#out + 1] = v end
        local at = #out + 1
        out[at] = 0
        for id in pairs(b.gone) do out[at] = out[at] + 1; out[#out + 1] = id end
    end
end
-- `i` = dónde empieza en las listas a (la de antes) y b (la de ahora); f = entre las dos
function Barrage.apply(o, a, b, i, f)
    local list, t = o.orbs, b[i]
    if type(t) ~= 'number' then for k = #list, 1, -1 do list[k] = nil end return end
    local was = type(a[i]) == 'number' and a[i] or t
    o.orbT = (was + (t - was) * (f or 1)) / 100
    local many = b[i + 1] or 0
    i = i + 2
    for k = 1, many do
        local e = list[k] or { gone = {} }
        list[k] = e
        e.kind, e.t0, e.x, e.y, e.seed, e.dens = Barrage.KINDS[b[i]], b[i + 1] / 100, b[i + 2], b[i + 3], b[i + 4], b[i + 5] / 100
        e.p1, e.p2, e.n, e.cut = b[i + 6], b[i + 7], b[i + 8], b[i + 9] >= 0 and b[i + 9] / 100 or nil
        for id in pairs(e.gone) do e.gone[id] = nil end
        local g = b[i + 10] or 0
        for q = 1, g do e.gone[b[i + 10 + q]] = true end
        i = i + 11 + g
    end
    for k = #list, many + 1, -1 do list[k] = nil end
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
-- `sheet` = { image, quads }: 1 tenue, 2-3 viva (late), 4 deshaciéndose; cuadros de `size` px, a escala s
function Barrage.draw(o, camX, camY, sheet, size, s)
    if not o.orbs or #o.orbs == 0 then return end
    local now = love.timer.getTime()
    local beat, h = floor(now * 7) % 2 + 2, size * s / 2
    local w1, h1 = WINDOW_W + h, WINDOW_H + h
    for _, b in ipairs(o.orbs) do
        local m = Barrage.fill(b, (b.cut or o.orbT) - b.t0)
        for i = 1, m do
            local x, y = X[i] - camX, Y[i] - camY
            if x > -h and x < w1 and y > -h and y < h1 then
                local q = b.cut and 4 or LIVE[i] and beat or 1
                love.graphics.setColor(1, 1, 1, q == 1 and 0.6 or b.cut and max(0, 1 - (o.orbT - b.cut) / Barrage.FADE) or 1)
                love.graphics.draw(sheet.image, sheet.quads[q], floor(x - h), floor(y - h), 0, s, s)
            end
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

return Barrage
