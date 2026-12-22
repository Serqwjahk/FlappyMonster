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
--   LA FASE 2 (docs/design/mirror-phase-2.md § El Monstruo; la misma de la del Espejo, mirror_phase2.lua):
--   arena2      la arena de cristal debajo (zona 2), El Monstruo con zone2, la estática delante y detrás
--   falsa2      el último golpe: su caída de siempre; al irse la mente SE CALMA (mmLetGo) en silencio… y al volver a
--               salir deja de calmarse; cae a la zona 2 y pelea con la vida de hp2 y la música de la zona 2
--   escudo2     en la fase 2 la caída del jugador contra el escudo REBOTA: sin daño, sin quedar aturdido ni castigo
--   hueco2      sin fragmentos en órbita la caída le da (−2)
--   muerte2     la derrota de verdad en la fase 2: lo deja ir (mmLetGo, caras destapadas)
--   reintento2  reintentar con el punto de control 2: ya en la arena de cristal, peleando
--   salida2     la SALIDA de la arena de cristal (en el juego libre el nivel acaba en la meta, a la izquierda): un muro de
--               la zona 2 cierra un pasillo a la izquierda; detrás, un pozo con repisas traspasables hasta la meta
--   sincro2     la zona 2 empieza («¡JEFE!») justo al acabar la intro de SU música (la del .ogg, no la del Espejo)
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
    h.props.zone2 = 0                                    -- (sin fase 2: su derrota de siempre; con ella, muerte2)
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

-- ── La fase 2 ──────────────────────────────────────────────────────────────────────
local function zoneById(level, id) for _, z in ipairs(level.bossZones) do if z.id == id then return z end end end
-- La pelea de la fase 1 con el controlador de las zonas (la secuencia entera), el jugador en la columna `col`
local function fightC(col)
    local level, es, h, pa = arena(col or 22)
    local ctl = BossZones.newController(level, es)
    h.zone.fought = true
    return level, es, h, pa, ctl
end
local function stepC(level, es, pa, ctl)
    for _, e in ipairs(level.helpRainItems or {}) do e.alive = false end     -- (las recompensas se recogen solas)
    step(level, es, pa)
    ctl:update(DT)
end
local function runUntil(level, es, pa, ctl, maxS, cond)
    for i = 1, math.floor(maxS * 60) do
        stepC(level, es, pa, ctl)
        if cond(i) then return true end
    end
    return false
end
local function fight2()
    local level, es, h, pa, ctl = fightC(22)
    h.hp, h.inv = 1, 0
    h:pound(pa)
    local z2 = zoneById(level, 2)
    local ok = z2 and runUntil(level, es, pa, ctl, 30, function() return z2.state == 'fight' end)
    return level, es, h, pa, ctl, ok
end

function cases.arena2()
    local level, es, h = arena(22)
    local z2 = zoneById(level, 2)
    check('arena2', z2 ~= nil and z2.col == 9 and z2.row == 16 and z2.w == 18 and z2.h == 11,
        'zona 2: ' .. (z2 and ('col %d fila %d %dx%d'):format(z2.col, z2.row, z2.w, z2.h) or 'no hay'))
    local glass = true
    for c = 9, 26 do for r = 26, 28 do if level:getDef(c, r).name ~= 'glass' then glass = false end end end
    local front, back = 0, 0
    for _, d in ipairs(level.decorations or {}) do
        if d.def and d.def.name:match('^mirror_tear') and d.y > 15 * T then
            if d.layer == 'back' then back = back + 1 else front = front + 1 end
        end
    end
    check('arena2', glass and tonumber(h.props.zone2) == 2 and front > 0 and back > 0,
        ('suelo de cristal=%s · zone2=%s · estática delante %d, detrás %d'):format(tostring(glass), tostring(h.props.zone2), front, back))
end

