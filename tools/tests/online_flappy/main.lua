-- tools/tests/online_flappy — FLAPPY EN LÍNEA (docs/design/flappy-online.md, paso 1: la base de red), sin humano.
-- Un cliente REAL (OnlineAdventureState) y BOTS clientes de verdad con su propia predicción (Predictor), todos volando la
-- etapa con el piloto (src/ai/FlappyPilot.lua) contra un servidor LOCAL, en una sala Flappy (modo «Vuelo limpio»).
--   tools/tests/run.sh online_flappy LEVEL=tools/tests/online_flappy/corto.json BOTS=1
-- BOTS=n (1..7; con más de 3, FM_TEST_CONN=8: el servidor deja 4 conexiones por equipo) · LAG=ms LOSS=% (red mala para todos) · SECS=límite · ERR=px corrección máxima permitida volando
-- Una etapa de JEFE (WANT=boss; con FM_TEST_BOSSDMG=s y FM_TEST_LIVES=99): el servidor lo abre y le pega cada s segundos
-- MODE=last: «El último en volar» (WANT=last) · DROP=s: el primer bot deja de aletear a los s segundos de volar (y cae)
-- MODE=crown: «La corona» (WANT=crown,steal): todos van a por ella y le disparan a quien la lleva
-- LEAVE=s: los bots se van a los s segundos de pelea · SHOT=1 capturas, W=960 a ese ancho
-- WANT=charge,burst,copies,gas,finish,results,record,cage,boss: qué tiene que haber pasado · CASE=estado: solo lo que no necesita servidor
-- LOG=1: cada corrección de más de 2 px con lo que pasaba
io.stdout:setvbuf("no")
love.filesystem.setSymlinksEnabled(true)
lovesize = require 'libs/lovesize'
Timer    = require 'libs/timer'
require 'settings'
Input = require 'input'
Sound = require 'src/audio/Sound'
StateMachine = require 'src/core/StateMachine'
NC = require 'src/network/NetworkClient'
Notify = require 'src/ui/Notify'
local sock, bitser, json = require 'libs/sock', require 'libs/bitser', require 'libs/json'
local P = require 'src/network/Protocol'
local OnlineAdventureState = require 'src/states/online/OnlineAdventureState'
local env = os.getenv
local LEVEL, NB = env('LEVEL'), tonumber(env('BOTS')) or 1
local LAG, LOSS = (tonumber(env('LAG')) or 0) / 1000, (tonumber(env('LOSS')) or 0) / 100
local MODE = env('MODE') or 'flight'
local SECS, ERR = tonumber(env('SECS')) or 60, tonumber(env('ERR')) or 24
local PORT = tonumber(env('FM_PORT')) or 22122
local real, realInput = require('src/player/PlayerAdventure'), nil
local fails = 0
local function check(ok, name, text)
    if not ok then fails = fails + 1 end
    print(('%s %s: %s'):format(ok and 'OK   ' or 'FALLA', name, text or ''))
end

-- ── CASE=estado: lo que vuela viaja entero en el estado propio, y el botón en su bit ────────────────────────
local FLY = { 'charge', 'bottled', 'inMud', 'mudTop', 'mudK', 'gasT', 'gasMash', 'resinT', 'resinMash', 'resinHurt',
              'snowLoad', 'heavyT', 'iceBlock', 'iceMash', 'iceHurt', 'iceSafeT', 'hoverY' }
