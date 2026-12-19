-- tools/tests/orrery_rules — reglas de EL PLANETARIO (types/bosses/orrery.lua) caso a caso, en su nivel real
-- (assets/levels/santuario_del_compas.json), con el reloj de compás del nivel:
--   ciclo      desde el primer cambio de frase: campanadas (0-3), aviso (4-7), ABIERTO (8 …) y cerrado
--   planetas   los de piedra son plataformas que giran: un jugador encima va con el planeta (sube con él)
--   ascua      desde la fase 2 hay planetas ascua y queman (−1); en la fase 1, ninguno
--   abierto    solo abierto se le hace daño (pisotón −1), un golpe por ocasión; cerrado, sus pinchos de arriba pinchan
--   notas      en las campanadas cae una nota en la superficie del jugador y le quita 1
--   golpe      fase 2, ciclo con golpe: la diana sigue al jugador, cae en el cambio de ciclo en ella (≤ 24 px), aplasta
--              (−2) y suelta dos ondas; luego vuelve a su sitio
--   dificultad abierto más pulsos en Fácil que en Xtra
--   alcance    desde un planeta de piedra en lo alto de su órbita, dejándose caer agachado, se cae encima del núcleo
--   red        netPackExtra → otro Planetario (cliente): fase, inicio del ciclo, notas; con el mismo reloj, los mismos
--              planetas y las mismas zonas de peligro
--
--   tools/tests/run.sh orrery_rules   (CASE=nombre)
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
Sound = setmetatable({}, { __index = function() return function() end end })
local P = require 'src/network/Protocol'
local stub = P.newInputStub()
Input = stub
local json = require 'libs/json'
local Level = require 'src/world/level/Level'
local Entities = require 'src/world/entities/Entities'
local BossZones = require 'src/world/systems/BossZones'
local BeatClock = require 'src/world/systems/BeatClock'
local Interactions = require 'src/world/entities/base/Interactions'
local PlayerAdventure = require 'src/player/PlayerAdventure'
local Difficulty = require 'src/core/Difficulty'
local T = TILE_PX
local DT = 1 / 60

