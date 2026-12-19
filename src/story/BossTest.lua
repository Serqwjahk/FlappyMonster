-- src/story/BossTest.lua — la PRUEBA DE EQUILIBRIO DE JEFES (herramienta de desarrollo; el usuario, 2026-12-19:
-- "una pasada completa del equilibrio de todos los jefes en sus distintas dificultades"). docs/testing/boss-balance-test.md
--
--   love . --bosstest                       todos los jefes, desde el primero y la primera dificultad
--   love . --bosstest <nivel> [dificultad]  empezando en ese nivel de jefe (y esa dificultad: easy … xtra)
--
-- Cada JEFE se juega en TODAS las dificultades, de la más fácil a la más difícil (Difficulty.ORDER); vencerlo o
-- quedarse sin vidas pasa a la siguiente; acabadas, al jefe siguiente, en el orden de la historia (cada mundo con sus
-- jefes secretos detrás; luego los que no son de un mundo, los Flappy al final). Se empieza YA dentro de la arena (el
-- `atBoss` del Boss Rush), sin tarjeta de presentación, con las vidas con que empieza la aventura en esa dificultad.
-- Teclas: F8 = saltar este intento, F9 = saltar el jefe entero (las dificultades que le quedan).
--
-- Todo se graba (src/core/BossRecorder.lua) en la carpeta de guardado:
--   bosstest/<fecha>/NN_<nivel>_<dificultad>.jsonl.gz   un intento
--   bosstest/<fecha>/session.json                         el plan y el resumen de cada intento (se reescribe al acabar cada uno)
-- El análisis: tools/bosstest/analyze.py.
local LevelCatalog = require 'src/world/level/LevelCatalog'
local Worlds       = require 'src/story/Worlds'
local Difficulty   = require 'src/core/Difficulty'
local BossRecorder = require 'src/core/BossRecorder'

local BossTest = {}

-- ¿Este nivel tiene zona de jefe? (los de prueba y las copias temporales, fuera)
local function bossLevel(f)
    return LevelCatalog.isListed(f) and not f:match('^zz_tmp_') and not f:match('^prueba_')
       and LevelCatalog.hasBossZone(f)
end

