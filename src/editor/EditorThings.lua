-- src/editor/EditorThings.lua
-- PARTE de src/editor/Editor.lua: las COSAS del nivel. Para el usuario todo lo que hay en el mapa es lo mismo: algo que
-- se elige, se mueve, se copia y se borra. El archivo del nivel lo guarda en sitios distintos (tiles, entities, foliage,
-- vents, subtiles…); aquí está la única traducción, y las herramientas no saben de sitios.
--
-- Una cosa ("item") = { kind, … }:
--   entity / deco / vent / mini   { kind, ref }
--   zone / room   (las ÁREAS: Things.AREAS)   { kind, ref = la tabla del modelo }
--   spawn                                { kind }                      (el punto de inicio)
--   block / water                        { kind, c, r }                (capas de la casilla: Model:cell)
--   spike                                { kind, c, r, sub }
-- `block` en el plano de fondo lleva plane = 'bg'.
--
-- Añadir una clase de cosa = una entrada en KINDS (qué hay en un punto, dónde está, cómo se quita y se llama) y, si se
-- mueve de forma propia, su caso en EditorSelection.lua.
local DT = require('src/world/decorations/Decorations').types
local BossZones, Rooms = require 'src/world/systems/BossZones', require 'src/world/systems/Rooms'

return function(E, P)
local TT, ET, T = P.TT, P.ET, P.T

local Things = {}

-- De arriba abajo: lo que se coge primero al hacer clic
Things.ORDER = { 'spawn', 'entity', 'vent', 'deco', 'spike', 'mini', 'block', 'water', 'zone', 'room' }
-- Los tres grupos del filtro «Actúa sobre»
Things.GROUP = { block = 'terrain', water = 'terrain', spike = 'terrain', mini = 'terrain',
                 entity = 'objects', vent = 'objects', spawn = 'objects', zone = 'objects', room = 'objects', deco = 'deco' }
Things.GROUPS = { { 'terrain', 'Bloques' }, { 'objects', 'Objetos' }, { 'deco', 'Decor.' } }

-- Las ÁREAS: rectángulos de casillas que se crean arrastrando (un clic = una pantalla) y se estiran por su esquina
Things.AREAS = {
    zone = { add = 'addZone', byId = 'zoneById', w = BossZones.DEFAULT_W, h = BossZones.DEFAULT_H, minW = 4, minH = 3, col = { 1, 0.3, 0.3 },
             label = 'Zona de jefe', done = 'Zona de jefe #%d creada. Coloca un jefe dentro.', keep = 'Una zona de jefe se borra seleccionándola (V) y con Supr',
             hint = 'Arrastrar: crear una zona de jefe (clic = una pantalla)' },
    room = { add = 'addRoom', byId = 'roomById', w = Rooms.DEFAULT_W, h = Rooms.DEFAULT_H, minW = 3, minH = 3, col = { 0.35, 0.65, 1 },
             label = 'Sala de puzle', done = 'Sala de puzle #%d creada. Ponle un Botón de reinicio y arrastra su entrada.', keep = 'Una sala de puzle se borra seleccionándola (V) y con Supr',
             hint = 'Arrastrar: crear una sala de puzle (clic = una pantalla)' },
}

local function removeRef(list, ref)
    for i, o in ipairs(list) do if o == ref then table.remove(list, i); return true end end
    return false
end

local K = {}
Things.KINDS = K

