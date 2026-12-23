-- tools/tests/swampsucker_rules — reglas del CHUPACIÉNAGAS (docs/design/flappy-plan-6-swamp-sucker.md,
-- docs/bosses/swampsucker.md), en una sala Flappy con lodo hecha aquí, tras la entrada del jefe:
--   vida        12 de vida con un jugador (sin dificultad); la dificultad la escala (`bossHp`)
--   tiron       aspirando, un jugador delante de la boquilla va hacia ella (más fuerte cerca, nada lejos ni detrás) y
--               siempre menos que volar (330 px/s); a una burbuja, más fuerte y más lejos; sin aspirar, nada
--   traga       aspirando, una burbuja que llega a la boca desaparece (gasGulp) y la bolsa se llena (gas = 1, cuadro 2)
--   chapa       sin gas, la ráfaga se para en él pero no le hace nada (clang); la bomba devuelta tampoco
--   enciende    con gas, la ráfaga lo enciende: chokeBang, −IGNITE, se ahoga (choke) sin gas; ahogado (pasado INV_TIME),
--               otra ráfaga le quita su carga y una tercera ya no (un golpe por ahogo, la regla de la base); al acabar
--               CHOKE_T vuelve a 'idle' y la ráfaga ya es chapa
--   boquilla    la ráfaga que le da SOLO a la boquilla (lejos de la cabina) también cuenta (targetBoxes, PlayerFlight)
--   devuelta    con gas, una bomba suya devuelta subiendo lo ahoga (−IGNITE)
--   explosion   con gas, una burbuja que explota junto a la boquilla (lejos de la cabina) lo ahoga (Explosions.entDist)
--   soplar      en la fase 1 siempre aspira; en la fase 2 sopla SOLO tras aspirar (alternos); soplando echa el gas,
--               empuja lejos de la boquilla y escupe plastas y troncos
--   plasta      una plasta que da: −1 y pesado (heavyT): con heavyT cae más y aletea menos que sin él
--   tronco      un tronco que da: −1; la ráfaga lo parte y se para en él (no sigue al jefe)
--   contacto    tocar la boquilla −1; ahogado la boquilla no hace daño; la cabina (depósito y piloto) −1, también
--               mirando a la derecha
--   fase2       con la mitad pasa a la fase 2: bolsa rota (cuadro 4) y bagRip una vez
--   huye        a 0: dying_hold → fleeing → dead, fuera de la zona por la derecha, zona 'cleared'; sin plastas vivas
--   paquete     netPackExtra → otro Chupaciénagas (cliente): la boquilla, el gas y hacia dónde mira
--   risa        muere un jugador: se ríe (laughT, pose 'laugh') y la pelea sigue
--   cruza       tras HOLD cruza al otro tercio sin atacar, se gira a mitad y vuelve a 'idle' mirando al centro
-- Y su etapa (assets/levels/pantano_chupacienagas.json, el nivel de verdad):
--   etapa_jefe  un piloto sencillo llega a la arena sin morir (cámara 'stop', zona 'fight'); vencido a la fuerza, sin
--               paredes, vuela a la derecha y toca la meta
--
--   tools/tests/run.sh swampsucker_rules   (CASE=nombre: solo ese)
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
local Pull = require 'src/world/systems/Pull'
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

