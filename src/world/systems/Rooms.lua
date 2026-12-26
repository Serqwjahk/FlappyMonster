-- src/world/systems/Rooms.lua
-- SALAS DE PUZLE (el usuario, 2026-12-24; docs/design/puzzle-rooms.md § 4): rectángulos del nivel (en casillas) que se
-- pueden REINICIAR por separado: sus casillas y sus objetos vuelven a estar como al empezar, y las demás salas no cambian.
--   * Al entrar en una, su entrada (`entry`) pasa a ser donde se reaparece, y la sala entera está despierta (Sim).
--   * SOLO SE AVANZA (el usuario, 2026-12-24: «al pasar a la siguiente, la anterior se cierra para siempre»): con todos los
--     jugadores dentro del todo de otra sala, la de antes se cierra con rejas (Door:shutForever) en cada paso de su borde.
--   * El reinicio vuelve a CREAR cada objeto desde su colocación (Entities.create), en vez de arreglar el que hay: así no
--     queda nada de antes (rutas, esperas, lo que llevaba encima).
--   * Lo que ya se cogió (estrellas, vidas) sigue cogido, y un enemigo ya vencido vuelve marcado (`counted`): no vuelve a
--     dar puntos.
--   * Una CAJA no sale de su sala (el usuario, 2026-12-24: con la de una se sujetaban las placas de las siguientes): al pasar
--     el borde, en las manos, lanzada o empujada, se rompe y vuelve a su sitio, como fuera del nivel (gancho `onLeaveRoom`).
--   * Lo que un objeto dejó puesto en el NIVEL (el eco de la Campana) lo quita él antes de que lo cambien: `onRoomReset`.
--   * Y puede volver a como estaba en OTRO momento (`photo`, `rewind`): el ensayo de la Campana del Eco (types/mechanisms/echobell).
--   * Los jefes no se tocan: son de su zona (BossZones), y con la pelea en marcha no se reinicia nada (Rooms.locked).
-- Datos y reglas, sin dibujo ni sonido. El reinicio solo lo pide un jugador (AdventureState): estos niveles no van online.
-- En el JSON del nivel:  "rooms": [ { "id":1, "col":2, "row":2, "w":20, "h":11, "entry":[3,11] } ]
local Rooms = {}

Rooms.DEFAULT_W, Rooms.DEFAULT_H = 20, 11            -- (una pantalla)

local function int(v, d) v = tonumber(v); return v and math.floor(v) or d end

-- ── Datos ───────────────────────────────────────────────────────────────────────
function Rooms.normalize(raw, i)
    if type(raw) ~= 'table' then return nil end
    local en = type(raw.entry) == 'table' and int(raw.entry[1]) and int(raw.entry[2]) and { int(raw.entry[1]), int(raw.entry[2]) } or nil
    return { id = math.max(1, int(raw.id, i or 1)), col = math.max(1, int(raw.col, 1)), row = math.max(1, int(raw.row, 1)),
             w = math.max(3, int(raw.w, Rooms.DEFAULT_W)), h = math.max(3, int(raw.h, Rooms.DEFAULT_H)), entry = en }
end

function Rooms.serialize(rm)
    return { id = rm.id, col = rm.col, row = rm.row, w = rm.w, h = rm.h, entry = rm.entry and { rm.entry[1], rm.entry[2] } or nil }
end

function Rooms.containsCell(rm, c, r) return c >= rm.col and c < rm.col + rm.w and r >= rm.row and r < rm.row + rm.h end

-- ¿Se puede estar de pie en la casilla? (libre, con sitio para la cabeza y algo firme debajo). `at(c, r)` → definición
function Rooms.standable(at, c, r)
    local here, head, below = at(c, r), at(c, r - 1), at(c, r + 1)
    return here.collision ~= 'solid' and head.collision ~= 'solid' and not (here.mat and here.mat.contact)
           and (below.collision == 'solid' or below.collision == 'oneway') and not (below.mat and below.mat.contact)
end

-- La primera casilla firme desde la izquierda (y, en su columna, la más baja)
function Rooms.defaultEntry(rm, at)
    for c = rm.col, rm.col + rm.w - 1 do
        for r = rm.row + rm.h - 1, rm.row, -1 do
            if Rooms.standable(at, c, r) then return { c, r } end
        end
    end
    return { rm.col, rm.row + rm.h - 1 }
end