local fails = 0
local function check(case, ok, msg)
    print(('%-10s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

local LEVEL = 'assets/levels/santuario_del_compas.json'
local function arena(diff)
    local f = assert(io.open(LEVEL, 'r'))
    local data = json.decode(f:read('*a')); f:close()
    local level = Level.fromData(data)
    level.difficulty = diff
    Difficulty.bind(diff and level or nil)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    level.liveEntities = es
    BossZones.link(level, es)
    local boss
    for _, e in ipairs(es) do if e.def.name == 'orrery' then boss = e end end
    boss.levelRef = level
    level.players = {}
    level.beat.t = 0
    boss:startFight(1)
    return level, es, boss
end

local BEAT = function(level) return level.beat.period / 8 end
local function at(level, beats) level.beat.t = beats * BEAT(level) end

local function step(level, es, players, secs, each, input)
    for _ = 1, math.max(1, math.floor(secs * 60 + 0.5)) do
        level.players = players
        BeatClock.update(level, DT, nil)
        level.solidBodies = Entities.solidBodies(es)
        for k in pairs(stub.state) do stub.state[k] = false end
        if input then input() end
        for _, pa in ipairs(players) do pa:update(DT, level) end
        for _, e in ipairs(es) do if e.alive then e:update(DT, level) end end
        for _, pa in ipairs(players) do Interactions.run(pa, es, {}) end
        if each and each() then return true end
    end
end
-- Pasos hasta el pulso `b` del ciclo (desde el inicio del ciclo), con el reloj de verdad
local function toBeat(level, es, boss, players, b)
    return step(level, es, players, 30, function() return boss:rel() and boss:rel() >= b end)
end
local function playerOnFloor(level, boss, dx)
    local L = boss:layout(level)
    local x = L.cx + (dx or 0)
    local pa = PlayerAdventure:new(x, L.floor - 60)
    for _ = 1, 30 do pa:update(DT, level) end
    pa.invT = 0
    return pa
end

local cases = {}

function cases.ciclo()
    local level, es, o = arena()
    if os.getenv('TRACE') then
        local L = o:layout(level)
        local x0, x1, y0, y1 = o:zoneBounds()
        print(('  zona x %d..%d y %d..%d · núcleo (%d, %d) · suelo %d · órbita centro %d ry %d rx %d/%d'):format(x0, x1, y0, y1, L.cx, L.cy, L.floor, L.oy, L.ry, L.rxA[1], L.rxA[2]))
    end
    local seen, order = {}, {}
    step(level, es, {}, 0.1)
    step(level, es, {}, 14, function()
        local r = o:rel()
        if r and r >= 0 and r < 16 then
            local st = o.state
            if order[#order] ~= st then order[#order + 1] = st end
            seen[st] = seen[st] or r
        end
        return o:rel() and o:rel() >= 16
    end)
    local ok = seen.chime and seen.open_wind and seen.open and seen.shut
        and seen.chime < 1 and math.abs(seen.open_wind - 4) < 0.2 and math.abs(seen.open - 8) < 0.2
    check('ciclo', ok, ('estados del ciclo: %s · aviso en el pulso %.1f, abierto en el %.1f'):format(table.concat(order, ' → '),
        seen.open_wind or -1, seen.open or -1))
end

function cases.planetas()
    local level, es, o = arena()
    step(level, es, {}, 0.1)
    toBeat(level, es, o, {}, 0.5)
    local parts = o:bodyParts()
    local p = parts[1]
    local b = p:getOuterBounds()
    -- un jugador de pie encima del planeta
    local pa = PlayerAdventure:new(p.px, b.y - 40)
    pa.invT = 9
    local onCount, steps, maxLift = 0, 0, 0
    local y0
    step(level, es, { pa }, 2.0, function()
        steps = steps + 1
        local q = p:getOuterBounds()
        local ob = pa:getOuterBounds()
        if math.abs((ob.y + ob.h) - q.y) < 6 and math.abs(pa.x - p.px) < 50 then onCount = onCount + 1 end
        y0 = y0 or pa.y
        maxLift = math.max(maxLift, math.abs(pa.y - y0))
        pa.invT = 9
    end)
    check('planetas', #parts == 3 and onCount >= steps * 0.85 and maxLift > T,
        ('planetas de piedra %d · el jugador va encima %d/%d pasos y se mueve %.1f casillas con él'):format(#parts, onCount, steps, maxLift / T))
end

function cases.ascua()
    local level, es, o = arena()
    step(level, es, {}, 0.1)
    local n1 = 0
    for _, p in ipairs(o:planets()) do if p.kind == 'ember' then n1 = n1 + 1 end end
    o.phase = 2
    local ember
    for _, p in ipairs(o:planets()) do if p.kind == 'ember' then ember = p end end
    local pa = PlayerAdventure:new(ember.x, ember.y)
    pa.invT = 0
    local hp0 = pa.hp
    local r = Interactions.check(pa, o)
    if r then Interactions.run(pa, es, {}) end
    check('ascua', n1 == 0 and ember ~= nil and r ~= nil and pa.hp < hp0,
        ('fase 1: ascuas %d · fase 2: una ascua; tocarla → %s, vida %d→%d'):format(n1, tostring(r), hp0, pa.hp))
end

function cases.abierto()
    local level, es, o = arena()
    step(level, es, {}, 0.1)
    local function dropOn()
        local b = o:getOuterBounds()
        local pa = PlayerAdventure:new(o.x, b.y - 30)
        pa.vy, pa.onGround, pa.invT = 500, false, 0
        pa.prevY = pa.y - 12
        return pa, o:interact(pa)
    end
    toBeat(level, es, o, {}, 1)
    local pa1, rShut = dropOn()
    toBeat(level, es, o, {}, 8.3)
    local _, rOpen = dropOn()
    local hp0 = o.hp
    o.inv = 0
    o:damage(1, 'stomp')
    local hp1 = o.hp
    o.inv = 0
    local _, rAgain = dropOn()
    check('abierto', rShut == 'kill' and rOpen == 'stomp' and hp1 == hp0 - 1 and rAgain == 'bounce',
        ('cerrado: %s (sus pinchos) · abierto: %s (vida %d→%d) · otra vez en la misma ocasión: %s'):format(
            tostring(rShut), tostring(rOpen), hp0, hp1, tostring(rAgain)))
end

function cases.notas()
    local level, es, o = arena()
    local pa = playerOnFloor(level, o, 5 * T)
    step(level, es, { pa }, 0.1)
    local hp0 = pa.hp
    local dropped, hurt, landed, landedX = false, false, nil, nil
    step(level, es, { pa }, 8, function()
        pa.x, pa.vx, pa.invT = o:layout(level).cx + 5 * T, 0, 0
        if #o.notes > 0 then dropped = true; landed, landedX = o.notes[1].ty, o.notes[1].tx end
        if pa.lastHit and pa.lastHit.part == 'note' then hurt = true; return true end
        pa.hp = hp0                                       -- (los Bloques Beep cambian: que un pincho del foso no lo acabe)
    end)
    local ob = pa:getOuterBounds()
    local real = landed ~= nil and math.abs(o:surfaceBelow(level, landedX, landed - 40) - landed) < 1
    check('notas', dropped and hurt and real,
        ('cae una nota=%s en la superficie del jugador=%s y le quita vida=%s'):format(tostring(dropped),
            tostring(real), tostring(hurt)))
end

function cases.golpe()
    local level, es, o = arena()
    o.phase = 2
    local pa = playerOnFloor(level, o, -6 * T)
    step(level, es, { pa }, 0.1)
    -- (el ciclo 1 — impar — es el del golpe)
    local markX, landed, crushed, waves
    local hp0 = pa.hp
    local prevSt
    step(level, es, { pa }, 20, function()
        if os.getenv('TRACE') and o.state ~= prevSt then print(('  r=%.2f %s hp=%d'):format(o:rel() or -1, o.state, pa.hp)); prevSt = o.state end
        pa.x, pa.vx = o:layout(level).cx - 6 * T, 0
        if o.state == 'slam_wind' then markX = o.landX end
        if o.state == 'rise' and not landed then landed = o.x; waves = #o.waves end
        if pa.lastHit and pa.lastHit.part == 'slam' then crushed = true end
        if pa.dying then pa.dying, pa.alive, pa.hp = false, true, hp0 end
        return o.state == 'shut' and landed ~= nil
    end)
    check('golpe', markX and landed and math.abs(landed - markX) <= 24 and crushed and waves == 2,
        ('diana x=%s · cae en x=%s · aplasta (−2)=%s · ondas %s'):format(tostring(markX and math.floor(markX)),
            tostring(landed and math.floor(landed)), tostring(crushed), tostring(waves)))
end

function cases.dificultad()
    local _, _, oe = arena('easy')
    local e = oe:openBeats()
    local _, _, ox = arena('xtra')
    local x = ox:openBeats()
    Difficulty.bind(nil)
    check('dificultad', e > x, ('pulsos abierto: Fácil %d · Xtra %d'):format(e, x))
end

function cases.red()
    local level, es, o = arena()
    local pa = playerOnFloor(level, o, 4 * T)
    step(level, es, { pa }, 0.1)
    toBeat(level, es, o, { pa }, 2.2)
    o.phase = 2
    local pack = o:netPack()
    local other = Entities.create({ type = 'orrery', col = o.col, row = o.row, props = {} })
    other.levelRef, other.zone = level, o.zone
    other.state = o.state
    other:netApply(pack, pack, 1)
    local same = other.phase == 2 and other.b0 == o.b0 and #other.notes == #o.notes
    local a, b = o:planets(), other:planets()
    for i = 1, #a do same = same and b[i] and math.abs(a[i].x - b[i].x) < 0.5 and math.abs(a[i].y - b[i].y) < 0.5 end
    check('red', same, ('fase, inicio del ciclo, notas %d/%d y planetas iguales en el cliente'):format(#o.notes, #other.notes))
end

-- ¿Se llega? Un jugador de pie en un planeta de piedra cuando pasa por lo más alto de su órbita — justo encima del núcleo —
-- se deja caer agachado (el planeta se atraviesa así) y cae ENCIMA del núcleo (de ahí la ocasión)
function cases.alcance()
    local level, es, o = arena()
    step(level, es, {}, 0.1)
    local L = o:layout(level)
    -- (el planeta 1, en lo alto: el ángulo de 90°)
    -- (cerca de lo más alto, un poco ANTES de pasar sobre el núcleo — va hacia la izquierda —: agacharse para bajar
    --  tarda un momento, como al jugar)
    local top
    for k = 0, 47 * 8 do local p = o:planets(o.b0 + k / 8)[1]; top = math.min(top or p.y, p.y) end
    local best
    for k = 0, 47 * 8 do
        local p = o:planets(o.b0 + k / 8)[1]
        if p.y < top + 12 and (not best or math.abs(p.x - (L.cx + 70)) < math.abs(best.x - (L.cx + 70))) then
            best = { y = p.y, x = p.x, b = o.b0 + k / 8 }
        end
    end
    at(level, best.b)
    local parts = o:bodyParts()
    local part = parts[1]
    local b = part:getOuterBounds()
    local pa = PlayerAdventure:new(part.px, b.y - 40)
    pa.invT = 99
    step(level, es, { pa }, 0.2)
    -- agachado se deja caer del planeta: cae encima del núcleo (que está justo debajo)
    local onTop = false
    local frames = 0
    step(level, es, { pa }, 1.5, function()
        frames = frames + 1
        local ob, cb = pa:getOuterBounds(), o:getOuterBounds()
        if os.getenv('TRACE') and frames % 6 == 0 then print(('  f%d pa (%.0f, pies %.0f) dropping=%s suelo=%s · núcleo x %.0f cara %.0f · planeta (%.0f, %.0f)'):format(frames, pa.x, ob.y + ob.h, tostring(pa.dropping), tostring(pa.onGround), o.x, cb.y, part.px, part.py)) end
        if math.abs(ob.y + ob.h - cb.y) < 12 and math.abs(pa.x - o.x) < cb.w / 2 + 10 then onTop = true end
        pa.invT = 99
    end, function()
        if pa.onGround then stub.state.crouch = true; if frames == 0 then stub.state.crouch_pressed = true end
        else                                              -- (cayendo: hacia el núcleo, como haría uno — lleva el impulso del planeta —)
            if pa.x < o.x - 8 then stub.state.right = true elseif pa.x > o.x + 8 then stub.state.left = true end
        end
    end)
    local gap = (b.y) - o:getOuterBounds().y
    check('alcance', onTop, ('del planeta en lo alto (su cara %.1f casillas por encima de lo alto del núcleo) se llega encima del núcleo=%s'):format(-gap / T, tostring(onTop)))
end

local ORDER = { 'ciclo', 'planetas', 'ascua', 'abierto', 'notas', 'golpe', 'dificultad', 'alcance', 'red' }
function love.load()
    local only = os.getenv('CASE')
    for _, n in ipairs(ORDER) do
        if not only or only == n then
            local ok, err = xpcall(cases[n], debug.traceback)
            if not ok then check(n, false, 'error: ' .. tostring(err)) end
        end
    end
    print(fails == 0 and 'TODO OK' or ('FALLOS: ' .. fails))
    love.event.quit(fails == 0 and 0 or 1)
end
