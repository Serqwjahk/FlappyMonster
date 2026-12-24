-- tools/tests/flappy_flight — el VUELO de los niveles Flappy (src/player/PlayerFlight.lua; paso 2 de
-- docs/design/flappy-prequel.md), caso a caso en niveles hechos en el arnés:
--   aleteo      SALTAR pone la velocidad del aleteo (FLY_FLAP), sin límite de aleteos; sin pulsar cae con su gravedad
--               (FLY_GRAVITY)
--   ventana     sin tocar nada va con la ventana de la cámara automática; a la derecha no la adelanta; a la izquierda el
--               borde lo lleva (no se queda atrás ni muere); en pantalla, a la derecha FLY_SPD y a la izquierda FLY_SPD +
--               lo que avanza la ventana
--   pilar       volar contra un pilar quita 1 de vida UNA vez y lo atraviesa (invulnerable)
--   fondo       SIN SUELO (las etapas Flappy no tienen): caer por el borde de abajo del nivel quita 1 UNA vez (por la
--               vía de siempre: queda invulnerable) y lo devuelve de un bote al nivel (entero por encima del borde); se
--               hunde solo lo justo (el centro llega al borde, no más); cayendo sin aletear, nunca una cadena de golpes
--   soporte     posarse en un bloque SÓLIDO (el soporte de un lanzarredes) quita 1 y lo devuelve hacia arriba de un bote
--   reaparece   en un nivel Flappy se reaparece en el aire, en una casilla libre (no dentro de un pilar)
--   exclusivo   un pilar en un nivel normal es un error del editor (validate); en un nivel Flappy, no
--   carga       las cargas de aleteo suben el medidor hasta CHARGE_MAX (5); morir y reaparecer la conserva
--   ataque      ESPECIAL sin carga: nada; con carga: una ráfaga con esa potencia que gasta toda la carga, atraviesa
--               pilares, mata a un enemigo y la para un bloque sólido; sale hacia donde mira (`facing`, como al lanzar
--               lo que se carga): sin haberse movido, a la derecha; tras ir a la izquierda y soltar, a la izquierda
--               (y el monstruo se dibuja mirando allí), matando a un enemigo de ese lado
--   jaula       flappy enjaulado: una ráfaga con menos potencia que su mínimo no la abre (y se para); con más, la abre;
--               una ya liberada en una partida terminada sale vacía
--   lanzarredes torreta del Valle: lejos no dispara; cerca brilla y lanza una red recta hacia arriba; encima, −1 y ctrlLock;
--               la ráfaga la revienta; `trapPace` acelera su reloj
--   muro        muro agrietado: sólido; una ráfaga más floja que su mínimo no lo rompe (y se para); con bastante, se rompe
--               y se pasa
--   powerups    escudo (para un golpe; no una muerte forzada), corazón, fuerza (×2 a jefes, no abre jaulas de más; con tope: una
--               ráfaga, la mitad de la vida entera del jefe como mucho, en todos), imanes (el de puntos, las motas),
--               pequeño, fantasma (atraviesa pilares; acabarse dentro = invulnerable), lo que no se puede usar
--   lodo        el lodo del Pantano: caer no quita vida y atrapa (no avanza, se hunde solo hasta su tope); 3-7 aleteos lo
--               sacan de un bote; sin aletear, el borde de la ventana lo escupe con −1 una vez, sin morir
--   burbuja     el respiradero suelta burbujas; una envuelve al jugador y lo sube sin control; hay que MACHACAR (T.HOLD) para reventarla;
--               arriba se deshace sola; saca del lodo; reaparecer con una no deja nada puesto
--   liana       péndulo; el tronco quita 1; la ráfaga corta la liana y cae al lodo
--   farol       avisa y chispea: enciende el gas cercano, quita 1 al que está al lado; la ráfaga lo revienta
--   explosion   la ráfaga hace explotar la burbuja: enciende la de al lado, abre el tronco podrido (que la ráfaga sola no),
--               no toca un muro agrietado normal, quita 1 a quien va dentro y nada a quien está lejos
--   movedizas   las arenas movedizas del Desierto (`mud = 'sand'`): la misma regla que el lodo, y el editor guarda cuál es
--   tormenta    la tormenta de arena: espera a que entre un jugador, avisa siempre antes de soplar (>= 1 s), solo hacia donde dice, y
--               empuja al que vuela; el ANCLA lo deja donde está (ni estorba ni ayuda) y a un jefe que aspira le quita la mitad
--   cortina     la cortina de arena: avisa, cae y empuja hacia abajo a quien está dentro; el ancla no la quita (no es viento)
--   suave       ni la cortina ni la tormenta aparecen, desaparecen ni se cortan de golpe
--   espejismo   una columna falsa no hace daño y se deshace al tocarla; una carga falsa no da nada; la ráfaga los atraviesa; las
--               GAFAS los marcan (src/fx/Sight.lua) sin cambiar nada de la partida
--   nieve       la Taiga: una rama suelta su nieve al pasarle por debajo (avisa); no quita vida: pesa, y se sacude en 4 aleteos
--   resina      pega y resbala; se sale machacando; si llega el borde de la ventana, -1
--   goteron     la resina que cuelga dentro de un hueco, o sube de su boca de abajo, lo estrecha
--   serreria    los troncos caen a su ritmo, avisando, y quitan 1; la sierra va y viene por su raíl
--   paraguas    lo que cae de arriba resbala (nieve, troncos, arena, plastas); una bomba rebota y lo cierra; la sierra no
--   jabon       lo que agarra suelta al primer aleteo (fondos, resina, nieve encima, plasta); la burbuja de gas no
--   nieve_honda el fondo de la Taiga (`mud = 'snow'`): el editor lo guarda; ramas y resina, pegadas a un tronco
--   hielo       la Tundra: el mar helado (`mud = 'ice'`) no atrapa, congela en un bloque que flota; se sale machacando; si no, -1 una vez
--   pinchos     el pincho de hielo (-1; la ráfaga lo rompe) y el chorro de frío (congela): avisan, y solo hacen algo fuera
--   ventisca    la ventisca ciega: tapa la vista menos un círculo, a rachas, sin saltos; empuja poco; ancla y gafas
--   foco        barre; si te encuentra, te sigue y dispara; un pilar para el tiro; la ráfaga lo revienta
--   senuelo     las máquinas van a por el muñeco; 8 s o un golpe; al jugador no le llega nada
--   carga_plena llena el ataque (en una pelea, hasta 3); jaulas y muros solo cuentan la carga recogida
--   tundra_apoyada pinchos y chorros de la etapa de prueba, pegados a su pilar
--   mar         el Océano: el mar (`mud = 'sea'`) atrapa y su superficie se mueve: marea y olas (swell), sin escalones; la cantera lo seca
--   pez · tromba · barco   avisan, solo hacen daño fuera, la ráfaga los corta / hunde; la bala la para un pilar
--   espuma      la ventisca con agua (`look = 'spray'`): tapa, empuja y trae tablones
--   raqueta     devuelve subiendo cualquier disparo; cayendo, duele; hunde un barco, rompe un foco
--   flotador    cualquier fondo te rebota (no el vacío del Valle ni la cantera)
--   victoria    al llegar a la meta se queda en el aire y celebra (la pose de Aventura), también si ganó cayendo o atrapado
--   normal      en un nivel normal el jugador NO vuela (salto de plataformas de siempre)
--   etapa       la etapa de prueba (assets/levels/_flappy_vuelo.json) y las del Valle (src/flappy/Zones.lua, con sus
--               lanzarredes) se pueden pasar: un piloto sencillo (aletea cuando está por debajo del centro del hueco
--               siguiente —en un pasillo, de lo común de las columnas que vienen—; esquiva las redes como un jugador;
--               no cura con la comida: eso lo hace AdventureState) llega a la meta sin morir
--   etapa_arriba la RUTA DE ARRIBA de cada cornisa / túnel / galería (sin los muros) se vuela por encima de la piedra,
--               con sitio para un aleteo + 30 px, y se llega a la meta sin morir
--   motas       las MOTAS (puntos) de cada etapa se pueden coger: un piloto que se desvía a por ellas las coge casi todas y sigue
--               vivo; el piloto que va a lo suyo se deja al menos un tercio (hay que desviarse)
--   cargas      cada jaula y cada muro del Valle se abre con las cargas cogidas desde el disparo anterior
--
--   tools/tests/run.sh flappy_flight   (CASE=nombre: solo ese; STAGE=etapa: solo esa; SEED=n: otro azar — la
--   tormenta del final de desierto_3 elige hacia dónde sopla —)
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
local AutoScroll = require 'src/world/systems/AutoScroll'
local Model = require 'src/editor/EditorModel'
local T = TILE_PX
local DT = 1 / 60
local Codec = require 'src/world/tiles/TileCodec'
local PILLAR, GRASS, MOUNT = Codec.encode(59), Codec.encode(17), Codec.encode(60)
local PILLAR_ID = 59

