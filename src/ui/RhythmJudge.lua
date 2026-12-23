-- src/ui/RhythmJudge.lua
-- Las CUENTAS del duelo de ritmo (src/ui/RhythmDuel.lua) y de su calibración (src/states/menu/RhythmCalibrateState.lua):
-- valoraciones, reloj que sigue a la música y retardo medido. Funciones puras: sin gráficos, entrada ni sonido.
--
-- CRÉDITO: el margen de ±160 ms, los cortes de las valoraciones (45 / 90 / 135 / 160 ms) y la idea de la cola de pulsaciones
-- se basan en Friday Night Funkin' (https://github.com/FunkinCrew/Funkin), Copyright 2020-2026 The Funkin' Crew Inc.,
-- Apache License 2.0: reescrito en Lua y modificado. Licencia: assets/legal/THIRD_PARTY_LICENSES.txt
local J = {}

J.WINDOW = 0.16                                 -- s a cada lado de la nota
local EPS = 1e-9
-- { hasta (s), nombre (texto rhythm.<nombre>), lo que vale: 1 = una nota entera }
local RATES = { { 0.045, 'perfect', 1 }, { 0.09, 'good', 1 }, { 0.135, 'bad', 0.5 }, { J.WINDOW, 'awful', 0.25 } }

-- El error de una pulsación (s, da igual el signo) → valoración, valor; nil si está fuera del margen
function J.rate(err)
    local e = math.abs(err) - EPS
    for _, r in ipairs(RATES) do
        if e <= r[1] then return r[2], r[3] end
    end
end

-- El reloj avanza dt y se acerca a `target` (lo que dice la música, que da saltos); si se aleja mucho, va directo
function J.follow(clock, target, dt)
    clock = clock + dt
    if math.abs(target - clock) > 0.25 then return target end
    return clock + (target - clock) * math.min(1, dt * 8)
end

local function median(t)
    table.sort(t)
    local n = #t
    return n % 2 == 1 and t[(n + 1) / 2] or (t[n / 2] + t[n / 2 + 1]) / 2
end
J.MIN_TAPS, J.MAX_SPREAD, J.MAX_DELAY = 12, 0.04, 0.25

-- CALIBRAR: `taps` = momentos (s de la pista) en que se tocó, con un clic cada `beat` s → el retardo en ms enteros
-- (Settings.rhythmOffset: + = se oye o se pulsa tarde); o nil y por qué: 'few' (pocos toques), 'uneven' (muy irregulares), 'far'
-- (cerca de medio clic no se sabe si es tarde o pronto: 320 ms tarde se guardaría como 280 pronto).
-- Con la mediana, un par de toques perdidos no lo mueven
function J.calibrate(taps, beat)
    if #taps < J.MIN_TAPS then return nil, 'few' end
    local errs, devs = {}, {}
    for i, t in ipairs(taps) do errs[i] = t - math.floor(t / beat + 0.5) * beat end
    local m = median(errs)
    for i, e in ipairs(errs) do devs[i] = math.abs(e - m) end
    if median(devs) > J.MAX_SPREAD then return nil, 'uneven' end
    if math.abs(m) > J.MAX_DELAY then return nil, 'far' end
    return math.floor(m * 1000 + 0.5)
end

return J
