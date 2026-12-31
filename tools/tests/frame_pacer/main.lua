-- tools/tests/frame_pacer — LOS 60 FOTOGRAMAS FIJOS DE LAS CONSOLAS (src/core/FramePacer.lua; docs/testing/performance.md
-- § The 60 fps pacer), con un reloj y una pantalla DE MENTIRA: cada caso es una consola (lo que tarda un fotograma, qué
-- hace su vsync) y se mira cada cuánto empieza un fotograma y qué dt recibe el juego.
--   suelto       el vsync no sujeta y sobra tiempo (la Switch 2 a 60-80): 60 exactos, todos iguales
--   vsync        una pantalla de 60 Hz que sí espera: el limitador no añade ninguna espera
--   vsync5994    …de 59,94 Hz: tampoco; el dt no da saltos y el juego no se atrasa respecto al reloj
--   baile        el reloj baila ±1 ms: el dt, casi siempre 1/60 justo, y la suma, la del reloj
--   lento        25 ms por fotograma: ni una espera de más, el dt es el de verdad
--   casi         18 ms siempre (55 FPS): redondeado a 1/60 el juego iría cada vez más atrasado; no se atrasa
--   panel120     una pantalla de 120 Hz (cada fotograma, dos refrescos): 60 iguales, no 120 ni 60-80
--   tiron        uno de 40 ms entre muchos buenos: el siguiente sale a su hora y no se recupera a la carrera
--   colchon      una pantalla de 60 Hz con tres imágenes en cola y un pico de 24 ms cada 20 fotogramas: ni un refresco repetido y el
--                paso siempre 1/60; empezando la rejilla de nuevo tras cada pico (como antes de 0.6.91) se repetían
--   sueño        la consola se durmió 10 s: el dt llega entero (game.lua lo recorta) y se sigue a 60
--   bucle        love.run de verdad (un sleep de milisegundos enteros, como el de LÖVE): eventos, update, dibujo, salir
--   aparatos     en PC y Android no se instala; en consola sí
--   monitor      el monitor en red (src/ui/PerfNet.lua): contesta solo a quien dice «hola», y apagado no hay puerto
--   registro     el registro del medidor (src/ui/PerfLog.lua): una línea por nivel, sin contar la carga ni la pausa, y no crece sin fin
--
--   tools/tests/run.sh frame_pacer
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
local FP = require 'src/core/FramePacer'
local STEP = FP.STEP
local fails = 0
local function check(case, ok, msg)
    print(('%-12s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

local t = 0
local real = { getTime = love.timer.getTime, sleep = love.timer.sleep }
local slept = 0
local function fakeClock()
    t, slept = 50, 0
    love.timer.getTime = function() t = t + 2e-6; return t end
    love.timer.sleep = function(s) local w = math.floor(s * 1000) / 1000; if w == 0 then w = 2e-5 end; t = t + w; slept = slept + w end
end
local function realClock() love.timer.getTime, love.timer.sleep = real.getTime, real.sleep end

-- n fotogramas: work(i) = segundos de trabajo; hz = los de la pantalla (nil: el vsync no espera) → huecos, dts
local function play(n, work, hz)
    fakeClock()
    local gaps, dts, due, carry, last = {}, {}, nil, 0, nil
    local start
    for i = 1, n do
        local now = love.timer.getTime()
        if last then
            local dt
            dt, carry = FP.step(now - last, carry)
            gaps[#gaps + 1], dts[#dts + 1] = now - last, dt
        else start = now end
        last = now
        t = t + work(i)
        if hz then t = 50 + (math.floor((t - 50) * hz) + 1) / hz end
        local w
        w, due = FP.plan(love.timer.getTime(), due)
        if w then FP.wait(w) end
        due = due + STEP
    end
    realClock()
    local sum, lo, hi, gsum, glo, ghi = 0, 9, 0, 0, 9, 0
    for i = 3, #dts do
        sum, lo, hi = sum + dts[i], math.min(lo, dts[i]), math.max(hi, dts[i])
        gsum, glo, ghi = gsum + gaps[i], math.min(glo, gaps[i]), math.max(ghi, gaps[i])
    end
    return { dts = dts, gaps = gaps, lo = lo, hi = hi, glo = glo, ghi = ghi, drift = gsum - sum, fps = (#dts - 2) / gsum }
end
local function ms(x) return ('%.2f'):format(x * 1000) end

local cases = {}
function cases.suelto()
    math.randomseed(3)
    local r = play(1200, function() return 0.009 + math.random() * 0.006 end)
    check('suelto', math.abs(r.fps - 60) < 0.05 and r.ghi - r.glo < 0.0004, ('%.2f FPS, entre %s y %s ms por fotograma'):format(r.fps, ms(r.glo), ms(r.ghi)))
    check('suelto', r.lo == r.hi and r.lo == STEP, ('dt siempre %s ms'):format(ms(r.hi)))
end
function cases.vsync()
    local r = play(1200, function() return 0.010 end, 60)
    check('vsync', slept < 0.05 and math.abs(r.fps - 60) < 0.05, ('%.2f FPS, %.0f ms de espera añadida en 20 s'):format(r.fps, slept * 1000))
end
function cases.vsync5994()
    local r = play(6000, function() return 0.010 end, 59.94)
    check('vsync5994', slept < 0.05 and math.abs(r.fps - 59.94) < 0.05, ('%.2f FPS, %.0f ms de espera añadida'):format(r.fps, slept * 1000))
    check('vsync5994', r.hi - r.lo < 0.0005 and math.abs(r.drift) < 0.004, ('dt de %s a %s ms; tras 100 s, %s ms de diferencia con el reloj'):format(ms(r.lo), ms(r.hi), ms(r.drift)))
end
function cases.baile()
    math.randomseed(5)
    local carry, sum, all, exact = 0, 0, 0, 0
    local prev = 0
    for i = 1, 6000 do
        local at = i * STEP + (math.random() - 0.5) * 0.002
        local dt
        dt, carry = FP.step(at - prev, carry)
        sum, all, prev = sum + dt, at, at
        if dt == STEP then exact = exact + 1 end
    end
    check('baile', exact == 6000 and math.abs(all - sum) < 0.004, ('%d de 6000 justos; %s ms de diferencia'):format(exact, ms(all - sum)))
end
function cases.lento()
    local r = play(400, function() return 0.021 end)
    check('lento', slept == 0 and math.abs(r.lo - 0.021) < 0.0002 and math.abs(r.drift) < 0.004, ('sin esperas (%s ms), dt %s-%s ms'):format(ms(slept), ms(r.lo), ms(r.hi)))
end
function cases.casi()
    local r = play(3000, function() return 0.018 end)
    check('casi', math.abs(r.drift) < 0.008, ('%.1f FPS; tras 54 s, %s ms de diferencia con el reloj; dt %s-%s ms'):format(r.fps, ms(r.drift), ms(r.lo), ms(r.hi)))
end
function cases.panel120()
    local r = play(1200, function() return 0.009 end, 120)
    check('panel120', math.abs(r.fps - 60) < 0.1 and r.lo == STEP and r.hi == STEP and r.ghi - r.glo < 0.001, ('%.2f FPS, entre %s y %s ms'):format(r.fps, ms(r.glo), ms(r.ghi)))
end
function cases.tiron()
    local r = play(300, function(i) return i == 150 and 0.040 or 0.010 end)
    local short = 0
    for i = 3, #r.gaps do if r.gaps[i] < STEP - 0.0009 then short = short + 1 end end
    check('tiron', short == 0 and math.abs(r.gaps[150] - 0.040) < 0.0003, ('el tirón dura %s ms y %d fotogramas salen corriendo detrás'):format(ms(r.gaps[150]), short))
    check('tiron', math.abs(r.drift) < 0.004, ('%s ms de diferencia con el reloj'):format(ms(r.drift)))
end
-- La pantalla de verdad: cada refresco enseña la imagen más vieja de la cola; con la cola llena, `present` espera a uno
local function queued(n, work, plan, rate)
    fakeClock()
    local V, due, carry, last = 1 / rate, nil, 0, nil
    local nextV, queue, rep, seen, odd = t + V, 0, 0, false, 0
    local function until_(x)
        while nextV <= x do
            if queue > 0 then queue = queue - 1; seen = true elseif seen then rep = rep + 1 end
            nextV = nextV + V
        end
    end
    for i = 1, n do
        local now = love.timer.getTime()
        if last then
            local dt
            dt, carry = FP.step(now - last, carry)
            if i > 10 and math.abs(dt - STEP) > 0.0004 then odd = odd + 1 end
        end
        last = now
        t = t + work(i)
        until_(t)
        if queue >= 2 then t = nextV; until_(t) end
        queue = queue + 1
        local w
        w, due = plan(love.timer.getTime(), due)
        if w then FP.wait(w); until_(t) end
        due = due + STEP
    end
    realClock()
    return rep, odd
end
-- (59,94 Hz: el resto de cada fotograma se junta con lo prestado y de vez en cuando un paso sale distinto; 10 de 3000)
function cases.colchon()
    local function work(i) return i % 20 == 0 and 0.024 or 0.0135 end
    local function old(now, due)
        if not due then return nil, now end
        local left = due - now
        if left <= 0.0008 or left > STEP * 2 then return nil, now end
        return due, due
    end
    for _, hz in ipairs({ 60, 59.94 }) do
        local rep, odd = queued(3000, work, FP.plan, hz)
        local was = queued(3000, work, old, hz)
        check('colchon', rep <= 2 and odd <= 10 and was > 20, ('%s Hz: %d refrescos repetidos de 3000 (como antes: %d), %d pasos distintos de 1/60'):format(hz, rep, was, odd))
    end
end
cases['sueño'] = function()
    local r = play(300, function(i) return i == 150 and 10 or 0.010 end)
    check('sueño', r.hi > 9.9 and r.dts[152] == STEP, ('dt %.1f s y luego %s ms'):format(r.hi, ms(r.dts[152])))
end
function cases.bucle()
    local keep = { run = love.run, load = love.load, update = love.update, draw = love.draw, poll = love.event.poll, step = love.timer.step }
    fakeClock()
    local last = t
    love.timer.step = function() local d = t - last; last = t; return d end
    local log, quit = { u = 0, d = 0, k = 0, dt = 0 }, false
    love.load = function() log.load = true end
    love.update = function(dt) log.u = log.u + 1; if log.u > 2 then log.dt = math.max(log.dt, math.abs(dt - STEP)) end; t = t + 0.004 end
    love.draw = function() log.d = log.d + 1; t = t + 0.004 end
    love.handlers.fm_prueba = function(v) log.k = log.k + v end
    love.event.poll = function()
        local sent = false
        return function()
            if sent then return nil end
            sent = true
            if quit then return 'quit', 7 end
            return 'fm_prueba', 1
        end
    end
    local getenv = os.getenv
    os.getenv = function(n) if n == 'FM_PACER' then return '1' end; return getenv(n) end
    FP.install()
    os.getenv = getenv
    local loop = love.run()
    local t0, out = t, nil
    for _ = 1, 600 do out = loop() end
    local span = t - t0
    quit = true
    local code = loop()
    love.run, love.load, love.update, love.draw, love.event.poll, love.timer.step = keep.run, keep.load, keep.update, keep.draw, keep.poll, keep.step
    love.handlers.fm_prueba = nil
    realClock()
    check('bucle', log.load and log.u == 600 and log.d == 600 and log.k == 600 and out == nil, ('%d updates, %d dibujos, %d eventos'):format(log.u, log.d, log.k))
    check('bucle', math.abs(span - 10) < 0.03 and log.dt < 0.0003, ('600 fotogramas en %.3f s'):format(span))
    check('bucle', code == 7, 'quit sale con su código')
end
function cases.aparatos()
    local getOS, run, getenv = love.system.getOS, love.run, os.getenv
    os.getenv = function(n) if n == 'FM_PACER' then return nil end; return getenv(n) end
    local got = {}
    for _, s in ipairs({ 'Linux', 'Windows', 'OS X', 'Android', 'NX' }) do
        love.system.getOS = function() return s end
        FP.on, love.run = false, run
        FP.install()
        got[#got + 1] = s .. '=' .. tostring(FP.on)
        if FP.on ~= (love.run ~= run) then got[#got + 1] = '¡MAL!' end
    end
    love.system.getOS, love.run, os.getenv = getOS, run, getenv
    local line = table.concat(got, ' ')
    check('aparatos', line == 'Linux=false Windows=false OS X=false Android=false NX=true', line)
end

function cases.registro()
    local PL = require 'src/ui/PerfLog'
    love.filesystem.remove(PL.FILE)
    local lv = { level = {}, player = { x = 640 }, levelPath = 'assets/levels/prueba.json' }
    local pause = {}
    gStateMachine = { stack = { lv }, _top = function(s) return s.stack[#s.stack] end }
    TILE_PX = TILE_PX or 64
    local function half(fps, worst) PL.sample({ t = 0.5, frames = fps / 2, late = fps < 60 and 3 or 0, worst = worst, upd = 4, updMax = 6, dr = 5, drMax = 7 }) end
    half(10, 900); half(10, 900)                    -- (la carga: no cuenta)
    for _ = 1, 8 do half(60, 17) end
    gStateMachine.stack[2] = pause; half(20, 300); gStateMachine.stack[2] = nil
    lv.player.x = 64 * 20 + 5; half(50, 41)
    check('registro', not love.filesystem.getInfo(PL.FILE), 'nada escrito mientras se juega')
    gStateMachine.stack[1] = pause; half(60, 17)
    local s = love.filesystem.read(PL.FILE) or ''
    check('registro', s:find('prueba: ', 1, true) and s:find('peor 50.0 (a los', 1, true) and s:find('columna 21', 1, true) and s:find('lentos 1 de 9', 1, true)
        and s:find('tarde 3', 1, true) and s:find('fotograma 41.0', 1, true) and select(2, s:gsub('\n', '')) == 1, s:gsub('\n', ''))
    love.filesystem.write(PL.FILE, ('x'):rep(99) .. ('\n' .. ('y'):rep(99)):rep(PL.MAX / 90))
    gStateMachine.stack[1] = lv; for _ = 1, 5 do half(60, 17) end; PL.flush()
    s = love.filesystem.read(PL.FILE)
    check('registro', #s < PL.MAX and s:find('prueba: ', 1, true) and s:sub(1, 1) == 'y', ('recortado a %d KB'):format(#s / 1024))
    love.filesystem.remove(PL.FILE)
    gStateMachine = nil
end

function cases.monitor()
    local PN, socket, json = require 'src/ui/PerfNet', require 'socket', require 'libs/json'
    PN.PORT = 17991
    local made = 0
    local function data() made = made + 1; return { fps = 59.9, level = 'prueba' } end
    local a, b = socket.udp(), socket.udp()
    a:settimeout(0.3); b:settimeout(0.3)
    a:setpeername('127.0.0.1', PN.PORT); b:setpeername('127.0.0.1', PN.PORT)
    PN.step(data)
    check('monitor', made == 0, 'nadie pregunta: ni se preparan los datos')
    a:send('hola'); b:send('apaga'); love.timer.sleep(0.05)
    PN.step(data)
    local ra, rb = a:receive(), b:receive()
    local ok, d = pcall(json.decode, ra or '')
    check('monitor', ok and d.fps == 59.9 and d.level == 'prueba' and rb == nil, ('a «hola»: %s; a otra cosa: %s'):format(tostring(ra), tostring(rb)))
    PN.stop()
    local free = socket.udp()
    check('monitor', free:setsockname('*', PN.PORT) == 1, 'apagado: el puerto queda libre')
    free:close(); a:close(); b:close()
end

function love.load()
    for _, n in ipairs({ 'suelto', 'vsync', 'vsync5994', 'baile', 'lento', 'casi', 'panel120', 'tiron', 'colchon', 'sueño', 'bucle', 'aparatos', 'registro', 'monitor' }) do
        local ok, err = pcall(cases[n])
        if not ok then realClock(); check(n, false, 'ERROR: ' .. tostring(err)) end
    end
    print(fails == 0 and 'TODO OK' or (fails .. ' FALLOS'))
    love.event.quit(fails == 0 and 0 or 1)
end
