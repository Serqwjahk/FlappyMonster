-- src/editor/EditorBrush.lua
-- PARTE de src/editor/Editor.lua: lo que PONE cada cosa de la paleta y lo que quita el borrador. Las herramientas
-- (EditorCanvas: pincel, rectángulo, línea, relleno) solo dicen DÓNDE.
--
-- Lo elegido: E.pick = { kind, id [, props] } — kind como en EditorThings; id = id del bloque, tipo de entidad o de
-- decoración; props = ajustes copiados con el cuentagotas —. Dos MODIFICADORES cambian cómo se pone:
--   E.mini (M)  el bloque en un cuarto de casilla (src/world/level/SubTiles.lua)
--   E.fake (T)  FALSO: se ve igual y se atraviesa. Un mini falso = mini sin colisión; un pincho falso no hace daño
local SubTiles  = require 'src/world/level/SubTiles'
local DT = require('src/world/decorations/Decorations').types

return function(E, P)
local TT, ET, Things, msg, Editor = P.TT, P.ET, P.Things, P.msg, P.Editor

local Brush = {}

function Brush.canMini(pick)
    pick = pick or E.pick
    return E.plane ~= 'bg' and pick.kind == 'block' and SubTiles.isKind(TT.get(pick.id).name)
end
function Brush.isMini(pick) return E.mini and Brush.canMini(pick) end
function Brush.canFake(pick)
    pick = pick or E.pick
    if E.plane == 'bg' then return false end
    return pick.kind == 'spike' or (pick.kind == 'block' and (E.model.fakeVersion(pick.id) ~= nil or Brush.isMini(pick)))
end
function Brush.isFake(pick) return E.fake and Brush.canFake(pick) end

-- ¿Se pone en cuartos de casilla?
function Brush.usesSub(pick)
    pick = pick or E.pick
    if pick.kind == 'spike' or pick.kind == 'vent' or Brush.isMini(pick) then return true end
    if pick.kind == 'entity' then return ET.get(pick.id).placement == 'sub' end
    if pick.kind == 'deco' then return DT.get(pick.id).placement == 'sub' end
    return false
end

function Brush.label(pick)
    pick = pick or E.pick
    local n
    if pick.kind == 'block' then n = TT.get(pick.id).label
    elseif pick.kind == 'entity' then n = ET.get(pick.id).label
    elseif pick.kind == 'deco' then n = DT.get(pick.id).label
    else n = ({ water = 'Agua', spike = 'Pincho', vent = 'Respiradero', zone = 'Zona de jefe', room = 'Sala de puzle', spawn = 'Inicio del jugador' })[pick.kind] end
    return n .. (Brush.isMini(pick) and ' · mini' or '') .. (Brush.isFake(pick) and ' · falso' or '')
end

-- ¿Se puede poner en el plano que se edita? (nil = sí; si no, por qué)
function Brush.refuses(pick)
    pick = pick or E.pick
    if E.plane ~= 'bg' then return nil end
    if pick.kind == 'block' then return E.model:bgRefuses(pick.id) end
    if pick.kind ~= 'deco' then return Brush.label(pick) .. ': no puede ir en el plano de fondo (solo bloques y decoración)' end
end

