-- tools/tests/armatoste_rules — reglas del ARMATOSTE, el jefe final (docs/design/flappy-zone-6-ocean.md, docs/bosses/armatoste.md), en
-- una sala Flappy con mar y la cantera debajo hecha aquí, tras la entrada del jefe:
--   vida        20 de vida con un jugador; la dificultad la escala (`bossHp`)
--   chapa       con el motor en marcha, la ráfaga se para y no le hace nada (clang)
--   bomba       una por ronda, hacia el jugador; devuelta, −2 y se le para el motor, esté haciendo lo que esté haciendo
--   ocasion     en las cinco dificultades: quien se pone debajo de la bomba y sube la devuelve
--   ventana     parado, la ráfaga le quita su carga; un golpe por ventana; dura lo del diseño; no hace daño
--   raqueta     una bala suya devuelta: −1, también con el motor en marcha
--   salva       avisa; 4 balas de 5 y siempre un hueco por el que se pasa cerca de donde estás
--   carga       avisa con la franja; cruza y se gira una vez; −1 dentro; por el otro lado de la franja, nada
--   aspira      fase 2: tira (con ancla, la mitad), se le gana volando, y vienen tablones de detrás
--   foco        fase 3: te sigue más despacio de lo que vuelas; a quien alumbra le dispara
--   fases       cada tercio, una plancha menos y su baraja; 3 cuadros de casco
--   marca       con la bomba en el aire: azul en el motor, dorada en la bomba si está a mano; en la entrada también
--   caras       nunca con la cara en blanco; parado y derrotado, mareado
--   contacto    casco, puesto y sierra −1; parado, nada
--   entrada     llega, se ríe, la bomba le cae a él, sacude el puño; nadie sale herido
--   derrota     cae a la cantera: dying_hold → fleeing → dead, dentro de la arena; sin balas; la zona se abre
--   paquete · risa   como los otros jefes Flappy
-- Y su etapa (assets/levels/oceano_armatoste.json, el nivel de verdad):
--   etapa_jefe  un piloto sencillo llega a la arena sin morir; vencido a la fuerza, vuela a la meta
--   pelea       en la arena de verdad, un piloto que solo aletea le gana devolviéndole sus bombas
--
--   tools/tests/run.sh armatoste_rules   (CASE=nombre: solo ese)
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
local Boss = require 'src/world/entities/base/Boss'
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

