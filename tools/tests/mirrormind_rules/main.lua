-- tools/tests/mirrormind_rules — reglas de EL REFLEJO (types/bosses/mirror_mind.lua), la última pelea con el Espejo,
-- en su nivel real (assets/levels/mente_espejo_jefe.json):
--   reflejo     es el reflejo del jugador a través del cristal: su misma columna, la altura al revés, mirando igual
--   pinchos     llevarlo (con tu sitio) a uno de SUS pinchos: -1, ese pincho se rompe y el cristal se agrieta
--   mano        la mano: aviso sin daño, luego la columna de estática -1 al jugador encima; y se va
--   fases       a los 3 golpes, fase 2: los pinchos que quedaban se van y salen los de la fase 2 (y luego la 3)
--   relleno     si se acaban los pinchos de una fase sin pasar de fase, vuelven
--   muerte      el último golpe: el cristal se rompe ('dying_shatter'), las caras se destapan, suelta la zona y acaba
--   entrada     la entrada genérica acaba ('ready') y la zona empieza la pelea
--   alturas     con la física de verdad, cada pincho se alcanza andando, saltando o desde su plataforma
--   musica      en la pelea suena `mente_espejo_jefe`; antes y después, la del nivel (silencio)
--   tools/tests/run.sh mirrormind_rules   (CASE=nombre)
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
local PlayerAdventure = require 'src/player/PlayerAdventure'
local T = TILE_PX
local DT = 1 / 60

