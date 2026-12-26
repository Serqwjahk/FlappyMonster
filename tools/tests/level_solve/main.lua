-- tools/tests/level_solve — ¿se puede llegar a la meta (o a la zona de puntos)
-- con la física REAL del jugador? Búsqueda en anchura sobre estados del
-- jugador (packOwnState/applyOwnState) con acciones de 6 pasos. Ignora
-- enemigos y trampolines: solo terreno (pinchos, agua y aire sí cuentan).
-- PUERTAS (`door`): cerradas son sólidas como en el juego; DOORS=1,3 = abiertas las de esos id, DOORS=all = todas
-- (el resolvedor no pulsa Activadores: así se prueba qué puertas hacen falta).
-- MUROS AGRIETADOS que se embisten y APLASTADORES (salas de puzle): sólidos donde se colocaron. RAM=1 = los muros ya rotos;
-- CRUSHERS=col,fila;col,fila;… = dónde acaba cada Aplastador, en el orden del nivel; CRUSHERS=no: ya explotados (el resolvedor no los mueve: la solución
-- de cada sala la prueba puzzle_rules). Un BLOQUE SORPRESA es una casilla sólida, sin nada fuera. EXPECT=no: se espera que NO se llegue (sale bien si no llega).
-- CORRER (0.5.190): el resolvedor corre siempre y, si no llega, repite andando; WALK=1 solo anda (andar es ×0,9: así se
-- ve qué niveles necesitan correr).
-- AL COMPÁS (0.5.225, niveles con reloj de compás: Bloques Beep, plataforma metrónomo, pinchos de palmas, trampolín de
-- compás — src/world/systems/BeatClock.lua —): el TIEMPO es parte del estado. Cada acción dura 0,1 s, así que el
-- tiempo de un nodo es su número de acciones (+ T0); la clave lleva el momento dentro del ciclo (8 s: dos frases) en
-- cuartos de pulso. Los bloques cambian como en el juego (esperan si estás dentro), la plataforma es un cuerpo que se
-- mueve, los pinchos fuera matan (más estricto que el juego: dañan) y el trampolín de compás lanza según el pulso.
-- ZONE=i: la meta es ENTRAR en la zona de puntos i (en el orden del nivel).
-- TRAMOS: START=col,fila (empezar ahí, de pie) · GOALCOL=c (la meta = llegar a la columna c, a cualquier altura;
-- GOALROW=f la exige además a esa fila ±1) · T0=s (el momento de la música al empezar).
-- GOAL=secret_exit: la meta es la SALIDA SECRETA (tile `secret_exit`); tocar la meta normal termina el nivel, así que
-- esos estados se descartan (¿se llega a la secreta sin pasar por la meta?).
--
--   xvfb-run -a love tools/tests/level_solve assets/levels/x.json [x.json ...]
-- Resultado por nivel: OK (con nº de pasos) o FALLA + la columna más lejana.
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
Sound = setmetatable({}, { __index = function() return function() end end })
local P = require 'src/network/Protocol'
local stub = P.newInputStub()
Input = stub
local json = require 'libs/json'
local Level = require 'src/world/level/Level'
local PlayerAdventure = require 'src/player/PlayerAdventure'
local Entities = require 'src/world/entities/Entities'
local BeatClock = require 'src/world/systems/BeatClock'
local GOALCOL, GOALROW = tonumber(os.getenv('GOALCOL')), tonumber(os.getenv('GOALROW'))
-- GW: lo que pesa cada acción frente a la distancia (px) en la prioridad. 4 (por defecto): voraz, rápido, el camino que
-- sale no es el más corto; ~24: casi A* — más lento, pero el número de acciones es fiable (run.sh bonusfair compara)
local GW = tonumber(os.getenv('GW')) or 4
local T0 = tonumber(os.getenv('T0')) or 0
local ACT_T = 6 / 60                                 -- s por acción

