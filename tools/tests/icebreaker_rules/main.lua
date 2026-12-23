-- tools/tests/icebreaker_rules — reglas del ROMPEHIELOS (docs/design/flappy-zone-5-tundra.md, docs/bosses/icebreaker.md), en una sala
-- Flappy con el mar helado y dos cristales de luz hecha aquí, tras la entrada del jefe:
--   vida        12 de vida con un jugador; la dificultad la escala (`bossHp`)
--   chapa       fuera de la ventana, la ráfaga se para y no le hace nada (clang); la bomba devuelta tampoco
--   foco        sigue al jugador más despacio de lo que vuela; a quien alumbra, sin nada en medio, le dispara (−1)
--   cristal     con un cristal en medio no dispara: se llena en ~1 s y lo ciega; se vacía sin luz; para los tiros de hielo; el dedazo de
--               COVER no deja llenarlo desde cualquier sitio
--   alternar    el cristal usado sigue oscuro en el foco siguiente; después vuelve; si el foco se acaba sin cegarlo, los dos
--   ocasion     yendo a la marca en cuanto se enciende, cuánto sobra: en las cinco dificultades y desde los dos lados
--   marca       la marca dice la verdad: quien se pone en ella lo ciega (a los dos lados, con los dos cristales); en la entrada también sale
--   senuelo     un señuelo detrás de un cristal lo ciega él solo
--   ventana     ciego, la ráfaga le quita su carga; un golpe por ventana; dura lo del diseño (4,5 / 4 s); no hace daño
--   bombas      tose una al segundo de cegarse; devuelta, −2; en reposo también lanza una
--   embestida   avisa 1,3 s con la línea; cruza y se gira una vez; −1; por encima de la línea, nada; en la fase 2 vuelve, avisando otra vez
--   mortero     3 bolas avisadas (0,8 s), una hacia el jugador; congelan y no quitan vida; la ráfaga y el paraguas las paran; en la fase 2, 5 y hueco
--   persiana    fase 2: cerrada ni alumbra, ni dispara, ni llena; abierta, sí
--   contacto    casco, puente y foco −1 (a los dos lados); ciego, nada
--   entrada     llega navegando, le da a un cristal, se ciega y sacude el puño; nadie sale herido
--   huye · paquete · risa   como los otros jefes Flappy
-- Y su etapa (assets/levels/tundra_rompehielos.json, el nivel de verdad):
--   etapa_jefe  un piloto sencillo llega a la arena sin morir; vencido a la fuerza, vuela a la meta
--   pelea       en la arena de verdad, un piloto que solo aletea le gana usando los cristales
--
--   tools/tests/run.sh icebreaker_rules   (CASE=nombre: solo ese)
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
local Ice = require 'src/world/systems/FlightIce'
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