-- Sala Flappy con lodo, W x H sin suelo, zona de jefe en las columnas 9..28; el jefe tras su entrada (zona 'fight')
local function fight(diff, extra)
    local tiles = {}
    for r = 1, H do
        tiles[r] = {}
        for c = 1, W do tiles[r][c] = 0 end
    end
    local ents = { { type = 'swampsucker', col = 24, row = 5 } }
    for _, e in ipairs(extra or {}) do ents[#ents + 1] = e end
    local level = Level.fromData({ name = 'chupa', width = W, height = H, playerStart = { 3, 5 }, tiles = tiles,
        flappy = true, mud = true, difficulty = diff,
        bossZones = { { id = 1, col = 9, row = 1, w = 20, h = 11, music = 'swampsucker_boss' } },
        entities = ents })
    level.difficulty = diff
    Difficulty.bind(level)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    local boss
    for _, e in ipairs(es) do
        if e.def.name == 'swampsucker' then boss = e end
        if e.wantsLevel then e.levelRef = level end
    end
    level.liveEntities, level.players = es, {}
    local pa = player(level, 12 * T, 5 * T, 0)
    pa.invT = 0
    local ctrl = BossZones.newController(level, es)
    local z = boss.zone
    for _ = 1, 10 * 60 do
        ctrl:update(DT)
        for _, e in ipairs(es) do if e.alive then e:update(DT, level) end end
        if z.state == 'fight' then break end
    end
    return level, es, boss, pa, ctrl, z
end
-- Pasos de la pelea: entidades (con ctrl, la zona); el jugador se queda donde se le pone (hold lo recoloca)
local function run(level, es, secs, stop, ctrl, hold)
    for _ = 1, math.floor(secs * 60) do
        if hold then hold() end
        if ctrl then ctrl:update(DT) end
        for _, e in ipairs(es) do if e.alive then e:update(DT, level) end end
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
-- Quieto, sin atacar ni bombas (para las pruebas de una regla sola)
local function calm(boss)
    boss.attackT, boss.bombT, boss.holdT, boss.inv = 99, 99, 99, 0
end
-- Pone al jefe aspirando ya (sin aviso)
local function sucking(level, es, boss)
    boss:enter('suck')
    boss.attackT = 99
end
-- Una burbuja de gas suelta (de las que crea el arnés: sin respiradero), ya subiendo, en (x, y)
local function bubble(level, es, x, y)
    local b = Entities.create({ type = 'gasbubble', col = 1, row = 1, props = {} })
    b.x, b.y, b.baseX, b.state, b.deadTimer = x, y, x, 'rise', 0
    es[#es + 1] = b
    level.liveEntities = es
    return b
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
    check('vida', z.state == 'fight' and boss.hpMax == 12 and boss.hp == 12 and boss.state == 'idle',
        ('12 de vida con un jugador: zona %s, vida %d/%d, estado %s'):format(z.state, boss.hp, boss.hpMax, boss.state))
    for _, d in ipairs({ 'normal', 'extreme' }) do
        local _, _, b2 = fight(d)
        local want = math.max(1, math.floor(12 * Difficulty.k('bossHp') + 0.5))
        check('vida', b2.hpMax == want, ('%s: bossHp × %.2f → %d (esperado %d)'):format(d, Difficulty.k('bossHp'), b2.hpMax, want))
    end
    Difficulty.bind(nil)
end

function cases.tiron()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    local f = boss:face()
    local mx, my = boss.nx, boss.ny
    local v0x = Pull.at(level, mx + f * 3 * T, my, pa)
    sucking(level, es, boss)
    local nx, ny = Pull.at(level, mx + f * 2 * T, my, pa)
    local fx = Pull.at(level, mx + f * 6 * T, my, pa)
    local far = Pull.at(level, mx + f * 9.5 * T, my, pa)
    local behind = Pull.at(level, mx - f * 2 * T, my, pa)
    check('tiron', v0x == 0, ('sin aspirar, nada: %.0f'):format(v0x))
    check('tiron', nx * f < 0 and math.abs(nx) > math.abs(fx) and math.abs(fx) > 0 and far == 0 and behind == 0,
        ('hacia la boca: a 2 casillas %.0f, a 6 %.0f, a 9,5 %.0f, detrás %.0f px/s'):format(nx, fx, far, behind))
    local close = math.abs(Pull.at(level, mx + f * 0.2 * T, my, pa))
    check('tiron', close < 330, ('pegado a la boca %.0f px/s < volar (330)'):format(close))
    local b = bubble(level, es, mx + f * 6 * T, my)
    local bx = Pull.at(level, b.x, b.y, b)
    local bfar = Pull.at(level, mx + f * 12 * T, my, b)
    check('tiron', math.abs(bx) > math.abs(fx) and bfar ~= 0,
        ('a una burbuja: a 6 casillas %.0f (> %.0f), a 12 %.0f'):format(bx, fx, bfar))
end

function cases.traga()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    pa.x, pa.y = 10 * T, 2 * T
    sucking(level, es, boss)
    local f = boss:face()
    local b = bubble(level, es, boss.nx + f * 3 * T, boss.ny)
    local snd = heard(function()
        run(level, es, 2.5, function() return not b.alive end, nil, holdAt(pa, 10 * T, 2 * T))
    end)
    check('traga', not b.alive and boss.gas == 1 and boss:bagFrame() == 2 and (snd.gasGulp or 0) == 1,
        ('burbuja tragada %s, gas %d, bolsa %d, gasGulp %d'):format(tostring(not b.alive), boss.gas, boss:bagFrame(), snd.gasGulp or 0))
end

function cases.chapa()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    local hp0 = boss.hp
    local snd = heard(function() burst(level, pa, boss.x - boss:face() * 0 + boss:face() * 5 * T, boss.y - T, -boss:face(), 3) end)
    check('chapa', boss.hp == hp0 and (snd.clang or 0) >= 1 and boss.state == 'idle',
        ('sin gas, ráfaga de 3: vida %d → %d, clang %d, estado %s'):format(hp0, boss.hp, snd.clang or 0, boss.state))
    boss.clangT = 0
    boss:damage(2, 'reflect')
    check('chapa', boss.hp == hp0, ('bomba devuelta sin gas: vida %d → %d'):format(hp0, boss.hp))
end

function cases.enciende()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    boss.gas = 1
    local hp0 = boss.hp
    local snd = heard(function() boss:onSpecialHit(3, pa) end)
    local IG = boss.T.IGNITE
    check('enciende', boss.state == 'choke' and boss.gas == 0 and boss.hp == hp0 - IG and (snd.chokeBang or 0) == 1,
        ('con gas: estado %s, gas %d, vida %d → %d (−%d), chokeBang %d'):format(boss.state, boss.gas, hp0, boss.hp, IG, snd.chokeBang or 0))
    run(level, es, 1.05, nil, nil, holdAt(pa, 10 * T, 2 * T))
    local hp1 = boss.hp
    boss:onSpecialHit(3, pa)
    check('enciende', boss.state == 'choke' and boss.hp == hp1 - 3, ('ahogado, ráfaga de 3: %d → %d'):format(hp1, boss.hp))
    run(level, es, 1.05, nil, nil, holdAt(pa, 10 * T, 2 * T))
    local hp1b = boss.hp
    boss:onSpecialHit(3, pa)
    check('enciende', boss.state == 'choke' and boss.hp == hp1b, ('un golpe por ahogo: otra ráfaga %d → %d'):format(hp1b, boss.hp))
    heard(function()
        run(level, es, boss.T.CHOKE_T, function() return boss.state ~= 'choke' end, nil, holdAt(pa, 10 * T, 2 * T))
    end)
    check('enciende', boss.state == 'idle' and (boss.coughN or 0) == #boss.T.COUGH_AT,
        ('al acabar: %s, tosió %d veces'):format(boss.state, boss.coughN or 0))
    boss.inv = 0
    local hp2 = boss.hp
    boss:onSpecialHit(3, pa)
    check('enciende', boss.hp == hp2, ('después, sin gas: chapa, %d → %d'):format(hp2, boss.hp))
end

function cases.boquilla()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    boss.gas = 1
    -- la boquilla arriba, lejos de la cabina; la ráfaga a su altura, desde delante
    boss.ny = boss.y - 3.5 * T
    local nb, cab = boss:nozzleBox(), boss:contactBoxes()
    local y = nb.y + nb.h / 2
    local clear = y < cab[1].y and y < cab[2].y
    local hp0 = boss.hp
    burst(level, pa, boss.nx + boss:face() * 5 * T, y, -boss:face(), 1)
    check('boquilla', clear and boss.state == 'choke' and boss.hp == hp0 - boss.T.IGNITE,
        ('ráfaga a la boquilla (y %.0f, cabina desde %.0f): estado %s, vida %d → %d'):format(y, math.min(cab[1].y, cab[2].y),
        boss.state, hp0, boss.hp))
end

function cases.devuelta()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    boss.gas = 1
    pa.x, pa.y = boss.x + boss:face() * 7 * T, 6 * T
    boss.bombT = 0
    local bomb
    run(level, es, 0.3, function() bomb = liveOf(es, 'glowbomb')[1]; return bomb ~= nil end)
    boss.bombT = 99
    check('devuelta', bomb ~= nil and bomb.owner == boss, 'tira una bomba suya: ' .. (bomb and bomb.state or 'ninguna'))
    if not bomb then return end
    local hp0 = boss.hp
    run(level, es, 3, function() return boss.state == 'choke' or not bomb.alive end, nil, function()
        if bomb.state == 'falling' then pa.x, pa.y = bomb.x, bomb.y + 10 else pa.x, pa.y = 11 * T, 2 * T end
        pa.vy = -300
    end)
    check('devuelta', boss.state == 'choke' and boss.hp == hp0 - boss.T.IGNITE,
        ('devuelta subiendo con gas: estado %s, vida %d → %d'):format(boss.state, hp0, boss.hp))
end

function cases.explosion()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    boss.gas = 1
    boss.ny = boss.y - 3.5 * T
    local f = boss:face()
    local b = bubble(level, es, boss.nx + f * 1.5 * T, boss.ny - 0.5 * T)
    local cab = boss:contactBoxes()
    local hp0 = boss.hp
    pa.x, pa.y = 10 * T, 2 * T
    b:explode(level)
    check('explosion', boss.state == 'choke' and boss.hp == hp0 - boss.T.IGNITE and b.y < cab[1].y - 1.8 * T,
        ('burbuja que explota junto a la boquilla: estado %s, vida %d → %d'):format(boss.state, hp0, boss.hp))
end

function cases.soplar()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    boss:nextAttack()
    local a1 = boss.state
    boss:enter('idle'); boss:nextAttack()
    check('soplar', a1 == 'suck_warn' and boss.state == 'suck_warn', ('fase 1: %s, %s'):format(a1, boss.state))
    boss:enter('idle')
    boss:damage(1, 'x')         -- (sin gas: nada)
    boss.state = 'choke'; boss.inv = 0
    boss:damage(6)
    boss:enter('idle')
    boss.lastAttack = nil
    boss:nextAttack()
    local b1 = boss.state
    boss:enter('idle'); boss:nextAttack()
    local b2 = boss.state
    boss:enter('idle'); boss:nextAttack()
    local b3 = boss.state
    check('soplar', boss:phase() == 2 and b1 == 'suck_warn' and b2 == 'blow_warn' and b3 == 'suck_warn',
        ('fase 2 (vida %d): %s → %s → %s'):format(boss.hp, b1, b2, b3))
    boss:enter('idle'); boss.lastAttack = 'suck'; boss:nextAttack()
    boss.gas = 1
    pa.x, pa.y = boss.x + boss:face() * 6 * T, 5 * T
    pa.invT = 99
    local snd = heard(function()
        run(level, es, boss.T.BLOW_WARN + 1.5, nil, nil, holdAt(pa, pa.x, pa.y))
    end)
    local f = boss:face()
    local push = Pull.at(level, boss.nx + f * 2 * T, boss.ny, pa)
    local muds, logs = 0, 0
    for _, e in ipairs(liveOf(es, 'swampspit')) do if e.kind == 'log' then logs = logs + 1 else muds = muds + 1 end end
    check('soplar', boss.state == 'blow' and boss.gas == 0 and push * f > 0,
        ('soplando: estado %s, gas %d, empuje a 2 casillas %.0f px/s (lejos)'):format(boss.state, boss.gas, push))
    check('soplar', (snd.spitMud or 0) >= 2 and (snd.spitLog or 0) >= 1 and muds + logs >= 1,
        ('escupe: spitMud %d, spitLog %d; vivas %d plastas, %d troncos'):format(snd.spitMud or 0, snd.spitLog or 0, muds, logs))
end

function cases.plasta()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    pa.x, pa.y = boss.nx + boss:face() * 5 * T, boss.ny
    local hp0 = pa.hp
    boss:spit(level, 'mud', pa)
    local spit = liveOf(es, 'swampspit')[1]
    run(level, es, 2, function() return pa.hp < hp0 end, nil, holdAt(pa, pa.x, pa.y))
    check('plasta', spit and spit.kind == 'mud' and pa.hp == hp0 - 1 and (pa.heavyT or 0) > 0,
        ('plasta: vida %d → %d, heavyT %.2f'):format(hp0, pa.hp, pa.heavyT or 0))
    -- pesado: cae más y aletea menos (dos jugadores iguales, solo uno pesado)
    local function drop(heavy, flap)
        local lv = fight(nil)
        local p = player(lv, 12 * T, 4 * T, 0)
        lv.players = { p }
        p.heavyT = heavy and 5 or 0
        local y0 = p.y
        for i = 1, 20 do
            for k in pairs(stub.state) do stub.state[k] = false end
            stub.state.jump_pressed = flap and i == 1
            p:update(DT, lv)
        end
        return p.y - y0
    end
    local fall, fallH = drop(false, false), drop(true, false)
    local up, upH = drop(false, true), drop(true, true)
    for k in pairs(stub.state) do stub.state[k] = false end
    check('plasta', fallH > fall and upH > up,
        ('en 1/3 s: cae %.0f / pesado %.0f px; aleteando %.0f / pesado %.0f px'):format(fall, fallH, up, upH))
end

function cases.tronco()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    pa.x, pa.y = boss.nx + boss:face() * 5 * T, boss.ny
    local hp0 = pa.hp
    boss:spit(level, 'log', pa)
    run(level, es, 2, function() return pa.hp < hp0 end, nil, holdAt(pa, pa.x, pa.y))
    check('tronco', pa.hp == hp0 - 1, ('tronco: vida %d → %d'):format(hp0, pa.hp))
    -- la ráfaga lo parte y se para: el jefe (con gas) no se entera
    boss.gas, boss.inv = 1, 0
    pa.invT = 99
    pa.x = boss.nx + boss:face() * 8 * T
    boss:spit(level, 'log', pa)
    local log
    for _, e in ipairs(liveOf(es, 'swampspit')) do if e.kind == 'log' and e.state == 'fly' then log = e end end
    run(level, es, 0.25, nil, nil, holdAt(pa, pa.x, pa.y))
    local cut = heard(function() burst(level, pa, log.x + boss:face() * 2 * T, log.y, -boss:face(), 3) end)
    check('tronco', log and log.state ~= 'fly' and boss.state ~= 'choke' and boss.gas == 1 and (cut.vineCut or 0) == 1,
        ('ráfaga contra el tronco: tronco %s, jefe %s con gas %d, vineCut %d'):format(log and log.state or '-', boss.state,
        boss.gas, cut.vineCut or 0))
end

function cases.contacto()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    local nb = boss:nozzleBox()
    local hp0 = pa.hp
    run(level, es, 0.1, function() return pa.hp < hp0 end, nil, holdAt(pa, nb.x + nb.w / 2, nb.y + nb.h / 2))
    check('contacto', pa.hp == hp0 - 1, ('la boquilla: %d → %d'):format(hp0, pa.hp))
    boss:enter('choke')
    pa.invT, pa.hurtT = 0, 0
    local hp1 = pa.hp
    run(level, es, 0.5, nil, nil, function()
        local b = boss:nozzleBox()
        pa.x, pa.y, pa.vy = b.x + b.w / 2, b.y + b.h / 2, 0
        pa.invT = 0
    end)
    check('contacto', pa.hp == hp1, ('ahogado, la boquilla no: %d → %d'):format(hp1, pa.hp))
    for _, side in ipairs({ -1, 1 }) do
        boss:enter('idle')
        calm(boss)
        boss.facing = side
        pa.invT, pa.hurtT, pa.hp = 0, 0, 3
        local hp2 = pa.hp
        local c = boss:contactBoxes()[1]
        run(level, es, 0.1, function() return pa.hp < hp2 end, nil, holdAt(pa, c.x + c.w / 2, c.y + c.h / 2))
        check('contacto', pa.hp == hp2 - 1, ('la cabina (mirando %d): %d → %d'):format(side, hp2, pa.hp))
    end
end

function cases.fase2()
    local level, es, boss = fight(nil)
    calm(boss)
    local f1 = boss:bagFrame()
    boss.state = 'choke'
    local snd = heard(function() boss:damage(6) end)
    boss:enter('idle')
    check('fase2', f1 == 1 and boss.hp == 6 and boss:phase() == 2 and boss:bagFrame() == 4 and (snd.bagRip or 0) == 1,
        ('bolsa %d → %d, vida %d, fase %d, bagRip %d'):format(f1, boss:bagFrame(), boss.hp, boss:phase(), snd.bagRip or 0))
end

function cases.huye()
    local level, es, boss, pa, ctrl, z = fight(nil)
    calm(boss)
    pa.invT = 999
    boss.state = 'choke'; boss.lastAttack = 'suck'
    boss:damage(5)
    boss:enter('blow')
    run(level, es, 1.2, nil, ctrl, holdAt(pa, 11 * T, 2 * T))
    boss.state = 'choke'; boss.inv = 0
    boss:damage(boss.hp)
    local spits = #liveOf(es, 'swampspit')
    local seen, order = {}, {}
    run(level, es, 30, function()
        if not seen[boss.state] then order[#order + 1] = boss.state end
        seen[boss.state] = true
        return not boss.alive
    end, ctrl)
    check('huye', spits == 0, 'sin plastas ni troncos tras la derrota: ' .. spits)
    check('huye', seen.dying_hold and seen.fleeing and boss.state == 'dead', 'estados: ' .. table.concat(order, ' → '))
    check('huye', boss.x > z.x1, ('fuera de la zona por la derecha: x=%.0f, borde %.0f'):format(boss.x, z.x1))
    check('huye', z.state == 'cleared', 'zona: ' .. z.state)
end

function cases.paquete()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    boss.gas = 1
    boss.facing = 1
    pa.x, pa.y = 14 * T, 2 * T
    sucking(level, es, boss)
    run(level, es, 0.5, nil, nil, holdAt(pa, pa.x, pa.y))
    local _, _, cl = fight(nil)
    cl.x, cl.y, cl.state, cl.deadTimer = boss.x, boss.y, boss.state, boss.deadTimer
    local pk = boss:netPack()
    cl:netApply(pk, pk, 1)
    local a, b = boss:nozzleBox(), cl:nozzleBox()
    check('paquete', cl.gas == 1 and cl:face() == 1 and cl:bagFrame() == 2 and math.abs(a.x - b.x) <= 1 and math.abs(a.y - b.y) <= 1,
        ('cliente: gas %d, mira %d, boquilla %.0f,%.0f / %.0f,%.0f'):format(cl.gas, cl:face(), a.x, a.y, b.x, b.y))
end

function cases.risa()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    boss:onPlayerDeath(pa)
    check('risa', (boss.laughT or 0) > 0 and boss:pilotPose() == 'laugh' and boss.state == 'idle',
        ('muere un jugador: laughT %.2f, pose %s, estado %s'):format(boss.laughT or 0, boss:pilotPose(), boss.state))
    pa.invT = 99
    local snd = heard(function() run(level, es, 1.5, nil, nil, holdAt(pa, 14 * T, 3 * T)) end)
    check('risa', snd.mirrorLaugh == 4 and boss:pilotPose() ~= 'laugh', ('una carcajada por cabezada: %d'):format(snd.mirrorLaugh or 0))
end

function cases.cruza()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    pa.invT = 99
    local zx0, zx1 = boss:zb()
    local mid = (zx0 + zx1) / 2
    local side0, x0 = boss.side, boss.x
    boss.holdT = 0
    local attacked, flipT = false, nil
    run(level, es, 4, function()
        if boss.state ~= 'cross' and boss.state ~= 'idle' then attacked = true end
        if boss.state == 'cross' and not flipT and boss.facing == -boss.side then flipT = boss.deadTimer end
        return boss.state == 'idle' and boss.side ~= side0
    end, nil, holdAt(pa, mid, 2 * T))
    check('cruza', boss.side == -side0 and math.abs(boss.x - boss:sideX()) < 2 and (boss.x - mid) * (x0 - mid) < 0 and not attacked,
        ('lado %d → %d, x %.0f → %.0f, sin atacar %s'):format(side0, boss.side, x0, boss.x, tostring(not attacked)))
    check('cruza', boss.facing == -boss.side and flipT and math.abs(flipT - boss.T.CROSS_T / 2) < 0.05,
        ('mira al centro (%d), se gira a %.2f s'):format(boss.facing, flipT or -1))
end

-- RODEARLO (el usuario, 2026-12-22: la boquilla, siempre a su altura, no dejaba pasar a quien quedaba detrás): solo sigue
-- a quien tiene DELANTE; con el jugador detrás, o cruzando, se queda baja, junto al lodo, y se pasa por encima
function cases.rodear()
    for _, h in ipairs({ 2, 4, 6 }) do
        local level, es, boss, pa = fight(nil)
        calm(boss)
        pa.invT = 0
        local hp0 = pa.hp
        local x, y = boss.x + 2.6 * T, h * T                       -- detrás de la máquina, a esa altura
        local surf = Mud.surfaceY(level)
        run(level, es, 1.5, nil, nil, holdAt(pa, x, y))
        local b = boss:nozzleBox()
        local low = b.y > surf - 2 * T
        -- y vuelve a ponerse delante, volando por encima a su velocidad (FLY_SPD), sin prisa por esquivar nada
        local yy = math.min(y, 5 * T)
        for _ = 1, 5 * 60 do
            x = x - PlayerAdventure.FLY_SPD * DT
            run(level, es, DT, nil, nil, holdAt(pa, x, yy))
            if x < boss.nx - 3 * T then break end
        end
        check('rodear', low and pa.hp == hp0 and x < boss.nx - 3 * T,
            ('detrás en la fila %d: boquilla baja %s; pasa delante por encima, vida %d → %d'):format(h, tostring(low), hp0, pa.hp))
        -- delante otra vez: la boquilla vuelve a seguirlo
        run(level, es, 3, nil, nil, holdAt(pa, boss.nx - 4 * T, 4 * T))
        check('rodear', math.abs(boss.ny - 4 * T) < T / 2, ('delante, lo sigue: boquilla a %.1f casillas (él a 4)'):format(boss.ny / T))
    end
    -- cruzando hacia el jugador: también baja (se le pasa por encima)
    local level, es, boss, pa = fight(nil)
    calm(boss)
    local hp0, zx0 = pa.hp, boss:zb()
    run(level, es, 1, nil, nil, holdAt(pa, zx0 + 4 * T, 3.5 * T))
    boss.holdT = 0
    local top = math.huge
    run(level, es, 3, function()
        if boss.state == 'cross' and boss.deadTimer > 0.9 then top = math.min(top, boss:nozzleBox().y) end
        return boss.state == 'idle' and boss.side == -1
    end, nil, holdAt(pa, zx0 + 4 * T, 3.5 * T))
    check('rodear', pa.hp == hp0 and top > 6 * T, ('cruza por debajo del jugador: vida %d → %d, lo más alto de la boquilla, fila %.1f'):format(hp0, pa.hp, top / T))
    -- escondido detrás no se está a salvo para siempre: a los BEHIND_T s cruza y se gira hacia él
    level, es, boss, pa = fight(nil)
    calm(boss)
    pa.invT = 99
    local crossed = run(level, es, boss.T.BEHIND_T + 0.5, function() return boss.state == 'cross' end, nil, holdAt(pa, boss.x + 2.6 * T, 3 * T))
    check('rodear', crossed, ('detrás más de %.1f s: cruza'):format(boss.T.BEHIND_T))
end

-- ── La etapa del jefe (assets/levels/pantano_chupacienagas.json) ─────────────
local AutoScroll = require 'src/world/systems/AutoScroll'
local Sim = require 'src/world/systems/Sim'
local PILLAR = 59
local STAGE = 'assets/levels/pantano_chupacienagas.json'
local function stageLevel()
    local level = Level.new(STAGE)
    Difficulty.bind(level)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    for _, e in ipairs(es) do if e.wantsLevel then e.levelRef = level end end
    level.liveEntities, level.players = es, {}
    local boss
    for _, e in ipairs(es) do if e.def.name == 'swampsucker' then boss = e end end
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
    check('etapa_jefe', boss and z and level.autoScroll and boss.zone == z and z.music == 'swampsucker_boss' and level.mud,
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
            phase, reached, scroll = 'pelea', t, level.autoScroll.state
            boss.state, boss.inv = 'choke', 0
            boss:damage(boss.hp)
        elseif phase == 'pelea' and z.state == 'cleared' then
            phase = 'meta'
        end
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

local ORDER = { 'vida', 'tiron', 'traga', 'chapa', 'enciende', 'boquilla', 'devuelta', 'explosion', 'soplar', 'plasta',
                'tronco', 'contacto', 'fase2', 'huye', 'paquete', 'risa', 'cruza', 'rodear', 'etapa_jefe' }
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