local DT, K = 1 / 60, 6
local NOHURT = os.getenv('NOHURT')      -- (sin daño: cualquier golpe — un pincho que quita 1 — es un camino malo; con poca vida o en Xtra Xtremo)
local NODROWN = os.getenv('NODROWN')    -- (sin ahogarse: ¿el terreno se puede recorrer?)
local VENTS                                          -- (VENTS=1: ver más abajo)
local WALK = os.getenv('WALK') ~= nil                 -- (WALK=1: sin correr — ¿qué niveles NECESITAN correr? —)
local GOAL = os.getenv('GOAL') or 'finish'          -- (el trigger que hay que tocar: 'finish' o 'secret_exit')
local ACTIONS = {}
for _, d in ipairs({ -1, 0, 1 }) do
    for _, j in ipairs({ false, true }) do
        for _, c in ipairs(os.getenv('NOCROUCH') and { false } or { false, true }) do ACTIONS[#ACTIONS + 1] = { d = d, j = j, c = c } end
    end
end

local function targets(level, data)
    local T, list = TILE_PX, {}
    local zi = tonumber(os.getenv('ZONE'))
    if zi then                                        -- (ZONE=i: entrar en la zona de puntos i — run.sh bonusfair —)
        local n = 0
        for _, e in ipairs(data.entities or {}) do
            if e.type == 'pointarea' then
                n = n + 1
                if n == zi then
                    local c2 = e.props and e.props.corner or { col = e.col, row = e.row }
                    for r = math.min(e.row, c2.row), math.max(e.row, c2.row) do
                        for c = math.min(e.col, c2.col), math.max(e.col, c2.col) do
                            if level:getDef(c, r).collision ~= 'solid' then list[#list + 1] = { (c - 0.5) * T, (r - 0.5) * T } end
                        end
                    end
                end
            end
        end
        return list, 'zona ' .. zi
    end
    if GOALCOL then                                   -- (un tramo: llegar a esa columna)
        for r = 1, level.tileH do
            if not GOALROW or math.abs(r - GOALROW) <= 1 then list[#list + 1] = { (GOALCOL - 0.5) * T, (r - 0.5) * T } end
        end
        return list, 'columna ' .. GOALCOL
    end
    for r = 1, level.tileH do
        for c = 1, level.tileW do
            if level:getDef(c, r).trigger == GOAL then list[#list + 1] = { (c - 0.5) * T, (r - 0.5) * T } end
        end
    end
    local kind = GOAL == 'finish' and 'meta' or GOAL
    if #list > 0 or GOAL ~= 'finish' then return list, kind end
    if #list == 0 then
        kind = 'zona'
        for _, e in ipairs(data.entities or {}) do
            if e.type == 'pointarea' then
                local c2 = e.props and e.props.corner or { col = e.col, row = e.row }
                list[#list + 1] = { ((e.col + c2.col) / 2 - 0.5) * T, ((e.row + c2.row) / 2 - 0.5) * T }
            end
        end
    end
    return list, kind
end

-- Lo que EXPLORE=1 quiere alcanzar (enemigos, estrellas, vidas, puntos de control) y desde qué casillas cuenta como
-- alcanzado (2 filas arriba / abajo, 1 columna a cada lado): el informe y la PARADA TEMPRANA usan lo mismo
local function exploreTarget(t)
    return t:match('^gummy') or t:match('^crabby') or t == 'gloomy' or t == 'bomb' or t == 'star' or t == 'extralife'
        or t == 'checkpoint' or t == 'mortar'
end
local SOLVE_OB = {}                                  -- (caja de trabajo del jugador: sin una tabla nueva en cada comprobación)
local function solve(path)
    local data = json.decode(love.filesystem.read(path))
    data.bossZones = nil                        -- las arenas de jefe se ignoran (solo terreno)
    data.autoScroll = nil                       -- la cámara automática no cuenta: solo el terreno
    local level = Level.fromData(data)
    -- LAS CASILLAS NO CAMBIAN durante la búsqueda (2026-12-16): la física es la de verdad, y un cabezazo sin querer a un
    -- Activador (o a un bloque rompible) cambiaba el nivel PARA TODO el resto de la búsqueda (no es parte del estado:
    -- Bosque de los Interruptores cerraba su puerta al empezar y no se exploraba nada). Como el cliente online: lo que
    -- rompe o cambia, no lo hace. Los rompibles, con BREAK=1; los Activadores, con variantes del nivel (SWON=).
    -- (el hielo fino tampoco se agrieta: se queda como está. MUTATE=1 = como antes, todo cambia — y para todos —)
    if not os.getenv('MUTATE') then level.canBreak = false end
    -- BREAK=1: los bloques ROMPIBLES (ground pound) cuentan como ya rotos — el resolvedor no los rompe de forma fiable;
    -- así se comprueba un camino que pasa por ellos (p. ej. el túnel de templo_del_eco hasta su salida secreta)
    if os.getenv('BREAK') then
        for r = 1, level.tileH do
            for c = 1, level.tileW do
                if level:getDef(c, r).breakable then level:setTileRaw(c, r, 0) end
            end
        end
    end
    -- las puertas: cuerpos sólidos (cerradas) salvo las abiertas con DOORS
    local open, doors = {}, {}
    for id in (os.getenv('DOORS') or ''):gmatch('[^,]+') do open[id] = true end
    -- CINTAS TRANSPORTADORAS (2026-12-16, Fábrica de Morteros): instancias de verdad, cuerpos sólidos como las puertas;
    -- llevar al jugador lo hace su propia física (standBody.surfaceVx)
    for _, pl in ipairs(level.entities) do
        if pl.type == 'conveyor' then
            local c = Entities.create(pl)
            if c then c.levelRef = level; if c.updateCustom then c:updateCustom(0, level) end; doors[#doors + 1] = c end
        end
    end
    for _, pl in ipairs(level.entities) do
        if pl.type == 'door' then
            local d = Entities.create(pl)
            d:setOpen(open.all or open[tostring((pl.props or {}).id or 1)] or false)
            doors[#doors + 1] = d
        end
    end
    -- lo que va al compás (instancias de verdad; su estado sale del reloj)
    local ends = {}
    for c, r in (os.getenv('CRUSHERS') or ''):gmatch('(%d+),(%d+)') do ends[#ends + 1] = { tonumber(c), tonumber(r) } end
    for _, pl in ipairs(level.entities) do
        if pl.type == 'crusher' and os.getenv('CRUSHERS') ~= 'no' then
            local at = table.remove(ends, 1)
            doors[#doors + 1] = Entities.create({ type = 'crusher', col = at and at[1] or pl.col, row = at and at[2] or pl.row, props = pl.props })
        elseif pl.type == 'crackwall' and (pl.props or {}).breakBy == 'ram' and not os.getenv('RAM') then
            doors[#doors + 1] = Entities.create(pl)
        elseif pl.type == 'popblock' or pl.type == 'grate' or pl.type == 'launcher' or pl.type == 'corner' or pl.type == 'magnet' then      -- (el Imán, el Bloque esquina, el Bloque sorpresa sin nada fuera, la Reja, el Bloque lanzador sin disparar: solo estorban)
            doors[#doors + 1] = Entities.create(pl)
        end
    end
    local beatEnts, claps, springs = {}, {}, {}
    if level.beat then
        for _, pl in ipairs(level.entities) do
            local d = require('src/world/entities/base/EntityTypes').get(pl.type)
            if d and d.beat then
                local e = Entities.create(pl)
                e.levelRef = level
                beatEnts[#beatEnts + 1] = e; doors[#doors + 1] = e
                if pl.type == 'clapspikes' or pl.type == 'orbitstars' then claps[#claps + 1] = e end   -- (lo que daña al compás)
                if pl.type == 'beatspring' then springs[#springs + 1] = e end
            end
        end
        print(('al compás: %d cosas (%d placas de pinchos, %d trampolines)'):format(#beatEnts, #claps, #springs))
    end
    local CYCLE = level.beat and level.beat.period * 2 or 1
    local QK = level.beat and level.beat.period / 8 / 4 or 1          -- (cuartos de pulso)
    local function setTime(t)
        if not level.beat then return end
        level.beat.t = t
        level:updateSwitchBlocks()                   -- (como esté en ese momento; con el jugador dentro, espera)
        level.brokenQueue = nil
        level.solidBodies = Entities.solidBodies(doors)
        level.solidBodies = Entities.solidBodies(doors)                -- (2 veces: sin arrastre del salto de sitio)
    end
    local function tick()
        if not level.beat then return end
        BeatClock.update(level, DT, nil)
        for _, b in ipairs(level.switchBlocks or {}) do if b.pending then level:updateSwitchBlocks(); break end end
        level.brokenQueue = nil
        level.solidBodies = Entities.solidBodies(doors)
    end
    level.solidBodies = Entities.solidBodies(doors)
    if #doors > 0 then
        local o = {}
        for _, d in ipairs(doors) do if d.k then o[#o + 1] = ('#%s %s'):format(d.props.id or 1, d.k >= 1 and 'abierta' or 'cerrada') end end
        if #o > 0 then print('puertas: ' .. table.concat(o, ', ')) end
    end
    -- CORRIENTES DE BURBUJAS (2026-12-16, Playa de los Rebotes): instancias de verdad y su empuje (systems/Push, el mismo
    -- de la partida); sin ellas, una poza de la que solo se sale con la corriente parecía una trampa
    local bubbles = {}
    for _, pl in ipairs(level.entities) do
        if pl.type == 'bubbles_up' or pl.type == 'bubbles_down' then
            local e = Entities.create(pl)
            e:updateCustom(0, level)
            bubbles[#bubbles + 1] = e
        end
    end
    if #bubbles > 0 then
        level.pushers = require('src/world/systems/Push').collect(bubbles)
        print(('corrientes de burbujas: %d'):format(#bubbles))
    end
    local tramps = {}
    for _, e in ipairs(data.entities or {}) do
        local d = e.type:match('^trampoline_?(%a*)$')
        if d then
            local T = TILE_PX
            tramps[#tramps + 1] = { dir = d == '' and 'up' or d, cx = (e.col - 0.5) * T, cy = (e.row - 0.5) * T,
                power = (e.props and e.props.power) or 1.75 }
        end
    end
    VENTS = nil
    if os.getenv('VENTS') then
        VENTS = {}
        for _, v in ipairs(data.vents or {}) do
            VENTS[#VENTS + 1] = { x = (v.col - 0.5) * TILE_PX, y0 = ((data.surfaceRow or 1) - 1) * TILE_PX, y1 = v.row * TILE_PX }
        end
    end
    local sc, sr = data.playerStart[1], data.playerStart[2]
    local stS = START_OVERRIDE or os.getenv('START')       -- (STARTS: varias salidas en una pasada, love.load)
    if stS then sc, sr = stS:match('(%d+),(%d+)'); sc, sr = tonumber(sc), tonumber(sr) end
    local pa = PlayerAdventure:new((sc - 0.5) * TILE_PX, (sr - 0.5) * TILE_PX)
    level.players = { pa }
    local goals, kind = targets(level, data)
    local explore = os.getenv('EXPLORE')
    if #goals == 0 and not explore and not os.getenv('GOALDRY') then return false, 'sin meta ni zona', 0 end
    local function near(pa)
        -- GOALDRY=1 (run.sh watertraps): la meta es SALIR DEL AGUA — de pie en suelo seco —
        if os.getenv('GOALDRY') then
            if pa.onGround and not pa.inWater then return true end
            local ob = pa:getOuterBounds(SOLVE_OB)                 -- (una meta o una salida secreta también: acaban el nivel)
            return level:triggerInBox(ob.x, ob.y, ob.w, ob.h, 'finish') or level:triggerInBox(ob.x, ob.y, ob.w, ob.h, 'secret_exit')
        end
        if explore then return false end
        if GOAL ~= 'finish' then                        -- (la secreta: tocarla de verdad)
            local ob = pa:getOuterBounds(SOLVE_OB)
            return level:triggerInBox(ob.x, ob.y, ob.w, ob.h, GOAL)
        end
        for _, g in ipairs(goals) do
            if math.abs(pa.x - g[1]) < TILE_PX * 0.9 and math.abs(pa.y - g[2]) < TILE_PX * 1.6 then return true end
        end
    end
    local function key(pa, n)
        return table.concat({ level.beat and math.floor(((T0 + n * ACT_T) % CYCLE) / QK + 0.5) or 0, math.floor(pa.x / (explore and 24 or 14)), math.floor(pa.y / (explore and 24 or 14)), pa.onGround and 1 or 0,
            pa.jumpsLeft, math.floor(pa.vy / 260), math.floor(pa.vx / 120), pa.crouching and 1 or 0,
            math.floor((pa.drownTimer or 0) / 3),          -- (con más aire no es el mismo estado)
            -- (agua helada: con menos frío, o dentro del bloque de hielo, tampoco; si no, al congelarse se
            -- descartaban todos los estados de dentro del hielo por repetidos y no se salía de ahí)
            math.floor((pa.frostT or 0) / 2), math.floor((pa.iceT or 0) * 2),
            pa.gpPhase == 'windup' and 1 or (pa.gpPhase == 'fall' and 2 or 0), math.floor((pa.dropHoldT or 0) * 8), pa.dropping and 1 or 0 }, ',')
    end
    local s0 = P.packOwnState(pa)
    -- Heurística: distancia POR LOS HUECOS hasta la meta (BFS de casillas no
    -- sólidas desde ella), no en línea recta: en un laberinto la recta apunta a
    -- las paredes. HDIST=0 vuelve a la línea recta.
    local T = TILE_PX
    local dist = {}
    if not explore and os.getenv('HDIST') ~= '0' then
        local q, head = {}, 1
        for _, g in ipairs(goals) do
            local c, r = math.floor(g[1] / T) + 1, math.floor(g[2] / T) + 1
            local k = r * 4096 + c
            if not dist[k] then dist[k] = 0; q[#q + 1] = { c, r } end
        end
        while head <= #q do
            local c, r = q[head][1], q[head][2]; head = head + 1
            local d = dist[r * 4096 + c]
            for _, n in ipairs({ { c + 1, r }, { c - 1, r }, { c, r + 1 }, { c, r - 1 } }) do
                local nc, nr = n[1], n[2]
                if nc >= 1 and nr >= 1 and nc <= level.tileW and nr <= level.tileH and not dist[nr * 4096 + nc]
                   and level:getDef(nc, nr).collision ~= 'solid' then
                    dist[nr * 4096 + nc] = d + 1; q[#q + 1] = { nc, nr }
                end
            end
        end
    end
    local function h(x, y)
        if explore then return 0 end
        if os.getenv('GOALDRY') then return y end                -- (salir del agua: cuanto más arriba, mejor)
        local d = dist[(math.floor(y / T) + 1) * 4096 + math.floor(x / T) + 1]
        if d then return d * T end
        local m = 1e9
        for _, g in ipairs(goals) do m = math.min(m, math.abs(x - g[1]) * 0.5 + math.abs(y - g[2]) * (tonumber(os.getenv("HWY")) or 1.5)) end
        return m
    end
    -- montículo mínimo por prioridad
    local heap = {}
    local function push(item)
        heap[#heap + 1] = item
        local i = #heap
        while i > 1 do
            local p = math.floor(i / 2)
            if heap[p][3] <= heap[i][3] then break end
            heap[p], heap[i] = heap[i], heap[p]; i = p
        end
    end
    local function pop()
        local top = heap[1]
        local last = table.remove(heap)
        if #heap > 0 then
            heap[1] = last
            local i = 1
            while true do
                local l, r, m = i * 2, i * 2 + 1, i
                if l <= #heap and heap[l][3] < heap[m][3] then m = l end
                if r <= #heap and heap[r][3] < heap[m][3] then m = r end
                if m == i then break end
                heap[m], heap[i] = heap[i], heap[m]; i = m
            end
        end
        return top
    end
    setTime(T0)
    for _ = 1, 20 do tick(); pa:update(DT, level) end              -- (que se asiente; START sin suelo: cae)
    local seen = { [key(pa, 0)] = true }
    push({ s0, 0, h(pa.x, pa.y) })
    local bestInfo
    local visited, bestH, bestC, bestR = {}, nil, nil, nil
    -- EXPLORE: en cuanto se ha alcanzado TODO, para (antes seguía hasta gastar el presupuesto). `cellTargets`:
    -- casilla → objetivos que se dan por alcanzados desde ella
    local cellTargets, left = {}, 0
    if explore then
        -- (TCOL0 / TCOL1: solo hay que alcanzar los de esas columnas para PARAR — un tramo de `run.sh explore` —; el
        --  informe sigue contando todo lo alcanzado)
        local c0, c1 = tonumber(os.getenv('TCOL0')) or -1e9, tonumber(os.getenv('TCOL1')) or 1e9
        for i, e in ipairs(data.entities or {}) do
            if exploreTarget(e.type) and e.col >= c0 and e.col <= c1 then
                left = left + 1
                for dr = -2, 2 do for dc = -1, 1 do
                    local k = (e.row + dr) * 1000 + e.col + dc
                    cellTargets[k] = cellTargets[k] or {}
                    table.insert(cellTargets[k], i)
                end end
            end
        end
    end
    local reachedT, done = {}, false
    local best, maxN, pops = 0, tonumber(os.getenv('MAXN')) or 60000, 0
    local standing = {}
    local PROF = os.getenv('PROF') and { apply = 0, upd = 0, pack = 0, key = 0, other = 0 } or nil
    -- PROF=2: además, MUESTREO de dónde se va el tiempo (jit.profile, también sin JIT): las 25 funciones con más muestras
    local samples
    if os.getenv('PROF') == '2' and not PROFILED then
        PROFILED = true                              -- (una vez: el reintento andando no vuelve a muestrear)
        local prof = require 'jit.profile'
        samples = {}
        prof.start(os.getenv('PMODE') or 'fl', function(th, n)
            local k = prof.dumpstack(th, 'pl', 1)
            samples[k] = (samples[k] or 0) + n
        end)
    end
    local clock = love.timer.getTime
    local tStart = clock()
    while #heap > 0 and pops < maxN and not done do
        local node = pop(); pops = pops + 1
        for _, a in ipairs(ACTIONS) do
            local tq = PROF and clock()
            P.applyOwnState(node[1], pa)
            if PROF then PROF.apply = PROF.apply + clock() - tq end
            setTime(T0 + node[2] * ACT_T)
            pa.alive = true; pa.dying = false
            local hp0 = pa.hp
            local st = Input.state
            local ok = true
            for f = 1, K do
                st.left, st.right, st.crouch = a.d < 0, a.d > 0, a.c
                st.run = not WALK                        -- (0.5.190: corre siempre — lo mejor que puede el jugador —; WALK=1, andando)
                st.jump = a.j
                st.jump_pressed = a.j and f == 1
                st.crouch_pressed = a.c and f == 1
                local before = pa.y + pa:getOuterBounds(SOLVE_OB).h / 2
                if NODROWN then pa.drownTimer, pa.drownPhase, pa.drownAudT = 0, 'none', 0 end
                tick()
                local tu = PROF and clock()
                pa:update(DT, level)
                if PROF then PROF.upd = PROF.upd + clock() - tu end
                -- pinchos de palmas fuera / estrellas en órbita: muerto (en el juego, daño: el resolvedor no se deja dañar)
                if #claps > 0 then
                    local ob = pa:getOuterBounds(SOLVE_OB)
                    for _, e in ipairs(claps) do
                        for _, hb in ipairs(e:getHazardBoxes() or {}) do
                            if ob.x < hb.x + hb.w and ob.x + ob.w > hb.x and ob.y < hb.y + hb.h and ob.y + ob.h > hb.y then ok = false end
                        end
                    end
                    if not ok then break end
                end
                -- trampolines de compás: como el de arriba, con la fuerza del momento
                for _, e in ipairs(springs) do
                    local ob = pa:getOuterBounds(SOLVE_OB)
                    local bottom, px = ob.y + ob.h, ob.x + ob.w / 2
                    local T = TILE_PX
                    if pa.vy > 120 and math.abs(px - e.x) < T * 0.5 + ob.w / 2 - 6
                       and bottom >= e.y - T / 2 - 6 and before <= e.y - T / 2 + 10 and bottom <= e.y + T / 2 then
                        local _, vy = e:launchVelocity()
                        pa.y = pa.y - (bottom - (e.y - T / 2)); pa:launch(0, vy, 2)
                    end
                end
                -- VENTS=1: las BURBUJAS de aire de los respiraderos, aproximadas — la columna de cada vent, de él hasta
                -- la superficie (`surfaceRow`), devuelve el aire al tocarla (en el juego suben a ratos)
                if VENTS then
                    local ob = pa:getOuterBounds(SOLVE_OB)
                    for _, v in ipairs(VENTS) do
                        if ob.x < v.x + 24 and ob.x + ob.w > v.x - 24 and ob.y < v.y1 and ob.y + ob.h > v.y0 then
                            pa.drownTimer, pa.drownPhase, pa.drownAudT, pa.drownChime = 0, 'none', 0, 0
                        end
                    end
                end
                -- trampolines (emulación: solo terreno + lanzamiento)
                for _, t in ipairs(tramps) do
                    local ob = pa:getOuterBounds(SOLVE_OB)
                    local T = TILE_PX
                    local bottom = ob.y + ob.h
                    local px = ob.x + ob.w / 2
                    if t.dir == 'up' then
                        if pa.vy > 120 and math.abs(px - t.cx) < T * 0.5 + ob.w / 2 - 6
                           and bottom >= t.cy - T / 2 - 6 and before <= t.cy - T / 2 + 10 and bottom <= t.cy + T / 2 then
                            pa.y = pa.y - (bottom - (t.cy - T / 2)); pa:launch(0, -math.abs(ADV_JUMP_VEL) * t.power, 2)   -- (2: recarga los saltos, como en el juego)
                        end
                    else
                        local Pw = math.abs(ADV_JUMP_VEL) * t.power
                        local inY = ob.y < t.cy + T / 2 - 8 and ob.y + ob.h > t.cy - T / 2 + 8
                        if t.dir == 'right' and inY and ob.x <= t.cx + T / 2 and ob.x >= t.cx + T / 2 - 14 and a.d < 0 then
                            pa:launch(Pw * 0.85, -380, 2)
                        elseif t.dir == 'left' and inY and ob.x + ob.w >= t.cx - T / 2 and ob.x + ob.w <= t.cx - T / 2 + 14 and a.d > 0 then
                            pa:launch(-Pw * 0.85, -380, 2)
                        elseif t.dir == 'down' then
                        end
                    end
                end
                if pa.dying or not pa.alive or pa.drownPhase == 'dead' then ok = false; break end
                if NOHURT and hp0 and (pa.hp or hp0) < hp0 then ok = false; break end
                if GOAL ~= 'finish' then                    -- (la meta normal acaba el nivel: por ahí no se llega a la otra)
                    local ob = pa:getOuterBounds(SOLVE_OB)
                    if level:triggerInBox(ob.x, ob.y, ob.w, ob.h, 'finish') then ok = false; break end
                end
            end
            if ok then
                if pa.x > best then best = pa.x end
                local hh = h(pa.x, pa.y); if hh < (bestH or 1e9) then bestH = hh; bestC, bestR = math.floor(pa.x / TILE_PX) + 1, math.floor(pa.y / TILE_PX) + 1; bestInfo = ('x=%.0f y=%.0f vx=%.0f vy=%.0f gnd=%s water=%s jl=%s'):format(pa.x, pa.y, pa.vx, pa.vy, tostring(pa.onGround), tostring(pa.inWater), tostring(pa.jumpsLeft)) end
                if near(pa) then return true, kind, node[2] + 1 end
                local vk = (math.floor(pa.y / TILE_PX) + 1) * 1000 + math.floor(pa.x / TILE_PX) + 1
                if pa.onGround then standing[vk] = true end            -- (DUMP: donde se queda de pie — los pozos —)
                if not visited[vk] then
                    visited[vk] = true
                    for _, i in ipairs(cellTargets[vk] or {}) do
                        if not reachedT[i] then reachedT[i] = true; left = left - 1 end
                    end
                    if explore and left <= 0 and not os.getenv('NOSTOP') then done = true end
                end
                local tk = PROF and clock()
                local k = key(pa, node[2] + 1)
                if PROF then PROF.key = PROF.key + clock() - tk end
                if not seen[k] then
                    seen[k] = true
                    local tp = PROF and clock()
                    local st2 = P.packOwnState(pa)
                    if PROF then PROF.pack = PROF.pack + clock() - tp end
                    push({ st2, node[2] + 1, h(pa.x, pa.y) + (node[2] + 1) * GW })
                end
            end
        end
    end
    if samples then
        require('jit.profile').stop()
        local list, all = {}, 0
        for k, n in pairs(samples) do list[#list + 1] = { k, n }; all = all + n end
        table.sort(list, function(x, y) return x[2] > y[2] end)
        for i = 1, math.min(25, #list) do print(('  %5.1f %%  %s'):format(100 * list[i][2] / all, list[i][1])) end
    end
    if PROF then
        local tot = clock() - tStart
        print(('PROF %d nodos en %.1f s: update %.1f s · applyOwnState %.1f s · packOwnState %.1f s · clave %.1f s · resto %.1f s'):format(
            pops, tot, PROF.upd, PROF.apply, PROF.pack, PROF.key, tot - PROF.upd - PROF.apply - PROF.pack - PROF.key))
    end
    if os.getenv('DUMP') then
        for r = 1, level.tileH do
            local line = {}
            for c = 1, level.tileW do
                local d = level:getDef(c, r)
                line[#line + 1] = standing[r * 1000 + c] and 's' or visited[r * 1000 + c] and 'o' or (d.collision == 'solid' and '#' or (level:isWaterAt((c - 0.5) * TILE_PX, (r - 0.5) * TILE_PX) and '~' or '.'))
            end
            print(table.concat(line))
        end
    end
    if explore then
        local miss, total = {}, 0
        for _, e in ipairs(data.entities or {}) do
            local d = e.type
            if exploreTarget(d) then
                total = total + 1
                local ok = false
                for dr = -2, 2 do for dc = -1, 1 do
                    if visited[(e.row + dr) * 1000 + e.col + dc] then ok = true end
                end end
                if not ok then miss[#miss + 1] = ('%s(%d,%d)'):format(d, e.col, e.row) end
            end
        end
        print(('EXPLORE %s: %d/%d entidades alcanzables; %d estados. Fuera de alcance: %s'):format(path, total - #miss, total, pops, table.concat(miss, ' ')))
        return #miss == 0, 'explorar', 0
    end
    return false, kind, ('mas cerca en (%s,%s) [%s]'):format(bestC, bestR, bestInfo), pops
end

function love.load(arg)
    local files = {}
    for i = 1, #arg do if arg[i]:match('%.json$') then files[#files + 1] = arg[i] end end
    -- STARTS=c,r;c,r;…: ¿se llega a la meta (GOALCOL…) desde CADA una de esas casillas? (los pozos sin salida: la Mente del
    -- Espejo, tools/levelgen/mente_espejo.py --check). Una línea por salida: TRAMPA c,r o SALE c,r
    if os.getenv('STARTS') then
        local bad = 0
        for _, f in ipairs(files) do
            for st in os.getenv('STARTS'):gmatch('[^;]+') do
                START_OVERRIDE = st
                local ok = solve(f)
                if not ok then WALK = true; ok = solve(f); WALK = false end
                print((ok and 'SALE   ' or 'TRAMPA ') .. st)
                if not ok then bad = bad + 1 end
            end
        end
        START_OVERRIDE = nil
        love.event.quit(bad > 0 and 1 or 0)
        return
    end
    local bad = 0
    for _, f in ipairs(files) do
        local t0 = love.timer.getTime()
        local ok, kind, n, q = solve(f)
        -- (siempre corriendo no sabe ir despacio: si no llega, se prueba andando — cala_resaca —; con WALK=1, solo andando)
        local walkOnly = WALK
        if not ok and not walkOnly then
            WALK = true
            local ok2, kind2, n2, q2 = solve(f)
            WALK = false
            if ok2 then ok, kind, n, q = ok2, kind2 .. ' (andando)', n2, q2 end
        end
        if ok then print(('OK    %-40s → %s en %d acciones (%.1fs)'):format(f, kind, n, love.timer.getTime() - t0))
        else bad = bad + 1; print(('FALLA %-40s → %s; columna más lejana %s, %s estados'):format(f, kind, tostring(n), tostring(q))) end
    end
    if os.getenv('EXPECT') == 'no' then
        bad = #files - bad                               -- (los que SÍ llegan son los malos)
        print(bad == 0 and 'TODO OK (no se llega, como se esperaba)' or 'HAY FALLOS: se llega y no se debería')
    end
    love.event.quit(bad > 0 and 1 or 0)
end
