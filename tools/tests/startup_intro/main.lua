-- tools/tests/startup_intro — la PANTALLA DE INICIO (src/states/menu/StartupState.lua, 0.6.0) con el juego real:
--  1. el arranque pasa por `update` y de ahí a `startup`; con `nointro.flag`, directo al título y con la precarga
--     hecha de una vez (Preload.runAll: no quedan shaders sin compilar);
--  2. los archivos (letras, barra, destello, cielo, estrellas; la melodía dura hasta el acorde y un segundo más);
--  3. LA CARGA: termina sin fallos, la barra nunca retrocede, nunca se llena antes de T_MINLOAD; ningún paso de carga
--     se come más de MAX_FRAME_MS en un fotograma;
--  4. NADA SE CORTA NI DESAPARECE A LA VISTA (el usuario, 2026-12-22), en 4 tamaños de pantalla (16:9, panorámica de
--     móvil, 4:3 y 1080p): fotograma a fotograma, lo que aparece o desaparece de la escena lo hace FUERA de la
--     ventana, y lo que se ve en dos fotogramas seguidos no salta más de MAX_JUMP px lógicos;
--  5. el monstruo lleva OJOS en cada pose que usa (los de su sprite o los de quita y pon de las poses de acción);
--  6. al acabar la entrada: las seis letras en su sitio, el monstruo de pie a la vista; la melodía suena UNA vez, al
--     aterrizar la primera letra, y cada sonido de la entrada una vez;
--  7. capturas a pasos fijos: negro → cargando (el nombre y la barra) → letras fuera (menos nombre) → entero → negro;
--  8. SALTAR: pulsar cargando no se salta la carga (al acabar, funde a negro sin la entrada); pulsar en la entrada
--     funde a negro en T_SKIP y corta la melodía.
-- Capturas: <save>/startup_<n>.png          tools/tests/run.sh startup_intro
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
love.filesystem.load('game_main.lua')()
local gameLoad, gameDraw = love.load, love.draw

