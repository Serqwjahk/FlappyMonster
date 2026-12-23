-- tools/tests/pinechopper_rules — reglas del TALAPINOS (docs/design/flappy-plan-8-pine-chopper.md, docs/bosses/pinechopper.md), en una
-- sala Flappy con nieve honda y dos ramas nevadas hecha aquí, tras la entrada del jefe:
--   vida        12 de vida con un jugador; la dificultad la escala (`bossHp`)
--   chapa       fuera de la ventana, la ráfaga se para y no le hace nada (clang); la bomba devuelta tampoco
--   sierra      avisa 1,3 s a la altura del jugador, que ya no cambia; cruza al otro lado; −1; se esquiva por encima o por debajo
--   troncos     3, avisados (0,8 s de marca) y uno detrás de otro; −1; la ráfaga los parte; en la fase 2, 5 en fila y un hueco
--   sombrilla   el paraguas del jugador: los troncos resbalan
--   atasco      una carga de nieve de una rama de verdad, cruzando, lo atasca donde está; sus troncos no
--   ocasion     cuánto tiempo hay para pasar bajo cada rama y que la nieve le dé: 1,2 s o más en Fácil y Normal, en la de su lado y en la otra; en
--               las cinco dificultades
--   marca       la marca bajo la rama dice la verdad: dorada = pasar AHORA le da; sin dorar, no; en su entrada también sale
--   recarga     al rugir la sierra las ramas se llenan (una vez por pasada); con el jugador debajo, espera a que sirva
--   ventana     atascado, la ráfaga le quita su carga; un golpe por ventana; dura lo del diseño (4,5 / 4 s); no hace daño
--   bombas      tose una al segundo de atascarse; devuelta, −2; en reposo también lanza una
--   paraguas    fase 2: la primera carga le cierra el paraguas, la siguiente lo atasca; al soltarse lo abre otra vez; la bomba lo cierra
--   vuelta      fase 2: la sierra vuelve, a otra altura y avisando otra vez
--   contacto    sierra y cabina −1 (mirando a los dos lados); los zancos, nada; atascado, nada
--   giro        se gira una sola vez al cruzar
--   entrada     sale andando, la rama le echa la nieve encima y sacude el puño; nadie sale herido
--   huye · paquete · risa   como los otros jefes Flappy
-- Y su etapa (assets/levels/taiga_talapinos.json, el nivel de verdad):
--   etapa_jefe  un piloto sencillo llega a la arena sin morir; vencido a la fuerza, vuela a la meta
--   pelea       en la arena de verdad, un piloto que solo aletea le gana usando las ramas
--
--   tools/tests/run.sh pinechopper_rules   (CASE=nombre: solo ese)
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
Sound = setmetatable({ play = function() end, playAt = function() end },
                     { __index = function() return function() end end })
local P = require 'src/network/Protocol'
local stub = P.newInputStub()
Input = stub
local Level = require 'src/world/level/Level'
local Entities = require 'src/world/entities/Entities'
local Interactions = require 'src/world/entities/base/Interactions'
local PlayerAdventure = require 'src/player/PlayerAdventure'
local Difficulty = require 'src/core/Difficulty'
local BossZones = require 'src/world/systems/BossZones'
local Mud = require 'src/world/systems/FlightMud'
local T = TILE_PX
local DT = 1 / 60
local W, H = 36, 11

