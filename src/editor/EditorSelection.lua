-- src/editor/EditorSelection.lua
-- PARTE de src/editor/Editor.lua: la SELECCIÓN — una sola, con cualquier mezcla de cosas (EditorThings) — y lo que se le
-- hace entera: mover, borrar, copiar, cortar, pegar y duplicar.
--
-- MOVER bloques: al arrastrar, cada paso deshace el anterior (se devuelven las casillas tocadas) y vuelve a poner lo
-- movido desde donde estaba al empezar; así lo que se cruza por el camino no se pierde, y solo cuenta dónde se suelta.
-- Con un Activador se mueven sus conexiones, y con una pared falsa, el aspecto elegido.
local Model = require 'src/editor/EditorModel'
local DT = require('src/world/decorations/Decorations').types

return function(E, P)
local TT, ET, Codec, T, Things = P.TT, P.ET, P.Codec, P.T, P.Things
local msg, markDirty, pushUndo = P.msg, P.markDirty, P.pushUndo
local deepcopy = Model.deepcopy

local Sel = {}
E.sel = {}

function Sel.set(items) E.sel = items or {} end
function Sel.clear() E.sel = {} end
function Sel.find(it) for i, o in ipairs(E.sel) do if Things.same(o, it) then return i end end end
function Sel.toggle(it)
    local i = Sel.find(it)
    if i then table.remove(E.sel, i) else E.sel[#E.sel + 1] = it end
end
function Sel.add(items)
    if #E.sel == 0 then E.sel = items; return end
    for _, it in ipairs(items) do if not Sel.find(it) then E.sel[#E.sel + 1] = it end end
end
-- La ÚNICA cosa elegida (de esa clase), o nil
function Sel.one(kind)
    local it = E.sel[1]
    if it and not E.sel[2] and (not kind or it.kind == kind) then return it end
end
function Sel.ref(kind) local it = Sel.one(kind); return it and it.ref end
-- El Activador ON/OFF elegido { c, r } o nil
function Sel.switch()
    local it = Sel.one('block')
    if it and not it.plane and E.model:isSwitch(it.c, it.r) then return it end
end
-- Lo que ENCIENDE cosas, elegido: un Activador o un objeto fuente (la placa, la madriguera) → { c, r } o nil
function Sel.source()
    local sw = Sel.switch()
    if sw then return { c = sw.c, r = sw.r } end
    local e = Sel.ref('entity')
    if e and ET.get(e.type).source then return { c = e.col, r = e.row } end
end
-- Fuera lo que ya no existe (tras borrar o pintar encima)
function Sel.prune()
    local out = {}
    for _, it in ipairs(E.sel) do
        local ok
        if it.ref then
            for _, o in ipairs(E.model[Things.KINDS[it.kind].list]) do if o == it.ref then ok = true break end end
        elseif it.kind == 'spawn' then ok = true
        else
            local cell = E.model:cell(it.c, it.r, it.plane)
            ok = cell and ((it.kind == 'block' and cell.block) or (it.kind == 'water' and cell.water) or (it.kind == 'spike' and cell.spikes[it.sub]))
        end
        if ok then out[#out + 1] = it end
    end
    E.sel = out
end
-- Cuántas cosas de cada clase: { entity = 3, block = 12 }
function Sel.counts()
    local n = {}
    for _, it in ipairs(E.sel) do n[it.kind] = (n[it.kind] or 0) + 1 end
    return n
end
function Sel.all()
    E.sel = Things.inRect(1, 1, E.model.width, E.model.height)
    msg(#E.sel .. ' cosas seleccionadas')
end

-- ── Mover ─────────────────────────────────────────────────────────────────────
-- En MEDIAS casillas (hx, hy): lo que va en cuartos (pinchos, minis, respiraderos) puede moverse medio paso si todo lo
-- elegido es de cuartos; si no, casillas enteras.
local mv

local function half(c, r, sub)
    if not sub then return (c - 1) * 2, (r - 1) * 2 end
    return (c - 1) * 2 + (sub - 1) % 2, (r - 1) * 2 + math.floor((sub - 1) / 2)
end
local function unhalf(x, y) return math.floor(x / 2) + 1, math.floor(y / 2) + 1, (y % 2) * 2 + (x % 2) + 1 end

local LINK_LISTS = { 'links', 'blockLinks', 'fakeLooks' }

function Sel.beginMove()
    if #E.sel == 0 then return false end
    local m = E.model
    mv = { items = E.sel, objs = {}, blocks = {}, waters = {}, spikes = {}, backup = {}, hx = 0, hy = 0, allSub = true, lists = {}, looks = {} }
    local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
    for _, it in ipairs(E.sel) do
        local c, r, sub = Things.pos(it)
        local hx, hy = half(c, r, sub)
        local w, h = 1, 1
        if not sub then mv.allSub = false; w, h = 2, 2 end
        if Things.AREAS[it.kind] then w, h = it.ref.w * 2, it.ref.h * 2 end
        x0, y0, x1, y1 = math.min(x0, hx), math.min(y0, hy), math.max(x1, hx + w), math.max(y1, hy + h)
        if it.kind == 'block' then mv.blocks[#mv.blocks + 1] = { it = it, c = c, r = r, id = m:cell(c, r, it.plane).block, plane = it.plane }
        elseif it.kind == 'water' then mv.waters[#mv.waters + 1] = { it = it, c = c, r = r }
        elseif it.kind == 'spike' then
            local cell = m:cell(c, r)
            mv.spikes[#mv.spikes + 1] = { it = it, c = c, r = r, sub = sub, dir = cell.spikes[sub], fake = cell.block == m.FAKE_SPIKE_BASE }
        else mv.objs[#mv.objs + 1] = { it = it, c = c, r = r, sub = sub, hx = hx, hy = hy, props = it.ref and it.ref.props and deepcopy(it.ref.props),
                                         entry = it.kind == 'room' and it.ref.entry and { it.ref.entry[1], it.ref.entry[2] } } end
    end
    -- (hasta dónde puede ir el conjunto sin salirse del mapa; lo que ya estaba fuera no lo encoge)
    mv.minX, mv.maxX = math.min(0, -x0), math.max(0, m.width * 2 - x1)
    mv.minY, mv.maxY = math.min(0, -y0), math.max(0, m.height * 2 - y1)
    for _, k in ipairs(LINK_LISTS) do mv.lists[k] = deepcopy(m[k] or {}) end
    mv.reveal = m.extra and m.extra.revealBlocks and deepcopy(m.extra.revealBlocks)
    for _, e in ipairs(m.fakeLooks or {}) do
        for _, p in ipairs((m:fakeGroup(e.col, e.row))) do mv.looks[p[2] * 65536 + p[1]] = { p[1], p[2], e.look } end
    end
    return true
end

local function gridOf(plane) return plane == 'bg' and E.model.bgTiles or E.model.tiles end
local function touch(c, r, plane, fn)
    local m, g = E.model, gridOf(plane)
    if not m:inBounds(c, r) then return end
    local k = (plane or '') .. (r * 65536 + c)
    if not mv.backup[k] then mv.backup[k] = { g, c, r, g[r][c] } end
    local cell = m:cell(c, r, plane)
    fn(cell)
    g[r][c] = Model.rawOf(cell)                -- (directo: las conexiones se recolocan aparte)
end

function Sel.moveTo(hx, hy)
    if not mv then return false end
    local m = E.model
    if not mv.allSub then hx, hy = math.floor(hx / 2 + 0.5) * 2, math.floor(hy / 2 + 0.5) * 2 end
    hx = math.max(mv.minX, math.min(mv.maxX, hx)); hy = math.max(mv.minY, math.min(mv.maxY, hy))
    if hx == mv.hx and hy == mv.hy then return false end
    -- (una sola cosa que cuelga del techo: solo adonde pueda colgar)
    local lone = #mv.items == 1 and mv.objs[1]
    if lone and lone.it.kind == 'entity' and ET.get(lone.it.ref.type).ceilingOnly then
        local c, r, sub = unhalf(lone.hx + hx, lone.hy + hy)
        if not m:ceilingAbove(c, r, lone.sub and sub or nil) then return false end
    end
    mv.hx, mv.hy = hx, hy
    local dc, dr = hx / 2, hy / 2                -- (enteros si hay algo de casilla entera)
    for _, b in pairs(mv.backup) do b[1][b[3]][b[2]] = b[4] end
    mv.backup = {}
    for _, o in ipairs(mv.objs) do
        local c, r, sub = unhalf(o.hx + hx, o.hy + hy)
        if o.it.kind == 'spawn' then m.playerStart = { c, r }
        else
            local ref = o.it.ref
            ref.col, ref.row = c, r
            if o.sub then ref.sub = sub end
            if o.entry then ref.entry = { o.entry[1], o.entry[2] }; Model.shiftEntry(ref, c - o.c, r - o.r) end
            if o.props and o.it.kind == 'entity' then ref.props = deepcopy(o.props); Model.shiftProps(ref, c - o.c, r - o.r) end
        end
    end
    if hx ~= 0 or hy ~= 0 then
        for _, b in ipairs(mv.blocks) do touch(b.c, b.r, b.plane, function(cell) cell.block = nil end) end
        for _, w in ipairs(mv.waters) do touch(w.c, w.r, nil, function(cell) cell.water = false end) end
        for _, s in ipairs(mv.spikes) do
            touch(s.c, s.r, nil, function(cell)
                cell.spikes[s.sub] = nil
                if s.fake and cell.block == m.FAKE_SPIKE_BASE and next(cell.spikes) == nil then cell.block = nil end
            end)
        end
        for _, b in ipairs(mv.blocks) do
            local d = TT.get(b.id)
            touch(b.c + dc, b.r + dr, b.plane, function(cell)
                if cell.water and not cell.block and (d.collision == 'solid' or d.mat.liquid) then cell.water = false end
                cell.block = b.id
            end)
        end
        for _, w in ipairs(mv.waters) do touch(w.c + dc, w.r + dr, nil, function(cell) cell.water = true end) end
    end
    for _, b in ipairs(mv.blocks) do b.it.c, b.it.r = b.c + dc, b.r + dr end
    for _, w in ipairs(mv.waters) do w.it.c, w.it.r = w.c + dc, w.r + dr end
    for _, s in ipairs(mv.spikes) do
        local x, y = half(s.c, s.r, s.sub)
        local c, r, sub = unhalf(x + hx, y + hy)
        s.it.c, s.it.r, s.it.sub = c, r, sub
        if hx ~= 0 or hy ~= 0 then
            touch(c, r, nil, function(cell)
                cell.spikes[sub] = s.dir
                if s.fake and not cell.block then cell.block = m.FAKE_SPIKE_BASE end
            end)
        end
    end
    -- Conexiones y aspectos: con su casilla
    local moved = {}
    for _, b in ipairs(mv.blocks) do if not b.plane then moved[b.r * 65536 + b.c] = { b.c + dc, b.r + dr } end end
    for _, o in ipairs(mv.objs) do                                       -- (un objeto fuente, igual que un Activador)
        if o.it.kind == 'entity' and ET.get(o.it.ref.type).source then moved[o.r * 65536 + o.c] = { o.it.ref.col, o.it.ref.row } end
    end
    local function to(c, r) local p = moved[r * 65536 + c]; if p then return p[1], p[2] end return c, r end
    for _, k in ipairs(LINK_LISTS) do
        local list = deepcopy(mv.lists[k])
        for _, l in ipairs(list) do
            l.col, l.row = to(l.col, l.row)
            if l.from then l.from = { to(l.from[1], l.from[2]) } end
        end
        m[k] = list
    end
    if mv.reveal then
        local list = deepcopy(mv.reveal)
        for _, l in ipairs(list) do l.col, l.row = to(l.col, l.row) end
        m.extra.revealBlocks = list
    end
    mv.to = to
    markDirty()
    return true
end

-- Al soltar: lo que quedó debajo de un mini o de un respiradero movido se quita, y se recogen conexiones huérfanas
function Sel.endMove()
    local st = mv
    mv = nil
    if not st or (st.hx == 0 and st.hy == 0) then return false end
    local m = E.model
    local mine = {}
    for _, o in ipairs(st.objs) do if o.it.ref then mine[o.it.ref] = true end end
    for _, o in ipairs(st.objs) do
        local list = o.it.kind == 'mini' and m.subtiles or o.it.kind == 'vent' and m.vents or nil
        if list then
            local ref = o.it.ref
            for i = #list, 1, -1 do
                local x = list[i]
                if not mine[x] and x.col == ref.col and x.row == ref.row and x.sub == ref.sub then table.remove(list, i) end
            end
        end
    end
    for _, l in pairs(st.looks) do
        local c, r = st.to(l[1], l[2])
        if m:isFakeWall(c, r) and m:fakeLookAt(c, r) ~= l[3] then m:setFakeLook(c, r, l[3]) end
    end
    m:pruneLinks(true)
    markDirty()
    return true
end

-- Empujar con las flechas: un paso, con su deshacer
function Sel.nudge(dx, dy)
    local undoN, redo = #E.undo, E.redo
    pushUndo()
    Sel.beginMove()
    local step = mv and mv.allSub and 1 or 2
    if Sel.moveTo(dx * step, dy * step) then Sel.endMove()
    else mv = nil; while #E.undo > undoN do table.remove(E.undo) end; E.redo = redo end
end

-- ── Borrar ────────────────────────────────────────────────────────────────────
function Sel.delete()
    if #E.sel == 0 then return end
    pushUndo()
    local n, spawn = 0, false
    for _, it in ipairs(E.sel) do
        if it.kind == 'spawn' then spawn = true elseif Things.remove(it) then n = n + 1 end
    end
    E.model:pruneLinks(true)
    Sel.clear(); markDirty()
    if n == 0 then table.remove(E.undo) end
    msg(n .. (n == 1 and ' cosa borrada' or ' cosas borradas') .. (spawn and ' (el inicio del jugador no se borra: se mueve)' or ''), n == 0 and 'warn' or 'ok')
end

-- ── Copiar y pegar ────────────────────────────────────────────────────────────
-- El portapapeles sobrevive a abrir otro nivel. Las conexiones ENTRE lo copiado (un Activador y su puerta) también se
-- copian; los objetos pegados reciben su propio número.
local function copySel(quiet)
    local m = E.model
    local clip = { objs = {}, blocks = {}, waters = {}, spikes = {}, links = {}, blockLinks = {}, reveal = {}, n = 0 }
    local c0, r0, c1, r1 = math.huge, math.huge, -math.huge, -math.huge
    for _, it in ipairs(E.sel) do
        if it.kind ~= 'spawn' then
            local c, r = Things.pos(it)
            c0, r0 = math.min(c0, c), math.min(r0, r)
            c1 = math.max(c1, c + (Things.AREAS[it.kind] and it.ref.w - 1 or 0)); r1 = math.max(r1, r + (Things.AREAS[it.kind] and it.ref.h - 1 or 0))
        end
    end
    if c0 == math.huge then msg('No hay nada que copiar', 'warn'); return nil end
    local blockAt, srcAt, entById = {}, {}, {}
    for _, it in ipairs(E.sel) do
        local c, r, sub = Things.pos(it)
        local cell = not it.ref and it.kind ~= 'spawn' and m:cell(c, r, it.plane)
        if it.kind == 'block' then
            clip.blocks[#clip.blocks + 1] = { dc = c - c0, dr = r - r0, id = cell.block, look = not it.plane and m:isFakeWall(c, r) and m:fakeLookAt(c, r) or nil }
            if not it.plane then blockAt[r * 65536 + c], srcAt[r * 65536 + c] = true, true end
        elseif it.kind == 'water' then clip.waters[#clip.waters + 1] = { dc = c - c0, dr = r - r0 }
        elseif it.kind == 'spike' then
            clip.spikes[#clip.spikes + 1] = { dc = c - c0, dr = r - r0, sub = sub, dir = cell.spikes[sub], fake = cell.block == m.FAKE_SPIKE_BASE }
        elseif it.ref then
            clip.objs[#clip.objs + 1] = { kind = it.kind, data = deepcopy(it.ref), dc = c - c0, dr = r - r0 }
            if it.kind == 'entity' and ET.get(it.ref.type).source then srcAt[r * 65536 + c] = true end
            if it.kind == 'entity' and ET.get(it.ref.type).activatable then entById[tonumber(it.ref.props.id) or 1] = #clip.objs end
        end
    end
    for _, l in ipairs(m.links or {}) do
        if srcAt[l.row * 65536 + l.col] and entById[l.to] then clip.links[#clip.links + 1] = { dc = l.col - c0, dr = l.row - r0, obj = entById[l.to] } end
    end
    for _, l in ipairs(m.blockLinks or {}) do
        if blockAt[l.row * 65536 + l.col] and srcAt[l.from[2] * 65536 + l.from[1]] then
            clip.blockLinks[#clip.blockLinks + 1] = { dc = l.col - c0, dr = l.row - r0, fc = l.from[1] - c0, fr = l.from[2] - r0 }
        end
    end
    for _, l in ipairs(m.extra and m.extra.revealBlocks or {}) do
        if srcAt[l.row * 65536 + l.col] then clip.reveal[#clip.reveal + 1] = { dc = l.col - c0, dr = l.row - r0 } end
    end
    clip.w, clip.h = c1 - c0 + 1, r1 - r0 + 1
    clip.n = #clip.objs + #clip.blocks + #clip.waters + #clip.spikes
    if not quiet then msg(clip.n .. (clip.n == 1 and ' cosa copiada' or ' cosas copiadas') .. ': Ctrl+V para pegar') end
    return clip
end

function Sel.copy() local clip = copySel(); if clip then E.clip = clip end return clip ~= nil end
function Sel.cut() if Sel.copy() then local n = E.clip.n; Sel.delete(); msg(n .. ' cosas cortadas: Ctrl+V para pegar') end end
-- Pegar: lo copiado sigue al ratón y un clic lo pone (Mayús + clic: seguir pegando; Esc: dejarlo)
function Sel.startPaste(clip)
    clip = clip or E.clip
    if not clip then return msg('No hay nada copiado (Ctrl+C con algo seleccionado)', 'warn') end
    E.paste = clip
    msg('Clic para pegar · Mayús + clic: pegar varias veces · Esc: cancelar')
end
function Sel.duplicate() local clip = copySel(true); if clip then Sel.startPaste(clip) end end

-- La casilla de arriba a la izquierda del pegado con el ratón en (c, r): centrado y dentro del mapa
function Sel.pasteOrigin(clip, c, r)
    local m = E.model
    local c0, r0 = c - math.floor((clip.w - 1) / 2), r - math.floor((clip.h - 1) / 2)
    return math.max(1, math.min(c0, m.width - clip.w + 1)), math.max(1, math.min(r0, m.height - clip.h + 1))
end

function Sel.stamp(clip, c0, r0)
    local m, bg = E.model, E.plane == 'bg'
    local out, refused = {}, 0
    if not bg then
        for _, w in ipairs(clip.waters) do
            if m:inBounds(c0 + w.dc, r0 + w.dr) then
                m:paintWater(c0 + w.dc, r0 + w.dr, true); out[#out + 1] = { kind = 'water', c = c0 + w.dc, r = r0 + w.dr }
            end
        end
    else refused = refused + #clip.waters + #clip.spikes end
    local wet = {}
    for _, w in ipairs(clip.waters) do wet[w.dr * 65536 + w.dc] = true end
    for _, b in ipairs(clip.blocks) do
        local c, r = c0 + b.dc, r0 + b.dr
        if m:inBounds(c, r) then
            if bg and m:bgRefuses(b.id) then refused = refused + 1
            else
                m:placeBlock(c, r, b.id, bg and 'bg' or nil)
                if not bg and wet[b.dr * 65536 + b.dc] then m:paintWater(c, r, true) end      -- (se copió con su agua)
                out[#out + 1] = { kind = 'block', c = c, r = r, plane = bg and 'bg' or nil }
            end
        end
    end
    local refs, zoneId = {}, {}
    for pass = 1, 2 do                                     -- (las zonas primero: los jefes copiados apuntan a su número)
        for i, o in ipairs(clip.objs) do
            local c, r = c0 + o.dc, r0 + o.dr
            if (pass == 1) == (Things.AREAS[o.kind] ~= nil) and m:inBounds(c, r) then
                local def = Things.KINDS[o.kind]
                if bg and o.kind ~= 'deco' then refused = refused + 1
                else
                    local d = deepcopy(o.data)
                    d.col, d.row = c, r
                    if o.kind == 'entity' then
                        Model.shiftProps(d, c - o.data.col, r - o.data.row)
                        if (d.props.zone or 0) > 0 and zoneId[d.props.zone] then d.props.zone = zoneId[d.props.zone] end
                    elseif o.kind == 'deco' then
                        d = DT.normalize(DT.serialize(d))
                        d.plane = (bg or DT.get(d.type).plane == 'bg') and 'bg' or nil
                    elseif o.kind == 'zone' then
                        local id = 1
                        while m:zoneById(id) do id = id + 1 end
                        zoneId[d.id] = id; d.id = id
                    elseif o.kind == 'room' then
                        local id = 1
                        while m:roomById(id) do id = id + 1 end
                        d.id = id
                        Model.shiftEntry(d, c - o.data.col, r - o.data.row)
                    elseif o.kind == 'mini' then m:setSubtile(c, r, d.sub, nil)
                    elseif o.kind == 'vent' then
                        local _, vi = m:findObject(m.vents, c, r, d.sub)
                        if vi then table.remove(m.vents, vi) end
                    end
                    table.insert(m[def.list], d)
                    refs[i] = d
                    out[#out + 1] = { kind = o.kind, ref = d }
                end
            end
        end
    end
    if not bg then
        for _, s in ipairs(clip.spikes) do
            if m:inBounds(c0 + s.dc, r0 + s.dr) then
                m:placeSpike(c0 + s.dc, r0 + s.dr, s.sub, s.dir, s.fake)
                out[#out + 1] = { kind = 'spike', c = c0 + s.dc, r = r0 + s.dr, sub = s.sub }
            end
        end
        for _, b in ipairs(clip.blocks) do
            if b.look and m:isFakeWall(c0 + b.dc, r0 + b.dr) and m:fakeLookAt(c0 + b.dc, r0 + b.dr) ~= b.look then m:setFakeLook(c0 + b.dc, r0 + b.dr, b.look) end
        end
        m:fixActivatableIds()
        for _, l in ipairs(clip.links) do
            local e = refs[l.obj]
            if e and m:isSource(c0 + l.dc, r0 + l.dr) and not m:hasLink(c0 + l.dc, r0 + l.dr, e.props.id) then m:toggleLink(c0 + l.dc, r0 + l.dr, e.props.id) end
        end
        for _, l in ipairs(clip.blockLinks) do
            if m:isSwitchBlock(c0 + l.dc, r0 + l.dr) then m:setBlockLink(c0 + l.dc, r0 + l.dr, { c0 + l.fc, r0 + l.fr }) end
        end
        for _, l in ipairs(clip.reveal) do
            m.extra = m.extra or {}
            m.extra.revealBlocks = m.extra.revealBlocks or {}
            table.insert(m.extra.revealBlocks, { col = c0 + l.dc, row = r0 + l.dr })
        end
    end
    m:pruneLinks(true)
    markDirty()
    if refused > 0 then msg(refused .. ' cosas no pueden ir en el plano de fondo y no se pegaron', 'warn') end
    return out
end

E.Sel, P.Sel = Sel, Sel
end
