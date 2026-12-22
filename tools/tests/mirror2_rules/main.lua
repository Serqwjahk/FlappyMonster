-- tools/tests/mirror2_rules — LA FASE 2 DEL ESPEJO (docs/design/mirror-phase-2.md): los ganchos genéricos de los jefes y
-- la falsa muerte, el giro, la arena de cristal, el escudo de fragmentos y el reintento desde la fase 2.
--   ganchos_hp      un jefe con fightHp() propio toma su vida de ahí al empezar la pelea
--   ganchos_falsa   con holdsDeath() el golpe que lo mataría llama a onFakeDefeat (sigue vivo, sin 'dying_hold')
--   ganchos_evento  fakeClear → UN evento boss_clear con fake = true; la zona sigue en pelea
--   ganchos_zona2   un jefe con zone2 = 2 está en las dos zonas; la zona 2 espera (no se da por superada)
--   ganchos_lluvia  level.helpRain = {zone, food 3, lives 2} → 3 manzanas y 2 vidas cayendo en esa zona en 1 s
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

local ORDER = { 'ganchos_hp', 'ganchos_falsa', 'ganchos_evento', 'ganchos_zona2', 'ganchos_lluvia', 'arena2' }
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