function cases.falsa2()
    local level, es, h, pa, ctl = fightC(22)
    h.hp, h.inv = 1, 0
    h:pound(pa)
    stepC(level, es, pa, ctl)
    check('falsa2', h.state == 'fake_down' and h.alive and not level.mmLetGo,
        ('su caída de siempre: %s · vivo %s · aún sin calmarse %s'):format(h.state, tostring(h.alive), tostring(not level.mmLetGo)))
    local gone = runUntil(level, es, pa, ctl, 10, function() return h.state == 'fake_gone' end)
    stepC(level, es, pa, ctl)
    check('falsa2', gone and level.mmLetGo == true and not level.mmUncovered and BossZones.music(level) == BossZones.SILENCE,
        ('se va: %s · la mente se calma %s · caras tapadas %s · música %s'):format(tostring(gone), tostring(level.mmLetGo),
            tostring(not level.mmUncovered), tostring(BossZones.music(level))))
    local rose = runUntil(level, es, pa, ctl, 10, function() return h.state == 'rise' end)
    stepC(level, es, pa, ctl)
    check('falsa2', rose and not level.mmLetGo, ('vuelve a salir: %s · deja de calmarse %s'):format(tostring(rose), tostring(not level.mmLetGo)))
    local z2 = zoneById(level, 2)
    local f2 = runUntil(level, es, pa, ctl, 25, function() return z2.state == 'fight' end)
    check('falsa2', f2 and h.p2 and h.hp == (tonumber(h.props.hp2) or -1) and BossZones.music(level) == z2.music and z2.music == 'mente_espejo_jefe_2',
        ('zona 2 en pelea %s · fase 2 %s · vida %s/%s · música %s (la de la zona 2: %s)'):format(tostring(f2), tostring(h.p2),
            tostring(h.hp), tostring(h.props.hp2), tostring(BossZones.music(level)), tostring(z2 and z2.music)))
end

-- La caída del jugador (su ataque del Espejo) sobre El Monstruo en la fase 2, desde el espejo flotante
local function dive(level, es, h, pa, ctl)
    h.props.evade, h.props.randomMove, h.props.platformHunt = false, false, false   -- (sin cazar: su 'perch' sería otro)
    pa.mmCd, pa.stunT = 0, 0
    press('special')
    for _ = 1, math.ceil((MM.WARP_T + MM.PORTAL_IN) / DT) + 3 do stepC(level, es, pa, ctl) end
    pa.x = h.x
    press('special')
    local dazed, punish = 0, false
    for _ = 1, 150 do
        h.volleyT, h.hallT = -999, -999                  -- (sin ráfagas ni sala: solo la caída)
        stepC(level, es, pa, ctl)
        if pa.mm == nil and (pa.stunT or 0) > dazed then dazed = pa.stunT end
        if h.state == 'perch' or h.state == 'leap' then punish = true end
    end
    return dazed, punish
end

function cases.escudo2()
    local level, es, h, pa, ctl, ok = fight2()
    if not ok then check('escudo2', false, 'no llega a la fase 2'); return end
    for _, sh in ipairs(h.shards) do sh.st = 'orbit' end
    local hp0 = h.hp
    local dazed, punish = dive(level, es, h, pa, ctl)
    check('escudo2', h.hp == hp0 and dazed < MM.DAZE_T - 0.05 and not punish,
        ('contra el escudo: vida %d → %d · aturdido %.2f s (fallo = %.2f) · castigo %s'):format(hp0, h.hp, dazed, MM.DAZE_T, tostring(punish)))
end

function cases.hueco2()
    local level, es, h, pa, ctl, ok = fight2()
    if not ok then check('hueco2', false, 'no llega a la fase 2'); return end
    for _, sh in ipairs(h.shards) do sh.st, sh.x, sh.y = 'stuck', h.zone.x0 + 30, h.zone.y1 - 30 end
    local hp0 = h.hp
    dive(level, es, h, pa, ctl)
    check('hueco2', h.hp == hp0 - 2, ('sin escudo: vida %d → %d'):format(hp0, h.hp))