function Rooms.build(list, level)
    local out = {}
    local function at(c, r) return level:getDef(c, r) end
    for i, raw in ipairs(list or {}) do
        local rm = Rooms.normalize(raw, i)
        if rm then
            rm.entry = rm.entry or Rooms.defaultEntry(rm, at)
            rm.beaten = {}                                       -- (enemigos ya vencidos: índice de colocación → true)
            rm.stars = {}                                        -- (estrellas del Botón temporizador ya cogidas: casilla → true)
            out[#out + 1] = rm
        end
    end
    return out
end

-- ── Quién está dónde ────────────────────────────────────────────────────────────
function Rooms.atCell(level, c, r)
    for _, rm in ipairs(level.rooms or {}) do if Rooms.containsCell(rm, c, r) then return rm end end
    return nil
end
function Rooms.holds(rm, x, y) return Rooms.containsCell(rm, math.floor(x / TILE_PX) + 1, math.floor(y / TILE_PX) + 1) end
function Rooms.at(level, x, y) return Rooms.atCell(level, math.floor(x / TILE_PX) + 1, math.floor(y / TILE_PX) + 1) end
-- La sala a la que PERTENECE un objeto: la de donde se colocó
function Rooms.of(level, e) return e.col and e.row and Rooms.atCell(level, e.col, e.row) or nil end

-- Dónde aparece un jugador en su entrada: el centro de la casilla, con los pies en el suelo
function Rooms.entryPx(rm)
    local b = require('src/player/PlayerAdventure').outerBoxAt(0, 0)
    return (rm.entry[1] - 0.5) * TILE_PX, rm.entry[2] * TILE_PX - (b.y + b.h)
end

-- ¿Es la primera vez que se coge la estrella del Botón temporizador de este punto? (fuera de una sala, siempre)
function Rooms.firstStar(level, x, y)
    local rm = Rooms.at(level, x, y)
    if not rm then return true end
    local k = (math.floor(y / TILE_PX) + 1) * 65536 + math.floor(x / TILE_PX) + 1
    if rm.stars[k] then return false end
    rm.stars[k] = true
    return true
end

-- ── Cómo estaba al empezar ──────────────────────────────────────────────────────
function Rooms.capture(level, entities)
    level.roomsReady = true
    for _, rm in ipairs(level.rooms) do
        rm.tiles, rm.objects = {}, {}
        for r = math.max(1, rm.row), math.min(level.tileH, rm.row + rm.h - 1) do
            for c = math.max(1, rm.col), math.min(level.tileW, rm.col + rm.w - 1) do
                rm.tiles[#rm.tiles + 1] = { c, r, level:getRaw(c, r) }
            end
        end
    end
    for _, e in ipairs(entities) do
        e.room = Rooms.of(level, e)
        local pl = e.placeIdx and level.entities[e.placeIdx]
        if e.room and pl then table.insert(e.room.objects, { placeIdx = e.placeIdx, placement = pl }) end
    end
end

-- ── Cerrar la que se deja atrás ─────────────────────────────────────────────────
-- ¿Es una casilla que nunca dejará pasar? (piedra: ni se rompe, ni se derrite, ni va y viene)
local function firm(level, c, r)
    if c < 1 or r < 1 or c > level.tileW or r > level.tileH then return true end
    local d = level:getDef(c, r)
    return d.collision == 'solid' and not (d.breakable or d.switchBlock or d.hidden or d.fake or d.thinIce)
end

-- Una reja sobre las casillas (c0..c1, r0..r1), una tira de una casilla de grueso
local function gate(level, rm, entities, c0, r0, c1, r1)
    for r = r0, r1 do for c = c0, c1 do
        if level:getDef(c, r).collision == 'solid' then level:setTileRaw(c, r, 0) end    -- (lo rompible: la reja lo cambia)
        rm.gates[#rm.gates + 1] = { c, r }
    end end
    local e = require('src/world/entities/Entities').create({ type = 'door', col = c0, row = r1,
        props = { width = c1 - c0 + 1, height = r1 - r0 + 1, source = 'boss', zone = -1 } })
    e.levelRef, e.room = level, rm
    e:setOpen(true)
    e:shutForever()
    entities[#entities + 1] = e
end

function Rooms.close(level, rm, entities)
    if rm.closed then return end
    rm.closed, rm.gates = true, {}
    -- (una puerta suya que ya está en el paso: se cierra ella)
    local function door(c, r)
        for _, e in ipairs(entities) do
            if e.shutForever and e.alive and c >= e.c0 and c <= e.c1 and r >= e.r0 and r <= e.r1 then return e end
        end
    end
    -- (el paso por el que se entró ya tiene la reja de la anterior: no lleva otra)
    local barred = {}
    for _, o in ipairs(level.rooms) do for _, g in ipairs(o.gates or {}) do barred[g[2] * 65536 + g[1]] = true end end
    local c0, r0, c1, r1 = rm.col, rm.row, rm.col + rm.w - 1, rm.row + rm.h - 1
    -- cada lado: sus casillas en orden y hacia dónde está lo de fuera; las seguidas, una sola reja
    local function side(n, at, dc, dr)
        local from
        for i = 1, n + 1 do
            local c, r = at(i)
            local open = i <= n and not barred[(r + dr) * 65536 + c + dc] and not firm(level, c, r) and not firm(level, c + dc, r + dr)
            local own = open and door(c, r)
            if own then own:shutForever(); rm.gates[#rm.gates + 1] = { c, r }; open = false end
            if open then from = from or i
            elseif from then
                local ca, ra = at(from)
                local cb, rb = at(i - 1)
                gate(level, rm, entities, ca, ra, cb, rb)
                from = nil
            end
        end
    end
    side(rm.h, function(i) return c0, r0 + i - 1 end, -1, 0)
    side(rm.h, function(i) return c1, r0 + i - 1 end, 1, 0)
    side(rm.w, function(i) return c0 + i - 1, r0 end, 0, -1)
    side(rm.w, function(i) return c0 + i - 1, r1 end, 0, 1)
end

-- ¿Está la caja entera del jugador dentro de la sala?
local PB = {}
local function wholeIn(rm, pa)
    local b, T = pa:getOuterBounds(PB), TILE_PX
    return b.x >= (rm.col - 1) * T - 1 and b.x + b.w <= (rm.col + rm.w - 1) * T + 1       -- (de pie justo en su borde: dentro)
       and b.y >= (rm.row - 1) * T - 1 and b.y + b.h <= (rm.row + rm.h - 1) * T + 1
end

-- `level.roomNow` = la última sala en la que todos estuvieron dentro del todo (asomarse a otra y volver no cierra nada)
local function advance(level, players, entities)
    local rm
    for _, pa in ipairs(players) do
        if not pa.dying and pa.alive ~= false then
            if not pa.room or (rm and pa.room ~= rm) or not wholeIn(pa.room, pa) then return end
            rm = pa.room
        end
    end
    if not rm or rm == level.roomNow then return end
    local last = level.roomNow
    level.roomNow = rm
    if last then Rooms.close(level, last, entities) end
end

-- Cada paso (Sim.step): en qué sala está cada jugador; al entrar en una, reaparece en su entrada
function Rooms.step(level, players, entities, onEnter)
    if not level.rooms or #level.rooms == 0 then return end
    if not level.roomsReady then Rooms.capture(level, entities) end
    for _, pa in ipairs(players) do
        if not pa.dying and pa.alive ~= false then
            local rm = Rooms.at(level, pa.x, pa.y)
            if rm ~= pa.room then
                pa.room = rm
                if rm then
                    pa.spawnX, pa.spawnY = Rooms.entryPx(rm)
                    if onEnter then onEnter(pa, rm) end
                end
            end
        end
    end
    for _, e in ipairs(entities) do
        if e.onLeaveRoom and e.room and e.alive and not Rooms.holds(e.room, e.x, e.y) then e:onLeaveRoom(level) end
    end
    advance(level, players, entities)
end

-- ── El reinicio ─────────────────────────────────────────────────────────────────
-- ¿Hay una pelea de jefe en marcha? (la sala no se reinicia hasta que acabe: ni el botón ni la pausa)
function Rooms.locked(level)
    for _, z in ipairs(level.bossZones or {}) do
        if z.state == 'intro' or require('src/world/systems/BossZones').wallsUp(z) then return true end
    end
    return false
end

local ICE = { 'iceWear', 'iceRegrow', 'iceMelt', 'iceHeadAt', 'iceBrokeAt', 'tileAnim', 'hiddenVis' }
local DEAD = { dead = true, dead_fling = true, dead_burst = true }

local function restoreTiles(level, rm)
    -- (el Botón temporizador es del nivel entero: acaba, y sus estrellas vuelven a ser bloques)
    require('src/world/systems/TimerSwitch').update(level, math.huge)
    for _, t in ipairs(rm.tiles) do
        local c, r, raw = t[1], t[2], t[3]
        if level:getRaw(c, r) ~= raw then level:setTileRaw(c, r, raw) end
        local k = r * 65536 + c
        for _, name in ipairs(ICE) do if level[name] then level[name][k] = nil end end
    end
    level:updateSwitchBlocks(true)                           -- (los bloques ON/OFF y Beep, según su Activador y su reloj)
end

-- (lo que el objeto que se va dejó puesto en el nivel: lo quita él)
local function forget(level, e) if e and e.onRoomReset then e:onRoomReset(level) end end

-- Los objetos: `old` = los que había, por índice de colocación
local function restoreObjects(level, rm, entities, prepare)
    local Entities = require 'src/world/entities/Entities'
    local Sim = require 'src/world/systems/Sim'
    -- (lo nacido durante la partida — proyectiles, trozos — que está dentro, fuera)
    for i = #entities, 1, -1 do
        local e = entities[i]
        if not e.placeIdx and Rooms.at(level, e.x or 0, e.y or 0) == rm then forget(level, e); table.remove(entities, i) end
    end
    local at = {}
    for i, e in ipairs(entities) do if e.placeIdx then at[e.placeIdx] = i end end
    local missing = {}
    for _, o in ipairs(rm.objects) do
        local i = at[o.placeIdx]
        local old = i and entities[i]
        local def = require('src/world/entities/base/EntityTypes').byName[o.placement.type] or {}
        local own = not o.placement.reserve
        local gone = not old or DEAD[old.state] == true or (not old.alive and not old.buried)
        if own and gone and def.category == 'Enemigos' then rm.beaten[o.placeIdx] = true end
        if not (def.boss or def.checkpoint or (own and def.pickup and gone)) then
            forget(level, old)
            local e = Entities.create(o.placement)
            e.placeIdx, e.room = o.placeIdx, rm
            if e.wantsLevel then e.levelRef = level end
            if rm.beaten[o.placeIdx] then e.counted = true end
            if prepare then prepare(e, o.placeIdx) end
            Sim.buryOne(level, e)
            if i then entities[i] = e else missing[#missing + 1] = e end
        end
    end
    for _, e in ipairs(missing) do                           -- (los que ya se habían quitado: a su altura de la lista)
        local pos = #entities + 1
        for i, o in ipairs(entities) do if o.placeIdx and o.placeIdx > e.placeIdx then pos = i; break end end
        table.insert(entities, pos, e)
    end
end

-- El jugador, quieto en (x, y), sin nada de lo que estaba haciendo
function Rooms.still(pa, x, y)
    pa.x, pa.y, pa.vx, pa.vy = x, y, 0, 0
    pa.onGround, pa.jumpsLeft, pa.crouching, pa.dropping = false, 2, false, false
    pa.standBody, pa.rideBody, pa.bodyHit, pa.crushBy, pa.sepDir, pa.trampOwed = nil, nil, nil, nil, nil, nil
    pa.gpPhase, pa.gpT, pa.gpLanded, pa.ctrlLockT, pa.stunT, pa.jumpBufT = nil, 0, false, 0, 0, 0
    pa.iceT, pa.frostT, pa.squashT, pa.gulped, pa.gulpBy, pa.gulpMash = 0, 0, 0, false, nil, 0     -- (lo que lo tenía atrapado ya no está)
end
local function restorePlayer(pa, rm)
    pa.spawnX, pa.spawnY = Rooms.entryPx(rm)
    Rooms.still(pa, pa.spawnX, pa.spawnY)
end

-- (las listas guardadas del nivel hablaban de los de antes)
local function relist(level, entities)
    level._having = nil
    require('src/world/entities/base/Entity').newStep(entities)
end

-- Deja la sala como al empezar el nivel. `opts.prepare(e, placeIdx)`: las marcas de quien lleva la partida
function Rooms.reset(level, rm, entities, players, opts)
    if not (rm and rm.tiles) then return false end
    local Carry = require 'src/world/systems/Carry'
    for _, pa in ipairs(players or {}) do
        if pa.carrying and pa.carrying.room == rm then Carry.drop(pa.carrying) end
    end
    restoreTiles(level, rm)
    restoreObjects(level, rm, entities, opts and opts.prepare)
    relist(level, entities)
    for _, pa in ipairs(players or {}) do if pa.room == rm then restorePlayer(pa, rm) end end
    require('src/world/systems/Sim').bodies(level, entities)
    return true
end

-- ── LA FOTO ─────────────────────────────────────────────────────────────────────
-- La sala tal como está AHORA, con todo a medias (docs/design/puzzle-rooms-caves.md), y volver a ella: los mismos objetos, con lo que
-- valía cada uno de sus campos. Las dos cambian o miran la lista de objetos: solo al acabar el paso (`later`)
function Rooms.later(level, fn) level.stepEnd = level.stepEnd or {}; table.insert(level.stepEnd, fn) end
function Rooms.finish(level, entities)                       -- (Sim.step, lo último)
    local list = level.stepEnd
    if not list then return end
    level.stepEnd = nil
    for _, fn in ipairs(list) do fn(entities) end
end

local STATIC = { def = true, props = true, room = true, levelRef = true, level = true }
local KEPT   = { 'counted', 'taken', 'freed', 'rescuedNow' }       -- (lo conseguido en el ensayo no se consigue otra vez)
local function copy(t) local o = {}; for k, v in pairs(t) do o[k] = v end return o end
local function put(t, was)
    for k in pairs(t) do if was[k] == nil then t[k] = nil end end
    for k, v in pairs(was) do t[k] = v end
end

-- `except`: quien la hace (la campana), que no vuelve
function Rooms.photo(level, rm, entities, except)
    local ph = { tiles = {}, ice = {}, sources = {}, objects = {}, players = {} }
    local star = {}                                          -- (el Botón temporizador acabará al volver: sus estrellas, como los bloques que son)
    for _, c in ipairs(level.timerSw and level.timerSw.cells or {}) do
        if level:getDef(c[1], c[2]).timerStar then star[c[2] * 65536 + c[1]] = c[3] end
    end
    for _, t in ipairs(rm.tiles) do
        local k = t[2] * 65536 + t[1]
        ph.tiles[#ph.tiles + 1] = { t[1], t[2], star[k] or level:getRaw(t[1], t[2]) }
        for _, name in ipairs(ICE) do
            local v = level[name] and level[name][k]
            if v ~= nil then ph.ice[name] = ph.ice[name] or {}; ph.ice[name][k] = v end
        end
        if level.sources then ph.sources[k] = level.sources[k] end
    end
    for i, e in ipairs(entities) do
        local mine = e.room == rm or not e.room and Rooms.at(level, e.x or 0, e.y or 0) == rm
        if mine and e ~= except and not (e.def and (e.def.boss or e.def.checkpoint)) then
            -- (también lo que guarda en tablas suyas — a quién ha dado ya, por qué esquinas ha pasado —; otro objeto lleva metatabla)
            local own = {}
            for k, v in pairs(e) do if type(v) == 'table' and not STATIC[k] and not getmetatable(v) then own[v] = copy(v) end end
            ph.objects[#ph.objects + 1] = { e = e, i = i, was = copy(e), own = own }
        end
    end
    for _, pa in ipairs(level.players or {}) do
        ph.players[pa] = { hp = pa.hp, held = pa.carrying and pa.carrying.room == rm and pa.carrying or nil }
    end
    return ph
end

function Rooms.rewind(level, rm, entities, ph)
    require('src/world/systems/TimerSwitch').update(level, math.huge)
    for _, t in ipairs(ph.tiles) do
        local k = t[2] * 65536 + t[1]
        if level:getRaw(t[1], t[2]) ~= t[3] then level:setTileRaw(t[1], t[2], t[3]) end
        for _, name in ipairs(ICE) do
            local v = ph.ice[name] and ph.ice[name][k]
            if level[name] or v ~= nil then level[name] = level[name] or {}; level[name][k] = v end
        end
        if level.sources then level.sources[k] = ph.sources[k] end
    end
    local known, here = {}, {}
    for _, o in ipairs(ph.objects) do known[o.e] = true end
    for i = #entities, 1, -1 do                              -- (lo nacido desde entonces, fuera)
        local e = entities[i]
        if not known[e] and not e.placeIdx and Rooms.at(level, e.x or 0, e.y or 0) == rm then table.remove(entities, i) else here[e] = true end
    end
    for _, o in ipairs(ph.objects) do
        local e, def = o.e, o.e.def or {}
        local gone = not here[e] or not e.alive or DEAD[e.state] == true
        if not (def.pickup and gone) then
            if gone and def.category == 'Enemigos' and o.was.alive then e.counted = true; if e.placeIdx then rm.beaten[e.placeIdx] = true end end
            local kept = {}
            for _, k in ipairs(KEPT) do kept[k] = e[k] end
            put(e, o.was)
            for t, was in pairs(o.own) do put(t, was) end
            for k, v in pairs(kept) do e[k] = v end
            if not here[e] then table.insert(entities, math.min(o.i, #entities + 1), e) end
        end
    end
    for _, pa in ipairs(level.players or {}) do
        local was = ph.players[pa]
        if was then
            if pa.carrying and (pa.carrying.room == rm or not here[pa.carrying]) then pa.carrying = nil end
            if was.held then
                pa.carrying = was.held
                if pa.dying or pa.alive == false then require('src/world/systems/Carry').drop(was.held) end
            end
            if not pa.dying and pa.alive ~= false then pa.hp = math.max(pa.hp or 0, was.hp or 0) end
        end
    end
    level:updateSwitchBlocks(true)
    relist(level, entities)
    require('src/world/systems/Sim').bodies(level, entities)
end

return Rooms
