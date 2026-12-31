-- tools/tests/armatoste_rules — reglas del ARMATOSTE, el jefe final (docs/design/flappy-zone-6-ocean.md, docs/bosses/armatoste.md), en
-- una sala Flappy con mar y la cantera debajo hecha aquí, tras la entrada del jefe:
--   vida        24 de vida con un jugador; la dificultad la escala (`bossHp`)
--   chapa       con el motor en marcha, la ráfaga se para y no le hace nada (clang)
--   bomba       una ronda de cada dos, hacia el jugador; devuelta, NO le quita vida y se le para el motor, esté haciendo lo que esté haciendo
--   ocasion     en las cinco dificultades: quien se pone debajo de la bomba y sube la devuelve
--   ventana     parado, la ráfaga le quita 2 por carga (como mucho un tercio de su vida); un golpe por ventana; dura lo del diseño
--   raqueta     una bala suya devuelta: −2, también con el motor en marcha
--   salva       avisa; 4 balas de 5 y siempre un hueco por el que se pasa cerca de donde estás
--   carga       avisa con la franja; cruza y se gira una vez; −1 dentro; por el otro lado de la franja, nada
--   aspira      fase 2: tira (con ancla, la mitad), se le gana volando, y vienen tablones de detrás
--   foco        fase 2: te sigue más despacio de lo que vuelas; a quien alumbra le dispara: quieto te da, moviéndote casi nunca
--   fases       al 75 % se le cae la plancha; cada fase, su baraja; nunca más de dos ataques seguidos en el mismo lado
--   redes       avisa y dispara 2 o 3 a tu altura; moviéndote siempre hacia el mismo lado se esquivan; quieto, −1
--   troncos     caen donde dicen sus marcas, uno encima de ti, y al lado siempre hay un hueco; él no se para
--   vendaval    fase 2: empuja hacia abajo y lejos de él, menos de lo que se vuela; con balas
--   movimiento  no para: viaja por su mitad de la arena, sin salirse; cruza por donde NO estás, con su franja
--   proyectil   el primero, marcado donde estás; quieto −1, apartándose nada; roto en el aire no estalla
--   cadena      la línea se fija antes de salir; quieto −1, apartándose nada; la sierra vuelve
--   parejas     en la fase 1, ninguna; desde el 75 %, una de cada dos; desde la 2ª arma volada, siempre, y con fuego
--   giro        ningún golpe baja de la mitad; nadie sale herido; las cinco al rojo; ni una bomba más
--   armas       frías, clang; al rojo, rajada y volada; su ataque se acaba y deja una carga; una ráfaga, un arma; más jugadores, más golpes
--   fuego       las dos columnas de los escapes avisan y queman
--   chatarra    con cuatro armas voladas: seis trozos, y al lado siempre un hueco
--   ultimo      sin armas: tres líneas avisadas y colgado; sin darle, otra vez; las balas devueltas no lo rematan
--   lineas      en cada rebote, su cuerpo no se sale de las líneas de puntos que lo anuncian
--   retardo     en línea: cuenta el arma que veía al rojo quien disparó, con hasta 300 ms, cruzando o recién girada
--   turnos      con varios (en línea), cada ataque del duelo va a por otro y lo mantiene; uno caído no cuenta; uno solo, siempre él
--   duelo       sin vida no muere: máquina a la cantera, silencio, y vuelve él con otra barra y otra música; nadie le hace daño mientras
--   paragolpe   en el duelo la ráfaga da en el paraguas; mareado, le quita vida
--   peloteo     te devuelve la bomba (1 vez; con media vida, 2), más rápida; la siguiente lo marea sin quitarle vida; en cada dificultad se puede
--   estocada    de 2 en 2 (de 3 en 3), desde donde esté; la línea se fija antes de salir; quien se aparta no recibe; quieto, −1
--   lanzado     el paraguas sigue el camino dibujado, suelta balas y vuelve a su mano; −1 en el camino
--   vuelo       en el duelo vuela por toda la arena sin pasar por encima de quien está quieto; la chatarra, con otro ataque encima
--   pared       pegado a una pared no se está a salvo de ninguno
--   a_medias    un golpe que lo deja en la mitad no cambia el ataque en marcha; si estaba sacando la bomba, la tormenta ya
--   balas       los dibujos de balas: tenues, nada; solo la caja pequeña; se rompen al tocar; raqueta y escudo; noqueado, se deshacen; el cliente, las mismas
--   tormenta    al 50 % y al 25 % ningún golpe pasa de ahí sin ella; aparta a todos, 7 s, sin nada más, y después saca la bomba
--   camino      en cada dibujo, dificultad y semilla hay camino para un cuerpo 1,5 veces el tuyo, con el vuelo de verdad (KIND=storm SEEDS=20)
--   marca       con la bomba en el aire: azul en el motor, dorada en la bomba si está a mano; en la entrada también
--   caras       nunca con la cara en blanco; parado y derrotado, mareado
--   contacto    casco, puesto y sierra −1; parado, nada
--   entrada     llega, se ríe, la bomba le cae a él, sacude el puño; nadie sale herido
--   derrota     (en el duelo) cae a la cantera: dying_hold → fleeing → dead, dentro de la arena; sin balas; la zona se abre
--   paquete · risa   como los otros jefes Flappy
-- Y su etapa (assets/levels/oceano_armatoste.json, el nivel de verdad):
--   etapa_jefe  un piloto sencillo llega a la arena sin morir; vencido a la fuerza, vuela a la meta
--   pelea       en la arena de verdad, un piloto con las cargas de un jugador le gana: bombas, armas al rojo, último cartucho y duelo
--               (SEED= otra partida, DIFF= otra dificultad, TRACE=1 la cuenta paso a paso)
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
    boss.holdT, boss.inv, boss.laneY, boss.thrown, boss.since, boss.pairN = 99, 0, nil, true, 0, 0
    boss:clearOver()
end
-- A la segunda mitad sin pasar por el giro, con las armas de `gone` ya voladas
local function enrage(boss, gone)
    boss:initRage()
    boss.raging, boss.ph = true, 3
    for _, i in ipairs(gone or {}) do boss['u' .. i] = 0 end
    boss.hp = boss:rageHp()
end
local function attack(boss, side, name, ph)
    calm(boss, side)
    if ph == 3 then if not boss.raging then enrage(boss) end
    else boss:initRage(); boss.hp, boss.ph = ph == 2 and math.floor(boss.hpMax * 0.7) or boss.hpMax, ph or 1 end
    local deck = boss:deck()
    for i = #deck, 1, -1 do if deck[i] == name then boss.step = i - 1 end end
    boss.holdT = 0
end
local FLYING = { cannonball = true, glowbomb = true, netshot = true, loglob = true, junklob = true, flakshell = true, flapcharge = true }
-- Directo al duelo (sin la caída ni la vuelta), quieto en su sitio
local function duel(level, es, boss, pa, half)
    boss:onFakeDefeat()
    run(level, es, 12, function() return boss.state == 'd_idle' end, nil, holdAt(pa, 11 * T, 5 * T))
    if half then boss.hp = math.floor(boss.hpMax / 2) end
    boss.holdT, boss.inv = 99, 0
end
local function duelAttack(boss, name)
    boss:toIdle()
    local deck = boss.T.D_DECK[boss:duelRage() and 2 or 1]
    for i = #deck, 1, -1 do if deck[i] == name then boss.step = i - 1 end end
    boss.holdT, boss.inv, boss.stormDue, boss.sinceStorm = 0, 0, false, 99
end
local function clear(es)
    for _, e in ipairs(es) do if FLYING[e.def.name] then e.alive = false; e.state = 'reserve' end end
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
    check('vida', z.state == 'fight' and boss.hpMax == 24 and boss.hp == 24 and boss:isActive(), ('24 de vida con un jugador: zona %s, vida %d/%d, estado %s'):format(z.state, boss.hp, boss.hpMax, boss.state))
    local _, _, b2 = fight('extreme')
    local want = math.max(1, math.floor(24 * Difficulty.k('bossHp') + 0.5))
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
    -- y una ronda sí y otra no
    clear(es); boss.round = 0
    local with = {}
    for i = 1, 4 do boss:toStand(); boss.holdT = 99; with[i] = boss.thrown and 0 or 1 end
    check('bomba', table.concat(with) == '1010', 'rondas con bomba: ' .. table.concat(with))
    -- devuelta en cualquier estado
    for _, a in ipairs({ { 'volley', 1 }, { 'charge', 1 }, { 'chain', 1 }, { 'suck', 2 }, { 'light', 2 }, { 'flak', 2 } }) do
        for _, side in ipairs({ 1, -1 }) do
            clear(es); attack(boss, side, a[1], a[2])
            run(level, es, 0.5, nil, nil, holdAt(pa, 18 * T, 9 * T))
            local hp0, st = boss.hp, boss.state
            local b = boss:freeMinion(level, 'glowbomb')
            b:appearAt(18 * T, 5 * T); b.owner = boss; b:lob(18 * T, 8 * T)
            b:onReflect(pa)
            run(level, es, 2, function() return boss.state == 'stalled' end, nil, holdAt(pa, 18 * T, 9 * T))
            check('bomba', boss.state == 'stalled' and boss.hp == hp0, ('%s (lado %d): %d → %d, %s'):format(st, side, hp0, boss.hp, boss.state))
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
    burst(level, pa, boss.x - 5 * T, boss.y + 30, 1, 2)
    check('ventana', boss.hp == hp0 - 4, ('ráfaga de 2 (2 por carga): %d → %d'):format(hp0, boss.hp))
    run(level, es, 0.5, nil, nil, holdAt(pa, 11 * T, 2 * T))
    local hp1 = boss.hp
    boss:onSpecialHit(3, pa)
    check('ventana', boss.hp == hp1, ('un golpe por ventana: %d → %d'):format(hp1, boss.hp))
    check('ventana', run(level, es, 1.0, function() return boss.state ~= 'stalled' end, nil, holdAt(pa, 11 * T, 2 * T)), 'tras el golpe arranca pronto: ' .. boss.state)
    calm(boss); boss.hp = boss.hpMax; boss:stall(); boss.inv = 0
    boss:onSpecialHit(5, pa)
    check('ventana', boss.hp == 24 - 8, ('ráfaga de 5: como mucho un tercio, → %d'):format(boss.hp))
    for ph = 1, 2 do
        calm(boss); boss.hp = ({ 24, 16 })[ph]; boss.ph = ph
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
        check('raqueta', boss.hp == hp0 - 2 and pa.hp == 3 and boss.state == 'stand', ('lado %d, su bala de vuelta: %d → %d, sin pararlo'):format(side, hp0, boss.hp))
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
        local mx = boss:at(boss.ANCHORS.mouth[1], boss.ANCHORS.mouth[2])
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
        clear(es); attack(boss, side, 'light', 2)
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
    -- le tira a donde está: a quien se queda quieto le da; a quien no para de moverse, casi nunca
    local function hits(move)
        local n, N = 0, 16
        for k = 1, N do
            clear(es); attack(boss, k % 2 == 0 and 1 or -1, 'light', 2)
            local t, hp = 0, 99
            pa.hp, pa.hpMax, pa.invT, pa.hurtT = 99, 99, 0, 0
            run(level, es, 8, function()
                t = t + DT
                if pa.hp < hp then n, hp = n + hp - pa.hp, pa.hp end
                if boss.state == 'stand' and t > 1 then boss.holdT, boss.thrown = 99, true end
            end, nil, function()
                pa.x, pa.y, pa.vy = 18 * T, 5.2 * T + (move and 3.4 * T * math.sin(t * 1.6 + k) or 0), 0
                pa.invT, pa.hurtT = 0, 0
            end)
        end
        pa.hp, pa.hpMax = 3, 3
        return n / N
    end
    local still, moving = hits(false), hits(true)
    check('foco', still >= 2 and moving <= 1, ('golpes por foco: quieto %.1f, sin parar de moverse %.1f'):format(still, moving))
