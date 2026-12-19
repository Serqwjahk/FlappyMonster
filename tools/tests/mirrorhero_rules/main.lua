-- tools/tests/mirrorhero_rules — LA PELEA AL REVÉS («Eres el Espejo»): El Monstruo (types/bosses/mirror_hero.lua) y
-- los ataques del Espejo del jugador (src/player/PlayerMirror.lua), en su nivel real (assets/levels/mente_espejo_jefe.json):
--   copia       El Monstruo repite lo que hace el jugador con retardo (anda hacia donde anduvo, más tarde)
--   portal      ESPECIAL: se rompe (invulnerable), aparece en el espejo sobre El Monstruo, ← → lo mueven, ESPECIAL cae
--   golpe       la caída sobre él (ground pound): -2, el jugador rebota y no queda aturdido
--   fallo       la caída fuera: el jugador aturdido DAZE_T y El Monstruo salta sobre él y cae en ground pound
--   pisoton     pisarle sin ground pound: -1 y rebota (como al Espejo)
--   plataforma  ↑ + ESPECIAL: agachado en una plataforma de la arena; SALTO: salta y cae en ground pound sobre la marca
--   atraviesa   ↑ + ESPECIAL con El Monstruo bajo una plataforma: el salto la atraviesa y cae en su suelo (passAbove)
--   recarga     fase 1: tras un ataque, ESPECIAL no hace nada hasta la recarga; fase 2: dos seguidos
--   caza        deja de copiar, se sube a las plataformas y salta sobre el jugador desde ellas
--   cristal     sale el cristal roto (pronto, y al pasar de fase) y El Monstruo se va a una plataforma
--   muerte      el último golpe: cae, las caras se destapan, la mente se calma (`mmLetGo`, sin cristales) y la zona se suelta
--   entrada     la entrada genérica acaba ('ready') con el paso de la partida
--   dificultad  su vida cambia con la dificultad (bossHp, como todos los jefes): Fácil menos, Normal la original, Extremo más
--   musica      en la pelea suena `mente_espejo_jefe`
--   tools/tests/run.sh mirrorhero_rules   (CASE=nombre)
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
local Sim = require 'src/world/systems/Sim'
local Interactions = require 'src/world/entities/base/Interactions'
local PlayerAdventure = require 'src/player/PlayerAdventure'
local MM = PlayerAdventure.MIRROR
local T = TILE_PX
local DT = 1 / 60

