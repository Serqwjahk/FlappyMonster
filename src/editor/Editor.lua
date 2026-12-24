-- src/editor/Editor.lua
-- Editor de niveles de FlappyMonster.  Uso:  love . --editor [assets/levels/x.json]
--
-- Corre dentro del propio juego: usa los mismos catálogos (src/world/tiles/Tiles.lua,
-- src/world/entities/Entities.lua), el mismo dibujo y los mismos assets, así que todo
-- tile, material o entidad nuevo aparece aquí solo. "Probar" (F5) juega el
-- nivel en el mismo proceso y F10 vuelve al editor.

local ui       = require 'src/editor/ui'
local Model    = require 'src/editor/EditorModel'
local Tiles    = require 'src/world/tiles/Tiles'
local Entities = require 'src/world/entities/Entities'
local Level    = require 'src/world/level/Level'
local DT       = require('src/world/decorations/Decorations').types
local Music     = require 'src/audio/Music'

local Codec, TT, ET, Props = Tiles.codec, Tiles.types, Entities.types, Entities.props
local th = ui.theme

local Editor = {}
local G = {}                 -- callbacks originales del juego (modo prueba)
local E = {}                 -- estado del editor
local P = {}        -- locales de archivo que comparten las partes (ver abajo "Partes")
local canvasPress, canvasDrag, canvasRelease, drawCanvas, drawTopBar, drawLeftPanel, drawRightPanel, drawStatus      -- (de las partes: se rellenan al cargarlas)
local drawModal      -- (de las partes: se rellenan al cargarlas)

local TOP, LEFT, RIGHT, STATUS = 46, 292, 330, 26
local LEVELS_DIR = 'assets/levels'
local PLAYTEST   = 'editor_playtest.json'
local T = function() return TILE_PX end

-- ── Herramientas ──────────────────────────────────────────────────────────────
-- GENERALES: valen para cualquier cosa del nivel (EditorThings). Hasta la 0.6.58 había siete «capas» (Bloques, Agua,
-- Pinchos, Entidades, Decoración, Especial, Mini bloques), cada una con su selección y su borrador (el usuario,
-- 2026-12-24: «un verdadero buen editor tendría botones generales»; docs/design/level-editor-rework.md).
local TOOLS = {
    { id='select', label='Seleccionar', short='Elegir', key='v', help='Clic en cualquier cosa: la elige y se edita a la derecha. Arrastra para moverla; arrastra desde un hueco para elegir varias. Mayús añade; doble clic en un bloque elige todos los iguales que toca; otro clic en el mismo sitio, lo que hay debajo.' },
    { id='brush',  label='Pincel',      key='b', help='Pone lo elegido en la paleta (arrastra para seguir). Clic derecho borra. Alt + clic copia lo que haya bajo el ratón.' },
    { id='rect',   label='Rectángulo',  short='Rect.', key='r', help='Arrastra para llenar un rectángulo con lo elegido. Con el clic derecho, lo vacía.' },
    { id='line',   label='Línea',       key='l', help='Arrastra para trazar una línea recta con lo elegido.' },
    { id='fill',   label='Relleno',     key='f', help='Cambia toda la zona seguida de casillas iguales (bloques y agua).' },
    { id='erase',  label='Borrar',      key='e', help='Borra lo de más arriba, sea lo que sea. Al arrastrar solo borra más cosas de la misma clase que la primera: quitando bloques no te llevas a los enemigos.' },
    { id='pick',   label='Cuentagotas', short='Copiar', key='i', help='Elige lo que hay bajo el ratón, con sus ajustes, para poner más igual. También Alt + clic con el pincel.' },
    { id='link',   label='Conectar',    key='k', help='Clic en un Activador ON/OFF y luego en lo que mueve: una puerta, una inundación, Bloques ON/OFF… Otro clic en lo mismo lo desconecta.' },
}
local TOOL_BY_ID, TOOL_BY_KEY = {}, {}
for _, t in ipairs(TOOLS) do TOOL_BY_ID[t.id], TOOL_BY_KEY[t.key] = t, t end
local PLANE_HELP = 'Plano que se edita (P). Delante: el escenario del juego. Fondo: bloques y decoraciones detrás '
    .. 'de todo, sin colisión, más oscuros y con la sombra de lo de delante (solo bloques y decoración; '
    .. 'lo de delante se ve translúcido).'
local DIRS = { { 0, 'Arriba' }, { 1, 'Abajo' }, { 2, 'Izq.' }, { 3, 'Der.' } }
local DIR_ARROW = { [0] = '^', [1] = 'v', [2] = '<', [3] = '>' }

local function msg(s, kind) E.msg, E.msgKind, E.msgT = s, kind or 'ok', 4 end

function Editor.setTool(id)
    if id == 'link' and E.plane == 'bg' then return msg('En el plano de fondo no hay nada que conectar (P: volver a Delante)', 'warn') end
    E.tool = id
    if id ~= 'select' and id ~= 'link' then E.Sel.clear() end
    if id ~= 'select' then E.paste = nil end
end

-- El PLANO que se edita: 'front' (delante, el de siempre) o 'bg' (el plano de fondo, src/world/level/BackPlane.lua).
-- En el fondo solo hay bloques y decoración.
function Editor.setPlane(p)
    if p == E.plane then return end
    E.plane = p
    E.Sel.clear()
    if p == 'bg' then
        if E.tool == 'link' then E.tool = 'select' end
        if E.pick.kind ~= 'block' and E.pick.kind ~= 'deco' then E.pick = { kind = 'block', id = TILE_SOLID } end
        msg('Editando el plano de FONDO (P: volver a Delante)')
    else
        msg('Editando el plano de delante')
    end
