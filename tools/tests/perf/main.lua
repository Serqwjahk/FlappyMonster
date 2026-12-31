-- tools/tests/perf — RENDIMIENTO Y MEMORIA (docs/testing/performance.md) con el juego real, a pasos fijos de 1/60 s.
-- Por cada escena: calienta WARM fotogramas y mide N:
--   · ms de CPU de update y de dibujo (media, p95, máximo)
--   · BASURA: KB de Lua que se crean por fotograma (con el recolector parado en una ventana de fotogramas)
--   · llamadas de dibujo, cambios de textura y memoria de texturas (love.graphics.getStats)
--   · RECURSOS creados DESPUÉS de cargar (newImage, newQuad, newCanvas, newFont, newSource, newShader...): deberían
--     ser 0 en régimen; se listan los sitios que los crean
--   · memoria de Lua tras una recolección completa al acabar
--   · PERFIL (jit.profile): las funciones donde más tiempo se va
-- Y FUGAS (fugas): entra en el mismo nivel varias veces seguidas (RELOADS=6): la memoria de Lua y de texturas tiene que estabilizarse.
--
--   tools/tests/run.sh perf                          todas las escenas
--   SCENES=menu,level:assets/levels/x.json,boss,map,credits,flappy,tormenta,fugas   las que se digan
--   SCENES=lejos                                    lo que no se dibuja por estar lejos, ¿de verdad no se veía? (todos los
--                                                   niveles; `lejos:1/4` un cuarto; LEVELS=a,b)
--   SCENES=zonas:via_estelar+oceano_1 INSTR=1      DÓNDE pesa un nivel: el jugador parado cada STEP=16 casillas, de principio a fin
--   SCENES=zonas:cavernas_cristal INSTR=2 ZCOL=180   las funciones que más pesan en UNA zona (GARB=1: su basura)
--   N=600 WARM=120 TOP=25                           fotogramas medidos, de calentamiento, funciones del perfil
--   PROFILE=0                                       sin perfil
--   PROF=fl / PROF=l                                el modo del perfil: por función (por defecto, cada 1 ms) o por línea
--   PROF_DEPTH=2                                    con N llamadores (función ← quien la llama…)
--   PROF_PART=update                                el perfil solo del update (mientras se mide, no se dibuja)
--   SHOTS=1                                         captura al final de cada escena: <save>/perf_<escena>.png
--   CALLERS=src/player/PlayerAdventure:getOuterBounds   quién llama a esa función y cuántas veces por fotograma
--   CALLERS_NIL=2                                   (con CALLERS) solo las llamadas con ese argumento vacío (sin `into`)
--   GARB=1                                          BASURA POR FUNCIÓN: envuelve las funciones de los módulos de src/ y
--                                                   cuenta los KB que crea cada una (sin contar las que llama)
--   BATCH=1                                         QUIÉN CORTA LOS LOTES: las líneas del juego donde sube el contador de
--                                                   llamadas de dibujo (tools/tests/lib/batch_profile.lua)
--   AWAKE=1                                         todo el nivel despierto (el peor caso; los enemigos y lo de coger que
--                                                   quedan muy lejos se vuelven a dormir en unos fotogramas: Sim.NAP_X)
--   INSTR=1                                         INSTRUCCIONES de CPU por fotograma (update y dibujo): comparar dos versiones
--                                                   en una máquina cargada (los ms bailan; tools/tests/lib/instr_counter.lua)
--   SCENES=copia:mortar+crabby INSTR=1              lo que cuesta CADA copia de una entidad despierta (con límites: run.sh level_cost)
--   INSTR=2                                         …y por función (sin las que llama), con cuántas veces se la llama
--   MISSES=1                                        campos que NO existen y se preguntan a las entidades, por fotograma: cada uno
--                                                   sube por toda la herencia (sin JIT, unas 250 instrucciones)
--   SEED=n                                          el azar y el reloj del juego, siempre los mismos (para comparar)
--   DUMP=n                                          (con SEED) cada n fotogramas, la huella de la imagen y la de las entidades: dos versiones del juego
--                                                   que jueguen y dibujen LO MISMO dan las mismas huellas (<save>/dump_*.png)
--   NAPS=0                                          nada se vuelve a dormir ni reposa (Sim.NAP_X, `stepSkip`): para comparar huellas con
--                                                   una versión de antes de que existieran (con SCENES=zonas también: todo el nivel)
--   TIRON=1 (con zonas)                             qué se carga en el peor fotograma al llegar a cada zona y, con INSTR=2, qué funciones pesan en él
--   PARTS=1 / GC=0 (con zonas)                      cuántas partículas hay y de qué tipo / el recolector parado (la diferencia es lo que cuesta)
--   DETALLE=1 (con copia)                           el desglose por función de esa entidad
--   GPUT=1                                          ms de dibujar CONTANDO la gráfica (espera a que acabe cada fotograma):
--                                                   para comparar niveles entre sí; el número es de este PC
--   JIT=0 / JIT=1                                   fuerza el compilador de LuaJIT (en la Switch no existe y en ARM LÖVE lo apaga)
-- Límites (FALLA si se pasan, con margen para máquinas lentas): basura por fotograma, recursos creados en régimen y
-- crecimiento de memoria entre recargas. Los ms solo se informan (dependen de la máquina).
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
love.filesystem.load('game_main.lua')()
local gameLoad, gameUpdate, gameDraw = love.load, love.update, love.draw