end

function cases.muerte2()
    local level, es, h, pa, ctl, ok = fight2()
    if not ok then check('muerte2', false, 'no llega a la fase 2'); return end
    h.hp, h.inv = 1, 0
    for _, sh in ipairs(h.shards) do sh.st = 'stuck' end
    h:pound(pa)
    runUntil(level, es, pa, ctl, 2, function() return false end)
    check('muerte2', h:isDying() and level.mmUncovered == true and level.mmLetGo == true,
        ('cae de verdad %s · caras destapadas %s · la mente se calma %s'):format(tostring(h:isDying()), tostring(level.mmUncovered),
            tostring(level.mmLetGo)))
end

-- Reintentar tras caer a la fase 2 (eventCheckpoint 2): empieza ya en la arena de cristal, peleando
function cases.reintento2()
    clearInput()
    local data = json.decode(love.filesystem.read(LEVEL))
    local level = Level.fromData(data)
    level.eventCheckpoint = 2
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    level.liveEntities = es
    BossZones.link(level, es)
    local h
    for _, e in ipairs(es) do if e.def.name == 'mirror_hero' then h = e end end
    local pa = PlayerAdventure:new(20 * T, 11 * T)
    level.players = { pa }
    local ctl = BossZones.newController(level, es)
    local z2 = zoneById(level, 2)
    local ok = runUntil(level, es, pa, ctl, 5, function() return z2.state == 'fight' end)
    check('reintento2', ok and h.p2 and h.zone == z2 and pa.y > z2.y0 and not level.mmLetGo,
        ('zona 2 en pelea %s · fase 2 %s · el jugador abajo %s · sin calma %s'):format(tostring(ok), tostring(h.p2),
            tostring(pa.y > z2.y0), tostring(not level.mmLetGo)))
end