local fails = 0
local function check(case, ok, msg)
    print(('%-10s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

-- Nivel W x 11; los Flappy SIN SUELO (como las etapas de verdad: los pilares llegan al borde de abajo), los normales con
-- suelo en las filas 10-11; `pillars` = { {col, filaHuecoArriba, alto}, ... } (alto 0: el pilar entero); `scroll` =
-- velocidad
local function stage(W, pillars, scroll, flappy, ents)
    local tiles = {}
    for r = 1, 11 do
        local row = {}
        for c = 1, W do row[c] = (r >= 10 and flappy == false) and GRASS or 0 end
        tiles[r] = row
    end
    for _, p in ipairs(pillars or {}) do
        for r = 1, 11 do if not (r >= p[2] and r < p[2] + p[3]) then tiles[r][p[1]] = PILLAR end end
    end
    local data = { name = 't', width = W, height = 11, playerStart = { 4, 5 }, tiles = tiles, entities = ents or {},
                   flappy = flappy ~= false or nil }
    if scroll then data.autoScroll = { startCol = 1, endCol = 0, speed = scroll, width = 20, margin = 0.6, countdown = 0 } end
    local level = Level.fromData(data)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    for _, e in ipairs(es) do if e.wantsLevel then e.levelRef = level end end
    level.liveEntities, level.players = es, {}
    return level
end

local function muddy(level) level.mud = true; return level end
local function clearInput() for k in pairs(stub.state) do stub.state[k] = false end end
local function player(level, x, y)
    clearInput()
    local pa = PlayerAdventure:new(x, y)
    pa.spawnX, pa.spawnY = x, y
    level.players[#level.players + 1] = pa
    return pa
end

-- Un paso como AdventureState: jugadores → nivel → cámara automática → interacciones
local function step(level, secs, each)
    for _ = 1, math.max(1, math.floor(secs * 60 + 0.5)) do
        level.solidBodies = Entities.solidBodies(level.liveEntities)
        level.pushers = require('src/world/systems/Push').collect(level.liveEntities, level.pushers)      -- (como Sim.bodies)
        for _, pa in ipairs(level.players) do pa:update(DT, level) end
        level:update(DT)
        for _, e in ipairs(level.liveEntities) do e:update(DT, level) end       -- (también las de reserva, como Sim)
        AutoScroll.update(level, DT)
        for _, pa in ipairs(level.players) do Interactions.run(pa, level.liveEntities, {}) end
        if each and each() then return true end
    end
end

local cases = {}
local icy

-- Las etapas de la campaña: las de cada zona y las de la que está en obras
local function allStages()
    local Z, out = require 'src/flappy/Zones', {}
    for z = 1, Z.count() do for _, id in ipairs(Z.get(z).stages) do out[#out + 1] = id end end
    for _, id in ipairs(Z.PENDING and Z.PENDING.stages or {}) do out[#out + 1] = id end
    if os.getenv('STAGE') then return { os.getenv('STAGE') } end
    return out
end

function cases.aleteo()
    local level = stage(40, nil, nil)
    local pa = player(level, 8 * T, 5 * T)
    step(level, 0.05)
    stub.state.jump_pressed = true
    step(level, DT)
    local v1 = pa.vy
    step(level, 0.1)
    stub.state.jump_pressed = true                   -- (otro aleteo en el aire: siempre se puede)
    step(level, DT)
    local v2 = pa.vy
    local vA = pa.vy
    step(level, 0.2)
    local g = (pa.vy - vA) / 0.2
    local tol = PlayerAdventure.FLY_GRAVITY * DT * 2
    check('aleteo', pa.flight and math.abs(v1 - PlayerAdventure.FLY_FLAP) <= tol and math.abs(v2 - PlayerAdventure.FLY_FLAP) <= tol
          and math.abs(g - PlayerAdventure.FLY_GRAVITY) < PlayerAdventure.FLY_GRAVITY * 0.05,
          ('vuela=%s; aleteo %.0f y otro en el aire %.0f (FLY_FLAP %d); gravedad %.0f (FLY_GRAVITY %d)'):format(
           tostring(pa.flight), v1, v2, PlayerAdventure.FLY_FLAP, g, PlayerAdventure.FLY_GRAVITY))
end

-- Mantiene la altura (aletea al bajar de `y`)
local function hover(pa, y) if pa.y > y and pa.vy > -100 then stub.state.jump_pressed = true end end

function cases.ventana()
    local level = stage(200, nil, 200)
    local pa = player(level, 6 * T, 5 * T)
    local a = level.autoScroll
    step(level, 0.5, function() hover(pa, 5 * T) end)
    local rel0 = pa.x - a.x
    step(level, 2, function() hover(pa, 5 * T) end)
    local drift = math.abs((pa.x - a.x) - rel0)
    stub.state.right = true
    local maxR = 0
    step(level, 3, function() hover(pa, 5 * T); maxR = math.max(maxR, pa.x - a.x) end)
    -- (velocidad EN PANTALLA a cada lado, a media ventana: hacia atrás, FLY_SPD + lo que avanza la ventana)
    local function screenSpeed(dir)
        clearInput()
        step(level, 0.6, function() hover(pa, 5 * T); if pa.x - a.x > a.W / 2 + 40 then stub.state.left = true end end)
        clearInput()
        while pa.x - a.x > a.W / 2 do step(level, DT, function() hover(pa, 5 * T); stub.state.left = true end) end
        clearInput()
        while pa.x - a.x < a.W / 2 - 200 do step(level, DT, function() hover(pa, 5 * T); stub.state.right = true end) end
        clearInput()
        stub.state[dir] = true
        step(level, 0.4, function() hover(pa, 5 * T) end)
        local r0 = pa.x - a.x
        step(level, 0.25, function() hover(pa, 5 * T) end)
        clearInput()
        return math.abs((pa.x - a.x) - r0) / 0.25
    end
    local vR = screenSpeed('right')
    local vL = screenSpeed('left')
    SPEEDS = ('en pantalla: derecha %.0f, izquierda %.0f px/s'):format(vR, vL)
    SPEED_OK = math.abs(vR - PlayerAdventure.FLY_SPD) < 25 and math.abs(vL - (PlayerAdventure.FLY_SPD + a.speed)) < 25
    stub.state.right = false
    stub.state.left = true
    local minL = math.huge
    step(level, 6, function() hover(pa, 5 * T); minL = math.min(minL, pa.x - a.x) end)
    clearInput()
    local ob = pa:getOuterBounds()
    check('ventana', SPEED_OK and a.state == 'run' and drift < 8 and maxR <= a.W + 1 and minL >= ob.w / 2 - a.speed * DT - 1 and not pa.dying,
          (SPEEDS .. '; quieto se aleja %.1f px de su sitio en la ventana; a la derecha llega a %.0f de %d; a la izquierda baja a %.0f (el borde, menos lo que avanza la ventana en un paso); vivo=%s'):format(
           drift, maxR, a.W, minL, tostring(not pa.dying)))
end

function cases.pilar()
    -- (un pilar entero en la columna 12, sin hueco a la altura del jugador)
    local level = stage(40, { { 12, 10, 0 } }, nil)
    local pa = player(level, 8 * T, 5 * T)
    local hp0 = pa.hp
    stub.state.right = true
    local hits, lastHp = 0, pa.hp
    step(level, 2, function()
        hover(pa, 5 * T)
        if pa.hp < lastHp then hits = hits + 1 end
        lastHp = pa.hp
    end)
    clearInput()
    check('pilar', hits == 1 and pa.hp == hp0 - 1 and pa.x > 13 * T and not pa.dying,
          ('golpes %d (vida %d → %d); pasa al otro lado: x %.0f (pilar acaba en %d)'):format(hits, hp0, pa.hp, pa.x, 12 * T))
end

-- META (el usuario, 2026-12-23: «el monstruito no tiene una animación de victoria, simplemente se cae y ya»): se queda en el aire
-- donde ganó y celebra con la pose de victoria de Aventura; también si ganó cayendo a plomo, abajo del todo o atrapado
function cases.victoria()
    local PS = require 'src/player/PlayerSprite'
    local bad, said = {}, {}
    for _, c in ipairs({ { 'volando', 5 * T, 0 }, { 'cayendo', 6 * T, 900 }, { 'abajo', 11 * T + 10, 300 }, { 'en el lodo', 10 * T, 0, true } }) do
        local level = stage(40, nil, 60, true)
        if c[4] then muddy(level) end
        local pa = player(level, 8 * T, c[2])
        if c[4] then step(level, 1.2) end
        pa.vy = c[3]
        local y0, hp0, lo = math.min(pa.y, 10 * T), pa.hp, 0
        pa.victory = true; pa:grantInvulnerability(5)
        local pose = true
        stub.state.right = true                              -- (sin mando: ni a los lados ni aletear)
        step(level, 2.6, function() pose = pose and pa.frame == PS.VICTORY; lo = math.max(lo, pa.y - y0) end)
        clearInput()
        said[#said + 1] = ('%s: baja %.0f px'):format(c[1], lo)
        if not pose or lo > 1.2 * T or pa.y > 10 * T + 12 or pa.hp ~= hp0 or pa.inMud then
            bad[#bad + 1] = ('%s (pose=%s, y %.0f, atrapado=%s)'):format(c[1], tostring(pose), pa.y, tostring(pa.inMud))
        end
    end
    check('victoria', #bad == 0, table.concat(said, ' · ') .. (#bad > 0 and ('; MAL: ' .. table.concat(bad, ', ')) or '; celebra en el aire'))
end

-- Sin suelo: caer por el borde de abajo quita 1 una vez, invulnerable después, y lo devuelve al nivel de un bote
function cases.fondo()
    local level = stage(40, nil, nil, true)
    local bottom = level.heightPx
    local pa = player(level, 8 * T, 8 * T)
    local hp0, hitAt, inv, maxY, t = pa.hp, nil, false, 0, 0
    local backIn, hits, lastHp = false, 0, pa.hp
    -- (cae sin aletear durante la invulnerabilidad del golpe: el borde lo devuelve sin volver a quitarle)
    step(level, 1.5, function()
        t = t + DT
        maxY = math.max(maxY, pa.y)
        if pa.hp < lastHp then hits = hits + 1; lastHp = pa.hp end
        if hits > 0 and not hitAt then hitAt, inv = t, pa:isInvulnerable() end
        if hitAt and pa.y + pa:getOuterBounds().h / 2 < bottom then backIn = true end
    end)
    -- (se hunde hasta que de la cabeza solo se ve lo de arriba: la coronilla dentro de la pantalla y más hondo que el borde antiguo)
    local depth, screenBottom = pa.flightEdgeDepth(level), math.max(bottom, WINDOW_H)
    local headTop = maxY - 8 * PLAYER_SCALE
    local okDepth = maxY >= bottom and maxY >= depth and maxY <= depth + 16 and headTop < screenBottom
        and headTop >= screenBottom - 4 * PLAYER_SCALE      -- (un paso cayendo a lo más rápido: 900 px/s)
    check('fondo', hits == 1 and pa.hp == hp0 - 1 and inv and backIn and okDepth and not pa.dying and pa.y < bottom + 2 * T,
          ('cae por el borde (y %d): golpes %d (vida %d → %d), invulnerable después=%s, vuelve entero al nivel=%s; se hunde hasta y %.0f (solo asoma la coronilla: tope del sprite en %.0f de %d en pantalla)'):format(
           bottom, hits, hp0, pa.hp, tostring(inv), tostring(backIn), maxY, headTop, screenBottom))
    -- sin aletear, nunca una cadena: en 4 s, un golpe por invulnerabilidad como mucho y sigue vivo dentro del nivel
    local lv2 = stage(40, nil, nil, true)
    local pb = player(lv2, 8 * T, 8 * T)
    pb.hp = 9
    local n, last = 0, pb.hp
    step(lv2, 4, function() if pb.hp < last then n = n + 1; last = pb.hp end end)
    local maxHits = math.ceil(4 / 1.6)
    check('fondo', n >= 1 and n <= maxHits and not pb.dying and pb.y < lv2.heightPx + 2 * T,
          ('4 s cayendo sin aletear: %d golpes (como mucho %d: uno por invulnerabilidad), vivo=%s'):format(n, maxHits, tostring(not pb.dying)))
end

-- Un bloque SÓLIDO debajo (el soporte de un lanzarredes): posarse en él quita 1 y bota hacia arriba
function cases.soporte()
    local level = stage(40, nil, nil, true)
    for r = 9, 11 do level.tiles[r][8] = MOUNT; level.tiles[r][9] = MOUNT end
    local pa = player(level, 8.5 * T, 6 * T)
    local hp0, minVy, hitAt = pa.hp, 0, nil
    step(level, 1.0, function()
        if pa.hp < hp0 and not hitAt then hitAt = true end
        if hitAt then minVy = math.min(minVy, pa.vy) end
    end)
    local def = level:getDef(8, 10)
    check('soporte', def.name == 'mount' and def.collision == 'solid' and pa.hp == hp0 - 1 and minVy < -300 and not pa.dying,
          ('tile %s (%s); vida %d → %d; bote hacia arriba %.0f px/s'):format(def.name, def.collision, hp0, pa.hp, minVy))
end

function cases.reaparece()
    -- (pilar en la columna donde se reaparece: un tercio de la ventana, columna 7)
    local level = stage(60, { { 7, 2, 2 } }, 200)
    local pa = player(level, 6 * T, 3 * T)
    step(level, 0.1, function() hover(pa, 3 * T) end)
    local x, y = AutoScroll.respawnPoint(level)
    local def = level:getDef(math.floor(x / T) + 1, math.floor(y / T) + 1)
    check('reaparece', x and def.collision == 'none' and not def.mat.contact and y < 9 * T,
          ('punto (%.0f, %.0f): casilla %s, por encima del suelo'):format(x or -1, y or -1, def.name))
end

function cases.exclusivo()
    local function warns(flappy)
        local m = Model.new and Model.new(20, 11) or nil
        if not m then
            m = Model.fromData({ name = 't', width = 20, height = 11, playerStart = { 2, 5 }, tiles = (function()
                local t = {}
                for r = 1, 11 do t[r] = {}; for c = 1, 20 do t[r][c] = 0 end end
                return t end)(), entities = {} }, nil)
        end
        m.tiles[3][10] = PILLAR
        m.flappy = flappy or nil
        local n = 0
        for _, w in ipairs(m:validate()) do if w[1] == 'error' and w[2]:find('exclusiva', 1, true) then n = n + 1 end end
        return n
    end
    local normal, flappy = warns(false), warns(true)
    check('exclusivo', normal == 1 and flappy == 0, ('pilar: error en un nivel normal=%d; en uno Flappy=%d'):format(normal, flappy))
    -- (una ENTIDAD exclusiva de Flappy: un tipo de usar y tirar registrado aquí)
    local ET = require 'src/world/entities/base/EntityTypes'
    local Entity = require 'src/world/entities/base/Entity'
    if not ET.get('_t_flappy') then
        ET.register({ name = '_t_flappy', label = 'prueba', category = 'Flappy', flappyOnly = true,
                      class = Entity.extend(Entity, {}) })
    end
    local function entWarns(fl)
        local m = Model.new(20, 11)
        m.entities[#m.entities + 1] = { type = '_t_flappy', col = 10, row = 5, props = {} }
        m.flappy = fl or nil
        local n = 0
        for _, w in ipairs(m:validate()) do if w[1] == 'error' and w[2]:find('exclusiv', 1, true) then n = n + 1 end end
        return n
    end
    local en, ef = entWarns(false), entWarns(true)
    check('exclusivo', en == 1 and ef == 0, ('entidad: error en un nivel normal=%d; en uno Flappy=%d'):format(en, ef))
end

function cases.normal()
    local level = stage(40, nil, nil, false)
    local pa = player(level, 8 * T, 8 * T)
    step(level, 0.6)
    stub.state.jump_pressed = true
    step(level, DT)
    local v1 = pa.vy
    check('normal', not pa.flight and math.abs(v1 - ADV_JUMP_VEL) < 60,
          ('vuela=%s; salta %.0f (ADV_JUMP_VEL %d)'):format(tostring(pa.flight), v1, ADV_JUMP_VEL))
end

-- El hueco de una columna de pilar: el tramo libre (ni pilar ni sólido) que no toca un bloque sólido; si hay varios, el que
-- tiene pilar arriba y abajo (un tocón sobre la piedra de una cornisa —flappy_lib.slalom— deja encima un tramo pegado al
-- techo que no es el hueco) → arriba, abajo (px) o nil
local rawGap
-- El hueco de una columna, menos los goterones de resina que tiene dentro (el piloto los ve; BLIND=1: no)
local function columnGap(level, c)
    local a, b = rawGap(level, c)
    if a and not os.getenv('BLIND') then
        for _, e in ipairs(level.liveEntities or {}) do
            if e.def.name == 'resin' and e.col == c then
                if e.props.side == 'up' then a = math.max(a, (e.row - 1 + e.props.rows) * T) elseif e.props.side == 'down' then b = math.min(b, (e.row - 1) * T) end
            end
        end
    end
    return a, b
end
function rawGap(level, c)
    local H = level.tileH
    local function solid(cc, r) return r >= 1 and r <= H and level:getDef(cc, r).collision == 'solid' end
    local first
    local r = 1
    while r <= H do
        if level:getTile(c, r) ~= PILLAR_ID and not solid(c, r) then
            local top = r
            while r + 1 <= H and level:getTile(c, r + 1) ~= PILLAR_ID and not solid(c, r + 1) do r = r + 1 end
            if not solid(c, top - 1) and not solid(c, r + 1) then
                if top > 1 and r < H then return (top - 1) * T, r * T end
                first = first or { (top - 1) * T, r * T }
            end
        end
        r = r + 1
    end
    if first then return first[1], first[2] end
end

-- El hueco del siguiente pilar por delante de x: arriba y abajo en px (nil = no hay más). El hueco es el tramo de filas
-- libres (ni pilar ni sólido) que no toca un bloque sólido: un túnel de arriba (suelo de bloques: las etapas del Valle)
-- no cuenta como hueco. Sin suelo: los pilares van de la fila 1 a la última (level.tileH)
local function nextGap(level, x)
    local c0, H = math.floor(x / T) + 1, level.tileH
    local function solid(c, r) return r >= 1 and r <= H and level:getDef(c, r).collision == 'solid' end
    for c = c0, level.tileW do
        if level:getTile(c, 1) == PILLAR_ID or level:getTile(c, H) == PILLAR_ID then
            local a, b = columnGap(level, c)
            if a then return a, b, c end
        end
    end
end

-- El hueco de la columna c (si es de pilar), con la misma regla que nextGap → arriba, abajo (px) o nil
local function gapAt(level, c)
    local H = level.tileH
    if c < 1 or c > level.tileW or not (level:getTile(c, 1) == PILLAR_ID or level:getTile(c, H) == PILLAR_ID) then return nil end
    return columnGap(level, c)
end

-- La altura a la que apunta el piloto: el hueco que viene y, si hay varias columnas de pilar seguidas (un PASILLO) en lo
-- que toca recorrer enseguida (de 40 px detrás a 110 px delante), lo que tienen en común; si no tienen nada en común, la
-- primera (y luego la siguiente)
local function pilotTarget(level, x, skip)
    local top, bot
    for c = math.floor((x - 40) / T) + 1, math.floor((x + 110) / T) + 1 do
        local a, b
        if not (skip and skip(c)) then a, b = gapAt(level, c) end
        if a then
            if not top then top, bot = a, b
            elseif math.max(top, a) < math.min(bot, b) - 70 then top, bot = math.max(top, a), math.min(bot, b) end
        end
    end
    if not top then top, bot = nextGap(level, x - 40) end
    return top and (top + bot) / 2 + 20 or 5 * T
end

-- ¿Una red a punto de dar? Lo que haría un jugador: un lanzarredes que BRILLA muy cerca por delante (menos de 2,6
-- casillas) → 'go' (pasar deprisa antes de que dispare); algo más lejos (hasta 4) → 'wait' (quedarse atrás); una red que
-- ya sube por debajo y por delante (hasta 3,5 casillas) → 'wait'; justo debajo o ya detrás → 'go' / nil
local shielded
local function netDanger(level, pa)
    for _, e in ipairs(level.liveEntities) do
        if e.alive and e.def and not shielded(level, e, pa) then
            local dx = e.x - pa.x
            if e.def.name == 'netlauncher' and e.state == 'aim' and dx > -T and dx < 4 * T then
                return dx < 2.6 * T and 'go' or 'wait'
            end
            if e.def.name == 'netshot' and e.state == 'fly' and e.up and e.y > pa.y - T and dx > -T and dx < 3.5 * T then
                return dx < 0.3 * T and 'go' or 'wait'
            end
        end
    end
end

-- Medidas del monstruo en vuelo (px desde su centro pa.y): la caja de fuera (la que se posa en lo sólido) de -27 a +48; la
-- de dentro (la que toca los pilares) de -14 a +35. Un aleteo sube FLY_FLAP² / (2·FLY_GRAVITY) = 75 px
local OUT_UP, OUT_DN, IN_UP, IN_DN = 26.9, 48, 13.8, 35
local ARC = PlayerAdventure.FLY_FLAP ^ 2 / (2 * PlayerAdventure.FLY_GRAVITY)

-- La fila de la PIEDRA de una cornisa / un túnel en la columna c (un bloque sólido en la fila 4 o más abajo, sin nada
-- sólido encima; los soportes de los lanzarredes, de la fila 10 abajo, no cuentan) o nil
local function ledgeRow(level, c)
    for r = 4, level.tileH - 2 do
        if level:getDef(c, r).collision == 'solid' then
            for rr = 1, r - 1 do if level:getDef(c, rr).collision == 'solid' then return nil end end
            return r
        end
    end
end

-- Los tramos de cornisa / túnel de un nivel: { c0, c1, row, band, cols } — cols[c] = { top, bot }: el sitio (px) que le
-- queda al CENTRO del monstruo en la columna c encima de la piedra sin posarse en ella ni tocar un pilar (las estalactitas
-- y los tocones de arriba bajan `top`; los tocones de abajo, sobre la piedra —flappy_lib.slalom—, suben `bot`; el techo
-- del nivel solo para); band = el más estrecho de todos
local function ledges(level)
    local out, cur = {}, nil
    for c = 1, level.tileW do
        local R = ledgeRow(level, c)
        if R and cur and cur.row == R and cur.c1 == c - 1 then cur.c1 = c
        elseif R then cur = { c0 = c, c1 = c, row = R }; out[#out + 1] = cur
        else cur = nil end
    end
    for _, L in ipairs(out) do
        L.cols, L.band, L.bot = {}, math.huge, (L.row - 1) * T - OUT_DN
        for c = L.c0, L.c1 do
            local r = 1
            while r < L.row and level:getTile(c, r) == PILLAR_ID do r = r + 1 end
            local b = L.row - 1
            while b > r and level:getTile(c, b) == PILLAR_ID do b = b - 1 end
            local top = r > 1 and (r - 1) * T + IN_UP or OUT_UP
            local bot = b < L.row - 1 and math.min(L.bot, b * T - IN_DN) or L.bot
            L.cols[c] = { top = top, bot = bot }
            L.band = math.min(L.band, bot - top)
        end
    end
    return out
end

-- ¿Hay algo sólido entre la entidad y el jugador en la columna de ella? (la piedra de una cornisa para las redes)
shielded = function(level, e, pa)
    local c = math.floor(e.x / T) + 1
    local r0, r1 = math.floor(math.min(e.y, pa.y) / T) + 1, math.floor(math.max(e.y, pa.y) / T) + 1
    for r = r0 + 1, r1 - 1 do if level:getDef(c, r).collision == 'solid' then return true end end
    return false
end

-- EL PANTANO: qué haría un jugador con lianas, faroles y burbujas a la vista. Prueba a seguir igual, correr o esperar, y a
-- pasar más arriba o más abajo, imaginando 1,4 s de cada cosa; se queda con la que menos golpes se lleva → dirección, altura
local function swampPlan(level, pa, target, hunting)
    local a = level.autoScroll
    local ws = a.state == 'run' and a.speed or 0
    local vines, lamps, bubbles, saws, drops, spurts, lights, shots, fish, spouts, boats, swells = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
    for _, e in ipairs(level.liveEntities) do
        if e.alive and math.abs(e.x - pa.x) < 13 * T then
            local k = e.def.name
            if k == 'vine' and e.state == 'swing' then vines[#vines + 1] = e
            elseif k == 'sawblade' then saws[#saws + 1] = e
            elseif k == 'logchute' then drops[#drops + 1] = e
            elseif k == 'icespike' or k == 'frostjet' then spurts[#spurts + 1] = e
            elseif k == 'searchlight' then lights[#lights + 1] = e
            elseif k == 'iceshot' and e.state == 'fly' then shots[#shots + 1] = e
            elseif k == 'cannonball' and e.state == 'fly' then shots[#shots + 1] = e
            elseif k == 'leapfish' then fish[#fish + 1] = e
            elseif k == 'waterspout' then spouts[#spouts + 1] = e
            elseif k == 'gunboat' then boats[#boats + 1] = e
            elseif k == 'sparklamp' then lamps[#lamps + 1] = e
            elseif k == 'gasbubble' and (e.state == 'rise' or e.state == 'grow') then bubbles[#bubbles + 1] = e end
        end
    end
    for _, e in ipairs(level.liveEntities) do if e.def and e.def.name == 'swell' then swells[#swells + 1] = e end end
    -- (el Océano: hasta dónde llega el mar en x dentro de t s; se vuela por encima, aunque el hueco siga más abajo)
    local sea0 = level.heightPx - 30
    local function seaAt(x, t)
        local up = 0
        for _, s in ipairs(swells) do up = math.max(up, s:seaLift(x, t)) end
        return sea0 - up
    end
    local function dry(y, x, t)
        if #swells == 0 then return y end
        return math.min(y, math.min(seaAt(x, t), seaAt(x + 40, t + 0.25)) - 62)
    end
    if #vines + #lamps + #bubbles + #saws + #drops + #spurts + #lights + #shots + #fish + #spouts + #boats + #swells == 0 then return 0, target end
    local LT = #lamps > 0 and lamps[1].T
    -- (¿el farol chispea dentro de t segundos? con su reloj, ±0,1 s)
    local function sparks(l, t)
        local s0
        if l.state == 'spark' then s0 = -l.deadTimer elseif l.state == 'aim' then s0 = LT.AIM_T - l.deadTimer
        else s0 = l.waitT + LT.AIM_T end
        return t > s0 - 0.1 and t < s0 + LT.SPARK_T + 0.1
    end
    -- (con un tronco encima o a menos de tres columnas, la altura es la de su hueco: solo correr o esperar)
    local near = false
    for c = math.floor((pa.x - 50) / T) + 1, math.floor((pa.x + 180) / T) + 1 do if gapAt(level, c) then near = true end end
    local best, bd, bt, key = math.huge, 0, target, nil
    for _, dir in ipairs({ 0, 1, -1 }) do
        for _, dy in ipairs(near and { 0 } or { 0, -1.5 * T, 1.5 * T, -3 * T, 3 * T }) do
            local x, y, ax = pa.x, pa.y, a.x
            local soon = {}                                             -- (las balas que aún no han salido: { t, x, y, vx, vy })
            local tgt = math.max(1.2 * T, math.min(8.8 * T, target + dy))
            local cost = math.abs(dir) * 0.05 + math.abs(dy) / T * 0.04
            for i = 1, #spurts + #fish + #spouts + #swells > 0 and not hunting and 26 or 14 do      -- (el ritmo de una boca que muerde se ve desde lejos)
                local t = i * 0.1
                ax = ax + ws * 0.1
                x = x + (ws + dir * PlayerAdventure.FLY_SPD - (dir < 0 and ws or 0)) * 0.1
                x = math.max(ax + 40, math.min(ax + a.W - 40, x))
                -- (cerca del tronco siguiente ya vuelve a la altura de su hueco)
                local c1 = math.floor(x / T) + 1
                local aim = (gapAt(level, c1) or gapAt(level, c1 + 1) or gapAt(level, c1 + 2)) and target or tgt
                aim = dry(aim, x, t)
                y = y + math.max(-32, math.min(36, aim - 32 - y))      -- (aletea al bajar de tgt: vuela de tgt - 75 a tgt)
                local gt, gb = gapAt(level, math.floor((x + 30) / T) + 1)
                if gt and (y < gt + 45 or y > gb - 68) then cost = cost + 1.2 end
                for _, v in ipairs(vines) do
                    local vx, vy = v:swingAt(v.t + t)
                    if math.abs(vx - x) < 60 and math.abs(vy - y - 10) < 88 then cost = cost + 2 end
                end
                -- (la Taiga: la sierra, con su reloj; el tronco que avisa o cae, dónde estará)
                for _, s in ipairs(saws) do
                    local t0 = s.deadTimer
                    s.deadTimer = t0 + t
                    local bx, by = s:bladePos()
                    s.deadTimer = t0
                    if math.abs(bx - x) < 72 and math.abs(by - y) < 84 then cost = cost + 2 end
                end
                for _, d in ipairs(drops) do
                    local ft = d.state == 'fall' and d.deadTimer + t or d.state == 'warn' and d.deadTimer + t - d.WARN_T
                               or d.state == 'ready' and d.deadTimer + t - d.props.rest - d.WARN_T or -1
                    if ft > 0 and math.abs(d.x0 - x) < 85 and math.abs(d.y0 + d.V0 * ft + d.G * ft * ft / 2 - y) < 100 then cost = cost + 2 end
                end
                -- (la Tundra: lo que saldrá de un pilar, con su reloj; un tiro, dónde estará; la luz, dónde dará)
                for _, s in ipairs(spurts) do
                    if s:outIn(t) or s:outIn(t - 0.1) then
                        local ux, uy = s:dir()
                        local cx, cy, L = (s.col - 0.5) * T - ux * T / 2, (s.row - 0.5) * T - uy * T / 2, s:full()
                        local x0, x1 = math.min(cx, cx + ux * L) - (uy ~= 0 and s.HW or 0), math.max(cx, cx + ux * L) + (uy ~= 0 and s.HW or 0)
                        local y0, y1 = math.min(cy, cy + uy * L) - (ux ~= 0 and s.HW or 0), math.max(cy, cy + uy * L) + (ux ~= 0 and s.HW or 0)
                        if x > x0 - 40 and x < x1 + 40 and y > y0 - 38 and y < y1 + 48 then cost = cost + 2 end
                    end
                end
                for _, s in ipairs(shots) do
                    if math.abs(s.x + s.vx * t - x) < 62 and math.abs(s.y + s.vy * t + (s.g or 0) * t * t / 2 - y) < 66 then cost = cost + 2 end
                end
                for _, l in ipairs(lights) do
                    local a0, near2 = l:angleTo(x, y)
                    local c0, ang = l.clock, l.ang
                    if l.state == 'sweep' then l.clock = c0 + t; ang = l:sweepAngle(); l.clock = c0 end
                    if near2 and math.abs(a0 - ang) < l.HALF + 0.12 then cost = cost + 0.25 end
                end
                -- (el Océano: el pez y la tromba, con su reloj; el casco de un barco; el agua)
                for _, s in ipairs(fish) do
                    local k = s:outIn(t)
                    if k then
                        local fx, fy = s:arc(math.max(0, math.min(1, k)))
                        if math.abs(fx - x) < 62 and math.abs(fy - y) < 72 then cost = cost + 2 end
                    end
                end
                for _, s in ipairs(spouts) do
                    local k = s:outIn(t)
                    local L = s:full()
                    if k then
                        local fx = (s.col - 0.5) * T + (s.props.range or 0) * T * math.max(0, math.min(1, k))
                        local pd = math.abs(fx - x)
                        if pd < s.REACH then x = x + (fx > x and 1 or -1) * s.PULL * (1 - pd / s.REACH) * 0.1 end
                        if math.abs(fx - x) < 78 and y + 48 > seaAt(fx, t) - L then cost = cost + 2
                        elseif math.abs(fx - x) < 200 and y + 48 > seaAt(fx, t) - L - 40 then cost = cost + 0.15 end
                    end
                end
                for _, s in ipairs(boats) do if math.abs(s.x - x) < 90 and y > seaAt(s.x, t) - 100 then cost = cost + 2 end end
                -- (un barco que ya apunta tirará a donde estés entonces: no quedarse ahí)
                for _, s in ipairs(boats) do
                    local ft = s.state == 'aim' and s.AIM_T - s.deadTimer or math.max(0, s.waitT) + s.AIM_T
                    if s.props.gun ~= 'lob' and t >= ft and t < ft + 0.1 and s.x - x < s.AHEAD * T and s.x - x > -s.BEHIND * T then
                        local mx, my = s:muzzle()
                        local a0 = math.atan2(y - my, x - mx)
                        for i = s.props.gun == 'fan' and -1 or 0, s.props.gun == 'fan' and 1 or 0 do
                            soon[#soon + 1] = { t, mx, my, math.cos(a0 + i * s.SPREAD) * s.SPD, math.sin(a0 + i * s.SPREAD) * s.SPD }
                        end
                    end
                end
                for _, q in ipairs(soon) do
                    local dt2 = t - q[1]
                    if math.abs(q[2] + q[4] * dt2 - x) < 58 and math.abs(q[3] + q[5] * dt2 - y) < 62 then cost = cost + 1.5 end
                end
                if #swells > 0 and y + 40 > seaAt(x, t) then cost = cost + 1.5 end
                for _, l in ipairs(lamps) do
                    if (l.x - x) ^ 2 + (l.y - y) ^ 2 < (1.7 * T) ^ 2 and sparks(l, t) then cost = cost + 2 end
                end
                for _, b in ipairs(bubbles) do
                    local by = b.y - (b.state == 'rise' and 110 * t or 0)
                    local d2 = (b.x - x) ^ 2 + (by - y - 10) ^ 2
                    if d2 < 85 ^ 2 then cost = cost + 0.5 end
                    for _, l in ipairs(lamps) do
                        if d2 < (2.6 * T) ^ 2 and (l.x - b.x) ^ 2 + (l.y - by) ^ 2 < (1.9 * T) ^ 2 and sparks(l, t) then cost = cost + 1.5 end
                    end
                end
            end
            if pa.planKey == dir .. ',' .. dy then cost = cost - 0.4 end          -- (no cambiar de idea a cada paso)
            if cost < best then best, bd, bt, key = cost, dir, tgt, dir .. ',' .. dy end
        end
    end
    pa.planKey = key
    return bd, dry(bt, pa.x, 0.1)
end

-- Una SIERRA en una cornisa: correr, seguir o esperar, lo primero que no la toque en 1,4 s
local function sawPlan(level, pa, bot)
    local a = level.autoScroll
    local ws = a.state == 'run' and a.speed or 0
    local best, bd = math.huge, 0
    for _, dir in ipairs({ 0, 1, -1 }) do
        local x, ax, cost = pa.x, a.x, dir == (pa.sawDir or 0) and 0 or 0.4
        for i = 1, 16 do
            local t = i * 0.1
            ax = ax + ws * 0.1
            x = math.max(ax + 40, math.min(ax + a.W - 40, x + (ws + dir * PlayerAdventure.FLY_SPD - (dir < 0 and ws or 0)) * 0.1))
            for _, s in ipairs(level.liveEntities) do
                if s.def and s.def.name == 'sawblade' and s.alive and math.abs(s.x - x) < 80 then
                    local t0 = s.deadTimer
                    s.deadTimer = t0 + t
                    local bx, by = s:bladePos()
                    s.deadTimer = t0
                    if math.abs(bx - x) < 74 and by > bot - 160 and by < bot + 90 then cost = cost + 2 end
                end
            end
        end
        if cost < best then best, bd = cost, dir end
    end
    pa.sawDir = bd
    return bd
end

-- upper = la ruta de ARRIBA de cada cornisa / túnel (sin muros: se quitan, como si los hubiera roto la ráfaga): el
-- piloto sube antes de llegar (mira 6 casillas por delante) y vuela por encima de la piedra, a ras de lo más bajo que
-- puede (un aleteo le sube 75 px desde allí)
local function runStage(path, upper, motes)
    local level = Level.new(path)
    local es = {}
    for _, pl in ipairs(level.entities) do
        if not (upper and pl.type == 'crackwall') then es[#es + 1] = Entities.create(pl) end
    end
    for _, e in ipairs(es) do if e.wantsLevel then e.levelRef = level end end
    level.liveEntities, level.players = es, {}
    local sx, sy = level:getSpawnPx()
    local pa = player(level, sx, sy)
    local hp0, deaths, done, t = pa.hp, 0, false, 0
    local Ls = upper and ledges(level) or {}
    -- (la piedra por debajo de la fila 5 — la galería de abajo del Pantano —: por encima va la ruta principal, la de `etapa`)
    for i = #Ls, 1, -1 do if Ls[i].row > 5 then table.remove(Ls, i) end end
    for _, L in ipairs(Ls) do L.inside, L.above = 0, 0 end
    -- (dónde le dan: columna y qué, para el mensaje)
    local hits, takeDamage = {}, pa.takeDamage
    pa.takeDamage = function(self, ...)
        local inv = self:isInvulnerable()
        local r = takeDamage(self, ...)
        if not inv then hits[#hits + 1] = ('%d%s'):format(math.floor(self.x / T) + 1, debug.traceback():find('netshot', 1, true) and 'red' or (level.mud and self.lastHit and (':' .. self.lastHit.what) or '')); if os.getenv('TRACE') then print('GOLPE', path:match('[^/]+$'), hits[#hits], ('fila %.1f plan %s soltado hace %.1f s'):format(self.y / T + 1, tostring(self.planKey), t - (self.gasAt or -99))) end end
        return r
    end
    -- (tiempo de sobra: lo que tarda la cámara en recorrer la etapa + 30 s)
    local secs = level.tileW * T / level.autoScroll.speed + 30
    -- (la Taiga: cuántas veces le cae la nieve y se pega a la resina, columna a columna)
    local snows, stuck, hadSnow, hadResin = {}, {}, false, false
    step(level, secs, function()
        t = t + DT
        local sn, rs = (pa.snowLoad or 0) > 0, pa.resin ~= nil
        if sn and not hadSnow then snows[#snows + 1] = math.floor(pa.x / T) + 1 end
        if rs and not hadResin then stuck[#stuck + 1] = math.floor(pa.x / T) + 1 end
        hadSnow, hadResin = sn, rs
        if pa.dying then deaths = deaths + 1; return true end
        local target = pilotTarget(level, pa.x)
        local c = math.floor(pa.x / T) + 1
        -- (ruta de arriba: mientras pasa un pilar que no es de la cornisa, el hueco de ese pilar; si no, a ras de la piedra
        --  de la cornisa que viene o en la que está)
        local pillarNear = false
        if upper then
            for cc = math.floor((pa.x - 40) / T) + 1, math.floor((pa.x + 110) / T) + 1 do
                if gapAt(level, cc) and not ledgeRow(level, cc) then pillarNear = true end
            end
            if pillarNear then target = pilotTarget(level, pa.x, function(cc) return ledgeRow(level, cc) ~= nil end) end
        end
        for _, L in ipairs(Ls) do
            if not pillarNear and c + 6 >= L.c0 and c <= L.c1 then
                -- (a ras de la piedra; con un tocón de abajo en lo que toca recorrer enseguida, a ras de él)
                local bot = L.bot
                for cc = math.floor((pa.x - 40) / T) + 1, math.floor((pa.x + 110) / T) + 1 do
                    if L.cols[cc] then bot = math.min(bot, L.cols[cc].bot) end
                end
                target = bot - (tonumber(os.getenv('SKIM')) or 8)       -- (SKIM=px: a qué altura sobre la piedra)
            end
            if c > L.c1 then L.past = true end                        -- (ya la pasó: volver atrás a esperar no cuenta)
            if c >= L.c0 and c <= L.c1 and not L.past then
                L.inside = L.inside + 1
                if pa.y + OUT_DN <= (L.row - 1) * T then L.above = L.above + 1 end
            end
        end
        -- (motes = 'busca': se desvía a por la mota siguiente, si no tiene un pilar encima)
        if motes == 'busca' then
            local near, best = false, nil
            -- (aquí solo se juzgan los arcos; lo de lejos de ellos ya lo prueba `etapa`: allí, vida llena)
            local onArc = false
            for _, e in ipairs(level.entities) do if e.type == 'mote' and math.abs(e.col - c) <= 4 then onArc = true end end
            if not onArc then pa.hp = pa.hpMax end
            for cc = math.floor((pa.x - 40) / T) + 1, math.floor((pa.x + 100) / T) + 1 do if gapAt(level, cc) then near = true end end
            for _, e in ipairs(es) do
                if e.def.name == 'mote' and e.alive and e.state ~= 'dead' and e.x > pa.x - 10 and e.x < pa.x + 3 * T and (not best or e.x < best.x) then best = e end
            end
            if best and not near then target = best.y + 30 end
        end
        local plan = 0
        -- (el Pantano, ruta de arriba: aquí solo se juzgan las cornisas; lo de fuera de ellas ya lo prueba `etapa`: fuera, vida llena)
        local onLedge = false
        for _, L in ipairs(Ls) do if c + 7 >= L.c0 and c <= L.c1 then onLedge = true end end
        if upper and level.mud and not onLedge then pa.hp = pa.hpMax end
        if level.mud and not pillarNear and not onLedge then plan, target = swampPlan(level, pa, target, motes) end
        if onLedge and not pillarNear then plan = sawPlan(level, pa, target) end
        -- (dentro de una burbuja de gas: machaca, 7-8 pulsaciones por segundo, para salir a la altura del hueco)
        if pa.gasBubble then pa.gasAt = t end
        if pa.gasBubble then stub.state.jump_pressed = pa.y <= target + 160 and math.floor(t * 60) % 8 == 0
        elseif pa.resin then stub.state.jump_pressed = math.floor(t * 60) % 8 == 0
        elseif pa.inMud or pa.iceBlock then stub.state.jump_pressed = math.floor(t * 60) % 8 == 0
        -- (con nieve encima, sobre la piedra de una cornisa: se la sacude ya, que pesa)
        elseif onLedge and (pa.snowLoad or 0) > 0 then stub.state.jump_pressed = math.floor(t * 60) % 8 == 0
        elseif pa.y > target and pa.vy > -60 then stub.state.jump_pressed = true end
        local danger = netDanger(level, pa)
        if level.autoScroll.state == 'stop' then plan = 0 end
        stub.state.left = danger == 'wait' or plan < 0
        stub.state.right = danger == 'go' or plan > 0 or level.autoScroll.state == 'stop'      -- (la cámara se para al final: a la meta volando)
        local ob = pa:getOuterBounds()
        if level:triggerInBox(ob.x, ob.y, ob.w, ob.h, 'finish') then done = true; return true end
    end)
    clearInput()
    if os.getenv('TRACE') and #snows + #stuck > 0 then print(('TAIGA %s: nieve encima en %s; pegado en %s'):format(path:match('[^/]+$'), table.concat(snows, ' '), table.concat(stuck, ' '))) end
    if motes then
        local got, all = 0, 0
        for _, e in ipairs(es) do
            if e.def.name == 'mote' then all = all + 1; if not e.alive or e.state == 'dead' then got = got + 1 end end
        end
        local onArc = {}
        for _, h in ipairs(hits) do
            for _, e in ipairs(level.entities) do
                if e.type == 'mote' and math.abs(e.col - tonumber(h:match('^%d+'))) <= 4 then onArc[#onArc + 1] = h; break end
            end
        end
        return got, all, deaths, #onArc
    end
    local over, lmsg = true, {}
    for _, L in ipairs(Ls) do
        local ok = L.inside > 0 and L.above == L.inside and L.band >= ARC + 30
        over = over and ok
        lmsg[#lmsg + 1] = ('%d-%d piedra fila %d, sitio %.0f px (aleteo %.0f), por encima %d/%d'):format(L.c0, L.c1, L.row, L.band, ARC, L.above, L.inside)
    end
    check(upper and 'etapa_arriba' or 'etapa', level.flappy and level.autoScroll and done and deaths == 0 and over and (not upper or #Ls > 0),
          ('%s: nivel Flappy=%s con cámara=%s; llega a la meta SIN CARGA=%s en %.1f s; vida %d → %d; muertes %d; golpes en las columnas: %s%s'):format(
           path:match('[^/]+$'), tostring(level.flappy), tostring(level.autoScroll ~= nil), tostring(done), t, hp0, pa.hp, deaths,
           #hits > 0 and table.concat(hits, ' ') or 'ninguno', upper and ('; rutas de arriba: ' .. (#Ls > 0 and table.concat(lmsg, ' · ') or 'NINGUNA')) or ''))
end

-- La etapa de prueba y las del Valle: el piloto sencillo, SIN usar el ataque especial, llega a la meta sin morir (la ruta
-- principal nunca depende de romper un muro)
function cases.etapa()
    runStage('assets/levels/_flappy_vuelo.json')
    runStage('assets/levels/_flappy_pantano.json')
    runStage('assets/levels/_flappy_desierto.json')
    runStage('assets/levels/_flappy_taiga.json')
    runStage('assets/levels/_flappy_tundra.json')
    runStage('assets/levels/_flappy_oceano.json')
    for _, id in ipairs(allStages()) do runStage('assets/levels/' .. id .. '.json') end
end

-- Las RUTAS DE ARRIBA de las etapas del Valle (cornisas, túneles, galerías, con los muros ya rotos) se pueden volar: el
-- piloto las recorre enteras por encima de la piedra, sin posarse, y llega a la meta sin morir; el sitio encima de la
-- piedra deja al menos un aleteo + 30 px (el usuario, 2026-11-11: con la piedra en la fila 4 era imposible)
function cases.etapa_arriba()
    for _, id in ipairs(allStages()) do
        local lv = Level.new('assets/levels/' .. id .. '.json')
        if #ledges(lv) > 0 then runStage('assets/levels/' .. id .. '.json', true) end
    end
end

-- Las MOTAS: se cogen desviándose, sin morir
function cases.motas()
    for _, id in ipairs(allStages()) do
        local path = 'assets/levels/' .. id .. '.json'
        local got, all, deaths, hits = runStage(path, nil, 'busca')
        local passing = runStage(path, nil, 'pasa')
        check('motas', all > 0 and got >= all * 0.8 and deaths == 0 and hits == 0 and passing <= all * 2 / 3,
              ('%s: yendo a por ellas %d de %d (muertes %d, golpes en los arcos %d); sin desviarse %d'):format(id, got, all, deaths, hits, passing))
    end
end

-- CARGAS para cada jaula y cada muro de las etapas del Valle: la ráfaga gasta TODA la carga (power = la carga, hasta
-- CHARGE_MAX) y la jaula o el muro la paran aunque no llegue (`minCharge`: jaula 1, muro 2 por defecto). Recorriendo la
-- etapa de izquierda a derecha y disparando a TODO lo anterior que se pudiera abrir, las cargas cogidas desde el último
-- disparo tienen que llegar a lo que pide. Con dos rutas (cornisa / túnel) se sigue una: la de arriba si lo que se mira
-- está arriba, si no la de abajo (lo de la otra ruta no se coge ni se dispara). Empates de columna: el disparo antes
function cases.cargas()
    local bad, msgs = 0, {}
    for _, id in ipairs(allStages()) do
        local lv = Level.new('assets/levels/' .. id .. '.json')
        local rangeOf = {}
        for i, L in ipairs(ledges(lv)) do for c = L.c0, L.c1 do rangeOf[c] = { id = i, row = L.row } end end
        local items = {}
        for _, e in ipairs(lv.entities) do
            local kind = e.type == 'flapcharge' and 'charge' or ((e.type == 'cage' or e.type == 'crackwall') and 'target')
            if kind then
                local rg = rangeOf[e.col]
                items[#items + 1] = { kind = kind, col = e.col, type = e.type, rid = rg and rg.id,
                                      side = rg and (e.row < rg.row and 'up' or 'down'),
                                      need = (e.props and e.props.breakBy == 'blast' and 1) or (e.props and e.props.minCharge) or (e.type == 'cage' and 1 or 2) }
            end
        end
        table.sort(items, function(a, b)
            if a.col ~= b.col then return a.col < b.col end
            return a.kind == 'target' and b.kind ~= 'target'
        end)
        local parts = {}
        for _, tg in ipairs(items) do
            if tg.kind == 'target' then
                local function onPlan(e)
                    if not e.rid then return true end
                    if tg.rid == e.rid and tg.side == 'up' then return e.side == 'up' end
                    return e.side == 'down'
                end
                local pool = 0
                for _, e in ipairs(items) do
                    if e == tg then break end
                    if onPlan(e) then
                        if e.kind == 'charge' then pool = math.min(PlayerAdventure.CHARGE_MAX, pool + 1)
                        elseif pool >= e.need then pool = 0 end
                    end
                end
                local ok = pool >= tg.need
                if not ok then bad = bad + 1 end
                parts[#parts + 1] = ('%s %d%s pide %d tiene %d%s'):format(tg.type == 'cage' and 'jaula' or 'muro', tg.col,
                                                                      tg.side == 'up' and ' (arriba)' or '', tg.need, pool, ok and '' or ' FALTA')
            end
        end
        msgs[#msgs + 1] = id .. ': ' .. table.concat(parts, ', ')
    end
    check('cargas', bad == 0, table.concat(msgs, ' | '))
end

function cases.carga()
    local ents = {}
    for i = 0, 5 do ents[#ents + 1] = { type = 'flapcharge', col = 10 + i * 2, row = 5, props = {} } end
    local level = stage(40, nil, nil, true, ents)
    local pa = player(level, 8 * T, 4.5 * T)
    local c0 = pa.charge
    stub.state.right = true
    step(level, 3, function() hover(pa, 4.5 * T) end)
    clearInput()
    local got = pa.charge
    pa:die(nil, true)
    step(level, 2)
    pa:respawn()
    check('carga', c0 == 0 and got == PlayerAdventure.CHARGE_MAX and PlayerAdventure.CHARGE_MAX == 5 and pa.charge == got,
          ('al empezar %s; tras 6 cargas %s (máximo %s); tras morir y reaparecer %s'):format(
           tostring(c0), tostring(got), tostring(PlayerAdventure.CHARGE_MAX), tostring(pa.charge)))
end

function cases.ataque()
    -- sin carga: nada
    local level = stage(40, nil, nil, true)
    local pa = player(level, 8 * T, 4.5 * T)
    step(level, 0.1, function() hover(pa, 4.5 * T) end)
    stub.state.special_pressed = true
    step(level, DT)
    local none = #(pa.bursts or {}) == 0 and pa.charge == 0
    -- con carga 3: una ráfaga, la carga a 0, un Gummy volando 4 casillas delante muere; un pilar en medio no la para
    local lv2 = stage(40, { { 10, 10, 0 } }, nil, true,
        { { type = 'gummy', col = 13, row = 5, props = { movement = 'fly', speed = 0 } } })
    local pa2 = player(lv2, 7 * T, 4.5 * T)
    pa2.charge = 3
    local g = lv2.liveEntities[1]
    step(lv2, 0.1, function() hover(pa2, 4.5 * T) end)
    stub.state.special_pressed = true
    step(lv2, DT)
    local fired = #(pa2.bursts or {}) == 1 and pa2.charge == 0 and pa2.bursts[1].power == 3
    step(lv2, 1, function() hover(pa2, 4.5 * T) end)
    local killed = tostring(g.state):find('dead') ~= nil or not g.alive
    -- un bloque sólido 3 casillas delante la para
    local lv3 = stage(40, nil, nil, true)
    for r = 1, 11 do lv3.tiles[r][12] = require('src/world/tiles/TileCodec').encode(1) end
    local pa3 = player(lv3, 8 * T, 4.5 * T)
    pa3.charge = 2
    step(lv3, 0.1, function() hover(pa3, 4.5 * T) end)
    stub.state.special_pressed = true
    step(lv3, DT)
    local b = pa3.bursts and pa3.bursts[1]
    local maxX = 0
    step(lv3, 1, function()
        hover(pa3, 4.5 * T)
        local bb = pa3.bursts and pa3.bursts[1]
        if bb then maxX = math.max(maxX, bb.x) end
    end)
    local stopped = b ~= nil and maxX <= 11 * T + 1 and #pa3.bursts == 0
    clearInput()
    check('ataque', none and fired and killed and stopped,
          ('sin carga no pasa nada=%s; con 3: una ráfaga de 3 y carga a 0=%s; el Gummy tras el pilar muere=%s; el bloque la para (llega a %.0f, bloque en %d)=%s'):format(
           tostring(none), tostring(fired), tostring(killed), maxX, 11 * T, tostring(stopped)))
    -- la dirección: sin haberse movido, a la derecha (la de antes); tras ir a la izquierda y soltar, a la izquierda
    local right = b ~= nil and b.dir == 1 and pa3.facing == 1
    local lv4 = stage(40, nil, nil, true,
        { { type = 'gummy', col = 12, row = 5, props = { movement = 'fly', speed = 0 } } })
    local pa4 = player(lv4, 22 * T, 4.5 * T)
    local g4 = lv4.liveEntities[1]
    pa4.charge = 2
    stub.state.left = true
    step(lv4, 0.4, function() hover(pa4, 4.5 * T) end)
    clearInput()
    step(lv4, 0.3, function() hover(pa4, 4.5 * T) end)               -- (ya sin pulsar nada)
    local x0 = pa4.x
    stub.state.special_pressed = true
    step(lv4, DT)
    local b4 = pa4.bursts and pa4.bursts[1]
    local bx0 = b4 and b4.x
    step(lv4, 0.15, function() hover(pa4, 4.5 * T) end)
    local wentLeft = b4 ~= nil and b4.dir == -1 and bx0 < x0 and b4.x < bx0 - 100 and pa4.facing == -1
    step(lv4, 1, function() hover(pa4, 4.5 * T) end)
    local killedL = tostring(g4.state):find('dead') ~= nil or not g4.alive
    clearInput()
    check('ataque', right and wentLeft and killedL,
          ('sin moverse sale a la derecha=%s; tras ir a la izquierda y soltar sale a la izquierda (x %.0f → %.0f, mira a %s)=%s; el Gummy de la izquierda muere=%s'):format(
           tostring(right), bx0 or -1, b4 and b4.x or -1, tostring(pa4.facing), tostring(wentLeft), tostring(killedL)))
end

-- Dispara con `power` contra lo que haya delante (a la altura y) y deja volar la ráfaga 1 s
local function shoot(level, pa, power, y)
    pa.charge = power
    step(level, 0.1, function() hover(pa, y) end)
    stub.state.special_pressed = true
    step(level, 1, function() hover(pa, y) end)
    clearInput()
end

function cases.jaula()
    local lv = stage(40, nil, nil, true, { { type = 'cage', col = 13, row = 5, props = { minCharge = 2 } } })
    local c = lv.liveEntities[1]
    local pa = player(lv, 7 * T, 4.5 * T)
    shoot(lv, pa, 1, 4.5 * T)
    local weak = c.state == 'closed' and not c.rescuedNow and #(pa.bursts or {}) == 0
    shoot(lv, pa, 3, 4.5 * T)
    local opened = c.state == 'open' and c.rescuedNow == true
    -- una jaula ya liberada en una partida TERMINADA (`freed`) sale vacía
    local lv2 = stage(40, nil, nil, true, { { type = 'cage', col = 13, row = 5, props = {} } })
    lv2.liveEntities[1].freed = true
    step(lv2, 0.1)
    local empty = lv2.liveEntities[1].state == 'empty'
    check('jaula', weak and opened and empty,
          ('mínimo 2 con potencia 1: cerrada y para la ráfaga=%s; con 3: abierta=%s; ya liberada: vacía=%s'):format(
           tostring(weak), tostring(opened), tostring(empty)))
end

-- LANZARREDES (docs/design/flappy-plan-5b-valley.md, tarea 2): torreta en su soporte (col 12, fila 9; el soporte en las 10-11) que, tras brillar, dispara
-- una red recta hacia arriba
function cases.lanzarredes()
    local NL = require('src/world/entities/types/traps/netlauncher').class
    local Difficulty = require 'src/core/Difficulty'
    local TT = NL.T
    local function mk(px, py, row)
        local lv = stage(80, nil, nil, true, { { type = 'netlauncher', col = 12, row = row or 9, props = {} } })
        lv.tiles[10][12], lv.tiles[11][12] = MOUNT, MOUNT          -- (su soporte, hasta el borde de abajo)
        local l
        for _, e in ipairs(lv.liveEntities) do if e.def.name == 'netlauncher' then l = e end end
        local nets = {}
        for _, e in ipairs(lv.liveEntities) do if e.def.name == 'netshot' then nets[#nets + 1] = e end end
        return lv, l, nets, player(lv, px, py)
    end
    local function anyNet(nets) for _, n in ipairs(nets) do if n.alive then return n end end end
    -- 1. a más de una pantalla: no dispara nunca
    local lv, l, nets, pa = mk(60 * T, 4.5 * T)
    local firedFar = false
    step(lv, 9, function() hover(pa, 4.5 * T); if l.state ~= 'idle' or anyNet(nets) then firedFar = true end end)
    -- 2. cerca (de lado): brilla TT.AIM_T s y dispara recta hacia arriba a NET_SPD
    local lv2, l2, nets2, pa2 = mk(8 * T, 4.5 * T)
    pa2.hp = 99
    local aimAt, fireAt, n, x0, y0, t0
    local t = 0
    step(lv2, 6, function()
        hover(pa2, 4.5 * T)
        t = t + DT
        if not aimAt and l2.state == 'aim' then aimAt = t end
        n = anyNet(nets2)
        if n and not fireAt then fireAt = t; x0, y0 = n.x, n.y end
        if n and fireAt and not t0 and t > fireAt + 0.2 then t0 = t; n.mark = { n.x, n.y } end
        return t0 ~= nil
    end)
    local up = n and n.mark and n.up == true and math.abs(n.x - x0) < 1 and (n.mark[2] - y0) < -TT.NET_SPD * 0.1
    local telegraph = aimAt and fireAt and math.abs((fireAt - aimAt) - TT.AIM_T) < 0.1
    local slots = #nets2 == TT.NET_POOL
    -- 3. un jugador justo encima: −1 de vida y ctrlLock; la red le envuelve
    local lv3, l3, nets3, pa3 = mk(12 * T - 32, 3.5 * T)
    local hp0 = pa3.hp
    local locked, vxAtHit = false, nil
    step(lv3, 5, function()
        hover(pa3, 3.5 * T)
        if (pa3.ctrlLockT or 0) > 0 then locked, vxAtHit = true, pa3.vx end
        return locked
    end)
    local noShove = vxAtHit ~= nil and math.abs(vxAtHit) < 1          -- (una red hacia arriba no empuja de lado)
    local hit = pa3.hp == hp0 - 1 and locked and noShove
    -- 4. la ráfaga (potencia 1) la revienta
    local lv4, l4, nets4, pa4 = mk(7 * T, 4.5 * T, 5)       -- (a la altura de la ráfaga: el jugador aletea en torno a 4,5 casillas)
    shoot(lv4, pa4, 1, 4.5 * T)
    local dead = not l4.alive or l4.state == 'dead_burst'
    -- 5. el ritmo: `trapPace` (dificultad) acelera su reloj
    Difficulty.bind({ difficulty = 'extreme' })
    local fastK = Difficulty.dt(l, 1)
    local fast = fastK > 1.2
    Difficulty.bind(nil)
    local slow = Difficulty.dt(l, 1) == 1
    check('lanzarredes', not firedFar and up and telegraph and slots and hit and dead and fast and slow,
          ('lejos (>1 pantalla) no hace nada=%s; brilla %.2f s (AIM_T %.1f) y la red sale recta arriba=%s; encima: −1 y ctrlLock sin empujón de lado (vx %s)=%s; la ráfaga la revienta=%s; trapPace extremo acelera (×%.2f) y sin dificultad no=%s; reserva %d redes=%s'):format(
           tostring(not firedFar), (fireAt or 0) - (aimAt or 0), TT.AIM_T, tostring(up and true or false), tostring(vxAtHit), tostring(hit), tostring(dead),
           fastK, tostring(slow), #nets2, tostring(slots)))
end

-- LANZARREDES, la red hacia arriba: se engancha en un pilar por encima (netSnag, se deshace, nunca lo pasa) y, sin nada
-- encima, se gasta al salir por arriba del nivel; y quien llega a su alcance no recibe un disparo al instante
function cases.lanzarredes_techo()
    local NL = require('src/world/entities/types/traps/netlauncher').class
    local function mk(pillar, px)
        local lv = stage(80, nil, nil, true, { { type = 'netlauncher', col = 12, row = 9, props = {} } })
        lv.tiles[10][12], lv.tiles[11][12] = MOUNT, MOUNT          -- (su soporte, hasta el borde de abajo)
        if pillar then lv.tiles[6][12] = PILLAR end              -- (3 casillas por encima)
        local l, nets = nil, {}
        for _, e in ipairs(lv.liveEntities) do
            if e.def.name == 'netlauncher' then l = e elseif e.def.name == 'netshot' then nets[#nets + 1] = e end
        end
        local pa = player(lv, px, 4.5 * T)
        pa.hp = 99
        return lv, l, nets, pa
    end
    local snagSounds = 0
    local realPlay = Sound.play
    Sound.play = function(id, ...) if id == 'netSnag' then snagSounds = snagSounds + 1 end end
    -- 1. pilar encima
    local lv, l, nets, pa = mk(true, 8 * T)
    local minY, snagged, spent = math.huge, false, false
    local pillarBottom = 6 * T
    step(lv, 6, function()
        hover(pa, 4.5 * T)
        for _, n in ipairs(nets) do
            if n.alive then
                minY = math.min(minY, n.y)
                if n.state == 'snag' then snagged = true end
            end
        end
        if snagged then
            local live = false
            for _, n in ipairs(nets) do if n.alive then live = true end end
            if not live then spent = true; return true end
        end
    end)
    local snagAfter1 = snagSounds
    local stoppedBelow = minY > pillarBottom - 1 and minY < math.huge
    -- 2. nada encima: sale por arriba y no queda ninguna red viva
    local lv2, l2, nets2, pa2 = mk(false, 8 * T)
    local fired, gone, snagged2, minY2 = false, false, false, math.huge
    local snagBefore2 = snagSounds
    step(lv2, 8, function()
        hover(pa2, 4.5 * T)
        local live = false
        for _, n in ipairs(nets2) do
            if n.alive then
                live, fired = true, true
                minY2 = math.min(minY2, n.y)
                if n.state == 'snag' then snagged2 = true end
            end
        end
        if fired and not live then gone = true; return true end
    end)
    local clean = gone and not snagged2 and snagSounds == snagBefore2 and minY2 < 0
    -- 3. a quien llega a su alcance no le dispara al instante: primero el reloj baja de FIRST (cerca ~4 s: un ciclo y el
    --    reposo), luego se va 1 s y vuelve: el primer aviso tarda al menos FIRST desde la vuelta
    local lv3, l3, nets3, pa3 = mk(false, 8 * T)
    local cycled = false
    step(lv3, 6, function()
        hover(pa3, 4.5 * T)
        if l3.state ~= 'idle' then cycled = true end
        return cycled and l3.state == 'idle' and l3.waitT < NL.T.FIRST - 0.3
    end)
    local waitBefore = l3.waitT
    pa3.x = 60 * T
    step(lv3, 1, function() hover(pa3, 4.5 * T) end)
    pa3.x = 8 * T
    local t, firedAt = 0, nil
    step(lv3, 3, function()
        hover(pa3, 4.5 * T)
        t = t + DT
        if not firedAt and l3.state ~= 'idle' then firedAt = t; return true end
    end)
    Sound.play = realPlay
    local fair = firedAt and firedAt >= NL.T.FIRST - 0.05 and waitBefore < NL.T.FIRST - 0.3
    check('lanzarredes_techo', stoppedBelow and snagged and spent and snagAfter1 == 1 and clean and fair,
          ('con un pilar 3 casillas encima: se engancha (netSnag x%d, y ninguno al salir por arriba), nunca lo pasa (y mínima %.0f, base del pilar %d) y se deshace=%s; sin nada encima no se engancha (sin netSnag) y sale por arriba (y mínima %.0f) sin red viva=%s; con el reloj en %.2f s se va 1 s y al volver tarda %.2f s en apuntar (FIRST %.1f)=%s'):format(
           snagAfter1, minY, pillarBottom, tostring(spent), minY2, tostring(clean), waitBefore, firedAt or -1, NL.T.FIRST, tostring(fair and true or false)))
end

-- LA REJA DE SALIDA (mechanisms/exitgate.lua; el usuario, 2026-12-23: por detrás se abría la jaula sin pasar por su camino): una cornisa de
-- piedra (fila 5, columnas 10 a 30) con una jaula en la 28 y la reja en la 30
function cases.reja()
    local function route()
        local lv = stage(60, nil, nil, true, { { type = 'cage', col = 28, row = 2, props = { minCharge = 1 } },
                                               { type = 'exitgate', col = 30, row = 4, props = { rows = 4 } } })
        for c = 10, 30 do lv:setTileRaw(c, 5, 1) end
        return lv, lv.liveEntities[1], lv.liveEntities[2]
    end
    -- por detrás: ni la ráfaga llega a la jaula ni él entra; la reja sigue cerrada
    local lv, cage, gate = route()
    local pa = player(lv, 34 * T, 2.4 * T)
    stub.state.left = true
    step(lv, 0.1, function() hover(pa, 2.4 * T) end)
    clearInput()
    pa.facing = -1
    shoot(lv, pa, 5, 2.4 * T)
    local held = cage.state == 'closed' and #(pa.bursts or {}) == 0
    stub.state.left = true
    step(lv, 2, function() hover(pa, 2.4 * T) end)
    clearInput()
    local out = pa.x > gate.x1 and gate:isSolidBody()
    -- por debajo de la piedra, a la altura de la reja: no cuenta
    local lv2, cage2, gate2 = route()
    local pb = player(lv2, 28 * T, 8 * T)
    step(lv2, 1, function() hover(pb, 8 * T) end)
    local under = gate2:isSolidBody()
    -- por dentro: al llegar al final se abre sola, la jaula se abre como siempre, se sale, y no se cierra más
    local lv3, cage3, gate3 = route()
    local pc = player(lv3, 20 * T, 2.4 * T)
    step(lv3, 0.5, function() hover(pc, 2.4 * T) end)
    local early = gate3:isSolidBody()
    pc.facing = 1
    shoot(lv3, pc, 1, 2.4 * T)
    local freed = cage3.state == 'open'
    stub.state.right = true
    step(lv3, 3, function() hover(pc, 2.4 * T) end)
    clearInput()
    local passed = pc.x > gate3.x1 and not gate3:isSolidBody() and pc.hp == pc.hpMax
    check('reja', held and out and under and early and freed and passed,
          ('por detrás: la ráfaga se para en ella=%s, no se entra=%s; por debajo de la piedra no se abre=%s; por dentro: lejos sigue cerrada=%s, la jaula se abre=%s, y se sale sin daño=%s'):format(
           tostring(held), tostring(out), tostring(under), tostring(early), tostring(freed), tostring(passed)))
end

function cases.muro()
    -- muro de 7 casillas de alto (filas 3..9) en la columna 12, carga mínima 3
    local lv = stage(40, nil, nil, true, { { type = 'crackwall', col = 12, row = 9, props = { minCharge = 3, rows = 7 } } })
    local w = lv.liveEntities[1]
    local pa = player(lv, 8 * T, 4.5 * T)
    stub.state.right = true
    step(lv, 1.5, function() hover(pa, 5.5 * T) end)
    clearInput()
    local blocked = pa.x < 11 * T + 4 and w.alive and w:isSolidBody()
    shoot(lv, pa, 2, 5.5 * T)
    local held = w:isSolidBody() and #(pa.bursts or {}) == 0
    shoot(lv, pa, 3, 5.5 * T)
    local broken = not w:isSolidBody()
    stub.state.right = true
    step(lv, 1.5, function() hover(pa, 5.5 * T) end)
    clearInput()
    -- con la CÁMARA corriendo: aguantar contra un muro intacto que tapa todo el alto NO lo atraviesa (el borde de la
    -- ventana no lo empuja a través: o se queda delante o se queda atrás y muere, como contra un bloque)
    local lv4 = stage(80, nil, 200, true, { { type = 'crackwall', col = 20, row = 11, props = { minCharge = 3, rows = 11 } } })
    local w4 = lv4.liveEntities[1]
    local pa4 = player(lv4, 8 * T, 4.5 * T)
    stub.state.right = true
    local through = false
    step(lv4, 8, function()
        hover(pa4, 4.5 * T)
        if not pa4.dying and pa4.x > w4.x1 then through = true end
    end)
    clearInput()
    -- una ráfaga en vuelo al morir no sigue tras reaparecer
    local lv5 = stage(40, nil, nil, true)
    local pa5 = player(lv5, 8 * T, 4.5 * T)
    pa5.charge = 2
    stub.state.special_pressed = true
    step(lv5, DT)
    pa5:die(nil, true); step(lv5, 2); pa5:respawn()
    local cleared = #(pa5.bursts or {}) == 0
    clearInput()
    check('muro', not through and cleared, ('con la cámara, aguantar contra el muro intacto lo atraviesa=%s; la ráfaga desaparece al reaparecer=%s'):format(tostring(through), tostring(cleared)))
    check('muro', blocked and held and broken and pa.x > 13 * T,
          ('intacto para al jugador (x %.0f)=%s; potencia 2 < 3: aguanta y para la ráfaga=%s; potencia 3: se rompe=%s; luego pasa (x %.0f)'):format(
           pa.x, tostring(blocked), tostring(held), tostring(broken), pa.x))
end

function cases.lodo()
    local Mud = require 'src/world/systems/FlightMud'
    local lv = muddy(stage(80, nil, 200))
    local pa = player(lv, 9 * T, 7 * T)
    local hp0 = pa.hp
    step(lv, 3, function() return pa.inMud end)
    local caught, x0 = pa.inMud == true, pa.x
    step(lv, 0.5)
    local held = pa.inMud and pa.x == x0 and pa.hp == hp0
    local n = 0
    step(lv, 2, function()
        if not pa.inMud then return true end
        n = n + 1
        if n % 10 == 0 then stub.state.jump_pressed = true end        -- (6 aleteos por segundo)
    end)
    local flaps = math.floor(n / 10)
    local out = not pa.inMud and pa.vy < -300 and pa.hp == hp0
    check('lodo', caught and held and out and flaps >= 3 and flaps <= 7,
          ('atrapa=%s sin avanzar ni quitar vida=%s; sale de un bote tras %d aleteos=%s'):format(tostring(caught), tostring(held), flaps, tostring(out)))
    -- sin aletear, cerca del borde de la ventana: el borde lo escupe con -1 antes de llegar al fondo
    local lv2 = muddy(stage(120, nil, 200))
    local pb = player(lv2, 3 * T, 8 * T)
    local deep, spat = 0, false
    step(lv2, 6, function()
        if pb.inMud then deep = math.max(deep, pb.y) end
        if pb.hp < hp0 then spat = true; return true end
    end)
    local a = lv2.autoScroll
    local ok = spat and pb.hp == hp0 - 1 and not pb.inMud and pb.vy < 0 and pb.x >= a.x and not pb.dying
    local shallow = deep < Mud.catchY(lv2) + Mud.DEPTH - 1
    check('lodo', ok and shallow, ('sin aletear: el borde lo escupe con -1 y sigue vivo=%s; hundido como mucho a %.0f (tope %.0f)'):format(
          tostring(ok), deep, Mud.catchY(lv2) + Mud.DEPTH))
end

-- HUNDIRSE DEL TODO hace daño (el usuario, 2026-12-23: «si te tardas en reaccionar, también un daño directo»): lodo y arenas movedizas
function cases.hundirse()
    local Mud = require 'src/world/systems/FlightMud'
    for _, kind in ipairs({ true, 'sand', 'snow' }) do
        local name = kind == 'sand' and 'arena' or kind == 'snow' and 'nieve' or 'lodo'
        -- cae (desde abajo o desde lo más alto) y no aletea: cuánto tarda en doler, y que es un golpe y no una cadena
        local function sink(y0, before)
            local lv = stage(40, nil, nil, true); lv.mud = kind
            local pa = player(lv, 10 * T, y0)
            if before then before(pa) end
            local hp0 = pa.hp
            step(lv, 4, function() return pa.inMud end)
            local t, k0, k1, steps = 0, pa.mudK or 0, 0, true
            step(lv, 6, function()
                if pa.hp < hp0 or not pa.inMud then return true end
                t = t + DT
                if (pa.mudK or 0) < k1 - 0.001 then steps = false end
                k1 = math.max(k1, pa.mudK or 0)
            end)
            return pa, lv, t, hp0, k0, k1, steps
        end
        local pa, lv, t, hp0, k0, k1, grows = sink(8 * T)
        local hurt = pa.hp == hp0 - 1 and not pa.inMud and pa.vy < 0 and not pa.dying and pa.lastHit and pa.lastHit.what == 'sink'
        local calm = (pa.mudK or 0) == 0
        step(lv, 1)
        local once = pa.hp == hp0 - 1
        local _, _, tHigh = sink(1.5 * T)
        check('hundirse', hurt and once and t >= 1.3 and t <= 2 and tHigh >= 1.2 and tHigh <= t,
              ('%s: sin aletear, a los %.2f s (%.2f s si cae de lo más alto) quita 1 y lo escupe=%s, una sola vez=%s'):format(name, t, tHigh, tostring(hurt), tostring(once)))
        check('hundirse', k0 < 0.6 and k1 > 0.9 and grows and calm, ('%s: el aviso crece de %.2f a %.2f y se quita al salir=%s'):format(name, k0, k1, tostring(calm)))
        -- invulnerable: en el fondo no le quita nada; al acabársele, sí
        local pi, li, _, hpi = nil, nil, nil, nil
        li = stage(40, nil, nil, true); li.mud = kind
        pi = player(li, 10 * T, 8 * T); hpi = pi.hp; pi.invT = 4
        step(li, 3.5)
        local safe = pi.hp == hpi and pi.inMud
        step(li, 1)
        check('hundirse', safe and pi.hp == hpi - 1, ('%s: invulnerable no le hace nada=%s; al acabársele, -1=%s'):format(name, tostring(safe), tostring(pi.hp == hpi - 1)))
    end
end

local function gasStage(ents, W)
    local lv = muddy(stage(W or 40, nil, nil, true, ents))
    local bs = {}
    for _, e in ipairs(lv.liveEntities) do if e.def.name == 'gasbubble' then bs[#bs + 1] = e end end
    return lv, bs
end
local function live(bs, st) for _, b in ipairs(bs) do if b.alive and (not st or b.state == st) then return b end end end

function cases.burbuja()
    local lv, bs = gasStage({ { type = 'gasvent', col = 12, row = 11, props = {} } })
    local reserve = #bs == 4 and not live(bs)
    local pa = player(lv, 11.5 * T, 5 * T)
    local hp0 = pa.hp
    step(lv, 8, function() hover(pa, 5 * T); return pa.gasBubble ~= nil end)
    local wrapped = pa.gasBubble ~= nil
    local b, y0, x0 = pa.gasBubble, pa.y, pa.x
    clearInput()
    stub.state.right = true
    step(lv, 0.4)
    local lifted = wrapped and pa.gasBubble == b and pa.y < y0 - 60 and math.abs(pa.x - x0) < 40
    clearInput()
    stub.state.jump_pressed = true
    step(lv, DT)
    local one = pa.gasBubble == b                      -- (una pulsación no basta: el usuario, 2026-12-21)
    local n = 1
    step(lv, 3, function()
        if not pa.gasBubble then return true end
        if math.floor(lv.tick or 0) % 6 == 0 then stub.state.jump_pressed = true; n = n + 1 end
        lv.tick = (lv.tick or 0) + 1
    end)
    local popped = one and n == b.T.HOLD - 1 and not b.alive and pa.vy < -350
    -- (la dirección que se mantenía al entrar cuenta como una: por eso HOLD - 1)
    -- arriba del todo, sola
    local lv2, bs2 = gasStage({ { type = 'gasvent', col = 12, row = 11, props = {} } })
    local pb = player(lv2, 11.5 * T, 5 * T)
    local was, top = false, false
    step(lv2, 12, function()
        if not was then hover(pb, 5 * T) end
        if pb.gasBubble then was = true; clearInput() elseif was then top = pb.y < 1.5 * T; return true end
    end)
    -- saca del lodo
    local lv3, bs3 = gasStage({ { type = 'gasvent', col = 12, row = 11, props = {} } })
    local pc = player(lv3, 11.5 * T, 9 * T)
    local mud, saved = false, false
    step(lv3, 8, function() if pc.inMud then mud = true end; if mud and pc.gasBubble and not pc.inMud then saved = true; return true end end)
    pc:die(nil, true); step(lv3, 0.2)
    local held = live(bs3, 'carry')
    pc:respawn()
    check('burbuja', reserve and lifted and popped and top and saved and not held and not pc.gasBubble and not pc.inMud and pa.hp == hp0,
          ('reserva de 4=%s; envuelve y sube sin control=%s; una pulsación no basta y %d la revientan con un aleteo=%s; arriba se deshace=%s; saca del lodo=%s; morir la suelta=%s'):format(
          tostring(reserve), tostring(lifted), n, tostring(popped), tostring(top), tostring(saved), tostring(not held)))
end

function cases.explosion()
    local function mk(px, inside)
        local lv, bs = gasStage({ { type = 'gasvent', col = 12, row = 11, props = {} }, { type = 'gasvent', col = 13, row = 11, props = {} },
            { type = 'crackwall', col = 15, row = 8, props = { breakBy = 'blast', rows = 7 } },
            { type = 'crackwall', col = 14, row = 3, props = { minCharge = 1, rows = 1 } } })
        local w, plain
        for _, e in ipairs(lv.liveEntities) do
            if e.def.name == 'crackwall' then if e.props.breakBy == 'blast' then w = e else plain = e end end
        end
        return lv, bs, w, plain, player(lv, px, 4.5 * T)
    end
    -- 1. la ráfaga sola no abre el tronco
    local lv, bs, w, plain, pa = mk(8 * T)
    w:onSpecialHit(5, pa, 1)
    local held = w.state == 'intact'
    -- 2. desde lejos, cuando las burbujas pasan a su altura
    step(lv, 8, function() hover(pa, 4.5 * T); local b = live(bs, 'rise'); return b and math.abs(b.y - pa.y) < 20 end)
    local hp0 = pa.hp
    local flying = 0
    for _, b in ipairs(bs) do if b.alive and b.state == 'rise' then flying = flying + 1 end end
    shoot(lv, pa, 1, 4.5 * T)
    local after = 0
    for _, b in ipairs(bs) do if b.alive and b.state == 'rise' and b.y < 5 * T then after = after + 1 end end
    local far = pa.hp == hp0
    local opened = w.state == 'broken' and plain.state == 'intact'
    -- 3. dentro de una: la propia ráfaga le quita 1
    local lv2, bs2, _, _, pb = mk(11.5 * T)
    step(lv2, 8, function() hover(pb, 4.5 * T); return pb.gasBubble ~= nil end)
    clearInput()
    pb.charge = 1
    local hpB = pb.hp
    stub.state.special_pressed = true
    step(lv2, 0.2)
    local self1 = pb.hp == hpB - 1 and not pb.gasBubble
    check('explosion', held and opened and far and flying >= 2 and after == 0 and self1,
          ('la ráfaga sola no abre el tronco=%s; la explosión lo abre y no toca el muro normal=%s; en cadena (%d burbujas → %d)=%s; de lejos no quita vida=%s; dentro quita 1=%s'):format(
          tostring(held), tostring(opened), flying, after, tostring(after == 0), tostring(far), tostring(self1)))
end

function cases.liana()
    local lv = muddy(stage(40, nil, nil, true, { { type = 'vine', col = 15, row = 1, props = { rows = 5, swing = 40, period = 2.8 } } }))
    local v = lv.liveEntities[1]
    local pa = player(lv, 5 * T, 4.5 * T)
    local x0, x1, far = math.huge, -math.huge, true
    local hp0 = pa.hp
    step(lv, 3, function() hover(pa, 4.5 * T); x0, x1 = math.min(x0, v.x), math.max(x1, v.x) end)
    local arc = math.abs((x1 - x0) / 2 - math.sin(math.rad(40)) * 5 * T) < 4 and pa.hp == hp0
    -- tocar el tronco: -1
    pa.x, pa.y, pa.vy = v.x, v.y, 0
    step(lv, DT)
    local hit = pa.hp == hp0 - 1
    -- la ráfaga corta la liana (por encima del tronco) y cae al lodo sin hacer daño
    pa.x = 9 * T
    step(lv, 0.5, function() hover(pa, 2.5 * T) end)
    shoot(lv, pa, 1, 2.5 * T)
    step(lv, 1.5, function() hover(pa, 2.5 * T) end)
    local cut = not v.alive and pa.hp == hp0 - 1
    check('liana', arc and hit and cut, ('péndulo de %.0f px a cada lado=%s; el tronco quita 1=%s; la ráfaga la corta y se hunde=%s'):format(
          (x1 - x0) / 2, tostring(arc), tostring(hit), tostring(cut)))
end

function cases.farol()
    local ents = { { type = 'sparklamp', col = 15, row = 6, props = { every = 2 } }, { type = 'gasvent', col = 15, row = 11, props = { every = 1.6 } } }
    local lv, bs = gasStage(ents)
    local l = lv.liveEntities[1]
    local pa = player(lv, 6 * T, 4.5 * T)
    local hp0 = pa.hp
    local boom, warned = false, false
    step(lv, 10, function()
        hover(pa, 4.5 * T)
        if l.state == 'aim' then warned = true end
        if live(bs, 'exploding') then boom = true; return true end
    end)
    local far = pa.hp == hp0
    -- al lado cuando chispea: -1
    local lv2 = stage(40, nil, nil, true, { { type = 'sparklamp', col = 10, row = 5, props = {} } })
    local pb = player(lv2, 9.5 * T, 5.6 * T)
    step(lv2, 4, function() hover(pb, 5.6 * T); return pb.hp < hp0 end)
    local hurt = pb.hp == hp0 - 1 and lv2.liveEntities[1].state == 'spark'
    -- la ráfaga lo revienta
    local lv3 = stage(40, nil, nil, true, { { type = 'sparklamp', col = 13, row = 5, props = {} } })
    local pc = player(lv3, 8 * T, 4.5 * T)
    shoot(lv3, pc, 1, 4.5 * T)
    local e = lv3.liveEntities[1]
    local dead = not e.alive or e.state == 'dead_burst'
    check('farol', boom and warned and far and hurt and dead, ('avisa=%s y sus chispas hacen explotar el gas=%s sin tocar a quien está lejos=%s; al lado quita 1=%s; la ráfaga lo revienta=%s'):format(
          tostring(warned), tostring(boom), tostring(far), tostring(hurt), tostring(dead)))
end

function cases.powerups()
    local out = {}
    local function ok(name, v) out[#out + 1] = name .. '=' .. tostring(v); return v end
    -- ESCUDO: para un golpe de pilar (vida igual, escudo fuera); el siguiente sí quita
    -- (el 2º pilar, lejos: que se haya acabado la invulnerabilidad del golpe parado)
    local lv = stage(40, { { 12, 10, 0 }, { 24, 10, 0 } }, nil, true)
    local pa = player(lv, 8 * T, 4.5 * T)
    local used = pa:usePowerup('shield')
    local again = pa:canUse('shield')
    stub.state.right = true
    local hp0 = pa.hp
    step(lv, 0.9, function() hover(pa, 4.5 * T) end)
    local a1 = ok('escudo para el 1º', used and not again and pa.hp == hp0 and not pa.shield)
    step(lv, 3.5, function() hover(pa, 4.5 * T) end)
    clearInput()
    local a2 = ok('el 2º quita', pa.hp == hp0 - 1)
    -- ESCUDO y quedarse atrás de la cámara (muerte forzada): muere y el escudo sigue
    local lv2 = stage(80, nil, 300, true)
    for r = 1, 11 do lv2.tiles[r][14] = require('src/world/tiles/TileCodec').encode(1) end
    local pb = player(lv2, 10 * T, 4.5 * T)
    pb:usePowerup('shield')
    stub.state.right = true
    local died = false
    step(lv2, 6, function() hover(pb, 4.5 * T); if pb.dying then died = true; return true end end)
    clearInput()
    local a3 = ok('atrás muere y conserva el escudo', died and pb.shield == true)
    -- CORAZÓN: vida máxima 4 y +1
    local lv3 = stage(40, nil, nil, true)
    local pc = player(lv3, 8 * T, 4.5 * T)
    pc.hp = 2
    pc:usePowerup('heart')
    local a4 = ok('corazón', pc.hpMax == 4 and pc.hp == 3)
    -- FUERZA: un jefe recibe 2 × la potencia; una jaula de mínimo 4 NO se abre con potencia 3
    local Boss = require 'src/world/entities/base/Boss'
    local boss = { alive = true, x = 13 * T, y = 4.5 * T, dmg = 0, hpMax = 40, specialDamage = Boss.specialDamage, isVulnerable = function() return true end,
                   damage = function(self, n) self.dmg = self.dmg + n end,
                   getOuterBounds = function(self) return { x = self.x - 32, y = self.y - 64, w = 64, h = 128 } end }
    boss.onSpecialHit = Boss.onSpecialHit
    -- (un JEFE de mentira con lo justo: el resto de lo de Entity, por herencia)
    setmetatable(boss, { __index = require('src/world/entities/base/Entity') })
    boss.update = function() end
    boss.isGhost = function() return true end
    local lv4 = stage(40, nil, nil, true, { { type = 'cage', col = 20, row = 5, props = { minCharge = 4 } } })
    table.insert(lv4.liveEntities, 1, boss)
    local pd = player(lv4, 8 * T, 4.5 * T)
    pd:usePowerup('strength')
    shoot(lv4, pd, 3, 4.5 * T)
    local cage = lv4.liveEntities[2]
    local a5 = ok('fuerza ×2 al jefe', boss.dmg == 6)
    table.remove(lv4.liveEntities, 1)
    shoot(lv4, pd, 3, 4.5 * T)
    local a6 = ok('la fuerza no abre jaulas de más', cage.state == 'closed')
    -- TOPE: una ráfaga, la mitad de la vida entera del jefe como mucho (12 → 6; Fácil, 9 → 5), con el mismo método en los dos jefes
    local strong = { damageMult = function() return 2 end }
    local function burst(class, hpMax, power, pa)
        local d
        local b = setmetatable({ hpMax = hpMax, hp = hpMax, inv = 0, state = 'fight', isVulnerable = function() return true end, isActive = function() return true end,
                                 damage = function(_, n) d = n; return true end }, { __index = class })
        b:onSpecialHit(power, pa)
        return d
    end
    local a12 = true
    for _, nm in ipairs({ 'netcopter', 'swampsucker', 'sandblaster', 'pinechopper', 'icebreaker', 'armatoste' }) do
        local C = require('src/world/entities/base/EntityTypes').get(nm).class
        a12 = a12 and burst(C, 12, 5, strong) == 6 and burst(C, 9, 5, strong) == 5 and burst(C, 12, 5) == 5 and burst(C, 12, 2, strong) == 4
    end
    a12 = ok('tope de una ráfaga: media vida', a12)
    -- IMANES: el de objetos atrae una carga a 3 casillas en 1 s; el de puntos no
    local function moteTest(id)
        local lv5 = stage(40, nil, nil, true, { { type = 'mote', col = 12, row = 3, props = {} } })
        local pe = player(lv5, 8 * T, 4.5 * T)
        pe:usePowerup(id)
        step(lv5, 1.2, function() hover(pe, 4.5 * T) end)
        return lv5.liveEntities[1] and (not lv5.liveEntities[1].alive or lv5.liveEntities[1].state == 'dead')
    end
    local a13 = ok('imán de puntos: motas', moteTest('magnet_points') and moteTest('magnet_all') and not moteTest('magnet_items'))
    local function magnetTest(id)
        local lv5 = stage(40, nil, nil, true, { { type = 'flapcharge', col = 12, row = 3, props = {} } })
        local pe = player(lv5, 8 * T, 4.5 * T)
        pe:usePowerup(id)
        step(lv5, 1.2, function() hover(pe, 4.5 * T) end)
        return pe.charge
    end
    local a7 = ok('imán de objetos', magnetTest('magnet_items') == 1 and magnetTest('magnet_points') == 0)
    -- PEQUEÑO: media caja
    local pf = player(lv3, 8 * T, 4.5 * T)
    local w0 = pf:getOuterBounds().w
    pf:usePowerup('small')
    step(lv3, DT)
    local a8 = ok('pequeño', math.abs(pf:getOuterBounds().w - w0 / 2) < 1)
    -- FANTASMA: atraviesa un pilar sin perder vida; si se acaba dentro, invulnerable en vez de golpe
    local lv6 = stage(40, { { 12, 10, 0 }, { 13, 10, 0 }, { 14, 10, 0 } }, nil, true)
    local pg = player(lv6, 8 * T, 4.5 * T)
    pg:usePowerup('ghost')
    stub.state.right = true
    local hpG = pg.hp
    step(lv6, 1.0, function() hover(pg, 4.5 * T) end)
    local a9 = ok('fantasma atraviesa', pg.hp == hpG and pg.x > 11 * T)
    clearInput()
    pg.x = 13.5 * T
    pg.effects.ghost = 0.05
    step(lv6, 0.3, function() hover(pg, 4.5 * T) end)
    local a10 = ok('se acaba dentro: invulnerable', pg.hp == hpG and pg:isInvulnerable())
    -- no se pueden gastar mal: imán con el súper imán puesto
    local ph = player(lv3, 8 * T, 4.5 * T)
    ph:usePowerup('magnet_all')
    local a11 = ok('imán bajo súper imán no', not ph:canUse('magnet_points') and not ph:usePowerup('magnet_items'))
    check('powerups', a1 and a2 and a3 and a4 and a5 and a6 and a7 and a8 and a9 and a10 and a11 and a12 and a13, table.concat(out, '; '))
end

-- ── EL DESIERTO (docs/design/flappy-zone-3-desert.md) ──
function cases.movedizas()
    local Mud = require 'src/world/systems/FlightMud'
    local lv = Level.fromData({ name = 't', width = 30, height = 11, playerStart = { 4, 5 }, flappy = true, mud = 'sand', entities = {},
                                tiles = (function() local t = {}; for r = 1, 11 do t[r] = {}; for c = 1, 30 do t[r][c] = 0 end end; return t end)() })
    lv.liveEntities, lv.players = {}, {}
    local pa = player(lv, 10 * T, 6 * T)
    local hp0 = pa.hp
    step(lv, 3, function() return pa.inMud end)
    local caught = pa.inMud == true and pa.hp == hp0
    local n = 0
    for _ = 1, 12 do if pa.inMud then stub.state.jump_pressed = true; n = n + 1; step(lv, 0.1) end end
    local J = require 'libs/json'
    local function saved(id) return J.decode(Model.load('assets/levels/' .. id .. '.json'):encode()).mud end
    check('movedizas', saved('_flappy_desierto') == 'sand' and saved('_flappy_pantano') == true and lv.mud == 'sand' and caught and not pa.inMud and n >= 3 and n <= 7 and Mud.look(lv) ~= Mud.look({ mud = true }),
          ('el nivel dice %s; atrapa sin quitar vida=%s; %d aleteos lo sacan; aspecto propio=%s'):format(tostring(lv.mud), tostring(caught), n,
          tostring(Mud.look(lv) ~= Mud.look({ mud = true }))))
end

local function pushStage(ents)
    local lv = stage(60, nil, nil, true, ents)
    return lv, function(secs, each) return step(lv, secs, each) end
end

function cases.tormenta()
    local storm = { type = 'sandstorm', col = 10, row = 1, props = { corner = { col = 50, row = 11 }, dir_right = true } }
    local function run(anchor)
        local lv, go = pushStage({ storm })
        local e = lv.liveEntities[1]
        local pa = player(lv, 5 * T, 5 * T)
        go(4, function() hover(pa, 5 * T) end)
        local waits = e.state == 'calm'
        pa.x = 14 * T
        if anchor then pa:usePowerup('anchor') end
        local warned, blew, x0 = 0, 0, nil
        go(5, function()
            hover(pa, 5 * T)
            if e.state == 'warn' then warned = warned + DT; x0 = pa.x end
            if e.state == 'blow' then blew = blew + DT end
            return blew > 0 and e.state == 'calm'
        end)
        return waits, warned, blew, pa.x - (x0 or 0), pa
    end
    local waits, warned, blew, moved = run(false)
    local _, _, blew2, still = run(true)
    -- un jefe que aspira: con el ancla, la mitad
    local function pulled(anchor)
        local lv, go = pushStage({})
        lv.liveEntities = { { alive = true, x = 0, y = 0, update = function() end, pullAt = function() return 200, 0 end, getOuterBounds = function() return { x = 0, y = 0, w = 1, h = 1 } end,
                              interact = function() end, isGhost = function() return true end } }
        setmetatable(lv.liveEntities[1], { __index = require('src/world/entities/base/Entity') })
        local pa = player(lv, 10 * T, 5 * T)
        if anchor then pa:usePowerup('anchor') end
        for _ = 1, 60 do pa:update(DT, lv); hover(pa, 5 * T) end
        clearInput()
        return pa.x - 10 * T
    end
    local full, half = pulled(false), pulled(true)
    check('tormenta', waits and warned >= 1 and blew > 1 and moved > 200 and blew2 > 1 and math.abs(still) < 4 and full > 150 and math.abs(half / full - 0.5) < 0.05,
          ('espera a que entren=%s; avisa %.2f s y sopla %.2f s: lo mueve %.0f px; con el ancla %.0f px; un jefe que aspira: %.0f px, con el ancla %.0f'):format(
          tostring(waits), warned, blew, moved, still, full, half))
end

-- LA RACHA PUEDE MÁS QUE VOLAR EN CONTRA (el usuario, 2026-12-23: «que representen realmente una amenaza»); la Ventisca de Aventura, igual que siempre
function cases.racha()
    local function against(kind)
        local lv, go = pushStage({ { type = kind, col = 5, row = 1, props = { corner = { col = 55, row = 11 }, dir_right = false, dir_left = true, dir_up = false, dir_down = false, gapMin = 1, gapMax = 1, blowMin = 2.5, blowMax = 2.5 } } })
        local e = lv.liveEntities[1]
        local pa = player(lv, 40 * T, 5 * T)
        go(9, function() hover(pa, 5 * T); pa.x = 40 * T; return e.state == 'blow' and e.deadTimer > 0.7 end)
        clearInput()
        go(1, function() hover(pa, 5 * T); stub.state.right, stub.state.move_right = true, true end)
        clearInput()
        return pa.x - 40 * T
    end
    local storm, bliz = against('sandstorm'), against('blizzard')
    check('racha', storm < -80 and storm > -260 and math.abs(bliz) < 60, ('volando 1 s en contra: la tormenta lo lleva %.0f px; la Ventisca %.0f'):format(storm, bliz))
end

function cases.cortina()
    local function run(anchor, x)
        local lv, go = pushStage({ { type = 'sandfall', col = 12, row = 1, props = { cols = 3 } } })
        local e = lv.liveEntities[1]
        local pa = player(lv, x, 2 * T)
        if anchor then pa:usePowerup('anchor') end
        local warned = 0
        go(6, function() pa.y, pa.vy = 2 * T, 0; if e.state == 'warn' then warned = warned + DT end; return e.state == 'pour' and e.deadTimer > 0.3 end)
        pa.y, pa.vy = 2 * T, 0
        local hp = pa.hp
        go(0.25)
        return pa.y - 2 * T, warned, pa.hp == hp
    end
    local free = run(false, 5 * T)
    local under, warned, unhurt = run(false, 12.5 * T)
    local anch = run(true, 12.5 * T)
    -- una amenaza de verdad (el usuario, 2026-12-23), pero no una pared: aleteando deprisa (6 por segundo) se aguanta dentro
    local lv, go = pushStage({ { type = 'sandfall', col = 12, row = 1, props = { cols = 3, pour = 5 } } })
    local e = lv.liveEntities[1]
    local pa = player(lv, 12.5 * T, 7 * T)
    go(6, function() pa.y, pa.vy = 7 * T, 0; return e.state == 'pour' and e.deadTimer > 1 end)
    local n = 0
    go(1, function() n = n + 1; if n % 10 == 0 then stub.state.jump_pressed = true end end)
    check('cortina', pa.y < 7 * T + 20, ('aleteando 6 veces por segundo dentro, en 1 s se mueve %.0f px'):format(pa.y - 7 * T))
    check('cortina', under > free * 2.1 and warned >= 0.5 and unhurt and math.abs(anch - under) < 1,
          ('en 0,25 s cae %.0f px fuera y %.0f dentro (con el ancla %.0f: no es viento); avisa %.2f s; no quita vida=%s'):format(free, under, anch, warned, tostring(unhurt)))
end

-- Nada de arena aparece ni desaparece DE GOLPE (el usuario, 2026-12-23): ni al empezar, ni al acabar, ni en el borde del área
function cases.suave()
    -- la cortina: lo que cubre crece y se vacía como mucho a su velocidad, y empuja justo donde se ve
    local Fall = require('src/world/entities/base/EntityTypes').get('sandfall').class
    local lv = stage(60, nil, nil, true, { { type = 'sandfall', col = 12, row = 1, props = { cols = 2 } } })
    local e = lv.liveEntities[1]
    player(lv, 5 * T, 5 * T)
    local jump, full, gone, match, pt, pb = 0, false, false, true, nil, nil
    step(lv, 9, function()
        local a, b = e:span()
        if pt and b > a and pb > pt then jump = math.max(jump, math.abs(a - pt), math.abs(b - pb)) elseif b > a then jump = math.max(jump, b - a) end
        if b - a >= 11 * T - 1 then full = true elseif full and b <= a then gone = true end
        for _, y in ipairs({ 1.5 * T, 5.5 * T, 10.5 * T }) do match = match and ((e:pushAt(12.5 * T, y) ~= nil) == (y >= a and y < b)) end
        pt, pb = a, b
    end)
    local okFall = full and gone and match and jump <= Fall.RUN * DT + 1
    -- la tormenta: el velo sube y baja poco a poco, también si el jugador se va a mitad de la racha; el borde del área, en rampa
    local ls = stage(80, nil, nil, true, { { type = 'sandstorm', col = 10, row = 1, props = { corner = { col = 40, row = 11 } } } })
    local s = ls.liveEntities[1]
    local pa = player(ls, 20 * T, 5 * T)
    local big, top, prev, left, after = 0, 0, 0, false, nil
    step(ls, 12, function()
        hover(pa, 5 * T)
        big, top, prev = math.max(big, math.abs(s.amount - prev)), math.max(top, s.amount), s.amount
        if not left and s.state == 'blow' and s.deadTimer > 1 then pa.x = 60 * T; left = true end
    end)
    after = s.amount
    local edge, last = 0, s:edgeK(0)
    for x = 0, 80 * T, 16 do local k = s:edgeK(x); edge = math.max(edge, math.abs(k - last)); last = k end
    local okStorm = left and top > 0.99 and after == 0 and big <= 0.05 and s:edgeK(20 * T) == 1 and s:edgeK(0) == 0 and s:edgeK(60 * T) == 0 and edge <= 0.1
    check('suave', okFall and okStorm, ('cortina: salto mayor %.0f px, llena=%s, se vacía=%s, empuja donde se ve=%s; tormenta: llega a %.2f, salto mayor %.3f, al irse queda %.2f, borde a pasos de %.2f'):format(
          jump, tostring(full), tostring(gone), tostring(match), top, big, after, edge))
end

function cases.espejismo()
    local Sight = require 'src/fx/Sight'
    local ents = { { type = 'mirage', col = 12, row = 1, props = { look = 'pillar', rows = 11 } },
                   { type = 'mirage', col = 20, row = 5, props = { look = 'charge' } },
                   { type = 'gummy', col = 16, row = 5, props = { movement = 'fly', speed = 0 } } }
    local function run(sight)
        local lv = stage(60, nil, nil, true, ents)
        local col, ch, gum = lv.liveEntities[1], lv.liveEntities[2], lv.liveEntities[3]
        local pa = player(lv, 9 * T, 4.5 * T)
        if sight then pa:usePowerup('sight') end
        local marks = Sight.on(lv)
        shoot(lv, pa, 2, 4.5 * T)
        local through = col.alive and col.state == 'idle' and (not gum.alive or tostring(gum.state):find('dead') ~= nil)
        local hp0 = pa.hp
        stub.state.right = true
        step(lv, 3, function() hover(pa, 4.5 * T) end)
        clearInput()
        return through, pa.hp == hp0 and not col.alive, pa.charge == 0 and not ch.alive, marks, pa.x
    end
    local t1, c1, f1, m1, x1 = run(false)
    local t2, c2, f2, m2, x2 = run(true)
    check('espejismo', t1 and c1 and f1 and not m1 and t2 and c2 and f2 and m2 and math.abs(x1 - x2) < 0.01,
          ('la ráfaga la atraviesa=%s; no hace daño y se deshace=%s; la carga falsa no da nada=%s; las gafas marcan %s → %s y la partida es la misma=%s'):format(
          tostring(t1), tostring(c1), tostring(f1), tostring(m1), tostring(m2), tostring(math.abs(x1 - x2) < 0.01)))
end

-- ── LA TAIGA (docs/design/flappy-zone-4-taiga.md) ──
-- Aletea `n` veces, una cada 0,12 s (o hasta que `done`) → las que hicieron falta
local function flaps(lv, n, done)
    for i = 1, n do
        stub.state.jump_pressed = true
        step(lv, DT)
        if done() then return i end
        step(lv, 0.1)
        if done() then return i end
    end
    return n + 1
end

function cases.nieve()
    local branch = { type = 'snowbranch', col = 12, row = 1, props = {} }
    local X = 12 * T                                                     -- (ocupa las columnas 12 y 13: su centro)
    -- lejos no cae; debajo, tiembla y cae encima: no quita vida, pesa, y a los 4 aleteos se la sacude
    local lv = stage(60, nil, nil, true, { branch })
    local e = lv.liveEntities[1]
    local pa = player(lv, 6 * T, 5 * T)
    step(lv, 3, function() hover(pa, 5 * T) end)
    local waits = e.state == 'ready'
    pa.x = X
    local warned, hp0 = 0, pa.hp
    step(lv, 4, function() hover(pa, 5 * T); if e.state == 'warn' then warned = warned + DT end; return (pa.snowLoad or 0) > 0 end)
    local loaded = (pa.snowLoad or 0) > 0 and pa.hp == hp0
    -- cuánto cae en 0,3 s con la nieve encima y sin ella
    clearInput()
    local function drop(load)
        local l2 = stage(60, nil, nil, true, {})
        local p = player(l2, X, 3 * T)
        p.snowLoad = load
        step(l2, 0.5, function() stub.state.jump_pressed = false end)
        local free = p.y
        local l3 = stage(60, nil, nil, true, {})
        local q = player(l3, X, 6 * T); q.snowLoad = load and 99
        q.vy = 0
        local y0 = q.y
        for i = 1, 30 do if i % 10 == 0 then stub.state.jump_pressed = true end; step(l3, DT) end
        return free - 3 * T, y0 - q.y
    end
    local fallFree, upFree = drop(nil)
    local fallLoad, upLoad = drop(4)
    local n = flaps(lv, 9, function() return (pa.snowLoad or 0) <= 0 end)
    check('nieve', waits and warned >= 0.4 and loaded and fallLoad > fallFree * 1.3 and upFree > 40 and upLoad < upFree * 0.4 and n == 4,
          ('lejos espera=%s; avisa %.2f s; le cae encima sin quitar vida=%s; en 0,5 s cae %.0f px (libre %.0f) y aleteando sube %.0f (libre %.0f); se la quita en %d aleteos'):format(
          tostring(waits), warned, tostring(loaded), fallLoad, fallFree, upLoad, upFree, n))
    -- pasar deprisa la esquiva; la ráfaga la deshace; cae sobre un tronco y ahí se queda
    local l4 = stage(60, nil, nil, true, { branch })
    local pb = player(l4, 7 * T, 5 * T)
    stub.state.right = true
    local hit = false
    step(l4, 3, function() hover(pb, 5 * T); hit = hit or (pb.snowLoad or 0) > 0 end)
    clearInput()
    local dropped = l4.liveEntities[1].state ~= 'ready'
    local l5 = stage(60, { { 12, 1, 6 }, { 13, 1, 6 } }, nil, true, { branch })
    local pc = player(l5, 12 * T, 3 * T)
    local deep = 0
    pc.x = X - 2.2 * T
    step(l5, 3, function() hover(pc, 3 * T); local b = l5.liveEntities[1]; if b.state == 'fall' then deep = math.max(deep, select(2, b:loadPos())) end end)
    check('nieve', not hit and dropped and deep > 4 * T and deep <= 6.2 * T,
          ('pasando deprisa la suelta=%s y no le da=%s; sobre un tronco se para a %.1f casillas (el tronco, a 6)'):format(tostring(dropped), tostring(not hit), deep / T))
end

function cases.resina()
    local ents = { { type = 'resin', col = 14, row = 4, props = { rows = 4, side = 'right' } } }
    local function run(scroll)
        local lv = stage(120, nil, scroll, true, ents)
        local pa = player(lv, 10 * T, 5 * T)
        stub.state.right = true
        step(lv, 3, function() hover(pa, 5 * T); return pa.resin ~= nil end)
        clearInput()
        return lv, pa
    end
    local lv, pa = run(nil)
    local hp0, x0, y0 = pa.hp, pa.x, pa.y
    local caught = pa.resin ~= nil and pa.x > 12 * T
    step(lv, 0.6)
    local held = pa.resin and pa.x == x0 and pa.y - y0 > 4 and pa.y - y0 < 30 and pa.hp == hp0
    local n = flaps(lv, 12, function() return pa.resin == nil end)
    local out = pa.resin == nil and pa.vy < 0 and pa.hp == hp0
    stub.state.right = true
    step(lv, 0.5, function() hover(pa, 5 * T) end)                      -- (recién salido no vuelve a cogerlo: puede pasar)
    clearInput()
    check('resina', caught and held and out and n >= 4 and n <= 7 and pa.x > x0 + T,
          ('pega=%s y resbala despacio sin quitar vida=%s; sale en %d pulsaciones=%s y pasa=%s'):format(tostring(caught), tostring(held), n, tostring(out), tostring(pa.x > x0 + T)))
    -- sin machacar: el borde de la ventana lo despega con -1, una vez
    local l2, pb = run(200)
    local h0, t = pb.hp, 0
    step(l2, 8, function() t = t + DT; return pb.hp < h0 end)
    local a = l2.autoScroll
    local ok = pb.hp == h0 - 1 and pb.resin == nil and pb.x >= a.x and not pb.dying
    -- sin cámara: resbala hasta el final de la mancha y se suelta, sin daño
    local l3, pc = run(nil)
    step(l3, 12, function() return pc.resin == nil end)
    check('resina', ok and pc.resin == nil and pc.hp == pc.hpMax and pc.y > 7 * T - 30, ('sin machacar, el borde lo despega con -1 a los %.1f s=%s; sin cámara, resbala hasta el final y cae=%s'):format(t, tostring(ok), tostring(pc.resin == nil)))
end

-- Los GOTERONES: resina que cuelga de la boca de un tronco (side 'up') o sube de la de abajo ('down') y estrecha el hueco: por el centro
-- te pega; por el sitio libre se pasa; pegado en el de abajo no se resbala hasta la madera
function cases.goteron()
    local function through(side, row, rows, y)
        local lv = stage(60, { { 14, 4, 5 } }, nil, true, { { type = 'resin', col = 14, row = row, props = { rows = rows, side = side } } })
        local pa = player(lv, 10 * T, y)
        local hit = false
        stub.state.right = true
        step(lv, 2.5, function() if pa.y > y + 14 and pa.vy > -60 then stub.state.jump_pressed = true end; hit = pa.resin ~= nil; return hit end)
        clearInput()
        return hit, pa, lv
    end
    local up, pa = through('up', 4, 2, 5.2 * T)
    local free, pb = through('up', 4, 2, 7.2 * T)
    local low, pc, lc = through('down', 8, 1, 7.6 * T)
    local hp0 = pc.hp
    step(lc, 4)
    local still = pc.resin ~= nil and pc.hp == hp0
    local n = flaps(lc, 12, function() return pc.resin == nil end)
    check('goteron', up and pa.hp == pa.hpMax and not free and pb.x > 15 * T and pb.hp == pb.hpMax and low and still and n >= 4 and n <= 7,
          ('colgando: por el centro pega=%s, por debajo se pasa=%s; de abajo: pega=%s, no resbala hasta la madera=%s, sale en %d'):format(
          tostring(up), tostring(not free and pb.x > 15 * T), tostring(low), tostring(still), n))
end

function cases.serreria()
    -- el tronco: a su ritmo, avisa, y quita 1 UNA vez a quien está debajo; la ráfaga lo parte
    local chute = { type = 'logchute', col = 12, row = 1, props = {} }
    local lv = stage(60, nil, nil, true, { chute })
    local e = lv.liveEntities[1]
    local pa = player(lv, 6 * T, 5 * T)
    local falls, warned, prev = 0, 0, nil
    step(lv, 8, function()
        hover(pa, 5 * T)
        if e.state == 'warn' and falls == 0 then warned = warned + DT end
        if e.state == 'fall' and prev ~= 'fall' then falls = falls + 1 end
        prev = e.state
    end)
    local away = pa.hp == pa.hpMax
    pa.x = 12 * T
    local hp0 = pa.hp
    step(lv, 5, function() hover(pa, 5 * T); pa.x = 12 * T; return pa.hp < hp0 end)
    local src = pa.lastHit and pa.lastHit.what
    local once = pa.hp == hp0 - 1 and e.state ~= 'fall'
    pa.x, pa.hp, pa.invT = 9 * T, pa.hpMax, 0
    step(lv, 6, function() hover(pa, 5 * T); pa.x = 9 * T; return e.state == 'fall' and e.deadTimer > 0.2 end)
    local _, ly = e:loadPos()
    local broke = e:onSpecialHit(2, pa) == true and e.state == 'hit'
    check('serreria', falls >= 2 and warned >= 0.6 and away and once and src == 'logchute' and broke,
          ('tronco: cae %d veces en 8 s, avisa %.2f s; lejos no hace nada=%s; debajo, -1 una vez=%s (%s); la ráfaga lo parte a %.1f=%s'):format(falls, warned, tostring(away), tostring(once), tostring(src), ly / T, tostring(broke)))
    -- la sierra: va y viene por su raíl sin salirse y corta a quien toca
    for _, axis in ipairs({ 'v', 'h' }) do
        local l2 = stage(60, nil, nil, true, { { type = 'sawblade', col = 12, row = 3, props = { axis = axis, tiles = 5 } } })
        local s = l2.liveEntities[1]
        local pb = player(l2, 4 * T, 9 * T)
        local lo, hi, off, far = math.huge, -math.huge, 0, 0
        local px, py
        step(l2, 9, function()
            hover(pb, 9 * T)
            local x, y = s:bladePos()
            local k = axis == 'v' and y or x
            lo, hi = math.min(lo, k), math.max(hi, k)
            off = math.max(off, math.abs((axis == 'v' and x or y) - (axis == 'v' and 11.5 or 2.5) * T))
            if px then far = math.max(far, math.abs(x - px) + math.abs(y - py)) end
            px, py = x, y
        end)
        local a0 = (axis == 'v' and 2.5 or 11.5) * T
        local rail = math.abs(lo - a0) < 6 and math.abs(hi - (a0 + 4 * T)) < 6 and off < 1 and far < 8
        local safe = pb.hp == pb.hpMax
        pb.x, pb.y = 11.5 * T, 3.5 * T
        step(l2, 5, function() hover(pb, 4 * T); return pb.hp < pb.hpMax end)
        check('serreria', rail and safe and pb.hp == pb.hpMax - 1 and pb.lastHit.what == 'sawblade',
              ('sierra %s: recorre de %.0f a %.0f px sin saltos (%.1f px por paso)=%s; lejos no hace nada=%s; tocarla, -1=%s'):format(axis, lo, hi, far, tostring(rail), tostring(safe), tostring(pb.hp == pb.hpMax - 1)))
    end
end

function cases.paraguas()
    local bad, msg = {}, {}
    local function want(name, ok) msg[#msg + 1] = name .. '=' .. tostring(ok); if not ok then bad[#bad + 1] = name end end
    -- bajo lo que cae: con paraguas nada, sin él sí
    local function under(kind, x, open, secs)
        local lv = stage(60, nil, nil, true, { { type = kind, col = 12, row = 1, props = {} } })
        local pa = player(lv, x, 5 * T)
        local down, shed = 0, false
        step(lv, secs or 6, function()
            hover(pa, 5 * T); pa.x = x
            if open then pa.effects = pa.effects or {}; pa.effects.umbrella = 9 end
            down = math.max(down, pa.y)
            shed = shed or lv.liveEntities[1].state == 'hit'
            return (pa.snowLoad or 0) > 0 or pa.hp < pa.hpMax
        end)
        clearInput()
        return (pa.snowLoad or 0) == 0 and pa.hp == pa.hpMax, down, shed
    end
    local s1, _, sh1 = under('snowbranch', 12 * T, true)
    local l1, _, sh2 = under('logchute', 12 * T, true)
    want('nieve resbala', s1 and sh1 and not (under('snowbranch', 12 * T, false)))
    want('tronco resbala', l1 and sh2 and not (under('logchute', 12 * T, false)))
    -- (la cortina: lo que cae en 0,25 s dentro del chorro y fuera, con el paraguas)
    local function sand(x, open)
        local lv = stage(60, nil, nil, true, { { type = 'sandfall', col = 12, row = 1, props = { cols = 3 } } })
        local e = lv.liveEntities[1]
        local pa = player(lv, x, 2 * T)
        if open then pa:usePowerup('umbrella') end
        step(lv, 6, function() pa.y, pa.vy = 2 * T, 0; return e.state == 'pour' and e.deadTimer > 0.3 end)
        pa.y, pa.vy = 2 * T, 0
        step(lv, 0.25)
        return pa.y - 2 * T
    end
    local free, wet, dry = sand(5 * T, false), sand(12.5 * T, false), sand(12.5 * T, true)
    want(('la arena no empuja (%.0f; sin él %.0f, fuera %.0f)'):format(dry, wet, free), math.abs(dry - free) < 1 and wet > free * 1.4)
    -- la sierra, sí: no cae de arriba
    local lv = stage(60, nil, nil, true, { { type = 'sawblade', col = 12, row = 4, props = { axis = 'v', tiles = 3 } } })
    local pa = player(lv, 11.5 * T, 5 * T)
    pa:usePowerup('umbrella')
    step(lv, 4, function() hover(pa, 5 * T); return pa.hp < pa.hpMax end)
    want('la sierra corta igual', pa.hp == pa.hpMax - 1)
    -- una bomba: rebota y lo cierra, sin hacer nada; la siguiente explota
    local function bomb(open)
        local l2 = stage(60, nil, nil, true, {})
        local b = Entities.create({ type = 'glowbomb', col = 12, row = 1, props = {} })
        l2.liveEntities = { b }
        local pb = player(l2, b.x, 5 * T)
        if open then pb:usePowerup('umbrella') end
        local up = false
        step(l2, 3, function() pb.y, pb.vy, pb.x = 5 * T, 1, 11.5 * T; up = up or (b.state == 'falling' and b.vy < 0); return up or pb.hp < pb.hpMax end)
        local closed = not pb:hasEffect('umbrella')
        step(l2, 0.3, function() pb.y, pb.vy, pb.x = 5 * T, 1, 11.5 * T end)
        return pb.hp == pb.hpMax, up, closed
    end
    local ok1, up, closed = bomb(true)
    want('la bomba rebota y lo cierra', ok1 and up and closed and not (bomb(false)))
    -- la plasta de barro
    local l3 = stage(60, nil, nil, true, {})
    local m = Entities.create({ type = 'swampspit', col = 12, row = 1, props = {} })
    m.vx, m.vy, m.bx0, m.bx1 = 0, 0, -math.huge, math.huge
    l3.liveEntities = { m }
    local pc = player(l3, m.x, 5 * T)
    pc:usePowerup('umbrella')
    step(l3, 2, function() hover(pc, 5 * T); pc.x = m.x end)
    want('la plasta resbala', pc.hp == pc.hpMax and (pc.heavyT or 0) <= 0 and m.state ~= 'fly')
    clearInput()
    check('paraguas', #bad == 0, table.concat(msg, '; '))
end

function cases.jabon()
    local msg, bad = {}, false
    local function want(name, n, w) msg[#msg + 1] = ('%s: %d (sin jabón %d)'):format(name, n, w); if n ~= 1 or w < 3 then bad = true end end
    local function mud(kind, soap)
        local lv = stage(40, nil, nil, true); lv.mud = kind
        local pa = player(lv, 10 * T, 8 * T)
        if soap then pa:usePowerup('soap') end
        step(lv, 3, function() return pa.inMud end)
        step(lv, 0.4)
        return flaps(lv, 12, function() return not pa.inMud end)
    end
    for _, k in ipairs({ true, 'sand', 'snow' }) do want('fondo ' .. tostring(k), mud(k, true), mud(k, false)) end
    local function load(soap)
        local lv = stage(40, nil, nil, true)
        local pa = player(lv, 10 * T, 4 * T); pa.snowLoad = 4
        if soap then pa:usePowerup('soap') end
        return flaps(lv, 9, function() return (pa.snowLoad or 0) <= 0 end)
    end
    want('nieve encima', load(true), load(false))
    local function ice(soap)
        local lv = icy()
        local pa = player(lv, 10 * T, 8 * T)
        if soap then pa:usePowerup('soap') end
        step(lv, 3, function() return pa.iceBlock end)
        step(lv, 0.4)
        return flaps(lv, 12, function() return not pa.iceBlock end)
    end
    want('bloque de hielo', ice(true), ice(false))
    local function resin(soap)
        local lv = stage(60, nil, nil, true, { { type = 'resin', col = 14, row = 4, props = { rows = 4, side = 'right' } } })
        local pa = player(lv, 12 * T, 5 * T)
        if soap then pa:usePowerup('soap') end
        stub.state.right = true
        step(lv, 3, function() hover(pa, 5 * T); return pa.resin ~= nil end)
        clearInput()
        step(lv, 0.2)
        return flaps(lv, 12, function() return pa.resin == nil end)
    end
    want('resina', resin(true), resin(false))
    local lv = stage(40, nil, nil, true)
    local pa = player(lv, 10 * T, 4 * T)
    pa:usePowerup('soap'); pa.heavyT = 1
    flaps(lv, 1, function() return true end)
    local light = (pa.heavyT or 0) <= 0
    -- una burbuja de gas NO: lleva, no agarra
    local lb = muddy(stage(40, nil, nil, true, {}))
    local b = Entities.create({ type = 'gasbubble', col = 10, row = 6, props = {} })
    b.state = 'rise'
    lb.liveEntities = { b }
    local pb = player(lb, b.x, b.y)
    pb:usePowerup('soap')
    step(lb, 1, function() return pb.gasBubble end)
    local inside = pb.gasBubble ~= nil
    flaps(lb, 1, function() return false end)
    local still = inside and pb.gasBubble ~= nil
    clearInput()
    check('jabon', not bad and light and still, table.concat(msg, '; ') .. ('; la plasta se va al primero=%s; la burbuja de gas no se revienta=%s'):format(tostring(light), tostring(still)))
end

function cases.nieve_honda()
    local Mud = require 'src/world/systems/FlightMud'
    local J = require 'libs/json'
    local saved = J.decode(Model.load('assets/levels/_flappy_taiga.json'):encode()).mud
    local lv = Level.new('assets/levels/_flappy_taiga.json')
    local own = Mud.look(lv) ~= Mud.look({ mud = true }) and Mud.look(lv) ~= Mud.look({ mud = 'sand' })
    -- cada rama y cada mancha de resina, pegada a un tronco (lo que se pone, apoyado)
    local loose = {}
    for _, e in ipairs(lv.entities) do
        local s = e.props.side == 'left' and -1 or 1
        local n = e.type == 'snowbranch' and { s == 1 and e.col + 2 or e.col - 1, 1 } or (e.type == 'resin' and { e.col + s, e.props.rows }) or nil
        if n then for r = e.row, e.row + n[2] - 1 do if lv:getTile(n[1], r) ~= PILLAR_ID then loose[#loose + 1] = ('%s %d,%d'):format(e.type, e.col, r) end end end
    end
    check('nieve_honda', saved == 'snow' and lv.mud == 'snow' and own and #loose == 0, ('el editor guarda %s y el nivel dice %s; aspecto propio=%s; ramas y resina sin tronco: %s'):format(
          tostring(saved), tostring(lv.mud), tostring(own), #loose > 0 and table.concat(loose, ' ') or 'ninguna'))
end

-- ── LA TUNDRA (docs/design/flappy-zone-5-tundra.md) ──────────────────────────────────────────────────────────────────
function icy(W, pillars, scroll, ents)
    local lv = stage(W or 40, pillars, scroll, true, ents); lv.mud = 'ice'
    return lv
end

-- El mar helado: caer en él no atrapa: congela en un bloque que flota; se rompe machacando; sin machacar, -1 una vez
function cases.hielo()
    local Ice, Mud = require 'src/world/systems/FlightIce', require 'src/world/systems/FlightMud'
    local lv = icy()
    local pa = player(lv, 10 * T, 7 * T)
    step(lv, 2, function() return pa.iceBlock end)
    local hp0, x0 = pa.hp, pa.x
    local froze = pa.iceBlock ~= nil and not pa.inMud and hp0 == pa.hpMax
    stub.state.right = true
    step(lv, 1.0)
    clearInput()
    local floats = pa.iceBlock and math.abs(pa.x - x0) < 4 and pa.y > Mud.surfaceY(lv) - 60 and pa.y < Mud.surfaceY(lv) + 40 and pa.hp == hp0
    local n = flaps(lv, 12, function() return not pa.iceBlock end)
    local out = not pa.iceBlock and pa.vy < 0 and pa.hp == hp0
    check('hielo', froze and floats and out and n >= 5 and n <= 7, ('congela sin quitar vida=%s; flota sin control=%s; sale en %d pulsaciones hacia arriba=%s'):format(
          tostring(froze), tostring(floats), n, tostring(out)))
    -- sin machacar: -1 una vez, tarde, y con aviso; y luego nada lo vuelve a congelar un momento
    local l2 = icy()
    local pb = player(l2, 10 * T, 7 * T)
    step(l2, 2, function() return pb.iceBlock end)
    local t, warned, h = 0, false, pb.hp
    step(l2, 5, function() t = t + DT; if Ice.danger(pb) and pb.hp == h then warned = true end; return pb.hp < h end)
    local safe = not pb.iceBlock and not Ice.freeze(pb)
    local again = 0
    step(l2, 1.2, function() if pb.iceBlock then again = again + 1 end end)
    check('hielo', pb.hp == h - 1 and warned and t > 1.9 and t < 3 and safe and again == 0 and not pb.dying, ('sin machacar, -1 a los %.1f s, con aviso=%s; después nada lo congela enseguida=%s'):format(t, tostring(warned), tostring(safe and again == 0)))
    -- helado en el aire: cae a plomo; contra un pilar se rompe con -1; el borde de la ventana, lo mismo
    local l3 = icy(40, { { 10, 3, 4 } })
    local pc = player(l3, 9.5 * T, 4 * T)
    step(l3, DT)
    local ok = Ice.freeze(pc)
    step(l3, 2, function() return not pc.iceBlock end)
    local pillar = ok and pc.hp == pc.hpMax - 1 and pc.y < 9 * T
    local l4 = icy(120, nil, 300)
    local pd = player(l4, 3 * T, 4 * T)
    step(l4, DT)
    Ice.freeze(pd)
    local t4 = 0
    step(l4, 2.3, function() t4 = t4 + DT; return not pd.iceBlock end)
    check('hielo', pillar and pd.hp == pd.hpMax - 1 and pd.x >= l4.autoScroll.x and not pd.dying, ('helado en el aire cae y un pilar lo rompe con -1=%s; el borde de la ventana, -1 a los %.1f s'):format(tostring(pillar), t4))
    -- lo que dice el nivel y el editor
    local J = require 'libs/json'
    local saved = J.decode(Model.load('assets/levels/_flappy_tundra.json'):encode()).mud
    local real = Level.new('assets/levels/_flappy_tundra.json')
    check('hielo', saved == 'ice' and real.mud == 'ice' and Mud.look(real) == Mud.LOOKS.ice, ('el editor guarda %s y el nivel dice %s'):format(tostring(saved), tostring(real.mud)))
end

-- Pinchos y chorros: ritmo con aviso; dentro no hacen nada; fuera, -1 / congelan; todos pegados a su pilar
function cases.pinchos()
    for _, kind in ipairs({ 'icespike', 'frostjet' }) do
        local lv = icy(40, nil, nil, { { type = kind, col = 14, row = 8, props = { side = 'up', len = 3, rest = 1.5 } } })
        local e = lv.liveEntities[1]
        local pa = player(lv, 13.5 * T, 6.5 * T)
        local warnT, early, hitT, cycle, last, seq = 0, false, nil, 0, e.state, {}
        step(lv, 6, function()
            if e.state ~= last then seq[#seq + 1] = e.state; last = e.state end
            pa.x, pa.y, pa.vx, pa.vy = 13.5 * T, 6.5 * T, 0, 0
            if e.state == 'warn' then warnT = warnT + DT end
            local got = pa.hp < pa.hpMax or pa.iceBlock
            if got and e.state ~= 'out' then early = true end
            return got
        end)
        local res = kind == 'icespike' and pa.hp == pa.hpMax - 1 and not pa.iceBlock or kind == 'frostjet' and pa.hp == pa.hpMax and pa.iceBlock ~= nil
        -- lejos de su alcance, nada
        local l2 = icy(40, nil, nil, { { type = kind, col = 14, row = 8, props = { side = 'up', len = 3, rest = 1.5 } } })
        local pb = player(l2, 13.5 * T, 3.6 * T)
        step(l2, 6, function() pb.x, pb.y, pb.vx, pb.vy = 13.5 * T, 3.6 * T, 0, 0 end)
        check('pinchos', res and not early and warnT >= 0.6 and pb.hp == pb.hpMax and not pb.iceBlock,
              ('%s: avisa %.2f s, solo hace algo fuera=%s, su efecto=%s; más allá de su punta, nada=%s'):format(kind, warnT, tostring(not early), tostring(res), tostring(pb.hp == pb.hpMax and not pb.iceBlock)))
    end
    -- los cuatro lados: la caja sale de su casilla hacia donde dice
    local bad = {}
    for side, d in pairs({ up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }) do
        local lv = icy(40, nil, nil, { { type = 'icespike', col = 14, row = 6, props = { side = side, len = 3 } } })
        local e = lv.liveEntities[1]
        e.state, e.deadTimer = 'out', 0.4
        local b = e:box()
        local cx, cy = b.x + b.w / 2 - 13.5 * T, b.y + b.h / 2 - 5.5 * T
        if math.abs(cx - d[1] * T) > 12 or math.abs(cy - d[2] * T) > 12 then bad[#bad + 1] = side end
    end
    -- la ráfaga rompe el pincho un rato; al chorro no le hace nada
    local lv = icy(40, nil, nil, { { type = 'icespike', col = 14, row = 6, props = { side = 'up', len = 3 } }, { type = 'frostjet', col = 16, row = 6, props = { side = 'up', len = 3 } } })
    local s, j = lv.liveEntities[1], lv.liveEntities[2]
    s.state, s.deadTimer, j.state, j.deadTimer = 'out', 0.2, 'out', 0.2
    local stops, passes = s:onSpecialHit(1), j:onSpecialHit(1)
    check('pinchos', #bad == 0 and s.state == 'broken' and stops and not passes and j.state == 'out', ('lados mal: %s; la ráfaga rompe el pincho=%s y atraviesa el chorro=%s'):format(
          #bad > 0 and table.concat(bad, ' ') or 'ninguno', tostring(s.state == 'broken'), tostring(j.state == 'out')))
end

-- Nada flota: la costra de un pincho o un chorro, en los cuatro lados y sobre las tres piezas del pilar, no deja ni un hueco transparente
-- entre lo que sobresale y el pilar (el usuario, 2026-12-23)
function cases.costra()
    local Spurt = require 'src/world/entities/base/Spurt'
    local IN = Spurt.BASE_IN
    local function img(p) return love.image.newImageData('assets/images/world/' .. p .. '.png') end
    local parts = { down = img('tiles/pillar_tundra_under'), up = img('tiles/pillar_tundra_cap'), left = img('tiles/pillar_tundra'), right = img('tiles/pillar_tundra') }
    local bad, n = {}, 0
    for _, name in ipairs({ 'icesocket', 'frostvent' }) do
        local base = img('flappy/' .. name)
        for side, tile in pairs(parts) do
            -- ¿hay pilar a `d` px de arte del borde (1 = el primero de dentro), en la columna x del cuadro?
            local function solid(x, d)
                local tx, ty
                if side == 'down' then tx, ty = x, 16 - d elseif side == 'up' then tx, ty = 15 - x, d - 1
                elseif side == 'left' then tx, ty = d - 1, x else tx, ty = 16 - d, 15 - x end
                return select(4, tile:getPixel(tx * 4 + 1, ty * 4 + 1)) > 0.9
            end
            for x = 1, 14 do
                n = n + 1
                local y = 15
                while y >= 0 and select(4, base:getPixel(x, y)) < 0.9 do y = y - 1 end
                local out = y >= IN
                while y >= 0 and select(4, base:getPixel(x, y)) > 0.9 do y = y - 1 end
                local d = IN - 1 - y                                   -- (hasta dónde llega dentro)
                if not out or d < 1 or not (solid(x, math.min(16, d)) or solid(x, math.min(16, d + 1))) then bad[#bad + 1] = name .. ' ' .. side .. ' ' .. x end
            end
        end
    end
    check('costra', #bad == 0, ('%d columnas miradas; sueltas: %s'):format(n, #bad > 0 and table.concat(bad, ', ') or 'ninguna'))
end

-- La ventisca: tapa la vista menos un círculo, empuja poco; nada de golpe; el ancla y las gafas
function cases.ventisca()
    local function run(power)
        local lv = icy(90, nil, nil, { { type = 'whiteout', col = 10, row = 1, props = { corner = { col = 60, row = 11 } } } })
        local pa = player(lv, 25 * T, 5 * T)
        if power then pa:grantEffect(power) end
        local e = lv.liveEntities[1]
        local jump, last, maxA, minA, blew, calm = 0, 0, 0, 1, 0, false
        local x0 = pa.x
        step(lv, 9, function()
            hover(pa, 5 * T)
            if power then pa.effects[power] = 9 end
            local a = e:cover(pa)
            jump, last, maxA = math.max(jump, math.abs(a - last)), a, math.max(maxA, a)
            if e.state == 'blow' then blew = blew + DT end
            if blew > 1 and e.state == 'calm' then calm = true; minA = math.min(minA, a) end
        end)
        return maxA, minA, jump, blew, pa.x - x0, e
    end
    local maxA, minA, jump, blew, dx, e = run(nil)
    local _, _, _, _, dxA = run('anchor')
    local seeA = run('sight')
    local pf = { x = e.x0 - 7 * T, y = 5 * T, effects = {} }
    -- (cuánto se ve en lo peor: el radio del círculo claro, en casillas)
    local im = love.image.newImageData('assets/images/world/flappy/whiteout.png')
    local r = 0
    while select(4, im:getPixel(160 + r, 160)) < 0.5 do r = r + 1 end
    r = r * 4 / T
    check('ventisca', r > 2.4 and r < 3.8, ('en plena racha se ve a %.1f casillas'):format(r))
    check('ventisca', maxA > 0.94 and minA < 0.75 and minA > 0.55 and jump < 0.03 and blew > 2 and dx > 60 and math.abs(dxA) < 10 and seeA < 0.3 and e:cover(pf) == 0,
          ('tapa hasta %.2f y entre rachas aclara hasta %.2f; lo más que cambia en un paso %.3f; empuja %.0f px (con ancla %.0f); con gafas %.2f; lejos del área 0=%s'):format(
          maxA, minA, jump, dx, dxA, seeA, tostring(e:cover(pf) == 0)))
end

-- El granizo de la ventisca (`hail`): cae de lado, con el viento, solo en la racha; a quien no se mueve le da; el que se aparta, el que
-- lleva paraguas o el que tiene piedra encima, nada; sin `hail`, no hay
function cases.granizo()
    local function run(hail, o)
        o = o or {}
        local entry = { type = 'whiteout', col = 10, row = 1, props = { corner = { col = 60, row = 11 }, hail = hail, dir_left = true, dir_right = false, dir_up = false, dir_down = false } }
        local lv = icy(90, nil, nil, { entry })
        local pa = player(lv, 25 * T, 6 * T)
        local e, first, early, n, hits, side = nil, nil, false, 0, 0, true
        for _, x in ipairs(lv.liveEntities) do if x.def.name == 'whiteout' then e = x end end
        local flying = {}
        local t = 0
        step(lv, 12, function()
            t = t + DT
            hover(pa, 6 * T)
            pa.x = (o.dodge and 25 + 3 * math.sin(t * 2.5) or 25) * T
            if o.umbrella then pa:grantEffect('umbrella') end
            if pa.hp < pa.hpMax then hits = hits + pa.hpMax - pa.hp; pa.hp = pa.hpMax end
            for _, s in ipairs(lv.liveEntities) do
                if s.def.name == 'iceshot' then
                    local fly = s.alive and s.state == 'fly'
                    if fly and not flying[s] then
                        n = n + 1
                        if e.state ~= 'blow' then early = true end
                        if not (s.vx < 0 and s.vy > 0 and s.y < T) then side = false end
                    end
                    flying[s] = fly
                end
            end
        end)
        return n, hits, early, side
    end
    local n, hits, early, side = run(0.6)
    local n0 = run(0)
    local _, hitsU = run(0.6, { umbrella = true })
    local _, hitsD = run(0.6, { dodge = true })
    check('granizo', n >= 5 and hits >= 2 and not early and side and n0 == 0 and hitsU == 0 and hitsD < hits,
          ('%d granizos, %d golpes quieto y %d moviéndose; solo en la racha=%s, de arriba y con el viento=%s; con paraguas %d; sin `hail` %d'):format(n, hits, hitsD, tostring(not early), tostring(side), hitsU, n0))
end

-- El foco: barre; si te encuentra se queda contigo y dispara; el pilar para el tiro; la ráfaga lo rompe
function cases.foco()
    local ents = { { type = 'searchlight', col = 16, row = 1, props = { mount = 'up', swing = 30, period = 4 } } }
    local function world(pillars)
        local lv = icy(40, pillars, nil, ents)
        return lv, lv.liveEntities[1]
    end
    local lv, e = world()
    local pa = player(lv, 15.5 * T, 6 * T)
    local lit, shotT, t, hitT, fired = nil, nil, 0, nil, 0
    step(lv, 9, function()
        t = t + DT
        hover(pa, 6 * T); pa.x = 15.5 * T
        if e.state == 'lock' and not lit then lit = t end
        for _, s in ipairs(lv.liveEntities) do if s.def.name == 'iceshot' and s.alive and s.state == 'fly' and not shotT then shotT = t end end
        if pa.hp < pa.hpMax and not hitT then hitT = t end
        return hitT ~= nil
    end)
    check('foco', lit and shotT and hitT and shotT - lit >= 0.4 and shotT - lit < 1.2, ('te encuentra a los %.1f s; dispara %.2f s después; quieto en la luz, te da=%s'):format(lit or -1, (shotT or 0) - (lit or 0), tostring(hitT ~= nil)))
    -- fuera de su alcance, nunca; y detrás de un pilar, el tiro se queda en él
    local l2, e2 = world()
    local pb = player(l2, 28 * T, 5 * T)
    local seen = false
    step(l2, 8, function() hover(pb, 5 * T); pb.x = 28 * T; if e2.state == 'lock' then seen = true end end)
    local l3, e3 = world({ { 14, 9, 3 } })
    local pc = player(l3, 12.4 * T, 6 * T)
    e3.props.tilt = -25
    local lit3, n3 = false, 0
    step(l3, 10, function() hover(pc, 6 * T); pc.x = 12.4 * T; if e3.state == 'lock' then lit3 = true end end)
    check('foco', not seen and lit3 and pc.hp == pc.hpMax, ('lejos no te ve=%s; detrás de un pilar te ilumina=%s, pero el tiro se queda en él=%s'):format(tostring(not seen), tostring(lit3), tostring(pc.hp == pc.hpMax)))
    -- no da saltos: el haz se mueve seguido siempre
    local l4, e4 = world()
    local pd = player(l4, 14 * T, 6 * T)
    local jump, last = 0, e4:beamAngle()
    step(l4, 12, function() hover(pd, 6 * T); pd.hp = pd.hpMax; pd.x = (14 + 6 * math.sin(l4.liveEntities[1].clock or 0)) * T; local a = e4:beamAngle(); jump = math.max(jump, math.abs(a - last)); last = a end)
    local dies = e4:onSpecialHit(1, pd, 1)
    step(l4, 0.1)
    check('foco', math.deg(jump) < 3 and dies and (not e4.alive or e4.state ~= 'sweep' and e4.state ~= 'lock'), ('el haz gira como mucho %.1f grados por paso; la ráfaga lo rompe=%s'):format(math.deg(jump), tostring(dies)))
end

-- El señuelo: máquinas y focos van a por él; 8 s o un golpe; va con la ventana; a él no le pasa nada al jugador
function cases.senuelo()
    local lv = icy(200, nil, 200)
    local pa = player(lv, 8 * T, 5 * T)
    step(lv, 0.2, function() hover(pa, 5 * T) end)
    local used = pa:usePowerup('decoy')
    local d = pa.decoy
    local rel0 = d and d.x - lv.autoScroll.x or 0
    stub.state.right = true
    step(lv, 1, function() hover(pa, 5 * T) end)
    clearInput()
    local boss = Entities.create({ type = 'crabby', col = 10, row = 5, props = {} })
    local near = boss:nearestPlayer(lv)
    local stays = d and math.abs((d.x - lv.autoScroll.x) - rel0) < 12 and pa.x > d.x + 60
    local target = near == d and near ~= pa and near.x == d.x
    step(lv, 5, function() hover(pa, 5 * T) end)
    local lasts = pa.decoy ~= nil
    step(lv, 3, function() hover(pa, 5 * T) end)
    check('senuelo', used and stays and target and lasts and not pa.decoy and boss:nearestPlayer(lv) == pa, ('se queda en su sitio de la pantalla=%s; las máquinas van a por él=%s; dura 6 s=%s y a los 9 se ha ido=%s'):format(
          tostring(stays), tostring(target), tostring(lasts), tostring(not pa.decoy)))
    -- un tiro lo deshace y se gasta; el jugador, intacto
    local bad = {}
    for _, kind in ipairs({ 'iceshot', 'sandshot', 'netshot', 'glowbomb', 'loglob', 'swampspit', 'cannonball' }) do
        local l2 = icy(40)
        local pb = player(l2, 20 * T, 3 * T)
        pb:usePowerup('decoy')
        pb.decoy.x, pb.decoy.y, pb.decoy.homeY = 12 * T, 6 * T, 6 * T
        local s = Entities.create({ type = kind, col = 9, row = 6, props = {} })
        l2.liveEntities = { s }
        s:appearAt(9 * T, 6 * T)
        if kind == 'iceshot' or kind == 'cannonball' then s:shoot(12 * T, 6 * T) elseif kind == 'sandshot' then s:fire(1, 12 * T, 6 * T) elseif kind == 'netshot' then s:launch(6 * T, 0, nil, 1)
        elseif kind == 'glowbomb' then s:lob(12 * T, 6 * T) elseif kind == 'loglob' then s:toss(9 * T, 6 * T, 12 * T, 0) else s:launch('log', 1) end
        step(l2, 3, function() hover(pb, 3 * T); pb.x = 20 * T; return not pb.decoy end)
        if pb.decoy or pb.effects.decoy or s.state == 'fly' or s.state == 'falling' or s.state == 'fall' or pb.hp < pb.hpMax then bad[#bad + 1] = kind end
    end
    check('senuelo', #bad == 0, 'lo que no lo deshace (o hiere al jugador): ' .. (#bad > 0 and table.concat(bad, ' ') or 'nada'))
    -- el foco se queda con él
    local l3 = icy(40, nil, nil, { { type = 'searchlight', col = 16, row = 1, props = { mount = 'up', swing = 30, period = 4 } } })
    local e, pc = l3.liveEntities[1], player(l3, 15.5 * T, 6 * T)
    step(l3, 5, function() hover(pc, 6 * T); pc.x = 15.5 * T; return e.state == 'lock' end)
    pc:usePowerup('decoy')
    local x0 = pc.decoy.x
    step(l3, 1.2, function() hover(pc, 6 * T); pc.x = pc.x - 6 end)
    local ax = e:beamAt(pc.decoy and pc.decoy.y or 6 * T)
    check('senuelo', math.abs(ax - x0) < 60 and pc.x < x0 - 200, ('te vas y la luz se queda con el muñeco=%s (haz en %.0f, muñeco en %.0f, tú en %.0f)'):format(tostring(math.abs(ax - x0) < 60), ax, x0, pc.x))
end

-- La carga plena: llena el ataque (en una pelea, hasta 3); jaulas y muros solo cuentan lo recogido en la etapa
function cases.carga_plena()
    local lv = icy(40, nil, nil, { { type = 'cage', col = 16, row = 5, props = { minCharge = 3 } } })
    local pa = player(lv, 8 * T, 4.5 * T)
    pa:addCharge(1)
    pa:usePowerup('full_charge')
    local full, own, no = pa.charge == 5, pa:ownCharge(), pa:canUse('full_charge')
    local function burst(p)
        local seen
        local boss = { alive = true, x = 12 * T, y = 4.5 * T, onSpecialHit = function(_, power) seen = power; return false end, update = function() end, isGhost = function() return true end, def = {},
                       getOuterBounds = function(self) return { x = self.x - 32, y = self.y - 64, w = 64, h = 128 } end }
        setmetatable(boss, { __index = require('src/world/entities/base/Entity') })
        table.insert(lv.liveEntities, 1, boss)
        stub.state.special_pressed = true
        p.y, p.vy = 4.5 * T, 0
        step(lv, 1, function() hover(p, 4.5 * T) end)
        table.remove(lv.liveEntities, 1)
        return seen
    end
    local power = burst(pa)
    local cage = lv.liveEntities[1]
    local shut = cage.state == 'closed' and pa.charge == 0 and pa:ownCharge() == 0
    -- lo recogido después ocupa el sitio de lo embotellado
    pa:usePowerup('full_charge'); pa:addCharge(1); pa:addCharge(1); pa:addCharge(1)
    local mixed = pa.charge == 5 and pa:ownCharge() == 3
    burst(pa)
    local opened = cage.state ~= 'closed'
    -- en una pelea
    lv.bossZones = { { id = 1, state = 'fight', x0 = 0, y0 = 0, x1 = 40 * T, y1 = 11 * T, bosses = {}, arrived = 1, needed = 1, phase = 1 } }
    step(lv, 0.1, function() hover(pa, 4.5 * T) end)
    pa:addCharge(1); pa:usePowerup('full_charge')
    local three = pa.charge
    local noMore = not pa:canUse('full_charge')
    check('carga_plena', full and own == 1 and not no and power == 5 and shut and mixed and opened and three == 3 and noMore,
          ('llena a 5=%s (recogida %d; otra vez no=%s); a un jefe le da con %s; la jaula de 3 no se abre con ella=%s; con 3 recogidas sí=%s; en una pelea llega a %d y no más=%s'):format(
          tostring(full), own, tostring(not no), tostring(power), tostring(shut), tostring(mixed and opened), three, tostring(noMore)))
end

-- Todo lo de la Tundra, pegado a su pilar (lo que se pone, apoyado)
function cases.tundra_apoyada()
    local lv = Level.new('assets/levels/_flappy_tundra.json')
    local D, loose, n = { up = { 0, 1 }, down = { 0, -1 }, left = { 1, 0 }, right = { -1, 0 } }, {}, 0
    for _, e in ipairs(lv.entities) do
        if e.type == 'icespike' or e.type == 'frostjet' then
            local d = D[e.props.side]
            n = n + 1
            if lv:getTile(e.col + d[1], e.row + d[2]) ~= PILLAR_ID or lv:getTile(e.col, e.row) == PILLAR_ID then loose[#loose + 1] = ('%s %d,%d'):format(e.type, e.col, e.row) end
        end
    end
    check('tundra', n > 0 and #loose == 0, ('%d pinchos y chorros; sin pilar: %s'):format(n, #loose > 0 and table.concat(loose, ' ') or 'ninguno'))
end

-- ── EL OCÉANO (docs/design/flappy-zone-6-ocean.md) ────────────────────────────────────────────────────────────────────
local function ocean(W, pillars, scroll, ents)
    local lv = stage(W or 40, pillars, scroll, true, ents); lv.mud = 'sea'
    for _, e in ipairs(lv.liveEntities or {}) do e.levelRef = lv end
    return lv
end
local function named(lv, name) for _, e in ipairs(lv.liveEntities) do if e.def.name == name then return e end end end
local function flying(lv, name) local n = {}; for _, e in ipairs(lv.liveEntities) do if e.def.name == name and e.alive and e.state == 'fly' then n[#n + 1] = e end end; return n end

function cases.mar()
    local Mud = require 'src/world/systems/FlightMud'
    local lv = ocean()
    local pa = player(lv, 10 * T, 7 * T)
    step(lv, 2, function() return pa.inMud end)
    local caught, hp0 = pa.inMud and pa.hp == pa.hpMax, pa.hp
    local n = flaps(lv, 12, function() return not pa.inMud end)
    check('mar', caught and not pa.inMud and pa.vy < 0 and pa.hp == hp0, ('atrapa sin quitar vida=%s; sale en %d pulsaciones'):format(tostring(caught), n))
    -- la marea y las olas: suben lo que dicen, sin saltos ni en el tiempo ni a lo ancho
    for _, kind in ipairs({ 'tide', 'roll' }) do
        local l2 = ocean(60, nil, nil, { { type = 'swell', col = 10, row = 11, props = { corner = { col = 45, row = 11 }, kind = kind, rows = 2, period = 4 } } })
        local base, top, low, jumpT, jumpX, last = Mud.surfaceY(l2), 0, 1e9, 0, 0, nil
        local pf = player(l2, 3 * T, 4 * T)
        step(l2, 9, function()
            hover(pf, 4 * T); pf.x = 3 * T
            local h = base - Mud.surfaceY(l2, 28 * T)
            if last then jumpT = math.max(jumpT, math.abs(h - last)) end
            last = h
            top, low = math.max(top, h), math.min(low, h)
            for x = 8 * T, 47 * T, 16 do jumpX = math.max(jumpX, math.abs(Mud.surfaceY(l2, x) - Mud.surfaceY(l2, x + 16))) end
        end)
        check('mar', math.abs(top - 2 * T) < 6 and low < 2 and jumpT < 8 and jumpX < 30 and Mud.surfaceY(l2, 5 * T) == base,
              ('%s: sube %.0f px (de %.0f) y baja hasta %.0f; como mucho %.1f px por paso y %.0f cada 16 px; fuera del área, quieto'):format(kind, top, 2 * T, low, jumpT, jumpX))
    end
    -- la marea alcanza a quien espera bajo, y va con ella
    local l3 = ocean(60, nil, nil, { { type = 'swell', col = 5, row = 11, props = { corner = { col = 50, row = 11 }, kind = 'tide', rows = 3, period = 5 } } })
    local pb = player(l3, 25 * T, 8.2 * T)
    local got = false
    step(l3, 5, function() if not pb.inMud then hover(pb, 8.2 * T); pb.x = 25 * T else got = true; return true end end)
    check('mar', got and pb.y < 9 * T, ('la marea coge a quien está en la fila 9=%s (y %.0f)'):format(tostring(got), pb.y))
    -- la cantera: sin mar; caer es el fondo de siempre
    local l4 = ocean(60, nil, nil, { { type = 'quarry', col = 10, row = 11, props = { corner = { col = 40, row = 11 } } } })
    local pc = player(l4, 25 * T, 6 * T)
    local muddy = false
    step(l4, 3, function() if pc.inMud then muddy = true end; return pc.hp < pc.hpMax end)
    check('mar', not muddy and pc.hp == pc.hpMax - 1 and Mud.wet(l4, 5 * T) and not Mud.wet(l4, 25 * T), ('en la cantera no hay mar=%s; caer quita 1 (%d)'):format(tostring(not muddy), pc.hpMax - pc.hp))
    local J = require 'libs/json'
    local saved = J.decode(Model.load('assets/levels/_flappy_oceano.json'):encode()).mud
    local real = Level.new('assets/levels/_flappy_oceano.json')
    check('mar', saved == 'sea' and Mud.look(real) == Mud.LOOKS.sea, 'el editor guarda ' .. tostring(saved))
end

-- Lo que sale a ratos: con aviso, solo hiere fuera, la ráfaga lo corta
local function spurtCase(kind, props, warnMin, y)
    local lv = ocean(40, nil, nil, { { type = kind, col = 14, row = 11, props = props } })
    local e, pa = named(lv, kind), player(lv, 13.5 * T, y)
    local warnT, early = 0, false
    step(lv, 8, function()
        pa.x, pa.y, pa.vx, pa.vy = 13.5 * T, y, 0, 0
        if e.state == 'warn' then warnT = warnT + DT end
        if pa.hp < pa.hpMax and e.state ~= 'out' then early = true end
        return pa.hp < pa.hpMax
    end)
    local cut = e:onSpecialHit(1, pa, 1)
    local st = e.state
    check(kind, pa.hp == pa.hpMax - 1 and not early and warnT >= warnMin and cut and st == 'broken', ('avisa %.2f s; quita %d y solo fuera=%s; la ráfaga lo corta=%s'):format(warnT, pa.hpMax - pa.hp, tostring(not early), tostring(cut)))
    return lv, e
end
function cases.pez()
    spurtCase('leapfish', { len = 5, span = 0, rest = 1 }, 0.6, 7 * T)
    local lv = ocean(40, nil, nil, { { type = 'leapfish', col = 20, row = 11, props = { len = 5, span = -4, rest = 0.5 } } })
    local e, pa, hi, xs = named(lv, 'leapfish'), player(lv, 5 * T, 4 * T), 1e9, {}
    step(lv, 4, function() hover(pa, 4 * T); pa.x = 5 * T; if e.state == 'out' then local b = e:box(); hi = math.min(hi, b.y + b.h / 2); xs[#xs + 1] = b.x + b.w / 2 end end)
    local base = require('src/world/systems/FlightMud').surfaceY(lv)
    check('pez', math.abs((base - hi) / T - 5) < 0.5 and math.abs(xs[1] - 19.5 * T) < 40, ('salta %.1f casillas (de 5)'):format((base - hi) / T))
end
function cases.tromba()
    spurtCase('waterspout', { len = 11, range = 0, rest = 1 }, 0.9, 5 * T)
    -- tira hacia ella; el ancla, la mitad; por encima de una baja se pasa
    local function drift(anchor, len, y)
        local lv = ocean(40, nil, nil, { { type = 'waterspout', col = 20, row = 11, props = { len = len, range = 0, rest = 0.3 } } })
        local pa = player(lv, 17 * T, y)
        step(lv, 1.6, function() hover(pa, y); pa.x = 17 * T; if anchor then pa:grantEffect('anchor') end end)
        local x0 = pa.x
        step(lv, 0.8, function() hover(pa, y) end)
        return pa.x - x0, pa.hpMax - pa.hp
    end
    local d1, d2, d3 = drift(false, 11, 5 * T), drift(true, 11, 5 * T), drift(false, 5, 3 * T)
    check('tromba', d1 > 25 and d2 > 5 and d2 < d1 * 0.7 and math.abs(d3) < 4, ('en 0,8 s tira %.0f px (con ancla %.0f); por encima de una baja %.0f'):format(d1, d2, d3))
end
function cases.barco()
    for _, gun in ipairs({ 'aim', 'fan', 'lob' }) do
        local ents = { { type = 'gunboat', col = 20, row = 11, props = { gun = gun, every = 1.6 } } }
        local lv = ocean(40, nil, nil, ents)
        local e, pa = named(lv, 'gunboat'), player(lv, 14 * T, 5 * T)
        local aimT, n, hits, was = 0, 0, 0, 0
        step(lv, 6, function()
            hover(pa, 5 * T); pa.x = 14 * T
            if e.state == 'aim' and n == 0 then aimT = aimT + DT end
            local f = #flying(lv, 'cannonball'); n = math.max(n, f - 0 > was and f or n); was = f
            if pa.hp < pa.hpMax then hits = hits + pa.hpMax - pa.hp; pa.hp = pa.hpMax end
        end)
        check('barco', aimT >= 0.6 and hits >= 1 and n >= (gun == 'fan' and 3 or 1), ('%s: avisa %.2f s, %d balas a la vez, quieto te da %d veces'):format(gun, aimT, n, hits))
    end
    -- un pilar para la bala; el barco va con la ola; la ráfaga lo hunde
    local lv = ocean(40, { { 17, 9, 2 } }, nil, { { type = 'gunboat', col = 20, row = 11, props = { gun = 'aim' } }, { type = 'swell', col = 8, row = 11, props = { corner = { col = 34, row = 11 }, kind = 'tide', rows = 2, period = 3 } } })
    local e, pa = named(lv, 'gunboat'), player(lv, 13 * T, 4 * T)
    local y0, y1 = 1e9, 0
    step(lv, 5, function() hover(pa, 4 * T); pa.x = 13 * T; y0, y1 = math.min(y0, e.y), math.max(y1, e.y) end)
    local safe = pa.hp == pa.hpMax
    local sunk = e:onSpecialHit(1, pa, 1)
    step(lv, 1)
    check('barco', safe and y1 - y0 > 1.8 * T and sunk and (not e.alive or e.state ~= 'idle' and e.state ~= 'aim'), ('detrás de un pilar no te da=%s; sube y baja %.0f px con la marea; la ráfaga lo hunde=%s'):format(tostring(safe), y1 - y0, tostring(sunk)))
end
function cases.espuma()
    local lv = ocean(90, nil, nil, { { type = 'whiteout', col = 10, row = 1, props = { corner = { col = 60, row = 11 }, look = 'spray', hail = 0.6, dir_left = true, dir_right = false, dir_up = false, dir_down = false } } })
    local e, pa, n, planks, cov, seen, hits = named(lv, 'whiteout'), player(lv, 25 * T, 6 * T), 0, 0, 0, {}, 0
    step(lv, 12, function()
        hover(pa, 6 * T); pa.x = 25 * T
        cov = math.max(cov, e:cover(pa))
        if pa.hp < pa.hpMax then hits = hits + 1; pa.hp = pa.hpMax end
        for _, s in ipairs(flying(lv, 'cannonball')) do if not seen[s] then seen[s] = true; n = n + 1; if s.plank then planks = planks + 1 end end end
    end)
    check('espuma', cov > 0.9 and n >= 3 and planks == n and hits >= 1, ('tapa %.2f; %d tablones (%d de %d con su dibujo); quieto, %d golpes'):format(cov, n, planks, n, hits))
end

-- La raqueta: subiendo, cualquier disparo vuelve; cayendo, duele
function cases.raqueta()
    local bad, falls = {}, {}
    for _, kind in ipairs({ 'cannonball', 'iceshot', 'sandshot', 'netshot', 'loglob', 'swampspit' }) do
        for _, up in ipairs({ true, false }) do
            local lv = ocean(40)
            local pa = player(lv, 15 * T, 6 * T)
            pa:grantEffect('racket')
            local s = Entities.create({ type = kind, col = 9, row = 6, props = {} })
            lv.liveEntities = { s }
            s.levelRef = lv
            s:appearAt(9 * T, 6 * T)
            if kind == 'cannonball' or kind == 'iceshot' then s:shoot(15 * T, 6 * T) elseif kind == 'sandshot' then s:fire(1, 15 * T, 6 * T) elseif kind == 'netshot' then s:launch(6 * T, 0, nil, 1)
            elseif kind == 'loglob' then s:toss(9 * T, 6 * T, 15 * T, 0) else s:launch('log', 1) end
            local back = false
            step(lv, 3, function()
                -- (siempre a la altura del disparo, subiendo o cayendo)
                pa.x, pa.y, pa.vx, pa.vy = 15 * T, s.y, 0, up and -200 or 200
                if s.returned then back = true end
                return back or pa.hp < pa.hpMax or pa.netted or not s.alive or s.state == 'reserve'
            end)
            local hurt = pa.hp < pa.hpMax or pa.netted ~= nil and pa.netted ~= false
            if up and hurt then bad[#bad + 1] = kind end
            if not up and back then falls[#falls + 1] = kind end
        end
    end
    check('raqueta', #bad == 0 and #falls == 0, ('subiendo le hieren: %s; cayendo los devuelve: %s'):format(#bad > 0 and table.concat(bad, ' ') or 'ninguno', #falls > 0 and table.concat(falls, ' ') or 'ninguno'))
    -- la bala vuelve a su barco y lo hunde; el tiro de un foco lo rompe
    for _, m in ipairs({ { 'gunboat', { gun = 'aim' }, 11 }, { 'searchlight', { mount = 'up', swing = 30, period = 4 }, 1 } }) do
        local lv = ocean(40, nil, nil, { { type = m[1], col = 18, row = m[3], props = m[2] } })
        local e, pa = named(lv, m[1]), player(lv, 14 * T, 5 * T)
        local down = false
        step(lv, 14, function()
            pa:grantEffect('racket')
            pa.x, pa.y, pa.vx, pa.vy = (m[1] == 'gunboat' and 14 or 17.5) * T, 5 * T, 0, -200
            down = not e.alive or e.SPECIAL_DEATH[e.state] or e.state == 'dead' or e.state == 'broken'
            return down
        end)
        check('raqueta', down and pa.hp == pa.hpMax, ('%s: su propio disparo lo rompe=%s'):format(m[1], tostring(down)))
    end
end

-- El flotador: rebota en todos los fondos de la campaña; en el vacío del Valle y en la cantera, no
function cases.flotador()
    local out = {}
    local ok = true
    for _, mud in ipairs({ true, 'sand', 'snow', 'ice', 'sea' }) do
        local lv = ocean(40); lv.mud = mud
        local pa = player(lv, 10 * T, 6 * T)
        pa:grantEffect('float')
        local bounce, caught = 0, false
        local was = 1
        step(lv, 4, function()
            if pa.inMud or pa.iceBlock then caught = true end
            if pa.vy < -200 and was >= 0 then bounce = bounce + 1 end
            was = pa.vy
        end)
        ok = ok and bounce >= 1 and not caught and pa.hp == pa.hpMax
        out[#out + 1] = ('%s %d'):format(tostring(mud), bounce)
    end
    local lv = ocean(40); lv.mud = nil
    local pa = player(lv, 10 * T, 6 * T)
    pa:grantEffect('float')
    step(lv, 3, function() return pa.hp < pa.hpMax end)
    check('flotador', ok and pa.hp == pa.hpMax - 1, ('rebotes en 4 s: %s; sin fondo que rebote (el Valle), quita 1=%s'):format(table.concat(out, ', '), tostring(pa.hp == pa.hpMax - 1)))
end

local ORDER = { 'aleteo', 'ventana', 'pilar', 'fondo', 'victoria', 'soporte', 'reaparece', 'exclusivo', 'normal', 'carga', 'ataque', 'jaula', 'lanzarredes', 'lanzarredes_techo', 'muro', 'reja', 'lodo', 'hundirse', 'burbuja', 'explosion', 'movedizas', 'tormenta', 'racha', 'cortina', 'suave', 'espejismo', 'nieve', 'resina', 'goteron', 'serreria', 'paraguas', 'jabon', 'nieve_honda', 'hielo', 'pinchos', 'costra', 'ventisca', 'granizo', 'foco', 'senuelo', 'carga_plena', 'tundra_apoyada', 'mar', 'pez', 'tromba', 'barco', 'espuma', 'raqueta', 'flotador', 'liana', 'farol', 'powerups', 'etapa', 'etapa_arriba', 'motas', 'cargas' }
function love.load()
    local only = os.getenv('CASE')
    if os.getenv('SEED') then math.randomseed(tonumber(os.getenv('SEED'))) end
    local ran = 0
    for _, name in ipairs(ORDER) do
        if not only or only == name then
            ran = ran + 1
            local ok, err = pcall(cases[name])
            if not ok then check(name, false, 'error de Lua: ' .. tostring(err)) end
        end
    end
    if ran == 0 then check(only, false, 'ese caso no existe (o no está en ORDER)') end       -- (sin esto daba OK sin probar nada)
    print(fails == 0 and 'TODO OK' or ('FALLOS: ' .. fails))
    love.event.quit(fails == 0 and 0 or 1)
end
