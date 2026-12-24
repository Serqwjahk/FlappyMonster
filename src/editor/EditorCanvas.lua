-- src/editor/EditorCanvas.lua
-- PARTE de src/editor/Editor.lua: el LIENZO — lo que hace cada herramienta al pulsar / arrastrar / soltar, y el dibujo del mapa.
-- Las herramientas son GENERALES: valen para cualquier cosa del nivel (EditorThings). Qué se pone y qué se borra, en
-- EditorBrush.lua; mover y copiar, en EditorSelection.lua.
-- La carga Editor.lua con require(...)(E, P): añade sus funciones a la tabla E. P = lo que
-- antes eran locales del archivo y comparten las partes.
local ui       = require 'src/editor/ui'
local DT       = require('src/world/decorations/Decorations').types
local Clip     = require 'src/ui/Clip'
local Sky      = require 'src/fx/Sky'
local SpikeSkins = require 'src/world/level/SpikeSkins'

return function(E, P)
local TT, ET, Codec, th, Editor, T = P.TT, P.ET, P.Codec, P.th, P.Editor, P.T
local DIR_ARROW, msg, canvasRect, screenToWorld, worldToCell, lineCells = P.DIR_ARROW, P.msg, P.canvasRect, P.screenToWorld, P.worldToCell, P.lineCells
local img, drawTileThumb, drawEntThumb, drawDecoThumb, markDirty, pushUndo = P.img, P.drawTileThumb, P.drawEntThumb, P.drawDecoThumb, P.markDirty, P.pushUndo
local Things, Sel, Brush = P.Things, P.Sel, P.Brush

