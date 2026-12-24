-- src/editor/EditorDialogs.lua
-- PARTE de src/editor/Editor.lua: los diálogos (abrir, guardar, confirmar) y las herramientas de zonas de jefe y cámara automática.
-- La carga Editor.lua con require(...)(E, P): añade sus funciones a la tabla E. P = lo que
-- antes eran locales del archivo y comparten las partes.
local ui       = require 'src/editor/ui'
local Model    = require 'src/editor/EditorModel'

return function(E, P)
local Sel = P.Sel
local th, Editor, LEVELS_DIR, msg, setModel, save = P.th, P.Editor, P.LEVELS_DIR, P.msg, P.setModel, P.save

-- ── Diálogos ──────────────────────────────────────────────────────────────────
local function drawModal()
    local md = E.modal
    if not md then return end
    local sw, sh = love.graphics.getDimensions()
    love.graphics.setColor(0, 0, 0, 0.55)
    love.graphics.rectangle('fill', 0, 0, sw, sh)
    local w, h = 460, 200
    if md.kind == 'open' then w, h = math.min(sw - 80, 660), math.min(sh - 80, 180 + #md.files * 34) end
    if md.kind == 'help' then w, h = 860, 610 end
    if md.kind == 'texts' then w, h = math.min(sw - 60, 980), math.min(sh - 60, 620) end
    local x, y = (sw - w) / 2, (sh - h) / 2
    ui.rect(x, y, w, h, th.panel, 8)
    ui.rect(x, y, w, h, th.border, 8, 'line')
    local close = function() E.modal = nil end

    if md.kind == 'texts' then Editor.drawTexts(md, x, y, w, h)
    elseif md.kind == 'confirm' then
        ui.text('Atención', x + 20, y + 16, th.warn, ui.fontLg)
        ui.text(md.text, x + 20, y + 52, th.text, ui.font, w - 40)
        if ui.button('Descartar cambios', x + w - 290, y + h - 50, 160, 32, { textColor = th.danger }) then E.modal = nil; md.onYes() end
        if ui.button('Cancelar', x + w - 120, y + h - 50, 100, 32) then close() end
    elseif md.kind == 'recover' then
        ui.text('Copia de seguridad', x + 20, y + 16, th.warn, ui.fontLg)
        ui.text('El editor se cerró con cambios sin guardar. ¿Recuperarlos?', x + 20, y + 52, th.text, ui.font, w - 40)
        if ui.button('Recuperar', x + w - 290, y + h - 50, 160, 32) then E.recover() end
        if ui.button('Descartar', x + w - 120, y + h - 50, 100, 32, { textColor = th.danger }) then E.clearAutosave(); close() end
    elseif md.kind == 'open' then
        ui.text('Abrir nivel', x + 20, y + 16, th.text, ui.fontLg)
        -- BUSCADOR (el usuario: "no lo logro encontrar"): por archivo y por nombre (español e inglés), sin tildes ni
        -- mayúsculas; tiene el foco al abrir — se escribe directamente —; las flechas y Intro siguen funcionando
        -- (vuelve con los filtros y el texto de la última vez: E.openPrefs)
        if md.query == nil then
            local pr = E.openPrefs()
            md.query = pr.query
            md.filters = md.filters or { world = pr.filters.world, mode = pr.filters.mode, boss = pr.filters.boss }
            ui.state.focus = 'open_search'
        end
        local q0 = md.query
        md.query = ui.textField('open_search', md.query, x + 170, y + 16, w - 190, 40, 'Buscar nivel…')
        if ui.state.focus == nil and not ui.state.pressed then ui.state.focus = 'open_search' end
        -- FILTROS (aislar): ISLA (el mundo de la historia), MODO y solo los de JEFE. Clic = el siguiente; Mayús + clic =
        -- el anterior; el primero de la vuelta es "todas"
        md.filters = md.filters or {}
        local fl = md.filters
        local worlds, modes = E.filterOptions()
        local function cycle(list, cur)
            local back = love.keyboard.isDown('lshift', 'rshift')
            local i = 0
            for k, v in ipairs(list) do if v == cur then i = k end end
            i = back and (i - 1) or (i + 1)
            if i < 0 then i = #list end
            return list[i]                                        -- (0 o #list + 1 → nil: todas)
        end
        local Lang = require 'src/core/Lang'
        local wName = fl.world == E.NO_WORLD and 'Otros'
            or fl.world and (Lang.has('story.world.' .. fl.world) and Lang('story.world.' .. fl.world) or fl.world) or 'Todas'
        local mDef = fl.mode and require('src/world/modes/Modes').get(fl.mode)
        local fy = y + 66
        local changed = false
        if ui.button('Isla: ' .. wName, x + 20, fy, 250, 28, { align = 'left', active = fl.world ~= nil }) then fl.world = cycle(worlds, fl.world); changed = true end
        if ui.button('Modo: ' .. (mDef and mDef.label or 'Todos'), x + 280, fy, 210, 28, { align = 'left', active = fl.mode ~= nil }) then fl.mode = cycle(modes, fl.mode); changed = true end
        if ui.button(fl.boss and 'Solo jefes: sí' or 'Solo jefes: no', x + 500, fy, w - 520, 28, { active = fl.boss == true }) then fl.boss = not fl.boss or nil; changed = true end
        -- QUITAR FILTROS: los tres y el texto, de un clic
        local any = fl.world ~= nil or fl.mode ~= nil or fl.boss ~= nil or md.query ~= ''
        if ui.button('Quitar filtros', x + 20, y + h - 46, 150, 30, { disabled = not any, tooltip = 'Isla, modo, jefes y el texto del buscador' }) and any then
            fl.world, fl.mode, fl.boss = nil, nil, nil
            md.query = ''
            changed = true
        end
        if md.query ~= q0 or changed then E.saveOpenPrefs(fl, md.query) end
        local view = E.filterLevels(md.files, md.query, fl)
        if md.query ~= q0 or changed then md.sel = 1; ui.state.scroll['open'] = 0 end
        ui.text(#view .. ' de ' .. #md.files .. ' niveles  ·  flechas o rueda  ·  Mayús + clic: filtro anterior', x + 170, y + 46, th.muted, ui.fontSm)
        -- Lista con scroll (caben muchos niveles)
        local top, areaH = y + 104, h - 104 - 60
        local contentH = #view * 34
        md.sel = math.max(1, math.min(#view, md.sel or 1))
        local keys = ui.state.keys
        if keys['down'] then md.sel = math.min(#view, md.sel + 1) end
        if keys['up'] then md.sel = math.max(1, md.sel - 1) end
        if keys['down'] or keys['up'] then          -- (que la seleccionada se vea)
            local off = ui.state.scroll['open'] or 0
            local sy = (md.sel - 1) * 34
            if sy < off then off = sy elseif sy + 28 > off + areaH then off = sy + 28 - areaH end
            ui.state.scroll['open'] = off
        end
        local open = function(f)
            local m, err = Model.load(f)
            if m then E.modal = nil; setModel(m, f) else msg(err, 'error') end
        end
        local yy = ui.beginScroll('open', x + 16, top, w - 32, areaH, contentH)
        for i, f in ipairs(view) do
            local file = f:match('[^/]+$')
            local name = md.files.names and md.files.names[f]
            local label = (name and name ~= '' and name ~= file:gsub('%.json$', '')) and (file .. '   —   ' .. name) or file
            local meta = md.files.meta and md.files.meta[f]
            if meta and meta.guess then                 -- (isla adivinada: no está en Worlds ni en Worlds.MEMBERS)
                local wk = 'story.world.' .. meta.world
                label = label .. '   (por el fondo: ' .. (Lang.has(wk) and Lang(wk) or meta.world) .. ')'
            end
            if ui.button(label, x + 20, yy, w - 48, 28, { align = 'left', active = (i == md.sel) }) then open(f) end
            yy = yy + 34
        end
        ui.endScroll()
        if #md.files == 0 then ui.text('No hay niveles en ' .. LEVELS_DIR, x + 20, top, th.muted)
        elseif #view == 0 then ui.text('Ningún nivel coincide' .. (md.query ~= '' and (' con «' .. md.query .. '»') or '') .. ' (mira los filtros)', x + 20, top, th.muted) end
        if keys['return'] and view[md.sel] then open(view[md.sel]) end
        if ui.button('Cancelar', x + w - 120, y + h - 46, 100, 30) then close() end
    elseif md.kind == 'saveas' then
        ui.text('Guardar como', x + 20, y + 16, th.text, ui.fontLg)
        ui.text(LEVELS_DIR .. '/', x + 20, y + 66, th.muted)
        ui.state.focus = ui.state.focus or 'saveas'
        md.name = ui.textField('saveas', md.name or '', x + 120, y + 60, w - 200, 40)
        md.name = md.name:gsub('[^%w%-_]', '')
        ui.text('.json', x + w - 72, y + 66, th.muted)
        -- Ya existe: avisa y hay que pulsar Guardar otra vez con el mismo nombre (antes lo pisaba sin preguntar,
        -- también los niveles de la historia)
        local target = LEVELS_DIR .. '/' .. md.name .. '.json'
        local exists = #md.name > 0 and target ~= E.model.path and love.filesystem.getInfo(target) ~= nil
        if exists then
            local story = false
            for _, wd in ipairs(require('src/story/Worlds').LIST) do
                for _, id in ipairs(wd.levels) do if id == md.name then story = true end end
                if wd.boss == md.name or wd.bonus == md.name then story = true end
            end
            ui.text((story and 'Es un nivel de la HISTORIA. ' or '') .. 'Ya existe: ' .. (md.confirm == md.name
                and 'pulsa Guardar para SOBRESCRIBIRLO.' or 'pulsa Guardar dos veces para sobrescribirlo.'),
                x + 20, y + 112, th.warn)
        end
        local go = ui.button('Guardar', x + w - 230, y + h - 50, 100, 32) or ui.state.keys['return']
        if go and exists and md.confirm ~= md.name then md.confirm = md.name; go = false end
        if go and #md.name > 0 then
            E.modal = nil; ui.state.focus = nil
            if E.model.name == nil or E.model.name == '' or E.model.name == 'nuevo' then E.model.name = md.name end
            save(LEVELS_DIR .. '/' .. md.name .. '.json')
        end
        if ui.button('Cancelar', x + w - 120, y + h - 50, 100, 32) then close(); ui.state.focus = nil end
    elseif md.kind == 'help' then
        ui.text('Atajos de teclado', x + 20, y + 16, th.text, ui.fontLg)
        local cols = {
            { 'Herramientas', { { 'V', 'Seleccionar' }, { 'B  R  L  F', 'Pincel, rectángulo, línea, relleno' }, { 'E / clic der.', 'Borrar' },
                                { 'I / Alt+clic', 'Copiar lo que hay bajo el ratón' }, { 'K', 'Conectar Activadores' }, { '1 … 9', 'Barra rápida (Ctrl: fijar)' },
                                { '/', 'Buscar en la paleta' } } },
            { 'Lo elegido en la paleta', { { 'M', 'Mini: un cuarto de casilla' }, { 'T', 'Falso: se ve, pero no está' }, { 'X', 'Girar / cambiar de versión' },
                                           { 'P', 'Plano: Delante / Fondo' } } },
            { 'Archivo y prueba', { { 'Ctrl+N / O', 'Nuevo / abrir' }, { 'Ctrl+S', 'Guardar (Mayús: como…)' }, { 'F5', 'Probar el nivel' },
                                    { 'Mayús+F5', 'Probar desde el ratón' }, { 'F10', 'Volver al editor (probando)' } } },
            { 'Selección', { { 'Arrastrar', 'Mover / recuadro para varias' }, { 'Mayús+clic', 'Añadir o quitar' }, { 'Doble clic', 'Bloques iguales que se tocan' },
                             { 'Clic otra vez', 'Lo que hay debajo' }, { 'Ctrl+A', 'Todo' }, { 'Ctrl+C / X / V', 'Copiar / cortar / pegar' }, { 'Ctrl+D', 'Duplicar' },
                             { 'Flechas', 'Empujar una casilla' }, { 'Supr', 'Eliminar' }, { 'Esc', 'Cancelar / soltar la selección' } } },
            { 'Vista', { { 'Rueda', 'Zoom' }, { '+ / − / 0', 'Acercar / alejar / 100%' }, { 'Inicio', 'Ver el nivel entero' }, { 'W A S D', 'Mover la vista (y flechas)' },
                         { 'Espacio+arrastrar', 'Mover la vista (o botón central)' }, { 'G / H / N', 'Rejilla / rutas / minimapa' }, { 'Ctrl+Z / Y', 'Deshacer / rehacer' } } },
        }
        local cw = (w - 60) / 2
        local ys = { y + 52, y + 52 }
        for i, c in ipairs(cols) do
            local col = i <= 3 and 1 or 2
            local cx, cy = x + 20 + (col - 1) * (cw + 20), ys[col]
            ui.text(c[1], cx, cy, th.accent, ui.fontSm); cy = cy + 18
            for _, k in ipairs(c[2]) do
                ui.rect(cx, cy, 130, 21, th.bg, 4)
                ui.text(k[1], cx, cy + 3, th.text, ui.fontSm, 130, 'center')
                ui.text(k[2], cx + 140, cy + 3, th.muted, ui.fontSm, cw - 140)
                cy = cy + 24
            end
            ys[col] = cy + 12
        end
        if ui.button('Cerrar', x + w - 120, y + h - 46, 100, 30) then close() end
    elseif md.kind == 'new' then
        ui.text('Nivel nuevo', x + 20, y + 16, th.text, ui.fontLg)
        md.w = ui.number('Ancho (casillas)', md.w, x + 20, y + 60, w - 40, { kind = 'int', min = 8, max = 400 })
        md.h = ui.number('Alto (casillas)', md.h, x + 20, y + 92, w - 40, { kind = 'int', min = 6, max = 200 })
        if ui.button('Crear', x + w - 230, y + h - 50, 100, 32) then
            E.modal = nil; setModel(Model.new(md.w, md.h, 'nuevo'), nil)
            E.newW, E.newH = md.w, md.h
        end
        if ui.button('Cancelar', x + w - 120, y + h - 50, 100, 32) then close() end
    end
    ui.state.consumed = true
end

-- ── Zonas de jefe ─────────────────────────────────────────────────────────────
-- Dibujo en el lienzo: área (roja), encuadre de la cámara (una pantalla
-- centrada, como en el juego), asa de tamaño y enlace con sus jefes.
local function dashedRect(x, y, w, h, dash)
    for xx = x, x + w - dash, dash * 2 do
        love.graphics.line(xx, y, math.min(xx + dash, x + w), y)
        love.graphics.line(xx, y + h, math.min(xx + dash, x + w), y + h)
    end
    for yy = y, y + h - dash, dash * 2 do
        love.graphics.line(x, yy, x, math.min(yy + dash, y + h))
        love.graphics.line(x + w, yy, x + w, math.min(yy + dash, y + h))
    end
end

-- Conexiones bloque ON/OFF → objeto activable: línea de puntos amarilla del
-- bloque al objeto (al centro de su área si la tiene; roja si no existe)
function Editor.drawLinks(camX, camY, t, zoom)
    local m = E.model
    local swSel = Sel.source()
    local byId = {}
    for _, f in ipairs(m:activatables()) do byId[tonumber(f.props.id) or 1] = f end
    love.graphics.setLineWidth(2 / zoom)
    for _, l in ipairs(m.links or {}) do
        local x0, y0 = (l.col - 0.5) * t - camX, (l.row - 0.5) * t - camY
        local f = byId[l.to]
        local sel = swSel and swSel.c == l.col and swSel.r == l.row
        if f then
            local cr = type(f.props.corner) == 'table' and f.props.corner or { col = f.col, row = f.row }
            local x1 = ((f.col - 1) + cr.col) / 2 * t - camX
            local y1 = ((f.row - 1) + cr.row) / 2 * t - camY
            love.graphics.setColor(1, 0.85, 0.2, sel and 1 or 0.6)
            local dx, dy = x1 - x0, y1 - y0
            local len = math.sqrt(dx * dx + dy * dy)
            for k = 0, len - 1, 14 / zoom do
                local a, b = k / len, math.min(1, (k + 7 / zoom) / len)
                love.graphics.line(x0 + dx * a, y0 + dy * a, x0 + dx * b, y0 + dy * b)
            end
            love.graphics.circle('fill', x1, y1, 4 / zoom)
        else
            love.graphics.setColor(1, 0.3, 0.3, 0.9)
        end
        love.graphics.rectangle('line', x0 - t / 2 + 2, y0 - t / 2 + 2, t - 4, t - 4)
        love.graphics.print('#' .. l.to, x0 - t / 2 + 4, y0 - t / 2 + 2, 0, 1 / zoom, 1 / zoom)
    end
    -- Bloques ON/OFF → su activador (cian: conectado; tenue: el más cercano)
    if E.tool == 'link' then
        for rr = 1, m.height do
            for cc = 1, m.width do
                if m:isSwitchBlock(cc, rr) then
                    local src, implicit = m:blockSource(cc, rr)
                    if src then
                        local sel = swSel and swSel.c == src[1] and swSel.r == src[2]
                        love.graphics.setColor(0.3, 0.9, 1, implicit and 0.25 or (sel and 0.95 or 0.6))
                        love.graphics.line((cc - 0.5) * t - camX, (rr - 0.5) * t - camY, (src[1] - 0.5) * t - camX, (src[2] - 0.5) * t - camY)
                    end
                end
            end
        end
    end
    if swSel then
        love.graphics.setColor(th.warn[1], th.warn[2], th.warn[3], 1)
        love.graphics.rectangle('line', (swSel.c - 1) * t - camX, (swSel.r - 1) * t - camY, t, t)
    end
    love.graphics.setLineWidth(1)
    love.graphics.setColor(1, 1, 1, 1)
end

-- Las salas de puzle: el marco azul, su número y su entrada (donde se reaparece y adonde lleva el reinicio)
function Editor.drawRooms(camX, camY, t, zoom)
    love.graphics.setFont(ui.fontSm)
    for _, rm in ipairs(E.model.rooms) do
        local sel = Sel.find({ kind = 'room', ref = rm }) ~= nil
        local x, y, w, h = (rm.col - 1) * t - camX, (rm.row - 1) * t - camY, rm.w * t, rm.h * t
        love.graphics.setColor(0.3, 0.6, 1, sel and 0.14 or 0.06)
        love.graphics.rectangle('fill', x, y, w, h)
        -- (con un borde oscuro debajo: el azul solo se perdía sobre el cielo)
        love.graphics.setLineWidth((sel and 8 or 7) / zoom)
        love.graphics.setColor(0.03, 0.1, 0.3, 0.85)
        love.graphics.rectangle('line', x, y, w, h)
        love.graphics.setLineWidth((sel and 4 or 3) / zoom)
        love.graphics.setColor(0.35, 0.65, 1, 1)
        love.graphics.rectangle('line', x, y, w, h)
        local label = 'SALA DE PUZLE #' .. rm.id
        love.graphics.setColor(0, 0, 0, 0.7)
        love.graphics.rectangle('fill', x + 4, y + 4, ui.fontSm:getWidth(label) + 12, 20)
        love.graphics.setColor(0.55, 0.8, 1, 1)
        love.graphics.print(label, x + 10, y + 7)
        -- La entrada: una flecha hacia el suelo de su casilla
        if rm.entry then
            local ex, ey = (rm.entry[1] - 1) * t - camX, (rm.entry[2] - 1) * t - camY
            love.graphics.setColor(0.35, 0.65, 1, sel and 0.55 or 0.3)
            love.graphics.rectangle('fill', ex, ey, t, t)
            love.graphics.setColor(1, 1, 1, sel and 1 or 0.8)
            love.graphics.setLineWidth(2 / zoom)
            love.graphics.rectangle('line', ex, ey, t, t)
            love.graphics.rectangle('fill', ex + t * 0.42, ey + t * 0.15, t * 0.16, t * 0.35)
            love.graphics.polygon('fill', ex + t * 0.25, ey + t * 0.5, ex + t * 0.75, ey + t * 0.5, ex + t * 0.5, ey + t * 0.85)
        end
        if sel then
            love.graphics.setColor(0.35, 0.65, 1, 0.5)
            love.graphics.rectangle('fill', x + w - t + t * 0.2, y + h - t + t * 0.2, t * 0.6, t * 0.6)
            love.graphics.setColor(1, 1, 1, 0.9)
            love.graphics.rectangle('line', x + w - t + t * 0.2, y + h - t + t * 0.2, t * 0.6, t * 0.6)
        end
    end
    love.graphics.setLineWidth(1)
    love.graphics.setColor(1, 1, 1, 1)
end

function Editor.drawZones(camX, camY, t, zoom)
    local m = E.model
    love.graphics.setFont(ui.fontSm)
    for _, z in ipairs(m.bossZones) do
        local sel = Sel.find({ kind = 'zone', ref = z }) ~= nil
        local x, y, w, h = (z.col - 1) * t - camX, (z.row - 1) * t - camY, z.w * t, z.h * t
        love.graphics.setColor(1, 0.2, 0.25, sel and 0.16 or 0.09)
        love.graphics.rectangle('fill', x, y, w, h)
        love.graphics.setLineWidth((sel and 4 or 3) / zoom)
        love.graphics.setColor(1, 0.3, 0.3, sel and 1 or 0.75)
        love.graphics.rectangle('line', x, y, w, h)
        -- Lo que enseñará la cámara (1280x720 centrado)
        local cw, ch = 1280, 720
        love.graphics.setLineWidth(2 / zoom)
        love.graphics.setColor(1, 1, 1, 0.35)
        dashedRect(x + (w - cw) / 2, y + (h - ch) / 2, cw, ch, 16)
        -- Etiqueta
        local bosses = m:bossesOf(z)
        local label = 'ZONA DE JEFE #' .. z.id .. (#bosses == 0 and '  (sin jefe)' or '')
        love.graphics.setColor(0, 0, 0, 0.7)
        love.graphics.rectangle('fill', x + 4, y + 4, ui.fontSm:getWidth(label) / 1 + 12, 20)
        love.graphics.setColor(1, 0.4, 0.4, 1)
        love.graphics.print(label, x + 10, y + 7)
        -- Asa de tamaño
        if sel then
            love.graphics.setColor(1, 0.3, 0.3, 0.5)
            love.graphics.rectangle('fill', x + w - t + t * 0.2, y + h - t + t * 0.2, t * 0.6, t * 0.6)
            love.graphics.setColor(1, 1, 1, 0.9)
            love.graphics.rectangle('line', x + w - t + t * 0.2, y + h - t + t * 0.2, t * 0.6, t * 0.6)
        end
        -- Enlace zona → jefes
        love.graphics.setColor(1, 0.4, 0.4, sel and 0.9 or 0.5)
        for _, e in ipairs(bosses) do
            love.graphics.line(x + 10, y + 24, (e.col - 0.5) * t - camX, (e.row - 0.5) * t - camY)
            love.graphics.circle('line', (e.col - 0.5) * t - camX, (e.row - 0.5) * t - camY, t * 0.55)
        end
    end
    love.graphics.setLineWidth(1)
end

-- ── Cámara automática ─────────────────────────────────────────────────────────
function Editor.drawAutoScroll(camX, camY, t, zoom)
    local a = E.model.autoScroll
    if not a then return end
    local m = E.model
    local H = m.height * t
    local sx = (a.startCol - 1) * t - camX
    local endCol = (a.endCol > 0) and math.min(a.endCol, m.width) or m.width
    local ex = endCol * t - camX
    love.graphics.setLineWidth(3 / zoom)
    -- Ventana inicial (verde) y final (amarilla)
    love.graphics.setColor(0.3, 1, 0.5, 0.12)
    love.graphics.rectangle('fill', sx, -camY, a.width * t, H)
    love.graphics.setColor(0.3, 1, 0.5, 0.9)
    love.graphics.rectangle('line', sx, -camY, a.width * t, H)
    love.graphics.setColor(1, 0.85, 0.2, 0.9)
    love.graphics.rectangle('line', ex - a.width * t, -camY, a.width * t, H)
    love.graphics.line(ex, -camY, ex, -camY + H)
    -- Flechas del recorrido
    love.graphics.setColor(0.3, 1, 0.5, 0.5)
    for xx = sx + a.width * t + t, ex - t, t * 4 do
        love.graphics.line(xx, -camY + H / 2, xx + t, -camY + H / 2)
        love.graphics.line(xx + t, -camY + H / 2, xx + t * 0.6, -camY + H / 2 - t * 0.35)
        love.graphics.line(xx + t, -camY + H / 2, xx + t * 0.6, -camY + H / 2 + t * 0.35)
    end
    love.graphics.setFont(ui.fontSm)
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle('fill', sx + 4, -camY + 4, 260, 20)
    love.graphics.setColor(0.3, 1, 0.5, 1)
    love.graphics.print(string.format('CÁMARA AUTOMÁTICA  ·  %d px/s', a.speed), sx + 10, -camY + 7)
    love.graphics.setLineWidth(1)
end

P.drawModal = drawModal
end
