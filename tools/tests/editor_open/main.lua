-- tools/tests/editor_open — el editor de niveles real con el diálogo "Abrir
-- nivel" (Ctrl+O): captura la lista arriba y tras bajar con las flechas
-- (<save>/editor_open_1.png, _2.png), cierra el diálogo y captura el pincel de
-- mini bloques (M, _3.png) y la pestaña Nivel con "Fondo y clima" abierto
-- (_4.png); "Guardar como" con el nombre de un nivel existente avisa y solo guarda al segundo Guardar
-- (_saveas.png; la escritura se intercepta); la PALETA buscando «enemigos» (_entidades.png
-- arriba, _entidades_2.png abajo:
-- las miniaturas con dibujo propio — pez globo, piraña, topo, planta… — salían oscuras, 0.5.97); comprueba que no hay
-- errores.
-- EDIT=1: lo que hacen las herramientas GENERALES y la hoja de textos, sobre un nivel vacío (nada se escribe en el
-- repo): ver los nombres de los casos en editCase().
-- ROOMS=1: las SALAS DE PUZLE en el editor (docs/gameplay/puzzle-rooms.md): crear arrastrando y con un clic, guardar y releer,
-- deshacer / rehacer, la entrada (arrastrarla; va con la sala al moverla, copiarla y crecer el nivel) y cada aviso en su caso
-- y en ningún otro. Captura _salas.png.
-- LINKS=1: abre links.json (un bloque ON/OFF conectado a una inundación),
-- elige Conectar (K), hace clic en el bloque y captura el
-- inspector y la línea de la conexión (_links.png).
--
-- PLAY=assets/levels/x.json: abre ese nivel en el editor, pulsa F5 (probar, como
-- el usuario), mete al jugador en la zona de jefe y captura 1.5 s después de
-- empezar la pelea (_play.png): lo que se ve jugando desde el editor.
-- Si el nivel no tiene zona de jefe: captura el editor con la pestaña Decoración (_play_ed.png) y el juego
-- quieto a los 0.5 / 1.2 / 2.0 / 2.8 / 3.8 s (_play_1.._5.png), p. ej. el hielo
-- fino agrietándose bajo el jugador (tools/levelgen/arenas/hielo.json). AT=col,fila:
-- pone ahí al jugador (ver cualquier parte de un nivel).
--
-- PLANE=1 (LEVEL=tools/levelgen/arenas/fondo.json): el PLANO DE FONDO en el editor (src/world/level/BackPlane.lua):
-- captura Delante (_plano_delante.png) y con zoom (_plano_zoom.png), P pasa a Fondo, pinta un bloque (solo en bgTiles),
-- uno que no puede ir allí no se pinta, el cuentagotas lee el fondo, coloca una decoración (plane = 'bg'), las capas de
-- delante no se eligen, borrar no toca lo de delante, captura con lo de delante translúcido (_plano_fondo.png) y la
-- paleta con lo que no puede ir apagado (_plano_paleta.png), deshacer / rehacer, guarda (bgTiles fila a fila, plane),
-- relee, cambia el tamaño, alejado al 25 % (_plano_lejos.png) y F5 lo prueba (_plano_play.png).
--
--   tools/tests/run.sh editor_open
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
arg = arg or {}
arg[#arg + 1] = '--editor'
local LINKS = os.getenv('LINKS')
if LINKS then arg[#arg + 1] = 'links.json' end
local PLAY = os.getenv('PLAY')
if PLAY then arg[#arg + 1] = PLAY end
local PLANE = os.getenv('PLANE')
local ROOMS = os.getenv('ROOMS')         -- (las salas de puzle: roomsCase)
local EDIT = os.getenv('EDIT')           -- (las herramientas generales: editCase)
local SAFETY = os.getenv('SAFETY')       -- (la copia de seguridad, los avisos al guardar y probar desde el ratón)
if SAFETY then arg[#arg + 1] = 'assets/levels/nivel01.json' end
if PLANE and not PLAY then arg[#arg + 1] = os.getenv('LEVEL') or 'assets/levels/nivel01.json' end
-- (filtros) sin preferencias de otra pasada: el diálogo "Abrir" empieza sin filtros; y un nivel FUERA de la historia y
-- de Worlds.MEMBERS, con fondo de fortaleza, en la carpeta de guardado (se borra al acabar): su isla se adivina por el fondo
local GUESS_LEVEL = 'assets/levels/zz_fondo_prueba.json'
love.filesystem.remove('editor_prefs.json')
if not (PLAY or LINKS or PLANE or SAFETY or EDIT or ROOMS) then
    local json = require 'libs/json'
    local d = json.decode(love.filesystem.read('assets/levels/jardin_gummies.json'))
    d.name, d.name_en, d.background = 'Prueba por el fondo', 'Background guess test', 'fortress'
    love.filesystem.createDirectory('assets/levels')
    love.filesystem.write(GUESS_LEVEL, json.encode(d))
end
love.filesystem.load('game_main.lua')()
local frame, realDown = 0, love.keyboard.isDown
local function key(k, ctrl)
    if ctrl then love.keyboard.isDown = function(...) return true end end
    love.keypressed(k)
    love.keyboard.isDown = realDown
end
local function shot(n)
    love.graphics.captureScreenshot(function(img) img:encode('png', 'editor_open_' .. n .. '.png') end)
end
-- ── PLANE=1: el plano de fondo en el editor ──
local PL = { ok = true }
local function check(name, ok, detail)
    print(('%-10s %s  %s'):format(name, ok and 'OK   ' or 'FALLA', detail))
    if not ok then PL.ok = false end
end
-- Ctrl + tecla (solo Ctrl: key(k, true) también "pulsa" Mayús, y Ctrl+Mayús+Z es rehacer)
local function ctrlKey(k)
    local real = love.keyboard.isDown
    love.keyboard.isDown = function(...)
        for _, x in ipairs({ ... }) do if x == 'lctrl' then return true end end
        return false
    end
    love.keypressed(k)
    love.keyboard.isDown = real
end
-- clic (botón b) en el centro de la casilla (c, r), con la cámara del editor
local function clickCell(c, r, b)
    local E = require('src/editor/Editor').state()
    local mx = 292 + ((c - 0.5) * TILE_PX - E.camX) * E.zoom
    local my = 46 + ((r - 0.5) * TILE_PX - E.camY) * E.zoom
    local realPos = love.mouse.getPosition
    love.mouse.getPosition = function() return mx, my end
    love.mousepressed(mx, my, b or 1); love.mousereleased(mx, my, b or 1)
    love.mouse.getPosition = realPos
end
function safetyCase()
    local E = require('src/editor/Editor').state()
    if frame ~= 5 then return end
    local json = require 'libs/json'
    local fs = love.filesystem
    fs.remove('editor_autosave.json'); fs.remove('editor_autosave.path')
    local m = E.model
    local path0, start0 = m.path, m.playerStart
    -- copia: con cambios, a los 30 s; sin cambios, nada; el nivel no se toca
    local levelBefore = fs.read(m.path)
    E.autoDirty, E.autoT = false, 0
    E.autosaveTick(40)
    local none = not fs.getInfo('editor_autosave.json')
    m.name = 'CAMBIO SIN GUARDAR'
    E.unsaved, E.autoDirty, E.autoT = true, true, 0
    E.autosaveTick(10)
    local early = not fs.getInfo('editor_autosave.json')
    E.autosaveTick(21)
    local wrote = fs.getInfo('editor_autosave.json') ~= nil and fs.read(m.path) == levelBefore
    check('copia', none and early and wrote, ('sin cambios nada=%s · a los 10 s nada=%s · a los 31 s escrita, sin tocar el nivel=%s'):format(tostring(none), tostring(early), tostring(wrote)))
    -- "se colgó": al abrir la ofrece; recuperada, vuelve el cambio, en el mismo nivel y sin guardar
    m.name = 'otro'
    E.offerRecovery()
    local offered = E.modal and E.modal.kind == 'recover'
    E.recover()
    local back = E.model.name == 'CAMBIO SIN GUARDAR' and E.model.path == path0 and E.unsaved == true and not E.modal
    check('recupera', offered and back, ('ofrece=%s · recuperado=%s'):format(tostring(offered), tostring(back)))
    -- guardar: valida y borra la copia (sin escribir en el repo)
    m = E.model
    local realSave = m.save
    m.save = function() return true end
    m.playerStart = { -5, -5 }
    E.rightTab = nil
    E.save(path0)
    m.save = realSave
    local warned = E.rightTab == 'warn' and tostring(E.msg):find('error', 1, true) ~= nil and not fs.getInfo('editor_autosave.json')
    check('valida', warned, 'guardar con errores: guarda, avisa y borra la copia: ' .. tostring(E.msg))
    m.playerStart = start0 and { start0[1], start0[2] } or nil
    E.warnings = m:validate()
    -- probar desde el ratón: el nivel de prueba empieza ahí; el modelo no cambia. Casilla libre: la de encima del inicio
    local c, r = m.playerStart[1], m.playerStart[2]
    local mx = 292 + ((c - 0.5) * TILE_PX - E.camX) * E.zoom
    local my = 46 + ((r - 0.5) * TILE_PX - E.camY) * E.zoom
    local realPos = love.mouse.getPosition
    love.mouse.getPosition = function() return mx, my end
    local realDownK = love.keyboard.isDown
    m.playerStart = { 1, 1 }
    love.keyboard.isDown = function(...) for _, x in ipairs({ ... }) do if x == 'lshift' then return true end end return false end
    love.keypressed('f5')
    love.keyboard.isDown = realDownK
    love.mouse.getPosition = realPos
    local d = json.decode(fs.read('editor_playtest.json'))
    local ok = d.playerStart[1] == c and d.playerStart[2] == r and m.playerStart[1] == 1 and E.mode == 'play'
    check('desde', ok, ('el nivel de prueba empieza en %d,%d (ratón %d,%d); el del editor sigue en %d,%d'):format(d.playerStart[1], d.playerStart[2], c, r, m.playerStart[1], m.playerStart[2]))
    E.unsaved = false
    print(PL.ok and 'TODO OK' or 'HAY FALLOS')
    fs.remove('editor_playtest.json')
    love.event.quit(PL.ok and 0 or 1)
end
function planeCase()
    local E = require('src/editor/Editor').state()
    local Model = require 'src/editor/EditorModel'
    local Tiles = require 'src/world/tiles/Tiles'
    local BackPlane = require 'src/world/level/BackPlane'
    local DT = require('src/world/decorations/Decorations').types
    local json = require 'libs/json'
    local m = E.model
    if frame == 4 then shot('plano_delante') end
    if frame == 6 then PL.zoom0 = E.zoom; E.zoom = 1.5 end
    if frame == 9 then shot('plano_zoom') end
    if frame == 11 then
        E.zoom = PL.zoom0
        key('p')
        check('plano', E.plane == 'bg', 'P → plano ' .. tostring(E.plane))
        -- una casilla vacía en los dos planos, a la vista
        for r = 2, 8 do for c = 3, 16 do
            if not PL.c and m.bgTiles[r][c] == 0 and m.tiles[r][c] == TILE_EMPTY and m.bgTiles[r][c + 1] == 0 then PL.c, PL.r = c, r end
        end end
        E.pick = { kind = 'block', id = TILE_SOLID }; E.tool = 'brush'
        PL.undo0 = #E.undo
        clickCell(PL.c, PL.r)
        check('pintar', m.bgTiles[PL.r][PL.c] == Tiles.codec.encode(TILE_SOLID, false, nil) and m.tiles[PL.r][PL.c] == TILE_EMPTY,
              ('(%d,%d): fondo %d, delante %d'):format(PL.c, PL.r, m.bgTiles[PL.r][PL.c], m.tiles[PL.r][PL.c]))
        -- uno que no puede ir al plano (líquido, peligro, activador...): no se pinta
        local bad
        for _, t in ipairs(Tiles.types.list) do if not bad and t.id ~= 0 and not t.editorHide and not BackPlane.allows(t) then bad = t end end
        E.pick = { kind = 'block', id = bad.id }
        clickCell(PL.c + 1, PL.r)
        check('prohibido', m.bgTiles[PL.r][PL.c + 1] == 0 and m.tiles[PL.r][PL.c + 1] == TILE_EMPTY and tostring(E.msg):find('no puede') ~= nil,
              bad.label .. ' en el fondo: ' .. m.bgTiles[PL.r][PL.c + 1] .. ' · aviso: ' .. tostring(E.msg))
        E.pick = { kind = 'block', id = bad.id }; E.tool = 'pick'
        clickCell(PL.c, PL.r)
        check('gotero', E.pick.id == TILE_SOLID and E.tool == 'brush', 'el cuentagotas copia el bloque del fondo: ' .. tostring(E.pick.id))
    end
    if frame == 12 then shot('plano_paleta') end       -- (la paleta de Bloques en el fondo: lo que no puede ir, apagado)
    if frame == 14 then
        local ft
        for _, t in ipairs(DT.list) do if not ft and t.plane ~= 'bg' and t.placement ~= 'sub' then ft = t end end
        E.pick = { kind = 'deco', id = ft.name }; E.tool = 'brush'
        PL.nDeco = #m.foliage
        clickCell(PL.c + 2, PL.r)
        local n = m.foliage[#m.foliage]
        PL.deco = n
        check('deco', #m.foliage == PL.nDeco + 1 and n.plane == 'bg',
              ft.label .. ' colocada en el fondo: plane = ' .. tostring(n and n.plane))
        -- una entidad no puede ir en el fondo: no se pone y se dice por qué
        local nEnt = #m.entities
        E.pick = { kind = 'entity', id = 'crabby' }
        clickCell(PL.c + 3, PL.r)
        check('soloAlli', #m.entities == nEnt and tostring(E.msg):find('no puede') ~= nil, 'una entidad en el fondo: ' .. tostring(E.msg))
        -- borrar en el fondo no toca las decoraciones de delante
        local front
        for _, d in ipairs(m.foliage) do if not front and d.plane ~= 'bg' and not m:decoAt(d.col, d.row, nil, 'bg') then front = d end end
        if front then
            local before = #m.foliage
            E.tool = 'erase'
            clickCell(front.col, front.row)
            check('borrar', #m.foliage == before, 'borrar en el fondo sobre una decoración de delante: ' .. before .. ' → ' .. #m.foliage)
        end
        E.tool = 'select'; E.Sel.set({ { kind = 'deco', ref = PL.deco } }); E.rightTab = 'sel'
    end
    -- (el usuario: en el Fondo, al mover la cámara lo de delante translúcido dejaba ESTELA fuera del nivel — se borraba
    -- con el recorte de la ventana puesto —): se aparta la cámara para que a la izquierda del nivel no haya nada, se
    -- mueve, y a la izquierda del nivel todo debe ser el fondo liso del lienzo
    if frame == 15 then PL.cam0 = { E.camX, E.camY }; E.camX = -420 / E.zoom end
    if frame == 16 then
        E.camX = -210 / E.zoom
        love.graphics.captureScreenshot(function(img) PL.cap = img end)
    end
    if frame == 17 and PL.cap then
        local lx = 292 + (0 - E.camX) * E.zoom                    -- (borde izquierdo del nivel en la ventana)
        local r0, g0, b0 = PL.cap:getPixel(300, 300)
        local same = true
        for x = 300, math.floor(lx) - 6, 12 do
            for y = 120, 700, 40 do
                local r, g, b = PL.cap:getPixel(x, y)
                if math.abs(r - r0) + math.abs(g - g0) + math.abs(b - b0) > 0.02 then same = false end
            end
        end
        check('estela', lx > 360 and same, ('fuera del nivel (x 300..%d), tras mover la cámara: todo el fondo liso=%s'):format(math.floor(lx), tostring(same)))
        E.camX, E.camY = PL.cam0[1], PL.cam0[2]
    end
    if frame == 18 then shot('plano_fondo') end
    if frame == 20 then
        local u = #E.undo
        ctrlKey('z')
        local gone = #m.foliage == PL.nDeco
        ctrlKey('y')
        check('deshacer', gone and #m.foliage == PL.nDeco + 1 and m.bgTiles[PL.r][PL.c] ~= 0 and u - PL.undo0 >= 2,
              ('deshacer quita la decoración (%s), rehacer la devuelve; %d pasos en el historial'):format(tostring(gone), u - PL.undo0))
        ctrlKey('z'); ctrlKey('z')
        local noBlock = E.model.bgTiles[PL.r][PL.c] == 0
        ctrlKey('y'); ctrlKey('y')
        m = E.model
        check('deshacer2', noBlock and m.bgTiles[PL.r][PL.c] ~= 0, 'deshacer también quita el bloque del fondo; rehacer lo pone')
        -- guardar (el texto que se escribiría) y releer
        local txt = m:encode()
        local d = json.decode(txt)
        local hasDeco = false
        for _, f in ipairs(d.foliage) do if f.col == PL.c + 2 and f.row == PL.r and f.plane == 'bg' then hasDeco = true end end
        check('guardar', d.bgTiles and d.bgTiles[PL.r][PL.c] ~= 0 and hasDeco and txt:find('"bgTiles": %[\n    %[') ~= nil and #d.bgTiles == d.height,
              'bgTiles fila a fila (' .. (d.bgTiles and #d.bgTiles or 0) .. ' filas) y la decoración con "plane": "bg"')
        local m2 = Model.fromData(d, 'x.json')
        local lv = require('src/world/level/Level').fromData(json.decode(txt))
        check('releer', m2.bgTiles[PL.r][PL.c] == d.bgTiles[PL.r][PL.c] and lv.bg ~= nil and #lv.bgDecorations >= 1,
              'el editor y el juego lo leen: Level.bg y ' .. #lv.bgDecorations .. ' decoraciones en el plano')
        check('vacio', not Model.new(10, 8, 'x'):encode():find('bgTiles'), 'un nivel sin plano no guarda "bgTiles"')
        m2:resize(m2.width + 3, m2.height + 2)
        check('tamano', #m2.bgTiles == m2.height and #m2.bgTiles[1] == m2.width and m2.bgTiles[PL.r][PL.c] == d.bgTiles[PL.r][PL.c],
              ('cambiar el tamaño cambia bgTiles: %dx%d'):format(#m2.bgTiles[1], #m2.bgTiles))
        key('p')
        check('delante', E.plane == 'front', 'P vuelve a Delante')
    end
    if frame == 21 then E.zoom = 0.25 end
    if frame == 23 then shot('plano_lejos') end        -- (alejado del todo: el plano sigue en su sitio)
    if frame == 24 then E.zoom = PL.zoom0; key('f5') end
    local st = gStateMachine and gStateMachine:_top()
    if frame > 26 and st and st.level and st.player and not PL.played then
        PL.played = frame
        check('probar', st.level.bg ~= nil, 'F5: el nivel de prueba tiene el plano de fondo (Level.bg)')
    end
    if PL.played and frame == PL.played + 60 then shot('plano_play') end
    if PL.played and frame == PL.played + 64 then
        print('capturas en ' .. love.filesystem.getSaveDirectory() .. '/editor_open_plano_{delante,zoom,paleta,fondo,lejos,play}.png')
        E.unsaved = false                  -- (si no, el editor pide confirmar el cierre)
        if PL.ok then print('TODO OK'); love.event.quit(0) else love.event.quit(1) end
    end
    if frame > 600 and not PL.played then print('FALLA: la prueba del nivel no arrancó'); E.unsaved = false; love.event.quit(1) end
end
-- ── EDIT=1: herramientas generales, una sola selección, minis y falsos, copiar y pegar, hoja de textos ──
local ES = { shots = {} }
local function cellPos(c, r, q)
    local E = require('src/editor/Editor').state()
    local ox, oy = 0.5, 0.5
    if q then ox, oy = ((q - 1) % 2) * 0.5 + 0.25, math.floor((q - 1) / 2) * 0.5 + 0.25 end
    return 292 + ((c - 1 + ox) * TILE_PX - E.camX) * E.zoom, 46 + ((r - 1 + oy) * TILE_PX - E.camY) * E.zoom
end
-- arrastra de una casilla a otra { c, r, cuarto } con el botón b; `mods` = teclas pulsadas
local function drag(a, z, b, mods)
    local realPos, realKeys = love.mouse.getPosition, love.keyboard.isDown
    local mx, my = cellPos(a[1], a[2], a[3])
    love.mouse.getPosition = function() return mx, my end
    love.keyboard.isDown = function(...) for _, x in ipairs({ ... }) do if mods and mods[x] then return true end end return false end
    love.mousepressed(mx, my, b or 1)
    if z then
        mx, my = cellPos(z[1], z[2], z[3])
        require('src/editor/Editor').update(1 / 60)
    end
    love.mousereleased(mx, my, b or 1)
    love.mouse.getPosition, love.keyboard.isDown = realPos, realKeys
end
local function keys(k, ...)
    local want, real = {}, love.keyboard.isDown
    for _, m in ipairs({ ... }) do want[m] = true end
    love.keyboard.isDown = function(...) for _, x in ipairs({ ... }) do if want[x] then return true end end return false end
    love.keypressed(k)
    love.keyboard.isDown = real
end
function editCase()
    local Ed = require 'src/editor/Editor'
    local E = Ed.state()
    local Model = require 'src/editor/EditorModel'
    local Tiles = require 'src/world/tiles/Tiles'
    local ET = require('src/world/entities/Entities').types
    local TT, Codec, json = Tiles.types, Tiles.codec, require 'libs/json'
    local N = function(name) return TT.byName[name].id end
    if frame == 4 then
        -- un nivel vacío en el editor (sin archivo: Guardar no puede pisar nada)
        E.model = Model.new(24, 14, 'prueba'); E.model.path = nil
        E.undo, E.redo, E.levelDirty = {}, {}, true
        E.zoom, E.camX, E.camY = 0.6, -20, -60
        E.minimap = false
        return
    end
    if frame == 6 then
        local m = E.model
        for r = 1, m.height do for c = 1, m.width do m.tiles[r][c] = TILE_EMPTY end end
        m.playerStart = { 20, 12 }
        local function pick(k, id) E.pick = { kind = k, id = id }; E.tool = 'brush'; E.Sel.clear() end
        -- MOVER un bloque suelto con su agua debajo y un Activador con sus conexiones
        pick('block', N('temple_brick')); drag({ 3, 3 }); drag({ 4, 3 })
        keys('v'); drag({ 3, 3 }); drag({ 3, 3 }, { 3, 6 })
        check('mover', m:cell(3, 3).block == nil and m:cell(3, 6).block == N('temple_brick') and m:cell(4, 3).block == N('temple_brick'), 'un bloque se elige con un clic y se arrastra; el de al lado no')
        keys('z', 'lctrl')
        check('deshacer', E.model:cell(3, 3).block == N('temple_brick') and E.model:cell(3, 6).block == nil, 'Ctrl+Z lo devuelve')
        m = E.model
        -- EL HISTORIAL DE REHACER sobrevive a un clic que no cambia nada
        local nr = #E.redo
        drag({ 15, 2 })
        check('rehacer', nr == 1 and #E.redo == 1, 'un clic en vacío no pierde el rehacer: ' .. nr .. ' → ' .. #E.redo)
        -- MEZCLA: recuadro con bloque, entidad, mini, pincho y agua; mover, y todo con sus sitios
        local door
        for _, t in ipairs(ET.list) do if t.activatable and not t.editorHide and t.placement ~= 'sub' and not door then door = t.name end end
        m:placeBlock(3, 8, N('switch_on')); m:placeBlock(4, 8, N('switchblock_on') )
        local e = m:addEntity(door, 5, 8)
        m:toggleLink(3, 8, tonumber(e.props.id) or 1); m:setBlockLink(4, 8, { 3, 8 })
        m:setSubtile(6, 8, 1, 'temple_brick', true); m:placeSpike(6, 8, 4, 0); m:paintWater(7, 8, true)
        m:placeBlock(8, 8, N('fake_solid')); m:setFakeLook(8, 8, 'temple_brick')
        keys('v'); drag({ 2, 7 }, { 9, 9 })
        local n = E.Sel.counts()
        check('recuadro', #E.sel == 7 and n.block == 3 and n.entity == 1 and n.mini == 1 and n.spike == 1 and n.water == 1,
              ('un recuadro coge de todo: %d cosas'):format(#E.sel))
        drag({ 3, 8 }, { 5, 11 })
        check('juntos', m:cell(5, 11).block == N('switch_on') and m:cell(3, 8).block == nil and e.col == 7 and e.row == 11 and m:subtileAt(8, 11, 1) and m:cell(8, 11).spikes[4] == 0
              and m:cell(9, 11).water and not m:cell(7, 8).water and m:fakeLookAt(10, 11) == 'temple_brick', 'se mueven a la vez: bloques, objeto, mini, pincho, agua y aspecto del falso')
        local bl = m:blockLinkAt(6, 11)
        check('conexion', m:hasLink(5, 11, tonumber(e.props.id) or 1) and bl and bl.from[1] == 5 and bl.from[2] == 11, 'las conexiones viajan con el Activador')
        -- COPIAR y PEGAR: también las conexiones, con otro número
        keys('c', 'lctrl'); keys('v', 'lctrl')
        drag({ 14, 5 })
        local e2 = E.Sel.counts().entity == 1 and #m.entities == 2 and m.entities[2]
        local linked = e2 and #m.links == 2 and e2.props.id ~= e.props.id
        check('pegar', linked and #E.sel == 7 and not E.paste, 'Ctrl+C / Ctrl+V: una copia con su propio número y sus conexiones')
        keys('delete')
        check('suprimir', #m.entities == 1 and #m.links == 1 and #E.sel == 0, 'Supr borra toda la selección y sus conexiones')
        -- BORRADOR general: la clase de lo primero manda en todo el trazo
        m:placeBlock(12, 3, N('temple_brick')); m:placeBlock(14, 3, N('temple_brick')); local foe = assert(m:addEntity('crabby', 13, 3))
        keys('e'); drag({ 12, 3 }, { 14, 3 })
        check('borrador', not m:cell(12, 3).block and not m:cell(14, 3).block and m:entityAt(13, 3) == foe, 'arrastrar borrando bloques no se lleva al enemigo')
        drag({ 13, 3 })
        check('borrador2', m:entityAt(13, 3) == nil, 'otro clic borra al enemigo con la misma herramienta')
        -- MINI (M) y FALSO (T): el mismo bloque de la paleta
        pick('block', N('temple_brick')); keys('m'); drag({ 12, 5, 2 }); keys('t'); drag({ 12, 5, 3 })
        local a, b = m:subtileAt(12, 5, 2), m:subtileAt(12, 5, 3)
        check('mini', a and a.kind == 'temple_brick' and a.solid and b and not b.solid, 'M pone un mini; con T, un mini que se atraviesa')
        keys('m'); drag({ 13, 5 })
        check('falso', m:realVersion(13, 5) == N('temple_brick') and TT.get(m:cell(13, 5).block).fake, 'T pone el ladrillo falso, con aspecto de ladrillo')
        keys('t')
        -- El cuentagotas lo reconoce
        keys('i'); drag({ 12, 5, 3 })
        check('gotero', E.mini and E.fake and E.pick.id == N('temple_brick') and E.tool == 'brush', 'el cuentagotas copia el bloque, que es mini y que es falso')
        E.mini, E.fake = false, false
        -- AGUA: una sola; con un bloque se combina
        m:placeBlock(16, 5, N('temple_brick')); pick('water'); drag({ 15, 5 }, { 16, 5 })
        check('agua', m:cell(15, 5).water and m:cell(16, 5).water and m:cell(16, 5).block == N('temple_brick'), 'un solo pincel: llena la vacía y sumerge el bloque')
        -- DESHACER el aspecto de un falso y los bloques que se descubren
        m.extra = m.extra or {}
        m.extra.revealBlocks = { { col = 5, row = 11 } }          -- (el Activador)
        local snap = m:snapshot(); m:setFakeLook(13, 5, 'solid'); m.extra.revealBlocks = nil; m:restore(snap)
        check('aspecto', m:realVersion(13, 5) == N('temple_brick') and m.extra.revealBlocks and #m.extra.revealBlocks == 1, 'deshacer recupera el aspecto del falso y revealBlocks')
        -- TAMAÑO por la izquierda y por arriba: todo se corre
        e = m.entities[1]                                    -- (deshacer puso copias)
        local ec, er = e.col, e.row
        m:resize(m.width + 2, m.height + 1, true, true)
        check('tamano', e.col == ec + 2 and e.row == er + 1 and m:hasLink(7, 12, tonumber(e.props.id) or 1) and m:realVersion(15, 6) == N('temple_brick') and m.extra.revealBlocks[1].col == 7
              and m.playerStart[1] == 22, 'crecer por la izquierda y por arriba lo mueve todo, conexiones y aspectos incluidos')
        -- BARRA RÁPIDA
        E.hotbar = {}
        pick('block', N('temple_brick')); keys('1', 'lctrl'); pick('spike'); keys('1')
        check('barra', E.pick.kind == 'block' and E.pick.id == N('temple_brick') and E.hotbar[1].pin, 'Ctrl+1 fija y 1 lo elige')
        -- PALETA: todo lo que se puede poner sale en alguna pestaña
        E.tab, E.search = 'all', ''
        local seen = {}
        local cats = E.paletteItems()
        for _, l in pairs(cats) do for _, it in ipairs(l) do
            seen[it.pick.kind .. ':' .. tostring(it.pick.id)] = true
            for _, v in ipairs(it.variants or {}) do seen['entity:' .. v] = true end
        end end
        local miss = {}
        for _, t in ipairs(TT.list) do if not t.editorHide and not t.fake and not t.flappyOnly and t.id ~= TILE_EMPTY and t.id ~= TILE_WATER and not seen['block:' .. t.id] then miss[#miss + 1] = t.name end end
        for _, t in ipairs(ET.list) do if not t.editorHide and not t.flappyOnly and not seen['entity:' .. t.name] then miss[#miss + 1] = t.name end end
        for _, k in ipairs({ 'spawn', 'water', 'spike', 'zone', 'room', 'vent' }) do if not seen[k .. ':nil'] then miss[#miss + 1] = k end end
        -- (y todo falso del catálogo se alcanza con T desde su bloque)
        local reach = {}
        for _, t in ipairs(TT.list) do local fv = Model.fakeVersion(t.id); if fv then reach[fv.id] = true end end
        for _, t in ipairs(TT.list) do if t.fake and not t.editorHide and not reach[t.id] and t.id ~= Model.FAKE_SPIKE_BASE then miss[#miss + 1] = 'falso ' .. t.name end end
        check('paleta', #miss == 0, #miss == 0 and 'no falta nada' or 'faltan: ' .. table.concat(miss, ', '))
        -- AJUSTES: a una caja no se le ofrece lo de los enemigos; a un enemigo, sí
        local function common(name) local k = 0 for _, p in ipairs(ET.editorSchema(ET.get(name))) do if p.common then k = k + 1 end end return k end
        check('ajustes', common('key') == 0 and common('crabby') > 0, ('comunes que salen: llave %d, Crabby %d'):format(common('key'), common('crabby')))
        -- HOJA DE TEXTOS: solo cambia su fila (sin escribir en el repo)
        local Sheet, Lang = require 'src/editor/LangSheet', require 'src/core/Lang'
        local src = love.filesystem.read(Lang.FILE)
        local S = Sheet.parse(src)
        local bad = 0
        for _, r in ipairs(S.rows) do if r.key ~= '' and r.key:sub(1, 1) ~= '#' then
            local out = Sheet.parse(Sheet.put(src, r.key, { es = 'x, "y"\nz' })); if #out.rows ~= #S.rows or Sheet.texts(out, out.byKey[r.key]).es ~= 'x, "y"\nz' or out.byKey[r.key].cells[S.keyCol] ~= r.key then bad = bad + 1 end
            break
        end end
        local add = Sheet.put(src, 'cartel.zz_prueba_1', { es = 'Hola', en = 'Hi' })
        local S2 = Sheet.parse(add)
        local row = S2.byKey['cartel.zz_prueba_1']
        local rest = row and (add:sub(1, row.from - 1) .. add:sub(row.to + 1))
        local clean = rest and (#rest - #src == #S.eol) and #S2.rows == #S.rows + 1
        check('hoja', bad == 0 and clean, ('%d filas; añadir una deja las demás byte a byte'):format(#S.rows))
        -- Un cartel: texto nuevo → clave sola y asignada
        local written
        Sheet.write = function(_, text) written = text; return true end
        local sign = m:addEntity('hint', 18, 4)
        E.Sel.set({ { kind = 'entity', ref = sign } }); E.tool, E.rightTab = 'select', 'sel'
        Ed.openTexts({ props = sign.props, key = 'text' }, 'new')
        ES.sign = sign
        ES.key = E.modal.key
        E.modal.texts.es, E.modal.texts.en, E.modal.dirty = 'Pulsa {jump} para volar', 'Press {jump} to fly', true
        ES.written = function() return written end
        return
    end
    if frame == 9 then shot('edit_textos') end
    if frame == 10 then
        -- clic en «Guardar y usar en el cartel»
        local sw, sh = love.graphics.getDimensions()
        local w, h = math.min(sw - 60, 980), math.min(sh - 60, 620)
        local mx, my = (sw - w) / 2 + w - 220, (sh - h) / 2 + h - 31
        ES.realPos = love.mouse.getPosition
        love.mouse.getPosition = function() return mx, my end
        love.mousepressed(mx, my, 1); love.mousereleased(mx, my, 1)
    end
    if frame == 13 then
        love.mouse.getPosition = ES.realPos
        local out = ES.written()
        check('cartel', out and out:find(ES.key, 1, true) and out:find('Pulsa {jump} para volar', 1, true) and ES.sign.props.text == ES.key and not E.modal,
              'texto nuevo guardado como ' .. ES.key .. ' y puesto en el cartel')
        E.Sel.clear(); E.minimap = true
        -- todos los minis, para verlos
        local m, i = E.model, 0
        for _, k in ipairs(require('src/world/level/SubTiles').KINDS) do
            local name = type(k) == 'table' and (k.kind or k.name or k[1]) or k
            m:setSubtile(3 + math.floor(i / 2) % 9, 8 + math.floor(i / 18), 1 + (i % 2) * 3, name, true); i = i + 1
        end
        E.levelDirty = true; E.unsaved = false
    end
    -- capturas del panel derecho con cada clase de cosa, y la ayuda
    if frame == 16 then shot('edit_minis') end
    if frame == 17 then E.Sel.set({ { kind = 'block', c = 15, r = 6 } }) end
    if frame == 19 then shot('edit_falso') end
    if frame == 20 then E.Sel.all() end
    if frame == 22 then shot('edit_mezcla') end
    if frame == 23 then for _, v in ipairs({ 'spike', 'water', 'mini' }) do ES.v = ES.v or {}; for _, it in ipairs(require('src/editor/Editor').state().sel) do if it.kind == v then ES.v[#ES.v + 1] = it; break end end end end
    if frame >= 24 and frame <= 26 then E.Sel.set({ ES.v[frame - 23] }) end
    if frame == 27 then E.Sel.set({ { kind = 'spawn' } }) end
    if frame == 28 then E.Sel.set({ { kind = 'entity', ref = ES.sign } }) end
    if frame == 30 then shot('edit_cartel') end
    if frame == 31 then key('f1') end
    if frame == 33 then shot('edit_ayuda') end
    if frame == 34 then E.modal = nil; E.rightTab = 'level'; E.Sel.clear(); local ui = require 'src/editor/ui'; ui.state.sections['lvl:rules'] = true end
    if frame == 36 then shot('edit_nivel') end
    -- LA MÚSICA del editor (con el volumen a 0): la suya, escuchar otra y volver, apagarla, y al probar se calla
    if frame == 37 then
        love.audio.setVolume(0)
        E.musicOn = true; Ed.ambient()
        local on = E.ambientOn and love.audio.getActiveSourceCount() > 0
        Ed.previewMusic('pradera_1'); local other = E.preview == 'pradera_1' and not E.ambientOn
        Ed.previewMusic(nil); local back = E.ambientOn and not E.preview
        Ed.toggleMusic(); local off = not E.ambientOn and E.pref('music') == false
        Ed.toggleMusic()
        check('musica', on and other and back and off and E.ambientOn, ('la suya %s · otra %s · vuelve %s · se apaga y se recuerda %s'):format(tostring(on), tostring(other), tostring(back), tostring(off)))
    end
    if frame == 40 then
        E.unsaved = false
        print('capturas en ' .. love.filesystem.getSaveDirectory() .. '/editor_open_edit_{textos,minis,falso,mezcla,cartel,ayuda,nivel}.png')
        print(PL.ok and 'TODO OK' or 'HAY FALLOS'); love.event.quit(PL.ok and 0 or 1)
    end
end

-- ── ROOMS=1: las salas de puzle ──
function roomsCase()
    local E = require('src/editor/Editor').state()
    local Model = require 'src/editor/EditorModel'
    local Tiles = require 'src/world/tiles/Tiles'
    local json = require 'libs/json'
    local N = function(name) return Tiles.types.byName[name].id end
    -- un nivel de 50×14 con suelo en la fila 12 (se está de pie en la 11)
    local function blank()
        local m = Model.new(50, 14, 'prueba'); m.path = nil
        for r = 1, m.height do for c = 1, m.width do m.tiles[r][c] = r >= 12 and TILE_BORDER or TILE_EMPTY end end
        m.playerStart = { 48, 11 }
        return m
    end
    if frame == 4 then
        E.model = blank(); E.undo, E.redo, E.levelDirty = {}, {}, true
        E.zoom, E.camX, E.camY = 0.5, -20, -60
        E.minimap = false
        return
    end
    if frame == 6 then
        local function pick() E.pick = { kind = 'room' }; E.tool = 'brush'; E.Sel.clear() end
        local eq; eq = function(a, b)                       -- (tabla a tabla: json.encode no ordena las claves)
            if type(a) ~= 'table' or type(b) ~= 'table' then return a == b end
            for k, v in pairs(a) do if not eq(v, b[k]) then return false end end
            for k in pairs(b) do if a[k] == nil then return false end end
            return true
        end
        local function entryIs(rm, c, r) return rm and rm.entry and rm.entry[1] == c and rm.entry[2] == r end
        -- CREAR arrastrando: con su entrada en el primer sitio firme desde la izquierda
        pick(); drag({ 3, 4 }, { 12, 11 })
        local m = E.model
        local rm = m.rooms and m.rooms[1]
        check('crear', rm and #m.rooms == 1 and rm.id == 1 and rm.col == 3 and rm.row == 4 and rm.w == 10 and rm.h == 8 and entryIs(rm, 3, 11)
              and E.tool == 'select' and E.Sel.ref('room') == rm, 'arrastrar crea la sala, queda elegida y con su entrada')
        if not rm then print('HAY FALLOS'); love.event.quit(1); return end
        -- UN CLIC: una pantalla (20×11), recortada al mapa
        pick(); drag({ 14, 1 })
        local r2 = m.rooms[2]
        check('clic', r2 and r2.id == 2 and r2.w == 20 and r2.h == 11 and r2.col == 14, 'un clic crea una de 20×11')
        -- DESHACER y REHACER
        keys('z', 'lctrl'); local n1 = #E.model.rooms
        keys('y', 'lctrl'); local n2 = #E.model.rooms
        check('deshacer', n1 == 1 and n2 == 2, ('deshacer la quita y rehacer la devuelve: %d, %d'):format(n1, n2))
        m = E.model; rm = m.rooms[1]
        -- LA ENTRADA se arrastra (con la sala elegida)
        E.Sel.set({ { kind = 'room', ref = rm } }); E.tool = 'select'
        drag({ 3, 11 }, { 6, 11 })
        check('entrada', entryIs(rm, 6, 11) and rm.col == 3, 'arrastrar la entrada la mueve, y la sala se queda')
        -- EL TAMAÑO, por su esquina
        drag({ 12, 11 }, { 13, 11 })
        check('tamano', rm.w == 11 and rm.h == 8 and entryIs(rm, 6, 11), 'la esquina la hace más ancha')
        -- GUARDAR y releer: lo mismo, y el juego la ve igual
        local back = Model.fromData(json.decode(m:encode()))
        local lv = m:buildLevel()
        check('guardar', eq(back.rooms, m.rooms) and back:encode() == m:encode() and #lv.rooms == 2 and entryIs(lv.rooms[1], 6, 11)
              and not (m.extra and m.extra.rooms), 'guardada y releída es la misma, y al probar el nivel también')
        -- MOVERLA: la entrada va con ella
        E.Sel.set({ { kind = 'room', ref = m.rooms[2] } })
        local a, b = m.rooms[2].entry[1], m.rooms[2].entry[2]
        E.Sel.nudge(1, 0)
        check('mover', m.rooms[2].col == 15 and entryIs(m.rooms[2], a + 1, b), 'al mover la sala, su entrada va con ella')
        E.Sel.nudge(-1, 0)
        -- DUPLICAR: otro número, y su entrada en su sitio
        E.Sel.set({ { kind = 'room', ref = m.rooms[1] } })
        E.camX = 1400                                      -- (la casilla 40, a la vista)
        E.Sel.duplicate(); drag({ 40, 8 })
        local r3 = m.rooms[3]
        check('duplicar', r3 and r3.id == 3 and r3.w == 11 and r3.entry[1] - r3.col == 3 and r3.entry[2] - r3.row == 7 and entryIs(m.rooms[1], 6, 11),
              'una copia con su propio número y su entrada en el mismo sitio de la sala')
        keys('delete')
        check('suprimir', #m.rooms == 2, 'Supr la borra')
        -- CRECER el nivel por la izquierda: sala y entrada se corren
        m:resize(m.width + 3, m.height, true)
        check('crecer', m.rooms[1].col == 6 and entryIs(m.rooms[1], 9, 11) and m.rooms[1].w == 11, 'crecer 3 columnas por la izquierda la corre 3, entrada incluida')
        m:resize(20, m.height)
        check('encoger', #m.rooms == 2 and m.rooms[2].col + m.rooms[2].w - 1 == 20, 'encoger recorta la que asoma')
        E.shown = m
        -- LAS FUENTES (`source` del tipo: la placa, la madriguera): Conectar empieza en ellas como en un Activador
        do
            E.model = blank(); E.undo, E.redo, E.levelDirty = {}, {}, true
            E.camX, E.camY, E.tool = -20, -60, 'link'
            E.Sel.clear()
            local k = E.model
            local pl, door = k:addEntity('plate', 6, 11), k:addEntity('door', 14, 11)
            k:placeBlock(10, 8, N('switchblock_on')); k:placeBlock(12, 8, N('switchblock_on')); k:placeBlock(30, 9, N('switch_on'))
            local id = tonumber(door.props.id) or 1
            local function linked(c, r, d, bc, br)
                local l = E.model:blockLinkAt(bc or 10, br or 8)
                return E.model:hasLink(c, r, d or id) and l ~= nil and l.from[1] == c and l.from[2] == r
            end
            local function tally() return #E.model.links, #E.model.blockLinks end
            drag({ 6, 11 })
            local src = E.Sel.source and E.Sel.source()
            drag({ 14, 11 }); drag({ 10, 8 })
            check('fuentes', src and src.c == 6 and src.r == 11 and linked(6, 11), 'con Conectar, la placa mueve la puerta y el Bloque ON')
            local again = Model.fromData(json.decode(k:encode()))
            check('fuentes', again:encode() == k:encode() and again:hasLink(6, 11, id) and again:pruneLinks() == 0, 'guardada y abierta es la misma')
            local near, implicit = k:blockSource(12, 8)
            check('fuentes', near and near[1] == 30 and implicit, 'un bloque sin conectar sigue al Activador, aunque la placa esté más cerca')
            E.tool = 'select'; E.Sel.set({ { kind = 'entity', ref = pl } })
            E.Sel.nudge(1, 0)
            local a, b = tally()
            check('fuentes', linked(7, 11) and a == 1 and b == 1, 'al moverla, sus conexiones van con ella')
            keys('z', 'lctrl')
            check('fuentes', linked(6, 11), 'deshacer las devuelve')
            k = E.model
            pl, door = k:entityAt(6, 11), k:entityAt(14, 11)
            E.Sel.set({ { kind = 'entity', ref = pl }, { kind = 'entity', ref = door }, { kind = 'block', c = 10, r = 8 } })
            E.camX = 1400                                      -- (la casilla 36, a la vista también en una ventana estrecha)
            E.Sel.duplicate(); drag({ 36, 9 })
            local p2, d2
            for _, e in ipairs(k.entities) do if e.type == 'plate' and e ~= pl then p2 = e elseif e.type == 'door' and e ~= door then d2 = e end end
            a, b = tally()
            check('fuentes', p2 and d2 and d2.props.id ~= door.props.id and a == 2 and b == 2 and linked(6, 11)
                  and linked(p2.col, p2.row, d2.props.id, 10 + p2.col - 6, 8 + p2.row - 11), 'duplicada con su puerta y su bloque, cada una mueve lo suyo')
            keys('z', 'lctrl')
            k = E.model
            k:resize(k.width + 3, k.height, true)
            check('fuentes', linked(9, 11, nil, 13, 8), 'al crecer el nivel por la izquierda se corren')
            -- (borrarla: con Supr y con la herramienta Borrar; pintar otra cosa en su casilla no la desconecta)
            k:setId(9, 11, N('switchblock_on')); k:setId(9, 11, 0)
            check('fuentes', linked(9, 11, nil, 13, 8), 'pintar y borrar un bloque en su casilla no la desconecta')
            E.Sel.set({ { kind = 'entity', ref = k:entityAt(9, 11) } }); keys('delete')
            a, b = tally()
            keys('z', 'lctrl')
            local back = linked(9, 11, nil, 13, 8)
            E.camX, E.tool = -20, 'erase'
            drag({ 9, 11 })
            local a2, b2 = tally()
            check('fuentes', a == 0 and b == 0 and back and not E.model:entityAt(9, 11) and a2 == 0 and b2 == 0, 'borrada, sus conexiones se van con ella')
            E.model, E.tool = m, 'select'
        end
        -- LOS AVISOS, cada uno en su caso y en ninguno de los otros
        local function pad(k, c, r) return assert(k:addEntity('roomreset', c, r)) end
        local function good()                               -- (dos salas bien hechas, cada una con su botón)
            local k = blank()
            k.rooms = {}
            k:addRoom(2, 4, 12, 11); k:addRoom(14, 4, 24, 11)
            pad(k, 4, 11); pad(k, 16, 11)
            return k
        end
        local WARN = {
            solape = { 'error', 'La sala #1 se solapa con la sala #2' },
            entrada = { 'error', 'La entrada de la sala #1 no es un sitio donde se pueda estar de pie' },
            boton = { 'error', 'Botón de reinicio (30,11) fuera de toda sala' },
            sinboton = { 'warn', 'La sala #2 no tiene botón de reinicio' },
            aplastador = { 'warn', 'Aplastador (30,11) fuera de toda sala: no se podrá recolocar' },
            conexion = { 'warn', 'Conexión entre salas: el Activador (6,11) está en la sala #1 y mueve algo de la sala #2' },
            jefe = { 'warn', 'La sala #1 tiene un jefe o una inundación dentro: el reinicio no los restaura' },
            dos = { 'error', 'Dos activadores en la casilla (6,11)' },
            placa = { 'warn', 'Placa de presión (6,11): no mueve nada (herramienta Conectar, K)' },
            madriguera = { 'warn', 'Madriguera final (10,11): no mueve nada (herramienta Conectar, K)' },
            gummy = { 'warn', 'Gummy del camino (30,11) fuera de toda sala: no se podrá reiniciar' },
            pareja1 = { 'warn', 'La sala #1 tiene 1 Aplastador de la pareja 1: los gemelos son dos' },
            pareja3 = { 'warn', 'La sala #1 tiene 3 Aplastadores de la pareja 2: los gemelos son dos' },
            suelto = { 'warn', 'Aplastador #1 (8,8): no tiene ningún Activador ON/OFF conectado (herramienta Conectar, K)' },
            sinmadriguera = { 'warn', 'La sala #1 tiene un Gummy del camino y ninguna madriguera final' },
        }
        local function linkTo(k, typ, c, r)
            k:placeBlock(6, 11, N('switch_on')); local e = assert(k:addEntity(typ, c, r)); k:toggleLink(6, 11, tonumber(e.props.id) or 1); return e
        end
        -- (una placa en (6,11) que mueve una puerta; el Gummy, soltado por ella)
        local function plateTo(k, typ, c, r)
            if not k:entityAt(6, 11) then assert(k:addEntity('plate', 6, 11)) end
            local e = assert(k:addEntity(typ, c, r)); k:toggleLink(6, 11, tonumber(e.props.id) or 1); return e
        end
        local function burrowTo(k, c)
            assert(k:addEntity('burrow', c, 11)); local e = assert(k:addEntity('door', 11, 11)); k:toggleLink(c, 11, tonumber(e.props.id) or 1)
        end
        local function twinAt(k, n, ...)
            for _, c in ipairs({ ... }) do assert(k:addEntity('crusher', c, 8)).props.twin = n end
        end
        local CASES = {
            { 'placa_bien', nil, function(k) plateTo(k, 'door', 9, 11) end },
            { 'placa_bloque', nil, function(k) assert(k:addEntity('plate', 6, 11)); k:placeBlock(9, 9, N('switchblock_on')); k:setBlockLink(9, 9, { 6, 11 }) end },
            { 'placa', 'placa', function(k) assert(k:addEntity('plate', 6, 11)) end },
            { 'dos', 'dos', function(k) plateTo(k, 'door', 9, 11); k:placeBlock(6, 11, N('switch_on')) end },
            { 'dos_placas', 'dos', function(k) plateTo(k, 'door', 9, 11); assert(k:addEntity('plate', 6, 11)) end },
            { 'camino_bien', nil, function(k) plateTo(k, 'trailgummy', 8, 11); burrowTo(k, 10) end },
            { 'madriguera', 'madriguera', function(k) assert(k:addEntity('burrow', 10, 11)) end },
            { 'gummy', 'gummy', function(k) plateTo(k, 'trailgummy', 30, 11) end },
            { 'sinmadriguera', 'sinmadriguera', function(k) plateTo(k, 'trailgummy', 8, 11) end },
            { 'conexion_placa', 'conexion', function(k) plateTo(k, 'door', 20, 11) end },
            { 'gemelos_bien', nil, function(k) twinAt(k, 1, 8, 10); twinAt(k, 3, 20, 22) end },
            { 'gemelo_solo', 'pareja1', function(k) twinAt(k, 1, 8) end },
            { 'aplastador_suelto', 'suelto', function(k) assert(k:addEntity('crusher', 8, 8)) end },
            { 'aplastador_iman', nil, function(k) assert(k:addEntity('crusher', 8, 8)); assert(k:addEntity('magnet', 10, 8)) end },
            { 'iman_otra_sala', 'suelto', function(k) assert(k:addEntity('crusher', 8, 8)); assert(k:addEntity('magnet', 22, 8)) end },
            { 'gemelos_tres', 'pareja3', function(k) twinAt(k, 2, 8, 9, 10) end },
            { 'bien', nil, function() end },
            { 'bien_enlace', nil, function(k) linkTo(k, 'crusher', 9, 11) end },
            { 'solape', 'solape', function(k) k.rooms[2].col, k.rooms[2].w = 12, 13 end },
            { 'entrada', 'entrada', function(k) k.rooms[1].entry = { 5, 6 } end },
            { 'entrada_muro', 'entrada', function(k) k:placeBlock(k.rooms[1].entry[1], k.rooms[1].entry[2] - 1, N('temple_brick')) end },
            { 'entrada_fuera', 'entrada', function(k) k.rooms[1].entry = { 13, 11 } end },
            { 'boton', 'boton', function(k) pad(k, 30, 11) end },
            { 'sinboton', 'sinboton', function(k) table.remove(k.entities, 2) end },
            { 'aplastador', 'aplastador', function(k) linkTo(k, 'crusher', 30, 11) end },
            { 'conexion', 'conexion', function(k) linkTo(k, 'crusher', 20, 11) end },
            { 'conexion_bloque', 'conexion', function(k)
                k:placeBlock(6, 11, N('switch_on')); k:placeBlock(20, 9, N('switchblock_on')); k:setBlockLink(20, 9, { 6, 11 }) end },
            -- (un Bloque ON/OFF sin conectar obedece al Activador más cercano, esté donde esté)
            { 'conexion_auto', 'conexion', function(k) k:placeBlock(6, 11, N('switch_on')); k:placeBlock(20, 9, N('switchblock_on')) end },
            { 'auto_en_su_sala', nil, function(k) k:placeBlock(6, 11, N('switch_on')); k:placeBlock(9, 9, N('switchblock_on')) end },
            { 'auto_beep', nil, function(k) k:placeBlock(6, 11, N('switch_on')); k:placeBlock(20, 9, N('beepblock_pink')) end },
            { 'inundacion', 'jefe', function(k) assert(k:addEntity('flood', 8, 9)) end },
        }
        for _, cs in ipairs(CASES) do
            local k = good(); cs[3](k)
            local got, extra = false, nil
            for _, w in ipairs(k:validate()) do
                for id, want in pairs(WARN) do
                    if w[2] == want[2] then if id == cs[2] and w[1] == want[1] then got = true else extra = w[2] end
                    elseif w[2]:find('sala', 1, true) or w[2]:find('no mueve nada', 1, true) or w[2]:find('Dos activadores', 1, true)
                        or w[2]:find('ya no hay un bloque', 1, true) then
                        local known = false
                        for _, x in pairs(WARN) do if x[2] == w[2] then known = true end end
                        if not known then extra = w[2] end
                    end
                end
            end
            check('aviso:' .. cs[1], (got or not cs[2]) and not extra, extra and ('sobra: ' .. extra) or cs[2] and (got and WARN[cs[2]][2] or 'NO SALE: ' .. WARN[cs[2]][2]) or 'ninguno')
        end
        -- Para la captura: una sala elegida, con un Aplastador y su botón
        m:addEntity('crusher', 12, 8); m:addEntity('roomreset', 8, 11)
        -- (…y los objetos del Gummy del camino, con la placa elegida y conectada)
        m:addEntity('trailgummy', 7, 11); m:addEntity('burrow', 15, 11); m:addEntity('turnarrow', 13, 11); m:addEntity('popblock', 9, 8)
        m:addEntity('popspikes', 11, 11)
        local pl = m:addEntity('plate', 10, 11)
        for _, e in ipairs(m.entities) do if e.type == 'popspikes' or e.type == 'trailgummy' then m:toggleLink(10, 11, e.props.id) end end
        E.Sel.set({ { kind = 'entity', ref = pl } }); E.tool, E.rightTab = 'select', 'sel'
        E.levelDirty, E.camX, E.camY = true, -20, -20
        return
    end
    if frame == 10 then
        local inst
        for i, e in ipairs(E.model.entities) do if e.type == 'crusher' then inst = E.instances[i] end end
        check('no_cae', inst and math.abs(inst.y - 7.5 * TILE_PX) < 1, 'el Aplastador se ve donde se coloca (no tiene gravedad)')
    end
    if frame == 12 then shot('salas') end
    if frame == 16 then
        print('captura en ' .. love.filesystem.getSaveDirectory() .. '/editor_open_salas.png')
        E.unsaved = false
        print(PL.ok and 'TODO OK' or 'HAY FALLOS'); love.event.quit(PL.ok and 0 or 1)
    end
end
local gameUpdate = love.update
function love.update(dt)
    frame = frame + 1
    gameUpdate(dt)
    if PLAY then
        -- (WIN=1813x1014: tamaño de ventana, p. ej. el del usuario)
        if frame == 2 and os.getenv('WIN') == 'full' then
            love.window.setFullscreen(true, 'desktop')
            if love.resize then love.resize(love.graphics.getDimensions()) end
            print('ventana: ' .. table.concat({ love.graphics.getDimensions() }, 'x') .. ' dpi ' .. love.window.getDPIScale())
        elseif frame == 2 and os.getenv('WIN') then
            local w, h = os.getenv('WIN'):match('(%d+)x(%d+)')
            love.window.updateMode(tonumber(w), tonumber(h), { resizable = true })
            print('ventana: ' .. table.concat({ love.graphics.getDimensions() }, 'x'))
            if love.resize then love.resize(tonumber(w), tonumber(h)) end
        end
        if frame == 2 then require('src/editor/Editor').state().tab = 'deco' end      -- (la paleta de Decoración sale en la captura)
        if frame == 4 then love.graphics.captureScreenshot(function(img) img:encode('png', 'editor_open_play_ed.png') end) end
        if frame == 6 then key('f5') end
        local st = gStateMachine and gStateMachine:_top()
        if frame > 8 and st and st.player and st.level then
            local z = (st.level.bossZones or {})[1]
            if z and not PLAY_placed then
                PLAY_placed = true
                st.player.x, st.player.y = z.x0 + 2 * TILE_PX, z.y1 - 2 * TILE_PX
            end
            if not z then
                if not PLAY_t0 and os.getenv('AT') then
                    -- AT=col,fila: pone al jugador ahí (capturas de cualquier parte del nivel)
                    local c, r = os.getenv('AT'):match('(%d+),(%d+)')
                    st.player.x, st.player.y = (tonumber(c) - 0.5) * TILE_PX, (tonumber(r) - 0.5) * TILE_PX
                    st.player.spawnX, st.player.spawnY = st.player.x, st.player.y
                end
                PLAY_t0 = PLAY_t0 or frame
                for i, sec in ipairs({ 0.5, 1.2, 2.0, 2.8, 3.8 }) do
                    PLAY_shot = PLAY_shot or {}
                    if frame >= PLAY_t0 + math.floor(sec * 60) and not PLAY_shot[i] then
                        PLAY_shot[i] = true
                        love.graphics.captureScreenshot(function(img) img:encode('png', 'editor_open_play_' .. i .. '.png') end)
                    end
                end
                if frame >= PLAY_t0 + 240 then
                    print('capturas en ' .. love.filesystem.getSaveDirectory() .. '/editor_open_play_*.png')
                    print('TODO OK'); love.event.quit(0)
                end
            end
            if z and z.state == 'fight' then
                PLAY_fight = PLAY_fight or frame
                if frame == PLAY_fight + 90 then
                    love.graphics.captureScreenshot(function(img) img:encode('png', 'editor_open_play.png') end)
                end
                if frame == PLAY_fight + 96 then
                    print('captura en ' .. love.filesystem.getSaveDirectory() .. '/editor_open_play.png')
                    print('TODO OK'); love.event.quit(0)
                end
            end
        end
        if PLAY_t0 and not (st and st.player) and frame >= PLAY_t0 + 240 then
            print('TODO OK'); love.event.quit(0)           -- (p. ej. el jugador estaba muriendo)
        end
        if frame > 3000 then print('FALLA: la pelea no empezó'); love.event.quit(1) end
        return
    end
    if EDIT then return editCase() end
    if ROOMS then return roomsCase() end
    if SAFETY then return safetyCase() end
    if PLANE then return planeCase() end
    if LINKS then
        if frame == 8 then key('k') end
        if frame == 12 then
            -- clic en la casilla (3,3): cámara inicial (-40,-40) al 75 %
            local mx, my = 292 + (2.5 * 64 + 40) * 0.75, 46 + (2.5 * 64 + 40) * 0.75
            local realPos = love.mouse.getPosition
            love.mouse.getPosition = function() return mx, my end
            love.mousepressed(mx, my, 1); love.mousereleased(mx, my, 1)
            love.mouse.getPosition = realPos
        end
        if frame == 20 then love.graphics.captureScreenshot(function(img) img:encode('png', 'editor_open_links.png') end) end
        if frame == 26 then
            local E = require('src/editor/Editor').state()
            check('conectar', E.tool == 'link' and E.Sel.switch() ~= nil, 'K y un clic en el Activador lo eligen')
            print('captura en ' .. love.filesystem.getSaveDirectory() .. '/editor_open_links.png')
            print(PL.ok and 'TODO OK' or 'HAY FALLOS'); love.event.quit(PL.ok and 0 or 1)
        end
        return
    end
    if frame == 5 then key('o', true) end
    if frame == 10 then shot(1) end
    if frame >= 12 and frame < 42 then key('down') end
    if frame == 50 then shot(2) end
    if frame == 55 then key('escape') end
    if frame == 60 then key('m') end                    -- los mini bloques: el mismo bloque con M
    if frame == 66 then shot(3) end
    -- Pestaña Nivel con todas sus secciones abiertas (Fondo y clima, Música...)
    if frame == 68 then
        local E = require('src/editor/Editor').state()
        E.rightTab = 'level'
        local ui = require 'src/editor/ui'
        for _, k in ipairs({ 'lvl:weather' }) do ui.state.sections[k] = true end
    end
    if frame == 74 then shot(4) end
    -- "Guardar como" con el nombre de un nivel que YA existe (de la historia): el primer Guardar solo avisa; el
    -- segundo lo guarda (la escritura se intercepta: nunca toca el repo)
    if frame == 76 then
        local E = require('src/editor/Editor').state()
        E.rightTab = nil
        E.model.save = function(_, p) SAVEAS_PATH = p; return true end
        E.modal = { kind = 'saveas', name = 'valle_soleado' }
    end
    if frame == 79 then key('return') end
    if frame == 82 then
        local E = require('src/editor/Editor').state()
        SAVEAS_1 = { saved = SAVEAS_PATH, confirm = E.modal and E.modal.confirm }
        shot('saveas')
        key('return')
    end
    if frame == 86 then
        local ok = SAVEAS_1.saved == nil and SAVEAS_1.confirm == 'valle_soleado' and SAVEAS_PATH == 'assets/levels/valle_soleado.json'
        print(('%-10s %s  1er Guardar: guarda=%s, avisa=%s; 2º: guarda en %s'):format('guardar', ok and 'OK   ' or 'FALLA',
            tostring(SAVEAS_1.saved), tostring(SAVEAS_1.confirm), tostring(SAVEAS_PATH)))
        if not ok then print('Error: "Guardar como" pisa un nivel existente sin preguntar') end
    end
    -- "Abrir" con el BUSCADOR (el usuario no encontraba el nivel del jefe): tiene el foco al abrir; escribir filtra (sin
    -- tildes ni mayúsculas, por archivo y nombre) e Intro abre el primero que coincide
    if frame == 88 then
        local E = require('src/editor/Editor').state()
        local t0 = love.timer.getTime()
        E.modal = { kind = 'open', files = E.listLevels() }
        local t1 = love.timer.getTime()
        local again = E.listLevels()                                -- (la 2ª vez, de la caché)
        local t2 = love.timer.getTime()
        OPEN_N = #E.modal.files
        -- FILTROS (el usuario: aislar por isla, por modo y los de jefe): la Costa Helada = sus 8 niveles de la historia (los dos de puzle, dentro);
        -- Rey de la Colina = solo niveles con zona de puntos; solo jefes = con jefe (sí el templo del escarabajo, no el
        -- valle soleado); los tres a la vez se combinan
        local files = E.modal.files
        local set = function(v) local t = {} for _, p in ipairs(v) do t[p:match('([^/]+)%.json$')] = true end return t end
        local ch = set(E.filterLevels(files, '', { world = 'costa_helada' }))
        local nch = 0 for _ in pairs(ch) do nch = nch + 1 end
        local koth = E.filterLevels(files, '', { mode = 'koth' })
        local kothOk = #koth > 5
        for _, p in ipairs(koth) do if not files.meta[p].modes.koth then kothOk = false end end
        local boss = set(E.filterLevels(files, '', { boss = true }))
        local both = E.filterLevels(files, '', { world = 'nieve', boss = true })
        local ok = nch == 8 and ch.fabrica_criogenica and ch.astillero_helado and ch.gummy_polizon and ch.bajo_el_hielo and ch.glaciar_cangrejo and ch.lago_de_cristal
            and kothOk and boss.templo_escarabajo and boss.lago_helado and not boss.valle_soleado
            and #both == 1 and both[1]:match('lago_helado') ~= nil
        print(('%-10s %s  Costa Helada %d niveles · Rey de la Colina %d · con jefe %d · Montañas + jefe = %s · lista %.2f s (2ª vez %.2f s)'):format(
            'filtros', ok and 'OK   ' or 'FALLA', nch, #koth, #E.filterLevels(files, '', { boss = true }), tostring(both[1]), t1 - t0, t2 - t1))
        if not ok then print('Error: los filtros del diálogo "Abrir" no aíslan bien') end
        -- ISLA = la isla a la que PERTENECE (el usuario: "no por el fondo que usan"): los secretos con su mundo; fuera de
        -- la historia, la tabla Worlds.MEMBERS (la mina inundada, con fondo de montaña, en las Cuevas); solo sin tabla se
        -- adivina por el fondo, avisado; sin isla, "Otros"
        local Worlds = require 'src/story/Worlds'
        local function inW(w) return set(E.filterLevels(files, '', { world = w })) end
        local costa, cuevas, final, nieve, fort, otros = inW('costa'), inW('cuevas'), inW('final'), inW('nieve'), inW('fortaleza'), inW(E.NO_WORLD)
        local tableOk, bad = true, {}
        local wset = {} for _, W in ipairs(Worlds.LIST) do wset[W.id] = true end
        for id, w in pairs(Worlds.MEMBERS) do
            local m = files.meta['assets/levels/' .. id .. '.json']
            if not love.filesystem.getInfo('assets/levels/' .. id .. '.json') or (w and not wset[w]) or (m and (m.guess or m.world ~= (w or nil))) then
                tableOk = false; bad[#bad + 1] = id
            end
        end
        local gm = files.meta[GUESS_LEVEL]
        local ok2 = costa.guarida_cangrejo_rey and cuevas.gruta_lugubre and final.isla_del_groove and final.mashup_cangrejos
            and cuevas.mina_inundada and not nieve.mina_inundada and costa.rebote_real and otros.EnemyTest and not otros.valle_soleado
            and tableOk and fort.zz_fondo_prueba and gm and gm.guess and not files.meta['assets/levels/mina_inundada.json'].guess
        print(('%-10s %s  secretos en su isla (guarida → Costa, gruta lúgubre → Cuevas, Groove y Mashup → Final) · fuera de la historia por la tabla (%d; mina inundada → Cuevas, no Montañas)%s · adivinado por el fondo: zz_fondo_prueba → %s · Otros %d'):format(
            'isla', ok2 and 'OK   ' or 'FALLA', (function() local n = 0 for _ in pairs(Worlds.MEMBERS) do n = n + 1 end return n end)(),
            #bad > 0 and (' MAL: ' .. table.concat(bad, ', ')) or '', tostring(gm and gm.guess and gm.world), (function() local n = 0 for _ in pairs(otros) do n = n + 1 end return n end)()))
        if not ok2 then print('Error: el filtro Isla no usa la isla a la que pertenece el nivel') end
    end
    if frame == 90 then for ch in ('TEMPLO escarabajo'):gmatch('.') do love.textinput(ch) end end
    if frame == 93 then shot('abrir') end
    if frame == 95 then key('return') end
    if frame == 98 then
        local E = require('src/editor/Editor').state()
        local path = E.model and E.model.path
        local ok = path == 'assets/levels/templo_escarabajo.json' and E.modal == nil and (OPEN_N or 0) > 20
        print(('%-10s %s  %d niveles · «TEMPLO escarabajo» + Intro abre %s'):format('buscar', ok and 'OK   ' or 'FALLA', OPEN_N or 0, tostring(path)))
        if not ok then print('Error: el buscador de "Abrir" no encuentra el nivel') end
    end
    -- NADA SE PIERDE al guardar o probar desde el editor (el usuario: probando el Mega Mashup desde el editor, la arena
    -- de la Gloomy no se ponía a oscuras — el editor tiraba `scenes` —): cada nivel del juego, cargado en el editor y
    -- escrito como lo guarda, conserva todas sus claves de primer nivel; las que el editor no conoce, idénticas
    if frame == 99 then
        local Model = require 'src/editor/EditorModel'
        local json = require 'libs/json'
        local n, lost = 0, {}
        -- (json.encode sigue el orden de pairs, que cambia de una copia a otra: se compara el contenido, no el texto)
        local function same(x, y)
            if type(x) ~= 'table' or type(y) ~= 'table' then return x == y end
            for k, v in pairs(x) do if not same(v, y[k]) then return false end end
            for k in pairs(y) do if x[k] == nil then return false end end
            return true
        end
        for _, f in ipairs(love.filesystem.getDirectoryItems('assets/levels')) do
            if f:match('%.json$') then
                local path = 'assets/levels/' .. f
                local okA, a = pcall(json.decode, love.filesystem.read(path))
                local m = okA and Model.load(path)
                if m then
                    n = n + 1
                    local okB, b = pcall(json.decode, m:encode())
                    for k, v in pairs(a) do
                        local miss = not okB or b[k] == nil
                        if not miss and not (Model.KNOWN or {})[k] then miss = not same(v, b[k]) end
                        if miss and not (type(v) == 'table' and next(v) == nil) and v ~= false then lost[#lost + 1] = f .. ':' .. k end
                    end
                end
            end
        end
        local m = Model.load('assets/levels/mashup_cangrejos.json')
        local back = json.decode(m:encode())
        local dark3 = back.scenes and back.scenes[3] and back.scenes[3].dark == true
        local ok = n > 40 and #lost == 0 and dark3 and back.event ~= nil
        print(('%-10s %s  %d niveles cargados y escritos por el editor: claves perdidas %d%s · Mashup: escenas %d (la 3ª a oscuras %s), evento %s'):format(
            'conserva', ok and 'OK   ' or 'FALLA', n, #lost, #lost > 0 and (' (' .. table.concat(lost, ', ', 1, math.min(#lost, 6)) .. ')') or '',
            back.scenes and #back.scenes or 0, tostring(dark3), tostring(back.event ~= nil)))
        if not ok then print('Error: el editor pierde datos del nivel al guardar o probar') end
    end
    -- La paleta de Entidades, solo los Enemigos (buscar "enemigos": la categoría)
    if frame == 99 then
        local Ed = require('src/editor/Editor')
        local E = Ed.state()
        E.search = 'enemigos'
    end
    if frame == 102 then shot('entidades') end
    if frame == 103 then require('src/editor/ui').state.scroll.pal = 9999 end      -- (y el final de la lista)
    if frame == 105 then shot('entidades_2') end
    -- LOS FILTROS SE RECUERDAN (el usuario: "es incómodo colocar el filtro a cada rato"): al cerrar y volver a abrir
    -- "Abrir" siguen los tres filtros y el texto (el de «buscar»), también en otra sesión del editor (editor_prefs.json);
    -- "Quitar filtros" los quita todos de un clic (y también para la siguiente vez)
    local function openDlg() local E = require('src/editor/Editor').state(); E.modal = { kind = 'open', files = E.listLevels() } end
    local function dlgClick(which)
        local E = require('src/editor/Editor').state()
        local sw, sh = love.graphics.getDimensions()
        local w, h = math.min(sw - 80, 660), math.min(sh - 80, 180 + #E.modal.files * 34)
        local x, y = (sw - w) / 2, (sh - h) / 2
        local mx, my
        if which == 'isla' then mx, my = x + 145, y + 80 else mx, my = x + 95, y + h - 31 end
        CLICK_UNTIL = frame + 3
        REAL_POS = REAL_POS or love.mouse.getPosition
        love.mouse.getPosition = function() return mx, my end
        love.mousepressed(mx, my, 1); love.mousereleased(mx, my, 1)
    end
    if CLICK_UNTIL and frame >= CLICK_UNTIL then love.mouse.getPosition = REAL_POS; CLICK_UNTIL = nil end
    local function md() return require('src/editor/Editor').state().modal end
    if frame == 108 then openDlg() end
    if frame == 110 then REM = { q1 = md().query }; dlgClick('isla') end
    if frame == 114 then REM.w1 = md().filters.world; shot('abrir_filtros') end
    if frame == 115 then require('src/editor/Editor').state().modal = nil end
    if frame == 116 then openDlg() end
    if frame == 118 then REM.w2, REM.q2 = md().filters.world, md().query
        require('src/editor/Editor').state().modal = nil
        require('src/editor/Editor').state().forgetOpenPrefs()             -- (otra sesión: lo relee del archivo)
        openDlg() end
    if frame == 120 then REM.w3, REM.q3 = md().filters.world, md().query; dlgClick('quitar') end
    if frame == 124 then
        local E = require('src/editor/Editor').state()
        REM.reset = md().filters.world == nil and md().filters.mode == nil and md().filters.boss == nil and md().query == ''
            and #E.filterLevels(md().files, md().query, md().filters) == #md().files
        md().query = 'prueba por el fondo'                -- (sin guardarlo: la captura del aviso "(por el fondo)")
        shot('abrir_fondo')
    end
    if frame == 125 then local E = require('src/editor/Editor').state(); E.modal = nil; E.forgetOpenPrefs(); openDlg() end
    if frame == 127 then
        local f = md().filters
        local again = f.world == nil and f.mode == nil and f.boss == nil and md().query == ''
        local q = 'TEMPLO escarabajo'
        local ok = REM.q1 == q and REM.w1 == 'pradera' and REM.w2 == 'pradera' and REM.q2 == q and REM.w3 == 'pradera'
            and REM.q3 == q and REM.reset and again and love.filesystem.getInfo('editor_prefs.json') ~= nil
        print(('%-10s %s  al reabrir: texto «%s», Isla %s → cerrar y abrir: %s «%s» · otra sesión (archivo): %s «%s» · Quitar filtros: %s, y al reabrir %s'):format(
            'recuerda', ok and 'OK   ' or 'FALLA', tostring(REM.q1), tostring(REM.w1), tostring(REM.w2), tostring(REM.q2),
            tostring(REM.w3), tostring(REM.q3), tostring(REM.reset), again and 'sin filtros' or 'CON filtros'))
        if not ok then print('Error: el diálogo "Abrir" no recuerda (o no quita) los filtros') end
        require('src/editor/Editor').state().modal = nil
        love.filesystem.remove(GUESS_LEVEL)
    end
    if frame == 129 then
        print('capturas en ' .. love.filesystem.getSaveDirectory() .. '/editor_open_{1,2,3,4,saveas,abrir,abrir_filtros,abrir_fondo,entidades,entidades_2}.png')
        print('TODO OK'); love.event.quit(0)
    end
end
