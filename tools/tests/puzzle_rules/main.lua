-- tools/tests/puzzle_rules — LAS SALAS DE PUZLES (docs/design/puzzle-rooms.md), caso a caso. Los de reglas, en salas hechas
-- a mano con el paso de verdad (Sim.step) y un jugador real con mandos de prueba; los de la pantalla, con el juego entero.
--   muro_*       el muro agrietado (`breakBy = ram`) se rompe embistiéndolo por los cuatro lados; `cols` = su ancho
--   el Aplastador, EMPUJADO (una casilla cada vez): cabezazo, culetazo, lado, lado_altura, una_a_una, atraviesa, dos_juntos, quieto
--   …y LANZADO por su Activador: lanza_4 (las 4 direcciones, con muro y sin él), explota (al romper el muro), otra_vez, ladrillos, golpe, encima, montado, roza, dos, lento, enemigos
--   las SALAS y su reinicio: restaura, vecina, llevada, en_marcha, una_vez, enterrada, muerte, borde, entrada,
--   cierra y cierra_puerta (la anterior, para siempre), campana (el eco), su_sitio (lo que reaparece no sale dentro del Aplastador)
--   en el juego entero (AdventureState): se_oye (lo que se ve de la sala se oye), camara y camara_enorme (la sala entera, centrada), boton, pausa, cancelar, jefe, doble (una sola vez, a 60 y a 20 FPS), puntos
--   el PASO 2: placa, placa_quien, placa_fija, placa_bloques (la placa de presión), soltar, camino, estalla, inofensivo, trampolin, llega,
--   asoma (el Gummy del camino y su madriguera), sorpresa, sorpresa_caja, ocupado (el Bloque sorpresa),
--   flecha, pinchos, restaura_2 (el reinicio, con el Gummy en cada estado) y lento_2 (a 20 FPS)
--   el NIVEL DE PRUEBA (assets/levels/prueba_aplastador.json): solucion_1..3 (cada sala, con un jugador de verdad), salida_3 y estropeado
--   (un lanzamiento malo, reinicio, y la solución sigue valiendo); y el del paso 2 (prueba_gummy_camino.json): gummy_1..3 y gummy_directo. Que sin ella no se llega: level_solve (battery.txt)
--   los NIVELES SECRETOS de la Fortaleza: prensa_1..5 (la solución de cada sala, con los saltos que pide), directo_prensa (sin preparar
--   no se abre; reinicio; y se resuelve) y atajo_prensa (la puerta de una placa no se cruza sin el peso)
--   no_sale y no_sale_linea (una caja no sale de su sala)
--   seguido_prensa y seguido_linea (las siete salas en orden en el MISMO nivel) y enlaces (nada obedece a la fuente de otra sala)
--   linea_1..5, directo_linea y lento_linea (a 20 FPS): lo mismo en Línea de Montaje, y que sin el último paso el Gummy explota
--   los de la Pradera: corral_1..3, directo_corral, seguido_corral; paseo_1..3, directo_paseo, seguido_paseo, lento_paseo
--   los de la Costa: muelle_1..4, directo_muelle, peso_muelle (los atajos), orilla_muelle, agachado_muelle, seguido_muelle; rumbo_1..4, directo_rumbo, seguido_rumbo, lento_costa
--   lo de la Jungla: golpea (el Aplastador lanzado golpea Activadores), lanzador, reja; ruinas_1..4, directo_ruinas, seguido_ruinas;
--   safari_1..4, directo_safari, alreves_safari (la 3, empezando por el final), seguido_safari, lento_jungla
--   los IMANES (Costa Helada): iman_llama, iman_sujeta, iman_apaga, iman_toque, iman_ritmo, iman_empuja, iman_antenas, iman_rincon, iman_palanca, iman_gordo, iman_monta, iman_linea, iman_fila, iman_dos, iman_lanza, iman_reinicia, iman_estorbo (al azar; SEED=n)
--   astillero_1..5, golpe_astillero (lanzarlo sin pensar, desde donde se deje aparcar, no hace daño), vuelta_astillero (del suelo de la salida de la 5 se vuelve arriba), trampa_iman (lo que se intenta primero no abre ni quita vida), loco_astillero_3, _4, loco_polizon_2, _5 (Activadores al azar; GAMES=n, SEED=n), foso_astillero (la 5: ni con el salto más largo);
--   polizon_1..5, directo_polizon, momento_polizon (la palanca a destiempo), palancas_polizon (la 2, a turnos); seguido_*, lento_* (20 FPS) y rapido_* (144 FPS) de los dos;
--   iceberg_hueco, vida_tempanos (la salida secreta de 6-2), charcas_tempanos_1..5 (de cada una de sus charcas se sale, con los témpanos donde sea); campanario_ahogado, vida_cavernas (la de 7-1); gran_telescopio, vida_observatorio (la de 8-3)
--   el ENSAYO de la Campana del Eco (Cuevas): ensayo_vuelve (con todo a medias), ensayo_repite, ensayo_sube (se lleva a quien va encima), ensayo_placa, ensayo_apunta, ensayo_fuera (morir, salir,
--   reiniciar), ensayo_dos, ensayo_otra_vez, ensayo_premios, ensayo_polvo (con el aire dándose la vuelta), ensayo_azar (al azar; SEED=n); ensayo_real (en el juego entero: el marco, el fogonazo, el eco a la vista); salas (SHOT=1 LEVELS=id,id: fotos de sus salas como se ven al entrar)
--   los niveles de las Cuevas: campanario_1..6, espeleologo_1..5; directo_* (sin la campana no se abren), prisa_espeleologo (la 3, a la carrera), espera_campanario (junto a la salida, el lanzado no hace daño), boton_espeleologo (de donde no se vuelve, un botón), ensayo_borde, azar_* (RUNS, SECS, SEED), seguido_*, lento_*, rapido_*
--   los GEMELOS (Montañas): gemelo_mueve, gemelo_solo, gemelo_espera, gemelo_viudo, gemelo_encima, gemelo_lanza, gemelo_reinicia;
--   glaciar_1..5, directo_glaciar, seguido_glaciar, lento_glaciar, unica_glaciar (sin cambiar la distancia no se abre), grieta_glaciar, atajo_glaciar;
--   expedicion_1..5, directo_expedicion, prisa_expedicion (la 4, sin las flechas), seguido_expedicion, lento_expedicion; cabina_vieja, vida_teleferico (la salida secreta de 5-2)
--   los de la Isla Estelar: esclusas_1..6, astronauta_1..6; directo_* (selladas), prueba_* (lo primero que se intenta), momento_* (cuánto dura el bueno), aporrea_astronauta (sin pensar no se abre), pozo_esclusas, solo_astronauta (todas las combinaciones), azar_*, boton_* (RUNS, SECS, SEED), seguido_*, lento_*, rapido_*
--   techo_entero (un muro agrietado del techo no se atraviesa a saltos), tabla_muro (ni bajando agachado por la tabla de debajo), agachado_debajo (bajo cualquier cosa sólida) · fondo (el cielo no salta al salir de la última sala)
--   vida_playa (la vida extra de la Playa de los Rebotes no cambia de número)
--   cabana, repisa (lo mismo que casita, en la Playa de los Rebotes y en Río Revuelto; de la repisa se sale por su plataforma: repisa_sale)
--   casita_tronco (cómo se entra en la casita: por el tronco falso), cabana_fachada (solo se abre con el jugador dentro), vidas_carteles (quitar carteles no movió ninguna vida extra)
--   casita (la salida secreta del Bosque de los Interruptores: quien sigue hacia la derecha por las copas, saltando como sea, no la toca)
--   tools/tests/run.sh puzzle_rules     (CASE=nombre[,otro]: solo esos; PART=2/5: la 2.ª de 5 partes, para correrlas a la vez con `batch`;
--                                        SHOT=1 guarda capturas en <save>/)
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
love.filesystem.load('game_main.lua')()
local gameLoad = love.load
local T = TILE_PX
local DT = 1 / 60
local SW_OFF = 14
local SHOT = os.getenv('SHOT') == '1'

local json = require 'libs/json'
local Level = require 'src/world/level/Level'
local Entities = require 'src/world/entities/Entities'
local Interactions = require 'src/world/entities/base/Interactions'
local PlayerAdventure = require 'src/player/PlayerAdventure'
local Sim = require 'src/world/systems/Sim'
local Rooms = require 'src/world/systems/Rooms'
local stub = require('src/network/Protocol').newInputStub()

local fails = 0
local function check(case, ok, msg)
    print(('%-14s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

-- ── Salas a mano ────────────────────────────────────────────────────────────────────────────────────────────────────
-- Las reglas corren con Input y Sound de prueba (los globales se cambian mientras dura el caso)
local played = {}
local function count(n) played[n] = (played[n] or 0) + 1 end
local soundStub = setmetatable({ play = count, playAt = count }, { __index = function() return function() end end })

-- Sala W x H: suelo (fila H), techo (fila 1) y paredes; `blocks` = { {c, r[, tile]}, ... }
local function room(W, H, ents, blocks, links, rooms, blockLinks)
    local tiles = {}
    for r = 1, H do
        local row = {}
        for c = 1, W do row[c] = (r == 1 or r == H or c == 1 or c == W) and 1 or 0 end
        tiles[r] = row
    end
    for _, b in ipairs(blocks or {}) do tiles[b[2]][b[1]] = b[3] or 1 end
    local level = Level.fromData({ name = 't', width = W, height = H, playerStart = { 2, H - 1 },
                                   tiles = tiles, entities = ents or {}, links = links, rooms = rooms, blockLinks = blockLinks })
    local es = {}
    for i, pl in ipairs(level.entities) do
        local e = Entities.create(pl)
        if e then e.placeIdx = i; es[#es + 1] = e end
    end
    level.liveEntities, level.players = es, {}
    for _, e in ipairs(es) do if e.wantsLevel then e.levelRef = level end end
    return level, es
end

local function clearInput() for k in pairs(stub.state) do stub.state[k] = false end end
-- Un jugador con los PIES en y (px)
local function player(level, x, feet)
    clearInput()
    local pa = PlayerAdventure:new(x, feet - 60)
    level.players[#level.players + 1] = pa
    local b = pa:getOuterBounds()
    pa.y = pa.y + feet - (b.y + b.h)
    return pa
end

-- `secs` s del paso de verdad (el mismo que AdventureState y el servidor); `dt` opcional; `each()` true = corta
local slow                                                              -- (lento_2: los mismos casos a otro ritmo)
local function step(level, es, secs, each, dt)
    dt = dt or slow or DT
    local h = { prune = true }
    h.players = function()
        for _, pa in ipairs(level.players) do pa:update(dt, level); Interactions.run(pa, es, {}) end
    end
    h.interactions = function() for _, pa in ipairs(level.players) do Interactions.run(pa, es, {}) end end
    for _ = 1, math.max(1, math.floor(secs / dt + 0.5)) do
        if level.beat then require('src/world/systems/BeatClock').update(level, dt, nil) end      -- (el reloj de compás, como AdventureState)
        Sim.step(level, es, dt, h)
        if each and each() then return true end
    end
end

local function cx(c) return (c - 0.5) * T end                          -- (centro de una casilla)

-- Dibujo de una sala (SHOT=1): bloques y entidades, en <save>/<file>
-- (`o`, `w`: solo esas columnas — la sala entera, aunque sea más ancha que la pantalla —)
local function shot(level, es, file, o, w)
    if not SHOT then return end
    local X, W0, H0 = (o or 0) * T, WINDOW_W, WINDOW_H
    if o then WINDOW_W, WINDOW_H = w * T, level.tileH * T end
    local cv = love.graphics.newCanvas((w or level.tileW) * T, level.tileH * T)
    love.graphics.setCanvas(cv); love.graphics.clear(0.3, 0.42, 0.34, 1)
    level:render(X, 0)
    Entities.renderBack(es, X, 0)
    for _, e in ipairs(es) do if e.alive then e:render(X, 0) end end
    for _, pa in ipairs(level.players) do pa:render(X, 0) end
    love.graphics.setCanvas()
    WINDOW_W, WINDOW_H = W0, H0
    cv:newImageData():encode('png', file)
    print('guardado ' .. love.filesystem.getSaveDirectory() .. '/' .. file)
end

local cases, ORDER, REAL = {}, {}, {}
local function case(name, fn) cases[name] = fn; ORDER[#ORDER + 1] = name end
-- (en el juego entero: con el Input y el Sound de verdad)
local function realCase(name, fn) case(name, fn); REAL[name] = true end

-- ── El muro agrietado ───────────────────────────────────────────────────────────────────────────────────────────────
local function wall(col, row, rows, cols)
    return { type = 'crackwall', col = col, row = row, props = { breakBy = 'ram', rows = rows, cols = cols } }
end

-- Algo quieto de una casilla que embiste (cualquier entidad vale: ramInto es de la base)
local function rammer(level, es, col, row)
    local e = Entities.create({ type = 'gummy', col = col, row = row, props = {} })
    e.outerW, e.outerH = T, T
    function e:getOuterBounds() return { x = (col - 1) * T, y = (row - 1) * T, w = T, h = T } end
    es[#es + 1] = e
    return e
end

case('muro_vertical', function()
    for _, d in ipairs({ { dir = -1, row = 6, name = 'desde abajo' }, { dir = 1, row = 4, name = 'desde arriba' } }) do
        local level, es = room(12, 9, { wall(5, 5, 1, 3) })
        local ram = rammer(level, es, 7, d.row)
        local got = ram:ramInto(level, d.dir, 8, 'y')
        check('muro_vertical', got == true and es[1].state == 'broken', ('%s: %s, muro %s'):format(d.name, tostring(got), es[1].state))
    end
    local level, es = room(12, 9, { wall(5, 5, 1, 3) })
    local got = rammer(level, es, 7, 7):ramInto(level, -1, 8, 'y')
    check('muro_vertical', got == false and es[1].state == 'intact', 'a dos casillas no lo toca')
end)

case('muro_ancho', function()
    local level, es = room(12, 9, { wall(5, 5, 1, 3) })
    local b = es[1]:getOuterBounds({})
    check('muro_ancho', b.x == 4 * T and b.y == 4 * T and b.w == 3 * T and b.h == T,
          ('su caja: %d,%d de %dx%d'):format(b.x, b.y, b.w, b.h))
    local pa = player(level, cx(7), 3 * T)
    step(level, es, 1)
    local pb = pa:getOuterBounds()
    check('muro_ancho', pa.onGround and math.abs(pb.y + pb.h - 4 * T) <= 1, ('de pie en su tercera columna: pies en %.0f'):format(pb.y + pb.h))
end)

case('muro_igual', function()
    local level, es = room(12, 9, { wall(5, 8, 3) })
    local b = es[1]:getOuterBounds({})
    check('muro_igual', b.x == 4 * T and b.y == 5 * T and b.w == T and b.h == 3 * T, 'sin `cols`, la caja de siempre')
    check('muro_igual', rammer(level, es, 4, 7):ramInto(level, 1, 8) == true and es[1].state == 'broken', 'y de lado se rompe como siempre')
end)

-- ── El Aplastador, empujado ─────────────────────────────────────────────────────────────────────────────────────────
local function crusher(col, row, dir, id) return { type = 'crusher', col = col, row = row, props = { dir = dir, id = id } } end
local DROP, BRICK, BOMB_ROCK = 10, 12, require('src/world/tiles/TileCodec').encode(71)

-- ¿Está quieto y justo en el centro de su casilla?
local function centred(e) return e.x == cx(e.cc) and e.y == cx(e.cr) end
local function where(e) return ('(%s,%s) %s'):format(tostring(e.cc), tostring(e.cr), tostring(e.state)) end

local function headbutt(level, es, secs)
    stub.state.jump, stub.state.jump_pressed = true, true
    step(level, es, secs or 0.5)
    clearInput()
end
-- (de pie: salta y, arriba, ground pound)
local function pound(level, es)
    stub.state.jump, stub.state.jump_pressed = true, true
    step(level, es, 0.25)
    clearInput()
    stub.state.crouch_pressed = true
    step(level, es, 0.9)
    clearInput()
end

case('cabezazo', function()
    local level, es = room(16, 10, { crusher(8, 6) }, { { 8, 9 } })
    player(level, cx(8), 8 * T)
    headbutt(level, es)
    check('cabezazo', es[1].cr == 5 and es[1].cc == 8 and centred(es[1]), 'sube una casilla: ' .. where(es[1]))
    local level2, es2 = room(16, 10, { crusher(8, 6) }, { { 8, 9 } })
    level2.canBreak = false
    player(level2, cx(8), 8 * T)
    headbutt(level2, es2)
    check('cabezazo', es2[1].cr == 6, 'en el cliente online no se mueve solo')
end)

case('culetazo', function()
    local level, es = room(16, 10, { crusher(8, 6) })
    local pa = player(level, cx(8), 5 * T)
    step(level, es, 0.2)
    pound(level, es)
    check('culetazo', es[1].cr == 7 and centred(es[1]) and pa.onGround and pa.standBody == es[1],
          ('baja una casilla: %s; el jugador, encima: %s'):format(where(es[1]), tostring(pa.standBody == es[1])))
end)

case('lado', function()
    -- (una plataforma bajo las columnas 5-7: el jugador anda por ella contra su costado)
    local function scene()
        local level, es = room(16, 10, { crusher(8, 6) }, { { 5, 7 }, { 6, 7 }, { 7, 7 } })
        local pa = player(level, 7 * T - 22, 6 * T)
        step(level, es, 0.2)
        return level, es, pa
    end
    local level, es, pa = scene()
    stub.state.right = true
    step(level, es, 0.15)
    local early = es[1].cc == 8 and es[1].state == 'rest'
    local pose = (pa.pushPoseT or 0) > 0
    step(level, es, 0.3)
    clearInput()
    step(level, es, 0.3)
    check('lado', early and es[1].cc == 9 and es[1].cr == 6 and centred(es[1]),
          ('antes de 0,2 s quieto: %s; después, una casilla: %s'):format(tostring(early), where(es[1])))
    check('lado', pose, 'con la pose de empujar')
    -- (0,1 s tocándolo, soltar, 0,1 s: no se suma)
    local l2, e2 = scene()
    for _ = 1, 4 do
        stub.state.right = true; step(l2, e2, 0.12); clearInput(); step(l2, e2, 0.1)
    end
    check('lado', e2[1].cc == 8, 'a toques cortos no se mueve')
    -- (en el aire: cayendo a su lado con la dirección pulsada)
    local l3, e3 = room(16, 30, { crusher(8, 15) })
    local p3 = player(l3, 7 * T - 22, 10 * T)
    stub.state.right = true
    step(l3, e3, 2, function() return p3.onGround end)
    clearInput()
    check('lado', e3[1].cc == 8, 'desde el aire, nunca')
end)

-- (el usuario, 2026-12-24: «puedo empujar a un crusher a pesar de que este no esté a la altura de mi suelo»)
case('lado_altura', function()
    local level, es = room(16, 10, { crusher(8, 6) }, { { 5, 8 }, { 6, 8 }, { 7, 8 }, { 8, 8 } })
    local pa = player(level, 7 * T - 40, 7 * T)
    step(level, es, 0.2)
    stub.state.right = true
    local posed = false
    step(level, es, 1.5, function() posed = posed or (pa.pushPoseT or 0) > 0 end)
    clearInput()
    local b = pa:getOuterBounds()
    check('lado_altura', b.x + b.w <= 7 * T + 1 and b.y < 6 * T, ('un tile más alto que su suelo: le da en la cabeza y lo para (%.0f)'):format(b.x + b.w))
    check('lado_altura', es[1].cc == 8 and es[1].state == 'rest' and not posed, 'pero no lo empuja: ' .. where(es[1]))
end)

case('una_a_una', function()
    local floor = {}
    for c = 3, 14 do floor[#floor + 1] = { c, 7 } end
    local level, es = room(16, 10, { crusher(8, 6) }, floor)
    player(level, 6 * T, 6 * T)
    step(level, es, 0.2)
    stub.state.right = true
    local ok, seen, last = true, {}, 8
    step(level, es, 2.2, function()
        local e = es[1]
        if e.state == 'rest' and not centred(e) then ok = false end
        if e.cc ~= last then
            if e.cc ~= last + 1 then ok = false end
            last = e.cc; seen[#seen + 1] = e.cc
        end
    end)
    clearInput()
    check('una_a_una', ok and #seen >= 3, ('empujando sin parar, casilla a casilla: %s'):format(table.concat(seen, ' ')))
end)

case('atraviesa', function()
    local level, es = room(16, 10, { crusher(8, 6) }, { { 8, 9 }, { 8, 5, DROP } })
    player(level, cx(8), 8 * T)
    headbutt(level, es)
    check('atraviesa', es[1].cr == 5, 'sube a través de una plataforma: ' .. where(es[1]))
    -- lo que lo para: piedra, puerta, caja y otro Aplastador (encima de él)
    for name, setup in pairs({
        piedra = { { crusher(8, 6) }, { { 8, 9 }, { 8, 5 } } },
        puerta = { { crusher(8, 6), { type = 'door', col = 8, row = 5, props = { id = 5, height = 1 } } }, { { 8, 9 } } },
        caja   = { { crusher(8, 6), { type = 'box', col = 8, row = 5 } }, { { 8, 9 } } },
        otro   = { { crusher(8, 6), crusher(8, 5) }, { { 8, 9 } } },
    }) do
        played = {}
        local l2, e2 = room(16, 10, setup[1], setup[2])
        player(l2, cx(8), 8 * T)
        headbutt(l2, e2, 0.4)
        check('atraviesa', e2[1].cr == 6 and e2[1].state == 'rest' and centred(e2[1]) and played.crusherStuck == 1,
              ('%s lo para: %s, sonido sordo ×%d'):format(name, where(e2[1]), played.crusherStuck or 0))
    end
    -- (empujando de lado sin parar contra algo: un solo golpe sordo)
    played = {}
    local l3, e3 = room(16, 10, { crusher(8, 6) }, { { 5, 7 }, { 6, 7 }, { 7, 7 }, { 9, 6 } })
    player(l3, 6 * T, 6 * T)
    step(l3, e3, 0.1)
    stub.state.right = true
    step(l3, e3, 2)
    clearInput()
    check('atraviesa', e3[1].cc == 8 and played.crusherStuck == 1, ('empujar 2 s contra un tope suena ×%d'):format(played.crusherStuck or 0))
end)

case('dos_juntos', function()
    local function moved(es) return (es[1].cr ~= 6 and 1 or 0) + (es[2].cr ~= 6 and 1 or 0) end
    for _, off in ipairs({ -3, 0, 3 }) do
        local level, es = room(18, 10, { crusher(8, 6), crusher(9, 6) }, { { 8, 9 }, { 9, 9 } })
        player(level, 8 * T + off, 8 * T)
        headbutt(level, es, 0.4)
        local l2, e2 = room(18, 10, { crusher(8, 6), crusher(9, 6) })
        player(l2, 8 * T + off, 5 * T)
        step(l2, e2, 0.2)
        pound(l2, e2)
        check('dos_juntos', moved(es) == 1 and moved(e2) == 1, ('centrado en la junta %+d px: cabezazo mueve %d, ground pound mueve %d')
              :format(off, moved(es), moved(e2)))
    end
end)

case('dibujo', function()
    if not SHOT then return end
    local level, es = room(16, 10, { crusher(4, 5, 'right'), crusher(6, 5, 'left'), crusher(8, 5, 'up'), crusher(10, 5, 'down'),
                                     crusher(12, 5, 'right'), wall(14, 9, 3), wall(4, 7, 1, 3) }, { { 7, 7 }, { 8, 7 } })
    player(level, cx(8), 9 * T)
    step(level, es, 0.2)
    es[2].state, es[2].deadTimer = 'slide', 0; es[5].stuckT = 0.2
    shot(level, es, 'puzzle_rules.png')
end)

case('quieto', function()
    local level, es = room(16, 10, { crusher(8, 9), { type = 'gust', col = 5, row = 9 }, { type = 'conveyor', col = 8, row = 9, props = {} } })
    step(level, es, 5)
    check('quieto', es[1].cc == 8 and es[1].cr == 9 and centred(es[1]), 'ni el viento ni una cinta lo mueven: ' .. where(es[1]))
    local l2, e2 = room(16, 10, { crusher(8, 4) })
    step(l2, e2, 3)
    check('quieto', e2[1].cr == 4 and centred(e2[1]), 'y en el aire no cae')
end)

-- ── El Aplastador, lanzado ──────────────────────────────────────────────────────────────────────────────────────────
-- Su Activador está siempre en (3,3) y va conectado al id 1 (hay más de uno: {3,3} → 1, {5,3} → 2)
local LINKS = { { col = 3, row = 3, to = 1 }, { col = 5, row = 3, to = 2 } }
local function withSwitches(blocks)
    local b = { { 3, 3, SW_OFF }, { 5, 3, SW_OFF } }
    for _, x in ipairs(blocks or {}) do b[#b + 1] = x end
    return b
end
local function fire(level, id) level:hitTile(id == 2 and 5 or 3, 3, 'head') end

-- (Aplastador en (10,10); muro agrietado a 4 casillas; piedra a 7)
local FOUR = {
    { dir = 'right', wall = function() return wall(14, 11, 3) end, stone = { 17, 10 }, stop = { 16, 10 } },
    { dir = 'left',  wall = function() return wall(6, 11, 3) end,  stone = { 3, 10 },  stop = { 4, 10 } },
    { dir = 'up',    wall = function() return wall(9, 6, 1, 3) end, stone = { 10, 3 }, stop = { 10, 4 } },
    { dir = 'down',  wall = function() return wall(9, 14, 1, 3) end, stone = { 10, 17 }, stop = { 10, 16 } },
}
local function launchFour(name, dt)
    for _, d in ipairs(FOUR) do
        for _, walled in ipairs({ true, false }) do
            local ents = { crusher(10, 10, d.dir, 1), walled and d.wall() or nil }
            local level, es = room(20, 20, ents, withSwitches({ d.stone }), LINKS)
            local e, w = es[1], es[2]
            step(level, es, 0.5, nil, dt)
            fire(level)
            step(level, es, 0.3, nil, dt)
            local warned = e.state == 'angry' and e.cc == 10 and e.cr == 10
            step(level, es, 1.2, nil, dt)
            if walled then
                local gap = math.abs(e.cc - 10) + math.abs(e.cr - 10)
                check(name, warned and w.state == 'broken' and not e.alive and gap == 3, ('%s: avisa %s, muro %s y él explota delante: %s')
                      :format(d.dir, tostring(warned), w.state, where(e)))
            else
                check(name, warned and e.state == 'rest' and centred(e) and e.cc == d.stop[1] and e.cr == d.stop[2],
                      ('%s: sin muro, para en %s'):format(d.dir, where(e)))
            end
        end
    end
end
case('lanza_4', function() launchFour('lanza_4') end)
case('lento', function() launchFour('lento', 1 / 20) end)

-- (el usuario, 2026-12-24: «luego de que un crusher rompiese la pared en cuestión, explotara», para que no estorbe)
case('explota', function()
    local rooms = { { id = 1, col = 2, row = 2, w = 28, h = 10, entry = { 3, 11 } } }
    local level, es = room(30, 12, { crusher(8, 11, 'right', 1), wall(16, 11, 3) }, withSwitches({ { 11, 11, BRICK } }), LINKS, rooms)
    local e = es[1]
    local pa = player(level, cx(15), 8 * T)                                -- (encima de donde va a explotar)
    level:setTileRaw(15, 9, 1)
    step(level, es, 0.5)
    fire(level); step(level, es, 1.5)
    check('explota', level:getDef(11, 11).name ~= 'breakable' and es[1] ~= e and not e.alive and played.crusherBoom == 1,
          ('rompe el ladrillo y sigue; roto el muro, explota (suena ×%d)'):format(played.crusherBoom or 0))
    check('explota', pa.hp == 3 and level:getDef(15, 9).collision == 'solid', 'sin dañar a nadie ni romper nada más')
    pa.x, pa.y = cx(13), 11 * T - 48
    stub.state.right = true
    step(level, es, 1.5)
    clearInput()
    check('explota', pa.x > cx(17), ('y el paso queda libre: x %.0f'):format(pa.x / T))
    Rooms.reset(level, level.rooms[1], es, level.players)
    local back
    for _, o in ipairs(es) do if o.def.name == 'crusher' then back = o end end
    check('explota', back and back.cc == 8 and back.state == 'rest' and back.alive, 'el reinicio lo devuelve')
end)

case('otra_vez', function()
    local level, es = room(20, 12, { crusher(8, 8, 'right', 1) }, withSwitches(), LINKS)
    local e = es[1]
    step(level, es, 0.5)
    check('otra_vez', e.state == 'rest' and e.cc == 8, 'al empezar no sale solo')
    fire(level); step(level, es, 2)
    local first = e.cc == 19 and e.state == 'rest'
    e.cc, e.x = 8, cx(8)                                                  -- (recolocado)
    fire(level); step(level, es, 2)                                       -- (ON → OFF)
    check('otra_vez', first and e.cc == 19 and e.state == 'rest', 'se lanza al pasar a ON y otra vez al pasar a OFF')
    fire(level, 2); step(level, es, 1)
    check('otra_vez', e.cc == 19 and (played.crusherAngry or 0) == 2, 'el Activador de otro no le hace nada')
end)

case('ladrillos', function()
    local level, es = room(20, 12, { crusher(6, 8, 'right', 1) }, withSwitches({ { 9, 8, BRICK }, { 10, 8, BRICK }, { 11, 8, BRICK }, { 15, 8, BOMB_ROCK } }), LINKS)
    step(level, es, 0.5); fire(level); step(level, es, 2)
    local left = 0
    for c = 9, 11 do if level:getDef(c, 8).name == 'breakable' then left = left + 1 end end
    check('ladrillos', left == 0 and level:getDef(15, 8).name == 'bomb_rock' and es[1].cc == 14,
          ('rompe los tres (quedan %d); la roca de bomba lo para: %s'):format(left, where(es[1])))
    -- (contra un Activador: desde la 0.6.70 lo golpea — el caso `golpea` —)
    local l2, e2 = room(20, 12, { crusher(9, 3, 'left', 1) }, withSwitches(), LINKS)
    step(l2, e2, 0.5); fire(l2); step(l2, e2, 2)
    check('ladrillos', e2[1].cc == 6 and l2:getDef(5, 3).name == 'switch_on', 'un Activador lo para, y lo golpea: ' .. where(e2[1]))
end)

case('golpe', function()
    local level, es = room(24, 12, { crusher(5, 11, 'right', 1) }, withSwitches(), LINKS)
    local pa = player(level, cx(12), 11 * T)
    step(level, es, 0.5)
    local hp, maxStep, x0 = pa.hp, 0, pa.x
    fire(level)
    step(level, es, 2.5, function() maxStep = math.max(maxStep, math.abs(pa.x - x0)); x0 = pa.x end)
    check('golpe', hp - pa.hp == 1 and not pa.dying and maxStep <= 24 and es[1].cc == 23,
          ('quita %d; el jugador nunca salta de sitio (máx. %.0f px por paso); él sigue: %s'):format(hp - pa.hp, maxStep, where(es[1])))
end)

case('encima', function()
    local level, es = room(16, 12, { crusher(5, 11, 'right', 1) }, withSwitches(), LINKS)
    local pa = player(level, 15 * T - 24, 11 * T)                         -- (pegado a la pared: donde se para)
    step(level, es, 0.5)
    local hp, maxStep, x0 = pa.hp, 0, pa.x
    fire(level)
    step(level, es, 3, function() maxStep = math.max(maxStep, math.abs(pa.x - x0)); x0 = pa.x end)
    local e = es[1]
    check('encima', e.cc == 15 and e.state == 'settle' and hp - pa.hp == 1 and maxStep <= 24 and not pa.dying,
          ('para donde está el jugador y espera sin ser sólido: %s, quita %d, salto máx. %.0f px'):format(where(e), hp - pa.hp, maxStep))
    stub.state.left = true
    step(level, es, 1)
    clearInput()
    step(level, es, 0.3)
    check('encima', e.state == 'rest' and pa.x < 14 * T and hp - pa.hp == 1, 'al salir el jugador vuelve a ser sólido: ' .. where(e))
    stub.state.right = true
    step(level, es, 1.5)
    clearInput()
    local b = pa:getOuterBounds()
    check('encima', b.x + b.w <= 14 * T + 1, 'y ya no se atraviesa')
end)

-- (por la fila de encima de la suya solo le roza las antenas: 11 px; por la suya, o si salta, el golpe de siempre)
case('roza', function()
    for _, dt in ipairs({ 1 / 60, 1 / 20, 1 / 144 }) do
        for _, m in ipairs({ { 10, false, 0 }, { 11, false, 1 }, { 10, true, 1 } }) do
            local level, es = room(24, 12, { crusher(4, m[1], 'right', 1) }, withSwitches(), LINKS)
            local pa = player(level, cx(14), 11 * T); slow = dt
            step(level, es, 0.5); local hp = pa.hp; fire(level)
            stub.state.jump = m[2]; step(level, es, 2.5, function() stub.state.jump_pressed = m[2] and pa.onGround end); clearInput()
            check('roza', hp - pa.hp == m[3], ('a %d FPS, por la fila %s%s: quita %d (%d)'):format(1 / dt + 0.5, m[1] == 11 and 'suya' or 'de encima', m[2] and ', saltando' or '', hp - pa.hp, m[3]))
        end
    end
    slow = nil
end)

-- (el eco lanza el Aplastador con el jugador montado: se queda sin suelo, no sin un corazón; el que está delante sí lo pierde)
case('montado', function()
    for _, dir in ipairs({ 'right', 'left', 'down', 'up' }) do
        local level, es = room(16, 12, { crusher(8, 9, dir, 1) }, withSwitches(), LINKS)
        local pa = player(level, 7.5 * T, 8 * T)
        step(level, es, 0.3)
        local on, hp = pa.standBody == es[1], pa.hp
        fire(level); step(level, es, 3)
        check('montado', on and es[1].cc * 100 + es[1].cr ~= 809 and pa.hp == hp, ('hacia %s: iba montado (%s), acaba en %s, quita %d'):format(dir, tostring(on), where(es[1]), hp - pa.hp))
    end
end)

case('dos', function()
    local function scene() return room(22, 12, { crusher(4, 8, 'right', 1), crusher(10, 8, 'up', 2), wall(16, 9, 3) }, withSwitches(), LINKS) end
    local level, es = scene()
    step(level, es, 0.5); fire(level); step(level, es, 2)
    check('dos', es[1].cc == 9 and es[2].cc == 10 and es[3].state == 'intact', 'B estorba: A para a su lado ' .. where(es[1]))
    local l2, e2 = scene()
    local a, b, w = e2[1], e2[2], e2[3]
    step(l2, e2, 0.5); fire(l2, 2); step(l2, e2, 1.5); fire(l2, 1); step(l2, e2, 2)
    check('dos', b.cr == 2 and b.state == 'rest' and w.state == 'broken' and not a.alive, 'con B lanzado antes, A rompe el muro y explota: ' .. where(a))
    -- (los que se cruzan de camino no se paran: el segundo espera a que pase; en corro, cada uno delante del otro, se paran todos)
    for up = 2, 5 do for late = -1, 1 do
        local lc, ec = room(22, 12, { crusher(4, 6, 'right', 1), crusher(4 + up, 6 + up - 1 + late, 'up', 1) }, withSwitches(), LINKS)
        step(lc, ec, 0.5); fire(lc); step(lc, ec, 3)
        check('dos', ec[1].cc == 21 and ec[2].cr == 2, ('se cruzan a %d casillas (%+d): %s %s'):format(up, late, where(ec[1]), where(ec[2])))
    end end
    local lr, er = room(22, 12, { crusher(8, 6, 'right', 1), crusher(9, 6, 'down', 1), crusher(9, 7, 'left', 1), crusher(8, 7, 'up', 1) }, withSwitches(), LINKS)
    step(lr, er, 0.5); fire(lr); step(lr, er, 3)
    local calm = true
    for i = 1, 4 do calm = calm and er[i].state == 'rest' and centred(er[i]) end
    check('dos', calm, ('cuatro en corro acaban parados: %s %s %s %s'):format(where(er[1]), where(er[2]), where(er[3]), where(er[4])))
    -- (los dos a la vez, de frente)
    local l3, e3 = room(22, 12, { crusher(4, 8, 'right', 1), crusher(17, 8, 'left', 2) }, withSwitches(), LINKS)
    step(l3, e3, 0.5); fire(l3, 1); fire(l3, 2); step(l3, e3, 2)
    check('dos', e3[2].cc - e3[1].cc == 1 and centred(e3[1]) and centred(e3[2]), ('de frente, uno junto al otro: %s %s'):format(where(e3[1]), where(e3[2])))
end)

case('enemigos', function()
    local level, es = room(24, 12, { crusher(5, 11, 'right', 1), { type = 'gummy', col = 12, row = 11, props = { movement = 'static' } } },
                           withSwitches(), LINKS)
    step(level, es, 0.5)
    local g, flew = es[2], false
    fire(level)
    step(level, es, 2, function() if g.state == 'stunned' or g.state == 'dead_fling' then flew = true end end)
    check('enemigos', flew and es[1].cc >= 22, ('el Gummy sale despedido: %s; él no se para: %s'):format(tostring(flew), where(es[1])))
end)

-- ── Las salas y su reinicio ─────────────────────────────────────────────────────────────────────────────────────────
local Carry = require 'src/world/systems/Carry'
local enc = require('src/world/tiles/TileCodec').encode
local THIN, SNOW, ON_BLOCK = enc(31), enc(37), enc(19)
local OFF2 = 18                                                          -- (la sala 2 = la 1, 18 columnas más allá)
local TWO = { { id = 1, col = 2, row = 2, w = 18, h = 10, entry = { 3, 11 } },
              { id = 2, col = 20, row = 2, w = 18, h = 10, entry = { 21, 11 } } }

-- Dos salas iguales, una al lado de la otra: rompible, Activador, Bloque ON, hielo fino, caja, Aplastador, muro
-- agrietado, puerta, tubería dispensadora y Gummy
local function twoRooms()
    local ents, blocks, links = {}, {}, {}
    for i = 0, 1 do
        local o, id = i * OFF2, 1 + i * 2
        for _, b in ipairs({ { 4, 8, BRICK }, { 6, 8, SW_OFF }, { 7, 8, ON_BLOCK }, { 9, 9, THIN } }) do
            blocks[#blocks + 1] = { b[1] + o, b[2], b[3] }
        end
        links[#links + 1] = { col = 6 + o, row = 8, to = id }
        links[#links + 1] = { col = 6 + o, row = 8, to = id + 1 }
        for _, e in ipairs({ { type = 'box', col = 12 + o, row = 11, props = {} }, crusher(8 + o, 5, 'right', id),
                             wall(15 + o, 6, 3), { type = 'door', col = 17 + o, row = 11, props = { id = id + 1, height = 2 } },
                             { type = 'dispenser', col = 13 + o, row = 2, props = { every = 0.5, first = 0.2 } },
                             { type = 'smallbox', col = 5 + o, row = 11, props = {} },
                             { type = 'gummy', col = 10 + o, row = 11, props = { movement = 'static' } } }) do ents[#ents + 1] = e end
    end
    return room(38, 12, ents, blocks, links, TWO)
end
local function find(es, typ, from)
    for _, e in ipairs(es) do if e.def.name == typ and (e.col or 0) >= (from or 0) and not e.summonOf then return e end end
end
-- Rómpelo, golpéalo, empújalo y gástalo todo en la sala que empieza en la columna `o`
local function mess(level, es, o)
    level:breakTile(4 + o, 8)
    level:hitTile(6 + o, 8, 'head')
    level:crackIce(9 + o, 9, 4, 'blast')
    find(es, 'box', o + 2).x = cx(14 + o)
    find(es, 'gummy', o + 2):dieFling(1)
    step(level, es, 4)
end
local function tilesOf(level, rm)
    local out = {}
    for r = rm.row, rm.row + rm.h - 1 do for c = rm.col, rm.col + rm.w - 1 do out[#out + 1] = level:getRaw(c, r) end end
    return table.concat(out, ',')
end
-- ¿Cada objeto colocado en la sala está como recién creado? → nil o el primero que no
local function notFresh(level, es, rm)
    local byIdx = {}
    for _, e in ipairs(es) do
        if e.placeIdx then
            if byIdx[e.placeIdx] then return e.def.name .. ' repetido' end
            byIdx[e.placeIdx] = e
        elseif Rooms.at(level, e.x, e.y) == rm then return e.def.name .. ' suelto' end
    end
    for i, pl in ipairs(level.entities) do
        if pl.col >= rm.col and pl.col < rm.col + rm.w then
            local f, e = Entities.create(pl), byIdx[i]
            if not e then return pl.type .. ' falta' end
            if e.x ~= f.x or e.y ~= f.y or e.state ~= f.state or e.alive ~= f.alive then
                return ('%s: %s %.0f,%.0f y no %s %.0f,%.0f'):format(pl.type, tostring(e.state), e.x, e.y, tostring(f.state), f.x, f.y)
            end
        end
    end
end

case('restaura', function()
    local level, es = twoRooms()
    local pa = player(level, cx(3), 11 * T)
    step(level, es, 0.1)
    local rm = level.rooms[1]
    local before = tilesOf(level, rm)
    mess(level, es, 0)
    local changed = tilesOf(level, rm) ~= before and find(es, 'crackwall').state == 'broken' and find(es, 'crusher').col > 19
                    and find(es, 'gummy') and find(es, 'gummy').col > 19
    Rooms.reset(level, rm, es, level.players)
    check('restaura', changed and tilesOf(level, rm) == before, 'las casillas, como al principio')
    check('restaura', notFresh(level, es, rm) == nil, 'cada objeto, como recién creado: ' .. tostring(notFresh(level, es, rm) or 'sí'))
    local b = pa:getOuterBounds()
    check('restaura', math.abs(pa.x - cx(3)) < 1 and math.abs(b.y + b.h - 11 * T) < 1 and pa.hp == 3, 'el jugador, en la entrada')
    -- (atrapado — en hielo, tragado, aturdido —: sale libre)
    pa.iceT, pa.gulped, pa.gulpBy, pa.squashT = 2, true, es[1], 1
    Rooms.reset(level, rm, es, level.players)
    check('restaura', (pa.iceT or 0) == 0 and not pa.gulped and pa.gulpBy == nil and (pa.squashT or 0) == 0, 'y si algo lo tenía atrapado, sale libre')
    -- (y otra vuelta: vale las veces que haga falta)
    mess(level, es, 0)
    Rooms.reset(level, rm, es, level.players)
    check('restaura', tilesOf(level, rm) == before and notFresh(level, es, rm) == nil, 'y otra vez: ' .. tostring(notFresh(level, es, rm) or 'sí'))
    step(level, es, 1)
    check('restaura', find(es, 'crusher').cc == 8 and find(es, 'crusher').state == 'rest', 'un segundo después, el Aplastador sigue en su sitio')
end)

case('vecina', function()
    local level, es = twoRooms()
    player(level, cx(3), 11 * T)
    step(level, es, 0.1)
    mess(level, es, OFF2); mess(level, es, 0)
    local rm = level.rooms[2]
    local tiles, inst = tilesOf(level, rm), {}
    for _, e in ipairs(es) do if e.placeIdx and e.col >= rm.col then inst[e.placeIdx] = { e, e.x, e.state } end end
    Rooms.reset(level, level.rooms[1], es, level.players)
    local same, n = tilesOf(level, rm) == tiles, 0
    for _, e in ipairs(es) do
        local i = e.placeIdx and inst[e.placeIdx]
        if i then n = n + 1; if i[1] ~= e or i[2] ~= e.x or i[3] ~= e.state then same = false end end
    end
    local want = 0
    for _ in pairs(inst) do want = want + 1 end
    check('vecina', same and n == want and n > 5, ('la sala de al lado no cambia (%d objetos, los mismos)'):format(n))
end)

case('llevada', function()
    local function count1(es) local n = 0; for _, e in ipairs(es) do if e.placeIdx and e.def.name == 'smallbox' and not e.summonOf and e.col == 5 then n = n + 1 end end return n end
    for _, how in ipairs({ 'en las manos', 'lanzada a la sala 2' }) do
        local level, es = twoRooms()
        local pa = player(level, cx(3), 11 * T)
        step(level, es, 0.1)
        local box = find(es, 'smallbox')
        Carry.pickUp(pa, box)
        if how ~= 'en las manos' then
            Carry.drop(box); box.x, box.y = cx(25), cx(6)
            step(level, es, 1)
        end
        Rooms.reset(level, level.rooms[1], es, level.players)
        local b = find(es, 'smallbox')
        check('llevada', count1(es) == 1 and b.x == cx(5) and pa.carrying == nil and b.carriedBy == nil and b ~= box,
              ('%s: queda una, en su sitio (x %.0f), y las manos vacías'):format(how, b.x))
    end
end)

-- Una caja NO SALE de su sala (el usuario, 2026-12-24): en las manos, lanzada o empujada, al pasar el borde se rompe y vuelve a su sitio
case('no_sale', function()
    for _, how in ipairs({ 'en las manos', 'lanzada', 'la grande' }) do
        local level, es = twoRooms()
        local rm = level.rooms[1]
        local pa = player(level, cx(3), 11 * T)
        step(level, es, 0.1)
        local box = find(es, how == 'la grande' and 'box' or 'smallbox')
        local x0, y0, edge = box.x, box.y, (rm.col + rm.w - 1) * T
        local kept
        if how == 'en las manos' then
            Carry.pickUp(pa, box)
            pa.x = edge - 20; Rooms.step(level, level.players, es)
            kept = pa.carrying == box and box.alive
            pa.x = edge + 20; Carry.follow(box); Rooms.step(level, level.players, es)
        else
            box.x = edge - 4; Rooms.step(level, level.players, es)
            kept = box.state == 'rest'
            box.x = edge + 4; Rooms.step(level, level.players, es)
        end
        local broke = box.state == 'broken' and pa.carrying == nil and box.carriedBy == nil
        pa.x = cx(3)
        step(level, es, (box.props.respawn or 5) + 2)
        check('no_sale', kept and broke and box.state == 'rest' and box.alive and math.abs(box.x - x0) < 1 and math.abs(box.y - y0) < 8,
              ('%s: dentro sigue=%s; fuera se rompe y suelta las manos=%s; vuelve a su sitio (%s, %.0f de %.0f)'):format(how, tostring(kept), tostring(broke), box.state, box.x, x0))
    end
end)

case('en_marcha', function()
    for name, wait in pairs({ avisando = 0.2, embistiendo = 0.5, ['con el Activador en ON'] = 3 }) do
        local level, es = twoRooms()
        player(level, cx(3), 11 * T)
        step(level, es, 0.3)
        level:hitTile(6, 8, 'head')
        step(level, es, wait)
        local st = find(es, 'crusher').state
        Rooms.reset(level, level.rooms[1], es, level.players)
        step(level, es, 2)
        local e = find(es, 'crusher')
        check('en_marcha', e.state == 'rest' and e.cc == 8 and level:getDef(6, 8).name == 'switch_off', ('%s (%s): vuelve quieto a su sitio %s'):format(name, st, where(e)))
    end
end)

case('una_vez', function()
    local level, es = room(20, 12, { { type = 'star', col = 6, row = 11 }, { type = 'star', col = 14, row = 11 },
                                     { type = 'gummy', col = 10, row = 11, props = { movement = 'static' } }, { type = 'gummy', col = 16, row = 11, props = { movement = 'static' } },
                                     { type = 'checkpoint', col = 12, row = 11 } }, {}, nil,
                           { { id = 1, col = 2, row = 2, w = 18, h = 10, entry = { 3, 11 } } })
    local pa = player(level, cx(6), 11 * T)
    step(level, es, 1.5)
    es[#es].touchedByTest = true
    local cp
    for _, e in ipairs(es) do if e.def.name == 'checkpoint' then cp = e elseif e.col == 10 then e:stomp() end end
    step(level, es, 2)
    Rooms.reset(level, level.rooms[1], es, level.players)
    local stars, gum = {}, {}
    for _, e in ipairs(es) do
        if e.def.name == 'star' then stars[e.col] = true elseif e.def.name == 'gummy' then gum[e.col] = e end
    end
    check('una_vez', not stars[6] and stars[14], 'la estrella cogida no vuelve; la otra está')
    check('una_vez', gum[10] and gum[10].alive and gum[10].counted == true and gum[16] and not gum[16].counted, 'el Gummy vencido vuelve marcado (`counted`); el otro, no')
    local still = false
    for _, e in ipairs(es) do if e == cp then still = true end end
    check('una_vez', still, 'un punto de control se queda como estaba')
    -- (vencido otra vez y reiniciada otra vez: sigue marcado)
    gum[10]:stomp(); step(level, es, 2)
    Rooms.reset(level, level.rooms[1], es, level.players)
    for _, e in ipairs(es) do if e.def.name == 'gummy' then gum[e.col] = e end end
    check('una_vez', gum[10].counted == true and not gum[16].counted, 'y a la segunda, también')
    check('una_vez', pa.lives == 3, 'sin perder vidas')
end)

-- (las estrellas del Botón temporizador: en una sala, cada casilla da puntos una vez; fuera, siempre)
case('estrellas', function()
    local level = room(30, 12, {}, {}, nil, { { id = 1, col = 2, row = 2, w = 10, h = 10, entry = { 3, 11 } } })
    local a, b = Rooms.firstStar(level, cx(5), cx(5)), Rooms.firstStar(level, cx(5), cx(5))
    local c = Rooms.firstStar(level, cx(20), cx(5)) and Rooms.firstStar(level, cx(20), cx(5))
    check('estrellas', a and not b and Rooms.firstStar(level, cx(6), cx(5)) and c, 'una vez cada una, y fuera de las salas como siempre')
end)

-- (la transición tapa la pantalla entera con cualquier ancho)
realCase('ancho', function()
    local Wipe = require 'src/ui/RoomWipe'
    local ok = true
    for w = 960, 1920, 40 do
        local n = 0
        local wp = Wipe.new(function() n = n + 1 end)
        wp:update(0.45)
        if wp:reach(w) * 2 < w or n ~= 1 then ok = false end
        wp:update(0.6)
        if wp:reach(w) ~= 0 or not wp.done or n ~= 1 then ok = false end
    end
    check('ancho', ok, 'cerrada cubre de 960 a 1920 px, y abierta no queda nada')
end)

-- (la Campana del Eco escucha y graba en el NIVEL: reiniciar la sala la calla y se lleva su eco)
case('campana', function()
    local function prepare(level) return { prepare = function(e) if e.onSoloStart then e:onSoloStart(level) end end } end
    local function scene(time)
        local level, es = room(20, 12, { { type = 'echobell', col = 8, row = 11, props = { time = time } }, crusher(12, 5, 'right', 1) },
                               { { 6, 8, SW_OFF } }, { { col = 6, row = 8, to = 1 } }, { { id = 1, col = 2, row = 2, w = 18, h = 10, entry = { 3, 11 } } })
        for _, e in ipairs(es) do if e.onSoloStart then e:onSoloStart(level) end end
        player(level, cx(8), 11 * T)
        return level, es
    end
    local level, es = scene(20)
    step(level, es, 1)
    local heard = level.echoEar ~= nil
    Rooms.reset(level, level.rooms[1], es, level.players, prepare(level))
    step(level, es, 0.5)
    level:playerHitTile(6, 8, 'head')
    step(level, es, 2)
    check('campana', heard and level.echoEar == nil and level:getDef(6, 8).name == 'switch_on' and find(es, 'crusher').cc > 12,
          'reiniciada mientras escuchaba: los Activadores vuelven a funcionar')
    local l2, e2 = scene(3)
    step(l2, e2, 4)
    local had = #l2.echoes
    Rooms.reset(l2, l2.rooms[1], e2, l2.players, prepare(l2))
    check('campana', had == 1 and #l2.echoes == 0, ('y el eco que sonaba se va: %d → %d'):format(had, #l2.echoes))
end)

-- (lo que reaparece — una caja rota, el hielo fino — espera a que el Aplastador deje libre su casilla)
case('su_sitio', function()
    local ONE = { { id = 1, col = 2, row = 2, w = 18, h = 10, entry = { 3, 11 } } }
    local level, es = room(20, 12, { { type = 'box', col = 8, row = 11, props = {} }, crusher(9, 11, 'left', 1) }, {}, nil, ONE)
    player(level, cx(3), 11 * T)
    step(level, es, 0.3)
    local b, c = es[1], es[2]
    b.x = cx(16)
    c:tryMove(level, -1, 0); step(level, es, 0.3)
    b:onBlastHit(1)
    step(level, es, 12)
    local waits = not (b.alive and b.state ~= 'gone' and math.abs(b.x - c.x) < T and math.abs(b.y - c.y) < T)
    c:tryMove(level, 1, 0); step(level, es, 0.5)
    for _ = 1, 3 do c:tryMove(level, 1, 0); step(level, es, 0.3) end
    step(level, es, 12)
    check('su_sitio', c.cc > 8 and waits and b.alive and math.abs(b.x - cx(8)) < 2, ('la caja no reaparece dentro de él (%s) y sí al apartarlo (x %.0f)'):format(tostring(waits), b.x))
    local l2, e2 = room(20, 12, { crusher(12, 9, 'left', 1) }, { { 11, 9, THIN } }, nil, ONE)
    player(l2, cx(3), 11 * T)
    step(l2, e2, 0.3)
    l2:crackIce(11, 9, 4, 'blast'); step(l2, e2, 0.1)
    e2[1]:tryMove(l2, -1, 0); step(l2, e2, 8)
    check('su_sitio', e2[1].cc == 11 and not l2:getDef(11, 9).thinIce, 'ni el hielo fino crece a través de él: ' .. l2:getDef(11, 9).name)
end)

case('enterrada', function()
    local level, es = room(20, 12, { { type = 'smallbox', col = 8, row = 9, props = {} } }, { { 8, 9, SNOW } }, nil,
                           { { id = 1, col = 2, row = 2, w = 18, h = 10 } })
    player(level, cx(3), 11 * T)
    step(level, es, 0.1)
    local buried = es[1].state == 'buried'
    level:breakTile(8, 9)
    step(level, es, 0.5)
    local out = es[1].alive
    Rooms.reset(level, level.rooms[1], es, level.players)
    check('enterrada', buried and out and es[1].state == 'buried' and not es[1].alive and level:getDef(8, 9).name == 'packed_snow', 'vuelve a estar enterrada')
    level:breakTile(8, 9); step(level, es, 0.5)
    check('enterrada', es[1].alive, 'y vuelve a salir al romper el bloque')
end)

case('entrada', function()
    local level, es = twoRooms()
    local seen = {}
    local pa = player(level, cx(3), 11 * T)
    step(level, es, 0.1)
    check('entrada', pa.room == level.rooms[1] and math.abs(pa.spawnX - cx(3)) < 1, 'al entrar, la entrada de la sala es donde se reaparece')
    pa.x = cx(22)
    step(level, es, 0.1)
    check('entrada', pa.room == level.rooms[2] and math.abs(pa.spawnX - cx(21)) < 1, 'y al pasar a la otra, la suya')
    -- (sin `entry`: la primera casilla donde se puede estar de pie, de izquierda a derecha)
    local l2 = room(20, 12, {}, { { 2, 11 }, { 2, 10 }, { 2, 9 }, { 2, 8 }, { 2, 7 }, { 2, 6 }, { 2, 5 }, { 2, 4 }, { 2, 3 }, { 2, 2 } }, nil,
                    { { id = 1, col = 2, row = 2, w = 10, h = 10 } })
    check('entrada', l2.rooms[1].entry[1] == 3 and l2.rooms[1].entry[2] == 11, 'sin entrada puesta, la primera casilla firme')
    -- (una sala despierta entera, aunque algo esté lejos)
    local l3, e3 = room(60, 12, { { type = 'gummy', col = 50, row = 11, props = {} } }, {}, nil, { { id = 1, col = 2, row = 2, w = 58, h = 10, entry = { 3, 11 } } })
    player(l3, cx(3), 11 * T)
    step(l3, e3, 0.2)
    check('entrada', not e3[1].dormant, 'la sala despierta entera')
    local raw = { id = 4, col = 5, row = 2, w = 20, h = 11, entry = { 6, 11 } }
    local back = Rooms.serialize(Rooms.normalize(raw, 1))
    check('entrada', back.id == 4 and back.col == 5 and back.w == 20 and back.h == 11 and back.entry[1] == 6 and Rooms.normalize('x', 1) == nil, 'guardar y leer: igual')
end)

case('muerte', function()
    local level, es = twoRooms()
    local pa = player(level, cx(3), 11 * T)
    step(level, es, 0.1)
    find(es, 'crusher'):tryMove(level, 0, 1)
    step(level, es, 0.5)
    pa.x = cx(16)
    pa:die(nil, true)
    Sim.respawnPoint(level, pa); pa:respawn()
    step(level, es, 0.1)
    check('muerte', math.abs(pa.x - cx(3)) < 2 and find(es, 'crusher').cr == 6, 'reaparece en la entrada y la sala se queda como estaba')
end)

case('borde', function()
    local level, es = room(30, 12, { crusher(5, 8, 'right', 1) }, withSwitches(), LINKS, { { id = 1, col = 2, row = 2, w = 12, h = 10, entry = { 3, 11 } } })
    player(level, cx(3), 11 * T)
    step(level, es, 0.3)
    fire(level); step(level, es, 2)
    check('borde', es[1].cc == 13 and es[1].state == 'rest', 'lanzado sin nada delante, para en el borde de su sala: ' .. where(es[1]))
    check('borde', not es[1]:tryMove(level, 1, 0), 'y tampoco se le puede empujar fuera')
end)

-- (el usuario, 2026-12-24: «al pasar a la siguiente, la anterior se cierra para siempre y no se puede volver»)
-- Tres salas en fila; entre ellas, dos columnas de piedra con un paso de dos casillas a ras de suelo
local THREE = { { id = 1, col = 2, row = 2, w = 10, h = 10, entry = { 3, 11 } }, { id = 2, col = 12, row = 2, w = 10, h = 10, entry = { 13, 11 } },
                { id = 3, col = 22, row = 2, w = 10, h = 10, entry = { 23, 11 } } }
local function threeRooms(ents, links)
    local b = {}
    for _, c in ipairs({ 11, 12, 21, 22 }) do for r = 2, 9 do b[#b + 1] = { c, r } end end
    b[#b + 1] = { 3, 3, SW_OFF }
    return room(32, 12, ents, b, links, THREE)
end
local function openAt(level, es, c, r)
    Sim.bodies(level, es)
    return not level:collisionAt(cx(c), cx(r)) and level:bodyAt(cx(c), cx(r)) == nil
end
case('cierra', function()
    local level, es = threeRooms()
    local pa = player(level, cx(5), 11 * T)
    step(level, es, 0.1)
    pa.x = 11 * T + 4                                                    -- (el centro en la 2, medio cuerpo en la 1)
    step(level, es, DT)
    local grazed = pa.room == level.rooms[2]
    pa.x = cx(9)
    step(level, es, 0.2)
    check('cierra', grazed and not level.rooms[1].closed and not level.rooms[2].closed and openAt(level, es, 11, 11), 'asomarse y volver no cierra nada')
    pa.x = 11 * T + 50
    step(level, es, DT)
    check('cierra', level.rooms[1].closed and not level.rooms[2].closed and not openAt(level, es, 11, 10) and not openAt(level, es, 11, 11),
          'dentro del todo: la primera se cierra al momento')
    stub.state.left = true
    step(level, es, 1.5)
    clearInput()
    check('cierra', pa.room == level.rooms[2] and pa.x > 11 * T, ('y no se puede volver: x %.2f'):format(pa.x / T))
    check('cierra', openAt(level, es, 21, 11) and openAt(level, es, 22, 11), 'la siguiente sigue abierta')
    Rooms.reset(level, level.rooms[2], es, level.players)
    step(level, es, 0.5)
    check('cierra', not openAt(level, es, 11, 11), 'reiniciar la segunda no abre la primera')
    pa:die(nil, true); Sim.respawnPoint(level, pa); pa:respawn(); step(level, es, 0.1)
    check('cierra', pa.room == level.rooms[2], 'y al morir se reaparece en la segunda')
    pa.x = cx(24)
    step(level, es, 0.5)
    check('cierra', level.rooms[2].closed and not level.rooms[3].closed and not openAt(level, es, 21, 11), 'al llegar a la tercera se cierra la segunda')
    local n = 0
    for _, e in ipairs(es) do if e.def.name == 'door' then n = n + 1 end end
    check('cierra', n == 2, ('una reja por paso, no dos (%d)'):format(n))
    shot(level, es, 'puzzle_cierra.png')
end)

case('cierra_puerta', function()
    local level, es = threeRooms({ { type = 'door', col = 11, row = 11, props = { id = 1, height = 2 } } }, { { col = 3, row = 3, to = 1 } })
    local pa = player(level, cx(5), 11 * T)
    step(level, es, 0.2)
    level:hitTile(3, 3, 'head')
    step(level, es, 2)
    local was = openAt(level, es, 11, 11)
    pa.x = cx(13)
    step(level, es, 1)
    local n = 0
    for _, e in ipairs(es) do if e.def.name == 'door' then n = n + 1 end end
    check('cierra_puerta', was and n == 1 and es[1].state == 'closed' and not openAt(level, es, 11, 11), ('su puerta abierta se cierra (hay %d)'):format(n))
    level:hitTile(3, 3, 'head')
    step(level, es, 2)
    check('cierra_puerta', not openAt(level, es, 11, 11), 'y su Activador ya no la abre')
end)

-- ── Paso 2: las FUENTES (algo que está encendido o apagado sin ser un Activador) y la placa de presión ──────────────
local function plate(col, row, mode) return { type = 'plate', col = col, row = row, props = { mode = mode } } end
local function gateDoor(col, row, id, stay) return { type = 'door', col = col, row = row, props = { id = id, height = 2, stay = stay or false } } end

case('placa', function()
    local level, es = room(24, 10, { plate(8, 9), gateDoor(20, 9, 1), { type = 'smallbox', col = 14, row = 9, props = {} } }, {}, { { col = 8, row = 9, to = 1 } })
    local pa = player(level, cx(4), 9 * T)
    step(level, es, 0.3)
    check('placa', level:isSource(8, 9) and not level:isSource(9, 9) and not level:sourceOn(8, 9) and not level:signal(1), 'sin nadie, suelta')
    pa.x = cx(8); step(level, es, 0.1)
    local on = level:signal(1)
    step(level, es, 1.5)
    check('placa', on and es[2].k == 1, 'pisada: enciende y la puerta se abre')
    pa.x = cx(4); step(level, es, 0.05)
    local held = level:signal(1)
    step(level, es, 0.1)
    local off = not level:signal(1)
    step(level, es, 1.5)
    check('placa', held and off and es[2].state == 'closed', 'al irse se suelta a los 0,1 s y la puerta se cierra')
    check('placa', played.platePress == 1 and played.plateRelease == 1, 'cada cosa suena una vez')
    -- (dos cosas encima: suelta cuando se va la última)
    local box = es[3]
    box.x = cx(8); pa.x = cx(8); step(level, es, 0.3)
    pa.x = cx(4); step(level, es, 0.5)
    local still = level:signal(1)
    pa.x = cx(8); step(level, es, 0.1)
    Carry.pickUp(pa, box); step(level, es, 0.1)
    pa.x = cx(4); step(level, es, 0.4)
    check('placa', still and pa.carrying == box and not level:signal(1), 'con la caja encima sigue pulsada; cogida la caja, se suelta')
    shot(level, es, 'puzzle_placa.png')
end)

case('placa_quien', function()
    local function pressedBy(ent, setup)
        local level, es = room(24, 10, { plate(8, 9), ent })
        local got = false
        if setup then setup(es[2], level, es) end
        step(level, es, 0.6, function() got = got or level:sourceOn(8, 9) end)
        return got
    end
    check('placa_quien', pressedBy({ type = 'gummy', col = 8, row = 9, props = { movement = 'static' } }), 'un Gummy la pisa')
    check('placa_quien', pressedBy({ type = 'smallbox', col = 8, row = 9, props = {} }), 'una caja pequeña')
    check('placa_quien', pressedBy(crusher(8, 9)), 'un Aplastador parado en su casilla')
    check('placa_quien', not pressedBy(crusher(8, 8)), 'uno en la casilla de encima, no')
    check('placa_quien', not pressedBy(crusher(7, 9), function(e, level, es)
        step(level, es, DT); e:tryMove(level, 1, 0)
        local stop = e.updateCustom
        e.updateCustom = function(o, dt, lv) if o.state == 'rest' then return true end; stop(o, dt, lv); if o.state == 'rest' then o.state = 'slide'; o.deadTimer = 0 end; return true end
    end), 'mientras se desliza, no')
    check('placa_quien', not pressedBy({ type = 'gummy', col = 8, row = 9, props = { movement = 'static' } }, function(e) e.flying = true end), 'lo que vuela, no')
    -- (en el cliente online no decide)
    local level, es = room(24, 10, { plate(8, 9) })
    level.canBreak = false
    player(level, cx(8), 9 * T)
    step(level, es, 0.3)
    check('placa_quien', not level:sourceOn(8, 9), 'donde no se decide la partida, nada')
end)

case('placa_fija', function()
    local rooms = { { id = 1, col = 2, row = 2, w = 21, h = 8, entry = { 3, 9 } } }
    local level, es = room(24, 10, { plate(8, 9, 'latch'), gateDoor(20, 9, 1, true) }, {}, { { col = 8, row = 9, to = 1 } }, rooms)
    local pa = player(level, cx(8), 9 * T)
    step(level, es, 0.3)
    pa.x = cx(4); step(level, es, 2)
    check('placa_fija', level:signal(1) and find(es, 'door').k == 1, 'pisada una vez, se queda')
    Rooms.reset(level, level.rooms[1], es, level.players)
    step(level, es, 1)
    check('placa_fija', not level:sourceOn(8, 9) and find(es, 'door').state == 'closed', 'el reinicio la suelta y cierra la puerta')
end)

case('placa_bloques', function()
    -- (12,5) obedece a la placa (8,9); (14,5), sin conectar, al Activador (20,3), aunque la placa esté más cerca
    local level, es = room(24, 10, { plate(8, 9) }, { { 12, 5, ON_BLOCK }, { 14, 5, ON_BLOCK }, { 20, 3, SW_OFF } }, nil, nil,
                           { { col = 12, row = 5, from = { 8, 9 } } })
    local function solid(c) return level:getDef(c, 5).collision == 'solid' end
    local pa = player(level, cx(4), 9 * T)
    step(level, es, 0.2)
    local a = not solid(12) and not solid(14)
    pa.x = cx(8); step(level, es, 0.2)
    local b = solid(12) and not solid(14)
    pa.x = cx(4); step(level, es, 0.4)
    local c = not solid(12)
    level:hitTile(20, 3, 'head')
    check('placa_bloques', a and b and c, 'el Bloque ON conectado a la placa solo es sólido mientras la pisan')
    check('placa_bloques', solid(14) and not solid(12), 'el que no está conectado sigue a su Activador')
end)

-- ── Paso 2: el Gummy del camino y su madriguera ─────────────────────────────────────────────────────────────────────
local LAVA, SPIKY = enc(require('src/world/tiles/TileTypes').byName.danger.id), 4 * 2 ^ 11 + 4 * 2 ^ 14      -- (pinchos en las dos subceldas de abajo)
local function trail(col, row, dir, id) return { type = 'trailgummy', col = col, row = row, props = { dir = dir, id = id } } end
local function burrow(col, row) return { type = 'burrow', col = col, row = row, props = {} } end
local function pad(col, row, power, typ) return { type = typ or 'trampoline', col = col, row = row, props = { power = power or 1.5 } } end
local function at(e) return ('%s en %.0f,%.0f (casilla %.1f)'):format(tostring(e.state), e.x, e.y, e.x / T + 1) end
-- Suéltalo y sigue hasta que `untilState` (o se acabe el tiempo) → los estados por los que pasó
local function release(level, es, secs, untilState, id)
    local g, seen = find(es, 'trailgummy'), {}
    step(level, es, 0.3)
    fire(level, id)
    step(level, es, secs, function() seen[g.state] = true; return g.state == untilState end)
    return g, seen
end

case('soltar', function()
    local level, es = room(24, 12, { trail(8, 11) }, withSwitches({ { 14, 11 } }), LINKS)
    local g = es[1]
    step(level, es, 0.1)
    local x0, y0 = g.x, g.y
    step(level, es, 3)
    check('soltar', g.state == 'wait' and g.x == x0 and g.y == y0, 'sin golpe espera en su sitio: ' .. at(g))
    fire(level); step(level, es, 0.5)
    local walking, x1 = g.state == 'walk', g.x
    fire(level); step(level, es, 0.2)
    check('soltar', walking and g.state == 'walk' and g.x > x1 and x1 > x0 + 40, 'un golpe lo suelta; otro andando no cambia nada: ' .. at(g))
    step(level, es, 4, function() return g.state == 'boom' end)
    fire(level)                                                          -- (explotando)
    step(level, es, 3)
    check('soltar', g.state == 'wait' and g.x == x0 and g.y == y0, 'los golpes de antes no cuentan al volver: ' .. at(g))
    fire(level); step(level, es, 0.3)
    check('soltar', g.state == 'walk', 'y el siguiente lo suelta otra vez')
end)

case('camino', function()
    local level, es = room(24, 12, { trail(4, 11) }, withSwitches(), LINKS)
    local g = es[1]
    step(level, es, 0.3); fire(level); step(level, es, DT, function() end)
    local x0, idle = g.x, false
    step(level, es, 5, function() idle = idle or g.state ~= 'walk' end)
    check('camino', math.abs(g.x - x0 - 700) <= 5 and not idle, ('5 s andando: %.0f px, sin pararse'):format(g.x - x0))
    -- (un escalón de dos casillas)
    local blocks = {}
    for c = 2, 8 do blocks[#blocks + 1] = { c, 10 }; blocks[#blocks + 1] = { c, 11 } end
    local l2, e2 = room(24, 12, { trail(5, 9) }, withSwitches(blocks), LINKS)
    local g2 = release(l2, e2, 3.5)
    check('camino', g2.state == 'walk' and g2.y > 10 * T and g2.x > 10 * T, 'cae del escalón y sigue: ' .. at(g2))
end)

case('estalla', function()
    local function dies(name, ents, blocks, during, away)
        local list = { trail(6, 11) }
        for _, e in ipairs(ents or {}) do list[#list + 1] = e end
        local level, es = room(24, 12, list, withSwitches(blocks), LINKS)
        local g = es[1]
        step(level, es, 0.1)
        local x0, y0 = g.x, g.y
        local pa = player(level, cx(4), 11 * T)
        step(level, es, 0.2); fire(level)
        local boom, hp, n = false, pa.hp, 0
        step(level, es, 4, function()
            n = n + 1
            if during then during(level, es, g, n) end
            if g.state == 'boom' then boom = true; pa.x = away and pa.x or g.x - T; return true end    -- (el jugador, a su lado)
        end)
        local where1 = at(g)
        step(level, es, 0.7)
        local still = g.state == 'boom'
        step(level, es, 0.2)
        check('estalla', boom and still and g.state == 'wait' and g.x == x0 and g.y == y0 and g.alive and pa.hp == hp and not pa.dying,
              ('%s: %s; luego %s'):format(name, where1, at(g)))
        return level, es, g
    end
    local level = dies('piedra', nil, { { 12, 11 }, { 11, 10, BRICK } })
    check('estalla', level:getDef(11, 10).name == 'breakable' and played.trailBoom == 1, 'el ladrillo de al lado, intacto; suena una vez')
    dies('una puerta cerrada', { gateDoor(12, 11, 5) })
    local _, es = dies('una caja', { { type = 'smallbox', col = 12, row = 11, props = {} } })
    check('estalla', es[2].alive, 'la caja sigue ahí')
    dies('un Aplastador parado', { crusher(12, 11, 'right', 2) })
    dies('pinchos', nil, { { 12, 11, SPIKY } })
    dies('lava', nil, { { 12, 12, LAVA }, { 13, 12, LAVA } })
    local _, en = dies('un enemigo', { { type = 'gummy', col = 12, row = 11, props = { movement = 'static' } } })
    check('estalla', en[2].alive and en[2].state ~= 'dead', 'al enemigo no le pasa nada')
    dies('un hueco sin fondo', nil, { { 12, 12, 0 }, { 13, 12, 0 } })
    dies('un Aplastador embistiendo', { crusher(20, 11, 'left', 2) }, nil, function(lv, _, _, n)
        lv.players[1].x = cx(22)                                          -- (el jugador, detrás del Aplastador)
        if n == 30 then fire(lv, 2) end
    end, true)
    dies('una bomba', nil, nil, function(lv, _, g, n)
        if n == 40 then require('src/world/systems/Explosions').blast(lv, g.x + T, g.y, nil, nil) end
    end)
    -- (contra el techo no: solo le corta el salto)
    local l2, e2 = room(24, 12, { trail(6, 11), pad(9, 11) }, withSwitches({ { 10, 8 }, { 11, 8 }, { 9, 8 } }), LINKS)
    local g, seen = release(l2, e2, 2.5)
    check('estalla', not seen.boom and g.x > cx(11), 'un techo solo le corta el salto: ' .. at(g))
end)

case('inofensivo', function()
    local level, es = room(24, 12, { trail(8, 11) }, withSwitches(), LINKS)
    local g = es[1]
    local pa = player(level, cx(8), 11 * T)
    step(level, es, 0.5)
    local hp = pa.hp
    pa.y = pa.y - 3 * T; step(level, es, 1)                               -- (le cae encima)
    pound(level, es)
    pa.x = cx(9); pound(level, es)
    check('inofensivo', g.state == 'wait' and pa.hp == hp and not pa.dying, 'esperando: ni le hace ni le hacen nada')
    fire(level); step(level, es, 0.3)
    pa.x = g.x + 90; pound(level, es)
    pa.x = g.x; step(level, es, 0.3)
    check('inofensivo', g.state == 'walk' and pa.hp == hp and not pa.dying, 'andando, igual: ' .. at(g))
    check('inofensivo', not g:canFreeze() and not g:canBeEaten() and not g:canBeKnocked() and not g:canBeStomped(), 'ni se congela ni se come')
    check('inofensivo', g:isObstacle(), 'pero ocupa su sitio')
end)

case('trampolin', function()
    -- (el suelo es la fila 12; un hueco sin fondo en 10-11)
    local function jump(name, dir, padCol, holes, land)
        local start = dir == 'left' and padCol + 4 or padCol - 4
        local blocks = {}
        for _, c in ipairs(holes) do blocks[#blocks + 1] = { c, 12, 0 } end
        local level, es = room(24, 12, { trail(start, 11, dir), pad(padCol, 11) }, withSwitches(blocks), LINKS)
        local flew, landed, g = false, nil, es[1]
        step(level, es, 0.3); fire(level)
        step(level, es, 5, function()
            if g.y < 9 * T then flew = true end
            if flew and g.onGround and not landed then landed = math.floor(g.x / T) + 1; return true end
            return g.state == 'boom'
        end)
        local where1 = at(g)
        step(level, es, 0.5)
        check('trampolin', flew and landed == land and g.state == 'walk', ('%s: cae en la columna %s y sigue (%s)'):format(name, tostring(landed), where1))
    end
    jump('a la derecha', 'right', 9, { 10, 11 }, 12)
    jump('a la izquierda', 'left', 9, { 8, 7 }, 6)
    -- (explota tras el salto; soltado otra vez, el mismo trampolín lo vuelve a lanzar)
    local level, es = room(24, 12, { trail(6, 11), pad(9, 11) }, withSwitches({ { 14, 11 } }), LINKS)
    local g, flights, up = es[1], 0, false
    step(level, es, 0.3)
    for _ = 1, 2 do
        fire(level)
        step(level, es, 5, function()
            local high = g.state == 'walk' and g.y < 9 * T
            if high and not up then flights = flights + 1 end
            up = high
            return g.state == 'boom'
        end)
        step(level, es, 1)
    end
    check('trampolin', flights == 2, ('%d vuelos en 2 intentos seguidos'):format(flights))
    -- (uno de lado le cambia el sentido)
    local l3, e3 = room(24, 12, { trail(6, 11), pad(12, 11, 1.5, 'trampoline_left') }, withSwitches(), LINKS)
    local g3, seen = release(l3, e3, 3.2)
    shot(l3, e3, 'puzzle_trampolin.png')
    check('trampolin', not seen.boom and g3.dir == -1 and g3.x < cx(10), 'uno de lado le da la vuelta: ' .. at(g3))
end)

case('llega', function()
    local function scene(ents, rooms)
        local list = { trail(4, 11), burrow(12, 11), gateDoor(20, 11, 3) }
        for _, e in ipairs(ents or {}) do list[#list + 1] = e end
        return room(24, 12, list, withSwitches(), { LINKS[1], LINKS[2], { col = 12, row = 11, to = 3 } }, rooms)
    end
    local level, es = scene()
    step(level, es, 0.3)
    check('llega', level:isSource(12, 11) and not level:signal(3), 'vacía, apagada')
    local g = release(level, es, 6, 'home')
    step(level, es, 1.5)
    check('llega', g.state == 'home' and es[2].state == 'solved' and level:signal(3) and es[3].k == 1 and played.trailHome == 1,
          ('llega: %s, madriguera %s, puerta abierta'):format(g.state, es[2].state))
    check('llega', g:isGhost() and not g:isObstacle(), 'dentro ya no estorba')
    shot(level, es, 'puzzle_llega.png')
    fire(level); step(level, es, 0.5)
    check('llega', g.state == 'home', 'y no vuelve a salir')
    -- (nadie más la enciende)
    local l2, e2 = scene({ { type = 'gummy', col = 12, row = 11, props = { movement = 'static' } } })
    player(l2, cx(12), 11 * T)
    step(l2, e2, 1)
    check('llega', e2[2].state ~= 'solved' and not l2:signal(3), 'un jugador o un Gummy cualquiera, nada')
    -- (la de otra sala no es la suya)
    local l3, e3 = scene(nil, { { id = 1, col = 2, row = 2, w = 8, h = 10, entry = { 3, 11 } }, { id = 2, col = 10, row = 2, w = 14, h = 10, entry = { 10, 11 } } })
    player(l3, cx(3), 11 * T)
    local g3 = release(l3, e3, 4.5)
    check('llega', e3[2].state ~= 'solved' and g3.state == 'walk' and g3.x > 12 * T, 'la de otra sala, tampoco: ' .. at(g3))
    -- (el reinicio la vacía)
    local l4, e4 = scene(nil, { { id = 1, col = 2, row = 2, w = 22, h = 10, entry = { 3, 11 } } })
    player(l4, cx(3), 11 * T)
    release(l4, e4, 6, 'home')
    local was = l4:signal(3)
    Rooms.reset(l4, l4.rooms[1], e4, l4.players)
    step(l4, e4, 0.5)
    check('llega', was and not l4:signal(3) and find(e4, 'burrow').state ~= 'solved' and find(e4, 'trailgummy').state == 'wait', 'el reinicio lo devuelve todo')
end)

case('asoma', function()
    local level, es = room(24, 12, { trail(14, 11) }, withSwitches(), LINKS, { { id = 1, col = 10, row = 2, w = 14, h = 10, entry = { 10, 11 } } })
    local pa, g = player(level, cx(4), 11 * T), es[1]
    step(level, es, 1)
    fire(level); step(level, es, 0.5)
    check('asoma', g.state == 'hidden' and g:isGhost(), 'sin nadie en su sala no se le ve: ' .. at(g))
    pa.x = cx(11); step(level, es, 0.5)
    check('asoma', g.state == 'wait' and not g:isGhost(), 'al entrar el jugador, sale: ' .. at(g))
    pa.x = cx(4); step(level, es, 0.5)
    check('asoma', g.state == 'wait', 'y ya no se vuelve a esconder')
end)

-- ── Paso 2: el Bloque sorpresa ──────────────────────────────────────────────────────────────────────────────────────
local function pop(col, row, item, power) return { type = 'popblock', col = col, row = row, props = { item = item, power = power } } end
local function out(es, typ) local n, last = 0; for _, e in ipairs(es) do if e.def.name == typ and e.alive then n, last = n + 1, e end end; return n, last end

case('sorpresa', function()
    local level, es = room(20, 13, { pop(8, 10, nil, 1.5) })
    local pa = player(level, cx(8), 12 * T)
    step(level, es, 0.2)
    check('sorpresa', out(es, 'trampoline') == 0 and level:bodyAt(cx(8), 9.5 * T) == es[1], 'de primeras, solo el bloque')
    headbutt(level, es, 0.8)
    local n, tr = out(es, 'trampoline')
    check('sorpresa', n == 1 and tr.x == cx(8) and tr.y == cx(9) and level:bodyAt(cx(8), 9 * T - 8) == tr and played.popOut == 1, 'un cabezazo: sale el trampolín encima, sólido')
    shot(level, es, 'puzzle_sorpresa.png')
    headbutt(level, es, 0.8)
    check('sorpresa', out(es, 'trampoline') == 0 and played.popIn == 1 and not level:bodyAt(cx(8), 9 * T - 8), 'otro: se recoge')
    headbutt(level, es, 0.8)
    n, tr = out(es, 'trampoline')
    local top = pa.y
    pa.x, pa.y, pa.vy = cx(8), 6 * T, 0
    step(level, es, 0.4)
    local low = pa.y
    step(level, es, 0.8, function() top = math.min(top, pa.y) end)
    check('sorpresa', n == 1 and top < low - 3 * T, ('y otro: vuelve, y lanza al jugador (%.0f px)'):format(low - top))
    -- (un ground pound encima, una bomba o un Aplastador no lo cambian)
    local l2, e2 = room(20, 13, { pop(8, 10), crusher(4, 10, 'right', 1) }, withSwitches(), LINKS)
    player(l2, cx(8), 9 * T)
    step(l2, e2, 0.2); pound(l2, e2)
    require('src/world/systems/Explosions').blast(l2, cx(9), cx(10), { kill = 0.1, hurt = 2, push = 0.1, safe = true }, nil)
    fire(l2); step(l2, e2, 1.5)
    check('sorpresa', e2[1].alive and out(e2, 'trampoline') == 0 and e2[2].cc == 7, 'ni un ground pound, ni una bomba, ni un Aplastador: ' .. where(e2[2]))
end)

case('sorpresa_caja', function()
    for _, item in ipairs({ 'box', 'smallbox', 'bombobject' }) do
        local level, es = room(20, 13, { pop(8, 10, item) })
        player(level, cx(8), 12 * T)
        step(level, es, 0.2)
        headbutt(level, es, 0.8)
        local n, o = out(es, item)
        local b = n == 1 and o:getOuterBounds()
        check('sorpresa_caja', n == 1 and math.abs(b.y + b.h - 9 * T) < 3, item .. ': sale, de pie en el bloque')
        o.x, o.y = cx(12), 12 * T - o.outerH / 2; step(level, es, 0.5)   -- (llevada al suelo)
        headbutt(level, es, 0.8)
        check('sorpresa_caja', out(es, item) == 1 and o.x > cx(11), item .. ': mientras exista, no da otra')
        if o.breakApart then o:breakApart() else o:dieBurst() end
        step(level, es, 1.2)                                              -- (los trozos)
        local returned = step(level, es, 3, function() return out(es, item) > 0 end)
        check('sorpresa_caja', not returned, item .. ': destruida, no vuelve sola')
        headbutt(level, es, 0.8)
        local m, o2 = out(es, item)
        check('sorpresa_caja', m == 1 and math.abs(o2.x - cx(8)) < 1, item .. ': destruida, da otra')
    end
end)

-- (la Tubería dispensadora reparte las mismas cajas: la que se rompe vuelve a la reserva y sale otra vez por el tubo)
case('tuberia', function()
    local level, es = room(20, 13, { { type = 'dispenser', col = 8, row = 3, props = { item = 'smallbox', every = 1, first = 0.2, max = 1 } } })
    player(level, cx(8), 12 * T)
    local d = es[1]
    level.players[1].x = cx(12)
    step(level, es, 1.5)
    local n, o = out(es, 'smallbox')
    o:breakApart()
    d.waitT = 4
    step(level, es, 1.2)
    local returned = step(level, es, 2.5, function() return out(es, 'smallbox') > 0 end)
    step(level, es, 1)
    check('tuberia', n == 1 and not returned and out(es, 'smallbox') == 1, 'rota, no vuelve sola; el tubo suelta otra a su hora')
end)

case('ocupado', function()
    local function blocked(name, ents, blocks, setup)
        local list = { pop(8, 10) }
        for _, e in ipairs(ents or {}) do list[#list + 1] = e end
        played = {}
        local level, es = room(20, 13, list, withSwitches(blocks), LINKS)
        player(level, cx(8), 12 * T)
        if setup then setup(level, es) end
        step(level, es, 0.4)
        headbutt(level, es, 0.8)
        check('ocupado', out(es, 'trampoline') == 0 and played.crusherStuck == 1 and not played.popOut, name .. ': no sale nada')
    end
    -- (un segundo jugador, quieto: sin mandos)
    blocked('otro jugador encima', nil, nil, function(level)
        local p2 = player(level, cx(8), 9 * T)
        function p2:update() end
    end)
    blocked('una caja encima', { { type = 'smallbox', col = 8, row = 9, props = {} } })
    blocked('el Gummy encima', { trail(8, 9) })
    blocked('piedra encima', nil, { { 8, 9 } })
    -- (con el jugador en el trampolín, no se recoge)
    local level, es = room(20, 13, { pop(8, 10) })
    player(level, cx(8), 12 * T)
    step(level, es, 0.2); headbutt(level, es, 0.8)
    local _, tr = out(es, 'trampoline')
    local b = tr:getOuterBounds()
    local p2 = player(level, cx(8), b.y)
    function p2:update() end
    headbutt(level, es, 0.8)
    check('ocupado', tr.alive, 'con alguien en el trampolín, no se recoge')
end)

-- ── Paso 2: la Flecha y los Pinchos retráctiles ─────────────────────────────────────────────────────────────────────
local function arrow(col, row, dir, id) return { type = 'turnarrow', col = col, row = row, props = { dir = dir, id = id } } end
local function popspikes(col, row, id, isOut, dir) return { type = 'popspikes', col = col, row = row, props = { id = id, out = isOut, dir = dir } } end

case('flecha', function()
    -- (entre dos flechas, una pegada a un muro: va y viene sin chocar)
    local level, es = room(24, 12, { trail(6, 11), arrow(12, 11, 'left', 8), arrow(3, 11, 'right', 9) }, withSwitches({ { 13, 11 } }), LINKS)
    local g, turns, dir, maxX, minX = es[1], 0, 1, 0, 1e9
    step(level, es, 0.3); fire(level)
    local boomed = step(level, es, 12, function()
        if g.dir ~= dir then turns, dir = turns + 1, g.dir end
        maxX, minX = math.max(maxX, g.x), math.min(minX, g.x)
        return g.state ~= 'walk'
    end)
    check('flecha', not boomed and turns >= 3 and math.abs(maxX - cx(12)) < 1 and math.abs(minX - cx(3)) < 1,
          ('%d vueltas entre las dos, justo en su centro (%.0f y %.0f)'):format(turns, maxX - cx(12), minX - cx(3)))
    shot(level, es, 'puzzle_flecha.png')
    -- (su Activador la gira)
    for _, on in ipairs({ false, true }) do
        local l2, e2 = room(24, 12, { trail(6, 11), arrow(10, 11, 'right', 2) }, withSwitches(), LINKS)
        step(l2, e2, 0.2)
        if on then fire(l2, 2) end
        fire(l2)
        step(l2, e2, 3)
        check('flecha', e2[1].state == 'walk' and e2[1].dir == (on and -1 or 1) and e2[2]:dirNow(l2) == e2[1].dir,
              (on and 'con su Activador en ON, al revés: ' or 'sin él, sigue recto: ') .. at(e2[1]))
    end
    -- (un Gummy cualquiera no le hace caso)
    local l3, e3 = room(24, 12, { { type = 'gummy', col = 6, row = 11, props = { pauses = false, patrol = { left = 2, right = 20 } } }, arrow(9, 11, 'left', 2) })
    step(l3, e3, 7, function() return e3[1].x > cx(11) end)
    check('flecha', e3[1].x > cx(11), 'un Gummy cualquiera pasa de largo: ' .. at(e3[1]))
end)

-- Sobre una CINTA TRANSPORTADORA: ella también lo mueve, y la Flecha manda igual, esté donde esté y a cualquier ritmo; el que
-- espera en su madriguera no se va con ella
case('flecha_cinta', function()
    local function belt(speed, dir) return { type = 'conveyor', col = 3, row = 12, props = { corner = { col = 26, row = 12 }, speed = speed, dir = dir, id = 7 } } end
    local missed, n, bad = 0, 0, ''
    for _, dt in ipairs({ 1 / 60, 1 / 30, 1 / 20 }) do
        for _, v in ipairs({ 64, 100, 128, 200 }) do
            for col = 10, 19 do
                local level, es = room(30, 13, { trail(5, 11), arrow(col, 11, 'left', 9), belt(v, 1) }, withSwitches(), LINKS)
                local g = es[1]
                step(level, es, 0.3, nil, dt); fire(level)
                step(level, es, 12, function() return g.dir == -1 or g.x > cx(col + 1) or g.state ~= 'walk' end, dt)
                n = n + 1
                if g.dir ~= -1 or math.abs(g.x - cx(col)) > 1 then missed = missed + 1; bad = ('columna %d, cinta a %d, %.0f FPS: %s'):format(col, v, 1 / dt, at(g)) end
            end
        end
    end
    check('flecha_cinta', missed == 0, ('%d de %d flechas sin hacerle caso %s'):format(missed, n, bad))
    local level, es = room(30, 13, { trail(8, 11), belt(128, 1) }, withSwitches(), LINKS)
    step(level, es, 3)
    check('flecha_cinta', math.abs(es[1].x - cx(8)) < 1 and es[1].state == 'wait', 'esperando, no se va con la cinta: ' .. at(es[1]))
end)

case('pinchos', function()
    -- (lo que hace un pincho del nivel al jugador, para comparar)
    local l0, e0 = room(24, 12, nil, { { 8, 11, SPIKY } })
    local p0 = player(l0, cx(8), 11 * T)
    step(l0, e0, 0.3)
    for _, dir in ipairs({ 'up', 'down' }) do
        local row = dir == 'up' and 11 or 9
        local blocks = dir == 'down' and { { 8, 8 }, { 7, 8 }, { 9, 8 } } or nil
        local function scene() return room(24, 12, { popspikes(8, row, 1, true, dir) }, withSwitches(blocks), LINKS) end
        local function touch(level, es)
            local pa = player(level, cx(8), 11 * T)
            if dir == 'down' then pa.y = pa.y + 8 * T + 2 - pa:getOuterBounds().y end       -- (la cabeza, contra el techo)
            local hp = pa.hp
            step(level, es, 0.1)
            level.players = {}
            return hp - pa.hp, pa.dying
        end
        local level, es = scene()
        step(level, es, 0.2)
        local lost, dying = touch(level, es)
        check('pinchos', es[1].state == 'out' and (lost == 3 - p0.hp) and (dying or false) == (p0.dying or false) and (lost > 0 or dying),
              ('%s: fuera, como los del nivel: quita %d'):format(dir, lost))
        fire(level); step(level, es, 0.1)
        lost, dying = touch(level, es)
        check('pinchos', es[1].state == 'in' and lost == 0 and not dying, dir .. ': dentro, nada')
        fire(level)
        step(level, es, 0.2)
        local rising = es[1].state == 'rise' and not es[1]:getHazardBoxes() and not es[1]:spikeWall()
        step(level, es, 0.1)
        check('pinchos', rising and es[1].state == 'out' and es[1]:getHazardBoxes() ~= nil, dir .. ': al volver a salir avisan 0,25 s')
    end
    local level, es = room(24, 12, { trail(6, 11), popspikes(10, 11, 2) }, withSwitches(), LINKS)
    local g = release(level, es, 4, 'boom')
    check('pinchos', g.state == 'boom' and g.x > cx(9), 'fuera, el Gummy explota: ' .. at(g))
    shot(level, es, 'puzzle_pinchos.png')
    step(level, es, 1.5)
    fire(level, 2); step(level, es, 0.2); fire(level)
    step(level, es, 3.5)
    check('pinchos', g.state == 'walk' and g.x > cx(12), 'dentro, pasa: ' .. at(g))
    local l2, e2 = room(24, 12, { popspikes(10, 11, 1, false) }, withSwitches(), LINKS)
    step(l2, e2, 0.3)
    local a = e2[1].state
    fire(l2); step(l2, e2, 0.5)
    check('pinchos', a == 'in' and e2[1].state == 'out', 'los que empiezan dentro salen con su Activador')
end)

-- Dos salas con los seis objetos del paso 2 (`o` = 0 y 18): el Gummy pisa la placa, salta los pinchos altos con el trampolín
case('restaura_2', function()
    local ents, blocks, links = {}, {}, {}
    for _, o in ipairs({ 0, 18 }) do
        local id = o == 0 and 1 or 11
        blocks[#blocks + 1] = { 4 + o, 3, SW_OFF }; blocks[#blocks + 1] = { 6 + o, 3, SW_OFF }
        links[#links + 1] = { col = 4 + o, row = 3, to = id }; links[#links + 1] = { col = 6 + o, row = 3, to = id + 1 }
        links[#links + 1] = { col = 17 + o, row = 11, to = id + 2 }; links[#links + 1] = { col = 6 + o, row = 11, to = id + 3 }
        for _, e in ipairs({ trail(4 + o, 11, 'right', id), plate(6 + o, 11, 'latch'), pad(9 + o, 11), popspikes(14 + o, 11, id + 1),
                             burrow(17 + o, 11), gateDoor(19 + o, 6, id + 2, true), arrow(3 + o, 11, 'right', id + 3),
                             pop(12 + o, 5, 'smallbox') }) do ents[#ents + 1] = e end
    end
    local level, es = room(38, 12, ents, blocks, links, TWO)
    player(level, cx(3), 11 * T)
    player(level, cx(21), 11 * T)
    step(level, es, 0.3)
    local function use(o, stage)
        local id = o == 0 and 1 or 11
        local g = find(es, 'trailgummy', o + 2)
        if stage == 'home' then level:hitTile(6 + o, 3, 'head') end                 -- (los pinchos, dentro)
        find(es, 'popblock', o + 2):onHeadBump(nil, level)
        level:hitTile(4 + o, 3, 'head')
        local got = step(level, es, 8, function()
            if stage == 'fly' then return g.state == 'walk' and g.y < 9 * T end
            if stage == 'walk' then return g.x > cx(7 + o) end
            return g.state == stage
        end)
        return got and level:signal(id + 3) and (stage ~= 'home' or level:signal(id + 2))
    end
    local function reserves(o)
        local n = 0
        for _, e in ipairs(es) do if e.summonOf == 'pop' .. (12 + o) .. ',5' and not e.alive then n = n + 1 end end
        return n
    end
    check('restaura_2', use(18, 'home'), 'la sala 2, resuelta')
    step(level, es, 2.5)
    local rm2, inst = level.rooms[2], {}
    for _, e in ipairs(es) do if e.placeIdx and e.col >= rm2.col then inst[e.placeIdx] = { e, e.x, e.state } end end
    local tiles2 = tilesOf(level, rm2)
    for _, stage in ipairs({ 'walk', 'fly', 'boom', 'home' }) do
        local used = use(0, stage)
        Rooms.reset(level, level.rooms[1], es, level.players)
        local why = notFresh(level, es, level.rooms[1])
        check('restaura_2', used and why == nil, ('reiniciada con él en «%s»: cada objeto, como recién creado (%s)'):format(stage, tostring(why or 'sí')))
        step(level, es, 0.5)
        check('restaura_2', not level:sourceOn(17, 11) and not level:sourceOn(6, 11) and find(es, 'door', 2).state == 'closed' and reserves(0) == 1
              and find(es, 'trailgummy', 2).state == 'wait', stage .. ': fuentes apagadas, puerta cerrada y una caja en reserva')
    end
    local same = tilesOf(level, rm2) == tiles2 and level:sourceOn(35, 11) and level:sourceOn(24, 11) and reserves(18) == 0
    for _, e in ipairs(es) do
        local i = e.placeIdx and inst[e.placeIdx]
        if i and (i[1] ~= e or i[2] ~= e.x or i[3] ~= e.state) then same = false end
    end
    check('restaura_2', same, 'la sala 2 no ha cambiado')
end)

case('lento_2', function()
    slow = 1 / 20
    local ok, err = pcall(function() cases.trampolin(); cases.flecha(); cases.llega() end)
    slow = nil
    check('lento_2', ok, 'los tres casos de arriba, a 20 FPS' .. (ok and '' or ': ' .. tostring(err)))
end)

-- ── El nivel de prueba ──────────────────────────────────────────────────────────────────────────────────────────────
-- La solución de cada sala, con el jugador de verdad: solo se le pone en un sitio donde se puede estar de pie; cada
-- cabezazo, empujón, ground pound y golpe al Activador es con los mandos.
local function testLevel(id)
    local level = Level.fromData(json.decode(love.filesystem.read('assets/levels/' .. (id or 'prueba_aplastador') .. '.json')))
    local es = {}
    for i, pl in ipairs(level.entities) do
        local e = Entities.create(pl)
        if e then e.placeIdx = i; es[#es + 1] = e end
    end
    level.liveEntities, level.players = es, {}
    for _, e in ipairs(es) do if e.wantsLevel then e.levelRef = level end end
    return level, es
end
-- El Aplastador (o el muro) que se colocó en (c, r): tras un reinicio es otro objeto
local function placed(es, typ, c, r)
    for _, e in ipairs(es) do if e.def.name == typ and e.col == c and e.row == r and e.placeIdx then return e end end
end
-- De pie en la casilla (c, r); lo que pisa puede ser un cuerpo
local function put(level, es, c, r)
    local pa = level.players[1] or player(level, cx(c), r * T)
    local b = pa:getOuterBounds()
    pa.x, pa.y = cx(c), pa.y + r * T - (b.y + b.h)
    pa.vx, pa.vy = 0, 0
    clearInput()
    step(level, es, 0.2)
    local b2 = pa:getOuterBounds()
    return pa.onGround and math.abs(b2.y + b2.h - r * T) <= 1
end
-- De pie en (c, r): salta recto hacia arriba y, arriba, el segundo salto.
local function bump(level, es, c, r)
    local ok = put(level, es, c, r)
    for _ = 1, 2 do
        stub.state.jump, stub.state.jump_pressed = true, true
        step(level, es, DT); stub.state.jump_pressed = false
        step(level, es, 0.22, function() return level.players[1].vy > 0 end)
        clearInput(); step(level, es, DT)
        if level.players[1].vy > 0 then break end                          -- (ya dio en algo o cae: no hace falta el segundo)
    end
    step(level, es, 0.8)
    return ok
end
-- De pie en (c, r), anda hacia el Aplastador hasta que esté en la columna `to`
local function pushTo(level, es, cr, c, r, to)
    local ok = put(level, es, c, r)
    stub.state[to > cr.cc and 'right' or 'left'] = true
    step(level, es, 6, function() return cr.cc == to end)
    clearInput(); step(level, es, 0.4)
    return ok and cr.cc == to
end
-- (el nivel es el que dejó el usuario, 2026-12-24)
local SOLUTION = {
    { switch = { 5, 11 }, crushers = { { 8, 8 } }, walls = { { 17, 9 } }, solve = function(level, es)
        local a = bump(level, es, 8, 11)
        local b = bump(level, es, 5, 11); step(level, es, 2)
        return a and b
    end },
    -- de lado por la repisa, abajo del todo, de lado por el túnel y, desde debajo de las plataformas, arriba a cabezazos
    { switch = { 37, 6 }, crushers = { { 28, 4 } }, walls = { { 40, 9 } }, solve = function(level, es, up)
        local cr = placed(es, 'crusher', 28, 4)
        local ok = pushTo(level, es, cr, 27, 4, 30)
        for i = 1, 7 do ok = put(level, es, cr.cc, 3 + i - 1) and ok; pound(level, es) end
        ok = cr.cr == 11 and ok
        ok = pushTo(level, es, cr, 28, 11, 36) and ok
        for _ = 1, up or 2 do ok = bump(level, es, 36, 13) and ok end
        ok = cr.cr == 11 - (up or 2) and ok
        ok = bump(level, es, 37, 6) and ok; step(level, es, 2)
        return ok
    end },
    { switch = { 52, 5 }, crushers = { { 51, 8 }, { 58, 8 } }, walls = { { 57, 6 }, { 64, 8 } }, solve = function(level, es)
        local a = put(level, es, 60, 11); pound(level, es); step(level, es, 1.5)
        local b = bump(level, es, 52, 5); step(level, es, 2)
        return a and b
    end },
}
local function solved(es, sol)
    local out, ok = {}, true
    for _, c in ipairs(sol.crushers) do
        local e = placed(es, 'crusher', c[1], c[2])
        out[#out + 1] = e and where(e) or 'explotado'
        if e and e.alive then ok = false end
    end
    for _, w in ipairs(sol.walls) do
        local e = placed(es, 'crackwall', w[1], w[2])
        out[#out + 1] = 'muro ' .. (e and e.state or 'broken')
        if e and e.state ~= 'broken' then ok = false end
    end
    return ok, table.concat(out, ' · ')
end
for i, sol in ipairs(SOLUTION) do
    case('solucion_' .. i, function()
        for _, n in ipairs(i == 2 and { 2, 3 } or { 2 }) do
            local level, es = testLevel()
            local clean1 = not solved(es, sol)
            local ok = sol.solve(level, es, n)
            local done, what = solved(es, sol)
            check('solucion_' .. i, clean1 and ok and done, (i == 2 and ('subido %d: '):format(n) or '') .. what)
            if n == 2 then shot(level, es, 'puzzle_nivel_' .. i .. '.png') end
        end
    end)
end

-- La salida de la sala 3: roto el muro queda un paso de UNA casilla de alto, a media altura. Se entra corriendo, con un salto
-- agachado desde el final de la plataforma, y se cruza a saltos agachados. level_solve no da con ello (el margen es de unos
-- 15 px): aquí se mide con el jugador de verdad
case('salida_3', function()
    local level, es = testLevel()
    SOLUTION[3].solve(level, es)
    local wide, far = 0, 0
    for from = 3890, 3925, 3 do
        put(level, es, 61, 9)
        local pa = level.players[1]
        pa.x = from
        step(level, es, 0.05)
        stub.state.crouch, stub.state.crouch_pressed = true, true
        step(level, es, DT); stub.state.crouch_pressed = false
        step(level, es, 0.05)
        stub.state.right, stub.state.run = true, true
        for i = 1, 4 do
            stub.state.jump, stub.state.jump_pressed = true, true
            step(level, es, DT); stub.state.jump_pressed = false
            step(level, es, i == 1 and 0.8 or 0.4)
            stub.state.jump = false; step(level, es, DT)
        end
        clearInput()
        far = math.max(far, pa.x)
        if pa.x > cx(65) then wide = wide + 3 end
    end
    check('salida_3', far > cx(65), ('se llega a la columna %.1f, saliendo de una franja de ~%d px'):format(far / T, wide))
end)

-- ── El nivel de prueba del paso 2 ───────────────────────────────────────────────────────────────────────────────────
-- `solve` = la fila «Solution» del plan, con mandos de verdad; `lazy` = lo mismo sin lo último (tiene que fallar)
local TRAIL = {
    { from = 3, gummy = { 3, 7 }, goal = { 19, 7 }, door = 22, solve = function(level, es)
        local a = bump(level, es, 9, 11)
        return bump(level, es, 5, 11) and a
    end },
    { from = 25, gummy = { 25, 7 }, goal = { 44, 7 }, door = 46, solve = function(level, es)
        local ok = bump(level, es, 27, 11)
        local g = placed(es, 'trailgummy', 25, 7)
        step(level, es, 12, function() return g.state == 'boom' end)
        ok = g.state == 'boom' and openAt(level, es, 33, 11) and ok               -- (lo pierde, y la puerta queda abierta)
        ok = bump(level, es, 36, 11) and ok
        ok = bump(level, es, 40, 11) and ok
        ok = openAt(level, es, 33, 11) and ok
        return bump(level, es, 27, 11) and ok
    end },
    { from = 49, gummy = { 49, 7 }, goal = { 53, 5 }, door = 70, solve = function(level, es, lazy)
        local ok = bump(level, es, 65, 11)
        ok = bump(level, es, 62, 11) and ok
        ok = bump(level, es, 51, 11) and ok
        return (lazy or put(level, es, 57, 11)) and ok
    end },
}
-- Deja correr al Gummy hasta que llegue o explote
local function runTrail(level, es, sol)
    local g = placed(es, 'trailgummy', sol.gummy[1], sol.gummy[2])
    step(level, es, 25, function() return g.state == 'home' or g.state == 'boom' end)
    local last = g.state
    local where1 = at(g)
    step(level, es, 1.5)
    return last, placed(es, 'burrow', sol.goal[1], sol.goal[2]).state == 'solved', openAt(level, es, sol.door, 11), where1
end
for i, sol in ipairs(TRAIL) do
    case('gummy_' .. i, function()
        local level, es = testLevel('prueba_gummy_camino')
        put(level, es, sol.from, 11)
        local ok = sol.solve(level, es)
        local last, done, open, w = runTrail(level, es, sol)
        check('gummy_' .. i, ok and last == 'home' and done and open and not level.players[1].dying and level.players[1].hp == 3,
              ('resuelta: %s; madriguera %s, salida %s'):format(w, tostring(done), open and 'abierta' or 'cerrada'))
        shot(level, es, 'puzzle_gummy_' .. i .. '.png')
        if i == 3 then
            local l2, e2 = testLevel('prueba_gummy_camino')
            put(l2, e2, sol.from, 11)
            sol.solve(l2, e2, true)
            local last2, done2, open2, w2 = runTrail(l2, e2, sol)
            check('gummy_3', last2 == 'boom' and not done2 and not open2, 'sin nadie en la placa explota: ' .. w2)
        end
    end)
end
case('gummy_directo', function()
    for i, sol in ipairs(TRAIL) do
        local level, es = testLevel('prueba_gummy_camino')
        put(level, es, sol.from, 11)
        bump(level, es, ({ 5, 27, 51 })[i], 11)
        local last, done, open, w = runTrail(level, es, sol)
        Rooms.reset(level, level.rooms[i], es, level.players)
        step(level, es, 0.5)
        local ok = sol.solve(level, es)
        local last2, done2, open2 = runTrail(level, es, sol)
        check('gummy_directo', last == 'boom' and not done and not open, ('sala %d sin preparar nada: %s'):format(i, w))
        check('gummy_directo', ok and last2 == 'home' and done2 and open2, ('sala %d: reiniciada, la solución vale'):format(i))
    end
end)
-- ── Los dos niveles secretos de la Fortaleza (paso 3) ───────────────────────────────────────────────────────────────
-- Salta (con el segundo salto arriba) desde la casilla `a` hasta quedar de pie en la `b`, con los mandos; `up` = recto hasta
-- pasar la altura de `b`, y entonces de lado (por un agujero)
local function hop(level, es, a, b, up)
    if not put(level, es, a[1], a[2]) then return false end
    local pa = level.players[1]
    local x, landed = cx(b[1]), nil
    local function steer()
        local q = pa:getOuterBounds()
        local go = not up or q.y + q.h <= b[2] * T
        stub.state.right, stub.state.left = go and pa.x < x - 8, go and pa.x > x + 8
        if pa.onGround and landed ~= nil then return true end
        landed = landed or (pa.vy > 0 and pa.vy) or nil
    end
    stub.state.jump, stub.state.jump_pressed = true, true
    step(level, es, DT); stub.state.jump_pressed = false
    step(level, es, 0.7, function() steer(); return pa.vy > -30 end)
    stub.state.jump = false; step(level, es, DT)
    stub.state.jump, stub.state.jump_pressed = true, true
    step(level, es, DT); stub.state.jump_pressed = false; landed = nil
    step(level, es, 2, steer)
    clearInput(); step(level, es, 0.3)
    local q = pa:getOuterBounds()
    return pa.onGround and math.floor((q.y + q.h - 2) / T) + 1 == b[2] and math.abs(pa.x - x) < T
end
-- Todos los saltos de una lista de casillas; el primero que no sale, por su nombre. En la 3.ª: `true` = hasta ahí, andando; 'up' = hop(up)
local function route(level, es, o, list)
    for i = 2, #list do
        local a, b = list[i - 1], list[i]
        if b[3] ~= true and not hop(level, es, { o + a[1], a[2] }, { o + b[1], b[2] }, b[3] == 'up') then return false, ('de %d,%d a %d,%d'):format(a[1], a[2], b[1], b[2]) end
    end
    return true
end
-- Lo que hace falta para juzgar un paso: el primero que falla queda en `why`
local function steps()
    local S = { ok = true }
    function S.must(v, what) if not v and S.ok then S.ok, S.why = false, what end; return v end
    function S.route(level, es, o, list, what)
        local ok, leg = route(level, es, o, list)
        return S.must(ok, what .. ' (' .. tostring(leg) .. ')')
    end
    return S
end
local function poundTo(level, es, cr, row)
    while cr.cr < row do
        local r0 = cr.cr
        if not put(level, es, cr.cc, r0 - 1) then return false end
        pound(level, es)
        if cr.cr == r0 then return false end
    end
    return cr.cr == row
end

-- La placa de un solo uso de la sala 7 de la Prensa: a su repisa, saltando desde la plataforma, y hasta ella andando
local function pressOnce(level, es, o)
    if not route(level, es, o, { { 5, 11 }, { 6, 9 }, { 3, 7 } }) then return false end
    stub.state.left = true; step(level, es, 0.5); clearInput(); step(level, es, 1)      -- (el viaje entero son 2,8 s)
    return level:sourceOn(o + 1, 7)
end
-- LA PRENSA ABANDONADA: `o` = lo que se suma a las columnas de la sala; `sw` = sus Activadores tal cual (de pie en…)
local PRENSA = {
    { o = 0, w = 22, sw = { { 5, 9 } }, solve = function(level, es, o, S)
        local k = placed(es, 'crusher', o + 9, 8)
        S.route(level, es, o, { { 3, 11 }, { 5, 9 }, { 7, 9, true }, { 9, 7 } }, 'subir al Aplastador')
        S.must(poundTo(level, es, k, 9), 'bajarlo una')
        S.must(bump(level, es, o + 5, 9), 'el Activador')
    end },
    { o = 22, w = 24, sw = {}, solve = function(level, es, o, S)
        local k = placed(es, 'crusher', o + 6, 8)
        S.must(bump(level, es, o + 6, 11) and k.cr == 7, 'subirlo una')
        S.route(level, es, o, { { 5, 11 }, { 3, 9 }, { 4, 7 } }, 'subir a la repisa')
        S.must(pushTo(level, es, k, o + 5, 7, o + 14), 'empujarlo por la repisa')
        S.route(level, es, o, { { 12, 7 }, { 14, 6 } }, 'subirse a él')
        S.must(poundTo(level, es, k, 11), 'bajarlo al suelo')
        S.must(pushTo(level, es, k, o + 13, 11, o + 18), 'llevarlo a la placa')
    end },
    { o = 46, w = 26, sw = { { 5, 9 } }, solve = function(level, es, o, S)
        local k = placed(es, 'crusher', o + 8, 8)
        S.route(level, es, o, { { 3, 11 }, { 5, 9 }, { 6, 9, true }, { 8, 7 } }, 'subir al Aplastador')
        S.must(poundTo(level, es, k, 11), 'bajarlo al suelo')
        S.must(bump(level, es, o + 5, 9), 'el Activador'); step(level, es, 2.5)
        S.must(k.cc == o + 19 and k.cr == 11, 'cruza la lava')
        S.route(level, es, o, { { 9, 11 }, { 11, 9 }, { 14, 9 }, { 17, 9 }, { 22, 11 } }, 'cruzar la lava')
    end },
    { o = 72, w = 24, sw = { { 11, 11 } }, solve = function(level, es, o, S)
        local k1, k2 = placed(es, 'crusher', o + 5, 8), placed(es, 'crusher', o + 9, 10)
        S.route(level, es, o, { { 3, 11 }, { 3, 9 }, { 5, 7 } }, 'subir al primero')
        S.must(poundTo(level, es, k1, 10), 'bajar el primero')
        S.route(level, es, o, { { 7, 11 }, { 9, 9 } }, 'subir al segundo')
        S.must(poundTo(level, es, k2, 11), 'bajar el segundo')
        S.must(pushTo(level, es, k2, o + 8, 11, o + 12), 'llevarlo bajo el muro')
        S.must(bump(level, es, o + 11, 11), 'el Activador de abajo'); step(level, es, 2)
        S.must(not k2.alive, 'rompe el muro del techo')
        S.route(level, es, o, { { 17, 11 }, { 16, 9 }, { 13, 8 }, { 12, 6 }, { 11, 6, true }, { 10, 4, 'up' } }, 'subir por el agujero')
        S.must(bump(level, es, o + 9, 4), 'el Activador de arriba')
    end },
    { o = 96, w = 24, sw = { { 5, 11 } }, solve = function(level, es, o, S, late)
        local k2, k3 = placed(es, 'crusher', o + 15, 4), placed(es, 'crusher', o + 15, 8)
        S.route(level, es, o, { { 3, 11 }, { 3, 9 }, { 3, 7 }, { 3, 5 }, { 6, 5, true } }, 'subir al piso de arriba')
        if not late then
            S.route(level, es, o, { { 13, 5 }, { 15, 3 } }, 'subir al Aplastador de arriba')
            S.must(poundTo(level, es, k2, 5), 'bajarlo una')
        end
        S.must(pushTo(level, es, k2, o + 14, 5, o + 19), 'llevarlo sobre el muro')
        S.must(bump(level, es, o + 5, 11), 'el Activador'); step(level, es, 2)
        S.must(not k2.alive and k3.cc == o + 20, 'se abre el agujero, con el otro debajo')
        S.route(level, es, o, { { 16, 5 }, { 20, 7 } }, 'bajar por el agujero')
        S.must(poundTo(level, es, k3, 9), 'bajar el otro')
        S.must(bump(level, es, o + 5, 11), 'el Activador otra vez')
    end },
    -- (6 y 7: el Bloque esquina. `how` = otra manera: las de `good` valen, con las de `bad` la salida no se abre)
    { o = 120, w = 24, sw = { { 4, 11 } }, bad = { 8, 9, 11 }, solve = function(level, es, o, S, how)
        local c = placed(es, 'corner', o + 10, 7)
        S.route(level, es, o, { { 8, 11 }, { 7, 9 }, { 9, 7 } }, 'subir a la plataforma')
        S.must(pushTo(level, es, c, o + 9, 7, o + 13), 'empujar la esquina hasta debajo del Aplastador')
        S.must(poundTo(level, es, c, tonumber(how) or 10), 'bajarla')
        S.must(bump(level, es, o + 4, 11), 'el Activador')
    end },
    { o = 144, w = 30, sw = {}, plate = true, good = { 'a la 22' }, bad = { 'en la misma columna', 'sin subirla' }, solve = function(level, es, o, S, how)
        local c1, c2, k2 = placed(es, 'corner', o + 15, 4), placed(es, 'corner', o + 16, 9), placed(es, 'crusher', o + 11, 11)
        S.must(pushTo(level, es, k2, o + 10, 11, o + (how == 'a la 22' and 22 or how == 'en la misma columna' and 21 or 20)), 'el de abajo, bajo la grieta')
        S.route(level, es, o, { { 15, 11 }, { 15, 9 } }, 'a la plataforma de abajo')
        S.must(pushTo(level, es, c2, o + 15, 9, o + 21), 'la esquina de abajo')
        S.route(level, es, o, { { 5, 11 }, { 6, 9 }, { 8, 9, true }, { 10, 7 }, { 12, 6 }, { 14, 4 } }, 'subir')
        S.must(pushTo(level, es, c1, o + 14, 4, o + 21), 'la esquina de arriba')
        if how ~= 'sin subirla' then S.must(bump(level, es, o + 21, 6) and c1.cr == 3, 'subirla una') end
        S.must(pressOnce(level, es, o), 'la placa de la repisa')
    end },
}
-- (la salida es una puerta o un muro agrietado, que no es un cuerpo: su estado)
local function exitOpen(level, es, room)
    local w = placed(es, 'crackwall', room.o + room.w, 11)
    if w and w.state ~= 'broken' then return false end
    return openAt(level, es, room.o + room.w, 11) and openAt(level, es, room.o + room.w, 10)
end
local function solveIt(level, es, room, arg)
    local S = steps()
    put(level, es, room.o + 3, 11)
    local shut = not exitOpen(level, es, room)
    room.solve(level, es, room.o, S, arg)
    step(level, es, 2.5)
    local pa = level.players[1]
    return shut and S.ok and exitOpen(level, es, room) and not pa.dying and pa.hp == 3,
           ('falla: %s; salida %s, vida %s'):format(tostring(S.why or 'nada'), exitOpen(level, es, room) and 'abierta' or 'cerrada', tostring(pa.hp))
end
for i, room in ipairs(PRENSA) do
    case('prensa_' .. i, function()
        local level, es = testLevel('prensa_abandonada')
        put(level, es, room.o + 3, 11)
        shot(level, es, 'prensa_' .. i .. '.png', room.o, room.w)
        local ok, what = solveIt(level, es, room)
        check('prensa_' .. i, ok, what)
        for good, list in pairs({ [true] = room.good or {}, [false] = room.bad or {} }) do for _, how in ipairs(list) do
            local l2, e2 = testLevel('prensa_abandonada')
            local open, what2 = solveIt(l2, e2, room, how)
            check('prensa_' .. i, open == good and what2:find('falla: nada', 1, true) ~= nil, ('%s (%s): %s'):format(tostring(how), good and 'también vale' or 'no vale', what2))
        end end
    end)
end
case('directo_prensa', function()
    for i, room in ipairs(PRENSA) do
        local function direct()
            local level, es = testLevel('prensa_abandonada')
            put(level, es, room.o + 3, 11)
            for _, sw in ipairs(room.sw) do bump(level, es, room.o + sw[1], sw[2]) end
            if room.plate then pressOnce(level, es, room.o) end
            step(level, es, 2.5)
            return level, es, not exitOpen(level, es, room)
        end
        local level, es, shut = direct()
        Rooms.reset(level, level.rooms[i], es, level.players)
        step(level, es, 0.5)
        local ok, what = solveIt(level, es, room)
        check('directo_prensa', shut and ok, ('sala %d: sin preparar no se abre=%s; tras restaurar, %s'):format(i, tostring(shut), what))
        if i == 5 then
            local l2, e2 = direct()
            local ok2, what2 = solveIt(l2, e2, room, true)
            check('directo_prensa', ok2, 'sala 5 sin restaurar: ' .. what2)
        end
    end
end)
-- LÍNEA DE MONTAJE: el Gummy arriba, el jugador abajo. `lazy` = la solución sin lo que la hace valer (tiene que explotar)
local function walkTo(level, es, x, secs)
    local pa = level.players[1]
    local right = pa.x < x
    stub.state[right and 'right' or 'left'] = true
    local ok = step(level, es, secs or 6, function() return right and pa.x >= x or not right and pa.x <= x end)
    clearInput(); step(level, es, 0.1)
    return ok
end
-- (los fosos son como los dejó el usuario, 2026-12-24: plataformas en la fila 12 y el Aplastador sobre ellas; `from` = dónde está)
local function bridge(level, es, o, S, from, col)
    local k = placed(es, 'crusher', o + from, 11)
    S.must(pushTo(level, es, k, o + from + (col > from and -1 or 1), 11, o + col), 'empujar el Aplastador')
    S.must(bump(level, es, o + col, 13) and bump(level, es, o + col, 13), 'los dos cabezazos desde el fondo')
    S.must(bump(level, es, o + col, 11), 'el último, desde las plataformas')
    S.must(k.cc == o + col and k.cr == 8, 'tapa el hueco')
end
-- Coge la caja desde la columna `from`, salta con ella y la deja en el suelo de la columna `to`
local function boxOver(level, es, box, from, to)
    if not put(level, es, from, 11) then return false end
    local pa = level.players[1]
    Carry.pickUp(pa, box); step(level, es, 0.2)
    if pa.carrying ~= box then return false end
    stub.state.right, stub.state.jump, stub.state.jump_pressed = true, true, true
    step(level, es, DT); stub.state.jump_pressed = false
    step(level, es, 3, function() return pa.x >= cx(to) end)
    clearInput(); step(level, es, 0.6)
    stub.state.crouch, stub.state.grab, stub.state.grab_pressed = true, true, true      -- (agachado, se deja en el suelo)
    step(level, es, DT * 2); clearInput(); step(level, es, 1.5)
    return pa.carrying == nil and box.state ~= 'broken'
end
-- Desde donde esté, andando hasta `from` y de ahí corriendo y a saltos hasta la columna `to`
local function dash(level, es, from, to)
    local pa, t = level.players[1], 0
    if not walkTo(level, es, cx(from)) then return false end
    stub.state.right, stub.state.run = true, true
    local ok = step(level, es, 9, function()
        t = t + (slow or DT)
        local j = t % 1.3
        stub.state.jump_pressed = j < 0.02 or j > 0.5 and j < 0.52
        stub.state.jump = j < 0.45 or j > 0.5 and j < 0.9
        return pa.x >= cx(to) - 6
    end)
    clearInput()
    return ok
end
local LINEA = {
    { o = 0, w = 24, goal = { 21, 7 }, r = 5, solve = function(level, es, o, S)
        S.must(bump(level, es, o + 8, 11), 'el Bloque sorpresa')
        S.must(bump(level, es, o + 14, 11), 'la reja')
        S.must(bump(level, es, o + 5, 11), 'soltarlo')
    end },
    { o = 24, w = 26, goal = { 24, 7 }, r = 5, solve = function(level, es, o, S, lazy)
        S.must(bump(level, es, o + 10, 11), 'la cinta')
        if not lazy then
            local box = placed(es, 'smallbox', o + 12, 11)
            S.must(put(level, es, o + 11, 11), 'ir a la caja')
            stub.state.right = true
            S.must(step(level, es, 8, function() return box.x >= cx(o + 17) - 8 end), 'empujar la caja')
            clearInput(); step(level, es, 0.5)
            S.must(level:sourceOn(o + 17, 11), 'la caja en la placa')
        end
        S.must(bump(level, es, o + 5, 11), 'soltarlo')
        S.must(walkTo(level, es, cx(o + 9)) and level:sourceOn(o + 9, 11), 'ir a la placa')
    end },
    { o = 50, w = 24, goal = { 20, 7 }, r = 4, solve = function(level, es, o, S)
        bridge(level, es, o, S, 8, 13)
        S.must(bump(level, es, o + 4, 11), 'soltarlo')
    end },
    { o = 74, w = 26, goal = { 23, 7 }, r = 5, solve = function(level, es, o, S, lazy)
        local g = placed(es, 'trailgummy', o + 3, 7)
        S.must(bump(level, es, o + 5, 11), 'soltarlo')
        S.must(walkTo(level, es, cx(o + 9)), 'la primera placa')
        S.must(step(level, es, 8, function() return g.x > cx(o + 10) end), 'pasa los primeros pinchos')
        if lazy then walkTo(level, es, cx(o + 15)); return end
        S.must(walkTo(level, es, cx(o + 11)), 'hasta la placa de en medio')
        stub.state.right, stub.state.jump, stub.state.jump_pressed = true, true, true
        step(level, es, DT); stub.state.jump_pressed = false
        S.must(walkTo(level, es, cx(o + 15)), 'la segunda placa')
        S.must(not level:sourceOn(o + 12, 11) and level:sourceOn(o + 15, 11), 'sin pisar la de en medio')
    end },
    { o = 100, w = 32, goal = { 15, 5 }, r = 4, solve = function(level, es, o, S, lazy)
        bridge(level, es, o, S, 16, 11)
        S.must(bump(level, es, o + 21, 11), 'la cinta')
        S.must(bump(level, es, o + 27, 11), 'el Bloque sorpresa')
        S.must(bump(level, es, o + 24, 11), 'la Flecha')
        S.must(bump(level, es, o + 4, 11), 'soltarlo')
        if not lazy then S.must(put(level, es, o + 19, 11), 'ir a la placa') end
    end },
    -- (6 y 7: las cintas. `gr` = la fila del Gummy; `lazies` = lo que se deja sin hacer: explota)
    { o = 132, w = 30, gr = 5, goal = { 27, 5 }, r = 5, lazies = { 'sin la caja', 'sin pisar la placa' }, solve = function(level, es, o, S, lazy)
        if lazy ~= 'sin la caja' then S.must(boxOver(level, es, placed(es, 'smallbox', o + 8, 11), o + 7, o + 10), 'dejar la caja en la cinta') end
        S.must(bump(level, es, o + 5, 11), 'soltarlo')
        if not lazy then S.must(dash(level, es, o + 8, o + 27), 'llegar corriendo a la placa de la reja') end
        if lazy == 'sin la caja' then S.must(put(level, es, o + 27, 11), 'la placa') end
    end },
    { o = 162, w = 36, gr = 5, goal = { 33, 5 }, r = 5, lazies = { 'sin la caja', 'sin el muelle' }, solve = function(level, es, o, S, lazy)
        local g = placed(es, 'trailgummy', o + 3, 5)
        S.must(not openAt(level, es, o + 11, 11), 'la puerta de en medio, cerrada')
        S.must(bump(level, es, o + 5, 11), 'soltarlo'); step(level, es, 4)
        S.must(openAt(level, es, o + 11, 11), 'el Gummy abre la puerta')
        if lazy ~= 'sin la caja' then S.must(boxOver(level, es, placed(es, 'smallbox', o + 13, 11), o + 12, o + 15), 'dejar la caja en la cinta') end
        if lazy ~= 'sin el muelle' then S.must(bump(level, es, o + 20, 9), 'el Bloque sorpresa') end
        local x0, x1 = math.huge, 0
        step(level, es, 5, function() x0, x1 = math.min(x0, g.x), math.max(x1, g.x) end)
        S.must(g.state == 'walk' and x1 - x0 < T / 2, 'marca el paso sobre la cinta')
        S.must(bump(level, es, o + 32, 11), 'el Activador de las cintas')
    end },
}
local function runLine(level, es, room, lazy)
    local S = steps()
    put(level, es, room.o + 3, 11)
    local shut = not openAt(level, es, room.o + room.w, 11)
    room.solve(level, es, room.o, S, lazy)
    local last, done, open, w = runTrail(level, es, { gummy = { room.o + (room.g or 3), room.gr or 7 }, goal = { room.o + room.goal[1], room.goal[2] }, door = room.o + room.w })
    local pa = level.players[1]
    return shut and S.ok and last == 'home' and done and open and not pa.dying and pa.hp == 3, last, done, open,
           ('falla: %s; %s (columna de la sala %.1f), salida %s'):format(tostring(S.why or 'nada'), w,
           placed(es, 'trailgummy', room.o + (room.g or 3), room.gr or 7).x / T + 1 - room.o, open and 'abierta' or 'cerrada')
end
for i, room in ipairs(LINEA) do
    case('linea_' .. i, function()
        local level, es = testLevel('linea_de_montaje')
        put(level, es, room.o + 3, 11)
        shot(level, es, 'linea_' .. i .. '.png', room.o, room.w)
        local ok, _, _, _, what = runLine(level, es, room)
        check('linea_' .. i, ok, what)
        if i == 2 or i == 4 or i == 5 then
            local l2, e2 = testLevel('linea_de_montaje')
            local _, last, done, open, what2 = runLine(l2, e2, room, true)
            check('linea_' .. i, last == 'boom' and not done and not open,
                  ({ [2] = 'sin la caja', [4] = 'pisando la placa de en medio', [5] = 'sin nadie en la placa' })[i] .. ', explota: ' .. what2)
        end
        for _, how in ipairs(room.lazies or {}) do
            local l2, e2 = testLevel('linea_de_montaje')
            local _, last, done, open, what2 = runLine(l2, e2, room, how)
            check('linea_' .. i, last == 'boom' and not done and not open and what2:find('falla: nada', 1, true) ~= nil, how .. ', explota: ' .. what2)
        end
        if i == 2 then                                    -- (y haber ido a mirar la salida, pisando las dos placas, no deja las rejas abiertas)
            local l2, e2 = testLevel('linea_de_montaje')
            put(l2, e2, room.o + 6, 11); walkTo(l2, e2, cx(room.o + 10)); step(l2, e2, 1.5)
            put(l2, e2, room.o + 14, 11); walkTo(l2, e2, cx(room.o + 23)); walkTo(l2, e2, cx(room.o + 14)); step(l2, e2, 1.5)
            local g1, g2 = placed(e2, 'door', room.o + 17, 7).state, placed(e2, 'door', room.o + 18, 7).state
            check('linea_2', g1 == 'closed' and g2 == 'closed', ('tras pasear por las placas, las rejas: %s y %s'):format(g1, g2))
        end
    end)
end
case('no_sale_linea', function()
    -- en la Línea de Montaje: la caja de la sala 2 no llega a la 3
    local level, es = testLevel('linea_de_montaje')
    put(level, es, 24 + 11, 11)
    local box, pa = placed(es, 'smallbox', 24 + 12, 11), level.players[1]
    Carry.pickUp(pa, box); step(level, es, 0.2)
    local held = pa.carrying == box
    put(level, es, 50 + 3, 11); step(level, es, 0.2)
    check('no_sale_linea', held and pa.carrying == nil and box.state == 'broken', ('Línea, de la sala 2 a la 3: en las manos=%s; al pasar, %s'):format(tostring(held), box.state))
end)
case('directo_linea', function()
    for i, room in ipairs(LINEA) do
        local level, es = testLevel('linea_de_montaje')
        put(level, es, room.o + 3, 11)
        bump(level, es, room.o + room.r, 11)
        put(level, es, room.o + 3, 11)
        local _, done, open, w = runTrail(level, es, { gummy = { room.o + 3, room.gr or 7 }, goal = { room.o + room.goal[1], room.goal[2] }, door = room.o + room.w })
        Rooms.reset(level, level.rooms[i], es, level.players)
        step(level, es, 0.5)
        local ok, _, _, _, what = runLine(level, es, room)
        check('directo_linea', not done and not open and ok, ('sala %d: sin preparar, %s; tras restaurar, %s'):format(i, w, what))
    end
end)
case('lento_linea', function()
    slow = 1 / 20
    local ok, err = pcall(function() cases.linea_2(); cases.linea_3(); cases.linea_4(); cases.linea_5(); cases.linea_6(); cases.linea_7() end)
    slow = nil
    check('lento_linea', ok, 'las salas 2 a 7, a 20 FPS' .. (ok and '' or ': ' .. tostring(err)))
end)

-- La puerta de una placa `hold` no se cruza sin el peso: pisarla, y correr (con saltos y sin ellos)
case('atajo_prensa', function()
    for _, k in ipairs({ { 2, 18 }, { 3, 19 } }) do for _, jumps in ipairs({ false, true }) do
        local room = PRENSA[k[1]]
        local level, es = testLevel('prensa_abandonada')
        put(level, es, room.o + k[2], 11); step(level, es, 1)
        local open = exitOpen(level, es, room)
        local pa, far = level.players[1], 0
        stub.state.right, stub.state.run = true, true
        for n = 1, 8 do
            if jumps or n == 1 then stub.state.jump, stub.state.jump_pressed = true, true end
            step(level, es, DT); stub.state.jump_pressed = false
            step(level, es, 0.45, function() far = math.max(far, pa.x) end)
            stub.state.jump = false; step(level, es, DT)
        end
        clearInput()
        check('atajo_prensa', open and far < (room.o + room.w - 1) * T,
              ('sala %d, %s: pisándola abierta=%s; corriendo llega a la columna %.1f de %d'):format(k[1], jumps and 'a saltos' or 'a la carrera',
              tostring(open), far / T + 1 - room.o, room.w))
    end end
    -- cruzarla SIN pararse (el botón se suelta mientras la puerta aún se está abriendo), andando y corriendo, en muchos momentos
    for _, k in ipairs({ { 2, 14, 11 }, { 3, 18, 11 } }) do
        local room, through, tries, worst = PRENSA[k[1]], 0, 0, 0
        for _, run in ipairs({ false, true }) do for _, wait in ipairs({ 0.3, 0.45, 0.6, 0.9 }) do for lead = 0, 3 do
            local level, es = testLevel('prensa_abandonada')
            put(level, es, room.o + k[2], k[3])
            local pa, far = level.players[1], 0
            stub.state.right, stub.state.run = true, run
            step(level, es, lead * 0.12)
            for _ = 1, 7 do
                if k[1] == 3 or wait < 0.9 then stub.state.jump, stub.state.jump_pressed = true, true end
                step(level, es, DT); stub.state.jump_pressed = false
                step(level, es, wait, function() far = math.max(far, pa.x) end)
                stub.state.jump = false; step(level, es, DT)
            end
            clearInput(); step(level, es, 1.5)
            tries, worst = tries + 1, math.max(worst, far)
            if far >= (room.o + room.w - 1) * T or exitOpen(level, es, room) then through = through + 1 end
        end end end
        check('atajo_prensa', through == 0, ('sala %d, sin pararse en la placa: %d de %d pasan o la dejan abierta (la más lejos, columna %.1f de %d)'):format(
              k[1], through, tries, worst / T + 1 - room.o, room.w))
    end
    -- y haberla pisado antes no le da la vuelta a la puerta: la solución sigue valiendo
    local room = PRENSA[2]
    local level, es = testLevel('prensa_abandonada')
    put(level, es, room.o + 16, 11); walkTo(level, es, cx(room.o + 21)); walkTo(level, es, cx(room.o + 14)); step(level, es, 1.5)
    local ok, what = solveIt(level, es, room)
    check('atajo_prensa', ok, 'sala 2, pisar la placa de paso y luego resolverla: ' .. what)
    -- reiniciar con la placa pisada (el peso encima): la puerta vuelve cerrada, y vuelve a servir
    for _, k in ipairs({ 2, 3 }) do
        local r2 = PRENSA[k]
        local l2, e2 = testLevel('prensa_abandonada')
        solveIt(l2, e2, r2)
        local was = exitOpen(l2, e2, r2)
        Rooms.reset(l2, l2.rooms[k], e2, l2.players); step(l2, e2, 2.5)
        local shut = not exitOpen(l2, e2, r2)
        local again, w2 = solveIt(l2, e2, r2)
        check('atajo_prensa', was and shut and again, ('sala %d, reiniciar ya resuelta: cerrada=%s; otra vez: %s'):format(k, tostring(shut), w2))
    end
end)

-- ── Los dos niveles de la Pradera (paso 4) ──────────────────────────────────────────────────────────────────────────
-- EL CORRAL DEL APLASTADOR: `k` = dónde está el Aplastador; `wall` = el muro que abre la sala
local CORRAL = {
    { o = 0, k = { 8, 11 }, wall = { 18, 11 }, sw = { 5, 11 }, solve = function(level, es, o, S)
        S.must(bump(level, es, o + 5, 11), 'el Activador')
    end },
    { o = 18, k = { 7, 11 }, wall = { 11, 6 }, sw = { 4, 11 }, solve = function(level, es, o, S, col)
        col = col or 12
        S.must(pushTo(level, es, placed(es, 'crusher', o + 7, 11), o + 6, 11, o + col), 'ponerlo bajo el muro')
        S.must(bump(level, es, o + 4, 11), 'el Activador'); step(level, es, 2)
        S.route(level, es, o, { { 10, 11 }, { 12, 9 }, { 13, 7 }, { 14, 5, 'up' } }, 'subir por el agujero')
    end },
    { o = 38, k = { 7, 9 }, wall = { 22, 7 }, sw = { 4, 9 }, solve = function(level, es, o, S)
        local k = placed(es, 'crusher', o + 7, 9)
        S.route(level, es, o, { { 3, 11 }, { 5, 9 } }, 'subir a la plataforma')
        S.must(k.cc > o + 7 or pushTo(level, es, k, o + 6, 9, o + 8), 'empujarlo una')
        S.must(bump(level, es, k.cc, 11) and bump(level, es, k.cc, 11) and k.cr == 7, 'los dos cabezazos')
        S.must(bump(level, es, o + 4, 9), 'el Activador'); step(level, es, 2)
        S.route(level, es, o, { { 15, 11 }, { 17, 9 }, { 20, 7 } }, 'subir a la salida')
    end },
}
local function solvePen(level, es, room, arg)
    local S = steps()
    local wall = placed(es, 'crackwall', room.o + room.wall[1], room.wall[2])
    put(level, es, room.o + 3, 11)
    local shut = wall.state ~= 'broken'
    room.solve(level, es, room.o, S, arg)
    step(level, es, 2)
    local pa = level.players[1]
    local k = placed(es, 'crusher', room.o + room.k[1], room.k[2])
    return shut and S.ok and wall.state == 'broken' and not (k and k.alive) and not pa.dying and pa.hp == 3,
           ('falla: %s; muro %s, vida %s'):format(tostring(S.why or 'nada'), tostring(wall.state), tostring(pa.hp))
end
for i, room in ipairs(CORRAL) do
    case('corral_' .. i, function()
        for _, col in ipairs(i == 2 and { 11, 12, 13 } or { 0 }) do                  -- (bajo cualquiera de las tres columnas del muro)
            local level, es = testLevel('corral_aplastador')
            put(level, es, room.o + 3, 11)
            if col == 0 or col == 11 then shot(level, es, 'corral_' .. i .. '.png', room.o, level.rooms[i].w) end
            local ok, what = solvePen(level, es, room, col > 0 and col or nil)
            check('corral_' .. i, ok, (col > 0 and ('columna %d: '):format(col) or '') .. what)
        end
    end)
end
case('directo_corral', function()
    for i, room in ipairs(CORRAL) do
        if i > 1 then
            local function direct()
                local level, es = testLevel('corral_aplastador')
                put(level, es, room.o + 3, 11)
                bump(level, es, room.o + room.sw[1], room.sw[2]); step(level, es, 2)
                return level, es, placed(es, 'crackwall', room.o + room.wall[1], room.wall[2]).state ~= 'broken'
            end
            local level, es, shut = direct()
            Rooms.reset(level, level.rooms[i], es, level.players); step(level, es, 0.5)
            local ok, what = solvePen(level, es, room)
            check('directo_corral', shut and ok, ('sala %d: sin preparar no se abre=%s; tras restaurar, %s'):format(i, tostring(shut), what))
            if i == 3 then
                local l2, e2 = direct()
                local ok2, what2 = solvePen(l2, e2, room)
                check('directo_corral', ok2, 'sala 3 sin restaurar: ' .. what2)
            end
        end
    end
end)
case('seguido_corral', function()
    local level, es = testLevel('corral_aplastador')
    for i, room in ipairs(CORRAL) do
        local ok, what = solvePen(level, es, room)
        check('seguido_corral', ok, ('sala %d, tras las anteriores: %s'):format(i, what))
    end
end)
-- Un techo agrietado ENTERO no se atraviesa saltando desde la plataforma de abajo, ni agachándose en la de arriba, ni por su borde
-- (lo encontró level_solve: la plataforma recogía los pies y metía la cabeza en el muro — PlayerCollision headFits —)
case('techo_entero', function()
    for _, m in ipairs({ { 'corral_aplastador', 29, 31, 9, 5 }, { 'prensa_abandonada', 72 + 12, 72 + 13, 8, 4 }, { 'esclusas_estelares', 76 + 19, 76 + 20, 27, 23 } }) do
        local through, tries, first = 0, 0, nil
        local level, es = testLevel(m[1])
        put(level, es, m[2] + 1, m[4])
        local pa = level.players[1]
        for px = (m[2] - 0.9) * T, (m[3] - 0.1) * T, 10 do for _, d in ipairs({ -1, 0, 1 }) do for _, crouch in ipairs({ 0, 0.25, 0.8 }) do for _, wait in ipairs({ 0.08, 0.16, 0.24 }) do
            clearInput(); pa.crouching = false
            local b = pa:getOuterBounds()
            pa.x, pa.y, pa.vx, pa.vy = px, pa.y + m[4] * T - (b.y + b.h), 0, 0
            step(level, es, 0.1)
            local up = false
            local function look() local q = pa:getOuterBounds(); if q.y + q.h <= m[5] * T + 2 then up = true end; return up end
            stub.state.left, stub.state.right, stub.state.run = d < 0, d > 0, true
            for n = 1, 2 do
                stub.state.jump, stub.state.jump_pressed = true, true
                step(level, es, DT, look); stub.state.jump_pressed = false
                step(level, es, wait, look); stub.state.jump = false
                step(level, es, 0.05, look)
            end
            -- (en la plataforma de arriba, a gatas; y de pie otra vez, saltando)
            -- (0,8 s agachado: baja por la tabla, y no se pone de pie dentro del muro; 0.6.77)
            if crouch > 0 then stub.state.crouch, stub.state.crouch_pressed = true, true end
            step(level, es, math.max(0.25, crouch), look); stub.state.crouch_pressed = false
            stub.state.crouch = false
            stub.state.jump, stub.state.jump_pressed = true, true
            step(level, es, DT, look); stub.state.jump_pressed = false
            step(level, es, 0.3, look)
            tries = tries + 1
            if up then through = through + 1; first = first or ('x=%.0f d=%d agachado=%s espera=%.2f'):format(px, d, tostring(crouch), wait) end
        end end end end
        clearInput()
        check('techo_entero', through == 0, ('%s: %d de %d intentos lo atraviesan%s'):format(m[1], through, tries, first and (' (' .. first .. ')') or ''))
    end
end)
-- (0.6.77) A gatas en la tabla, con el muro agrietado una casilla por encima, y manteniendo ABAJO para bajar: al soltarse de la tabla se ponía de pie DENTRO del muro
-- y salía por arriba. Ahora baja agachado hasta que cabe de pie
case('tabla_muro', function()
    for _, fps in ipairs({ 20, 60, 144 }) do for _, m in ipairs({ { 'corral_aplastador', 30, 7, 6 }, { 'prensa_abandonada', 84, 6, 5 }, { 'esclusas_estelares', 96, 25, 24 } }) do
        slow = 1 / fps; local up, down, n = 0, 0, 0; local level, es = testLevel(m[1]); put(level, es, m[2], m[3]); local pa = level.players[1]
        for dx = -24, 24, 8 do for _, d in ipairs({ false, 'left', 'right' }) do for _, hold in ipairs({ 0.3, 0.9 }) do
            clearInput(); step(level, es, 0.1); put(level, es, m[2], m[3]); pa.crouching = true; pa.hp = 3; stub.state.crouch = true
            local b = pa:getOuterBounds(); pa.x, pa.y, pa.vx, pa.vy, pa.onGround = pa.x + dx, pa.y + m[3] * T - (b.y + b.h), 0, 0, true
            local through = false
            local function look() local q = pa:getOuterBounds(); if q.y + q.h <= m[4] * T - T / 2 then through = true end end
            if d then stub.state[d] = true end; step(level, es, hold, look); stub.state.crouch = false; step(level, es, 0.6, look); n = n + 1
            local q = pa:getOuterBounds(); if through then up = up + 1 elseif q.y + q.h > m[3] * T + 8 then down = down + 1 end
        end end end
        slow = nil; clearInput(); check('tabla_muro', up == 0 and down > n / 3, ('%s a %d FPS: de %d, atraviesan el muro %d, bajan %d'):format(m[1], fps, n, up, down))
    end end
end)
-- Una partida apunta las vidas extra por su POSICIÓN en `entities`: lo que se añade a un nivel ya publicado va al FINAL
case('vida_playa', function()
    local lv = require('libs/json').decode(love.filesystem.read('assets/levels/playa_rebotes.json'))
    local e = lv.entities[28] or {}
    check('vida_playa', e.type == 'extralife' and e.col == 106 and e.row == 19, ('la vida extra de la Playa de los Rebotes sigue siendo la 28: %s'):format(tostring(e.type)))
end)
-- … también donde se quitó un cartel que iba ANTES en la lista (0.6.81): su sitio lo ocupa el último
case('vidas_carteles', function()
    for _, V in ipairs({ { 'playa_rebotes', '28:106,19' },
                         { 'fabrica_criogenica', '21:51,16' },
                         { 'glaciar_cangrejo', '18:30,28' },
                         { 'guarida_cangrejo_rey', '29:5,26' },
                         { 'via_estelar', '39:262,10 72:334,19' } }) do
        local lv, where = require('libs/json').decode(love.filesystem.read('assets/levels/' .. V[1] .. '.json')), {}
        for i, e in ipairs(lv.entities) do if e.type == 'extralife' then where[#where + 1] = ('%d:%d,%d'):format(i, e.col, e.row) end end
        check('vidas_carteles', table.concat(where, ' ') == V[2], V[1] .. ': ' .. table.concat(where, ' '))
    end
end)
-- LA CASITA DEL ÁRBOL (bosque_interruptores): la revisión de la 0.6.67 vio que, abierta por la izquierda, un doble salto desde la rama
-- de la estrella hacia delante acababa el nivel sin querer (149 de 192). Que SÍ se llega a propósito: level_solve GOAL=secret_exit
-- … y LA CABAÑA DEL SOCORRISTA (playa_rebotes), igual: desde la arena, el mástil, la pasarela y su escalón
for _, H in ipairs({ { 'casita', 'bosque_interruptores', at = { 78, 6 }, from = { { 77, 80, 6 }, { 77, 83, 9 } }, low = 12 },
                     { 'cabana', 'playa_rebotes', at = { 85, 14 }, from = { { 78, 80, 7 }, { 85, 86, 14 }, { 87, 89, 12 }, { 91, 99, 9 }, { 93, 94, 6 } }, low = 15 },
                     { 'repisa', 'rio_revuelto', at = { 141, 13 }, from = { { 138, 144, 13 }, { 146, 150, 11 } }, low = 19 } }) do
case(H[1], function()
    local level, es = testLevel(H[2])
    local ec, er, r0
    for r = 1, level.tileH do for c = 1, level.tileW do if level:getTile(c, r) == TILE_SECRET_EXIT then ec, er, r0 = c, r, r0 or r end end end
    local tries, hits, first = 0, 0, nil
    put(level, es, H.at[1], H.at[2])
    local pa = level.players[1]
    for _, from in ipairs(H.from) do
        for px = (from[1] - 0.8) * T, (from[2] - 1.1) * T, 16 do for _, run in ipairs({ false, true }) do for _, hold in ipairs({ 0.1, 0.25, 0.4 }) do for _, gap in ipairs({ 0.02, 0.15, 0.3 }) do
            clearInput()
            local b = pa:getOuterBounds()
            pa.x, pa.y, pa.vx, pa.vy, pa.hp, pa.dying = px, pa.y + from[3] * T - (b.y + b.h), 0, 0, 3, false
            step(level, es, 0.1)
            local hit = false
            local function look()
                local q = pa:getOuterBounds()
                if q.x < ec * T and q.x + q.w > (ec - 1) * T and q.y < er * T and q.y + q.h > (r0 - 1) * T then hit = true end
                return hit or q.y > H.low * T
            end
            stub.state.right, stub.state.run = true, run
            for _ = 1, 2 do
                stub.state.jump, stub.state.jump_pressed = true, true
                step(level, es, DT, look); stub.state.jump_pressed = false
                step(level, es, hold, look); stub.state.jump = false
                step(level, es, gap, look)
            end
            step(level, es, 1.2, look)
            tries = tries + 1
            if hit then hits = hits + 1; first = first or ('x=%.0f fila=%d corre=%s mantiene=%.2f espera=%.2f'):format(px, from[3], tostring(run), hold, gap) end
        end end end end
    end
    clearInput()
    check(H[1], ec and hits == 0, ('%d de %d saltos hacia la derecha tocan la salida secreta%s'):format(hits, tries, first and (' (' .. first .. ')') or ''))
end)
end
-- LA REPISA TAPIADA (rio_revuelto): se entra rompiendo los ladrillos del camino de un culetazo; dentro, la salida; y quien no la quiera, baja por la plataforma
case('repisa_sale', function()
    local function touched(level, pa) local q = pa:getOuterBounds(); return level:triggerInBox(q.x, q.y, q.w, q.h, 'secret_exit') end
    for _, dt in ipairs({ 1 / 60, 1 / 20 }) do slow = dt
        for _, out in ipairs({ false, true }) do
            local level, es = testLevel('rio_revuelto'); put(level, es, 142, 13); local pa = level.players[1]; pa.x = pa.x + T / 2
            for _ = 1, 3 do if pa.y < 14 * T then                                            -- (culetazos hasta caer dentro)
                stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, DT); stub.state.jump_pressed = false; step(level, es, 0.25); stub.state.jump = false
                stub.state.crouch, stub.state.crouch_pressed = true, true; step(level, es, DT); stub.state.crouch_pressed = false; stub.state.crouch = false
                step(level, es, 1.5, function() return pa.onGround end); step(level, es, 0.4)
            end end
            local b = pa:getOuterBounds(); local lands = pa.onGround and math.abs(b.y + b.h - 17 * T) < 2 and not touched(level, pa)
            if not out and dt < 0.02 then shot(level, es, 'repisa.png', 130, 26) end
            if out then
                put(level, es, 143, 17); stub.state.crouch = true; step(level, es, 1.5, function() return pa:getOuterBounds().y > 18 * T end); clearInput()
                step(level, es, 1.5, function() return pa.onGround end); b = pa:getOuterBounds()
                check('repisa_sale', lands and pa.onGround and math.abs(b.y + b.h - 22 * T) < 2, ('a %d FPS: cae dentro=%s; agachado baja al camino: los pies en la fila %.2f'):format(1 / dt + 0.5, tostring(lands), (b.y + b.h) / T))
            else
                stub.state.left = true; step(level, es, 2, function() return touched(level, pa) end); clearInput()
                check('repisa_sale', lands and touched(level, pa), ('a %d FPS: cae dentro=%s; hacia la izquierda, la salida=%s'):format(1 / dt + 0.5, tostring(lands), tostring(touched(level, pa))))
            end
        end
        -- (desde fuera, tapiada: contra la pared de la grieta no se entra)
        local level, es = testLevel('rio_revuelto'); put(level, es, 146, 11); local pa = level.players[1]; pa.x = cx(145); pa.y = 13 * T
        stub.state.left = true; local hit = false; step(level, es, 1.5, function() hit = hit or touched(level, pa); return pa.onGround end); clearInput()
        check('repisa_sale', not hit and pa.y > 20 * T, ('a %d FPS: por la grieta se cae al camino de abajo, sin entrar (fila %.1f)'):format(1 / dt + 0.5, pa.y / T + 1))
    end slow = nil
end)
-- EL TRONCO HUECO (la casita de bosque_interruptores): por fuera, cerrada; se entra desde la rama de la derecha, metiéndose en el tronco falso que cuelga y
-- subiendo por su suelo de hojas; dentro, la salida; y agachado en las hojas se vuelve a salir
case('casita_tronco', function()
    local function touched(level, pa) local q = pa:getOuterBounds(); return level:triggerInBox(q.x, q.y, q.w, q.h, 'secret_exit') end
    for _, dt in ipairs({ 1 / 60, 1 / 20 }) do slow = dt
        local good, n, first, last = 0, 0, nil, ''
        for _, from in ipairs({ 89, 89.6, 90.4 }) do for _, hold in ipairs({ 0.1, 0.2, 0.35 }) do for _, gap in ipairs({ 0.1, 0.25, 0.4 }) do
            local level, es = testLevel('bosque_interruptores'); put(level, es, 90, 6); local pa = level.players[1]; pa.x = cx(from); n = n + 1
            -- (de la rama al pie del tronco, dentro de la corteza; y de ahí, recto hacia arriba con los dos saltos)
            stub.state.left = true
            step(level, es, 1.5, function() return pa.x < cx(88.7) end)
            local function hop(h) stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, DT); stub.state.jump_pressed = false; step(level, es, h); stub.state.jump = false end
            hop(hold); step(level, es, 1, function() return pa.x < cx(85.4 + gap) end); stub.state.left = false; step(level, es, 0.8)
            -- (a quien se le escapa el pie del tronco cae a la rama de debajo: de ahí se sube a él con otros dos saltos, y con otros dos, a la casita)
            for _ = 1, 3 do
                hop(0.3); hop(0.3); step(level, es, 1.2, function() return pa.onGround end)
                local q = pa:getOuterBounds(); if q.y + q.h < 4.1 * T then break end
            end
            local b = pa:getOuterBounds()
            if pa.onGround and math.abs(b.y + b.h - 4 * T) < 2 and pa.x < 86.6 * T and pa.x > 82 * T then good = good + 1; first = first or { level, es, pa } else last = ('%.1f,%.1f'):format(pa.x / T + 1, (b.y + b.h) / T) end
            clearInput()
        end end end
        local hit, back = false, false
        if first then
            local level, es, pa = first[1], first[2], first[3]
            if dt < 0.02 then shot(level, es, 'casita.png', 72, 24) end
            stub.state.left = true; hit = step(level, es, 2, function() return touched(level, pa) end); clearInput()
            put(level, es, 85, 4); stub.state.crouch = true; step(level, es, 1, function() return pa:getOuterBounds().y > 5 * T end); clearInput(); back = pa.y > 5 * T
        end
        check('casita_tronco', good >= 2 and hit and back, ('a %d FPS: %d de %d intentos suben por el tronco; la salida=%s; se vuelve a salir=%s (el último que no: %s)'):format(1 / dt + 0.5, good, n, tostring(hit), tostring(back), last))
    end slow = nil
end)
-- LA CABAÑA CERRADA (playa_rebotes): la fachada tapa la salida desde fuera y se abre con el jugador dentro; sin jugador (editor, espectador), cerrada
case('cabana_fachada', function()
    local level, es = testLevel('playa_rebotes'); put(level, es, 93, 6); local pa = level.players[1]
    local hut; for _, d in ipairs(level.decorations) do if d.type == 'lifeguard_hut' or d.def.name == 'lifeguard_hut' then hut = d end end
    local function look(who) for _ = 1, 40 do level:updateFoliage(1 / 60, who) end return hut.open end
    local outside, deck = look(pa), nil; put(level, es, 92, 9); deck = look(pa); shot(level, es, 'cabana_fuera.png', 78, 24)
    put(level, es, 89, 4); local inside = look(pa); shot(level, es, 'cabana_dentro.png', 78, 24)
    put(level, es, 93, 6); local again, nobody = look(pa), look(nil)
    check('cabana_fachada', outside == 0 and deck == 0 and inside == 1 and again == 0 and nobody == 0, ('desde el escalón=%s, desde la pasarela=%s, dentro=%s, al salir=%s, sin nadie=%s'):format(outside, deck, inside, again, nobody))
end)
-- EL PASEO DEL GUMMY: `bad` = lo que hay que quitar después de `lazy` (el Bloque sorpresa que sobra)
local PASEO = {
    { o = 0, w = 20, goal = { 17, 7 }, r = 5, solve = function(level, es, o, S)
        S.must(bump(level, es, o + 10, 11), 'la reja')
        S.must(bump(level, es, o + 5, 11), 'soltarlo')
    end },
    { o = 20, w = 22, goal = { 18, 5 }, r = 5, solve = function(level, es, o, S)
        S.must(bump(level, es, o + 9, 11), 'el Bloque sorpresa')
        S.must(bump(level, es, o + 5, 11), 'soltarlo')
    end },
    { o = 42, w = 32, goal = { 30, 5 }, r = 5, solve = function(level, es, o, S, lazy)
        S.must(bump(level, es, o + 9, 11), 'el primero')
        if lazy then S.must(bump(level, es, o + 16, 11), 'el de en medio') end
        S.must(bump(level, es, o + 20, 11), 'la reja')
        S.must(bump(level, es, o + 24, 11), 'el tercero')
        S.must(bump(level, es, o + 5, 11), 'soltarlo')
    end },
}
for i, room in ipairs(PASEO) do
    case('paseo_' .. i, function()
        local level, es = testLevel('paseo_gummy')
        put(level, es, room.o + 3, 11)
        shot(level, es, 'paseo_' .. i .. '.png', room.o, room.w)
        local ok, _, _, _, what = runLine(level, es, room)
        check('paseo_' .. i, ok, what)
        if i == 3 then
            local l2, e2 = testLevel('paseo_gummy')
            local _, last, done, open, what2 = runLine(l2, e2, room, true)
            check('paseo_3', last == 'boom' and not done and not open, 'con el de en medio fuera, explota: ' .. what2)
            local again = bump(l2, e2, room.o + 16, 11) and bump(l2, e2, room.o + 5, 11)
            local last2, done2, open2, w2 = runTrail(l2, e2, { gummy = { room.o + 3, 7 }, goal = { room.o + 30, 5 }, door = room.o + room.w })
            check('paseo_3', again and last2 == 'home' and done2 and open2, 'recogido con otro cabezazo, llega sin restaurar: ' .. w2)
        end
    end)
end
case('directo_paseo', function()
    for i, room in ipairs(PASEO) do
        local level, es = testLevel('paseo_gummy')
        put(level, es, room.o + 3, 11)
        bump(level, es, room.o + room.r, 11)
        local last, done, open, w = runTrail(level, es, { gummy = { room.o + 3, room.gr or 7 }, goal = { room.o + room.goal[1], room.goal[2] }, door = room.o + room.w })
        local ok, _, _, _, what = runLine(level, es, room)                     -- (sin restaurar: un fallo solo cuesta el paseo)
        check('directo_paseo', last ~= 'home' and not done and not open and ok, ('sala %d: sin preparar, %s; luego, %s'):format(i, w, what))
    end
end)
case('seguido_paseo', function()
    local level, es = testLevel('paseo_gummy')
    for i, room in ipairs(PASEO) do
        local ok, _, _, _, what = runLine(level, es, room)
        check('seguido_paseo', ok, ('sala %d, tras las anteriores: %s'):format(i, what))
    end
end)
case('lento_paseo', function()
    slow = 1 / 20
    local ok, err = pcall(function() cases.paseo_1(); cases.paseo_2(); cases.paseo_3(); cases.corral_1(); cases.corral_2(); cases.corral_3() end)
    slow = nil
    check('lento_paseo', ok, 'los de la Pradera, a 20 FPS' .. (ok and '' or ': ' .. tostring(err)))
end)

-- ── LA COSTA (docs/design/puzzle-rooms-coast.md) ────────────────────────────────────────────────────────────────────
-- Empuja la caja andando, desde su izquierda, hasta la columna `to` (o hasta que cae en el foso)
local function shove(level, es, box, to, pit)
    local col = math.floor(box.x / T) + 1
    local ok = put(level, es, col - 1, math.floor(box.y / T) + 1)
    stub.state.right = true
    local y0 = box.y
    step(level, es, 9, function() return box.y > y0 + 8 or box.x >= cx(to) + (pit and 40 or -6) end)
    clearInput(); step(level, es, 0.6)
    return ok and math.abs(box.x - cx(to)) < T / 2 and (not pit or box.y > y0 + T / 2)
end
-- Hacia la derecha, saltando cada `every` s, hasta pasar la columna `to` (por tierra o a nado: el ritmo cambia, que uno fijo
-- puede quedarse subiendo y bajando contra la orilla)
local function leave(level, es, to, secs, every)
    local pa, t, k = level.players[1], 0, 1
    stub.state.right, stub.state.run = true, true
    local out = step(level, es, secs or 14, function()
        t = t + (slow or DT)
        stub.state.jump_pressed = false
        if every and t >= every * k then t, k = 0, k == 1 and 0.75 or 1; stub.state.jump, stub.state.jump_pressed = true, true elseif t > 0.25 then stub.state.jump = false end
        return pa.x > to * T
    end)
    clearInput()
    return out == true and not pa.dying and pa.hp == 3
end
local MUELLE = {
    { o = 0, w = 20, solve = function(level, es, o, S)
        S.must(shove(level, es, placed(es, 'box', o + 8, 11), o + 14), 'la caja a la placa')
    end },
    { o = 20, w = 24, sw = { 5, 11 }, k = { 14, 10 }, solve = function(level, es, o, S)
        S.must(shove(level, es, placed(es, 'box', o + 6, 11), o + 10), 'la caja a la placa')
        S.must(bump(level, es, o + 5, 11), 'el Activador'); step(level, es, 2)
        S.must(placed(es, 'crackwall', o + 24, 11).state == 'broken', 'romper el muro')
    end },
    { o = 44, w = 24, sw = { 5, 11 }, k = { 6, 11 }, solve = function(level, es, o, S, col)
        S.must(pushTo(level, es, placed(es, 'crusher', o + 6, 11), o + 5, 11, o + (col or 11)), 'ponerlo bajo el estante')
        S.must(bump(level, es, o + 5, 11), 'el Activador'); step(level, es, 2)
        local box = placed(es, 'box', o + 11, 7)
        S.must(box.state ~= 'broken' and math.floor(box.y / T) + 1 == 11, 'la caja, abajo y entera')
        S.must(shove(level, es, box, o + 17, true), 'la caja al foso')
    end },
    { o = 68, w = 34, pit = 14, sw = { 5, 11 }, k = { 10, 9 }, solve = function(level, es, o, S)
        local k = placed(es, 'crusher', o + 10, 9)
        S.must(shove(level, es, placed(es, 'box', o + 6, 11), o + 14, true), 'la caja al foso')
        S.route(level, es, o, { { 7, 11 }, { 8, 9 }, { 10, 8 } }, 'subirse al Aplastador')
        S.must(poundTo(level, es, k, 11), 'bajarlo a la fila de la reja')
        S.must(bump(level, es, o + 5, 11), 'el Activador'); step(level, es, 2.5)
        S.must(k.cc == o + 27 and k.cr == 11, 'el Aplastador, en la placa del otro lado')
    end },
}
local function solvePier(level, es, room, arg)
    local S = steps()
    put(level, es, room.o + 3, 11)
    local shut = not openAt(level, es, room.o + room.w, 11)
    room.solve(level, es, room.o, S, arg)
    step(level, es, 1.5)
    local open = openAt(level, es, room.o + room.w, 11)
    put(level, es, room.o + 5, 11)
    S.must(leave(level, es, room.o + room.w + 1, 20, 0.5), 'salir andando')
    return shut and open and S.ok, ('falla: %s; salida %s'):format(tostring(S.why or 'nada'), open and 'abierta' or 'cerrada')
end
for i, room in ipairs(MUELLE) do
    case('muelle_' .. i, function()
        for _, col in ipairs(i == 3 and { 10, 11, 12 } or { 0 }) do
            local level, es = testLevel('muelle_aplastador')
            put(level, es, room.o + 3, 11)
            if col == 0 or col == 11 then shot(level, es, 'muelle_' .. i .. '.png', room.o, room.w) end
            local ok, what = solvePier(level, es, room, col > 0 and col or nil)
            check('muelle_' .. i, ok, (col > 0 and ('columna %d: '):format(col) or '') .. what)
        end
    end)
end
-- Lanzarlo antes de tiempo no abre; en la 2 basta con seguir, en las otras el reinicio
case('directo_muelle', function()
    for i = 2, 4 do
        local room = MUELLE[i]
        local level, es = testLevel('muelle_aplastador')
        put(level, es, room.o + 3, 11)
        bump(level, es, room.o + 5, 11); step(level, es, 2.5)
        local shut = not openAt(level, es, room.o + room.w, 11)
        if i > 2 then Rooms.reset(level, level.rooms[i], es, level.players); step(level, es, 0.5) end
        local ok, what = solvePier(level, es, room)
        check('directo_muelle', shut and ok, ('sala %d: sin preparar no se abre=%s; luego, %s'):format(i, tostring(shut), what))
    end
end)
-- Los ATAJOS: nadie hace a la vez de peso y de quien sale, y el Aplastador no sirve de peso de la reja
case('peso_muelle', function()
    for _, m in ipairs({ { 1, 14, 11, 20 }, { 2, 10, 11, 18 }, { 3, 17, 12, 24 }, { 4, 14, 12, 19 }, { 4, 27, 11, 34 } }) do
        local room, got, tries = MUELLE[m[1]], 0, 0
        for _, every in ipairs({ 0, 0.3, 0.6 }) do for _, back in ipairs({ 0, 20 }) do
            local level, es = testLevel('muelle_aplastador')
            put(level, es, room.o + m[2], m[3]); level.players[1].x = level.players[1].x + back
            step(level, es, 2.5)
            tries = tries + 1
            if leave(level, es, room.o + m[4], 4, every > 0 and every or nil) then got = got + 1 end
        end end
        check('peso_muelle', got == 0, ('sala %d, el jugador en la placa %d: sale %d de %d'):format(m[1], m[2], got, tries))
    end
    local level, es = testLevel('muelle_aplastador')
    local k = placed(es, 'crusher', 34, 10)
    for _, side in ipairs({ -1, 1 }) do
        put(level, es, 34 + side, 11); stub.state[side < 0 and 'right' or 'left'] = true; step(level, es, 1.5); clearInput()
    end
    put(level, es, 34, 9); pound(level, es)
    check('peso_muelle', k.cc == 34 and k.cr == 10, 'sala 2: el del poste no se mueve ' .. where(k))
    for _, m in ipairs({ { 3, 6, 11, 17, 12 }, { 4, 10, 9, 14, 12 } }) do
        local o = MUELLE[m[1]].o
        local l2, e2 = testLevel('muelle_aplastador')
        local c = placed(e2, 'crusher', o + m[2], m[3])
        if m[1] == 4 then poundTo(l2, e2, c, 11) end
        put(l2, e2, o + m[2] - 1, 11); stub.state.right = true
        local pressed, over = false, false
        step(l2, e2, 14, function() if c.cc == o + m[4] and c.state == 'rest' and level.players[1] then over = true; pressed = pressed or l2:sourceOn(o + m[4], m[5]) and math.abs(l2.players[1].x - cx(o + m[4])) > T end; return c.cc > o + m[4] end)
        clearInput()
        check('peso_muelle', over and not pressed, ('sala %d: empujado sobre el foso (llega=%s), la placa ni se entera'):format(m[1], tostring(over)))
    end
end)
-- El agua de la sala 4: de cualquier punto se sale por los dos lados, a cualquier ritmo de brazada
case('orilla_muelle', function()
    local o, bad, n = MUELLE[4].o, {}, 0
    for _, fps in ipairs({ 60, 20 }) do for _, every in ipairs({ 0.3, 0.5, 0.7, 1, 1.4 }) do for _, col in ipairs({ 20, 22, 24 }) do for _, dir in ipairs({ 1, -1 }) do
        local level, es = testLevel('muelle_aplastador')
        local gate = placed(es, 'door', o + 19, 11)                          -- (abierta, como con la caja en su placa)
        gate:setOpen(true); gate.updateCustom = function() return true end
        local pa = level.players[1] or player(level, cx(o + col), 11 * T)
        pa.x, slow = cx(o + col), 1 / fps
        step(level, es, 1.5)
        local t = 0
        stub.state[dir > 0 and 'right' or 'left'] = true
        local out = step(level, es, 9, function()
            t = t + slow; stub.state.jump_pressed = false
            if t >= every then t = 0; stub.state.jump, stub.state.jump_pressed = true, true elseif t > 0.2 then stub.state.jump = false end
            return pa.onGround and (dir > 0 and pa.x > (o + 24) * T + 10 or dir < 0 and pa.x < (o + 19) * T - 10)
        end)
        clearInput(); slow, n = nil, n + 1
        if not out then bad[#bad + 1] = ('%d fps, cada %.1f s, col %d, %s'):format(fps, every, col, dir > 0 and 'derecha' or 'izquierda') end
    end end end end
    check('orilla_muelle', #bad == 0, ('%d salidas del agua, %d fallan %s'):format(n, #bad, table.concat(bad, '; ', 1, math.min(3, #bad))))
end)
-- La reja de la 4, desde su placa y SIN la caja, con saltos agachados al azar (la revisión de la 0.6.69: con la reja a 3 columnas,
-- agachado se colaba bajo la hoja y se quedaba encerrado al otro lado)
case('agachado_muelle', function()
    local R = love.math.newRandomGenerator(7)
    local o, p, g = MUELLE[4].o, MUELLE[4].pit, 19
    for _, fps in ipairs({ 60, 30, 20 }) do
        local got, N, best = 0, 700, 0
        local level, es = testLevel('muelle_aplastador')
        local door = placed(es, 'door', o + g, 11)
        for _ = 1, N do
            put(level, es, o + p, 12)
            local pa = level.players[1]
            pa.hp, pa.x = 3, pa.x + R:random(-20, 20)
            step(level, es, 5, function() return door.state == 'open' end)
            slow = 1 / fps
            local h1, j2, c0, c1 = 0.03 + R:random() * 0.35, 0.15 + R:random() * 0.7, R:random() * 0.9, 0.05 + R:random() * 1.2
            if R:random() < 0.5 then
                stub.state.crouch, stub.state.crouch_pressed = true, true
                step(level, es, 0.1); stub.state.crouch_pressed = false
                c0 = 0; if R:random() < 0.5 then c1 = 9 end
            end
            local t, second = 0, false
            stub.state.right, stub.state.run, stub.state.jump, stub.state.jump_pressed = true, true, true, true
            local out = step(level, es, 2.5, function()
                t = t + slow
                stub.state.jump, stub.state.jump_pressed = t < h1 or t >= j2, t >= j2 and (not second or pa.onGround and pa.crouching)
                second = second or t >= j2
                local cr = t >= c0 and t < c0 + c1
                stub.state.crouch_pressed = cr and not stub.state.crouch; stub.state.crouch = cr
                best = math.max(best, pa.x)
                return pa.x > (o + g) * T + 12
            end)
            clearInput(); slow = nil
            if out then got = got + 1 end
        end
        check('agachado_muelle', got == 0, ('%d fps: %d de %d se cuelan bajo la reja; lo más lejos, columna %.1f'):format(fps, got, N, best / T + 1 - o))
    end
end)
case('seguido_muelle', function()
    local level, es = testLevel('muelle_aplastador')
    for i, room in ipairs(MUELLE) do
        local ok, what = solvePier(level, es, room)
        check('seguido_muelle', ok, ('sala %d, tras las anteriores: %s'):format(i, what))
    end
end)
-- (gira la flecha de la columna `c` cuando el Gummy ya pisó la placa `p`: anda entre las dos, sin prisa)
local function turnLater(level, es, o, S, c, p)
    put(level, es, o + c, 11)
    S.must(step(level, es, 20, function() return level:sourceOn(o + p, 7) end), 'el Gummy pisa la placa')
    S.must(bump(level, es, o + c, 11), 'girarla otra vez')
end
local RUMBO = {
    { o = 0, w = 23, g = 8, r = 9, goal = { 3, 7 }, solve = function(level, es, o, S)
        S.must(bump(level, es, o + 15, 11), 'la flecha'); S.must(bump(level, es, o + 9, 11), 'soltarlo')
    end },
    { o = 23, w = 29, g = 9, r = 10, goal = { 3, 7 }, solve = function(level, es, o, S)
        S.must(bump(level, es, o + 10, 11), 'soltarlo'); turnLater(level, es, o, S, 16, 22)
    end },
    { o = 52, w = 22, r = 5, goal = { 4, 11 }, solve = function(level, es, o, S)
        S.must(bump(level, es, o + 8, 11), 'el Bloque sorpresa'); S.must(bump(level, es, o + 16, 11), 'la flecha'); S.must(bump(level, es, o + 5, 11), 'soltarlo')
    end },
    { o = 74, w = 27, r = 5, goal = { 4, 11 }, solve = function(level, es, o, S)
        S.must(bump(level, es, o + 8, 11), 'el Bloque sorpresa'); S.must(bump(level, es, o + 14, 11), 'la flecha')
        S.must(bump(level, es, o + 5, 11), 'soltarlo'); turnLater(level, es, o, S, 14, 20)
    end },
}
for i, room in ipairs(RUMBO) do
    case('rumbo_' .. i, function()
        local level, es = testLevel('rumbo_gummy')
        put(level, es, room.o + 3, 11)
        shot(level, es, 'rumbo_' .. i .. '.png', room.o, room.w)
        local ok, _, _, _, what = runLine(level, es, room)
        put(level, es, room.o + 7, 11)
        check('rumbo_' .. i, ok and leave(level, es, room.o + room.w + 1, 12, 0.5), what)
    end)
end
-- Soltarlo sin preparar nada: explota, no se pierde nada, y se resuelve sin reiniciar
case('directo_rumbo', function()
    for i, room in ipairs(RUMBO) do
        local level, es = testLevel('rumbo_gummy')
        put(level, es, room.o + 3, 11)
        bump(level, es, room.o + room.r, 11)
        local sol = { gummy = { room.o + (room.g or 3), room.gr or 7 }, goal = { room.o + room.goal[1], room.goal[2] }, door = room.o + room.w }
        if i == 2 then                                                       -- (la 2 no explota: va y viene hasta que se gira la flecha)
            local boom = step(level, es, 25, function() return placed(es, 'trailgummy', sol.gummy[1], 7).state ~= 'walk' end)
            local S = steps(); turnLater(level, es, room.o, S, 16, 22)
            local last, done, open = runTrail(level, es, sol)
            check('directo_rumbo', not boom and S.ok and last == 'home' and done and open, 'sala 2: 25 s yendo y viniendo, sin prisa, y llega')
        else
            local last, done, open, w = runTrail(level, es, sol)
            local ok, _, _, _, what = runLine(level, es, room)
            check('directo_rumbo', last == 'boom' and not done and not open and ok, ('sala %d: sin preparar, %s; luego, %s'):format(i, w, what))
        end
    end
end)
case('seguido_rumbo', function()
    local level, es = testLevel('rumbo_gummy')
    for i, room in ipairs(RUMBO) do
        local ok, _, _, _, what = runLine(level, es, room)
        check('seguido_rumbo', ok, ('sala %d, tras las anteriores: %s'):format(i, what))
    end
end)
case('lento_costa', function()
    slow = 1 / 20
    local ok, err = pcall(function() for i = 1, 4 do cases['muelle_' .. i](); cases['rumbo_' .. i]() end end)
    slow = nil
    check('lento_costa', ok, 'los de la Costa, a 20 FPS' .. (ok and '' or ': ' .. tostring(err)))
end)

-- Las cinco salas SEGUIDAS, en el mismo nivel, como las juega una persona: lo que se pulsa en una no toca a las siguientes
case('seguido_prensa', function()
    local level, es = testLevel('prensa_abandonada')
    for i, room in ipairs(PRENSA) do
        local ok, what = solveIt(level, es, room)
        check('seguido_prensa', ok, ('sala %d, tras las anteriores: %s'):format(i, what))
    end
end)
case('seguido_linea', function()
    local level, es = testLevel('linea_de_montaje')
    for i, room in ipairs(LINEA) do
        local ok, _, _, _, what = runLine(level, es, room)
        check('seguido_linea', ok, ('sala %d, tras las anteriores: %s'):format(i, what))
    end
end)
-- En los niveles con salas, nada obedece a la fuente de OTRA sala (sin `id`, un mecanismo obedece a la 1)
case('enlaces', function()
    local bad, n = {}, 0
    for _, f in ipairs(love.filesystem.getDirectoryItems('assets/levels')) do
        -- (sin las copias temporales de run.sh: con la batería en paralelo aparecen y desaparecen)
        local d = f:match('%.json$') and not f:match('^zz_tmp_') and json.decode(love.filesystem.read('assets/levels/' .. f)) or {}
        local function roomAt(c, r)
            for _, m in ipairs(d.rooms or {}) do if c >= m.col and c < m.col + m.w and r >= m.row and r < m.row + m.h then return m.id end end
        end
        if d.rooms and #d.rooms > 0 then
            n = n + 1
            for _, e in ipairs(d.entities) do
                local made = Entities.create({ type = e.type, col = e.col, row = e.row, props = e.props or {} })
                local def = made and made.def
                if def and def.activatable then
                    for _, l in ipairs(d.links or {}) do
                        if l.to == ((e.props or {}).id or 1) and roomAt(l.col, l.row) ~= roomAt(e.col, e.row) then
                            bad[#bad + 1] = ('%s: %s en %d,%d'):format(f, e.type, e.col, e.row)
                        end
                    end
                end
            end
        end
    end
    check('enlaces', n >= 4 and #bad == 0, ('%d niveles con salas; obedecen a otra sala: %s'):format(n, #bad == 0 and 'nada' or table.concat(bad, ' · ')))
end)



-- ── LO DE LA JUNGLA (docs/design/puzzle-rooms-jungle.md): el Aplastador lanzado golpea Activadores, el Bloque lanzador y la Reja ──────────
local function tileIs(level, c, r, name) return level:getDef(c, r).name == name end
case('golpea', function()
    for _, dt in ipairs({ 1 / 60, 1 / 20 }) do
        -- lanzado contra él, por los cuatro lados; el (3,3) lo lanza
        for _, d in ipairs({ { 'right', 16, 10 }, { 'left', 4, 10 }, { 'up', 10, 4 }, { 'down', 10, 16 } }) do
            local level, es = room(20, 20, { crusher(10, 10, d[1], 1) }, withSwitches({ { d[2], d[3], SW_OFF } }), LINKS)
            step(level, es, 0.5, nil, dt); fire(level); step(level, es, 1.5, nil, dt)
            check('golpea', tileIs(level, d[2], d[3], 'switch_on') and es[1].state == 'rest' and math.abs(es[1].cc - d[2]) + math.abs(es[1].cr - d[3]) == 1,
                  ('%s a %d FPS: lo enciende y para delante %s'):format(d[1], 1 / dt + 0.5, where(es[1])))
        end
        -- el suyo propio: lo golpea UNA vez y no vuelve a salir
        local level, es = room(20, 12, { crusher(8, 8, 'right', 1) }, { { 16, 8, SW_OFF } }, { { col = 16, row = 8, to = 1 } })
        local n = 0
        step(level, es, 0.5, nil, dt); es[1].state, es[1].deadTimer = 'angry', 0
        local was = false
        step(level, es, 4, function() local on = tileIs(level, 16, 8, 'switch_on'); if on ~= was then n, was = n + 1, on end end, dt)
        check('golpea', n == 1 and es[1].state == 'rest' and es[1].cc == 15, ('el suyo: %d golpe(s), y se queda quieto %s'):format(n, where(es[1])))
        -- pegado a él, sin sitio para coger carrera: no lo golpea
        local l2, e2 = room(20, 12, { crusher(8, 8, 'right', 1) }, withSwitches({ { 9, 8, SW_OFF } }), LINKS)
        step(l2, e2, 0.5, nil, dt); fire(l2); step(l2, e2, 1.5, nil, dt)
        check('golpea', tileIs(l2, 9, 8, 'switch_off'), 'sin moverse ni una casilla, nada')
        -- dos, cada uno contra el Activador del otro: se paran
        local l3, e3 = room(24, 12, { crusher(8, 8, 'right', 1), crusher(16, 5, 'left', 2) }, { { 14, 8, SW_OFF }, { 6, 5, SW_OFF }, { 3, 3, SW_OFF } },
                            { { col = 3, row = 3, to = 1 }, { col = 14, row = 8, to = 2 }, { col = 6, row = 5, to = 1 } })
        local flips, a, b = 0, false, false
        step(l3, e3, 0.5, nil, dt); fire(l3)
        step(l3, e3, 8, function()
            local x, y = tileIs(l3, 14, 8, 'switch_on'), tileIs(l3, 6, 5, 'switch_on')
            if x ~= a then flips, a = flips + 1, x end; if y ~= b then flips, b = flips + 1, y end
        end, dt)
        check('golpea', flips == 2 and e3[1].state == 'rest' and e3[2].state == 'rest', ('uno contra el Activador del otro: %d golpes y se paran'):format(flips))
    end
    -- empujado y bajado contra él: nada
    local level, es = room(20, 12, { crusher(10, 11, 'right', 1) }, withSwitches({ { 13, 11, SW_OFF } }), LINKS)
    player(level, cx(9) - 10, 11 * T)
    stub.state.right = true; step(level, es, 4); clearInput()
    check('golpea', es[1].cc == 12 and tileIs(level, 13, 11, 'switch_off'), 'empujado contra él, nada ' .. where(es[1]))
    local l2, e2 = room(20, 12, { crusher(10, 6, 'right', 1) }, withSwitches({ { 10, 9, SW_OFF } }), LINKS)
    player(l2, cx(10), 5 * T)
    for _ = 1, 3 do pound(l2, e2) end
    check('golpea', e2[1].cr == 8 and tileIs(l2, 10, 9, 'switch_off'), 'bajado a golpes sobre él, nada ' .. where(e2[1]))
    -- el de la sala de al lado no es suyo
    local rooms = { { id = 1, col = 2, row = 2, w = 10, h = 10, entry = { 3, 11 } }, { id = 2, col = 12, row = 2, w = 10, h = 10, entry = { 13, 11 } } }
    local l3, e3 = room(22, 12, { crusher(7, 8, 'right', 1) }, withSwitches({ { 12, 8, SW_OFF } }), LINKS, rooms)
    step(l3, e3, 0.5); fire(l3); step(l3, e3, 1.5)
    check('golpea', e3[1].cc == 11 and tileIs(l3, 12, 8, 'switch_off'), 'el de la otra sala, ni tocarlo ' .. where(e3[1]))
end)
local function launcher(col, row, id, power) return { type = 'launcher', col = col, row = row, props = { id = id, power = power } } end
case('lanzador', function()
    for _, fps in ipairs({ 60, 30, 20 }) do for _, how in ipairs({ 'de pie', 'agachado', 'andando' }) do
        local level, es = room(20, 24, { launcher(10, 24, 1) }, withSwitches(), LINKS)
        local dt = 1 / fps
        local pa = player(level, cx(how == 'andando' and 9 or 10) + (how == 'andando' and 10 or 0), 23 * T)
        step(level, es, 0.5, nil, dt)
        if how == 'agachado' then stub.state.crouch, stub.state.crouch_pressed = true, true; step(level, es, 0.1, nil, dt); stub.state.crouch_pressed = false end
        if how == 'andando' then stub.state.right = true; step(level, es, 1, function() return pa.standBody == es[1] and pa.x > cx(10) - 20 end, dt) end
        local on = pa.standBody == es[1]
        fire(level)
        local top, shots, vy0 = 1e9, 0, 0
        step(level, es, 5, function()
            if pa.vy < -900 and vy0 >= -900 then shots = shots + 1; clearInput() end
            vy0, top = pa.vy, math.min(top, pa.y)
        end, dt)
        local high = (23 * T - 60 - top) / T
        check('lanzador', on and shots == 1 and high > 9.3 and high < 11.5 and pa.hp == 3, ('%s a %d FPS: sale %d vez, %.1f casillas, vida %d'):format(how, fps, shots, high, pa.hp))
    end end
    -- le quedan los dos saltos
    local level, es = room(20, 30, { launcher(10, 30, 1) }, withSwitches(), LINKS)
    local pa = player(level, cx(10), 29 * T)
    step(level, es, 0.5); fire(level); step(level, es, 0.8)
    local ups = 0
    for _ = 1, 3 do
        local v = pa.vy
        stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, 1 / 60); clearInput(); if pa.vy < v - 100 then ups = ups + 1 end
        step(level, es, 0.25)
    end
    check('lanzador', ups == 2, ('en el aire le quedan %d saltos'):format(ups))
    -- el que llega tarde no sale; el que vuelve a pulsarse, sí; y a dos encima, a los dos
    local l2, e2 = room(20, 20, { launcher(10, 20, 1), launcher(11, 20, 1) }, withSwitches(), LINKS)
    local p1 = player(l2, cx(7), 19 * T)
    step(l2, e2, 0.5); fire(l2); step(l2, e2, 0.3)
    local alone = played.launcherFire == nil or played.launcherFire >= 1
    p1.x = cx(10); local fly = false
    step(l2, e2, 1.5, function() fly = fly or p1.vy < -500 end)
    check('lanzador', alone and not fly, 'sin nadie encima dispara al aire, y el que llega después no sale')
    local p2 = player(l2, cx(11) + 10, 19 * T); p1.x = cx(10) - 10
    step(l2, e2, 0.4); fire(l2)
    local a, b = false, false
    step(l2, e2, 1, function() a, b = a or p1.vy < -900, b or p2.vy < -900 end)
    check('lanzador', a and b, 'pulsado otra vez, con dos jugadores: salen los dos')
    -- una caja encima no sale; y es un suelo: no se atraviesa ni se hunde
    local l3, e3 = room(20, 12, { launcher(10, 12, 1), { type = 'smallbox', col = 10, row = 11, props = {} } }, withSwitches(), LINKS)
    step(l3, e3, 0.8); local y0 = e3[2].y; fire(l3); step(l3, e3, 1)
    check('lanzador', math.abs(e3[2].y - y0) < 2 and e3[2].alive, 'una caja se queda donde estaba')
end)
local function grate(col, row, height) return { type = 'grate', col = col, row = row, props = { height = height } } end
case('reja', function()
    for _, dt in ipairs({ 1 / 60, 1 / 20 }) do
        local far, near = 0, 1e9
        for _, how in ipairs({ 'anda', 'corre', 'salta', 'agachado' }) do for _, way in ipairs({ 1, -1 }) do
            local level, es = room(20, 8, { grate(10, 7, 6) })
            local pa = player(level, cx(10 - way * 5), 7 * T)
            stub.state[way > 0 and 'right' or 'left'], stub.state.run = true, how ~= 'anda'
            local t = 0
            step(level, es, 3, function()
                t = t + dt; stub.state.jump_pressed = false
                if (how == 'salta' or how == 'agachado') and t > 0.5 then t = 0; stub.state.jump, stub.state.jump_pressed = true, true end
                if how == 'agachado' then stub.state.crouch_pressed = not stub.state.crouch; stub.state.crouch = true end
                if way > 0 then far = math.max(far, pa.x) else near = math.min(near, pa.x) end
            end, dt)
        end end
        check('reja', far < 9 * T and near > 10 * T, ('a %d FPS el jugador no pasa: llega a %.2f y a %.2f (la reja, 9-10)'):format(1 / dt + 0.5, far / T, near / T))
        -- el Gummy del camino, un Aplastador embistiendo, una caja lanzada y un enemigo que anda
        local level, es = room(20, 8, { trail(5, 7, 'right', 1), grate(10, 7, 3), burrow(16, 7) }, withSwitches(), LINKS)
        player(level, cx(4), 7 * T); step(level, es, 1.5, nil, dt); fire(level)
        step(level, es, 9, function() return es[1].state == 'home' or es[1].state == 'boom' end, dt)
        check('reja', es[1].state == 'home', 'el Gummy del camino, sí: ' .. at(es[1]))
        local l2, e2 = room(20, 8, { crusher(5, 7, 'right', 1), grate(10, 7, 3) }, withSwitches(), LINKS)
        step(l2, e2, 0.5, nil, dt); fire(l2); step(l2, e2, 2, nil, dt)
        check('reja', e2[1].cc == 19 and e2[2].alive, 'un Aplastador lanzado, sí: ' .. where(e2[1]))
        local l3, e3 = room(20, 8, { { type = 'gummy', col = 6, row = 7, props = { facing = 'right', patrol = { left = 3, right = 17 } } }, grate(10, 7, 3) })
        local x1 = 0
        step(l3, e3, 14, function() x1 = math.max(x1, e3[1].x); return x1 > 13 * T end, dt)
        check('reja', x1 > 13 * T, ('un Gummy de los de siempre, sí: llega a %.1f'):format(x1 / T))
    end
    -- los que se agarran a las paredes: tampoco se suben por los barrotes
    for _, typ in ipairs({ 'crabby', 'crabbytramp', 'crabby_jungle' }) do
        local best, top = 0, 1e9
        local level, es = room(20, 12, { { type = typ, col = 6, row = 11, props = { facing = 'right', wallWalk = true } }, grate(10, 11, 4) })
        local e = es[1]
        step(level, es, 90, function() best, top = math.max(best, e.x), math.min(top, e.y); return best > 10.6 * T end)          -- (la reja, 9-10; se paran al azar: con 20 s, a veces no les daba tiempo)
        check('reja', best > 10.6 * T and top > 9.5 * T, ('%s con wallWalk la cruza andando: llega a %.1f, sube hasta la fila %.1f'):format(typ, best / T, top / T + 1))
    end
    -- empujado: pasa él y no quien lo empuja
    local level, es = room(20, 8, { crusher(8, 7, 'right', 1), grate(10, 7, 3) })
    local pa = player(level, cx(7), 7 * T)
    stub.state.right = true; step(level, es, 4); clearInput()
    check('reja', es[1].cc == 11 and pa.x < 9 * T, 'empujado la cruza hasta donde alcanza quien lo empuja, que se queda fuera ' .. where(es[1]))
    -- una caja pequeña, lanzada a través
    local l2, e2 = room(24, 8, { { type = 'smallbox', col = 7, row = 7, props = {} }, grate(10, 7, 3) })
    local p2 = player(l2, cx(6), 7 * T)
    step(l2, e2, 0.3)
    stub.state.right = true; step(l2, e2, 0.25); clearInput()
    stub.state.grab_pressed, stub.state.grab = true, true; step(l2, e2, 0.05); clearInput(); step(l2, e2, 0.3)
    local held = e2[1].state == 'carried'
    stub.state.right = true; step(l2, e2, 0.4); stub.state.grab_pressed, stub.state.grab = true, true; step(l2, e2, 0.05); clearInput(); step(l2, e2, 1.5)
    check('reja', held and (e2[1].x > 10 * T or not e2[1].alive) and p2.x < 9 * T, ('una caja pequeña, lanzada, la cruza: cogida=%s, x %.1f'):format(tostring(held), e2[1].x / T))
end)

-- ── LOS NIVELES DE LA JUNGLA ────────────────────────────────────────────────────────────────────────────────────────────────────────
local D = 9                                                             -- (las salas 1-3 de las Ruinas, nueve filas más abajo)
-- Cabezazo al Activador (sw, fila) y, sin esperar, al lanzador de la columna `at`; al salir disparado, hacia `way` hasta pisar por encima de la fila `up`
local function ride(level, es, o, sw, at, up, way, run)
    local ok = put(level, es, o + sw[1], sw[2])
    local pa, t, r = level.players[1], 0, {}
    local side = at > sw[1] and 1 or -1
    local was = level:sourceOn(o + sw[1], sw[3])
    stub.state.jump, stub.state.jump_pressed = true, true
    step(level, es, 8, function()
        t = t + (slow or DT); stub.state.jump_pressed = false
        if not r.hit and level:sourceOn(o + sw[1], sw[3]) ~= was then r.hit = t; stub.state.jump = false end
        if r.hit and not r.on then
            stub.state.run = run == true
            stub.state[side > 0 and 'right' or 'left'] = true
            if pa.onGround and (pa.x - cx(o + at)) * side > -10 then r.on = t; clearInput() end
        end
        if not r.fired and pa.vy < -900 then r.fired = t end
        if r.fired and pa.y < up * T then stub.state[way] = true end
        if r.fired and pa.onGround and pa.y < up * T then r.land = t; return true end
    end)
    clearInput()
    r.ok = ok and r.land ~= nil and pa.hp == 3
    r.say = ('en el lanzador +%.2f s, sale +%.2f, arriba=%s'):format((r.on or 99) - (r.hit or 0), (r.fired or 99) - (r.hit or 0), tostring(r.land ~= nil))
    return r
end
local RUINAS = {
    { o = 0, w = 22, dy = D, sw = { 5, 11 }, solve = function(level, es, o, S)
        S.must(poundTo(level, es, placed(es, 'crusher', o + 8, D + 9), D + 11), 'bajarlo dos veces')
        S.must(bump(level, es, o + 5, D + 11), 'el Activador'); step(level, es, 2.5)
        S.must(openAt(level, es, o + 22, D + 11), 'la puerta')
        put(level, es, o + 18, D + 11)
    end },
    { o = 22, w = 26, dy = D, sw = { 5, 11 }, solve = function(level, es, o, S, how)
        local k = placed(es, 'crusher', o + 12, D + 9)
        S.must(pushTo(level, es, k, o + 11, D + 9, o + 17), 'empujarlo sobre la grieta')
        if how == 'sube' then put(level, es, o + 17, D + 11); headbutt(level, es); step(level, es, 0.5); S.must(k.cr == D + 8, 'subirlo')
        else S.must(poundTo(level, es, k, D + 10), 'bajarlo') end
        S.must(bump(level, es, o + 5, D + 11), 'el Activador'); step(level, es, 3)
        S.must(placed(es, 'crackwall', o + 16, D + 12).state == 'broken', 'romper el suelo')
        put(level, es, o + 14, D + 11)
    end },
    { o = 48, w = 28, dy = D, sw = { 19, 15 }, solve = function(level, es, o, S, run)
        local k = placed(es, 'crusher', o + 16, D + 13)
        bump(level, es, o + 16, D + 15); bump(level, es, o + 16, D + 15); step(level, es, 0.4)
        S.must(k.cr == D + 11, 'subirlo dos veces')
        local r = ride(level, es, o, { 19, D + 15, D + 13 }, 21, D + 6, 'right', run)
        S.must(r.ok, r.say); S.say = r.say
    end },
    { o = 76, w = 30, dy = 0, sw = { 21, 15 }, solve = function(level, es, o, S, run)
        local a, b = placed(es, 'crusher', o + 11, 13), placed(es, 'crusher', o + 25, 13)
        bump(level, es, o + 25, 15); bump(level, es, o + 25, 15); step(level, es, 0.4)
        S.must(b.cr == 11, 'subir el segundo'); S.must(pushTo(level, es, a, o + 10, 13, o + 18), 'el primero, bajo la grieta')
        local r = ride(level, es, o, { 21, 15, 13 }, 18, 7, 'right', run)
        S.must(r.ok, r.say); S.say = r.say
    end },
}
local function solveRuin(level, es, room, arg)
    local S = steps()
    put(level, es, room.o + 3, room.dy + (room.dy == 0 and 15 or room.o == 48 and 15 or 11))
    room.solve(level, es, room.o, S, arg)
    S.must(leave(level, es, room.o + room.w + 1, 12), 'salir andando')
    return S.ok, ('falla: %s %s'):format(tostring(S.why or 'nada'), S.say or '')
end
for i, room in ipairs(RUINAS) do
    case('ruinas_' .. i, function()
        for k, arg in ipairs(i == 2 and { 'baja', 'sube' } or i > 2 and { false, true } or { false }) do
            local level, es = testLevel('ruinas_aplastador')
            put(level, es, room.o + 3, room.dy + (i > 2 and 15 or 11))
            if k == 1 then shot(level, es, 'ruinas_' .. i .. '.png', room.o, room.w) end
            local ok, what = solveRuin(level, es, room, arg)
            check('ruinas_' .. i, ok, tostring(arg) .. ': ' .. what)
        end
    end)
end
-- El Aplastador de la 3 no vale de peldaño: hasta dónde lo suben los cabezazos (level_solve mira, con él ahí, que no se llegue arriba)
case('peldano_ruinas', function()
    local o, level, es = 48, testLevel('ruinas_aplastador')
    put(level, es, o + 13, D + 15)
    local k = placed(es, 'crusher', o + 16, D + 13)
    for _ = 1, 14 do                                            -- (el doble salto entero, debajo)
        put(level, es, o + 16, D + 15); local was = k.cr
        for _ = 1, 2 do
            stub.state.jump, stub.state.jump_pressed = true, true
            step(level, es, DT); stub.state.jump_pressed = false
            step(level, es, 0.35); stub.state.jump = false; step(level, es, DT)
        end
        step(level, es, 1.2)
        if k.cr == was then break end
    end
    check('peldano_ruinas', k.cc == o + 16 and k.cr >= D + 9, ('a cabezazos llega a la fila %d de la sala (la salida, en la 6)'):format(k.cr - D))
end)
-- La revisión de la 0.6.70: colocados para CRUZARSE, el primero paraba en seco al segundo junto al hueco del techo y servía de peldaño (sin lanzador).
-- El segundo tiene que seguir y golpear su Activador
case('cruce_ruinas', function()
    for _, dt in ipairs({ 1 / 60, 1 / 20 }) do for _, at in ipairs({ { 95, 100 }, { 94, 99 }, { 93, 98 }, { 95, 99 }, { 94, 100 } }) do for row = 14, 15 do
        local level, es = testLevel('ruinas_aplastador')
        put(level, es, 97, 15); step(level, es, 0.3)
        local a, b = placed(es, 'crusher', 87, 13), placed(es, 'crusher', 101, 13)
        for _, k in ipairs({ { a, at[1], row }, { b, at[2], 11 } }) do k[1].cc, k[1].cr, k[1].x, k[1].y = k[2], k[3], cx(k[2]), cx(k[3]) end
        step(level, es, 0.1); level:hitTile(97, 13, 'head'); step(level, es, 3, nil, dt)
        check('cruce_ruinas', level:sourceOn(78, 11) and b.cc == 79 and not a.alive,
              ('a %d FPS, el primero en (%d,%d) y el segundo en (%d,11): acaba %s, su Activador=%s, el techo abierto=%s'):format(1 / dt + 0.5, at[1], row, at[2], where(b), tostring(level:sourceOn(78, 11)), tostring(not a.alive)))
    end end end
end)
-- Darle al Activador sin preparar nada no abre; el reinicio lo arregla
case('directo_ruinas', function()
    for i, room in ipairs(RUINAS) do
        local level, es = testLevel('ruinas_aplastador')
        put(level, es, room.o + 3, room.dy + (i > 2 and 15 or 11))
        local shut
        if i <= 2 then
            bump(level, es, room.o + 5, D + 11); step(level, es, 2.5)
            shut = i == 1 and not openAt(level, es, room.o + 22, D + 11) or i == 2 and placed(es, 'crackwall', room.o + 16, D + 12).state ~= 'broken'
        else
            shut = not ride(level, es, room.o, { room.sw[1], room.dy + 15, room.dy + 13 }, i == 3 and 21 or 18, room.dy + 7, 'right', true).ok
        end
        Rooms.reset(level, level.rooms[i], es, level.players); step(level, es, 0.5)
        local ok, what = solveRuin(level, es, room)
        check('directo_ruinas', shut and ok, ('sala %d: sin preparar no se sale=%s; reiniciada, %s'):format(i, tostring(shut), what))
    end
end)
case('seguido_ruinas', function()
    local level, es = testLevel('ruinas_aplastador')
    for i, room in ipairs(RUINAS) do
        local ok, what = solveRuin(level, es, room)
        check('seguido_ruinas', ok, ('sala %d, tras las anteriores: %s'):format(i, what))
    end
end)

-- EL SAFARI: `g` = dónde espera el Gummy (columna, fila)
local function gone(level, es, x, secs) return step(level, es, secs or 14, function() return x.state == 'home' or x.state == 'boom' end) end
-- Andando o corriendo hasta la columna `c` (desde donde esté)
local function go(level, es, c, run, secs)
    local pa = level.players[1]
    local d = cx(c) > pa.x and 1 or -1
    stub.state[d > 0 and 'right' or 'left'], stub.state.run = true, run == true
    local ok = step(level, es, secs or 8, function() return (pa.x - cx(c)) * d >= -4 end)
    clearInput()
    return ok == true
end
local SAFARI = {
    { o = 0, w = 24, g = { 3, 7 }, solve = function(level, es, o, S)
        local g = placed(es, 'trailgummy', o + 3, 7)
        S.must(bump(level, es, o + 14, 11), 'esconder los primeros'); S.must(bump(level, es, o + 5, 11), 'soltarlo')
        put(level, es, o + 14, 11)
        S.must(step(level, es, 9, function() return g.x > cx(o + 12) end), 'pasa los primeros')
        S.must(bump(level, es, o + 14, 11), 'esconder los segundos'); gone(level, es, g)
    end },
    { o = 24, w = 26, g = { 7, 11 }, solve = function(level, es, o, S)
        local g, door = placed(es, 'trailgummy', o + 7, 11), placed(es, 'door', o + 13, 7)
        S.must(bump(level, es, o + 5, 11), 'soltarlo')
        S.must(step(level, es, 12, function() return door.k >= 1 end), 'su placa abre la puerta de arriba')
        S.route(level, es, o, { { 6, 11 }, { 8, 9 }, { 11, 7 } }, 'subir')
        put(level, es, o + 11, 7)
        S.must(go(level, es, o + 20) and level.players[1].x > (o + 14) * T, 'pasar por arriba'); step(level, es, 0.5)
        S.must(bump(level, es, o + 20, 11), 'girar la flecha'); gone(level, es, g)
    end },
    { o = 50, w = 32, g = { 3, 7 }, solve = function(level, es, o, S, run)
        local g = placed(es, 'trailgummy', o + 3, 7)
        put(level, es, o + 5, 11)
        S.must(bump(level, es, o + 5, 11), 'soltarlo'); step(level, es, 1)
        S.must(go(level, es, o + 25, run), 'correr'); S.must(bump(level, es, o + 25, 11), 'esconder los pinchos'); gone(level, es, g)
    end },
    { o = 82, w = 39, g = { 6, 11 }, solve = function(level, es, o, S, run)
        local g, d1, d2 = placed(es, 'trailgummy', o + 6, 11), placed(es, 'door', o + 12, 7), placed(es, 'door', o + 24, 7)
        S.must(bump(level, es, o + 10, 11), 'esconder los primeros'); S.must(bump(level, es, o + 5, 11), 'soltarlo')
        S.route(level, es, o, { { 6, 11 }, { 8, 9 }, { 10, 7 } }, 'subir')
        put(level, es, o + 10, 7)
        S.must(step(level, es, 20, function() return d1.k >= 1 end), 'la primera puerta')
        S.must(go(level, es, o + 20), 'pasar'); step(level, es, 0.4)
        S.must(bump(level, es, o + 20, 11), 'girar la flecha')
        put(level, es, o + 22, 7)
        S.must(step(level, es, 12, function() return d2.k >= 1 end), 'la segunda puerta')
        S.must(go(level, es, o + 30, run), 'llegar al último Activador'); S.must(bump(level, es, o + 30, 11), 'esconder los últimos'); S.say = ('le sobran %.1f s'):format((cx(o + 37) - g.x) / 140); gone(level, es, g)
    end },
}
local function solveSafari(level, es, room, arg)
    local S = steps()
    put(level, es, room.o + 3, 11)
    local shut = not openAt(level, es, room.o + room.w, 11)
    room.solve(level, es, room.o, S, arg); step(level, es, 1.5)
    local g, open = nil, openAt(level, es, room.o + room.w, 11)
    for _, e in ipairs(es) do if e.def.name == 'trailgummy' and e.col == room.o + room.g[1] and e.row == room.g[2] then g = e end end
    S.must(leave(level, es, room.o + room.w + 1, 12), 'salir andando')
    return S.ok and shut and open and g.state == 'home', ('falla: %s; el Gummy, %s; salida %s %s'):format(tostring(S.why or 'nada'), g.state, open and 'abierta' or 'cerrada', S.say or '')
end
for i, room in ipairs(SAFARI) do
    case('safari_' .. i, function()
        for k, run in ipairs(i > 2 and { false, true } or { false }) do
            local level, es = testLevel('safari_gummy')
            put(level, es, room.o + 3, 11)
            if k == 1 then shot(level, es, 'safari_' .. i .. '.png', room.o, room.w) end
            local ok, what = solveSafari(level, es, room, run)
            check('safari_' .. i, ok, (run and 'corriendo: ' or 'andando: ') .. what)
        end
    end)
end
-- Soltarlo sin preparar nada: no se pierde nada, y se resuelve sin reiniciar
case('directo_safari', function()
    for i, room in ipairs(SAFARI) do
        local level, es = testLevel('safari_gummy')
        put(level, es, room.o + 3, 11)
        local g = placed(es, 'trailgummy', room.o + room.g[1], room.g[2])
        bump(level, es, room.o + 5, 11)
        local ended = gone(level, es, g, i == 2 and 20 or 14)
        local bad = i == 2 and not ended or i ~= 2 and g.state == 'boom'                                   -- (la 2 va y viene: 20 s sin prisa)
        local shut = not openAt(level, es, room.o + room.w, 11)
        if i == 2 then Rooms.reset(level, level.rooms[i], es, level.players) end
        step(level, es, 1.2)
        local ok, what = solveSafari(level, es, room)
        check('directo_safari', bad and shut and ok, ('sala %d: sin preparar no llega=%s; luego, %s'):format(i, tostring(bad and shut), what))
    end
end)
-- La 3 empezando por el final: se cierra el paso de vuelta; y con otro golpe se abre (nadie se queda encerrado)
case('alreves_safari', function()
    local o = SAFARI[3].o
    local level, es = testLevel('safari_gummy')
    put(level, es, o + 24, 11); bump(level, es, o + 25, 11)
    local back = go(level, es, o + 5, true, 6)
    check('alreves_safari', not back and level.players[1].x > (o + 16) * T, ('el Activador del final cierra la vuelta: llega a la columna %.1f'):format(level.players[1].x / T + 1 - o))
    put(level, es, o + 24, 11); bump(level, es, o + 25, 11)
    check('alreves_safari', go(level, es, o + 5, true, 6), 'otro golpe la abre')
end)
case('seguido_safari', function()
    local level, es = testLevel('safari_gummy')
    for i, room in ipairs(SAFARI) do
        local ok, what = solveSafari(level, es, room)
        check('seguido_safari', ok, ('sala %d, tras las anteriores: %s'):format(i, what))
    end
end)
case('lento_jungla', function()
    slow = 1 / 20
    local ok, err = pcall(function() for i = 1, 4 do cases['ruinas_' .. i](); cases['safari_' .. i]() end end)
    slow = nil
    check('lento_jungla', ok, 'los de la Jungla, a 20 FPS' .. (ok and '' or ': ' .. tostring(err)))
end)

case('nivel', function()                                                -- (SHOT=1: el nivel tal como empieza)
    if not SHOT then return end
    local level, es = testLevel()
    put(level, es, 3, 11)
    shot(level, es, 'puzzle_nivel.png')
end)

case('estropeado', function()
    for i, sol in ipairs(SOLUTION) do
        local level, es = testLevel()
        bump(level, es, sol.switch[1], sol.switch[2]); step(level, es, 2)                    -- (lanzado sin preparar nada)
        local bad = solved(es, sol)
        local cr = placed(es, 'crusher', sol.crushers[1][1], sol.crushers[1][2])
        local moved = cr and cr.cc ~= sol.crushers[1][1]
        local rm = level.rooms[i]
        Rooms.reset(level, rm, es, level.players)
        local ok = sol.solve(level, es)
        local done, what = solved(es, sol)
        check('estropeado', moved and not bad and ok and done, ('sala %d: lanzado mal, reiniciada y resuelta: %s'):format(i, what))
    end
end)

-- ── En el juego entero ──────────────────────────────────────────────────────────────────────────────────────────────
-- ── LA FORTALEZA (docs/design/puzzle-rooms-fortress.md): el Bloque esquina ───────────────────────────────────────────
local function corner(col, row, open) return { type = 'corner', col = col, row = row, props = { open = open } } end
local FPS = { 1 / 60, 1 / 20 }
-- Lo lanza (el Activador de (3,3)) y lo deja `secs` s
local function send(level, es, secs, dt)
    step(level, es, 0.5, nil, dt); fire(level); step(level, es, secs or 3, nil, dt)
end

-- ── LOS GEMELOS (docs/design/puzzle-rooms-mountains.md): mueves uno y su hermano hace lo mismo, con izquierda y derecha cambiadas ───────────────
local function twin(col, row, dir, id, n) return { type = 'crusher', col = col, row = row, props = { dir = dir or 'up', id = id or 1, twin = n or 1 } } end
local function cells(a, b) return ('(%d,%d) y (%d,%d)'):format(a.cc, a.cr, b.cc, b.cr) end
local function at4(a, b, c1, r1, c2, r2) return a.cc == c1 and a.cr == r1 and b.cc == c2 and b.cr == r2 and a.state == 'rest' and b.state == 'rest' and centred(a) and centred(b) end
-- El de la izquierda, en (8,8) con suelo a sus dos lados (fila 9) y nada debajo; el otro, lejos, en (22,6). `extra` = más bloques
local function brothers(extra, ents)
    local b = { { 5, 9 }, { 6, 9 }, { 7, 9 }, { 9, 9 }, { 10, 9 }, { 11, 9 } }
    for _, q in ipairs(extra or {}) do b[#b + 1] = q end
    local list = { twin(8, 8), twin(22, 6) }
    for _, e in ipairs(ents or {}) do list[#list + 1] = e end
    return room(30, 14, list, b)
end
local function shoved(level, es, from, way, secs)                          -- (andar contra él desde la columna `from`)
    player(level, cx(from), 8 * T); step(level, es, 0.2)
    stub.state[way] = true; step(level, es, secs or 0.45); clearInput(); step(level, es, 0.4)
end

case('gemelo_mueve', function()
    for _, dt in ipairs(FPS) do slow = dt
        local tag = ('a %d FPS, '):format(1 / dt + 0.5)
        local l1, e1 = brothers(); shoved(l1, e1, 7, 'right')
        check('gemelo_mueve', at4(e1[1], e1[2], 9, 8, 21, 6), tag .. 'a la derecha, él a la izquierda: ' .. cells(e1[1], e1[2]))
        local l2, e2 = brothers(); shoved(l2, e2, 9, 'left')
        check('gemelo_mueve', at4(e2[1], e2[2], 7, 8, 23, 6), tag .. 'a la izquierda, él a la derecha: ' .. cells(e2[1], e2[2]))
        local l3, e3 = brothers({ { 8, 11 } }); player(l3, cx(8), 10 * T); headbutt(l3, e3); step(l3, e3, 0.4)
        check('gemelo_mueve', at4(e3[1], e3[2], 8, 7, 22, 5), tag .. 'arriba, él también: ' .. cells(e3[1], e3[2]))
        local l4, e4 = brothers(); player(l4, cx(8), 7 * T); step(l4, e4, 0.2); pound(l4, e4)
        check('gemelo_mueve', at4(e4[1], e4[2], 8, 9, 22, 7), tag .. 'abajo, él también: ' .. cells(e4[1], e4[2]))
        -- (y al revés: moviendo al otro, se mueve el tuyo)
        local l5, e5 = brothers({ { 21, 7 } }); player(l5, cx(21), 6 * T); step(l5, e5, 0.2)
        stub.state.right = true; step(l5, e5, 0.45); clearInput(); step(l5, e5, 0.4)
        check('gemelo_mueve', at4(e5[1], e5[2], 7, 8, 23, 6), tag .. 'moviendo al hermano se mueve el tuyo: ' .. cells(e5[1], e5[2]))
    end slow = nil
    -- (uno encima del otro: el de abajo entra en el sitio que deja el de arriba)
    local l6, e6 = room(20, 14, { twin(8, 6), twin(8, 7) }, { { 8, 11 } })
    e6[1].levelRef, e6[2].levelRef = l6, l6; step(l6, e6, 0.1)
    e6[1]:tryMove(l6, 0, -1); step(l6, e6, 0.4)
    check('gemelo_mueve', at4(e6[1], e6[2], 8, 5, 8, 6), 'en columna, suben los dos: ' .. cells(e6[1], e6[2]))
    -- (los de otra pareja, y uno sin pareja, no se enteran)
    local l7, e7 = brothers(nil, { twin(16, 4, 'up', 1, 2), crusher(18, 4) }); shoved(l7, e7, 7, 'right')
    check('gemelo_mueve', e7[2].cc == 21 and e7[3].cc == 16 and e7[4].cc == 18, 'solo su hermano')
end)

case('gemelo_solo', function()
    played = {}
    local l1, e1 = brothers({ { 21, 6 } }); shoved(l1, e1, 7, 'right')
    check('gemelo_solo', at4(e1[1], e1[2], 9, 8, 22, 6) and played.twinStuck == 1 and (played.crusherStuck or 0) == 0,
        ('él no puede: el tuyo se mueve solo, %s, y suena ×%d'):format(cells(e1[1], e1[2]), played.twinStuck or 0))
    played = {}
    local l2, e2 = brothers({ { 9, 8 } }); shoved(l2, e2, 7, 'right')
    check('gemelo_solo', at4(e2[1], e2[2], 8, 8, 22, 6) and played.crusherStuck == 1, 'no puede el tuyo: no se mueve ninguno, ' .. cells(e2[1], e2[2]))
    -- (de una en una y siempre a la vez: empujando sin parar)
    local floor = {}; for c = 9, 16 do floor[#floor + 1] = { c, 9 } end; floor[#floor + 1] = { 8, 9 }
    local l3, e3 = brothers(floor); player(l3, cx(7), 8 * T); step(l3, e3, 0.2)
    local together = true
    stub.state.right = true
    step(l3, e3, 2.2, function() if e3[1].cc + e3[2].cc ~= 30 then together = false end end); clearInput(); step(l3, e3, 0.4)
    check('gemelo_solo', together and e3[1].cc >= 12, 'empujando sin parar no se separan: ' .. cells(e3[1], e3[2]))
end)

-- (con el otro deslizándose o embistiendo, no se mueve ninguno: la distancia nunca cambia sin querer; y no hace falta soltar el botón)
case('gemelo_espera', function()
    for _, st in ipairs({ 'slide', 'angry', 'charge', 'settle' }) do
        local level, es = brothers(); step(level, es, 0.1)
        es[2].state = st
        local got = es[1]:tryMove(level, 1, 0)
        check('gemelo_espera', got == nil and es[1].cc == 8 and es[1].state == 'rest', ('con él en %s, el tuyo espera'):format(st))
    end
    local level, es = brothers(); player(level, cx(7), 8 * T); step(level, es, 0.2)
    es[2].hold = true
    local real = es[2].updateCustom
    es[2].updateCustom = function(self, ...) if self.hold then self.state = 'charge'; return true end return real(self, ...) end
    stub.state.right = true; step(level, es, 0.6)
    local still = es[1].cc == 8
    es[2].hold, es[2].state = false, 'rest'; step(level, es, 0.4); clearInput(); step(level, es, 0.4)
    check('gemelo_espera', still and es[1].cc >= 9 and es[1].cc + es[2].cc == 30, 'al acabar él, el empujón sigue valiendo: ' .. cells(es[1], es[2]))
end)

case('gemelo_viudo', function()
    local level, es = brothers(); step(level, es, 0.1); es[2]:burst(); shoved(level, es, 7, 'right')
    check('gemelo_viudo', es[1].cc == 9, 'si el otro explotó, es uno cualquiera: ' .. where(es[1]))
    local l2, e2 = brothers(nil, { twin(16, 4) }); shoved(l2, e2, 7, 'right')
    check('gemelo_viudo', e2[1].cc == 9 and e2[2].cc == 22 and e2[3].cc == 16, 'tres con el mismo número: cada uno por su lado')
    local rooms = { { id = 1, col = 1, row = 1, w = 14, h = 14, entry = { 3, 13 } }, { id = 2, col = 15, row = 1, w = 16, h = 14, entry = { 17, 13 } } }
    local l3, e3 = room(30, 14, { twin(8, 8), twin(22, 6) }, { { 7, 9 } }, nil, rooms); shoved(l3, e3, 7, 'right')
    check('gemelo_viudo', e3[1].cc == 9 and e3[2].cc == 22, 'el de otra sala no es su hermano: ' .. cells(e3[1], e3[2]))
end)

case('gemelo_encima', function()
    -- el hermano no baja sobre el Gummy ni sobre un jugador: se queda, y el tuyo baja solo
    local level, es = room(30, 14, { twin(8, 8), twin(22, 12), trail(22, 13, 'right', 9) }, {})
    player(level, cx(8), 7 * T); step(level, es, 0.2)
    pound(level, es)
    check('gemelo_encima', es[1].cr == 9 and es[2].cr == 12, 'con el Gummy debajo, él se queda: ' .. cells(es[1], es[2]))
    local l2, e2 = room(30, 14, { twin(8, 8), twin(22, 11) }, {})
    player(l2, cx(22), 13 * T); step(l2, e2, 0.2)
    e2[1]:tryMove(l2, 0, 1); step(l2, e2, 0.4)
    local b, pb = e2[2]:getOuterBounds(), l2.players[1]:getOuterBounds()
    check('gemelo_encima', e2[1].cr == 9 and e2[2].cr == 11 and pb.y >= b.y + b.h - 1, 'con el jugador debajo, también: ' .. cells(e2[1], e2[2]))
    -- (y quien va encima del hermano sube y baja con él)
    local l3, e3 = room(30, 14, { twin(8, 8), twin(22, 8) }, {})
    local pa = player(l3, cx(22), 7 * T); step(l3, e3, 0.2)
    e3[1]:tryMove(l3, 0, 1); step(l3, e3, 0.6)
    check('gemelo_encima', e3[2].cr == 9 and pa.standBody == e3[2] and pa.onGround, 'encima de él, baja con él')
end)

case('gemelo_lanza', function()
    for _, dt in ipairs(FPS) do
        local level, es = room(30, 14, { twin(12, 8, 'left', 1), twin(18, 8, 'right', 2), wall(26, 8, 1) }, withSwitches({}),
            { { col = 3, row = 3, to = 1 }, { col = 3, row = 3, to = 2 } })
        local a, b, w = es[1], es[2], es[3]
        send(level, es, 3, dt)
        check('gemelo_lanza', a.cc == 2 and a.state == 'rest' and not b.alive and w.state == 'broken',
            ('a %d FPS, el mismo Activador: uno a la izquierda %s, el otro rompe el muro de la derecha'):format(1 / dt + 0.5, where(a)))
    end
end)

case('gemelo_reinicia', function()
    local rooms = { { id = 1, col = 1, row = 1, w = 30, h = 14, entry = { 10, 13 } } }
    local level, es = room(30, 14, { twin(8, 8, 'left', 1), twin(22, 6, 'right', 2), wall(29, 6, 1), plate(4, 13, 'latch') }, { { 7, 9 } },
        { { col = 4, row = 13, to = 1 }, { col = 4, row = 13, to = 2 } }, rooms)
    shoved(level, es, 7, 'right'); put(level, es, 6, 13); put(level, es, 4, 13); step(level, es, 3)
    local gone = not find(es, 'crackwall') or find(es, 'crackwall').state == 'broken'
    Rooms.reset(level, level.rooms[1], es, level.players); step(level, es, 0.3)
    local a, b = placed(es, 'crusher', 8, 8), placed(es, 'crusher', 22, 6)
    local back = a and b and at4(a, b, 8, 8, 22, 6)
    shoved(level, es, 7, 'right')
    local again = a.cc == 9 and b.cc == 21
    put(level, es, 6, 13); put(level, es, 4, 13); step(level, es, 3)
    check('gemelo_reinicia', gone and back and again and not b.alive, ('rota la pareja=%s; vuelven los dos=%s, siguen siendo hermanos=%s, y la placa vuelve a valer=%s')
        :format(tostring(gone), tostring(back), tostring(again), tostring(not b.alive)))
end)

-- ── LOS IMANES (docs/design/puzzle-rooms-frozen-coast.md): encendido, llama a todo Aplastador de su línea hasta el primer muro, y lo sujeta ──────
local function magnet(col, row, dir, on, id) return { type = 'magnet', col = col, row = row, props = { dir = dir, on = on ~= false, id = id or 9 } } end
local function iron(col, row, dir, id) return crusher(col, row, dir or 'right', id or 8) end
local function sits(e, c, r) return e.alive and e.state == 'rest' and e.cc == c and e.cr == r and centred(e) end

case('iman_llama', function()
    for _, dt in ipairs({ 1 / 60, 1 / 20, 1 / 144 }) do
        for _, d in ipairs({ { 'right', 3, 8, 15, 8, 4, 8 }, { 'left', 15, 8, 3, 8, 14, 8 }, { 'down', 9, 2, 9, 12, 9, 3 }, { 'up', 9, 12, 9, 3, 9, 11 } }) do
            local level, es = room(20, 14, { magnet(d[2], d[3], d[1]), iron(d[4], d[5]), iron(17, 5) })
            step(level, es, 0.1, nil, dt); local off = es[2].state == 'pulled'
            step(level, es, 4.4, nil, dt)
            check('iman_llama', off and sits(es[2], d[6], d[7]) and sits(es[3], 17, 5) and played.magnetClank == 1,
                ('a %d FPS, con la boca a %s: sale enseguida=%s, llega a %s; el de fuera de su línea, quieto=%s'):format(1 / dt + 0.5, d[1], tostring(off), where(es[2]), tostring(sits(es[3], 17, 5))))
            played = {}
        end
    end
end)

case('iman_sujeta', function()
    local level, es = room(20, 14, { magnet(3, 8, 'right', true, 1), iron(4, 8) }, withSwitches({ { 5, 9 }, { 6, 9 }, { 7, 9 }, { 4, 11 } }), LINKS)
    local k = es[2]
    step(level, es, 1); player(level, cx(4), 7 * T); step(level, es, 0.2); pound(level, es)
    local held = sits(k, 4, 8) and played.crusherStuck == 1
    player(level, cx(4), 10 * T); level.players[1], level.players[2] = level.players[2], nil; step(level, es, 0.2); headbutt(level, es); step(level, es, 0.4)
    held = held and sits(k, 4, 8) and played.crusherStuck == 2
    fire(level); step(level, es, 1); local stays = sits(k, 4, 8)                       -- (apagado: se queda flotando)
    headbutt(level, es); step(level, es, 0.4); local free = sits(k, 4, 7)
    check('iman_sujeta', held and stays and free, ('sujeto no se mueve=%s; apagado se queda=%s y vuelve a ser tuyo=%s %s'):format(tostring(held), tostring(stays), tostring(free), where(k)))
end)

-- APAGADO, SUELTA (los que prueban el juego: «se siguen moviendo aun con el imán apagado»): en el momento que sea, acaba como mucho la casilla en la que está
-- entrando. Encender y apagar a lo loco no lo deja fuera de su casilla
case('iman_apaga', function()
    for _, dt in ipairs(FPS) do
        local worst, slowest, bad = 0, 0, nil
        for i = 0, 23 do
            local level, es = room(30, 12, { magnet(3, 8, 'right', false, 1), iron(26, 8) }, withSwitches({}), LINKS); local k = es[2]
            step(level, es, 0.2, nil, dt); fire(level); step(level, es, 0.05 + i * 0.13, nil, dt); fire(level)
            local x0, t = k.x, 0
            step(level, es, 1, function() t = t + dt; return k.state == 'rest' end, dt)
            worst, slowest = math.max(worst, math.abs(k.x - x0)), math.max(slowest, t)
            local c = k.cc; step(level, es, 1, nil, dt)
            if not sits(k, c, 8) then bad = where(k) end
        end
        check('iman_apaga', not bad and worst <= T + 0.01 and slowest < 0.65, ('a %d FPS, apagado en 24 momentos: anda como mucho %.0f px más, %.2f s; %s'):format(1 / dt + 0.5, worst, slowest, tostring(bad or 'siempre en su casilla')))
        love.math.setRandomSeed(7)
        local l2, e2 = room(30, 12, { magnet(3, 8, 'right', false, 1), magnet(28, 8, 'left', true, 1), iron(12, 8), iron(18, 8) }, withSwitches({}), LINKS)
        for _ = 1, 60 do
            fire(l2); step(l2, e2, love.math.random() * 1.2, nil, dt)
            for i = 3, 4 do if e2[i].state == 'rest' and not centred(e2[i]) then bad = where(e2[i]) end end
        end
        step(l2, e2, 8, nil, dt); local a, b = e2[3], e2[4]
        check('iman_apaga', not bad and ((sits(a, 4, 8) and sits(b, 5, 8)) or (sits(a, 26, 8) and sits(b, 27, 8))), ('a %d FPS, sesenta cambios a lo loco: juntos en una punta, %s %s %s'):format(1 / dt + 0.5, where(a), where(b), tostring(bad or '')))
    end
end)

-- UN TOQUE ES UNA CASILLA: encender y apagar con dos cabezazos seguidos de verdad, con el botón de salto machacado o a un ritmo cómodo
case('iman_toque', function()
    for _, dt in ipairs(FPS) do slow = dt
        for _, beat in ipairs({ 0.2, 0.26 }) do
            local level, es = room(24, 9, { magnet(3, 3, 'right', false, 1), iron(20, 3) }, { { 10, 6, SW_OFF } }, { { col = 10, row = 6, to = 1 } })
            local k, seen = es[2], {}
            local pa = player(level, cx(10), 8 * T); step(level, es, 0.3)
            for i = 1, 6 do
                local t, n, was = 0, 0, level:sourceOn(10, 6)
                step(level, es, 3, function() t = t + dt; local q = t % beat; stub.state.jump = q < beat - 0.05; stub.state.jump_pressed = q < dt
                    local on = level:sourceOn(10, 6); if on ~= was then was = on; n = n + 1 end; return n == 2 end)
                clearInput(); step(level, es, 0.9); seen[i] = k.cc
            end
            check('iman_toque', table.concat(seen, ' ') == '19 18 17 16 15 14' and pa.hp == 3, ('a %d FPS, a golpes cada %.2f s: %s'):format(1 / dt + 0.5, beat, table.concat(seen, ' ')))
        end
    end slow = nil
end)

-- Igual de deprisa a cualquier ritmo: a los mismos segundos, en el mismo sitio
case('iman_ritmo', function()
    local ref
    for _, dt in ipairs({ 1 / 60, 1 / 20, 1 / 144, 1 / 240 }) do
        local level, es = room(30, 12, { magnet(3, 8, 'right'), iron(26, 8) }); local at = {}
        for i = 1, 3 do step(level, es, 1, nil, dt); at[i] = es[2].x end
        ref = ref or at; local far = 0; for i = 1, 3 do far = math.max(far, math.abs(at[i] - ref[i])) end
        check('iman_ritmo', far < 8, ('a %d FPS: a los 1, 2 y 3 s, a %.1f px como mucho de donde está a 60 (%.0f %.0f %.0f)'):format(1 / dt + 0.5, far, at[1], at[2], at[3]))
    end
end)

-- Al jugador lo EMPUJA («a veces se paran cuando chocan contra ti»): sin daño y sin pararse, esté donde esté. Sin sitio, aprieta y espera; al salir, sigue solo; y
-- si lo apagan mientras aprieta, vuelve atrás hasta su casilla
case('iman_empuja', function()
    for _, dt in ipairs(FPS) do slow = dt
        local bad, late = nil, 0
        for i = 0, 11 do
            local level, es = room(30, 9, { magnet(3, 8, 'right'), iron(26, 8) }); local k = es[2]; step(level, es, 1 + i * 0.05)
            local pa = player(level, k.x - T / 2 - 22 - i * 7, 8 * T); local x0, still, last = pa.x, 0, k.x
            step(level, es, 2, function() if math.abs(k.x - last) < 0.01 then still = still + dt end last = k.x end)
            late = math.max(late, still)
            local gap = (k.x - T / 2) - (pa.x + 19.44)
            if pa.hp < 3 or x0 - pa.x < 4 * T or gap < -1 or gap > 8 then bad = ('%d: hueco %.0f, llevado %.0f px, vida %d'):format(i, gap, x0 - pa.x, pa.hp) end
        end
        check('iman_empuja', not bad and late < 0.11, ('a %d FPS, desde doce sitios: %s; parado %.2f s'):format(1 / dt + 0.5, tostring(bad or 'se lo lleva delante sin tocarlo'), late))
        -- (contra una pared, contra el imán y contra otro Aplastador)
        for _, w in ipairs({ { 'el imán', {}, {} }, { 'una pared', { { 12, 8 }, { 12, 7 }, { 12, 6 } }, {}, true }, { 'otro', {}, { iron(4, 8) } } }) do
            local list = { magnet(w[4] and 13 or 3, 8, 'right', true, 1), iron(26, 8) }; for _, e in ipairs(w[3]) do list[#list + 1] = e end
            local walls = withSwitches(w[4] and { { 14, 7 }, { 14, 6 } } or {})
            local level, es = room(30, 9, list, walls, LINKS); local k = es[2]
            local pa = player(level, cx(17), 8 * T); step(level, es, 8)
            local pressed, x = k.pressing and pa.hp == 3 and k.x - T / 2 >= pa.x + 19.4, k.x
            step(level, es, 2); pressed = pressed and k.x == x and pa.hp == 3
            fire(level); step(level, es, 1.2); local back = k.state == 'rest' and centred(k) and k.x >= x
            fire(level); step(level, es, 1); pa.x, pa.y = cx(28), 5 * T; step(level, es, 4)
            local last = w[4] and 14 or #w[3] > 0 and 5 or 4
            check('iman_empuja', pressed and back and sits(k, last, 8) and pa.hp == 3, ('a %d FPS, contra %s: aprieta y espera=%s; apagado, atrás a su casilla=%s; al irme, %s'):format(1 / dt + 0.5, w[1], tostring(pressed), tostring(back), where(k)))
        end
    end slow = nil
end)

-- Una fila por debajo de la suya, las antenas asoman 11 px: pasa por encima, sin pararse y sin moverlo; y si se para encima, se sale andando y se salta sin quedarse dentro
case('iman_antenas', function()
    for _, dt in ipairs(FPS) do slow = dt
        local level, es = room(30, 9, { magnet(3, 7, 'right', true, 1), iron(26, 7) }, withSwitches({}), LINKS); local k = es[2]
        local pa = player(level, cx(12), 8 * T); local x0, still, last = pa.x, 0, k.x
        step(level, es, 6, function() if k.cc > 4 and math.abs(k.x - last) < 0.01 then still = still + dt end last = k.x end)
        check('iman_antenas', still < 0.06 and sits(k, 4, 7) and math.abs(pa.x - x0) < 1 and pa.hp == 3, ('a %d FPS: parado %.2f s, acaba en %s; a mí me mueve %.0f px'):format(1 / dt + 0.5, still, where(k), pa.x - x0))
        for i = 0, 5 do
            local l2, e2 = room(30, 9, { magnet(3, 7, 'right', true, 1), iron(26, 7) }, withSwitches({}), LINKS); local c = e2[2]
            local p2 = player(l2, cx(16) + i * 9 - 27, 8 * T); step(l2, e2, 9, function() return c.cc == 16 end); fire(l2); step(l2, e2, 0.8)
            local jump = i % 2 == 1; if jump then stub.state.jump, stub.state.jump_pressed = true, true; step(l2, e2, dt); stub.state.jump_pressed = false; step(l2, e2, 0.5); clearInput(); step(l2, e2, 0.5) end
            local low = p2.y > 6.5 * T; stub.state.left = true; step(l2, e2, 0.8); clearInput(); step(l2, e2, 0.2)
            check('iman_antenas', low and p2.hp == 3 and math.abs(p2.x - c.x) > 50 and (jump or p2.x < cx(15)) and p2.onGround, ('a %d FPS, parado encima de mí%s: salgo andando a la columna %.1f, vida %d'):format(1 / dt + 0.5, jump and ', saltando' or '', p2.x / T + 1, p2.hp))
        end
    end slow = nil
end)

-- EN UN RINCÓN (revisión de la 0.6.76): parado encima de sus antenas, pegado a una pared, saltar no lo aplasta; bajando sobre él, o subiéndolo contra un techo,
-- lo aparta por el lado libre aunque el otro esté más cerca, a cualquier ritmo; y saltando encima de uno que sube, el techo no mata
case('iman_rincon', function()
    for _, dt in ipairs({ 1 / 60, 1 / 20, 1 / 30, 1 / 144 }) do slow = dt; local fps = math.floor(1 / dt + 0.5)
        for _, off in ipairs({ 0, 14 }) do for _, held in ipairs({ true, false }) do
            local level, es = room(20, 12, { magnet(1, 10, 'right', true, 1), iron(12, 10) }, withSwitches({ { 1, 10, 0 } }), LINKS); local k = es[2]
            local pa = player(level, T + 19.5 + off, 11 * T); step(level, es, 5); local x0 = pa.x
            if not held then fire(level); step(level, es, 0.5) end
            stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, dt); stub.state.jump_pressed = false; step(level, es, 1); clearInput(); step(level, es, 1)
            check('iman_rincon', sits(k, 2, held and 10 or k.cr) and k.cr <= 10 and pa.hp == 3 and pa.onGround and math.abs(pa.x - x0) < 1, ('a %d FPS, a %d px de la pared, imán %s, saltar debajo: vida %d, %s'):format(fps, off, held and 'encendido' or 'apagado', pa.hp, where(k)))
        end end
        for _, side in ipairs({ -1, 1 }) do
            local wallAt = {}; for r = 2, 11 do wallAt[#wallAt + 1] = { 9 + side, r } end
            local level, es = room(20, 12, { magnet(9, 12, 'up', false, 1), iron(9, 5) }, withSwitches(wallAt), LINKS)
            local pa = player(level, cx(9) + side * 12, 11 * T); step(level, es, 0.3); fire(level); step(level, es, 4)
            local l2, e2 = room(20, 12, { magnet(9, 2, 'down', false, 1), iron(9, 9) }, withSwitches(wallAt), LINKS)
            local p2 = player(l2, cx(9) + side * 12, 8 * T); step(l2, e2, 0.3); fire(l2); step(l2, e2, 4)
            check('iman_rincon', sits(es[2], 9, 11) and pa.hp == 3 and sits(e2[2], 9, 3) and p2.hp == 3, ('a %d FPS, la pared a la %s: bajando, %s; subiendo, %s; vidas %d y %d'):format(fps, side < 0 and 'izquierda' or 'derecha', where(es[2]), where(e2[2]), pa.hp, p2.hp))
        end
        local bad = 0
        for i = 0, 19 do for j = -2, 2, 2 do
            local blk = {}; for r = 3, 4 do for c = 6, 12 do if not (c == 9 and r == 4) then blk[#blk + 1] = { c, r } end end end
            local level, es = room(20, 14, { magnet(9, 4, 'down', false, 1), iron(9, 12) }, withSwitches(blk), LINKS)
            local pa = player(level, cx(9) + j * 16, 11 * T); step(level, es, 0.3); fire(level); step(level, es, 1.1 + i * 0.05)
            local t = 0; stub.state.jump, stub.state.jump_pressed = true, true
            step(level, es, 2.5, function() t = t + dt; stub.state.jump = t < 0.35 or t > 0.4 and t < 0.8; stub.state.jump_pressed = t > 0.4 and t <= 0.4 + dt; return pa.dying end); clearInput()
            if pa.hp < 3 or pa.dying then bad = bad + 1 end
        end end
        check('iman_rincon', bad == 0, ('a %d FPS, saltando encima de uno que sube hasta el techo: hacen daño %d de 60'):format(fps, bad))
    end slow = nil
end)
-- UNA PALANCA que apaga el que lo tiene apretado contra alguien y enciende el contrario: se da la vuelta (revisión de la 0.6.76: seguía apretando hacia el apagado)
case('iman_palanca', function()
    for _, dt in ipairs(FPS) do slow = dt
        local level, es = room(30, 9, { magnet(3, 8, 'right', true, 1), magnet(28, 8, 'left', false, 1), iron(14, 8) }, withSwitches({}), LINKS); local k = es[3]
        local pa = player(level, cx(6), 8 * T); step(level, es, 5); local held = k.pressing; fire(level); step(level, es, 6)
        check('iman_palanca', held and sits(k, 27, 8) and pa.hp == 3, ('a %d FPS: apretando=%s; cambiada, se va a %s'):format(1 / dt + 0.5, tostring(held), where(k)))
    end slow = nil
end)

-- Lo que no es un jugador — un Gummy, una caja — es una pared mientras esté, y luego sigue solo
case('iman_gordo', function()
    for _, dt in ipairs(FPS) do slow = dt
        local l2, e2 = room(24, 9, { magnet(3, 8, 'right', false, 1), iron(20, 8), { type = 'trailgummy', col = 10, row = 8, props = { dir = 'left', id = 2 } } }, withSwitches({}), LINKS)
        step(l2, e2, 0.5); fire(l2); step(l2, e2, 5); local g = find(e2, 'trailgummy')
        local wait = sits(e2[2], 11, 8) and g.state ~= 'boom'
        fire(l2, 2); step(l2, e2, 8)
        check('iman_gordo', wait and e2[2].cc < 11, ('a %d FPS, ante el Gummy se para sin tocarlo=%s; cuando se va, sigue: %s'):format(1 / dt + 0.5, tostring(wait), where(e2[2])))
    end slow = nil
end)

case('iman_monta', function()
    for _, dt in ipairs({ 1 / 60, 1 / 20, 1 / 144 }) do slow = dt
        local level, es = room(30, 12, { magnet(28, 8, 'left', false, 1), iron(5, 8) }, withSwitches({}), LINKS); local k = es[2]
        local pa = player(level, cx(5) + 10, 7 * T); step(level, es, 0.3); fire(level)
        step(level, es, 7)
        local ride = sits(k, 27, 8) and math.abs(pa.x - cx(27) - 10) < 3 and pa.onGround and pa.standBody == k
        local l2, e2 = room(30, 12, { magnet(28, 8, 'left', false, 1), iron(5, 8) }, withSwitches({ { 15, 7 }, { 15, 6 }, { 15, 5 }, { 15, 4 } }), LINKS)
        local p2 = player(l2, cx(5), 7 * T); step(l2, e2, 0.3); fire(l2); step(l2, e2, 7)
        check('iman_monta', ride and sits(e2[2], 27, 8) and p2.x < 14 * T and p2.hp == 3, ('a %d FPS: se lleva a quien va encima=%s (%.1f px); una roca colgante lo tira sin daño (columna %.1f)'):format(1 / dt + 0.5, tostring(ride), pa.x - cx(27), p2.x / T + 1))
        -- (hacia arriba también; cuando no le cabe la cabeza, lo echa a un lado; y en un pozo sin lados, aprieta y espera)
        for _, x in ipairs({ -14, 0, 14 }) do
            local l3, e3 = room(20, 12, { magnet(9, 2, 'down', false, 1), iron(9, 9) }, withSwitches({}), LINKS)
            local p3 = player(l3, cx(9) + x, 8 * T); step(l3, e3, 0.3); fire(l3); local top = 99
            step(l3, e3, 5, function() if p3.standBody == e3[2] then top = math.min(top, p3.y / T) end end)
            check('iman_monta', top < 4.2 and sits(e3[2], 9, 3) and p3.hp == 3 and p3.onGround and p3.y > 10 * T, ('a %d FPS, hacia arriba lo sube (hasta la fila %.1f) y arriba lo echa a un lado: %s, vida %d'):format(1 / dt + 0.5, top + 1, where(e3[2]), p3.hp))
        end
        local pit = {}; for r = 3, 11 do pit[#pit + 1] = { 8, r }; pit[#pit + 1] = { 10, r } end
        local l4, e4 = room(20, 12, { magnet(9, 2, 'down', false, 1), iron(9, 10) }, withSwitches(pit), LINKS)
        local p4 = player(l4, cx(9), 9 * T); step(l4, e4, 0.3); fire(l4); step(l4, e4, 6)
        local held = e4[2].pressing and p4.hp == 3 and not l4:collisionAt(p4.x, p4:getOuterBounds().y + 1); p4.x, p4.y = cx(14), 5 * T; step(l4, e4, 4)
        check('iman_monta', held and sits(e4[2], 9, 3), ('a %d FPS, en un pozo sin lados aprieta sin aplastarlo=%s; al irse, %s'):format(1 / dt + 0.5, tostring(held), where(e4[2])))
        -- (y bajando sobre alguien: lo echa a un lado; en un hoyo, espera encima de su cabeza)
        for _, x in ipairs({ -20, 0, 20 }) do
            local l5, e5 = room(20, 12, { magnet(9, 12, 'up', false, 1), iron(9, 4) }, withSwitches({}), LINKS)
            local p5 = player(l5, cx(9) + x, 11 * T); step(l5, e5, 0.3); fire(l5); step(l5, e5, 5)
            check('iman_monta', sits(e5[2], 9, 11) and p5.hp == 3 and math.abs(p5.x - cx(9)) > 50, ('a %d FPS, bajando sobre mí: %s, y yo a un lado (%.0f px), vida %d'):format(1 / dt + 0.5, where(e5[2]), p5.x - cx(9), p5.hp))
        end
        local l6, e6 = room(20, 12, { magnet(9, 12, 'up', false, 1), iron(9, 4) }, withSwitches({ { 8, 11 }, { 8, 10 }, { 10, 11 }, { 10, 10 } }), LINKS)
        local p6 = player(l6, cx(9), 11 * T); step(l6, e6, 0.3); fire(l6); step(l6, e6, 5); local over = e6[2].pressing and p6.hp == 3 and p6.onGround
        fire(l6); step(l6, e6, 1); local up = e6[2].state == 'rest' and centred(e6[2])
        check('iman_monta', over and up, ('a %d FPS, en un hoyo: espera sobre mi cabeza=%s; apagado, sube a su casilla=%s %s'):format(1 / dt + 0.5, tostring(over), tostring(up), where(e6[2])))
    end slow = nil
end)

case('iman_linea', function()
    local function try(name, ents, blocks, c, r, want)
        local list = { magnet(3, 8, 'right'), iron(16, 8) }
        for _, e in ipairs(ents) do list[#list + 1] = e end
        local level, es = room(24, 12, list, blocks); step(level, es, 5)
        check('iman_linea', sits(es[2], c, r) == want, ('%s: %s'):format(name, where(es[2])))
        return es
    end
    try('un muro en medio lo tapa', {}, { { 9, 8 } }, 16, 8, true)
    try('una puerta cerrada, también', { { type = 'door', col = 9, row = 9, props = { height = 3, id = 3 } } }, nil, 16, 8, true)
    try('una reja no', { grate(9, 9, 3) }, nil, 4, 8, true)
    try('una plataforma no', {}, { { 9, 8, TILE_ONEWAY or 11 } }, 4, 8, true)
    local es = try('otro Aplastador no: van los dos, en fila', { iron(10, 8) }, nil, 5, 8, true)
    check('iman_linea', sits(es[3], 4, 8), 'y el de delante, junto al imán: ' .. where(es[3]))
    local e2 = try('un Bloque esquina sí lo tapa, y él no es de hierro', { corner(9, 8, 'up-left') }, nil, 16, 8, true)
    check('iman_linea', sits(e2[3], 9, 8), 'el Bloque esquina no se mueve: ' .. where(e2[3]))
    -- (una pared rota deja pasar la llamada)
    local level, e3 = room(24, 12, { magnet(3, 8, 'right'), iron(16, 8) }, { { 9, 8 } }); step(level, e3, 2); level:setTileRaw(9, 8, 0); step(level, e3, 5)
    check('iman_linea', sits(e3[2], 4, 8), 'sin el muro, viene: ' .. where(e3[2]))
end)

-- Dos en fila, llamados por el mismo: el de detrás sale una vez y llega de un tirón (ni se para ni suena en cada casilla), a cualquier ritmo; y apagando el
-- imán a medio camino, llegan los dos
case('iman_fila', function()
    for _, fps in ipairs({ 20, 30, 60, 90, 120, 144, 240 }) do slow = 1 / fps
        for _, cut in ipairs({ false, true }) do for _, turn in ipairs({ false, true }) do
            local a, b = iron(20, 8), iron(21, 8); local list = { magnet(3, 8, 'right', true, 1) }
            list[2], list[3] = turn and b or a, turn and a or b
            local level, es = room(26, 12, list, withSwitches({}), LINKS); local k = turn and es[2] or es[3]
            local starts, was, stuck = 0, 'rest', played.crusherStuck or 0
            step(level, es, 1.3, function() if k.state == 'pulled' and was ~= 'pulled' then starts = starts + 1 end was = k.state end)
            if cut then fire(level, 1) end
            step(level, es, 4, function() if k.state == 'pulled' and was ~= 'pulled' then starts = starts + 1 end was = k.state end)
            check('iman_fila', starts == 1 and (cut and k.state == 'rest' and centred(k) and k.cc > 5 or not cut and sits(k, 5, 8)) and (played.crusherStuck or 0) - stuck <= 1,
                ('a %d FPS%s%s: el de detrás sale %d vez, %s, atascado %d'):format(fps, cut and ', apagado a medio camino' or '', turn and ', al revés en la lista' or '', starts, where(k), (played.crusherStuck or 0) - stuck))
        end end
    end slow = nil
end)

-- Dos imanes: manda SIEMPRE el más cercano, también de camino y también si ya lo tenía otro. Da igual el orden de la lista
case('iman_dos', function()
    for _, turn in ipairs({ false, true }) do for _, dt in ipairs({ 1 / 60, 1 / 20, 1 / 144 }) do slow = dt
        local how = ('a %d FPS, %s'):format(1 / dt + 0.5, turn and 'en el otro orden' or 'en un orden')
        local function pair(a, b) if turn then return { b, a, iron(10, 8) } end return { a, b, iron(10, 8) } end
        local level, es = room(24, 12, pair(magnet(4, 8, 'right', true, 1), magnet(20, 8, 'left', true, 2)), withSwitches({}), LINKS)
        step(level, es, 4); local near = sits(es[3], 5, 8)
        fire(level, 1); step(level, es, 5); local pass = sits(es[3], 19, 8)              -- (apagas el que lo tiene: se va con el otro)
        fire(level, 1); step(level, es, 3); local keeps = sits(es[3], 19, 8)             -- (vuelves a encender el primero: está más lejos)
        check('iman_dos', near and pass and keeps, ('%s: el más cercano=%s; suelto, el otro=%s; el de lejos, ni caso=%s'):format(how, tostring(near), tostring(pass), tostring(keeps)))
        -- (de camino al de lejos, se enciende uno que le queda más cerca: da la vuelta)
        local l1, e1 = room(24, 12, pair(magnet(4, 8, 'right', false, 1), magnet(20, 8, 'left', true, 2)), withSwitches({}), LINKS)
        step(l1, e1, 0.3); local c = e1[3].cc; fire(l1, 1); step(l1, e1, 5)
        check('iman_dos', c == 11 and sits(e1[3], 5, 8), ('%s: en la columna %d se enciende el de detrás, y vuelve: %s'):format(how, c, where(e1[3])))
        -- (en cruz: el de la línea que lo ve más cerca; y al pasar por delante de uno más cercano, lo desvía)
        local l2, e2 = room(24, 14, pair(magnet(3, 8, 'right'), magnet(10, 12, 'up'))); step(l2, e2, 4)
        local l4, e4 = room(24, 14, pair(magnet(23, 8, 'left', true, 1), magnet(15, 12, 'up', true, 2)), withSwitches({}), LINKS); step(l4, e4, 6); local caught = sits(e4[3], 15, 11)
        local l5, e5 = room(24, 14, pair(magnet(23, 8, 'left', true, 1), magnet(15, 12, 'up', false, 2)), withSwitches({}), LINKS); step(l5, e5, 6)
        check('iman_dos', sits(e2[3], 10, 11) and caught and sits(e5[3], 22, 8), ('%s: en cruz, el más cercano %s; al pasar por delante de uno despierto, lo coge=%s; dormido, sigue %s'):format(how, where(e2[3]), tostring(caught), where(e5[3])))
        -- (dos de la misma palanca, contrarios: va y viene)
        local l3, e3 = room(24, 12, pair(magnet(4, 8, 'right', true, 1), magnet(20, 8, 'left', false, 1)), withSwitches({}), LINKS); local seen = {}
        for i = 1, 4 do step(l3, e3, 5); seen[i] = e3[3].cc; fire(l3) end
        check('iman_dos', table.concat(seen, ' ') == '5 19 5 19', how .. ': una palanca con dos: ' .. table.concat(seen, ' '))
    end end slow = nil
    -- (un gemelo sujeto: el otro se mueve solo; y uno al que se llevan no arrastra a su hermano)
    local level, es = room(30, 14, { twin(8, 8), twin(22, 6), magnet(24, 6, 'left') }, { { 5, 9 }, { 6, 9 }, { 7, 9 }, { 9, 9 }, { 10, 9 } })
    step(level, es, 3); local alone = sits(es[2], 23, 6) and sits(es[1], 8, 8)
    shoved(level, es, 7, 'right')
    check('iman_dos', alone and sits(es[1], 9, 8) and sits(es[2], 23, 6), ('gemelos: llevarse a uno no mueve al otro=%s; sujeto, el tuyo va solo: %s'):format(tostring(alone), cells(es[1], es[2])))
end)

case('iman_lanza', function()
    for _, dt in ipairs(FPS) do
        local level, es = room(24, 12, { magnet(3, 8, 'right'), iron(4, 8, 'right', 1) }, withSwitches({ { 18, 8 } }), LINKS); local k, far = es[2], 0
        step(level, es, 1, nil, dt); fire(level); step(level, es, 1.6, function() far = math.max(far, k.cc) end, dt)
        step(level, es, 5, nil, dt); local back = sits(k, 4, 8)
        check('iman_lanza', far == 17 and back, ('a %d FPS: lanzado, se va hasta la %d y el imán se lo vuelve a llevar=%s'):format(1 / dt + 0.5, far, tostring(back)))
        -- (de camino no se deja lanzar: se queja y sigue. Quieto, siempre)
        local n, bad = 0, nil
        for i = 0, 12 do
            local l2, e2 = room(24, 12, { magnet(3, 8, 'right', i > 0, 2), iron(10, 8, 'right', 1) }, withSwitches({ { 18, 8 } }), LINKS); local c = e2[2]
            step(l2, e2, 0.2 + i * 0.11, nil, dt); local was, thud = c.state, played.crusherStuck or 0; fire(l2); step(l2, e2, 0.1, nil, dt)
            if was == 'pulled' then n = n + 1; if (played.crusherStuck or 0) == thud or c.state == 'angry' then bad = i .. ' ' .. c.state end
            elseif c.state ~= 'angry' then bad = i .. ' quieto: ' .. c.state end
            step(l2, e2, 5, nil, dt); if was == 'pulled' and not sits(c, 4, 8) then bad = i .. ' ' .. where(c) end
        end
        check('iman_lanza', n > 8 and not bad, ('a %d FPS, de camino, %d veces: %s'):format(1 / dt + 0.5, n, tostring(bad or 'suena sordo y sigue')))
    end
end)

case('iman_reinicia', function()
    local rooms = { { id = 1, col = 1, row = 1, w = 30, h = 12, entry = { 20, 11 } } }
    local bad
    for i = 0, 11 do
        local level, es = room(30, 12, { magnet(3, 8, 'right', false, 1), iron(26, 8), magnet(28, 5, 'left', true, 1), iron(10, 5) }, withSwitches({}), LINKS, rooms)
        put(level, es, 20, 11); fire(level); step(level, es, 0.2 + i * 0.35)
        Rooms.reset(level, level.rooms[1], es, level.players)
        local a, b = placed(es, 'crusher', 26, 8), placed(es, 'crusher', 10, 5)
        local back = sits(a, 26, 8) and sits(b, 10, 5) and not placed(es, 'magnet', 3, 8):pulls(level)
        step(level, es, 6); fire(level); step(level, es, 6)
        if not (back and sits(a, 4, 8) and sits(b, 27, 5)) then bad = ('a los %.2f s: %s %s'):format(0.2 + i * 0.35, where(a), where(b)) end
    end
    check('iman_reinicia', not bad, 'a medias de todo, vuelven a su sitio y la palanca vale igual: ' .. tostring(bad or 'doce de doce'))
end)

-- Un jugador que hace de todo delante, encima y debajo de los que van y vienen: nunca dentro de uno, ni herido, ni al otro lado de una pared
case('iman_estorbo', function()
    for k, dt in ipairs({ 1 / 60, 1 / 20, 1 / 144 }) do slow = dt
        love.math.setRandomSeed((tonumber(os.getenv('SEED')) or 40) + k)
        -- (los imanes, dentro de las paredes, como en los niveles)
        local blocks = withSwitches({ { 12, 9 }, { 13, 9 }, { 20, 6 }, { 21, 6 }, { 8, 6 }, { 5, 10 }, { 25, 10 }, { 26, 10 }, { 1, 11, 0 }, { 30, 11, 0 }, { 1, 8, 0 }, { 30, 8, 0 }, { 16, 1, 0 }, { 23, 12, 0 } })
        local level, es = room(30, 12, { magnet(1, 11, 'right', true, 1), magnet(30, 11, 'left', false, 1), magnet(16, 1, 'down', false, 1), magnet(1, 8, 'right', false, 1), magnet(30, 8, 'left', true, 1), magnet(23, 12, 'up', false, 1),
            iron(12, 11), iron(16, 7), iron(22, 8), iron(24, 11) }, blocks, LINKS)
        local pa, deep, when, inside, longest = player(level, cx(6), 11 * T), 0, '', 0, 0      -- (se roza una esquina saltando: lo que no vale es quedarse dentro)
        local t, nextKey, nextFire = 0, 0, 0
        local secs = 90
        step(level, es, secs, function()
            t = t + dt; stub.state.jump_pressed, stub.state.crouch_pressed = false, false
            if t > nextFire then nextFire = t + 0.4 + love.math.random() * 3; fire(level) end
            if t > nextKey then
                nextKey = t + 0.1 + love.math.random() * 0.5
                local way = love.math.random(4)
                stub.state.left, stub.state.right, stub.state.run = way == 1, way == 2, love.math.random() < 0.4
                stub.state.jump = love.math.random() < 0.6; stub.state.jump_pressed = stub.state.jump
                stub.state.crouch_pressed = love.math.random() < 0.15; stub.state.crouch = stub.state.crouch_pressed
            end
            local q, now = pa:getOuterBounds(), 0
            for i = 7, 10 do
                local e = es[i]; local b = e:getOuterBounds()
                local ox, oy = math.min(q.x + q.w, b.x + b.w) - math.max(q.x, b.x), math.min(q.y + q.h, b.y + b.h) - math.max(q.y, b.y)
                local d = math.min(ox, oy); now = math.max(now, d); if d > deep then deep, when = d, ('t %.2f %s'):format(t, where(e)) end
            end
            inside = now > 12 and inside + dt or 0; longest = math.max(longest, inside)
            if pa.hp < 3 then when = ('herido a los %.2f s, él en %.0f,%.0f (%.1f, %.1f)'):format(t, pa.x, pa.y, pa.x / T + 1, pa.y / T + 1); for i = 7, 10 do when = when .. ' ' .. where(es[i]) .. (' %.0f,%.0f'):format(es[i].x, es[i].y) end end
            return pa.hp < 3 or pa.dying
        end); clearInput()
        check('iman_estorbo', pa.hp == 3 and longest < 1 and pa.x > T and pa.x < 29 * T and pa.y > T and pa.y < 11 * T, ('a %d FPS, %d s de todo: vida %d, metido como mucho %.0f px y %.1f s seguidos (%s)'):format(1 / dt + 0.5, secs, pa.hp, deep, longest, when))
    end slow = nil
end)

-- ── EL POLVO DE ESTRELLAS (docs/design/puzzle-rooms-starway.md): en una zona de gravedad, el Aplastador va a donde va el polvo; un Activador le da la vuelta ──────
;(function()
local LOW, HIGH = 'low', 'high'
local function air(kind, c0, r0, c1, r1, id) return { type = 'gravityzone', col = c0, row = r0, props = { kind = kind, id = id, corner = { col = c1, row = r1 } } } end
local function fps(dt) return math.floor(1 / dt + 0.5) end
local FPS3 = { 1 / 60, 1 / 20, 1 / 144 }
-- Lo que se ha movido `k` en los próximos `secs` s
local function still(level, es, k, secs)
    local lo, hi = k.y, k.y
    step(level, es, secs, function() lo, hi = math.min(lo, k.y), math.max(hi, k.y) end)
    return hi - lo
end

-- Hasta la primera casilla de fuera, o hasta algo sólido; las plataformas no cuentan, y fuera flota
case('polvo_va', function()
    for _, dt in ipairs(FPS3) do slow = dt
        for _, w in ipairs({ { LOW, 4, 'sube' }, { HIGH, 10, 'baja' } }) do
            local ledge = w[1] == LOW and 6 or 8
            local level, es = room(24, 14, { air(w[1], 5, 5, 14, 9), iron(8, 7), iron(11, 7), iron(13, 7), iron(18, 7) }, withSwitches({ { 11, ledge }, { 13, ledge, DROP } }), LINKS)
            played = {}; step(level, es, 0.1); local off = es[2].state == 'pulled' and played.crusherDust == 2
            step(level, es, 3)
            check('polvo_va', off and sits(es[2], 8, w[2]) and sits(es[3], 11, 7) and sits(es[4], 13, w[2]) and sits(es[5], 18, 7),
                ('a %d FPS, %s: sale enseguida=%s, acaba en %s; bajo o sobre una roca %s; con una plataforma en medio %s; fuera, flota %s'):format(fps(dt), w[3], tostring(off), where(es[2]), where(es[3]), where(es[4]), where(es[5])))
        end
    end slow = nil
end)

-- El Activador le da la vuelta: al jugador (lo que salta), al Aplastador y a lo que se ve. Sin número no obedece a nadie, tampoco al 1
case('polvo_vuelta', function()
    local G = require 'src/world/systems/Gravity'
    local function jump(level, es)
        local pa = level.players[1]; local y0, top = pa.y, pa.y
        stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, 2.5, function() stub.state.jump_pressed = false; top = math.min(top, pa.y) end); clearInput()
        return y0 - top
    end
    local level, es = room(24, 14, { air(LOW, 5, 2, 14, 13, 1), air(LOW, 16, 2, 20, 13), air(HIGH, 21, 2, 23, 13, 0) }, withSwitches({}), LINKS)
    player(level, cx(8), 13 * T); step(level, es, 0.3); played = {}
    local a = jump(level, es); fire(level); step(level, es, 0.1); local rang = played.airTurn
    local b = jump(level, es); local other = G.k(level, cx(18), cx(8)); local zero = G.k(level, cx(22), cx(8)); fire(level); local c = jump(level, es)
    check('polvo_vuelta', a > 180 and b < 85 and math.abs(a - c) < 3 and rang == 1 and other == G.LOW and zero == G.HIGH,
        ('un salto sube %.0f px; con el Activador, %.0f; apagado, %.0f; suena=%s; las que no tienen número no se enteran: ×%.2f ×%.2f'):format(a, b, c, tostring(rang), other, zero))
    for _, dt in ipairs(FPS3) do slow = dt
        local bad, n = nil, 0
        -- (en cualquier momento de la bajada, antes de salir por debajo)
        for i = 0, 30 do
            local l2, e2 = room(20, 14, { air(HIGH, 5, 4, 15, 10, 1), iron(9, 4), iron(12, 12) }, withSwitches({}), LINKS); local k, still_ = e2[2], e2[3]
            step(l2, e2, 0.05 + i * 0.045); fire(l2); n = n + 1
            local low, up, last = k.y, true, nil
            step(l2, e2, 0.6); last = k.y; step(l2, e2, 3, function() up = up and k.y <= last + 0.01; last = k.y end)
            if not (up and sits(k, 9, 3) and sits(still_, 12, 12)) then bad = ('a los %.2f s: %s, solo sube=%s'):format(0.05 + i * 0.045, where(k), tostring(up)) end
            fire(l2); step(l2, e2, 4); if not sits(k, 9, 3) then bad = 'aparcado encima de la zona, no vuelve a bajar: ' .. where(k) end
        end
        -- (aporreándolo: nunca fuera de su columna, y al final en una casilla)
        for i = 1, 12 do
            local l3, e3 = room(20, 14, { air(LOW, 5, 4, 15, 10, 1), iron(9, 8) }, withSwitches({}), LINKS); local k = e3[2]
            for _ = 1, 25 do fire(l3); step(l3, e3, 0.05 + i * 0.05); if k.cc ~= 9 or k.x ~= cx(9) or k.cr < 3 or k.cr > 11 then bad = 'aporreado se sale: ' .. where(k) end end
            step(l3, e3, 4); if not (sits(k, 9, 3) or sits(k, 9, 11)) then bad = 'aporreado acaba en ' .. where(k) end
        end
        check('polvo_vuelta', not bad, ('a %d FPS, %d momentos y 12 aporreos: %s'):format(fps(dt), n, tostring(bad or 'va hacia el otro lado y para en una casilla')))
    end slow = nil
end)

-- Con un jugador en medio: lo aparta o lo sube, sin daño; si no le deja sitio, aprieta y espera SIN ir y venir, y dándole la vuelta al aire lo suelta
case('polvo_empuja', function()
    for _, dt in ipairs(FPS3) do slow = dt
        for _, x in ipairs({ -30, -20, 0, 20, 30 }) do
            local level, es = room(20, 14, { air(HIGH, 5, 2, 15, 13, 1), iron(9, 5) }, withSwitches({ { 9, 6 } }), LINKS); local k = es[2]
            local pa = player(level, cx(9) + x, 13 * T); step(level, es, 0.5); level:setTileRaw(9, 6, 0); step(level, es, 5)
            check('polvo_empuja', sits(k, 9, 13) and pa.hp == 3 and math.abs(pa.x - k.x) > 50 and pa.onGround, ('a %d FPS, bajando sobre mí (%d px): %s, yo a %.0f px, vida %d'):format(fps(dt), x, where(k), pa.x - k.x, pa.hp))
        end
        local pit = {}; for r = 9, 13 do pit[#pit + 1] = { 8, r }; pit[#pit + 1] = { 10, r } end
        local l2, e2 = room(20, 14, { air(HIGH, 5, 4, 15, 13, 1), iron(9, 4) }, withSwitches(pit), LINKS); local k = e2[2]
        local pa = player(l2, cx(9), 13 * T); step(l2, e2, 4); local wait, moved = k.pressing and pa.hp == 3 and pa.onGround, still(l2, e2, k, 3)
        fire(l2); step(l2, e2, 4)
        check('polvo_empuja', wait and moved < 0.01 and sits(k, 9, 3) and pa.hp == 3, ('a %d FPS, en un pozo: espera sobre mi cabeza=%s (se mueve %.2f px); el aire al revés se lo lleva: %s'):format(fps(dt), tostring(wait), moved, where(k)))
        -- (subiendo con él encima: lo sube; con un techo que no le deja, espera quieto, también en la última casilla, donde ya no hay polvo)
        for _, roof in ipairs({ 0, 4, 3, 2 }) do
            local rock = {}; if roof > 0 then for c = 7, 11 do rock[#rock + 1] = { c, roof } end; for r = roof + 1, 12 do rock[#rock + 1] = { 8, r }; rock[#rock + 1] = { 10, r } end end
            local l3, e3 = room(20, 14, { air(LOW, 5, 6, 15, 12), iron(9, 12) }, withSwitches(rock), LINKS); local c = e3[2]
            step(l3, e3, 0.001); local p3 = player(l3, cx(9), 11 * T); step(l3, e3, 5); local ride, sway = p3.onGround and p3.standBody == c and p3.hp == 3, still(l3, e3, c, 2)
            local want = roof == 4 and 7 or roof == 3 and 6 or 5
            check('polvo_empuja', ride and sway < 0.01 and (sits(c, 9, want) or c.pressing) and not l3:collisionAt(p3.x, p3:getOuterBounds().y + 1),
                ('a %d FPS, subiéndome%s: %s, encima=%s, se mueve %.2f px, vida %d'):format(fps(dt), roof > 0 and ' con el techo en la fila ' .. roof or '', where(c), tostring(ride), sway, p3.hp))
        end
    end slow = nil
end)

-- Lanzado puede más que el polvo: cruza una columna sin hundirse, y donde para se lo lleva. De camino no se deja lanzar. Y los imanes mandan sobre el polvo
case('polvo_lanza', function()
    for _, dt in ipairs(FPS3) do slow = dt
        local level, es = room(30, 14, { air(HIGH, 10, 4, 11, 12), air(LOW, 17, 3, 18, 12), crusher(5, 7, 'right', 1) }, withSwitches({ { 19, 7 } }), LINKS); local k, dip = es[3], 0
        local far = 0
        step(level, es, 0.3); fire(level); step(level, es, 2, function() far = math.max(far, k.cc); if k.state == 'charge' then dip = math.max(dip, math.abs(k.y - cx(7))) end end)
        step(level, es, 4)
        check('polvo_lanza', dip == 0 and far == 18 and sits(k, 18, 2), ('a %d FPS: cruza sin hundirse (%.0f px) hasta la %d y allí sube: %s'):format(fps(dt), dip, far, where(k)))
        local l2, e2 = room(30, 14, { air(LOW, 4, 4, 8, 12), crusher(6, 11, 'right', 1) }, withSwitches({}), LINKS); local c = e2[2]
        step(l2, e2, 0.8); played = {}; fire(l2); step(l2, e2, 4)
        check('polvo_lanza', (played.crusherStuck or 0) >= 1 and not played.crusherAngry and sits(c, 6, 3), ('a %d FPS, de camino se queja y sigue: %s'):format(fps(dt), where(c)))
        local l3, e3 = room(30, 14, { magnet(3, 8, 'right', false, 1), air(HIGH, 8, 3, 25, 12), crusher(16, 3, 'right', 7) }, withSwitches({ { 16, 9 } }), LINKS); local m = e3[3]
        step(l3, e3, 3); local down = sits(m, 16, 8); fire(l3); step(l3, e3, 6); local stuck = sits(m, 4, 8)
        local l4, e4 = room(30, 14, { magnet(3, 8, 'right', true, 1), air(HIGH, 4, 3, 25, 12), crusher(12, 8, 'right', 7) }, withSwitches({}), LINKS); local h = e4[3]
        step(l4, e4, 6); local near = sits(h, 4, 8); fire(l4); step(l4, e4, 4)
        check('polvo_lanza', down and stuck and near and sits(h, 4, 13), ('a %d FPS, con imanes: el polvo lo baja=%s, el imán se lo lleva por dentro de la zona=%s y lo sujeta en ella=%s; apagado, se hunde: %s'):format(fps(dt), tostring(down), tostring(stuck), tostring(near), where(h)))
    end slow = nil
end)

-- Dos zonas que se tocan o se pisan, dos en fila y dos gemelos: nadie va y viene
-- (el polvo lo baja por un pozo hasta alguien que no tiene a dónde apartarse, con un imán que lo llamaría desde la casilla en la que no puede entrar: aprieta y espera, ni va ni viene)
case('polvo_iman', function()
    for _, dt in ipairs(FPS3) do slow = dt; for _, left in ipairs({ true, false }) do
        local pit = { { left and 10 or 8, 12 } }; for r = 9, 13 do if r ~= 12 then pit[#pit + 1] = { 8, r }; pit[#pit + 1] = { 10, r } end end
        local level, es = room(20, 14, { air(HIGH, 9, 4, 9, 13), left and magnet(4, 12, 'right', true, 5) or magnet(15, 12, 'left', true, 5), iron(9, 4) }, withSwitches(pit), LINKS)
        local pa, k = player(level, cx(9), 13 * T), es[3]; step(level, es, 4); local y, hp = k.y, pa.hp; local sway = still(level, es, k, 4)
        check('polvo_iman', sway < 1 and hp == 3 and pa.hp == 3, ('a %d FPS, imán a la %s: se mueve %.1f px en 4 s, vida %d'):format(1 / dt + 0.5, left and 'izquierda' or 'derecha', sway, pa.hp))
    end end slow = nil
end)
case('polvo_dos', function()
    for _, dt in ipairs(FPS3) do slow = dt
        local level, es = room(24, 14, { air(HIGH, 5, 3, 9, 7), air(LOW, 5, 8, 9, 13), iron(6, 4), iron(8, 12), air(LOW, 12, 3, 16, 7), air(HIGH, 12, 8, 16, 12), iron(13, 7), iron(15, 8),
            air(LOW, 19, 3, 21, 12), air(HIGH, 19, 3, 21, 12), iron(20, 9) }, withSwitches({}), LINKS)
        step(level, es, 5); local a, b, c, d, e = es[3], es[4], es[7], es[8], es[11]
        local sway = math.max(still(level, es, a, 1), still(level, es, b, 1), still(level, es, c, 1), still(level, es, e, 1))
        check('polvo_dos', sits(a, 6, 7) and sits(b, 8, 8) and sits(c, 13, 2) and sits(d, 15, 13) and sits(e, 20, 2) and sway == 0,
            ('a %d FPS: donde chocan dos polvos flotan %s %s; donde se separan, cada uno por su lado %s %s; pisándose, puede la baja %s; se mueven %.1f px'):format(fps(dt), where(a), where(b), where(c), where(d), where(e), sway))
        local l2, e2 = room(20, 14, { air(HIGH, 5, 3, 15, 13, 1), iron(9, 3), iron(9, 4), iron(9, 6) }, withSwitches({}), LINKS)
        step(l2, e2, 5); local down = sits(e2[2], 9, 11) and sits(e2[3], 9, 12) and sits(e2[4], 9, 13); fire(l2); step(l2, e2, 5)
        check('polvo_dos', down and sits(e2[2], 9, 2) and sits(e2[3], 9, 3) and sits(e2[4], 9, 4), ('a %d FPS, tres en fila: abajo en orden=%s; dada la vuelta, %s %s %s'):format(fps(dt), tostring(down), where(e2[2]), where(e2[3]), where(e2[4])))
        -- (gemelos: el del polvo, de camino, no se deja mover ni mueve al otro; parados los dos, el espejo de siempre)
        local function pair(c0, r0) return { type = 'crusher', col = c0, row = r0, props = { dir = 'right', id = 8, twin = 1 } } end
        local rooms = { { id = 1, col = 1, row = 1, w = 24, h = 14, entry = { 2, 13 } } }
        local l3, e3 = room(24, 14, { air(LOW, 14, 4, 20, 13, 1), pair(6, 13), pair(17, 13) }, withSwitches({}), LINKS, rooms); local p, q = e3[2], e3[3]
        local pa = player(l3, cx(4) + 10, 13 * T); stub.state.right = true; step(l3, e3, 0.9); local waited = p.cc == 6 or q.cc == 17 - (p.cc - 6)
        step(l3, e3, 4, function() return p.cc >= 8 end); clearInput(); step(l3, e3, 3)
        check('polvo_dos', waited and centred(p) and centred(q) and q.cr == 3 and q.cc == 17 - (p.cc - 6), ('a %d FPS, gemelos: el mío en %s, el suyo arriba en %s'):format(fps(dt), where(p), where(q)))
    end slow = nil
end)

-- El reinicio, con el aire dado la vuelta y todo a medias
case('polvo_reinicia', function()
    local rooms = { { id = 1, col = 1, row = 1, w = 24, h = 14, entry = { 20, 13 } } }
    local bad
    for i = 0, 15 do
        local level, es = room(24, 14, { air(HIGH, 5, 3, 15, 13, 1), iron(9, 12), iron(12, 5), iron(18, 8) }, withSwitches({ { 12, 6 } }), LINKS, rooms)
        put(level, es, 20, 13); fire(level); step(level, es, 0.1 + i * 0.2)
        Rooms.reset(level, level.rooms[1], es, level.players)
        local a, b, c = placed(es, 'crusher', 9, 12), placed(es, 'crusher', 12, 5), placed(es, 'crusher', 18, 8)
        local back = a.x == cx(9) and a.y == cx(12) and sits(b, 12, 5) and sits(c, 18, 8) and not level:signal(1)
        step(level, es, 3); local down = sits(a, 9, 13); fire(level); step(level, es, 5)
        if not (back and down and sits(a, 9, 2) and sits(b, 12, 2)) then bad = ('a los %.1f s: vuelve=%s, baja=%s, %s %s'):format(0.1 + i * 0.2, tostring(back), tostring(down), where(a), where(b)) end
    end
    check('polvo_reinicia', not bad, 'a medias de todo, vuelven a su sitio, el aire también, y la palanca vale igual: ' .. tostring(bad or 'dieciséis de dieciséis'))
end)

-- Un jugador que hace de todo entre los que suben y bajan (SEED, SECS): ni dentro de uno, ni herido, ni fuera; y ellos siempre en su columna o de lado a una casilla
case('polvo_azar', function()
    for j, dt in ipairs(FPS3) do slow = dt
        love.math.setRandomSeed((tonumber(os.getenv('SEED')) or 90) + j)
        local blocks = withSwitches({ { 12, 9 }, { 13, 9 }, { 20, 6 }, { 21, 6 }, { 8, 6 }, { 5, 10 }, { 25, 10 }, { 26, 10 }, { 16, 11 }, { 17, 10, DROP }, { 18, 10, DROP } })
        local level, es = room(30, 14, { air(HIGH, 6, 3, 11, 13, 1), air(LOW, 14, 4, 19, 13, 1), air(LOW, 22, 3, 27, 9, 2), air(HIGH, 22, 10, 27, 13), iron(7, 5), iron(10, 13), iron(15, 12), iron(18, 8), iron(23, 8), iron(26, 5) }, blocks, LINKS)
        local ks = {}; for _, e in ipairs(es) do if e.def.name == 'crusher' then ks[#ks + 1] = e end end
        local pa, deep, when, inside, longest, t, nextKey, nextFire, twice = player(level, cx(3), 13 * T), 0, '', 0, 0, 0, 0, 0, nil
        local secs = tonumber(os.getenv('SECS')) or 90
        step(level, es, secs, function()
            t = t + dt; stub.state.jump_pressed, stub.state.crouch_pressed = false, false
            if t > nextFire then nextFire = t + 0.4 + love.math.random() * 4; fire(level, love.math.random(2)) end
            if t > nextKey then
                nextKey = t + 0.1 + love.math.random() * 0.5; local way = love.math.random(5)
                stub.state.left, stub.state.right, stub.state.run = way <= 2, way == 3 or way == 4, love.math.random() < 0.4
                stub.state.jump = love.math.random() < 0.6; stub.state.jump_pressed = stub.state.jump
                stub.state.crouch_pressed = love.math.random() < 0.15; stub.state.crouch = stub.state.crouch_pressed
            end
            local q, now = pa:getOuterBounds(), 0
            for a, e in ipairs(ks) do
                local b = e:getOuterBounds()
                local d = math.min(math.min(q.x + q.w, b.x + b.w) - math.max(q.x, b.x), math.min(q.y + q.h, b.y + b.h) - math.max(q.y, b.y))
                now = math.max(now, d); if d > deep then deep, when = d, ('t %.2f %s'):format(t, where(e)) end
                for c = a + 1, #ks do if ks[c].cc == e.cc and ks[c].cr == e.cr then twice = ('t %.2f %s'):format(t, where(e)) end end
                if level:collisionAt(e.x, e.y) then twice = ('en la piedra t %.2f %s'):format(t, where(e)) end
            end
            inside = now > 12 and inside + dt or 0; longest = math.max(longest, inside)
            if pa.hp < 3 then when = ('herido a los %.2f s en (%.1f, %.1f)'):format(t, pa.x / T + 1, pa.y / T + 1); for _, e in ipairs(ks) do when = when .. ' ' .. where(e) end end
            return pa.hp < 3 or pa.dying
        end); clearInput()
        check('polvo_azar', pa.hp == 3 and longest < 1 and not twice and pa.x > T and pa.x < 29 * T and pa.y > T and pa.y < 13 * T,
            ('a %d FPS, %d s de todo: vida %d, metido como mucho %.0f px y %.1f s seguidos (%s)%s'):format(fps(dt), secs, pa.hp, deep, longest, when, twice and ' · dos en una: ' .. twice or ''))
    end slow = nil
end)
end)()

-- ── EL ENSAYO (docs/design/puzzle-rooms-caves.md): en una sala, lo que se hace mientras la Campana del Eco escucha es un ensayo; al sonar, la sala vuelve ──
do
local FPS3 = { 1 / 60, 1 / 20, 1 / 144 }
local function bell(c, r, time) return { type = 'echobell', col = c, row = r, props = { time = time or 5 } } end
local function whole(W, H, extra) local t = { { id = 1, col = 1, row = 1, w = W, h = H, entry = { 3, H - 1 } } }; for _, x in ipairs(extra or {}) do t[#t + 1] = x end return t end
local function start(level) return function(e) if e.onSoloStart then e:onSoloStart(level) end end end
local function scene(W, H, ents, blocks, links, rooms)
    local level, es = room(W, H, ents, blocks, links, rooms or whole(W, H))
    for _, e in ipairs(es) do start(level)(e) end
    return level, es
end
-- Todo lo que hay en la sala, menos la campana: lo que tiene que quedar igual
local FIELDS = { 'x', 'y', 'vx', 'vy', 'cc', 'cr', 'state', 'alive', 'dir', 'deadTimer', 'lastSig', 'run', 'warm', 'pushT', 'air', 'k' }
local function print_(level, es, rm)
    local out = {}
    for _, e in ipairs(es) do
        if e.def.name ~= 'echobell' and Rooms.holds(rm, e.x, e.y) then
            local t = { e.def.name, e.col or '-', e.row or '-' }
            for _, f in ipairs(FIELDS) do local v = e[f]; t[#t + 1] = f .. '=' .. (type(v) == 'number' and ('%.4f'):format(v) or type(v) == 'table' and 't' or tostring(v)) end
            out[#out + 1] = table.concat(t, ' ')
        end
    end
    for r = rm.row, rm.row + rm.h - 1 do for c = rm.col, rm.col + rm.w - 1 do
        local s = level.sources[r * 65536 + c]
        out[#out + 1] = c .. ',' .. r .. ':' .. level:getRaw(c, r) .. (s ~= nil and tostring(s) or '')
    end end
    return out
end
local function differ(a, b)
    for i = 1, math.max(#a, #b) do if a[i] ~= b[i] then return (a[i] or 'nada') .. '  ≠  ' .. (b[i] or 'nada') end end
end
-- Toca la campana `b` (colgada dos casillas por encima de donde está de pie) saltando debajo de ella; → la huella de la sala al acabar ese paso
local function touch(level, es, b, dt)
    local pa = level.players[1]; pa.x, pa.vx = b.x, 0
    local got
    stub.state.jump, stub.state.jump_pressed = true, true
    step(level, es, 1, function() stub.state.jump_pressed = false; if b.state == 'listen' then got = print_(level, es, level.rooms[1]); return true end end, dt)
    clearInput()
    return got
end
local function ringing(level, es, b, dt, secs) return step(level, es, secs or 40, function() return b.state ~= 'listen' end, dt) end

-- Con todo a medias (dos Aplastadores en marcha, uno llamado por un imán, el Gummy andando, una placa pisada, una caja en las manos), y liándola en el ensayo
case('ensayo_vuelve', function()
    for _, dt in ipairs(FPS3) do slow = dt
        local n, bad = 0, nil
        for i = 0, 11 do
            local level, es = scene(30, 14, { bell(10, 11, 3), crusher(8, 5, 'right', 1), crusher(20, 7, 'left', 2), magnet(28, 9, 'left', i % 2 == 0, 2), iron(16, 9), trail(4, 9, 'right', 1),
                { type = 'plate', col = 14, row = 13, props = {} }, { type = 'door', col = 24, row = 13, props = { width = 1, height = 2, id = 3, stay = false } },
                { type = 'popblock', col = 12, row = 6, props = { item = 'trampoline' } }, { type = 'box', col = 14, row = 13, props = {} }, { type = 'popspikes', col = 9, row = 9, props = { id = 2 } } },
                withSwitches({ { 18, 4, BRICK }, { 2, 10 }, { 3, 10 }, { 4, 10 }, { 5, 10 }, { 6, 10 }, { 7, 10 }, { 22, 11, 23 } }), { LINKS[1], LINKS[2], { col = 14, row = 13, to = 3 } })
            local pa = player(level, cx(10), 13 * T); step(level, es, 0.3)
            if i % 3 == 0 then require('src/world/systems/Carry').pickUp(pa, find(es, 'box')) end
            fire(level); if i % 4 > 1 then fire(level, 2) end
            step(level, es, i * 0.09)
            local b = find(es, 'echobell'); local before, carried = touch(level, es, b), pa.carrying
            -- (el ensayo: de todo, y de verdad)
            step(level, es, 0.25); fire(level); level:breakTile(18, 4); level:breakTile(22, 11)
            find(es, 'popblock'):onHeadBump(pa, level); placed(es, 'crusher', 20, 7):tryMove(level, 0, -1)
            if pa.carrying then require('src/world/systems/Carry').throw(pa, pa.carrying) else require('src/world/systems/Carry').pickUp(pa, find(es, 'box')) end
            step(level, es, 0.3 + i * 0.2); fire(level, 2)
            es[#es + 1] = Entities.create({ type = 'gummy', col = 20, row = 13, props = {} })                             -- (algo nacido en el ensayo)
            ringing(level, es, b); n = n + 1
            local why = not before and 'no escuchó' or differ(before, print_(level, es, level.rooms[1]))
            if not why and pa.carrying ~= carried then why = 'lo que llevaba en las manos no es lo de antes' end
            if not why then
                step(level, es, 2.5)
                for _, e in ipairs(es) do if e.takesCell and e.cc and not (e.state == 'rest' or e.state == 'burst') then why = 'a medias para siempre: ' .. where(e) end end
            end
            bad = bad or why and (i .. ': ' .. why)
        end
        check('ensayo_vuelve', not bad, ('a %d FPS, %d veces: %s'):format(1 / dt + 0.5, n, bad or 'al sonar, todo como al tocarla, y sigue su camino'))
    end slow = nil
end)

-- Con el AIRE dándose la vuelta (0.6.77): Aplastadores subiendo, bajando y a medio giro al tocarla, y el aire del revés durante el ensayo
case('ensayo_polvo', function()
    for _, dt in ipairs(FPS3) do slow = dt; local bad
        for i = 0, 11 do
            local level, es = scene(24, 14, { bell(20, 11, 3), { type = 'gravityzone', col = 5, row = 3, props = { kind = 'high', id = 1, corner = { col = 15, row = 13 } } }, crusher(9, 12, 'right', 8), crusher(12, 5, 'left', 8), crusher(7, 7, 'up', 8) },
                withSwitches({ { 12, 6 } }), LINKS)
            player(level, cx(20), 13 * T); step(level, es, 0.3); if i % 2 == 1 then fire(level) end; step(level, es, i * 0.12)
            local b = find(es, 'echobell'); local before, sig = touch(level, es, b), level:signal(1)
            step(level, es, 0.2 + i * 0.15); fire(level); if i % 3 == 0 then step(level, es, 0.4); fire(level) end; ringing(level, es, b)
            local why = not before and 'no escuchó' or differ(before, print_(level, es, level.rooms[1])) or level:signal(1) ~= sig and 'el aire, del revés'
            if not why then step(level, es, 5); for _, e in ipairs(es) do if e.takesCell and e.cc and e.state ~= 'rest' then why = 'a medias para siempre: ' .. where(e) end end end
            bad = bad or why and (i .. ': ' .. why)
        end
        check('ensayo_polvo', not bad, ('a %d FPS, 12 momentos: %s'):format(1 / dt + 0.5, bad or 'al sonar, el aire y los Aplastadores como al tocarla'))
    end slow = nil
end)

-- El eco le hace al Aplastador lo que tú, SI está en esa casilla en ese momento
case('ensayo_repite', function()
    for _, dt in ipairs(FPS3) do slow = dt
        for _, w in ipairs({ { 'lo sube', 0, -1, function(level, es) bump(level, es, 15, 11) end, 9 }, { 'lo baja', 0, 1, function(level, es) put(level, es, 15, 8); pound(level, es) end, 9 },
            { 'lo empuja', 1, 0, function(level, es) put(level, es, 13, 11); stub.state.right = true; step(level, es, 2, function() return es[2].cc ~= 15 end); clearInput(); step(level, es, 0.3) end, 11 } }) do
            local res = {}
            for _, moved in ipairs({ false, true }) do
                local level, es = scene(24, 12, { bell(5, 9, 5), crusher(15, w[5], 'right', 1) }, withSwitches({}), LINKS)
                local k, b = es[2], es[1]; put(level, es, 5, 11); step(level, es, 0.3)
                touch(level, es, b); step(level, es, 0.6); w[4](level, es)
                local did = k.cc - 15 == w[2] and k.cr - w[5] == w[3]
                ringing(level, es, b); local back = sits(k, 15, w[5])
                if moved then k.cc, k.x = 18, cx(18) end
                put(level, es, 3, 11); step(level, es, 6)
                res[#res + 1] = did and back and (moved and sits(k, 18, w[5]) or not moved and sits(k, 15 + w[2], w[5] + w[3])) and 'bien' or ('hecho=%s vuelve=%s %s'):format(tostring(did), tostring(back), where(k))
            end
            check('ensayo_repite', res[1] == 'bien' and res[2] == 'bien', ('a %d FPS, %s: el eco también (%s); y si ya no está ahí, nada (%s)'):format(1 / dt + 0.5, w[1], res[1], res[2]))
        end
    end slow = nil
end)

-- Subido desde abajo, se lleva a quien va encima, si le cabe la cabeza (y por un hueco de una casilla lo centra). Si no, tiembla: nunca lo aplasta
case('ensayo_sube', function()
    for _, dt in ipairs(FPS3) do slow = dt
        local bad
        for _, off in ipairs({ -40, -24, -10, 0, 10, 24, 40 }) do
            for _, ceil in ipairs({ false, 'techo', 'hueco' }) do
                local blocks = {}
                if ceil then for c = 2, 15 do if not (ceil == 'hueco' and c == 8) then for r = 5, 6 do blocks[#blocks + 1] = { c, r } end end end end
                local level, es = scene(16, 12, { crusher(8, 8) }, blocks); local k = es[1]
                local pa = player(level, cx(8) + off, 7 * T); step(level, es, 0.3)
                local on = pa.standBody == k
                for _ = 1, 2 do k:onHeadBump(nil, level); step(level, es, 0.5) end
                local q = pa:getOuterBounds(); local top = k.cr
                local fits = math.abs(q.y + q.h - (k.cr - 1) * T) <= 1 or not on
                local free = not (level:collisionAt(q.x + 2, q.y + 2) or level:collisionAt(q.x + q.w - 2, q.y + 2) or level:collisionAt(pa.x, q.y + q.h / 2))
                -- (filas 5 y 6 de techo: con él encima no puede subir; por el hueco, sí, dos veces)
                local want = on and ceil == 'techo' and 8 or on and 6 or nil
                if not on then bad = bad or off .. ': no está encima' end
                if pa.hp ~= 3 or not fits or not free or want and top ~= want then bad = bad or ('%d %s: fila %d, pies %.1f, vida %d, libre %s'):format(off, tostring(ceil), top, (q.y + q.h) / T, pa.hp, tostring(free)) end
            end
        end
        check('ensayo_sube', not bad, ('a %d FPS: %s'):format(1 / dt + 0.5, bad or 'sube con quien lleva encima dos casillas, por el hueco también; con techo, no se mueve'))
    end slow = nil
end)

-- Las placas y las rejas, como siempre también en el ensayo; y el eco las pisa
case('ensayo_placa', function()
    for _, dt in ipairs(FPS3) do slow = dt
        local level, es = scene(24, 12, { bell(5, 9, 5), { type = 'plate', col = 12, row = 11, props = {} }, { type = 'door', col = 20, row = 11, props = { width = 1, height = 2, id = 3, stay = false } } }, {}, { { col = 12, row = 11, to = 3 } })
        local b, pl, d = es[1], es[2], es[3]
        put(level, es, 5, 11); step(level, es, 0.3); touch(level, es, b); step(level, es, 0.5)
        put(level, es, 12, 11); step(level, es, 1.5); local real = pl.state == 'down' and d.k >= 1
        ringing(level, es, b); local back = pl.state == 'up'
        local pressed, opened, t = 0, 0, 0
        put(level, es, 3, 11); step(level, es, 7, function() t = t + dt; if pl.state == 'down' then pressed = pressed + dt end; if d.k >= 1 then opened = opened + dt end end)
        check('ensayo_placa', real and back and pressed > 3 and opened > 2.5 and pl.state == 'up' and d.k <= 0,
            ('a %d FPS: en el ensayo abre=%s, vuelve suelta=%s, el eco la pisa %.1f s y al irse se cierra=%s'):format(1 / dt + 0.5, tostring(real), tostring(back), pressed, tostring(d.k <= 0)))
    end slow = nil
end)

-- Un Activador solo se apunta el golpe; lo da el eco, a su hora
case('ensayo_apunta', function()
    for _, dt in ipairs(FPS3) do slow = dt
        local level, es = scene(24, 12, { bell(5, 9, 5), crusher(14, 5, 'right', 1) }, withSwitches({ { 10, 8, SW_OFF } }), { LINKS[1], { col = 10, row = 8, to = 1 } })
        local b, k = es[1], es[2]
        put(level, es, 5, 11); step(level, es, 0.3); touch(level, es, b)
        step(level, es, 1); bump(level, es, 10, 11); step(level, es, 0.2)
        local still = level:getDef(10, 8).name == 'switch_off' and sits(k, 14, 5)
        ringing(level, es, b); local still2 = level:getDef(10, 8).name == 'switch_off'
        put(level, es, 3, 11); step(level, es, 6)
        check('ensayo_apunta', still and still2 and level:getDef(10, 8).name == 'switch_on' and k.cc == 23,
            ('a %d FPS: en el ensayo no cambia=%s; el eco lo pulsa y lanza el Aplastador: %s'):format(1 / dt + 0.5, tostring(still and still2), where(k)))
    end slow = nil
end)

-- Morir o salir de la sala mientras escucha lo anula y la sala vuelve; reiniciarla, como al empezar
case('ensayo_fuera', function()
    for _, dt in ipairs(FPS3) do slow = dt
        for _, how in ipairs({ 'morir', 'salir', 'reinicio', 'cerrada' }) do
            local rooms = { { id = 1, col = 1, row = 1, w = 20, h = 12, entry = { 3, 11 } } }
            if how == 'cerrada' then rooms[2] = { id = 2, col = 21, row = 1, w = 10, h = 12, entry = { 22, 11 } } end
            local level, es = scene(30, 12, { bell(5, 9, 8), crusher(12, 6, 'right', 1) }, withSwitches({}), LINKS, rooms)
            local b, k = es[1], es[2]; local pa = player(level, cx(5), 11 * T); step(level, es, 0.3)
            k:tryMove(level, 1, 0); step(level, es, 0.5)
            local before = touch(level, es, b); step(level, es, 0.5); k:tryMove(level, 0, -1); step(level, es, 0.5)
            local moved, ok, msg = sits(k, 13, 5), nil, nil
            if how == 'morir' then pa:die(); step(level, es, 0.1)
            elseif how == 'reinicio' then Rooms.reset(level, level.rooms[1], es, level.players, { prepare = start(level) }); step(level, es, 0.1); k, b = placed(es, 'crusher', 12, 6), placed(es, 'echobell', 5, 9)
            else
                -- (asomado: aún escucha, y la puerta por la que sale no se le cierra encima)
                pa.x = 20 * T + 2; step(level, es, 0.1); local peek = b.state == 'listen' and sits(k, 13, 5)
                pa.x = cx(23); step(level, es, 0.1); moved = moved and peek
            end
            local quiet = b.state == 'idle' and not level.echoEar and not level.echoHear and #level.echoes == 0
            if how == 'reinicio' then ok = sits(k, 12, 6) elseif how == 'cerrada' then ok = sits(k, 13, 5) and level.rooms[1].closed == true
            else ok = sits(k, 13, 6) end
            level:playerHitTile(3, 3, 'head'); step(level, es, 3)
            check('ensayo_fuera', before ~= nil and moved and quiet and ok and k.cc > 13, ('a %d FPS, %s: se calla=%s, la sala=%s, y los Activadores vuelven a valer=%s'):format(1 / dt + 0.5, how, tostring(quiet), tostring(ok), tostring(k.cc > 13)))
        end
    end slow = nil
end)

-- Dos campanas en la sala: escucha una cada vez, y al tocar otra se va el eco de la primera
case('ensayo_dos', function()
    for _, dt in ipairs(FPS3) do slow = dt
        local level, es = scene(24, 12, { bell(5, 9, 4), bell(15, 9, 4), crusher(10, 8, 'right', 1) }, withSwitches({}), LINKS)
        local a, b, k = es[1], es[2], es[3]
        put(level, es, 5, 11); step(level, es, 0.3); touch(level, es, a); step(level, es, 0.5); bump(level, es, 10, 11)
        touch(level, es, b); local alone = a.state == 'listen' and b.state == 'idle'
        ringing(level, es, a); local back = sits(k, 10, 8) and #level.echoes == 1 and math.abs(level.players[1].x - cx(5)) < 6
        step(level, es, 0.2); put(level, es, 15, 11); touch(level, es, b); local gone_ = #level.echoes == 0 and b.state == 'listen'
        step(level, es, 1); ringing(level, es, b)
        local second = #level.echoes == 1 and math.abs(level.players[1].x - cx(15)) < 6 and sits(k, 10, 8)
        check('ensayo_dos', alone and back and gone_ and second, ('a %d FPS: la otra no escucha=%s, vuelve a la suya=%s, tocar la segunda despide al primer eco=%s, y suena ella=%s')
            :format(1 / dt + 0.5, tostring(alone), tostring(back), tostring(gone_), tostring(second)))
    end slow = nil
end)

-- Volver a tocarla la hace sonar antes; pero hay que haberse apartado: saltar debajo de ella no la toca otra vez
case('ensayo_otra_vez', function()
    for _, dt in ipairs(FPS3) do slow = dt
        local level, es = scene(24, 12, { bell(5, 9, 12) }, {}); local b = es[1]
        put(level, es, 5, 11); step(level, es, 0.3); touch(level, es, b); step(level, es, 1)
        headbutt(level, es, 0.8); headbutt(level, es, 0.8); local still = b.state == 'listen' and (level.cameraCut or 0) == 0
        put(level, es, 9, 11); step(level, es, 0.5); put(level, es, 5, 11); headbutt(level, es, 0.8)
        local early = b.state == 'idle' and b.echo ~= nil and b.echo.len < 9
        step(level, es, 1); headbutt(level, es, 0.8); headbutt(level, es, 0.8); local quiet = b.state == 'idle'
        put(level, es, 9, 11); put(level, es, 5, 11); headbutt(level, es, 0.8)
        check('ensayo_otra_vez', still and early and quiet and b.state == 'listen', ('a %d FPS: saltar debajo no la repite=%s; apartarse y volver la hace sonar=%s; al volver no escucha sola=%s; y otra vez, sí=%s')
            :format(1 / dt + 0.5, tostring(still), tostring(early), tostring(quiet), tostring(b.state == 'listen')))
    end slow = nil
end)

-- Lo cogido en el ensayo se queda cogido (una vida no se da dos veces), un enemigo vencido no vuelve a dar puntos, y los corazones perdidos vuelven
case('ensayo_premios', function()
    local level, es = scene(24, 12, { bell(5, 9, 4), { type = 'life', col = 12, row = 11 }, { type = 'gummy', col = 18, row = 11, props = { movement = 'static' } } }, {})
    local b, pa = es[1], nil
    put(level, es, 5, 11); pa = level.players[1]; pa.lives = 3; step(level, es, 0.3); touch(level, es, b); step(level, es, 0.4)
    put(level, es, 12, 11); step(level, es, 0.3); local lives = pa.lives
    pa:hurt(1); local hp = pa.hp; find(es, 'gummy'):dieFling(1)
    ringing(level, es, b); local g = find(es, 'gummy')
    put(level, es, 12, 11); step(level, es, 0.5)
    local alive = false; for _, e in ipairs(es) do if e.def.name == 'life' and e.alive then alive = true end end
    check('ensayo_premios', not alive and pa.lives == lives and hp == 2 and pa.hp == 3 and g and g.alive and g.counted == true,
        ('la vida no vuelve=%s (%s → %s), corazones %d → %d, el enemigo vuelve ya contado=%s'):format(tostring(not alive), tostring(lives), tostring(pa.lives), hp, pa.hp, tostring(g and g.counted)))
end)

-- Jugando al azar alrededor de la campana (saltos, culetazos, empujones), un buen rato: nunca dentro de nada, ni herido, y siempre un solo eco y una sola grabación
case('ensayo_azar', function()
    for k, dt in ipairs(FPS3) do slow = dt
        love.math.setRandomSeed((tonumber(os.getenv('SEED')) or 70) + k)
        local level, es = scene(24, 12, { bell(6, 9, 4), bell(18, 9, 5), crusher(9, 11), crusher(14, 8), crusher(12, 6, 'left', 1), { type = 'plate', col = 21, row = 11, props = {} },
            { type = 'door', col = 16, row = 11, props = { width = 1, height = 2, id = 3, stay = false } } }, withSwitches({ { 11, 9, 10 }, { 12, 9, 10 }, { 8, 8, SW_OFF } }), { LINKS[1], { col = 8, row = 8, to = 1 }, { col = 21, row = 11, to = 3 } })
        local pa, deep, longest, t, nextKey, rings, was, many, cells = player(level, cx(3), 11 * T), 0, 0, 0, 0, 0, false, false, false
        step(level, es, 120, function()
            t = t + dt; stub.state.jump_pressed, stub.state.crouch_pressed = false, false
            if t > nextKey then
                nextKey = t + 0.08 + love.math.random() * 0.5; clearInput()
                local r = love.math.random()
                if r < 0.4 then stub.state.right = true elseif r < 0.8 then stub.state.left = true end
                if love.math.random() < 0.55 then stub.state.jump, stub.state.jump_pressed = true, true elseif love.math.random() < 0.3 then stub.state.crouch_pressed = true end
            end
            if pa.dying or pa.hp < 3 then pa.hp = 3 end
            local q = pa:getOuterBounds(); local inn = level:collisionAt(pa.x, q.y + q.h / 2) or level:bodyAt(pa.x, q.y + q.h / 2) ~= nil
            deep = inn and deep + dt or 0; longest = math.max(longest, deep)
            local l = (es[1].state == 'listen' and 1 or 0) + (es[2].state == 'listen' and 1 or 0)
            many = many or l > 1 or #level.echoes > 1; if was and l == 0 then rings = rings + 1 end; was = l > 0
            local seen = {}
            for _, e in ipairs(es) do if e.takesCell and e.alive and e.cc then local key = e.cc .. ',' .. e.cr; cells = cells or seen[key] ~= nil; seen[key] = true end end
        end)
        clearInput(); step(level, es, 8)
        local rest = true; for _, e in ipairs(es) do if e.takesCell and e.alive then rest = rest and sits(e, e.cc, e.cr) end end
        check('ensayo_azar', longest < 0.5 and not many and not cells and rest and rings > 5, ('a %d FPS, 120 s: %d ensayos; metido en algo %.2f s como mucho; dos a la vez=%s; dos en una casilla=%s; todos en su sitio=%s')
            :format(1 / dt + 0.5, rings, longest, tostring(many), tostring(cells), tostring(rest)))
    end slow = nil
end)
end

-- ── Los dos niveles de las Montañas: LOS GEMELOS EN SALAS (docs/design/puzzle-rooms-mountains.md) ───────────────────────────────────────────
-- Los dos de la sala que empieza tras la columna `o`: el que se mueve, colocado en su columna `c`, y su hermano
local function twins(es, o, c)
    local a, b
    for _, e in ipairs(es) do if e.def.name == 'crusher' and e.col > o and e.col <= o + 36 then if e.col == o + c and not a then a = e else b = b or e end end end
    return a, b
end
local function up(level, es, k, r) local r0 = k.cr; return bump(level, es, k.cc, r) and k.cr == r0 - 1 end
local function is(k, o, c, r) return k.alive and k.cc == o + c and k.cr == r end
local function at2(k, o) return ('(%d,%d)'):format(k.cc - o, k.cr) end
local function letGo(level, es, o, S, g, c, r) S.must(bump(level, es, o + c, r), 'soltarlo'); S.must(step(level, es, 1.5, function() return g.state == 'walk' end), 'anda') end
-- (un salto andando, desde el borde de la casilla)
local function leap(level, es, a, b)
    if not put(level, es, a[1], a[2]) then return false end
    local pa, d = level.players[1], b[1] > a[1] and 1 or -1
    pa.x = pa.x + d * 26; step(level, es, 0.1)
    local function steer() local on = (b[1] - 0.5) * T; stub.state.right, stub.state.left = pa.x < on - 10, pa.x > on + 10 end
    stub.state.jump, stub.state.jump_pressed = true, true; steer(); step(level, es, DT); stub.state.jump_pressed = false
    step(level, es, 0.7, function() steer(); return pa.vy > -30 end)
    stub.state.jump = false; step(level, es, DT); stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, DT); stub.state.jump_pressed = false
    step(level, es, 1.4, function() steer(); return pa.onGround end)
    clearInput(); step(level, es, 0.3)
    local q = pa:getOuterBounds()
    return pa.onGround and math.floor((q.y + q.h - 2) / T) + 1 == b[2] and math.abs(pa.x - cx(b[1])) < T
end
-- `launch` = lo que los lanza (columna, fila); `out` = lo que tiene que quedar abierto; `n` = columna y fila del que empujas
local GLACIAR = {
    { o = 0, w = 22, launch = { 5, 9 }, out = { 22 }, solve = function(level, es, o, S)
        local k, b = twins(es, o, 8)
        S.must(pushTo(level, es, k, o + 7, 11, o + 11), 'empujar tres'); S.must(is(b, o, 16, 5), 'hermano ' .. at2(b, o))
        S.must(bump(level, es, o + 5, 11), 'Activador')
    end },
    { o = 22, w = 26, out = {}, solve = function(level, es, o, S)
        local k, b = twins(es, o, 5)
        S.route(level, es, o, { { 3, 11 }, { 3, 9 }, { 4, 7 }, { 5, 6 } }, 'subir')
        S.must(poundTo(level, es, k, 9), 'bajar dos'); S.must(pushTo(level, es, k, o + 4, 9, o + 7), 'dos a la derecha')
        S.must(poundTo(level, es, k, 11), 'bajar otras dos'); S.must(pushTo(level, es, k, o + 6, 11, o + 11), 'hasta el borde')
        S.must(is(b, o, 15, 11), 'hermano ' .. at2(b, o))
        S.route(level, es, o, { { 10, 11 }, { 11, 10 } }, 'al tuyo'); S.must(leap(level, es, { o + 11, 10 }, { o + 15, 10 }), 'al hermano'); S.must(leap(level, es, { o + 15, 10 }, { o + 19, 11 }), 'a la otra orilla')
    end },
    { o = 48, w = 26, launch = { 5, 9 }, out = { 26 }, solve = function(level, es, o, S)
        local k, b = twins(es, o, 8)
        S.must(pushTo(level, es, k, o + 9, 11, o + 6), 'coger distancia'); S.must(is(b, o, 22, 2), 'hermano quieto ' .. at2(b, o))
        S.must(pushTo(level, es, k, o + 5, 11, o + 11), 'cinco'); S.must(is(b, o, 17, 2), 'hermano ' .. at2(b, o))
        S.must(bump(level, es, o + 5, 11), 'Activador')
        S.route(level, es, o, { { 9, 11 }, { 11, 10 }, { 12, 9 }, { 14, 11 } }, 'pasar el muro')
    end },
    { o = 74, w = 30, launch = { 12, 11 }, out = { 14, 30 }, jumps = 0.8, solve = function(level, es, o, S)
        local k, b = twins(es, o, 10)
        S.route(level, es, o, { { 4, 11 }, { 6, 9 }, { 9, 8 } }, 'subir')
        S.must(pushTo(level, es, k, o + 11, 8, o + 6), 'cuatro a la izquierda'); S.must(is(b, o, 21, 9), 'hermano ' .. at2(b, o))
        S.route(level, es, o, { { 8, 8 }, { 6, 7 } }, 'encima'); S.must(poundTo(level, es, k, 9), 'bajar una')
        S.must(pushTo(level, es, k, o + 7, 9, o + 5), 'una más'); S.must(is(b, o, 22, 10), 'hermano ' .. at2(b, o))
        for _, r in ipairs({ 11, 11, 9, 9 }) do S.must(up(level, es, k, r), 'subirlo desde ' .. r .. ' ' .. at2(k, o)) end
        S.must(is(b, o, 22, 10) and is(k, o, 5, 5), 'sitio ' .. at2(k, o) .. at2(b, o))
        put(level, es, o + 9, 11); S.must(go(level, es, o + 12), 'placa'); step(level, es, 2)
    end },
    { o = 104, w = 35, launch = { 31, 7 }, out = { 32, 35 }, solve = function(level, es, o, S)
        local k, b = twins(es, o, 8)
        for _, r in ipairs({ 10, 10, 8, 8 }) do S.must(up(level, es, k, r), 'subirlo desde ' .. r .. ' ' .. at2(k, o)) end
        S.route(level, es, o, { { 6, 11 }, { 6, 8, 'up' }, { 3, 8, true }, { 3, 7 }, { 5, 5 }, { 7, 5, true }, { 8, 3 } }, 'subir')
        S.must(poundTo(level, es, k, 5), 'bajar una'); S.must(pushTo(level, es, k, o + 7, 5, o + 11), 'tres')
        S.must(is(b, o, 20, 11), 'hermano ' .. at2(b, o))
        S.must(leap(level, es, { o + 16, 11 }, { o + 20, 10 }), 'al hermano'); S.must(leap(level, es, { o + 20, 10 }, { o + 22, 8 }), 'a la roca'); S.must(leap(level, es, { o + 24, 9 }, { o + 26, 11 }), 'a la otra orilla')
        S.route(level, es, o, { { 26, 11 }, { 27, 9 }, { 30, 7 } }, 'a la placa')
        S.must(go(level, es, o + 31), 'placa'); step(level, es, 2); S.route(level, es, o, { { 30, 7 }, { 28, 9 } }, 'bajar'); go(level, es, o + 26); step(level, es, 0.4)
    end },
}
local function solveTwins(level, es, room, floor)
    local S = steps()
    put(level, es, room.o + 3, floor)
    local g = room.solve(level, es, room.o, S); step(level, es, 1.5)
    for _, c in ipairs(room.out) do S.must(openAt(level, es, room.o + c, floor) and openAt(level, es, room.o + c, floor - 1), 'abrir la columna ' .. c) end
    S.must(not g or g.state == 'home', 'el Gummy, en casa')
    S.must(leave(level, es, room.o + room.w + 1, 8, room.jumps), ('salir andando: se queda en %.1f,%.1f'):format(level.players[1].x / T + 1 - room.o, level.players[1].y / T + 1)); S.must(level.players[1].hp == 3, 'sin un rasguño')
    return S.ok, 'falla: ' .. tostring(S.why or 'nada')
end
local function shutNow(level, es, room, floor)
    for _, c in ipairs(room.out) do if not openAt(level, es, room.o + c, floor) then return true end end
    return false
end
for i, room in ipairs(GLACIAR) do
    case('glaciar_' .. i, function()
        local level, es = testLevel('glaciar_gemelos')
        put(level, es, room.o + 3, 11)
        shot(level, es, 'glaciar_' .. i .. '.png', room.o, room.w)
        local shut = i == 2 or shutNow(level, es, room, 11)
        local ok, what = solveTwins(level, es, room, 11)
        check('glaciar_' .. i, shut and ok, what)
    end)
end
-- Lanzarlos sin preparar nada no abre; el reinicio lo arregla
case('directo_glaciar', function()
    for i, room in ipairs(GLACIAR) do if room.launch then
        local level, es = testLevel('glaciar_gemelos')
        put(level, es, room.o + 3, 11)
        local c, r = room.o + room.launch[1], room.launch[2]
        if i == 5 then level:setSource(c, r, true) elseif i == 4 then go(level, es, c) else bump(level, es, c, 11) end
        step(level, es, 3)
        local shut = shutNow(level, es, room, 11)
        Rooms.reset(level, level.rooms[i], es, level.players); step(level, es, 0.5)
        local ok, what = solveTwins(level, es, room, 11)
        check('directo_glaciar', shut and ok, ('sala %d: sin preparar no abre=%s; reiniciada, %s'):format(i, tostring(shut), what))
    end end
end)
case('seguido_glaciar', function()
    local level, es = testLevel('glaciar_gemelos')
    for i, room in ipairs(GLACIAR) do
        local ok, what = solveTwins(level, es, room, 11)
        check('seguido_glaciar', ok, ('sala %d, tras las anteriores: %s'):format(i, what))
    end
end)
case('lento_glaciar', function()
    slow = 1 / 20
    local ok, err = pcall(function() for i = 1, 5 do cases['glaciar_' .. i]() end end)
    slow = nil
    check('lento_glaciar', ok, 'los del Glaciar, a 20 FPS' .. (ok and '' or ': ' .. tostring(err)))
end)
-- La DISTANCIA manda: colocados en todos los sitios sin cambiarla y lanzados (en la 3, los del suelo de este lado del pilar: no hay quien lo suba), solo la sala 1 se abre (y en una sola columna); las demás, nunca
case('unica_glaciar', function()
    for i, n in pairs({ [1] = { 8, 11, 18, 5 }, [3] = { 8, 11, 22, 2 }, [4] = { 10, 8, 19, 9 }, [5] = { 8, 8, 23, 10 } }) do
        local room = GLACIAR[i]
        local level, es = testLevel('glaciar_gemelos'); put(level, es, room.o + 3, 11); step(level, es, 0.2)
        local tried, open = 0, {}
        for c = 2, room.w - 1 do for r = 2, 11 do
            local c2, r2 = n[1] + n[3] - c, r + n[4] - n[2]
            if (i ~= 3 or c < 12 and r == 11) and c2 >= 2 and c2 < room.w and r2 >= 2 and r2 <= 11 and level:getDef(room.o + c, r).collision ~= 'solid' and level:getDef(room.o + c2, r2).collision ~= 'solid' then
                Rooms.reset(level, level.rooms[i], es, level.players); step(level, es, 2 * DT)
                local a, b = twins(es, room.o, n[1])
                for _, m in ipairs({ { a, c, r }, { b, c2, r2 } }) do m[1].cc, m[1].cr, m[1].x, m[1].y = room.o + m[2], m[3], cx(room.o + m[2]), cx(m[3]) end
                step(level, es, 2 * DT)
                if i <= 1 or i == 3 then level:hitTile(room.o + 5, 9, 'head') else level:setSource(room.o + room.launch[1], room.launch[2], true) end
                step(level, es, 3); tried = tried + 1
                if not shutNow(level, es, room, 11) then open[#open + 1] = c .. ',' .. r end
            end
        end end
        local want = true
        for _, p in ipairs(open) do want = want and i == 1 and p:match('^10,') ~= nil end
        check('unica_glaciar', tried > 3 and want and (#open > 0) == (i == 1), ('sala %d: %d colocaciones con la distancia de siempre; abren: %s'):format(i, tried, #open == 0 and 'ninguna' or table.concat(open, ' · ')))
    end
end)
-- La grieta de la 2: ni corriendo se salta, y quien se cae sale por donde vino
case('grieta_glaciar', function()
    local o, far = 22, 0
    for _, dt in ipairs(FPS) do slow = dt
        for i = 0, 7 do
            local level, es = testLevel('glaciar_gemelos'); put(level, es, o + 4, 11)
            local pa = level.players[1]
            stub.state.right, stub.state.run = true, true
            step(level, es, 3, function() return pa.x > (o + 10) * T - 30 + i * 6 end)
            stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, DT); stub.state.jump_pressed = false
            step(level, es, 0.7, function() return pa.vy > -30 end); stub.state.jump = false; step(level, es, DT)
            stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, DT); stub.state.jump_pressed = false
            step(level, es, 2.5, function() return pa.onGround end); clearInput()
            far = math.max(far, pa.x / T + 1 - o)
        end
        local level, es = testLevel('glaciar_gemelos'); put(level, es, o + 14, 15)
        local ok, leg = route(level, es, o, { { 14, 15 }, { 11, 13 }, { 10, 11 } })
        check('grieta_glaciar', ok, 'del fondo se sale por la izquierda: ' .. tostring(leg or 'sí'))
        local out = false
        for _, from in ipairs({ { 18, 15 }, { 17, 15 }, { 11, 13 } }) do out = out or hop(level, es, { o + from[1], from[2] }, { o + 19, 11 }) end
        check('grieta_glaciar', not out, 'por la derecha no')
    end slow = nil
    check('grieta_glaciar', far < 19, ('corriendo se llega, como mucho, a la columna %.1f (la otra orilla, en la 19)'):format(far))
end)
-- Los ATAJOS de la revisión. Un doble salto TARDÍO (salir andando del borde, caer un poco, saltar y volver a saltar lo más tarde posible) cruza 7 casillas a la misma altura, y más desde lo alto:
-- en la 2, ni así, a ningún ritmo de pantalla; en la 5 se llega a la roca, pero el hermano sin bajar se queda contra la suya y el muro sigue entero
case('atajo_glaciar', function()
    for _, fps in ipairs({ 60, 20, 144, 240 }) do
        local dt, o, far, n = 1 / fps, 22, 0, 0; slow = dt
        for off = 40, 88, fps > 60 and 8 or 6 do for t2 = 0.5, 0.7, fps > 60 and 0.05 or 0.04 do
            local level, es = testLevel('glaciar_gemelos'); put(level, es, o + 5, 11)
            local pa, edge = level.players[1], (o + 10) * T; pa.invT = 0
            stub.state.right, stub.state.run = true, true
            step(level, es, 3, function() return pa.x - 19.44 > edge + off - 266 * dt end)
            stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, dt); stub.state.jump_pressed = false
            step(level, es, t2, function() return pa.onGround end); stub.state.jump = false; step(level, es, dt)
            stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, dt); stub.state.jump_pressed = false
            step(level, es, 1.5, function() local q = pa:getOuterBounds(); if q.y + q.h <= 11 * T + 1 then far = math.max(far, q.x + q.w - edge) end return pa.onGround end); clearInput(); n = n + 1
        end end
        check('atajo_glaciar', far > 5 * T and far < 7.7 * T, ('sala 2, a %d FPS: %d saltos tardíos; el que más, %.2f casillas de las 8'):format(fps, n, far / T))
    end slow = nil
    local level, es = testLevel('glaciar_gemelos'); local o, S = 104, steps(); put(level, es, o + 3, 11)
    local k, b = twins(es, o, 8)
    for _, r in ipairs({ 10, 10, 8 }) do S.must(up(level, es, k, r), 'subirlo') end
    S.route(level, es, o, { { 6, 11 }, { 6, 8, 'up' }, { 3, 8, true }, { 3, 7 }, { 5, 5 } }, 'subir'); S.must(pushTo(level, es, k, o + 7, 5, o + 13), 'cinco'); S.must(is(b, o, 23, 10), 'el hermano, quieto ' .. at2(b, o))
    put(level, es, o + 30, 7); S.must(go(level, es, o + 31), 'placa'); step(level, es, 3)
    check('atajo_glaciar', S.ok and not openAt(level, es, o + 32, 11) and openAt(level, es, o + 35, 11), ('sala 5, sin bajarlo: el tuyo abre la puerta y el muro sigue entero (%s) %s'):format(at2(b, o), tostring(S.why)))
end)

-- (`free` = la columna desde la que se suelta al Gummy)
local EXPEDICION = {
    { o = 0, w = 24, out = { 24 }, free = 18, solve = function(level, es, o, S)
        local k, b = twins(es, o, 6)
        local g = placed(es, 'trailgummy', o + 3, 7)
        S.route(level, es, o, { { 4, 13 }, { 5, 11 } }, 'subir')
        S.must(pushTo(level, es, k, o + 5, 11, o + 11), 'cinco'); S.must(poundTo(level, es, k, 13), 'bajar dos'); S.must(is(b, o, 13, 8), 'hermano ' .. at2(b, o))
        letGo(level, es, o, S, g, 18, 13); gone(level, es, g); return g
    end },
    { o = 24, w = 24, out = { 24 }, free = 19, solve = function(level, es, o, S)
        local k, b = twins(es, o, 6)
        local g = placed(es, 'trailgummy', o + 3, 5)
        S.must(up(level, es, k, 13) and up(level, es, k, 13), 'subir dos'); S.must(is(b, o, 18, 2), 'hermano ' .. at2(b, o))
        S.route(level, es, o, { { 9, 13 }, { 8, 11 }, { 4, 9, true } }, 'subir'); S.route(level, es, o, { { 5, 13 }, { 5, 11 }, { 4, 9 }, { 6, 8 } }, 'encima')
        S.must(poundTo(level, es, k, 11), 'bajar dos'); S.must(pushTo(level, es, k, o + 5, 11, o + 15), 'nueve'); S.must(is(b, o, 9, 4), 'hermano ' .. at2(b, o))
        S.must(poundTo(level, es, k, 13), 'bajar otras dos'); S.must(is(b, o, 9, 6), 'hermano ' .. at2(b, o))
        letGo(level, es, o, S, g, 19, 13); gone(level, es, g); return g
    end },
    { o = 48, w = 26, out = { 26 }, free = 24, solve = function(level, es, o, S)
        local k, b = twins(es, o, 5)
        local g = placed(es, 'trailgummy', o + 3, 7)
        S.route(level, es, o, { { 4, 13 }, { 4, 11 } }, 'subir')
        S.must(pushTo(level, es, k, o + 4, 11, o + 7), 'dos'); S.must(poundTo(level, es, k, 12), 'bajar una')
        S.must(pushTo(level, es, k, o + 6, 12, o + 11), 'cuatro'); S.must(poundTo(level, es, k, 13), 'bajar otra'); S.must(is(b, o, 13, 8), 'hermano ' .. at2(b, o))
        S.must(pushTo(level, es, k, o + 10, 13, o + 13), 'hasta la placa'); S.must(is(b, o, 13, 8), 'hermano quieto ' .. at2(b, o))
        letGo(level, es, o, S, g, 24, 13); S.must(go(level, es, o + 20), 'a la otra placa'); gone(level, es, g); return g
    end },
    { o = 74, w = 30, out = { 30 }, free = 5, solve = function(level, es, o, S)
        local k, b = twins(es, o, 15)
        local g = placed(es, 'trailgummy', o + 3, 5)
        S.must(pushTo(level, es, k, o + 14, 9, o + 21), 'seis'); S.must(poundTo(level, es, k, 11), 'bajar dos'); S.must(is(b, o, 9, 6), 'hermano ' .. at2(b, o))
        letGo(level, es, o, S, g, 5, 13)
        S.must(step(level, es, 9, function() return g.x > cx(o + 13) end), 'pasa el primero')
        S.must(up(level, es, k, 13) and up(level, es, k, 13), 'subir dos')
        S.route(level, es, o, { { 23, 13 }, { 24, 11 }, { 22, 9 } }, 'subir')
        S.must(pushTo(level, es, k, o + 22, 9, o + 10), 'once'); S.must(poundTo(level, es, k, 11), 'bajar dos'); S.must(is(b, o, 20, 6), 'hermano ' .. at2(b, o))
        step(level, es, 20); S.must(g.state == 'walk', 'sigue marcando el paso')
        S.must(bump(level, es, o + 27, 13), 'girar la flecha'); gone(level, es, g); return g
    end },
    { o = 104, w = 32, out = { 32 }, free = 5, solve = function(level, es, o, S)
        local k, b = twins(es, o, 14)
        local g = placed(es, 'trailgummy', o + 3, 5)
        S.must(pushTo(level, es, k, o + 13, 9, o + 20), 'seis'); S.must(poundTo(level, es, k, 11), 'bajar dos'); S.must(is(b, o, 9, 6), 'hermano ' .. at2(b, o))
        letGo(level, es, o, S, g, 5, 13)
        S.must(step(level, es, 9, function() return g.x > cx(o + 14) end), 'pasa el puente')
        S.must(up(level, es, k, 13) and up(level, es, k, 13) and up(level, es, k, 11), 'subir tres ' .. at2(k, o)); S.must(is(b, o, 9, 4), 'hermano ' .. at2(b, o))
        S.route(level, es, o, { { 27, 13 }, { 29, 11 } }, 'a la repisa'); S.must(go(level, es, o + 30), 'placa'); step(level, es, 2)
        gone(level, es, g); return g
    end },
}
for i, room in ipairs(EXPEDICION) do
    case('expedicion_' .. i, function()
        local level, es = testLevel('expedicion_gummy')
        put(level, es, room.o + 3, 13)
        shot(level, es, 'expedicion_' .. i .. '.png', room.o, room.w)
        local shut = shutNow(level, es, room, 13)
        local ok, what = solveTwins(level, es, room, 13)
        check('expedicion_' .. i, shut and ok, what)
    end)
end
-- Soltarlo sin preparar nada: explota (en la 4 y la 5, en el primer agujero), no se pierde nada, y se resuelve sin reiniciar
case('directo_expedicion', function()
    for i, room in ipairs(EXPEDICION) do
        local level, es = testLevel('expedicion_gummy')
        put(level, es, room.o + 3, 13)
        local g = placed(es, 'trailgummy', room.o + 3, (i == 1 or i == 3) and 7 or 5)
        bump(level, es, room.o + room.free, 13); gone(level, es, g)
        local lost, shut = g.state == 'boom', shutNow(level, es, room, 13)
        step(level, es, 1.5)
        local ok, what = solveTwins(level, es, room, 13)
        check('directo_expedicion', lost and shut and ok, ('sala %d: sin preparar explota=%s; luego, %s'):format(i, tostring(lost and shut), what))
    end
end)
-- La 4 sin usar las flechas (la de vuelta, girada antes de soltarlo): ni con un jugador que va de un sitio a otro sin andar da tiempo a llevar el puente
case('prisa_expedicion', function()
    local o = EXPEDICION[4].o
    local level, es = testLevel('expedicion_gummy'); put(level, es, o + 3, 13)
    local k = twins(es, o, 15)
    local g = placed(es, 'trailgummy', o + 3, 5)
    pushTo(level, es, k, o + 14, 9, o + 21); poundTo(level, es, k, 11)
    bump(level, es, o + 27, 13); bump(level, es, o + 5, 13)
    step(level, es, 9, function() return g.x > cx(o + 10) end)
    up(level, es, k, 13); up(level, es, k, 13); pushTo(level, es, k, o + 22, 9, o + 10); poundTo(level, es, k, 11)
    local b = select(2, twins(es, o, 15))
    check('prisa_expedicion', is(b, o, 20, 6) and g.state ~= 'walk' and g.state ~= 'home' and shutNow(level, es, EXPEDICION[4], 13),
        ('puesto el segundo puente %s, el Gummy ya se ha perdido: %s'):format(at2(b, o), at(g)))
end)
case('seguido_expedicion', function()
    local level, es = testLevel('expedicion_gummy')
    for i, room in ipairs(EXPEDICION) do
        local ok, what = solveTwins(level, es, room, 13)
        check('seguido_expedicion', ok, ('sala %d, tras las anteriores: %s'):format(i, what))
    end
end)
case('lento_expedicion', function()
    slow = 1 / 20
    local ok, err = pcall(function() for i = 1, 5 do cases['expedicion_' .. i]() end end)
    slow = nil
    check('lento_expedicion', ok, 'los de la Expedición, a 20 FPS' .. (ok and '' or ': ' .. tostring(err)))
end)
-- EL TELEFÉRICO VIEJO (5-2): la cueva de la vida extra, por dentro. A ella se llega desde la otra cabina, cuando está abajo, o dejándose caer pegado
-- al risco; la cabina vieja baja a la salida secreta, y a quien se cae por el hueco lo vuelve a subir
case('cabina_vieja', function()
    local function cabins(es)
        local old, other
        for _, e in ipairs(es) do if e.def.name == 'cablecar' then if e.col == 67 then old = e elseif e.col == 98 then other = e end end end
        return old, other
    end
    for _, how in ipairs({ 'andando', 'corriendo', 'pegado a la pared' }) do
        local n, good, why = 0, 0, ''
        for _, dt in ipairs(FPS) do slow = dt
            for i = 0, 9 do
                local level, es = testLevel('el_teleferico')
                local _, car = cabins(es)
                local pa
                if how:find('pared') then
                    pa = player(level, cx(72), 7 * T); step(level, es, 0.2)
                    stub.state.right = true; step(level, es, 1.5, function() return not pa.onGround end); step(level, es, 0.02 * i); stub.state.right, stub.state.left = false, true
                else
                    pa = player(level, cx(71), 17 * T); step(level, es, 0.2)
                    step(level, es, 30, function() return car:cabinPos(1) < cx(78) + 6 end)
                    local x, y = car:cabinPos(1); local b = pa:getOuterBounds()
                    pa.x, pa.y = x - 40 - i * 7, pa.y + (y + 100) - (b.y + b.h) - 2; pa.vx, pa.vy = 0, 0; step(level, es, 0.15)
                    stub.state.left, stub.state.run = true, how == 'corriendo'; step(level, es, 0.05)
                    stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, DT); stub.state.jump_pressed = false
                    step(level, es, 0.7, function() return pa.vy > -30 end); stub.state.jump = false; step(level, es, DT)
                    stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, DT); stub.state.jump_pressed = false
                end
                step(level, es, 3, function() return pa.onGround or pa.hp < 3 end); clearInput(); step(level, es, 0.1)
                n = n + 1
                if pa.x < 73.2 * T and pa.y > 16 * T and pa.hp == 3 and pa.onGround then good = good + 1 else why = (' (%s, a %d FPS)'):format(at({ x = pa.x, y = pa.y, state = i }), 1 / dt + 0.5) end
            end
        end slow = nil
        check('cabina_vieja', good == n, ('a la cueva, %s: %d de %d%s'):format(how, good, n, why))
    end
    for _, dt in ipairs(FPS) do slow = dt
        local level, es = testLevel('el_teleferico'); local car = cabins(es)
        put(level, es, 69, 17); local pa = level.players[1]
        step(level, es, 30, function() return car:cabinPos(1) > cx(67) - 2 end); step(level, es, 0.1)
        stub.state.left = true; step(level, es, 1.0, function() return pa.x < cx(67) end); clearInput()
        local rode = step(level, es, 12, function() return pa.y > 22 * T and pa.onGround end); step(level, es, 0.8)
        if dt < 0.02 then shot(level, es, 'cabina_vieja.png', 55, 30) end
        stub.state.right = true
        local out = step(level, es, 4, function() local q = pa:getOuterBounds(); return level:triggerInBox(q.x, q.y, q.w, q.h, 'secret_exit') end); clearInput()
        local l2, e2 = testLevel('el_teleferico'); local c2 = cabins(e2)
        local p2 = player(l2, cx(66), 23 * T); step(l2, e2, 0.3)
        step(l2, e2, 30, function() return c2:cabinPos(1) < cx(63) + 2 end); stub.state.left = true; step(l2, e2, 1.2, function() return p2.x < cx(63.6) end); clearInput()
        step(l2, e2, 9, function() return p2.y < 17 * T and c2:cabinPos(1) > cx(67) - 2 end); stub.state.right = true; step(l2, e2, 1.2); clearInput()
        check('cabina_vieja', rode and out and pa.hp == 3 and p2.x > cx(69) and p2.y < 18 * T and p2.hp == 3,
            ('a %d FPS: baja=%s, salida secreta=%s; del fondo se vuelve a subir: columna %.1f, fila %.1f'):format(1 / dt + 0.5, tostring(rode), tostring(out), p2.x / T + 1, p2.y / T + 1))
    end slow = nil
end)
-- (lo de siempre sigue en su sitio: la partida recuerda las vidas por su posición en la lista, y lo nuevo va al final)
case('vida_teleferico', function()
    local lv = json.decode(love.filesystem.read('assets/levels/el_teleferico.json'))
    local n; for i, e in ipairs(lv.entities) do if e.type == 'extralife' then n = i end end
    local k = #lv.entities
    check('vida_teleferico', n == 10 and lv.entities[n].col == 71 and lv.entities[n].row == 17 and lv.entities[k].type == 'cablecar', ('la vida extra sigue siendo la %s'):format(tostring(n)))
end)

-- EL ICEBERG HUECO (6-2): la boca que guarda el Soplón del segundo témpano. Se entra hacia la izquierda, saltando desde el témpano (o dejándose caer pegado al
-- hielo, o nadando); dentro, la salida secreta; y de vuelta, nadando
case('iceberg_hueco', function()
    local function touched(level, pa) local q = pa:getOuterBounds(); return level:triggerInBox(q.x, q.y, q.w, q.h, 'secret_exit') end
    for _, dt in ipairs(FPS) do slow = dt
        -- (0.6.82: con los cuatro Soplones del usuario el camino es DEJARSE CAER desde lo alto, pegado al hielo; desde el témpano y nadando, contra el aire, casi
        --  nunca: ya no se piden, solo se cuentan con WAYS=1)
        for _, way in ipairs(os.getenv('WAYS') and { { 'desde el témpano', 0 }, { 'dejándose caer desde lo alto', 4 }, { 'desde el agua, nadando', 0 } } or { { 'dejándose caer desde lo alto', 4 } }) do local how, least = way[1], way[2]
            local good, n, hurt, why = 0, 0, 0, ''
            for i = 0, 9 do
                local level, es = testLevel('tempanos_a_la_deriva'); local pa
                if how:find('caer') then
                    pa = player(level, cx(49), 11 * T); step(level, es, 0.2 + i * 0.13); stub.state.right, stub.state.run = true, i % 2 == 0
                    step(level, es, 1.5, function() return not pa.onGround end); step(level, es, 0.03 * i)
                elseif how:find('témpano') then
                    pa = player(level, cx(52) + i * 6, 15 * T); step(level, es, 0.6 + 0.35 * i)
                else pa = player(level, cx(51) + (i % 5) * 8, 18 * T) end
                clearInput(); stub.state.left = true
                local t = 0
                local ok = step(level, es, 12, function() t = t + dt
                    -- (salta cuando pisa algo fuera de la cueva; el segundo, arriba)
                    if how:find('témpano') and pa.x > 50.2 * T then
                        local want = pa.onGround or (pa.vy > -60 and pa.vy < 60 and t > 0.1)
                        stub.state.jump_pressed = want and not stub.state.jump_pressed or false; stub.state.jump = true
                    elseif how:find('agua') then local k = t % (0.3 + 0.05 * (i % 5)); stub.state.jump_pressed = k < dt; stub.state.jump = k < 0.25
                    else stub.state.jump, stub.state.jump_pressed = false, false end
                    return touched(level, pa) or pa.dying end)
                clearInput(); n = n + 1
                if ok and touched(level, pa) and not pa.dying then good = good + 1 else why = (' %d: %.1f,%.1f hp %d'):format(i, pa.x / T + 1, pa.y / T + 1, pa.hp) end
                if pa.hp < 3 then hurt = hurt + 1 end
            end
            check('iceberg_hueco', good >= least, ('a %d FPS, %s: %d de %d (con daño %d)%s'):format(1 / dt + 0.5, how, good, n, hurt, why))
        end
        -- salir: de la boca a la otra orilla, con el témpano ya lejos, nadando (el agua de fuera tiene sus peligros, al azar: casi siempre)
        local out, last = 0, ''
        for seed = 1, 6 do love.math.setRandomSeed(seed); math.randomseed(seed)
            local level, es = testLevel('tempanos_a_la_deriva'); local pa = player(level, cx(48), 16 * T); step(level, es, 0.3)
            for _, e in ipairs(es) do if e.def.name == 'iceberg' and e.col == 52 then e.x = cx(58) end end
            stub.state.right, stub.state.run = true, true; local k, best = 0, 0
            step(level, es, 14, function() k = k + 1; stub.state.jump_pressed = k % 14 == 0; stub.state.jump = k % 14 < 7; best = math.max(best, pa.x / T + 1); return pa.x > 60 * T and pa.onGround or pa.dying end); clearInput()
            if pa.x > 60 * T and not pa.dying then out = out + 1 else last = (', %d: columna %.1f, hp %d'):format(seed, best, pa.hp) end
        end
        check('iceberg_hueco', out >= 4, ('a %d FPS, salir nadando sin témpano: %d de 6%s'):format(1 / dt + 0.5, out, last))
        if dt < 0.02 then local l2, e2 = testLevel('tempanos_a_la_deriva'); player(l2, cx(48), 16 * T); step(l2, e2, 0.4); shot(l2, e2, 'iceberg_hueco.png', 36, 30) end
    end slow = nil
end)
-- LAS CHARCAS DE 6-2: de ninguna se queda uno sin salir, estén donde estén los témpanos (el usuario, 2026-12-30: los Soplones los llevaban contra la orilla y
-- tapaban la salida). Desde el fondo de cada columna, andando por él hasta el trampolín (o los escalones) y saltando hacia la orilla al salir del agua; quien
-- no sale a la primera prueba otra vez, a brazadas de otro ritmo. { columnas, hacia dónde se sale }
for i, pool in ipairs({ { 33, 41, -1 }, { 51, 61, 1 }, { 83, 98, -1 }, { 128, 139, -1 }, { 145, 155, 1 } }) do
    case('charcas_tempanos_' .. i, function()
        for _, dt in ipairs({ 1 / 60, 1 / 20 }) do slow = dt
            local out, n, why, dir = 0, 0, '', pool[3]
            for col = pool[1], pool[2], 2 do for _, wait in ipairs({ 0.2, 9 }) do
                local ok = false
                local level, es = testLevel('tempanos_a_la_deriva'); step(level, es, wait)
                local r = 21; while level:collisionAt(cx(col), (r - 1.5) * T) do r = r - 1 end
                local pa = player(level, cx(col), (r - 1) * T)
                for _, every in ipairs({ false, 0.4, false, 0.55, false }) do if not ok and not pa.dying then
                    local k = 0
                    step(level, es, 5, function() k = k + dt; stub.state[dir > 0 and 'right' or 'left'] = true
                        local b = pa:getOuterBounds(); local feet = b.y + b.h
                        local stroke = every and k >= every or not every and k > 0.25 and feet < 17.3 * T and (pa.vy or 0) > -150
                        stub.state.jump_pressed = stroke; if stroke then k = 0 end
                        stub.state.jump = k < 0.25
                        ok = pa.onGround and feet <= 16 * T + 2 and (dir > 0 and pa.x > pool[2] * T or dir < 0 and pa.x < (pool[1] - 1) * T); return ok or pa.dying end); clearInput()
                end end
                n = n + 1; if ok and not pa.dying then out = out + 1 else why = why .. (' %d/%.0fs: %.1f,%.1f hp%d'):format(col, wait, pa.x / T + 1, pa.y / T + 1, pa.hp) end
            end end
            -- (las dos primeras, casi siempre — de 10 a 12 de 12 —; en las otras los peces globo se ponen en medio y muerden, al azar: este nadador es torpe y basta con que
            --  salga la mitad de las veces — con el código de antes, 9 a 13 de 12 a 16, lo mismo —; sin salida son 0)
            check('charcas_tempanos_' .. i, out >= n * (i <= 2 and 0.75 or 0.5), ('a %d FPS, columnas %d-%d: salen %d de %d%s'):format(1 / dt + 0.5, pool[1], pool[2], out, n, why))
            if i == 2 and dt < 0.02 then local l2, e2 = testLevel('tempanos_a_la_deriva'); player(l2, cx(57), 20 * T); step(l2, e2, 14); shot(l2, e2, 'charca_tempanos.png', 40, 30) end
        end slow = nil
    end)
end
-- (lo de siempre sigue en su sitio: la partida recuerda las vidas por su posición en la lista, y lo nuevo va al final)
case('vida_tempanos', function()
    local lv = json.decode(love.filesystem.read('assets/levels/tempanos_a_la_deriva.json'))
    local where = {}; for i, e in ipairs(lv.entities) do if e.type == 'extralife' then where[#where + 1] = ('%d:%d,%d'):format(i, e.col, e.row) end end
    check('vida_tempanos', table.concat(where, ' ') == '12:78,16', 'las vidas extra: ' .. table.concat(where, ' '))
end)

-- LA CÁMARA INUNDADA (7-1): los escalones bajo la repisa del Soplón, al fondo del estanque. Se entra desde cualquier sitio del estanque; dentro, la salida
-- secreta; y sin tocarla se vuelve arriba (a la derecha del todo, subiendo pegado a la pared)
-- (volver: basta con 2 de 5. El camino existe si alguien lo hace; este nadador es torpe, los bichos del estanque van al azar y a los 32 s se queda sin aire)
case('campanario_ahogado', function()
    local function touched(level, pa) local q = pa:getOuterBounds(); return level:triggerInBox(q.x, q.y, q.w, q.h, 'secret_exit') end
    for _, dt in ipairs(FPS) do slow = dt
        local good, back, hp, secs, why = 0, 0, 9, 0, ''
        for i = 0, 9 do
            local level, es = testLevel('cavernas_cristal'); local pa = player(level, cx(161 + (i % 5) * 1.2), 21 * T); step(level, es, 0.2)
            local t, k = 0, 9
            -- (hacia la columna `c`; `every` = una brazada cada tantos segundos)
            local function swim(c, most, done, every)
                k = 9
                step(level, es, most, function() t = t + dt; k = k + dt; stub.state.right, stub.state.left = pa.x < cx(c) - 6, pa.x > cx(c) + 6
                    stub.state.jump_pressed = false; if every and k >= every then k = 0; stub.state.jump_pressed = true end
                    stub.state.jump = every ~= nil and k < 0.25; return pa.dying or done() end)
            end
            swim(165.9, 9, function() return pa.y > 26.9 * T and math.abs(pa.x - cx(165.9)) < 12 end); swim(167.4, 1.2, function() return false end)
            swim(162.5, 9, function() return math.abs(pa.x - cx(162.5)) < 10 end)
            local inside = pa.y > 31 * T
            if i < 5 then
                swim(160, 5, function() return touched(level, pa) end)
                if touched(level, pa) and not pa.dying then good = good + 1 else why = why .. (' %d: %.1f,%.1f'):format(i, pa.x / T + 0.5, pa.y / T + 1) end
            else
                local up = false
                for try = 1, 4 do if not up then
                    swim(168, 8, function() return pa.x > cx(167.7) and pa.onGround end, 0.5)
                    swim(165.3, 2.5, function() return pa.x < cx(165.6) and pa.y < 28 * T end, 0.35 + 0.05 * try)
                    up = pa.x < cx(165.8) and pa.y < 28.2 * T
                end end
                if inside and up and not pa.dying then back = back + 1 else why = why .. (' vuelta %d: %.1f,%.1f'):format(i, pa.x / T + 0.5, pa.y / T + 1) end
            end
            secs = math.max(secs, t); clearInput(); hp = math.min(hp, pa.hp)
        end
        check('campanario_ahogado', good == 5 and back >= 2, ('a %d FPS: entra %d de 5, vuelve arriba %d de 5; %.1f s como mucho, vida mínima %d%s'):format(1 / dt + 0.5, good, back, secs, hp, why))
        if dt < 0.02 then local l2, e2 = testLevel('cavernas_cristal'); player(l2, cx(165), 25 * T); step(l2, e2, 0.4); shot(l2, e2, 'campanario_ahogado.png', 153, 22) end
    end slow = nil
end)
case('vida_cavernas', function()
    local lv = json.decode(love.filesystem.read('assets/levels/cavernas_cristal.json'))
    local where = {}; for i, e in ipairs(lv.entities) do if e.type == 'extralife' then where[#where + 1] = ('%d:%d,%d'):format(i, e.col, e.row) end end
    check('vida_cavernas', table.concat(where, ' ') == '24:152,26 50:117,11 69:192,30', 'las vidas extra: ' .. table.concat(where, ' '))
end)

-- EL GRAN TELESCOPIO (8-3): un tubo hueco que sale de la azotea hacia la izquierda, con la salida secreta al fondo. Se entra desde toda la azotea y desde los últimos
-- cristales de la torre; de él se sale andando; su costado se abre cuando entras; y a quien sube y sigue hacia la derecha no le estorba
case('gran_telescopio', function()
    local function touched(level, pa) local q = pa:getOuterBounds(); return level:triggerInBox(q.x, q.y, q.w, q.h, 'secret_exit') end
    -- (hacia un lado hasta `done`, saltando si algo le para; con el doble salto cuando empieza a caer)
    local function go(level, es, pa, dir, most, done)
        local lastX, still = pa.x, 0
        local ok = step(level, es, most, function()
            stub.state.right, stub.state.left = dir > 0, dir < 0; stub.state.jump_pressed = false
            still = math.abs(pa.x - lastX) < 0.5 and still + 1 or 0; lastX = pa.x
            -- (el hueco de la torre se salta desde su borde)
            local edge = pa.onGround and (dir < 0 and math.abs(pa.x - cx(72.7)) < 16 or dir > 0 and math.abs(pa.x - cx(69.1)) < 30)
            local over = not pa.onGround and pa.vy >= 0 and pa.jumpsLeft == 1 and (still > 2 or pa.x > cx(69.4) and pa.x < cx(72.6))
            if edge or over or pa.onGround and still > 2 then stub.state.jump_pressed = true end
            stub.state.jump = pa.vy < 0; return done() end)
        clearInput(); return ok
    end
    -- (de los cristales de más arriba a la azotea: el doble salto entero, en el sitio)
    local function climb(level, es, pa)
        for _ = 1, 2 do
            stub.state.jump_pressed, stub.state.jump = true, true; step(level, es, 0.01); stub.state.jump_pressed = false
            step(level, es, 1, function() return pa.vy >= 0 end)
        end
        clearInput()
    end
    for _, dt in ipairs(FPS) do slow = dt
        local good, out, right, why = 0, 0, 0, ''
        -- (desde los cristales, solo a 60: a 20 FPS sus tres casillas piden el doble salto perfecto, y eso es de la torre de siempre)
        local from = { { 68.2, 5 }, { 69, 5 }, { 76, 5 }, { 81, 5 }, dt < 0.02 and { 71, 8 } or { 74, 5 } }
        for _, at in ipairs(from) do
            local level, es = testLevel('observatorio_estelar'); local pa = player(level, cx(at[1]), at[2] * T); step(level, es, 0.3)
            if at[2] == 8 then climb(level, es, pa) end
            go(level, es, pa, -1, 8, function() return touched(level, pa) end)
            if touched(level, pa) and pa.hp == 3 then good = good + 1 else why = why .. (' %.1f:%.1f,%.1f'):format(at[1], pa.x / T + 0.5, pa.y / T + 1) end
        end
        -- (de dentro a la azotea, y adelante)
        local level, es = testLevel('observatorio_estelar'); local pa = player(level, cx(61), 4 * T); step(level, es, 0.3)
        local inside = pa.onGround and pa.y < 5 * T
        go(level, es, pa, 1, 4, function() return pa.x > cx(69) and pa.onGround end)
        if inside and pa.x > cx(68.8) then out = 1 end
        -- (y quien sube y sigue hacia la derecha no la toca)
        level, es = testLevel('observatorio_estelar'); pa = player(level, cx(dt < 0.02 and 71 or 69), (dt < 0.02 and 8 or 5) * T); step(level, es, 0.3); local hit = false
        if dt < 0.02 then climb(level, es, pa) end
        go(level, es, pa, 1, 4, function() hit = hit or touched(level, pa); return pa.x > cx(79) end)
        if not hit and pa.x > cx(78) then right = 1 end
        check('gran_telescopio', good == 5 and out == 1 and right == 1, ('a %d FPS: entra %d de 5, sale=%d, sigue adelante=%d%s'):format(1 / dt + 0.5, good, out, right, why))
    end slow = nil
    -- EL COSTADO: cerrado visto desde la azotea, abierto con el jugador dentro, y otra vez cerrado al salir; sin jugador (editor, espectador), cerrado
    local level, es = testLevel('observatorio_estelar'); local pa = player(level, cx(69), 5 * T); step(level, es, 0.3)
    local tele; for _, d in ipairs(level.decorations) do if d.type == 'great_telescope' or d.def.name == 'great_telescope' then tele = d end end
    local function look(who) for _ = 1, 40 do level:updateFoliage(1 / 60, who) end return tele.open end
    local function at(c, r) pa.x, pa.y, pa.vx, pa.vy = cx(c), (r - 0.6) * T, 0, 0; step(level, es, 0.2); return look(pa) end
    local shut = look(pa); shot(level, es, 'telescopio_fuera.png', 52, 26)
    local seen = {}; for _, c in ipairs({ 57.5, 62, 67 }) do seen[#seen + 1] = at(c, 4) end
    at(62, 4); shot(level, es, 'telescopio_dentro.png', 52, 26)
    local again, nobody = at(69, 5), look(nil)
    check('gran_telescopio', shut == 0 and table.concat(seen, ' ') == '1 1 1' and again == 0 and nobody == 0, ('su costado: fuera=%s, dentro=%s, al salir=%s, sin nadie=%s'):format(shut, table.concat(seen, ' '), again, nobody))
end)
-- (las listas del Observatorio, como estaban: lo que se apunta por su posición no cambia de número; el cartel, el último)
case('vida_observatorio', function()
    local lv = json.decode(love.filesystem.read('assets/levels/observatorio_estelar.json'))
    local where = {}; for i, e in ipairs(lv.entities) do if e.type == 'extralife' or e.type == 'checkpoint' then where[#where + 1] = ('%d:%d,%d'):format(i, e.col, e.row) end end
    check('vida_observatorio', table.concat(where, ' ') == '3:41,28 10:71,29 17:76,5 21:117,21 32:130,23', 'los controles: ' .. table.concat(where, ' '))
end)

-- AGACHADO BAJO ALGO SÓLIDO que no es una casilla (deuda desde 2026-12-25): al soltar agachar, o al pedir un culetazo desde un salto agachado, no se mete dentro.
-- En una rendija de una casilla, en el rincón y en medio; con cada cosa sólida de los puzles
case('agachado_debajo', function()
    local THINGS = { { 'Aplastador', function(c) return crusher(c, 10, 'up', 8) end }, { 'bloque de esquina', function(c) return corner(c, 10, 'ur') end },
        { 'lanzador', function(c) return launcher(c, 10, 8) end }, { 'imán', function(c) return magnet(c, 10, 'left', false) end },
        { 'reja', function(c) return grate(c, 10, 1) end }, { 'puerta', function(c) return { type = 'door', col = c, row = 10, props = { id = 8, height = 1 } } end },
        { 'muro', function(c) return wall(c, 10, 1) end }, { 'bloque sorpresa', function(c) return pop(c, 10) end } }
    for _, dt in ipairs({ 1 / 20, 1 / 60, 1 / 144 }) do slow = dt; local bad, n = {}, 0
        for _, th in ipairs(THINGS) do for _, c in ipairs({ 2, 9 }) do for off = -20, 20, 10 do for _, how in ipairs({ 'suelta', 'culetazo' }) do
            local level, es = room(20, 12, { th[2](c) }, withSwitches({})); step(level, es, 0.1)
            local pa = player(level, math.max(T + 20, cx(c) + off), 11 * T); pa.crouching, pa.onGround = true, true
            local b = pa:getOuterBounds(); pa.y = pa.y + 11 * T - (b.y + b.h); stub.state.crouch = true; step(level, es, 0.3)
            local x0 = pa.x; local up = false
            local function look() local q = pa:getOuterBounds(); up = up or q.y + q.h < 10 * T end
            if how == 'suelta' then stub.state.crouch = false; step(level, es, 0.7, look)
            else
                stub.state.jump_pressed, stub.state.jump = true, true; step(level, es, dt, look); stub.state.jump_pressed = false
                stub.state.crouch = false; step(level, es, dt, look); stub.state.crouch, stub.state.crouch_pressed = true, true; step(level, es, dt, look); stub.state.crouch_pressed = false; step(level, es, 0.7, look)
            end
            clearInput(); step(level, es, 0.3, look); n = n + 1
            if pa.hp < 3 or up or math.abs(pa.x - x0) > 48 then bad[#bad + 1] = ('%s %s col %d%+d'):format(th[1], how, c, off) end
        end end end end
        check('agachado_debajo', #bad == 0, ('a %d FPS: %d de %d mal %s'):format(1 / dt + 0.5, #bad, n, table.concat(bad, ', ', 1, math.min(6, #bad))))
    end slow = nil; clearInput()
end)

-- ── Los dos niveles de la Costa Helada: LOS IMANES EN SALAS (docs/design/puzzle-rooms-frozen-coast.md) ──────────────────────────────────────────
local function K(es, o, c, r) return placed(es, 'crusher', o + c, r) end
-- (hasta que ningún Aplastador se mueva)
local function calm(level, es)
    step(level, es, 0.6)
    return step(level, es, 8, function() for _, e in ipairs(es) do if e.magnetic and e.alive and e.state ~= 'rest' then return false end end return true end)
end
local function lever(level, es, c, r) local ok = bump(level, es, c, r); calm(level, es); step(level, es, 0.6); return ok end
-- (dos golpes seguidos al mismo Activador, saltando de verdad: encender y apagar)
local function tap(level, es, c, r)
    put(level, es, c, r); local t, n = 0, 0; local block
    for k = 1, 3 do if level:getDef(c, r - k).toggle then block = r - k; break end end
    if not block then return false end
    local was = level:sourceOn(c, block)
    step(level, es, 2.5, function() t = t + (slow or DT); local k = t % 0.2; stub.state.jump = k < 0.15; stub.state.jump_pressed = k < (slow or DT)
        local on = level:sourceOn(c, block); if on ~= was then was = on; n = n + 1 end return n == 2 end)
    clearInput(); step(level, es, 0.75); return n == 2
end
-- (llevarlo a la columna `to` con el Activador de (c, r): de corrido hasta cerca, y luego a toques)
local function crane(level, es, o, k, c, r, to)
    local d = to > k.cc - o and 1 or -1
    if (to - (k.cc - o)) * d > 5 then bump(level, es, o + c, r); step(level, es, 9, function() return (to - (k.cc - o)) * d <= 4 end); bump(level, es, o + c, r); step(level, es, 0.3) end
    for _ = 1, 9 do if (to - (k.cc - o)) * d <= 0 then break end if not tap(level, es, o + c, r) then return false, 'toque' end end
    step(level, es, 0.3); return k.cc - o == to and k.state == 'rest'
end
-- (`o` = la columna tras la que empieza la sala)
local ASTILLERO = {
    { o = 0, w = 24, solve = function(level, es, o, S)
        local k = K(es, o, 20, 7)
        S.must(lever(level, es, o + 4, 11), 'A'); S.must(is(k, o, 9, 7), 'viene ' .. at2(k, o)); S.must(lever(level, es, o + 4, 11), 'A')
        S.route(level, es, o, { { 3, 11 }, { 3, 9 }, { 4, 8 }, { 6, 8 }, { 8, 6 }, { 9, 6 } }, 'subir')
        S.must(poundTo(level, es, k, 9), 'bajar dos'); S.must(lever(level, es, o + 6, 11), 'B')
    end },
    { o = 24, w = 28, solve = function(level, es, o, S)
        local k = K(es, o, 4, 8)
        S.must(lever(level, es, o + 8, 11), 'A')
        S.route(level, es, o, { { 3, 11 }, { 3, 9 }, { 4, 7 } }, 'subir')
        S.must(poundTo(level, es, k, 10), 'bajar dos'); put(level, es, o + 4, 9); pound(level, es); S.must(k.cr == 11, 'bajar otra')
        S.must(step(level, es, 9, function() return k.state == 'rest' and k.cc == o + 23 end), 'la barca llega ' .. at2(k, o)); step(level, es, 0.3)
        S.must(level.players[1].x > (o + 21) * T, 'conmigo: ' .. (level.players[1].x / T + 1 - o))
    end },
    { o = 52, w = 24, solve = function(level, es, o, S)
        local k = K(es, o, 5, 3)
        S.must(crane(level, es, o, k, 13, 11, 15), 'grúa ' .. at2(k, o)); S.must(lever(level, es, o + 20, 11), 'B'); S.must(is(k, o, 15, 6), 'cae ' .. at2(k, o))
    end },
    { o = 76, w = 24, solve = function(level, es, o, S)
        local k, u = K(es, o, 6, 3), K(es, o, 14, 3)
        S.must(crane(level, es, o, u, 5, 11, 9), 'acercar ' .. at2(k, o) .. at2(u, o)); S.must(is(k, o, 4, 3), 'tope ' .. at2(k, o))
        S.must(crane(level, es, o, u, 13, 11, 18), 'llevar ' .. at2(k, o) .. at2(u, o)); S.must(is(k, o, 13, 3), 'juntos ' .. at2(k, o))
        S.must(lever(level, es, o + 20, 11), 'B')
    end },
    { o = 100, w = 35, solve = function(level, es, o, S)
        local k = K(es, o, 32, 2)
        S.must(lever(level, es, o + 5, 11), 'C'); S.must(lever(level, es, o + 5, 11), 'C'); S.must(is(k, o, 32, 5), 'abajo ' .. at2(k, o))
        S.route(level, es, o, { { 9, 11 }, { 10, 9 }, { 9, 7 }, { 7, 5 } }, 'al poste')
        -- (el doble salto al poste puede dar ya en A, que está justo encima: entonces no se vuelve a tocar, que lo apagaría)
        S.must(k.state == 'pulled' or bump(level, es, o + 7, 5), 'A'); step(level, es, 9, function() return k.cc <= o + 12 end); put(level, es, o + 7, 5)
        stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, DT); stub.state.jump_pressed = false; step(level, es, 0.4); clearInput(); step(level, es, 0.6)
        S.must(k.state == 'rest' and k.cr == 5 and k.cc >= o + 8 and k.cc <= o + 12, 'aparcado ' .. at2(k, o))
        S.must(poundTo(level, es, k, 6), 'bajar una'); S.must(bump(level, es, o + 7, 5), 'A, para dormir el del foso'); S.must(k.cr == 6, 'ahí sigue ' .. at2(k, o))
        put(level, es, k.cc, 5); pound(level, es); S.must(k.cr == 7, 'bajar otra')
        S.must(step(level, es, 9, function() return k.state == 'rest' and k.cc == o + 28 end), 'la barca ' .. at2(k, o)); step(level, es, 0.3)
        S.must(level.players[1].x > (o + 26) * T, 'conmigo: ' .. (level.players[1].x / T + 1 - o))
        S.must(bump(level, es, o + 25, 7), 'E'); step(level, es, 0.5)
        S.must(poundTo(level, es, k, 9), 'bajar dos'); S.route(level, es, o, { { 28, 8 }, { 27, 7 } }, 'volver al banco'); S.must(bump(level, es, o + 22, 7), 'B'); step(level, es, 2)
    end },
}
-- (`g` = dónde espera el Gummy)
local POLIZON = {
    { o = 0, w = 24, g = { 3, 5 }, solve = function(level, es, o, S, g)
        local k = K(es, o, 19, 3)
        S.must(lever(level, es, o + 5, 13), 'A'); S.must(is(k, o, 12, 3), at2(k, o)); S.must(lever(level, es, o + 5, 13), 'A'); S.must(is(k, o, 12, 6), at2(k, o))
        letGo(level, es, o, S, g, 15, 13)
    end },
    { o = 24, w = 24, g = { 3, 5 }, solve = function(level, es, o, S, g)
        local k, u = K(es, o, 17, 3), K(es, o, 16, 3)
        for _, ch in ipairs({ 'A', 'A', 'C', 'C', 'A' }) do S.must(lever(level, es, o + (ch == 'A' and 5 or 12), 13), ch) end
        S.must(is(k, o, 19, 6) and is(u, o, 9, 6), at2(k, o) .. at2(u, o)); letGo(level, es, o, S, g, 20, 13)
    end },
    { o = 48, w = 26, g = { 3, 3 }, solve = function(level, es, o, S, g)
        letGo(level, es, o, S, g, 6, 13)
        S.must(step(level, es, 12, function() return g.x > cx(o + 16) end), 'pasa por encima'); S.must(bump(level, es, o + 20, 13), 'A')
    end },
    { o = 74, w = 34, g = { 3, 5 }, solve = function(level, es, o, S, g)
        letGo(level, es, o, S, g, 10, 13); S.must(step(level, es, 12, function() return g.x > cx(o + 11) end), 'pasa el primero')
        S.must(bump(level, es, o + 7, 12), 'A'); local k = K(es, o, 7, 13)
        S.must(step(level, es, 9, function() return k.state == 'rest' and k.cc == o + 21 end), 'la barca ' .. at2(k, o)); step(level, es, 0.3)
        S.must(level.players[1].x > (o + 20) * T, 'conmigo: ' .. (level.players[1].x / T + 1 - o))
        S.must(g.state == 'walk', 'el Gummy sigue ' .. at(g)); S.must(bump(level, es, o + 27, 13), 'E')
    end },
    { o = 108, w = 34, g = { 3, 3 }, solve = function(level, es, o, S, g)
        local k, u = K(es, o, 10, 4), K(es, o, 32, 10)
        letGo(level, es, o, S, g, 6, 13); S.must(step(level, es, 12, function() return g.x > cx(o + 12) end), 'pasa la tapa')
        S.must(bump(level, es, o + 8, 13), 'A'); S.must(bump(level, es, o + 12, 13), 'C'); step(level, es, 4); S.must(is(k, o, 10, 8) and is(u, o, 22, 10), 'puestos ' .. at2(k, o) .. at2(u, o))
    end },
}
local COAST = { astillero_helado = { ASTILLERO, 11, 'astillero_' }, gummy_polizon = { POLIZON, 13, 'polizon_' } }
local function coastOpen(level, es, room, floor) local c = room.o + room.w; return openAt(level, es, c, floor) and openAt(level, es, c, floor - 1) end
-- (la 2 del Astillero no tiene puerta: la cierra el foso)
local function shutCoast(level, es, id, i) local L = COAST[id]; return id == 'astillero_helado' and i == 2 or not coastOpen(level, es, L[1][i], L[2]) end
local function solveCoast(level, es, id, i)
    local L, S = COAST[id], steps(); local room, floor = L[1][i], L[2]
    put(level, es, room.o + 3, floor)
    local g = room.g and placed(es, 'trailgummy', room.o + room.g[1], room.g[2])
    room.solve(level, es, room.o, S, g)
    if g then gone(level, es, g, 40); S.must(g.state == 'home', 'el Gummy, ' .. at(g)) end
    step(level, es, 1.2); S.must(coastOpen(level, es, room, floor), 'abierto')
    if id == 'astillero_helado' and i == 2 then S.route(level, es, room.o, { { 23, 10 }, { 24, 8 } }, 'pasar los imanes') end
    if S.ok then S.must(leave(level, es, room.o + room.w + 1, 8, 0.8), ('salir andando: se queda en %.1f,%.1f'):format(level.players[1].x / T + 1 - room.o, level.players[1].y / T + 1)) end
    S.must(level.players[1].hp == 3, 'sin un rasguño')
    return S.ok, 'falla: ' .. tostring(S.why or 'nada')
end
for _, id in ipairs({ 'astillero_helado', 'gummy_polizon' }) do
    local L = COAST[id]; local short = L[3]:sub(1, -2)
    for i, room in ipairs(L[1]) do
        case(L[3] .. i, function()
            local level, es = testLevel(id); put(level, es, room.o + 3, L[2])
            shot(level, es, L[3] .. i .. '.png', room.o, room.w)
            local shut = shutCoast(level, es, id, i)
            local ok, what = solveCoast(level, es, id, i)
            shot(level, es, L[3] .. i .. '_fin.png', room.o, room.w)
            check(L[3] .. i, shut and ok, what)
        end)
    end
    -- (las cinco en orden en el MISMO nivel, cada una tras tocarlo todo sin pensar y reiniciarla)
    case('seguido_' .. short, function()
        local level, es = testLevel(id)
        for i, room in ipairs(L[1]) do
            put(level, es, room.o + 3, L[2]); step(level, es, 0.3)
            local doors = {}; for _, e in ipairs(es) do if e.def.name == 'door' and e.props.id then doors[e.props.id] = true end end        -- (los que abren la salida no están a mano)
            for _, l in ipairs(level.links) do
                if l.col > room.o and l.col <= room.o + room.w and level:getDef(l.col, l.row).toggle and not doors[l.to] then level:hitTile(l.col, l.row, 'head'); step(level, es, 0.7) end
            end
            step(level, es, 3); local shut = shutCoast(level, es, id, i)
            Rooms.reset(level, level.rooms[i], es, level.players); step(level, es, 0.5)
            local ok, what = solveCoast(level, es, id, i)
            check('seguido_' .. short, shut and ok, ('sala %d: tocarlo todo no la abre=%s; reiniciada, %s'):format(i, tostring(shut), what))
        end
    end)
    for _, fps in ipairs({ 20, 144 }) do
        case((fps == 20 and 'lento_' or 'rapido_') .. short, function()
            slow = 1 / fps
            local ok, err = pcall(function() for i = 1, 5 do cases[L[3] .. i]() end end)
            slow = nil
            check((fps == 20 and 'lento_' or 'rapido_') .. short, ok, ('las cinco, a %d FPS%s'):format(fps, ok and '' or ': ' .. tostring(err)))
        end)
    end
end
-- (sin que el jugador ande: los Activadores se pulsan a mano; él solo hace que la sala esté viva)
local function freshCoast(id, i) local room = COAST[id][1][i]; local level, es = testLevel(id); put(level, es, room.o + 3, COAST[id][2]); step(level, es, 0.2); return level, es, room.o end

-- A LO LOCO: los Activadores a mano, al azar, con esperas al azar, no abre las salas rehechas (GAMES=115: las medidas del diseño, docs/design/magnets-rework.md)
for _, z in ipairs({ { 'astillero_helado', 3 }, { 'astillero_helado', 4 }, { 'gummy_polizon', 2 }, { 'gummy_polizon', 5 } }) do
    local name = 'loco_' .. COAST[z[1]][3] .. z[2]
    case(name, function()
        local id, i = z[1], z[2]; local room, floor = COAST[id][1][i], COAST[id][2]
        love.math.setRandomSeed(tonumber(os.getenv('SEED')) or 1); local games, open = tonumber(os.getenv('GAMES')) or 20, 0
        local level, es, o = freshCoast(id, i); local acts, seen = {}, {}
        for _, l in ipairs(level.links) do
            local key = l.col .. ',' .. l.row
            if not seen[key] and l.col > o and l.col <= o + room.w and level:getDef(l.col, l.row).toggle and l.row >= 8 then seen[key] = true; acts[#acts + 1] = l end
        end
        for _ = 1, games do
            Rooms.reset(level, level.rooms[i], es, level.players); step(level, es, 0.4)
            for _ = 1, 20 do
                local a = acts[love.math.random(#acts)]; level:hitTile(a.col, a.row, 'head'); step(level, es, 0.3 + love.math.random() * love.math.random() * 4, nil, 1 / 30)
                if coastOpen(level, es, room, floor) then open = open + 1; break end
            end
        end
        check(name, #acts >= 3 and open <= games * 0.15, ('%d Activadores, %d partidas de 20 golpes al azar: se abre en %d'):format(#acts, games, open))
    end)
end
-- LAS TRAMPAS de los imanes: lo que se intenta primero sin entender la sala no la abre, y no quita vida
case('trampa_iman', function()
    local function at(level, o, c, r) level:hitTile(o + c, r, 'head') end
    -- Astillero 4: uno en su sitio y el otro no; y de uno en uno
    do local level, es, o = freshCoast('astillero_helado', 4); at(level, o, 20, 9); step(level, es, 3)
       check('trampa_iman', not coastOpen(level, es, COAST.astillero_helado[1][4], 11), 'A4, soltarlos sin mover nada') end
    do local level, es, o = freshCoast('astillero_helado', 4); local k, u = K(es, o, 6, 3), K(es, o, 14, 3); crane(level, es, o, u, 13, 11, 18); at(level, o, 20, 9); step(level, es, 3)
       check('trampa_iman', not coastOpen(level, es, COAST.astillero_helado[1][4], 11), 'A4, solo el segundo en su sitio: ' .. at2(k, o) .. at2(u, o)) end
    -- Astillero 5: sin dormir el imán del foso: la barca se hunde
    do local level, es, o = freshCoast('astillero_helado', 5); local k = K(es, o, 32, 2); at(level, o, 5, 10); step(level, es, 3); at(level, o, 5, 10); step(level, es, 0.4); at(level, o, 7, 3)
       step(level, es, 9, function() return k.cc <= o + 11 end); at(level, o, 7, 3); step(level, es, 0.6); local ok = poundTo(level, es, k, 7); step(level, es, 7)
       local pa = level.players[1]
       check('trampa_iman', ok and is(k, o, 17, 15) and pa.hp == 3, ('A5, sin pensar en el del foso: se hunde en %s, conmigo en %.1f,%.1f, vida %d'):format(at2(k, o), pa.x / T + 1 - o, pa.y / T + 1, pa.hp)) end
    -- Polizón 5: todo preparado antes de soltarlo
    do local level, es, o = freshCoast('gummy_polizon', 5); at(level, o, 8, 11); step(level, es, 4); at(level, o, 12, 11); step(level, es, 5); local g = placed(es, 'trailgummy', o + 3, 3); at(level, o, 6, 11); gone(level, es, g, 30)
       check('trampa_iman', g.state == 'boom', 'P5, la tapa bajada antes de tiempo: ' .. g.state .. (' en %.1f,%.1f'):format(g.x / T + 1 - o, g.y / T + 1)) end
    do local level, es, o = freshCoast('gummy_polizon', 5); at(level, o, 12, 11); step(level, es, 5); local u = K(es, o, 32, 10); local far = at2(u, o); local g = placed(es, 'trailgummy', o + 3, 3); at(level, o, 6, 11)
       step(level, es, 5); at(level, o, 8, 11); gone(level, es, g, 30); check('trampa_iman', g.state == 'boom', 'P5, el de la placa llamado antes que A: se va a ' .. far .. ', él ' .. g.state .. (' en %.1f'):format(g.x / T + 1 - o)) end
    -- P5: a qué segundo vale A (y C medio segundo después)
    local good = {}
    for t = 1, 18 do local level, es, o = freshCoast('gummy_polizon', 5); local g = placed(es, 'trailgummy', o + 3, 3); at(level, o, 6, 11); step(level, es, t); at(level, o, 8, 11); step(level, es, 0.5); at(level, o, 12, 11); gone(level, es, g, 40); if g.state == 'home' then good[#good + 1] = t end end
    check('trampa_iman', #good > 4, 'P5, A vale a los segundos: ' .. table.concat(good, ' '))
end)
-- LANZARLO SIN PENSAR no hace daño: desde donde se golpea el Activador `B`, con el Aplastador en cualquier casilla libre a la que se deja llevar
case('golpe_astillero', function()
    for _, fps in ipairs({ 60, 20 }) do slow = 1 / fps
        for _, q in ipairs({ { 1, { 6, 11 }, 9, 23, { 20, 7 } }, { 5, { 22, 7 }, 28, 34, { 32, 2 } } }) do
            local hurt, n, why = 0, 0, ''
            for col = q[3], q[4] do for row = 7, 11 do
                local level, es, o = freshCoast('astillero_helado', q[1]); local k = K(es, o, q[5][1], q[5][2])
                if q[1] == 5 then level:hitTile(o + 25, 4, 'head') end
                if k:cellFree(level, o + col, row) then
                    k.cc, k.cr, k.x, k.y = o + col, row, cx(o + col), cx(row); step(level, es, 0.1)
                    n = n + 1; bump(level, es, o + q[2][1], q[2][2]); step(level, es, 1.5)
                    if level.players[1].hp < 3 then hurt = hurt + 1; why = why .. ' ' .. col .. ',' .. row end
                end
            end end
            check('golpe_astillero', n > 20 and hurt == 0, ('sala %d, a %d FPS: %d sitios; hacen daño %d%s'):format(q[1], fps, n, hurt, why))
        end
    end slow = nil
    -- (y en la 1, bajado hasta el suelo, no se deja empujar hacia los Activadores: el escalón)
    local level, es, o = freshCoast('astillero_helado', 1); local k = K(es, o, 20, 7); k.cc, k.cr, k.x, k.y = o + 9, 11, cx(o + 9), cx(11); put(level, es, o + 10, 11)
    stub.state.left = true; step(level, es, 1.5); clearInput()
    check('golpe_astillero', is(k, o, 9, 11), 'sala 1, empujado hacia la izquierda por el suelo: ' .. at2(k, o))
end)
-- La 5, con la barca atracada y sin haber tocado E: del suelo de la salida se vuelve al banco (revisión de la 0.6.76: se quedaba uno encerrado sin botón a mano)
case('vuelta_astillero', function()
    for _, fps in ipairs({ 60, 20, 144 }) do slow = 1 / fps
        for _, from in ipairs({ 30, 32, 34 }) do
            local level, es, o = freshCoast('astillero_helado', 5); local k = K(es, o, 32, 2); k.cc, k.cr, k.x, k.y = o + 28, 7, cx(o + 28), cx(7)
            local ok, leg = route(level, es, o, { { from, 11 }, { 32, 9 }, { 31, 8 }, { 29, 6 }, { 27, 7 } })
            check('vuelta_astillero', ok and level.players[1].hp == 3, ('a %d FPS, desde la columna %d: %s'):format(fps, from, leg or 'arriba'))
        end
    end slow = nil
end)

-- Las palancas de la 2 del Polizón, por turnos y sin pensar (con cualquiera de las dos primero): no se abre
case('palancas_polizon', function()
    local A, C = { 5, 11 }, { 12, 11 }
    for _, first in ipairs({ A, C }) do
        local level, es, o = freshCoast('gummy_polizon', 2); local k, u, won = K(es, o, 17, 3), K(es, o, 16, 3)
        for n = 1, 16 do
            local a = (n % 2 == 1) == (first == A) and A or C
            level:hitTile(o + a[1], a[2], 'head'); calm(level, es); step(level, es, 0.6)
            if (is(k, o, 9, 6) and is(u, o, 19, 6)) or (is(u, o, 9, 6) and is(k, o, 19, 6)) then won = n; break end
        end
        check('palancas_polizon', not won, ('sala 2, empezando por %s: dieciséis turnos; %s'):format(first == A and 'A' or 'C', won and ('se abre en el ' .. won) or 'nunca'))
    end
end)
-- Los fosos (2 y 5 del Astillero, 4 del Polizón): ni con un doble salto TARDÍO se cruzan, desde el suelo o desde encima del Aplastador; quien se cae sale por la izquierda, nunca por la derecha
case('foso_astillero', function()
    for _, p in ipairs({ { 'astillero_helado', 2, 10, 20, 11, { 11, 14 } }, { 'astillero_helado', 5, 12, 21, 11, { 13, 14 } }, { 'gummy_polizon', 4, 11, 20, 13, { 12, 16 } } }) do
        local id, i, from, to, row, ledge = unpack(p)
        for _, fps in ipairs({ 60, 20, 144 }) do
            local dt, far, n = 1 / fps, 0, 0; slow = dt
            for off = 40, 88, 12 do for t2 = 0.5, 0.7, 0.05 do for _, high in ipairs({ 0, 1 }) do
                local level, es, o = freshCoast(id, i)
                -- (el Aplastador de la sala, de peldaño junto al borde)
                if high == 1 then local k; for _, e in ipairs(es) do if e.magnetic and e.col > o and e.row >= row - 9 and not k then k = e end end
                    for _, e in ipairs(es) do if e.pulls and e.col > o and e.col <= o + 35 then e.alive = false end end
                    k.cc, k.cr, k.x, k.y = o + from, row, cx(o + from), cx(row) end
                put(level, es, o + from - (high == 1 and 0 or 5), row - high)
                local pa, edge = level.players[1], (o + from) * T; pa.invT = 0
                stub.state.right, stub.state.run = true, true
                step(level, es, 3, function() return pa.x - 19.44 > edge + off - 266 * dt end)
                stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, dt); stub.state.jump_pressed = false
                step(level, es, t2, function() return pa.onGround end); stub.state.jump = false; step(level, es, dt)
                stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, dt); stub.state.jump_pressed = false
                step(level, es, 1.5, function() local q = pa:getOuterBounds(); if q.y + q.h <= row * T + 1 then far = math.max(far, q.x + q.w - edge) end return pa.onGround end); clearInput(); n = n + 1
            end end end
            check('foso_astillero', far > 4 * T and far < (to - from - 0.3) * T, ('%s %d, a %d FPS: %d saltos tardíos; el que más, %.2f casillas de las %d'):format(id, i, fps, n, far / T, to - from))
        end slow = nil
        local level, es, o = freshCoast(id, i); local bottom = row + 4
        local ok, leg = route(level, es, o, { { ledge[1] + 2, bottom }, { ledge[1], ledge[2] - 1 }, { from, row } })
        local out = false
        for _, a in ipairs({ { to, bottom }, { to - 1, bottom }, ledge }) do out = out or hop(level, es, { o + a[1], a[2] - (a == ledge and 1 or 0) }, { o + to + 1, row }) end
        check('foso_astillero', ok and not out, ('%s %d: del fondo se sale por la izquierda=%s, por la derecha=%s'):format(id, i, tostring(leg or 'sí'), tostring(out)))
    end
end)

-- Soltar al Gummy sin preparar nada: explota (1, 2 y 5) o se queda marcando el paso (3 y 4); no se pierde nada, y la salida sigue cerrada
case('directo_polizon', function()
    for i, room in ipairs(POLIZON) do
        local level, es, o = freshCoast('gummy_polizon', i); local g = placed(es, 'trailgummy', o + room.g[1], room.g[2])
        for _, l in ipairs(level.links) do if l.to == g.props.id then level:hitTile(l.col, l.row, 'head') end end
        gone(level, es, g, 25); local lost, shut = g.state, shutCoast(level, es, 'gummy_polizon', i); step(level, es, 1.5)
        local walks = i == 3 or i == 4
        if walks then Rooms.reset(level, level.rooms[i], es, level.players); step(level, es, 0.5) end
        local ok, what = solveCoast(level, es, 'gummy_polizon', i)
        check('directo_polizon', lost == (walks and 'walk' or 'boom') and shut and ok, ('sala %d: sin preparar, %s; luego%s, %s'):format(i, lost, walks and ', reiniciada' or '', what))
    end
end)
-- CUÁNDO: las trampillas de la 3 y de la 5 solo valen en su momento, y la 5 pide las dos cosas; en la 4, basta con no salir antes de que cruce
case('momento_polizon', function()
    local function try(i, secs, before, after)
        local level, es, o = freshCoast('gummy_polizon', i); local room = POLIZON[i]; local g = placed(es, 'trailgummy', o + room.g[1], room.g[2])
        if before then before(level, es, o) end
        for _, l in ipairs(level.links) do if l.to == g.props.id then level:hitTile(l.col, l.row, 'head') end end
        local A = ({ [3] = { 20, 11 }, [4] = { 7, 10 }, [5] = { 8, 11 } })[i]
        step(level, es, secs); level:hitTile(o + A[1], A[2], 'head')
        if after then after(level, es, o) end
        gone(level, es, g, 40); return g.state
    end
    local function all(i, list, before, after)
        local got, ok = {}, true
        for _, q in ipairs(list) do local st = try(i, q[1], before, after); got[#got + 1] = q[1] .. ' s: ' .. st; ok = ok and (st == 'home') == q[2] end
        check('momento_polizon', ok, ('sala %d, A a los %s'):format(i, table.concat(got, ' · ')))
    end
    all(3, { { 1, false }, { 3.5, false }, { 7, true }, { 12, false }, { 19, true } })
    all(4, { { 0.3, false }, { 3, true }, { 9, true } }, nil, function(level, es, o) step(level, es, 6); level:hitTile(o + 27, 11, 'head') end)
    local function plate(level, es, o) step(level, es, 0.5); level:hitTile(o + 12, 11, 'head') end      -- (C, medio segundo después: el de la placa)
    all(5, { { 1, false }, { 5, true }, { 12, true } }, nil, plate)
    all(5, { { 5, false }, { 12, false } })
end)

-- La sala 7 de la Prensa sin la grieta ni el Aplastador de abajo (revisión de la 0.6.71: las dos esquinas a la columna 11, por la izquierda del
-- piso, y el de arriba bajaba por ahí hasta la salida): a pie, la de abajo ya no pasa de la 14; y puesta a mano en cualquier fila de ahí, tampoco
case('atajo_prensa_7', function()
    local o, w = 144, 30
    for _, dt in ipairs(FPS) do slow = dt
        local level, es = testLevel('prensa_abandonada'); local S = steps(); put(level, es, o + 3, 11)
        local c1, c2, crack = placed(es, 'corner', o + 15, 4), placed(es, 'corner', o + 16, 9), placed(es, 'crackwall', o + 20, 7)
        S.route(level, es, o, { { 18, 11 }, { 18, 9 } }, 'a la plataforma de abajo')
        pushTo(level, es, c2, o + 18, 9, o + 11)
        S.must(put(level, es, o + 24, 11) and walkTo(level, es, cx(o + 12)) and level.players[1].onGround, 'volver andando, de pie, por debajo del muro')
        S.route(level, es, o, { { 12, 11 }, { 11, 10 }, { 10, 7 }, { 12, 6 }, { 17, 6, true }, { 17, 4 } }, 'subir')
        S.must(pushTo(level, es, c1, o + 17, 4, o + 11), 'la de arriba, a la 11')
        S.route(level, es, o, { { 5, 11 }, { 6, 9 }, { 8, 9, true }, { 10, 7 } }, 'debajo de ella')
        S.must(bump(level, es, o + 11, 7) and c1.cr == 3, 'subirla una')
        S.must(pressOnce(level, es, o), 'la placa'); step(level, es, 3)
        local open = exitOpen(level, es, { o = o, w = w })
        check('atajo_prensa_7', not S.why and not open and c2.cc == o + 14 and c2.cr == 9 and crack.state == 'intact',
            ('a %d FPS: falla: %s; la de abajo se queda en %s; la grieta, %s; salida %s'):format(1 / dt + 0.5, tostring(S.why or 'nada'), where(c2), crack.state, open and 'ABIERTA' or 'cerrada'))
    end slow = nil
end)
-- Con el Aplastador de arriba bajado A MANO por el agujero (el usuario, 2026-12-25: «hay otras maneras más fáciles»): un golpe abría la grieta, a
-- saltitos y ground pounds se bajaba hasta la fila de la salida, y otro golpe la rompía sin la esquina de abajo. La placa solo funciona una vez
case('mano_prensa_7', function()
    local o, w = 144, 30
    local level, es = testLevel('prensa_abandonada'); local S = steps(); put(level, es, o + 3, 11)
    local k1, k2, c1 = placed(es, 'crusher', o + 3, 3), placed(es, 'crusher', o + 11, 11), placed(es, 'corner', o + 15, 4)
    S.must(pushTo(level, es, k2, o + 10, 11, o + 20), 'el de abajo, bajo la grieta')
    S.must(pushTo(level, es, c1, o + 14, 4, o + 19) and bump(level, es, o + 19, 6) and c1.cr == 3, 'la esquina de arriba')
    S.must(pressOnce(level, es, o), 'la placa'); step(level, es, 3)
    S.must(not k2.alive and k1.cc == o + 19 and k1.cr == 6, 'la grieta abierta y el otro junto al agujero')
    S.must(pushTo(level, es, k1, o + 18, 6, o + 20), 'empujarlo sobre él')
    for _ = 1, 3 do                                                              -- (un saltito: sin llegar a la plataforma de encima)
        put(level, es, k1.cc, k1.cr - 1)
        stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, DT); clearInput(); step(level, es, DT)
        stub.state.crouch_pressed = true; step(level, es, 0.9); clearInput()
    end
    S.must(k1.cr == 9, 'bajarlo a mano a la fila de la salida')
    local again = pressOnce(level, es, o); step(level, es, 3)
    check('mano_prensa_7', S.ok and again and k1.state == 'rest' and k1.cr == 9 and not exitOpen(level, es, { o = o, w = w }),
        ('falla: %s; al volver a pisarla, el Aplastador %s; salida %s'):format(tostring(S.why or 'nada'), where(k1), exitOpen(level, es, { o = o, w = w }) and 'ABIERTA' or 'cerrada'))
    Rooms.reset(level, level.rooms[7], es, level.players); step(level, es, 0.5)
    local ok, what = solveIt(level, es, PRENSA[7])
    check('mano_prensa_7', ok, 'tras restaurar la sala, la placa vuelve a valer: ' .. what)
end)
-- TODAS las maneras de colocar las piezas, puestas a mano y lanzadas: la esquina de arriba en la fila del Aplastador (en cualquier columna), la de
-- abajo en su columna (en cualquier fila) y el de abajo en cada casilla de la grieta o lejos. Solo valen las que lo usan todo
case('unica_prensa_7', function()
    local o, w = 144, 30
    local level, es = testLevel('prensa_abandonada'); put(level, es, o + 3, 11); step(level, es, 0.3)
    local good, bad, n = 0, {}, 0
    local function move(e, c, r) e.cc, e.cr = o + c, r; e.x, e.y = (e.cc - 0.5) * T, (r - 0.5) * T end
    for c = 5, 29 do for r = 8, 11 do for _, k in ipairs({ 15, 20, 21, 22 }) do
        if not (k == c and r == 11) and level:getDef(o + c, r).collision ~= 'solid' then
            Rooms.reset(level, level.rooms[7], es, level.players); step(level, es, 2 * DT)
            move(placed(es, 'corner', o + 15, 4), c, 3); move(placed(es, 'corner', o + 16, 9), c, r); move(placed(es, 'crusher', o + 11, 11), k, 11)
            step(level, es, 2 * DT); level:setSource(o + 1, 7, true); step(level, es, 3.2)
            local open, all = exitOpen(level, es, { o = o, w = w }), c >= 20 and c <= 22 and r == 9 and k >= 20 and k ~= c
            n = n + 1
            if open and all then good = good + 1 elseif open or all then bad[#bad + 1] = ('%d,%d,%d %s'):format(c, r, k, open and 'ABRE' or 'no abre') end
        end
    end end end
    check('unica_prensa_7', good == 6 and #bad == 0, ('%d colocaciones: abren las %d que lo usan todo; fuera de su sitio: %s'):format(n, good, #bad == 0 and 'ninguna' or table.concat(bad, ' · ')))
end)
case('esq_giros', function()
    -- { hacia dónde sale, forma, dónde acaba }: por las dos bocas de cada forma
    local START = { down = { 10, 4 }, up = { 10, 16 }, left = { 16, 10 }, right = { 4, 10 } }
    for _, dt in ipairs(FPS) do
        for _, d in ipairs({ { 'down', 'up-right', 19, 10 }, { 'left', 'up-right', 10, 2 }, { 'down', 'up-left', 2, 10 }, { 'right', 'up-left', 10, 2 },
                             { 'up', 'down-left', 2, 10 }, { 'right', 'down-left', 10, 19 }, { 'up', 'down-right', 19, 10 }, { 'left', 'down-right', 10, 19 } }) do
            local st = START[d[1]]
            local level, es = room(20, 20, { crusher(st[1], st[2], d[1], 1), corner(10, 10, d[2]) }, withSwitches({}), LINKS)
            send(level, es, 3, dt)
            check('esq_giros', es[1].cc == d[3] and es[1].cr == d[4] and es[1].state == 'rest' and centred(es[1]) and es[1].dir == d[1] and es[2].cc == 10 and es[2].cr == 10,
                  ('%s en %s a %d FPS: acaba %s, con su flecha'):format(d[1], d[2], 1 / dt + 0.5, where(es[1])))
        end
    end
    -- y lanzado otra vez sale hacia su flecha, no hacia donde iba
    local level, es = room(20, 20, { crusher(10, 4, 'down', 1), corner(10, 10, 'up-right') }, withSwitches({}), LINKS)
    send(level, es); fire(level); step(level, es, 2)
    check('esq_giros', es[1].cc == 19 and es[1].cr == 19, 'otro golpe: hacia su flecha, ' .. where(es[1]))
    -- dos seguidas, pegadas; y un muro agrietado, un ladrillo o un Activador después de la esquina
    local l2, e2 = room(20, 20, { crusher(4, 10, 'right', 1), corner(10, 10, 'down-left'), corner(10, 11, 'up-right') }, withSwitches({}), LINKS)
    send(l2, e2)
    check('esq_giros', e2[1].cc == 19 and e2[1].cr == 11, 'dos pegadas: ' .. where(e2[1]))
    local l3, e3 = room(20, 20, { crusher(4, 10, 'right', 1), corner(10, 10, 'down-left'), wall(10, 11, 1, 1) }, withSwitches({}), LINKS)
    local k3, w3 = e3[1], e3[3]                                               -- (el paso quita de la lista a los que ya no están)
    send(l3, e3)
    check('esq_giros', not k3.alive and w3.state == 'broken', 'con el muro agrietado justo en la salida: lo rompe')
    local l4, e4 = room(20, 20, { crusher(4, 10, 'right', 1), corner(10, 10, 'down-left') }, withSwitches({ { 10, 11, BRICK }, { 10, 15, SW_OFF } }), LINKS)
    send(l4, e4)
    check('esq_giros', e4[1].cr == 14 and tileIs(l4, 10, 15, 'switch_on') and l4:getDef(10, 11).collision ~= 'solid', 'rompe el ladrillo de la salida y golpea el Activador del final ' .. where(e4[1]))
end)
case('esq_pared', function()
    for _, o in ipairs({ 'up-left', 'down-left' }) do
        local level, es = room(20, 20, { crusher(16, 10, 'left', 1), corner(10, 10, o) }, withSwitches({}), LINKS)
        send(level, es)
        check('esq_pared', es[1].cc == 11 and es[1].cr == 10 and es[1].state == 'rest', o .. ' por detrás: una pared, ' .. where(es[1]))
    end
    for _, b in ipairs({ { 'un bloque', { 10, 11 } }, { 'un Activador', { 10, 11, SW_OFF } } }) do
        local level, es = room(20, 20, { crusher(4, 10, 'right', 1), corner(10, 10, 'down-left') }, withSwitches({ b[2] }), LINKS)
        send(level, es)
        check('esq_pared', es[1].cc == 9 and es[1].cr == 10 and es[1].state == 'rest' and not tileIs(level, 10, 11, 'switch_on'), b[1] .. ' en la salida: para antes de entrar, ' .. where(es[1]))
    end
    -- la segunda de dos pegadas, tapada: tampoco entra en la primera
    local level, es = room(20, 20, { crusher(4, 10, 'right', 1), corner(10, 10, 'down-left'), corner(10, 11, 'up-right') }, withSwitches({ { 11, 11 } }), LINKS)
    send(level, es)
    check('esq_pared', es[1].cc == 9 and es[1].state == 'rest', 'dos pegadas y la segunda tapada: para antes de la primera, ' .. where(es[1]))
    -- otro Aplastador, parado en la salida
    local l2, e2 = room(20, 20, { crusher(4, 10, 'right', 1), corner(10, 10, 'down-left'), crusher(10, 11, 'up', 2) }, withSwitches({}), LINKS)
    send(l2, e2)
    check('esq_pared', e2[1].cc == 9 and e2[1].state == 'rest', 'otro parado en la salida: para antes, ' .. where(e2[1]))
end)
case('esq_corro', function()
    for _, dt in ipairs(FPS) do
        local level, es = room(20, 20, { crusher(10, 8, 'right', 1), corner(14, 8, 'down-left'), corner(14, 14, 'up-left'), corner(6, 14, 'up-right'), corner(6, 8, 'down-right') },
                               withSwitches({}), LINKS)
        send(level, es, 8, dt)
        check('esq_corro', es[1].state == 'rest' and centred(es[1]), ('un corro a %d FPS: da una vuelta y se para %s'):format(1 / dt + 0.5, where(es[1])))
    end
    local level, es = room(20, 20, { crusher(5, 8, 'right', 1), corner(8, 8, 'down-left'), corner(8, 9, 'up-right'), corner(9, 9, 'up-left'), corner(9, 8, 'down-right') }, withSwitches({}), LINKS)
    send(level, es, 4)
    check('esq_corro', es[1].state == 'rest' and centred(es[1]), 'cuatro pegadas: ' .. where(es[1]))
    -- por la misma esquina, una vez por cada boca, sí se puede
    local l2, e2 = room(24, 20, { crusher(4, 10, 'right', 1), corner(10, 10, 'down-left'), corner(10, 14, 'up-left'), corner(6, 14, 'up-right') }, withSwitches({}), LINKS)
    send(l2, e2, 4)
    check('esq_corro', e2[1].state == 'rest' and e2[1].cr == 2 and e2[1].cc == 6, 'un camino que se cruza a sí mismo: ' .. where(e2[1]))
end)
case('esq_mover', function()
    local level, es = room(16, 12, { corner(8, 6, 'up-right') }, { { 8, 9 } })
    player(level, cx(8), 8 * T); headbutt(level, es)
    check('esq_mover', es[1].cr == 5 and centred(es[1]), 'un cabezazo la sube ' .. where(es[1]))
    local l2, e2 = room(16, 12, { corner(8, 6, 'up-right') })
    player(l2, cx(8), 5 * T); pound(l2, e2)
    check('esq_mover', e2[1].cr == 7, 'un ground pound la baja ' .. where(e2[1]))
    local l3, e3 = room(16, 12, { corner(8, 11, 'up-right'), corner(8, 6, 'up-left') })
    player(l3, cx(6), 11 * T); stub.state.right = true; step(l3, e3, 1.2); clearInput(); step(l3, e3, 0.3)
    check('esq_mover', e3[1].cc > 8 and e3[1].cr == 11 and centred(e3[1]) and e3[2].cc == 8 and e3[2].cr == 6, 'andando contra ella, de lado ' .. where(e3[1]) .. '; y la del aire no se cae')
    check('esq_mover', not e3[1]:isBodyDisabled() == false and e3[1]:turn('down') == 'right' and e3[1]:turn('left') == 'up' and e3[1]:turn('right') == nil, 'por dónde sale')
    -- con uno dentro no se mueve
    local l4, e4 = room(20, 20, { crusher(4, 10, 'right', 1), corner(10, 10, 'down-left') }, withSwitches({}), LINKS)
    step(l4, e4, 0.5); fire(l4)
    local inside, moved = false, false
    step(l4, e4, 3, function()
        if e4[1].cc == 10 and e4[1].cr == 10 then inside = true; if e4[2]:tryMove(l4, 1, 0) or e4[2]:tryMove(l4, 0, -1) then moved = true end end
    end)
    check('esq_mover', inside and not moved and e4[1].cr == 19, 'con el Aplastador dentro, quieta')
    -- pesa en una placa, y no se sale de su sala
    local l5, e5 = room(16, 12, { corner(8, 11, 'up-right'), plate(8, 11, 'hold') })
    step(l5, e5, 0.5)
    check('esq_mover', l5:sourceOn(8, 11), 'encima de una placa, la pisa')
end)
case('esq_espera', function()
    for _, dt in ipairs(FPS) do
        local level, es = room(20, 20, { crusher(4, 10, 'right', 1), corner(10, 10, 'down-left') }, withSwitches({}), LINKS)
        step(level, es, 0.5, nil, dt); fire(level)
        local put1 = false
        step(level, es, 3, function()
            if not put1 and es[1].cc == 10 and es[1].cr == 10 then put1 = true; level:setTileRaw(10, 11, 1) end
        end, dt)
        local waits = es[1].cc == 10 and es[1].cr == 10 and es[1].state == 'charge'
        level:setTileRaw(10, 11, 0); step(level, es, 2, nil, dt)
        check('esq_espera', put1 and waits and es[1].cr == 19 and es[1].state == 'rest', ('se cierra la salida con él dentro, a %d FPS: espera=%s y sigue %s'):format(1 / dt + 0.5, tostring(waits), where(es[1])))
    end
    -- (y otro detrás de él, esperando su turno a la puerta de la esquina: al abrirse siguen los dos)
    for _, dt in ipairs(FPS) do
        local level, es = room(20, 20, { crusher(6, 10, 'right', 1), crusher(3, 10, 'right', 1), corner(10, 10, 'down-left') }, withSwitches({}), LINKS)
        step(level, es, 0.5, nil, dt); fire(level)
        local shut = false
        step(level, es, 3, function()
            if not shut and es[1].cc == 10 and es[1].cr == 10 then shut = true; level:setTileRaw(10, 11, 1) end
        end, dt)
        local queue = es[1].cc == 10 and es[1].cr == 10 and es[2].cc == 9 and es[2].state == 'charge'
        level:setTileRaw(10, 11, 0); step(level, es, 3, nil, dt)
        check('esq_espera', shut and queue and es[1].cr == 19 and es[2].cc == 10 and es[2].cr == 18 and es[2].state == 'rest',
            ('otro detrás, a %d FPS: hace cola=%s y bajan los dos, %s %s'):format(1 / dt + 0.5, tostring(queue), where(es[1]), where(es[2])))
    end
end)
case('esq_dos', function()
    for _, dt in ipairs(FPS) do
        for _, k in ipairs({ 3, 4, 5, 6 }) do                                 -- (llegan a la vez, o uno detrás de otro, a la misma esquina)
            local level, es = room(20, 20, { crusher(k, 10, 'right', 1), crusher(10, 16, 'up', 2), corner(10, 10, 'down-left') },
                                   withSwitches({}), { { col = 3, row = 3, to = 1 }, { col = 3, row = 3, to = 2 } })
            send(level, es, 5, dt)
            local a, b, c = es[1], es[2], es[3]
            local function same(x, y) return x.cc == y.cc and x.cr == y.cr end
            -- (uno puede quedarse dentro, esperando a que se aparte el que se ha parado: se aparta y sigue)
            local inside = a.state == 'charge' and a or b.state == 'charge' and b or nil
            local other = inside == a and b or a
            local fine = not same(a, b) and (inside == nil and not same(a, c) and not same(b, c) or inside ~= nil and same(inside, c) and other.state == 'rest')
            local say = where(a) .. ' y ' .. where(b)
            if inside then
                fine = fine and (other:tryMove(level, 0, -1) or other:tryMove(level, -1, 0) or other:tryMove(level, 1, 0))
                step(level, es, 4, nil, dt)
                fine = fine and a.state == 'rest' and b.state == 'rest' and not same(a, c) and not same(b, c)
                say = say .. '; apartado uno, ' .. where(a) .. ' y ' .. where(b)
            end
            check('esq_dos', fine, ('desde la %d a %d FPS, de frente por la misma esquina: %s'):format(k, 1 / dt + 0.5, say))
        end
        local level, es = room(20, 20, { crusher(6, 10, 'right', 1), crusher(3, 10, 'right', 2), corner(10, 10, 'down-left') },
                               withSwitches({}), { { col = 3, row = 3, to = 1 }, { col = 3, row = 3, to = 2 } })
        send(level, es, 5, dt)
        check('esq_dos', es[1].cr == 19 and es[2].cr == 18 and es[2].cc == 10, ('en fila, a %d FPS: bajan los dos %s %s'):format(1 / dt + 0.5, where(es[1]), where(es[2])))
    end
end)

-- ── Las salas 6 y 7 de los dos niveles (sus soluciones: PRENSA y LINEA) ──
case('lento_prensa', function()
    slow = 1 / 20
    local ok, err = pcall(function() cases.prensa_6(); cases.prensa_7() end)
    slow = nil
    check('lento_prensa', ok, 'las salas 6 y 7, a 20 FPS' .. (ok and '' or ': ' .. tostring(err)))
end)
-- Volver a intentarlo sin reiniciar la sala: la caja vuelve sola con otro golpe del Activador de su cinta
case('reintento_linea', function()
    local function ends(level, es, g)
        step(level, es, 25, function() return g.state == 'boom' or g.state == 'home' end)
        local how = g.state
        step(level, es, 2)
        return how
    end
    local function col(e, o) return e.x / T + 0.5 - o end
    local rm, level, es = LINEA[6], testLevel('linea_de_montaje')
    local o, box, g = rm.o, placed(es, 'smallbox', rm.o + 8, 11), placed(es, 'trailgummy', rm.o + 3, 5)
    put(level, es, o + 3, 11); rm.solve(level, es, o, steps(), 'sin pisar la placa')
    local a, b1 = ends(level, es, g), nil
    b1 = col(box, o)
    bump(level, es, o + 5, 11); local b = ends(level, es, g); step(level, es, 5)
    local b2 = col(box, o)
    bump(level, es, o + 5, 11); local ran = dash(level, es, o + 8, o + 27)
    local c = ends(level, es, g)
    check('reintento_linea', a == 'boom' and b1 > 19 and b == 'boom' and b2 < 11 and ran and c == 'home',
          ('sala 6: %s (la caja, en la %.1f); otro golpe la devuelve a la %.1f; el siguiente, %s'):format(a, b1, b2, c))
    rm, level, es = LINEA[7], testLevel('linea_de_montaje')
    o, box, g = rm.o, placed(es, 'smallbox', rm.o + 13, 11), placed(es, 'trailgummy', rm.o + 3, 5)
    put(level, es, o + 3, 11); rm.solve(level, es, o, steps(), 'sin el muelle')
    a = ends(level, es, g); b1 = col(box, o)
    bump(level, es, o + 32, 11); bump(level, es, o + 20, 9); step(level, es, 14); b2 = col(box, o)
    bump(level, es, o + 5, 11); step(level, es, 8)
    local x = col(g, o)
    bump(level, es, o + 32, 11); c = ends(level, es, g)
    check('reintento_linea', a == 'boom' and b1 > 19 and b2 < 16 and math.abs(x - 11.5) < 1.5 and c == 'home',
          ('sala 7: %s (la caja, en la %.1f); el Activador la devuelve a la %.1f y frena al siguiente en la %.1f; %s'):format(a, b1, b2, x, c))
end)
-- Los túneles de las cintas: el jugador, de pie, agachado o a saltos, no pasa de la Reja de paso (sería el peso de las placas)
case('tunel_linea', function()
    for _, q in ipairs({ { 6, 10, 12, 5 }, { 7, 15, 17, 32 } }) do
        local rm, far = LINEA[q[1]], 0
        for _, how in ipairs({ 'andando', 'agachado', 'corriendo a saltos', 'agachado a saltos' }) do
            local level, es = testLevel('linea_de_montaje')
            put(level, es, rm.o + q[2], 11)
            level:hitTile(rm.o + q[4], 9, 'head')                                 -- (con la cinta hacia dentro)
            local pa, n, grate = level.players[1], 0, (rm.o + q[3] - 1) * T
            stub.state.right, stub.state.crouch, stub.state.run = true, how:find('agachado', 1, true) ~= nil, how:find('corriendo', 1, true) ~= nil
            step(level, es, 5, function()
                n = n + 1
                -- (por encima del túnel sí se pasa, y se cae detrás de la reja: esa vuelta no cuenta y ahí acaba la prueba)
                if pa.y <= 10 * T and pa.x >= grate then return true end
                if pa.y > 10 * T then far = math.max(far, pa.x) end
                if how:find('saltos', 1, true) then stub.state.jump_pressed = n % 9 == 0; stub.state.jump = n % 9 < 4 end
            end)
            clearInput()
        end
        check('tunel_linea', far > 0 and far < (rm.o + q[3] - 1) * T, ('sala %d: por abajo llega a la columna %.1f (la reja, en la %d)'):format(q[1], far / T + 0.5 - rm.o, q[3]))
    end
end)
-- Sala 7: por el hueco del suelo de arriba cabe el jugador. Ni sale por ahí ni se queda encerrado
case('hueco_linea', function()
    local rm, level, es = LINEA[7], testLevel('linea_de_montaje')
    local o = rm.o
    local up = hop(level, es, { o + 21, 9 }, { o + 23, 5 }, true)
    local pa = level.players[1]
    if not up then up = put(level, es, o + 23, 5) end                            -- (aunque no se llegue saltando)
    stub.state.right = true; step(level, es, 6, function() return pa.dying or pa.hp < 3 end); clearInput()
    local east = pa.x / T + 0.5 - o
    put(level, es, o + 23, 5); stub.state.left = true
    local down = step(level, es, 4, function() return pa.y > 7 * T end)
    clearInput(); step(level, es, 1)
    check('hueco_linea', up and east < 36 and down == true and not openAt(level, es, o + 36, 11), ('arriba llega a la columna %.1f y vuelve a caer por el hueco: %s'):format(east, tostring(down)))
end)
-- ── Los dos niveles de las Cuevas: EL ENSAYO EN SALAS (docs/design/puzzle-rooms-caves.md) ────────────────────────────────────────────────────────
-- Con el jugador de verdad de principio a fin: anda, salta, da cabezazos y culetazos; nadie lo coloca en ningún sitio después de entrar.
-- (`f` = la fila del suelo en el dibujo; en el nivel es la 14 en todas)
do
local TOP = 14
local function K(es, o, c, r) return placed(es, 'crusher', o + c, r) end
local function belled(es, o, c, r) return placed(es, 'echobell', o + c, r) end
local function caveLevel(id) local level, es = testLevel(id); for _, e in ipairs(es) do if e.onSoloStart then e:onSoloStart(level) end end return level, es end
local function again(level) return { prepare = function(e) if e.onSoloStart then e:onSoloStart(level) end end } end
local function feetRow(pa) local q = pa:getOuterBounds(); return math.floor((q.y + q.h - 2) / T) + 1 end
local function here(level, o) local pa = level.players[1]; return ('%.1f,%d%s'):format(pa.x / T + 0.5 - o, feetRow(pa), pa.onGround and '' or ' (aire)') end
-- W anda hasta una columna · J salta a una casilla (doble; `up`, sin moverse de lado hasta estar por encima) · U cabezazo recto · PD culetazo
local function W(level, es, c, run, secs) if math.abs(level.players[1].x - cx(c)) < (slow and 9 or 5) then return true end return go(level, es, c, run, secs) or slow and math.abs(level.players[1].x - cx(c)) < 14 end
local function J(level, es, c, r, up)
    local pa = level.players[1]; local x, landed = cx(c), nil
    local function steer()
        local q = pa:getOuterBounds(); local ok = not up or q.y + q.h <= r * T
        stub.state.right, stub.state.left = ok and pa.x < x - 8, ok and pa.x > x + 8
        if pa.onGround and landed ~= nil then return true end
        landed = landed or (pa.vy > 0 and pa.vy) or nil
    end
    stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, DT); stub.state.jump_pressed = false
    step(level, es, 0.7, function() steer(); return pa.vy > -30 end)
    stub.state.jump = false; step(level, es, DT); stub.state.jump, stub.state.jump_pressed = true, true
    step(level, es, DT); stub.state.jump_pressed = false; landed = nil
    step(level, es, 2.5, steer); clearInput(); step(level, es, 0.1)
    return feetRow(pa) == r and pa.onGround
end
local function U(level, es, single)
    local pa = level.players[1]; local prev, hit = 0, false
    local function up() hit = hit or prev < -90 and pa.vy >= 0; prev = pa.vy; return hit or pa.vy > -30 end
    for i = 1, single and 1 or 2 do
        prev = 0; stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, DT, up); stub.state.jump_pressed = false
        step(level, es, 0.6, up)
        if hit then break end
        if i == 1 and not single then stub.state.jump = false; step(level, es, DT) end
    end
    clearInput(); step(level, es, 1.2, function() return pa.onGround end)
end
local PD = pound
-- Toca la campana, hace `fn` y espera a que suene
local function rehearse(level, es, o, S, bell, fn, what)
    if bell.state ~= 'listen' then
        S.must(W(level, es, bell.col), 'llegar a la campana'); step(level, es, 1.5, function() return level.players[1].onGround end)
        if bell.state ~= 'listen' then
            stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, DT); stub.state.jump_pressed = false
            step(level, es, 0.4, function() return bell.state == 'listen' end); clearInput(); step(level, es, 1.5, function() return level.players[1].onGround end)
        end
    end
    S.must(bell.state == 'listen', 'escucha (' .. tostring(bell.state) .. ')')
    fn()
    local t = bell.t; S.why0 = here(level, o)
    step(level, es, 30, function() return bell.state ~= 'listen' end)
    S.must(bell.echo ~= nil, 'suena'); S.ens = ('ensayo %.1f s, acaba en %s'):format(t, S.why0)
    step(level, es, 1.5, function() return level.players[1].onGround end); step(level, es, 0.05)
end
local function openCol(level, es, c) return openAt(level, es, c, TOP) and openAt(level, es, c, TOP - 1) end

local BELFRY = {
    { o = 0, w = 24, f = 11, solve = function(level, es, o, S)
        local b = belled(es, o, 8, 12)
        rehearse(level, es, o, S, b, function() W(level, es, o + 21) end)
        W(level, es, o + 5); step(level, es, 4.5); U(level, es); step(level, es, 3)
    end },
    { o = 24, w = 24, f = 11, out = function(level, es, o, S) W(level, es, o + 13.2); S.must(J(level, es, o + 17.4, 14), 'saltar el pozo ' .. here(level, o)) end,
      solve = function(level, es, o, S)
        local b, k = belled(es, o, 5, 12), K(es, o, 11, 11)
        S.must(W(level, es, o + 6), 'a'); S.must(J(level, es, o + 8.6, 12), 'sube ' .. here(level, o)); S.must(J(level, es, o + 11, 10), 'encima ' .. here(level, o)); PD(level, es); S.must(is(k, o, 11, 12), 'baja ' .. at2(k, o))
        rehearse(level, es, o, S, b, function() W(level, es, o + 15.6); step(level, es, 1.5); W(level, es, o + 14); U(level, es) end)
        step(level, es, 11)
    end },
    { o = 48, w = 24, f = 13, open = true, solve = function(level, es, o, S)
        local b, k = belled(es, o, 4, 12), K(es, o, 10, 12)
        rehearse(level, es, o, S, b, function() J(level, es, o + 6.5, 13); W(level, es, o + 10); step(level, es, 2.5); U(level, es); U(level, es) end)
        S.must(J(level, es, o + 7.5, 13), 'escalón ' .. here(level, o)); S.must(J(level, es, o + 10, 11), 'encima ' .. here(level, o))
        step(level, es, 9, function() return k.cr == 10 end); step(level, es, 0.5); S.must(k.cr == 10, 'sube ' .. at2(k, o)); S.must(feetRow(level.players[1]) == 9, 'conmigo ' .. here(level, o))
        S.must(J(level, es, o + 13.5, 7), 'el muro ' .. here(level, o))
    end },
    { o = 72, w = 24, f = 11, out = function(level, es, o, S) W(level, es, o + 13.6); S.must(J(level, es, o + 15, 15), 'sobre el Aplastador ' .. here(level, o)); S.must(J(level, es, o + 16.8, 14), 'salir del foso ' .. here(level, o)) end,
      solve = function(level, es, o, S)
        local b, k = belled(es, o, 4, 12), K(es, o, 6, 14)
        stub.state.right = true; step(level, es, 5, function() return k.cc == o + 10 end); clearInput(); S.must(is(k, o, 10, 14), 'sobre el foso ' .. at2(k, o)); step(level, es, 0.3)
        W(level, es, o + 7.6); W(level, es, o + 9); step(level, es, 0.6); W(level, es, o + 10); U(level, es, true); S.must(is(k, o, 10, 13), 'subido ' .. at2(k, o)); W(level, es, o + 9); S.must(J(level, es, o + 7.6, 14), 'fuera del foso ' .. here(level, o))
        rehearse(level, es, o, S, b, function() W(level, es, o + 8.2); S.must(J(level, es, o + 10, 12), 'encima ' .. here(level, o)); S.must(J(level, es, o + 11.5, 10), 'repisa ' .. here(level, o)); W(level, es, o + 12); step(level, es, 5); U(level, es) end)
        W(level, es, o + 8.2); S.must(J(level, es, o + 10, 12), 'encima 2 ' .. here(level, o)); W(level, es, o + 10); step(level, es, 0.4); while k.cr < 16 and S.ok do local r = k.cr; PD(level, es); if k.cr == r then break end end; S.must(is(k, o, 10, 16), 'abajo ' .. at2(k, o))
        step(level, es, 9)
    end },
    { o = 96, w = 26, f = 11, out = function(level, es, o, S) S.must(J(level, es, o + 19.2, 14), 'salir del foso ' .. here(level, o)); S.must(J(level, es, o + 22, 14), 'el poste ' .. here(level, o)) end,
      solve = function(level, es, o, S)
        local b, k = belled(es, o, 8, 6), K(es, o, 8, 14)
        S.must(pushTo(level, es, k, o + 6, 14, o + 15), 'a la placa ' .. at2(k, o)); step(level, es, 1.5)
        W(level, es, o + 11.4); S.must(J(level, es, o + 12, 12), 'p1 ' .. here(level, o)); S.must(J(level, es, o + 13.4, 10), 'p2 ' .. here(level, o)); S.must(J(level, es, o + 10, 8), 'repisa ' .. here(level, o))
        rehearse(level, es, o, S, b, function() W(level, es, o + 3); step(level, es, 7); U(level, es, true) end)
        W(level, es, o + 10.7); step(level, es, 0.9); S.must(feetRow(level.players[1]) == 14, 'abajo ' .. here(level, o)); W(level, es, o + 13)
        stub.state.right = true; step(level, es, 3, function() return k.cc == o + 16 end); clearInput(); S.must(is(k, o, 16, 14), 'fuera de la placa ' .. at2(k, o))
        S.must(J(level, es, o + 15, 12), 'a la reja ' .. here(level, o)); W(level, es, o + 17.6); step(level, es, 0.8); S.must(feetRow(level.players[1]) == 16, 'al foso ' .. here(level, o)); W(level, es, o + 16); U(level, es, true); step(level, es, 0.2); S.must(is(k, o, 16, 13), 'sube ' .. at2(k, o))
        step(level, es, 12)
    end },
    { o = 122, w = 24, f = 13, out = function(level, es, o, S) W(level, es, o + 11.5); S.must(J(level, es, o + 15, 14), 'el poste ' .. here(level, o)) end,
      solve = function(level, es, o, S)
        local b, d, k = belled(es, o, 16, 12), belled(es, o, 6, 5), K(es, o, 11, 12)
        W(level, es, o + 12); S.must(J(level, es, o + 13, 13), 'escalón 0 ' .. here(level, o)); W(level, es, o + 15)
        rehearse(level, es, o, S, b, function() W(level, es, o + 14.4); J(level, es, o + 13, 13); W(level, es, o + 11); step(level, es, 2.5); U(level, es); U(level, es) end)
        W(level, es, o + 14.4); S.must(J(level, es, o + 13, 13), 'escalón ' .. here(level, o)); S.must(J(level, es, o + 11, 11), 'encima ' .. here(level, o))
        step(level, es, 9, function() return k.cr == 10 end); step(level, es, 0.5); S.must(is(k, o, 11, 10), 'sube ' .. at2(k, o)); S.must(J(level, es, o + 7.6, 7), 'repisa ' .. here(level, o))
        rehearse(level, es, o, S, d, function() J(level, es, o + 4, 6); W(level, es, o + 3); step(level, es, 1.5, function() return level.players[1].onGround end); W(level, es, o + 3); step(level, es, 5.5); PD(level, es) end)
        W(level, es, o + 7.6); S.must(J(level, es, o + 11, 9), 'al Aplastador ' .. here(level, o)); W(level, es, o + 11); step(level, es, 0.4); while k.cr < 12 and S.ok do local r = k.cr; PD(level, es); if k.cr == r then break end end; S.must(is(k, o, 11, 12), 'baja ' .. at2(k, o))
        step(level, es, 9)
    end },
}
local CAVING = {
    { o = 0, w = 26, f = 13, g = { 3, 5 }, solve = function(level, es, o, S, g)
        local b = belled(es, o, 9, 12)
        rehearse(level, es, o, S, b, function() W(level, es, o + 5) end)
        W(level, es, o + 12); U(level, es, true); S.must(g.state == 'walk', 'anda'); W(level, es, o + 23)
    end },
    { o = 26, w = 28, f = 8, g = { 3, 3 }, out = function(level, es, o, S) W(level, es, o + 22.6); S.must(J(level, es, o + 22.4, 17), 'tabla 1 ' .. here(level, o)); S.must(J(level, es, o + 23, 15), 'tabla 2 ' .. here(level, o)); S.must(J(level, es, o + 24.6, 14), 'fuera ' .. here(level, o)) end,
      solve = function(level, es, o, S, g)
        local b = belled(es, o, 8, 12)
        W(level, es, o + 5); U(level, es, true); S.must(g.state == 'walk', 'anda')
        rehearse(level, es, o, S, b, function() W(level, es, o + 11); step(level, es, 1.5, function() local pa = level.players[1]; return pa.onGround and (pa.landStopT or 0) <= 0 end); S.must(step(level, es, 5, function() return g.x > cx(o + 9) + 50 or g.state ~= 'walk' end) and g.state == 'walk', 'lo ve pasar'); PD(level, es) end)
        S.must(g.state == 'walk', 'vuelve a andar ' .. at(g))
        W(level, es, o + 9); S.must(J(level, es, o + 13, 14), 'salta el foso ' .. here(level, o)); W(level, es, o + 16); step(level, es, 1.5, function() return level.players[1].onGround end); W(level, es, o + 21)
        S.must(step(level, es, 5, function() return g.x > cx(o + 13) + 50 or g.state ~= 'walk' end) and g.state == 'walk', 'pasa el segundo ' .. at(g)); U(level, es)
    end },
    { o = 54, w = 24, f = 13, g = { 9, 10 }, out = function(level, es, o, S) W(level, es, o + 5.1); step(level, es, 1) end,
      solve = function(level, es, o, S, g)
        local b, k = belled(es, o, 7, 9), K(es, o, 12, 12)
        W(level, es, o + 3); S.must(J(level, es, o + 4, 13), 'escalón 1 ' .. here(level, o)); W(level, es, o + 12); step(level, es, 0.5); for _ = 1, 4 do if k.cr > 10 then U(level, es) end end; S.must(k.cr <= 10, 'sube ' .. at2(k, o))
        W(level, es, o + 5.2); S.must(J(level, es, o + 4, 13), 'escalón ' .. here(level, o)); S.must(J(level, es, o + 6.4, 11), 'losa ' .. here(level, o))
        rehearse(level, es, o, S, b, function() W(level, es, o + 10.6); S.must(J(level, es, o + 12, k.cr - 1), 'encima ' .. here(level, o)); S.must(J(level, es, o + 13.6, 7), 'repisa ' .. here(level, o)); W(level, es, o + 20); step(level, es, 3); U(level, es) end)
        W(level, es, o + 10.6); S.must(J(level, es, o + 12, k.cr - 1), 'encima 2 ' .. here(level, o)); W(level, es, o + 12); while k.cr < 12 and S.ok do local r = k.cr; PD(level, es); if k.cr == r then break end end; S.must(is(k, o, 12, 12), 'puente ' .. at2(k, o))
        S.must(g.state ~= 'boom', 'a tiempo ' .. at(g)); step(level, es, 9, function() return g.state == 'walk' end)
    end },
    { o = 78, w = 26, f = 11, g = { 3, 3 }, solve = function(level, es, o, S, g)
        local b, t, u = belled(es, o, 6, 12), K(es, o, 7, 7), K(es, o, 15, 7)
        W(level, es, o + 9); U(level, es, true); S.must(g.state == 'walk', 'anda')
        rehearse(level, es, o, S, b, function() W(level, es, o + 10); step(level, es, 4.5); W(level, es, o + 12); step(level, es, 1.5, function() return level.players[1].onGround end); step(level, es, 0.4); PD(level, es) end)
        W(level, es, o + 10); S.must(J(level, es, o + 15, 14), 'salta el foso ' .. here(level, o)); step(level, es, 4, function() return openAt(level, es, o + 17, 14) end); S.must(W(level, es, o + 21), 'pasa la reja ' .. here(level, o))
        S.must(step(level, es, 9, function() return g.x > cx(o + 15) + 50 or g.state ~= 'walk' end) and g.state == 'walk', 'pasa el segundo ' .. at(g)); U(level, es, true)
    end },
    { o = 104, w = 30, f = 13, g = { 3, 7 }, solve = function(level, es, o, S, g)
        local b, k = belled(es, o, 4, 12), K(es, o, 8, 12)
        rehearse(level, es, o, S, b, function() J(level, es, o + 7.4, 14); W(level, es, o + 8); step(level, es, 2.5); for _ = 1, 5 do if k.cr > 9 then U(level, es) end end; S.must(k.cr == 9, 'subirlo ' .. at2(k, o)); W(level, es, o + 11); U(level, es, true); W(level, es, o + 16) end)
        S.must(J(level, es, o + 6, 13), 'escalón ' .. here(level, o)); S.must(J(level, es, o + 8, 11), 'encima ' .. here(level, o))
        step(level, es, 9, function() return k.cr == 9 end); step(level, es, 0.4); S.must(is(k, o, 8, 9), 'sube ' .. at2(k, o)); S.must(J(level, es, o + 9.6, 6, true), 'repisa ' .. here(level, o)); W(level, es, o + 14)
        S.must(step(level, es, 12, function() return g.x > cx(o + 11) + 50 or g.state == 'boom' end) and g.state == 'walk', 'pasa el primero ' .. at(g)); U(level, es, true)
        W(level, es, o + 25.5); step(level, es, 1)
    end },
}
local CAVES = { campanario_hundido = { BELFRY, 'campanario' }, gummy_espeleologo = { CAVING, 'espeleologo' } }
local function gummyOf(es, room) return room.g and placed(es, 'trailgummy', room.o + room.g[1], room.g[2] + TOP - room.f) end
local function shutCave(level, es, room) return room.open or not openCol(level, es, room.o + room.w) end

-- La solución de una sala, y salir andando
local function solveCave(level, es, room)
    local S, g, o, pa = steps(), gummyOf(es, room), room.o, level.players[1]
    room.solve(level, es, o, S, g)
    if g then gone(level, es, g, 60); S.must(g.state == 'home', 'el Gummy, ' .. at(g)) end
    step(level, es, 1.2); S.must(openCol(level, es, o + room.w), 'abierto')
    if S.ok and room.out then room.out(level, es, o, S) end
    if S.ok then stub.state.right = true; S.must(step(level, es, 8, function() return pa.x > (o + room.w) * T + 24 end) == true, 'salir andando: se queda en ' .. here(level, o)); clearInput() end
    S.must(pa.hp == 3, 'sin un rasguño')
    return S.ok, ('%s · %s'):format(S.why and 'falla: ' .. S.why or 'bien', S.ens or '')
end

local rnd = love.math.random
local function crushers(es, rm) local t = {}; for _, e in ipairs(es) do if e.room == rm and e.def.name == 'crusher' then t[#t + 1] = e end end return t end
local function bells(es, rm) local t = {}; for _, e in ipairs(es) do if e.room == rm and e.def.name == 'echobell' then t[#t + 1] = e end end return t end
local function stateOf(level, es, rm) local s = {}; for _, e in ipairs(crushers(es, rm)) do s[#s + 1] = e.cc .. ',' .. e.cr .. ',' .. e.state end; for _, t in ipairs(rm.tiles) do s[#s + 1] = level:getRaw(t[1], t[2]) end return table.concat(s, ' ') end
local function mash(level, es, room, o, stop)
    local pa, rm, k = level.players[1], level.players[1].room, rnd(100)
    local bl = bells(es, rm)
    if k <= 30 then go(level, es, o + 2 + rnd() * (room.w - 3), rnd() < 0.4, 0.4 + rnd() * 2)
    elseif k <= 55 then local d = rnd() < 0.5 and 'left' or 'right'; stub.state[d], stub.state.run = true, rnd() < 0.5; stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, DT); stub.state.jump_pressed = false; step(level, es, rnd() * 0.45); stub.state.jump = false; step(level, es, DT)
        if rnd() < 0.7 then stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, DT); stub.state.jump_pressed = false end; step(level, es, 0.3 + rnd() * 0.5); clearInput()
    elseif k <= 68 then U(level, es, rnd() < 0.5)
    elseif k <= 80 then PD(level, es)
    elseif k <= 85 then stub.state.crouch = true; step(level, es, 0.4); clearInput()
    elseif k <= 92 and bl[1] then local b = bl[rnd(#bl)]; go(level, es, b.col, true, 2); U(level, es, true)
    elseif k <= 95 then local c = crushers(es, rm)[1]; if c then go(level, es, c.cc + (rnd() < 0.5 and -1 or 1) * 0.6, false, 2) end
    else step(level, es, rnd() * 2.5) end
    clearInput(); step(level, es, 0.05)
end

for _, id in ipairs({ 'campanario_hundido', 'gummy_espeleologo' }) do
    local rooms, short = CAVES[id][1], CAVES[id][2]
    for i, room in ipairs(rooms) do
        case(short .. '_' .. i, function()
            local level, es = caveLevel(id); put(level, es, room.o + 3, TOP); step(level, es, 0.3)
            shot(level, es, short .. '_' .. i .. '.png', room.o, room.w)
            local shut = shutCave(level, es, room); local ok, what = solveCave(level, es, room)
            check(short .. '_' .. i, shut and ok, what)
        end)
    end
    -- (en orden en el MISMO nivel, cada una tras liarla al azar un rato y reiniciarla; se pasa a la siguiente andando)
    case('seguido_' .. short, function()
        love.math.setRandomSeed(tonumber(os.getenv('SEED') or '1'))
        local level, es = caveLevel(id)
        for i, room in ipairs(rooms) do
            put(level, es, room.o + 3, TOP); step(level, es, 0.3); local rm = level.rooms[i]
            for _ = 1, 12 do if level.players[1].room == rm then mash(level, es, room, room.o) end end
            put(level, es, room.o + 3, TOP); step(level, es, 0.2); level.players[1].hp = 3
            Rooms.reset(level, rm, es, level.players, again(level)); step(level, es, 0.6)
            local shut = shutCave(level, es, room); local ok, what = solveCave(level, es, room)
            check('seguido_' .. short, shut and ok, ('sala %d, tras liarla y reiniciar: %s'):format(i, what))
        end
    end)
    for _, fps in ipairs({ 20, 144 }) do
        local tag = (fps == 20 and 'lento_' or 'rapido_') .. short
        case(tag, function()
            slow = 1 / fps
            local ok, err = pcall(function() for i = 1, #rooms do cases[short .. '_' .. i]() end end)
            slow = nil
            check(tag, ok, ('todas, a %d FPS%s'):format(fps, ok and '' or ': ' .. tostring(err)))
        end)
    end
    -- AL AZAR (con la campana también): nunca se pasa sin eco, nadie se queda dentro de nada, y el reinicio lo deja como al empezar. RUNS, SECS, SEED
    case('azar_' .. short, function()
        local RUNS, SECS = tonumber(os.getenv('RUNS') or '2'), tonumber(os.getenv('SECS') or '45')
        for i, room in ipairs(rooms) do
            love.math.setRandomSeed(tonumber(os.getenv('SEED') or '1') * 1000 + i); local open, solo, stuck, bad, rungs, how = 0, 0, 0, 0, 0, {}
            for _ = 1, RUNS do
                local level, es = caveLevel(id); put(level, es, room.o + 3, TOP); step(level, es, 0.3); local pa, rm = level.players[1], level.rooms[i]
                local s0, rang, seen = stateOf(level, es, rm), 0, {}
                for _ = 1, math.floor(SECS / 0.9) do
                    mash(level, es, room, room.o)
                    for _, b in ipairs(bells(es, rm)) do if b.echo and not seen[b.echo] then seen[b.echo] = true; rang = rang + 1 end end
                    if pa.dying or pa.alive == false then break end
                    local q = pa:getOuterBounds()
                    if level:collisionAt(q.x + q.w / 2, q.y + q.h / 2) then stuck = stuck + 1; how[#how + 1] = 'dentro de la pared ' .. here(level, room.o); break end
                    if pa.x > cx(room.o + room.w) then open = open + 1; if rang == 0 then solo = solo + 1; how[#how + 1] = 'pasada SIN ECO' end break end
                end
                rungs = rungs + rang
                if pa.room == rm and not pa.dying then
                    clearInput(); Rooms.reset(level, rm, es, level.players, again(level)); step(level, es, 0.6)
                    if stateOf(level, es, rm) ~= s0 or #level.echoes > 0 then bad = bad + 1; how[#how + 1] = 'reinicio distinto' end
                end
            end
            check('azar_' .. short, solo == 0 and stuck == 0 and bad == 0, ('sala %d: %d partidas de %d s, suena %d veces, se pasa %d, sin eco %d %s'):format(i, RUNS, SECS, rungs, open, solo, table.concat(how, ' · '):sub(1, 200)))
        end
    end)
end

-- LO PRIMERO QUE SE LE OCURRE A CUALQUIERA, sin la campana: nada abre la salida (en la 2 sí, pero desde un pozo del que no se sale: hay reinicio abajo)
-- (la revisión de la 0.6.75) Resuelta la sala, se puede esperar junto a la salida: el Aplastador lanzado desde donde toca no quita nada a quien está en el suelo
case('espera_campanario', function()
    for _, q in ipairs({ { 1, { 3, 6 }, { 5, 12 }, { 5, 12, 20, 23 } }, { 2, { 11, 12 }, { 14, 20 }, { 5, 9, 12, 18, 21 } }, { 2, { 11, 13 }, { 14, 20 }, { 5, 9, 12, 18, 21 } },
                         { 5, { 16, 13 }, { 3, 6 }, { 19, 21, 23, 25 } }, { 6, { 11, 12 }, { 3, 11 }, { 6, 14, 18, 22 } }, { 6, { 11, 13 }, { 3, 11 }, { 14, 18, 22 } } }) do
        local lost, cols, flew = 0, {}, true
        for _, c in ipairs(q[4]) do
            local o = BELFRY[q[1]].o; local level, es = caveLevel('campanario_hundido'); put(level, es, o + c, TOP); step(level, es, 0.3)
            local k; for _, e in ipairs(es) do if e.def.name == 'crusher' and e.cc > o and e.cc <= o + BELFRY[q[1]].w then k = e end end
            k.cc, k.cr = o + q[2][1], q[2][2]; k.x, k.y = cx(k.cc), cx(k.cr); step(level, es, 0.1)
            local pa, was = level.players[1], k.cc; local hp = pa.hp
            level:hitTile(o + q[3][1], q[3][2], 'head'); step(level, es, 3)
            if k.alive and k.cc == was then flew = false end
            if pa.hp < hp then lost = lost + 1; cols[#cols + 1] = c end
        end
        check('espera_campanario', lost == 0 and flew, ('sala %d, lanzado desde la fila %d: sale %s; quita vida en %d de %d sitios %s'):format(q[1], q[2][2], tostring(flew), lost, #q[4], table.concat(cols, ',')))
    end
end)
-- (lo mismo) De donde no se vuelve se llega siempre a un botón de reinicio
case('boton_espeleologo', function()
    for _, q in ipairs({ { 1, 24, 14 }, { 2, 11, 19 }, { 2, 17, 19 }, { 2, 23, 19 }, { 2, 24, 14 }, { 4, 12, 19 }, { 4, 24, 14 }, { 4, 18, 14 }, { 5, 28, 14 }, { 5, 24, 14 } }) do
        local o = CAVING[q[1]].o; local level, es = caveLevel('gummy_espeleologo'); put(level, es, o + q[2], q[3]); step(level, es, 0.3)
        local pa, found = level.players[1], nil
        for _, d in ipairs({ 'left', 'right' }) do
            if not found then stub.state[d] = true; step(level, es, 12, function() found = require('src/world/entities/types/mechanisms/roomreset').class.usable(es, pa); return found end); clearInput() end
        end
        check('boton_espeleologo', found ~= nil, ('sala %d, desde (%d,%d), andando: %s'):format(q[1], q[2], q[3], found and ('el botón de la columna %d'):format(found.col - o) or 'NINGÚN botón, acaba en ' .. here(level, o)))
    end
end)
-- (lo mismo) Suena con el jugador justo en el borde: o está dentro y vuelve, o se ha ido y se anula; nunca las dos cosas (se quedaban las dos salas cerradas)
case('ensayo_borde', function()
    for _, off in ipairs({ -30, -1.5, -1, -0.5, 0, 0.5, 4 }) do
        local o = BELFRY[3].o; local level, es = caveLevel('campanario_hundido'); local b = belled(es, o, 4, 12); put(level, es, o + 5, TOP); step(level, es, 0.3)
        local pa = level.players[1]; b:startListening(pa, level); step(level, es, 0.5)
        put(level, es, o + 22, TOP); local q = pa:getOuterBounds(); pa.x = pa.x + (o + 24) * T + off - q.x; pa.vx = 0
        step(level, es, DT); if b.state == 'listen' then b.t = (b.props.time or 20) - DT end; step(level, es, 0.4)
        local r3, r4 = level.rooms[3], level.rooms[4]
        local back = pa.x < (o + 12) * T
        check('ensayo_borde', not r4.closed and back == not r3.closed, ('a %.1f px del borde: %s; la 3 %s, la 4 %s'):format(off, back and 'vuelve a la campana' or 'se queda en la 4', r3.closed and 'cerrada' or 'abierta', r4.closed and 'CERRADA' or 'abierta'))
    end
end)
case('directo_campanario', function()
    for _, fps in ipairs({ 60, 20 }) do slow = 1 / fps
        for i, try in ipairs({
            function(level, es, o) W(level, es, o + 5); U(level, es); step(level, es, 3); W(level, es, o + 21); step(level, es, 3) end,
            function(level, es, o) W(level, es, o + 15.6); step(level, es, 1.5); W(level, es, o + 14); U(level, es); step(level, es, 3); for _ = 1, 4 do J(level, es, o + 16, 14); J(level, es, o + 13, 14) end end,
            function(level, es, o) J(level, es, o + 6.5, 13); W(level, es, o + 10); U(level, es); U(level, es); J(level, es, o + 7.5, 13); J(level, es, o + 10, 9); for _ = 1, 4 do J(level, es, o + 13.5, 7) end end,
            function(level, es, o) local k = K(es, o, 6, 14); stub.state.right = true; step(level, es, 5, function() return k.cc == o + 10 end); clearInput(); W(level, es, o + 7.6); W(level, es, o + 9); step(level, es, 0.6); W(level, es, o + 10); U(level, es, true)
                W(level, es, o + 9); J(level, es, o + 7.6, 14); J(level, es, o + 10, 12); J(level, es, o + 11.5, 10); W(level, es, o + 12); U(level, es); step(level, es, 4) end,
            function(level, es, o) local k = K(es, o, 8, 14); pushTo(level, es, k, o + 6, 14, o + 15); step(level, es, 1.5); J(level, es, o + 12, 12); J(level, es, o + 13.4, 10); J(level, es, o + 10, 8); W(level, es, o + 3); U(level, es, true); step(level, es, 4) end,
            function(level, es, o) W(level, es, o + 12); J(level, es, o + 13, 13); W(level, es, o + 11); U(level, es); U(level, es); J(level, es, o + 13, 13); for _ = 1, 4 do J(level, es, o + 11, 9); J(level, es, o + 7.6, 7) end end,
        }) do
            local room = BELFRY[i]; local level, es = caveLevel('campanario_hundido'); put(level, es, room.o + 3, TOP); step(level, es, 0.3); try(level, es, room.o); clearInput()
            local pa = level.players[1]; local past = pa.x > cx(room.o + room.w); stub.state.right = true; step(level, es, 5); clearInput(); past = past or pa.x > cx(room.o + room.w)
            check('directo_campanario', not past and (i == 2 or shutCave(level, es, room)), ('sala %d, a %d FPS, sin la campana: acaba en %s, %s'):format(i, fps, here(level, room.o), past and 'FUERA' or 'dentro'))
        end
    end slow = nil
end)

-- Soltar al Gummy sin más: explota y vuelve a esperar en su madriguera; no se pierde nada. Y en la 1, corriendo de una placa a la otra, no llega
case('directo_espeleologo', function()
    for _, fps in ipairs({ 60, 20 }) do slow = 1 / fps
        for i, room in ipairs(CAVING) do
            local level, es = caveLevel('gummy_espeleologo'); put(level, es, room.o + 3, TOP); step(level, es, 0.3); local g = gummyOf(es, room)
            if i == 3 then for _ = 1, 2 do K(es, room.o, 12, 12):tryMove(level, 0, -1); step(level, es, 0.4) end end          -- (a su palanca solo se llega con el puente subido)
            for _, l in ipairs(level.links) do if l.to == g.props.id then level:hitTile(l.col, l.row, 'head') end end
            step(level, es, 0.2); local off = g.state == 'walk'
            if i == 1 then put(level, es, room.o + 5, TOP); step(level, es, 9, function() return g.x > cx(room.o + 13) + 40 or g.state == 'boom' end); go(level, es, room.o + 23, true) end
            gone(level, es, g, 25); step(level, es, 1.5)
            check('directo_espeleologo', off and g.state == 'wait' and shutCave(level, es, room), ('sala %d, a %d FPS: sale=%s, explota y vuelve a esperar=%s'):format(i, fps, tostring(off), tostring(g.state == 'wait')))
        end
    end slow = nil
end)

-- La 3 del Gummy, sin eco y a toda velocidad: subir el puente, dar a la palanca, bajar y dejarlo de puente. El Gummy llega antes
case('prisa_espeleologo', function()
    for _, up in ipairs({ 1, 2 }) do
        local level, es = caveLevel('gummy_espeleologo'); local o = CAVING[3].o; local g, k = gummyOf(es, CAVING[3]), K(es, o, 12, 12)
        put(level, es, o + 12, TOP); local pa = level.players[1]; for _ = 1, up do U(level, es); step(level, es, 0.3) end
        put(level, es, o + 20, 7); step(level, es, 0.3); U(level, es); local off = g.state
        go(level, es, o + 13.2, true, 4); stub.state.left = true; step(level, es, 0.4, function() return pa.x < cx(o + 12.2) end); clearInput()
        for _ = 1, 3 do if k.cr < 12 then PD(level, es) end end; gone(level, es, g, 12)
        check('prisa_espeleologo', off == 'walk' and g.state ~= 'home', ('subido %d, sin eco y corriendo: el Gummy acaba %s, el puente en la fila %d'):format(up, g.state, k.cr))
    end
end)
-- ── Los dos niveles de la Isla Estelar: EL POLVO Y EL COMPÁS EN SALAS (docs/design/puzzle-rooms-starway.md) ──────────────────────────────────────────
;(function()
local LK, AS = 'esclusas_estelares', 'gummy_astronauta'
-- (en su sala, a la entrada, en el instante `t` del compás. Filas y columnas, las del dibujo: o y dy pasan al nivel)
local function place(level, i) local rm = level.rooms[i]; return rm.col - 1, rm.row - 1, rm end
local function starLevel(id, i, t)
    local level, es = caveLevel(id); local o, dy, rm = place(level, i)
    level.beat.t = t or 0; level:updateSwitchBlocks(true)
    put(level, es, rm.entry[1], rm.entry[2]); step(level, es, 0.2)
    return level, es, o, dy, rm
end
local function kk(es, o, dy, c, r) return placed(es, 'crusher', o + c, dy + r) end
local function pos(k, o, dy) return ('(%d,%d %s)'):format(k.cc - o, k.cr - dy, k.alive and k.state or 'explotado') end
local function beatTo(level, es, t) return step(level, es, 8.1, function() return math.abs((level.beat.t - t) % 8) < (slow or DT) * 1.01 end) end
local function push(level, es, k, way, to, secs)        -- (andando contra él hasta la columna `to`)
    stub.state[way] = true; local ok = step(level, es, secs or 8, function() return k.cc == to end); clearInput(); step(level, es, 0.25); return ok
end
-- (un saltito, sin mantener el botón, hasta posarse; `hold` = s con el botón apretado)
local function H(level, es, c, r, hold)
    local pa = level.players[1]; local x = cx(c)
    local function steer() stub.state.right, stub.state.left = pa.x < x - 8, pa.x > x + 8; return pa.onGround and pa.vy >= 0 end
    stub.state.jump, stub.state.jump_pressed = true, true; step(level, es, DT); stub.state.jump_pressed = false
    step(level, es, hold or 0.1, function() steer() end); stub.state.jump = false; step(level, es, 4, steer); clearInput(); step(level, es, 0.1)
    return pa.onGround and feetRow(pa) == r
end
local function rides(level, es) step(level, es, 9, function() return level.players[1].onGround end) end

local LOCKS = {
    function(level, es, o, dy, S)
        local k = kk(es, o, dy, 11, 12)
        W(level, es, o + 9.8); S.must(J(level, es, o + 12.2, dy + 12), 'al otro lado ' .. here(level, o)); S.must(push(level, es, k, 'left', o + 7), 'a la columna ' .. pos(k, o, dy))
        step(level, es, 4); S.must(k.cr == dy + 4, 'arriba ' .. pos(k, o, dy)); W(level, es, o + 4); U(level, es, true); step(level, es, 2.5); S.must(not k.alive, 'rompe ' .. pos(k, o, dy))
        W(level, es, o + 7); S.must(J(level, es, o + 10, dy + 8, true), 'tabla 1 ' .. here(level, o)); S.must(J(level, es, o + 11, dy + 6, true), 'tabla 2 ' .. here(level, o)); S.must(J(level, es, o + 14.6, dy + 5), 'saliente ' .. here(level, o))
        W(level, es, o + 16.8); S.must(J(level, es, o + 18.6, dy + 4), 'repisa ' .. here(level, o))
    end,
    function(level, es, o, dy, S)
        local t, u, v = kk(es, o, dy, 7, 5), kk(es, o, dy, 17, 5), kk(es, o, dy, 20, 5)
        W(level, es, o + 5.9); S.must(J(level, es, o + 8.6, dy + 5), 'salta T ' .. here(level, o)); W(level, es, o + 10.6); S.must(J(level, es, o + 14, dy + 5), 'salta el pozo ' .. here(level, o)); W(level, es, o + 15.8); S.must(J(level, es, o + 18.4, dy + 5), 'salta U ' .. here(level, o))
        S.must(push(level, es, u, 'left', o + 12), 'U al pozo'); step(level, es, 3); S.must(u.cr == dy + 12, 'abajo ' .. pos(u, o, dy))
        W(level, es, o + 18.8); S.must(J(level, es, o + 21.4, dy + 5), 'salta V ' .. here(level, o)); S.must(push(level, es, v, 'left', o + 12), 'V al pozo'); step(level, es, 3); S.must(v.cr == dy + 11, 'encima ' .. pos(v, o, dy))
        W(level, es, o + 13.4); S.must(J(level, es, o + 10, dy + 5), 'vuelve ' .. here(level, o)); W(level, es, o + 8.2); S.must(J(level, es, o + 5.6, dy + 5), 'detrás de T ' .. here(level, o)); S.must(push(level, es, t, 'right', o + 12), 'T al pozo'); step(level, es, 3); S.must(t.cr == dy + 10, 'el tercero ' .. pos(t, o, dy))
        W(level, es, o + 4); U(level, es, true); step(level, es, 2); S.must(not t.alive, 'rompe ' .. pos(t, o, dy)); W(level, es, o + 12); step(level, es, 2)
    end,
    function(level, es, o, dy, S, at)
        W(level, es, o + 6); beatTo(level, es, at or 6.9); U(level, es, true); step(level, es, 3)
        local k = kk(es, o, dy, 3, 3); S.must(k.cc == o + 25, 'llega ' .. pos(k, o, dy))
    end,
    function(level, es, o, dy, S)
        local t, u = kk(es, o, dy, 11, 12), kk(es, o, dy, 8, 12)
        W(level, es, o + 6.9); S.must(J(level, es, o + 9.5, dy + 12), 'salta U ' .. here(level, o)); S.must(push(level, es, t, 'right', o + 13), 'T a la columna')
        W(level, es, o + 9.2); S.must(J(level, es, o + 6.6, dy + 12), 'vuelve ' .. here(level, o)); W(level, es, o + 5); U(level, es, true); step(level, es, 3); S.must(t.cr == dy + 6, 'aparcado ' .. pos(t, o, dy))
        U(level, es, true); step(level, es, 1); S.must(t.cr == dy + 6, 'no baja ' .. pos(t, o, dy))
        S.must(push(level, es, u, 'right', o + 20, 14), 'U al fondo ' .. pos(u, o, dy)); step(level, es, 0.5); W(level, es, o + 3); U(level, es, true); step(level, es, 2); S.must(not u.alive, 'rompe ' .. pos(u, o, dy))
        W(level, es, o + 19); S.must(J(level, es, o + 20, dy + 10), 'tabla ' .. here(level, o)); S.must(J(level, es, o + 21.6, dy + 8, true), 'arriba ' .. here(level, o))
    end,
    function(level, es, o, dy, S)
        local u, t = kk(es, o, dy, 5, 4), kk(es, o, dy, 14, 4)
        W(level, es, o + 3.8); beatTo(level, es, 0.3); S.must(push(level, es, u, 'right', o + 8), 'U al pozo')
        S.must(J(level, es, o + 10, dy + 4), 'salta ' .. here(level, o)); W(level, es, o + 12.8); beatTo(level, es, 0.3); S.must(push(level, es, t, 'right', o + 17), 'T al pozo'); W(level, es, o + 15.4)
        step(level, es, 8, function() return t.cr == dy + 7 and u.cr == dy + 11 and t.state == 'rest' and u.state == 'rest' end); S.must(t.cr == dy + 7 and u.cr == dy + 11, 'a la vez ' .. pos(t, o, dy) .. pos(u, o, dy))
        S.must(J(level, es, o + 19, dy + 4), 'salta 2 ' .. here(level, o)); W(level, es, o + 20.6); S.must(J(level, es, o + 22.6, dy + 3), 'al poyete ' .. here(level, o)); W(level, es, o + 24); step(level, es, 3); S.must(not t.alive, 'T rompe ' .. pos(t, o, dy)); S.must(u.cc == o + 22, 'U golpea ' .. pos(u, o, dy))
        W(level, es, o + 17); step(level, es, 9, function() return feetRow(level.players[1]) == dy + 7 and level.players[1].onGround end); S.must(feetRow(level.players[1]) == dy + 7, 'baja ' .. here(level, o)); W(level, es, o + 19)
    end,
    function(level, es, o, dy, S)
        local t, u = kk(es, o, dy, 6, 13), kk(es, o, dy, 10, 12)
        W(level, es, o + 3.6); S.must(J(level, es, o + 6, dy + 12), 'encima de T ' .. here(level, o)); S.must(J(level, es, o + 8.6, dy + 12), 'salta el foso ' .. here(level, o)); S.must(push(level, es, u, 'right', o + 14), 'U en su sitio ' .. pos(u, o, dy) .. here(level, o))
        W(level, es, o + 10); U(level, es, true); step(level, es, 4); S.must(t.cr == dy + 2 and u.cr == dy + 2, 'los dos al techo ' .. pos(t, o, dy) .. pos(u, o, dy))
        W(level, es, o + 6); S.must(H(level, es, o + 3.4, dy + 12), 'vuelve ' .. here(level, o)); W(level, es, o + 3); U(level, es, true); step(level, es, 2.5); S.must(t.cc == o + 13, 'para contra U ' .. pos(t, o, dy))
        W(level, es, o + 6); S.must(H(level, es, o + 8.6, dy + 12), 'a la palanca ' .. here(level, o)); W(level, es, o + 10); beatTo(level, es, 7); U(level, es, true); step(level, es, 1.4); S.must(t.cr == dy + 7, 'en el cristal ' .. pos(t, o, dy))
        W(level, es, o + 5); S.must(H(level, es, o + 3.8, dy + 12, 0.3), 'vuelve 2 ' .. here(level, o)); W(level, es, o + 3); U(level, es, true); step(level, es, 1.5); S.must(not t.alive, 'rompe ' .. pos(t, o, dy))
        W(level, es, o + 7); S.must(H(level, es, o + 8.6, dy + 12, 0.3), 'a la palanca 2 ' .. here(level, o)); W(level, es, o + 10); U(level, es, true); step(level, es, 1.5); W(level, es, o + 22); S.must(J(level, es, o + 24, dy + 7, true), 'al hueco ' .. here(level, o))
    end,
}

-- El Gummy de cada sala: su fila, y el Activador que lo suelta
-- (en la 3, la 4 y la 6, una placa de un solo uso, encima de una tabla)
local GR, BP, ONCE = { 9, 9, 5, 4, 12, 9 }, { { 5, 12 }, { 5, 12 }, { 6, 10 }, { 6, 13 }, { 5, 7 }, { 6, 12 } }, { [3] = true, [4] = true, [6] = true }
local function gum(es, o, dy, i) return placed(es, 'trailgummy', o + 3, dy + GR[i]) end
local function col(g, o) return g.x / T + 0.5 - o end
-- (listo para soltarlo: bajo el Activador, o en la tabla, a un paso de la placa)
local function ready(level, es, o, dy, i, S)
    if not ONCE[i] then S.must(W(level, es, o + BP[i][1]), 'a B ' .. here(level, o)); return end
    local pa = level.players[1]; if pa.onGround and feetRow(pa) == dy + BP[i][2] then return end
    W(level, es, o + 4.4); S.must(J(level, es, o + 4.4, dy + BP[i][2]), 'a la tabla ' .. here(level, o))
end
-- (lo suelta sin que nadie se mueva: el Activador o la placa)
local function go(level, es, o, dy, i)
    if ONCE[i] then placed(es, 'plate', o + BP[i][1], dy + BP[i][2]):press(level, true) else level:hitTile(o + BP[i][1], dy + BP[i][2], 'head') end
end
local function release(level, es, o, dy, S, i, g) ready(level, es, o, dy, i, S)
    if ONCE[i] then stub.state.right = true; step(level, es, 1, function() return level:sourceOn(o + BP[i][1], dy + BP[i][2]) end); clearInput() else U(level, es, true) end
    S.must(step(level, es, 0.5, function() return g.state == 'walk' end), 'anda') end
local function passes(level, es, S, g, o, c, what) S.must(step(level, es, 20, function() return col(g, o) >= c or g.state ~= 'walk' end) and g.state == 'walk', what .. ' ' .. ('%s en %.1f'):format(g.state, col(g, o))) end
local ASTRO = {
    function(level, es, o, dy, S, g) W(level, es, o + 5.5); S.must(J(level, es, o + 8, dy + 13), 'al escalón ' .. here(level, o)); S.must(W(level, es, o + 10), 'al bloque'); U(level, es); W(level, es, o + 5); release(level, es, o, dy, S, 1, g); W(level, es, o + 5.5); S.must(J(level, es, o + 8, dy + 13), 'al escalón 2 ' .. here(level, o)) end,
    function(level, es, o, dy, S, g)
        W(level, es, o + 9); U(level, es, true); release(level, es, o, dy, S, 2, g); W(level, es, o + 9)
        passes(level, es, S, g, o, 11.5, 'el primero'); U(level, es, true); passes(level, es, S, g, o, 24.3, 'el foso'); U(level, es, true)
    end,
    function(level, es, o, dy, S, g, at) ready(level, es, o, dy, 3, S); beatTo(level, es, at or 6.9); release(level, es, o, dy, S, 3, g) end,
    function(level, es, o, dy, S, g, at)
        ready(level, es, o, dy, 4, S); beatTo(level, es, at or 7.2); release(level, es, o, dy, S, 4, g); W(level, es, o + 9); passes(level, es, S, g, o, 12, 'la rosa'); U(level, es, true)
        S.must(step(level, es, 12, function() return g.dir < 0 or g.state ~= 'walk' end) and g.state == 'walk', 'da la vuelta'); U(level, es, true)
    end,
    function(level, es, o, dy, S, g, wait)
        local t = kk(es, o, dy, 18, 4); release(level, es, o, dy, S, 5, g); W(level, es, o + 15.9); step(level, es, 1.5)
        S.must(J(level, es, o + 17, dy + 4, true), 'arriba ' .. here(level, o)); W(level, es, o + 17); U(level, es, true); step(level, es, wait or 0)
        stub.state.right = true; step(level, es, 4, function() return t.cc == o + 20 end); clearInput(); step(level, es, 6, function() return t.cr == dy + 13 or g.state ~= 'walk' end); S.must(t.cr == dy + 13, 'puente ' .. pos(t, o, dy))
        W(level, es, o + 20); rides(level, es)
    end,
    function(level, es, o, dy, S, g, at, flip)
        local t = kk(es, o, dy, 16, 14); W(level, es, o + 13); S.must(push(level, es, t, 'right', o + 20), 'T bajo el hueco ' .. pos(t, o, dy)); ready(level, es, o, dy, 6, S); beatTo(level, es, at or 7.8); release(level, es, o, dy, S, 6, g); W(level, es, o + 9)
        passes(level, es, S, g, o, flip or 13.5, 'el foso'); U(level, es, true)
    end,
}
local STARS = { [LK] = { LOCKS, 'esclusas' }, [AS] = { ASTRO, 'astronauta' } }

-- La solución de una sala, y salir andando
local function shut(level, es, o, rm) return not openCol(level, es, o + rm.w) end
local function solveStar(id, level, es, i, ...)
    local o, dy, rm = place(level, i); local pa, S, g = level.players[1], steps(), id == AS and gum(es, o, dy, i) or nil
    local closed = shut(level, es, o, rm)
    STARS[id][1][i](level, es, o, dy, S, g, ...)
    if g and S.ok then gone(level, es, g, 40); S.must(g.state == 'home', ('el Gummy, %s en %.1f'):format(g.state, col(g, o))) end
    step(level, es, 1.2)
    if S.ok then stub.state.right = true; S.must(step(level, es, 12, function() return pa.x > (o + rm.w) * T + 24 end) == true, 'salir andando: se queda en ' .. here(level, o)); clearInput() end
    S.must(pa.hp == 3, 'sin un rasguño'); S.must(closed, 'cerrada al empezar')
    return S.ok, S.why and 'falla: ' .. S.why or 'bien'
end

-- A LO LOCO, pero con ganas: empuja, se sube, da cabezazos a los Activadores y culetazos, y espera
local function acts(level, o, dy, rm)
    local t = {}
    for r = 1, rm.h do for c = 1, rm.w do local d = level:getDef(o + c, dy + r); if d.toggle and (d.name == 'switch_on' or d.name == 'switch_off') then t[#t + 1] = { c, r } end end end
    for _, e in ipairs(level.liveEntities) do if e.def.name == 'plate' and e.col > o and e.col <= o + rm.w and e.props.mode == 'latch' then t[#t + 1] = { e.col - o, e.row - dy, plate = true } end end
    return t
end
-- (agachado: a saltitos, que es como se anda por un túnel de una casilla)
local function crawl(level, es, way, secs, stop)
    local t = 0
    while t < secs and not (stop and stop()) do
        stub.state.crouch, stub.state.crouch_pressed, stub.state[way], stub.state.jump, stub.state.jump_pressed = true, t == 0, true, true, true
        step(level, es, DT, stop); stub.state.crouch_pressed, stub.state.jump_pressed = false, false; step(level, es, 0.3, stop); stub.state.jump = false; step(level, es, 0.05, stop); t = t + 0.36
    end
    clearInput(); return stop and stop()
end
local function wild(level, es, o, dy, rm, A)
    local pa, k, cs = level.players[1], rnd(100), crushers(es, rm)
    if k <= 26 and #cs > 0 then
        local c, side = cs[rnd(#cs)], rnd() < 0.5 and -1 or 1; W(level, es, c.cc + side * 0.95, false, 2)
        if rnd() < 0.5 then J(level, es, c.cc + side * 1.6, c.cr) end
        stub.state[pa.x < c.x and 'right' or 'left'] = true; step(level, es, 0.1 + 0.4 * rnd(5)); clearInput()
    elseif k <= 34 and #cs > 0 then local c = cs[rnd(#cs)]; J(level, es, c.cc, c.cr - 1); if rnd() < 0.6 then PD(level, es) end
    elseif k <= 62 and #A > 0 then local a = A[rnd(#A)]; if a.plate then J(level, es, o + a[1], dy + a[2]); return clearInput() end; W(level, es, o + a[1], rnd() < 0.5, 3); if math.abs(pa.x - cx(o + a[1])) < 24 then U(level, es, true) end
    elseif k <= 80 then W(level, es, o + 2 + rnd() * (rm.w - 3), rnd() < 0.5, 1.5)
    elseif k <= 92 then J(level, es, o + 2 + rnd() * (rm.w - 3), feetRow(pa) - rnd(0, 3), rnd() < 0.5)
    elseif k <= 95 then PD(level, es)
    elseif k <= 98 then crawl(level, es, rnd() < 0.5 and 'left' or 'right', 0.3 + rnd() * 1.5)
    else step(level, es, rnd() * 3) end
    clearInput(); step(level, es, 0.05)
end

-- (cómo está la sala: sus Aplastadores y sus casillas, con los cristales vistos en el mismo instante del compás)
local function look(level, es, rm)
    local t = level.beat.t; level.beat.t = 0; level:updateSwitchBlocks(true)
    local was = stateOf(level, es, rm); level.beat.t = t; level:updateSwitchBlocks(true); return was
end
-- Las casillas a las que se puede llegar sin resolverla: inundando desde la entrada todo lo que no es roca (cristales, tablas, pinchos y Aplastadores
-- cuentan como abiertos); solo cierran el muro agrietado, la puerta y los bloques sorpresa. → { ['c,r'] = {c, r} }, cuántas, por dónde se sale
local function flood(level, es, i)
    local o, dy, rm = place(level, i); local wall = {}
    for _, e in ipairs(es) do
        local n = e.def.name
        if e.room == rm and (n == 'crackwall' or n == 'door' or n == 'popblock') then
            local w, h = n == 'crackwall' and e.props.cols or 1, n ~= 'popblock' and (e.props.rows or e.props.height) or 1
            for c = e.col, e.col + w - 1 do for r = e.row - h + 1, e.row do wall[c .. ',' .. r] = true end end
        end
    end
    local rock = { [62 % 16 + math.floor(62 / 16) * 2 ^ 17] = true, [61 % 16 + math.floor(61 / 16) * 2 ^ 17] = true }
    local seen, todo, out, n = {}, {}, nil, 0
    local function add(c, r) local k = c .. ',' .. r; if c > o and c <= o + rm.w and r > dy and r <= dy + rm.h and not seen[k] and not wall[k] and not rock[level:getRaw(c, r)] then seen[k] = { c, r }; todo[#todo + 1] = seen[k] end end
    add(rm.entry[1], rm.entry[2])
    while #todo > 0 do
        local p = table.remove(todo); n = n + 1; if p[1] == o + rm.w or p[2] == dy + 1 or p[2] == dy + rm.h then out = p end
        add(p[1] + 1, p[2]); add(p[1] - 1, p[2]); add(p[1], p[2] + 1); add(p[1], p[2] - 1)
    end
    return seen, n, out
end

-- (de donde no se vuelve por donde se cayó: pozos, pasillos y repisas, en columnas y filas del dibujo)
local PITS = { [LK] = { { { 16, 12 }, { 22, 4 } }, { { 12, 12 }, { 20, 10 } }, {}, { { 18, 12 }, { 20, 12 } }, { { 8, 13 }, { 15, 11 }, { 21, 11 }, { 17, 9 }, { 19, 7 }, { 24, 3 } }, { { 5, 13 }, { 22, 12 } } },
               [AS] = { { { 26, 14 } }, { { 32, 14 } }, { { 3, 12 }, { 33, 12 } }, { { 26, 15 } }, { { 12, 9 }, { 17, 3 }, { 20, 12 }, { 25, 12 }, { 13, 12 } }, { { 21, 14 }, { 33, 14 }, { 20, 9 }, { 15, 9 }, { 33, 9 } } } }
for _, id in ipairs({ LK, AS }) do
    local rooms, short = STARS[id][1], STARS[id][2]
    for i = 1, #rooms do
        case(short .. '_' .. i, function()
            local level, es, o, _, rm = starLevel(id, i); shot(level, es, short .. '_' .. i .. '.png', o, rm.w)
            local ok, what = solveStar(id, level, es, i); check(short .. '_' .. i, ok, what)
        end)
    end
    -- (en orden en el MISMO nivel, cada una tras liarla al azar un rato y reiniciarla)
    case('seguido_' .. short, function()
        love.math.setRandomSeed(tonumber(os.getenv('SEED') or '1')); local level, es = caveLevel(id)
        for i = 1, #rooms do
            local o, dy, rm = place(level, i); put(level, es, rm.entry[1], rm.entry[2]); step(level, es, 0.3); local s0 = look(level, es, rm)
            for _ = 1, 12 do if level.players[1].room == rm then wild(level, es, o, dy, rm, acts(level, o, dy, rm)) end end
            put(level, es, rm.entry[1], rm.entry[2]); step(level, es, 0.2); level.players[1].hp = 3
            Rooms.reset(level, rm, es, level.players, again(level)); step(level, es, 0.6); local same = look(level, es, rm) == s0
            local ok, what = solveStar(id, level, es, i)
            check('seguido_' .. short, ok and same, ('sala %d, tras liarla y reiniciar (%s): %s'):format(i, same and 'como al empezar' or 'DISTINTA', what))
        end
    end)
    for _, fps in ipairs({ 20, 144 }) do
        local tag = (fps == 20 and 'lento_' or 'rapido_') .. short
        case(tag, function()
            slow = 1 / fps; local ok, err = pcall(function() for i = 1, #rooms do cases[short .. '_' .. i]() end end); slow = nil
            check(tag, ok, ('todas, a %d FPS%s'):format(fps, ok and '' or ': ' .. tostring(err)))
        end)
    end
    -- SELLADAS: ni contando como abiertos los cristales, las tablas, los pinchos y los Aplastadores hay otra salida que el muro o la puerta
    case('directo_' .. short, function()
        for i = 1, #rooms do
            local level, es, o, dy = starLevel(id, i); local _, n, out = flood(level, es, i)
            check('directo_' .. short, not out and n > 60, ('sala %d: %d casillas abiertas, %s'):format(i, n, out and ('SALE por %d,%d'):format(out[1] - o, out[2] - dy) or 'sellada'))
        end
    end)
    -- AL AZAR: nadie se queda dentro de nada, ni se cuela, y el reinicio lo deja como al empezar. Las esclusas (menos la 3, que es atinar) no se pasan así. RUNS, SECS, SEED
    case('azar_' .. short, function()
        local RUNS, SECS = tonumber(os.getenv('RUNS') or '3'), tonumber(os.getenv('SECS') or '60')
        for i = 1, #rooms do
            love.math.setRandomSeed(tonumber(os.getenv('SEED') or '1') * 1000 + i); local open, bad, hurt, how = 0, 0, 0, {}
            for _ = 1, RUNS do
                local level, es, o, dy, rm = starLevel(id, i, rnd() * 8); local pa, A, s0, t0 = level.players[1], acts(level, o, dy, rm), look(level, es, rm), level.beat.t
                while level.beat.t - t0 < SECS and pa.room == rm and not pa.dying do
                    wild(level, es, o, dy, rm, A); if pa.hp < 3 then hurt = hurt + 1; pa.hp = 3 end
                    local q = pa:getOuterBounds()
                    if level:collisionAt(q.x + q.w / 2, q.y + q.h / 2) then bad = bad + 1; how[#how + 1] = 'DENTRO ' .. here(level, o); break end
                    if pa.x > (o + rm.w) * T then open = open + 1; break end
                end
                if pa.room == rm and not pa.dying then
                    clearInput(); Rooms.reset(level, rm, es, level.players, again(level)); step(level, es, 0.6)
                    if look(level, es, rm) ~= s0 then bad = bad + 1; how[#how + 1] = 'reinicio distinto' end
                end
            end
            check('azar_' .. short, bad == 0 and (open == 0 or id == AS or i == 3), ('sala %d: %d partidas de %d s, se pasa %d, golpes %d %s'):format(i, RUNS, SECS, open, hurt, table.concat(how, ' · '):sub(1, 200)))
        end
    end)
    -- ¿SE QUEDA ALGUIEN ENCERRADO? Tras liarla un rato, y desde los sitios de los que no se vuelve (`PITS`): buscándolo (andando, a saltos, a gatas donde no se cabe de
    -- pie) se llega a un botón de reinicio, o se sale. RUNS, SEED
    case('boton_' .. short, function()
        for i = 1, #rooms do
            love.math.setRandomSeed(tonumber(os.getenv('SEED') or '1') * 100 + i); local bad, n, slowest = {}, 0, 0
            local from = {}; for _, q in ipairs(PITS[id][i] or {}) do from[#from + 1] = q end; for _ = 1, tonumber(os.getenv('RUNS') or '12') do from[#from + 1] = false end
            for _, q in ipairs(from) do
                local level, es, o, dy, rm = starLevel(id, i, rnd() * 8); local pa, A, pads, ok = level.players[1], acts(level, o, dy, rm), {}, false; n = n + 1; pa.hp = 99
                for _, e in ipairs(es) do if e.def.name == 'roomreset' and e.room == rm then pads[#pads + 1] = e end end
                if q then put(level, es, o + q[1], dy + q[2]); step(level, es, 0.2) else local t = level.beat.t; while level.beat.t - t < 20 and pa.room == rm do wild(level, es, o, dy, rm, A) end; clearInput() end
                local x, y, t0, tries = pa.x, pa.y, level.beat.t, 0
                local function there() for _, p in ipairs(pads) do if p:near(pa) then ok = true end end; ok = ok or pa.room ~= rm; return ok end
                while not there() and level.beat.t - t0 < 90 do                             -- (cada botón por turnos: andar hasta donde se pueda y saltar lo que estorbe)
                    local pad = pads[math.floor(tries / 6) % #pads + 1]; tries = tries + 1; local d = pad.x < pa.x and -1 or 1; local way = d < 0 and 'left' or 'right'
                    if level:getDef(math.floor(pa.x / T) + 1, feetRow(pa) - 1).collision == 'solid' then crawl(level, es, way, 4, there)
                    else
                        local lx, still = pa.x, 0; stub.state[way] = true
                        step(level, es, 6, function() still = math.abs(pa.x - lx) < 0.5 and still + 1 or 0; lx = pa.x; return there() or still > 12 or (pad.x - pa.x) * d < 8 end); clearInput()
                        if not ok then J(level, es, pa.x / T + 0.5 + d * (0.8 + rnd() * 2.4), feetRow(pa) - rnd(0, 2)); there() end
                    end
                    if not ok and tries % 9 == 0 then wild(level, es, o, dy, rm, A) end
                end
                slowest = math.max(slowest, level.beat.t - t0)
                if not ok then bad[#bad + 1] = ('%.1f,%.1f→%s'):format(x / T + 0.5 - o, y / T + 0.5 - dy, here(level, o)); for _, k in ipairs(crushers(es, rm)) do bad[#bad] = bad[#bad] .. ' ' .. pos(k, o, dy) end end
            end
            check('boton_' .. short, #bad == 0, ('sala %d: %d sitios, el que más tarda %.0f s; sin botón a mano: %s'):format(i, n, slowest, #bad == 0 and 'ninguno' or table.concat(bad, ' ')))
        end
    end)
end

-- LO PRIMERO QUE SE LE OCURRE A CUALQUIERA: ni abre ni cuesta un corazón
case('prueba_esclusas', function()
    local TRY = {
        { 1, 'a la columna de al lado', function(level, es, o, dy) local k = kk(es, o, dy, 11, 12); W(level, es, o + 9.8); push(level, es, k, 'right', o + 14); step(level, es, 3); W(level, es, o + 4) end },
        { 1, 'lanzarlo donde está', function(level, es, o) W(level, es, o + 4) end },
        { 2, 'el que tiene flecha, el primero', function(level, es, o, dy) push(level, es, kk(es, o, dy, 7, 5), 'right', o + 12); step(level, es, 3); W(level, es, o + 4) end },
        { 3, 'a deshora', function(level, es, o) W(level, es, o + 6); beatTo(level, es, 2) end },
        { 4, 'lanzarlo donde está', function(level, es, o) W(level, es, o + 3) end },
        { 4, 'los dos seguidos, al fondo', function(level, es, o, dy) push(level, es, kk(es, o, dy, 8, 12), 'right', o + 20, 14); W(level, es, o + 3) end },
        { 6, 'lanzarlo desde el foso', function(level, es, o) W(level, es, o + 3) end },
    }
    for _, fps in ipairs({ 20, 60, 144 }) do for _, q in ipairs(TRY) do
        slow = 1 / fps; local level, es, o, dy, rm = starLevel(LK, q[1]); q[3](level, es, o, dy); U(level, es, true); step(level, es, 4); slow = nil
        check('prueba_esclusas', shut(level, es, o, rm) and level.players[1].hp == 3, ('sala %d, %s, a %d FPS: %s, vida %d'):format(q[1], q[2], fps, shut(level, es, o, rm) and 'cerrada' or 'ABIERTA', level.players[1].hp))
    end end
    for _, fps in ipairs({ 20, 60, 144 }) do                                            -- (en la 5, la placa sin preparar nada)
        slow = 1 / fps; local level, es, o, dy, rm = starLevel(LK, 5); W(level, es, o + 3.8); J(level, es, o + 6.6, dy + 4); W(level, es, o + 7); J(level, es, o + 10, dy + 4); W(level, es, o + 12.8); J(level, es, o + 15.4, dy + 4); W(level, es, o + 15.8); J(level, es, o + 19, dy + 4); W(level, es, o + 20.6); J(level, es, o + 22.6, dy + 3); W(level, es, o + 24); step(level, es, 4); slow = nil
        check('prueba_esclusas', shut(level, es, o, rm) and level.players[1].hp == 3 and level:sourceOn(o + 24, dy + 3), ('sala 5, la placa sin más, a %d FPS: %s, vida %d'):format(fps, here(level, o), level.players[1].hp))
    end
end)
-- (soltarlo sin preparar nada, en cualquier momento del compás: explota, vuelve a esperar y no quita nada. La 3 y la 4 son atinar: momento_astronauta)
case('prueba_astronauta', function()
    for _, i in ipairs({ 1, 2, 5, 6 }) do
        local home, hurt, back = 0, 0, 0
        for t = 0, 7.5, 1.5 do
            local level, es, o, dy = starLevel(AS, i, t); local g, S = gum(es, o, dy, i), steps(); release(level, es, o, dy, S, i, g); gone(level, es, g, 25)
            if g.state == 'home' then home = home + 1 end; step(level, es, 4); if g.state == 'wait' or g.state == 'walk' then back = back + 1 end; if level.players[1].hp < 3 then hurt = hurt + 1 end
        end
        check('prueba_astronauta', home == 0 and hurt == 0 and back == 6, ('sala %d, soltarlo sin más: llega %d de 6, quita vida %d, vuelve a esperar %d'):format(i, home, hurt, back))
    end
end)

-- APORREAR lo que suelta al Gummy, sin pensar (revisión de la 0.6.77: con un Activador en la 3, un fallo salía gratis y siempre acababa por caer en el momento bueno).
-- En las que van al compás, un mal momento cuesta el reinicio; en las demás no hay momento que valga
case('aporrea_astronauta', function()
    for _, i in ipairs({ 1, 2, 3, 4, 5, 6 }) do
        local home, walks, hurt = 0, 0, 0
        for t = 0, 7, 1 do
            local level, es, o, dy = starLevel(AS, i, t); local g = gum(es, o, dy, i); local t0, was = level.beat.t, g.state
            local n = 0; local function see() if g.state == 'walk' and was ~= 'walk' then n = n + 1 end; was = g.state; return g.state == 'home' end
            while level.beat.t - t0 < 60 and g.state ~= 'home' do
                if ONCE[i] then J(level, es, o + 4.4, dy + BP[i][2]); see(); stub.state.right = true; step(level, es, 0.5, see); clearInput(); W(level, es, o + 8); step(level, es, 0.5, see)
                else W(level, es, o + BP[i][1]); U(level, es, true); step(level, es, 0.2, see) end
            end
            walks = math.max(walks, n); if g.state == 'home' then home = home + 1 end; if level.players[1].hp < 3 then hurt = hurt + 1 end
        end
        -- (la 3 no pide más que el momento: a la primera sale de suerte una de cada ocho)
        check('aporrea_astronauta', home <= (i == 3 and 2 or 0) and hurt == 0 and (not ONCE[i] or walks == 1), ('sala %d: un minuto aporreando desde 8 momentos: se abre %d, sale %d veces como mucho, golpes %d'):format(i, home, walks, hurt))
    end
end)
-- (lo que un cristal saca de dentro no acaba en el Aplastador que tiene debajo: bajando agachado encima de él por los pozos de la 5)
case('pozo_esclusas', function()
    for _, fps in ipairs({ 20, 60, 144 }) do slow = 1 / fps; local hurt = 0
        for t = 0, 7.5, 0.5 do
            local level, es, o, dy = starLevel(LK, 5, t); local u = kk(es, o, dy, 5, 4); W(level, es, o + 3.8); push(level, es, u, 'right', o + 8)
            stub.state.right = true; step(level, es, 3, function() return level.players[1].x > cx(o + 8) - 6 end); clearInput(); stub.state.crouch = true; step(level, es, 14); clearInput()
            if level.players[1].hp < 3 then hurt = hurt + 1 end
        end
        slow = nil; check('pozo_esclusas', hurt == 0, ('a %d FPS: agachado encima del que baja, pierden vida %d de 16'):format(fps, hurt))
    end
end)

-- LOS MOMENTOS: cuánto dura el bueno, de los 8 s que da la vuelta el compás; y sin la idea, ninguno
local function hit(level, o, dy, c, r) level:hitTile(o + c, dy + r, 'head') end
-- (suelta el Gummy en el instante t, sin jugador; `flips` = { {cuando pasa de esta columna, [-1 = de vuelta], col, fila del Activador}, … })
local function trial(i, t, flips, pops)
    local level, es, o, dy = starLevel(AS, i, 0); local g = gum(es, o, dy, i)
    for _, p in ipairs(pops or {}) do placed(es, 'popblock', o + p, dy + 10):onHeadBump(level.players[1], level) end
    if pops then step(level, es, 1) end
    level.beat.t = t; level:updateSwitchBlocks(true); go(level, es, o, dy, i); local k = 1
    step(level, es, 40, function()
        local f = flips and flips[k]
        if f and g.state == 'walk' and (f[2] < 0 and g.dir < 0 and col(g, o) < f[1] or f[2] > 0 and col(g, o) > f[1]) then hit(level, o, dy, f[3], f[4]); k = k + 1 end
        return g.state == 'home' or g.state == 'boom'
    end)
    return g.state == 'home'
end
local function window(name, i, want, fn, dt)
    local good, runs, was = 0, 0, fn(8 - dt)
    for t = 0, 8 - dt / 2, dt do local ok = fn(t); if ok then good = good + dt end; if ok and not was then runs = runs + 1 end; was = ok end
    check(name, good >= want[1] and good <= want[2] and runs == (good > 0 and 1 or 0), ('sala %d: vale %.1f s de cada 8, en %d tramo%s'):format(i, good, runs, runs == 1 and '' or 's'))
end
case('momento_esclusas', function()
    window('momento_esclusas', 3, { 0.6, 1.2 }, function(t)
        local level, es, o, dy = starLevel(LK, 3, t); hit(level, o, dy, 6, 9); step(level, es, 5); return kk(es, o, dy, 3, 3).cc == o + 25
    end, 0.1)
end)
case('momento_astronauta', function()
    window('momento_astronauta', 3, { 0.7, 1.3 }, function(t) return trial(3, t) end, 0.1)
    window('momento_astronauta', 4, { 0.7, 1.3 }, function(t) return trial(4, t, { { 14, 1, 9, 13 }, { 18, -1, 9, 13 } }) end, 0.1)
    window('momento_astronauta', 4, { 0, 0 }, function(t) return trial(4, t) end, 0.2)
    window('momento_astronauta', 4, { 0, 0 }, function(t) return trial(4, t, { { 14, 1, 9, 13 } }) end, 0.2)
end)
-- La 1 y la 2, todas las combinaciones; la 5, con calma y con prisa; la 6, sin alguna de sus partes
case('solo_astronauta', function()
    for _, q in ipairs({ { {}, false }, { { 8 }, false }, { { 10 }, true }, { { 12 }, false }, { { 8, 10 }, false }, { { 8, 12 }, false }, { { 10, 12 }, true }, { { 8, 10, 12 }, false } }) do
        local home = trial(1, 0, nil, q[1]); check('solo_astronauta', home == q[2], ('sala 1, bloques %s: %s'):format(#q[1] == 0 and 'ninguno' or table.concat(q[1], ' y '), home and 'llega' or 'no llega'))
    end
    local F = { { 3, 1, 9, 12 }, { 12, 1, 9, 12 }, { 25, 1, 9, 12 } }
    for n = 0, 3 do local home = trial(2, 0, { unpack(F, 1, n) }); check('solo_astronauta', home == (n == 3), ('sala 2, %d golpes: %s'):format(n, home and 'llega' or 'no llega')) end
    for _, wait in ipairs({ 0, 1, 1.8 }) do
        local level, es = starLevel(AS, 5); local ok, what = solveStar(AS, level, es, 5, wait); check('solo_astronauta', ok, ('sala 5, tardando %.1f s en empujar: %s'):format(wait, what))
    end
    for _, q in ipairs({ { 'sin nada' }, { 'solo la palanca', nil, 0, 13.5 }, { 'solo el Aplastador', 20 }, { 'el Aplastador, y la palanca antes de soltarlo', 20, 1 }, { 'antes y tras el foso', 20, 1, 13.5 }, { 'una casilla corto', 19, 0, 13.5 } }) do
        local home = 0
        for t = 0, 7.8, 0.6 do
            local level, es, o, dy = starLevel(AS, 6); local g, k = gum(es, o, dy, 6), kk(es, o, dy, 16, 14)
            if q[2] then W(level, es, o + 13); push(level, es, k, 'right', o + q[2]) end
            for _ = 1, q[3] or 0 do hit(level, o, dy, 9, 12); step(level, es, 3) end
            beatTo(level, es, t); go(level, es, o, dy, 6); local done = false
            step(level, es, 40, function() if q[4] and not done and g.state == 'walk' and col(g, o) > q[4] then done = true; hit(level, o, dy, 9, 12) end; return g.state == 'home' or g.state == 'boom' end)
            if g.state == 'home' then home = home + 1 end
        end
        check('solo_astronauta', home == 0, ('sala 6, %s: llega %d de 14 momentos'):format(q[1], home))
    end
end)
end)()

end

-- Cuánto antes de que llegue el Gummy están metidos los pinchos, y cuánto después de pasar siguen sin hacer daño
case('margen_linea', function()
    for _, dt in ipairs(FPS) do
        slow = dt
        for _, q in ipairs({ { 6, { 14, 21 } }, { 7, { 29 } } }) do
            local rm, level, es = LINEA[q[1]], testLevel('linea_de_montaje')
            put(level, es, rm.o + 3, 11)
            local g, t, M, real = placed(es, 'trailgummy', rm.o + 3, 5), 0, {}, Sim.step
            for i, c in ipairs(q[2]) do M[i] = { c = c, p = placed(es, 'popspikes', rm.o + c, 5), x = (rm.o + c - 1) * T } end
            Sim.step = function(l, e, d, h)
                real(l, e, d, h); t = t + d
                local b = g:getOuterBounds()
                for _, m in ipairs(M) do
                    if m.p.state ~= 'out' and not m.a then m.a = t elseif m.p.state == 'out' and m.a and not m.z then m.z = t end
                    if b.x + b.w > m.x and not m.i then m.i = t end
                    if b.x > m.x + T and not m.o then m.o = t end
                end
            end
            local okRun, ok, _, _, _, what = pcall(runLine, level, es, rm)
            Sim.step = real
            for _, m in ipairs(M) do
                local before, after = (m.i or 0) - (m.a or 99), (m.z or 99) - (m.o or 99)
                check('margen_linea', okRun and ok and before >= 0.2 and after >= 0.2, ('sala %d a %d FPS, los de la %d: %.2f s antes y %.2f después%s'):format(q[1], 1 / dt + 0.5, m.c, before, after, ok and '' or '; ' .. tostring(what)))
            end
        end
    end
    slow = nil
end)

local function top() return gStateMachine:_top() end

-- Un nivel escrito por la prueba (en la carpeta de guardado, que el juego lee igual)
local function play(data, args)
    love.filesystem.createDirectory('assets/levels')
    love.filesystem.write('assets/levels/zz_puzzle_test.json', json.encode(data))
    args = args or {}
    args.level, args.returnTo = 'assets/levels/zz_puzzle_test.json', 'free_play'
    gStateMachine:change('adventure', args)
    local st = top()
    if st.introScene then st.introScene:finish(); st.introScene = nil end
    st.card, st.startCd, st.startGoT = nil, nil, nil
    for _ = 1, 10 do st:update(DT) end
    return st
end
-- Sala (columnas 2-19, con botón en la 4) y, a su derecha, terreno sin sala
local function oneRoom(extra)
    local tiles = {}
    for r = 1, 13 do
        tiles[r] = {}
        for c = 1, 40 do tiles[r][c] = (r <= 1 or r >= 12 or c == 1 or c == 40) and 1 or 0 end
    end
    tiles[8][7] = BRICK
    local ents = { { type = 'roomreset', col = 4, row = 11, props = {} }, crusher(12, 6, 'right', 1) }
    for _, e in ipairs(extra or {}) do ents[#ents + 1] = e end
    return { name = 'zz', width = 40, height = 13, playerStart = { 9, 11 }, background = 'fortress', tiles = tiles, entities = ents,
             rooms = { { id = 1, col = 2, row = 2, w = 18, h = 10, entry = { 3, 11 } } } }
end
local function stand(st, col)
    st.player.x, st.player.y, st.player.vx, st.player.vy = cx(col), 11 * T - 48, 0, 0
    st.camSnap = true
    for _ = 1, 10 do st:update(DT) end
end
-- `n` fotogramas con esas acciones recién pulsadas en cada uno
local function press(actions, n, dt)
    local real = Input.pressed
    Input.pressed = function(a) return actions[a] == true end
    for _ = 1, n or 1 do top():update(dt or DT) end
    Input.pressed = real
end
local function messUp(st)
    st.level:breakTile(7, 8)
    find(st.enemies, 'crusher'):tryMove(st.level, 1, 0)
    for _ = 1, 20 do st:update(DT) end
end
local function clean(st) return st.level:getDef(7, 8).name == 'breakable' and find(st.enemies, 'crusher').cc == 12 end
local function shotState(st, file)
    if not SHOT then return end
    local cv = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
    love.graphics.setCanvas(cv); love.graphics.clear(0, 0, 0, 1); st:render(); love.graphics.setCanvas()
    cv:newImageData():encode('png', file)
    print('guardado ' .. love.filesystem.getSaveDirectory() .. '/' .. file)
end

-- (el usuario, 2026-12-24: «en cada sala la cámara tiene que estar centrada para solo capturar lo importante, con ajuste
-- de zoom»). Un color de la pantalla en un punto del mundo; negro = tapado
local function screen(st)
    local cv = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
    love.graphics.setCanvas(cv); love.graphics.clear(0.5, 0, 0.5, 1); st:render(); love.graphics.setCanvas()
    return cv:newImageData()
end
local function seen(st, img, wx, wy)
    local x, y = st.roomView:point(wx, wy)
    x, y = math.floor(x), math.floor(y)
    if x < 0 or y < 0 or x >= WINDOW_W or y >= WINDOW_H then return false end
    local r, g, b = img:getPixel(x, y)
    return r + g + b > 0.02
end
-- Un nivel ancho de salas de 23 x 13 pegadas, con un paso entre ellas
local function wideRooms(w1)
    local W = w1 + 23 + 10
    local tiles = {}
    for r = 1, 13 do
        tiles[r] = {}
        for c = 1, W do tiles[r][c] = (r == 1 or r >= 12 or c == 1 or c == W or (c == w1 and r < 9)) and 1 or 0 end
    end
    return { name = 'zz', width = W, height = 13, playerStart = { 4, 11 }, background = 'forest', tiles = tiles, entities = {},
             rooms = { { id = 1, col = 1, row = 1, w = w1, h = 13, entry = { 3, 11 } }, { id = 2, col = w1 + 1, row = 1, w = 23, h = 13, entry = { w1 + 2, 11 } } } }
end
-- La cámara enseña la sala ENTERA: lo que se ve se oye, aunque el jugador esté en la otra punta (el usuario, 2026-12-25: «cuando
-- explotaban y rompían las puertas no podía escuchar nada»: el muro de la Prensa sonaba al 4-16 %)
realCase('se_oye', function()
    local st = play(json.decode(love.filesystem.read('assets/levels/prensa_abandonada.json')))
    local k
    for _, e in ipairs(st.enemies) do if e.def.name == 'crusher' and e.col == 9 then k = e end end
    k.cc, k.cr = 9, 9
    k.x, k.y, k.state, k.deadTimer = cx(9), cx(9), 'angry', 0
    st.player.x = cx(4)
    local got, real = {}, Sound.play
    Sound.play = function(name, pitch, vol)
        local ex, ey = Sound.getEmitter()
        got[name] = math.max(got[name] or 0, (vol or 1) * Sound.falloff(ex, ey, Sound.RANGE[name]))
        return real(name, pitch, vol)
    end
    for _ = 1, 150 do st:update(DT) end
    Sound.play = real
    check('se_oye', not k.alive and (got.crusherBoom or 0) >= 0.59 and (got.blockBreak or 0) >= 0.59,
          ('la explosión al %.0f %% y el muro al %.0f %%, con el jugador en la otra punta'):format((got.crusherBoom or 0) * 100, (got.blockBreak or 0) * 100))
    check('se_oye', Sound.falloff(cx(60), cx(9)) == 0, 'lo de una sala que no se ve, no')
end)
realCase('camara', function()
    local st = play(wideRooms(23))
    local v, W, H = st.roomView, WINDOW_W, WINDOW_H
    local k = math.min(W / (23 * T), H / (13 * T))
    local x, y = v:point(11.5 * T, 6.5 * T)
    check('camara', math.abs(v:scale() - k) < 0.01 and math.abs(x - W / 2) <= 1 and math.abs(y - H / 2) <= 1,
          ('la sala entera, centrada: ×%.3f (%.3f), centro en %.0f,%.0f'):format(v:scale(), k, x, y))
    local img = screen(st)
    check('camara', seen(st, img, 8, 8) and seen(st, img, 23 * T - 8, 13 * T - 8) and not seen(st, img, 23 * T + 24, 11 * T),
          'se ven sus esquinas; lo que hay al lado, no')
    check('camara', WINDOW_W == W and WINDOW_H == H, 'y el resto de la pantalla no se entera')
    -- (andar por ella no la mueve)
    stand(st, 20)
    local x2 = v:point(11.5 * T, 6.5 * T)
    check('camara', math.abs(x2 - x) < 0.5, 'quieta mientras se anda por la sala')
    -- (la cámara de un cartel se acerca a lo que enseña, sin salirse de la sala, y vuelve)
    st.showcase = require('src/ui/Showcase').new({ points = { { x = 22 * T, y = 5 * T } }, camX = st.camX, camY = st.camY })
    local near, inside = 0, true
    for _ = 1, 60 * 5 do
        st:update(DT)
        local x0, y0, x1, y1 = v:rect()
        if x0 < -1 or y0 < -1 or x1 > 23 * T + 1 or y1 > 13 * T + 1 then inside = false end
        near = math.max(near, v:scale())
    end
    check('camara', st.showcase == nil and inside and near == 1 and math.abs(v:scale() - k) < 0.01, ('un cartel: se acerca a ×%.2f sin salirse, y vuelve'):format(near))
    -- (al pasar a la siguiente se desliza hasta ella, sin saltos)
    st.player.x = cx(25)
    local jump, last = 0, select(1, v:point(24 * T, 0))
    for _ = 1, 60 do
        st:update(DT)
        local now = v:point(24 * T, 0)
        jump, last = math.max(jump, math.abs(now - last)), now
    end
    local a, b = v:point(22 * T, 0), v:point(46 * T, 0)
    check('camara', jump < 100 and a >= -1 and b <= W + 1 and math.abs(a - (W - b)) <= 2,
          ('la siguiente, centrada con la reja a la vista: de %.0f a %.0f (paso mayor %.0f px)'):format(a, b, jump))
    img = screen(st)
    check('camara', seen(st, img, 22 * T + 8, 8) and not seen(st, img, 22 * T - 24, 8 * T), 'y la anterior ya no se ve')
    -- (fuera de toda sala, la de siempre)
    st.player.x = cx(52)
    for _ = 1, 90 do st:update(DT) end
    check('camara', not v:active(), 'fuera de las salas, la cámara de siempre')
    if SHOT then
        for i, c in ipairs({ 4, 25, 48, 4, 25, 49 }) do                  -- (los dos niveles de prueba, sala a sala)
            gStateMachine:change('adventure', { level = 'assets/levels/' .. (i > 3 and 'prueba_gummy_camino' or 'prueba_aplastador') .. '.json', returnTo = 'free_play' })
            local s2 = top()
            if s2.introScene then s2.introScene:finish(); s2.introScene = nil end
            s2.card, s2.startCd, s2.startGoT = nil, nil, nil
            s2.player.x = cx(c)
            for _ = 1, 90 do s2:update(DT) end
            shotState(s2, 'puzzle_camara_' .. i .. '.png')
        end
    end
end)

-- EL FONDO no salta al salir de la última sala (el usuario, 2026-12-25: «al llegar al final del nivel el fondo se buggea y se recoloca
-- rápidamente de la nada»): con el encuadre ya en el de siempre, la imagen es la misma la dibuje la cámara de la sala o la otra
realCase('fondo', function()
    for _, id in ipairs({ 'corral_aplastador', 'linea_de_montaje' }) do
        local st = play(json.decode(love.filesystem.read('assets/levels/' .. id .. '.json')))
        local last = st.level.rooms[#st.level.rooms]
        st.level.clouds = false                                             -- (van con el reloj)
        st.player.x = (last.col + last.w + 1) * T
        for _ = 1, 90 do st:update(DT) end
        if SHOT then                                                        -- (la salida, fotograma a fotograma)
            st.player.x = (last.col + last.w - 3) * T; st.camSnap = true; st:update(DT)
            st.player.x = (last.col + last.w + 1) * T
            for i = 0, 40 do st:update(DT); if i % 8 == 0 then shotState(st, ('puzzle_fondo_%s_%02d.png'):format(id, i)) end end
        end
        local v = st.roomView
        local off = not v:active()
        local a = screen(st)
        v.on = true
        local b = screen(st)
        v.on = false
        local n, total, mx = 0, 0, 0
        for y = 0, a:getHeight() - 1, 4 do for x = 0, a:getWidth() - 1, 4 do
            local r1, g1, b1 = a:getPixel(x, y); local r2, g2, b2 = b:getPixel(x, y)
            total = total + 1
            local d = math.max(math.abs(r1 - r2), math.abs(g1 - g2), math.abs(b1 - b2)); mx = math.max(mx, d)
            if d > 0.02 then n = n + 1 end
        end end
        check('fondo', off and n < total * 0.005, ('%s: al soltar la cámara de la sala cambia el %.1f %% de la pantalla'):format(id, n / total * 100))
    end
end)

-- Entrar muchas veces no va dejando lienzos en la memoria de vídeo (la revisión: 29 MB por entrada). Se cuentan los que se
-- crean; al cambiar de tamaño, el viejo se suelta
realCase('camara_lienzos', function()
    local real, made, W0 = love.graphics.newCanvas, 0, WINDOW_W          -- (WINDOW_W cambia mientras se dibuja la sala)
    love.graphics.newCanvas = function(w, h, ...)
        if type(w) == 'number' and w > W0 then made = made + 1 end
        return real(w, h, ...)
    end
    local ok, err = pcall(function()
        local big = wideRooms(40)
        local per, old = {}, nil
        for i = 1, 5 do
            made = 0
            local st = play(big)
            for _ = 1, 3 do st:render(); st:update(DT) end
            per[i], old = made, st.roomView:canvas()
        end
        check('camara_lienzos', per[1] > 0 and per[2] + per[3] + per[4] + per[5] == 0, 'grandes creados en cada entrada: ' .. table.concat(per, ', '))
        local st = play(wideRooms(30))
        st:render()
        check('camara_lienzos', not pcall(old.getWidth, old) and st.roomView:canvas():getWidth() < 40 * T, 'otro tamaño: el viejo, soltado')
    end)
    love.graphics.newCanvas = real
    if not ok then error(err, 0) end
end)

-- Un nivel con salas no se ofrece online aunque su `modes` no lo diga (allí no hay reinicio, y las rejas no viajan)
realCase('sin_online', function()
    local Catalog = require 'src/world/level/LevelCatalog'
    local function modes(rooms)
        local tiles = {}
        for r = 1, 12 do tiles[r] = {}; for c = 1, 40 do tiles[r][c] = (r == 12) and 1 or 0 end end
        for r = 9, 11 do tiles[r][39] = 11 end
        return #Catalog.info(Level.fromData({ name = 't', width = 40, height = 12, playerStart = { 2, 11 }, tiles = tiles, entities = {},
                                              rooms = rooms }), 'x.json', 'x.json').modeList
    end
    local free, puzzle = modes(nil), modes({ { id = 1, col = 1, row = 1, w = 20, h = 12 } })
    check('sin_online', free > 0 and puzzle == 0, ('modos: %d sin salas, %d con salas'):format(free, puzzle))
end)

realCase('camara_enorme', function()
    local st = play(wideRooms(70))
    local v = st.roomView
    stand(st, 6)
    local a = v:point(0, 0)
    stand(st, 35)
    local x = v:point(st.player.x, 0)
    stand(st, 66)
    local b = v:point(70 * T, 0)
    check('camara_enorme', v:scale() == 0.5 and math.abs(a) <= 1 and math.abs(x - WINDOW_W / 2) <= 2 and math.abs(b - WINDOW_W) <= 1,
          ('×%.2f, sigue al jugador (%.0f) sin salirse de la sala (%.0f, %.0f)'):format(v:scale(), x, a, b))
end)

realCase('boton', function()
    local st = play(oneRoom())
    messUp(st)
    stand(st, 7)
    press({ grab = true })
    check('boton', st.roomWipe == nil and not clean(st), 'a tres casillas no hace nada')
    stand(st, 4)
    for _ = 1, 20 do st:render(); st:update(DT) end
    shotState(st, 'puzzle_boton.png')
    local t0, lives, was = st.levelTime, st.player.lives, st.roomWipe
    press({ grab = true })
    local opened = was == nil and st.roomWipe ~= nil
    for i = 1, 66 do
        if i == 15 then shotState(st, 'puzzle_wipe.png') end
        st:update(DT)
    end
    check('boton', opened and st.roomWipe == nil and clean(st), 'ARRIBA a su lado: la sala vuelve a estar como al principio en 1,1 s')
    check('boton', math.abs(st.player.x - cx(3)) < 2 and st.player.lives == lives and st.levelTime - t0 < 0.15,
          ('el jugador, en la entrada; %d vidas; el reloj solo avanza %.2f s'):format(st.player.lives, st.levelTime - t0))
end)

realCase('pausa', function()
    local st = play(oneRoom())
    messUp(st)
    gStateMachine:push('pause')
    local list = table.concat(top().options, ' ')
    check('pausa', list == 'common.resume pause.reset_room common.retry common.menu', 'dentro de una sala: ' .. list)
    if SHOT then
        local cv = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
        for _ = 1, 20 do top():update(DT) end
        love.graphics.setCanvas(cv); love.graphics.clear(0, 0, 0, 1); st:render(); top():render(); love.graphics.setCanvas()
        cv:newImageData():encode('png', 'puzzle_pausa.png')
    end
    top().selected = 2
    press({ confirm = true })
    local wiping = top() == st and st.roomWipe ~= nil
    for _ = 1, 66 do st:update(DT) end
    check('pausa', wiping and clean(st) and st.roomWipe == nil, 'elegirla reinicia la sala')
    stand(st, 30)
    gStateMachine:push('pause')
    list = table.concat(top().options, ' ')
    check('pausa', list == 'common.resume common.retry common.menu', 'fuera de una sala: ' .. list)
    gStateMachine:pop()
end)

-- (con vidas, REINTENTAR pregunta: cancelar vuelve a REINTENTAR, no a REINICIAR SALA, que no pregunta)
realCase('cancelar', function()
    for _, inRoom in ipairs({ true, false }) do
        local st = play(oneRoom(), { lives = 5 })
        if not inRoom then stand(st, 30) end
        for _, how in ipairs({ 'confirm', 'back' }) do
            gStateMachine:push('pause')
            local p = top()
            for i, k in ipairs(p.options) do if k == 'common.retry' then p.selected = i end end
            press({ confirm = true })
            local asked = p.confirm
            press({ [how] = true })                                        -- (CANCELAR ya está elegido; o el botón de volver)
            check('cancelar', asked and not p.confirm and p.options[p.selected] == 'common.retry' and st.roomWipe == nil,
                  ('%s, con %s: queda en %s'):format(inRoom and 'en una sala' or 'fuera', how, tostring(p.options[p.selected])))
            gStateMachine:pop()
        end
    end
end)

-- (en plena pelea de jefe no se reinicia; antes y después, el jefe y su zona siguen siendo los mismos)
realCase('jefe', function()
    local d = oneRoom({ { type = 'megacrabby', col = 14, row = 11, props = {} } })
    d.bossZones = { { id = 1, col = 2, row = 2, w = 18, h = 10 } }
    local st = play(d)
    local pad = find(st.enemies, 'roomreset')
    for _ = 1, 60 * 6 do st:update(DT); st.player.hp = 3 end
    local z = st.level.bossZones[1]
    st.player.x, st.player.y = pad.x, pad.y
    check('jefe', z.state == 'fight' and not st:canResetRoom() and not pad:near(st.player), ('zona %s: ni la pausa ni el botón'):format(z.state))
    local boss = z.bosses[1]
    boss.alive = false
    for i = #st.enemies, 1, -1 do if st.enemies[i] == boss then table.remove(st.enemies, i) end end
    for _ = 1, 30 do st:update(DT); st.player.hp = 3 end
    st:resetRoom()
    for _ = 1, 70 do st:update(DT); st.player.hp = 3 end
    check('jefe', z.state == 'cleared' and st.roomWipe == nil and find(st.enemies, 'megacrabby') == nil and clean(st), 'vencido, la sala se reinicia y él no vuelve')
    -- (la regla de las salas: un jefe vivo no se cambia por otro)
    local s2 = play(d)
    local b2 = find(s2.enemies, 'megacrabby')
    Rooms.reset(s2.level, s2.level.rooms[1], s2.enemies, { s2.player })
    check('jefe', b2 ~= nil and find(s2.enemies, 'megacrabby') == b2 and s2.level.bossZones[1].bosses[1] == b2, 'y uno vivo sigue siendo el mismo')
end)

realCase('doble', function()
    for _, dt in ipairs({ 1 / 60, 1 / 20 }) do
        local st = play(oneRoom())
        messUp(st)
        stand(st, 4)
        local n, real = 0, Rooms.reset
        Rooms.reset = function(...) n = n + 1; return real(...) end
        press({ grab = true }, 1, dt)
        press({ grab = true, pause = true }, math.floor(0.9 / dt), dt)      -- (machacando los dos durante la transición)
        local mid = top() == st
        for _ = 1, math.floor(0.3 / dt) do st:update(dt) end
        Rooms.reset = real
        local x0 = st.player.x
        local down = Input.down
        Input.down = function(a) return a == 'move_right' end
        for _ = 1, math.floor(0.4 / dt) do st:update(dt) end
        Input.down = down
        check('doble', n == 1 and mid and st.roomWipe == nil and clean(st) and st.player.x > x0 + 20,
              ('a %d FPS: un solo reinicio (%d), sin pausa, y se vuelve a poder andar (%.0f px)'):format(1 / dt + 0.5, n, st.player.x - x0))
    end
end)

realCase('puntos', function()
    local st = play(oneRoom({ { type = 'gummy', col = 10, row = 11, props = { movement = 'static' } } }))
    local function stompIt()
        local g = find(st.enemies, 'gummy')
        st.player.x, st.player.y, st.player.vx, st.player.vy = g.x, g.y - 130, 0, 200
        local rose = false
        for _ = 1, 60 do st:update(DT); if st.player.vy < -100 then rose = true end end
        return rose
    end
    local a = stompIt()
    local score, kills = st.score, st.stats.kills
    for _ = 1, 60 do st:update(DT) end
    st:resetRoom()
    for _ = 1, 70 do st:update(DT) end
    local back = find(st.enemies, 'gummy')
    local b = back and stompIt()
    check('puntos', a and b and score > 0 and kills == 1 and st.score == score and st.stats.kills == 1,
          ('pisado antes y después del reinicio: %d puntos (antes %d), %d vencido; el rebote sigue: %s'):format(st.score, score, st.stats.kills, tostring(b)))
    -- (y vencido sin pisarlo)
    st:resetRoom()
    for _ = 1, 70 do st:update(DT) end
    find(st.enemies, 'gummy'):dieFling(1)
    check('puntos', st.stats.kills == 1, 'ni vencido de otra manera')
end)

-- EL ENSAYO en el juego de verdad: con la pantalla del nivel, la cámara de la sala, el marco azul, el fogonazo y el eco. La sala 2 del Campanario (el
-- pozo): se toca la campana, se salta al pozo, se da al Activador; al sonar, el jugador vuelve a la campana y todo está como antes
realCase('ensayo_real', function()
    local st = play(json.decode(love.filesystem.read('assets/levels/campanario_hundido.json')))
    local held, down, pressed = {}, Input.down, Input.pressed
    Input.down = function(a) return held[a] == true end
    local function run(secs, stop) for _ = 1, math.floor(secs * 60) do st:update(DT); if stop and stop() then return true end end end
    local function tap(a) press({ [a] = true }) end
    local function walk(c, secs)
        local x = cx(c)
        run(secs or 6, function() held.move_right, held.move_left = st.player.x < x - 6, st.player.x > x + 6; return not held.move_right and not held.move_left end)
        held.move_right, held.move_left = false, false
    end
    local function leap() held.jump = true; tap('jump'); run(0.3); held.jump = false; run(1.2, function() return st.player.onGround end) end
    local function blue(img, rm)                                            -- (el marco: la línea de arriba y la de la izquierda, dentro de la sala)
        local x, y = st.roomView:point((rm.col - 1) * T, (rm.row - 1) * T)
        local n = 0
        for i = 1, 20 do
            local r, g, b = img:getPixel(math.floor(math.max(0, x)) + 60 + i * 20, math.floor(math.max(0, y)) + 1)
            if b > 0.6 and b > r + 0.15 then n = n + 1 end
        end
        return n
    end
    local rm, bell, act = st.level.rooms[2], nil, nil
    for _, e in ipairs(st.enemies) do if e.def.name == 'echobell' and e.col > 24 and e.col < 48 then bell = e end end
    st.player.x, st.player.y = cx(27), 14 * T - 48; st.camSnap = true
    run(8, function() return st.showcase == nil and st.levelTime > 1 end); run(0.5)
    shotState(st, 'ensayo_1_antes.png')
    local before = blue(screen(st), rm)
    walk(bell.col); leap()
    check('ensayo_real', bell.state == 'listen', 'la campana escucha al saltar debajo: ' .. tostring(bell.state))
    run(0.4); shotState(st, 'ensayo_2_marco.png')
    local on = blue(screen(st), rm)
    check('ensayo_real', before == 0 and on >= 18, ('el marco azul solo mientras escucha (%d puntos antes, %d ahora, de 20)'):format(before, on))
    local lives, hp, t0 = st.player.lives, st.player.hp, st.levelTime
    walk(24 + 15.5); run(1); shotState(st, 'ensayo_3_pozo.png')
    local deep = math.floor(st.player.y / T) + 1
    leap(); leap()
    run(14, function() return bell.state ~= 'listen' end)
    st:update(DT); shotState(st, 'ensayo_4_vuelve.png')
    check('ensayo_real', deep >= 20 and math.abs(st.player.x - cx(bell.col)) < T and st.player.y < 15 * T,
          ('del pozo (fila %d) a la campana (columna %.1f, fila %d)'):format(deep, st.player.x / T + 0.5 - 24, math.floor(st.player.y / T) + 1))
    run(0.8); local off = blue(screen(st), rm)
    run(3); shotState(st, 'ensayo_5_eco.png')
    local e, img, lit = bell.echo, screen(st), 0
    for i = -8, 8 do                                                        -- (el eco se ve entero, no solo la cara: el monstruo es casi negro y la cueva también)
        local x, y = st.roomView:point(e and e.x or 0, (e and e.y or 0) + i * 4)
        local r, g, b = img:getPixel(math.floor(x), math.floor(y))
        if b > 0.4 then lit = lit + 1 end
    end
    check('ensayo_real', lit >= 9, ('y se le ve de la cabeza a la cintura: %d puntos azules de 17'):format(lit))
    check('ensayo_real', bell.echo ~= nil and off == 0, ('suena: el eco repite lo hecho y el marco se va (%d puntos)'):format(off))
    check('ensayo_real', st.player.lives == lives and st.player.hp == hp and st.showcase == nil, ('sin perder nada: %d vidas, %d de vida'):format(st.player.lives, st.player.hp))
    Input.down, Input.pressed = down, pressed
end)
-- FOTOS: cada sala de los niveles LEVELS=id,id (por defecto, los de las Cuevas), como se ve al entrar, en el juego de verdad (SHOT=1)
realCase('salas', function()
    if not SHOT then return end
    for id in (os.getenv('LEVELS') or 'campanario_hundido,gummy_espeleologo'):gmatch('[^,]+') do
        local st = play(json.decode(love.filesystem.read('assets/levels/' .. id .. '.json')))
        local function run(secs, stop) for _ = 1, math.ceil(secs / DT) do st:update(DT); if stop and stop() then return true end end end
        for i, q in ipairs(st.level.rooms) do
            st.player.x, st.player.y, st.player.hp = cx(q.entry[1] + 0.6), q.entry[2] * T - 48, 3; st.camSnap = true
            run(12, function() return st.showcase == nil and st.levelTime > 1 end); run(1.5); run(8, function() return st.showcase == nil end); run(0.5)
            shotState(st, ('sala_%s_%d.png'):format(id, i))
        end
    end
end)

function love.load(a)
    gameLoad(a)
    for _, cb in ipairs({ 'mousemoved', 'mousepressed', 'mousereleased', 'wheelmoved', 'touchpressed',
                          'touchmoved', 'touchreleased', 'focus' }) do love[cb] = function() end end
    love.audio.setVolume(0)
    local only = os.getenv('CASE')
    local realInput, realSound = Input, Sound
    local part, parts = (os.getenv('PART') or '1/1'):match('(%d+)/(%d+)')
    for i, n in ipairs(ORDER) do
        if i % parts == part % parts and (not only or (',' .. only .. ','):find(',' .. n .. ',', 1, true)) then
            played = {}
            if not REAL[n] then Input, Sound = stub, soundStub end
            local ok, err = xpcall(cases[n], debug.traceback)
            Input, Sound = realInput, realSound
            if not ok then check(n, false, 'error: ' .. tostring(err)) end
        end
    end
    print(fails == 0 and 'TODO OK' or ('FALLOS: ' .. fails))
    love.event.quit(fails == 0 and 0 or 1)
end