-- Sala Flappy con mar y la cantera debajo, W x H sin suelo, zona de jefe en las columnas 9..28; el jefe tras su entrada (zona 'fight')
local function fight(diff, extra, spy)
    local tiles = {}
    for r = 1, H do
        tiles[r] = {}
        for c = 1, W do tiles[r][c] = 0 end
    end
    local ents = { { type = 'armatoste', col = 24, row = 5 }, { type = 'quarry', col = 9, row = 11, props = { corner = { col = 28, row = 11 } } } }
    for _, e in ipairs(extra or {}) do ents[#ents + 1] = e end
    local level = Level.fromData({ name = 'armatoste', width = W, height = H, playerStart = { 3, 5 }, tiles = tiles,
        flappy = true, mud = 'sea', difficulty = diff,
        bossZones = { { id = 1, col = 9, row = 1, w = 20, h = 11, music = 'tuffi' } },
        entities = ents })
    level.difficulty = diff
    Difficulty.bind(level)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    local boss
    for _, e in ipairs(es) do
        if e.def.name == 'armatoste' then boss = e end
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
    boss.holdT, boss.inv, boss.laneY, boss.thrown = 99, 0, nil, true
end
local function attack(boss, side, name, ph)
    calm(boss, side)
    boss.hp = ({ boss.hpMax, math.floor(boss.hpMax * 2 / 3), math.floor(boss.hpMax / 3) })[ph or 1]; boss.ph = ph or 1
    for i, a in ipairs(boss.T.DECK[ph or 1]) do if a == name then boss.step = i - 1 end end
    boss.holdT = 0
end
local function clear(es)
    for _, e in ipairs(es) do if e.def.name == 'cannonball' or e.def.name == 'glowbomb' then e.alive = false; e.state = 'reserve' end end
end
local function balls(es) local n = {}; for _, e in ipairs(liveOf(es, 'cannonball')) do if e.state == 'fly' then n[#n + 1] = e end end; return n end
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
    check('vida', z.state == 'fight' and boss.hpMax == 20 and boss.hp == 20 and boss:isActive(), ('20 de vida con un jugador: zona %s, vida %d/%d, estado %s'):format(z.state, boss.hp, boss.hpMax, boss.state))
    local _, _, b2 = fight('extreme')
    local want = math.max(1, math.floor(20 * Difficulty.k('bossHp') + 0.5))
    check('vida', b2.hpMax == want, ('extremo: %d (esperado %d)'):format(b2.hpMax, want))
    Difficulty.bind(nil)
end

function cases.chapa()
    local level, es, boss, pa = fight(nil)
    for _, side in ipairs({ 1, -1 }) do
        calm(boss, side)
        run(level, es, 1, nil, nil, holdAt(pa, 18 * T, 9 * T))
        local hp0 = boss.hp
        local snd = heard(function() burst(level, pa, boss.x - side * 5 * T, boss.y + 30, side, 3) end)
        check('chapa', boss.hp == hp0 and (snd.clang or 0) >= 1 and not boss:canHurt(), ('lado %d, ráfaga de 3 en marcha: %d → %d, clang %d'):format(side, hp0, boss.hp, snd.clang or 0))
    end
end

function cases.bomba()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    -- una por ronda, hacia donde está
    clear(es); calm(boss, 1); boss.thrown = false
    local n, seen, tx = 0, {}, nil
    run(level, es, 3, function() for _, b in ipairs(liveOf(es, 'glowbomb')) do if not seen[b] then seen[b] = true; n = n + 1; tx = tx or b.tx end end end, nil, holdAt(pa, 13 * T, 9 * T))
    check('bomba', n == 1 and tx and math.abs(tx - 13 * T) < T, ('una por ronda: %d, hacia el jugador'):format(n))
    -- devuelta en cualquier estado
    for _, a in ipairs({ { 'volley', 1 }, { 'charge', 1 }, { 'suck', 2 }, { 'light', 3 } }) do
        for _, side in ipairs({ 1, -1 }) do
            clear(es); attack(boss, side, a[1], a[2])
            run(level, es, 0.5, nil, nil, holdAt(pa, 18 * T, 9 * T))
            local hp0, st = boss.hp, boss.state
            local b = boss:freeMinion(level, 'glowbomb')
            b:appearAt(18 * T, 5 * T); b.owner = boss; b:lob(18 * T, 8 * T)
            b:onReflect(pa)
            run(level, es, 2, function() return boss.state == 'stalled' end, nil, holdAt(pa, 18 * T, 9 * T))
            check('bomba', boss.state == 'stalled' and boss.hp == hp0 - 2, ('%s (lado %d): %d → %d, %s'):format(st, side, hp0, boss.hp, boss.state))
        end
    end
end

-- Va debajo de la bomba y sube contra ella → ¿la devuelve?
local function returns(level, es, boss, pa, secs)
    local done = false
    local x, y = pa.x, pa.y
    run(level, es, secs or 5, function() if boss.state == 'stalled' then done = true end; return done end, nil, function()
        local b = boss:flyingBomb()
        if b then
            -- (a 300 px/s hacia donde caerá; por debajo de ella, sube)
            local under = math.abs(x - b.tx) < 30
            local wy = under and b.vy > 0 and b.y + 70 or 8.5 * T
            x = x + math.max(-5, math.min(5, b.tx - x)); y = y + math.max(-7, math.min(5, wy - y))
        end
        pa.x, pa.y, pa.vy, pa.invT = x, y, -120, 0
    end)
    return done
end
function cases.ocasion()
    for _, d in ipairs({ 'easy', 'normal', 'hard', 'extreme', 'xtra' }) do
        local level, es, boss, pa = fight(d)
        local n, all = 0, 0
        for _, side in ipairs({ 1, -1 }) do
            for _, x in ipairs({ 11 * T, 18 * T, 25 * T }) do
                clear(es); calm(boss, side); boss.thrown = false; pa.hp = pa.hpMax
                if math.abs(x - boss.x) > 4 * T then
                    all = all + 1
                    pa.x, pa.y = x, 8 * T
                    if returns(level, es, boss, pa) then n = n + 1 end
                end
            end
        end
        check('ocasion', n == all, ('%s: la devuelve %d de %d'):format(d, n, all))
    end
    Difficulty.bind(nil)
end

function cases.ventana()
    local level, es, boss, pa = fight(nil)
    calm(boss); boss:stall(); boss.inv = 0
    local hp0 = boss.hp
    check('ventana', boss:canHurt() and #boss:weakMarks() == 1, 'parado se le puede dar, y lo enseña')
    burst(level, pa, boss.x - 5 * T, boss.y + 30, 1, 3)
    check('ventana', boss.hp == hp0 - 3, ('ráfaga de 3: %d → %d'):format(hp0, boss.hp))
    run(level, es, 0.5, nil, nil, holdAt(pa, 11 * T, 2 * T))
    local hp1 = boss.hp
    boss:onSpecialHit(3, pa)
    check('ventana', boss.hp == hp1, ('un golpe por ventana: %d → %d'):format(hp1, boss.hp))
    check('ventana', run(level, es, 1.0, function() return boss.state ~= 'stalled' end, nil, holdAt(pa, 11 * T, 2 * T)), 'tras el golpe arranca pronto: ' .. boss.state)
    for ph = 1, 3 do
        calm(boss); boss.hp = ({ 20, 13, 6 })[ph]; boss.ph = ph
        boss:stall()
        local open = 0
        run(level, es, 8, function() if boss:canHurt() then open = open + DT end; return boss.state ~= 'stalled' end, nil, holdAt(pa, 11 * T, 3 * T))
        check('ventana', open > boss.T.STALL[ph] - boss.T.STALL_INV - 0.1 and open >= 3.5, ('fase %d: abierta %.2f s'):format(ph, open))
    end
end

function cases.raqueta()
    local level, es, boss, pa = fight(nil)
    for _, side in ipairs({ 1, -1 }) do
        clear(es); calm(boss, side); pa.hp, pa.invT = 3, 0
        pa:grantEffect('racket')
        local hp0 = boss.hp
        local x, y = boss.x - side * 8 * T, 6 * T
        local b = boss:freeMinion(level, 'cannonball')
        b:appearAt(boss.x - side * 4 * T, 6 * T); b:shoot(x, y, boss.zone.x0, boss.zone.x1, 330)
        run(level, es, 4, function() return boss.hp < hp0 end, nil, function() pa.x, pa.y, pa.vy = x, y, -200; pa:grantEffect('racket') end)
        check('raqueta', boss.hp == hp0 - 1 and pa.hp == 3 and boss.state == 'stand', ('lado %d, su bala de vuelta: %d → %d, sin pararlo'):format(side, hp0, boss.hp))
    end
end

function cases.salva()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    local worst, counts, warnMin = 0, true, 9
    for i = 1, 12 do
        clear(es); attack(boss, i % 2 == 0 and 1 or -1, 'volley')
        local px, py = 18 * T - boss.side * (i % 4) * 1.5 * T, (3 + i % 5 * 1.3) * T
        local warn = 0
        run(level, es, 4, function() if boss.state == 'volley_warn' then warn = warn + DT end; return #balls(es) > 0 end, nil, holdAt(pa, px, py))
        warnMin = math.min(warnMin, warn)
        local l = balls(es)
        if #l ~= 4 then counts = false end
        -- (al llegar a su columna, ¿a cuánto está un sitio libre de 40 px de cuerpo?)
        local best = 1e9
        for y = 70, 10 * T, 6 do
            local ok = true
            for _, b in ipairs(l) do
                local t = (px - b.x) / b.vx
                if math.abs(b.y + b.vy * t - y - 10) < 62 then ok = false end
            end
            if ok then best = math.min(best, math.abs(y - py)) end
        end
        worst = math.max(worst, best)
    end
    check('salva', counts and warnMin >= 0.65 and worst <= 150, ('4 balas y un hueco=%s; aviso %.2f s; el sitio libre, como mucho a %.0f px'):format(tostring(counts), warnMin, worst))
    clear(es); attack(boss, 1, 'volley'); pa.invT, pa.hp = 0, 3
    run(level, es, 6, function() return pa.hp < 3 end, nil, function() pa.x, pa.y, pa.vy = 16 * T, 6 * T, 60 end)
    check('salva', pa.hp == 2, ('quieto, −%d'):format(3 - pa.hp))
end

function cases.carga()
    local level, es, boss, pa = fight(nil)
    for _, c in ipairs({ { 1, 8 * T }, { 1, 2.5 * T }, { -1, 8 * T }, { -1, 2.5 * T } }) do
        local function go(side, y, y2)
            clear(es); attack(boss, side, 'charge')
            pa.invT, pa.hurtT, pa.hp = 0, 0, 3
            local warn, lane, turns, face, top, bot = 0, nil, 0, boss:face(), 1e9, 0
            run(level, es, 9, function()
                if boss.state == 'charge_warn' then warn, lane = warn + DT, boss.laneY end
                if boss.state == 'charge' then for _, b in ipairs(boss:contactBoxes()) do top, bot = math.min(top, b.y), math.max(bot, b.y + b.h) end end
                if boss:face() ~= face then turns, face = turns + 1, boss:face() end
                return boss.state == 'stand' and warn > 0
            end, nil, function() pa.x, pa.y, pa.vy = 18 * T, (y2 and boss.state ~= 'stand') and y2 or y, 0 end)
            return 3 - pa.hp, warn, lane, turns, top, bot
        end
        local lost, warn, lane, turns, top, bot = go(c[1], c[2])
        local free = c[2] > 5 * T and 2 * T or 9.2 * T
        local safe = go(c[1], c[2], free)
        check('carga', lost == 1 and safe == 0 and turns == 1 and math.abs(warn - boss.T.CHARGE_WARN) < 0.05 and top >= lane - boss.T.LANE_UP - 2 and bot <= lane + boss.T.LANE_DOWN + 2,
              ('lado %d, en la fila %.0f: −%d; aviso %.2f s; al otro lado −%d; se gira %d vez; su cuerpo cabe en la franja'):format(c[1], c[2] / T + 1, lost, warn, safe, turns))
    end
end

function cases.aspira()
    local level, es, boss, pa = fight(nil)
    for _, side in ipairs({ 1, -1 }) do
        clear(es); attack(boss, side, 'suck', 2)
        run(level, es, 1.0, nil, nil, holdAt(pa, 18 * T, 6 * T))
        local px = boss:pullAt(18 * T, 6 * T)
        local mx = boss:at(2, 37)
        local toward = px and px * (mx - 18 * T) > 0
        local n, behind, planks = {}, true, 0
        pa.invT = 999
        run(level, es, 6, function()
            for _, b in ipairs(balls(es)) do
                if not n[b] then n[b] = true; planks = planks + 1; if not b.plank or (b.x - 18 * T) * boss.side > 0 then behind = false end end
            end
            return boss.state == 'stand'
        end, nil, holdAt(pa, 18 * T, 6 * T))
        check('aspira', toward and math.abs(px) > 90 and math.abs(px) < PlayerAdventure.FLY_SPD * 0.9 and planks == 3 and behind,
              ('lado %d: tira a %.0f px/s (vuela a %d); %d tablones, de detrás=%s'):format(side, math.abs(px or 0), PlayerAdventure.FLY_SPD, planks, tostring(behind)))
    end
end

function cases.foco()
    local level, es, boss, pa = fight(nil)
    for _, side in ipairs({ 1, -1 }) do
        clear(es); attack(boss, side, 'light', 3)
        pa.invT = 999
        local shot, lit, last, spin = nil, nil, nil, 0
        run(level, es, 6, function()
            if boss.state == 'light' then
                if last then spin = math.max(spin, math.abs(boss.ang - last) / DT) end
                last = boss.ang
                if boss.litT > 0 and not lit then lit = boss.deadTimer end
                if #balls(es) > 0 and not shot then shot = boss.deadTimer end
            end
            return shot
        end, nil, holdAt(pa, 18 * T, 7 * T))
        check('foco', shot and lit and shot - lit >= 0.5 and spin <= boss.T.TRACK + 0.01, ('lado %d: lo encuentra al %.2f s, dispara al %.2f; gira a %.0f°/s'):format(side, lit or -1, shot or -1, math.deg(spin)))
    end
    -- volando de arriba abajo no lo coge casi
    clear(es); attack(boss, 1, 'light', 3)
    local n, seen, t = 0, {}, 0
    run(level, es, 6, function() t = t + DT; for _, b in ipairs(balls(es)) do if not seen[b] then seen[b] = true; n = n + 1 end end; return t > 1 and boss.state == 'stand' end, nil, function() pa.x, pa.y, pa.vy, pa.invT = 20 * T, 5.2 * T + 3.4 * T * math.sin(t * 1.6), 0, 999 end)
    check('foco', n <= 3, ('sin parar de moverse, %d tiros en 5 s'):format(n))
end

function cases.fases()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    local im = love.image.newImageData('assets/images/bosses/armatoste/hull-Sheet.png')
    local frames, snd, saw = im:getWidth() / 64, 0, {}
    snd = heard(function()
        for _, hp in ipairs({ 14, 7 }) do
            calm(boss); boss.hp = hp; boss:stall(); boss.inv = 0
            boss:onSpecialHit(1, pa)
        end
    end).plateOff or 0
    check('fases', frames == 3 and snd == 2 and boss:phase() == 3, ('%d cuadros de casco; al bajar a cada tercio cae una plancha: %d; fase %d'):format(frames, snd, boss:phase()))
    for ph = 1, 3 do
        local got = {}
        calm(boss); boss.hp = ({ 20, 13, 6 })[ph]; boss.ph = ph; boss.step = 0
        for _ = 1, #boss.T.DECK[ph] do
            clear(es); boss.holdT = 0
            run(level, es, 12, function() return boss.state ~= 'stand' end, nil, holdAt(pa, 18 * T, 6 * T))
            got[#got + 1] = boss.state
            run(level, es, 14, function() return boss.state == 'stand' end, nil, holdAt(pa, 18 * T, 6 * T))
        end
        local want = { 'volley_warn charge_warn', 'suck volley_warn charge_warn', 'light charge_warn suck volley_warn' }
        check('fases', table.concat(got, ' ') == want[ph], ('fase %d: %s'):format(ph, table.concat(got, ' ')))
    end
end

function cases.marca()
    local intro = false
    local level, es, boss, pa = fight(nil, nil, function(b) if b.state == 'intro' and #b:useMarks() == 1 and b:useMarks()[1].now then intro = true end end)
    pa.invT = 999
    clear(es); calm(boss, 1)
    local none = #boss:useMarks() == 0
    boss.thrown = false
    local blue, far, near = false, false, false
    run(level, es, 0.6, nil, nil, holdAt(pa, 11 * T, 9.4 * T))
    local m = boss:useMarks()
    local ex, ey = boss:aimPoint()
    blue = #m == 2 and not m[2].now and math.abs(m[2].x - ex) < 2 and math.abs(m[2].y - ey) < 2
    far = #m == 2 and not m[1].now
    run(level, es, 3, function() local k = boss:useMarks(); if #k == 2 and k[1].now then near = true end; return near or #k == 0 end, nil, holdAt(pa, 11 * T, 9.4 * T))
    boss:stall()
    check('marca', intro and none and blue and far and near and #boss:useMarks() == 0, ('en la entrada=%s; sin bomba, ninguna=%s; azul en el motor=%s; dorada solo a mano=%s'):format(tostring(intro), tostring(none), tostring(blue), tostring(far and near)))
end

function cases.caras()
    local Evil = require 'src/world/entities/base/EvilMonster'
    local bad, poses = {}, {}
    local level, es, boss, pa = fight(nil, nil, function(b) if b.state == 'intro' or b.state == 'ready' then poses[b:pilotPose() or 'nada'] = true end end)
    for _, st in ipairs({ 'stand', 'volley_warn', 'volley', 'charge_warn', 'charge', 'suck', 'light', 'stalled', 'recover', 'dying_hold' }) do
        boss.state, boss.deadTimer = st, 0.5
        local p = boss:pilotPose()
        if not p then bad[#bad + 1] = st end
        if (st == 'stalled' or st == 'dying_hold') ~= (p == 'dizzy') then bad[#bad + 1] = st .. '=' .. tostring(p) end
    end
    check('caras', #bad == 0 and poses.laugh and poses.dizzy and poses.angry and Evil.EYES.dizzy ~= nil, 'mal: ' .. (#bad > 0 and table.concat(bad, ' ') or 'ninguna') .. '; en la entrada ríe, se marea y se enfada')
end

function cases.contacto()
    local level, es, boss, pa = fight(nil)
    for _, side in ipairs({ 1, -1 }) do
        for i, n in ipairs({ 'casco', 'puesto', 'sierra' }) do
            clear(es); calm(boss, side)
            pa.invT, pa.hurtT, pa.hp = 0, 0, 3
            local c = boss:contactBoxes()[i]
            run(level, es, 0.1, function() return pa.hp < 3 end, nil, holdAt(pa, c.x + c.w / 2, c.y + c.h / 2))
            check('contacto', pa.hp == 2, ('%s, lado %d: 3 → %d'):format(n, side, pa.hp))
        end
    end
    calm(boss); boss:stall()
    pa.invT, pa.hurtT, pa.hp = 0, 0, 3
    run(level, es, 1, nil, nil, holdAt(pa, boss.x, boss.y))
    check('contacto', pa.hp == 3, ('parado, nada: 3 → %d'):format(pa.hp))
end

function cases.entrada()
    local seen, hp, hp1 = {}, nil, nil
    local snd = heard(function()
        local _, _, boss, pa = fight(nil, nil, function(b, es)
            if b.state == 'intro' then
                for _, g in ipairs(liveOf(es, 'glowbomb')) do
                    seen.bomb = true
                    local ex, ey = b:aimPoint()
                    if b.deadTimer < b.T.LAND_AT then seen.d = math.sqrt((g.x - ex) ^ 2 + (g.y - ey) ^ 2) end
                end
                if b:broken() then seen.broken = true end
            end
        end)
        hp, hp1 = pa.hp, boss.hp
    end)
    check('entrada', seen.bomb and seen.broken and (seen.d or 999) < 40 and (snd.engineHit or 0) >= 1 and (snd.mirrorLaugh or 0) >= 1 and hp == 3 and hp1 == 20,
          ('la bomba acaba a %.0f px de su motor y se lo para; nadie sale herido (%d, jefe %d)'):format(seen.d or -1, hp, hp1))
end

function cases.derrota()
    local level, es, boss, pa, ctrl, z = fight(nil)
    pa.invT = 999
    attack(boss, 1, 'volley')
    run(level, es, 1.0, nil, ctrl, holdAt(pa, 11 * T, 5 * T))
    boss:stall(); boss.inv = 0
    boss:damage(boss.hp)
    run(level, es, 0.5, nil, ctrl, holdAt(pa, 11 * T, 5 * T))
    local n = #balls(es)
    local seen, order, jump, x, snd = {}, {}, 0, nil, nil
    snd = heard(function()
        run(level, es, 30, function()
            if not seen[boss.state] then order[#order + 1] = boss.state end
            seen[boss.state] = true
            return not boss.alive
        end, ctrl, holdAt(pa, 11 * T, 5 * T))
    end)
    check('derrota', n == 0, 'sin balas tras la derrota: ' .. n)
    check('derrota', seen.dying_hold and seen.fleeing and boss.state == 'dead' and boss.x > z.x0 + 2 * T and boss.x < z.x1 - 2 * T and boss.y > z.y1 and z.state == 'cleared' and snd.quarryThud == 1 and snd.umbrellaOpen == 1,
        table.concat(order, ' → ') .. (', cae dentro de la cantera (x %.0f de %.0f-%.0f), zona '):format(boss.x, z.x0, z.x1) .. z.state)
end

function cases.paquete()
    local level, es, boss, pa = fight(nil)
    calm(boss, -1); boss.state, boss.deadTimer, boss.ang, boss.laneY, boss.hp = 'light', 1, 0.5, 300, 5
    boss.plateT, boss.plateX, boss.plateY = 0.4, 700, 200
    local _, _, cl = fight(nil)
    cl.x, cl.y, cl.state, cl.deadTimer, cl.hp = boss.x, boss.y, boss.state, boss.deadTimer, boss.hp
    local pk = boss:netPack()
    cl:netApply(pk, pk, 1)
    local a, b = boss:contactBoxes()[1], cl:contactBoxes()[1]
    check('paquete', math.abs(cl.ang - boss.ang) < 0.01 and cl.laneY == 300 and cl:face() == boss:face() and cl:shining() and math.abs(a.x - b.x) <= 1 and math.abs(cl.plateT - 0.4) < 0.02 and cl.plateX == 700,
        ('cliente: ángulo %.2f, franja %s, mira %d'):format(cl.ang, tostring(cl.laneY), cl:face()))
end

function cases.risa()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    boss:onPlayerDeath(pa)
    check('risa', boss:pilotPose() == 'laugh' and boss.state == 'stand', 'muere un jugador: ' .. boss:pilotPose())
end

-- ── La etapa del jefe (assets/levels/oceano_armatoste.json) ─────────────
local AutoScroll = require 'src/world/systems/AutoScroll'
local Sim = require 'src/world/systems/Sim'
local PILLAR = 59
local STAGE = 'assets/levels/oceano_armatoste.json'
local function stageLevel()
    local level = Level.new(STAGE)
    Difficulty.bind(level)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    for _, e in ipairs(es) do if e.wantsLevel then e.levelRef = level end end
    level.liveEntities, level.players = es, {}
    local boss
    for _, e in ipairs(es) do if e.def.name == 'armatoste' then boss = e end end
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
    check('etapa_jefe', boss and z and level.autoScroll and boss.zone == z and z.music and level.mud == 'sea',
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
        if pa.inMud then stub.state.jump_pressed = (math.floor(t * 30) % 2 == 0) end
        if phase == 'pilares' and z.state == 'fight' then
            phase, reached = 'pelea', t
            boss:stall(); boss.inv = 0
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

-- LA PELEA ENTERA en la arena de verdad: un piloto que solo aletea y se mueve. A la bomba le va por debajo y sube contra ella; parado el jefe, se
-- aparta y le suelta la ráfaga; de la franja se sale por el lado con más sitio; de las balas se aparta lo justo
function cases.pelea()
    local level, es, boss, pa, ctrl, z = stageLevel()
    pa.x, pa.y = z.x0 + 3 * T, 5 * T
    level.autoScroll.x = z.x0
    math.randomseed(7)
    local rounds, stalls, last, t, dead, losses, hp, shot = 0, 0, nil, 0, 0, 0, pa.hp, false
    for _ = 1, 240 * 60 do
        t = t + DT
        for k in pairs(stub.state) do stub.state[k] = false end
        if boss.state == 'stalled' and last ~= 'stalled' then stalls, shot = stalls + 1, false end
        if boss.state == 'stand' and last ~= 'stand' then rounds = rounds + 1 end
        last = boss.state
        local tx, ty = boss.x - boss.side * 9 * T, 5.5 * T
        local b = boss:flyingBomb()
        if boss.state == 'stalled' then
            local d = pa.x < boss.x and -1 or 1
            tx, ty = boss.x + d * 5 * T, boss.y + 40
            if not shot and boss.inv <= 0 and math.abs(pa.y - boss.y) < 90 and math.abs(pa.x - tx) < 1.5 * T then
                shot = true
                pa.bursts = { { x = pa.x, y = pa.y, dir = -d, power = 2, dist = 0, hit = {} } }
            end
        elseif boss.laneY then ty = boss.laneY > (z.y0 + z.y1) / 2 and 1.9 * T or 8.6 * T
        elseif b then
            tx, ty = b.tx or b.x, 8 * T
            -- (cuando cae cerca, sube a por ella: un aleteo sube 75 px)
            if b.vy > 0 and math.abs(b.x - pa.x) < 60 and pa.y > b.y and pa.y - b.y < 190 then ty = -99 end
        end
        if ty > 0 then
            for _, l in ipairs(balls(es)) do
                local vx = l.vx ~= 0 and l.vx or 1
                local s = (pa.x - l.x) / vx
                if s > -0.15 and s < 0.9 then
                    local y = l.y + l.vy * s
                    if math.abs(y - pa.y - 10) < 90 then ty = pa.y + (y > pa.y + 10 and -100 or 100) end
                end
            end
        end
        tx = math.max(z.x0 + T, math.min(z.x1 - T, tx))
        ty = ty < 0 and ty or math.max(1.8 * T, math.min(8.8 * T, ty))
        stub.state.left, stub.state.right = pa.x > tx + 12, pa.x < tx - 12
        if pa.y > ty + 20 and pa.vy > -60 then stub.state.jump_pressed = true end
        if stageStep(level, es, ctrl, pa) == 'respawn' then dead = dead + 1 end
        if pa.hp < hp then losses = losses + 1 end
        hp = pa.hp
        if os.getenv('TRACE') and math.floor(t * 4) ~= math.floor((t - DT) * 4) then
            print(('%6.2f %-11s hp%2d boss %4.0f,%3.0f  pa %4.0f,%3.0f hp%d bomba %s'):format(t, boss.state, boss.hp, boss.x - z.x0, boss.y, pa.x - z.x0, pa.y, pa.hp, b and ('%.0f,%.0f'):format(b.x - z.x0, b.y) or '-'))
        end
        if z.state == 'cleared' then break end
    end
    for k in pairs(stub.state) do stub.state[k] = false end
    check('pelea', z.state == 'cleared' and stalls >= 4 and stalls >= rounds * 0.5, ('vencido en %.0f s: %d rondas, %d veces parado, %d golpes, %d muertes'):format(t, rounds, stalls, losses, dead))
    Difficulty.bind(nil)
end

local ORDER = { 'vida', 'chapa', 'bomba', 'ocasion', 'ventana', 'raqueta', 'salva', 'carga', 'aspira', 'foco', 'fases', 'marca', 'caras', 'contacto', 'entrada', 'derrota',
                'paquete', 'risa', 'etapa_jefe', 'pelea' }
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