-- La salida (el usuario, 2026-12-22: "una vez derroto a la fase 2 me quedo atorado ahí… en freeplay"): el pasillo de
-- la izquierda (columnas 6-8, filas 24-25) con su muro de la zona 2, el pozo (columnas 2-5, filas 14-25) con repisas
-- traspasables cada 2 filas como mucho, la cámara que baja con quien está en él y la meta justo encima
function cases.salida2()
    local level, es, h, pa, ctl, ok = fight2()
    if not ok then check('salida2', false, 'no llega a la fase 2'); return end
    local z2 = zoneById(level, 2)
    runUntil(level, es, pa, ctl, 0.5, function() return false end)
    local w2 = {}
    for _, e in ipairs(es) do if e.def.name == 'bosswall' and e.zoneRef == z2 then w2[#w2 + 1] = e end end
    local closes = #w2 == 1 and w2[1].c0 == 8 and w2[1].r0 == 24 and w2[1].r1 == 25 and w2[1].state ~= 'hidden'
    check('salida2', closes, ('muro de la zona 2: %d · cerrando=%s'):format(#w2, tostring(closes)))
    local air = true
    for c = 6, 8 do for r = 24, 25 do if level:getDef(c, r).collision ~= 'none' then air = false end end end
    local ledges, rows = 0, {}
    for r = 14, 25 do
        for c = 2, 5 do
            local col = level:getDef(c, r).collision
            if col == 'oneway' then rows[r] = true end
            if col == 'solid' then air = false end
        end
    end
    local prev, maxRise = 26, 0
    for r = 25, 14, -1 do if rows[r] then maxRise = math.max(maxRise, prev - r); prev = r; ledges = ledges + 1 end end
    maxRise = math.max(maxRise, prev - 13)
    local finish = level:getDef(2, 13).name == 'finish' or level:getDef(3, 13).name == 'finish'
    check('salida2', air and ledges >= 5 and maxRise <= 2 and finish,
        ('pasillo y pozo libres=%s · repisas %d · subida máxima %d filas · la meta encima=%s'):format(
            tostring(air), ledges, maxRise, tostring(finish)))
    local y = 25 * T - T / 2
    local camY = math.min(level:viewMaxY(y), y - WINDOW_H / 2)
    check('salida2', camY + WINDOW_H >= y + T, ('cámara en el fondo del pozo: ve al jugador=%s'):format(tostring(camY + WINDOW_H >= y + T)))
    -- Subirlo de verdad (con el cuerpo normal, que salta menos que el del Espejo): desde el pasillo, repisa a repisa
    -- (salto + doble salto hacia la siguiente), hasta tocar la meta
    clearInput()
    local lv = Level.fromData(json.decode(love.filesystem.read(LEVEL)))
    local pb = PlayerAdventure:new(7.5 * T, 25 * T - 40)
    lv.players = { pb }
    for _ = 1, 40 do pb:update(DT, lv) end
    local st, reached, at = stub.state, 0, 'pasillo'
    local steps = { { 24, 4.5 * T }, { 22, 2.5 * T }, { 20, 4.5 * T }, { 18, 2.5 * T }, { 16, 4.5 * T }, { 14, 2.5 * T } }
    for _, tg in ipairs(steps) do
        local feet, tx, second, on = (tg[1] - 1) * T, tg[2] + T / 2, false, false
        for _ = 1, 240 do
            local o = pb:getOuterBounds()
            local cx = o.x + o.w / 2
            st.left, st.right = cx > tx + 8, cx < tx - 8
            st.jump_pressed = false
            if pb.onGround and math.abs(o.y + o.h - feet) > 6 then st.jump, st.jump_pressed, second = true, true, false
            elseif not second and not pb.onGround and pb.vy >= 0 then st.jump_pressed, second = true, true end
            pb:update(DT, lv)
            o = pb:getOuterBounds()
            if pb.onGround and math.abs(o.y + o.h - feet) < 6 then on = true; break end
        end
        clearInput()
        if not on then break end
        reached, at = reached + 1, 'fila ' .. tg[1]
    end
    local goal = false                              -- (de pie en la tapa, a la izquierda hasta la bandera)
    for _ = 1, 60 do
        local o = pb:getOuterBounds()
        if lv:triggerInBox(o.x, o.y, o.w, o.h, 'finish') then goal = true; break end
        st.left = true
        pb:update(DT, lv)
    end
    clearInput()
    check('salida2', reached == #steps and goal, ('subiendo: %d/%d repisas (hasta la %s) · toca la meta=%s'):format(
        reached, #steps, at, tostring(goal)))
end

-- La zona 2 empieza (¡JEFE!) justo al acabar la intro de SU música (las muestras del .ogg): desde que vuelve a salir
function cases.sincro2()
    local sd = love.sound.newSoundData('assets/music/bosses/mente_espejo_jefe_2_intro.ogg')
    local intro = sd:getSampleCount() / sd:getSampleRate()
    local level, es, h, pa, ctl = fightC(22)
    h.hp, h.inv = 1, 0
    h:pound(pa)
    local z2 = zoneById(level, 2)
    runUntil(level, es, pa, ctl, 15, function() return h.state == 'rise' end)
    local t0 = h.clock
    local ok = runUntil(level, es, pa, ctl, 15, function() return z2.state == 'fight' end)
    local dt = h.clock - t0
    check('sincro2', ok and math.abs(dt - intro) <= 1.5 / 60,
        ('¡JEFE! a %.3f s de salir · intro de su música %.3f s'):format(dt, intro))
end

local ORDER = { 'copia', 'portal', 'golpe', 'fallo', 'pisoton', 'plataforma', 'atraviesa', 'recarga', 'caza', 'cristal', 'muerte', 'entrada', 'dificultad', 'musica', 'arena2', 'falsa2', 'escudo2', 'hueco2', 'muerte2', 'reintento2', 'salida2', 'sincro2' }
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