local function caseEstado()
    local out = P.decodeInput(P.encodeInput(true, false, false, false, true, false, false, false, false, false, true), {})
    check(out.special_pressed == true and out.left and out.jump_pressed and not out.right, 'boton', 'el ataque especial viaja en los inputs')
    check(P.decodeInput(P.encodeInput(true), {}).special_pressed == false, 'boton_no', 'y sin pulsarlo, no')
    check(P.band(P.IN_HELD_MASK, P.IN_SPECIAL_P or 0) == 0 and (P.IN_SPECIAL_P or 0) > 0 and P.IN_MAX >= P.IN_SPECIAL_P, 'boton_bit', 'es una pulsación, y cabe en IN_MAX')
    local ents = {}
    for i = 1, 6 do ents[i] = { netIdx = i } end
    local a = real:new(100, 200)
    a.flight, a.netEnts = true, ents
    a.charge, a.bottled, a.inMud, a.mudTop, a.mudK, a.gasT, a.gasMash = 4, 1, true, 612, 0.5, 0.25, 3
    a.resinT, a.resinMash, a.resinHurt, a.snowLoad, a.heavyT = 0.5, 2, 0.125, 3, 0.75
    a.iceBlock, a.iceMash, a.iceHurt, a.iceSafeT, a.hoverY = 0.5, 2, 0.25, 0.125, 333
    a.gasBubble, a.resin = ents[3], ents[5]
    local b = real:new(0, 0)
    b.netEnts = ents
    b.flight = true
    P.applyOwnState(bitser.loads(bitser.dumps(P.packOwnState(a))), b)
    local miss = {}
    for _, k in ipairs(FLY) do if b[k] ~= a[k] then miss[#miss + 1] = k .. '=' .. tostring(b[k]) end end
    if b.gasBubble ~= ents[3] then miss[#miss + 1] = 'gasBubble' end
    if b.resin ~= ents[5] then miss[#miss + 1] = 'resin' end
    check(#miss == 0, 'estado', 'lo que se pierde por el camino: ' .. (#miss == 0 and 'nada' or table.concat(miss, ' ')))
    check(ents[3].rider == b, 'jinete', 'la burbuja sabe a quién lleva (si no, no lo suelta)')
    -- (vacío: nil sigue siendo nil, que es lo que preguntan las reglas)
    local c = real:new(0, 0)
    c.flight, c.netEnts = true, ents
    P.applyOwnState(bitser.loads(bitser.dumps(P.packOwnState(c))), b)
    check(not b.inMud and b.iceBlock == nil and b.resin == nil and b.gasBubble == nil and (b.snowLoad or 0) == 0 and b.charge == 0 and b.hoverY == nil,
          'estado_vacio', 'y sin nada encima, nada')
    -- (un jugador de Aventura no manda nada de esto)
    local d = real:new(0, 0)
    check(P.packOwnState(d)[52] == nil, 'aventura', 'el estado de Aventura no crece')
end

-- ── Las REGLAS de «Vuelo limpio» (src/world/modes/flight.lua), sin servidor: puntos, clasificación, fin de la ronda ──
local function caseReglas()
    local M = require 'src/world/modes/Modes'
    local F = M.get('flight')
    if not F then return check(false, 'modo', 'no existe el modo flight') end
    local function match(n, cages)
        local m = { players = {}, enemies = {}, time = 0, data = {}, evs = {} }
        m.event = function(ev) m.evs[#m.evs + 1] = ev end
        for i = 1, n do m.players['p' .. i] = { id = 'p' .. i, idx = i, score = 0, pa = { hp = 3, hpMax = 3, lives = 3 } } end
        for i = 1, cages or 0 do m.enemies[i] = { def = { name = 'cage' }, state = 'closed', x = 0, y = 0 } end
        F.start(m)
        return m, m.players.p1, m.players.p2, m.players.p3
    end
    local function step(m, dt) m.time = m.time + (dt or 1 / 60); return F.tick(m, dt or 1 / 60) end
    local function hit(m, ps) ps.pa.hp = ps.pa.hp - 1; step(m) end
    local function dieOnce(m, ps) ps.pa.hp, ps.pa.dying = 0, true; step(m); step(m); ps.pa.dying, ps.pa.hp = false, 3; step(m) end
    local function goal(m, ps) F.onTrigger(m, ps, 'finish') end
    local function entries(m)
        local l = {}
        for _, id in ipairs({ 'p1', 'p2', 'p3' }) do
            local ps = m.players[id]
            if ps then l[#l + 1] = { id = id, score = ps.score, finished = ps.finished or false, hits = ps.hits, cages = ps.cages, order = ps.idx } end
        end
        local note, tie = F.rank(m, l)
        local w = ''
        for _, e in ipairs(l) do if e.winner then w = w .. e.id end end
        return l, w, tie, note
    end
    -- el vuelo limpio va en los PUNTOS desde el principio: 500, -75 por golpe, -150 por vida, y nunca quita más que esos 500
    local m, a, b, c = match(3)
    local s0 = a.score
    hit(m, a)
    check(s0 == 500 and a.score == 425 and #m.evs == 1 and m.evs[1].type == 'score' and m.evs[1].delta == -75 and m.evs[1].playerId == 'p1', 'limpio_marcador',
        ('se empieza con %d; tras un golpe, %d y sale el %s'):format(s0, a.score, tostring(m.evs[1] and m.evs[1].delta)))
    hit(m, a)
    goal(m, a); goal(m, a)
    check(a.score == 350 and a.finished and a.isSpectator, 'limpio_golpes', 'dos golpes: ' .. a.score .. ' (350)')
    dieOnce(m, b); goal(m, b)
    check(b.score == 350 and (b.hits or 0) == 0, 'limpio_vida', 'una vida: ' .. b.score .. ' (350); el golpe que mata no se cuenta dos veces')
    c.score = c.score + 40
    dieOnce(m, c); dieOnce(m, c); hit(m, c); hit(m, c); hit(m, c); goal(m, c)
    check(c.score == 40, 'limpio_cero', 'lo ganado con motas no se pierde: ' .. c.score .. ' (40)')
    -- un golpe en el mismo paso en que se llega cuenta
    m, a = match(1); a.pa.hp = 2; goal(m, a)
    check(a.score == 425, 'limpio_ultimo', 'golpe y meta en el mismo paso: ' .. a.score .. ' (425)')
    -- la jaula: 200 a quien la abre, una vez
    m, a, b = match(2, 1)
    m.enemies[1].state, m.enemies[1].openedBy = 'open', b.pa
    step(m); step(m)
    check(b.score == 700 and b.cages == 1 and a.score == 500 and (a.cages or 0) == 0, 'jaula', ('quien la abre %d, el otro %d'):format(b.score, a.score))
    check(#m.evs == 1 and m.evs[1].type == 'score' and m.evs[1].delta == 200 and m.evs[1].playerId == 'p2', 'jaula_evento', 'y sale el +200')
    -- quien llega va delante de quien no; llegar primero no da nada; a igualdad, menos golpes; si no, compartida
    m, a, b, c = match(3)
    a.score = 900; goal(m, b); c.score = 800; goal(m, c)
    local l, w = entries(m)
    check(l[1].id == 'p3' and l[2].id == 'p2' and l[3].id == 'p1' and w == 'p3', 'orden', ('%s %s %s, gana %s'):format(l[1].id, l[2].id, l[3].id, w))
    m, a, b = match(2)
    hit(m, a); a.score = a.score + 75; goal(m, a); goal(m, b)
    l, w = entries(m)
    check(a.score == b.score and l[1].id == 'p2' and w == 'p2', 'desempate', 'mismos puntos: gana quien recibió menos golpes')
    m, a, b = match(2); goal(m, a); goal(m, b)
    local _, w2, tie = entries(m)
    check(w2 == 'p1p2' and tie == true, 'compartida', 'todo igual: ganan los dos (' .. w2 .. ')')
    m, a, b = match(2); a.score, a.isSpectator, b.isSpectator = 500, true, true
    local _, w3 = entries(m)
    check(w3 == '', 'nadie', 'sin nadie en la meta no gana nadie')
    -- el fin: cuando llega todo el que sigue volando, o 10 s después del primero
    m, a, b, c = match(3); c.isSpectator = true
    goal(m, a)
    local r1 = step(m); goal(m, b); local r2 = step(m)
    check(r1 == nil and r2 == 'all_finished', 'fin_todos', 'el eliminado no hace esperar: ' .. tostring(r2))
    m, a, b = match(2); goal(m, a)
    local r3 = step(m, 9.8); local r4 = step(m, 0.3)
    check(r3 == nil and r4 == 'time_up', 'fin_tiempo', 'a los 10 s del primero: ' .. tostring(r4))
    check(F.lastStanding == false, 'ultimo', 'quedar solo volando no acaba la ronda: tiene que llegar')
    -- CON UN JEFE, en cooperativo: ganan todos los que llegan, con los mismos puntos por no recibir golpes; sin desempates
    m, a, b, c = match(3); m.level = { bossZones = { {} } }
    hit(m, b); goal(m, a); goal(m, b)
    local lb, wb, tb, nb = entries(m)
    local view = M.forLevel(F, { bosses = 1 })
    check(wb == 'p1p2' and lb[1].id == 'p1' and not tb and nb == nil, 'jefe_todos', 'ganan ' .. wb .. ' (los dos que llegaron), delante el de menos golpes')
    check(view.label ~= F.label and view.objective ~= F.objective and view.hudLine({}, nil, 1) and F.hudLine({}, nil, 1) == nil, 'jefe_textos',
        ('%s · %s · %s'):format(view.label, view.objective, tostring(view.hudLine({}, nil, 1))))
    -- cada modo en su juego
    local Cat = require 'src/world/level/LevelCatalog'
    local function modes(id) local i = Cat.load('assets/levels/' .. id .. '.json', id .. '.json'); return table.concat(i.modeList, ','), i.game end
    local s1, g1 = modes('valle_pilares_1')
    local s2 = modes('valle_redcoptero')
    local s3, g3 = modes('valle_soleado')
    check(s1 == 'flight,last,crown' and g1 == 'flappy', 'modos_etapa', 'una etapa: ' .. s1)
    check(s2 == 'flight', 'modos_jefe', 'la de un jefe, en cooperativo: ' .. s2)
    check(s3 ~= '' and not s3:find('flight') and g3 == 'adventure', 'modos_aventura', 'un nivel de Aventura: ' .. s3)
end

-- ── Las reglas de «El último en volar» (src/world/modes/last.lua) ──
local function caseUltimo()
    local M = require 'src/world/modes/Modes'
    local F = M.get('last')
    if not F then return check(false, 'ult_modo', 'no existe el modo last') end
    local function match(n)
        local m = { players = {}, enemies = {}, time = 0, data = {}, evs = {} }
        m.event = function(ev) m.evs[#m.evs + 1] = ev end
        for i = 1, n do m.players['p' .. i] = { id = 'p' .. i, idx = i, score = 0, pa = { hp = 3, hpMax = 3, lives = 3 } } end
        F.start(m)
        return m, m.players.p1, m.players.p2, m.players.p3
    end
    local function step(m, dt) m.time = m.time + (dt or 1); return F.tick(m, dt or 1) end
    local function out(ps) ps.isSpectator, ps.pa.lives = true, 0 end
    local function rank(m, reason)
        local l = {}
        for i = 1, 3 do local ps = m.players['p' .. i]
            if ps then l[#l + 1] = { id = ps.id, finished = ps.finished or false, hits = ps.hits, hp = ps.pa.hp, air = ps.air, order = i, score = ps.score } end end
        local note, tie = F.rank(m, l, reason)
        local o, w = '', ''
        for _, e in ipairs(l) do o = o .. e.id; if e.winner then w = w .. e.id end end
        return o, w, tie, note
    end
    local m, a, b, c = match(3)
    check(a.pa.lives == 1 and c.pa.lives == 1 and F.hud(m).n == 3 and F.hud(m).of == 3, 'ult_vida', 'una vida cada uno; en el aire 3 de 3')
    b.pa.lives = 2; step(m)
    check(b.pa.lives == 1, 'ult_sin_vidas', 'una vida recogida no da otra oportunidad')
    -- el que cae: se avisa una vez, con cuántos quedan, y se apunta cuánto voló
    step(m); out(c); step(m); step(m)
    local n, ev = 0, nil
    for _, e in ipairs(m.evs) do if e.type == 'flyer_out' then n, ev = n + 1, e end end
    check(n == 1 and ev.playerId == 'p3' and ev.left == 2 and F.hud(m).n == 2 and c.air == 3, 'ult_cae', ('un aviso (%d), quedan %s; voló %s s'):format(n, tostring(ev and ev.left), tostring(c.air)))
    check(F.lastStanding ~= false and F.reasonText('last_standing') ~= nil, 'ult_gana_solo', 'quedarse solo en el aire gana la ronda (fin genérico)')
    -- si caen todos, gana quien más aguantó
    out(a); step(m); out(b); step(m)
    local o, w = rank(m, 'all_out')
    check(o == 'p2p1p3' and w == 'p2', 'ult_aguanta', 'caen todos: ' .. o .. ', gana ' .. w)
    -- varios en la meta: más corazones; luego, menos golpes; si no, compartida. Quien cayó, detrás
    m, a, b, c = match(3)
    a.pa.hp = 1; step(m); b.pa.hp = 2; step(m); out(c); step(m)
    F.onTrigger(m, a, 'finish'); local r0 = step(m); F.onTrigger(m, b, 'finish'); local r1 = step(m)
    local note, tie
    o, w, tie, note = rank(m, r1)
    check(r0 == nil and r1 == 'all_finished' and o == 'p2p1p3' and w == 'p2' and not tie and note == 'mode.last.by_hearts', 'ult_corazones', 'llegan dos: ' .. o .. ', gana ' .. w)
    m, a, b = match(2); a.pa.hp = 2; step(m); a.pa.hp = 3; step(m)
    F.onTrigger(m, a, 'finish'); F.onTrigger(m, b, 'finish'); o, w, tie, note = rank(m)
    check(w == 'p2' and note == 'mode.last.by_hits', 'ult_golpes', 'mismos corazones (uno se curó): gana ' .. w)
    m, a, b = match(2); step(m); F.onTrigger(m, a, 'finish'); F.onTrigger(m, b, 'finish'); o, w, tie = rank(m)
    check(w == 'p1p2' and tie == true, 'ult_empate', 'todo igual, comparten: ' .. w)
    m, a, b = match(2); step(m); out(a); out(b); step(m); o, w, tie = rank(m, 'all_out')
    check(w == 'p1p2' and tie == true, 'ult_a_la_vez', 'caen en el mismo paso, comparten: ' .. w)
    -- sin jefes, y en el HUD una sola cuenta: la de los que vuelan, en el sitio de los puntos
    check(not F.requires({ finish = 1, bosses = 1 }) and F.requires({ finish = 1, bosses = 0 }), 'ult_etapas', 'las etapas de jefe, no (son en cooperativo)')
    local label, value = F.counter({ n = 2, of = 3 })
    check(label ~= nil and value == '2/3' and M.get('flight').counter == nil, 'ult_marcador', tostring(label) .. ' ' .. tostring(value))
end

-- ── Las reglas de «La corona» (src/world/modes/crown.lua) ──
local function caseCorona()
    local F = require('src/world/modes/Modes').get('crown')
    if not F then return check(false, 'cor_modo', 'no existe el modo crown') end
    local function match(n)
        local m = { players = {}, enemies = {}, time = 0, data = {}, evs = {} }
        m.level = { autoScroll = { x = 0, W = 1280, state = 'run', speed = 0 }, heightPx = 768, tileW = 40, tileH = 12, getTile = function() return 0 end }
        m.event = function(ev) m.evs[#m.evs + 1] = ev end
        for i = 1, n do m.players['p' .. i] = { id = 'p' .. i, idx = i, score = 0, pa = { x = 100, y = 700, hp = 3, hpMax = 3, lives = 3 } } end
        F.start(m)
        return m, m.players.p1, m.players.p2, m.players.p3
    end
    local function step(m, s) local r; for _ = 1, math.floor((s or 1 / 60) * 60 + 0.5) do m.time = m.time + 1 / 60; r = F.tick(m, 1 / 60) or r end; return r end
    local function to(m, ps) local h = F.hud(m); ps.pa.x, ps.pa.y = m.level.autoScroll.x + h.ox, h.y end      -- (volar hasta la corona suelta)
    local function away(ps) ps.pa.x, ps.pa.y = 100, 700 end
    local function last(m, k) for i = #m.evs, 1, -1 do if m.evs[i].type == k then return m.evs[i] end end return {} end
    local function shot(pa) return { x = pa.x, y = pa.y, dir = 1, power = 1, hit = {} } end

    local m, a, b, c = match(3)
    step(m, 1)
    local h = F.hud(m)
    check(h.cr == nil and h.ox > 300 and h.ox < 1000 and a.score == 0, 'cor_suelta', ('al empezar flota delante, en x=%s'):format(tostring(h.ox)))
    to(m, b); step(m); local shut = F.hud(m).cr == nil and F.hud(m).wt == 1
    away(b); step(m, 2.1); to(m, b); step(m)
    check(shut and F.hud(m).wt == nil, 'cor_salida', 'los 3 primeros segundos nadie la coge: el primero de la fila no sale con ventaja')
    check(F.hud(m).cr == 2 and last(m, 'crown').playerId == 'p2' and last(m, 'crown').how == 'take', 'cor_coger', 'quien la toca se la pone')
    local s0 = b.score; step(m, 3)
    check(b.score - s0 >= 29 and b.score - s0 <= 31 and a.score == 0, 'cor_puntos', ('3 s: %d puntos (30); los demás, 0'):format(b.score - s0))
    -- robarla: solo una ráfaga que le da a quien la lleva; quien la acaba de ganar está a salvo 1,5 s
    away(b); a.pa.x, a.pa.y = 600, 200
    check(not F.onBurst(m, a, shot(a.pa)) and F.hud(m).cr == 2, 'cor_fallo', 'una ráfaga que no le da, nada')
    c.pa.x, c.pa.y = 900, 300
    check(not F.onBurst(m, a, shot(c.pa)) and F.hud(m).cr == 2, 'cor_otro', 'darle a quien no la lleva, nada')
    b.pa.x, b.pa.y = 500, 300; local hp = b.pa.hp
    local ok = F.onBurst(m, a, shot(b.pa))
    check(ok == true and F.hud(m).cr == 1 and last(m, 'crown').how == 'steal' and last(m, 'crown').from == 'p2' and b.pa.hp == hp, 'cor_robar', 'le da: pasa a quien disparó, sin daño')
    check(not F.onBurst(m, b, shot(a.pa)) and F.hud(m).cr == 1, 'cor_a_salvo', 'recién robada no se la quitan')
    step(m, 1.6)
    check(F.onBurst(m, b, shot(a.pa)) == true and F.hud(m).cr == 2, 'cor_otra_vez', 'pasado 1,5 s, sí')
    -- lo que veía quien disparó (con retraso)
    step(m, 1.6); m.seenAt = function(ps, o) return 640, 360 end
    check(F.onBurst(m, a, { x = 640, y = 360, dir = 1 }) == true, 'cor_visto', 'cuenta donde lo VEÍA quien disparó'); m.seenAt = nil
    -- se cae: con un golpe, atrapado o al morir; quien la perdió espera 1 s
    step(m, 1.6); a.pa.x, a.pa.y = 700, 300; a.pa.hp = 2; step(m)
    check(F.hud(m).cr == nil and last(m, 'crown').how == 'drop' and last(m, 'crown').from == 'p1', 'cor_golpe', 'un golpe: se le cae')
    to(m, a); step(m, 0.5)
    local early = F.hud(m).cr
    to(m, a); step(m, 0.6)
    check(early == nil and F.hud(m).cr == 1, 'cor_espera', 'quien la perdió espera 1 s')
    away(a); a.pa.gasBubble = {}; step(m); local g = F.hud(m).cr; to(m, a); step(m, 1.5)
    check(g == nil and F.hud(m).cr == nil, 'cor_atrapado', 'atrapado se le cae, y así no la coge')
    a.pa.gasBubble = nil; away(a); to(m, b); step(m); b.pa.dying = true; step(m)
    check(F.hud(m).cr == nil, 'cor_muerte', 'al morir se le cae'); b.pa.dying = nil
    away(b); to(m, c); step(m); m.players.p3 = nil; step(m)
    check(F.hud(m).cr == nil, 'cor_se_va', 'si se va de la partida, vuelve a flotar')
    -- la meta con ella: +100, se la queda y nadie más suma
    m, a, b, c = match(3); step(m, 3.1); to(m, a); step(m); local s1 = a.score
    F.onTrigger(m, a, 'finish'); away(b); step(m, 1)
    check(a.score == s1 + 100 and a.finished and F.hud(m).cr == 1 and not F.onBurst(m, b, shot(a.pa)) and last(m, 'finish').pts == a.score, 'cor_meta', ('llega con ella: +%d, y ya no se la quitan'):format(a.score - s1))
    local l = { { id = 'p1', finished = true, score = 200, hits = 1, order = 1 }, { id = 'p2', finished = true, score = 300, hits = 4, order = 2 }, { id = 'p3', finished = false, score = 900, hits = 0, order = 3 } }
    F.rank(m, l)
    check(l[1].id == 'p2' and l[1].winner and not l[2].winner and l[3].id == 'p3', 'cor_orden', 'más puntos entre los que llegan; quien no llega, detrás')
    check(F.lastStanding == false and not F.requires({ finish = 1, bosses = 1 }) and F.requires({ finish = 1, bosses = 0 }), 'cor_etapas', 'sin jefes, y quedarse solo no acaba')
    local function nm(i) return 'J' .. i end
    local x, y, z = F.hudLine({ cr = 2 }, nil, 2, nm), F.hudLine({ cr = 2 }, nil, 1, nm), F.hudLine({ ox = 3 }, nil, 1, nm)
    check(x ~= y and y ~= z and y:find('J2') ~= nil, 'cor_panel', x .. ' / ' .. y .. ' / ' .. z)
end

-- ── LA ENTRADA DEL JEFE: el servidor fija en qué input de CADA jugador lo congela y lo suelta. Leyendo a tirones (0, 1 o 2 inputs por
-- paso, como con mala red), lo que dice cada foto no cambia y es justo el paso en que el servidor lo hace
local function casePaso()
    local Zones = require 'src/world/systems/BossZones'
    local function side() return { bossZones = Zones.build({ { id = 1, col = 0, row = 0, w = 20, h = 11 } }) } end
    local lv, cl = side(), side()
    local ready = false
    local boss = { alive = true, hasIntro = function() return true end, startIntro = function() end, introDone = function() return ready end, startFight = function() end }
    lv.bossZones[1].bosses, cl.bossZones[1].bosses = { boss }, {}
    local steady, own = { x = 300, y = 300, stepSeq = 0, alive = true }, { x = 400, y = 300, stepSeq = 0, alive = true }
    lv.players = { steady, own }
    local ctl = Zones.newController(lv, {}, Zones.LEAD)
    lv.bossZones[1].bosses = { boss }
    local server, client, moved, last = {}, {}, 0, nil
    local reads = { 0, 2, 1, 0, 0, 2, 2, 1, 1, 0, 2, 1 }
    local me = { x = 400, y = 300 }
    for n = 1, 240 do
        if n == 120 then ready = true end
        for _ = 1, reads[n % #reads + 1] do
            own.stepSeq = own.stepSeq + 1
            server[own.stepSeq] = Zones.frozenAt(lv, own.x, own.y, own)
        end
        steady.stepSeq = steady.stepSeq + 1
        ctl:update(1 / 60)
        Zones.netApply(cl, Zones.netPack(lv), Zones.netPin(lv, own))
        -- (el cliente vuelve a simular lo que el servidor aún no ha leído: 12 inputs por delante)
        for s = own.stepSeq + 1, own.stepSeq + 12 do
            me.stepSeq = s
            local f = Zones.frozenAt(cl, me.x, me.y, me)
            if client[s] ~= nil and client[s] ~= f and last ~= n then moved, last = moved + 1, n end
            client[s] = f
        end
    end
    local bad, froze = 0, 0
    for s, f in pairs(server) do if f then froze = froze + 1 end; if client[s] ~= nil and client[s] ~= f then bad = bad + 1 end end
    check(froze > 60 and bad == 0 and moved == 0, 'jefe_paso', ('congelado %d inputs; distintos en el cliente: %d; fotos que cambian lo ya dicho: %d'):format(froze, bad, moved))
end

-- ── LOS RÉCORDS Y EL DESAFÍO DEL DÍA (server/srv/records.lua, sin servidor: con un disco y una fecha de mentira) ──
local function caseRecords()
    local Zones = require 'src/flappy/Zones'
    local fs, date, read, write = love.filesystem, os.date, love.filesystem.read, love.filesystem.write
    local disk, day, on, S = nil, '2026-12-24', {}, nil
    local infos = {}
    for z = 1, Zones.count() do
        for _, n in ipairs(Zones.nodes(z)) do
            infos[#infos + 1] = { path = Zones.path(n.id), name = n.id, bosses = n.id == Zones.get(z).boss and 1 or 0, modes = { flight = true } }
        end
    end
    for _, id in ipairs({ 'valle_soleado', 'torre_viento', 'pradera_explosiva' }) do
        infos[#infos + 1] = { path = 'assets/levels/' .. id .. '.json', name = id, bosses = 0, modes = { race = true } }
    end
    local function boot()
        S = { json = require 'libs/json', Lang = setmetatable({ message = function(k) return { key = k } end }, { __call = function(_, k) return k end }),
              PLAYER_COLORS = { { 1, 1, 1 } }, players = {}, rooms = {}, on = function(ev, fn) on[ev] = fn end, log = function() end,
              newRoomId = function() return 'r1' end, broadcastRoomUpdate = function() end,
              levelsForMode = function(m) local o = {}; for _, i in ipairs(infos) do if i.modes[m] then o[#o + 1] = i end end; return o end,
              levelInfo = function(q) for _, i in ipairs(infos) do if i.path == q then return i end end end }
        assert(loadfile('server/srv/records.lua'))()(S)
    end
    fs.read = function(f, ...) if f == 'records.json' then return disk end return read(f, ...) end
    fs.write = function(f, d, ...) if f == 'records.json' then disk = d; return true end return write(f, d, ...) end
    os.date = function(f, ...) if f == '!%Y-%m-%d' then return day end return date(f, ...) end
    local ok, err = pcall(function()
        disk = '{"levels":{"assets/levels/valle_soleado.json":[{"name":"Viejo","time":50,"date":"2026-11-03"}]},"daily":{}}'
        boot()
        local V, R = Zones.path('valle_pilares_1'), 'assets/levels/valle_soleado.json'
        local function get(msg) local out; on['get_records'](msg, { send = function(_, ev, d) out = d end }); return out end
        local function names(l) local o = {}; for i, e in ipairs(l or {}) do o[i] = e.name .. ':' .. tostring(e.score or e.time) end; return table.concat(o, ' ') end
        local function round(level, list, room)
            local es = {}
            for i, e in ipairs(list) do es[i] = { name = e[1], score = e[2], hits = e[3], finished = e[4] ~= false, time = 70 } end
            room = room or {}; room.level, room.game = level, 'flappy'
            S.recordRound(room, { mode = 'flight', entries = es })
        end
        round(V, { { 'Ana', 700, 1 }, { 'Beto', 900, 2 }, { 'Caro', 900, 0 }, { 'Dani', 2000, 0, false } })
        round(V, { { 'Eva', 900, 0 }, { 'ANA', 650, 0 } })
        check(names(get({ game = 'flappy', level = V }).list) == 'Caro:900 Eva:900 Beto:900 Ana:700', 'rec_puntos',
            'más puntos, menos golpes y, a igualdad, quien lo hizo antes; la mejor de cada uno; sin llegar no cuenta: ' .. names(get({ game = 'flappy', level = V }).list))
        round(V, { { 'Ana', 950, 3 } })
        check(names(get({ game = 'flappy', level = V }).list):find('^Ana:950') ~= nil, 'rec_mejora', 'mejorar la propia: ' .. names(get({ game = 'flappy', level = V }).list))
        round(V, { { 'Facil', 5000, 0 } }, { difficulty = 'easy' })
        round(V, { { 'Dura', 960, 0 } }, { difficulty = 'hard' })
        local l = names(get({ game = 'flappy', level = V }).list)
        check(not l:find('Facil') and l:find('^Dura') ~= nil, 'rec_facil', 'en Fácil no cuenta; en Difícil sí: ' .. l)
        -- cada juego, su tabla; lo que ya había en el disco sigue
        S.recordRound({ level = R }, { mode = 'race', entries = { { name = 'Rapido', finished = true, time = 40, score = 9 }, { name = 'Lento', finished = true, time = 60 } } })
        local a, f = get({}), get({ game = 'flappy' })
        check(names(get({ level = R }).list) == 'Rapido:40 Viejo:50 Lento:60' and #a.index == 1 and a.index[1].level == R and #f.index == 1 and f.index[1].level == V
            and f.index[1].best.name == 'Dura' and f.game == 'flappy' and a.game == 'adventure', 'rec_aparte',
            ('Aventura por tiempo: %s · índices: %d y %d niveles'):format(names(get({ level = R }).list), #a.index, #f.index))
        round(Zones.path('pantano_1'), { { 'Zoe', 100, 5 } }); round(Zones.path('oceano_armatoste'), { { 'Zoe', 300, 5 } })
        round(Zones.path('desierto_1'), { { 'Zoe', 100, 5 } })
        local o = {}; for i, e in ipairs(get({ game = 'flappy' }).index) do o[i] = e.level:match('([^/]+)%.json') end
        check(table.concat(o, ' ') == 'valle_pilares_1 pantano_1 desierto_1 oceano_armatoste', 'rec_orden', 'en el orden de la campaña: ' .. table.concat(o, ' '))
        -- el día: una etapa sin jefe, la misma para todos, de otra zona al día siguiente; Aventura sigue con el suyo
        local seen, zones, prev, good = {}, 0, nil, true
        for d = 1, 31 do
            local dl = S.dailyLevel(('2027-01-%02d'):format(d), 'flappy')
            local z = Zones.find(dl.name)
            if not z or dl.bosses > 0 or z == prev or dl ~= S.dailyLevel(('2027-01-%02d'):format(d), 'flappy') then good = false end
            prev = z; if not seen[z] then seen[z], zones = true, zones + 1 end
        end
        check(good and zones == 6 and S.dailyLevel(day).modes.race, 'dia_etapa', ('en un mes salen las %d zonas, nunca dos días seguidos la misma ni un jefe'):format(zones))
        -- la sala en solitario y la del club, del juego que se pide
        local pl = { id = 'p1', name = 'Ana' }
        on['join_daily']({ game = 'flappy' }, { send = function() end }, pl)
        local solo = S.rooms.r1
        local club, clubA = { game = 'flappy' }, { game = 'adventure' }
        S.makeDaily(club); S.makeDaily(clubA)
        local today = S.dailyLevel(day, 'flappy').path
        check(solo.game == 'flappy' and solo.mode == 'flight' and solo.level == today and solo.solo and club.mode == 'flight' and club.level == today
            and clubA.mode == 'race' and clubA.level == S.dailyLevel(day).path, 'dia_salas', ('%s, %s en %s'):format(solo.game, solo.mode, solo.level))
        check(S.roomListed(club, true, 'flappy') and not S.roomListed(club, true) and not S.roomListed(club, false, 'flappy')
            and S.roomListed(clubA, true) and not S.roomListed(clubA, true, 'flappy'), 'dia_listas', 'la del club de cada juego, solo en la suya')
        round(today, { { 'Ana', 1100, 0 } }, solo)
        check(names(get({ game = 'flappy' }).daily.list) == 'Ana:1100' and #get({}).daily.list == 0, 'dia_tabla', 'su tabla del día: ' .. names(get({ game = 'flappy' }).daily.list))
        boot()
        check(names(get({ game = 'flappy' }).daily.list) == 'Ana:1100' and #get({}).index == 1, 'rec_disco', 'siguen tras reiniciar el servidor')
    end)
    fs.read, fs.write, os.date = read, write, date
    if not ok then check(false, 'records', tostring(err)) end
end

-- ── LA AYUDA DEL JEFE con varios (directors/bossdrops.lua): cada uno coge su copia, y luego se va para poder volver a salir ──
local function caseAyuda()
    local Level, Entities, Zones = require 'src/world/level/Level', require 'src/world/entities/Entities', require 'src/world/systems/BossZones'
    local function arena()
        local lv = Level.new('assets/levels/valle_redcoptero.json')
        local es, dir, item = {}, nil, nil
        for i, pl in ipairs(lv.entities) do es[i] = Entities.create(pl) end
        for i, e in ipairs(es) do
            if e.def.name == 'bossdrops' then dir = e end
            if e.summonOf == 'bossdrops' and e.def.name == 'flapcharge' then item = { e, i } end
        end
        Entities.interactions.ownCopies(lv, es)
        Zones.link(lv, es)
        local z = lv.bossZones[1]
        z.state = 'fight'
        lv.liveEntities, lv.players = es, {}
        for i = 1, 3 do
            local pa = real:new((z.col + 3 * i) * TILE_PX, (z.row + 4) * TILE_PX)
            pa.flight, pa.charge = true, 0
            lv.players[i] = pa
        end
        return lv, dir, item[1], item[2]
    end
    local lv, dir, e, idx = arena()
    local function wait(secs, stop) for i = 1, secs * 60 do dir:updateCustom(1 / 60, lv); if stop and stop() then return i / 60 end end end
    local function take(pa) local x, y = pa.x, pa.y; pa.x, pa.y = e.x, e.y; Entities.interactions.run(pa, { e }, {}); pa.x, pa.y = x, y end
    local out = function() return e.alive end
    local gone = function() return not e.alive end
    check(wait(20, out), 'ayuda_sale', 'sale una carga')
    local p1, p2, p3 = lv.players[1], lv.players[2], lv.players[3]
    for _, pa in ipairs(lv.players) do pa.charge = 0 end
    take(p1); take(p1); take(p2)
    wait(0.5)
    check(e.alive and p1.charge == 1 and p2.charge == 1, 'ayuda_copias', ('cada uno la suya, una vez (%d, %d), y sigue para el tercero=%s'):format(p1.charge, p2.charge, tostring(e.alive)))
    take(p3)
    check(wait(1, gone) and p3.charge == 1, 'ayuda_todos', 'cogida por todos, se va')
    check(wait(20, out) ~= nil and not (e.takenBy and next(e.takenBy)), 'ayuda_vuelve', 'y vuelve a salir')
    take(p1)
    check(p1.charge == 2, 'ayuda_otra_vez', 'quien cogió la primera puede coger la segunda: ' .. p1.charge)
    local s = wait(20, gone)
    check(s and s > 3 and s < 12, 'ayuda_espera', ('si alguien no la coge, se va %s s después del primero'):format(tostring(s and math.floor(s))))
    -- en el cliente: lo mío, ya cogido, no se ve; cuando se va y vuelve a salir, sí
    local cl = setmetatable({ level = lv, localPa = { bursts = {} }, enemyRenderers = { [idx] = e } }, { __index = OnlineAdventureState })
    cl:_flightInit({ got = { idx } })
    e.alive, e.state = true, 'idle'; cl:_updateFlight(0.1)
    local hidden = not e.alive
    e:netRest(); cl:_updateFlight(0.1)
    e.alive, e.state = true, 'idle'; cl:_updateFlight(0.1)
    check(hidden and e.alive, 'ayuda_cliente', ('la mía se esconde=%s; la siguiente se ve=%s'):format(tostring(hidden), tostring(e.alive)))
end

-- ── Red mala: una cola para lo que llega y lo que sale ──────────────────────────────────────────────────────
local netQ, rng = {}, love.math.newRandomGenerator(5)
local function late(fn) if LAG <= 0 then return fn() end netQ[#netQ + 1] = { at = love.timer.getTime() + LAG, fn = fn } end
local function copyMsg(d)
    local c = {}
    for k, v in pairs(d) do if type(v) == 'table' then local t = {}; for i, x in pairs(v) do t[i] = x end; c[k] = t else c[k] = v end end
    return c
end

-- ── El piloto: qué pulsa ahora (60 veces por segundo) ───────────────────────────────────────────────────────
local Pilot
local function decide(who, pa, level, ents, dt)
    who.pt = (who.pt or 0) + dt
    local lv = who.proxy
    if not lv or who.proxyOf ~= level then
        lv = setmetatable({}, { __index = level }); who.proxy, who.proxyOf = lv, level
    end
    local list = {}
    for _, e in pairs(ents or {}) do if e.alive then list[#list + 1] = e end end
    lv.liveEntities = list
    local target, plan = Pilot.target(lv, pa.x), 0
    local z = level.bossZones and level.bossZones[1]
    if z and (z.state == 'fight' or z.state == 'intro' or z.state == 'waiting') then
        -- (en la arena de un jefe: arriba y abajo y de lado a lado, cada uno a su aire; con carga, dispara)
        local k = who.i or 0
        local special = z.state == 'fight' and (pa.charge or 0) > 0 and who.pt - (who.spT or 0) > 2
        if special then who.spT = who.pt end
        local flap = pa.y > (5.2 + 2.6 * math.sin(who.pt * 0.8 + k)) * TILE_PX and pa.vy > -60
        if pa.gasBubble or pa.resin or pa.inMud or pa.iceBlock then flap = math.floor(who.pt * 60) % 8 == 0 end
        local side = math.sin(who.pt * 0.35 + k * 0.9)
        return flap, side < -0.4 and pa.x > z.x0 + 150, side > 0.4 and pa.x < z.x1 - 150, special
    end
    if lv.mud and not who.catchGas then plan, target = Pilot.plan(lv, pa, target) end
    -- (WANT=gas: va a buscar la burbuja más cercana por delante)
    if who.catchGas and not pa.gasBubble then
        for _, e in ipairs(list) do
            if e.def.name == 'gasbubble' and e.state == 'rise' and math.abs(e.x - pa.x) < 300 then
                target, plan = e.y - 10, e.x > pa.x + 20 and 1 or (e.x < pa.x - 20 and -1 or 0); break
            end
        end
    end
    -- (WANT=cage: con carga, a la altura de la jaula de delante, y le dispara)
    local shoot = false
    if who.openCage and (pa.charge or 0) > 0 then
        for _, e in ipairs(list) do
            if e.def.name == 'cage' and e.state == 'closed' and e.x > pa.x and e.x - pa.x < 7 * TILE_PX then
                target = e.y + 8; shoot = math.abs(pa.y - target) < 36; break
            end
        end
    end
    -- (MODE=crown: a por la corona suelta; si la lleva otro, detrás de él a su altura, y con carga le dispara)
    local md, chase = who.crown and who.crown(), false
    if md and not pa.dying and level.autoScroll then
        local tx, ty
        if md.ox then tx, ty = level.autoScroll.x + md.ox, md.y elseif md.x then tx, ty = md.x - 200, md.y; chase = true end
        if tx then
            local safe = pa.y - Pilot.target(lv, pa.x)
            if math.abs(safe) < 90 then target = math.max(target - 60, math.min(target + 60, ty + 10)) end
            plan = tx > pa.x + 24 and 1 or tx < pa.x - 24 and -1 or 0
            if chase and md.x > pa.x and md.x - pa.x < 7 * TILE_PX and math.abs(md.y - pa.y) < 40 then shoot = true end
        end
    end
    local flap, left, right = Pilot.buttons(lv, pa, who.pt, target, plan)
    -- (el ataque: con carga, cada 2 s)
    local special = false
    if (pa.charge or 0) > 0 and who.pt - (who.spT or 0) > 2 and (shoot or not (who.openCage or md)) then special, who.spT = true, who.pt end
    return flap, left, right, special
end

-- ── Los bots: clientes de verdad, sin dibujar ───────────────────────────────────────────────────────────────
local bots, roomId, t, st = {}, nil, 0, nil
local MUTE = setmetatable({}, { __index = function() return function() end end })
-- Lo que un jugador sabe de la corona por la última foto: suelta (ox, y), en otro (x, y) o nil (la lleva él)
local function crownOf(md, plist, me)
    if MODE ~= 'crown' or type(md) ~= 'table' then return nil end
    if md.ox then return md end
    if not md.cr or md.cr == me then return nil end
    for _, p in ipairs(plist or {}) do if p[1] == md.cr then return { x = p[2], y = p[3] } end end
end
local function newBot(i)
    local b = { i = i, seq = 0, acc = 0, errs = 0, maxErr = 0, picks = {}, sawBurst = 0, fired = 0 }
    b.crown = function() return crownOf(b.md, b.ps, b.idx) end
    b.c = sock.newClient('localhost', PORT, P.CHANNELS)
    b.c:setSerialization(bitser.dumps, bitser.loads)
    b.c:on('login_success', function(d) b.logged, b.id = true, d.id end)
    b.c:on('game_init', function(d)
        local Level, Predictor = require 'src/world/level/Level', require 'src/network/Predictor'
        b.level = Level.fromData(json.decode(d.level), d.difficulty)
        b.level.predicted, b.level.canBreak, b.level.disableOxySpawn = true, false, true
        b.pa = real:new(0, 0)
        b.pa.flight = true
        P.applyOwnState(d.own, b.pa)
        b.pred = Predictor.new(b.pa, b.level)
        b.idx = d.idx
        b.c:send('level_loaded', {})
    end)
    b.c:on('round_start', function(d) b.start = d.start end)
    b.c:on('ev', function(d) late(function()
        for _, ev in ipairs(d.list or {}) do
            if ev.type == 'burst' and ev.playerId ~= b.id then b.sawBurst = b.sawBurst + 1 end
            if ev.type == 'pickup' and ev.playerId == b.id and ev.own then b.picks[ev.own] = true end
            if ev.type == 'finish' and ev.playerId == b.id then b.finished = true end
        end
    end) end)
    b.c:on('s', function(s)
        if rng:random() < LOSS then return end
        late(function()
            if not b.pred or (b.lastT and s.t <= b.lastT) then return end
            b.lastT = s.t
            b.md, b.ps = s.md, s.p
            b.clock, b.clockAt = s.t, love.timer.getTime()
            require('src/world/systems/BossZones').netApply(b.level, s.bz, s.a)
            require('src/world/systems/AutoScroll').netApply(b.level, s.sc, LAG * 2, nil, b.pred, s.a)
            if s.a and s.o then
                local was = b.pa.dying
                b.pred:reconcile(s.a, s.o, s.bs)
                if not was and not b.pa.dying and b.pred.lastError > b.maxErr then b.maxErr = b.pred.lastError end
            end
        end)
    end)
    b.c:connect()
    return b
end
local function botStep(b, dt)
    b.c:update()
    if not b.hello and b.c:isConnected() then b.hello = true; b.c:send('hello', { v = P.VERSION, name = 'Bot' .. b.i }) end
    if b.logged and roomId and not b.joined then b.joined = true; b.c:send('join_room', { id = roomId }); b.readyAt = t + 0.8 end
    if b.readyAt and t > b.readyAt then b.readyAt = nil; b.ready = true; b.c:send('set_ready', { ready = true }) end
    if not (b.pred and b.start and b.clock) or b.finished then return end
    require('src/world/systems/AutoScroll').clientUpdate(b.level, dt)
    b.acc = math.min(b.acc + dt, 0.1)
    if b.acc < P.TICK_DT then return end                    -- (un paquete por paso: más, y el servidor lo echa)
    while b.acc >= P.TICK_DT do
        b.acc = b.acc - P.TICK_DT
        local now = b.clock + (love.timer.getTime() - b.clockAt + LAG * 2) / P.TICK_DT
        local flap, l, r, sp = decide(b, b.pa, b.level, nil, P.TICK_DT)
        if env('DROP') and b == bots[1] and now >= b.start then
            b.flown = (b.flown or 0) + P.TICK_DT
            if b.flown > tonumber(env('DROP')) then flap, sp = false, false end
        end
        local rs = Sound
        Sound = MUTE
        b.pred:tick(P.encodeInput(l, r, false, false, flap, false, false, false, false, false, sp), now < b.start)
        Sound = rs
    end
    local first, list = b.pred:unacked(P.INPUT_REDUNDANCY)
    if #list > 0 and rng:random() >= LOSS then
        local msg = copyMsg({ s = first, b = list })
        late(function() b.c:setSendChannel(P.CH_STATE); b.c:setSendMode('unreliable'); b.c:send('in', msg)
            b.c:setSendChannel(P.CH_RELIABLE); b.c:setSendMode('reliable') end)
    end
end

-- ── El cliente real ─────────────────────────────────────────────────────────────────────────────────────────
local me = { errs = 0, big = {}, maxErr = 0, picks = {}, fired = 0, bursts = 0, gas = 0, catchGas = (env('WANT') or ''):find('gas') ~= nil,
             openCage = (env('WANT') or ''):find('cage') ~= nil, hud = {}, bubble = {} }
local stub = P.newInputStub()
local function bossNow()                -- (para LOG=1: en qué está el jefe)
    for _, er in pairs(st and st.enemyRenderers or {}) do
        if er.def.boss then return (' · t=%.1f %s %s %.2f (%d,%d) inv %.2f gas %.2f'):format(t, st.level.bossZones[1].state, tostring(er.state), er.deadTimer or 0, er.x, er.y, st.localPa.invT or 0, st.localPa.gasT or 0) end
    end
    return ''
end
local function watchPredictor(pr)
    local rec = pr.reconcile
    pr.reconcile = function(self, a, o, bs)
        local pa = self.pa
        local dying, gas0, hp0, ice0, res0 = pa.dying, pa.gasBubble, pa.hp, pa.iceBlock ~= nil, pa.resin
        local snow0 = (pa.snowLoad or 0) > 0
        local x0, y0 = pa.x, pa.y
        local lock0 = pa.ctrlLockT or 0
        local r = rec(self, a, o, bs)
        if r and not dying and not pa.dying then
            me.n = (me.n or 0) + 1
            local e, why = self.lastError, nil
            if pa.gasBubble ~= gas0 then why = 'gas' elseif pa.hp ~= hp0 then why = 'golpe'
            -- (un golpe que solo empuja — vida 0 en su tabla, Boss.strike: el duelista al rozarlo —: no se ve en la vida, sí en que deja sin control)
            elseif (pa.ctrlLockT or 0) > lock0 + 0.02 then why = 'golpe'; me.shoved = (me.shoved or 0) + 1
            elseif (pa.iceBlock ~= nil) ~= ice0 then why = 'hielo' elseif pa.resin ~= res0 then why = 'resina'
            elseif ((pa.snowLoad or 0) > 0) ~= snow0 then why = 'nieve' end
            if why == 'golpe' then me.hitAt = t end
            -- (lo que sigue a un golpe o a volver a salir también lo decide el servidor)
            if not why and t - (me.hitAt or -9) < 0.6 then why = 'tras un golpe' end
            if not why and t - (me.deadAt or -9) < 0.6 then why = 'al volver' end
            -- (dentro de una burbuja de gas o recién salido — su reloj —: cuándo se rompe lo decide el servidor)
            if not why and e > 2 and (pa.gasBubble or (pa.gasT or 0) > 0) then why = 'tras el gas' end
            -- (la nieve de una rama recién caída encima: el servidor dice en qué paso cayó, y el primer aleteo cargado sale distinto)
            local snow = (pa.snowLoad or 0) > 0
            if snow and not me.snowOn then me.snowAt = t end
            me.snowOn = snow
            if not why and e > 2 and t - (me.snowAt or -9) < 0.6 then why = 'tras la nieve'; me.snowErr = math.max(me.snowErr or 0, e) end
            if e > 2 and env('LOG') then print(('  corrección [fotograma más largo en 0,5 s: %.0f ms] %.1f px en x=%d (%s) vx=%d vy=%d · d=%d,%d lock %.2f→%.2f vida %d · snow %s ice %s mud %s%s'):format((me.slow or 0) * 1000, e, pa.x, why or 'nada', pa.vx, pa.vy,
                pa.x - x0, pa.y - y0, lock0, pa.ctrlLockT or 0, pa.hp, tostring(pa.snowLoad), tostring(pa.iceBlock), tostring(pa.inMud), bossNow())) end
            if why then local w = me.why or {}; me.why = w; w[why] = math.max(w[why] or 0, e) end
            if why == 'gas' or why == 'tras el gas' then me.gasErr = math.max(me.gasErr or 0, e)
            elseif why == nil then
                if e > 2 then me.errs = me.errs + 1 end
                me.maxErr = math.max(me.maxErr, e)
            end
        end
        return r
    end
end
function love.load()
    love.graphics.setDefaultFilter('nearest', 'nearest')
    lovesize.set(1280, 720)
    if env('W') then love.window.setMode(tonumber(env('W')), 720, { resizable = true }); lovesize.resize(tonumber(env('W')), 720) end
    FONT_SMALL = love.graphics.newFont('assets/fonts/PressStart2P.ttf', 10)
    FONT_MED   = love.graphics.newFont('assets/fonts/PressStart2P.ttf', 16)
    FONT_BIG   = love.graphics.newFont('assets/fonts/PressStart2P.ttf', 28)
    Input.load(); Sound.load(); love.audio.setVolume(0)
    if env('CASE') == 'estado' then
        caseEstado(); caseReglas(); caseUltimo(); caseCorona(); casePaso(); caseRecords(); caseAyuda()
        print(fails == 0 and 'TODO OK' or ('FALLAN ' .. fails)); love.event.quit(fails == 0 and 0 or 1); return
    end
    caseEstado(); caseReglas(); caseUltimo(); caseCorona(); casePaso(); caseRecords(); caseAyuda()
    Pilot = require 'src/ai/FlappyPilot'
    -- (dónde se dibuja el bocadillo de una jaula: su caja, el primer rectángulo)
    do
        local B = require 'src/ui/HintBubble'
        local draw = B.draw
        B.draw = function(...)
            local g, rect, first = love.graphics, love.graphics.rectangle, true
            g.rectangle = function(m, x, y, w, h) if first then first = false; me.lastBubble = { x, y, w, h } end; return rect(m, x, y, w, h) end
            draw(...)
            g.rectangle = rect
        end
    end
    require('src/flappy/Campaign').debugOpen = true
    local Done = { new = function() return setmetatable({}, { __index = { enter = function() end,
        update = function() end, render = function() end, exit = function() end } }) end }
    gStateMachine = StateMachine:new({ online_adventure = function() return OnlineAdventureState:new() end,
                                       online_results = Done.new, online_room = Done.new })
    NC:on('login_success', function() NC:send('get_records', { game = 'flappy', level = LEVEL }); NC:send('create_room', { name = 'Vuelo', maxPlayers = 8, game = 'flappy' }) end)
    NC:on('room_error', function(d) error('room_error ' .. tostring(d.key) .. ' ' .. tostring(d.msg)) end)
    local first = true
    NC:on('room_update', function(d)
        if not st and d.state == 'IN_GAME' then
            if d.level ~= LEVEL then error('se juega otro nivel: ' .. tostring(d.level)) end
            gStateMachine:change('online_adventure', { room = d }); st = gStateMachine:_top()
        end
        if first then first = false
            NC:send('set_mode', { mode = MODE, level = LEVEL }); roomId = d.id end
    end)
    -- (WANT=record: su marca en esta etapa antes de volar y después)
    NC:on('records', function(d)
        local mine = 'no'
        for _, e in ipairs(d.list or {}) do if e.name == NC.myName then mine = e.score end end
        if me.result then me.recAfter, me.recGame = mine, d.game else me.recBefore = mine end
    end)
    NC:connect('localhost', PORT, 'Prueba')
    local fire, sendState = NC._fire, NC.sendState
    NC._fire = function(self, ev, data)
        if ev == 's' and rng:random() < LOSS then return end
        if ev == 'ev' and type(data) == 'table' then
            for _, x in ipairs(data.list or {}) do
                if x.type == 'pickup' and x.playerId == NC.myId and x.own then me.picks[x.own] = true end
                if x.type == 'finish' and x.playerId == NC.myId then me.finished, me.pts = true, x.pts end
                if x.type == 'score' and x.playerId == NC.myId and x.delta < 0 then me.minus = (me.minus or 0) - x.delta end
                if x.type == 'crown' then me.cr = me.cr or {}; me.cr[x.how] = (me.cr[x.how] or 0) + 1 end
                if x.type == 'flyer_out' then me.outs = (me.outs or 0) + 1 end
                if x.type == 'score' and x.playerId == NC.myId and x.delta == 200 then me.cagePts = (me.cagePts or 0) + 1 end
                if x.type == 'round_end' then me.result = x; NC:send('get_records', { game = 'flappy', level = LEVEL }) end
                if x.type == 'burst' and x.playerId == NC.myId then me.srvFired = (me.srvFired or 0) + 1 end
                if x.type == 'burst' and x.playerId ~= NC.myId then me.bursts = me.bursts + 1 end
            end
        end
        late(function() fire(self, ev, data) end)
    end
    NC.sendState = function(self, ev, data)
        if rng:random() < LOSS then return end
        local c = copyMsg(data)
        late(function() sendState(self, ev, c) end)
    end
    if LAG > 0 then NC.getPing = function() return LAG * 2000 end end        -- (el ping de verdad no ve la cola)
    for i = 1, NB do bots[i] = newBot(i) end
end

local function finish()
    local want = env('WANT') or 'finish'
    local function w(k) return (',' .. want .. ','):find(',' .. k .. ',', 1, true) end
    local n, worst, done, saw = 0, 0, 0, 0
    for _, b in ipairs(bots) do
        worst = math.max(worst, b.maxErr); saw = saw + b.sawBurst
        if b.finished then done = done + 1 end
    end
    check((me.n or 0) > 200, 'juega', ('%d fotos reconciliadas en %.0f s'):format(me.n or 0, t))
    check(me.maxErr <= ERR, 'prediccion', ('cliente real: %d correcciones de más de 2 px, la mayor %.1f px (límite %d); bots, la mayor %.1f'):format(me.errs, me.maxErr, ERR, worst))
    -- (lo que decide el servidor — un golpe — o se lo lleva otro jugador un paso antes — la nieve de una rama —: se dice, sin límite)
    if me.why then
        local l = {}
        for k, v in pairs(me.why) do l[#l + 1] = ('%s %.0f px'):format(k, v) end
        table.sort(l)
        print(('      lo que más saltó al: %s (empujones sin daño: %d; el fotograma más largo, %.0f ms)'):format(table.concat(l, ' · '), me.shoved or 0, (me.slowest or 0) * 1000))
    end
    -- (pegado al borde de la ventana, una ventana mal puesta se nota poco pero en CADA foto: de 8 a 390 por vuelo)
    check((me.gasErr or 0) <= 64, 'gas_tope', ('una burbuja de gas lo mueve %.1f px como mucho (límite 64)'):format(me.gasErr or 0))
    check((me.snowErr or 0) <= 64, 'nieve_tope', ('justo después de caerle la nieve de una rama lo mueve %.1f px como mucho (límite 64)'):format(me.snowErr or 0))
    check(me.errs <= 20, 'prediccion_seguida', ('%d correcciones de más de 2 px (límite 20)'):format(me.errs))
    if w('charge') then
        local c = 0
        for _ in pairs(me.picks) do c = c + 1 end
        check(c >= 2 and (me.maxCharge or 0) >= 1, 'carga', ('recogidas %d, la mayor carga que vio el jugador %d'):format(c, me.maxCharge or 0))
    end
    if w('burst') then
        check(me.fired >= 1 and me.fired == (me.srvFired or 0) and (me.dup or 0) == 0, 'rafaga', ('las suyas: %d vistas, %d en el servidor, %d repetidas'):format(me.fired, me.srvFired or 0, me.dup or 0))
        check(saw >= 1 and me.bursts >= 1 and (me.remoteDrawn or 0) >= 1, 'rafaga_otros', ('los bots ven %d, el cliente recibe %d y dibuja %d'):format(saw, me.bursts, me.remoteDrawn or 0))
    end
    if w('copies') then
        local both = 0
        for i in pairs(me.picks) do for _, b in ipairs(bots) do if b.picks[i] then both = both + 1; break end end end
        check(both >= 1, 'copias', ('objetos que cogieron el cliente Y un bot: %d'):format(both))
        check((me.ghost or 0) == 0, 'copias_dibujo', ('objeto ya cogido que se sigue viendo: %d fotogramas; sin coger y que no se ve: %d'):format(me.ghost or 0, me.lost or 0))
        check((me.lost or 0) == 0, 'copias_ajenas', 'lo que solo cogió otro sigue ahí para mí')
    end
    -- (quien vuelve a entrar: lo que ya había cogido no le sale otra vez — game_init `got` —)
    do
        local i, er
        for k, e in pairs(st.enemyRenderers) do if e.perPlayer then i, er = k, e break end end
        if er then
            er.state, er.alive = 'idle', true
            st:_flightInit({ got = { i } }); st:_updateFlight(0)
            check(er.alive == false, 'vuelve_a_entrar', 'lo que ya cogió no se ve')
        end
    end
    if w('gas') then
        check(me.gas > 10, 'gas', ('%d fotogramas en la burbuja; salió=%s; la corrección al cogerlo %.1f px; la burbuja se dibujó a %.0f px del monstruo como mucho'):format(me.gas, tostring(me.gasOut), me.gasErr or 0, me.gasOff or 0))
        check(me.gasOut, 'gas_sale', 'machacando sale')
        -- (lo predice el cliente: antes, hasta 86 px con 250 ms)
        check((me.gasErr or 0) <= 24, 'gas_salto', ('que lo coja no lo mueve de golpe: %.1f px (límite 24)'):format(me.gasErr or 0))
        check((me.gasOff or 0) <= 24, 'gas_dibujo', 'la burbuja va con el monstruo')
    end
    -- LOS RESULTADOS del modo: golpes, jaulas y puntos de cada uno, y el vuelo limpio que toca
    local res = me.result
    if w('results') then
        local mine, sane, order = nil, res ~= nil and res.mode == 'flight' and (#res.entries == NB + 1 or env('LEAVE') ~= nil), true
        for i, e in ipairs(res and res.entries or {}) do
            if e.id == NC.myId then mine = e end
            if type(e.hits) ~= 'number' or type(e.cages) ~= 'number' then sane = false end
            local n = res.entries[i + 1]
            if n and ((n.finished and not e.finished) or (n.finished == e.finished and n.score > e.score)) then order = false end
        end
        check(sane and order and mine and res.entries[1].winner == true, 'resultados', ('%d entradas, en orden=%s; yo: %s puntos, %s golpes, %s jaulas'):format(
            res and #res.entries or 0, tostring(order), tostring(mine and mine.score), tostring(mine and mine.hits), tostring(mine and mine.cages)))
        check(mine and me.pts == mine.score and mine.score >= 500 - (me.minus or 0) and (me.minus or 0) >= math.min(500, 75 * mine.hits), 'vuelo_limpio',
            ('al llegar, %s puntos (una sola cuenta) con %s golpes, que quitaron %s'):format(tostring(me.pts), tostring(mine and mine.hits), tostring(me.minus or 0)))
        if w('cage') then check(mine and mine.cages == 1 and me.cagePts == 1 and mine.score >= 700 - (me.minus or 0), 'jaula_suya', ('jaulas %s, avisos de +200: %s'):format(tostring(mine and mine.cages), tostring(me.cagePts))) end
    end
    -- EL ÚLTIMO EN VOLAR, en una ronda de verdad: una vida, el marcador dice cuántos quedan y nunca hay puntos arriba
    if w('last') then
        local n = res and #res.entries or 0
        local top1, low = res and res.entries[1] or {}, res and res.entries[n] or {}
        local drop = env('DROP') ~= nil
        check(res ~= nil and res.mode == 'last' and n == NB + 1 and top1.winner == true and type(top1.hp) == 'number', 'ult_ronda',
            ('%d entradas, acaba por %s; gana %s con %s corazones y %s golpes'):format(n, tostring(res and res.reason), tostring(top1.name), tostring(top1.hp), tostring(top1.hits)))
        check(me.livesMax == 1, 'ult_una_vida', 'vidas que vio el jugador, como mucho: ' .. tostring(me.livesMax))
        check(me.counter and me.counter[(NB + 1) .. '/' .. (NB + 1)] ~= nil, 'ult_cuenta', 'el marcador empieza con todos')
        if drop then
            check(me.outs == 1 and low.out == true and (low.air or 0) >= tonumber(env('DROP')) and low.winner == false, 'ult_caida', ('avisos %s; el que cae voló %s s y queda el último'):format(tostring(me.outs), tostring(low.air)))
            if NB == 1 then check(res.reason == 'last_standing' and top1.id == NC.myId, 'ult_solo', 'el que queda gana sin llegar a la meta') end
        end
    end
    -- LA CORONA, en una ronda de verdad: se coge, se roba con la ráfaga, y los puntos de cada uno son los segundos que la llevó
    if w('crown') then
        local cr, sum, okp, order = me.cr or {}, 0, true, true
        for i, e in ipairs(res and res.entries or {}) do
            sum = sum + (e.crown or 0)
            if e.score < math.floor((e.crown or 0) * 10) - 2 then okp = false end
            local n = res.entries[i + 1]
            if n and n.finished == e.finished and n.score > e.score then order = false end
        end
        check(res ~= nil and res.mode == 'crown' and order and okp and sum > 5, 'cor_ronda', ('%d entradas en orden=%s; entre todos la llevaron %.1f s; gana %s con %s puntos'):format(
            res and #res.entries or 0, tostring(order), sum, tostring(res and res.entries[1].name), tostring(res and res.entries[1].score)))
        check((cr.take or 0) >= 1 and (not w('steal') or (cr.steal or 0) >= 1) and (not w('drop') or (cr.drop or 0) >= 1), 'cor_cambia', ('cogida %d veces, robada %d, caída %d'):format(cr.take or 0, cr.steal or 0, cr.drop or 0))
        check((me.crownHud or 0) > 60 and (me.crownBad or 0) == 0, 'cor_dibujo', ('%d fotogramas a la vista; en más de un sitio o en ninguno: %d'):format(me.crownHud or 0, me.crownBad or 0))
        check((me.crownJump or 0) <= 60, 'cor_suave', ('suelta, lo que más salta de un fotograma a otro en pantalla: %.0f px (límite 60)'):format(me.crownJump or 0))
    end
    if w('record') then
        local mine
        for _, e in ipairs(res and res.entries or {}) do if e.id == NC.myId then mine = e.score end end
        local want = math.max(tonumber(me.recBefore) or 0, mine or 0)
        check(mine and me.recBefore ~= nil and me.recGame == 'flappy' and me.recAfter == want, 'record', ('antes %s, esta ronda %s → en la tabla %s'):format(tostring(me.recBefore), tostring(mine), tostring(me.recAfter)))
    end
    -- EL JEFE: la pelea entera vista por el cliente, y la ayuda, que sigue saliendo después de coger la primera
    if w('boss') then
        local s = {}
        for k in pairs(me.bossSt or {}) do s[#s + 1] = k end
        table.sort(s)
        local z = me.zoneSt or {}
        check(z.intro and z.fight and z.cleared, 'jefe_zona', ('entrada=%s pelea=%s superada=%s; %.0f s de pelea; vida máxima %s'):format(tostring(z.intro), tostring(z.fight), tostring(z.cleared), (me.fightT or 0), tostring(me.bossMax)))
        check(#s >= 6, 'jefe_estados', table.concat(s, ' '))
        check((me.helpSeen or 0) >= 1, 'jefe_ayuda', ('ayudas que vio salir: %d; cogidas por él: %d'):format(me.helpSeen or 0, me.helpGot or 0))
        check((me.outside or 0) == 0, 'jefe_dentro', ('vivo y fuera de la arena en plena pelea: %d fotogramas; caídas %d'):format(me.outside or 0, me.falls or 0))
        local win, fin = 0, 0
        for _, e in ipairs(res and res.entries or {}) do if e.winner then win = win + 1 end; if e.finished then fin = fin + 1 end end
        check(fin == NB + 1 and win == fin, 'jefe_ganan', ('llegan %d de %d y ganan %d'):format(fin, NB + 1, win))
    end
    -- EL HUD: lo de Flappy, a la vista, y nada se pisa ni queda debajo
    do
        local l = {}
        for k, v in pairs(me.hud) do l[#l + 1] = k .. ' (' .. v .. ')' end
        table.sort(l)
        check((me.hearts or 0) > 60 and #l == 0, 'hud', ('corazones y carga a la vista en %d fotogramas; se pisan: %s'):format(me.hearts or 0, #l == 0 and 'nada' or table.concat(l, ', ')))
        if w('cage') then check((me.bubbleN or 0) > 10 and (me.bubbleHid or 0) == 0, 'aviso_jaula', ('el aviso de la jaula: %d fotogramas, tapado por el HUD en %d'):format(me.bubbleN or 0, me.bubbleHid or 0)) end
    end
    if w('finish') then check(me.finished and done == NB, 'meta', ('el cliente %s, bots en la meta %d de %d'):format(me.finished and 'llegó' or 'NO llegó', done, NB)) end
    print(fails == 0 and 'TODO OK' or ('FALLAN ' .. fails))
    love.event.quit(fails == 0 and 0 or 1)
end

local acc = 0
function love.update(dt)
    if dt > (me.slow or 0) or t > (me.slowAt or 0) + 0.5 then me.slow, me.slowAt = dt, t end
    me.slowest = math.max(me.slowest or 0, t > 5 and dt or 0)
    if env('CASE') == 'estado' then return end
    t = t + dt
    Timer.update(dt); Sound.update(dt); NC:update(dt)
    local now, i = love.timer.getTime(), 1
    while i <= #netQ do if netQ[i].at <= now then table.remove(netQ, i).fn() else i = i + 1 end end
    for _, b in ipairs(bots) do if not b.gone then botStep(b, dt) end end
    -- (LEAVE=s: a los s segundos de pelea los bots se van, y el cliente se queda solo con el jefe)
    if env('LEAVE') and (me.fightT or 0) > tonumber(env('LEAVE')) and NB > 0 then
        for _, b in ipairs(bots) do b.gone = true; b.c:disconnectNow() end
        NB, bots = 0, {}
    end
    if not me.startAt then
        local all = #bots > 0 or roomId ~= nil
        for _, b in ipairs(bots) do all = all and b.ready end
        if all and roomId then NC:send('set_ready', { ready = true }); me.startAt = t + 0.8 end
    elseif me.startAt > 0 and t > me.startAt then me.startAt = -1; NC:send('start_game', {}) end

    if st and st.localPaInit then
        local pa = st.localPa
        if MODE == 'crown' and not me.crown then
            me.crown = function()
                local md, l = st.modeHud, {}
                for i, rp in pairs(st.remotePlayers) do l[#l + 1] = { i, rp.x, rp.y } end
                return crownOf(md, l, st.myIdx)
            end
        end
        if st.predictor and not me.watched then me.watched = true; watchPredictor(st.predictor) end
        acc = math.min(acc + dt, 0.1)
        while acc >= 1 / 60 do
            acc = acc - 1 / 60
            local flap, l, r, sp = decide(me, pa, st.level, st.enemyRenderers, 1 / 60)
            local s = stub.state
            s.left, s.right = l, r
            if flap then s.jump_pressed = true end
            if sp then s.special_pressed = true end
        end
        Input = setmetatable({ pressed = stub.pressed, down = stub.down }, { __index = package.loaded['input'] })
    end
    if gStateMachine:_top() then gStateMachine:update(dt) end
    Input = package.loaded['input']

    if st and st.localPaInit and not st.showGameOver then
        local pa = st.localPa
        me.maxCharge = math.max(me.maxCharge or 0, pa.charge or 0)
        if pa.dying then me.deadAt = t end
        if st.crownView and st.modeHud and (st.modeHud.cr or st.modeHud.ox) then
            local n = (st.crownView.free and 1 or 0) + (pa.crowned and 1 or 0) + (st.selfGhost and st.selfGhost.crowned and 1 or 0)
            for _, rp in pairs(st.remotePlayers) do if rp.crowned then n = n + 1 end end
            me.crownHud = (me.crownHud or 0) + 1
            if n ~= 1 then me.crownBad = (me.crownBad or 0) + 1 end
            local v = st.crownView
            if v.free and v.key == 'loose' and me.crKey == 'loose' then me.crownJump = math.max(me.crownJump or 0, math.abs(v.sx - me.crX) + math.abs(v.sy - me.crY)) end
            me.crKey, me.crX, me.crY = v.key, v.sx, v.sy
            if env('SHOT') and v.key ~= me.crShot then me.crShot = v.key; me.crN = (me.crN or 0) + 1; me.crAt = t + 0.5 end
            if me.crAt and t > me.crAt then me.crAt = nil; love.graphics.captureScreenshot('corona_' .. me.crN .. '.png') end
        end
        if st.mode and st.mode.counter and st.modeHud and not st.ownData.isSpectator then
            me.livesMax = math.max(me.livesMax or 0, st.ownData.lives or 0)
            me.counter = me.counter or {}; me.counter[select(2, st.mode.counter(st.modeHud))] = true
        end
        -- (las ráfagas propias: cada una con su número de input, una vez)
        me.seen, me.objs = me.seen or {}, me.objs or {}
        for _, b in ipairs(pa.bursts or {}) do
            if not me.objs[b] then
                me.objs[b] = true
                me.fired = me.fired + 1
                if b.seq and me.seen[b.seq] then me.dup = (me.dup or 0) + 1 end
                me.seen[b.seq or b] = true
            end
        end
        local z = st.level.bossZones and st.level.bossZones[1]
        if z then
            me.zoneSt = me.zoneSt or {}; me.zoneSt[z.state] = true
            for i, er in pairs(st.enemyRenderers) do
                if er.def.boss then
                    me.bossSt = me.bossSt or {}; me.bossSt[tostring(er.state)] = true
                    if z.state == 'fight' then me.bossMax = math.max(me.bossMax or 0, er.hpMax or 0) end
                elseif er.summonOf == 'bossdrops' then
                    me.help = me.help or {}
                    if er.alive and not me.help[i] then me.helpSeen = (me.helpSeen or 0) + 1 end
                    if me.help[i] and not er.alive and er.state == 'dead' then me.helpGot = (me.helpGot or 0) + 1 end
                    me.help[i] = er.alive
                end
            end
            if z.state == 'fight' then
                me.fightT = (me.fightT or 0) + dt
                if pa.dying and not me.fell then me.falls = (me.falls or 0) + 1 end
                me.fell = pa.dying
                if not pa.dying and (pa.x < z.x0 or pa.x > z.x1) then me.outside = (me.outside or 0) + 1 end
            end
        end
        if #(st.remoteBursts or {}) > 0 then me.remoteDrawn = (me.remoteDrawn or 0) + 1 end
        if pa.gasBubble then
            me.gas = me.gas + 1
            local g = pa.gasBubble
            if g.state == 'carry' then me.gasOff = math.max(me.gasOff or 0, math.abs((g.drawX or g.x) - st.renderX), math.abs((g.drawY or g.y) - 10 - st.renderY)) end
        elseif me.gas > 0 and not pa.dying then me.gasOut = true end
        for idx, er in pairs(st.enemyRenderers) do
            local own = er.def.pickup and (er.def.pickup.charge or er.def.pickup.heal)
            if own and not er.summonOf then
                me.at = me.at or {}
                if me.picks[idx] and not me.at[idx] then me.at[idx] = t end
                local seen = er.alive and er.state ~= 'dead'
                if me.at[idx] and t > me.at[idx] + 0.6 + LAG * 2 and er.alive then me.ghost = (me.ghost or 0) + 1 end
                if not me.picks[idx] and not seen then me.lost = (me.lost or 0) + 1 end
            end
        end
    end
    local over = st and st.showGameOver
    if over and not me.overAt then me.overAt = t end
    if t > 20 and not (st and st.localPaInit) and not me.fin then me.fin = true; check(false, 'empieza', 'la partida no llegó a empezar'); love.event.quit(1); return end
    if (me.overAt and t > me.overAt + 0.5) or t > SECS then if not me.fin then me.fin = true; finish() end end
end
function love.draw()
    if env('CASE') == 'estado' then return end
    lovesize.begin()
    if gStateMachine:_top() then gStateMachine:render() end
    lovesize.finish()
    if st and st.localPaInit and not st.showGameOver and not st.showPause then
        local H = require 'src/ui/HudRects'
        for _, r in ipairs(H.list()) do if r.name == 'flappy' then me.hearts = (me.hearts or 0) + 1 end end
        for _, o in ipairs(H.overlaps()) do me.hud[o] = (me.hud[o] or 0) + 1 end
        local b = me.lastBubble
        if b then
            me.bubbleN = (me.bubbleN or 0) + 1
            if H.covers(b[1], b[2], b[3], b[4]) then me.bubbleHid = (me.bubbleHid or 0) + 1 end
        end
        me.lastBubble = nil
    end
    if env('SHOT') and st and st.localPaInit and not st.showGameOver then
        me.shots = me.shots or 0
        if (st.scoreLossT or 0) > love.timer.getTime() + 0.2 and st.scoreLossT ~= me.lossShot then      -- (el «-75» de un golpe)
            me.lossShot = st.scoreLossT; love.graphics.captureScreenshot('perdida.png') end
        if t > (me.nextShot or 0) and st.levelTime > 1 then me.nextShot = t + 2; me.shots = me.shots + 1
            love.graphics.captureScreenshot('flappy_' .. me.shots .. '.png') end
    end
end
