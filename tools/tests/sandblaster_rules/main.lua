-- tools/tests/sandblaster_rules — reglas del SOPLADUNAS (docs/design/flappy-plan-7-sand-blaster.md, docs/bosses/sandblaster.md), en
-- una sala Flappy con arenas movedizas hecha aquí, tras la entrada del jefe:
--   vida        12 de vida con un jugador; la dificultad la escala (`bossHp`)
--   viento      soplando empuja lejos del ventilador en toda la sala, menos que volar (330 px/s); sin soplar, nada;
--               en la fase 2 se da la vuelta una vez, con una pausa que avisa (flechas) y sin bolas
--   ancla       con el ancla, un jugador de verdad se mueve la mitad (nunca nada)
--   chapa       fuera de la ventana, la ráfaga se para y no le hace nada (clang); la bomba devuelta tampoco
--   ventana     enfriándose, la ráfaga le quita su carga; un golpe por ventana; después se acaba pronto
--   espejismos  la primera tormenta no deja copias; las demás, 1 (fase 1) y 2 (fase 2); nadie aparece encima de un jugador
--   falso       tocar una copia no hace daño y la deshace; la ráfaga la atraviesa, la deshace y le da al de verdad si está detrás
--   bombas      enfriándose, cada máquina lanza una: solo la del de verdad lo es; la falsa se deshace sin daño; devolver la buena, −2
--   bola        la bola de arena: −1; la ráfaga la rompe
--   cortina     fase 2: cruza por arriba soltando una cortina que empuja hacia abajo, sin daño; la arena entra y se vacía cayendo
--   contacto    ventilador y cabina −1 (mirando a los dos lados); escondido, nada
--   suave       nada aparece de golpe: el velo, las copias y el de verdad cambian poco a poco
--   fase2 · huye · paquete · risa   como los otros jefes Flappy
-- Y su etapa (assets/levels/desierto_sopladunas.json, el nivel de verdad):
--   etapa_jefe  un piloto sencillo llega a la arena sin morir; vencido a la fuerza, vuela a la meta
--
--   tools/tests/run.sh sandblaster_rules   (CASE=nombre: solo ese)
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