-- ── Formas (rectángulo y línea) ───────────────────────────────────────────────
-- En casillas o, si lo elegido va en cuartos, en cuartos: { c, r, sub }
local function shapeCells(kind, a, b, sub)
    local function U(p) return sub and (p[1] - 1) * 2 + (p[3] - 1) % 2 or p[1], sub and (p[2] - 1) * 2 + math.floor((p[3] - 1) / 2) or p[2] end
    local x0, y0 = U(a); local x1, y1 = U(b)
    local raw = {}
    if kind == 'line' then raw = lineCells(x0, y0, x1, y1)
    else
        for y = math.min(y0, y1), math.max(y0, y1) do
            for x = math.min(x0, x1), math.max(x0, x1) do raw[#raw + 1] = { x, y } end
        end
    end
    if not sub then return raw end
    local out = {}
    for i, p in ipairs(raw) do out[i] = { math.floor(p[1] / 2) + 1, math.floor(p[2] / 2) + 1, (p[2] % 2) * 2 + p[1] % 2 + 1 } end
    return out
end

-- Asas editables (rutas, puntos) de una entidad según su esquema
local function handlesOf(e)
    local hs = {}
    local t = ET.get(e.type)
    if not t then return hs end
    for _, p in ipairs(ET.editorSchema(t)) do
        local v = e.props[p.key]
        if p.kind == 'patrol' and v and (not p.showIf or p.showIf(e.props)) then
            hs[#hs+1] = { key = p.key, side = 'left',  col = v.left,  row = e.row }
            hs[#hs+1] = { key = p.key, side = 'right', col = v.right, row = e.row }
        elseif p.kind == 'point' and v then
            hs[#hs+1] = { key = p.key, side = 'point', col = v.col, row = v.row }
        elseif p.kind == 'points' and v and (not p.showIf or p.showIf(e.props)) then
            for i, q in ipairs(v) do
                hs[#hs+1] = { key = p.key, side = 'pts', idx = i, col = q.col, row = q.row, list = v }
            end
        end
    end
    return hs
end

local function mouseCell()
    local wx, wy = screenToWorld(love.mouse.getPosition())
    local c, r, sub = worldToCell(wx, wy)
    return c, r, sub, wx, wy
end
local function halfOf(c, r, sub) return (c - 1) * 2 + (sub - 1) % 2, (r - 1) * 2 + math.floor((sub - 1) / 2) end
local function shiftDown() return love.keyboard.isDown('lshift', 'rshift') end

-- Un aviso por trazo
local function why(s, text) if text and not s.warned then s.warned = true; msg(text, 'warn') end end

local function put(s, c, r, sub)
    local ch, w = Brush.put(c, r, sub, s)
    why(s, w)
    if ch then s.changed = true; markDirty() end
end
local function erase(s, c, r, sub, wx, wy)
    if Brush.erase(c, r, sub, wx, wy, s, s.prefer) then s.changed = true; markDirty() end
end

-- ── Conectar ──────────────────────────────────────────────────────────────────
-- Primero un Activador (o un objeto fuente: la placa, la madriguera); luego, clic en lo que mueve: un objeto (puerta, inundación…) o Bloques ON/OFF (arrastrando)
local function pressLink(s, c, r, sub, wx, wy)
    local m = E.model
    if m:isSwitch(c, r) then Sel.set({ { kind = 'block', c = c, r = r } }); return end
    local src = m:sourceAt(c, r)
    if src then Sel.set({ { kind = 'entity', ref = src } }); return end
    local from = Sel.source()
    local ent = Things.KINDS.entity.at(m, c, r, sub, wx, wy)
    local t = ent and ET.get(ent.ref.type)
    if t and t.activatable then
        if not from then return msg('Conectar: elige primero un Activador ON/OFF y luego haz clic en ' .. t.label, 'warn') end
        local on = m:toggleLink(from.c, from.r, tonumber(ent.ref.props.id) or 1)
        if on and t.onLink then t.onLink(ent.ref.props) end       -- (el objeto se prepara: la inundación pasa a moverse con ON/OFF)
        s.changed = true
        msg(t.label .. ' #' .. (ent.ref.props.id or 1) .. (on and ' conectado' or ' desconectado'))
    elseif m:isSwitchBlock(c, r) then
        if not from then return msg('Conectar: elige primero un Activador ON/OFF y luego haz clic en sus bloques', 'warn') end
        local l = m:blockLinkAt(c, r)
        local mine = l and l.from[1] == from.c and l.from[2] == from.r
        s.blockPaint, s.from = mine and 'remove' or 'add', { from.c, from.r }
        s.changed = m:setBlockLink(c, r, (not mine) and s.from or nil)
    else
        Sel.clear()
        msg('Conectar: haz clic en un Activador ON/OFF', 'warn')
    end
end

-- ── Seleccionar ───────────────────────────────────────────────────────────────
-- Todos los bloques iguales que se tocan (doble clic)
local function selectSame(it)
    local m, out = E.model, {}
    local grid = it.plane == 'bg' and m.bgTiles or m.tiles
    m:flood(it.c, it.r, function(raw) return Codec.id(raw) end, function(c, r) out[#out + 1] = { kind = 'block', c = c, r = r, plane = it.plane } end, grid)
    Sel.set(out)
    msg(#out .. ' bloques iguales seleccionados')
end

local OBJECT = { entity = true, vent = true, deco = true, mini = true, spike = true, spawn = true }

local function pressSelect(s, c, r, sub, wx, wy)
    -- Asas de lo que está elegido: rutas y puntos de una entidad, entrada de una sala de puzle, esquina de un área
    local e, z = Sel.ref('entity'), Sel.ref('zone') or Sel.ref('room')
    if e then for _, h in ipairs(handlesOf(e)) do if h.col == c and h.row == r and not (e.col == c and e.row == r) then s.handle = h; return end end end
    if z and z.entry and z.entry[1] == c and z.entry[2] == r then s.entryOf = z; return end
    if z and c == z.col + z.w - 1 and r == z.row + z.h - 1 then s.areaResize = z; return end

    local items = Things.at(c, r, sub, wx, wy)
    local top = items[1]
    local now = love.timer.getTime()
    -- (doble clic en un bloque: al SOLTAR sin mover — un clic y arrastrar enseguida es moverlo —)
    if top and top.kind == 'block' and E.lastClick and now - E.lastClick.t < 0.35 and E.lastClick.c == c and E.lastClick.r == r and not shiftDown() then s.double = top end
    E.lastClick = { t = now, c = c, r = r }

    local already
    for i, it in ipairs(items) do if not already and Sel.find(it) then already = i end end
    if shiftDown() then
        -- Mayús: añadir o quitar de la selección; arrastrando, añadir lo del recuadro
        if top and OBJECT[top.kind] then Sel.toggle(top) else s.marquee = true; s.add = true; s.clickItem = top end
        return
    end
    if already then
        -- (ya elegida: arrastrar la mueve; soltar sin mover, con una sola, pasa a lo que tenga debajo)
        s.move = Sel.beginMove()
        if #E.sel == 1 and #items > 1 then s.cycle = items[already % #items + 1] elseif #E.sel > 1 then s.cycle = top end
        return
    end
    if top and OBJECT[top.kind] then
        Sel.set({ top }); s.move = Sel.beginMove()
    else
        -- (bloques, agua y zonas: un clic los elige; arrastrar desde uno sin elegir dibuja el recuadro)
        s.marquee = true; s.clickItem = top
    end
end

-- ── Pulsar, arrastrar, soltar ─────────────────────────────────────────────────
local function canvasPress(button)
    local c, r, sub, wx, wy = mouseCell()
    local m, tool = E.model, E.tool
    -- (el historial de rehacer se devuelve si el clic no cambió nada: antes, un simple clic lo perdía)
    local s = { button = button, start = { c, r, sub }, last = { c, r, sub }, changed = false, redo = E.redo }
    s.hx, s.hy = halfOf(c, r, sub)
    s.m0 = { love.mouse.getPosition() }
    E.stroke = s
    pushUndo()

    if E.paste then
        if button == 2 then E.paste = nil; return end
        local c0, r0 = Sel.pasteOrigin(E.paste, c, r)
        local out = Sel.stamp(E.paste, c0, r0)
        s.changed = #out > 0
        if s.changed then Sel.set(out); E.tool = 'select' end
        if not shiftDown() then E.paste = nil end
        return
    end
    if button == 1 and love.keyboard.isDown('lalt', 'ralt') then Brush.pickAt(c, r, sub, wx, wy); return end

    if tool == 'link' then
        if button == 1 then pressLink(s, c, r, sub, wx, wy) end
        if s.changed then markDirty() end
    elseif (tool == 'rect' or tool == 'line') then
        s.shape, s.erase, s.sub = tool, button == 2, Brush.usesSub()
        if not s.erase and (Things.AREAS[E.pick.kind] or E.pick.kind == 'spawn') then s.shape = nil; put(s, c, r, sub) end
        if not s.erase and Things.AREAS[E.pick.kind] then s.areaNew = E.pick.kind end
    elseif tool == 'fill' then
        local ch, w = Brush.fill(c, r, button == 2, s)
        why(s, w); s.changed = ch
        if ch then markDirty() end
    elseif button == 2 or tool == 'erase' then
        s.erase = true
        s.prefer = (button == 2 and tool == 'brush') and (Brush.isMini() and 'mini' or E.pick.kind) or nil
        erase(s, c, r, sub, wx, wy)
    elseif tool == 'pick' then
        if Brush.pickAt(c, r, sub, wx, wy) then Editor.setTool('brush') end
    elseif tool == 'select' then
        pressSelect(s, c, r, sub, wx, wy)
    elseif Things.AREAS[E.pick.kind] then
        if m:inBounds(c, r) and not Brush.refuses() then s.areaNew = E.pick.kind else why(s, Brush.refuses()) end
    else
        s.paint = true
        put(s, c, r, sub)
        -- Un objeto recién puesto queda elegido, y sin soltar se puede ajustar su sitio (los que se pintan a lo
        -- largo — pinchos de lluvia, decoración… — siguen saliendo al arrastrar)
        if s.placed then
            Sel.set({ s.placed })
            local k = E.pick.kind
            local paints = k == 'vent' or (k == 'entity' and ET.get(E.pick.id).paint)
            if not paints then s.paint = nil; s.move = Sel.beginMove(); s.hx, s.hy = halfOf(c, r, sub) end
        end
    end
end

local function canvasDrag()
    local s = E.stroke
    if not s then return end
    local c, r, sub, wx, wy = mouseCell()
    local same = c == s.last[1] and r == s.last[2] and sub == s.last[3]
    if s.paint or s.erase and not s.shape then
        if not same then
            -- (sin saltos aunque el ratón vaya deprisa: todas las casillas — o cuartos — entre las dos posiciones)
            local bySub = s.paint and Brush.usesSub() or s.erase
            local cells = shapeCells('line', s.last, { c, r, sub }, bySub)
            for i = 2, #cells do
                local p = cells[i]
                if s.paint then put(s, p[1], p[2], p[3] or 1) else
                    local px, py = (p[1] - 1) * T() + ((p[3] - 1) % 2 + 0.5) * T() / 2, (p[2] - 1) * T() + (math.floor((p[3] - 1) / 2) + 0.5) * T() / 2
                    erase(s, p[1], p[2], p[3], px, py)
                end
            end
        end
    elseif s.blockPaint then
        if not same and E.model:isSwitchBlock(c, r) and E.model:setBlockLink(c, r, s.blockPaint == 'add' and s.from or nil) then s.changed = true; markDirty() end
    elseif s.move then
        local hx, hy = halfOf(c, r, sub)
        -- (con casillas enteras, la diferencia de casillas: que no salte por en qué cuarto se cogió)
        local one = E.sel[1]
        local allSub = true
        for _, it in ipairs(E.sel) do local _, _, isub = Things.pos(it); if not isub then allSub = false break end end
        if one and allSub then Sel.moveTo(hx - s.hx, hy - s.hy) else Sel.moveTo((c - s.start[1]) * 2, (r - s.start[2]) * 2) end
        if c ~= s.start[1] or r ~= s.start[2] or sub ~= s.start[3] then s.moved = true end
    elseif s.marquee then
        local mx, my = love.mouse.getPosition()
        if math.abs(mx - s.m0[1]) > 5 or math.abs(my - s.m0[2]) > 5 then s.dragged = true end
    elseif s.handle then
        local e = Sel.ref('entity')
        if e then
            local h, p = s.handle, e.props[s.handle.key]
            if h.side == 'left'  and c ~= p.left  then p.left  = math.min(c, p.right); s.changed = true; markDirty() end
            if h.side == 'right' and c ~= p.right then p.right = math.max(c, p.left);  s.changed = true; markDirty() end
            if h.side == 'point' and (c ~= p.col or r ~= p.row) then p.col, p.row = c, r; s.changed = true; markDirty() end
            if h.side == 'pts' then
                local q = p[h.idx]
                if q and (c ~= q.col or r ~= q.row) then q.col, q.row = c, r; h.row = r; s.changed = true; markDirty() end
            end
            h.col = (h.side == 'left' and p.left) or (h.side == 'right' and p.right) or c
        end
    elseif s.entryOf then
        local rm = s.entryOf
        local ec, er = math.max(rm.col, math.min(rm.col + rm.w - 1, c)), math.max(rm.row, math.min(rm.row + rm.h - 1, r))
        if ec ~= rm.entry[1] or er ~= rm.entry[2] then rm.entry = { ec, er }; s.changed = true; markDirty() end
    elseif s.areaResize then
        local z, m = s.areaResize, E.model
        local A = Things.AREAS[E.sel[1].kind]
        local nw = math.max(A.minW, math.min(m.width - z.col + 1, c - z.col + 1))
        local nh = math.max(A.minH, math.min(m.height - z.row + 1, r - z.row + 1))
        if nw ~= z.w or nh ~= z.h then z.w, z.h = nw, nh; s.changed = true; markDirty() end
    end
    s.last = { c, r, sub }
end

local function canvasRelease()
    local s = E.stroke
    if not s then return end
    local c, r, sub = mouseCell()
    local m = E.model
    if s.shape then
        for _, p in ipairs(shapeCells(s.shape, s.start, { c, r, sub }, s.sub and not s.erase)) do
            if s.erase then if Brush.eraseTerrain(p[1], p[2]) then s.changed = true end
            else
                local ch, w = Brush.put(p[1], p[2], p[3] or 1, s)
                why(s, w); if ch then s.changed = true end
            end
        end
        if s.changed then markDirty() end
    elseif s.double and not s.moved and not s.dragged then
        if s.move then Sel.endMove() end
        E.lastClick = nil
        selectSame(s.double)
    elseif s.move then
        if Sel.endMove() then s.changed = true
        elseif s.cycle and not s.moved then Sel.set({ s.cycle }) end
    elseif s.marquee then
        if s.dragged then
            local found = Things.inRect(s.start[1], s.start[2], c, r)
            if s.add then Sel.add(found) else Sel.set(found) end
            if #found > 0 then msg(#E.sel .. (#E.sel == 1 and ' cosa seleccionada' or ' cosas seleccionadas')) end
        elseif s.clickItem then
            if s.add then Sel.toggle(s.clickItem) else Sel.set({ s.clickItem }) end
        elseif not s.add then Sel.clear() end
    elseif s.areaNew then
        local A = Things.AREAS[s.areaNew]
        c = math.max(1, math.min(m.width, c)); r = math.max(1, math.min(m.height, r))
        local z
        if math.abs(c - s.start[1]) < 3 and math.abs(r - s.start[2]) < 2 then
            -- Clic: una pantalla de tamaño, empezando en la celda
            z = m[A.add](m, s.start[1], s.start[2], s.start[1] + A.w - 1, s.start[2] + A.h - 1)
        else
            z = m[A.add](m, s.start[1], s.start[2], c, r)
        end
        Sel.set({ { kind = s.areaNew, ref = z } })
        Editor.setTool('select')                 -- (lo siguiente suele ser ajustarla, no crear otra)
        s.changed = true; markDirty()
        msg(A.done:format(z.id))
    end
    if s.looks then Brush.finishLooks(s); markDirty() end
    if s.changed then
        if s.erase or s.paint or s.shape then m:pruneLinks(true) end
        Sel.prune()
        if E.tool ~= 'select' and E.tool ~= 'link' and E.pick.kind ~= 'spike' and (s.paint or s.move or s.shape) then Editor.usedPick() end
    else
        table.remove(E.undo); E.redo = s.redo    -- el clic no cambió nada
    end
    E.stroke = nil
end

-- Esc a mitad de un arrastre: todo como estaba
function Editor.cancelStroke()
    local s = E.stroke
    if not s then return false end
    if s.move then Sel.moveTo(0, 0); Sel.endMove() end
    local before = table.remove(E.undo)
    if s.changed then E.model:restore(before); Sel.clear() end
    E.redo, E.stroke = s.redo, nil
    markDirty()
    return true
end

-- ── Dibujo del lienzo ─────────────────────────────────────────────────────────
-- Editando el PLANO DE FONDO, lo de delante (bloques, líquidos, entidades, decoraciones) se dibuja en un lienzo propio
-- y se pone TRANSLÚCIDO encima del plano, para ver lo que hay detrás. Sin stencil.
local FRONT_ALPHA = 0.3
local frontCanvas, fcw, fch
local function beginFront(cx, cy, cw, ch, z)
    if E.plane ~= 'bg' then return end
    if not frontCanvas or fcw ~= cw or fch ~= ch then
        if frontCanvas then frontCanvas:release() end
        frontCanvas, fcw, fch = love.graphics.newCanvas(cw, ch), cw, ch
        frontCanvas:setFilter('nearest', 'nearest')
    end
    E.frontScissor = { love.graphics.getScissor() }
    love.graphics.push('all')
    love.graphics.setCanvas(frontCanvas)
    -- (sin recorte ANTES de borrar: clear respeta el recorte, que está en píxeles de la ventana — con él puesto solo se
    -- borraba un trozo del lienzo y lo demás arrastraba los fotogramas anteriores al mover la cámara; el usuario)
    love.graphics.setScissor()
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.origin()
    love.graphics.scale(z)
end
local function endFront(cx, cy)
    if E.plane ~= 'bg' then return end
    love.graphics.pop()
    -- (pop pone el recorte con el lienzo de lo de delante aún puesto: en la ventana caía en otro sitio; se repite)
    love.graphics.setScissor()
    local sc = E.frontScissor
    if sc[1] then love.graphics.setScissor(sc[1], sc[2], sc[3], sc[4]) end
    love.graphics.push('all')
    love.graphics.origin()
    love.graphics.setBlendMode('alpha', 'premultiplied')
    love.graphics.setColor(FRONT_ALPHA, FRONT_ALPHA, FRONT_ALPHA, FRONT_ALPHA)
    love.graphics.draw(frontCanvas, cx, cy)
    love.graphics.pop()
end

local function drawCanvas()
    local cx, cy, cw, ch = canvasRect()
    local m, lv, t, z = E.model, E.level, T(), E.zoom
    ui.rect(cx, cy, cw, ch, th.canvas, 0)
    love.graphics.setScissor(cx, cy, cw, ch)
    love.graphics.push()
    love.graphics.translate(cx, cy)
    love.graphics.scale(z)

    local camX, camY = E.camX, E.camY
    local vw, vh = cw / z, ch / z
    EDITOR_VIEW = true         -- las entidades invisibles en la partida se dibujan aquí

    -- Nivel (los culls de Level usan WINDOW_W/H: se ajustan a la vista)
    local ww, wh = WINDOW_W, WINDOW_H
    WINDOW_W, WINDOW_H = vw, vh

    -- Fondo del mapa: el MISMO cielo con paralaje que en la partida (bioma, hora,
    -- profundidad y línea de superficie) para la cámara del editor, recortado al nivel
    love.graphics.setColor(0.36, 0.48, 0.62, 1)
    love.graphics.rectangle('fill', -camX, -camY, m.width * t, m.height * t)
    if lv then
        Clip.push(-camX, -camY, m.width * t, m.height * t)
        Sky.render(lv, camX, camY)
        Clip.pop()
    end

    -- El plano de fondo (una sola vez: Level:render va con noPlane), recortado al nivel como el cielo — lo que asoma
    -- fuera del mapa (la copa de un árbol en la fila de arriba) no se ve en el juego —. Editando el fondo, lo de
    -- delante va translúcido encima (beginFront / endFront)
    if lv then
        Clip.push(-camX, -camY, m.width * t, m.height * t)
        lv:renderBackPlane(camX, camY)
        Clip.pop()
    end
    beginFront(cx, cy, cw, ch, z)
    if lv then
        lv:render(camX, camY, true)
        -- Líquidos: tinte por material
        local c0, c1 = math.max(1, math.floor(camX / t) + 1), math.min(m.width, math.floor((camX + vw) / t) + 1)
        local r0, r1 = math.max(1, math.floor(camY / t) + 1), math.min(m.height, math.floor((camY + vh) / t) + 1)
        for r = r0, r1 do for c = c0, c1 do
            local liq = lv:liquidOfCell(c, r)
            if liq and liq.tint then
                love.graphics.setColor(liq.tint)
                love.graphics.rectangle('fill', (c-1)*t - camX, (r-1)*t - camY, t, t)
            end
        end end
        lv:renderVents(camX, camY)
        lv:renderFoliageBack(camX, camY)
        -- Bloques trampa: en el editor se marcan (en el juego son idénticos al original)
        love.graphics.setFont(ui.fontSm)
        for r = r0, r1 do for c = c0, c1 do
            local d = TT.get(Codec.id(m:get(c, r)))
            if d.fake then
                -- rayas en diagonal y borde discontinuo rosas, con una puertecita: "se atraviesa"
                local x, y = (c-1)*t - camX, (r-1)*t - camY
                love.graphics.setColor(1, 0.3, 0.8, 0.35)
                love.graphics.setLineWidth(3 / z)
                for k = 1, 3 do love.graphics.line(x + k*t/4, y, x, y + k*t/4); love.graphics.line(x + t, y + k*t/4, x + k*t/4, y + t) end
                love.graphics.setColor(1, 0.3, 0.8, 0.95)
                love.graphics.setLineWidth(2 / z)
                for k = 0, 3 do
                    love.graphics.line(x + k*t/4, y + 1, x + k*t/4 + t/8, y + 1)
                    love.graphics.line(x + k*t/4, y + t - 1, x + k*t/4 + t/8, y + t - 1)
                    love.graphics.line(x + 1, y + k*t/4, x + 1, y + k*t/4 + t/8)
                    love.graphics.line(x + t - 1, y + k*t/4, x + t - 1, y + k*t/4 + t/8)
                end
            end
        end end
        -- Límite de altura de las burbujas de cada vent
        for vi, vd in ipairs(m.vents) do
            local v = lv.vents[vi]
            if v and (tonumber(vd.limit) or 0) > 0 then
                local y = v.ceilingY - camY
                love.graphics.setColor(0.4, 0.9, 1, 0.9)
                love.graphics.setLineWidth(2 / z)
                for xx = v.x - camX - 30, v.x - camX + 24, 12 do love.graphics.line(xx, y, xx + 6, y) end
                love.graphics.print('límite', v.x - camX + 30, y - 8)
            end
        end
    end
    endFront(cx, cy)
    Editor.drawZones(camX, camY, t, z)
    Editor.drawRooms(camX, camY, t, z)
    Editor.drawLinks(camX, camY, t, z)
    Editor.drawAutoScroll(camX, camY, t, z)
    beginFront(cx, cy, cw, ch, z)
    for _, inst in pairs(E.instances or {}) do
        -- Si cae desde donde se colocó, se marca el recorrido hasta donde aterriza
        if inst._spawnY and math.abs(inst.y - inst._spawnY) > t * 0.5 then
            love.graphics.setColor(th.warn[1], th.warn[2], th.warn[3], 0.7)
            love.graphics.setLineWidth(2 / z)
            local x = inst.x - camX
            local y0, y1 = inst._spawnY - camY, inst.y - camY
            local dir = y1 > y0 and 1 or -1
            for yy = y0, y1 - dir * 10, dir * 12 do love.graphics.line(x, yy, x, yy + dir * 6) end
            love.graphics.circle('line', x, y0, 6)
        end
        inst:render(camX, camY)
    end
    if lv then lv:renderFoliage(camX, camY) end
    endFront(cx, cy)
    WINDOW_W, WINDOW_H = ww, wh

    -- Punto de inicio
    local ps = m.playerStart
    local pimg = img('assets/images/player/monstrito3.png')
    if pimg then
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(pimg, (ps[1]-0.5)*t - camX, (ps[2]-0.5)*t - camY, 0, PLAYER_SCALE, PLAYER_SCALE,
                           pimg:getWidth()/2, pimg:getHeight()/2)
    end
    love.graphics.setColor(th.ok[1], th.ok[2], th.ok[3], 0.9)
    love.graphics.setLineWidth(2 / z)
    love.graphics.rectangle('line', (ps[1]-1)*t - camX, (ps[2]-1)*t - camY, t, t)

    -- Línea de superficie del fondo (pestaña Nivel): arriba la superficie, abajo la profundidad
    if E.rightTab == 'level' and lv then
        local row = (m.surfaceRow and m.surfaceRow > 0) and m.surfaceRow or Sky.autoSurfaceRow(lv)
        local yy = (row - 1) * t - camY
        love.graphics.setColor(0.4, 0.85, 1, 0.9)
        love.graphics.setLineWidth(3 / z)
        for xx = -camX, m.width * t - camX, 24 do love.graphics.line(xx, yy, math.min(xx + 14, m.width * t - camX), yy) end
        love.graphics.print('Superficie (Alt + clic: moverla)' .. (m.depth and (' / ' .. (Sky.byId[m.depth] and Sky.byId[m.depth].label or m.depth)) or ''),
                            8 - camX, yy - 20 / z, 0, 1 / z, 1 / z)
    end

    -- Rejilla
    if E.grid then
        local c0 = math.max(0, math.floor(camX / t)); local c1 = math.min(m.width, math.ceil((camX + vw) / t))
        local r0 = math.max(0, math.floor(camY / t)); local r1 = math.min(m.height, math.ceil((camY + vh) / t))
        love.graphics.setLineWidth(1 / z)
        for c = c0, c1 do
            love.graphics.setColor(1, 1, 1, c % 5 == 0 and 0.16 or 0.07)
            love.graphics.line(c*t - camX, r0*t - camY, c*t - camX, r1*t - camY)
        end
        for r = r0, r1 do
            love.graphics.setColor(1, 1, 1, r % 5 == 0 and 0.16 or 0.07)
            love.graphics.line(c0*t - camX, r*t - camY, c1*t - camX, r*t - camY)
        end
    end

    -- Rutas de entidades (todas tenues; la seleccionada destacada y editable)
    love.graphics.setLineWidth(3 / z)
    local selEnt = Sel.ref('entity')
    for _, e in ipairs(m.entities) do
        local sel = (e == selEnt)
        if E.showRoutes or sel then
            for _, h in ipairs(handlesOf(e)) do
                local a = sel and 1 or 0.35
                if h.side == 'left' then
                    local p = e.props[h.key]
                    local y = (e.row - 0.5) * t - camY
                    love.graphics.setColor(th.accent[1], th.accent[2], th.accent[3], 0.8 * a)
                    love.graphics.line((p.left - 0.5) * t - camX, y, (p.right - 0.5) * t - camX, y)
                end
                if h.side == 'pts' then
                    -- Ruta por puntos: línea hacia el siguiente (y cierre al primero)
                    local nq = h.list[h.idx % #h.list + 1]
                    love.graphics.setColor(1, 0.55, 0.2, 0.8 * a)
                    love.graphics.line((h.col - 0.5) * t - camX, (h.row - 0.5) * t - camY,
                                       (nq.col - 0.5) * t - camX, (nq.row - 0.5) * t - camY)
                end
                local hx, hy = (h.col - 1) * t - camX + t * 0.2, (h.row - 1) * t - camY + t * 0.2
                love.graphics.setColor(th.accent[1], th.accent[2], th.accent[3], 0.35 * a)
                love.graphics.rectangle('fill', hx, hy, t * 0.6, t * 0.6, 6, 6)
                love.graphics.setColor(1, 1, 1, 0.9 * a)
                love.graphics.rectangle('line', hx, hy, t * 0.6, t * 0.6, 6, 6)
                if h.idx then
                    love.graphics.setFont(ui.fontSm)
                    love.graphics.print(tostring(h.idx), hx + t * 0.22, hy + t * 0.18)
                end
            end
        end
        if sel then
            -- Ayuda visual propia del tipo (p. ej. el alcance del mortero)
            local et = ET.get(e.type)
            if et and et.class.drawEditorOverlay then
                et.class.drawEditorOverlay(e.props, (e.col - 0.5) * t - camX, (e.row - 0.5) * t - camY, z,
                                           { entities = m.entities, t = t, camX = camX, camY = camY })
            end
        end
    end

    -- Lo seleccionado: velo y borde (los bloques seguidos, un solo contorno)
    do
        local cells = {}
        for _, it in ipairs(E.sel) do if it.kind == 'block' or it.kind == 'water' then cells[it.r * 65536 + it.c] = true end end
        local pulse = 0.85 + 0.15 * math.sin(love.timer.getTime() * 6)
        love.graphics.setLineWidth(2 / z)
        for _, it in ipairs(E.sel) do
            local x, y, w, h = Things.rect(it)
            x, y = x - camX, y - camY
            if x + w >= 0 and y + h >= 0 and x <= vw and y <= vh and not Things.AREAS[it.kind] then
                love.graphics.setColor(th.warn[1], th.warn[2], th.warn[3], 0.18)
                love.graphics.rectangle('fill', x, y, w, h)
                love.graphics.setColor(th.warn[1], th.warn[2], th.warn[3], pulse)
                if it.kind == 'block' or it.kind == 'water' then
                    local k = it.r * 65536 + it.c
                    if not cells[k - 1] then love.graphics.line(x, y, x, y + h) end
                    if not cells[k + 1] then love.graphics.line(x + w, y, x + w, y + h) end
                    if not cells[k - 65536] then love.graphics.line(x, y, x + w, y) end
                    if not cells[k + 65536] then love.graphics.line(x, y + h, x + w, y + h) end
                else
                    love.graphics.rectangle('line', x + 1, y + 1, w - 2, h - 2, 4, 4)
                end
            end
        end
    end

    -- Borde del mapa
    love.graphics.setLineWidth(2 / z)
    love.graphics.setColor(th.accent[1], th.accent[2], th.accent[3], 0.6)
    love.graphics.rectangle('line', -camX, -camY, m.width * t, m.height * t)

    -- Vista previa bajo el cursor
    local mx, my = love.mouse.getPosition()
    if P.overCanvas(mx, my) then
        local wx, wy = screenToWorld(mx, my)
        local c, r, sub = worldToCell(wx, wy)
        local s, tool = E.stroke, E.tool
        E.hover = { c = c, r = r, sub = sub, wx = wx, wy = wy }
        love.graphics.setLineWidth(2 / z)
        local function cellBox(cc, rr, q, mode)
            if q then love.graphics.rectangle(mode, (cc-1)*t + ((q-1) % 2) * t/2 - camX, (rr-1)*t + math.floor((q-1) / 2) * t/2 - camY, t/2, t/2)
            else love.graphics.rectangle(mode, (cc-1)*t - camX, (rr-1)*t - camY, t, t) end
        end
        if E.paste then
            local c0, r0 = Sel.pasteOrigin(E.paste, c, r)
            Editor.drawClip(E.paste, (c0 - 1) * t - camX, (r0 - 1) * t - camY, t)
            love.graphics.setLineWidth(2 / z)
            love.graphics.setColor(th.ok[1], th.ok[2], th.ok[3], 0.9)
            love.graphics.rectangle('line', (c0-1)*t - camX, (r0-1)*t - camY, E.paste.w * t, E.paste.h * t)
        elseif s and s.shape then
            local bad = s.erase
            love.graphics.setColor(bad and 1 or th.accent[1], bad and 0.3 or th.accent[2], bad and 0.3 or th.accent[3], 0.35)
            local q = s.sub and not s.erase
            for _, p in ipairs(shapeCells(s.shape, s.start, { c, r, sub }, q)) do cellBox(p[1], p[2], q and p[3], 'fill') end
        elseif s and s.marquee then
            local c0, c1, r0, r1 = math.min(s.start[1], c), math.max(s.start[1], c), math.min(s.start[2], r), math.max(s.start[2], r)
            love.graphics.setColor(th.warn[1], th.warn[2], th.warn[3], 0.15)
            love.graphics.rectangle('fill', (c0-1)*t - camX, (r0-1)*t - camY, (c1-c0+1)*t, (r1-r0+1)*t)
            love.graphics.setColor(th.warn[1], th.warn[2], th.warn[3], 0.9)
            love.graphics.rectangle('line', (c0-1)*t - camX, (r0-1)*t - camY, (c1-c0+1)*t, (r1-r0+1)*t)
        elseif s and s.areaNew then
            local c0, c1, r0, r1 = math.min(s.start[1], c), math.max(s.start[1], c), math.min(s.start[2], r), math.max(s.start[2], r)
            local col = Things.AREAS[s.areaNew].col
            love.graphics.setColor(col[1], col[2], col[3], 0.8)
            love.graphics.rectangle('line', (c0-1)*t - camX, (r0-1)*t - camY, (c1-c0+1)*t, (r1-r0+1)*t)
        elseif tool == 'brush' or tool == 'rect' or tool == 'line' or tool == 'fill' then
            local q = Brush.usesSub() and sub or nil
            local size = q and t / 2 or t
            local x = (c-1)*t - camX + (q and ((q-1) % 2) * t/2 or 0)
            local y = (r-1)*t - camY + (q and math.floor((q-1) / 2) * t/2 or 0)
            if not s then
                local A = Things.AREAS[E.pick.kind]
                if A then
                    love.graphics.setColor(A.col[1], A.col[2], A.col[3], 0.5)
                    love.graphics.rectangle('line', (c-1)*t - camX, (r-1)*t - camY, A.w * t, A.h * t)
                else Editor.drawPickThumb(E.pick, x, y, size, 0.7) end
            end
            love.graphics.setLineWidth(2 / z)
            if Brush.refuses() then love.graphics.setColor(1, 0.3, 0.3, 0.9) elseif Brush.isFake() then love.graphics.setColor(1, 0.3, 0.8, 1) else love.graphics.setColor(1, 1, 1, 0.9) end
            cellBox(c, r, q, 'line')
        else
            -- (seleccionar, borrar, conectar, cuentagotas: el contorno de lo que se va a coger)
            local it = Things.at(c, r, sub, wx, wy)[1]
            local col = tool == 'erase' and th.danger or th.text
            love.graphics.setColor(col[1], col[2], col[3], 0.9)
            if it and not Things.AREAS[it.kind] and not (s and s.move) then
                local x, y, w, h = Things.rect(it)
                love.graphics.rectangle('line', x - camX, y - camY, w, h)
            elseif not s then
                love.graphics.setColor(col[1], col[2], col[3], 0.4)
                cellBox(c, r, nil, 'line')
            end
            -- Un FALSO bajo el ratón se explica solo
            if not s and it and it.kind == 'block' then
                local real = m:realVersion(it.c, it.r)
                if real then ui.tooltip('FALSO: el jugador ve «' .. TT.get(real).label .. '», pero lo atraviesa.\nT en la paleta pone bloques falsos; aquí, clic para cambiarlo.') end
            elseif not s and it and it.kind == 'spike' and m:cell(it.c, it.r).block == m.FAKE_SPIKE_BASE then
                ui.tooltip('FALSO: parece un pincho, pero no hace daño.')
            end
        end
    else
        E.hover = nil
    end

    love.graphics.setLineWidth(1)
    love.graphics.pop()
    -- (editando el plano de fondo: un cartel en la esquina, para no confundirlo con el de delante)
    if E.plane == 'bg' then
        local label = 'PLANO DE FONDO  ·  P: volver a Delante'
        local bw = ui.fontSm:getWidth(label) + 20
        ui.rect(cx + 8, cy + 36, bw, 24, th.accentDk, 5)
        ui.text(label, cx + 8, cy + 41, th.text, ui.fontSm, bw, 'center')
    end
    love.graphics.setScissor()
    EDITOR_VIEW = false
end

-- ── Dibujos sueltos: lo elegido y lo que se va a pegar ────────────────────────
-- Miniatura de una cosa de la paleta en (x, y) de lado s
function Editor.drawPickThumb(pick, x, y, s, alpha)
    local k = pick.kind
    if k == 'block' then
        drawTileThumb(TT.get(pick.id), x, y, s)
    elseif k == 'water' then
        love.graphics.setColor(0.2, 0.5, 1, 0.55); love.graphics.rectangle('fill', x, y, s, s)
        love.graphics.setColor(0.75, 0.9, 1, 0.9); love.graphics.rectangle('fill', x, y, s, math.max(2, s / 12))
    elseif k == 'spike' then
        local im = SpikeSkins.image(E.model.spikeSkin)
        local rot = ({ [0] = 0, math.pi, -math.pi / 2, math.pi / 2 })[pick.dir or E.spikeDir]
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(im, x + s / 2, y + s / 2, rot, s / im:getWidth(), s / im:getHeight(), im:getWidth() / 2, im:getHeight() / 2)
    elseif k == 'entity' then drawEntThumb(ET.get(pick.id), x, y, s, s)
    elseif k == 'deco' then drawDecoThumb(DT.get(pick.id), x, y, s)
    elseif k == 'vent' then
        love.graphics.setColor(0.4, 0.9, 1, 1); love.graphics.setLineWidth(math.max(1, s / 20))
        love.graphics.circle('line', x + s * 0.5, y + s * 0.68, s * 0.2)
        love.graphics.circle('line', x + s * 0.32, y + s * 0.36, s * 0.12)
        love.graphics.circle('line', x + s * 0.64, y + s * 0.2, s * 0.09)
        love.graphics.setLineWidth(1)
    elseif Things.AREAS[k] then
        local a = Things.AREAS[k].col
        love.graphics.setColor(a[1], a[2], a[3], 0.2); love.graphics.rectangle('fill', x + s * 0.06, y + s * 0.2, s * 0.88, s * 0.6)
        love.graphics.setColor(a[1], a[2], a[3], 1); love.graphics.setLineWidth(math.max(1, s / 20))
        love.graphics.rectangle('line', x + s * 0.06, y + s * 0.2, s * 0.88, s * 0.6); love.graphics.setLineWidth(1)
    elseif k == 'spawn' then
        local im = img('assets/images/player/monstrito3.png')
        if im then
            local q = math.min(s / im:getWidth(), s / im:getHeight())
            love.graphics.setColor(1, 1, 1, alpha or 1)
            love.graphics.draw(im, x + s / 2, y + s / 2, 0, q, q, im:getWidth() / 2, im:getHeight() / 2)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

function Editor.drawClip(clip, x, y, t)
    local function sub(o) return ((o - 1) % 2) * t / 2, math.floor((o - 1) / 2) * t / 2 end
    for _, w in ipairs(clip.waters) do love.graphics.setColor(0.2, 0.5, 1, 0.4); love.graphics.rectangle('fill', x + w.dc * t, y + w.dr * t, t, t) end
    for _, b in ipairs(clip.blocks) do drawTileThumb(b.look and TT.byName[b.look] or TT.get(b.id), x + b.dc * t, y + b.dr * t, t) end
    for _, s in ipairs(clip.spikes) do local ox, oy = sub(s.sub); Editor.drawPickThumb({ kind = 'spike', dir = s.dir }, x + s.dc * t + ox, y + s.dr * t + oy, t / 2) end
    for _, o in ipairs(clip.objs) do
        local ox, oy, s = 0, 0, t
        if o.data.sub then ox, oy = sub(o.data.sub); s = t / 2 end
        local p = o.kind == 'mini' and { kind = 'block', id = TT.byName[o.data.kind].id } or { kind = o.kind, id = o.data.type }
        local A = Things.AREAS[o.kind]
        if A then love.graphics.setColor(A.col[1], A.col[2], A.col[3], 0.8); love.graphics.rectangle('line', x + o.dc * t, y + o.dr * t, o.data.w * t, o.data.h * t)
        else Editor.drawPickThumb(p, x + o.dc * t + ox, y + o.dr * t + oy, s) end
    end
    love.graphics.setColor(th.bg[1], th.bg[2], th.bg[3], 0.35)
    love.graphics.rectangle('fill', x, y, clip.w * t, clip.h * t)
end

P.canvasPress = canvasPress; P.canvasDrag = canvasDrag; P.canvasRelease = canvasRelease; P.drawCanvas = drawCanvas
end
