-- tools/tests/mirror2_rules — LA FASE 2 DEL ESPEJO (docs/design/mirror-phase-2.md): los ganchos genéricos de los jefes y
-- la falsa muerte, el giro, la arena de cristal, el escudo de fragmentos y el reintento desde la fase 2.
--   ganchos_hp      un jefe con fightHp() propio toma su vida de ahí al empezar la pelea
--   ganchos_falsa   con holdsDeath() el golpe que lo mataría llama a onFakeDefeat (sigue vivo, sin 'dying_hold')
--   ganchos_evento  fakeClear → UN evento boss_clear con fake = true; la zona sigue en pelea
--   ganchos_zona2   un jefe con zone2 = 2 está en las dos zonas; la zona 2 espera (no se da por superada)
--   ganchos_lluvia  level.helpRain = {zone, food 3, lives 2} → 3 manzanas y 2 vidas cayendo en esa zona en 1 s
--   falsa           el golpe que lo mataría en la fase 1: su muerte de siempre ('fake_down', 'fake_fall': cae fuera de la
--                   pantalla, la música de la pelea sigue); al irse, UN boss_clear falso, lluvia, la música del nivel, sin barras
--   vuelve          vuelve a salir del suelo ('rise') en su sitio, con la música de la zona 2 desde ese momento
--   sincro          la zona 2 empieza («¡JEFE!») justo P2.INTRO s después de salir (y ya había caído dentro)
--   falsa_pound     rematado con un ground pound: también 'fake_down' (no queda KO con la vida a 0)
--   falsa_inmune    muriendo (fake_down) no se le hace daño ni cambia de estado
--   giro            fake_down → fake_fall → fake_gone → rise → twist → 'break'
--   suelo           su ground pound del 'break' rompe el suelo de la arena (filas 13-15, cols 92-109) con cambios 'set'
--   caida           todos caen a la zona 2: pelea, zona 1 superada sin evento, p2, la vida de hp2
--   caida_muerte    se reaparece en la zona 1 antes de romperse el suelo y en la zona 2 después
--   derrota         sin fragmento en la falsa; la muerte de verdad en la fase 2 lo suelta y libera la zona 2
--   orbita          en la fase 2: 8 fragmentos en órbita, repartidos a 45°, a ORBIT_R del centro, girando
--   escudo          caerle encima o tocar de lado un fragmento del escudo: rebota, nadie pierde vida
--   vuela_duele     un fragmento volando sí quita 1
--   plataformas     las plataformas de la arena de cristal (traspasables): salto + doble salto desde debajo → encima
--   disparo         una ráfaga: los fragmentos apuntan, vuelan y se clavan; cada uno deja su hueco en la órbita
--   hueco           sin el fragmento de arriba (disparado), el pisotón entra: -1
--   recall          tras el golpe vuelven todos a la órbita y al volver no hacen daño
--   recall_siempre  clavados en una pared o fuera de la zona vuelven en ≤ 2 s; y solos a los RECALL_AFTER s sin golpe
--   aspecto         (LOOK=1) <save>/mirror2_aspecto.png: tumbado con su fragmento de mentira, el giro (le llegan los
--                   fragmentos), la fase 2 con la órbita y un hueco, una ráfaga clavada, su derrota (estallido)
--   arena2          ruta_del_espejo: la zona 2 debajo (cols 92-109, filas 16-26), suelo de cristal (26-28), el Espejo con zone2 = 2, suelo de cámara
--   tools/tests/run.sh mirror2_rules   (CASE=nombre)
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
Sound = setmetatable({}, { __index = function() return function() end end })
local P = require 'src/network/Protocol'
local stub = P.newInputStub()
Input = stub
local Level = require 'src/world/level/Level'
local Entities = require 'src/world/entities/Entities'
local BossZones = require 'src/world/systems/BossZones'
local Sim = require 'src/world/systems/Sim'
local Interactions = require 'src/world/entities/base/Interactions'
local PlayerAdventure = require 'src/player/PlayerAdventure'
local T = TILE_PX
local DT = 1 / 60