-- Pone lo elegido en ese sitio. Devuelve si cambió algo y, si no se puede, por qué
function Brush.put(c, r, sub, stroke)
    local m, pick = E.model, E.pick
    if not m:inBounds(c, r) then return false end
    local why = Brush.refuses(pick)
    if why then return false, why end
    local plane = E.plane == 'bg' and 'bg' or nil
    local k = pick.kind
    if k == 'block' then
        if Brush.isMini(pick) then
            local cell = m:cell(c, r)
            local ch = m:setSubtile(c, r, sub, TT.get(pick.id).name, not E.fake)
            if ch and cell.block and TT.get(cell.block).collision == 'solid' then
                return true, 'Ahí ya hay un bloque entero: el mini queda dentro y no se nota'
            end
            return ch
        end
        if Brush.isFake(pick) then
            local fv = m.fakeVersion(pick.id)
            local ch = m:placeBlock(c, r, fv.id)
            if fv.look and (ch or m:fakeLookAt(c, r) ~= fv.look) then stroke.looks = stroke.looks or {}; table.insert(stroke.looks, { c, r, fv.look }); ch = true end
            return ch
        end
        return m:placeBlock(c, r, pick.id, plane)
    elseif k == 'water' then return m:paintWater(c, r, true)
    elseif k == 'spike' then
        local cell = m:cell(c, r)
        if cell.spikes[sub] == E.spikeDir and (cell.block == m.FAKE_SPIKE_BASE) == (Brush.isFake(pick) and true or false) then return false end
        return m:placeSpike(c, r, sub, E.spikeDir, Brush.isFake(pick))
    elseif k == 'vent' then
        if m:findObject(m.vents, c, r, sub) then return false end
        local v = { col = c, row = r, sub = sub }
        for pk, pv in pairs(pick.props or {}) do v[pk] = pv end
        table.insert(m.vents, v); stroke.placed = { kind = 'vent', ref = v }
        return true
    elseif k == 'entity' then
        local def = ET.get(pick.id)
        local s = def.placement == 'sub' and sub or nil
        if m:entityAt(c, r, s) then return false end
        local n, err = m:addEntity(pick.id, c, r, s)
        if not n then return false, err or 'No se puede colocar ahí' end
        for pk, pv in pairs(pick.props or {}) do n.props[pk] = m.deepcopy(pv) end
        stroke.placed = { kind = 'entity', ref = n }
        return true
    elseif k == 'deco' then
        local def = DT.get(pick.id)
        -- (los tipos con `plane = 'bg'` — los árboles grandes — van SIEMPRE al fondo: se pasa a editar el fondo)
        if def.plane == 'bg' and plane ~= 'bg' then
            Editor.setPlane('bg'); plane = 'bg'
            stroke.note = def.label .. ': va siempre al plano de fondo (editando Fondo; P vuelve a Delante)'
        end
        local s = def.placement == 'sub' and sub or nil
        if m:decoAt(c, r, s, plane) then return false end
        local n = DT.normalize({ type = pick.id, col = c, row = r, sub = s, plane = plane, props = pick.props and m.deepcopy(pick.props) })
        table.insert(m.foliage, n); stroke.placed = { kind = 'deco', ref = n }
        return true, stroke.note
    elseif k == 'spawn' then
        if m.playerStart[1] == c and m.playerStart[2] == r then return false end
        m.playerStart = { c, r }; stroke.placed = { kind = 'spawn' }
        return true
    end
    return false
end

-- Al acabar un trazo de paredes falsas: el aspecto, UNA vez por grupo (las que se tocan lo comparten)
function Brush.finishLooks(stroke)
    local done = {}
    for _, l in ipairs(stroke.looks or {}) do
        local k = l[2] * 65536 + l[1]
        if not done[k] and E.model:isFakeWall(l[1], l[2]) then
            local _, group = E.model:fakeGroup(l[1], l[2])
            for g in pairs(group) do done[g] = true end
            if E.model:fakeLookAt(l[1], l[2]) ~= l[3] then E.model:setFakeLook(l[1], l[2], l[3]); stroke.changed = true end
        end
    end
    stroke.looks = nil
end

-- BORRADOR: quita lo de más arriba, sea lo que sea. El trazo se queda con la CLASE de lo primero que borró (`stroke.lock`):
-- arrastrar borrando bloques no se lleva por delante a los enemigos. `prefer`: la clase a la que se tira primero (el
-- clic derecho con un pincel: la de lo que se está pintando).
function Brush.erase(c, r, sub, wx, wy, stroke, prefer)
    local items = Things.at(c, r, sub, wx, wy)
    if prefer and not stroke.lock then
        for _, it in ipairs(items) do if it.kind == prefer then stroke.lock = prefer end end
    end
    for _, it in ipairs(items) do
        if it.kind ~= 'spawn' and not Things.AREAS[it.kind] and (not stroke.lock or stroke.lock == it.kind) then
            stroke.lock = it.kind
            return Things.remove(it)
        end
    end
    if not stroke.lock and items[1] and not stroke.warned then
        stroke.warned = true
        msg(items[1].kind == 'spawn' and 'El inicio del jugador no se borra: muévelo'
            or Things.AREAS[items[1].kind].keep, 'warn')
    end
    return false