-- Sala Flappy con arenas movedizas, W x H sin suelo, zona de jefe en las columnas 9..28; el jefe tras su entrada (zona 'fight')
local function fight(diff, extra)
    local tiles = {}
    for r = 1, H do
        tiles[r] = {}
        for c = 1, W do tiles[r][c] = 0 end
    end
    local ents = { { type = 'sandblaster', col = 24, row = 5 } }
    for _, e in ipairs(extra or {}) do ents[#ents + 1] = e end
    local level = Level.fromData({ name = 'sopla', width = W, height = H, playerStart = { 3, 5 }, tiles = tiles,
        flappy = true, mud = 'sand', difficulty = diff,
        bossZones = { { id = 1, col = 9, row = 1, w = 20, h = 11, music = 'swampsucker_boss' } },
        entities = ents })
    level.difficulty = diff
    Difficulty.bind(level)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    local boss
    for _, e in ipairs(es) do
        if e.def.name == 'sandblaster' then boss = e end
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
-- Quieto en su puesto, sin atacar ni bombas (para las pruebas de una regla sola)
local function calm(boss)
    boss:enter('hover')
    boss.holdT, boss.bombT, boss.inv, boss.copies = 99, 99, 0, {}
end
-- Enfriándose ya, del todo a la vista; copies = lista de puestos con una copia
local function cooling(boss, post, copies)
    boss:setPost(post)
    boss:enter('cool')
    boss.deadTimer, boss.inv, boss.coolEnd, boss.bombed = boss.T.FADE + 0.01, 0, 99, true
    boss.copies = {}
    for _, p in ipairs(copies or {}) do boss.copies[#boss.copies + 1] = { post = p } end
end
local L_LOW, L_HIGH, R_LOW, R_HIGH = 1, 2, 3, 4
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
    check('vida', z.state == 'fight' and boss.hpMax == 12 and boss.hp == 12 and boss.state == 'hover',
        ('12 de vida con un jugador: zona %s, vida %d/%d, estado %s'):format(z.state, boss.hp, boss.hpMax, boss.state))
    local _, _, b2 = fight('extreme')
    local want = math.max(1, math.floor(12 * Difficulty.k('bossHp') + 0.5))
    check('vida', b2.hpMax == want, ('extremo: %d (esperado %d)'):format(b2.hpMax, want))
    Difficulty.bind(nil)
end

local function blowing(boss, t)
    boss:enter('blow')
    boss.deadTimer = t or 0.6
    boss.shotT = 99
end

function cases.viento()
    local level, es, boss, pa = fight(nil)
    calm(boss); boss:setPost(R_LOW)
    local x = boss.x - 6 * T
    local v0 = Pull.at(level, x, 5 * T, pa)
    blowing(boss)
    local v1, v2 = Pull.at(level, x, 5 * T, pa), Pull.at(level, boss.x - 10 * T, 2 * T, pa)
    check('viento', v0 == 0 and v1 < -100 and v1 > -330 and v1 == v2, ('sin soplar %.0f; soplando %.0f y %.0f px/s (volar: 330)'):format(v0, v1, v2))
    boss:setPost(L_LOW); blowing(boss)
    check('viento', Pull.at(level, 20 * T, 5 * T, pa) > 100, 'desde la izquierda empuja a la derecha')
    -- fase 2: se da la vuelta una vez, con pausa
    boss.hp = 6
    local signs, calmT, shotIn = {}, 0, 0
    boss:enter('blow'); boss.shotT = 0
    pa.invT = 99
    run(level, es, 6, function()
        if boss.state ~= 'blow' then return true end
        local v = Pull.at(level, 20 * T, 5 * T, pa)
        local s = v > 1 and 1 or (v < -1 and -1 or 0)
        if signs[#signs] ~= s then signs[#signs + 1] = s end
        if s == 0 and #signs > 1 then calmT = calmT + DT end
        if s == -1 then for _, e in ipairs(liveOf(es, 'sandshot')) do if e.state == 'fly' and e.deadTimer < DT * 1.5 then shotIn = shotIn + 1 end end end
    end, nil, holdAt(pa, 20 * T, 2 * T))
    local seq = table.concat(signs, ',')
    check('viento', (seq == '1,0,-1' or seq == '0,1,0,-1' or seq == '1,0,-1,0' or seq == '0,1,0,-1,0') and calmT >= 0.5 and shotIn == 0,
        ('fase 2: %s, pausa %.2f s, bolas mientras aspira %d'):format(seq, calmT, shotIn))
end

function cases.ancla()
    local function drift(anchor)
        local level, es, boss, pa = fight(nil)
        calm(boss); boss:setPost(R_LOW); blowing(boss)
        pa.x, pa.y, pa.vx, pa.vy = 20 * T, 3 * T, 0, 0
        if anchor then pa:grantEffect('anchor') end
        local x0 = pa.x
        for _ = 1, 30 do pa:update(DT, level) end
        return pa.x - x0
    end
    local a, b = drift(false), drift(true)
    check('ancla', a < -40 and b < -10 and math.abs(b / a - 0.5) < 0.1, ('medio segundo de viento: %.0f px; con ancla %.0f'):format(a, b))
end

function cases.chapa()
    local level, es, boss, pa = fight(nil)
    calm(boss); boss:setPost(R_LOW)
    local hp0 = boss.hp
    local snd = heard(function() burst(level, pa, boss.x - 5 * T, boss.y, 1, 3) end)
    check('chapa', boss.hp == hp0 and (snd.clang or 0) >= 1, ('en su puesto, ráfaga de 3: %d → %d, clang %d'):format(hp0, boss.hp, snd.clang or 0))
    boss:damage(2, 'reflect')
    blowing(boss); boss:onSpecialHit(3, pa)
    check('chapa', boss.hp == hp0, ('bomba devuelta y soplando: %d → %d'):format(hp0, boss.hp))
end

function cases.ventana()
    local level, es, boss, pa = fight(nil)
    calm(boss); cooling(boss, R_LOW)
    local hp0 = boss.hp
    burst(level, pa, boss.x - 5 * T, boss.y, 1, 3)
    check('ventana', boss.hp == hp0 - 3, ('enfriándose, ráfaga de 3: %d → %d'):format(hp0, boss.hp))
    run(level, es, 1.05, nil, nil, holdAt(pa, 10 * T, 2 * T))
    local hp1 = boss.hp
    boss:onSpecialHit(3, pa)
    check('ventana', boss.hp == hp1, ('un golpe por ventana: %d → %d'):format(hp1, boss.hp))
    local left = run(level, es, 1.0, function() return boss.state ~= 'cool' end, nil, holdAt(pa, 10 * T, 2 * T))
    check('ventana', left and boss.state == 'hover', 'tras el golpe se recupera pronto: ' .. boss.state)
    -- entera: dura lo del diseño, y en las dos fases
    for ph = 1, 2 do
        boss.hp = ph == 1 and 12 or 5
        boss:enter('hide'); boss.inv = 0
        local open = 0
        run(level, es, 8, function()
            if boss:isOpen() then open = open + DT end
            return boss.state == 'hover'
        end, nil, holdAt(pa, 18 * T, 3 * T))
        local want = ph == 1 and 4.5 or 4
        check('ventana', math.abs(open - want) < 0.1, ('fase %d: abierta %.2f s (%.1f)'):format(ph, open, want))
    end
end

function cases.espejismos()
    local level, es, boss, pa = fight(nil)
    pa.invT = 99
    local counts, near, reals, bad = {}, math.huge, {}, 0
    local px, py = 18 * T, 5.5 * T
    for n = 1, 24 do
        if n == 13 then boss.hp = 5 end
        px, py = (10 + (n * 7) % 18) * T, (2 + (n * 3) % 7) * T
        boss:enter('hide'); boss.inv = 0
        run(level, es, 2, function() return boss.state == 'cool' end, nil, holdAt(pa, px, py))
        counts[n] = #boss.copies
        reals[boss.post] = (reals[boss.post] or 0) + 1
        local used = { [boss.post] = true }
        for _, c in ipairs(boss.copies) do if used[c.post] then bad = bad + 1 end; used[c.post] = true end
        for p in pairs(used) do
            local x, y = boss:postPos(p)
            near = math.min(near, math.sqrt((x - px) ^ 2 + (y - py) ^ 2) / T)
        end
        calm(boss)
    end
    local one, two = true, 0
    for n = 2, 12 do if counts[n] ~= 1 then one = false end end
    for n = 13, 24 do if counts[n] == 2 then two = two + 1 end; if counts[n] < 1 then one = false end end
    local kinds = 0; for _ in pairs(reals) do kinds = kinds + 1 end
    check('espejismos', counts[1] == 0 and one and two >= 6, ('copias: primera %d; fase 1 una; fase 2 dos en %d de 12'):format(counts[1], two))
    check('espejismos', bad == 0 and near >= 2.9 and kinds >= 3, ('la más cercana a un jugador, a %.1f casillas; puestos del de verdad: %d'):format(near, kinds))
end

function cases.falso()
    local level, es, boss, pa = fight(nil)
    calm(boss); cooling(boss, R_LOW, { L_LOW })
    pa.invT = 0
    local hp0 = pa.hp
    local cx, cy = boss:postPos(L_LOW)
    local snd = heard(function() run(level, es, 0.6, nil, nil, holdAt(pa, cx, cy)) end)
    check('falso', pa.hp == hp0 and #boss.copies == 0 and (snd.mirageGone or 0) == 1, ('tocarla: vida %d → %d, copias %d'):format(hp0, pa.hp, #boss.copies))
    -- la ráfaga la atraviesa y sigue hasta el de verdad (detrás, a la misma altura)
    cooling(boss, R_LOW, { L_LOW })
    local b0 = boss.hp
    cx, cy = boss:postPos(L_LOW)
    pa.x, pa.y = 9.5 * T, 1.5 * T
    pa.bursts = { { x = cx - 2 * T, y = cy, dir = 1, power = 2, dist = 0, hit = {} } }
    local gone = run(level, es, 0.5, function() pa:updateBursts(DT, level); return #boss.copies == 0 end, nil, holdAt(pa, 9.5 * T, 1.5 * T))
    check('falso', gone and #pa.bursts == 1 and boss.hp == b0, 'la ráfaga la deshace y sigue')
    cooling(boss, R_LOW, { R_HIGH })
    local rx, ry = boss:postPos(R_HIGH)
    burst(level, pa, rx - 5 * T, ry, 1, 3)
    check('falso', boss.hp == b0, ('ráfaga a la falsa: el de verdad %d → %d'):format(b0, boss.hp))
end

function cases.bombas()
    local level, es, boss, pa = fight(nil)
    calm(boss); cooling(boss, R_LOW, { L_LOW, R_HIGH })
    boss.bombed = false; boss.deadTimer = boss.T.COOL_BOMB
    pa.invT = 99
    run(level, es, 0.1, nil, nil, holdAt(pa, 18 * T, 4 * T))
    local real, fake = {}, {}
    for _, b in ipairs(liveOf(es, 'glowbomb')) do if b.fake then fake[#fake + 1] = b else real[#real + 1] = b end end
    check('bombas', #real == 1 and #fake == 2, ('de verdad %d, falsas %d'):format(#real, #fake))
    local minD = math.huge
    for _, f in ipairs(fake) do minD = math.min(minD, math.abs(f.tx - real[1].tx)) end
    check('bombas', minD >= 1.5 * T, ('caen separadas: %.1f casillas'):format(minD / T))
    -- la falsa: subiendo contra ella no se devuelve ni hace daño
    pa.invT, pa.hurtT = 0, 0
    local hp0, f = pa.hp, fake[1]
    run(level, es, 0.4, function() return not f.alive end, nil, function() pa.x, pa.y, pa.vy = f.x, f.y, -100; real[1].fuseT = 0; real[1].y = 2 * T; real[1].vy = 0; real[1].x = 28 * T end)
    check('bombas', not f.alive and pa.hp == hp0 and f.state ~= 'returning', ('la falsa se deshace: %s, vida %d → %d'):format(f.state, hp0, pa.hp))
    local b0 = boss.hp
    real[1]:onReflect(pa)
    run(level, es, 2, function() return not real[1].alive end, nil, holdAt(pa, 12 * T, 2 * T))
    check('bombas', boss.hp == b0 - 2, ('devuelta la buena: %d → %d'):format(b0, boss.hp))
end

function cases.bola()
    local level, es, boss, pa = fight(nil)
    calm(boss); boss:setPost(R_LOW); boss:enter('blow'); boss.shotT = 0
    pa.invT = 0
    local hp0 = pa.hp
    run(level, es, 2.5, function() return pa.hp < hp0 end, nil, holdAt(pa, boss.x - 8 * T, boss.y))
    check('bola', pa.hp == hp0 - 1, ('una bola que da: %d → %d'):format(hp0, pa.hp))
    pa.invT = 99
    local ball
    boss:enter('blow'); boss.shotT = 0
    run(level, es, 2, function() ball = liveOf(es, 'sandshot')[1]; return ball and ball.state == 'fly' end, nil, holdAt(pa, 12 * T, 3 * T))
    burst(level, pa, ball.x - 2 * T, ball.y, 1, 1)
    check('bola', ball.state ~= 'fly', 'la ráfaga la rompe: ' .. ball.state)
end

function cases.cortina()
    local level, es, boss, pa = fight(nil)
    calm(boss); boss.hp = 5
    boss:setPost(R_LOW)
    boss.holdT, boss.poured = 0, false
    pa.invT = 0
    local hp0, seen, wet, wide, side0 = pa.hp, false, 0, 0, boss.side
    local jump, last = 0, 0
    local turns, face = 0, boss:face()
    run(level, es, 8, function()
        if boss:face() ~= face then turns, face = turns + 1, boss:face() end
        if boss.state == 'pour' then seen = true end
        local n, top, bottom = 0, nil, nil
        for r = 1, 40 do                                     -- cuánto cubre la cortina ahora, en 40 alturas
            local y = r * 0.25 * T
            local hit = false
            for c = 9, 28.9, 0.25 do local _, wy = boss:pushAt(c * T, y); if (wy or 0) > 0 then hit = true end end
            if hit then n = n + 1 end
        end
        jump = math.max(jump, math.abs(n - last)); last = n
        wide = math.max(wide, n)
        return seen and boss.state ~= 'pour'
    end, nil, holdAt(pa, 9.6 * T, 9 * T))
    check('cortina', seen and wide > 20 and last == 0 and jump <= 6, ('fase 2: cubre hasta %d de 40 alturas, sin saltos (máx. %d), acaba en %d'):format(wide, jump, last))
    check('cortina', turns == 1, ('se gira una sola vez al cruzar: %d'):format(turns))      -- (0.6.30, el usuario: giraba sin parar desde la mitad)
    check('cortina', pa.hp == hp0 and boss.side == -side0 and boss.state == 'hover', ('sin daño %d → %d; al otro lado, %s'):format(hp0, pa.hp, boss.state))
    boss.hp = 12; boss.holdT, boss.poured = 0, false
    run(level, es, 0.1, nil, nil, holdAt(pa, 18 * T, 3 * T))
    check('cortina', boss.state == 'blow_warn', 'en la fase 1 no: ' .. boss.state)
end

function cases.contacto()
    local level, es, boss, pa = fight(nil)
    for _, post in ipairs({ R_LOW, L_LOW }) do
        for i, n in ipairs({ 'ventilador', 'cuerpo', 'piloto' }) do
            calm(boss); boss:setPost(post)
            pa.invT, pa.hurtT, pa.hp = 0, 0, 3
            local c = boss:contactBoxes()[i]
            run(level, es, 0.1, function() return pa.hp < 3 end, nil, holdAt(pa, c.x + c.w / 2, c.y + c.h / 2))
            check('contacto', pa.hp == 2, ('%s, puesto %d: 3 → %d'):format(n, post, pa.hp))
        end
    end
    calm(boss); boss:setPost(R_LOW); boss:enter('hide'); boss.deadTimer = 0.05
    pa.invT, pa.hurtT, pa.hp = 0, 0, 3
    run(level, es, 0.4, nil, nil, holdAt(pa, boss.x, boss.y))
    check('contacto', pa.hp == 3, ('deshaciéndose, nada: 3 → %d'):format(pa.hp))
end

function cases.suave()
    local level, es, boss, pa = fight(nil)
    boss.hp = 5; boss.storms = 1
    pa.invT = 999
    boss.holdT = 0.1
    local prev, worst, last, states = {}, 0, nil, {}
    run(level, es, 24, function()
        states[boss.state] = true
        boss:stormLook(DT)
        local now = { velo = boss.storm.amount, real = boss:showAlpha() }
        for _, c in ipairs(boss.copies) do now['copia' .. c.post] = boss:copyAlpha(c) end
        for k, v in pairs(now) do local d = math.abs(v - (prev[k] or 0)); if last and d > worst then worst = d end end
        for k, v in pairs(prev) do if not now[k] then worst = math.max(worst, v) end end
        prev, last = now, true
    end, nil, holdAt(pa, 18 * T, 4 * T))
    check('suave', worst < 0.12 and states.blow and states.hide and states.cool and states.pour, ('el mayor salto de opacidad en un paso: %.2f'):format(worst))
    local s, zx0, zx1, zy0, zy1 = boss.storm, boss:zoneBounds()
    check('suave', s.x0 == zx0 and s.x1 == zx1 and s.y0 == zy0 and s.y1 == zy1 and zx1 > zx0 and zy1 > zy0,
          ('el velo cubre la sala: x %d-%d (%d-%d), y %d-%d (%d-%d)'):format(s.x0, s.x1, zx0, zx1, s.y0, s.y1, zy0, zy1))
end

function cases.fase2()
    local level, es, boss, pa = fight(nil)
    calm(boss); cooling(boss, R_LOW)
    local snd = heard(function() boss:damage(6, 'special') end)
    check('fase2', boss:phase() == 2 and (snd.hopperCrack or 0) == 1, ('con 6 de 12: fase %d, hopperCrack %d'):format(boss:phase(), snd.hopperCrack or 0))
end

function cases.huye()
    local level, es, boss, pa, ctrl, z = fight(nil)
    pa.invT = 999
    boss:enter('blow'); boss.shotT = 0
    run(level, es, 1.2, nil, ctrl, holdAt(pa, 11 * T, 2 * T))
    cooling(boss, R_LOW, { L_LOW })
    boss:damage(boss.hp)
    local balls = #liveOf(es, 'sandshot')
    local seen, order = {}, {}
    run(level, es, 30, function()
        if not seen[boss.state] then order[#order + 1] = boss.state end
        seen[boss.state] = true
        return not boss.alive
    end, ctrl)
    check('huye', balls == 0 and #boss.copies == 0, 'sin bolas ni copias tras la derrota: ' .. balls)
    check('huye', seen.dying_hold and seen.fleeing and boss.state == 'dead' and boss.x > z.x1 and z.state == 'cleared',
        table.concat(order, ' → ') .. ', zona ' .. z.state)
end

function cases.paquete()
    local level, es, boss, pa = fight(nil)
    calm(boss); cooling(boss, L_HIGH, { R_LOW, L_LOW })
    boss.copies[2].fadeT = 0.2
    local _, _, cl = fight(nil)
    cl.x, cl.y, cl.state, cl.deadTimer = boss.x, boss.y, boss.state, boss.deadTimer
    local pk = boss:netPack()
    cl:netApply(pk, pk, 1)
    local a, b = boss:contactBoxes()[1], cl:contactBoxes()[1]
    check('paquete', #cl.copies == 2 and cl.copies[1].post == R_LOW and math.abs((cl.copies[2].fadeT or 0) - 0.2) < 0.011 and cl:face() == boss:face()
        and math.abs(a.x - b.x) <= 1, ('cliente: %d copias, mira %d'):format(#cl.copies, cl:face()))
end

function cases.risa()
    local level, es, boss, pa = fight(nil)
    calm(boss)
    boss:onPlayerDeath(pa)
    check('risa', boss:pilotPose() == 'laugh' and boss.state == 'hover', 'muere un jugador: ' .. boss:pilotPose())
end

-- ── La etapa del jefe (assets/levels/desierto_sopladunas.json) ─────────────
local AutoScroll = require 'src/world/systems/AutoScroll'
local Sim = require 'src/world/systems/Sim'
local PILLAR = 59
local STAGE = 'assets/levels/desierto_sopladunas.json'
local function stageLevel()
    local level = Level.new(STAGE)
    Difficulty.bind(level)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    for _, e in ipairs(es) do if e.wantsLevel then e.levelRef = level end end
    level.liveEntities, level.players = es, {}
    local boss
    for _, e in ipairs(es) do if e.def.name == 'sandblaster' then boss = e end end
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
    check('etapa_jefe', boss and z and level.autoScroll and boss.zone == z and z.music and level.mud == 'sand',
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
            boss:enter('cool'); boss.deadTimer, boss.inv = boss.T.FADE + 0.1, 0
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

local ORDER = { 'vida', 'viento', 'ancla', 'chapa', 'ventana', 'espejismos', 'falso', 'bombas', 'bola', 'cortina', 'contacto', 'suave',
                'fase2', 'huye', 'paquete', 'risa', 'etapa_jefe' }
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