K.spawn = {
    at = function(m, c, r) if m.playerStart[1] == c and m.playerStart[2] == r then return { kind = 'spawn' } end end,
    pos = function(m) return m.playerStart[1], m.playerStart[2] end,
    remove = function() return false end,                 -- (siempre hay uno: solo se mueve)
    label = function() return 'Inicio del jugador' end,
}
K.entity = {
    list = 'entities',
    -- (primero la que está en esa casilla; si no, la que SE VE ahí: un jefe se coge por cualquier parte del cuerpo)
    at = function(m, c, r, sub, wx, wy)
        local e = m:entityAt(c, r, sub)
        if e then return { kind = 'entity', ref = e } end
        if E.levelDirty or not wx then return end
        local t = T()
        for i = #m.entities, 1, -1 do
            local inst = E.instances and E.instances[i]
            local ok, b = pcall(function() return inst and inst:getOuterBounds() end)
            if ok and b and b.w <= 8 * t and b.h <= 8 * t and wx >= b.x and wx < b.x + b.w and wy >= b.y and wy < b.y + b.h then
                return { kind = 'entity', ref = m.entities[i] }
            end
        end
    end,
    -- (con ella se van las conexiones de los Activadores que la movían)
    remove = function(m, it)
        local t = ET.get(it.ref.type)
        if t.activatable then
            for i = #m.links, 1, -1 do if m.links[i].to == (tonumber(it.ref.props.id) or 1) then table.remove(m.links, i) end end
        end
        local gone = removeRef(m.entities, it.ref)
        if t.source then m:dropSource(it.ref.col, it.ref.row) end
        return gone
    end,
    label = function(_, it) local t = ET.get(it.ref.type); return t.variant and t.variant.groupLabel or t.label end,
}
K.deco = {
    list = 'foliage',
    at = function(m, c, r, sub)
        local plane = E.plane == 'bg' and 'bg' or nil
        local d = m:decoAt(c, r, sub, plane)
        if not d then                                     -- (las de casilla entera no llevan cuarto)
            local o = m:decoAt(c, r, nil, plane)
            if o and not o.sub then d = o end
        end
        return d and { kind = 'deco', ref = d }
    end,
    label = function(_, it) return DT.get(it.ref.type).label end,
}
K.vent = {
    list = 'vents',
    at = function(m, c, r, sub) local o = m:findObject(m.vents, c, r, sub); return o and { kind = 'vent', ref = o } end,
    label = function() return 'Respiradero' end,
}
K.mini = {
    list = 'subtiles',
    at = function(m, c, r, sub) local o = m:subtileAt(c, r, sub); return o and { kind = 'mini', ref = o } end,
    label = function(_, it) return 'Mini: ' .. TT.byName[it.ref.kind].label end,
}
K.zone = {
    list = 'bossZones',
    at = function(m, c, r) local z = m:zoneAt(c, r); return z and { kind = 'zone', ref = z } end,
    label = function(_, it) return 'Zona de jefe #' .. it.ref.id end,
}
K.room = {
    list = 'rooms',
    at = function(m, c, r) local rm = m:roomAt(c, r); return rm and { kind = 'room', ref = rm } end,
    label = function(_, it) return 'Sala de puzle #' .. it.ref.id end,
}
K.spike = {
    at = function(m, c, r, sub)
        local cell = m:cell(c, r)
        return cell and cell.spikes[sub] and { kind = 'spike', c = c, r = r, sub = sub }
    end,
    remove = function(m, it) return m:placeSpike(it.c, it.r, it.sub, nil) end,
    label = function(m, it) return m:cell(it.c, it.r).block == m.FAKE_SPIKE_BASE and 'Pincho falso' or 'Pincho' end,
}
K.block = {
    at = function(m, c, r)
        local plane = E.plane == 'bg' and 'bg' or nil
        local cell = m:cell(c, r, plane)
        -- (la base de los pinchos falsos no es un bloque para nadie: va con sus pinchos)
        if cell and cell.block and not (cell.block == m.FAKE_SPIKE_BASE and next(cell.spikes)) then
            return { kind = 'block', c = c, r = r, plane = plane }
        end
    end,
    remove = function(m, it) return m:placeBlock(it.c, it.r, nil, it.plane) end,
    label = function(m, it)
        local cell = m:cell(it.c, it.r, it.plane)
        return cell and cell.block and TT.get(cell.block).label or 'Bloque'
    end,
}
K.water = {
    at = function(m, c, r) local cell = m:cell(c, r); return cell and cell.water and { kind = 'water', c = c, r = r } end,
    remove = function(m, it) return m:paintWater(it.c, it.r, false) end,
    label = function() return 'Agua' end,
}

