-- tools/tests/rhythm_duel — EL DUELO DE RITMO (src/ui/RhythmDuel.lua; assets/charts/groove.json), sin ventana:
--   chart      cada dificultad tiene notas en todo compás de bajo; Difícil y más, el mismo chart 1:1 ordenado; carriles válidos
--   facil      Fácil tiene menos notas que Normal y Normal menos que el 1:1; cada dificultad pide más precisión
--   perfecto   pulsar todas justo a tiempo: 100 %, noquea
--   nada       no pulsar nada: se vacía el medidor antes de acabar (hacia 1/3) y da fallo
--   margen     ±160 ms en todas las dificultades: justo dentro cuenta, justo fuera no
--   valor      cada valoración vale lo suyo en el medidor y en la precisión
--   vacio      pulsar sin nota cerca no castiga; con una cerca, medio fallo
--   rebote     la tecla que rebota justo tras acertar no castiga
--   aporrear   pulsar las cuatro sin parar nunca gana, en ninguna dificultad
--   aviso      TARDE / PRONTO en los MAL y FATAL; al acabar, el resultado con su precisión un rato a la vista
--   compas     el retardo medido adelanta la música y los pitidos de los niveles al compás (BeatClock), no su reloj
--   carriles   dónde va cada flecha, con el dedo y sin él
--   medio      la pulsación se juzga medio fotograma antes del reloj
--   pausa      con el menú de pausa abierto (online) las flechas no tocan notas
--   ultima     la última nota, pulsada tarde con el duelo ya en su final, cuenta
--   revive     muerto o reapareciendo al empezar: en cuanto vive, salen las notas y juega
--   sinchart   sin notas: acaba enseguida, sin castigo (nadie se queda esperando)
--   poses      el monstruo: acertar pone la pose de su flecha, dejarla pasar la de fallo; cada una se avisa (online:
--              rhythm_pose) y la de otro jugador se guarda (R.remotePose)
--   notas      las cuatro valoraciones (perfecto, bien, mal, fatal) y sus bordes (src/ui/RhythmJudge.lua)
--   entrada    la cola de pulsaciones (src/ui/RhythmInput.lua): cada tecla, botón y dedo cuenta; WASD; la palanca que tiembla
--   calibrar   el retardo medido con toques: constante, con despistes, adelantado, al azar (no vale), pocos (no vale)
--   logro      el logro duelo_ritmo (Rules.DUEL de precisión): se llega con ±45 ms de error, y no dejando pasar una de cada diez
--   jugadores  (informa) jugadores simulados con distinto error de tiempo: % que falla y % que noquea por dificultad
--   tools/tests/run.sh rhythm_duel   (CASE=nombre)
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
Sound = setmetatable({}, { __index = function() return function() end end })
local P = require 'src/network/Protocol'
Input = P.newInputStub()
local json = require 'libs/json'
local R = require 'src/ui/RhythmDuel'
local Entities = require 'src/world/entities/Entities'
local GC
for _, t in pairs({ require 'src/world/entities/types/bosses/groovecrab' }) do GC = t.class end
local fails = 0
local function check(case, ok, msg)
    print(('%-10s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end
local DT = 1 / 60
local BAR = 8 + 16                                    -- (compás 24: el comienzo de la B)
local function setup(diff, bar, bars)
    local d = { bar = bar or BAR, bars = bars or 8 }
    local boss = setmetatable({ songT = (d.bar - 1) * GC.BAR, props = {} }, { __index = GC })
    boss.duelInfo = function() return d end
    return boss, { bossZones = { { bosses = { boss } } }, difficulty = diff }
end
-- Una partida. pressFor(note) → cuándo se pulsa (nil: no se pulsa). → la partida
local function play(diff, pressFor, bar, bars)
    R.reset()
    local boss, level = setup(diff, bar, bars)
    local result
    local who = { alive = true }
    local c
    local presses
    local function step()
        boss.songT = boss.songT + DT
        R.update(DT, level, who, function(b, acc, failed) result = { acc = acc, failed = failed } end, function()
            c = R.current()
            if not presses then
                presses = {}
                for _, n in ipairs(c.notes) do
                    local t = pressFor(n)
                    if t then presses[#presses + 1] = { t, n.lane } end
                end
                table.sort(presses, function(a, b) return a[1] < b[1] end)
                presses.i = 1
            end
            while presses[presses.i] and presses[presses.i][1] <= c.clock do
                R.press(presses[presses.i][2])
                presses.i = presses.i + 1
            end
        end)
    end
    for _ = 1, 60 * 60 do
        step()
        if result then break end
    end
    return result, R.current()
end
local CASES = {}
function CASES.poses()
    R.reset()
    local boss, level = setup('normal')
    local who, sent = { alive = true }, {}
    local onPose = function(l, ok) sent[#sent + 1] = { l, ok } end
    boss.songT = boss.songT + GC.BAR                                    -- (ya en el duelo)
    R.update(DT, level, who, nil, function() end, onPose)
    local c = R.current()
    local n1 = c.notes[c.first]
    c.clock = n1.t
    R.press(n1.lane)
    local hitPose = c.pose and c.pose.lane == n1.lane and c.pose.ok
    -- la siguiente se deja pasar
    local n2 = c.notes[c.first + 1] or c.notes[c.first]
    for _ = 1, 600 do
        boss.songT = boss.songT + DT
        R.update(DT, level, who, nil, function() end, onPose)
        if c.misses > 0 then break end
    end
    local missPose = c.pose and c.pose.ok == false and c.pose.lane >= 1
    R.remotePose(42, 3, true)
    local rem = c.remote[42]
    check('poses', hitPose and missPose and #sent >= 2 and sent[1][2] == true and rem and rem.lane == 3 and rem.ok,
        ('acierto → pose %s=%s · fallo → pose de fallo=%s · avisos %d · otro jugador: carril %s'):format(n1.lane,
            tostring(hitPose), tostring(missPose), #sent, tostring(rem and rem.lane)))
end
function CASES.chart()
    local data = json.decode(love.filesystem.read('assets/charts/groove.json'))
    check('chart', data.bars == GC.INTRO_BARS + GC.LOOP, 'compases: ' .. data.bars)
    for name, c in pairs(data.charts) do
        local n, ok, bars = 0, true, 0
        for b, row in pairs(c) do
            bars = bars + 1
            local prev = -1
            for i = 1, #row, 2 do
                n = n + 1
                if row[i] <= prev or row[i] < 0 or row[i] > 15 or row[i + 1] < 0 or row[i + 1] > 3 then ok = false end
                prev = row[i]
            end
        end
        check('chart', ok and bars >= data.bars - 1, ('%s: %d notas en %d compases'):format(name, n, bars))
    end
end
function CASES.facil()
    local data = json.decode(love.filesystem.read('assets/charts/groove.json'))
    local function count(name) local n = 0; for _, r in pairs(data.charts[name]) do n = n + #r / 2 end; return n end
    check('facil', count('easy') < count('normal') and count('normal') < count('full'),
          ('fácil %d < normal %d < 1:1 %d'):format(count('easy'), count('normal'), count('full')))
    local D = GC.DUEL
    check('facil', D.easy.koAt < D.normal.koAt and D.normal.koAt < D.hard.koAt and D.hard.koAt < D.extreme.koAt
          and D.extreme.koAt < D.xtra.koAt and D.easy.scroll > D.xtra.scroll and D.hard.chart == 'full' and D.xtra.chart == 'full',
          'la precisión que pide y la velocidad suben con la dificultad; Difícil y más, 1:1')
end
function CASES.perfecto()
    for _, d in ipairs({ 'easy', 'normal', 'hard', 'extreme', 'xtra' }) do
        local r, c = play(d, function(n) return n.t end)
        check('perfecto', r and not r.failed and r.acc > 0.99 and c.ko, ('%s: %.0f %% de %d'):format(d, (r and r.acc or 0) * 100, c.n))
    end
end
function CASES.nada()
    for _, d in ipairs({ 'easy', 'xtra' }) do
        local r, c = play(d, function() return nil end)
        check('nada', r and r.failed and c.first < #c.notes * 0.5, ('%s: acaba en la nota %d de %d'):format(d, c.first, #c.notes))
    end
end
function CASES.margen()
    local J = require 'src/ui/RhythmJudge'
    for _, d in ipairs({ 'easy', 'normal', 'hard', 'extreme', 'xtra' }) do
        check('margen', GC.DUEL[d].window == J.WINDOW, ('%s: ±%.0f ms'):format(d, GC.DUEL[d].window * 1000))
    end
    -- una nota suelta (Fácil: separadas 400 ms o más), justo dentro y justo fuera
    for _, c in ipairs({ { 0.158, true }, { -0.158, true }, { 0.17, false }, { -0.17, false } }) do
        local r = R.build(GC, 'easy', BAR, 1)[1]
        local boss, level = setup('easy')
        R.reset(); R.update(DT, level, { alive = true }, nil, function() end)
        local n = R.current().notes[1]
        check('margen', r.t == n.t and R.press(n.lane, n.t + c[1]) == c[2], ('a %+.0f ms: %s'):format(c[1] * 1000, c[2] and 'cuenta' or 'no'))
    end
end
function CASES.revive()
    R.reset()
    local boss, level = setup('normal')
    local who = { alive = true, dying = true }
    R.update(DT, level, who, nil, function() end)
    local c = R.current()
    check('revive', c and not c.playing, 'muriendo al empezar: aún no juega')
    who.dying = false
    boss.songT = boss.songT + 3
    R.update(DT, level, who, nil, function() end)
    check('revive', c.playing and c.n < #c.notes, ('reaparece: juega las %d notas que faltan de %d'):format(c.n, #c.notes))
    local r
    for _ = 1, 60 * 30 do
        boss.songT = boss.songT + DT
        R.update(DT, level, who, function(b, a, f) r = { a, f } end, function()
            for i = c.first, math.min(c.first + 6, #c.notes) do
                local n = c.notes[i]
                if not n.judged and math.abs(n.t - c.clock) < 0.02 then R.press(n.lane) end
            end
        end)
        if r then break end
    end
    check('revive', r and not r[2] and r[1] > 0.9, ('y puede ganar: %.0f %%'):format((r and r[1] or 0) * 100))
end
function CASES.sinchart()
    R.reset()
    local boss, level = setup('normal')
    boss.DUEL = { normal = setmetatable({ chart = 'no_existe' }, { __index = GC.DUEL.normal }) }
    local r
    R.update(DT, level, { alive = true }, function(b, a, f) r = { a, f } end, function() end)
    check('sinchart', r and r[2] == false, 'acaba al momento, sin castigo')
end
-- Una partida parada en la nota i-ésima del Fácil (sueltas): → c, nota
local function at(i)
    R.reset()
    local boss, level = setup('easy')
    R.update(DT, level, { alive = true }, nil, function() end)
    local c = R.current()
    c.clock = c.notes[i].t
    return c, c.notes[i], boss, level
end
function CASES.vacio()
    local c, n = at(1)
    local m = c.meter
    R.press(1, n.t - 0.5)
    check('vacio', c.meter == m and c.strays == 0, 'pulsar sin ninguna nota cerca no castiga')
    R.press(n.lane % 4 + 1, n.t)
    check('vacio', math.abs(m - c.meter - c.lose / 2) < 1e-6 and c.strays == 1, 'pulsar otra flecha con una nota cerca: medio fallo')
end
function CASES.rebote()
    local c, n = at(1)
    R.press(n.lane, n.t); R.press(n.lane, n.t + 0.03)
    check('rebote', c.hits == 1 and c.strays == 0, 'la tecla que rebota a los 30 ms de acertar: gratis')
    R.press(n.lane, n.t + 0.1)
    check('rebote', c.strays == 1, 'otra a los 100 ms: medio fallo')
end
function CASES.valor()
    for _, d in ipairs({ 'easy', 'normal', 'hard', 'extreme', 'xtra' }) do
        local want = (d == 'easy' or d == 'normal') and 1 or 0.5      -- (el usuario: en Fácil y Normal un MAL cuenta entero)
        R.reset()
        local boss, level = setup(d)
        R.update(DT, level, { alive = true }, nil, function() end)
        local c = R.current()
        local n, m = c.notes[1], c.meter
        R.press(n.lane, n.t - 0.11)
        check('valor', c.score == want and math.abs(c.meter - (m + want * c.gain - (1 - want) * c.lose)) < 1e-6 and c.text == 'rhythm.bad',
            ('%s: un MAL vale %.1f'):format(d, c.score))
        n.judged, n.hit, c.score, c.hitAt = nil, nil, 0, {}
        R.press(n.lane, n.t - 0.15)
        check('valor', c.score == 0.25 and c.text == 'rhythm.awful', ('%s: un FATAL vale %.2f'):format(d, c.score))
    end
    local x, cx = play('xtra', function(n2) return n2.t + 0.06 end)
    check('valor', x.acc > 0.99 and cx.ko, ('Xtra, todas a +60 ms (BIEN): %.2f'):format(x.acc))
end
function CASES.medio()
    local I = require 'src/ui/RhythmInput'
    local c, n, boss, level = at(1)
    local dt = 1 / 30
    boss.songT = c.clock                                    -- (el reloj, justo en el sitio: sin suavizado de por medio)
    local press, seen = R.press, nil
    R.press = function(l, t) seen = { l, t }; return press(l, t) end
    I.clear(); I.key('left')
    boss.songT = boss.songT + dt
    R.update(dt, level, { alive = true })
    R.press = press
    check('medio', seen and seen[1] == 1 and math.abs(seen[2] - (c.clock - dt / 2)) < 0.002, 'se juzga medio fotograma antes del reloj')
end
function CASES.pausa()                       -- `blocked` = el menú de pausa abierto (el último argumento de R.update)
    local I = require 'src/ui/RhythmInput'
    local c, n, boss, level = at(1)
    local names = { 'left', 'down', 'up', 'right' }
    local function step(blocked) R.update(DT, level, { alive = true }, nil, nil, nil, blocked) end
    boss.songT = c.clock
    I.clear(); I.key(names[n.lane]); I.key(names[n.lane % 4 + 1])
    step(true)
    check('pausa', c.hits == 0 and c.strays == 0, 'con el menú de pausa abierto las flechas no tocan notas')
    I.key(names[n.lane])
    step(false)
    check('pausa', c.hits == 0 and c.strays == 0, 'la pulsación que cierra el menú, tampoco')
    I.key(names[n.lane]); step()
    check('pausa', c.hits == 1, 'y después, sí')
    -- salir de una partida online con el menú abierto y pelear en un jugador (R.update sin ese argumento)
    step(true)
    c, n, boss, level = at(1)
    boss.songT = c.clock
    step()
    I.key(names[n.lane]); step()
    check('pausa', c.hits == 1, 'el bloqueo no se queda puesto para la siguiente partida')
end
function CASES.ultima()
    R.reset()
    local boss, level = setup('easy')
    local result
    R.update(DT, level, { alive = true }, nil, function() end)
    local c = R.current()
    for i = 1, #c.notes - 1 do c.notes[i].judged = true end
    local n = c.notes[#c.notes]
    c.endT = n.t + 0.05                                     -- (el duelo acaba justo después de la última nota)
    c.first, c.clock, boss.songT = #c.notes, n.t, n.t
    for _ = 1, 30 do
        boss.songT = boss.songT + DT
        R.update(DT, level, { alive = true }, function(_, acc) result = acc end, function()
            if c.clock >= n.t + 0.12 and not n.judged then R.press(n.lane) end
        end)
    end
    check('ultima', c.hits == 1 and result ~= nil and c.misses == 0, 'la última, tarde y pasado el final: cuenta')
end
function CASES.aviso()                       -- hacia qué lado corregir, y el resultado a la vista al acabar
    for _, k in ipairs({ { 0.11, 'late' }, { -0.11, 'early' }, { 0.15, 'late' }, { 0.03, nil }, { -0.08, nil } }) do
        local c, n = at(1)
        R.press(n.lane, n.t + k[1])
        check('aviso', c.side == k[2], ('a %+.0f ms: %s'):format(k[1] * 1000, tostring(c.side)))
    end
    local r, c = play('normal', function(n) return n.t end)
    local res = R.result()
    check('aviso', res and res.acc == r.acc and res.msg == 'rhythm.ko', 'al acabar: el resultado con su precisión')
    for _ = 1, 30 do R.update(DT, { bossZones = {} }, nil) end
    check('aviso', R.current() == nil and R.result() ~= nil, 'sigue a la vista medio segundo después de quitarse el duelo')
    for _ = 1, 180 do R.update(DT, { bossZones = {} }, nil) end
    check('aviso', R.result() == nil, 'y luego se va')
end
function CASES.compas()                      -- el retardo medido adelanta la música y los pitidos, no el reloj del nivel
    local BC = require 'src/world/systems/BeatClock'
    local S = require 'src/core/Settings'
    local keep, realS = S.rhythmOffset, Sound
    local function run(ms)
        S.rhythmOffset = ms
        local syncs, beeps = {}, {}
        local lv = { beat = { t = 0, period = 4, base = 4, start = 'pink' }, bossZones = {}, canBreak = false }
        Sound = setmetatable({ syncMusic = function(_, t, tol) syncs[#syncs + 1] = { t - lv.beat.t, tol } end,
                               musicPosition = function() return 'level', 0 end,
                               play = function(id) beeps[#beeps + 1] = { id, lv.beat.t } end }, { __index = realS })
        local st = {}
        for _ = 1, 60 * 5 do BC.update(lv, DT); BC.audio(lv, st, DT) end
        Sound = realS
        return syncs, beeps, lv.beat.t
    end
    local s0, b0, t0 = run(0)
    check('compas', s0[1][1] == 0 and s0[1][2] == BC.SYNC_TOL and #b0 == 4 and math.abs(b0[4][2] - 4) < 0.02, 'sin retardo, como siempre')
    local s1, b1, t1 = run(200)
    check('compas', math.abs(s1[1][1] - 0.2) < 1e-6 and s1[1][2] < 0.01 and s1[2][2] == BC.SYNC_TOL, 'con 200 ms, la música va 200 ms por delante')
    check('compas', #b1 == 4 and math.abs(b1[4][2] - 3.8) < 0.02 and t1 == t0, 'y los pitidos; el reloj del nivel, igual')
    local s2, b2 = run(-100)
    check('compas', math.abs(s2[1][1] + 0.1) < 1e-6 and #b2 == 4 and math.abs(b2[4][2] - 4.1) < 0.02, 'con -100 ms, por detrás')
    S.rhythmOffset = keep
end
function CASES.carriles()
    local TC = require 'src/ui/TouchControls'
    local vis = TC.visible
    local ok, x0 = true, math.floor(WINDOW_W * 0.47) - 168
    TC.visible = function() return true end
    for l = 1, 4 do ok = ok and R.laneX(l) == math.floor(WINDOW_W * (l - 0.5) / 4) end
    check('carriles', ok, 'táctil: cada flecha en el centro de su cuarto de pantalla')
    TC.visible = function() return false end
    ok = true
    for l = 1, 4 do ok = ok and R.laneX(l) == x0 + (l - 1) * 84 + 42 end
    check('carriles', ok, 'teclado y mando: donde siempre')
    TC.visible = vis
end
function CASES.aporrear()                    -- pulsarlo todo sin parar nunca gana
    for _, d in ipairs({ 'easy', 'normal', 'hard', 'extreme', 'xtra' }) do
        local worst = 0
        local ko = false
        for _, hz in ipairs({ 3, 5, 8, 12 }) do
            R.reset()
            local boss, level = setup(d)
            local result, last = nil, -1
            for _ = 1, 60 * 60 do
                boss.songT = boss.songT + DT
                R.update(DT, level, { alive = true }, function(_, acc, failed) result = { acc = acc, failed = failed } end, function()
                    local k = math.floor(R.current().clock * hz)
                    if k ~= last then last = k; for l = 1, 4 do R.press(l) end end
                end)
                if result then break end
            end
            worst = math.max(worst, result and result.acc or 9); ko = ko or not result or R.current().ko
        end
        check('aporrear', not ko, ('%s, a 3, 5, 8 y 12 Hz: como mucho %.0f %%'):format(d, worst * 100))
    end
end
function CASES.notas()                       -- las cuatro valoraciones y sus bordes
    local J = require 'src/ui/RhythmJudge'
    local ok = true
    for _, c in ipairs({ { 0, 'perfect', 1 }, { 0.045, 'perfect', 1 }, { -0.046, 'good', 1 }, { 0.09, 'good', 1 },
                         { 0.091, 'bad', 0.5 }, { -0.135, 'bad', 0.5 }, { 0.136, 'awful', 0.25 }, { 0.16, 'awful', 0.25 } }) do
        local n, v = J.rate(c[1]); ok = ok and n == c[2] and v == c[3]
    end
    check('notas', ok and J.rate(0.161) == nil, 'perfecto / bien / mal / fatal / fuera')
end
function CASES.entrada()
    local I = require 'src/ui/RhythmInput'
    local pad = {}
    local isPad = Input.isPad
    Input.isPad = function(j) return j == pad end
    local function lanes() local s = ''; for _, p in ipairs(I.take()) do s = s .. p.lane end; return s end
    I.clear()
    I.key('left'); I.key('a'); I.key('d'); I.key('s'); I.key('w'); I.key('j')
    check('entrada', lanes() == '11423', 'dos teclas del mismo carril cuentan las dos; WASD bien; J no es nada')
    I.button(pad, 'a'); I.button(pad, 'b'); I.button(pad, 'x'); I.button(pad, 'y'); I.button({}, 'a')
    check('entrada', lanes() == '2413', 'botones por su posición; lo que no es un mando, nada')
    for _, v in ipairs({ 0.4, 0.55, 0.45, 0.52, 0.2, 0.6 }) do I.axis(pad, 'leftx', v) end
    check('entrada', lanes() == '44', 'palanca temblando junto al umbral: una pulsación por empujón')
    I.axis(pad, 'leftx', 0); I.axis(pad, 'leftx', 0.8); I.axis(pad, 'lefty', 0.6)
    check('entrada', lanes() == '4', 'palanca en diagonal: solo el lado que más se inclina')
    I.axis(pad, 'leftx', 0.2)
    check('entrada', lanes() == '2', 'y al rodarla hacia el otro, ese')
    I.axis(pad, 'leftx', 0); I.axis(pad, 'lefty', 0); I.clear()
    I.touch('a', WINDOW_W * 0.1, 50); I.touch('b', WINDOW_W * 0.1, 600); I.touch('c', WINDOW_W * 0.9, 300); I.touch('d', -20, 300)
    check('entrada', lanes() == '1141', 'cada dedo cuenta, en toda la altura; en la banda, el carril de su lado')
    local real, now = love.timer.getTime, 100
    love.timer.getTime = function() return now end
    I.key('left'); now = now + 0.05; I.key('up'); now = now + 0.07
    local got = I.take()
    love.timer.getTime = real
    check('entrada', #got == 1 and got[1].lane == 3 and math.abs(got[1].age - 0.07) < 1e-6, 'lo de hace más de 0,1 s se tira; lo demás dice su edad')
    Input.isPad = isPad
end
function CASES.calibrar()
    local J = require 'src/ui/RhythmJudge'
    math.randomseed(7)
    local function taps(n, off, noise)
        local t = {}
        for i = 1, n do t[i] = (i + 3) * 0.6 + off + (math.random() * 2 - 1) * noise end
        return t
    end
    local a = J.calibrate(taps(16, 0.085, 0.015), 0.6)
    check('calibrar', a and math.abs(a - 85) <= 10 and a == math.floor(a), 'tarde 85 ms → ' .. tostring(a))
    local t = taps(16, 0.085, 0.015); t[3] = t[3] + 0.25; t[9] = t[9] - 0.25
    a = J.calibrate(t, 0.6)
    check('calibrar', a and math.abs(a - 85) <= 10, 'con dos toques perdidos → ' .. tostring(a))
    a = J.calibrate(taps(16, -0.04, 0.015), 0.6)
    check('calibrar', a and math.abs(a + 40) <= 10, 'adelantado 40 ms → ' .. tostring(a))
    local v, why = J.calibrate(taps(16, 0.32, 0.01), 0.6)
    check('calibrar', v == nil and why == 'far', '320 ms (más de medio clic: no se sabe de qué lado): ' .. tostring(why or v))
    v, why = J.calibrate(taps(16, 0, 0.3), 0.6)
    check('calibrar', v == nil and why == 'uneven', 'al azar: ' .. tostring(why))
    v, why = J.calibrate(taps(8, 0, 0.01), 0.6)
    check('calibrar', v == nil and why == 'few', 'ocho toques: ' .. tostring(why))
end
local function gauss(s) return s * math.sqrt(-2 * math.log(1 - math.random())) * math.cos(2 * math.pi * math.random()) end
function CASES.jugadores()
    math.randomseed(1101)
    print('jugador con error de tiempo (ms) y notas que se le escapan: % falla / % noquea, 40 duelos de 8 compases')
    local players = { { 30, 0.01 }, { 50, 0.03 }, { 70, 0.06 }, { 100, 0.12 }, { 140, 0.25 } }
    for _, d in ipairs({ 'easy', 'normal', 'hard', 'extreme', 'xtra' }) do
        local row = {}
        for _, p in ipairs(players) do
            local F, K = 0, 0
            for i = 1, 40 do
                local bar = ({ 8, 24, 40, 48, 56, 72 })[i % 6 + 1]
                local r, c = play(d, function(n) if math.random() < p[2] then return nil end; return n.t + gauss(p[1] / 1000) end, bar)
                if r and r.failed then F = F + 1 elseif c.ko then K = K + 1 end
            end
            row[#row + 1] = ('%3dms %3d/%3d'):format(p[1], F * 100 / 40, K * 100 / 40)
        end
        print(('  %-8s %s'):format(d, table.concat(row, '   ')))
    end
end
-- El logro «Ritmo en las antenas» (duelo_ritmo): quien falla el tiempo en ±45 ms llega a su nota en todas las dificultades;
-- quien deja pasar una de cada diez, no
function CASES.logro()
    local need = require('src/achievements/Rules').DUEL
    math.randomseed(45)
    for _, d in ipairs({ 'easy', 'normal', 'hard', 'extreme', 'xtra' }) do
        local low, high = 1, 0
        for _, bar in ipairs({ 8, 24, 40, 48, 56, 72 }) do
            low = math.min(low, (play(d, function(n) return n.t + (math.random() * 2 - 1) * 0.045 end, bar) or { acc = 0 }).acc)
            local i = 0
            high = math.max(high, (play(d, function(n) i = i + 1; if i % 10 ~= 5 then return n.t end end, bar) or { acc = 1 }).acc)
        end
        check('logro', low >= need and high < need, ('%s: a ±45 ms, %.3f la peor de seis; con una de cada diez perdida, %.3f la mejor (hace falta %.2f)'):format(d, low, high, need))
    end
end
-- SHOT=1: el duelo dibujado de verdad, en una imagen
function CASES.shot()
    FONT_MED = love.graphics.newFont('assets/fonts/PressStart2P.ttf', 16)
    WINDOW_W, WINDOW_H = 1280, 720
    package.loaded['src/core/Lang'].set('es')
    local boss, level = setup('hard', 48)
    R.reset()
    local who = { alive = true }
    boss.songT = 48 * GC.BAR + 2
    R.update(DT, level, who, nil, function() end)
    local c = R.current()
    c.clock = boss.songT; c.lit[3] = 0.1; c.hit[3] = 0.1; c.text, c.textT = 'rhythm.perfect', 0.5; c.meter = 72
    for _, touch in ipairs({ false, true }) do
        require('src/ui/TouchControls').visible = function() return touch end
        local cv = love.graphics.newCanvas(1280, 720)
        love.graphics.setCanvas(cv)
        love.graphics.clear(0.35, 0.5, 0.7, 1)
        R.drawDim()
        c.side = 'late'; c.text = 'rhythm.bad'
        R.draw({ { me = true }, { id = 2, color = { 1, 0.3, 0.3 } }, { id = 3, color = { 0.3, 1, 0.4 } } })
        if touch then Input.isMobile = true; require('src/ui/CornerButtons').drawPause() end
        love.graphics.setCanvas()
        cv:newImageData():encode('png', touch and 'duelo_tactil.png' or 'duelo.png')
    end
    print('imágenes en ' .. love.filesystem.getSaveDirectory() .. ': duelo.png y duelo_tactil.png')
end
function love.load()
    if os.getenv('SHOT') then CASES.shot(); love.event.quit(0); return end
    local only = os.getenv('CASE')
    for _, name in ipairs({ 'chart', 'facil', 'perfecto', 'nada', 'margen', 'valor', 'vacio', 'rebote', 'aporrear', 'aviso', 'compas', 'carriles', 'medio', 'pausa', 'ultima', 'revive', 'sinchart', 'poses', 'notas', 'entrada', 'calibrar', 'logro', 'jugadores' }) do
        if not only or only == name then CASES[name]() end
    end
    print(fails == 0 and 'RESULTADO: OK' or ('RESULTADO: ' .. fails .. ' FALLOS'))
    love.event.quit(fails == 0 and 0 or 1)
end