end

function cases.fases()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    local frames = love.image.newImageData('assets/images/bosses/armatoste/hull-Sheet.png'):getWidth() / 64
    local snd = heard(function()
        calm(boss); boss.hp = 19; boss:stall(); boss.inv = 0
        boss:onSpecialHit(1, pa)
    end).plateOff or 0
    check('fases', frames == 15 and snd == 1 and boss:phase() == 2, ('%d cuadros de casco; al 75 %% cae la plancha: %d; fase %d'):format(frames, snd, boss:phase()))
    for ph = 1, 3 do
        local got, swaps, since, worst = {}, 0, 0, 0
        calm(boss); boss:initRage()
        if ph == 3 then enrage(boss) else boss.hp, boss.ph = ({ 24, 17 })[ph], ph end
        boss.step = 0
        local n = #boss:deck()
        while #got < n do
            clear(es); boss.holdT, boss.thrown = 0, true
            run(level, es, 12, function() return boss.state ~= 'stand' end, nil, holdAt(pa, 18 * T, 6 * T))
            if boss.state == 'swap_warn' then swaps, since = swaps + 1, 0
            else
                got[#got + 1] = boss.state:gsub('_warn', '')
                since = boss.state == 'charge_warn' and 0 or since + 1
                worst = math.max(worst, since)
            end
            run(level, es, 14, function() return boss.state == 'stand' end, nil, holdAt(pa, 18 * T, 6 * T))
        end
        check('fases', table.concat(got, ' ') == table.concat(boss.T.DECK[ph], ' ') and swaps >= 1 and worst <= 2, ('fase %d: %s; cambia de lado %d veces, nunca más de %d ataques seguidos en el mismo'):format(ph, table.concat(got, ' '), swaps, worst))
    end
end

-- ── La máquina que no para, y la segunda mitad ────────────────────────────────
function cases.movimiento()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    local z = boss.zone
    for ph = 1, 3 do
        if ph == 3 then calm(boss); enrage(boss) else calm(boss); boss.hp, boss.ph = ({ 24, 17 })[ph], ph end
        local lx, ly, len, x0, x1, y0, y1, still, jump = boss.x, boss.y, 0, 1e9, -1e9, 1e9, -1e9, 0, 0
        run(level, es, 10, function()
            local d = math.sqrt((boss.x - lx) ^ 2 + (boss.y - ly) ^ 2)
            len, jump, still = len + d, math.max(jump, d), still + (d < 0.3 and DT or 0)
            lx, ly = boss.x, boss.y
            x0, x1, y0, y1 = math.min(x0, lx), math.max(x1, lx), math.min(y0, ly), math.max(y1, ly)
        end, nil, holdAt(pa, 11 * T, 5 * T))
        check('movimiento', len > 1000 and still < 0.8 and x1 - x0 > 120 and y1 - y0 > 120 and x0 > (z.x0 + z.x1) / 2 - 20 and x1 < z.x1 - 150 and y0 > 150 and y1 < 9 * T and jump < 12,
            ('fase %d: %.0f px en 10 s, quieto %.1f s; x %.0f-%.0f (arena %.0f-%.0f), y %.0f-%.0f'):format(ph, len, still, x0, x1, z.x0, z.x1, y0, y1))
    end
    -- cruza por donde NO estás, con la franja dibujada
    for _, y in ipairs({ 2.5 * T, 8.5 * T }) do
        clear(es); calm(boss, 1); boss:initRage(); boss.hp, boss.ph = 24, 1
        boss.since, boss.step, boss.holdT = 2, 0, 0
        pa.hp, pa.invT, pa.hurtT = 3, 0, 0
        local warn, lane = 0, nil
        run(level, es, 8, function()
            if boss.state == 'swap_warn' then warn, lane = warn + DT, boss.laneY end
            return warn > 0 and boss.state == 'stand'
        end, nil, holdAt(pa, 18 * T, y))
        check('movimiento', boss.side == -1 and warn >= 0.8 and pa.hp == 3 and lane and (lane > 5.5 * T) == (y < 5.5 * T), ('en la fila %.0f: aviso %.2f s, pasa por el otro lado, −%d'):format(y / T + 1, warn, 3 - pa.hp))
    end
end

function cases.proyectil()
    local level, es, boss, pa = fight(nil)
    for ph = 1, 3 do
        clear(es); attack(boss, 1, 'flak', ph); pa.invT = 999
        local seen, n, first, pieces = {}, 0, nil, 0
        run(level, es, 5, function()
            for _, e in ipairs(liveOf(es, 'flakshell')) do
                if not seen[e] and e.state == 'fly' then seen[e] = true; n = n + 1; first = first or { e.tx, e.ty, e.fuseT } end
            end
            pieces = math.max(pieces, #balls(es))
            if boss.state == 'stand' and n > 0 then boss.holdT = 99 end
        end, nil, holdAt(pa, 15 * T, 5 * T))
        check('proyectil', n == boss.T.FLAK[ph] and first and math.abs(first[1] - 15 * T) < 3 and math.abs(first[2] - 5 * T) < 3 and first[3] >= 1 and pieces >= 6 and #balls(es) == 0,
            ('fase %d: %d proyectiles, el primero marcado donde estás con %.2f s de aviso; hasta %d trozos, y se apagan'):format(ph, n, first and first[3] or 0, pieces))
    end
    -- quieto da; apartándose nada más ver la marca, no
    local function go(move)
        clear(es); calm(boss, 1); pa.hp, pa.invT, pa.hurtT = 3, 0, 0
        local x, y = 15 * T, 5 * T
        boss.gunA = 0
        pa.x, pa.y = x, y
        boss:fireFlak(level, pa, 1)
        run(level, es, 2.4, nil, nil, function() if move then x = math.max(10 * T, x - 280 * DT) end; pa.x, pa.y, pa.vy = x, y, 0 end)
        return 3 - pa.hp
    end
    local still, away = go(false), go(true)
    check('proyectil', still == 1 and away == 0, ('quieto −%d; apartándose −%d'):format(still, away))
    -- la ráfaga lo rompe antes: sin trozos
    clear(es); calm(boss, 1); pa.invT = 999; pa.x, pa.y = 13 * T, 5 * T
    boss:fireFlak(level, pa, 1)
    local e = liveOf(es, 'flakshell')[1]
    run(level, es, 0.4, nil, nil, holdAt(pa, 13 * T, 5 * T))
    burst(level, pa, e.x - 2 * T, e.y, 1, 1)
    run(level, es, 1.2, nil, nil, holdAt(pa, 13 * T, 5 * T))
    check('proyectil', #balls(es) == 0, 'roto en el aire no estalla: ' .. #balls(es) .. ' trozos')
end

function cases.cadena()
    local level, es, boss, pa = fight(nil)
    for _, side in ipairs({ 1, -1 }) do
        local function go(move)
            clear(es); attack(boss, side, 'chain', 1); pa.hp, pa.invT, pa.hurtT = 3, 0, 0
            local x, y, fixed, steady, warn, away = boss.x - side * 7 * T, 6 * T, nil, true, 0, 0
            run(level, es, 5, function()
                if boss.state == 'chain_warn' then warn = warn + DT end
                if boss.path and warn > boss.T.CHAIN_TRACK + 0.02 then
                    fixed = fixed or table.concat(boss.path, ',')
                    if table.concat(boss.path, ',') ~= fixed then steady = false end
                end
                if boss.state == 'chain' then away = math.max(away, math.abs(boss:chainAt() - boss.x)) end
                return fixed and boss.state == 'stand'
            end, nil, function()
                if move and fixed then y = math.max(2 * T, y - 300 * DT) end       -- (se aparta cuando la línea ya está fija)
                pa.x, pa.y, pa.vy = x, y, 0
            end)
            return 3 - pa.hp, steady, warn, away
        end
        local still, steady, warn, away = go(false)
        local moved = go(true)
        check('cadena', still == 1 and moved == 0 and steady and warn >= 0.9 and away > 500 and boss:sawPose() == 'folded',
            ('lado %d: aviso %.2f s, la línea se fija antes=%s, llega a %.0f px y vuelve; quieto −%d, apartándose −%d'):format(side, warn, tostring(steady), away, still, moved))
    end
end

function cases.parejas()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    local function count(ph, gone, name, n)
        local got = {}
        clear(es); calm(boss, 1); boss:initRage()
        if ph == 3 then enrage(boss, gone) else boss.hp, boss.ph = ({ 24, 17 })[ph], ph end
        for _ = 1, n do
            boss:clearOver(); boss:pairUp(name)
            got[#got + 1] = boss.logsT and 'L' or boss.galeT and 'V' or boss.ventT and 'F' or '-'
        end
        boss:clearOver()
        return table.concat(got)
    end
    local a, b, c, d = count(1, nil, 'volley', 4), count(2, nil, 'volley', 6), count(3, { 3 }, 'volley', 6), count(3, { 3, 4 }, 'volley', 6)
    check('parejas', a == '----' and not b:find('F') and select(2, b:gsub('%-', '')) == 3 and select(2, c:gsub('%-', '')) == 3 and not d:find('%-') and d:find('F') and d:find('L') and d:find('V') ~= nil,
        ('salva, fase 1: %s; fase 2: %s; un arma menos: %s; dos menos: %s (L troncos, V vendaval, F fuego)'):format(a, b, c, d))
    -- nunca dos cosas encima, ni nada encima de lo que no está en la tabla
    check('parejas', count(3, { 1, 2 }, 'charge', 4) == '----' and count(3, { 1, 2 }, 'raid', 2) == '--', 'la carga y la chatarra van solas')
end

function cases.giro()
    local level, es, boss, pa = fight(nil)
    for _, how in ipairs({ 'ráfaga', 'raqueta' }) do
        clear(es); calm(boss, 1); boss:initRage(); boss.hp, boss.ph = 13, 2
        if how == 'ráfaga' then boss:stall(); boss.inv = 0; boss:onSpecialHit(5, pa) else boss:damage(1, 'racket') end
        check('giro', boss.hp == 12 and boss.state == 'turn' and not boss:canHurt(), ('%s: 13 → %d, %s'):format(how, boss.hp, boss.state))
    end
    pa.hp, pa.invT, pa.hurtT = 3, 0, 0
    local poses = {}
    run(level, es, 4, function() poses[boss:pilotPose() or 'nada'] = true; return boss.state ~= 'turn' end, nil, holdAt(pa, boss.x, boss.y))
    local hot = 0
    for i = 1, 5 do if boss:hot(i) then hot = hot + 1 end end
    check('giro', pa.hp == 3 and boss.raging and boss.hp == 12 and hot == 5 and boss.state == 'stand' and poses.dizzy and poses.angry and boss:canHurt(), ('nadie sale herido (%d); vida %d; %d armas al rojo'):format(pa.hp, boss.hp, hot))
    pa.invT = 999
    local bombs = 0
    run(level, es, 30, function() bombs = math.max(bombs, #liveOf(es, 'glowbomb')) end, nil, holdAt(pa, 11 * T, 5 * T))
    check('giro', bombs == 0 and boss.hp == 12, ('se acabaron las bombas: %d en 30 s'):format(bombs))
end

local NAMES = { 'cañón', 'lanzarredes', 'sierra', 'boquilla', 'foco' }
function cases.armas()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    local gone = { { 'volley', 'flak' }, { 'nets' }, { 'charge', 'chain' }, { 'suck' }, { 'light' } }
    for i = 1, 5 do
        for _, side in ipairs({ 1, -1 }) do
            clear(es); calm(boss, side); enrage(boss)
            local function shot(p)
                local b = boss:weaponBox(i)
                burst(level, pa, b.x + b.w / 2 - side * 4 * T, b.y + b.h / 2, side, p)
            end
            shot(1)
            local cold = boss.hp
            boss:heat(i); boss.inv = 0
            shot(1)
            local crack, hp1 = boss:weaponState(i), boss.hp
            boss:heat(i); boss.inv = 0
            local snd = heard(function() shot(1) end)
            local left = false
            for _, a in ipairs(boss:deck()) do for _, g in ipairs(gone[i]) do if a == g then left = true end end end
            check('armas', cold == 12 and crack == 1 and hp1 == 11 and boss:weaponState(i) == 0 and boss.hp == 10 and boss:lost() == 1 and not left and (snd.weaponBlast or 0) == 1 and #liveOf(es, 'flapcharge') == 1,
                ('%s, lado %d: fría %d; al rojo, rajada (%d) y volada (%d); su ataque se acaba; deja una carga'):format(NAMES[i], side, cold, hp1, boss.hp))
        end
    end
    -- cada ataque recalienta la suya, y se enfría
    for _, a in ipairs({ { 'volley', 1 }, { 'flak', 1 }, { 'nets', 2 }, { 'charge', 3 }, { 'chain', 3 }, { 'suck', 4 }, { 'light', 5 } }) do
        clear(es); calm(boss, 1); enrage(boss); attack(boss, 1, a[1], 3)
        local open, others = 0, false
        run(level, es, 14, function()
            if boss:hot(a[2]) then open = open + DT; boss.holdT, boss.thrown = 99, true end
            for i = 1, 5 do if i ~= a[2] and boss:hot(i) then others = true end end
            return open > 0 and not boss:hot(a[2])
        end, nil, holdAt(pa, 18 * T, 6 * T))
        check('armas', math.abs(open - boss.T.HEAT) < 0.1 and not others, ('%s: %s al rojo %.2f s, ninguna otra=%s'):format(a[1], NAMES[a[2]], open, tostring(not others)))
    end
    -- una ráfaga, un arma; una bala devuelta raja la primera que quede, aunque esté fría
    clear(es); calm(boss, 1); enrage(boss)
    for i = 1, 5 do boss:heat(i) end
    burst(level, pa, boss.x - 7 * T, select(2, boss:weaponAt(1)), 1, 5)
    check('armas', boss:lost() == 1 and boss.hp == 10, ('ráfaga de 5 con todas al rojo: vuela %d, vida %d'):format(boss:lost(), boss.hp))
    calm(boss, 1); enrage(boss); boss:damage(1, 'racket')
    check('armas', boss:weaponState(1) == 1 and boss.hp == 11, 'bala devuelta: raja el cañón, frío')
    -- con más jugadores aguantan más
    local w = {}
    for n = 1, 5 do boss:onFightStart(n); boss.hp = 12; boss:toTurn(); run(level, es, 3, function() return boss.raging end, nil, holdAt(pa, 11 * T, 5 * T)); w[n] = boss.wmax end
    check('armas', table.concat(w) == '22334', 'golpes por arma con 1 a 5 jugadores: ' .. table.concat(w))
end

function cases.fuego()
    local level, es, boss, pa = fight(nil)
    for _, side in ipairs({ 1, -1 }) do
        for k = 1, 2 do
            clear(es); calm(boss, side); enrage(boss, { 4, 5 }); boss.ventT = 0
            pa.hp, pa.invT, pa.hurtT = 3, 0, 0
            local at
            run(level, es, 3, function() if pa.hp < 3 and not at then at = boss.ventT end; return boss.ventT == nil end, nil, function()
                local b = select(k, boss:ventBoxes())
                pa.x, pa.y, pa.vy = b.x + b.w / 2, k == 1 and b.y + b.h - 60 or b.y + 60, 0
                boss.cvx, boss.cvy, boss.wayX, boss.wayY, boss.wayT = 0, 0, boss.x, boss.y, 9
            end)
            check('fuego', 3 - pa.hp == 1 and at and at >= boss.T.VENT_WARN - 0.02, ('lado %d, columna de %s: −%d, tras %.2f s de aviso'):format(side, k == 1 and 'arriba' or 'abajo', 3 - pa.hp, at or -1))
        end
    end
end

function cases.chatarra()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    local bad, free, rains = 0, true, 0
    clear(es); calm(boss, 1); enrage(boss, { 1, 2, 3, 4 })
    local deck = boss:deck()
    for i = 1, #deck do if deck[i] == 'raid' then rains = rains + 1 end end
    for i = 1, 10 do
        clear(es); calm(boss, i % 2 == 0 and 1 or -1); enrage(boss, { 1, 2, 3, 4 })
        boss:cross('raid_warn', true)
        local px, warn, xs, seen = (10 + i * 1.6) * T, 0, {}, {}
        run(level, es, 8, function()
            if boss.state == 'raid_warn' then warn = warn + DT end
            for _, e in ipairs(liveOf(es, 'junklob')) do if not seen[e] then seen[e] = true; xs[#xs + 1] = e.x0 end end
            return warn > 0 and boss.state == 'stand'
        end, nil, holdAt(pa, px, 7 * T))
        if #xs ~= boss.T.RAID_N or warn < 0.95 then bad = bad + 1 end
        local gap = 1e9
        for x = 9.4 * T, 27.6 * T, 8 do
            local ok = true
            for _, lx in ipairs(xs) do if math.abs(lx - x) < 44 + 34 then ok = false end end
            if ok then gap = math.min(gap, math.abs(x - px)) end
        end
        if gap > 2.6 * T then free = false end
    end
    check('chatarra', bad == 0 and free and rains * 2 == #deck, ('6 trozos y su aviso=%s; un hueco a menos de 2,6 casillas=%s; %d de %d de la baraja'):format(tostring(bad == 0), tostring(free), rains, #deck))
end

function cases.ultimo()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    local function go(secs, stop)
        clear(es); calm(boss, 1); enrage(boss, { 1, 2, 3, 4, 5 }); boss.holdT, boss.inv = 0, 0
        return run(level, es, secs, stop, nil, holdAt(pa, 13 * T, 7 * T))
    end
    local lines, last, warn, safe, z = 0, nil, 9, true, boss.zone
    go(20, function()
        if boss.state == 'last_warn' and last ~= 'last_warn' then lines = lines + 1 end
        if boss.state == 'last' and last == 'last_warn' then warn = math.min(warn, boss.deadTimer + boss.T.LAST_WARN[2]) end
        if boss.x < z.x0 + 150 or boss.x > z.x1 - 150 then safe = false end
        last = boss.state
        return boss.state == 'hang'
    end)
    check('ultimo', boss.state == 'hang' and lines == boss.T.BOUNCES and safe and boss:canHurt() and #boss:weakMarks() == 1 and boss.hp == 2, ('%d líneas avisadas y se queda colgado, dentro de la arena=%s, vida %d'):format(lines, tostring(safe), boss.hp))
    -- colgado no hace daño; si no se le da, vuelta a empezar
    clear(es); pa.hp, pa.invT, pa.hurtT = 3, 0, 0
    run(level, es, 1, nil, nil, holdAt(pa, boss.x, boss.y))
    local hurt = 3 - pa.hp
    pa.invT = 999
    run(level, es, 4, function() return boss.state ~= 'hang' end, nil, holdAt(pa, 13 * T, 7 * T))
    check('ultimo', hurt == 0 and boss.state == 'last_warn', ('colgado −%d; sin darle, otra vez: %s'):format(hurt, boss.state))
    -- (recién enfriado aún cuenta: quien disparó lo veía al rojo; un rato después, no)
    boss.inv = 0
    burst(level, pa, boss.x - 5 * T, boss.y, 1, 1)
    local late = boss.hp
    run(level, es, 0.6, nil, nil, holdAt(pa, 13 * T, 7 * T))
    boss.inv = 0
    burst(level, pa, boss.x - 5 * T, boss.y, 1, 1)
    check('ultimo', late == 1 and boss.hp == 1, ('nada más enfriarse, 2 → %d; después, → %d'):format(late, boss.hp))
    go(20, function() return boss.state == 'hang' end)
    boss:damage(1, 'racket'); boss.inv = 0
    local r1 = boss.hp
    boss:damage(1, 'racket'); boss.inv = 0
    check('ultimo', r1 == 1 and boss.hp == 1 and boss.state == 'hang', ('las balas devueltas no lo rematan: %d'):format(boss.hp))
    burst(level, pa, boss.x - 5 * T, boss.y, 1, 1)
    check('ultimo', boss.state == 'p2_break', 'la ráfaga sí: ' .. boss.state)
end

-- LO QUE BARRE en el último cartucho, dentro de las líneas de fuera
function cases.lineas()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    calm(boss, 1); enrage(boss, { 1, 2, 3, 4, 5 })
    local bad, widest, n = 0, 0, 0
    for i = 1, 120 do
        boss.x, boss.y = boss.zone.x0 + 220 + math.random() * 840, 200 + math.random() * 270
        pa.x, pa.y = boss.zone.x0 + 60 + math.random() * 1160, 90 + math.random() * 500
        boss:toLast(pa)
        local p = boss.path
        local lo, hi = boss:sweep()
        widest = math.max(widest, hi, -lo)
        local L = math.max(1, math.sqrt((p[3] - p[1]) ^ 2 + (p[4] - p[2]) ^ 2))
        boss:enter('last'); boss.inv = 0
        run(level, es, 3, function()
            if boss.state ~= 'last' then return true end
            n = n + 1
            for _, b in ipairs(boss:contactBoxes()) do
                for k = 0, 3 do
                    local x, y = b.x + (k % 2) * b.w - p[1], b.y + (k > 1 and b.h or 0) - p[2]
                    local d = (-(p[4] - p[2]) * x + (p[3] - p[1]) * y) / L
                    if d < lo - 2 or d > hi + 2 then bad = bad + 1 end
                end
            end
        end)
        clear(es)
    end
    check('lineas', bad == 0 and n > 1000, ('120 rebotes: esquinas fuera de sus líneas %d; lo más ancho, a %.0f px del centro'):format(bad, widest))
end

-- EN LÍNEA: la ráfaga da en el arma que veía al rojo quien la lanzó, aunque el servidor ya la tenga en otro sitio
function cases.retardo()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    local Seen = require 'src/world/systems/Seen'
    for _, lag in ipairs({ 0, 0.1, 0.2, 0.3 }) do
        for _, how in ipairs({ 'viajando', 'cruzando', 'recién girada' }) do
            local got, all = 0, 20
            for i = 1, all do
                clear(es); calm(boss, 1); enrage(boss); boss:heat(1 + i % 5)
                if how ~= 'viajando' then boss:cross('swap', i % 2 == 0) end
                local hist = {}
                run(level, es, how == 'recién girada' and 6 or 0.35 + i * 0.03, function()
                    hist[#hist + 1] = Seen.copy(boss)
                    if how == 'recién girada' and boss.state == 'swap' then boss['h' .. (1 + i % 5)] = 1.5 end
                    if boss.state == 'stand' then boss.holdT, boss.thrown = 99, true end
                    return how == 'recién girada' and boss.side == -1 and boss.deadTimer > 0.05
                end, nil, holdAt(pa, 18 * T, 6 * T))
                local old = hist[math.max(1, #hist - math.floor(lag * 60))]
                local box = Seen.with(boss, old, function(b) local q = b:hotBoxes()[1]; return { q.x + q.w / 2, q.y + q.h / 2 } end)
                level.viewer = pa
                level.rewind = lag > 0 and function(_, e) return e == boss and old or nil end or nil
                local hp0 = boss.hp
                boss.inv = 0
                pa.bursts = { { x = box[1], y = box[2], dir = 1, power = 1, dist = 0, hit = {} } }
                pa:updateBursts(DT, level)
                pa.bursts, level.viewer, level.rewind = {}, nil, nil
                if boss.hp < hp0 then got = got + 1 end
            end
            check('retardo', got == all, ('%d ms, %s: cuentan %d de %d'):format(lag * 1000, how, got, all))
        end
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
    for _, st in ipairs({ 'stand', 'volley_warn', 'volley', 'charge_warn', 'charge', 'suck', 'light', 'nets_warn', 'nets', 'logs', 'gale', 'flak_warn', 'flak', 'chain_warn', 'chain', 'swap_warn', 'swap', 'raid_warn', 'raid', 'last_warn', 'last', 'stalled', 'recover', 'dying_hold' }) do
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
    -- sin la sierra, su caja no se queda en el sitio
    clear(es); calm(boss, 1); enrage(boss)
    local c = boss:contactBoxes()[3]
    local x, y = c.x + c.w / 2, c.y + c.h / 2
    boss.u3 = 0
    boss:setRest(-1); boss.facing = 1
    pa.invT, pa.hurtT, pa.hp = 0, 0, 3
    run(level, es, 0.3, nil, nil, holdAt(pa, x, y))
    check('contacto', #boss:contactBoxes() == 2 and pa.hp == 3, ('sierra volada: %d cajas; donde estaba, 3 → %d'):format(#boss:contactBoxes(), pa.hp))
    calm(boss); boss:initRage(); boss.hp = boss.hpMax; boss:stall()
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
    check('entrada', seen.bomb and seen.broken and (seen.d or 999) < 40 and (snd.engineHit or 0) >= 1 and (snd.mirrorLaugh or 0) >= 1 and hp == 3 and hp1 == 24,
          ('la bomba acaba a %.0f px de su motor y se lo para; nadie sale herido (%d, jefe %d)'):format(seen.d or -1, hp, hp1))
end

function cases.derrota()
    local level, es, boss, pa, ctrl, z = fight(nil)
    pa.invT = 999
    attack(boss, 1, 'volley')
    run(level, es, 1.0, nil, ctrl, holdAt(pa, 11 * T, 5 * T))
    duel(level, es, boss, pa)
    duelAttack(boss, 'spin')
    run(level, es, 1.2, nil, ctrl, holdAt(pa, 11 * T, 5 * T))
    local Barrage = require 'src/world/systems/Barrage'
    boss:stall(); boss.inv, boss.hp = 0, 1; Barrage.start(boss, 'storm', boss.x, boss.y); Barrage.step(boss, 4)
    boss:damage(boss.hp)
    run(level, es, 0.5, nil, ctrl, holdAt(pa, 11 * T, 5 * T))
    local n = #balls(es) + #boss.orbs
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
    calm(boss, -1); boss.state, boss.deadTimer, boss.ang, boss.laneY, boss.hp = 'light', 1, 0.5, 300, 17
    boss.plateT, boss.plateX, boss.plateY = 0.4, 700, 200
    local _, _, cl = fight(nil)
    cl.x, cl.y, cl.state, cl.deadTimer, cl.hp = boss.x, boss.y, boss.state, boss.deadTimer, boss.hp
    local pk = boss:netPack()
    cl:netApply(pk, pk, 1)
    local a, b = boss:contactBoxes()[1], cl:contactBoxes()[1]
    check('paquete', math.abs(cl.ang - boss.ang) < 0.01 and cl.laneY == 300 and cl:face() == boss:face() and cl:shining() and math.abs(a.x - b.x) <= 1 and math.abs(cl.plateT - 0.4) < 0.02 and cl.plateX == 700,
        ('cliente: ángulo %.2f, franja %s, mira %d'):format(cl.ang, tostring(cl.laneY), cl:face()))
    -- la segunda mitad: qué queda de cada arma, cuál está al rojo, y lo que va encima
    enrage(boss, { 2, 5 }); boss.u3 = 1; boss:heat(1); boss:heat(4, 1.1); boss.ventT, boss.galeT, boss.gunA, boss.plateK = 1.2, 0.5, -0.6, 3
    pk = boss:netPack(); cl.hp = boss.hp
    cl:netApply(pk, pk, 1)
    local same = cl.raging
    for i = 1, 6 do if cl:weaponState(i) ~= boss:weaponState(i) or cl:hot(i) ~= boss:hot(i) then same = false end end
    check('paquete', same and #cl:hotBoxes() == 2 and cl:ventOn() and math.abs(cl.galeT - 0.5) < 0.02 and math.abs(cl.gunA + 0.6) < 0.02 and cl.plateK == 3, 'cliente: armas, calor, fuego, viento y cañón, iguales=' .. tostring(same))
    boss:initRage(); pk = boss:netPack(); cl:netApply(pk, pk, 1)
    check('paquete', not cl.raging and cl:hotBoxes() == nil, 'y de vuelta a la primera mitad (reinicio)')
end

function cases.redes()
    local level, es, boss, pa = fight(nil)
    for ph = 1, 3 do
        local function go(move)
            clear(es); attack(boss, 1, 'nets', ph); pa.hp, pa.invT, pa.hurtT = 3, 0, 0
            local seen, n, warn, y = {}, 0, 0, move and 1.4 * T or 6 * T
            run(level, es, 4.2, function()
                if boss.state == 'nets_warn' then warn = warn + DT elseif boss.state == 'stand' and n > 0 then boss.holdT, boss.thrown = 99, true end
                for _, e in ipairs(liveOf(es, 'netshot')) do if not seen[e] then seen[e] = true; n = n + 1 end end
            end, nil, function()
                if move and n > 0 then y = math.min(10 * T, y + 260 * DT) end
                pa.x, pa.y, pa.vy = 13 * T, y, 0
            end)
            return n, 3 - pa.hp, warn
        end
        local n, still, warn = go(false)
        local _, moved = go(true)
        local want = boss.T.NETS[ph] + (ph == 3 and 2 or 0)
        check('redes', n == want and still >= 1 and moved == 0 and warn > 0.5, ('fase %d: %d redes, aviso %.2f s; quieto −%d; bajando sin parar −%d'):format(ph, n, warn, still, moved))
    end
end

function cases.troncos()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    local bad, over, free = 0, true, true
    for i = 1, 14 do
        clear(es); attack(boss, i % 2 == 0 and 1 or -1, 'logs', 1)
        if i % 3 == 2 then boss.hp, boss.ph, boss.holdT, boss.logsT = 17, 2, 99, 0 end          -- (encima de otro ataque)
        local px = (10 + i * 1.25) * T
        run(level, es, 0.6, nil, nil, holdAt(pa, px, 6 * T))
        local xs = {}
        for _, e in ipairs(liveOf(es, 'loglob')) do xs[#xs + 1] = e.x0 end
        if #xs ~= boss.T.LOGS[boss:phase()] then bad = bad + 1 end
        local near, gap = 1e9, 1e9
        for _, x in ipairs(xs) do near = math.min(near, math.abs(x - px)) end
        for x = 9.4 * T, 27.6 * T, 8 do
            local ok = true
            for _, lx in ipairs(xs) do if math.abs(lx - x) < 44 + 34 then ok = false end end
            if ok then gap = math.min(gap, math.abs(x - px)) end
        end
        if near > 1.7 * T then over = false end
        if gap > 2.6 * T then free = false end
    end
    clear(es); attack(boss, 1, 'logs')
    local busy = run(level, es, 3, function() return boss.state == 'stand' and #liveOf(es, 'loglob') > 0 end, nil, holdAt(pa, 18 * T, 6 * T))
    clear(es); attack(boss, 1, 'logs'); pa.invT, pa.hp = 0, 3
    run(level, es, 4, function() if boss.state == 'stand' and #liveOf(es, 'loglob') > 0 then boss.holdT = 99; boss.thrown = true end end, nil, function() pa.x, pa.y, pa.vy = 13 * T, 6 * T, 0 end)
    check('troncos', bad == 0 and over and free and busy and pa.hp == 2, ('los que tocan=%s, uno encima de ti=%s, un hueco a menos de 2,6 casillas=%s; él sigue=%s; quieto −%d'):format(tostring(bad == 0), tostring(over), tostring(free), tostring(busy), 3 - pa.hp))
end

function cases.vendaval()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    for _, side in ipairs({ 1, -1 }) do
        clear(es); attack(boss, side, 'gale', 2)
        local early
        run(level, es, 0.4, function() if boss.state == 'gale' and early == nil then early = boss:pullAt(18 * T, 6 * T) or false end end, nil, holdAt(pa, 18 * T, 6 * T))
        run(level, es, 0.8, nil, nil, holdAt(pa, 18 * T, 6 * T))
        local vx, vy = boss:pullAt(18 * T, 6 * T)
        local seen, n = {}, 0
        run(level, es, 5, function() for _, b in ipairs(balls(es)) do if not seen[b] then seen[b] = true; n = n + 1 end end; return boss.state == 'stand' end, nil, holdAt(pa, 18 * T, 6 * T))
        check('vendaval', early == false and vx * side < 0 and vy > 0 and math.abs(vx) < PlayerAdventure.FLY_SPD / 2 and vy < -PlayerAdventure.FLY_FLAP / 2 and n == 3,
              ('lado %d: avisa, empuja %.0f, %.0f px/s; %d balas'):format(side, vx or 0, vy or 0, n))
    end
end

-- EN LÍNEA: con varios, cada ataque del duelo va a por otro; lo mantiene hasta acabar el ataque; quien cae deja de contar
function cases.turnos()
    local level, es, boss, pa, ctrl = fight(nil)
    duel(level, es, boss, pa)
    local p2, p3 = player(level, 13 * T, 6 * T, 0), player(level, 20 * T, 4 * T, 0)
    local all = { pa, p2, p3 }
    local names = { [pa] = 'a', [p2] = 'b', [p3] = 'c' }
    local function hold() for i, q in ipairs(all) do q.x, q.y, q.vy, q.invT, q.hp = (10 + 2 * i) * T, (3 + i) * T, 0, 999, 3 end end
    local got, last, steady, foe = {}, 'd_idle', true, nil
    local function watch(n)
        return function()
            if boss.state ~= last then
                if last == 'd_idle' and boss.state:match('^d_') then foe = boss.foe; got[#got + 1] = names[foe] or '?' end
                last = boss.state
            end
            if boss.state ~= 'd_idle' and foe and boss.foe ~= foe then steady = false end
            return #got >= n and boss.state == 'd_idle'
        end
    end
    boss.holdT = 0
    run(level, es, 90, watch(6), ctrl, hold)
    local s = table.concat(got)
    local each = s:sub(1, 3)
    check('turnos', #s >= 6 and each:find('a') and each:find('b') and each:find('c') and s:sub(4, 6) == each and steady, ('a por: %s (cada uno una vez y vuelta a empezar); el mismo todo el ataque=%s'):format(s, tostring(steady)))
    p2.dying = true
    got = {}
    boss.holdT = 0
    run(level, es, 60, watch(4), ctrl, hold)
    s = table.concat(got)
    check('turnos', #s >= 4 and not s:find('b') and s:find('a') and s:find('c') and not s:find('aa') and not s:find('cc'), 'uno caído: ' .. s)
    level.players = { pa }
    got = {}
    boss.holdT = 0
    run(level, es, 30, watch(2), ctrl, hold)
    check('turnos', boss:duelTarget(level) == pa, 'uno solo: siempre él')
end
function cases.duelo()
    local level, es, boss, pa, ctrl, z = fight(nil)
    attack(boss, 1, 'volley')
    run(level, es, 1.0, nil, ctrl, holdAt(pa, 11 * T, 5 * T))
    calm(boss, 1); enrage(boss, { 1, 2, 3, 4, 5 }); boss.u6 = 1; boss:heat(6); pa.hp, pa.invT = 3, 0
    boss:onSpecialHit(1, pa)                                            -- (el último golpe de la máquina)
    local seen, order, music, tag, open = {}, {}, {}, nil, true
    local during = boss:damage(3) == false and not boss:canHurt()
    run(level, es, 12, function()
        if not seen[boss.state] then order[#order + 1] = boss.state; music[#music + 1] = tostring(BossZones.music(level)) end
        seen[boss.state] = true
        if z.state ~= 'fight' then open = false end
        if boss.state ~= 'd_idle' and boss:canHurt() then during = false end
        return boss.state == 'd_idle'
    end, ctrl, holdAt(pa, 18 * T, 5 * T))
    check('duelo', table.concat(order, ' ') == 'p2_break p2_fall p2_rise d_idle' and open and during and pa.hp == 3, table.concat(order, ' → ') .. ('; la zona sigue en pelea=%s, no se le toca=%s, nadie sale herido=%s'):format(tostring(open), tostring(during), tostring(pa.hp == 3)))
    check('duelo', music[1] == 'tuffi' and music[2] == BossZones.SILENCE and music[3] == 'evil_duel_boss' and boss.hp == 9 and boss.hpMax == 9 and boss.outerW < 100, ('música %s; otra barra: %d/%d; su cuerpo, %.0fx%.0f'):format(table.concat(music, ' → '), boss.hp, boss.hpMax, boss.outerW, boss.outerH))
    -- la baraja entera, sin quedarse atascado, y siempre dentro de la arena
    for _, half in ipairs({ false, true }) do
        clear(es); boss.hp = half and 4 or 9; boss:toIdle(); boss.step, boss.stormDue, boss.sinceStorm = 0, false, 99; pa.invT = 999
        local got, last, inside = {}, 'd_idle', true
        run(level, es, 150, function()
            pa.invT = 999
            if boss.state ~= last then
                if last == 'd_idle' then got[#got + 1] = boss.state:match('^d_(%a+)') end
                last = boss.state
            end
            if boss.x < z.x0 + 20 or boss.x > z.x1 - 20 or boss.y < 40 or boss.y > z.y1 - 60 then inside = false end
            return #got == #boss.T.D_DECK[half and 2 or 1] + 1
        end, ctrl, holdAt(pa, 18 * T, 6 * T))
        got[#got] = nil
        check('duelo', table.concat(got, ' ') == table.concat(boss.T.D_DECK[half and 2 or 1], ' ') and inside, (half and 'media vida: ' or 'entero: ') .. table.concat(got, ' ') .. '; dentro de la arena=' .. tostring(inside))
    end
    -- el cliente ve al duelista
    duelAttack(boss, 'throw')
    run(level, es, 1.5, nil, nil, holdAt(pa, 18 * T, 6 * T))
    local _, _, cl = fight(nil)
    cl.x, cl.y, cl.state, cl.deadTimer = boss.x, boss.y, boss.state, boss.deadTimer
    local pk = boss:netPack()
    cl:netApply(pk, pk, 1)
    local ax, ay = boss:brollyAt(0.4); local bx, by = cl:brollyAt(0.4)
    check('duelo', cl.duel and math.abs(ax - bx) < 2 and math.abs(ay - by) < 2 and cl.outerW == boss.outerW and cl:title() == boss:title(), 'el cliente: el mismo camino del paraguas y el mismo cuerpo')
end

function cases.paragolpe()
    local level, es, boss, pa = fight(nil)
    duel(level, es, boss, pa)
    for _, side in ipairs({ 1, -1 }) do
        boss.side = side; boss:toIdle(); boss.holdT, boss.inv, boss.x = 99, 0, boss:duelRestX(side)
        boss.hp, boss.stormDue = 9, false
        local hp0 = boss.hp
        local snd = heard(function() burst(level, pa, boss.x - side * 4 * T, boss.y, side, 3) end)
        check('paragolpe', boss.hp == hp0 and snd.clang == 1 and (boss.shieldT or 0) > 0 and not boss:canHurt(), ('lado %d, en guardia: %d → %d'):format(side, hp0, boss.hp))
        run(level, es, 0.6, nil, nil, holdAt(pa, 18 * T, 9 * T))
        boss:stall(); boss.inv = 0
        burst(level, pa, boss.x - side * 4 * T, boss.y, side, 3)
        check('paragolpe', boss.hp == hp0 - 3, ('lado %d, mareado: %d → %d'):format(side, hp0, boss.hp))
    end
end

function cases.peloteo()
    for _, d in ipairs({ 'easy', 'normal', 'hard', 'extreme', 'xtra' }) do
        local level, es, boss, pa = fight(d)
        local n, all, harm, speeds = 0, 0, 0, {}
        duel(level, es, boss, pa)
        for _, half in ipairs({ false, true }) do
            for _, side in ipairs({ 1, -1 }) do
                for _, x in ipairs({ 13 * T, 18 * T, 24 * T }) do
                    clear(es); boss.side = side; boss.hp = half and math.floor(boss.hpMax / 2) or boss.hpMax
                    boss.x, boss.y = boss:duelRestX(side), boss:midY()
                    duelAttack(boss, 'serve'); pa.hp = pa.hpMax
                    if math.abs(x - boss.x) > 4 * T then
                        all = all + 1
                        pa.x, pa.y = x, 8 * T
                        local hp0, bats = boss.hp, 0
                        local snd = heard(function() if returns(level, es, boss, pa, 9) then n = n + 1 end end)
                        bats = snd.racketHit or 0
                        if boss.hp ~= hp0 or bats ~= (half and 2 or 1) then harm = harm + 1 end
                    end
                end
            end
        end
        check('peloteo', n == all and harm == 0, ('%s: lo marea %d de %d; los paraguazos que tocan y sin quitarle vida=%s'):format(d, n, all, tostring(harm == 0)))
    end
    Difficulty.bind(nil)
end

-- Las estocadas van de 2 en 2 (de 3 en 3): cada línea sale de donde esté, se fija antes de salir, y apartándose no da ninguna
function cases.estocada()
    local level, es, boss, pa = fight(nil)
    duel(level, es, boss, pa)
    for _, half in ipairs({ false, true }) do
        for _, from in ipairs({ { 24 * T, 3 * T }, { 13 * T, 7 * T }, { 18 * T, 2.5 * T } }) do
            local function go(dodge)
                clear(es); boss.hp = half and 4 or 9; boss.x, boss.y = from[1], from[2]
                duelAttack(boss, 'dash'); boss.x, boss.y = from[1], from[2]; pa.hp, pa.invT, pa.hurtT = 9, 0, 0
                local x, y, lock, moved, n, last, hits = 18 * T, 6 * T, nil, false, 0, nil, 0
                run(level, es, 9, function()
                    if boss.state == 'd_dash' and last ~= 'd_dash' then n = n + 1 end
                    if boss.state == 'd_dash_warn' and boss.deadTimer < 0.05 then lock = nil end
                    if boss.state == 'd_dash_warn' and boss.deadTimer >= (boss.dashN > 1 and boss.T.DASH_TRACK2 or boss.T.DASH_TRACK) + 0.02 then
                        local k = table.concat(boss.path, ',')
                        if lock and lock ~= k then moved = true end
                        lock = lock or k
                    end
                    last = boss.state
                    if boss.state == 'd_idle' and n > 0 then boss.holdT = 99 return true end
                end, nil, function()
                    local p = boss.path
                    if dodge and lock and p then                                   -- (de lado a su línea, hacia donde haya sitio)
                        local dx, dy = p[3] - p[1], p[4] - p[2]
                        local L = math.max(1, math.sqrt(dx * dx + dy * dy))
                        local nx, ny = -dy / L, dx / L
                        if (18 * T - x) * nx + (5.5 * T - y) * ny < 0 and math.abs((x - p[1]) * nx + (y - p[2]) * ny) < 12 then nx, ny = -nx, -ny
                        elseif (x - p[1]) * nx + (y - p[2]) * ny < 0 then nx, ny = -nx, -ny end
                        x, y = x + nx * 300 * DT, y + ny * 300 * DT
                    end
                    pa.x, pa.y, pa.vy = x, y, 0
                    if pa.hp < 9 then hits = hits + 9 - pa.hp; pa.hp = 9 end
                    if (pa.invT or 0) > 0 then pa.invT = math.max(0, pa.invT - DT) end
                end)
                return hits, moved, n
            end
            local still, moved, n = go(false)
            local dodge = go(true)
            check('estocada', still >= 1 and dodge == 0 and not moved and n == (half and 3 or 2), ('desde (%.0f, %.0f): %d seguidas; quieto −%d; apartándose −%d; la línea fijada no se mueve=%s'):format(
                from[1] / T, from[2] / T, n, still, dodge, tostring(not moved)))
        end
    end
end

function cases.lanzado()
    local level, es, boss, pa = fight(nil)
    duel(level, es, boss, pa)
    for _, x0 in ipairs({ 12 * T, 26 * T }) do
        clear(es); duelAttack(boss, 'throw'); boss.x, boss.y = x0, 5 * T; pa.hp, pa.invT, pa.hurtT = 9, 999, 0
        local far, back, shed, seen = 0, nil, 0, {}
        run(level, es, 6, function()
            if boss.state == 'd_throw' then
                local x, y = boss:brollyAt(boss:throwK())
                far = math.max(far, math.abs(x - boss.x)); back = math.abs(x - boss.x) + math.abs(y - boss.y)
                for _, b in ipairs(balls(es)) do if not seen[b] then seen[b] = true; shed = shed + 1 end end
            end
            return boss.state == 'd_idle' and far > 0
        end, nil, holdAt(pa, x0 < 18 * T and 22 * T or 15 * T, 5 * T))
        check('lanzado', far > 8 * T and back < 1.5 * T and boss.fired == #boss.T.THROW_AT and shed >= 2 * boss.fired - 1, ('desde la columna %d: llega a %.0f px, vuelve a su mano (%.0f) y suelta %d balas'):format(x0 / T, far, back, shed))
    end
    -- alguien en su camino recibe −1
    clear(es); duelAttack(boss, 'throw'); boss.x, boss.y = 26 * T, 5 * T; pa.hp, pa.invT = 3, 0
    run(level, es, 6, function() return pa.hp < 3 end, nil, function()
        local x, y = 18 * T, 1.2 * T
        if boss.state == 'd_throw' then x, y = boss:brollyAt(0.3) end
        pa.x, pa.y, pa.vy = x, y, 0
    end)
    check('lanzado', pa.hp == 2, ('en su camino, −%d'):format(3 - pa.hp))
end

-- NO SE QUEDA EN NINGÚN BORDE: en 40 s ha volado por casi toda la arena, sin parar y sin pasar por encima de quien está quieto
function cases.vuelo()
    local level, es, boss, pa = fight(nil)
    duel(level, es, boss, pa)
    local z, x0, x1, y0, y1, path, touch = boss.zone, math.huge, 0, math.huge, 0, 0, 0
    local px, py = boss.x, boss.y
    pa.hp, pa.hpMax = 99, 99
    run(level, es, 40, function()
        boss.holdT = 99
        x0, x1, y0, y1 = math.min(x0, boss.x), math.max(x1, boss.x), math.min(y0, boss.y), math.max(y1, boss.y)
        path = path + math.sqrt((boss.x - px) ^ 2 + (boss.y - py) ^ 2); px, py = boss.x, boss.y
        return false
    end, nil, holdAt(pa, 18 * T, 6 * T))
    touch = 99 - pa.hp
    local others = {}
    for i = 1, 7 do others[i] = player(level, (10 + 2.2 * i) * T, (2 + i % 3 * 2.5) * T, 0) end
    local spots = {}
    for i, q in ipairs(others) do spots[i] = { q.x, q.y }; q.hp, q.hpMax, q.invT = 99, 99, 0 end
    run(level, es, 40, function() boss.holdT = 99 end, nil, function() for i, q in ipairs(others) do q.x, q.y, q.vy = spots[i][1], spots[i][2], 0 end end)
    for _, q in ipairs(others) do touch = touch + 99 - q.hp end
    level.players = { pa }
    check('vuelo', x1 - x0 > 0.6 * (z.x1 - z.x0) and y1 - y0 > 0.35 * (z.y1 - z.y0) and path / 40 > 180 and touch == 0, ('recorre %.0f %% del ancho y %.0f %% del alto, a %.0f px/s; a quien está quieto le quita %d en 40 s'):format(
        100 * (x1 - x0) / (z.x1 - z.x0), 100 * (y1 - y0) / (z.y1 - z.y0), path / 40, touch))
    -- la chatarra, siempre con otro ataque encima
    local over = {}
    for _ = 1, 3 do
        clear(es); duelAttack(boss, 'junk')
        local was
        run(level, es, 5, function() if was == 'd_junk' and boss.state ~= 'd_junk' then over[#over + 1] = boss.state:match('^d_(%a+)') return true end; was = boss.state end, nil, holdAt(pa, 18 * T, 6 * T))
    end
    check('vuelo', table.concat(over, ' ') == table.concat(boss.T.JUNK_OVER, ' '), 'encima de la chatarra: ' .. table.concat(over, ' '))
end

-- NO HAY SITIO SEGURO: quieto contra cualquiera de las dos paredes (hasta donde llega el jugador), cada ataque que en el centro da, da también ahí
function cases.pared()
    local level, es, boss, pa = fight(nil)
    duel(level, es, boss, pa)
    local z = boss.zone
    for _, a in ipairs({ 'dash', 'cross', 'curtain', 'junk' }) do
        local hits = {}
        for i, x in ipairs({ z.x0 + 20, z.x1 - 20 }) do
            hits[i] = 0
            for k = 1, 6 do
                clear(es); boss.orbs = {}; boss.hp = 9
                boss.x, boss.y = 18 * T, (3 + k % 3 * 2) * T
                boss:duelAttack(a, level, pa); pa.hp, pa.hpMax = 9, 9
                local t, hold = 0, holdAt(pa, x, 5 * T)
                pa.invT = 0
                -- (de la chatarra, solo ella: lo que va encima, no)
                run(level, es, 8, function() t = t + DT; if a == 'junk' and boss.state ~= 'd_junk' or boss.state == 'd_idle' then boss.state, boss.deadTimer, boss.holdT = 'd_idle', 0, 99 end; return pa.hp < 9 end, nil, hold)
                if pa.hp < 9 then hits[i] = hits[i] + 1 end
            end
        end
        -- (en la cortina, la pared puede caer en un hueco de una fila, no de todas)
        check('pared', hits[1] >= 5 and hits[2] >= 5, ('%-7s quieto contra la pared: le da %d de 6 y %d de 6'):format(a, hits[1], hits[2]))
    end
end

-- UN GOLPE A MITAD DE UN ATAQUE no le cambia el ataque: el paraguas sigue su vuelta. Y si lo deja en la mitad mientras saca la bomba, la tormenta ya
function cases.a_medias()
    local level, es, boss, pa = fight(nil)
    duel(level, es, boss, pa)
    clear(es); boss.hp = 5; boss:duelAttack('throw', level, pa); boss.hp = 5
    local px, py, jump, done
    run(level, es, 6, function()
        if boss.state == 'd_throw' then
            if boss.deadTimer > 1.1 and not done then done = true; boss.inv = 0; boss:damage(1, 'racket') end
            local x, y = boss:brollyAt(boss:throwK())
            if px then jump = math.max(jump or 0, math.sqrt((x - px) ^ 2 + (y - py) ^ 2)) end
            px, py = x, y
        end
        return done and boss.state ~= 'd_throw'
    end, nil, holdAt(pa, 18 * T, 6 * T))
    check('a_medias', boss.hp == 4 and boss.stormDue and jump and jump < 40, ('de 5 a %d con el paraguas en el aire: lo más que avanza en un paso, %.0f px'):format(boss.hp, jump or -1))
    clear(es); boss.stormDue = false; boss.hp = 5; boss:duelAttack('serve', level, pa)
    run(level, es, 1, nil, nil, holdAt(pa, 18 * T, 6 * T))
    boss.inv = 0; boss:damage(1, 'racket')
    local dizzy = false
    run(level, es, 3, function() if boss.state == 'stalled' then dizzy = true end; return boss.state == 'd_storm_warn' end, nil, holdAt(pa, 18 * T, 6 * T))
    check('a_medias', boss.state == 'd_storm_warn' and not dizzy and #liveOf(es, 'glowbomb') == 0, 'sacando la bomba, una bala devuelta lo deja en la mitad: deja la bomba y empieza la tormenta')
end

-- LA TORMENTA: ningún golpe se salta sus dos momentos; aparta a todos del centro, dura lo suyo sin nada más en el aire, y después saca la bomba
function cases.tormenta()
    for _, extra in ipairs({ 0, 7 }) do
        local level, es, boss, pa = fight(nil)
        for i = 1, extra do player(level, (10 + i) * T, 3 * T, 0).invT = 999 end
        boss.nFight = 1 + extra
        duel(level, es, boss, pa)
        local M, got = boss.hpMax, {}
        local marks = { math.floor(M / 2), math.floor(M / 4) }
        for k = 1, 2 do
            boss:stall(); boss.inv = 0
            boss:onSpecialHit(99, pa)
            local hp = boss.hp
            boss.inv = 0; boss:onSpecialHit(99, pa); boss:damage(1, 'racket')
            local order, last, alone, close, t0, t1, near = {}, nil, true, 0, nil, nil, true
            local x, y = boss.x, boss.y
            run(level, es, 25, function()
                local st = boss.state
                if st ~= last then order[#order + 1] = st; last = st; if st == 'd_storm' then t0 = 0; near = math.abs(pa.x - boss.x) + math.abs(pa.y - boss.y) end end
                if st == 'd_storm' then t0 = t0 + DT; if #balls(es) > 0 or #liveOf(es, 'junklob') > 0 then alone = false end end
                return st == 'd_serve'
            end, nil, function()
                pa.invT = 999
                if boss.state == 'd_storm_warn' then local vx, vy = boss:pullAt(pa.x, pa.y); pa.x, pa.y = pa.x + (vx or 0) * DT, pa.y + (vy or 0) * DT
                elseif boss.state ~= 'd_storm' and boss.state ~= 'd_pant' then pa.x, pa.y = 18.6 * T, 5 * T end
                pa.vy = 0
            end)
            got[k] = hp
            local s = table.concat(order, ' ')
            check('tormenta', hp == marks[k] and boss.hp == marks[k] and s:find('d_idle d_storm_warn d_storm d_pant d_serve', 1, true) and alone and t0 and math.abs(t0 - 7) < 0.2 and near > 2.2 * T,
                ('%d jugadores, golpe enorme: se queda en %d de %d (tormenta %d); %s; %.1f s, sin nada más=%s; a quien estaba en el centro lo aparta a %.0f px'):format(1 + extra, hp, M, k, s, t0 or 0, tostring(alone), near or 0))
        end
        boss:stall(); boss.inv = 0; boss:onSpecialHit(99, pa)
        check('tormenta', boss.hp <= 0, 'pasadas las dos, el siguiente golpe enorme acaba con él')
    end
end

-- LAS BALAS DE LOS DIBUJOS: las tenues no hacen nada; solo cuenta la caja pequeña; se rompen al tocar; raqueta y escudo; paradas, se deshacen
function cases.balas()
    local Barrage = require 'src/world/systems/Barrage'
    local level, es, boss, pa = fight(nil)
    duel(level, es, boss, pa)
    -- una bala viva (o tenue) del dibujo de ahora, lejos de él
    local function find(live)
        for _, b in ipairs(boss.orbs) do
            local n, X, Y, LIVE, ID = Barrage.fill(b, boss.orbT - b.t0)
            for i = 1, n do
                local d = math.sqrt((X[i] - boss.x) ^ 2 + (Y[i] - boss.y) ^ 2)
                if LIVE[i] == live and (d > 200 or not live) and Y[i] > 60 and Y[i] < 580 then return X[i], Y[i], b, ID[i] end
            end
        end
    end
    local function storm()
        clear(es); boss.orbs = {}
        duelAttack(boss, 'storm'); boss:duelAttack('storm', level, pa)
        run(level, es, 12, function() return boss.state == 'd_storm' and boss.deadTimer > 3.4 end, nil, function() pa.x, pa.y, pa.vy, pa.invT = 11 * T, 9 * T, 0, 999 end)
        pa.invT, pa.hp, pa.shield, pa.vy, pa.effects = 0, 3, nil, 0, {}
    end
    storm()
    boss.harmful = function() return false end                                  -- (aquí, solo las balas)
    local x, y = find(false); pa.x, pa.y = x, y; boss:hurtWithOrbs(level)
    local faint = pa.hp
    local b, id
    x, y, b, id = find(true)
    pa.x, pa.y = x + pa:getOuterBounds().w / 2 + 6, y                              -- (roza la caja grande, no la pequeña)
    boss.orbs = { b }
    local only = b.gone
    for k = 0, 2000 do if k ~= id then only[k] = true end end                    -- (se queda ella sola)
    boss:hurtWithOrbs(level); local graze = pa.hp
    pa.x, pa.y = x, y; boss:hurtWithOrbs(level); local hit = pa.hp
    pa.invT = 0; boss:hurtWithOrbs(level)
    check('balas', faint == 3 and graze == 3 and hit == 2 and pa.hp == 2 and b.gone[id], ('tenue −%d, rozando la caja grande −%d, en el cuerpo −%d, y se rompe (otra vez −%d)'):format(3 - faint, 3 - graze, 3 - hit, 2 - pa.hp))
    for _, how in ipairs({ 'racket', 'shield' }) do
        storm(); x, y, b, id = find(true); pa.x, pa.y = x, y
        local hp0 = boss.hp
        if how == 'racket' then pa.effects.racket = 9; pa.vy = -200 else pa.shield = true end
        boss:hurtWithOrbs(level)
        check('balas', pa.hp == 3 and b.gone[id] and boss.hp == hp0 and not pa.shield, ('con %s: −%d, la bala se rompe=%s, a él no le vuelve nada'):format(how, 3 - pa.hp, tostring(b.gone[id])))
    end
    -- arrimado a él no se está a salvo: el viento lo echa más deprisa de lo que se vuela
    storm(); local wx = select(1, boss:pullAt(boss.x + 100, boss.y)) or 0
    check('balas', wx > pa.FLY_SPD * 1.4 and boss:pullAt(boss.x + 200, boss.y) == nil, ('pegado a él, el viento echa a %.0f px/s'):format(wx))
    -- noqueado: se deshacen y ya no pegan
    storm(); x, y = find(true); boss.state, boss.deadTimer, boss.ball = 'd_serve', 0, nil; boss:damage(2, 'reflect')
    pa.x, pa.y = x, y; boss:hurtWithOrbs(level)
    local cut = pa.hp
    run(level, es, 0.5, nil, nil, holdAt(pa, 11 * T, 9 * T))
    check('balas', cut == 3 and #boss.orbs == 0 and boss.state == 'stalled', ('noqueado: las balas en el aire no pegan (−%d) y se van (%d dibujos)'):format(3 - cut, #boss.orbs))
    -- el cliente ve las mismas, también entre dos instantáneas; y se juzga con las que veía cada uno
    storm(); x, y, b, id = find(true); b.gone[id] = true
    local _, _, cl = fight(nil)
    local p1 = boss:netPack(); local t1 = boss.orbT
    Barrage.step(boss, 0.1); local p2 = boss:netPack()
    cl.x, cl.y, cl.state, cl.deadTimer = boss.x, boss.y, boss.state, boss.deadTimer
    cl:netApply(p1, p2, 0.5)
    local n, X, Y = Barrage.fill(cl.orbs[1], t1 + 0.05 - cl.orbs[1].t0)
    local xs, ys = {}, {}
    for i = 1, n do xs[i], ys[i] = X[i], Y[i] end
    local m, X2, Y2 = Barrage.fill(boss.orbs[1], t1 + 0.05 - boss.orbs[1].t0)
    local off = 0
    for i = 1, math.max(n, m) do off = math.max(off, math.abs((xs[i] or 1e9) - X2[i]), math.abs((ys[i] or 1e9) - Y2[i])) end
    check('balas', n == m and n > 60 and off < 3 and math.abs(cl.orbT - t1 - 0.05) < 0.02 and cl.orbs[1].gone[id], ('el cliente: %d balas de %d, a %.1f px como mucho; %d números en el paquete'):format(n, m, off, #p2))
    boss.orbs = {}; Barrage.start(boss, 'storm', 18 * T, 5 * T); Barrage.step(boss, 3)
    x, y, b, id = find(true); pa.x, pa.y, pa.invT, pa.hp = x, y, 0, 3
    local seen = boss.orbT
    Barrage.step(boss, 0.3)
    level.rewind = function(_, e) if e == boss then local o = require('src/world/systems/Seen').copy(e); o.orbT = seen; return o end end
    boss:hurtWithOrbs(level); level.rewind = nil
    check('balas', pa.hp == 2 and b.gone[id], 'en línea, a 300 ms: le da la que veía encima')
    boss.harmful = nil
end

-- LOS DIBUJOS DE BALAS: en cada uno, con el vuelo de verdad y un cuerpo 1,5 veces el del jugador, hay camino hasta el final desde casi
-- cualquier sitio, en las cinco dificultades y con varias semillas (tools/tests/lib/bullet_path.lua)
function cases.camino()
    local Path = require 'tools/tests/lib/bullet_path'
    local Barrage = require 'src/world/systems/Barrage'
    local box = { x0 = 0, x1 = 20 * T, y0 = 0, y1 = 9.6 * T }                       -- (sin la cantera)
    local only, seeds = os.getenv('KIND'), tonumber(os.getenv('SEEDS') or 6)
    for _, kind in ipairs(only and { only } or Barrage.KINDS) do
        for _, d in ipairs({ 'easy', 'normal', 'hard', 'extreme', 'xtra' }) do
            local low, at, tight = 1, 0, 1
            local pace = (Difficulty.of(d, 'bossAttack') or 1) * (d == 'xtra' and 1.2 or 1)
            for s = 1, seeds do
                local seed = s * 1237 % 9999
                local r = function(i) return Barrage.rnd(seed, 90 + i) end
                local x, y = (0.36 + 0.28 * r(1)) * box.x1, (0.4 + 0.12 * r(2)) * 11 * T
                local b = { kind = kind, x = x, y = y, seed = seed, dens = Difficulty.of(d, 'bossOrbs') or 1, p1 = 0, p2 = box.x1, n = Barrage.times(5, Difficulty.of(d, 'bossOrbs') or 1) }
                local keep = { x = x, y = y, r = 150 }
                if kind == 'storm' then b.x, b.y = box.x1 / 2, 11 * T * 0.46; keep.x, keep.y = b.x, b.y
                elseif kind == 'curtain' then b.y = 0.16 * 11 * T; keep = nil
                elseif kind == 'cross' then
                    local a = r(3) * 2 * math.pi
                    b.n, keep = Barrage.times(2, b.dens), nil
                    b.x, b.y, b.p1, b.p2 = math.floor(box.x1 / 2 - math.cos(a) * 520), math.floor(5 * T - math.sin(a) * 220), math.floor(box.x1 / 2 + math.cos(a) * 520), math.floor(5 * T + math.sin(a) * 220)
                end
                local got, worst = Path.from(b, box, { k = 1.5, pace = pace, keep = keep, secs = kind == 'spiral' and 8 or nil })
                if got < low then low, at = got, seed end
                tight = math.min(tight, worst)
            end
            check('camino', low > 0.95, ('%-7s %-7s %d semillas: se llega al final desde el %3.0f %% de la arena%s; en el peor momento, vivo el %2.0f %%'):format(kind, d, seeds, low * 100, low < 1 and (' (la semilla ' .. at .. ')') or '', tight * 100))
        end
    end
    -- (y la prueba sabe decir que no: con cinco veces más balas no se pasa)
    local got = Path.from({ kind = 'storm', x = box.x1 / 2, y = 11 * T * 0.46, seed = 7, dens = 5, p1 = 0, p2 = 0, n = 1 }, box, { k = 1.5, keep = { x = box.x1 / 2, y = 11 * T * 0.46, r = 150 } })
    check('camino', got < 0.05, ('con cinco veces más balas, desde el %.0f %%'):format(got * 100))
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
local function stageLevel(diff)
    local level = Level.new(STAGE)
    if diff then level.difficulty = diff end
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
            boss:onFakeDefeat()
        elseif phase == 'pelea' and boss.state == 'd_idle' then
            boss:stall(); boss.inv, boss.hp = 0, 1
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
-- Lo que hará daño en (x, y) dentro de `s` segundos: el riesgo que ve el piloto de «pelea»
local ORBS = {}
local function readOrbs(boss)                                          -- (dónde estarán las balas de los dibujos en cada instante que mira)
    local Barrage = require 'src/world/systems/Barrage'
    for s = 1, 7 do
        local l = { n = 0 }
        ORBS[s] = l
        for _, b in ipairs(not boss.duel and {} or boss.orbs) do
            if not b.cut then
                local n, X, Y, LIVE = Barrage.fill(b, boss.orbT - b.t0 + (s * 0.15 - 0.05))
                for i = 1, n do if LIVE[i] then l.n = l.n + 1; l[l.n * 2 - 1], l[l.n * 2] = X[i], Y[i] end end
            end
        end
    end
end
local function danger(boss, es, x, y, s)
    local d = 0
    local l = ORBS[math.floor((s + 0.05) / 0.15 + 0.5)]
    for i = 1, l and l.n or 0 do if math.abs(x - l[i * 2 - 1]) < 40 and math.abs(y - l[i * 2]) < 46 then d = d + 1 end end
    local function near(hx, hy, rx, ry) if math.abs(x - hx) < rx and math.abs(y - hy) < ry then d = d + 1 end end
    for _, e in ipairs(es) do
        local n = e.def.name
        if e.alive and e.state ~= 'reserve' then
            if n == 'cannonball' and e.state == 'fly' then if not e.lifeT or e.deadTimer + s < e.lifeT then near(e.x + e.vx * s, e.y + e.vy * s, 72, 82) end
            elseif n == 'flakshell' and e.state == 'fly' then
                near(e.x + e.vx * s, e.y + e.vy * s, 72, 82)
                if e.fuseT and e.deadTimer + s > e.fuseT - 0.15 then near(e.tx, e.ty, 170, 175) end
            elseif n == 'netshot' and e.state == 'fly' then near(e.x + e.facing * e.props.speed * s, (e.ty or e.y) + (e.drift or 0) * s, 95, 105)
            elseif (n == 'loglob' or n == 'junklob') and e.state ~= 'spent' then
                local left = e.state == 'up' and e.upT - e.deadTimer + e.WARN_T or e.state == 'warn' and e.WARN_T - e.deadTimer or 0
                if left < s + 0.35 then near(e.x0, y, 105, 999) end
            end
        end
    end
    local st, T0 = boss.state, boss.T
    if boss:crossing() then
        if boss.laneY and y > boss.laneY - T0.LANE_UP - 45 and y < boss.laneY + T0.LANE_DOWN + 45 then d = d + 2 end
    elseif st ~= 'stalled' and st ~= 'hang' and st ~= 'turn' then near(boss.x + (boss.cvx or 0) * s, boss.y + (boss.cvy or 0) * s, boss.duel and 120 or 270, boss.duel and 130 or 230) end
    local p = boss.path
    if boss.ventT and math.abs(x - (boss:at(T0.VENT_X, 12))) < 95 and math.abs(y - boss.y) < 480 then d = d + 1 end
    if p and (st == 'chain_warn' or st == 'chain' or st == 'last_warn' or st == 'last') then
        local dx, dy = p[3] - p[1], p[4] - p[2]
        local L = math.max(1, math.sqrt(dx * dx + dy * dy))
        local k = ((x - p[1]) * dx + (y - p[2]) * dy) / (L * L)
        if k > -0.1 and k < 1.15 and math.abs((x - p[1]) * dy - (y - p[2]) * dx) / L < ((st == 'last_warn' or st == 'last') and 205 or 115) then d = d + 2 end
    end
    if p and (st == 'd_dash_warn' or st == 'd_dash' or st == 'd_cross_warn' or st == 'd_cross') then
        local dx, dy = p[3] - p[1], p[4] - p[2]
        local L = math.max(1, math.sqrt(dx * dx + dy * dy))
        if math.abs((x - p[1]) * dy - (y - p[2]) * dx) / L < 130 then d = d + 1 end
    elseif p and st == 'd_throw' then
        local bx, by = boss:brollyAt(math.min(1, boss:throwK() + s / T0.THROW_T[boss:duelRage() and 2 or 1]))
        near(bx, by, 135, 145)
    end
    return d
end
-- Qué le ha dado (lo más cercano a donde estaba): para saber qué ataque pega de más
local function culprit(boss, es, x, y)
    local who, bd = '?', 200 ^ 2
    for _, e in ipairs(es) do
        local n = e.def.name
        if n == 'cannonball' or n == 'netshot' or n == 'loglob' or n == 'junklob' or n == 'flakshell' or n == 'quarry' or n == 'glowbomb' then
            local d = (e.x - x) ^ 2 + (e.y - y) ^ 2
            if e.alive and e.state ~= 'reserve' and e.state ~= 'spent' and d < bd then who, bd = n, d end
        end
    end
    for _, b in ipairs(boss.duel and boss.orbs or {}) do
        local gone = b.gone; b.gone = nil                              -- (la que le ha dado ya está rota)
        local n, X, Y = require('src/world/systems/Barrage').fill(b, boss.orbT - b.t0)
        b.gone = gone
        for i = 1, n do if (X[i] - x) ^ 2 + (Y[i] - y) ^ 2 < 60 ^ 2 then return b.kind end end
    end
    if boss.state == 'chain' then local cx, cy = boss:chainAt(); if (cx - x) ^ 2 + (cy - y) ^ 2 < 110 ^ 2 then return 'cadena' end end
    if math.abs(boss.x - x) < (boss.duel and 130 or 250) and math.abs(boss.y - y) < (boss.duel and 140 or 220) and bd > 90 ^ 2 then return 'contacto' end
    if y > 9.2 * T and bd > 90 ^ 2 then return 'cantera' end
    return who
end

-- La pelea entera, jugada con lo que tiene un jugador: esquiva lo que ve venir, va a por la bomba, recoge CARGAS y las dispara con el botón cuando
-- hay algo que golpear. Sirve para ver que se gana, cuánto dura y qué hace daño (SEED= otra partida; DIFF= otra dificultad; TRACE=1 la cuenta)
function cases.pelea()
    local level, es, boss, pa, ctrl, z = stageLevel(os.getenv('DIFF'))
    pa.x, pa.y = z.x0 + 3 * T, 5 * T
    pa:addCharge(3)                                                   -- (las tres del vuelo hasta la arena)
    level.autoScroll.x = z.x0
    math.randomseed(tonumber(os.getenv('SEED') or 7))
    local rounds, stalls, last, t, dead, losses, hp, gx, gy = 0, 0, nil, 0, 0, 0, pa.hp, pa.x, pa.y
    local px, py = pa.x, pa.y
    local duelAt, turnAt, lastAt, by, shots, order, was = nil, nil, nil, {}, 0, {}, 0
    for i = 1, 480 * 60 do
        t = t + DT
        for k in pairs(stub.state) do stub.state[k] = false end
        if boss.state == 'stalled' and last ~= 'stalled' then stalls = stalls + 1 end
        if (boss.state == 'stand' or boss.state == 'd_idle') and last ~= boss.state then rounds = rounds + 1 end
        if boss.duel and not duelAt then duelAt = t end
        if boss.state == 'turn' and not turnAt then turnAt = t end
        if boss.state == 'last_warn' and not lastAt then lastAt = t end
        if boss.raging and boss:lost() > was then was = boss:lost(); order[#order + 1] = ('%.0f'):format(t) end
        last = boss.state
        local wx, wy, flapNow, face = boss.x - boss.side * 9 * T, 5.5 * T, false, nil
        local b = boss:flyingBomb()
        -- a qué se le puede dar ya
        local aim
        if boss.state == 'stalled' and boss.inv <= 0 then aim = { x = boss.x, y = boss.y + (boss.duel and 0 or 40), h = boss.duel and 40 or 90 }
        elseif not boss.duel and boss:hotBoxes() then
            for _, q in ipairs(boss:hotBoxes()) do
                local cy = q.y + q.h / 2
                if not aim or math.abs(cy - pa.y) < math.abs(aim.y - pa.y) then aim = { x = q.x + q.w / 2, y = cy, h = q.h / 2 } end
            end
        end
        local pick
        for _, e in ipairs(es) do
            if e.def.name == 'flapcharge' and e.alive and e.state ~= 'reserve' and e.state ~= 'dead' and (not pick or math.abs(e.x - pa.x) < math.abs(pick.x - pa.x)) then pick = e end
        end
        if aim and (pa.charge or 0) > 0 then
            local d = pa.x < aim.x and -1 or 1
            wx, wy = aim.x + d * 5.2 * T, aim.y
            if math.abs(pa.y - aim.y) < aim.h and math.abs(pa.x - aim.x) < 7 * T then
                face = -d
                if pa.facing == -d then stub.state.special_pressed = true; shots = shots + 1 end
            end
        elseif b then
            wx, wy = b.tx or b.x, 8 * T
            -- (cuando cae cerca, sube a por ella: un aleteo sube 75 px)
            flapNow = b.vy > 0 and math.abs(b.x - pa.x) < 60 and pa.y > b.y and pa.y - b.y < 190
        elseif pick and (pa.charge or 0) < 4 then wx, wy = pick.x, pick.y end
        wx = math.max(z.x0 + T, math.min(z.x1 - T, wx))
        -- cada 0,1 s mira a dónde ir: lo más cerca de donde quiere estar sin que nada le dé por el camino
        if i % 6 == 1 then
            readOrbs(boss)
            local best
            for ox = -2, 2 do
                for oy = -4, 4 do
                    local cx = math.max(z.x0 + 40, math.min(z.x1 - 40, pa.x + ox * 130))
                    local cy = math.max(1.6 * T, math.min(8.8 * T, pa.y + oy * 75))
                    local cost = (math.abs(cx - wx) + math.abs(cy - wy) * 0.8) / 1000
                    for s = 0.1, 1.0, 0.15 do
                        local x = pa.x + math.max(-300 * s, math.min(300 * s, cx - pa.x))
                        local y = pa.y + math.max(-260 * s, math.min(300 * s, cy - pa.y))
                        cost = cost + danger(boss, es, x, y, s) * (1.3 - s)
                    end
                    if not best or cost < best then best, gx, gy = cost, cx, cy end
                end
            end
        end
        stub.state.left, stub.state.right = pa.x > gx + 12, pa.x < gx - 12
        if face then stub.state.left, stub.state.right = face < 0, face > 0 end
        if (flapNow or pa.y > gy + 20) and pa.vy > -60 then stub.state.jump_pressed = true end
        if stageStep(level, es, ctrl, pa) == 'respawn' then dead = dead + 1 end
        if pa.hp < hp then losses = losses + 1; local k = boss.state .. '<' .. culprit(boss, es, px, py); by[k] = (by[k] or 0) + 1 end
        px, py = pa.x, pa.y
        hp = pa.hp
        if os.getenv('TRACE') and math.floor(t * 4) ~= math.floor((t - DT) * 4) then
            print(('%6.2f %-11s hp%2d boss %4.0f,%3.0f  pa %4.0f,%3.0f hp%d carga %d bomba %s'):format(t, boss.state, boss.hp, boss.x - z.x0, boss.y, pa.x - z.x0, pa.y, pa.hp, pa.charge or 0, b and ('%.0f,%.0f'):format(b.x - z.x0, b.y) or '-'))
        end
        if z.state == 'cleared' then break end
    end
    for k in pairs(stub.state) do stub.state[k] = false end
    local list = {}
    for k, n in pairs(by) do list[#list + 1] = k .. ' ' .. n end
    table.sort(list)
    check('pelea', z.state == 'cleared' and duelAt ~= nil and turnAt ~= nil and lastAt ~= nil and was == 5 and losses >= 1,
        ('vencido=%s en %.0f s (el giro a los %.0f, armas voladas a los %s, el último cartucho a los %.0f, el duelo desde %.0f): %d rondas, %d veces parado, %d ráfagas, %d golpes, %d muertes [%s]'):format(
        tostring(z.state == 'cleared'), t, turnAt or -1, table.concat(order, ' '), lastAt or -1, duelAt or -1, rounds, stalls, shots, losses, dead, table.concat(list, ', ')))
    Difficulty.bind(nil)
end

local ORDER = { 'vida', 'chapa', 'bomba', 'ocasion', 'ventana', 'raqueta', 'salva', 'carga', 'aspira', 'foco', 'fases', 'redes', 'troncos', 'vendaval', 'movimiento', 'proyectil', 'cadena', 'parejas', 'giro', 'armas', 'fuego', 'chatarra', 'ultimo', 'lineas', 'retardo', 'turnos', 'duelo', 'paragolpe', 'peloteo', 'estocada', 'lanzado', 'marca', 'caras', 'contacto', 'entrada', 'derrota',
                'paquete', 'vuelo', 'pared', 'a_medias', 'balas', 'tormenta', 'camino', 'risa', 'etapa_jefe', 'pelea' }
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