local fails = 0
local function check(case, ok, msg)
    print(('%-12s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

local LEVEL = 'assets/levels/mente_espejo_jefe.json'
local function clearInput() for k in pairs(stub.state) do stub.state[k] = false end end

-- la arena con la pelea empezada; el jugador de pie en la columna `col`
local function arena(col)
    clearInput()
    local data = json.decode(love.filesystem.read(LEVEL))
    local level = Level.fromData(data)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    level.liveEntities = es
    BossZones.link(level, es)
    local h
    for _, e in ipairs(es) do if e.def.name == 'mirror_hero' then h = e end end
    h.levelRef = level
    local pa = PlayerAdventure:new((col - 0.5) * T, 11 * T)
    level.players = { pa }
    for _ = 1, 40 do pa:update(DT, level) end
    h.zone.state = 'fight'
    h:startFight(1)
    h:onFightStart(1)
    return level, es, h, pa
end
local function step(level, es, pa)
    Sim.bodies(level, es)
    pa:update(DT, level)
    Sim.stepEntities(level, es, DT)
    if not pa.dying then Interactions.run(pa, es, {}) end
end
local function run(level, es, pa, n, each) for i = 1, n do if each then each(i) end; step(level, es, pa) end end
local function press(k) stub.state[k .. '_pressed'] = true end

-- El Monstruo, de pie en la columna 20 (sin plataformas encima: ahí cae el ground pound)
local function openSpot(h)
    local b = h.body
    b.x, b.vx = 19.5 * T, 0
    h.x = b.x
end

local cases = {}

function cases.copia()
    local level, es, h, pa = arena(20)
    h.props.platformHunt = false                         -- (aquí se mide la copia: que no se vaya a cazar)
    local x0 = h.x
    stub.state.right = true
    run(level, es, pa, 30)                               -- medio segundo andando a la derecha
    stub.state.right = false
    local early = h.x - x0
    run(level, es, pa, 90)                               -- ...y él lo repite 1,5 s después
    local late = h.x - x0
    check('copia', math.abs(early) < 8 and late > 60,
        ('mientras el jugador anda apenas se mueve (%.0f px); 1,5 s después anda hacia el mismo lado (%.0f px)'):format(early, late))
end

function cases.portal()
    local level, es, h, pa = arena(22)
    press('special')
    step(level, es, pa)
    local warp = pa.mm and pa.mm.st == 'warp' and pa:isInvulnerable()
    run(level, es, pa, math.ceil(MM.WARP_T / DT) + 1)
    local inPortal = pa.mm and pa.mm.st == 'portal'
    local above = inPortal and math.abs(pa.x - h.x) < T and pa.y < h.y - 3 * T
    local x0 = pa.x
    stub.state.left = true
    run(level, es, pa, 15)
    stub.state.left = false
    local moved = x0 - pa.x
    press('special')
    run(level, es, pa, 2)
    local diving = pa.gpPhase == 'fall' and pa.mm and pa.mm.st == 'dive'
    check('portal', warp and above and moved > 60 and diving and pa:isInvulnerable() == false,
        ('se rompe invulnerable=%s · en el espejo sobre él=%s · ← lo mueve %.0f px · ESPECIAL cae en ground pound=%s'):format(
            tostring(warp), tostring(above), moved, tostring(diving)))
end

function cases.golpe()
    local level, es, h, pa = arena(22)
    h.props.evade, h.props.randomMove = false, false
    openSpot(h)                                          -- (en su sitio de salida tiene una plataforma encima: lo para)
    local hp0 = h.hp
    press('special')
    run(level, es, pa, math.ceil((MM.WARP_T + MM.PORTAL_IN) / DT) + 3)
    pa.x = h.x
    press('special')
    run(level, es, pa, 90)
    check('golpe', h.hp == hp0 - 2 and (pa.stunT or 0) <= 0 and pa.mm == nil and (pa.mmCd or 0) > 0,
        ('vida %d → %d · sin aturdir=%s · ataque acabado y recargando=%s'):format(hp0, h.hp, tostring((pa.stunT or 0) <= 0),
            tostring(pa.mm == nil and (pa.mmCd or 0) > 0)))
end

function cases.fallo()
    local level, es, h, pa = arena(22)
    h.props.evade = false
    openSpot(h)
    local hp0 = h.hp
    press('special')
    run(level, es, pa, math.ceil(MM.WARP_T / DT) + 3)
    pa.x = h.x + 5 * T * ((h.x < (h.zone.x0 + h.zone.x1) / 2) and 1 or -1)   -- (lejos de él)
    press('special')
    local dazed, punish, hurt = 0, false, false
    local hp1 = pa.hp
    run(level, es, pa, 150, function()
        if (pa.stunT or 0) > dazed then dazed = pa.stunT end
        if h.state == 'perch' or h.state == 'leap' then punish = true end
        if pa.hp < hp1 then hurt = true end
    end)
    check('fallo', h.hp == hp0 and dazed >= MM.DAZE_T - 0.05 and punish,
        ('sin daño al Monstruo=%s · aturdido %.2f s · El Monstruo salta sobre él=%s (le dio=%s)'):format(
            tostring(h.hp == hp0), dazed, tostring(punish), tostring(hurt)))
end

function cases.pisoton()
    local level, es, h, pa = arena(22)
    h.props.evade, h.props.randomMove = false, false
    local hp0 = h.hp
    pa.x, pa.y, pa.vy, pa.onGround = h.x, h.y - 2.2 * T, 200, false
    local bounced
    run(level, es, pa, 30, function() if pa.vy < -100 and not pa.onGround then bounced = true end end)
    check('pisoton', h.hp == hp0 - 1 and bounced == true, ('vida %d → %d · rebota=%s'):format(hp0, h.hp, tostring(bounced)))
end

function cases.plataforma()
    local level, es, h, pa = arena(22)
    h.props.evade = false
    stub.state.grab = true
    press('special')
    run(level, es, pa, math.ceil(MM.WARP_T / DT) + 2)
    stub.state.grab = false
    local perched = pa.mm and pa.mm.st == 'perch' and pa.onGround
    local plat = false
    for _, p in ipairs(h:arenaPlatforms(level)) do
        local ob = pa:getOuterBounds()
        if math.abs(ob.y + ob.h - p.top) < 3 and pa.x >= p.x0 and pa.x <= p.x1 then plat = true end
    end
    press('jump')
    local leapt, dove = false, false
    run(level, es, pa, 120, function()
        if pa.mm and pa.mm.st == 'leap' then leapt = true end
        if pa.gpPhase == 'fall' then dove = true end
    end)
    check('plataforma', perched and plat and leapt and dove,
        ('↑+ESPECIAL: agachado en una plataforma de la arena=%s · SALTO: salta=%s y cae en ground pound=%s'):format(
            tostring(perched and plat), tostring(leapt), tostring(dove)))
end

-- ↑+ESPECIAL con El Monstruo DEBAJO de una plataforma: el salto la atraviesa y cae en su suelo, como el del Espejo
-- (antes la primera plataforma lo paraba: el usuario, 2026-12-19 — «es para lo único que existe ese ataque»)
function cases.atraviesa()
    local level, es, h, pa = arena(22)
    h.props.evade = false
    -- (El Monstruo quieto bajo una plataforma de la arena)
    local plat
    for _, p in ipairs(h:arenaPlatforms(level)) do if not plat or p.top > plat.top then plat = p end end
    local b = h.body
    b.x, b.vx = (plat.x0 + plat.x1) / 2, 0
    h.x = b.x
    local frozen = h.update
    h.update = function() end                                   -- (que no se mueva: aquí se mide el salto)
    stub.state.grab = true
    press('special')
    run(level, es, pa, math.ceil(MM.WARP_T / DT) + 2)
    stub.state.grab = false
    if not (pa.mm and pa.mm.st == 'perch') then check('atraviesa', false, 'no se posó'); h.update = frozen; return end
    press('jump')
    local markY, markX
    run(level, es, pa, 3, function() if pa.mm and pa.mm.markY then markY, markX = pa.mm.markY, pa.mm.markX end end)
    local low = -1e9
    run(level, es, pa, 150, function()
        local o = pa:getOuterBounds()
        if pa.x >= plat.x0 and pa.x <= plat.x1 then low = math.max(low, o.y + o.h) end
    end)
    h.update = frozen
    local under = markY and plat.top < markY and markX >= plat.x0 and markX <= plat.x1
    -- (pasa por debajo de la cara de la plataforma: cae sobre El Monstruo — un golpe — o en su suelo)
    check('atraviesa', under and low > plat.top + 40 and pa.passAbove == nil,
        ('marca bajo la plataforma (cara %d, marca %s)=%s · lo más bajo bajo ella: pies a %.0f · sin passAbove después=%s'):format(
            plat.top, tostring(markY), tostring(under), low, tostring(pa.passAbove == nil)))
end

-- un ataque entero que falla, sin castigo (para medir la recarga)
local function attack(level, es, h, pa)
    press('special')
    run(level, es, pa, math.ceil(MM.WARP_T / DT) + 2)
    local started = pa.mm ~= nil
    press('special')
    run(level, es, pa, 80)
    for _ = 1, 240 do if not pa.mm then break end; step(level, es, pa) end     -- (que acabe su caída: la recarga cuenta desde ahí)
    h.state, h.deadTimer = 'fight', 0
    pa.stunT = 0
    return started
end
function cases.recarga()
    local level, es, h, pa = arena(22)
    h.props.evade, h.props.platformHunt = false, false
    attack(level, es, h, pa)
    local again = attack(level, es, h, pa)                -- recién acabado: no
    run(level, es, pa, math.ceil(MM.RECHARGE / DT))
    local later = attack(level, es, h, pa)                -- tras la recarga: sí
    -- fase 2: dos seguidos sin esperar, y el tercero no
    h.hp = math.floor(h.hpMax * 0.6)
    run(level, es, pa, math.ceil(MM.RECHARGE / DT) + 2)
    for _ = 1, 240 do if (pa.mmCd or 0) <= 0 then break end; step(level, es, pa) end
    local a1 = attack(level, es, h, pa)
    local a2 = attack(level, es, h, pa)
    local a3 = attack(level, es, h, pa)
    check('recarga', not again and later and a1 and a2 and not a3,
        ('fase 1: otra vez al momento=%s, tras la recarga=%s · fase 2: 1.º=%s 2.º=%s 3.º sin recargar=%s'):format(
            tostring(again), tostring(later), tostring(a1), tostring(a2), tostring(a3)))
end

-- CAZA desde las plataformas (el usuario: «más agresivo y que se pare más sobre las plataformas»): con el jugador
-- quieto en el suelo, en 12 s pasa buena parte del tiempo en plataformas y salta sobre él varias veces
function cases.caza()
    local level, es, h, pa = arena(20)
    local onPlat, n, attacks, prev = 0, 0, 0, nil
    run(level, es, pa, 60 * 12, function()
        n = n + 1
        if h:platformUnder(level) then onPlat = onPlat + 1 end
        if h.state == 'perch' and prev ~= 'perch' then attacks = attacks + 1 end
        if os.getenv('TRACE') and h.state ~= prev then print(('%.2f %s → %s plat=%s jl=%s hl=%s'):format(n / 60, tostring(prev), h.state, tostring(h:platformUnder(level) ~= nil), tostring(h.justLanded), tostring(h.huntLeft))) end
        prev = h.state
        pa.invT = 1                                       -- (que no lo maten: se mide al Monstruo)
    end)
    local frac = onPlat / n
    check('caza', frac >= 0.2 and attacks >= 2, ('en plataformas el %.0f %% del tiempo · saltos sobre el jugador desde ellas: %d'):format(100 * frac, attacks))
end

function cases.cristal()
    local level, es, h, pa = arena(30)
    local g
    for _, e in ipairs(es) do if e.def.name == 'bossglass' then g = e end end
    h.hp = math.floor(h.hpMax * 0.3)
    local seen, plat = {}, false
    run(level, es, pa, 60 * 6, function()
        if g:isDanger() then seen.danger = true end
        if h:platformUnder(level) then plat = true end
    end)
    check('cristal', seen.danger == true and plat, ('en la última fase sale el cristal=%s · El Monstruo sube a una plataforma=%s'):format(
        tostring(seen.danger), tostring(plat)))
end

function cases.muerte()
    local level, es, h, pa = arena(30)
    h.hp, h.inv = 1, 0
    h:pound(pa)
    local seen = {}
    run(level, es, pa, 60 * 6, function() seen[h.state] = true end)
    check('muerte', h:isDying() or h.alive == false or seen.dying_hold, ('cae (estados: %s) · caras destapadas=%s · zona=%s'):format(
        table.concat((function() local t = {} for k in pairs(seen) do t[#t + 1] = k end; return t end)(), ','),
        tostring(level.mmUncovered), tostring(h.zone.state)))
    check('muerte', level.mmUncovered == true and level.mmLetGo == true,
        ('lo deja ir (el espejo sigue entero): caras destapadas=%s · la mente se calma=%s'):format(
            tostring(level.mmUncovered), tostring(level.mmLetGo)))
end

function cases.entrada()
    clearInput()
    local data = json.decode(love.filesystem.read(LEVEL))
    local level = Level.fromData(data)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    level.liveEntities = es
    BossZones.link(level, es)
    local h
    for _, e in ipairs(es) do if e.def.name == 'mirror_hero' then h = e end end
    local pa = PlayerAdventure:new(20 * T, 11 * T)
    level.players = { pa }
    h:startIntro(level, { pa }, h.zone)
    local seen = {}
    for _ = 1, 600 do Sim.stepEntities(level, es, DT); seen[h.state] = true end
    check('entrada', h.state == 'ready' and seen.intro == true and not h.buried,
        ('tras la entrada queda lista: %s · no enterrado=%s'):format(h.state, tostring(not h.buried)))
end

-- LA VIDA CON LA DIFICULTAD (bossHp, como todos los jefes)
function cases.dificultad()
    local D = require 'src/core/Difficulty'
    local got = {}
    for _, id in ipairs({ 'easy', 'normal', 'extreme' }) do
        local level, es, h = arena(22)
        level.difficulty = id
        D.bind(level)
        h:startFight(1)
        got[id] = h.hpMax
        D.bind(nil)
    end
    local level, es, h = arena(22)
    h:startFight(1)
    got.none = h.hpMax
    -- (0.5.300: Normal es el jefe tal cual — bossHp 1 —)
    check('dificultad', got.easy < got.normal and got.normal == got.none and got.extreme > got.none,
        ('vida: fácil %d · normal %d · original %d · extremo %d'):format(got.easy, got.normal, got.none, got.extreme))
end

function cases.musica()
    local level, es, h = arena(22)
    check('musica', h:musicOverride() == 'mente_espejo_jefe', 'en la pelea: ' .. tostring(h:musicOverride()))
end

local ORDER = { 'copia', 'portal', 'golpe', 'fallo', 'pisoton', 'plataforma', 'atraviesa', 'recarga', 'caza', 'cristal', 'muerte', 'entrada', 'dificultad', 'musica' }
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