local fails = 0
local function check(case, ok, msg)
    print(('%-10s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

local function player(level, x, y, vy)
    for k in pairs(stub.state) do stub.state[k] = false end
    local pa = PlayerAdventure:new(x, y)
    pa.flight, pa.vy = true, vy or 0
    level.players[#level.players + 1] = pa
    return pa
end

-- Sala Flappy con nieve honda, W x H sin suelo, zona de jefe en las columnas 9..28; el jefe tras su entrada (zona 'fight')
local function fight(diff, extra, spy)
    local tiles = {}
    for r = 1, H do
        tiles[r] = {}
        for c = 1, W do tiles[r][c] = 0 end
    end
    local ents = { { type = 'pinechopper', col = 24, row = 5 }, { type = 'snowbranch', col = 14, row = 1, props = { side = 'right' } },
        { type = 'snowbranch', col = 22, row = 1, props = { side = 'left' } } }
    for _, e in ipairs(extra or {}) do ents[#ents + 1] = e end
    local level = Level.fromData({ name = 'talapinos', width = W, height = H, playerStart = { 3, 5 }, tiles = tiles,
        flappy = true, mud = 'snow', difficulty = diff,
        bossZones = { { id = 1, col = 9, row = 1, w = 20, h = 11, music = 'netcopter_boss' } },
        entities = ents })
    level.difficulty = diff
    Difficulty.bind(level)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    local boss
    for _, e in ipairs(es) do
        if e.def.name == 'pinechopper' then boss = e end
        if e.wantsLevel then e.levelRef = level end
    end
    level.liveEntities, level.players = es, {}
    local pa = player(level, 11 * T, 5 * T, 0)
    pa.invT = 0
    local ctrl = BossZones.newController(level, es)
    local z = boss.zone
    for _ = 1, 10 * 60 do
        ctrl:update(DT)
        for _, e in ipairs(es) do if e.alive then e:update(DT, level) end end
        if spy then spy(boss, es) end
        if z.state == 'fight' then break end
    end
    return level, es, boss, pa, ctrl, z
end
-- Pasos de la pelea: entidades (con ctrl, la zona); el jugador se queda donde se le pone (hold lo recoloca)
local function run(level, es, secs, stop, ctrl, hold)
    for _ = 1, math.floor(secs * 60) do
        if hold then hold() end
        if ctrl then ctrl:update(DT) end
        for _, e in ipairs(es) do if e.alive then e:update(Difficulty.dt(e, DT), level) end end      -- (el ritmo de cada dificultad: Sim)
        for _, pa in ipairs(level.players) do Interactions.run(pa, es, {}) end
        if stop and stop() then return true end
    end
    return false
end
local function holdAt(pa, x, y)
    return function()
        pa.x, pa.y, pa.vy = x, y, 0
        if (pa.invT or 0) > 0 then pa.invT = math.max(0, pa.invT - DT) end
    end
end
-- Espía Sound.play mientras corre fn(): → cuántas veces sonó cada nombre
local function heard(fn)
    local counts, real = {}, Sound.play
    Sound.play = function(name) counts[name] = (counts[name] or 0) + 1 end
    local ok, err = pcall(fn)
    Sound.play = real
    if not ok then error(err) end
    return counts
end
local function liveOf(es, name)
    local out = {}
    for _, e in ipairs(es) do if e.def.name == name and e.alive and e.state ~= 'reserve' then out[#out + 1] = e end end
    return out
end
-- Quieto en su sitio, sin atacar ni bombas (para las pruebas de una regla sola)
local function calm(boss, side)
    boss:setRest(side or 1)
    boss:enter('stand')
    boss.holdT, boss.bombT, boss.inv, boss.umb = 99, 99, 0, false
end
-- Atascado ya, en el sitio de siempre
local function jammed(boss, side)
    calm(boss, side)
    boss:jam()
end
-- Las ramas de la sala, sin nieve mientras no se diga otra cosa (o cargadas)
local function branches(es, full)
    local l = liveOf(es, 'snowbranch')
    for _, b in ipairs(l) do b.state, b.deadTimer = full and 'ready' or 'empty', full and 0 or -999 end
    return l
end
-- Le suelta la carga de la rama `b` justo encima
local function dropOn(level, es, boss, b, hold)
    b.state, b.deadTimer = 'ready', 0
    boss.x = b.x0
    b.state = 'fall'
    return run(level, es, 1.5, function() return b.state ~= 'fall' end, nil, hold)
end
-- Una ráfaga del jugador en (x, y) hacia dir, con potencia p: los pasos de PlayerFlight hasta que se acaba
local function burst(level, pa, x, y, dir, p)
    pa.bursts = { { x = x, y = y, dir = dir, power = p or 1, dist = 0, hit = {} } }
    for _ = 1, 120 do
        pa:updateBursts(DT, level)
        if #pa.bursts == 0 then break end
    end
end

local cases = {}

function cases.vida()
    local _, _, boss, _, _, z = fight(nil)
    check('vida', z.state == 'fight' and boss.hpMax == 12 and boss.hp == 12 and boss:isActive(),
        ('12 de vida con un jugador: zona %s, vida %d/%d, estado %s'):format(z.state, boss.hp, boss.hpMax, boss.state))
    local _, _, b2 = fight('extreme')
    local want = math.max(1, math.floor(12 * Difficulty.k('bossHp') + 0.5))
    check('vida', b2.hpMax == want, ('extremo: %d (esperado %d)'):format(b2.hpMax, want))
    Difficulty.bind(nil)
end

function cases.chapa()
    local level, es, boss, pa = fight(nil)
    calm(boss); branches(es)
    local hp0 = boss.hp
    local snd = heard(function() burst(level, pa, boss.x - 5 * T, boss.y, 1, 3) end)
    check('chapa', boss.hp == hp0 and (snd.clang or 0) >= 1 and not boss:canHurt(), ('de pie, ráfaga de 3: %d → %d, clang %d'):format(hp0, boss.hp, snd.clang or 0))
    boss:damage(2, 'reflect')
    boss:enter('saw_warn'); boss:onSpecialHit(3, pa)
    check('chapa', boss.hp == hp0, ('bomba devuelta y avisando: %d → %d'):format(hp0, boss.hp))
end

-- Una pasada de la sierra con el jugador en (x, y) → la altura fijada, los s de aviso, la vida perdida
local function pass(level, es, boss, pa, x, y, y2)
    calm(boss, boss.side); boss.holdT, boss.next = 0, 'saw'
    pa.invT, pa.hurtT, pa.hp = 0, 0, 3
    local warn, line, moved, from = 0, nil, 0, boss.x
    local px, py = x, y
    run(level, es, 8, function()
        if boss.state == 'saw_warn' then
            warn = warn + DT
            if not line then line = boss.laneY; py = y2 or y end
        end
        if line and boss.state == 'saw' then moved = math.max(moved, math.abs(boss.laneY - line)) end
        if pa.hp < 3 then return true end
        return line ~= nil and boss.state ~= 'saw_warn' and boss.state ~= 'saw'
    end, nil, function() pa.x, pa.y, pa.vy = px, py, 0 end)
    return line, warn, 3 - pa.hp, moved, from
end
function cases.sierra()
    local level, es, boss, pa = fight(nil)
    branches(es)
    for _, y in ipairs({ 2.5 * T, 5.5 * T, 9 * T }) do
        calm(boss, 1)
        local line, warn, lost, moved = pass(level, es, boss, pa, 18 * T, y)
        check('sierra', lost == 1 and moved < 1 and math.abs(warn - 1.3) < 0.05 and line and math.abs(line - y) < 1.8 * T,
            ('a y=%.0f: línea %.0f, aviso %.2f s, vida −%d'):format(y, line or -1, warn, lost))
        -- se esquiva: tras fijar la altura, por donde queda sitio
        calm(boss, 1)
        local away = (y > 5.6 * T) and 1.2 * T or ((y > 4 * T) and 1.0 * T or 9.2 * T)
        local _, _, l2 = pass(level, es, boss, pa, 18 * T, y, away)
        check('sierra', l2 == 0 and boss.side == -1 and boss.state == 'stand' and math.abs(boss.x - boss:restX(-1)) < 4,
            ('esquivada en y=%.0f: vida −%d; llega al otro lado (%s)'):format(away, l2, boss.state))
    end
end

local function logs(es) return liveOf(es, 'loglob') end
function cases.troncos()
    local level, es, boss, pa = fight(nil)
    branches(es); calm(boss, 1)
    boss.holdT, boss.next = 0, 'throw'
    pa.invT = 999
    local n, warnT, landed, first = 0, {}, {}, nil
    run(level, es, 6, function()
        local l = logs(es)
        n = math.max(n, #l)
        for _, e in ipairs(l) do
            if e.state == 'warn' then warnT[e] = (warnT[e] or 0) + DT end
            if e.state == 'hit' and not landed[e] then landed[e] = true; landed[#landed + 1] = { t = boss.fightT, x = e.x0 } end
        end
        return #landed >= 3 and #l == 0
    end, nil, holdAt(pa, 14 * T, 5 * T))
    local wmin = 9; for _, t in pairs(warnT) do wmin = math.min(wmin, t) end
    local order = #landed == 3 and landed[2].x ~= landed[1].x and landed[3].x ~= landed[2].x
    check('troncos', n == 3 and #landed == 3 and order and wmin >= 0.78, ('fase 1: %d a la vez, %d caen, aviso %.2f s'):format(n, #landed, wmin))
    local aimed = false; for _, l in ipairs(landed) do if math.abs(l.x - 14 * T) < 20 then aimed = true end end
    check('troncos', aimed, 'uno cae donde estaba el jugador')
    -- da: −1
    calm(boss, 1); boss.holdT, boss.next = 0, 'throw'; pa.invT, pa.hp = 0, 3
    run(level, es, 5, function() return pa.hp < 3 end, nil, holdAt(pa, 14 * T, 6 * T))
    check('troncos', pa.hp == 2, ('uno que da: 3 → %d'):format(pa.hp))
    -- la ráfaga lo parte
    run(level, es, 5, function() return #logs(es) == 0 end, nil, holdAt(pa, 26 * T, 2 * T)); pa.invT = 999
    calm(boss, 1); boss.holdT, boss.next = 0, 'throw'
    local log
    run(level, es, 5, function() for _, e in ipairs(logs(es)) do if e.state == 'fall' then log = e end end return log end, nil, holdAt(pa, 14 * T, 6 * T))
    run(level, es, 0.2, nil, nil, holdAt(pa, 14 * T, 6 * T))
    local lx, ly = log:loadPos()
    burst(level, pa, lx - 30, ly, 1, 1)
    check('troncos', log.state ~= 'fall', 'la ráfaga lo parte: ' .. log.state)
    -- fase 2: 5 en fila y un hueco, siempre a mano
    run(level, es, 5, function() return #logs(es) == 0 end, nil, holdAt(pa, 14 * T, 6 * T))
    local worst, five = 0, true
    for i = 1, 12 do
        boss.hp = 5
        calm(boss, i % 2 == 0 and 1 or -1); boss.holdT, boss.next = 0, 'throw'
        local px = (boss.side > 0 and 10 or 16) * T + (i % 6) * 1.6 * T
        local xs = {}
        run(level, es, 6, function()
            if #xs == 0 then for _, e in ipairs(logs(es)) do xs[#xs + 1] = e.x0 end end
            return #xs > 0 and #logs(es) == 0
        end, nil, holdAt(pa, px, 6 * T))
        if #xs ~= 5 then five = false end
        table.sort(xs)
        -- el sitio libre más cercano (que quepa el jugador: a más de 44 + 40 px de cada tronco)
        local best = 1e9
        for x = boss.zone.x0 + 40, boss.zone.x1 - 40, 8 do
            local ok = math.abs(x - boss.x) > 220
            for _, l in ipairs(xs) do if math.abs(l - x) < 90 then ok = false end end
            if ok then best = math.min(best, math.abs(x - px)) end
        end
        worst = math.max(worst, best)
    end
    check('troncos', five and worst < 5.2 * T, ('fase 2: 5 troncos; el hueco, como mucho a %.1f casillas'):format(worst / T))
end

function cases.sombrilla()
    local level, es, boss, pa = fight(nil)
    branches(es); calm(boss, 1); boss.holdT, boss.next = 0, 'throw'
    pa:grantEffect('umbrella'); pa.invT, pa.hp = 0, 3
    local shed = false
    run(level, es, 5, function() for _, e in ipairs(logs(es)) do if e.state == 'hit' and e.hitY < 7 * T then shed = true end end; return shed and #logs(es) == 0 end,
        nil, holdAt(pa, 14 * T, 6 * T))
    check('sombrilla', shed and pa.hp == 3, ('con paraguas resbalan: vida %d'):format(pa.hp))
end

function cases.atasco()
    local level, es, boss, pa = fight(nil)
    local br = branches(es)
    pa.invT = 999
    -- cruzando de verdad bajo la rama de la derecha, soltada durante el aviso
    calm(boss, 1); boss.holdT, boss.next = 0, 'saw'
    local right = br[1].x0 > br[2].x0 and br[1] or br[2]
    local armed, x
    run(level, es, 6, function()
        if boss.state == 'saw_warn' and not armed and boss.deadTimer > 0.4 then armed = true; right.state, right.deadTimer = 'warn', 0 end
        return boss.state == 'jam' or boss.state == 'stand' and armed
    end, nil, holdAt(pa, 11 * T, 6 * T))
    x = boss.x
    check('atasco', boss.state == 'jam' and math.abs(boss.x - right.x0) < 220 and right.state == 'hit', ('cruzando bajo la rama: %s en x=%.0f (rama %.0f)'):format(boss.state, boss.x, right.x0))
    run(level, es, 1, nil, nil, holdAt(pa, 11 * T, 6 * T))
    check('atasco', boss.state == 'jam' and boss.x == x, 'se queda donde está')
    -- un tronco suyo encima no lo atasca
    calm(boss, 1)
    local log = boss:freeMinion(level, 'loglob')
    log:toss(boss.x, boss.y, boss.x, 0)
    run(level, es, 4, function() return not log.alive end, nil, holdAt(pa, 11 * T, 6 * T))
    check('atasco', boss.state == 'stand' and not log.alive, 'su propio tronco no: ' .. boss.state)
    -- y quieto en su sitio no hay rama encima
    check('atasco', math.abs(boss:restX(1) - right.x0) > 200, 'en su sitio no tiene rama encima')
end

-- Cruza de lado a lado con el jugador lejos; a los `at` s de empezar el aviso se suelta la rama `b` → ¿le dio?; ¿qué decía la marca?
local function pass(diff, hp, side, which, at)
    local level, es, boss, pa = fight(diff)
    local br = branches(es)
    table.sort(br, function(a, b) return a.x0 < b.x0 end)
    pa.invT = 999
    calm(boss, side)
    boss.hp = hp or boss.hp
    boss.holdT, boss.next = 0, 'saw'
    local b, t, said, hit, done = br[which], nil, nil, false, false
    run(level, es, 8, function()
        if boss.state == 'saw_warn' and not t then t = 0 elseif t then t = t + DT end
        if t and not done then
            for _, o in ipairs(br) do o.state, o.deadTimer = 'ready', 0 end
            if t >= at then
                done = true
                for _, m in ipairs(boss.useMarks and boss:useMarks() or {}) do if m.x == b.x0 then said = m.now end end
                for _, o in ipairs(br) do if o ~= b then o.state, o.deadTimer = 'empty', -999 end end
                b.state, b.deadTimer = 'warn', 0
            end
        end
        if done and b.state == 'hit' then
            hit = boss.state == 'jam'
            return true
        end
        return false
    end, nil, holdAt(pa, 18 * T, 6 * T))
    return hit, said
end
local PASS = {}
local function sweep(diff, side, which)
    local key = tostring(diff) .. side .. which
    if PASS[key] then return PASS[key] end
    local r = { n = 0, lies = {} }
    for i = 0, 50 do
        local at = i * 0.08
        local hit, said = pass(diff, nil, side, which, at)
        if hit then r.n = r.n + 1; r.first, r.last = r.first or at, at end
        if (said == true) ~= hit then r.lies[#r.lies + 1] = ('%.2f'):format(at) end
    end
    PASS[key] = r
    return r
end
local DIFFS = { 'easy', 'normal', 'hard', 'extreme', 'xtra' }
function cases.ocasion()
    for _, d in ipairs(DIFFS) do
        local near, far = sweep(d, 1, 2), sweep(d, 1, 1)
        local min = (d == 'easy' or d == 'normal') and 1.2 or d == 'xtra' and 0.7 or 1.1       -- (Xtra: empieza enfadado, va más deprisa)
        check('ocasion', near.n * 0.08 >= min and far.n * 0.08 >= min, ('%s: la de su lado %.2f s (de %.2f a %.2f del aviso), la otra %.2f s (de %.2f a %.2f)'):format(
            d, near.n * 0.08, near.first or 0, near.last or 0, far.n * 0.08, far.first or 0, far.last or 0))
    end
end
function cases.marca()
    for _, d in ipairs({ 'normal', 'extreme' }) do
        for w = 1, 2 do
            local r = sweep(d, 1, w)
            -- (en los bordes, un paso de más o de menos)
            check('marca', r.n > 0 and #r.lies <= 2, ('%s, rama %d: %d momentos buenos; la marca se equivoca en %d (%s)'):format(d, w, r.n, #r.lies, table.concat(r.lies, ' ')))
        end
    end
    -- en su entrada: sobre la rama que le va a caer; en calma, ninguna
    local seen, wrong = false, false
    local level, es, boss = fight(nil, nil, function(b)
        local m = b.useMarks and b:useMarks() or {}
        if b.state == 'intro' and #m == 1 and m[1].now then seen = true end
        if #m > 1 or b.state == 'intro' and m[1] and m[1].x < 20 * T then wrong = true end       -- (nunca la otra)
    end)
    calm(boss, 1); branches(es, true)
    check('marca', seen and not wrong and #(boss.useMarks and boss:useMarks() or { 1 }) == 0, 'en su entrada, solo la que le cae; quieto, ninguna')
    -- al empezar el aviso (Normal), las dos: la de su lado, en azul hasta que toque
    local lv, all, b2, p2 = fight('normal')
    branches(all, true); p2.invT = 999
    calm(b2, 1); b2.holdT, b2.next = 0, 'saw'
    run(lv, all, 3, function() return b2.state == 'saw_warn' and b2.deadTimer > 0 end, nil, holdAt(p2, 18 * T, 6 * T))
    local m = b2:useMarks()
    check('marca', #m == 2 and not m[1].now and not m[2].now, ('al empezar el aviso: %d marcas, sin dorar'):format(#m))
end
function cases.recarga()
    local level, es, boss, pa = fight(nil)
    local br = branches(es)
    table.sort(br, function(a, b) return a.x0 < b.x0 end)
    pa.invT = 999
    calm(boss, 1); boss.holdT, boss.next = 0, 'saw'
    run(level, es, 3, function() return boss.state == 'saw_warn' and boss.deadTimer > 0.1 end, nil, holdAt(pa, 18 * T, 6 * T))
    check('recarga', br[1].state == 'ready' and br[2].state == 'ready', ('al rugir la sierra: %s y %s'):format(br[1].state, br[2].state))
    for _, b in ipairs(br) do b.state, b.deadTimer = 'empty', -999 end
    run(level, es, 4, function() return boss.state == 'stand' end, nil, holdAt(pa, 18 * T, 6 * T))
    check('recarga', br[1].state == 'empty' and br[2].state == 'empty', 'una vez por pasada')
    -- el jugador, ya debajo de la de su lado: se llena cuando sirve, y le da
    calm(boss, 1); boss.holdT, boss.next = 0, 'saw'
    for _, b in ipairs(br) do b.state, b.deadTimer = 'empty', -999 end
    run(level, es, 6, function() return boss.state == 'jam' or boss.state == 'saw' and boss.x < 12 * T end, nil, holdAt(pa, br[2].x0 - 1.8 * T, 9 * T))
    check('recarga', boss.state == 'jam', 'esperando bajo la rama vacía, la nieve le da: ' .. boss.state)
end

function cases.ventana()
    local level, es, boss, pa = fight(nil)
    branches(es); jammed(boss)
    local hp0 = boss.hp
    check('ventana', boss:canHurt() and #boss:weakMarks() == 1, 'atascado se le puede dar, y lo enseña')
    burst(level, pa, boss.x - 5 * T, boss.y, 1, 3)
    check('ventana', boss.hp == hp0 - 3, ('ráfaga de 3: %d → %d'):format(hp0, boss.hp))
    run(level, es, 0.5, nil, nil, holdAt(pa, 11 * T, 2 * T))
    local hp1 = boss.hp
    boss:onSpecialHit(3, pa)
    check('ventana', boss.hp == hp1, ('un golpe por ventana: %d → %d'):format(hp1, boss.hp))
    check('ventana', run(level, es, 1.0, function() return boss.state ~= 'jam' end, nil, holdAt(pa, 11 * T, 2 * T)), 'tras el golpe se suelta pronto: ' .. boss.state)
    for ph = 1, 2 do
        boss.hp = ph == 1 and 12 or 5
        jammed(boss)
        local open = 0
        run(level, es, 8, function() if boss:canHurt() then open = open + DT end; return boss.state ~= 'jam' end, nil, holdAt(pa, 11 * T, 3 * T))
        local want = ph == 1 and 4.5 or 4
        check('ventana', math.abs(open - want) < 0.1, ('fase %d: abierta %.2f s (%.1f)'):format(ph, open, want))
    end
end

function cases.bombas()
    local level, es, boss, pa = fight(nil)
    branches(es); jammed(boss)
    pa.invT = 999
    local t = 0
    run(level, es, 3, function() t = t + DT; return #liveOf(es, 'glowbomb') > 0 end, nil, holdAt(pa, 14 * T, 6 * T))
    local b = liveOf(es, 'glowbomb')[1]
    check('bombas', b and math.abs(t - 1) < 0.1 and math.abs(b.tx - 14 * T) < T, ('la tose al %.2f s, hacia el jugador'):format(t))
    run(level, es, 0.5, nil, nil, holdAt(pa, 14 * T, 9 * T))
    local hp0 = boss.hp
    b:onReflect(pa)
    run(level, es, 2.5, function() return not b.alive end, nil, holdAt(pa, 11 * T, 9 * T))
    check('bombas', boss.hp == hp0 - 2, ('devuelta: %d → %d'):format(hp0, boss.hp))
    calm(boss, 1); boss.bombT = 0.1
    run(level, es, 0.3, nil, nil, holdAt(pa, 14 * T, 6 * T))
    check('bombas', #liveOf(es, 'glowbomb') == 1 and boss.state == 'stand', 'en reposo también lanza una')
end

function cases.paraguas()
    local level, es, boss, pa = fight(nil)
    local br = branches(es)
    pa.invT = 999
    local hold = holdAt(pa, 11 * T, 9 * T)
    boss.hp = 5
    jammed(boss)
    run(level, es, 8, function() return boss.state == 'stand' end, nil, hold)
    check('paraguas', boss.umb == true, 'fase 2: al soltarse lo abre')
    boss.holdT, boss.bombT = 99, 99
    
    local b = br[1]
    local function under() boss:enter('saw'); boss.x = b.x0; boss.sawX1 = b.x0 - 9999 end
    under(); b.state, b.deadTimer = 'fall', 0
    run(level, es, 1.5, function() return b.state ~= 'fall' end, nil, function() hold(); boss.x = b.x0 end)
    check('paraguas', boss.umb == false and boss.state == 'saw', ('la primera carga se lo cierra: %s'):format(boss.state))
    b.state, b.deadTimer = 'fall', 0
    run(level, es, 1.5, function() return b.state ~= 'fall' end, nil, function() hold(); if boss.state == 'saw' then boss.x = b.x0 end end)
    check('paraguas', boss.state == 'jam', 'la segunda lo atasca: ' .. boss.state)
    calm(boss, 1); boss.umb = true
    local hp0 = boss.hp
    boss:damage(2, 'reflect')
    check('paraguas', boss.umb == false and boss.hp == hp0, ('la bomba devuelta se lo cierra: vida %d → %d'):format(hp0, boss.hp))
    boss.umb = true; burst(level, pa, boss.x - 5 * T, boss.y, 1, 2)
    check('paraguas', boss.umb == false and boss.hp == hp0, 'y la ráfaga')
end

function cases.vuelta()
    local level, es, boss, pa = fight(nil)
    branches(es); pa.invT = 999
    local function order(hp)
        boss.hp = hp
        calm(boss, 1); boss.holdT, boss.next = 0, 'saw'
        local seq, lanes = {}, {}
        run(level, es, 14, function()
            if seq[#seq] ~= boss.state then
                seq[#seq + 1] = boss.state
                if boss.state == 'saw' then lanes[#lanes + 1] = boss.laneY end
            end
            return #seq > 1 and boss.state == 'stand'
        end, nil, function() pa.x, pa.y, pa.vy = 18 * T, (#lanes == 0 and 3 or 9) * T, 0 end)
        return table.concat(seq, ' '), lanes
    end
    local a = order(12)
    local b, lanes = order(5)
    check('vuelta', a == 'saw_warn saw stand' or a == 'stand saw_warn saw stand', 'fase 1: ' .. a)
    check('vuelta', b:find('saw_warn saw saw_warn saw stand', 1, true) and #lanes == 2 and math.abs(lanes[1] - lanes[2]) > T and boss.side == 1,
        ('fase 2: %s; alturas %.0f y %.0f'):format(b, lanes[1] or 0, lanes[2] or 0))
end

function cases.contacto()
    local level, es, boss, pa = fight(nil)
    branches(es)
    for _, side in ipairs({ 1, -1 }) do
        for i, n in ipairs({ 'sierra', 'cabina' }) do
            calm(boss, side)
            pa.invT, pa.hurtT, pa.hp = 0, 0, 3
            local c = boss:contactBoxes()[i]
            run(level, es, 0.1, function() return pa.hp < 3 end, nil, holdAt(pa, c.x + c.w / 2, c.y + c.h / 2))
            check('contacto', pa.hp == 2, ('%s, lado %d: 3 → %d'):format(n, side, pa.hp))
        end
    end
    calm(boss, 1)
    pa.invT, pa.hurtT, pa.hp = 0, 0, 3
    boss.y = 4 * T; boss.laneY = boss.y
    run(level, es, 0.5, nil, nil, function() boss.y = 4 * T; pa.x, pa.y, pa.vy = boss.x, 9 * T, 0 end)
    check('contacto', pa.hp == 3, ('entre los zancos, nada: 3 → %d'):format(pa.hp))
    jammed(boss)
    pa.invT, pa.hurtT, pa.hp = 0, 0, 3
    run(level, es, 0.6, nil, nil, holdAt(pa, boss.x, boss.y))
    check('contacto', pa.hp == 3, ('atascado, nada: 3 → %d'):format(pa.hp))
end

function cases.giro()
    local level, es, boss, pa = fight(nil)
    branches(es); pa.invT = 999
    calm(boss, 1); boss.holdT, boss.next = 0, 'saw'
    local turns, face, seen = 0, boss:face(), false
    run(level, es, 8, function()
        if boss:face() ~= face then turns, face = turns + 1, boss:face() end
        if boss.state == 'saw' then seen = true end
        return seen and boss.state == 'stand'
    end, nil, holdAt(pa, 18 * T, 3 * T))
    check('giro', turns == 1 and boss.side == -1 and boss:face() == 1, ('cruza y se gira %d vez; mira al centro'):format(turns))
end

function cases.entrada()
    local seen, jamAt, snd = {}, nil, nil
    local hp
    snd = heard(function()
        local _, _, boss, pa = fight(nil, nil, function(b, es)
            if b.state == 'intro' then
                seen.x0 = seen.x0 or b.x
                if b:snowed() and not jamAt then jamAt = b.deadTimer; seen.bx = b.x end
                for _, e in ipairs(es) do if e.def.name == 'snowbranch' and e.state == 'hit' and not seen.hit then seen.hit = b.deadTimer; seen.brx = e.x0 end end
                seen.pose = seen.pose or (b:pilotPose() == 'angry')
            end
        end)
        hp = pa.hp
    end)
    check('entrada', jamAt and seen.hit and math.abs(jamAt - seen.hit) < 0.1 and math.abs(seen.bx - seen.brx) < 40,
        ('la nieve le cae al %.2f s; él, cubierto al %.2f'):format(seen.hit or -1, jamAt or -1))
    check('entrada', seen.pose and (snd.cough or 0) >= 1 and hp == 3, 'tose, sacude el puño, y nadie sale herido')
end

function cases.huye()
    local level, es, boss, pa, ctrl, z = fight(nil)
    pa.invT = 999
    calm(boss, 1); boss.holdT, boss.next = 0, 'throw'
    run(level, es, 1.2, nil, ctrl, holdAt(pa, 11 * T, 9 * T))
    jammed(boss)
    boss:damage(boss.hp)
    local n = #logs(es)
    local seen, order = {}, {}
    run(level, es, 30, function()
        if not seen[boss.state] then order[#order + 1] = boss.state end
        seen[boss.state] = true
        return not boss.alive
    end, ctrl)
    check('huye', n == 0, 'sin troncos tras la derrota: ' .. n)
    check('huye', seen.dying_hold and seen.fleeing and boss.state == 'dead' and boss.x > z.x1 and z.state == 'cleared',
        table.concat(order, ' → ') .. ', zona ' .. z.state)
end

function cases.paquete()
    local level, es, boss, pa = fight(nil)
    calm(boss, -1); boss.umb = true; boss.laneY = 300
    boss:enter('saw_warn')
    local _, _, cl = fight(nil)
    cl.x, cl.y, cl.state, cl.deadTimer = boss.x, boss.y, boss.state, boss.deadTimer
    local pk = boss:netPack()
    cl:netApply(pk, pk, 1)
    local a, b = boss:contactBoxes()[1], cl:contactBoxes()[1]
    check('paquete', cl.umb == true and cl.laneY == 300 and cl:face() == boss:face() and math.abs(a.x - b.x) <= 1 and cl:bossPhase() == boss:bossPhase(),
        ('cliente: paraguas %s, línea %s, mira %d'):format(tostring(cl.umb), tostring(cl.laneY), cl:face()))
    local log, lc = boss:freeMinion(level, 'loglob'), nil
    log:toss(700, 300, 900, 0.4)
    for _, e in ipairs(select(2, fight(nil))) do if e.def.name == 'loglob' then lc = e; break end end
    lc.x, lc.y, lc.state, lc.deadTimer, lc.alive = log.x, log.y, log.state, log.deadTimer, true
    local p2 = log:netPack()
    lc:netApply(p2, p2, 1)
    check('paquete', lc.x0 == log.x0 and lc.x0 == 900, ('tronco: cae en %s'):format(tostring(lc.x0)))
end

function cases.risa()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    boss:onPlayerDeath(pa)
    check('risa', boss:pilotPose() == 'laugh' and boss.state == 'stand', 'muere un jugador: ' .. boss:pilotPose())
end

-- ── La etapa del jefe (assets/levels/taiga_talapinos.json) ─────────────
local AutoScroll = require 'src/world/systems/AutoScroll'
local Sim = require 'src/world/systems/Sim'
local PILLAR = 59
local STAGE = 'assets/levels/taiga_talapinos.json'
local function stageLevel()
    local level = Level.new(STAGE)
    Difficulty.bind(level)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    for _, e in ipairs(es) do if e.wantsLevel then e.levelRef = level end end
    level.liveEntities, level.players = es, {}
    local boss
    for _, e in ipairs(es) do if e.def.name == 'pinechopper' then boss = e end end
    local sx, sy = level:getSpawnPx()
    local pa = player(level, sx, sy, 0)
    pa.spawnX, pa.spawnY = sx, sy
    local ctrl = BossZones.newController(level, es)
    return level, es, boss, pa, ctrl, level.bossZones[1]
end
local function stageStep(level, es, ctrl, pa)
    Sim.bodies(level, es)
    pa:update(DT, level)
    level:update(DT)
    Sim.stepEntities(level, es, DT)
    AutoScroll.update(level, DT)
    ctrl:update(DT)
    if not pa.dying then Interactions.run(pa, es, {}) end
    if pa.dying and not pa.alive then
        Sim.respawnPoint(level, pa)
        pa:respawn()
        return 'respawn'
    end
end
-- El hueco del siguiente pilar por delante de x (centro en px; nil = no hay más)
local function nextGap(level, x, xMax)
    local h = level.tileH
    for c = math.floor(x / T) + 1, math.floor(xMax / T) + 1 do
        local any = false
        for r = 1, h do if level:getTile(c, r) == PILLAR then any = true end end
        if any then
            local best, top, cur
            for r = 1, h + 1 do
                local free = r <= h and level:getTile(c, r) ~= PILLAR
                if free then cur = cur or r
                elseif cur then
                    if r - 1 < h and cur > 1 and (not best or r - cur > best[2] - best[1] + 1) then best = { cur, r - 1 } end
                    cur = nil
                end
            end
            top = best or { 3, 6 }
            return ((top[1] - 1) * T + top[2] * T) / 2
        end
    end
end

function cases.etapa_jefe()
    local level, es, boss, pa, ctrl, z = stageLevel()
    check('etapa_jefe', boss and z and level.autoScroll and boss.zone == z and z.music and level.mud == 'snow',
        ('el nivel: jefe %s en su zona, música %s, lodo %s'):format(boss and boss.def.name or '-', z and z.music or '-', tostring(level.mud)))
    if not (boss and z) then return end
    local deaths, phase, finished, t = 0, 'pilares', false, 0
    local reached, scroll
    for _ = 1, 150 * 60 do
        t = t + DT
        for k in pairs(stub.state) do stub.state[k] = false end
        if pa.x >= z.x0 then pa.invT = math.max(pa.invT or 0, 1) end
        local target = (pa.x < z.x0 - T) and nextGap(level, pa.x - 40, z.x0 - T) or (4.5 * T)
        if (pa.y > target + 20 and pa.vy > -60) or pa.inMud then stub.state.jump_pressed = true end
        if pa.gasBubble then stub.state.jump_pressed = (math.floor(t * 30) % 2 == 0) end
        if phase == 'pilares' and z.state == 'fight' then
            phase, reached = 'pelea', t
            boss:jam(); boss.inv = 0
            boss:damage(boss.hp)
        elseif phase == 'pelea' and z.state == 'cleared' then
            phase = 'meta'
        end
        -- (la racha de antes lo mete en la zona un poco antes que la cámara: un segundo después ya está parada)
        if reached and not scroll and t >= reached + 1 then scroll = level.autoScroll.state end
        stub.state.right = phase == 'meta'
        if stageStep(level, es, ctrl, pa) == 'respawn' then deaths = deaths + 1 end
        local ob = pa:getOuterBounds()
        if phase == 'meta' and not pa.dying and level:triggerInBox(ob.x, ob.y, ob.w, ob.h, 'finish') then finished = true; break end
        if pa.lives and pa.lives <= 0 then break end
    end
    for k in pairs(stub.state) do stub.state[k] = false end
    check('etapa_jefe', reached and scroll == 'stop' and deaths == 0,
        ('llega a la arena sin morir (%s s), cámara %s; muertes %d'):format(reached and ('%.1f'):format(reached) or 'no',
        tostring(scroll), deaths))
    local box = level:arenaAt(pa.x, pa.y)
    check('etapa_jefe', z.state == 'cleared' and (not box or (box.x1 == math.huge and box.x0 <= level.autoScroll.x)),
        'vencido: zona ' .. z.state .. ', abierta hacia la meta')
    check('etapa_jefe', finished, ('vuela a la derecha y toca la meta en %.1f s; x=%.0f'):format(t, pa.x))
    Difficulty.bind(nil)
end

-- LA PELEA ENTERA en la arena de verdad: un piloto que solo aletea y se mueve. Espera junto a una rama; al avisar la sierra se mete
-- debajo, suelta la nieve y se aparta de su altura; con la máquina atascada le suelta la ráfaga (carga 1) o le devuelve su bomba
function cases.pelea()
    local level, es, boss, pa, ctrl, z = stageLevel()
    local br = {}
    for _, e in ipairs(es) do if e.def.name == 'snowbranch' and e.x0 > z.x0 and e.x0 < z.x1 then br[#br + 1] = e end end
    table.sort(br, function(a, b) return a.x0 < b.x0 end)
    check('pelea', #br == 2, ('la arena tiene %d ramas'):format(#br))
    if #br ~= 2 then return end
    pa.x, pa.y = z.x0 + 3 * T, 5 * T
    level.autoScroll.x = z.x0
    math.randomseed(7)
    local last_umb
    local jams, last, t, dead, losses, hp, umbs = 0, nil, 0, 0, 0, pa.hp, 0
    local shot = false
    for _ = 1, 180 * 60 do
        t = t + DT
        for k in pairs(stub.state) do stub.state[k] = false end
        if boss.state == 'jam' and last ~= 'jam' then jams, shot = jams + 1, false end
        if boss.umb and not last_umb then umbs = umbs + 1 end
        last_umb, last = boss.umb, boss.state
        local tx, ty = nil, 5 * T
        local near = boss.side > 0 and br[2] or br[1]            -- la rama de su lado
        local safe = (boss.laneY or 0) > 5.4 * T and 2.2 * T or 8.6 * T
        if boss.state == 'jam' then
            local d = pa.x < boss.x and -1 or 1
            tx, ty = boss.x + d * 5 * T, boss.y
            if not shot and boss.inv <= 0 and math.abs(pa.y - boss.y) < 60 and math.abs(pa.x - tx) < T then
                shot = true
                pa.bursts = { { x = pa.x, y = pa.y, dir = -d, power = 2, dist = 0, hit = {} } }
            end
        elseif boss.state == 'saw_warn' then
            ty = safe
            tx = boss.deadTimer < 0.75 and near.x0 - boss.side * 60 or near.x0 - boss.side * 4 * T
        elseif boss.state == 'saw' then
            ty, tx = safe, near.x0 - boss.side * 4 * T
        else
            tx = near.x0 - boss.side * 4 * T
            for _, l in ipairs(logs(es)) do                       -- (se aparta de lo que cae)
                if (l.state == 'warn' or l.state == 'fall') and math.abs(l.x0 - pa.x) < 1.7 * T then tx = pa.x + (pa.x < l.x0 and -2 or 2) * T end
            end
        end
        tx = math.max(z.x0 + T, math.min(z.x1 - T, tx))
        stub.state.left, stub.state.right = pa.x > tx + 12, pa.x < tx - 12
        if (pa.y > ty + 20 and pa.vy > -60) or pa.inMud then stub.state.jump_pressed = true end
        if (pa.snowLoad or 0) > 0 or pa.inMud then stub.state.jump_pressed = math.floor(t * 30) % 2 == 0 end
        if stageStep(level, es, ctrl, pa) == 'respawn' then dead = dead + 1 end
        if pa.hp < hp then losses = losses + 1 end
        hp = pa.hp
        if os.getenv('TRACE') and math.floor(t * 4) ~= math.floor((t - DT) * 4) then
            print(('%6.2f %-9s hp%2d umb=%s boss %4.0f,%3.0f  pa %4.0f,%3.0f hp%d nieve %s'):format(t, boss.state, boss.hp, tostring(boss.umb), boss.x - z.x0, boss.y, pa.x - z.x0, pa.y, pa.hp, tostring(pa.snowLoad)))
        end
        if z.state == 'cleared' then break end
    end
    for k in pairs(stub.state) do stub.state[k] = false end
    check('pelea', z.state == 'cleared' and jams >= 4, ('vencido en %.0f s: %d atascos, %d paraguas, %d golpes recibidos, %d muertes'):format(t, jams, umbs, losses, dead))
    Difficulty.bind(nil)
end

local ORDER = { 'vida', 'chapa', 'sierra', 'troncos', 'sombrilla', 'atasco', 'ocasion', 'marca', 'recarga', 'ventana', 'bombas', 'paraguas', 'vuelta', 'contacto', 'giro',
                'entrada', 'huye', 'paquete', 'risa', 'etapa_jefe', 'pelea' }
function love.load()
    local only = os.getenv('CASE')
    for _, name in ipairs(ORDER) do
        if not only or only == name then
            local ok, err = pcall(cases[name])
            if not ok then check(name, false, 'error de Lua: ' .. tostring(err)) end
        end
    end
    print(fails == 0 and 'TODO OK' or ('FALLOS: ' .. fails))
    love.event.quit(fails == 0 and 0 or 1)
end
