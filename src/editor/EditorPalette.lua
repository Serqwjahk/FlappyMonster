-- src/editor/EditorPalette.lua
-- PARTE de src/editor/Editor.lua: la barra de arriba, el panel izquierdo (herramientas, opciones de lo elegido y UNA
-- paleta con todo lo que se puede poner) y la barra rápida (1-9) sobre el mapa.
-- La carga Editor.lua con require(...)(E, P): añade sus funciones a la tabla E. P = lo que
-- antes eran locales del archivo y comparten las partes.
local ui       = require 'src/editor/ui'
local DT       = require('src/world/decorations/Decorations').types
local SubTiles  = require 'src/world/level/SubTiles'
local TextUtil  = require 'src/ui/TextUtil'

return function(E, P)
local TT, ET, th, LEFT, STATUS, TOP, Editor = P.TT, P.ET, P.th, P.LEFT, P.STATUS, P.TOP, P.Editor
local TOOLS, DIRS, PLANE_HELP = P.TOOLS, P.DIRS, P.PLANE_HELP
local undo, redo, listLevels, guardUnsaved, save = P.undo, P.redo, P.listLevels, P.guardUnsaved, P.save
local startPlay, Brush, Things, msg = P.startPlay, P.Brush, P.Things, P.msg

-- ── Paneles ───────────────────────────────────────────────────────────────────
-- Separador vertical entre grupos de botones de la barra superior
local function barSep(x)
    ui.rect(x, 12, 1, 22, th.border, 0)
    return x + 9
end