local fails = 0
local function check(case, ok, msg)
    print(('%-15s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end
local function clearInput() for k in pairs(stub.state) do stub.state[k] = false end end

-- Un nivel de prueba hecho aquí: 30 × 30, zona 1 (filas 2-11, suelo en la 12) y zona 2 debajo (filas 15-24, suelo
-- en la 25); el Espejo en la zona 1 con zone2 = 2
local function miniData(props)
    local W, H = 30, 30
    local tiles = {}
    for r = 1, H do
        local row = {}
        for c = 1, W do
            local solid = c <= 2 or c >= W - 1 or r == 12 or r >= 25
            row[c] = solid and TILE_SOLID or 0
        end
        tiles[r] = row
    end
    local p = { hp = 4, hpPerPlayer = 0, zone2 = 2 }
    for k, v in pairs(props or {}) do p[k] = v end
    return {
        name = 'prueba', width = W, height = H, playerStart = { 6, 11 }, tiles = tiles,
        bossZones = { { id = 1, col = 4, row = 2, w = 22, h = 10, music = 'mirror_boss' },
                      { id = 2, col = 4, row = 15, w = 22, h = 10, music = 'mirror_boss' } },
        entities = { { type = 'mirror', col = 20, row = 11, props = p } },
    }
end
local function build(data)
    clearInput()
    local level = Level.fromData(data)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    level.liveEntities = es
    local m
    for _, e in ipairs(es) do if e.def.name == 'mirror' then m = e end end
    return level, es, m
end
local function step(level, es, pa)
    Sim.bodies(level, es)
    pa:update(DT, level)
    Sim.stepEntities(level, es, DT)
    if not pa.dying then Interactions.run(pa, es, {}) end
end
local function run(level, es, pa, n, each) for i = 1, n do if each then each(i) end; step(level, es, pa) end end

local cases = {}

function cases.ganchos_hp()
    local level, es, m = build(miniData())
    BossZones.link(level, es)
    m.fightHp = function() return 9, 0 end
    m:startFight(1)
    check('ganchos_hp', m.hpMax == 9, 'vida desde fightHp: ' .. tostring(m.hpMax))
end

function cases.ganchos_falsa()
    local level, es, m = build(miniData())
    BossZones.link(level, es)
    m.levelRef = level
    m:startFight(1)
    local calls = 0
    m.holdsDeath = function() return true end
    m.onFakeDefeat = function(self) calls = calls + 1; self.state = 'fake_test' end
    m.hp, m.inv = 1, 0
    m:damage(1, 'stomp')
    check('ganchos_falsa', m.alive and m.state ~= 'dying_hold' and calls == 1,
        ('vivo=%s · estado=%s · onFakeDefeat ×%d'):format(tostring(m.alive), tostring(m.state), calls))
end

function cases.ganchos_evento()
    local level, es, m = build(miniData())
    local ctl = BossZones.newController(level, es)
    local pa = PlayerAdventure:new(8 * T, 11 * T)
    level.players = { pa }
    for _ = 1, 30 do pa:update(DT, level) end
    m.hasIntro = function() return false end
    ctl:update(DT)                                       -- (empieza la pelea: el jugador está dentro)
    local z1 = level.bossZones[1]
    m.fakeClear = true
    local n, fake = 0, true
    for _ = 1, 5 do
        for _, ev in ipairs(ctl:update(DT)) do
            if ev.type == 'boss_clear' then n = n + 1; fake = fake and ev.fake == true end
        end
    end
    check('ganchos_evento', n == 1 and fake and z1.state == 'fight' and not m.fakeClear,
        ('boss_clear ×%d · fake=%s · zona 1=%s'):format(n, tostring(fake), tostring(z1.state)))
end

function cases.ganchos_zona2()
    local level, es, m = build(miniData())
    local ctl = BossZones.newController(level, es)
    local pa = PlayerAdventure:new(8 * T, 11 * T)
    level.players = { pa }
    local z1, z2 = level.bossZones[1], level.bossZones[2]
    local in1, in2 = false, false
    for _, b in ipairs(z1.bosses) do if b == m then in1 = true end end
    for _, b in ipairs(z2.bosses) do if b == m then in2 = true end end
    ctl:update(DT)
    check('ganchos_zona2', in1 and in2 and m.zone == z1 and z2.state ~= 'cleared',
        ('en la zona 1=%s · en la 2=%s · su zona=%s · zona 2=%s'):format(tostring(in1), tostring(in2),
            tostring(m.zone and m.zone.id), tostring(z2.state)))
end

function cases.ganchos_lluvia()
    local level, es, m = build(miniData())
    BossZones.newController(level, es)
    local pa = PlayerAdventure:new(8 * T, 11 * T)
    level.players = { pa }
    level.helpRain = { zone = 1, food = 3, lives = 2 }
    run(level, es, pa, 60)
    local z = level.bossZones[1]
    local food, lives = 0, 0
    for _, e in ipairs(es) do
        if e.alive and e.state ~= 'reserve' and e.x >= z.x0 and e.x <= z.x1 then
            if e.def.name == 'apple' then food = food + 1 elseif e.def.name == 'extralife' then lives = lives + 1 end
        end
    end
    check('ganchos_lluvia', food == 3 and lives == 2 and level.helpRain == nil,
        ('manzanas %d · vidas %d · pedido consumido=%s'):format(food, lives, tostring(level.helpRain == nil)))
end

-- ── El nivel real ──────────────────────────────────────────────────────────────
local json = require 'libs/json'
local LEVEL = 'assets/levels/ruta_del_espejo.json'
local function realLevel() return build(json.decode(love.filesystem.read(LEVEL))) end

function cases.arena2()
    local level, es, m = realLevel()
    local z2
    for _, z in ipairs(level.bossZones) do if z.id == 2 then z2 = z end end
    check('arena2', z2 ~= nil and z2.col == 92 and z2.row == 16 and z2.w == 18 and z2.h == 11,
        'zona 2: ' .. (z2 and ('col %d fila %d %dx%d'):format(z2.col, z2.row, z2.w, z2.h) or 'no hay'))
    local glass = true
    for c = 92, 109 do for r = 26, 28 do if level:getDef(c, r).name ~= 'glass' then glass = false end end end
    check('arena2', glass, 'suelo de cristal en las filas 26-28')
    local old = true
    for c = 92, 109 do if level:getDef(c, 13).collision ~= 'solid' then old = false end end
    check('arena2', old, 'el suelo de la zona 1 sigue entero (solo lo rompe el giro)')
    check('arena2', m and tonumber(m.props.zone2) == 2, 'el Espejo: zone2 = ' .. tostring(m and m.props.zone2))
    -- (el suelo de la cámara: fuera de las zonas no se ve por debajo de la fila 15, como antes; dentro de la 2, sí)
    local maxY = level:viewMaxY()
    local _, zy = BossZones.cameraTarget(level, 100 * T, 20 * T)
    check('arena2', maxY == 15 * T - WINDOW_H and zy and zy > maxY,
        ('cámara: tope fuera %s (fila 15 = %d) · en la zona 2 %s'):format(tostring(maxY), 15 * T - WINDOW_H, tostring(zy)))
end

-- La pelea de la fase 1 ya empezada en el nivel real, el jugador de pie en la columna `col` de la arena
local function fight1(col)
    local level, es, m = realLevel()
    local ctl = BossZones.newController(level, es)
    local pa = PlayerAdventure:new(((col or 96) - 0.5) * T, 12 * T)
    level.players = { pa }
    for _ = 1, 40 do pa:update(DT, level) end
    m.zone.state, m.zone.fought = 'fight', true
    m:startFight(1)
    return level, es, m, pa, ctl
end
local AUTO_RAIN = true                  -- (las recompensas de la falsa victoria se recogen solas: el Espejo las espera)
local function stepC(level, es, pa, ctl, evs)
    if AUTO_RAIN then for _, e in ipairs(level.helpRainItems or {}) do e.alive = false end end
    step(level, es, pa)
    for _, ev in ipairs(ctl:update(DT)) do evs[#evs + 1] = { type = ev.type, zone = ev.zone, fake = ev.fake } end
end
local function runUntil(level, es, pa, ctl, evs, maxS, cond)
    for i = 1, math.floor(maxS * 60) do
        stepC(level, es, pa, ctl, evs)
        if cond(i) then return true end
    end
    return false
end
local function kill(m) m.hp, m.inv = 1, 0; m:damage(1, 'stomp') end
local function countEv(evs, ty, fake)
    local n = 0
    for _, ev in ipairs(evs) do if ev.type == ty and (fake == nil or (ev.fake == true) == fake) then n = n + 1 end end
    return n
end
local function inZone(z, x, y) return x >= z.x0 and x <= z.x1 and y >= z.y0 and y <= z.y1 end
local function zoneById(level, id) for _, z in ipairs(level.bossZones) do if z.id == id then return z end end end

function cases.falsa()
    local level, es, m, pa, ctl = fight1()
    kill(m)
    local evs = {}
    stepC(level, es, pa, ctl, evs)
    -- (su muerte de SIEMPRE — el usuario, 2026-12-22 —: explosiones y luego cae fuera de la pantalla; la música de la
    --  pelea sigue, sin cartel aún)
    check('falsa', m.state == 'fake_down' and m.alive and not m:isDying() and countEv(evs, 'boss_clear') == 0
        and not level.helpRain and BossZones.music(level) == 'mirror_boss',
        ('estado %s · vivo %s · muriendo %s · boss_clear ×%d · lluvia %s · música %s'):format(m.state, tostring(m.alive),
            tostring(m:isDying()), countEv(evs, 'boss_clear'), tostring(level.helpRain ~= nil), tostring(BossZones.music(level))))
    local y0, low, rain = m.y, m.y, nil
    local ok = runUntil(level, es, pa, ctl, evs, 8, function()
        low = math.max(low, m.y); rain = rain or level.helpRain; return m.state == 'fake_gone' end)
    check('falsa', ok and low > y0 + WINDOW_H, ('cae fuera de la pantalla como siempre: %s (bajó %d px)'):format(tostring(ok), low - y0))
    check('falsa', countEv(evs, 'boss_clear', true) == 1 and m.zone.state == 'fight',
        ('al irse, boss_clear falso ×%d · zona 1 %s'):format(countEv(evs, 'boss_clear', true), m.zone.state))
    check('falsa', rain and rain.zone == 1 and (rain.food or 0) > 0 and (rain.lives or 0) > 0,
        'lluvia pedida: ' .. (rain and ('zona %s, comida %s, vidas %s'):format(rain.zone, rain.food, rain.lives) or 'no'))
    check('falsa', BossZones.music(level) == nil and BossZones.shownFight(level) == nil,
        ('falsa victoria: música %s (nil = la del nivel) · barra del jefe %s'):format(tostring(BossZones.music(level)),
            tostring(BossZones.shownFight(level) ~= nil)))
end

-- Vuelve a salir del suelo (el salto de su entrada) en su sitio; desde ahí suena la intro de la fase 2
function cases.vuelve()
    local level, es, m, pa, ctl = fight1()
    kill(m)
    local evs = {}
    local ok = runUntil(level, es, pa, ctl, evs, 12, function() return m.state == 'rise' end)
    local mus = BossZones.music(level)
    local up = runUntil(level, es, pa, ctl, evs, 4, function() return m.state == 'twist' end)
    local hy = m:introLandY()
    check('vuelve', ok and mus == 'mirror_boss_2' and m.riseAt ~= nil,
        ('sale: %s · música %s · riseAt %s'):format(tostring(ok), tostring(mus), tostring(m.riseAt)))
    check('vuelve', up and math.abs(m.x - m.home.x) < 1 and math.abs(m.y - hy) < 2 and m.body.onGround,
        ('de pie en su sitio al girarse: %s (x %d/%d, y %d/%d, suelo %s)'):format(tostring(up), m.x, m.home.x, m.y, hy,
            tostring(m.body.onGround)))
end

-- La zona 2 empieza (¡JEFE!) justo al acabar la intro de su música: INTRO s desde que vuelve a salir
function cases.sincro()
    local level, es, m, pa, ctl = fight1()
    kill(m)
    local evs = {}
    local z2 = zoneById(level, 2)
    runUntil(level, es, pa, ctl, evs, 12, function() return m.state == 'rise' end)
    local t0, landed = m.clock, nil
    local ok = runUntil(level, es, pa, ctl, evs, 12, function()
        if not landed and m.state == 'fall2' and inZone(z2, m.x, m.y) and m.body.onGround then landed = m.clock - t0 end
        return z2.state == 'fight' end)
    local dt = m.clock - t0
    check('sincro', ok and math.abs(dt - m.P2.INTRO) <= 1.5 / 60 and countEv(evs, 'boss_start') == 1,
        ('¡JEFE! a %.3f s de salir (intro %.3f s) · boss_start ×%d'):format(dt, m.P2.INTRO, countEv(evs, 'boss_start')))
    -- (lo que manda es la música: ya estaba de pie en la arena de cristal antes de acabar la intro)
    check('sincro', landed and landed < m.P2.INTRO - 0.2, ('de pie en la zona 2 a %s s de salir (margen ≥ 0,2 s)'):format(
        landed and ('%.2f'):format(landed) or 'nunca'))
end

function cases.falsa_pound()
    local level, es, m, pa = fight1()
    m.hp, m.inv = 1, 0
    m:pound(pa)
    check('falsa_pound', m.state == 'fake_down' and m.alive, ('rematado con ground pound: estado %s'):format(m.state))
end

function cases.falsa_inmune()
    local level, es, m, pa, ctl = fight1()
    kill(m)
    local evs = {}
    local hp, st = m.hp, m.state
    m:stomp(); m:pound(pa)
    pa.x, pa.y, pa.vy = m.x, m.y - 90, 300                   -- (le cae encima)
    stepC(level, es, pa, ctl, evs)
    check('falsa_inmune', st == 'fake_down' and m.hp == hp and m.state == 'fake_down' and m.alive,
        ('muriendo: estado %s → %s · vida %s → %s'):format(st, m.state, tostring(hp), tostring(m.hp)))
end

function cases.giro()
    local level, es, m, pa, ctl = fight1()
    kill(m)
    local evs, seen = {}, {}
    local ok = runUntil(level, es, pa, ctl, evs, 16, function() seen[m.state] = true; return m.state == 'break' end)
    check('giro', ok and seen.fake_fall and seen.fake_gone and seen.rise and seen.twist,
        ('llega a break=%s · cae=%s · se fue=%s · sale=%s · giro=%s'):format(tostring(ok), tostring(seen.fake_fall),
            tostring(seen.fake_gone), tostring(seen.rise), tostring(seen.twist)))
end

local function floorGone(level)
    for c = 92, 109 do for r = 13, 15 do if level:getDef(c, r).collision ~= 'none' then return false end end end
    return true
end

function cases.suelo()
    local level, es, m, pa, ctl = fight1()
    kill(m)
    local evs = {}
    local ok = runUntil(level, es, pa, ctl, evs, 22, function() return floorGone(level) end)
    local sets = 0
    for _, b in ipairs(level.brokenQueue or {}) do if b[4] == 'set' and b[2] >= 13 and b[2] <= 15 then sets = sets + 1 end end
    check('suelo', ok and sets == 18 * 3, ('suelo roto=%s · cambios set=%d (18×3)'):format(tostring(ok), sets))
end

function cases.caida()
    local level, es, m, pa, ctl = fight1()
    kill(m)
    local evs = {}
    local z1, z2 = zoneById(level, 1), zoneById(level, 2)
    local ok = runUntil(level, es, pa, ctl, evs, 26, function() return z2.state == 'fight' end)
    check('caida', ok and inZone(z2, pa.x, pa.y) and inZone(z2, m.x, m.y),
        ('zona 2 en pelea=%s · jugador dentro=%s · Espejo dentro=%s'):format(tostring(ok), tostring(inZone(z2, pa.x, pa.y)),
            tostring(inZone(z2, m.x, m.y))))
    check('caida', z1.state == 'cleared' and countEv(evs, 'boss_clear') == 1 and countEv(evs, 'boss_start') == 1,
        ('zona 1 %s · boss_clear ×%d (solo el falso) · boss_start ×%d'):format(z1.state, countEv(evs, 'boss_clear'),
            countEv(evs, 'boss_start')))
    check('caida', m.p2 == true and m.zone == z2 and m.hpMax == 10 and m.hp == 10 and m.state == 'fight',
        ('p2=%s · su zona=%s · vida %s/%s · estado %s'):format(tostring(m.p2), tostring(m.zone and m.zone.id),
            tostring(m.hp), tostring(m.hpMax), m.state))
    check('caida', level.eventCheckpointNow == 2, 'punto de control: ' .. tostring(level.eventCheckpointNow))
end

-- Rematado subido a una plataforma de la zona 1 (se sube a ellas): también baja a la arena de cristal
function cases.caida_plataforma()
    local level, es, m, pa, ctl = fight1()
    local b = m.body
    b.x, b.y, b.vx, b.vy, b.onGround = (96 - 0.5) * T, 8 * T, 0, 0, false
    m.x, m.y = b.x, b.y
    kill(m)
    local evs = {}
    local z2 = zoneById(level, 2)
    local ok = runUntil(level, es, pa, ctl, evs, 26, function() return z2.state == 'fight' end) and inZone(z2, m.x, m.y)
    check('caida_plataforma', ok, ('rematado en una plataforma: al empezar la zona 2 él ya está dentro=%s (%d, %d)'):format(
        tostring(ok), m.x, m.y))
end

function cases.caida_muerte()
    local level, es, m, pa, ctl = fight1()
    kill(m)
    local evs = {}
    local z1, z2 = zoneById(level, 1), zoneById(level, 2)
    runUntil(level, es, pa, ctl, evs, 16, function() return m.state == 'twist' end)
    local x, y = BossZones.respawnPoint(level, pa)
    x, y = x or pa.spawnX, y or pa.spawnY
    check('caida_muerte', inZone(z1, x, y), ('en el giro reaparece en la zona 1: %d, %d'):format(x, y))
    runUntil(level, es, pa, ctl, evs, 8, function() return floorGone(level) end)
    x, y = BossZones.respawnPoint(level, pa)
    x, y = x or pa.spawnX, y or pa.spawnY
    check('caida_muerte', inZone(z2, x, y), ('roto el suelo reaparece en la zona 2: %d, %d'):format(x, y))
end

function cases.derrota()
    local level, es, m, pa, ctl = fight1()
    kill(m)
    local evs = {}
    local z2 = zoneById(level, 2)
    local early = false
    runUntil(level, es, pa, ctl, evs, 26, function() if m:shardDrop() then early = true end; return z2.state == 'fight' end)
    check('derrota', not early, 'sin fragmento en la falsa victoria ni en la caída')
    kill(m)
    local ok = runUntil(level, es, pa, ctl, evs, 12, function() return m.alive == false end)
    check('derrota', ok and m:shardDrop() and z2.state == 'cleared' and countEv(evs, 'boss_clear', false) == 1,
        ('muere=%s · fragmento=%s · zona 2 %s · boss_clear de verdad ×%d'):format(tostring(ok), tostring(m:shardDrop()),
            z2.state, countEv(evs, 'boss_clear', false)))
end

-- La fase 2 ya empezada (por el camino de verdad: falsa derrota, giro y caída)
local function fight2()
    local level, es, m, pa, ctl = fight1()
    kill(m)
    local evs = {}
    local z2 = zoneById(level, 2)
    runUntil(level, es, pa, ctl, evs, 26, function() return z2.state == 'fight' end)
    return level, es, m, pa, ctl, evs
end
local function still(m)                                  -- (quieto y sin ráfagas: KO largo, reloj de ráfaga parado)
    m.state, m.deadTimer, m.koDur = 'ko', 0, 99
    m.volleyT = -999
    m.body.vx = 0
end
local function inOrbit(m)
    local n = 0
    for _, sh in ipairs(m.shards or {}) do if sh.st == 'orbit' or sh.st == 'aim' then n = n + 1 end end
    return n
end
local function angleOf(m, x, y) return math.atan2(y - m.y, x - m.x) end
local function wrap(a) while a > math.pi do a = a - 2 * math.pi end; while a < -math.pi do a = a + 2 * math.pi end; return a end
-- el fragmento de la órbita más cerca del ángulo `a`
local function shardAt(m, a)
    local best, bd
    for _, sh in ipairs(m.shards) do
        if sh.st == 'orbit' then
            local d = math.abs(wrap(angleOf(m, sh.x, sh.y) - a))
            if not bd or d < bd then best, bd = sh, d end
        end
    end
    return best, bd
end
-- coloca la órbita con un fragmento justo encima (-π/2)
local function shardOnTop(m)
    local P2 = m.P2
    m.orbitA = -math.pi / 2
    m.orbitSpd = 0
    m:updateShards(0, m.levelRef)
end
local function dropOnHead(level, es, pa, ctl, evs, m)
    pa.invT = 0
    pa.x, pa.y, pa.vx, pa.vy = m.x, m.y - m.P2.ORBIT_R - 70, 0, 200
    for _ = 1, 40 do
        stepC(level, es, pa, ctl, evs)
        if pa.vy < 0 then break end                      -- (rebotó)
    end
end

function cases.orbita()
    local level, es, m, pa, ctl, evs = fight2()
    local R = m.P2.ORBIT_R
    local ok, n = true, 0
    local angs = {}
    for i, sh in ipairs(m.shards or {}) do
        n = n + 1
        if sh.st ~= 'orbit' then ok = false end
        local d = math.sqrt((sh.x - m.x) ^ 2 + (sh.y - m.y) ^ 2)
        if math.abs(d - R) > 3 then ok = false end
        angs[i] = angleOf(m, sh.x, sh.y)
    end
    local spaced = n == 8
    for i = 2, n do if math.abs(math.abs(wrap(angs[i] - angs[i - 1])) - math.pi / 4) > 0.03 then spaced = false end end
    local a0 = m.orbitA
    still(m)
    for _ = 1, 30 do stepC(level, es, pa, ctl, evs) end
    check('orbita', ok and spaced and m.orbitA ~= a0, ('%d fragmentos en órbita=%s · a 45°=%s · gira=%s'):format(n,
        tostring(ok), tostring(spaced), tostring(m.orbitA ~= a0)))
end

function cases.escudo()
    local level, es, m, pa, ctl, evs = fight2()
    still(m)
    shardOnTop(m)
    local hp0, php0 = m.hp, pa.hp
    dropOnHead(level, es, pa, ctl, evs, m)
    -- (el usuario, 2026-12-22: el escudo solo hace REBOTAR — la arena es pequeña, si dolía era casi imposible —)
    check('escudo', m.hp == hp0 and pa.hp == php0 and pa.vy < 0, ('con un fragmento encima: jefe %d → %d · jugador %d → %d · rebota=%s'):format(
        hp0, m.hp, php0, pa.hp, tostring(pa.vy < 0)))
    -- de lado: tampoco duele, sale despedido hacia fuera
    still(m); m.orbitA, m.orbitSpd = 0, 0; m:updateShards(0, level)
    pa.invT, pa.stunT = 0, 0
    local sh = shardAt(m, 0)
    pa.x, pa.y, pa.vx, pa.vy = sh.x + 10, sh.y, 0, 0
    local php1 = pa.hp
    stepC(level, es, pa, ctl, evs)
    check('escudo', pa.hp == php1 and pa.vx > 0, ('de lado: jugador %d → %d · despedido hacia fuera=%s'):format(
        php1, pa.hp, tostring(pa.vx > 0)))
end

-- Un fragmento VOLANDO sí quita 1
function cases.vuela_duele()
    local level, es, m, pa, ctl, evs = fight2()
    still(m)
    pa.invT = 0
    local sh = m.shards[1]
    sh.st, sh.t, sh.x, sh.y, sh.vx, sh.vy = 'fly', 0, pa.x - 40, pa.y, 900, 0
    local php0 = pa.hp
    for _ = 1, 6 do stepC(level, es, pa, ctl, evs) end
    check('vuela_duele', pa.hp == php0 - 1, ('fragmento volando: jugador %d → %d'):format(php0, pa.hp))
end

function cases.hueco()
    local level, es, m, pa, ctl, evs = fight2()
    still(m)
    shardOnTop(m)
    local top = shardAt(m, -math.pi / 2)
    top.st, top.x, top.y = 'stuck', m.zone.x0 + 40, m.zone.y1 - 20
    m.koDur, m.state = 0, 'fight'                        -- (de pie: un pisotón normal)
    still(m); m.state = 'recover'; m.deadTimer = 0
    local hp0 = m.hp
    dropOnHead(level, es, pa, ctl, evs, m)
    check('hueco', m.hp == hp0 - 1 or m.hp == hp0 - 2, ('sin el fragmento de arriba: jefe %d → %d'):format(hp0, m.hp))
end

function cases.disparo()
    local level, es, m, pa, ctl, evs = fight2()
    pa.x, pa.y = m.zone.x0 + 3 * T, m.zone.y1 - 40
    m.volleyT = 999
    local fired, stuck, aimed = {}, 0, false
    for _ = 1, 60 * 4 do
        stepC(level, es, pa, ctl, evs)
        for i, sh in ipairs(m.shards) do
            if sh.st == 'aim' then aimed = true end
            if sh.st == 'fly' then fired[i] = true end
        end
    end
    local nf = 0
    for i in pairs(fired) do
        nf = nf + 1
        if m.shards[i].st == 'stuck' then stuck = stuck + 1 end
    end
    check('disparo', aimed and nf >= 1 and stuck == nf and inOrbit(m) == 8 - nf,
        ('apuntan=%s · disparados %d · clavados %d · en órbita %d'):format(tostring(aimed), nf, stuck, inOrbit(m)))
end

function cases.recall()
    local level, es, m, pa, ctl, evs = fight2()
    still(m)
    -- dos fragmentos clavados, uno justo donde está el jugador
    pa.x, pa.y = m.zone.x0 + 3 * T, m.zone.y1 - 40
    pa.invT = 0
    local a, b = m.shards[1], m.shards[2]
    a.st, a.x, a.y = 'stuck', pa.x, pa.y
    b.st, b.x, b.y = 'stuck', m.zone.x1 - 2 * T, m.zone.y1 - 30
    local php = pa.hp
    m:recallShards()
    local back = false
    for _ = 1, 60 * 2 do
        stepC(level, es, pa, ctl, evs)
        if inOrbit(m) == 8 then back = true; break end
    end
    check('recall', back and pa.hp == php, ('vuelven todos=%s · el jugador %d → %d'):format(tostring(back), php, pa.hp))
    -- y tras un golpe de verdad, llama a los suyos
    a.st, a.x, a.y = 'stuck', pa.x, pa.y
    m.state, m.inv = 'recover', 0
    m:damage(1, 'stomp')
    check('recall', a.st == 'back', 'golpeado: los clavados vuelven (' .. tostring(a.st) .. ')')
end

function cases.recall_siempre()
    local level, es, m, pa, ctl, evs = fight2()
    still(m)
    local a, b = m.shards[1], m.shards[2]
    a.st, a.x, a.y = 'stuck', m.zone.x0 - 3 * T, m.zone.y0 + 2 * T          -- (dentro de la pared)
    b.st, b.x, b.y = 'stuck', m.zone.x1 + 20 * T, m.zone.y1 + 10 * T        -- (fuera de la zona)
    m:recallShards()
    local back = false
    for _ = 1, 60 * 2 do stepC(level, es, pa, ctl, evs); if inOrbit(m) == 8 then back = true; break end end
    check('recall_siempre', back, 'desde una pared y desde fuera de la zona: en órbita en ≤ 2 s = ' .. tostring(back))
    -- solos: RECALL_AFTER s tras la última ráfaga sin golpes
    a.st, a.x, a.y = 'stuck', m.zone.x0 + 2 * T, m.zone.y1 - 30
    m.lastVolleyT = m.clock
    local t0 = m.clock
    local alone = false
    for _ = 1, 60 * (m.P2.RECALL_AFTER + 2) do
        stepC(level, es, pa, ctl, evs)
        if a.st ~= 'stuck' then alone = true; break end
    end
    check('recall_siempre', alone and m.clock - t0 >= m.P2.RECALL_AFTER - 0.1,
        ('sin golpes vuelven solos a los %.1f s (RECALL_AFTER %s)'):format(m.clock - t0, tostring(m.P2.RECALL_AFTER)))
end

-- LOOK=1: los momentos de la fase 2, cada uno una pantalla de la arena (de izquierda a derecha)
function cases.aspecto()
    if not os.getenv('LOOK') then print('aspecto         (sin LOOK=1: no se dibuja)'); return end
    for _, d in pairs(require('src/world/entities/base/EntityTypes').byName) do
        if d.class and d.class.loadAssets then pcall(d.class.loadAssets) end
    end
    local shots = {}
    local function shot(level, es, m, pa, label)
        local z = m.zone
        local cx = math.floor((z.x0 + z.x1) / 2 - WINDOW_W / 2)
        local cy = math.floor(math.max(0, math.min(level.heightPx - WINDOW_H, (z.y0 + z.y1) / 2 - WINDOW_H / 2)))
        local cv = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
        love.graphics.setCanvas(cv)
        love.graphics.clear(0.05, 0.06, 0.12, 1)
        level:render(cx, cy)
        if level.renderFoliageBack then level:renderFoliageBack(cx, cy) end
        for _, e in ipairs(es) do if e.alive and e.render then e:render(cx, cy) end end
        pa:render(cx, cy)
        if level.renderFoliage then level:renderFoliage(cx, cy) end           -- (la capa Delante: el fuego de la arena de cristal)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.print(label, 10, 10)
        love.graphics.setCanvas()
        shots[#shots + 1] = cv
    end
    local level, es, m, pa, ctl = fight1(95)
    kill(m)
    local evs = {}
    runUntil(level, es, pa, ctl, evs, 8, function() return m.state == 'fake_fall' and m.deadTimer > 0.4 end)
    shot(level, es, m, pa, 'muerte de siempre')
    runUntil(level, es, pa, ctl, evs, 8, function() return m.state == 'fake_gone' and m.deadTimer > 1.2 end)
    shot(level, es, m, pa, 'falsa victoria')
    runUntil(level, es, pa, ctl, evs, 6, function() return m.state == 'rise' and m.deadTimer > 0.75 end)
    shot(level, es, m, pa, 'vuelve a salir')
    runUntil(level, es, pa, ctl, evs, 9, function() return m.state == 'twist' and m.deadTimer > 0.8 end)
    shot(level, es, m, pa, 'giro')
    local z2 = zoneById(level, 2)
    runUntil(level, es, pa, ctl, evs, 26, function() return z2.state == 'fight' end)
    still(m)
    for _ = 1, 20 do stepC(level, es, pa, ctl, evs) end
    m.shards[3].st, m.shards[3].x, m.shards[3].y = 'stuck', z2.x0 + 4 * T, z2.y1 - 20
    shot(level, es, m, pa, 'fase 2: orbita con un hueco')
    m.state, m.volleyT = 'fight', 999
    runUntil(level, es, pa, ctl, evs, 3, function()
        for _, sh in ipairs(m.shards) do if sh.st == 'aim' and sh.t > 0.6 then return true end end
        return false end)
    shot(level, es, m, pa, 'apunta (aviso)')
    runUntil(level, es, pa, ctl, evs, 3, function()
        for _, sh in ipairs(m.shards) do if sh.st == 'fly' then return true end end
        return false end)
    for _ = 1, 6 do stepC(level, es, pa, ctl, evs) end
    shot(level, es, m, pa, 'rafaga')
    m:recallShards()
    runUntil(level, es, pa, ctl, evs, 3, function()
        for _, sh in ipairs(m.shards) do if sh.st ~= 'orbit' then return false end end
        return true end)
    m.hallT, m.volleyT = 999, -99
    runUntil(level, es, pa, ctl, evs, 2, function() return m.hall ~= nil and m.hall.t > 0.4 end)
    shot(level, es, m, pa, 'sala de los espejos: se encienden')
    runUntil(level, es, pa, ctl, evs, 3, function() return m.hall ~= nil and #m.hall.refl == 3 and m.hall.t > 2 end)
    shot(level, es, m, pa, 'sala de los espejos: reflejos')
    kill(m)
    runUntil(level, es, pa, ctl, evs, 6, function() return m.state == 'dying_fall' and m.deadTimer > 0.3 end)
    shot(level, es, m, pa, 'derrota')
    local W, H = WINDOW_W / 2, WINDOW_H / 2
    local out = love.graphics.newCanvas(W * #shots, H)
    love.graphics.setCanvas(out)
    for i, cv in ipairs(shots) do love.graphics.draw(cv, (i - 1) * W, 0, 0, 0.5, 0.5) end
    love.graphics.setCanvas()
    out:newImageData():encode('png', 'mirror2_aspecto.png')
    print('guardado ' .. love.filesystem.getSaveDirectory() .. '/mirror2_aspecto.png')
end

-- Reintentar tras caer a la fase 2 (eventCheckpoint 2): empieza YA en la arena de cristal
function cases.reintento()
    local level, es, m = realLevel()
    level.eventCheckpoint = 2
    local ctl = BossZones.newController(level, es)
    local pa = PlayerAdventure:new((level.playerStart[1] - 0.5) * T, (level.playerStart[2] - 0.5) * T)
    level.players = { pa }
    local evs = {}
    local z1, z2 = zoneById(level, 1), zoneById(level, 2)
    local ok = runUntil(level, es, pa, ctl, evs, 1, function() return z2.state == 'fight' end)
    check('reintento', ok and z1.state == 'cleared' and floorGone(level),
        ('zona 2 en pelea en 1 s=%s · zona 1 %s · suelo roto=%s'):format(tostring(ok), z1.state, tostring(floorGone(level))))
    check('reintento', inZone(z2, pa.x, pa.y) and inZone(z2, m.x, m.y),
        ('jugador en la zona 2=%s · Espejo en la zona 2=%s'):format(tostring(inZone(z2, pa.x, pa.y)), tostring(inZone(z2, m.x, m.y))))
    check('reintento', m.p2 == true and m.hpMax == 10 and m.zone == z2 and countEv(evs, 'boss_clear') == 0
        and countEv(evs, 'boss_intro') == 0,
        ('p2=%s · vida %s · su zona %s · boss_clear ×%d · entrada ×%d'):format(tostring(m.p2), tostring(m.hpMax),
            tostring(m.zone and m.zone.id), countEv(evs, 'boss_clear'), countEv(evs, 'boss_intro')))
    local laughed = runUntil(level, es, pa, ctl, evs, 2, function() return m.state == 'laugh' end)
    check('reintento', laughed and level.eventCheckpointNow == 2,
        ('abre riéndose=%s · punto de control %s'):format(tostring(laughed), tostring(level.eventCheckpointNow)))
end

-- Los muros de la zona 1 siguen cerrados toda la fase 2 (si no, desde una plataforma se iba a la meta sin la fase 2);
-- se abren con la derrota de verdad
local function wallsOf(es, zone)
    local out = {}
    for _, e in ipairs(es) do if e.def.name == 'bosswall' and e.zoneRef == zone then out[#out + 1] = e end end
    return out
end
function cases.muros()
    local level, es, m, pa, ctl = fight1()
    local z1, z2 = zoneById(level, 1), zoneById(level, 2)
    kill(m)
    local evs = {}
    runUntil(level, es, pa, ctl, evs, 26, function() return z2.state == 'fight' end)
    runUntil(level, es, pa, ctl, evs, 2, function() return false end)
    local w1 = wallsOf(es, z1)
    local shut = #w1 == 2
    for _, w in ipairs(w1) do if w.state ~= 'solid' then shut = false end end
    check('muros', z1.state == 'cleared' and shut, ('en la fase 2: zona 1 %s · sus %d muros cerrados=%s'):format(
        z1.state, #w1, tostring(shut)))
    kill(m)
    local open = runUntil(level, es, pa, ctl, evs, 12, function()
        for _, w in ipairs(w1) do if w.state == 'solid' then return false end end
        return true
    end)
    check('muros', open, 'con la derrota de verdad se abren: ' .. tostring(open))
end

-- La salida de la arena de cristal (en el juego libre se acaba en la meta): un pasillo a su derecha (filas 24-25) que
-- cierra un muro de la zona 2 mientras se pelea, y un pozo con repisas cada 2 filas hasta el camino de la meta (fila 13)
function cases.salida()
    local level, es, m, pa, ctl, evs = fight2()
    local z2 = zoneById(level, 2)
    runUntil(level, es, pa, ctl, evs, 0.5, function() return false end)
    local w2 = wallsOf(es, z2)
    local closes = #w2 == 1 and w2[1].c0 == 110 and w2[1].r0 == 24 and w2[1].r1 == 25 and w2[1].state ~= 'hidden'
    check('salida', closes, ('muro de la zona 2: %d · cerrando=%s'):format(#w2, tostring(closes)))
    local air = true
    for c = 110, 112 do for r = 24, 25 do if level:getDef(c, r).collision ~= 'none' then air = false end end end
    local ledges, rows = 0, {}
    for r = 14, 25 do
        for c = 113, 117 do
            local col = level:getDef(c, r).collision
            if col == 'oneway' then rows[r] = true end
            if col == 'solid' then air = false end
        end
    end
    local prev, maxRise = 26, 0
    for r = 25, 14, -1 do if rows[r] then maxRise = math.max(maxRise, prev - r); prev = r; ledges = ledges + 1 end end
    maxRise = math.max(maxRise, prev - 14)
    check('salida', air and ledges >= 5 and maxRise <= 2, ('pasillo y pozo libres=%s · repisas %d · subida máxima %d filas'):format(
        tostring(air), ledges, maxRise))
    -- (la cámara baja con quien está en el pozo; en el camino, el encuadre de siempre)
    local y = 25 * T - T / 2
    local camY = math.min(level:viewMaxY(y), y - WINDOW_H / 2)
    local walk = level:viewMaxY(12.5 * T)
    check('salida', camY + WINDOW_H >= y + T and walk == 15 * T - WINDOW_H,
        ('cámara en el fondo del pozo: ve al jugador=%s · en el camino tope %d (fila 15 = %d)'):format(
            tostring(camY + WINDOW_H >= y + T), walk, 15 * T - WINDOW_H))
end

-- Las plataformas de la arena de cristal: desde el suelo, justo debajo, salto + doble salto en lo alto → de pie encima
-- (el usuario, 2026-12-22: con las de cristal macizo casi nunca se llegaba: ahora son traspasables)
function cases.plataformas()
    local level = realLevel()
    local okAll, msg = true, {}
    for _, c in ipairs({ 96, 105 }) do
        clearInput()
        local pa = PlayerAdventure:new(c * T, 25 * T - 40)
        level.players = { pa }
        for _ = 1, 40 do pa:update(DT, level) end
        local st = stub.state
        st.jump, st.jump_pressed = true, true
        local second, on = false, false
        for _ = 1, 150 do
            if not second and not pa.onGround and pa.vy >= 0 then st.jump_pressed, second = true, true end
            pa:update(DT, level)
            local o = pa:getOuterBounds()
            if second and pa.onGround and math.abs(o.y + o.h - 22 * T) < 6 then on = true; break end
        end
        clearInput()
        okAll = okAll and on
        msg[#msg + 1] = ('col %d: %s'):format(c, on and 'encima' or 'no llega')
    end
    check('plataformas', okAll, table.concat(msg, ' · '))
end

-- La arena de la fase 1 se rompe ENTERA (suelo y plataformas): nadie se queda arriba ni reaparece ahí
function cases.sin_plataformas()
    local level, es, m, pa, ctl = fight1()
    kill(m)
    local evs = {}
    runUntil(level, es, pa, ctl, evs, 22, function() return floorGone(level) end)
    local z1, left = zoneById(level, 1), 0
    for c = z1.col, z1.col + z1.w - 1 do
        for r = z1.row, 15 do if level:getDef(c, r).collision ~= 'none' then left = left + 1 end end
    end
    check('sin_plataformas', floorGone(level) and left == 0, ('suelo roto=%s · casillas que quedan en la zona 1: %d'):format(
        tostring(floorGone(level)), left))
end

-- Vuelve cuando se han recogido TODAS las recompensas de la falsa victoria (no antes)
function cases.recompensas()
    local level, es, m, pa, ctl = fight1()
    AUTO_RAIN = false
    kill(m)
    local evs = {}
    runUntil(level, es, pa, ctl, evs, 8, function() return m.state == 'fake_gone' end)
    runUntil(level, es, pa, ctl, evs, m.P2.FAKE_GONE + 3, function() return m.state ~= 'fake_gone' end)
    local items = level.helpRainItems or {}
    local alive = 0
    for _, e in ipairs(items) do if e.alive then alive = alive + 1 end end
    local waited = m.state == 'fake_gone'
    for _, e in ipairs(items) do e.alive = false end         -- (las recoge)
    local rose = runUntil(level, es, pa, ctl, evs, 0.5, function() return m.state == 'rise' end)
    AUTO_RAIN = true
    check('recompensas', #items == 4 and alive == 4 and waited and rose,
        ('recompensas %d (sin recoger %d) · espera pasados %.0f s=%s · al recogerlas vuelve=%s'):format(#items, alive,
            m.P2.FAKE_GONE + 3, tostring(waited), tostring(rose)))
end

-- En la fase 2 sus plataformas (y su cristal) son las de la arena de cristal, no las de arriba
function cases.plataformas2()
    local level, es, m, pa, ctl = fight1()
    local p1 = #m:arenaPlatforms(level)                     -- (en la fase 1 las usa: saltos y ataques desde ellas)
    m:glass(level)
    kill(m)
    local evs = {}
    local z2 = zoneById(level, 2)
    runUntil(level, es, pa, ctl, evs, 26, function() return z2.state == 'fight' end)
    local plats, inside = m:arenaPlatforms(level), true
    for _, p in ipairs(plats) do if p.top < z2.y0 or p.top > z2.y1 then inside = false end end
    check('plataformas2', p1 > 2 and #plats == 2 and inside and m:glass(level) == nil, ('fase 1: %d · fase 2: %d, todas en la zona 2=%s · cristal de la zona 1=%s'):format(p1, #plats, tostring(inside), tostring(m:glass(level) ~= nil)))
end

-- Un fragmento que sale de fuera de la zona no se clava en su borde al entrar
function cases.disparo_fuera()
    local level, es, m, pa, ctl, evs = fight2()
    still(m)
    local z2 = zoneById(level, 2)
    local sh = m.shards[1]
    sh.st, sh.t, sh.x, sh.y, sh.vx, sh.vy = 'fly', 0, (z2.x0 + z2.x1) / 2, z2.y0 - 100, 0, 500
    for _ = 1, 20 do stepC(level, es, pa, ctl, evs) end
    check('disparo_fuera', sh.st == 'fly' and sh.y > z2.y0 + 40, ('entra volando: %s a %d px del borde'):format(sh.st, sh.y - z2.y0))
end

-- Las ráfagas avisan: el fragmento sale de la órbita y se queda quieto AIM_T s (≥ 0,8) apuntando a un punto fijo; luego
-- vuela hacia ESE punto (aunque el jugador se mueva) y más despacio (≤ 600 px/s)
function cases.aviso()
    local level, es, m, pa, ctl, evs = fight2()
    pa.x, pa.y = m.zone.x0 + 3 * T, m.zone.y1 - 40
    m.volleyT = 999
    local sh, t0, x0, y0
    for _ = 1, 120 do
        stepC(level, es, pa, ctl, evs)
        for _, s2 in ipairs(m.shards) do if s2.st == 'aim' then sh = s2 end end
        if sh then break end
    end
    if not sh then check('aviso', false, 'no apunta'); return end
    x0, y0 = sh.x, sh.y
    local tx, ty = sh.tx, sh.ty
    pa.x = pa.x + 5 * T                                       -- (el jugador se aparta)
    local still2, n = true, 0
    while sh.st == 'aim' and n < 200 do
        stepC(level, es, pa, ctl, evs); n = n + 1
        if sh.st == 'aim' and (math.abs(sh.x - x0) > 0.5 or math.abs(sh.y - y0) > 0.5) then still2 = false end
    end
    local aimT = n / 60
    local spd = math.sqrt((sh.vx or 0) ^ 2 + (sh.vy or 0) ^ 2)
    local dirOk = tx and ((tx - x0) * sh.vx + (ty - y0) * sh.vy) / (math.max(1, math.sqrt((tx - x0) ^ 2 + (ty - y0) ^ 2)) * math.max(1, spd)) > 0.99
    check('aviso', still2 and aimT >= 0.8 and sh.st == 'fly' and spd <= 600 and dirOk,
        ('quieto apuntando=%s · %.2f s · vuela=%s a %d px/s · hacia el punto fijado=%s'):format(tostring(still2), aimT,
            tostring(sh.st == 'fly'), spd, tostring(dirOk)))
end

-- LA SALA DE LOS ESPEJOS (el ataque B): se encienden los espejos de la pared y salen 3 reflejos, uno de cada espejo,
-- dentro de la arena; cada uno copia al jugador con su propio retraso
local function hallOn(level, es, pa, ctl, evs, m)
    m.hallT = 999
    local lit = runUntil(level, es, pa, ctl, evs, 1, function() return m.hall ~= nil end)
    local out = runUntil(level, es, pa, ctl, evs, 2, function() return m.hall and #(m.hall.refl or {}) == 3 end)
    return lit and out
end
function cases.espejos()
    local level, es, m, pa, ctl, evs = fight2()
    local z2 = zoneById(level, 2)
    local on = hallOn(level, es, pa, ctl, evs, m)
    if not on then check('espejos', false, 'no empieza la sala de los espejos'); return end
    still(m)
    local refl, panels, inside = m.hall.refl, {}, true
    runUntil(level, es, pa, ctl, evs, 1, function() return false end)          -- (bajan de su espejo)
    for _, r in ipairs(refl) do panels[r.panel] = true; if not inZone(z2, r.x, r.y) then inside = false end end
    local np = 0
    for _ in pairs(panels) do np = np + 1 end
    local x0, startF = {}, {}
    for i, r in ipairs(refl) do x0[i] = r.x end
    stub.state.right = true
    for f = 1, 150 do
        if f == 40 then stub.state.right = false end
        stepC(level, es, pa, ctl, evs)
        for i, r in ipairs(refl) do if not startF[i] and math.abs(r.x - x0[i]) > 4 then startF[i] = f end end
    end
    clearInput()
    local moved, distinct = true, {}
    for i = 1, 3 do if not startF[i] then moved = false else distinct[startF[i]] = true end end
    local nd = 0
    for _ in pairs(distinct) do nd = nd + 1 end
    check('espejos', np == 3 and inside, ('reflejos de %d espejos distintos · dentro de la arena=%s'):format(np, tostring(inside)))
    check('espejos', moved and nd == 3, ('copian al jugador=%s · cada uno con su retraso (empiezan en los fotogramas %s, %s, %s)'):format(
        tostring(moved), tostring(startF[1]), tostring(startF[2]), tostring(startF[3])))
end

-- Pisar un reflejo falso: se rompe y quien lo pisó pierde 1; el de verdad no pierde nada
function cases.espejo_falso()
    local level, es, m, pa, ctl, evs = fight2()
    if not hallOn(level, es, pa, ctl, evs, m) then check('espejo_falso', false, 'no empieza'); return end
    still(m)
    runUntil(level, es, pa, ctl, evs, 1, function() return false end)
    local r = m.hall.refl[1]
    local hp0, php0 = m.hp, pa.hp
    for _, sh in ipairs(m.shards) do sh.st = 'stuck'; sh.x, sh.y = m.zone.x0 + 40, m.zone.y1 - 40 end   -- (sin escudo: como el de verdad, se le pisa por un hueco)
    pa.invT = 0
    pa.x, pa.y, pa.vx, pa.vy = r.x, r.y - 90, 0, 300
    local broke = runUntil(level, es, pa, ctl, evs, 1, function() return r.st == 'burst' end)
    check('espejo_falso', broke and pa.hp == php0 - 1 and m.hp == hp0,
        ('se rompe=%s · jugador %d → %d · el de verdad %d → %d'):format(tostring(broke), php0, pa.hp, hp0, m.hp))
end

-- Se van al golpear al de verdad, o solos a los HALL_DUR s
function cases.espejos_fin()
    local level, es, m, pa, ctl, evs = fight2()
    if not hallOn(level, es, pa, ctl, evs, m) then check('espejos_fin', false, 'no empieza'); return end
    local refl = m.hall.refl
    m.inv = 0; m:damage(1, 'stomp')
    local all = true
    for _, r in ipairs(refl) do if r.st ~= 'burst' then all = false end end
    check('espejos_fin', m.hall == nil and all, ('golpeado el de verdad: sala acabada=%s · reflejos rotos=%s'):format(
        tostring(m.hall == nil), tostring(all)))
    local level2, es2, m2, pa2, ctl2, evs2 = fight2()
    hallOn(level2, es2, pa2, ctl2, evs2, m2)
    still(m2)
    local gone = runUntil(level2, es2, pa2, ctl2, evs2, m2.P2.HALL_DUR + 1, function() return m2.hall == nil end)
    check('espejos_fin', gone, ('solos a los %d s: %s'):format(m2.P2.HALL_DUR, tostring(gone)))
end

-- Si el golpe que lo mata llega con la sala abierta, los reflejos se rompen (no desaparecen sin más)
function cases.espejos_muerte()
    local level, es, m, pa, ctl, evs = fight2()
    if not hallOn(level, es, pa, ctl, evs, m) then check('espejos_muerte', false, 'no empieza'); return end
    local refl = m.hall.refl
    m.hp, m.inv = 1, 0
    m:damage(1, 'stomp')
    local all = true
    for _, r in ipairs(refl) do if r.st ~= 'burst' then all = false end end
    check('espejos_muerte', m.hall == nil and all, ('muere: sala acabada=%s · reflejos rotos=%s'):format(
        tostring(m.hall == nil), tostring(all)))
end

-- Solo los fragmentos del de verdad dan luz; los reflejos llevan los mismos huecos en su órbita
-- Durante la sala NADIE lleva escudo (el usuario, 2026-12-22: con todos girando "marea muchísimo"): ni el de verdad
-- ni los reflejos dibujan su órbita, no rebota, y un pisotón llega al de verdad sin buscar hueco
function cases.sin_escudo()
    local level, es, m, pa, ctl, evs = fight2()
    if not hallOn(level, es, pa, ctl, evs, m) then check('sin_escudo', false, 'no empieza'); return end
    still(m)
    for _, sh in ipairs(m.shards) do sh.st = 'orbit' end
    local real, fake = m:orbitNow(), m:reflProxy(m.hall.refl[1]):orbitNow()
    local nR, nF = 0, #fake
    for _, o in ipairs(real) do if o.st == 'orbit' or o.st == 'aim' then nR = nR + 1 end end
    pa.x, pa.y = m.x, m.y - 100
    local covers = m:shieldCovers(pa)
    -- (en el sitio de un fragmento: sin rebote)
    local sx, sy = m:slotPos(1)
    pa.x, pa.y, pa.vx, pa.vy, pa.invT = sx, sy, 0, 0, 0
    local php = pa.hp
    m:shardHits(level)
    check('sin_escudo', nR == 0 and nF == 0 and not covers and pa.vx == 0 and pa.hp == php,
        ('órbita dibujada: el de verdad %d · un reflejo %d · tapa el pisotón=%s · rebote=%s'):format(nR, nF, tostring(covers),
        tostring(pa.vx ~= 0)))
end

-- Lo que delata al de verdad sin escudo: los reflejos se ven un poco transparentes (como en el cristal); él no
function cases.tenues()
    local level, es, m, pa, ctl, evs = fight2()
    if not hallOn(level, es, pa, ctl, evs, m) then check('tenues', false, 'no empieza'); return end
    m.inv = 0
    local aR, aF = m:ghostAlpha(), m:reflProxy(m.hall.refl[1]):ghostAlpha()
    check('tenues', aR == 1 and aF < 1 and aF >= 0.5, ('opacidad: el de verdad %.2f · un reflejo %.2f'):format(aR, aF))
end

-- Durante la sala el de verdad NO ataca (ni ráfagas ni ataques de arena): solo copia, como sus reflejos (si no, se
-- sabía cuál era por ser el único que atacaba)
function cases.sin_ataques()
    local level, es, m, pa, ctl, evs = fight2()
    if not hallOn(level, es, pa, ctl, evs, m) then check('sin_ataques', false, 'no empieza'); return end
    local seen, shots = {}, 0
    runUntil(level, es, pa, ctl, evs, 3, function()
        m.volleyT, m.attackT = 999, 999
        if m.hall then m.hall.t = math.min(m.hall.t, 2) end             -- (que la sala no se acabe en la prueba)
        seen[m.state] = true
        for _, sh in ipairs(m.shards) do if sh.st == 'aim' or sh.st == 'fly' then shots = shots + 1 end end
        return false end)
    local states = {}
    for k in pairs(seen) do states[#states + 1] = k end
    table.sort(states)
    check('sin_ataques', shots == 0 and #states == 1 and states[1] == 'fight',
        ('disparos %d · estados: %s'):format(shots, table.concat(states, ', ')))
end

-- RED: lo que dibuja el cliente online sale del netPack. Un Espejo "cliente" recién creado recibe cada fotograma lo
-- que viaja (x, y, estado, deadTimer + netPack) de uno del servidor en la fase 2 — ráfagas, clavados, la sala de los
-- espejos — y lo que se dibuja (orbitNow, la sala y sus reflejos, la zona) tiene que ser igual
function cases.red_p2()
    local level, es, m, pa, ctl, evs = fight2()
    local cli = Entities.create({ type = 'mirror', col = 1, row = 1, props = m.props })
    cli.levelRef, cli.zone = level, zoneById(level, 1)
    local worst, samples, bad, prev = 0, 0, {}, nil
    local function note(k) bad[k] = (bad[k] or 0) + 1 end
    local function sync()
        cli.x, cli.y, cli.state, cli.deadTimer, cli.facing, cli.frame = m.x, m.y, m.state, m.deadTimer, m.facing, m.frame
        local pk = m:netPack()
        cli:netApply(prev or pk, pk, 1)
        prev = pk
        samples = samples + 1
        if cli.p2 ~= m.p2 then note('p2') end
        if cli.zone ~= m.zone then note('zona') end
        if cli:p2Look() ~= m:p2Look() then note('aspecto') end
        local A, B = m:orbitNow(), cli:orbitNow()
        if #A ~= #B then note('n órbita') else
            for k = 1, #A do
                local a, b = A[k], B[k]
                if a.i ~= b.i or a.st ~= b.st then note('fragmento') else
                    worst = math.max(worst, math.abs(a.x - b.x), math.abs(a.y - b.y))
                    if a.st == 'aim' then
                        if math.abs((a.tx or 0) - (b.tx or 0)) > 1 or math.abs((a.ty or 0) - (b.ty or 0)) > 1 then note('aviso') end
                        if a.flash ~= b.flash then note('destello') end
                    end
                end
            end
        end
        if (m.hall == nil) ~= (cli.hall == nil) then note('sala') elseif m.hall then
            if math.abs(m.hall.t - cli.hall.t) > 0.02 then note('sala t') end
            local live = {}
            for _, r in ipairs(m.hall.refl) do if r.st == 'live' then live[#live + 1] = r end end
            local cl = {}
            for _, r in ipairs(cli.hall.refl) do if r.st == 'live' then cl[#cl + 1] = r end end
            if #live ~= #cl then note('reflejos') else
                for k = 1, #live do
                    local a, b = live[k], cl[k]
                    worst = math.max(worst, math.abs(a.x - b.x), math.abs(a.y - b.y))
                    if a.panel ~= b.panel or a.frame ~= b.frame or a.facing ~= b.facing or a.crouching ~= b.crouching then note('reflejo') end
                    local px = cli:reflProxy(b)
                    if px:ghostAlpha() ~= m:reflProxy(a):ghostAlpha() then note('tenue') end
                end
            end
        end
    end
    -- (peleando: ráfagas, clavados, vuelta)
    m.volleyT = 999
    runUntil(level, es, pa, ctl, evs, 4, function() sync(); return false end)
    -- (la sala de los espejos)
    m.hallT = 999
    runUntil(level, es, pa, ctl, evs, 4, function() sync(); return false end)
    local kinds = {}
    for k, n in pairs(bad) do kinds[#kinds + 1] = k .. '×' .. n end
    table.sort(kinds)
    check('red_p2', #kinds == 0 and worst <= 1 and samples > 200, ('%d muestras · diferencias: %s · peor distancia %.1f px'):format(
        samples, #kinds == 0 and 'ninguna' or table.concat(kinds, ', '), worst))
end

local ORDER = { 'ganchos_hp', 'ganchos_falsa', 'ganchos_evento', 'ganchos_zona2', 'ganchos_lluvia', 'arena2', 'plataformas', 'falsa', 'falsa_pound', 'falsa_inmune', 'giro', 'suelo',
                'vuelve', 'sincro', 'caida', 'caida_plataforma', 'caida_muerte', 'derrota', 'orbita', 'escudo', 'vuela_duele', 'hueco', 'disparo', 'recall', 'recall_siempre', 'sin_plataformas', 'recompensas', 'plataformas2', 'disparo_fuera', 'aviso', 'espejos', 'espejo_falso', 'espejos_fin', 'espejos_muerte', 'sin_escudo', 'tenues', 'sin_ataques', 'red_p2', 'reintento', 'muros', 'salida', 'aspecto' }
function love.load()
    local only = os.getenv('CASE')
    for _, name in ipairs(ORDER) do
        if not only or only == name then
            local ok, err = pcall(cases[name])
            if not ok then check(name, false, 'ERROR: ' .. tostring(err)) end
        end
    end
    print(fails == 0 and 'TODO OK' or (fails .. ' FALLOS'))
    love.event.quit(fails == 0 and 0 or 1)
end