-- Sala Flappy con mar helado, W x H sin suelo, zona de jefe en las columnas 9..28; el jefe tras su entrada (zona 'fight')
local function fight(diff, extra, spy)
    local tiles = {}
    for r = 1, H do
        tiles[r] = {}
        for c = 1, W do tiles[r][c] = 0 end
    end
    local ents = { { type = 'icebreaker', col = 24, row = 5 }, { type = 'lightcrystal', col = 15, row = 5 },
        { type = 'lightcrystal', col = 22, row = 5 } }
    for _, e in ipairs(extra or {}) do ents[#ents + 1] = e end
    local level = Level.fromData({ name = 'rompehielos', width = W, height = H, playerStart = { 3, 5 }, tiles = tiles,
        flappy = true, mud = 'ice', difficulty = diff,
        bossZones = { { id = 1, col = 9, row = 1, w = 20, h = 11, music = 'netcopter_boss' } },
        entities = ents })
    level.difficulty = diff
    Difficulty.bind(level)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    local boss
    for _, e in ipairs(es) do
        if e.def.name == 'icebreaker' then boss = e end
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
    boss.holdT, boss.bombT, boss.inv, boss.used = 99, math.huge, 0, nil
end
local function blinded(boss, side) calm(boss, side); boss:dazzle(nil) end
-- Los cristales de la sala, de izquierda a derecha (encendidos y vacíos)
local function crystals(es)
    local l = liveOf(es, 'lightcrystal')
    table.sort(l, function(a, b) return a.x < b.x end)
    for _, c in ipairs(l) do c:relight() end
    return l
end
-- El foco, encendido ya desde su sitio
local function seeking(boss, side)
    calm(boss, side)
    boss:startSeek()
end
local function clear(level, es, pa)       -- que no quede nada volando ni hielo encima
    for _, e in ipairs(es) do
        if e.def.name == 'iceshot' or e.def.name == 'snowlob' or e.def.name == 'glowbomb' then e.alive = false; e.state = 'reserve' end
    end
    if pa.iceBlock then Ice.release(pa) end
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
    calm(boss)
    local hp0 = boss.hp
    local snd = heard(function() burst(level, pa, boss.x - 5 * T, boss.y + 60, 1, 3) end)
    check('chapa', boss.hp == hp0 and (snd.clang or 0) >= 1 and not boss:canHurt(), ('en su sitio, ráfaga de 3: %d → %d, clang %d'):format(hp0, boss.hp, snd.clang or 0))
    boss:damage(2, 'reflect')
    seeking(boss); boss:onSpecialHit(3, pa)
    check('chapa', boss.hp == hp0, ('bomba devuelta y con el foco: %d → %d'):format(hp0, boss.hp))
end

local function shots(es) local n = {}; for _, e in ipairs(liveOf(es, 'iceshot')) do if e.state == 'fly' then n[#n + 1] = e end end; return n end
function cases.foco()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    -- a la vista, abajo a la izquierda (sin cristal en medio)
    seeking(boss, 1)
    local x, y = 16 * T, 8 * T
    local lit, shot, worst, last = nil, nil, 0, boss.ang
    run(level, es, 5, function()
        worst = math.max(worst, math.abs(boss.ang - last) / DT); last = boss.ang
        if not lit and boss:shining() and math.abs(boss:angleTo(x, y) - boss.ang) < boss.T.HALF then lit = boss.deadTimer end
        if #shots(es) > 0 then shot = boss.deadTimer; return true end
    end, nil, holdAt(pa, x, y))
    check('foco', lit and shot and shot - lit >= 0.5, ('lo encuentra al %.2f s y dispara al %.2f'):format(lit or -1, shot or -1))
    check('foco', worst <= boss.T.TRACK[1] + 0.01, ('gira a %.0f°/s como mucho'):format(math.deg(worst)))
    pa.invT, pa.hp = 0, 3
    run(level, es, 3, function() return pa.hp < 3 end, nil, holdAt(pa, x, y))
    check('foco', pa.hp == 2, ('el tiro que da: 3 → %d'):format(pa.hp))
end

function cases.cristal()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    local cr = crystals(es)
    for i, c in ipairs(cr) do
        for _, side in ipairs({ 1, -1 }) do
            clear(level, es, pa); crystals(es)
            seeking(boss, side)
            local mx, my = boss:hidePoint(c)
            local t0, tw, n = nil, nil, 0
            run(level, es, 7, function()
                n = math.max(n, #shots(es))
                if c.fill > 0 and not t0 then t0 = boss.deadTimer end
                if boss.state == 'dazzled' then return true end
                tw = boss.deadTimer
            end, nil, holdAt(pa, mx, my))
            check('cristal', boss.state == 'dazzled' and c.state == 'dark' and n == 0 and tw - t0 > 0.9 and tw - t0 < 1.15 and boss.used == c,
                ('cristal %d, lado %d: empieza a llenarse al %.2f s y lo ciega al %.2f; tiros %d'):format(i, side, t0 or -1, tw or -1, n))
        end
    end
    -- sin luz se vacía
    clear(level, es, pa); crystals(es); calm(boss, 1)
    cr[1]:feed(0.6)
    run(level, es, 1, nil, nil, holdAt(pa, 11 * T, 2 * T))
    check('cristal', cr[1].fill > 0.15 and cr[1].fill < 0.4, ('sin luz se vacía poco a poco: %.2f'):format(cr[1].fill))
    -- para un tiro de hielo
    local s = boss:freeMinion(level, 'iceshot')
    s:appearAt(cr[1].x + 4 * T, cr[1].y); s:shoot(cr[1].x - 4 * T, cr[1].y, boss.zone.x0, boss.zone.x1, 400)
    run(level, es, 2, function() return s.state ~= 'fly' end, nil, holdAt(pa, 11 * T, 9 * T))
    check('cristal', s.state ~= 'fly' and math.abs(s.x - cr[1].x) < 1.3 * T, 'para los tiros de hielo')
    -- fuera de su sombra, no
    local lx, ly = boss:lampPos()
    check('cristal', not boss:crystalBetween(16 * T, 8.5 * T) and not boss:crystalBetween(cr[2].x + 60, 6 * T), 'delante de él o por debajo, no tapa')
end

function cases.alternar()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    local cr = crystals(es)
    local function blind(c)
        boss:setRest(1); boss:enter('stand'); boss.holdT = 99
        boss:startSeek()
        local mx, my = boss:hidePoint(c)
        run(level, es, 9.8, function() return boss.state ~= 'seek' end, nil, holdAt(pa, mx, my))
        return boss.state == 'dazzled'
    end
    local a = blind(cr[2])
    boss.used = cr[2]
    boss:setRest(1); boss:startSeek()
    check('alternar', a and cr[2].state == 'dark' and cr[1]:usable() and #boss:useMarks() == 1, 'el usado, oscuro en el foco siguiente; una sola marca')
    local b = blind(cr[1])
    check('alternar', b, 'y con el otro se le ciega')
    boss:startSeek()
    check('alternar', cr[2]:usable() and not cr[1]:usable(), 'el primero ya ha vuelto')
    run(level, es, 12, function() return boss.state == 'stand' end, nil, holdAt(pa, 16 * T, 9 * T))
    boss:startSeek()
    check('alternar', cr[1]:usable() and cr[2]:usable(), 'si el foco se acaba, vuelven los dos')
end

-- Desde (x, y) va a la marca de `c` a 300 px/s en cuanto se enciende (con 0,6 s de pensárselo) → s que le sobraban al foco
local function goHide(diff, side, i, x, y, hp)
    local level, es, boss, pa = fight(diff)
    pa.invT = 999
    boss.hp = hp or boss.hp
    local c = crystals(es)[i]
    seeking(boss, side)
    local mx, my = boss:hidePoint(c)
    local px, py = x, y
    local lastT = 0
    run(level, es, 14, function() if boss.state == 'seek' then lastT = boss.deadTimer end; return boss.state ~= 'seek' end, nil, function()
        if boss.deadTimer > 0.6 then
            local dx, dy = mx - px, my - py
            local d = math.sqrt(dx * dx + dy * dy)
            if d > 5 then px, py = px + dx / d * 5, py + dy / d * 5 end
        end
        pa.x, pa.y, pa.vy = px, py, 0
    end)
    return boss.state == 'dazzled', boss.T.SEEK[boss:phase()] - lastT
end
function cases.ocasion()
    for _, d in ipairs({ 'easy', 'normal', 'hard', 'extreme', 'xtra' }) do
        local worst, all = 99, true
        for _, side in ipairs({ 1, -1 }) do
            for i = 1, 2 do
                for _, p in ipairs({ { 11 * T, 8 * T }, { 18 * T, 8 * T }, { 26 * T, 2 * T } }) do
                    local ok, left = goHide(d, side, i, p[1], p[2])
                    all = all and ok
                    worst = math.min(worst, left)
                end
            end
        end
        check('ocasion', all and worst >= 2, ('%s: siempre llega; al foco le quedaban al menos %.1f s'):format(d, worst))
    end
    local ok, left = goHide('normal', 1, 1, 18 * T, 8 * T, 5)
    check('ocasion', ok and left > 1.5, ('fase 2, con la persiana: le quedaban %.1f s'):format(left))
    Difficulty.bind(nil)
end

function cases.marca()
    local seen, gold, wrong = false, false, false
    local level, es, boss, pa = fight(nil, nil, function(b)
        local m = b:useMarks()
        if b.state == 'intro' and #m == 1 and m[1].now then seen = true end
        if #m > 1 then wrong = true end
    end)
    check('marca', seen and not wrong, 'en la entrada, una, sobre el cristal que se llena')
    pa.invT = 999
    calm(boss, 1); local cr = crystals(es)
    check('marca', #boss:useMarks() == 0, 'quieto, ninguna')
    for _, side in ipairs({ 1, -1 }) do
        for i = 1, 2 do
            clear(level, es, pa); crystals(es); seeking(boss, side)
            local m = boss:useMarks()
            local ok = #m == 2 and not m[1].now and not m[2].now
            local mk = m[i]
            local box, hit = { x = mk.x - 30, y = mk.y - 30, w = 60, h = 60 }, false
            for _, b in ipairs(boss:contactBoxes()) do if require('src/world/entities/base/Boss').overlap(box, b) then hit = true end end
            gold = false
            run(level, es, 7, function()
                for _, n in ipairs(boss:useMarks()) do if n.now and math.abs(n.x - mk.x) < 4 then gold = true end end
                return boss.state == 'dazzled'
            end, nil, holdAt(pa, mk.x, mk.y))
            check('marca', ok and not hit and gold and boss.state == 'dazzled', ('lado %d, marca %d (%.0f, %.0f): dorada al llenarse, y lo ciega'):format(side, i, mk.x, mk.y))
        end
    end
end

function cases.senuelo()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    local cr = crystals(es)
    seeking(boss, 1)
    local mx, my = boss:hidePoint(cr[2])
    pa.x, pa.y = mx, my
    require('src/world/systems/Decoy').place(pa)
    run(level, es, 7, function() return boss.state == 'dazzled' end, nil, holdAt(pa, 10 * T, 9 * T))
    check('senuelo', boss.state == 'dazzled', 'el foco va a por el muñeco y se ciega: ' .. boss.state)
end

function cases.ventana()
    local level, es, boss, pa = fight(nil)
    blinded(boss)
    local hp0 = boss.hp
    check('ventana', boss:canHurt() and #boss:weakMarks() == 1, 'ciego se le puede dar, y lo enseña')
    burst(level, pa, boss.x - 5 * T, boss.y + 60, 1, 3)
    check('ventana', boss.hp == hp0 - 3, ('ráfaga de 3: %d → %d'):format(hp0, boss.hp))
    run(level, es, 0.5, nil, nil, holdAt(pa, 11 * T, 2 * T))
    local hp1 = boss.hp
    boss:onSpecialHit(3, pa)
    check('ventana', boss.hp == hp1, ('un golpe por ventana: %d → %d'):format(hp1, boss.hp))
    check('ventana', run(level, es, 1.0, function() return boss.state ~= 'dazzled' end, nil, holdAt(pa, 11 * T, 2 * T)), 'tras el golpe se recupera pronto: ' .. boss.state)
    for ph = 1, 2 do
        boss.hp = ph == 1 and 12 or 5
        blinded(boss)
        local open = 0
        run(level, es, 8, function() if boss:canHurt() then open = open + DT end; return boss.state ~= 'dazzled' end, nil, holdAt(pa, 11 * T, 3 * T))
        local want = ph == 1 and 4.5 or 4
        check('ventana', math.abs(open - want) < 0.1, ('fase %d: abierta %.2f s (%.1f)'):format(ph, open, want))
    end
end

-- La luz devuelta se ve: un rayo del cristal a sus ojos; cegado mientras dura y mareado hasta el final; y nunca con la cara en blanco
function cases.rayo()
    local Evil = require 'src/world/entities/base/EvilMonster'
    for _, side in ipairs({ 1, -1 }) do
        local level, es, boss, pa = fight(nil)
        calm(boss, side)
        for i, c in ipairs(crystals(es)) do
            for _, o in ipairs(crystals(es)) do o:relight() end
            calm(boss, side); boss:startSeek()
            c:feed(1); boss:dazzle(c)
            local x0, y0, x1, y1 = boss:reflection()
            local ex, ey = boss:eyesAt()
            local ok = x0 == c.x and y0 == c.y and x1 == ex and y1 == ey and math.abs(ex - boss.x) < 120 and ey < boss.y
            local seq, beamT, last = {}, 0, nil
            run(level, es, 6, function()
                if boss.state ~= 'dazzled' then return true end
                local p = boss:pilotPose()
                if p ~= last then seq[#seq + 1] = p; last = p end
                if boss:reflection() then beamT = beamT + DT end
            end, nil, holdAt(pa, 11 * T, 2 * T))
            check('rayo', ok and table.concat(seq, ' ') == 'blind dizzy' and beamT > 0.7 and beamT < 1.1 and not boss:reflection(),
                  ('lado %d, cristal %d: del cristal a sus ojos=%s; %.2f s; su cara: %s'):format(side, i, tostring(ok), beamT, table.concat(seq, ' > ')))
        end
        boss.state, boss.deadTimer = 'dying_hold', 0.1
        check('rayo', boss:pilotPose() == 'dizzy', 'derrotado, mareado')
    end
    local im = love.image.newImageData('assets/images/bosses/netcopter/pilot_eyes-Sheet.png')
    local blank = 0
    for f = 0, im:getWidth() / 14 - 1 do
        for half = 0, 1 do
            local n = 0
            for x = 0, 6 do for y = 0, 7 do if select(4, im:getPixel(f * 14 + half * 7 + x, y)) > 0.5 then n = n + 1 end end end
            if n < 6 then blank = blank + 1 end
        end
    end
    check('rayo', blank == 0 and im:getWidth() == 14 * 7 and Evil.EYES.hurt and Evil.EYES.dizzy and Evil.EYES.blind, ('ojos vacíos: %d'):format(blank))
end

function cases.bombas()
    local level, es, boss, pa = fight(nil)
    blinded(boss)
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

function cases.embestida()
    local level, es, boss, pa = fight(nil)
    local function ram(y, hp)
        calm(boss, 1); boss.hp = hp or 12
        boss.holdT, boss.next = 0, 'ram'
        pa.invT, pa.hurtT, pa.hp = 0, 0, 3
        local seq, warn, line, turns, face = {}, 0, nil, 0, boss:face()
        run(level, es, 14, function()
            if seq[#seq] ~= boss.state then seq[#seq + 1] = boss.state end
            if boss.state == 'ram_warn' then warn, line = warn + DT, boss.laneY end
            if boss:face() ~= face then turns, face = turns + 1, boss:face() end
            return #seq > 1 and boss.state == 'stand'
        end, nil, function() pa.x, pa.y, pa.vy = 18 * T, y, 0 end)
        return 3 - pa.hp, warn, line, table.concat(seq, ' '), turns
    end
    local lost, warn, line, seq, turns = ram(8 * T)
    check('embestida', lost == 1 and math.abs(warn - 1.3) < 0.05 and turns == 1 and boss.side == -1, ('en medio: −%d; aviso %.2f s; %s; se gira %d vez'):format(lost, warn, seq, turns))
    lost = ram(line - 40)
    check('embestida', lost == 0 and line > 5 * T, ('por encima de la línea (%.0f), nada: −%d'):format(line, lost))
    lost, warn, line, seq, turns = ram(2 * T, 5)
    check('embestida', seq:find('ram_warn ram ram_warn ram stand', 1, true) and turns == 2 and boss.side == 1 and lost == 0, 'fase 2, vuelve avisando otra vez: ' .. seq)
end

local function balls(es) return liveOf(es, 'snowlob') end
function cases.mortero()
    local level, es, boss, pa = fight(nil)
    calm(boss, 1); boss.holdT, boss.next = 0, 'mortar'
    pa.invT = 999
    local n, warnT, xs = 0, {}, {}
    run(level, es, 6, function()
        local l = balls(es); n = math.max(n, #l)
        for _, e in ipairs(l) do
            if e.state == 'warn' then warnT[e] = (warnT[e] or 0) + DT end
            xs[e] = e.x0
        end
        return n > 0 and #l == 0
    end, nil, holdAt(pa, 14 * T, 5 * T))
    local wmin, aimed = 9, false
    for _, t in pairs(warnT) do wmin = math.min(wmin, t) end
    for _, x in pairs(xs) do if math.abs(x - 14 * T) < 20 then aimed = true end end
    check('mortero', n == 3 and wmin >= 0.78 and aimed, ('fase 1: %d, aviso %.2f s, una hacia el jugador'):format(n, wmin))
    local function one(setup, x, y)
        run(level, es, 5, function() return #balls(es) == 0 end)
        clear(level, es, pa)
        local b = boss:freeMinion(level, 'snowlob')
        calm(boss, 1); pa.invT, pa.hp = 0, 3
        if setup then setup() end
        b:toss(boss.x, boss.y, x, 0)
        run(level, es, 4, function() return not b.alive or (pa.iceBlock ~= nil) end, nil, holdAt(pa, x, y))
        return b
    end
    one(nil, 14 * T, 6 * T)
    check('mortero', (pa.iceBlock ~= nil) and pa.hp == 3, ('la que da congela, sin quitar vida: %d'):format(pa.hp))
    clear(level, es, pa)
    one(function() pa:grantEffect('umbrella') end, 14 * T, 6 * T)
    check('mortero', not (pa.iceBlock ~= nil), 'con el paraguas resbala')
    -- fase 2: 5 y siempre un hueco a mano
    pa.invT = 999
    local five, worst = true, 0
    for i = 1, 12 do
        run(level, es, 5, function() return #balls(es) == 0 end)
        boss.hp = 5; calm(boss, i % 2 == 0 and 1 or -1); boss.holdT, boss.next = 0, 'mortar'
        local px, found = (boss.side > 0 and 10 or 16) * T + (i % 6) * 1.6 * T, {}
        run(level, es, 6, function()
            if #found == 0 then for _, e in ipairs(balls(es)) do found[#found + 1] = e.x0 end end
            return #found > 0
        end, nil, holdAt(pa, px, 6 * T))
        if #found ~= 5 then five = false end
        local best = 1e9
        for x = boss.zone.x0 + 40, boss.zone.x1 - 40, 8 do
            local ok = math.abs(x - boss.x) > 220
            for _, l in ipairs(found) do if math.abs(l - x) < 72 then ok = false end end
            if ok then best = math.min(best, math.abs(x - px)) end
        end
        worst = math.max(worst, best)
    end
    check('mortero', five and worst < 2.5 * T, ('fase 2: 5; el hueco, como mucho a %.1f casillas'):format(worst / T))
end

function cases.persiana()
    local level, es, boss, pa = fight(nil)
    pa.invT = 999
    local cr = crystals(es)
    boss.hp = 5
    seeking(boss, 1)
    local mx, my = boss:hidePoint(cr[1])
    local shutFill, open, shut, prev = 0, 0, 0, 0
    run(level, es, 9, function()
        if boss.state ~= 'seek' then return true end
        if boss:shining() then open = open + DT
        elseif boss.deadTimer > boss.T.LIGHT_ON + 0.05 then shut = shut + DT; shutFill = math.max(shutFill, cr[1].fill - prev) end
        prev = cr[1].fill
    end, nil, function()                      -- (llega a la marca con la primera apertura ya empezada: necesita dos)
        if boss.deadTimer < 1.4 then holdAt(pa, 16 * T, 2 * T)() else holdAt(pa, mx, my)() end
    end)
    check('persiana', boss.state == 'dazzled' and shutFill <= 0 and shut > 0.3, ('abierta %.1f s, cerrada %.1f; cerrada no llena; al final lo ciega'):format(open, shut))
    seeking(boss, 1); boss.deadTimer = boss.T.LIGHT_ON + boss.T.OPEN + 0.05; boss.ang = boss:angleTo(16 * T, 8 * T)
    clear(level, es, pa)
    boss.litT = 9; boss.shotT = 0
    run(level, es, boss.T.SHUT - 0.1, nil, nil, holdAt(pa, 16 * T, 8 * T))
    check('persiana', #shots(es) == 0 and not boss:shining(), 'cerrada, no dispara')
end

function cases.contacto()
    local level, es, boss, pa = fight(nil)
    for _, side in ipairs({ 1, -1 }) do
        for i, n in ipairs({ 'casco', 'puente', 'foco' }) do
            calm(boss, side)
            pa.invT, pa.hurtT, pa.hp = 0, 0, 3
            local c = boss:contactBoxes()[i]
            run(level, es, 0.1, function() return pa.hp < 3 end, nil, holdAt(pa, c.x + c.w / 2, c.y + c.h / 2))
            check('contacto', pa.hp == 2, ('%s, lado %d: 3 → %d'):format(n, side, pa.hp))
        end
    end
    blinded(boss)
    pa.invT, pa.hurtT, pa.hp = 0, 0, 3
    run(level, es, 0.6, nil, nil, holdAt(pa, boss.x, boss.y))
    check('contacto', pa.hp == 3, ('ciego, nada: 3 → %d'):format(pa.hp))
end

function cases.entrada()
    local seen, snd, hp = {}, nil, nil
    local cr
    snd = heard(function()
        local _, es, boss, pa = fight(nil, nil, function(b, es)
            if b.state == 'intro' then
                seen.x0 = seen.x0 or b.x
                for _, c in ipairs(liveOf(es, 'lightcrystal')) do if c.state == 'dark' and not seen.dark then seen.dark, seen.cx = b.deadTimer, c.x end end
                if b:blind() and not seen.blind then seen.blind = b.deadTimer end
                seen.pose = seen.pose or (b:pilotPose() == 'angry')
            end
        end)
        hp = pa.hp
        cr = {}
        for _, c in ipairs(liveOf(es, 'lightcrystal')) do cr[#cr + 1] = c.state end
    end)
    check('entrada', seen.dark and seen.blind and math.abs(seen.dark - seen.blind) < 0.12, ('el cristal se descarga al %.2f s y lo ciega al %.2f'):format(seen.dark or -1, seen.blind or -1))
    check('entrada', seen.pose and (snd.cough or 0) >= 1 and hp == 3 and cr[1] == 'clear' and cr[2] == 'clear', 'tose, sacude el puño, nadie sale herido y los cristales vuelven')
end

function cases.huye()
    local level, es, boss, pa, ctrl, z = fight(nil)
    pa.invT = 999
    calm(boss, 1); boss.holdT, boss.next = 0, 'mortar'
    run(level, es, 1.0, nil, ctrl, holdAt(pa, 11 * T, 9 * T))
    boss:dazzle(nil)
    boss:damage(boss.hp)
    local n = #balls(es)
    local seen, order = {}, {}
    run(level, es, 30, function()
        if not seen[boss.state] then order[#order + 1] = boss.state end
        seen[boss.state] = true
        return not boss.alive
    end, ctrl)
    check('huye', n == 0, 'sin bolas tras la derrota: ' .. n)
    check('huye', seen.dying_hold and seen.fleeing and boss.state == 'dead' and boss.x > z.x1 and z.state == 'cleared',
        table.concat(order, ' → ') .. ', zona ' .. z.state)
end

function cases.paquete()
    local level, es, boss, pa = fight(nil)
    calm(boss, -1); boss:startSeek(); boss.ang = -0.5; boss.laneY = 300; boss.deadTimer = 1
    local _, _, cl = fight(nil)
    cl.x, cl.y, cl.state, cl.deadTimer = boss.x, boss.y, boss.state, boss.deadTimer
    local pk = boss:netPack()
    cl:netApply(pk, pk, 1)
    local a, b = boss:contactBoxes()[1], cl:contactBoxes()[1]
    check('paquete', math.abs(cl.ang - boss.ang) < 0.01 and cl.laneY == 300 and cl:face() == boss:face() and cl:shining() and math.abs(a.x - b.x) <= 1,
        ('cliente: ángulo %.2f, línea %s, mira %d'):format(cl.ang, tostring(cl.laneY), cl:face()))
    local c = crystals(es)[1]; c:feed(0.42)
    local _, es2 = fight(nil)
    local d = crystals(es2)[1]; local p = c:netPack(); d:netApply(p, p, 1)
    check('paquete', math.abs(d.fill - 0.42) < 0.01, ('cristal: %.2f'):format(d.fill))
end

function cases.risa()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    boss:onPlayerDeath(pa)
    check('risa', boss:pilotPose() == 'laugh' and boss.state == 'stand', 'muere un jugador: ' .. boss:pilotPose())
end

-- ── La etapa del jefe (assets/levels/tundra_rompehielos.json) ─────────────
local AutoScroll = require 'src/world/systems/AutoScroll'
local Sim = require 'src/world/systems/Sim'
local PILLAR = 59
local STAGE = 'assets/levels/tundra_rompehielos.json'
local function stageLevel()
    local level = Level.new(STAGE)
    Difficulty.bind(level)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    for _, e in ipairs(es) do if e.wantsLevel then e.levelRef = level end end
    level.liveEntities, level.players = es, {}
    local boss
    for _, e in ipairs(es) do if e.def.name == 'icebreaker' then boss = e end end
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
    check('etapa_jefe', boss and z and level.autoScroll and boss.zone == z and z.music and level.mud == 'ice',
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
        if (pa.iceBlock ~= nil) or pa.gasBubble then stub.state.jump_pressed = (math.floor(t * 30) % 2 == 0) end
        if phase == 'pilares' and z.state == 'fight' then
            phase, reached = 'pelea', t
            boss:dazzle(nil); boss.inv = 0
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

-- LA PELEA ENTERA en la arena de verdad: un piloto que solo aletea y se mueve. Al encenderse el foco va a la marca más cercana (la del
-- lado contrario al jefe, si puede elegir) y espera; ciego, baja, se aparta y le suelta la ráfaga; de la embestida huye hacia arriba
function cases.pelea()
    local level, es, boss, pa, ctrl, z = stageLevel()
    local n = 0
    for _, e in ipairs(es) do if e.def.name == 'lightcrystal' and e.x > z.x0 and e.x < z.x1 then n = n + 1 end end
    check('pelea', n == 2, ('la arena tiene %d cristales'):format(n))
    if n ~= 2 then return end
    pa.x, pa.y = z.x0 + 3 * T, 5 * T
    level.autoScroll.x = z.x0
    math.randomseed(7)
    local flashes, seeks, last, t, dead, losses, ices, hp, wasIce = 0, 0, nil, 0, 0, 0, 0, pa.hp, false
    local shot = false
    for _ = 1, 180 * 60 do
        t = t + DT
        for k in pairs(stub.state) do stub.state[k] = false end
        if boss.state == 'dazzled' and last ~= 'dazzled' then flashes, shot = flashes + 1, false end
        if boss.state == 'seek' and last ~= 'seek' then seeks = seeks + 1 end
        last = boss.state
        local tx, ty = z.x0 + (z.x1 - z.x0) / 2 - boss.side * 2 * T, 4.5 * T
        if boss.state == 'dazzled' then
            local d = pa.x < boss.x and -1 or 1
            tx, ty = boss.x + d * 5 * T, boss.y + 40
            if not shot and boss.inv <= 0 and math.abs(pa.y - ty) < 60 and math.abs(pa.x - tx) < T then
                shot = true
                pa.bursts = { { x = pa.x, y = pa.y, dir = -d, power = 2, dist = 0, hit = {} } }
            end
        elseif boss.state == 'seek' and boss.deadTimer > 0.5 then
            local best
            for _, m in ipairs(boss:useMarks()) do if not best or math.abs(m.x - pa.x) < math.abs(best.x - pa.x) then best = m end end
            if best then tx, ty = best.x, best.y end
        elseif boss.state == 'ram_warn' or boss.state == 'ram' then
            ty = 2.4 * T
        else
            for _, l in ipairs(balls(es)) do                     -- (se aparta de lo que cae)
                if (l.state == 'warn' or l.state == 'fall') and math.abs(l.x0 - pa.x) < 1.4 * T then tx = pa.x + (pa.x < l.x0 and -2 or 2) * T end
            end
        end
        tx = math.max(z.x0 + T, math.min(z.x1 - T, tx))
        stub.state.left, stub.state.right = pa.x > tx + 12, pa.x < tx - 12
        if (pa.y > ty + 20 and pa.vy > -60) or pa.inMud then stub.state.jump_pressed = true end
        local ice = (pa.iceBlock ~= nil)
        if ice or pa.inMud then stub.state.jump_pressed = math.floor(t * 30) % 2 == 0 end
        if ice and not wasIce then ices = ices + 1 end
        wasIce = ice
        if stageStep(level, es, ctrl, pa) == 'respawn' then dead = dead + 1 end
        if pa.hp < hp then losses = losses + 1 end
        hp = pa.hp
        if os.getenv('TRACE') and math.floor(t * 4) ~= math.floor((t - DT) * 4) then
            print(('%6.2f %-9s hp%2d ang %4.0f boss %4.0f,%3.0f  pa %4.0f,%3.0f hp%d hielo %s'):format(t, boss.state, boss.hp, math.deg(boss.ang), boss.x - z.x0, boss.y, pa.x - z.x0, pa.y, pa.hp, tostring(ice)))
        end
        if z.state == 'cleared' then break end
    end
    for k in pairs(stub.state) do stub.state[k] = false end
    check('pelea', z.state == 'cleared' and flashes >= 4 and flashes >= seeks - 2, ('vencido en %.0f s: %d focos, %d veces ciego, %d golpes, %d congelado, %d muertes'):format(t, seeks, flashes, losses, ices, dead))
    Difficulty.bind(nil)
end

local ORDER = { 'vida', 'chapa', 'foco', 'cristal', 'alternar', 'ocasion', 'marca', 'senuelo', 'ventana', 'rayo', 'bombas', 'embestida', 'mortero', 'persiana', 'contacto',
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