local function drawTopBar()
    local w = love.graphics.getWidth()
    ui.rect(0, 0, w, TOP, th.panel, 0)
    ui.rect(0, TOP - 1, w, 1, th.border, 0)
    local x = 8
    local function btn(label, bw, fn, opts)
        if ui.button(label, x, 8, bw, 30, opts) then fn() end
        x = x + bw + 4
    end
    -- Archivo
    btn('Nuevo', 62, function() guardUnsaved(function() E.modal = { kind = 'new', w = 30, h = 15 } end) end, { tooltip = 'Nivel nuevo (Ctrl+N)' })
    btn('Abrir', 62, function() guardUnsaved(function() E.modal = { kind = 'open', files = listLevels() } end) end, { tooltip = 'Abrir un nivel (Ctrl+O)' })
    btn('Guardar', 74, function() save() end, { tooltip = 'Guardar (Ctrl+S)' })
    btn('Como…', 62, function() E.modal = { kind = 'saveas', name = E.model.name } end, { tooltip = 'Guardar con otro nombre (Ctrl+Mayús+S)' })
    x = barSep(x + 4)
    -- Edición
    btn('Deshacer', 80, undo, { disabled = #E.undo == 0, tooltip = 'Ctrl+Z' })
    btn('Rehacer', 76, redo, { disabled = #E.redo == 0, tooltip = 'Ctrl+Y' })
    x = barSep(x + 4)
    -- Vista
    btn('Rejilla', 64, function() E.grid = not E.grid end, { active = E.grid, tooltip = 'Mostrar la rejilla (G)' })
    btn('Rutas', 62, function() E.showRoutes = not E.showRoutes end, { active = E.showRoutes, tooltip = 'Mostrar las rutas de todos los objetos (H)' })
    btn('−', 30, function() E.zoom = math.max(0.1, E.zoom / 1.25) end, { tooltip = 'Alejar (−)' })
    if ui.button(string.format('%d%%', math.floor(E.zoom * 100 + 0.5)), x, 8, 56, 30, { tooltip = 'Zoom al 100% (0)' }) then E.zoom = 1 end
    x = x + 60
    btn('+', 30, function() E.zoom = math.min(3, E.zoom * 1.25) end, { tooltip = 'Acercar (+)' })
    x = barSep(x + 4)
    -- Plano que se edita: Delante / Fondo (P). (Con la ventana estrecha, un solo botón: Fondo encendido o apagado)
    local bg = E.plane == 'bg'
    if w >= 1180 then
        btn('Delante', 66, function() Editor.setPlane('front') end, { active = not bg, font = ui.fontSm, tooltip = PLANE_HELP })
        btn('Fondo', 58, function() Editor.setPlane('bg') end, { active = bg, font = ui.fontSm, tooltip = PLANE_HELP })
    else
        btn('Fondo', 60, function() Editor.setPlane(bg and 'front' or 'bg') end, { active = bg, font = ui.fontSm, tooltip = PLANE_HELP })
    end

    -- Nivel abierto (centro) y acciones de la derecha
    local right = w - 132 - 4 - 84 - 38
    local on = E.musicOn
    if ui.button('', right, 8, 34, 30, { active = on, tooltip = on and 'Música del editor: encendida' or 'Música del editor: apagada' }) then Editor.toggleMusic() end
    -- (una nota: la fuente no la tiene)
    ui.setColor(on and th.text or th.muted)
    love.graphics.ellipse('fill', right + 13, 28, 4, 3); love.graphics.ellipse('fill', right + 22, 26, 4, 3)
    love.graphics.rectangle('fill', right + 15, 15, 2, 13); love.graphics.rectangle('fill', right + 24, 13, 2, 13)
    love.graphics.polygon('fill', right + 15, 15, right + 26, 13, right + 26, 17, right + 15, 19)
    local name = (E.model.name and E.model.name ~= '') and E.model.name or 'Sin nombre'
    local file = E.model.path and E.model.path:match('[^/]+$') or 'sin guardar'
    local title = name .. '  ·  ' .. file .. (E.unsaved and '  •' or '')
    if right - x > 60 then ui.label(title, x + 10, 8, right - x - 20, E.unsaved and th.warn or th.muted, 30) end
    if ui.button('Ayuda', right + 38, 8, 80, 30, { tooltip = 'Atajos de teclado (F1)', hint = 'F1' }) then E.modal = { kind = 'help' } end
    if ui.button('Probar', w - 132, 8, 124, 30, { color = th.accentDk, hint = 'F5', tooltip = 'Juega este nivel. F10 vuelve al editor.' }) then startPlay() end
end

-- ── Iconos de las herramientas ────────────────────────────────────────────────
local ICON = {}
local function L(...) love.graphics.line(...) end
function ICON.select(x, y) love.graphics.polygon('fill', x + 4, y + 1, x + 4, y + 16, x + 8, y + 12, x + 14, y + 12) end
function ICON.brush(x, y) love.graphics.setLineWidth(4); L(x + 15, y + 2, x + 7, y + 10); love.graphics.setLineWidth(1); love.graphics.circle('fill', x + 5, y + 13, 3.5) end
function ICON.rect(x, y) love.graphics.setLineWidth(2); love.graphics.rectangle('line', x + 2, y + 4, 14, 10); love.graphics.setLineWidth(1) end
function ICON.line(x, y) love.graphics.setLineWidth(2); L(x + 3, y + 15, x + 15, y + 3); love.graphics.setLineWidth(1) end
function ICON.fill(x, y) love.graphics.polygon('fill', x + 8, y + 2, x + 15, y + 9, x + 8, y + 16, x + 1, y + 9); love.graphics.circle('fill', x + 16, y + 14, 2) end
function ICON.erase(x, y) love.graphics.setLineWidth(3); L(x + 4, y + 4, x + 14, y + 14); L(x + 14, y + 4, x + 4, y + 14); love.graphics.setLineWidth(1) end
function ICON.pick(x, y) love.graphics.setLineWidth(3); L(x + 3, y + 15, x + 10, y + 8); love.graphics.setLineWidth(1); love.graphics.circle('fill', x + 12, y + 5, 4) end
function ICON.link(x, y)
    love.graphics.setLineWidth(2); love.graphics.circle('line', x + 5, y + 12, 4); love.graphics.circle('line', x + 13, y + 5, 4)
    L(x + 7, y + 10, x + 11, y + 7); love.graphics.setLineWidth(1)
end

-- ── Paleta ────────────────────────────────────────────────────────────────────
-- UNA sola, con todo. Cada pestaña es para qué sirve la cosa, no dónde la guarda el archivo: el respiradero está con
-- los mecanismos, la zona de jefe con los jefes, los pinchos con los peligros y el inicio con la meta.
local TABS = { { 'all', 'Todo' }, { 'blocks', 'Bloques' }, { 'danger', 'Peligros' }, { 'enemies', 'Enemigos' }, { 'bosses', 'Jefes' },
               { 'mech', 'Mecanismos' }, { 'items', 'Objetos' }, { 'deco', 'Decoración' }, { 'goal', 'Inicio y meta' }, { 'flappy', 'Flappy' } }
local TAB_OF_TILE = { Peligros = 'danger', Mecanismos = 'mech', Objetivos = 'goal', Flappy = 'flappy' }
local TAB_OF_ENT = { Enemigos = 'enemies', Jefes = 'bosses', Trampas = 'danger', Mecanismos = 'mech', Directores = 'mech', Objetos = 'items', Flappy = 'flappy' }
-- Orden de las secciones dentro de la paleta entera
local SECTION_ORD = {}
for i, n in ipairs({ 'Inicio y meta', 'Terreno', 'Plataformas', 'Líquidos', 'Peligros', 'Trampas', 'Enemigos', 'Jefes', 'Mecanismos', 'Objetos', 'Directores', 'Flappy' }) do SECTION_ORD[n] = i end

local function paletteItems()
    local items, flappy = {}, E.model.flappy
    local function add(it) items[#items + 1] = it end
    add({ pick = { kind = 'spawn' }, label = 'Inicio del jugador', cat = 'Inicio y meta', tab = 'goal', tip = 'Inicio del jugador\nDonde aparece (uno por nivel): un clic lo mueve ahí' })
    for _, t in ipairs(TT.list) do
        -- (los falsos no salen aparte: son el modificador «Falso» de su bloque; el vacío es el borrador)
        if not t.editorHide and not t.fake and t.id ~= TILE_EMPTY and (not t.flappyOnly or flappy) then
            local water = t.id == TILE_WATER
            local pick = water and { kind = 'water' } or { kind = 'block', id = t.id }
            local cat = t.category == 'Objetivos' and 'Inicio y meta' or t.category
            local mini, fake = SubTiles.isKind(t.name), E.model.fakeVersion(t.id) ~= nil
            add({ pick = pick, label = t.label, cat = cat, tab = TAB_OF_TILE[t.category] or 'blocks', mini = mini, fake = fake,
                  words = (mini and ' mini' or '') .. (fake and ' falso falsa' or ''),
                  tip = water and 'Agua\nSobre una casilla vacía la llena; sobre un bloque lo sumerge (una plataforma bajo el agua, p. ej.)'
                      or string.format('%s\nColisión: %s%s · Material: %s%s', t.label,
                                       ({ solid = 'sólida', oneway = 'solo desde arriba', none = 'ninguna' })[t.collision] or t.collision,
                                       t.dropThrough and ' (se baja agachado)' or '', t.mat.label,
                                       (mini or fake) and ('\nTiene versión: ' .. (mini and 'mini (M)' or '') .. (mini and fake and ' y ' or '') .. (fake and 'falsa (T)' or '')) or '') })
        end
    end
    add({ pick = { kind = 'spike' }, label = 'Pinchos', cat = 'Peligros', tab = 'danger', fake = true, words = ' falso pua púa',
          tip = 'Pinchos\nVan en cuartos de casilla. X los gira; T los hace falsos (no hacen daño)' })
    local seen = {}
    for _, t in ipairs(ET.list) do
        local v = t.variant
        -- (editorHide: automáticos, no se colocan; lo exclusivo de Flappy — flappyOnly —, solo en los niveles Flappy)
        if not (v and seen[v.group]) and not t.editorHide and (not t.flappyOnly or flappy) then
            local it = { pick = { kind = 'entity', id = t.name }, label = t.label, cat = t.category, tab = TAB_OF_ENT[t.category] or 'mech',
                         tip = t.label .. (t.description and ('\n' .. t.description) or '') }
            if v then
                seen[v.group] = true
                it.variants, it.group, it.label = ET.variants[v.group], v.group, v.groupLabel or t.label
                it.tip = it.label .. (t.description and ('\n' .. t.description) or '') .. '\n' .. (v.prop or 'Versión') .. ': elige arriba (X gira)'
            end
            add(it)
        end
    end
    add({ pick = { kind = 'zone' }, label = 'Zona de jefe', cat = 'Jefes', tab = 'bosses',
          tip = 'Zona de jefe\nArrastra para crearla (un clic = una pantalla, 20×11). La cámara se queda fija en ella y nadie sale hasta vencer al jefe' })
    add({ pick = { kind = 'room' }, label = 'Sala de puzle', cat = 'Mecanismos', tab = 'mech', words = ' room reinicio aplastador',
          tip = 'Sala de puzle\nArrastra para crearla (un clic = una pantalla, 20×11). Su Botón de reinicio la deja como al empezar, sin tocar las demás; al entrar, su entrada pasa a ser donde se reaparece' })
    add({ pick = { kind = 'vent' }, label = 'Respiradero', cat = 'Mecanismos', tab = 'mech', words = ' vent oxigeno burbujas',
          tip = 'Respiradero de oxígeno\nSus burbujas recargan el aire bajo el agua. Va en un cuarto de casilla' })
    for _, t in ipairs(DT.list) do
        add({ pick = { kind = 'deco', id = t.name }, label = t.label, cat = 'Decoración · ' .. t.category, tab = 'deco', ord = 100 + DT.categoryOrder(t.category),
              tip = t.label .. (t.placement == 'sub' and ' (cuarto de casilla)' or ' (casilla)') .. (t.plane == 'bg' and '\nVa siempre al plano de fondo' or '') })
    end
    -- Apagado en el plano de fondo (y por qué)
    if E.plane == 'bg' then
        for _, it in ipairs(items) do
            it.off = Brush.refuses(it.pick) ~= nil
            if it.off then it.tip = it.tip .. '\nNo puede ir en el plano de fondo (P: volver a Delante)' end
        end
    end
    -- Pestaña y búsqueda (sin tildes ni mayúsculas; al buscar se mira en TODO)
    local q, out = E.search or '', {}
    for _, it in ipairs(items) do
        local ok
        if q ~= '' then ok = TextUtil.matches(q, it.label .. ' ' .. it.cat .. (it.words or '')) else ok = E.tab == 'all' or it.tab == E.tab end
        if ok then out[#out + 1] = it end
    end
    local cats, order = {}, {}
    for _, it in ipairs(out) do
        if not cats[it.cat] then cats[it.cat] = {}; order[#order+1] = it.cat end
        table.insert(cats[it.cat], it)
    end
    local function ord(c) return cats[c][1].ord or SECTION_ORD[c] or 50 end
    table.sort(order, function(a, b)
        local oa, ob = ord(a), ord(b)
        if oa ~= ob then return oa < ob end
        return a < b
    end)
    return cats, order
end
E.paletteItems = paletteItems          -- (el arnés: todo lo que se puede poner sale en la paleta)

local function isPicked(it)
    if E.pick.kind ~= it.pick.kind then return false end
    if it.variants then
        for _, n in ipairs(it.variants) do if E.pick.id == n then return true end end
        return false
    end
    return E.pick.id == it.pick.id
end

-- Elegir algo para poner (desde la paleta, la barra rápida o el cuentagotas): si la herramienta no pone nada, el pincel
function Editor.choose(pick)
    E.pick, E.paste = pick, nil
    local t = E.tool
    if t ~= 'brush' and t ~= 'rect' and t ~= 'line' and t ~= 'fill' or (t == 'fill' and pick.kind ~= 'block' and pick.kind ~= 'water') then Editor.setTool('brush') end
end

-- ── Barra rápida (1-9) ────────────────────────────────────────────────────────
-- Se llena sola con lo que se USA (no con lo que se mira); una casilla fijada (Ctrl + número) no cambia. Con sus
-- modificadores: «Ladrillo mini» y «Ladrillo» son dos casillas. Se recuerda entre sesiones.
local function samePick(s) return s and s.kind == E.pick.kind and s.id == E.pick.id and (s.mini or false) == (Brush.isMini() or false)
                                  and (s.fake or false) == (Brush.isFake() or false) and (s.kind ~= 'spike' or s.dir == E.spikeDir) end
local function slotNow() return { kind = E.pick.kind, id = E.pick.id, props = E.pick.props, mini = Brush.isMini() or false, fake = Brush.isFake() or false,
                                  dir = E.pick.kind == 'spike' and E.spikeDir or nil, used = love.timer.getTime() } end

local function saveHotbar()
    local out = {}
    for i = 1, 9 do
        local s = E.hotbar[i]
        -- (los bloques, por su nombre; los ajustes copiados con el cuentagotas valen para esta sesión)
        out[i] = s and { kind = s.kind, id = s.kind == 'block' and TT.get(s.id).name or s.id, mini = s.mini, fake = s.fake, dir = s.dir, pin = s.pin } or false
    end
    E.setPref('hotbar', out)
end
function Editor.loadHotbar()
    E.hotbar = {}
    for i, s in ipairs(type(E.pref('hotbar')) == 'table' and E.pref('hotbar') or {}) do
        if type(s) == 'table' and i <= 9 then
            local ok = ({ spike = true, water = true, vent = true, zone = true, room = true, spawn = true })[s.kind]
                or (s.kind == 'block' and TT.byName[s.id]) or (s.kind == 'entity' and ET.get(s.id)) or (s.kind == 'deco' and DT.get(s.id))
            if ok then
                E.hotbar[i] = { kind = s.kind, id = s.kind == 'block' and TT.byName[s.id].id or s.id, mini = s.mini == true, fake = s.fake == true,
                                dir = s.kind == 'spike' and (tonumber(s.dir) or 0) or nil, pin = s.pin == true, used = -10 + i * 0.1 }
            end
        end
    end
end
function Editor.usedPick()
    for i = 1, 9 do if samePick(E.hotbar[i]) then E.hotbar[i].used = love.timer.getTime(); return end end
    local best
    for i = 1, 9 do
        local s = E.hotbar[i]
        if not s then best = i; break end
        if not s.pin and (not best or s.used < E.hotbar[best].used) then best = i end
    end
    if best then E.hotbar[best] = slotNow(); saveHotbar() end
end
function Editor.useSlot(i)
    local s = E.hotbar[i]
    if not s then return msg('Casilla ' .. i .. ' vacía: Ctrl+' .. i .. ' guarda ahí lo elegido') end
    E.mini, E.fake = s.mini, s.fake
    if s.dir then E.spikeDir = s.dir end
    Editor.choose({ kind = s.kind, id = s.id, props = s.props })
end
function Editor.pinSlot(i)
    for k = 1, 9 do if k ~= i and samePick(E.hotbar[k]) then E.hotbar[k] = nil end end
    E.hotbar[i] = slotNow(); E.hotbar[i].pin = true; saveHotbar()
    msg(Brush.label() .. ' fijado en el ' .. i)
end

function Editor.drawHotbar()
    local cx, cy, cw, ch = P.canvasRect()
    local s, gap = 42, 4
    local w = 9 * s + 8 * gap + 12
    if cw < w + 20 then E.hudHotbar = nil; return end
    local x, y = math.floor(cx + (cw - w) / 2), cy + ch - s - 20
    E.hudHotbar = { x, y, w, s + 12 }
    ui.rect(x, y, w, s + 12, { th.panel[1], th.panel[2], th.panel[3], 0.92 }, 8)
    for i = 1, 9 do
        local bx, by = x + 6 + (i - 1) * (s + gap), y + 6
        local q = E.hotbar[i]
        local sel = q and samePick(q) and E.tool ~= 'select' and E.tool ~= 'erase'
        local hov = ui.inside(bx, by, s, s)
        ui.rect(bx, by, s, s, sel and th.accentDk or (hov and th.hover or th.panel2), 5)
        if q then
            local d = q.mini and 11 or 7
            Editor.drawPickThumb(q, bx + d, by + d, s - 2 * d)
            if q.fake then love.graphics.setColor(1, 0.3, 0.8, 1); love.graphics.rectangle('line', bx + d - 2, by + d - 2, s - 2 * d + 4, s - 2 * d + 4) end
        end
        if sel or (q and q.pin) then ui.rect(bx, by, s, s, sel and th.accent or th.warn, 5, 'line') end
        ui.text(tostring(i), bx + 3, by + 1, th.muted, ui.fontSm)
        if hov then
            if q then
                local e, m0, f0 = E.pick, E.mini, E.fake
                E.mini, E.fake = q.mini, q.fake
                local n = Brush.label(q)
                E.pick, E.mini, E.fake = e, m0, f0
                ui.tooltip(n .. '\nTecla ' .. i .. (q.pin and ' · fijado' or '') .. ' · Clic derecho: vaciar')
            else ui.tooltip('Vacía: se llena con lo que uses. Ctrl+' .. i .. ' fija aquí lo elegido') end
            if ui.state.pressed then Editor.useSlot(i); ui.state.consumed = true end
            if ui.state.rpressed then E.hotbar[i] = nil; saveHotbar() end
        end
    end
end

-- ── Opciones de lo elegido ────────────────────────────────────────────────────
function Editor.toggleMini()
    if not Brush.canMini() then return msg(Brush.label() .. ' no tiene versión mini', 'warn') end
    E.mini = not E.mini
    msg(Brush.label())
end
function Editor.toggleFake()
    if not Brush.canFake() then return msg(Brush.label() .. ' no tiene versión falsa', 'warn') end
    E.fake = not E.fake
    msg(Brush.label())
end

local function drawOptions(x, y, w)
    local pick = E.pick
    ui.rect(x, y, 44, 44, th.panel2, 6)
    local d = Brush.isMini() and 13 or 6
    Editor.drawPickThumb(pick, x + d, y + d, 44 - 2 * d)
    if Brush.isFake() then love.graphics.setColor(1, 0.3, 0.8, 1); love.graphics.rectangle('line', x + d - 2, y + d - 2, 48 - 2 * d, 48 - 2 * d) end
    ui.label(Brush.label(), x + 52, y, w - 52, th.text, 18)
    local bw = (w - 52 - 4) / 2
    local mini, fake = Brush.canMini(), Brush.canFake()
    if ui.button('Mini', x + 52, y + 20, bw, 24, { active = Brush.isMini(), disabled = not mini, font = ui.fontSm, hint = 'M',
        tooltip = 'Pone el mismo bloque en un cuarto de casilla' }) then Editor.toggleMini() end
    if ui.button('Falso', x + 56 + bw, y + 20, bw, 24, { active = Brush.isFake(), disabled = not fake, font = ui.fontSm, hint = 'T',
        tooltip = pick.kind == 'spike' and 'Pinchos falsos: se ven igual, pero no hacen daño' or 'Bloque falso: el jugador lo ve igual que el de verdad, pero lo atraviesa. En el editor se marca con rayas rosas' }) then Editor.toggleFake() end
    y = y + 50
    if Brush.isFake() then
        local real = pick.kind == 'block' and TT.get(pick.id) or nil
        local txt = pick.kind == 'spike' and 'El jugador ve pinchos, pero no hacen daño.'
            or (real and (real.collision == 'none' or real.category == 'Peligros')) and 'El jugador ve «' .. real.label .. '», pero no le hace nada.'
            or 'El jugador ve «' .. real.label .. '», pero lo atraviesa: para pasadizos y trampas.'
        y = y + ui.hint(txt, x, y, w, { 1, 0.3, 0.8 }) + 6
    end
    if pick.kind == 'spike' then
        local dw = (w - 12) / 4
        for i, dd in ipairs(DIRS) do
            if ui.button(dd[2], x + (i - 1) * (dw + 4), y, dw, 24, { active = E.spikeDir == dd[1], font = ui.fontSm, tooltip = 'Hacia dónde apunta (X gira)' }) then E.spikeDir = dd[1] end
        end
        y = y + 30
    end
    local vs = pick.kind == 'entity' and ET.variantsOf(pick.id)
    if vs then
        local cur = ET.get(pick.id)
        ui.text((cur.variant.prop or 'Versión') .. '  (X gira)', x, y, th.muted, ui.fontSm); y = y + 16
        local vw = (w - (#vs - 1) * 4) / #vs
        for i, n in ipairs(vs) do
            local vt = ET.get(n)
            if ui.button(vt.variant.label, x + (i - 1) * (vw + 4), y, vw, 26, { active = n == pick.id, font = ui.fontSm }) then
                E.variantPick[vt.variant.group] = n
                Editor.choose({ kind = 'entity', id = n })
            end
        end
        y = y + 32
    end
    return y
end

local function drawPalette(x, y, w, bottom)
    -- Buscador y pestañas
    local q, qch = ui.textField('search', E.search or '', x, y, w - 30, 30, 'Buscar en todo…  (/)')
    if qch then E.search = q; ui.state.scroll['pal'] = 0 end
    if ui.button('×', x + w - 26, y, 26, 26, { disabled = E.search == '', tooltip = 'Quitar la búsqueda' }) then E.search = '' end
    y = y + 32
    local tx = x
    for _, t in ipairs(TABS) do
        if t[1] ~= 'flappy' or E.model.flappy then
            local tw = ui.fontSm:getWidth(t[2]) + 12
            if tx + tw > x + w then tx = x; y = y + 25 end
            if ui.button(t[2], tx, y, tw, 22, { active = E.tab == t[1] and E.search == '', font = ui.fontSm }) then E.tab = t[1]; E.search = ''; ui.state.scroll['pal'] = 0 end
            tx = tx + tw + 3
        end
    end
    y = y + 30

    local cats, order = paletteItems()
    local cell, gap, labelH = 61, 5, 24
    local cols = math.floor((w - 10 + gap) / (cell + gap))
    -- Alto del contenido (con las categorías plegadas o no)
    local contentH = 0
    for _, c in ipairs(order) do
        contentH = contentH + ui.SECTION_H + 6
        if ui.state.sections['pal_' .. c] ~= false then contentH = contentH + math.ceil(#cats[c] / cols) * (cell + labelH + gap) + 4 end
    end
    local areaH = bottom - y
    local yy = ui.beginScroll('pal', x - 4, y, w + 8, areaH, contentH)
    if #order == 0 then ui.text('Nada coincide con la búsqueda.', x, yy + 4, th.muted, ui.fontSm) end
    for _, c in ipairs(order) do
        local _, catDef = ET.categoryOrder(c)
        local hy, open = yy, nil
        yy, open = ui.section('pal_' .. c, c, x, yy, w - 8, tostring(#cats[c]))
        if catDef and ui.inside(x, hy, w - 10, ui.SECTION_H) then ui.tooltip(catDef.description) end
        if open then
            for i, it in ipairs(cats[c]) do
                local bx = x + ((i - 1) % cols) * (cell + gap)
                local by = yy + math.floor((i - 1) / cols) * (cell + labelH + gap)
                if by + cell + labelH >= y and by <= bottom then           -- (lo que no se ve no se dibuja: son cientos)
                    local sel = isPicked(it)
                    local hov = ui.inside(bx, by, cell, cell + labelH)
                    ui.rect(bx, by, cell, cell + labelH, sel and th.accentDk or ((hov and not it.off) and th.hover or th.panel2), 6)
                    if sel then ui.rect(bx, by, cell, cell + labelH, th.accent, 6, 'line') end
                    local shown = it.pick
                    if it.variants then shown = { kind = 'entity', id = sel and E.pick.id or E.variantPick[it.group] or it.variants[1] } end
                    Editor.drawPickThumb(shown, bx + 9, by + 5, cell - 18)
                    -- (puntitos: tiene mini — azul — o falso — rosa —)
                    if it.mini then ui.rect(bx + cell - 9, by + 4, 5, 5, th.accent, 1) end
                    if it.fake then ui.rect(bx + cell - 9, by + 11, 5, 5, { 1, 0.3, 0.8 }, 1) end
                    -- (nombre en hasta dos líneas, centrado en la franja de abajo)
                    local fh = ui.fontSm:getHeight()
                    local _, lines = ui.fontSm:getWrap(it.label, cell - 4)
                    local nl = math.min(2, #lines)
                    for k = 1, nl do
                        ui.text((lines[k]:gsub('%s+$', '')) .. ((k == 2 and #lines > 2) and '…' or ''), bx + 2, by + cell - 6 + (2 - nl) * fh / 2 + (k - 1) * fh, it.off and th.muted or th.text, ui.fontSm, cell - 4 + 8, 'center')
                    end
                    if it.off then ui.rect(bx, by, cell, cell + labelH, { th.panel[1], th.panel[2], th.panel[3], 0.7 }, 6) end   -- (apagado)
                    if hov then
                        ui.tooltip(it.tip or it.label)
                        if ui.state.pressed then
                            ui.state.consumed = true
                            if it.off then msg(Brush.refuses(it.pick) or 'No puede ir en el plano de fondo', 'warn')
                            else Editor.choose({ kind = shown.kind, id = shown.id }) end
                        end
                    end
                end
            end
            yy = yy + math.ceil(#cats[c] / cols) * (cell + labelH + gap) + 4
        end
    end
    ui.endScroll()
end

local function drawLeftPanel()
    local h = love.graphics.getHeight()
    ui.rect(0, TOP, LEFT, h - TOP - STATUS, th.panel, 0)
    ui.rect(LEFT - 1, TOP, 1, h - TOP - STATUS, th.border, 0)
    local x, w = 10, LEFT - 20
    local y = TOP + 8
    local bw = (w - 12) / 4
    for i, t in ipairs(TOOLS) do
        local bx, by = x + ((i - 1) % 4) * (bw + 4), y + math.floor((i - 1) / 4) * 46
        local on = E.tool == t.id
        if ui.button('', bx, by, bw, 42, { active = on, tooltip = t.label .. '  (' .. t.key:upper() .. ')\n' .. t.help }) then Editor.setTool(t.id) end
        ui.setColor(on and th.text or th.muted)
        ICON[t.id](bx + bw / 2 - 9, by + 5)
        ui.text(t.short or t.label, bx, by + 26, on and th.text or th.muted, ui.fontSm, bw, 'center')
        ui.text(t.key:upper(), bx + 4, by + 2, th.muted, ui.fontSm)
    end
    y = y + 2 * 46 + 4
    -- Seleccionar y borrar: sobre qué actúan
    if E.tool == 'select' or E.tool == 'erase' then
        ui.text('Actúa sobre', x, y + 5, th.muted, ui.fontSm)
        local fx, fw = x + 80, (w - 80 - 8) / 3
        for i, g in ipairs(Things.GROUPS) do
            local on = E.filter[g[1]] ~= false
            if ui.button(g[2], fx + (i - 1) * (fw + 4), y, fw, 24, { active = on, font = ui.fontSm, tooltip = 'Clic: ' .. (on and 'no tocar ' or 'tocar también ') .. g[2]:lower() }) then
                E.filter[g[1]] = not on
            end
        end
        y = y + 32
    end
    y = drawOptions(x, y, w)
    drawPalette(x, y, w, h - STATUS - 6)
end

P.drawTopBar = drawTopBar; P.drawLeftPanel = drawLeftPanel
end