-- Los niveles, en orden: { file, flappy, event }
function BossTest.levels()
    local out, seen = {}, {}
    local function add(id)
        local f = id .. '.json'
        if seen[f] or not love.filesystem.getInfo(LevelCatalog.DIR .. '/' .. f) then return end
        if not bossLevel(f) then
            -- (un nivel sin jefe que sigue en otro que sí: la Mente del Espejo → su pelea)
            local raw = love.filesystem.read(LevelCatalog.DIR .. '/' .. f) or ''
            local nx = raw:match('"nextLevel"%s*:%s*"([^"]+)"')
            if nx then seen[f] = true; return add(nx) end
            return
        end
        seen[f] = true
        out[#out + 1] = { file = f, flappy = LevelCatalog.isFlappy(f), event = LevelCatalog.EVENTS[f] ~= nil }
    end
    for _, W in ipairs(Worlds.LIST) do
        add(W.boss)
        for _, s in ipairs(W.secrets or {}) do add(s.level) end
    end
    local rest = {}
    for _, f in ipairs(LevelCatalog.files()) do
        if not seen[f] and bossLevel(f) then rest[#rest + 1] = f end
    end
    table.sort(rest, function(a, b)
        local fa, fb = LevelCatalog.isFlappy(a), LevelCatalog.isFlappy(b)
        if fa ~= fb then return not fa end
        return a < b
    end)
    for _, f in ipairs(rest) do add(f:gsub('%.json$', '')) end
    return out
end

-- El plan: cada nivel × cada dificultad. Las dificultades de cada jefe, en ORDEN AL AZAR (2026-12-19, D2 de
-- docs/design/boss-balance-2026-12-r2.md: en orden, Fácil siempre era el primer contacto y cargaba con el aprendizaje
-- — dos derrotas en Fácil y victorias limpias en Difícil —). `seed` lo repite; `rank` = qué intento es con ese jefe
-- (1 = el primero: el análisis lo marca)
function BossTest.plan(startLevel, startDiff, seed)
    local plan = {}
    local rng = love.math.newRandomGenerator(seed or os.time())
    for _, L in ipairs(BossTest.levels()) do
        local order = {}
        for _, d in ipairs(Difficulty.ORDER) do order[#order + 1] = d end
        if not BossTest.FIXED_ORDER and os.getenv('FM_BOSSTEST_FIXED') ~= '1' then     -- (el arnés boss_test: en orden)
            for i = #order, 2, -1 do
                local j = rng:random(1, i)
                order[i], order[j] = order[j], order[i]
            end
        end
        for k, d in ipairs(order) do
            plan[#plan + 1] = { file = L.file, flappy = L.flappy, event = L.event, diff = d, rank = k }
        end
    end
    local first = 1
    if startLevel then
        local want = startLevel:gsub('%.json$', ''):match('([^/]+)$') .. '.json'
        for i, p in ipairs(plan) do
            if p.file == want and (not startDiff or p.diff == startDiff) then first = i; break end
        end
    end
    return plan, first
end

local run          -- { dir, plan, i, rec, results }

-- La versión del CÓDIGO cargado (se lee al cargar el módulo: LÖVE carga el código una vez al arrancar). La sesión de la
-- ronda 2 se grabó con el juego abierto antes de publicar la versión siguiente: decía la nueva y corría la vieja
local CODE_VERSION = (love.filesystem.read('version.txt') or '?'):gsub('%s+$', '')
BossTest.CODE_VERSION = CODE_VERSION

local function writeSession()
    local s = { version = (love.filesystem.read('version.txt') or '?'):gsub('%s+$', ''), started = run.started,
                plan = {}, results = run.results }
    s.codeVersion = CODE_VERSION
    for i, p in ipairs(run.plan) do s.plan[i] = { file = p.file, diff = p.diff, rank = p.rank } end
    love.filesystem.write(run.dir .. '/session.json', BossRecorder.encode(s) .. '\n')
end

local function finishCurrent(outcome, extra)
    local rec = run and run.rec
    if not rec or rec.done then return end
    local p = run.plan[run.i]
    local sum = rec:finish(outcome, extra)
    run.results[#run.results + 1] = { n = run.i, file = p.file, diff = p.diff, summary = sum,
                                      data = rec.path:match('([^/]+)$') .. '.jsonl.gz' }
    writeSession()
    print(('[BossTest] %s · %s → %s (%.0f s, %d muertes, %d golpes al jefe, %d recibidos)'):format(
        p.file, p.diff, outcome, sum.gameT or 0, sum.deaths or 0, sum.bossHits or 0, sum.playerHits or 0))
end

local function finishAll()
    run.over = true
    writeSession()
    print('[BossTest] terminado: ' .. love.filesystem.getSaveDirectory() .. '/' .. run.dir)
    gStateMachine:change('title')
end

-- El intento `run.i`
function BossTest._play()
    local p = run.plan[run.i]
    if not p then return finishAll() end
    local lives = Difficulty.of(p.diff, 'livesStart', 3)
    local name = ('%s/%03d_%s_%s'):format(run.dir, run.i, p.file:gsub('%.json$', ''), p.diff)
    run.rec = BossRecorder.new(name, {
        level = p.file, diff = p.diff, n = run.i, total = #run.plan, lives = lives, flappy = p.flappy, event = p.event,
        rank = p.rank, codeVersion = CODE_VERSION,
        mods = Difficulty.MODS[p.diff], playerHp = Difficulty.of(p.diff, 'playerHp', 3),
        version = (love.filesystem.read('version.txt') or '?'):gsub('%s+$', ''), date = os.date('%Y-%m-%d %H:%M:%S'),
        sampleHz = BossRecorder.SAMPLE_HZ, minionHz = BossRecorder.MINION_HZ, fullHz = BossRecorder.FULL_HZ,
    })
    local i0 = run.i
    gStateMachine:change('adventure', {
        level = LevelCatalog.DIR .. '/' .. p.file, returnTo = 'title', difficulty = p.diff, lives = lives,
        atBoss = not p.flappy and not p.event, endOnBoss = not p.event, noCard = true, bossTest = run.rec,
        onFinish = function(r)
            if run.i ~= i0 then return end
            finishCurrent('win', { time = r.time, lives = r.lives, deaths = r.deaths, hits = r.hits })
            BossTest.next(false)
        end,
        onGameOver = function()
            if run.i ~= i0 then return end
            finishCurrent('gameover')
            BossTest.next(false)
        end,
    })
end

-- Al siguiente intento (wholeBoss: salta las dificultades que le quedan a este jefe)
function BossTest.next(wholeBoss)
    local cur = run.plan[run.i]
    run.i = run.i + 1
    if wholeBoss then
        while run.plan[run.i] and run.plan[run.i].file == cur.file do run.i = run.i + 1 end
    end
    BossTest._play()
end

function BossTest.start(startLevel, startDiff)
    BossRecorder.installHooks()
    local plan, first = BossTest.plan(startLevel, startDiff)
    local stamp = os.date('%Y%m%d_%H%M%S')
    run = { dir = 'bosstest/' .. stamp, plan = plan, i = first, results = {}, started = os.date('%Y-%m-%d %H:%M:%S') }
    love.filesystem.createDirectory(run.dir)
    writeSession()
    print('[BossTest] grabando en ' .. love.filesystem.getSaveDirectory() .. '/' .. run.dir .. ' (' .. #plan .. ' intentos)')
    local disk = (love.filesystem.read('version.txt') or '?'):gsub('%s+$', '')
    if disk ~= CODE_VERSION then
        print(('[BossTest] ¡OJO! el código cargado es %s pero version.txt dice %s: reinicia el juego'):format(CODE_VERSION, disk))
    end
    BossTest._play()
end

-- La línea de arriba: dónde va la prueba
local function overlay()
    if not run or run.over then return end
    local p = run.plan[run.i]
    if not p then return end
    local txt = ('PRUEBA DE JEFES  %d/%d  ·  %s  ·  %s  ·  F8 saltar intento  ·  F9 saltar jefe'):format(
        run.i, #run.plan, p.file:gsub('%.json$', ''), p.diff)
    love.graphics.push('all')
    love.graphics.origin()
    local f = FONT_SMALL or love.graphics.getFont()
    love.graphics.setFont(f)
    local w = f:getWidth(txt) + 16
    love.graphics.setColor(0, 0, 0, 0.6)
    love.graphics.rectangle('fill', 0, 0, w, f:getHeight() + 8)
    love.graphics.setColor(1, 0.85, 0.3, 1)
    love.graphics.print(txt, 8, 4)
    love.graphics.pop()
end

-- Se instala en lugar del arranque normal (game.lua, --bosstest): carga el juego y empieza la prueba
function BossTest.install(startLevel, startDiff)
    if startDiff and not Difficulty.valid(startDiff) then startDiff = nil end
    local load0, draw0, key0, update0, quit0 = love.load, love.draw, love.keypressed, love.update, love.quit
    love.load = function(...)
        load0(...)
        -- (sin buscar actualizaciones: la prueba empieza ya)
        local top = gStateMachine:_top()
        if top and top.upd then top.upd:cancel(); top.upd = nil end
        BossTest.start(startLevel, startDiff)
    end
    love.draw = function(...)
        draw0(...)
        overlay()
    end
    love.keypressed = function(k, ...)
        if run and not run.over and (k == 'f8' or k == 'f9') then
            finishCurrent(k == 'f8' and 'skipped' or 'skipped_boss')
            BossTest.next(k == 'f9')
            return
        end
        return key0(k, ...)
    end
    -- (salir de la partida por la pausa → el título: el intento queda como abandonado)
    love.update = function(dt, ...)
        update0(dt, ...)
        if run and not run.over and run.rec and not run.rec.done and not run.rec.st then
            local top = gStateMachine:_top()
            if top and not top.player then
                run.leftT = (run.leftT or 0) + dt
                if run.leftT > 0.5 then finishCurrent('quit'); run.over = true; writeSession() end
            else
                run.leftT = 0
            end
        end
    end
    love.quit = function(...)
        if run and not run.over then finishCurrent('closed'); writeSession() end
        if quit0 then return quit0(...) end
    end
end

return BossTest