local DT = 1 / 60
local now = love.timer.getTime                                   -- (el reloj de verdad: SEED= cambia el del juego)
local simFrames = 0
local DUMP = tonumber(os.getenv('DUMP'))
local N, WARM = tonumber(os.getenv('N')) or 600, tonumber(os.getenv('WARM')) or 120
local TOP = tonumber(os.getenv('TOP')) or 25
local LIMIT_GARBAGE = tonumber(os.getenv('LIMIT_KB')) or 64       -- KB por fotograma
local LIMIT_LEAK = tonumber(os.getenv('LIMIT_LEAK')) or 16        -- KB de Lua que puede crecer por recarga (ya caliente, sin el compilador)
local fails = 0
local function check(name, ok, msg)
    print(('%-12s %s  %s'):format(name, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

local realInput, co, frameHook
local drawGuard                          -- (escena `copia`: nil = no; false = un error al dibujar se apunta aquí y no para)
local held = {}
local measuring, created = false, {}
local profiler = (os.getenv('PROFILE') ~= '0') and select(2, pcall(require, 'jit.profile')) or nil
if type(profiler) ~= 'table' then profiler = nil end
local samples = {}

-- ── Recursos creados: se envuelven los constructores de LÖVE ──────────────
local function wrap(mod, name)
    local orig = mod[name]
    if not orig then return end
    mod[name] = function(...)
        if measuring then
            local info = debug.getinfo(2, 'Sl')
            local key = name .. '  ' .. (info and (info.short_src .. ':' .. info.currentline) or '?')
            created[key] = (created[key] or 0) + 1
        end
        return orig(...)
    end
end
for _, n in ipairs({ 'newImage', 'newQuad', 'newCanvas', 'newFont', 'newImageFont', 'newShader', 'newMesh', 'newSpriteBatch',
                     'newParticleSystem', 'newText' }) do wrap(love.graphics, n) end
wrap(love.audio, 'newSource')
wrap(love.image, 'newImageData')
wrap(love.sound, 'newSoundData')
wrap(love.filesystem, 'read')

-- ── Imágenes que se cargan EN PLENA PARTIDA (escena `zonas`): en la Switch 1 cada una es un tirón (un cielo, más de 100 ms).
-- Todo lo del nivel se prepara al cargarlo: src/world/level/LevelWarm.lua
local late
do
    local orig = love.graphics.newImage
    love.graphics.newImage = function(a, ...)
        if late and type(a) == 'string' and not late[a] then
            late[a] = true
            late[#late + 1] = (a:gsub('^assets/images/', ''):gsub('%.png$', ''))
        end
        return orig(a, ...)
    end
end
local LATE_MAX = 6                       -- (sueltas y pequeñas se perdonan; un cielo, nunca)

-- ── Basura por función (GARB=1): tools/tests/lib/garbage_profile.lua ──────
local GP = (os.getenv('GARB') or os.getenv('INSTR') == '2') and require('tools/tests/lib/garbage_profile') or nil
local BP = os.getenv('BATCH') and require('tools/tests/lib/batch_profile') or nil
local callers
local MISS = os.getenv('MISSES') and {} or nil
local IC = os.getenv('INSTR') and require('tools/tests/lib/instr_counter') or nil
if IC then
    local ok, why = IC.open()
    if not ok or os.getenv('APROX') then     -- (sin contador — Mac, Windows —: aproximado, por tiempo. APROX=1 lo prueba aquí)
        print(('INSTR: %s; se calcula por tiempo (aproximado)'):format(why or 'APROX=1'))
        IC.byTime(love.timer.getTime)
    end
end

-- ── Pasos ─────────────────────────────────────────────────────────────────
local function top() return gStateMachine:_top() end
local PROF_PART = os.getenv('PROF_PART')
local stats = nil
local function tick()
    Input = setmetatable({ pressed = function(x) return held[x] == 'press' end,
                           down = function(x) return held[x] ~= nil end }, { __index = realInput })
    for k, v in pairs(held) do if v == 'press' then held[k] = true end end
    local t0, i0 = now(), IC and IC.read()
    gameUpdate(DT)
    local t1 = now()
    if IC and stats then local d = IC.read() - i0; stats.iu = (stats.iu or 0) + d; stats.iuL = stats.iuL or {}; stats.iuL[#stats.iuL + 1] = d end
    Input = realInput
    simFrames = simFrames + 1
    if frameHook then frameHook() end
    if stats then stats.upd[#stats.upd + 1] = (t1 - t0) * 1000 end
end
local function wait(n) for i = 1, n do tick(); coroutine.yield() end end

local function pct(t, p)
    local c = {}
    for i, v in ipairs(t) do c[i] = v end
    table.sort(c)
    return c[math.max(1, math.floor(#c * p + 0.5))] or 0
end
local function avg(t) local s = 0; for _, v in ipairs(t) do s = s + v end; return #t > 0 and s / #t or 0 end
local function mem() collectgarbage('collect'); collectgarbage('collect'); return collectgarbage('count') end

-- GPUT: espera a que la gráfica acabe todo lo pedido (dibuja y lee un lienzo de 1 px)
local GPUT, gpuCv = os.getenv('GPUT'), nil
local function gpuWait()
    gpuCv = gpuCv or love.graphics.newCanvas(1, 1)
    love.graphics.push('all'); love.graphics.reset(); love.graphics.setCanvas(gpuCv); love.graphics.clear(1, 1, 1, 1); love.graphics.pop()
    gpuCv:newImageData():release()
end
-- Mide la escena que ya está en pantalla
local function measure(name, lazyOk)
    wait(WARM)
    -- (AWAKE=1: todo el nivel DESPIERTO — como al final, cuando el jugador ya pasó por todas partes: lo que se despierta
    --  no vuelve a dormirse —; para ver cuánto cuesta lo que queda atrás)
    if os.getenv('AWAKE') then
        local st = top()
        local n = 0
        for _, e in ipairs(st and st.enemies or {}) do if e.dormant then e.dormant = nil; n = n + 1 end end
        print(('AWAKE: %d entidades despertadas de %d'):format(n, st and st.enemies and #st.enemies or 0))
        wait(30)
    end
    stats = { upd = {}, draw = {}, calls = {}, switches = {}, gpu = {} }
    created = {}
    if GP then GP.reset() end
    if BP then BP.reset(); BP.on(true) end
    measuring = true
    samples = {}
    if profiler then
        local mode = (os.getenv('PROF') == 'l') and 'li1' or 'fi1'
        local depth = tonumber(os.getenv('PROF_DEPTH')) or 1
        local fmt = (os.getenv('PROF') == 'l') and 'pl|' or 'pF|'
        profiler.start(mode, function(th, n, vm)
            local k = profiler.dumpstack(th, fmt, depth):gsub('|$', ''):gsub('|', ' ← ')
            samples[k] = (samples[k] or 0) + n
        end)
    end
    -- basura: el recolector parado en ventanas de 60 fotogramas
    local garbage = {}
    local done = 0
    while done < N do
        collectgarbage('collect')
        collectgarbage('stop')
        local k0 = collectgarbage('count')
        local w = math.min(60, N - done)
        wait(w)
        garbage[#garbage + 1] = (collectgarbage('count') - k0) / w
        collectgarbage('restart')
        done = done + w
    end
    if profiler then profiler.stop() end
    if BP then BP.on(false) end
    measuring = false
    if callers then
        local cl = {}
        for k, v in pairs(callers) do cl[#cl + 1] = { k, v } end
        table.sort(cl, function(a, b) return a[2] > b[2] end)
        print('   llamadas a ' .. os.getenv('CALLERS') .. ' por fotograma, por quién llama:')
        for i = 1, math.min(TOP, #cl) do print(('      %7.1f  %s'):format(cl[i][2] / N, cl[i][1])) end
        callers = {}
    end
    if MISS then
        local l, total = {}, 0
        for k, v in pairs(MISS) do l[#l + 1] = { k, v / N }; total = total + v / N; MISS[k] = nil end
        table.sort(l, function(a, b) return a[2] > b[2] end)
        print(('── %s: campos que no existen: %.0f por fotograma'):format(name, total))
        for i = 1, math.min(TOP, #l) do print(('      %7.1f  %s'):format(l[i][2], l[i][1])) end
    end
    local garbTop = GP and GP.top(TOP, N)        -- (se imprime bajo la cabecera de su escena, no encima)
    local st = stats
    stats = nil
    if os.getenv('SHOTS') then
        local fn = 'perf_' .. name:gsub('[^%w]+', '_') .. '.png'
        love.graphics.captureScreenshot(function(img) img:encode('png', fn) end)
        wait(2)
    end
    local g = avg(garbage)
    if IC then
        print(('── %s: INSTRUCCIONES por fotograma: update %.0f k   dibujo %.0f k   total %.0f k'):format(name,
            st.iu / #st.upd / 1000, (st.id or 0) / math.max(1, #st.draw) / 1000, st.iu / #st.upd / 1000 + (st.id or 0) / math.max(1, #st.draw) / 1000))
    end
    if GPUT then print(('── %s: DIBUJO + GRÁFICA: mediana %.2f ms, p95 %.2f; llamadas %.0f, pasadas %.0f'):format(name, pct(st.gpu, 0.5), pct(st.gpu, 0.95), avg(st.calls), avg(st.switches))) end
    local tex = love.graphics.getStats()
    print(('── %s'):format(name))
    print(('   update  %.2f ms (p95 %.2f, máx %.2f)   dibujo %.2f ms (p95 %.2f, máx %.2f)'):format(
        avg(st.upd), pct(st.upd, 0.95), pct(st.upd, 1), avg(st.draw), pct(st.draw, 0.95), pct(st.draw, 1)))
    print(('   basura %.1f KB/fotograma (máx %.1f)   llamadas de dibujo %.0f (máx %d)   cambios de textura %.0f   texturas %.1f MB (%d imágenes, %d canvases)'):format(
        g, pct(garbage, 1), avg(st.calls), pct(st.calls, 1), avg(st.switches), tex.texturememory / 1048576, tex.images, tex.canvases))
    print(('   Lua %.0f KB tras recolectar'):format(mem()))
    do  -- (el atlas de dibujo: cuántas imágenes y cuánto alto lleva usado — src/fx/Atlas.lua —)
        local n, used, size, full = require('src/fx/Atlas').stats()
        print(('   atlas: %d imágenes, %d de %d px de alto%s'):format(n, used, size, full and ' (LLENO)' or ''))
    end
    do  -- (la caché de bloques — src/world/level/TileCache.lua —: trozos con SpriteBatch, trozos en la rejilla, trozos
        --  grabados, sprites grabados y casillas VIVAS — las que se dibujan cada fotograma —)
        local stt = gStateMachine and gStateMachine.stack and gStateMachine.stack[1]
        local lv = stt and stt.level
        local TC = require 'src/world/level/TileCache'
        local function line(label, c)
            if not c then return end
            local made, sprites, live, total, rec = TC.stats(c)
            print(('   caché de bloques (%s): %d trozos con algo de %d, %d grabados, %d sprites, %d casillas vivas'):format(
                label, made, total, rec, sprites, live))
        end
        if lv then line('nivel', lv._tileCache); line('fondo', lv.bg and lv.bg._tileCache); line('sombras', lv._shadowCache) end
        -- (las entidades vivas: los bucles de "¿qué hay delante?" de cada una las recorren todas)
        if lv and lv.liveEntities then
            local n, pick, solid, moving = 0, 0, 0, 0
            for _, e in ipairs(lv.liveEntities) do
                n = n + 1
                local d = e.def or {}
                if d.pickup or d.checkpoint then pick = pick + 1 end
                if e.solidFull then solid = solid + 1 end
                if e.moving then moving = moving + 1 end
            end
            print(('   entidades vivas: %d (recogibles %d, sólidas %d, andando %d)'):format(n, pick, solid, moving))
        end
        local why = {}
        for k, v in pairs(TC.why) do why[#why + 1] = ('%s ×%d'):format(k, v) end
        table.sort(why)
        if why[1] then print('   casillas vivas, por qué: ' .. table.concat(why, ', ')) end
        for k in pairs(TC.why) do TC.why[k] = nil end
    end
    local list, total = {}, 0
    for k, v in pairs(created) do list[#list + 1] = { k, v }; total = total + v end
    table.sort(list, function(a, b) return a[2] > b[2] end)
    print(('   recursos creados en régimen: %d'):format(total))
    for i = 1, math.min(12, #list) do print(('      %5d  %s'):format(list[i][2], list[i][1])) end
    if BP then
        print(('   cambios de shader %.0f, de lienzo %.0f por fotograma'):format(tex.shaderswitches, tex.canvasswitches or 0))
        print('   llamadas de dibujo por fotograma, por la línea que corta el lote:')
        for _, e in ipairs(BP.top(TOP, N)) do print(('      %6.1f  %s'):format(e[2], e[1])) end
    end
    if profiler then
        local pl, ps = {}, 0
        for k, v in pairs(samples) do pl[#pl + 1] = { k, v }; ps = ps + v end
        table.sort(pl, function(a, b) return a[2] > b[2] end)
        print('   perfil (muestras, función):')
        for i = 1, math.min(TOP, #pl) do print(('      %5.1f%%  %s'):format(100 * pl[i][2] / ps, pl[i][1])) end
    end
    if garbTop then
        if os.getenv('INSTR') == '2' then
            print('   instrucciones por función (miles por fotograma, sin las que llama · llamadas por fotograma):')
            for _, e in ipairs(garbTop) do print(('      %7.1f k  ×%-6.1f %s'):format(e[2] / 1000, e[3], e[1])) end
        else
            print('   basura por función (KB por fotograma, sin las que llama):')
            for _, e in ipairs(garbTop) do print(('      %7.2f  %s'):format(e[2], e[1])) end
        end
    end
    check('basura', g <= LIMIT_GARBAGE, ('%s: %.1f KB por fotograma (límite %d)'):format(name, g, LIMIT_GARBAGE))
    -- (los archivos que se leen en régimen cuentan como recursos: deberían leerse al cargar)
    if lazyOk then
        print(('   (recursos: solo se informa; esta escena carga cosas nuevas sobre la marcha: %d)'):format(total))
    else
        -- (un sitio que crea algo UNA o dos veces es una carga perezosa la primera vez que hace falta: un efecto que
        -- aparece; lo que se crea en cada fotograma sale decenas de veces. Hasta 7: el monstruo quieto estrena poses, y cada
        -- una sube al atlas DOS imágenes, el cuerpo y sus ojos: con dos poses en la ventana ya eran 4 y fallaba al azar)
        local worst = list[1] and list[1][2] or 0
        check('recursos', worst < 8, ('%s: %d recursos creados en régimen (el sitio que más: %d)'):format(name, total, worst))
    end
    return { garbage = g, created = total }
end

-- ── Escenas ───────────────────────────────────────────────────────────────
local SC = {}

function SC.menu()
    gStateMachine:change('title')
    wait(120); held.confirm = 'press'; wait(2); held.confirm = nil
    -- (el fondo cambia de carrera: cada nivel nuevo llena sus cachés)
    measure('menú (fondo vivo + botones)', true)
end

local function playLevel(path, name, place)
    gStateMachine:change('adventure', { level = path })
    local st = top()
    st.startCd = nil                  -- (sin la cuenta atrás del principio, StartCountdown: se mide jugando)
    if place then place(st) end
    -- el jugador corre a la derecha y salta de vez en cuando
    local f = 0
    frameHook = function()
        f = f + 1
        held.move_right, held.run = true, true
        if DUMP then st.player.invT, st.player.hp = 99, st.player.hpMax end       -- (que llegue lejos)
        if f % 50 == 0 then held.jump = 'press' elseif f % 50 == 12 then held.jump = nil end
    end
    measure(name)
    frameHook = nil; held = {}
end

SC.level = function(arg)
    local path = arg or 'assets/levels/laberinto_submarino.json'
    playLevel(path, 'nivel ' .. path:match('[^/]+$'))
end

function SC.boss()
    playLevel('assets/levels/guarida_cangrejo_rey.json', 'jefe (guarida_cangrejo_rey)', function(st)
        for _, e in ipairs(st.enemies) do
            if e.def.boss and e.zone then st.player.x, st.player.y = e.zone.x0 + 2 * TILE_PX, e.zone.y1 - 60 end
        end
    end)
end

-- LA TORMENTA DE BALAS del duelo del Armatoste, sin parar (systems/Barrage): cientos de balas que se calculan y se dibujan en cada fotograma
function SC.tormenta()
    gStateMachine:change('adventure', { level = 'assets/levels/oceano_armatoste.json' })
    local st = top()
    st.startCd = nil
    local z, boss = st.level.bossZones[1], nil
    for _, e in ipairs(st.enemies) do if e.def.name == 'armatoste' then boss = e end end
    st.level.autoScroll.state, st.level.autoScroll.x = 'run', z.x0 - 30
    st.player.x, st.player.y = z.x0 + 300, 300
    local most = 0
    frameHook = function()
        local pa = st.player
        pa.invT, pa.hp = 99, pa.hpMax
        if pa.y > 330 and pa.vy > -60 then held.jump = 'press' else held.jump = nil end
        if z.state == 'fight' and boss:isActive() then
            if not boss.duel then boss:onFakeDefeat()
            elseif boss.state == 'd_idle' or boss.state == 'd_pant' then boss:duelAttack('storm', st.level, pa) end
        end
        for _, b in ipairs(boss.orbs) do most = math.max(most, (require('src/world/systems/Barrage').fill(b, boss.orbT - b.t0))) end
    end
    for _ = 1, 40 do wait(60); if boss.state == 'd_storm' then break end end
    check('tormenta', boss.state == 'd_storm', 'llega a la tormenta: ' .. boss.state)
    measure('tormenta de balas del Armatoste')
    check('tormenta', most > 150, ('hasta %d balas a la vez'):format(most))
    frameHook = nil; held = {}
end

-- ZONAS: dónde pesa cada nivel. El jugador (invulnerable) va apareciendo de izquierda a derecha cada STEP=16 casillas, y en cada
-- parada se cuentan las instrucciones de CPU por fotograma (INSTR=1, obligatorio) de update y dibujo, y lo que hay despierto.
-- `zonas:nivel` o `zonas` con LEVELS=a,b. Lo que se despierta al pasar sigue como en una partida de verdad.
-- Con BUDGET=1 (tools/tests/level_cost) la peor zona no puede pasar de su límite (level_cost/limits.txt).
local COPY_LIMIT = 0.15                                          -- millones por copia despierta: 20 a la vez son la mitad de una zona
local function zoneLimit(id)
    local def, own
    for l in love.filesystem.lines('tools/tests/level_cost/limits.txt') do
        local k, v = l:match('^([%w_*]+)%s+([%d.]+)')
        if k == '*' then def = tonumber(v) elseif k == id then own = tonumber(v) end
    end
    return own or def
end
local function copyLimit(id)                                      -- (los tipos que ya costaban más: su línea `copia_<tipo>`)
    for l in love.filesystem.lines('tools/tests/level_cost/limits.txt') do
        local k, v = l:match('^([%w_*]+)%s+([%d.]+)')
        if k == 'copia_' .. id then return tonumber(v) end
    end
    return COPY_LIMIT
end
local function budget(name, id, got, limit)
    local over = got > limit
    if over and IC.approx then
        print(('%-12s AVISO  %s: unos %.2f M (límite %.2f); aproximado, sin contador: míralo en Linux'):format(name, id, got, limit))
        return
    end
    check(name, not over, ('%s: %.2f M de instrucciones por fotograma (límite %.2f)%s'):format(id, got, limit,
        over and '. Qué hacer: docs/testing/performance.md § The budget' or ''))
end
-- TIRON=1: qué llamadas a la carga (imágenes, sonidos, texto, módulos, lienzos) pesan en el fotograma en que se llega a una zona,
-- con su coste y desde dónde se piden (con INSTR=1).
local heavyAt
local function heavyCalls(where)
    if heavyAt then heavyAt = where; return end
    heavyAt = where
    local function wrap(t, k, name)
        local f = t[k]
        if type(f) ~= 'function' then return end
        t[k] = function(...)
            local i0 = IC.read()
            local r = { f(...) }
            local d = (IC.read() - i0) / 1e6
            if d > 1 then
                local tr = debug.traceback('', 2):gsub('\n%s*', ' < '):gsub('stack traceback: < ', ''):sub(1, 330)
                print(('   TIRÓN %s: %.0f M  %s(%s)  %s'):format(heavyAt, d, name, tostring((...)), tr))
            end
            return unpack(r)
        end
    end
    for _, k in ipairs({ 'newImage', 'newCanvas', 'newShader', 'newFont', 'newSpriteBatch', 'newQuad', 'newMesh', 'newText', 'readbackTexture' }) do wrap(love.graphics, k, k) end
    for _, k in ipairs({ 'newSource', 'newQueueableSource' }) do wrap(love.audio, k, k) end
    for _, k in ipairs({ 'newSoundData', 'newDecoder' }) do wrap(love.sound, k, k) end
    for _, k in ipairs({ 'newImageData' }) do wrap(love.image, k, k) end
    for _, k in ipairs({ 'load', 'read', 'newFileData', 'getDirectoryItems' }) do wrap(love.filesystem, k, 'fs.' .. k) end
    wrap(_G, 'require', 'require')
end
function SC.zonas(arg)
    if not IC then print('zonas: hace falta INSTR=1'); fails = fails + 1; return end
    local STEP, FR = tonumber(os.getenv('STEP')) or 16, tonumber(os.getenv('FR')) or 16
    -- (los fotogramas de llegada, aparte: la prueba salta de zona en zona y la caché de bloques graba una pantalla ENTERA — jugando
    --  entran de columna en columna —; contarlos daba hasta 3 M de más)
    local ARRIVE = tonumber(os.getenv('ARRIVE')) or 40
    local list = {}
    for l in (arg or os.getenv('LEVELS') or 'lluvia_pinchos'):gmatch('[^,+]+') do list[#list + 1] = l end
    local ZCOL = tonumber(os.getenv('ZCOL'))
    for _, id in ipairs(list) do
        gStateMachine:change('adventure', { level = 'assets/levels/' .. id .. '.json' })
        local st = top()
        st.startCd = nil
        local lv, pa = st.level, st.player
        wait(40)
        late = {}
        local worst, sum, n, rows, jolt = 0, 0, 0, {}, 0
        local as, y0 = lv.autoScroll, pa.y
        local function free(c, r) return not lv:getDef(c, r).solid and not lv:getDef(c, r - 1).solid end
        for c = math.floor(pa.x / TILE_PX) + 1, lv.tileW - 2, STEP do
            if top() ~= st then break end
            -- (una casilla donde estar de pie, la más cercana a la altura de la parada anterior)
            local r0, best = math.floor(y0 / TILE_PX) + 1, nil
            for r = 3, lv.tileH - 1 do
                if free(c, r) and lv:getDef(c, r + 1).solid and (not best or math.abs(r - r0) < math.abs(best - r0)) then best = r end
            end
            local x, y = (c - 0.5) * TILE_PX, best and (best - 0.6) * TILE_PX or y0
            if as then as.state, as.x = 'run', math.max(0, x - WINDOW_W * 0.4) end
            frameHook = function() pa.x, pa.y, pa.vx, pa.vy, pa.invT, pa.hp = x, y, 0, 0, 99, pa.hpMax end
            frameHook()
            if os.getenv('TIRON') then heavyCalls(('%s col %d'):format(id, c)) end
            stats = { upd = {}, draw = {}, calls = {}, switches = {}, gpu = {} }
            if GP and os.getenv('TIRON') then                -- (con INSTR=2: qué funciones pesan en el peor fotograma al llegar)
                local hook, top1, max1 = frameHook, nil, 20e6
                measuring = true; GP.reset()
                frameHook = function()
                    hook()
                    local iu, id = stats and stats.iuL, stats and stats.idL
                    local v = iu and id and (iu[#iu] or 0) + (id[#id] or 0) or 0
                    if v > max1 then max1, top1 = v, GP.top(14, 1) end
                    GP.reset()
                end
                wait(ARRIVE)
                frameHook, measuring = hook, false
                if top1 then
                    print(('   PEOR AL LLEGAR %s col %d: %.0f M (medido)'):format(id, c, max1 / 1e6))
                    for _, t in ipairs(top1) do print(('      %8.1f M  ×%-6.0f %s'):format(t[2] / 1e6, t[3], t[1])) end
                end
            else wait(ARRIVE) end
            local enter = (pct(stats.iuL or {}, 1) or 0) / 1e6 + (pct(stats.idL or {}, 1) or 0) / 1e6      -- (el tirón al llegar)
            stats = nil
            -- (ZCOL=n: al llegar a esa casilla, el desglose por función — INSTR=2 — o la basura — GARB=1 — de esa zona, y nada más)
            if ZCOL and c >= ZCOL then measure(('zona %s col %d'):format(id, c), true); break end
            stats = { upd = {}, draw = {}, calls = {}, switches = {}, gpu = {} }
            local k0 = collectgarbage('count')
            if os.getenv('GC') == '0' then collectgarbage('stop') end      -- (sin recolector: cuánto cuesta él = la diferencia)
            wait(FR)
            local kb = (collectgarbage('count') - k0) / FR
            if os.getenv('PARTS') then                          -- (PARTS=1: cuántas partículas hay y cuántas de las que se dibujan sueltas)
                local n, by = 0, {}
                for _, p in ipairs(require('src/fx/Particles').debugList()) do
                    n = n + 1
                    local k = p.sprite and 'sprite:' .. tostring(p.kind or p.sprite) or p.chunk and 'trozo' or (p.shock or p.bolt) and 'onda' or 'lisa'
                    by[k] = (by[k] or 0) + 1
                end
                local l = {}; for k, v in pairs(by) do l[#l + 1] = v .. ' ' .. k:sub(1, 40) end
                print(('   partículas %s col %d: %d  (%s)'):format(id, c, n, table.concat(l, ', ')))
            end
            if os.getenv('GC') == '0' then collectgarbage('restart'); print(('   basura %.1f KB por fotograma'):format(kb)) end
            local s = stats; stats = nil
            -- (la MEDIANA: lo que cuesta siempre; el peor fotograma suelto, aparte: un tirón — algo que se carga o se graba al llegar —)
            local u, d = (pct(s.iuL or {}, 0.5) or 0) / 1e6, (pct(s.idL or {}, 0.5) or 0) / 1e6
            local hitch = math.max(enter, (pct(s.iuL or {}, 1) or 0) / 1e6 + (pct(s.idL or {}, 1) or 0) / 1e6)
            jolt = math.max(jolt, hitch)
            local awake, by = 0, {}
            for _, e in ipairs(st.enemies) do
                if not e.dormant and e.alive ~= false then
                    awake = awake + 1; by[e.def.name] = (by[e.def.name] or 0) + 1
                end
            end
            local l = {}
            for k, v in pairs(by) do l[#l + 1] = { k, v } end
            table.sort(l, function(a, b) return a[2] > b[2] end)
            for i = 1, #l do l[i] = i <= 5 and (l[i][2] .. ' ' .. l[i][1]) or nil end
            rows[#rows + 1] = ('   col %3d  update %5.1f  dibujo %4.1f  = %5.1f M  tirón %5.0f  %s  despiertas %d: %s'):format(c, u, d, u + d, hitch,
                ('#'):rep(math.floor(u + d + 0.5)), awake, table.concat(l, ', '))
            worst, sum, n, y0 = math.max(worst, u + d), sum + u + d, n + 1, y
        end
        frameHook = nil
        print(('── zonas %s: media %.1f M, peor %.1f M instrucciones por fotograma; peor fotograma suelto %.0f M'):format(id, sum / math.max(1, n), worst, jolt))
        for _, r in ipairs(rows) do print(r) end
        local files, sky = late, 0
        late = nil
        for _, f in ipairs(files) do if f:match('^world/sky/') then sky = sky + 1 end end
        print(('   cargadas en plena partida %s: %d%s'):format(id, #files, #files > 0 and ' — ' .. table.concat(files, ', ') or ''))
        if os.getenv('BUDGET') and not ZCOL then
            budget('coste', id, worst, zoneLimit(id))
            check('carga', sky == 0 and #files <= LATE_MAX, ('%s: %d imágenes cargadas en plena partida (como mucho %d y ningún cielo)%s'):format(id, #files,
                LATE_MAX, (sky > 0 or #files > LATE_MAX) and ': ' .. table.concat(files, ', ') .. '. Qué hacer: docs/testing/performance.md § Hitches' or ''))
        end
    end
end

-- LOS TIRONES AL AVANZAR: `paseo:nivel+nivel` recorre el nivel volando a la carrera (PASO=9 px por fotograma), con INSTR=1, y dice
-- cuánto cuesta el fotograma normal (mediana), el peor de cada cien y los más altos, con su columna. AHEAD=0: la caché de bloques
-- sin grabar por adelantado (para comparar)
function SC.paseo(arg)
    if not IC then print('paseo: hace falta INSTR=1'); fails = fails + 1; return end
    if os.getenv('AHEAD') then require('src/world/level/TileCache').STEP = tonumber(os.getenv('AHEAD')) end
    for id in (arg or 'glaciar_cangrejo'):gmatch('[^,+]+') do
        gStateMachine:change('adventure', { level = 'assets/levels/' .. id .. '.json' })
        require('src/core/Lang').get('hud.lives')            -- (los textos, cargados: en el juego lo están desde el arranque)
        local st = top()
        st.startCd = nil
        local lv, pa, x, y = st.level, st.player, st.player.x, st.player.y
        frameHook = function() pa.x, pa.y, pa.vx, pa.vy, pa.invT, pa.hp = x, y, 0, 0, 99, pa.hpMax end
        wait(60)
        stats = { upd = {}, draw = {}, calls = {}, switches = {}, gpu = {} }
        local cols, step = {}, tonumber(os.getenv('PASO')) or 9
        if GP then measuring = true; GP.reset() end
        while x < lv.tileW * TILE_PX - 200 and top() == st do
            x = x + step
            wait(1)
            -- (con INSTR=2: qué funciones pesan en los fotogramas de más de PICO=20 millones; mide de más, valen las proporciones)
            if GP then
                local n = math.min(#(stats.iuL or {}), #(stats.idL or {}))
                local v = n > 0 and (stats.iuL[n] + stats.idL[n]) / 1e6 or 0
                if v > (tonumber(os.getenv('PICO')) or 20) then
                    print(('   PICO %s col %d: %.0f M'):format(id, math.floor(x / TILE_PX) + 1, v))
                    for _, t in ipairs(GP.top(tonumber(os.getenv("TOPN")) or 9, 1)) do print(('      %8.1f M  ×%-6.0f %s'):format(t[2] / 1e6, t[3], t[1])) end
                end
                GP.reset()
            end
            cols[#(stats.iuL or {})] = math.floor(x / TILE_PX) + 1
        end
        frameHook, measuring = nil, false
        local s, all, by = stats, {}, {}
        stats = nil
        for i = 1, math.min(#(s.iuL or {}), #(s.idL or {})) do
            all[i] = (s.iuL[i] + s.idL[i]) / 1e6
            by[i] = { all[i], s.iuL[i] / 1e6, s.idL[i] / 1e6, cols[i] or 0 }
        end
        table.sort(by, function(a, b) return a[1] > b[1] end)
        local over = 0
        for _, v in ipairs(all) do if v > 12 then over = over + 1 end end
        print(('── paseo %s: %d fotogramas, normal %.1f M, 99%% %.1f M, peor %.1f M; por encima de 12 M: %d'):format(id, #all,
            pct(all, 0.5) or 0, pct(all, 0.99) or 0, by[1] and by[1][1] or 0, over))
        for i = 1, math.min(6, #by) do print(('   col %3d  %5.1f M  (update %.1f, dibujo %.1f)'):format(by[i][4], by[i][1], by[i][2], by[i][3])) end
    end
end

-- LO QUE CUESTA CADA COPIA de una entidad: un nivel llano sin nada y el mismo con COPIAS=8 a la vista del jugador (invulnerable
-- y quieto), despiertas, durante 5 s para que hagan lo suyo; la diferencia, entre 8. `copia:mortar+crabby`.
function SC.copia(arg)
    if not IC then print('copia: hace falta INSTR=1'); fails = fails + 1; return end
    local K = tonumber(os.getenv('COPIAS')) or 8
    local json = require 'libs/json'
    local W, H, G = 40, 14, 12
    local function cost(id)
        local tiles, bg, ents = {}, {}, {}
        for r = 1, H do
            tiles[r], bg[r] = {}, {}
            for c = 1, W do tiles[r][c], bg[r][c] = r >= G and 1 or 0, 0 end
        end
        for i = 1, id and K or 0 do ents[i] = { type = id, col = 5 + i * 2, row = G - 1 } end
        love.filesystem.createDirectory('assets/levels')
        love.filesystem.write('assets/levels/zz_coste.json', json.encode({ name = 'coste', name_en = 'coste', width = W, height = H,
            playerStart = { 3, G - 1 }, tiles = tiles, bgTiles = bg, entities = ents, foliage = {}, vents = {}, modes = { 'race' } }))
        gStateMachine:change('adventure', { level = 'assets/levels/zz_coste.json' })
        local st = top()
        st.startCd = nil
        local pa = st.player
        local x, y = pa.x, pa.y
        frameHook = function() pa.x, pa.y, pa.vx, pa.vy, pa.invT, pa.hp = x, y, 0, 0, 99, pa.hpMax end
        wait(60)
        if id and os.getenv('DETALLE') then measure('copia ' .. id, true) end      -- (qué funciones: PROFILE=1 o INSTR=2)
        stats = { upd = {}, draw = {}, calls = {}, switches = {}, gpu = {} }
        wait(300)
        local s = stats; stats = nil
        frameHook = nil
        local live = 0
        for _, e in ipairs(st.enemies) do if e.alive ~= false then live = live + 1 end end
        return s.iu / #s.upd / 1e3, (s.id or 0) / math.max(1, #s.draw) / 1e3, live
    end
    local u0, d0 = cost()
    for id in (arg or ''):gmatch('[^,+]+') do
        -- (un tipo que no vive en un nivel normal — un proyectil, lo que solo pone un jefe, lo de los niveles Flappy —: se dice y se sigue)
        drawGuard = false
        local ok, u, d, live = pcall(cost, id)
        if not ok or drawGuard then
            frameHook, stats, Input = nil, nil, realInput
            print(('── copia %s: no se puede medir suelto en un nivel llano (%s)'):format(id, tostring(ok and drawGuard or u):sub(1, 90)))
        else
        u, d = (u - u0) / K, (d - d0) / K
        print(('── copia %s: update %.0f k + dibujo %.0f k = %.0f k instrucciones por copia y fotograma (quedan %d de %d): caben %d a la vez'):format(
            id, u, d, u + d, live, K, math.max(0, math.floor((zoneLimit('*') * 1000 - u0 - d0) / math.max(1, u + d)))))
        if os.getenv('BUDGET') then budget('copia', id, (u + d) / 1000, copyLimit(id)) end
        end
    end
    drawGuard = nil
end

-- LO QUE NO SE DIBUJA POR ESTAR LEJOS (SceneLayers: `cullDraw`) de verdad no pinta nada: en cada nivel, con todo despierto
-- y la cámara donde quede, se dibuja SOLO eso en un lienzo vacío y tiene que seguir vacío. `lejos:1/4` = la 1ª cuarta parte
-- de los niveles; LEVELS=a,b = solo esos
function SC.lejos(arg)
    local SL = require 'src/world/level/SceneLayers'
    local part, of = (arg or ''):match('^(%d+)/(%d+)$')
    part, of = tonumber(part) or 1, tonumber(of) or 1
    local list = {}
    if os.getenv('LEVELS') then for l in os.getenv('LEVELS'):gmatch('[^,]+') do list[#list + 1] = l .. '.json' end
    else
        for i, f in ipairs(love.filesystem.getDirectoryItems('assets/levels')) do
            if f:match('%.json$') and not f:match('^zz_') and i % of == part - 1 then list[#list + 1] = f end
        end
    end
    local cv = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
    local seen, bad = {}, {}
    local function paint(es, camX, camY)
        love.graphics.push('all'); love.graphics.origin(); love.graphics.setScissor(); love.graphics.setShader()
        love.graphics.setCanvas(cv); love.graphics.clear(0, 0, 0, 0)
        for _, e in ipairs(es) do e:render(camX, camY) end
        love.graphics.pop()
        local s = cv:newImageData():getString()
        return s:find('[^%z]') ~= nil
    end
    for _, f in ipairs(list) do
        gStateMachine:change('adventure', { level = 'assets/levels/' .. f })
        local st = top()
        if st.enemies and st.player then
            st.startCd = nil
            for _, e in ipairs(st.enemies) do e.dormant = nil end
            for k = 1, 6 do
                for _ = 1, 25 do st.player.invT = 99; tick() end
                -- (la cámara, en la del juego y en otros sitios del nivel: a cada uno le toca estar justo fuera)
                local lv = st.level
                local camX = math.max(0, (lv.tileW * TILE_PX - WINDOW_W) * ((k * 0.37) % 1))
                local camY = math.max(0, (lv.tileH * TILE_PX - WINDOW_H) * ((k * 0.61) % 1))
                local far = {}
                for _, e in ipairs(st.enemies) do
                    if e.alive and e.cullDraw and SL.isFar(e, camX, camY) then
                        far[#far + 1] = e; seen[e.def.name] = (seen[e.def.name] or 0) + 1
                    end
                end
                if #far > 0 and paint(far, camX, camY) then
                    for _, e in ipairs(far) do
                        if paint({ e }, camX, camY) then
                            bad[#bad + 1] = ('%s: %s a %d, %d px de la cámara'):format(f, e.def.name, e.x - camX, e.y - camY)
                        end
                    end
                end
            end
            coroutine.yield()
        end
    end
    local n, types = 0, 0
    for _, v in pairs(seen) do types = types + 1; n = n + v end
    for i = 1, math.min(20, #bad) do print('      ' .. bad[i]) end
    check('lejos', #bad == 0 and n > 0, ('%d niveles, %d tipos, %d veces: %d pintaban algo en la pantalla'):format(#list, types, n, #bad))
end

-- El MAPA del modo historia (una partida de prueba en memoria; el monstruo anda de parada en parada)
function SC.map()
    local Run, Save = require 'src/story/Run', require 'src/story/Save'
    Run.slot, Run.data = nil, Save.new('normal')                 -- (sin hueco: no se escribe nada)
    gStateMachine:change('story_map', { world = 1, node = 1 })
    local f = 0
    frameHook = function()
        f = f + 1
        if f % 70 == 0 then held.right = 'press' elseif f % 70 == 2 then held.right = nil end
    end
    measure('mapa de la historia', true)                     -- (anda: entra en zonas nuevas y llena sus cachés)
    frameHook = nil; held = {}
    gStateMachine:change('title')                                -- (antes de soltar la partida: el mapa la dibuja)
    Run.slot, Run.data = nil, nil
end

-- Los créditos: la película va muda (su reloj es el suyo, no el de la música, que en este arnés no avanza)
function SC.credits()
    gStateMachine:change('story_film', { film = 'credits' })
    local film = top().film
    film.mute = true
    -- (los escenarios vivos del medio de la película, no el cartel del título)
    local sc = film.tl.scenes
    film.t = sc[math.max(2, math.floor(#sc / 2))].t0
    measure('créditos', true)                    -- (cada escenario carga lo suyo al entrar)
end

function SC.flappy()
    gStateMachine:change('play', { difficulty = 'normal' })
    local f = 0
    frameHook = function() f = f + 1; if f % 22 == 0 then held.flap = 'press' else held.flap = nil end end
    measure('flappy')
    frameHook = nil; held = {}
end

-- Juego Libre: la 1ª visita carga todas las fichas y crea las miniaturas sobre la marcha. Cuentan los PICOS (lo que se
-- nota al entrar y al bajar por la lista), no la media; la lista se recorre entera de arriba abajo.
function SC.freeplay()
    local ModeSelectMenu = require 'src/ui/ModeSelectMenu'
    gStateMachine:change('title'); wait(30)                    -- (el fondo de los menús ya está cargado al llegar aquí)
    love.filesystem.remove('freeplay_cards.dat')               -- (la 1ª vez de verdad: sin las fichas guardadas)
    gStateMachine:change('free_play')
    stats = { upd = {}, draw = {}, calls = {}, switches = {} }
    local st = top()
    local f = 0
    frameHook = function()
        f = f + 1
        if f % 12 == 0 then top():_move(3) end
    end
    local frames = math.ceil(#st.all / 3) * 12 + 60
    wait(frames)
    frameHook = nil; held = {}
    local s = stats
    stats = nil
    local over = 0
    for i = 1, #s.upd do if s.upd[i] + (s.draw[i] or 0) > 16.7 then over = over + 1 end end
    local worst = 1
    for i = 1, #s.upd do if s.upd[i] > s.upd[worst] then worst = i end end
    print(('   el peor update es el fotograma %d'):format(worst))
    local tex = love.graphics.getStats()
    print('── juego libre, 1ª visita (' .. #st.all .. ' niveles, ' .. frames .. ' fotogramas, llega a la tarjeta ' .. top().sel .. ')')
    print(('   update  %.2f ms (p95 %.2f, máx %.2f)   dibujo %.2f ms (p95 %.2f, máx %.2f)'):format(
        avg(s.upd), pct(s.upd, 0.95), pct(s.upd, 1), avg(s.draw), pct(s.draw, 0.95), pct(s.draw, 1)))
    print(('   fotogramas de más de 16.7 ms: %d   texturas %.1f MB (%d canvases)'):format(over, tex.texturememory / 1048576, tex.canvases))
    check('tirones', pct(s.upd, 1) + pct(s.draw, 1) < 33, ('juego libre: el peor update + el peor dibujo = %.1f ms (límite 33)'):format(pct(s.upd, 1) + pct(s.draw, 1)))
    gStateMachine:change('title')
    ModeSelectMenu.clearPreviews()
end

-- Censo de la memoria: tamaño de cada tabla alcanzable desde los globales y los módulos, por su camino
local function census()
    local seen, out = {}, {}
    local walk
    local function walkFn(f, path, depth)
        if seen[f] or depth > 12 then return end
        seen[f] = true
        for i = 1, 200 do
            local nm, v = debug.getupvalue(f, i)
            if not nm then break end
            if type(v) == 'table' then walk(v, path .. '^' .. nm, depth + 1)
            elseif type(v) == 'function' then walkFn(v, path .. '^' .. nm, depth + 1) end
        end
    end
    walk = function(t, path, depth)
        if seen[t] or depth > 12 then return end
        seen[t] = true
        local n = 0
        for k, v in pairs(t) do
            n = n + 1
            local kk = type(k) == 'string' and k or ('[' .. type(k) .. ']')
            if type(v) == 'table' then walk(v, path .. '.' .. kk, depth + 1)
            elseif type(v) == 'function' then walkFn(v, path .. '.' .. kk .. '()', depth + 1) end
            if type(k) == 'table' then walk(k, path .. '.<clave>', depth + 1) end
        end
        local mt = getmetatable(t)
        if type(mt) == 'table' then walk(mt, path .. '.<mt>', depth + 1) end
        out[path] = n
    end
    walk(package.loaded, 'package.loaded', 0)
    walk(_G, '_G', 0)
    return out
end

-- Fugas: entrar varias veces seguidas en el mismo nivel
function SC.fugas()
    local path = 'assets/levels/laberinto_submarino.json'
    local m, tex = {}, {}
    local cens
    local R = math.max(6, tonumber(os.getenv('RELOADS')) or 8)
    -- (SIN el compilador de LuaJIT: el código que va compilando también cuenta como memoria de Lua, crece decenas de recargas
    --  y se vacía de golpe; 2026-12-24: con él la prueba daba de +47 a +71 KB según la suerte y sin él, 0 en 40 recargas)
    local jitWas = jit.status()
    jit.off(); jit.flush()
    for i = 1, R do
        -- (seguidas, sin el menú entre medias: su fondo cambia de nivel y la memoria sube y baja con él)
        created, measuring = {}, true
        gStateMachine:change('adventure', { level = path })
        wait(90)
        measuring = false
        if os.getenv('LEAKS') and i > 1 and love.graphics.getStats().texturememory / 1048576 - tex[i - 1] > 0.5 then
            print(('   la recarga %d sube las texturas: lo que se creó'):format(i))
            for k, v in pairs(created) do if k:match('^newImage') or k:match('^newCanvas') then print('      ', v, k) end end
        end
        m[i] = mem()
        tex[i] = love.graphics.getStats().texturememory / 1048576
        if os.getenv('LEAKS') and (i == 4 or i == R) then cens = cens or {}; cens[i] = census() end
    end
    local line = {}
    for i = 1, #m do line[#line + 1] = ('%.0f KB / %.1f MB'):format(m[i], tex[i]) end
    print('── fugas (Lua / texturas tras cada recarga): ' .. table.concat(line, '  ·  '))
    if cens then
        local g = {}
        for k, n in pairs(cens[R]) do
            local d = n - (cens[4][k] or 0)
            if d > 0 then g[#g + 1] = { k, d, n } end
        end
        table.sort(g, function(a, b) return a[2] > b[2] end)
        print('   tablas que crecen de la 4ª a la última recarga (camino, +entradas, entradas):')
        for i = 1, math.min(TOP, #g) do print(('      %+6d %6d  %s'):format(g[i][2], g[i][3], g[i][1])) end
    end
    if jitWas then jit.on() end
    -- (las tres primeras cargan cosas una vez: cachés, texturas que se piden más tarde)
    local grow = (m[R] - m[4]) / (R - 4)
    check('fugas', grow <= LIMIT_LEAK and tex[R] - tex[4] <= 0.01,
          ('de la 4ª a la %dª recarga: Lua %+.0f KB por recarga (límite %d), texturas %+.1f MB'):format(R, grow, LIMIT_LEAK, tex[R] - tex[4]))
end

local function run()
    if os.getenv('JIT') == '0' then jit.off() elseif os.getenv('JIT') == '1' then jit.on() end
    print(('JIT %s (%s)'):format(jit.status() and 'encendido' or 'apagado', jit.arch))
    local list = os.getenv('SCENES') or 'menu,level,level:assets/levels/caldera_roja.json,boss,map,credits,flappy,tormenta,fugas,freeplay'
    for item in list:gmatch('[^,]+') do
        local nm, arg = item:match('^([^:]+):?(.*)$')
        if SC[nm] then SC[nm](arg ~= '' and arg or nil) else print('escena desconocida: ' .. nm); fails = fails + 1 end
    end
    print(fails == 0 and 'TODO OK' or ('FALLAN %d'):format(fails))
    love.event.quit(fails == 0 and 0 or 1)
end

function love.load(a)
    gameLoad(a)
    if tonumber(os.getenv('SEED')) then
        math.randomseed(tonumber(os.getenv('SEED')))
        love.math.setRandomSeed(tonumber(os.getenv('SEED')))
        -- (y el reloj del juego, a pasos de 1/60 s: si no, cada partida sale distinta)
        love.timer.getTime = function() return 1000 + simFrames * DT end
        love.timer.getDelta = function() return DT end
        require('src/fx/Edge').clock = function() return love.timer.getTime() end      -- (lo guarda al cargarse)
        os.time = function() return 1700000000 end
    end
    -- (EDGE=shader|simple: el borde de contraste en ese modo — src/fx/Edge.lua —; sin él, el de este aparato)
    if os.getenv('EDGE') and os.getenv('EDGE') ~= '' then require('src/core/Settings').edge = os.getenv('EDGE') end
    for _, cb in ipairs({ 'mousemoved', 'mousepressed', 'mousereleased', 'wheelmoved', 'touchpressed', 'touchmoved', 'touchreleased', 'focus' }) do love[cb] = function() end end
    love.audio.setVolume(0)
    realInput = Input
    if os.getenv('CALLERS') then
        local mod, sep, fn = os.getenv('CALLERS'):match('^(.-)([.:])([%w_]+)$')
        local M = require(mod)
        local T = (sep == ':' and getmetatable(M) and type(getmetatable(M).__index) == 'table' and not rawget(M, fn)) and getmetatable(M).__index or M
        local f = T[fn]
        callers = {}
        -- (CALLERS_NIL=n: solo las llamadas con el argumento n — contando `self` — vacío: p. ej. CALLERS_NIL=2 con
        --  getOuterBounds = quién pide una caja SIN `into`, las que crean una tabla)
        local nilArg = tonumber(os.getenv('CALLERS_NIL'))
        T[fn] = function(...)
            if measuring and (not nilArg or select(nilArg, ...) == nil) then
                local i = debug.getinfo(2, 'Sln')
                local k = i and (i.short_src .. ':' .. (i.currentline or 0) .. ' ' .. (i.name or '?')) or '?'
                callers[k] = (callers[k] or 0) + 1
            end
            return f(...)
        end
    end
    if GP then
        -- (todos los módulos cargados: se piden antes las escenas para que estén)
        for _, m in ipairs({ 'src/states/adventure/AdventureState', 'src/world/level/Level', 'src/fx/Darkness', 'src/fx/Sky' }) do require(m) end
        if IC and os.getenv('INSTR') == '2' then GP.meter(IC.read) end
        GP.wrap()
    end
    if BP then BP.wrap() end
    if MISS then
        setmetatable(require('src/world/entities/base/Entity'), { __index = function(_, k)
            if measuring then MISS[k] = (MISS[k] or 0) + 1 end
        end })
    end
    if os.getenv('NAPS') == '0' then
        require('src/world/systems/Sim').NAP_X = math.huge
        local ET = require 'src/world/entities/base/EntityTypes'
        for _, def in pairs(ET.byName or {}) do if def.class then def.class.stepSkip = false end end
    end
    co = coroutine.create(run)
end

-- DUMP: el azar del dibujo, fijo (dos versiones pueden pedir más o menos números y no por eso jugar distinto)
local dumpCanvas
local function quietDraw()
    local r = math.random
    math.random = function(a, b) if not a then return 0.5 end; if not b then a, b = 1, a end; return math.floor((a + b) / 2) end
    gameDraw()
    math.random = r
end
-- (la huella de TODAS las entidades del nivel, también las que no se ven: sitio, velocidad y estado con todos sus decimales)
local function stateHash(st)
    local t = {}
    for i, e in ipairs(st.enemies or {}) do
        t[i] = ('%s %.17g %.17g %.17g %.17g %s %s %.17g'):format(tostring(e.typeName), e.x or 0, e.y or 0, e.vx or 0, e.vy or 0,
            tostring(e.state), tostring(e.alive), tonumber(e.u) or 0)
    end
    if os.getenv('DUMPE') then for i, l in ipairs(t) do print(('ENT %d #%d %s'):format(simFrames, i, l)) end end   -- (DUMPE=1: una a una)
    return love.data.encode('string', 'hex', love.data.hash('md5', table.concat(t, '\n')))
end
local function dumpFrame()
    local st = top()
    quietDraw()
    if not (st and st.level and st.render) then return end
    dumpCanvas = dumpCanvas or love.graphics.newCanvas(WINDOW_W, WINDOW_H)
    love.graphics.push('all'); love.graphics.origin(); love.graphics.setScissor()
    love.graphics.setCanvas(dumpCanvas); love.graphics.clear(0, 0, 0, 1)
    local g = gameDraw
    gameDraw = function() st:render() end
    quietDraw()
    gameDraw = g
    love.graphics.pop()
    local img = dumpCanvas:newImageData()
    local id = tostring(st.level.id or st.level.name or '?') .. '_' .. simFrames
    print(('HUELLA %s %s  jugador %.3f %.3f  entidades %s'):format(id, love.data.encode('string', 'hex', love.data.hash('md5', img:getString())),
        st.player and st.player.x or 0, st.player and st.player.y or 0, stateHash(st)))
    img:encode('png', 'dump_' .. (os.getenv('TAG') or 'x') .. '_' .. id .. '.png')
end

function love.update()
    if not co or coroutine.status(co) == 'dead' then return end
    local ok, err = coroutine.resume(co)
    if not ok then print('Error: ' .. tostring(err)); print(debug.traceback(co)); love.event.quit(1) end
end

function love.draw()
    -- (PROF_PART=update: mientras se mide no se dibuja — el perfil, todo del update; el perfil de LuaJIT entrega sus
    --  muestras más tarde, así que separarlas por la parte del fotograma no funciona —)
    if PROF_PART == 'update' and measuring then return end
    if DUMP and simFrames > 0 and simFrames % DUMP == 0 then return dumpFrame() end
    local t0, i0 = now(), IC and IC.read()
    if DUMP then return quietDraw() end
    if GPUT and stats then gpuWait() end
    local g0 = now()
    if drawGuard ~= nil then
        local ok, err = pcall(gameDraw)
        if not ok then drawGuard = drawGuard or tostring(err); love.graphics.reset() end
    else gameDraw() end
    if IC and stats then local d = IC.read() - i0; stats.id = (stats.id or 0) + d; stats.idL = stats.idL or {}; stats.idL[#stats.idL + 1] = d end
    if GPUT and stats then gpuWait(); stats.gpu[#stats.gpu + 1] = (now() - g0) * 1000 end
    if stats then
        stats.draw[#stats.draw + 1] = (now() - t0) * 1000
        local s = love.graphics.getStats()
        stats.calls[#stats.calls + 1] = s.drawcalls
        stats.switches[#stats.switches + 1] = s.shaderswitches + (s.canvasswitches or 0)
    end
end