local fails = 0
local function check(case, ok, msg)
    print(('%-12s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

local LEVEL = 'assets/levels/mente_espejo_jefe.json'
local GLASS = 8
local function arena()
    local data = json.decode(love.filesystem.read(LEVEL))
    local level = Level.fromData(data)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    level.liveEntities = es
    BossZones.link(level, es)
    local boss
    for _, e in ipairs(es) do if e.def.name == 'mirror_mind' then boss = e end end
    boss.levelRef = level
    level.players = {}
    boss.zone.state = 'fight'
    boss:startFight(1)
    boss.handT = 999                                                -- (sin manos salvo en su caso)
    return level, es, boss
end
local function playerAt(level, col, row)
    local pa = PlayerAdventure:new((col - 0.5) * T, (row or GLASS - 1) * T - 60)
    for k in pairs(stub.state) do stub.state[k] = false end
    for _ = 1, 30 do pa:update(DT, level) end
    level.players = { pa }
    return pa
end
local function steps(level, boss, n, pa) for _ = 1, n do if pa then pa:update(DT, level) end; boss:update(DT, level) end end
local function spikeAt(level, c, r) return require('src/world/tiles/TileCodec').hasSpikes(level:getRaw(c, r)) end

local cases = {}

function cases.reflejo()
    local level, es, b = arena()
    local pa = playerAt(level, 15)
    steps(level, b, 2)
    local gy = (GLASS - 1) * T + GLASS * T
    local ok1 = math.abs(b.x - pa.x) < 0.5 and math.abs(b.y - (gy - pa.y)) < 0.5 and b.y > GLASS * T
    pa.y, pa.facing = pa.y - 3 * T, -1                              -- (como si saltara)
    steps(level, b, 1)
    local ok2 = math.abs(b.y - (gy - pa.y)) < 0.5 and b.facing == -1
    check('reflejo', ok1 and ok2, ('misma columna y altura al revés bajo el cristal=%s · si sube, él baja y mira igual=%s'):format(tostring(ok1), tostring(ok2)))
end

-- poner al jugador para que su reflejo toque el pincho (c, r): en su columna y a la altura que lo refleja
local function aimAt(level, b, pa, c, r)
    local gy = (GLASS - 1) * T + GLASS * T
    local hanging = r == GLASS + 1
    local ty = hanging and ((r - 1) * T + b.outerH / 2) or ((r - 1) * T + T * 0.75)    -- (el cuerpo sobre el pincho)
    pa.x, pa.y = (c - 0.5) * T, gy - ty
end

function cases.pinchos()
    local level, es, b = arena()
    local pa = playerAt(level, 9)
    local s = b.spots[1]
    local hp0, c0 = b.hp, #b.cracks
    aimAt(level, b, pa, s.col, s.row)
    steps(level, b, 2)
    local hit = b.hp == hp0 - 1 and #b.cracks == c0 + 1 and not spikeAt(level, s.col, s.row)
    -- invulnerable un rato: otro pincho enseguida no cuenta
    local s2 = b.spots[1]
    aimAt(level, b, pa, s2.col, s2.row)
    steps(level, b, 2)
    local inv = b.hp == hp0 - 1
    check('pinchos', hit and inv, ('su cuerpo en su pincho: -1, el pincho se rompe y el cristal se agrieta=%s · justo después, invulnerable=%s'):format(tostring(hit), tostring(inv)))
end

function cases.mano()
    local level, es, b = arena()
    local pa = playerAt(level, 20)
    pa.invT, pa.hp = 0, 5
    b.handT = 0
    steps(level, b, 1, pa)
    local spawned = #b.hands == 1 and math.abs(b.hands[1].x - pa.x) < 1
    local hp0 = pa.hp
    steps(level, b, math.floor(b.WARN * 60) - 5, pa)
    local warnSafe = pa.hp == hp0
    b.hands[1].x = pa.x                                              -- (que siga donde está)
    steps(level, b, 15, pa)
    local hurt = pa.hp < hp0
    b.handT = 999
    steps(level, b, 60)
    local gone = #b.hands == 0
    check('mano', spawned and warnSafe and hurt and gone, ('sale bajo el jugador=%s · el aviso no daña=%s · la columna daña=%s · y se va=%s'):format(
        tostring(spawned), tostring(warnSafe), tostring(hurt), tostring(gone)))
end

local function hitOnce(level, b, pa)
    b.inv = 0
    local s = b.spots[1]
    aimAt(level, b, pa, s.col, s.row)
    steps(level, b, 1)
end

function cases.fases()
    local level, es, b = arena()
    local pa = playerAt(level, 9)
    for _ = 1, 3 do hitOnce(level, b, pa) end
    local p2 = b.phase == 2
    local had2 = true
    for _, p in ipairs(b.props.spots2) do if not spikeAt(level, p.col, p.row) then had2 = false end end
    local gone1 = true
    for _, p in ipairs(b.props.spots1) do if spikeAt(level, p.col, p.row) then gone1 = false end end
    for _ = 1, 3 do hitOnce(level, b, pa) end
    check('fases', p2 and had2 and gone1 and b.phase == 3, ('a los 3 golpes fase 2=%s, sus pinchos=%s, los de la 1 se fueron=%s · a los 6, fase 3=%s'):format(
        tostring(p2), tostring(had2), tostring(gone1), tostring(b.phase == 3)))
end

function cases.relleno()
    local level, es, b = arena()
    local pa = playerAt(level, 9)
    b.spots = {}                                                     -- (como si se hubieran gastado)
    steps(level, b, 90)
    check('relleno', #b.spots > 0, ('sin pinchos y sin pasar de fase, vuelven: %d'):format(#b.spots))
end

function cases.muerte()
    local level, es, b = arena()
    local pa = playerAt(level, 9)
    for _ = 1, 30 do if b.state == 'dying_shatter' then break end; hitOnce(level, b, pa); if #b.spots == 0 then steps(level, b, 90) end end
    local shatter = b.state == 'dying_shatter' and level.mmUncovered == true
    local noSpikes = #b.spots == 0
    steps(level, b, math.floor(b.RELEASE * 60) + 2)
    local released = b:releasesZone()
    steps(level, b, math.floor((b.SHATTER - b.RELEASE) * 60) + 5)
    check('muerte', shatter and noSpikes and released and not b.alive, ('el cristal se rompe y las caras se destapan=%s · sus pinchos se van=%s · suelta la zona=%s · acaba=%s'):format(
        tostring(shatter), tostring(noSpikes), tostring(released), tostring(not b.alive)))
end

function cases.entrada()
    local data = json.decode(love.filesystem.read(LEVEL))
    local level = Level.fromData(data)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    level.liveEntities = es
    BossZones.link(level, es)
    local b
    for _, e in ipairs(es) do if e.def.name == 'mirror_mind' then b = e end end
    local pa = playerAt(level, 20)
    b:startIntro(level, { pa }, b.zone)
    local seen = {}
    -- (con el PASO COMPARTIDO de verdad, Sim.stepEntities: un jefe colocado tocando el cristal quedaba enterrado y no
    --  se actualizaba nunca — en el juego, la pelea no empezaba —)
    local Sim = require 'src/world/systems/Sim'
    for _ = 1, 300 do Sim.stepEntities(level, es, DT); seen[b.state] = true end
    check('entrada', b.state == 'ready' and seen.intro == true and not b.buried, ('con el paso de la partida, tras la entrada (%.1f s) queda lista: %s · no enterrado=%s'):format(
        b.introLength, b.state, tostring(not b.buried)))
end

-- CON LA FÍSICA DE VERDAD: cada pincho de cada fase se alcanza como manda el diseño — los que cuelgan, andando por
-- encima; los de media profundidad, SALTANDO en su columna (el botón de saltar, mantenido); los hondos, de pie en la
-- plataforma de encima. El Reflejo los toca y recibe el golpe
function cases.alturas()
    local bad, n = {}, 0
    for ph = 1, 3 do
        local level, es, b = arena()
        if ph > 1 then b.phase = ph; b:placeSpots(level, ph) end
        for _, p in ipairs(b.props['spots' .. ph]) do
            b.inv, b.hp = 0, b.hpMax
            b.spots = { { col = p.col, row = p.row } }
            local depth = p.row - GLASS - 1
            -- ¿hay una plataforma justo encima (a la altura que lo refleja)?
            local platRow = GLASS - depth
            local onPlat = depth > 0 and level:getDef(p.col, platRow).collision ~= 'none'
            local pa = playerAt(level, p.col, onPlat and (platRow - 1) or (GLASS - 1))
            local hit = false
            local hp0 = b.hp
            for f = 1, 90 do
                if not onPlat and depth > 0 then
                    stub.state.jump = f < 40; stub.state.jump_pressed = f == 1
                end
                pa:update(DT, level)
                b:update(DT, level)
                if b.hp < hp0 then hit = true; break end
            end
            for k in pairs(stub.state) do stub.state[k] = false end
            n = n + 1
            if not hit then bad[#bad + 1] = ('fase %d (%d,%d) %s'):format(ph, p.col, p.row, onPlat and 'plataforma' or (depth > 0 and 'salto' or 'andando')) end
        end
    end
    check('alturas', #bad == 0, ('%d pinchos, cada uno alcanzado como dice el diseño (andando, saltando o desde su plataforma); no: %s'):format(
        n, #bad > 0 and table.concat(bad, ', ') or 'ninguno'))
end

function cases.musica()
    local level, es, b = arena()
    local inFight = b:musicOverride() == 'mente_espejo_jefe'
    b.state = 'dead'
    check('musica', inFight and b:musicOverride() == nil and level.music == nil, ('en la pelea mente_espejo_jefe=%s · después nada=%s · el nivel, sin música=%s'):format(
        tostring(inFight), tostring(b:musicOverride() == nil), tostring(level.music == nil)))
end

function love.load()
    local only = os.getenv('CASE')
    for _, name in ipairs({ 'reflejo', 'pinchos', 'mano', 'fases', 'relleno', 'muerte', 'entrada', 'alturas', 'musica' }) do
        if not only or only == name then cases[name]() end
    end
    print(fails == 0 and 'TODO OK' or (fails .. ' FALLOS'))
    love.event.quit(fails == 0 and 0 or 1)
end