local MAX_FRAME_MS = 60          -- (un PC con JIT: el paso más largo de la carga; en la Switch hay que medirlo allí)
local MAX_JUMP = 40              -- px lógicos por fotograma a la vista (lo más rápido: la letra que cae, ~25)
local fails = 0
local function check(name, ok, msg)
    print(('%-10s %s  %s'):format(name, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end
local S, state, realInput
local plays, stops, phase, want = 0, 0, 'load', nil
local got, cues = {}, {}
local sheetR, sheetN

function love.load(a)
    -- (en FRÍO, como el primer arranque tras una actualización: sin las fichas de Juego Libre guardadas)
    love.filesystem.remove('freeplay_cards.dat')
    love.filesystem.write('nointro.flag', '')
    gameLoad(a)
    check('sin logo', gStateMachine:_top().after == 'title' and #require('src/fx/Shaders').pending() == 0,
          ('con nointro.flag pasa a: %s; shaders sin compilar: %d'):format(tostring(gStateMachine:_top().after), #require('src/fx/Shaders').pending()))
    love.filesystem.remove('nointro.flag')
    gameLoad(a)
    for _, cb in ipairs({ 'mousemoved', 'mousepressed', 'mousereleased', 'wheelmoved', 'touchpressed', 'touchmoved', 'touchreleased', 'focus' }) do love[cb] = function() end end
    love.audio.setVolume(0)
    realInput = Input
    S = require 'src/states/menu/StartupState'
    check('arranque', gStateMachine:_top().after == 'startup', 'el estado de actualización pasa después a: ' .. tostring(gStateMachine:_top().after))
    local n = 0
    for _, k in ipairs({ 'letters', 'bar', 'sparkle', 'sky', 'stars' }) do if love.filesystem.getInfo('assets/startup/' .. k .. '.png') then n = n + 1 end end
    local src = love.audio.newSource('assets/sounds/jingles/startup.wav', 'static')
    check('archivos', n == 5 and src:getDuration() >= (S.R.CHORD - S.R.L0) + 1.0, ('imágenes %d/5; melodía de %.2f s'):format(n, src:getDuration()))
    local pt, st, pl = Sound.playTracked, Sound.stopTracked, Sound.play
    Sound.playTracked = function(name, ...) if name == 'startup' then plays = plays + 1; got.playAt = state and state:revealT() end; return pt(name, ...) end
    Sound.stopTracked = function(name, ...) if name == 'startup' then stops = stops + 1 end; return st(name, ...) end
    Sound.play = function(name, ...) if state and state.revealAt then cues[name] = (cues[name] or 0) + 1 end; return pl(name, ...) end
    gStateMachine:change('startup')
    state = gStateMachine:_top()
end

-- cuánto NOMBRE hay en la franja central (píxeles claros) y cómo de claro es el cielo arriba en el centro
local function look(img)
    local w, h = img:getDimensions()
    local ink, n = 0, 0
    for y = math.floor(h * 0.3), math.floor(h * 0.55), 3 do
        for x = math.floor(w * 0.2), math.floor(w * 0.8), 3 do
            local r, g, b = img:getPixel(x, y)
            n = n + 1
            if r + g + b > 1.4 then ink = ink + 1 end
        end
    end
    local r, g, b = img:getPixel(math.floor(w / 2), math.floor(h * 0.03))
    return ink / n, (r + g + b) / 3
end

-- ── 4. continuidad: la escena en cada fotograma de la entrada, en varias pantallas ───────────────────────────────
local function continuity()
    local sizes = { { 1280, 720 }, { 2400, 1080 }, { 1024, 768 }, { 1920, 1080 } }
    local bad, worst = {}, 0
    for _, wh in ipairs(sizes) do
        local fit = S.fit(wh[1], wh[2])
        local function vis(b) return b[3] > fit.left and b[1] < fit.right and b[4] > fit.top and b[2] < fit.bottom end
        local prev = {}
        for f = 0, math.floor((S.R.END + 0.2) * 60) do
            local r = f / 60
            local now = {}
            local from, replaced = {}, {}
            for _, it in ipairs(S.scene(r, 1, fit)) do
                if it.box then now[it.id] = it.box; from[it.id] = it.from end
                if it.from then replaced[it.from] = true end
            end
            for id, b in pairs(now) do
                local p = prev[id]
                -- (lo que SUSTITUYE a otra cosa en su sitio — las dos mitades de la barra rota — sale de donde estaba
                --  ella: su caja tiene que estar dentro de la de antes, a 2 px)
                if not p and from[id] and prev[from[id]] then
                    local q = prev[from[id]]
                    local cx, cy = (b[1] + b[3]) / 2, (b[2] + b[4]) / 2
                    if cx < q[1] - 2 or cx > q[3] + 2 or cy < q[2] - 2 or cy > q[4] + 2 then bad[#bad + 1] = ('%s no sale de %s'):format(id, from[id]) end
                elseif not p and f > 0 and vis(b) then bad[#bad + 1] = ('%dx%d r=%.2f %s aparece a la vista'):format(wh[1], wh[2], r, id) end
                if p and vis(p) and vis(b) then
                    local j = math.max(math.abs((b[1] + b[3]) - (p[1] + p[3])), math.abs((b[2] + b[4]) - (p[2] + p[4]))) / 2
                    worst = math.max(worst, j)
                    if j > MAX_JUMP then bad[#bad + 1] = ('%dx%d r=%.2f %s salta %.0f px a la vista'):format(wh[1], wh[2], r, id, j) end
                end
            end
            for id, p in pairs(prev) do
                if not now[id] and vis(p) and not id:match('^S') and not replaced[id] then bad[#bad + 1] = ('%dx%d r=%.2f %s desaparece a la vista'):format(wh[1], wh[2], r, id) end
            end
            prev = now
        end
        -- al final: las 6 letras en su sitio y el monstruo a la vista
        local last = S.scene(S.R.END, 1, fit)
        for _, it in ipairs(last) do
            if it.k == 'L' and (it.sx ~= 1 or it.sy ~= 1) then bad[#bad + 1] = it.id .. ' no acaba en su sitio' end
            if it.k == 'M' and not vis(it.box) then bad[#bad + 1] = 'el monstruo acaba fuera de la vista' end
        end
    end
    -- (los destellos — S — se encienden y se apagan en su sitio, como estrellas: se pasa por los tamaños 1, 2, 3, 2, 1, 0)
    check('a la vista', #bad == 0, ('4 pantallas, %d fotogramas cada una; salto máximo a la vista %.0f px lógicos (≤ %d)%s'):format(
        math.floor((S.R.END + 0.2) * 60) + 1, worst, MAX_JUMP, #bad > 0 and (' · ' .. table.concat(bad, ' · ', 1, math.min(#bad, 6))) or ''))
end

-- ── 5. ojos en cada pose ─────────────────────────────────────────────────────
local function eyes()
    local PS = require 'src/player/PlayerSprite'
    local poses, missing = {}, {}
    for f = 0, math.floor(S.R.END * 60) do
        for _, it in ipairs(S.scene(f / 60, 1, S.fit(1280, 720))) do if it.k == 'M' then poses[it.pose] = true end end
    end
    local n = 0
    for p in pairs(poses) do
        n = n + 1
        local c = PS.clip(p)
        for i = 1, c.count do
            local d = c.recs[i].data or {}
            if not (d.eye or (d.image or ''):match('monstrito[1-4]%.png$')) then missing[#missing + 1] = p .. '#' .. i end
        end
        if c.seq.next then
            local nx = PS.clip(c.seq.next)
            for i = 1, nx.count do if not (nx.recs[i].data or {}).eye then missing[#missing + 1] = c.seq.next .. '#' .. i end end
        end
    end
    check('ojos', #missing == 0 and n >= 5, ('%d poses; sin ojos: %s'):format(n, #missing == 0 and 'ninguna' or table.concat(missing, ', ')))
end

local shots = { { 'negro', function() return state.t >= 0.02 end },
                { 'carga', function() return not state.revealAt and state.t >= S.T_IN + S.T_NAME + 0.05 end },
                { 'vuelo', function() return (state:revealT() or -1) >= S.R.SCATTER + 0.3 end },
                { 'entero', function() return (state:revealT() or -1) >= S.R.END - 0.1 end },
                { 'fin', function() return state.outAt and state.t >= state.outAt + state.outDur - 0.02 end } }
local maxMs, lastShown, backwards, earlyFull, loadT = 0, 0, false, false, nil

function love.update(dt)
    if want then return end
    if phase == 'load' then
        for _ = 1, 900 do
            if gStateMachine:_top() ~= state then break end
            local loading = not state.load.done
            local t0 = love.timer.getTime()
            state:update(1 / 60)
            if loading then maxMs = math.max(maxMs, (love.timer.getTime() - t0) * 1000) end
            if state.shown < lastShown - 1e-9 then backwards = true end
            if state.shown >= 1 and state.t < S.T_MINLOAD - 1e-6 then earlyFull = true end
            lastShown = state.shown
            if state.load.done and not loadT then loadT = state.t end
            if shots[1] and shots[1][2]() then want = table.remove(shots, 1)[1]; return end
        end
        if gStateMachine:_top() == state then return end         -- (aún cargando las fichas en su hilo: otra vuelta)
        check('carga', state.load.done and #state.load.log == 0 and not backwards and not earlyFull and maxMs <= MAX_FRAME_MS,
              ('acaba a los %.2f s de juego (tiempo real: %s; pasos con error: %s); la barra retrocede=%s, llena antes de T_MINLOAD=%s; paso más largo %.1f ms (≤ %d)'):format(
                  loadT or -1, (function() local o = {} for _, st in ipairs(require('src/core/Preload').STEPS) do o[#o + 1] = ('%s %.2f s'):format(st.id, (state.load.times or {})[st.id] or -1) end return table.concat(o, ', ') end)(), #state.load.log == 0 and 'ninguno' or table.concat(state.load.log, ','), tostring(backwards), tostring(earlyFull), maxMs, MAX_FRAME_MS))
        check('imagen', got.negro.bg < 0.08 and got.carga.ink > 0.01 and got.vuelo.ink < got.carga.ink * 0.6 and got.entero.ink > got.carga.ink * 0.8 and got.fin.bg < 0.08,
              ('negro %.2f · cargando: nombre %.3f · letras fuera %.3f · entero %.3f · fin %.2f'):format(got.negro.bg, got.carga.ink, got.vuelo.ink, got.entero.ink, got.fin.bg))
        check('melodia', plays == 1 and math.abs((got.playAt or -1) - S.R.L0) < 0.03, ('suena %d vez, a los %.2f s de la entrada (primera letra a %.2f)'):format(plays, got.playAt or -1, S.R.L0))
        local twice = {}
        for _, n in ipairs({ 'trampoline', 'scaleLaunch', 'boxLand', 'iceCrack', 'boxBreak', 'landHard' }) do if cues[n] ~= 1 then twice[#twice + 1] = n .. '×' .. tostring(cues[n] or 0) end end
        check('sonidos', #twice == 0, #twice == 0 and 'cada sonido de la entrada, una vez' or table.concat(twice, ', '))
        continuity()
        eyes()
        phase = 'skip'
    elseif phase == 'skip' then
        local press = false
        Input = setmetatable({ pressed = function(a) return press and a == 'confirm' end }, { __index = realInput })
        -- pulsar CARGANDO: la carga sigue; al acabar, a negro sin la entrada
        gStateMachine:change('startup'); state = gStateMachine:_top()
        state:update(1 / 60); press = true; state:update(1 / 60); press = false
        local n, sawReveal = 0, false
        while gStateMachine:_top() == state and n < 6000 do
            state:update(1 / 60); n = n + 1
            if state.revealAt and not state.outAt then sawReveal = true end
        end
        check('saltar 1', not sawReveal and state.load.done, ('pulsando al cargar: la carga acaba=%s; la entrada se ve=%s'):format(tostring(state.load.done), tostring(sawReveal)))
        -- pulsar en la ENTRADA
        gStateMachine:change('startup'); state = gStateMachine:_top()
        plays, stops = 0, 0
        n = 0
        while (state:revealT() or -1) < S.R.L0 + 0.2 and n < 6000 do state:update(1 / 60); n = n + 1 end
        press = true; state:update(1 / 60); press = false
        n = 0
        while gStateMachine:_top() == state and n < 300 do state:update(1 / 60); n = n + 1 end
        Input = realInput
        check('saltar 2', math.abs(n / 60 - S.T_SKIP) < 0.05 and stops == 1 and plays == 1, ('al título %.2f s después de pulsar (T_SKIP %.2f); melodía cortada %d vez'):format(n / 60, S.T_SKIP, stops))
        if os.getenv('SHEET') then
            -- (la TIRA: la entrada dibujada de verdad en 16 momentos → <save>/startup_sheet_<n>.png)
            gStateMachine:change('startup'); state = gStateMachine:_top()
            state.load.done, state.shown = true, 1
            sheetR = {}
            for k = 0, 15 do sheetR[#sheetR + 1] = 0.15 + k * (S.R.END - 0.2) / 15 end
            phase = 'sheet'
            return
        end
        print(fails == 0 and 'TODO OK' or ('FALLOS: ' .. fails))
        love.event.quit(fails == 0 and 0 or 1)
    elseif phase == 'sheet' then
        if #sheetR == 0 then
            print(fails == 0 and 'TODO OK' or ('FALLOS: ' .. fails))
            love.event.quit(fails == 0 and 0 or 1)
            return
        end
        local r = table.remove(sheetR, 1)
        state.t = 10; state.revealAt = 10 - r
        sheetN = (sheetN or 0) + 1
        want = 'sheet_' .. sheetN
    end
end

function love.draw()
    if state and gStateMachine:_top() ~= state and not want then return gameDraw() end
    gameDraw()
    if want then
        local name = want
        love.graphics.captureScreenshot(function(img)
            local ink, bg = look(img)
            got[name] = { ink = ink, bg = bg }
            img:encode('png', 'startup_' .. name .. '.png')
            want = nil
        end)
    end
end