end

-- ── Utilidades ────────────────────────────────────────────────────────────────

local function canvasRect()
    local w, h = love.graphics.getDimensions()
    return LEFT, TOP, w - LEFT - RIGHT, h - TOP - STATUS
end

local function screenToWorld(mx, my)
    local cx, cy = canvasRect()
    return E.camX + (mx - cx) / E.zoom, E.camY + (my - cy) / E.zoom
end

local function worldToCell(wx, wy)
    local t = T()
    local c, r = math.floor(wx / t) + 1, math.floor(wy / t) + 1
    local sx = math.floor((wx % t) / (t / 2))
    local sy = math.floor((wy % t) / (t / 2))
    return c, r, sy * 2 + sx + 1          -- subcelda: 1 TL, 2 TR, 3 BL, 4 BR
end

local function lineCells(c0, r0, c1, r1)
    local cells = {}
    local dc, dr = math.abs(c1 - c0), -math.abs(r1 - r0)
    local sc, sr = c0 < c1 and 1 or -1, r0 < r1 and 1 or -1
    local err = dc + dr
    while true do
        cells[#cells+1] = { c0, r0 }
        if c0 == c1 and r0 == r1 then break end
        local e2 = 2 * err
        if e2 >= dr then err = err + dr; c0 = c0 + sc end
        if e2 <= dc then err = err + dc; r0 = r0 + sr end
    end
    return cells
end

-- Imágenes para miniaturas (cache)
local imgCache = {}
local function img(path)
    if imgCache[path] == nil then
        local ok, i = pcall(love.graphics.newImage, path)
        imgCache[path] = ok and i or false
    end
    return imgCache[path] or nil
end

-- Versión con colores invertidos (miniatura del jefe espejo)
local invCache = {}
local function imgInv(path)
    if invCache[path] == nil then
        local ok, d = pcall(love.image.newImageData, path)
        if ok then
            d:mapPixel(function(_, _, r, g, b, a) return 1 - r, 1 - g, 1 - b, a end)
            invCache[path] = love.graphics.newImage(d)
            invCache[path]:setFilter('nearest', 'nearest')
        else
            invCache[path] = false
        end
    end
    return invCache[path] or nil
end
local function entThumb(t)
    local path = t.editor and t.editor.sprite or ''
    return (t.editor and t.editor.invert) and imgInv(path) or img(path)
end


local function drawImageFit(i, x, y, w, h, flipY)
    if not i then return end
    local s = math.min(w / i:getWidth(), h / i:getHeight())
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(i, x + w / 2, y + h / 2, 0, s, flipY and -s or s, i:getWidth() / 2, i:getHeight() / 2)
end

-- Miniatura de una entidad: su dibujo propio (editor.draw) o su sprite
local function drawEntThumb(t, x, y, w, h, flipY)
    if t.editor and t.editor.draw then
        local s = math.min(w, h)
        -- (en blanco: el color que quedaba puesto era el del fondo de la casilla de la paleta y los dibujos propios
        -- — pez globo, piraña, topo, planta… — salían teñidos de oscuro)
        love.graphics.setColor(1, 1, 1, 1)
        t.editor.draw(x + (w - s) / 2, y + (h - s) / 2, s)
        love.graphics.setColor(1, 1, 1, 1)
    elseif t.editor and t.editor.frameW then
        -- Hoja de animación (editor.frameW): solo el primer cuadro
        local i = entThumb(t)
        if not i then return end
        local fw, fh = t.editor.frameW, i:getHeight()
        t._thumbQuad = t._thumbQuad or love.graphics.newQuad(0, 0, fw, fh, i:getWidth(), fh)
        local sc = math.min(w / fw, h / fh)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(i, t._thumbQuad, x + w / 2, y + h / 2, 0, sc, flipY and -sc or sc, fw / 2, fh / 2)
    else
        drawImageFit(entThumb(t), x, y, w, h, flipY)
    end
end

local function drawTileThumb(def, x, y, s)
    if def.draw or def.texture or def.color then
        TT.drawTile(def, { x = x, y = y, size = s, time = love.timer.getTime() })
    elseif def.name == 'empty' then
        ui.rect(x, y, s, s, th.bg, 0)
        love.graphics.setColor(th.danger[1], th.danger[2], th.danger[3], 0.6)
        love.graphics.line(x + 6, y + 6, x + s - 6, y + s - 6)
    else
        local c = def.editorColor or { 0.5, 0.5, 0.5 }
        love.graphics.setColor(c[1], c[2], c[3], c[4] or 1)
        love.graphics.rectangle('fill', x, y, s, s)
    end
end

-- Miniatura de una decoración usando su propio draw (anclada abajo-centro)
local decoThumbs = {}
local function drawDecoThumb(t, x, y, s)
    local d = decoThumbs[t.name]
    if not d then
        d = DT.instantiate(DT.normalize({ type = t.name, col = 1, row = 1, sub = 3 }))
        decoThumbs[t.name] = d
    end
    d.animT = d.animT + love.timer.getDelta()
    if t.update then t.update(d, love.timer.getDelta()) end
    local k = (t.editor and t.editor.previewScale) or (t.placement == 'sub' and 1.0 or 0.4)
    k = k * s / 64
    local sx, sy, sw, sh = love.graphics.getScissor()
    love.graphics.intersectScissor(x, y, s, s)
    love.graphics.push()
    love.graphics.translate(x + s / 2, y + s)
    love.graphics.scale(k)
    -- (previewLift: px que se sube el dibujo — lo que cuelga y es más largo que su casilla —)
    t.draw(d, 0, -((t.editor and t.editor.previewLift) or 0))
    love.graphics.pop()
    love.graphics.setScissor(sx, sy, sw, sh)
end

-- ── Modelo / historial ────────────────────────────────────────────────────────
local function markDirty() E.levelDirty = true; E.unsaved = true; E.autoDirty = true end

local function pushUndo()
    table.insert(E.undo, E.model:snapshot())
    if #E.undo > 200 then table.remove(E.undo, 1) end
    E.redo = {}
end

local function undo()
    if #E.undo == 0 then return msg('Nada que deshacer', 'warn') end
    table.insert(E.redo, E.model:snapshot())
    E.model:restore(table.remove(E.undo))
    E.Sel.clear(); markDirty(); msg('Deshecho')
end

local function redo()
    if #E.redo == 0 then return msg('Nada que rehacer', 'warn') end
    table.insert(E.undo, E.model:snapshot())
    E.model:restore(table.remove(E.redo))
    E.Sel.clear(); markDirty(); msg('Rehecho')
end

local function rebuild()
    local t0 = love.timer.getTime()
    local ok, lvl = pcall(E.model.buildLevel, E.model)
    if not ok then msg('Error al construir el nivel: ' .. tostring(lvl), 'error'); E.levelDirty = false; return end
    E.level = lvl
    -- Instancias de entidades para dibujarlas tal cual en el juego (asentadas)
    E.instances = {}
    for i, e in ipairs(E.model.entities) do
        local inst = Entities.create(Model.deepcopy(e))
        if inst then
            inst._spawnY = inst.y
            if inst.wantsLevel then inst.levelRef = lvl end           -- (p. ej. el Congelador: dónde se apoya)
            if inst.tryAttach then inst:tryAttach(lvl) end        -- trepadores: pegados a su pared/techo
            if not inst.flying then
                for _ = 1, 240 do inst:fall(lvl, 1 / 60); if inst.onGround then break end end
            end
            E.instances[i] = inst
        end
    end
    E.warnings = E.model:validate()
    E.levelDirty = false
    E.mapDirty = true                                  -- (el minimapa)
    E.rebuildCost, E.rebuiltAt = love.timer.getTime() - t0, love.timer.getTime()
end

local function setModel(m, path)
    E.model = m
    E.undo, E.redo = {}, {}
    E.stroke, E.paste = nil, nil
    E.Sel.clear()
    E.unsaved = false
    E.levelDirty = true
    E.camX, E.camY, E.zoom = -40, -40, 0.75
    E.newW, E.newH, E.newLeft, E.newTop = m.width, m.height, false, false
    rebuild()
    msg(path and ('Abierto ' .. path) or 'Nivel nuevo')
end

-- Niveles de la carpeta (con su nombre, para la lista de "Abrir"). Los que
-- empiezan por _ (p. ej. el de "Probar") no se ofrecen.
local function listLevels()
    local out = {}
    for _, f in ipairs(love.filesystem.getDirectoryItems(LEVELS_DIR)) do
        if f:match('%.json$') and not f:match('^_') and f ~= 'editor_playtest.json' then
            out[#out+1] = LEVELS_DIR .. '/' .. f
        end
    end
    table.sort(out, function(a, b) return a:lower() < b:lower() end)
    local names, search = {}, {}
    for _, path in ipairs(out) do
        local ok, d = pcall(function() return require('libs/json').decode(love.filesystem.read(path)) end)
        names[path] = ok and type(d) == 'table' and d.name or nil
        search[path] = path:match('[^/]+$') .. ' ' .. (names[path] or '') .. ' ' .. (ok and type(d) == 'table' and d.name_en or '')
    end
    out.names, out.search = names, search
    out.meta = {}
    for _, path in ipairs(out) do out.meta[path] = E.levelMeta(path) end
    return out
end

-- ── FILTROS del diálogo "Abrir" (el usuario, 2026-10-29: aislar por isla, por modo y los de jefe) ──────────────
-- La ficha de cada nivel sale de lo que ya calcula el juego: LevelCatalog.info (los modos que admite, los jefes) y
-- la ISLA = el mundo al que PERTENECE (el usuario, 2026-10-30: "no filtra por la isla a la que pertenecen, sino por el
-- fondo que usan"): Worlds.worldOf — el de la historia (niveles, jefe, bonus, secretos) o, fuera de ella, la tabla
-- Worlds.MEMBERS —. Solo si no está en ninguna, se ADIVINA por el fondo (BACKGROUND_WORLD, y si no la isla de arte del
-- fondo llevada al mundo: ISLE_WORLD) y la lista lo dice ("(por el fondo)"); sin fondo ni tabla: "Otros".
-- Se guarda por archivo y fecha: abrir el diálogo otra vez no vuelve a cargar los niveles.
local ISLE_WORLD = { pradera = 'pradera', costa = 'costa', fortaleza = 'fortaleza', nieve = 'nieve', cueva = 'cuevas',
                     volcan = 'final', jungla = 'jungla' }
local BACKGROUND_WORLD = { frozen_coast = 'costa_helada' }      -- (fondos con mundo propio sin isla de arte propia)
E.NO_WORLD = '_otros'                                           -- (la opción "Otros" del filtro Isla: sin isla)
local metaCache = {}
function E.levelMeta(path)
    local info = love.filesystem.getInfo(path)
    local key = path .. '|' .. tostring(info and info.modtime or 0)
    if metaCache[key] ~= nil then return metaCache[key] or nil end
    local meta = false
    local okInfo, ci = pcall(require('src/world/level/LevelCatalog').load, path)
    if okInfo and ci then
        local id = path:match('([^/]+)%.json$')
        local world, from = require('src/story/Worlds').worldOf(id)
        local guess = false
        if not from then
            local ok, d = pcall(function() return require('libs/json').decode(love.filesystem.read(path)) end)
            local bg = ok and type(d) == 'table' and d.background or nil
            if bg then
                world = BACKGROUND_WORLD[bg] or ISLE_WORLD[require('src/world/level/Isles').BY_BACKGROUND[bg] or '']
                guess = world ~= nil
            end
        end
        meta = { world = world, guess = guess, modes = ci.modes or {}, boss = #(ci.bossTypes or {}) > 0 }
    end
    metaCache[key] = meta
    return meta or nil
end

-- Las opciones de cada filtro (nil = todas): mundos en el orden de la historia (y "Otros" al final), modos en el de
-- su catálogo
function E.filterOptions()
    local worlds, modes = {}, {}
    for _, W in ipairs(require('src/story/Worlds').LIST) do worlds[#worlds + 1] = W.id end
    worlds[#worlds + 1] = E.NO_WORLD
    for _, m in ipairs(require('src/world/modes/Modes').list) do modes[#modes + 1] = m.id end
    return worlds, modes
end

-- La lista que se ve: el texto del buscador y los filtros { world, mode, boss }
function E.filterLevels(files, query, f)
    local TextUtil = require 'src/ui/TextUtil'
    f = f or {}
    local view = {}
    for _, path in ipairs(files) do
        local m = files.meta and files.meta[path]
        local ok = TextUtil.matches(query or '', (files.search or {})[path] or path)
        if ok and f.world == E.NO_WORLD then ok = m == nil or m.world == nil
        elseif ok and f.world then ok = m ~= nil and m.world == f.world end
        if ok and f.mode then ok = m ~= nil and m.modes[f.mode] == true end
        if ok and f.boss then ok = m ~= nil and m.boss end
        if ok then view[#view + 1] = path end
    end
    return view
end

-- LO ÚLTIMO QUE SE PUSO en "Abrir" (el usuario: "los ajustes de filtrado no se guardan cuando abro y cierro el menú;
-- es incómodo colocar el filtro a cada rato"): los tres filtros y el texto del buscador siguen al volver a abrirlo y
-- entre sesiones del editor (editor_prefs.json en la carpeta de guardado de LÖVE, nunca en el repo). Lo que no sea
-- una opción que exista hoy (un mundo o un modo quitado) se ignora al leerlo.
E.PREFS_FILE = 'editor_prefs.json'
-- Preferencias sueltas del editor (música, barra rápida…), en el mismo archivo
local function readPrefs()
    local ok, d = pcall(function() return require('libs/json').decode(love.filesystem.read(E.PREFS_FILE)) end)
    return ok and type(d) == 'table' and d or {}
end
function E.pref(key) return readPrefs()[key] end
function E.setPref(key, value)
    local d = readPrefs()
    d[key] = value
    pcall(love.filesystem.write, E.PREFS_FILE, require('libs/json').encode(d))
end
local openPrefs
function E.openPrefs()
    if openPrefs then return openPrefs end
    openPrefs = { filters = {}, query = '' }
    local ok, d = pcall(function() return require('libs/json').decode(love.filesystem.read(E.PREFS_FILE)) end)
    local o = ok and type(d) == 'table' and type(d.open) == 'table' and d.open or nil
    if o then
        local worlds, modes = E.filterOptions()
        local has = function(list, v) for _, x in ipairs(list) do if x == v then return true end end return false end
        if has(worlds, o.world) then openPrefs.filters.world = o.world end
        if has(modes, o.mode) then openPrefs.filters.mode = o.mode end
        if o.boss == true then openPrefs.filters.boss = true end
        if type(o.query) == 'string' then openPrefs.query = o.query:sub(1, 64) end
    end
    return openPrefs
end
function E.saveOpenPrefs(filters, query)
    local p = E.openPrefs()
    p.filters = { world = filters.world, mode = filters.mode, boss = filters.boss }
    p.query = query or ''
    -- (conserva las demás preferencias)
    E.setPref('open', { world = p.filters.world, mode = p.filters.mode, boss = p.filters.boss, query = p.query })
end
function E.forgetOpenPrefs() openPrefs = nil end                -- (el arnés: "otra sesión" relee el archivo)

E.listLevels = listLevels           -- (el arnés editor_open abre el diálogo con la lista de verdad)

local function guardUnsaved(action)
    if E.unsaved then
        E.modal = { kind = 'confirm', text = 'Hay cambios sin guardar. ¿Descartarlos?', onYes = action }
    else action() end
end

local function save(path)
    path = path or E.model.path
    if not path then E.modal = { kind = 'saveas', name = E.model.name or 'nivel' }; return end
    local ok, err = E.model:save(path)
    if not ok then return msg('No se pudo guardar: ' .. tostring(err), 'error') end
    E.unsaved = false
    E.clearAutosave()
    -- (se guarda igual —no se pierde el trabajo—, pero que se vea si el nivel está mal)
    E.warnings = E.model:validate()
    local errs = 0
    for _, w in ipairs(E.warnings) do if w[1] == 'error' then errs = errs + 1 end end
    if errs > 0 then
        E.rightTab = 'warn'
        msg('Guardado en ' .. path .. ', pero con ' .. errs .. ' error(es): pestaña Avisos', 'warn')
    else
        msg('Guardado en ' .. path)
    end
end
E.save = save

-- ── Copia de seguridad ────────────────────────────────────────────────────────
-- Cada AUTOSAVE_EVERY s, si hay cambios, una copia en la carpeta de guardado (nunca encima del nivel). Si el editor se
-- cierra sin guardar o se cuelga, al volver a abrirlo ofrece recuperarla. Guardar o descartar la borra.
local AUTOSAVE_EVERY = 30
local AUTOSAVE, AUTOSAVE_PATH = 'editor_autosave.json', 'editor_autosave.path'
function E.clearAutosave()
    love.filesystem.remove(AUTOSAVE); love.filesystem.remove(AUTOSAVE_PATH)
    E.autoDirty, E.autoT = false, 0
end
function E.autosave()
    love.filesystem.write(AUTOSAVE, E.model:encode())
    love.filesystem.write(AUTOSAVE_PATH, E.model.path or '')
    E.autoDirty, E.autoT = false, 0
end
function E.autosaveTick(dt)
    E.autoT = (E.autoT or 0) + dt
    if E.autoDirty and E.autoT >= AUTOSAVE_EVERY then E.autosave() end
end
function E.offerRecovery()
    if love.filesystem.getInfo(AUTOSAVE) then E.modal = { kind = 'recover' } end
end
function E.recover()
    local json = require 'libs/json'
    local ok, lvl = pcall(json.decode, love.filesystem.read(AUTOSAVE) or '')
    E.modal = nil
    if not (ok and type(lvl) == 'table') then E.clearAutosave(); return msg('La copia de seguridad está dañada', 'error') end
    local path = love.filesystem.read(AUTOSAVE_PATH) or ''
    path = path ~= '' and path or nil
    local m, err = Model.fromData(lvl, path)
    if not m then return msg(err, 'error') end
    setModel(m, path)
    E.unsaved = true                                 -- (aún no está en el nivel: hay que guardarlo)
    msg('Copia de seguridad recuperada: guárdala con Ctrl+S', 'warn')
end

-- ── Modo prueba ───────────────────────────────────────────────────────────────
-- `fromCursor` (Mayús+F5): el jugador empieza en la casilla bajo el ratón, solo en esta prueba
local function startPlay(fromCursor)
    local errs = 0
    for _, w in ipairs(E.warnings or {}) do if w[1] == 'error' then errs = errs + 1 end end
    if errs > 0 then E.rightTab = 'warn'; return msg('Corrige los errores (pestaña Avisos) antes de probar', 'error') end
    local start = E.model.playerStart
    if fromCursor then
        local wx, wy = screenToWorld(love.mouse.getPosition())
        local c, r = math.floor(wx / T()) + 1, math.floor(wy / T()) + 1
        if not E.model:inBounds(c, r) or Tiles.get(Codec.id(E.model.tiles[r][c])).collision == 'solid' then
            return msg('Pon el ratón en una casilla libre del mapa para probar desde ahí', 'error')
        end
        E.model.playerStart = { c, r }
    end
    Editor.silence()
    love.filesystem.write(PLAYTEST, E.model:encode())
    E.model.playerStart = start
    if not E.gameReady then G.load(E.gameArgs or {}); E.gameReady = true end
    if G.resize then G.resize(love.graphics.getDimensions()) end
    gStateMachine:change('adventure', { level = PLAYTEST, fromEditor = true })   -- (sin la tarjeta de presentación)
    E.mode = 'play'
    E.soundReady = true                               -- (el juego ya cargó todos los sonidos)
end

local function stopPlay()
    if Sound then Sound.stopTracked('drowning'); Sound.stopMusic() end
    E.mode = 'edit'
    Editor.ambient()
    msg('De vuelta en el editor')
end

-- ── API usada por paneles ─────────────────────────────────────────────────────
function Editor.centerOn(c, r)
    local _, _, cw, ch = canvasRect()
    E.camX = (c - 0.5) * T() - cw / 2 / E.zoom
    E.camY = (r - 0.5) * T() - ch / 2 / E.zoom
end

-- Ver el nivel entero
function Editor.fitAll()
    local _, _, cw, ch = canvasRect()
    local w, h = E.model.width * T(), E.model.height * T()
    E.zoom = math.max(0.05, math.min(1, math.min((cw - 40) / w, (ch - 120) / h)))
    E.camX, E.camY = w / 2 - cw / 2 / E.zoom, h / 2 - (ch - 60) / 2 / E.zoom
end

-- ── Música ────────────────────────────────────────────────────────────────────
-- Mientras se edita suena la suya («Mesa de Trabajo», tools/music/editor_calma.py), bajita (botón de la nota, se recuerda); escuchar una pista del catálogo la
-- sustituye, y al parar vuelve. Los sonidos se cargan enteros solo al escuchar o probar: para la del editor, solo su pista.
local AMBIENT, AMBIENT_VOL = 'editor', 0.45
function Editor.silence()
    if Sound and (E.soundReady or E.ambientReady) then Sound.stopMusic() end
    E.preview, E.ambientOn = nil, false
end
function Editor.ambient()
    if not Sound or not E.musicOn or E.preview or E.mode == 'play' then return end
    if not E.soundReady and not E.ambientReady then Sound.loadTrack(Music.get(AMBIENT)); E.ambientReady = true end
    Sound.playMusic(AMBIENT, (Music.get(AMBIENT).volume or 1) * AMBIENT_VOL)
    E.ambientOn = true
end
function Editor.toggleMusic()
    E.musicOn = not E.musicOn
    E.setPref('music', E.musicOn)
    if E.musicOn then Editor.ambient() elseif not E.preview then Editor.silence() end
end
-- Escuchar una música del catálogo (nil = parar y volver a la del editor)
function Editor.previewMusic(id)
    Editor.silence()
    if not Sound then return end
    if not id then return Editor.ambient() end
    if not E.soundReady then Sound.load(); E.soundReady = true end
    Sound.playMusic(id)
    E.preview = id
end

-- X: girar o cambiar de versión lo elegido en el mapa o, si no hay nada, lo de la paleta
function Editor.rotate()
    local function nextOf(vs, cur) for i, n in ipairs(vs) do if n == cur then return vs[i % #vs + 1] end end end
    if #E.sel > 0 then
        local before, n = E.model:snapshot(), 0
        for _, it in ipairs(E.sel) do
            if it.kind == 'entity' then
                local vs = ET.variantsOf(it.ref.type)
                if vs then it.ref.type = nextOf(vs, it.ref.type); n = n + 1 end
            elseif it.kind == 'spike' then
                local cell = E.model:cell(it.c, it.r)
                E.model:placeSpike(it.c, it.r, it.sub, (cell.spikes[it.sub] + 1) % 4, cell.block == E.model.FAKE_SPIKE_BASE); n = n + 1
            end
        end
        if n == 0 then return msg('Nada de lo elegido se puede girar', 'warn') end
        table.insert(E.undo, before); E.redo = {}
        return markDirty()
    end
    if E.pick.kind == 'spike' then E.spikeDir = (E.spikeDir + 1) % 4; return end
    local vs = E.pick.kind == 'entity' and ET.variantsOf(E.pick.id)
    if not vs then return msg(E.Brush.label() .. ' no se gira ni tiene versiones', 'warn') end
    local n = nextOf(vs, E.pick.id)
    E.variantPick[ET.get(n).variant.group] = n
    E.pick = { kind = 'entity', id = n, props = E.pick.props }
end

-- ── Bucle del editor ──────────────────────────────────────────────────────────
function Editor.load(args, levelArg)
    ui.load()
    love.graphics.setDefaultFilter('nearest', 'nearest')
    love.keyboard.setKeyRepeat(true)
    love.window.setTitle('FlappyMonster — Editor de niveles')
    local dw, dh = love.window.getDesktopDimensions()
    love.window.setMode(math.min(1600, dw - 80), math.min(920, dh - 80),
                        { resizable = true, vsync = 1, minwidth = 1100, minheight = 640 })
    E.gameArgs = args
    E.mode = 'edit'
    E.plane = 'front'
    E.tool = 'brush'
    E.pick = { kind = 'block', id = TILE_SOLID }       -- lo elegido en la paleta (EditorBrush)
    E.mini, E.fake, E.spikeDir = false, false, 0
    E.filter = {}                                      -- «Actúa sobre»: { terrain / objects / deco = false } = no tocar
    E.tab, E.search, E.variantPick, E.rightTab = 'all', '', {}, 'sel'
    E.sel = {}
    -- (lo que casi nunca se toca, plegado)
    ui.collapsed = { Espejo = true, Nivel = true, ['Reaparición'] = true, ['Caída desde el techo'] = true }
    Editor.loadHotbar()
    E.minimap = E.pref('minimap') ~= false
    E.musicOn = E.pref('music') ~= false
    if not os.getenv('FM_TEST') then Editor.ambient() end      -- (los arneses, en silencio)
    E.grid, E.showRoutes = true, true
    E.msgT = 0
    local path = levelArg or 'assets/levels/nivel01.json'
    local m, err = Model.load(path)
    if m then setModel(m, path) else setModel(Model.new(30, 15, 'nuevo'), nil); msg(err, 'error') end
    E.offerRecovery()                                  -- (¿se cerró con cambios sin guardar?)
end

function Editor.update(dt)
    -- (arrastrando en un nivel grande, como mucho un cuarto del tiempo se va en rehacerlo: el trazo sigue al ratón)
    if E.levelDirty and not (E.stroke and (E.rebuildCost or 0) > 0.012 and love.timer.getTime() - (E.rebuiltAt or 0) < E.rebuildCost * 4) then rebuild() end
    if (E.soundReady or E.ambientReady) and Sound then Sound.update(dt) end       -- (música de prueba: intro → bucle)
    if E.level then E.level:update(dt); E.level:updateFoliage(dt) end
    if E.msgT > 0 then E.msgT = E.msgT - dt end
    E.autosaveTick(dt)

    -- Desplazamiento con teclado
    if not ui.hasFocus() and not E.modal then
        -- (WASD siempre; las flechas, si no hay nada elegido: si lo hay, lo empujan)
        local sp = 700 * dt / E.zoom
        local free = #E.sel == 0
        local ctrl = love.keyboard.isDown('lctrl', 'rctrl', 'lgui', 'rgui')
        local function held(arrow, letter) return (free and love.keyboard.isDown(arrow)) or (not ctrl and love.keyboard.isDown(letter)) end
        if held('left', 'a')  then E.camX = E.camX - sp end
        if held('right', 'd') then E.camX = E.camX + sp end
        if held('up', 'w')    then E.camY = E.camY - sp end
        if held('down', 's')  then E.camY = E.camY + sp end
    end
    -- Arrastre del lienzo / pintura
    if E.pan then
        local mx, my = love.mouse.getPosition()
        E.camX = E.pan.camX - (mx - E.pan.mx) / E.zoom
        E.camY = E.pan.camY - (my - E.pan.my) / E.zoom
    elseif E.stroke then
        canvasDrag()
    end
end

function Editor.draw()
    ui.beginFrame()
    love.graphics.clear(th.bg)
    -- (con un diálogo abierto, lo de detrás se ve pero no recibe nada)
    local modal = E.modal
    if modal then ui.block() end
    drawCanvas()
    Editor.drawHints()
    Editor.drawHotbar()
    Editor.drawMinimap()
    drawTopBar()
    drawLeftPanel()
    drawRightPanel()
    drawStatus()
    if modal then ui.unblock() end
    if E.modal == modal then drawModal() end              -- (el que se acaba de abrir, desde el fotograma siguiente)
    ui.drawTooltip()
    E.uiConsumed = ui.state.consumed
    ui.endFrame()
end

local function overCanvas(x, y)
    local cx, cy, cw, ch = canvasRect()
    if E.modal or x < cx or y < cy or x >= cx + cw or y >= cy + ch then return false end
    for _, r in pairs({ E.hudHotbar or false, E.hudMinimap or false }) do
        if r and x >= r[1] and y >= r[2] and x < r[1] + r[3] and y < r[2] + r[4] then return false end
    end
    return true
end
P.overCanvas = overCanvas

function Editor.mousepressed(x, y, b)
    ui.mousepressed(b)
    if not overCanvas(x, y) then return end
    ui.state.focus = nil
    if E.stroke then return end                       -- (un segundo botón a mitad de un trazo)
    if b == 3 or (b == 1 and love.keyboard.isDown('space')) then
        E.pan = { mx = x, my = y, camX = E.camX, camY = E.camY }
    elseif b == 1 and E.rightTab == 'level' and love.keyboard.isDown('lalt', 'ralt') then
        -- Alt + clic (pestaña Nivel): la línea de superficie del fondo pasa a esa fila
        local _, wy = screenToWorld(x, y)
        local row = math.max(1, math.min(E.model.height, math.floor(wy / TILE_PX + 0.5) + 1))
        pushUndo(); E.model.surfaceRow = row; markDirty()
        msg('Línea de superficie en la fila ' .. row)
    elseif b == 1 or b == 2 then
        canvasPress(b)
    end
end

function Editor.mousereleased(x, y, b)
    ui.mousereleased(b)
    if E.pan and (b == 3 or b == 1) then E.pan = nil end
    if E.stroke and b == E.stroke.button then canvasRelease() end
end

function Editor.wheelmoved(dx, dy)
    local mx, my = love.mouse.getPosition()
    if overCanvas(mx, my) then
        local wx, wy = screenToWorld(mx, my)
        E.zoom = math.max(0.1, math.min(3, E.zoom * (dy > 0 and 1.15 or 1 / 1.15)))
        local cx, cy = canvasRect()
        E.camX = wx - (mx - cx) / E.zoom
        E.camY = wy - (my - cy) / E.zoom
    else
        ui.wheelmoved(dy)
    end
end

-- (la tecla / abre el buscador: su propia letra no se escribe)
function Editor.textinput(t)
    if E.skipText then E.skipText = nil; if t == '/' then return end end
    ui.textinput(t)
end

function Editor.keypressed(k)
    ui.keypressed(k)
    if E.modal then
        if k == 'escape' then
            -- (con un texto a medio escribir, el primer Esc solo avisa)
            if E.modal.dirty and not E.modal.escWarned then E.modal.escWarned = true; msg('Texto sin guardar: Esc otra vez para descartarlo', 'warn')
            else E.modal = nil; ui.state.focus = nil end
        end
        return
    end
    if ui.hasFocus() then return end
    local ctrl  = love.keyboard.isDown('lctrl', 'rctrl', 'lgui', 'rgui')
    local shift = love.keyboard.isDown('lshift', 'rshift')
    local Sel = E.Sel
    if E.stroke then if k == 'escape' then Editor.cancelStroke() end return end      -- (nada a mitad de un arrastre)
    local n = tonumber(k)
    if ctrl then
        if k == 'z' then if shift then redo() else undo() end
        elseif k == 'y' then redo()
        elseif k == 's' then if shift then E.modal = { kind = 'saveas', name = E.model.name } else save() end
        elseif k == 'o' then guardUnsaved(function() E.modal = { kind = 'open', files = listLevels() } end)
        elseif k == 'n' then guardUnsaved(function() E.modal = { kind = 'new', w = 30, h = 15 } end)
        elseif k == 'a' then Editor.setTool('select'); Sel.all()
        elseif k == 'c' then Sel.copy()
        elseif k == 'x' then Sel.cut()
        elseif k == 'v' then if E.clip then Editor.setTool('select') end; Sel.startPaste()
        elseif k == 'd' then Sel.duplicate()
        elseif n and n >= 1 and n <= 9 then Editor.pinSlot(n) end
        return
    end
    if n and n >= 1 and n <= 9 and #k == 1 then return Editor.useSlot(n) end
    if TOOL_BY_KEY[k] then return Editor.setTool(TOOL_BY_KEY[k].id) end
    if k == 'g' then E.grid = not E.grid
    elseif k == 'p' then Editor.setPlane(E.plane == 'bg' and 'front' or 'bg')
    elseif k == 'h' then E.showRoutes = not E.showRoutes
    elseif k == 'n' then E.minimap = not E.minimap; E.setPref('minimap', E.minimap)
    elseif k == 'x' then Editor.rotate()
    elseif k == 'm' then Editor.toggleMini()
    elseif k == 't' then Editor.toggleFake()
    elseif k == '/' or k == 'kp/' then ui.state.focus = 'search'; E.skipText = true
    elseif k == 'f1' then E.modal = { kind = 'help' }
    elseif k == 'delete' or k == 'backspace' then Sel.delete()
    elseif k == 'escape' then
        if E.paste then E.paste = nil elseif #E.sel > 0 then Sel.clear() else Editor.setTool('select') end
    elseif #E.sel > 0 and k == 'left'  then Sel.nudge(-1, 0)
    elseif #E.sel > 0 and k == 'right' then Sel.nudge(1, 0)
    elseif #E.sel > 0 and k == 'up'    then Sel.nudge(0, -1)
    elseif #E.sel > 0 and k == 'down'  then Sel.nudge(0, 1)
    elseif k == 'f5' then startPlay(shift)
    elseif k == '=' or k == '+' or k == 'kp+' then E.zoom = math.min(3, E.zoom * 1.25)
    elseif k == '-' or k == 'kp-' then E.zoom = math.max(0.1, E.zoom / 1.25)
    elseif k == '0' then E.zoom = 1
    elseif k == 'home' then Editor.fitAll() end
end

-- Estado interno (para pruebas automatizadas y depuración)
function Editor.state() return E end

-- ── Instalación: toma los callbacks de LÖVE (el juego queda para "Probar") ──
function Editor.install(levelArg)
    for _, name in ipairs({ 'load', 'update', 'draw', 'keypressed', 'keyreleased', 'textinput',
                            'mousepressed', 'mousereleased', 'mousemoved', 'wheelmoved', 'resize',
                            'focus', 'joystickadded', 'joystickpressed', 'touchpressed', 'quit' }) do
        G[name] = love[name]
    end
    local function route(name, editorFn)
        love[name] = function(...)
            if E.mode == 'play' then
                if G[name] then return G[name](...) end
            elseif editorFn then
                return editorFn(...)
            end
        end
    end
    love.load = function(args) Editor.load(args, levelArg) end
    route('update', Editor.update)
    route('draw', Editor.draw)
    route('textinput', Editor.textinput)
    route('mousepressed', Editor.mousepressed)
    route('mousereleased', Editor.mousereleased)
    route('wheelmoved', Editor.wheelmoved)
    route('mousemoved', nil)
    route('resize', nil)
    route('focus', nil)
    route('joystickadded', nil)
    route('joystickpressed', nil)
    route('touchpressed', nil)
    love.keypressed = function(k, ...)
        if E.mode == 'play' then
            if k == 'f10' then return stopPlay() end
            return G.keypressed and G.keypressed(k, ...)
        end
        return Editor.keypressed(k)
    end
    -- En modo prueba: aviso para volver
    local playDraw = love.draw
    love.draw = function()
        playDraw()
        if E.mode == 'play' then
            love.graphics.origin()
            love.graphics.setFont(ui.font)
            love.graphics.setColor(0, 0, 0, 0.6)
            love.graphics.rectangle('fill', 8, 8, 250, 26, 4, 4)
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.print('PROBANDO — F10: volver al editor', 16, 14)
        end
    end
    -- (también probando el nivel con F5; el "cierra otra vez" vale 5 s: antes, tras un aviso, el siguiente cierre
    -- perdía los cambios aunque fuera una hora después)
    love.quit = function()
        local now = love.timer.getTime()
        if E.unsaved and not (E.quitConfirmedAt and now - E.quitConfirmedAt < 5) then
            E.quitConfirmedAt = now
            msg('Hay cambios sin guardar. Cierra otra vez para salir sin guardar.', 'warn')
            return true
        end
        E.clearAutosave()                              -- (salir a propósito: no hay nada que recuperar)
    end
end

-- ── Partes (el resto de Editor.lua, por sistemas) ────────────────────
P.TT = TT; P.ET = ET; P.Codec = Codec; P.th = th; P.Editor = Editor
P.LEFT = LEFT; P.STATUS = STATUS; P.RIGHT = RIGHT; P.TOP = TOP; P.LEVELS_DIR = LEVELS_DIR
P.T = T; P.TOOLS = TOOLS; P.TOOL_BY_ID = TOOL_BY_ID; P.DIRS = DIRS; P.DIR_ARROW = DIR_ARROW
P.PLANE_HELP = PLANE_HELP; P.msg = msg; P.canvasRect = canvasRect; P.screenToWorld = screenToWorld; P.worldToCell = worldToCell
P.lineCells = lineCells; P.img = img; P.drawEntThumb = drawEntThumb; P.drawTileThumb = drawTileThumb; P.drawDecoThumb = drawDecoThumb
P.markDirty = markDirty; P.pushUndo = pushUndo; P.undo = undo; P.redo = redo; P.setModel = setModel
P.listLevels = listLevels; P.guardUnsaved = guardUnsaved; P.save = save; P.startPlay = startPlay
require('src/editor/EditorThings')(E, P)
require('src/editor/EditorSelection')(E, P)
require('src/editor/EditorBrush')(E, P)
require('src/editor/EditorCanvas')(E, P)
require('src/editor/EditorPalette')(E, P)
require('src/editor/EditorInspector')(E, P)
require('src/editor/EditorDialogs')(E, P)
require('src/editor/EditorHud')(E, P)
require('src/editor/EditorTexts')(E, P)
canvasPress, canvasDrag, canvasRelease, drawCanvas, drawTopBar = P.canvasPress, P.canvasDrag, P.canvasRelease, P.drawCanvas, P.drawTopBar
drawLeftPanel, drawRightPanel, drawStatus, drawModal = P.drawLeftPanel, P.drawRightPanel, P.drawStatus, P.drawModal

return Editor