end

-- Con el rectángulo o la línea borrando: el terreno (bloques, agua, pinchos y minis) que diga «Actúa sobre»
function Brush.eraseTerrain(c, r)
    local ch = false
    for _, it in ipairs(Things.inRect(c, r, c, r)) do
        if Things.GROUP[it.kind] == 'terrain' then ch = Things.remove(it) or ch end
    end
    return ch
end

-- RELLENO: la zona seguida de casillas iguales
function Brush.fill(c, r, erase, stroke)
    local m, pick = E.model, E.pick
    if not m:inBounds(c, r) then return false end
    local plane = E.plane == 'bg' and 'bg' or nil
    if not erase and ((pick.kind ~= 'block' and pick.kind ~= 'water') or Brush.isMini(pick)) then
        return false, 'El relleno es para bloques enteros y agua'
    end
    local why = not erase and Brush.refuses(pick)
    if why then return false, why end
    local id = P.Codec.id
    local wet = P.Codec.isWaterlogged
    local function key(raw)
        local b = id(raw)
        if plane then return b end
        local w = b == TILE_WATER or wet(raw)
        return (b == TILE_WATER and TILE_EMPTY or b) * 2 + (w and 1 or 0)
    end
    local n = m:flood(c, r, key, function(cc, rr)
        if not erase then return (Brush.put(cc, rr, 1, stroke)) end
        if plane then return m:placeBlock(cc, rr, nil, plane) end
        local cell = m:cell(cc, rr)
        if cell.block then return m:placeBlock(cc, rr, nil) end
        return m:paintWater(cc, rr, false)
    end, plane and m.bgTiles or nil)
    return n > 0
end

-- CUENTAGOTAS: lo de más arriba, con sus ajustes (menos los que son un sitio o un número propio)
function Brush.pickAt(c, r, sub, wx, wy)
    local it = Things.at(c, r, sub, wx, wy, true)[1]
    if not it or Things.AREAS[it.kind] then msg('Ahí no hay nada que copiar', 'warn'); return false end
    local m = E.model
    local function props(ref, schema)
        local out, n = {}, 0
        for _, p in ipairs(schema or {}) do
            local v = ref.props[p.key]
            local def = p.default
            if type(def) == 'function' then def = nil end
            if p.kind ~= 'patrol' and p.kind ~= 'point' and p.kind ~= 'points' and p.key ~= 'id' and p.key ~= 'zone' and v ~= nil and v ~= def then
                out[p.key] = m.deepcopy(v); n = n + 1
            end
        end
        return n > 0 and out or nil
    end
    E.fake, E.mini = false, false
    if it.kind == 'block' then
        local real = not it.plane and m:realVersion(it.c, it.r)
        E.fake = real and true or false
        Editor.choose({ kind = 'block', id = real or m:cell(it.c, it.r, it.plane).block })
    elseif it.kind == 'mini' then
        E.mini, E.fake = true, not it.ref.solid
        Editor.choose({ kind = 'block', id = TT.byName[it.ref.kind].id })
    elseif it.kind == 'spike' then
        local cell = m:cell(it.c, it.r)
        E.spikeDir, E.fake = cell.spikes[it.sub], cell.block == m.FAKE_SPIKE_BASE
        Editor.choose({ kind = 'spike' })
    elseif it.kind == 'entity' then Editor.choose({ kind = 'entity', id = it.ref.type, props = props(it.ref, ET.get(it.ref.type).schema) })
    elseif it.kind == 'deco' then Editor.choose({ kind = 'deco', id = it.ref.type, props = props(it.ref, DT.get(it.ref.type).schema) })
    elseif it.kind == 'vent' then Editor.choose({ kind = 'vent', props = it.ref.limit and { limit = it.ref.limit } or nil })
    else Editor.choose({ kind = it.kind }) end
    msg('Copiado: ' .. Brush.label() .. (E.pick.props and ' (con sus ajustes)' or ''))
    return true
end

E.Brush, P.Brush = Brush, Brush
end