-- En el plano de fondo solo hay bloques y decoración
function Things.inPlane(kind) return E.plane ~= 'bg' or kind == 'block' or kind == 'deco' end

function Things.allowed(kind) return Things.inPlane(kind) and E.filter[Things.GROUP[kind]] ~= false end

-- Todo lo que hay en un punto del mapa, de arriba abajo. `noFilter`: sin mirar «Actúa sobre»
function Things.at(c, r, sub, wx, wy, noFilter)
    local out = {}
    if not E.model:inBounds(c, r) then return out end
    for _, k in ipairs(Things.ORDER) do
        if noFilter and Things.inPlane(k) or Things.allowed(k) then
            local it = K[k].at(E.model, c, r, sub, wx, wy)
            if it then out[#out + 1] = it end
        end
    end
    return out
end

-- Todo lo que hay en un rectángulo de casillas (las áreas, solo si caben enteras)
function Things.inRect(c0, r0, c1, r1)
    local m, out = E.model, {}
    c0, c1, r0, r1 = math.min(c0, c1), math.max(c0, c1), math.min(r0, r1), math.max(r0, r1)
    local function inside(c, r) return c >= c0 and c <= c1 and r >= r0 and r <= r1 end
    local bg = E.plane == 'bg'
    for _, k in ipairs({ 'entity', 'deco', 'vent', 'mini', 'zone', 'room' }) do
        if Things.allowed(k) then
            for _, o in ipairs(m[K[k].list]) do
                local ok = inside(o.col, o.row)
                if k == 'deco' then ok = ok and (o.plane == 'bg') == bg end
                if Things.AREAS[k] then ok = ok and inside(o.col + o.w - 1, o.row + o.h - 1) end
                if ok then out[#out + 1] = { kind = k, ref = o } end
            end
        end
    end
    if Things.allowed('spawn') and inside(m.playerStart[1], m.playerStart[2]) then out[#out + 1] = { kind = 'spawn' } end
    if E.filter.terrain ~= false then
        for r = math.max(1, r0), math.min(m.height, r1) do
            for c = math.max(1, c0), math.min(m.width, c1) do
                local b = K.block.at(m, c, r)
                if b then out[#out + 1] = b end
                if not bg then
                    local cell = m:cell(c, r)
                    if cell.water then out[#out + 1] = { kind = 'water', c = c, r = r } end
                    for i = 1, 4 do if cell.spikes[i] then out[#out + 1] = { kind = 'spike', c = c, r = r, sub = i } end end
                end
            end
        end
    end
    return out
end

function Things.pos(it)
    if it.ref then return it.ref.col, it.ref.row, it.ref.sub end
    if it.kind == 'spawn' then return K.spawn.pos(E.model) end
    return it.c, it.r, it.sub
end

function Things.same(a, b)
    if a.kind ~= b.kind then return false end
    if a.ref or b.ref then return a.ref == b.ref end
    return a.c == b.c and a.r == b.r and a.sub == b.sub and a.plane == b.plane
end

function Things.label(it) return K[it.kind].label(E.model, it) end

-- Quita la cosa del nivel; ¿cambió algo?
function Things.remove(it)
    local def = K[it.kind]
    if def.remove then return def.remove(E.model, it) end
    return removeRef(E.model[def.list], it.ref)
end

-- Rectángulo que ocupa, en px de mundo
function Things.rect(it)
    local t = T()
    local c, r, sub = Things.pos(it)
    if Things.AREAS[it.kind] then return (c - 1) * t, (r - 1) * t, it.ref.w * t, it.ref.h * t end
    if sub then return (c - 1) * t + ((sub - 1) % 2) * t / 2, (r - 1) * t + math.floor((sub - 1) / 2) * t / 2, t / 2, t / 2 end
    return (c - 1) * t, (r - 1) * t, t, t
end

E.Things, P.Things = Things, Things
end
