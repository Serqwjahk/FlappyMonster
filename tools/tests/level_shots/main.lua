-- Arnés: FOTO de un nivel entero (para revisar sin jugar cómo queda: terreno, decoraciones,
-- fondo, entidades). Dibuja el nivel de verdad (cielo, tiles, decoraciones, entidades tras 1 s de
-- simulación) a trozos de pantalla y los junta en una imagen reducida.
--   tools/tests/run.sh level_shots -- assets/levels/a.json [b.json ...]
--   SCALE=0.25 (por defecto; 1 = tamaño real)   LIGHT=1 (los niveles a oscuras, sin la oscuridad)
--   CROP=c0,r0,c1,r1  solo ese trozo del nivel (casillas, desde 1, ambos incluidos): para mirar de cerca unos bloques
--   TAG=texto  se añade al nombre de la salida (shot_<nivel>_<texto>.png): antes / después sin pisarse
--   TIME=day|dusk|night  la hora del nivel (un fondo a las tres horas: TIME=night TAG=night)
--   SECS=n  segundos de simulación antes de la foto (1 por defecto): ver una trampa con reloj a su hora (el alud de
--           la_cima cayendo: SECS=11); las inundaciones y mareas avanzan con ella (la marea de bahia_de_las_mareas
--           bajo tierra con SECS=1, sobre el agua fija con SECS=8)
--   FIXED=1  foto REPETIBLE (azar con semilla fija y reloj parado): dos ejecuciones dan el mismo PNG, para
--            comparar antes / después de mover o rehacer algo que no debe cambiar el dibujo
--   HITBOX=1  encima, las CAJAS DE GOLPES de las entidades (como F1 en el juego): ver si el dibujo y la caja van juntos
--   MIRROR=1  el EFECTO DE LA MENTE DEL ESPEJO (src/fx/MirrorMind.lua) encima de cada pantalla, aunque el nivel no lleve
--           `mirror` (un nivel con `mirror` lo lleva siempre): para ver cómo queda cualquier trozo visto por el Espejo
--   VIEWER=col,fila[,carga]  un JUGADOR en esa casilla (con esa carga): se dibuja encima lo que cada entidad enseña a
--           su jugador (renderOverlay: el bocadillo de los carteles de ayuda y de las jaulas Flappy). DEVICE=keyboard|
--           gamepad|touch = el aparato (los iconos de los botones; por defecto keyboard)
--   EDGE=simple|shader  el borde de contraste en ese modo (el simple: el de la Switch y el móvil)
--   FM_ATLAS=0  sin el atlas de dibujo (src/fx/Atlas.lua): con FIXED=1, la foto con él y sin él tiene que ser IGUAL
--   SOLO=col,fila  como en UN JUGADOR (onSoloStart: el Crabby ladrón, los carteles `solo`), con alguien quieto ahí
-- Sin suelo (niveles Flappy, `openBottom`): la foto lleva también la franja que el juego ve por debajo del nivel.
-- Salida: <save>/shot_<nivel>.png  (~/.local/share/love/fm_test_levelshots/)
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
love.graphics.setDefaultFilter('nearest', 'nearest')    -- (como game.lua: píxeles nítidos)
local Atlas = require 'src/fx/Atlas'                     -- (el atlas de dibujo, como en el juego; FM_ATLAS=0 sin él)
-- (EDGE=simple|shader: el borde de contraste en ese modo — src/fx/Edge.lua —; sin él, el de este aparato)
if os.getenv('EDGE') and os.getenv('EDGE') ~= '' then require('src/core/Settings').edge = os.getenv('EDGE') end
Sound = setmetatable({ play = function() end }, { __index = function() return function() end end })
local P = require 'src/network/Protocol'
Input = P.newInputStub()
local json = require 'libs/json'
local Level = require 'src/world/level/Level'
local Entities = require 'src/world/entities/Entities'
local Sky = require 'src/fx/Sky'
local Darkness = require 'src/fx/Darkness'
local BossZones = require 'src/world/systems/BossZones'
local Floods = require 'src/world/systems/Floods'

local FIXED = os.getenv('FIXED') == '1'
if FIXED then love.timer.getTime = function() return 100 end end

local function shot(path)
    if FIXED then math.randomseed(7); love.math.setRandomSeed(7) end
    -- (fuera de assets/ — las arenas de prueba de tools/levelgen/arenas/ —: se lee del disco, desde la raíz del repo)
    local raw = love.filesystem.read(path)
    if not raw then local f = io.open(path, 'r'); if f then raw = f:read('*a'); f:close() end end
    local data = json.decode(raw)
    -- (TIME: la hora del nivel, para ver un fondo a las tres horas sin tocar el nivel)
    if os.getenv('TIME') and os.getenv('TIME') ~= '' then data.time = os.getenv('TIME') end
    local level = Level.fromData(data)
    level.id = level.id or path:match('([^/]+)%.json$')     -- (como Level.new: la comida de su zona Flappy, p. ej.)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    level.liveEntities, level.players = es, {}
    BossZones.link(level, es)
    local solo = { (os.getenv('SOLO') or ''):match('^(%d+),(%d+)$') }
    if solo[1] then
        for _, e in ipairs(es) do if e.onSoloStart then e:onSoloStart(level) end end
        local sx, sy = (solo[1] - 0.5) * TILE_PX, (solo[2] - 0.5) * TILE_PX
        level.players = { { x = sx, y = sy, alive = true,                      -- (con su caja: lo miran las plantas…)
                            getOuterBounds = function() return { x = sx - 24, y = sy - 32, w = 48, h = 64 } end,
                            getInnerBounds = function() return { x = sx - 20, y = sy - 28, w = 40, h = 56 } end } }
    end
    for _ = 1, math.max(1, math.floor((tonumber(os.getenv('SECS')) or 1) * 60 + 0.5)) do
        level.solidBodies = Entities.solidBodies(es)
        level.pushers = require('src/world/systems/Push').collect(es)   -- (el aire: la Ventisca mueve icebergs y cajas)
        Floods.advance(level, 1 / 60)          -- (inundaciones y mareas a su hora, como en el juego)
        level:update(1 / 60); level:updateFoliage(1 / 60)
        for _, e in ipairs(es) do if e.alive then e:update(1 / 60, level) end end
    end
    -- EDGE=simple|shader: el borde de contraste en ese modo (src/fx/Edge.lua); el reloj del fundido avanza 1 s por dibujo
    -- y se dibuja todo una vez antes, para que el borde salga entero desde la primera foto
    local edgeMode = os.getenv('EDGE')
    if edgeMode and edgeMode ~= '' then
        local Edge = require 'src/fx/Edge'
        require('src/core/Settings').edge = edgeMode
        local tick = 0
        Edge.clock = function() tick = tick + 1; return tick end
        Edge.level = level
        local scratch = love.graphics.newCanvas(8, 8)
        love.graphics.setCanvas(scratch)
        for _ = 1, 2 do for _, e in ipairs(es) do if e.alive then e:render(0, 0) end end end
        love.graphics.setCanvas()
    end
    local k = tonumber(os.getenv('SCALE')) or 0.25
    local W, H = level.tileW * TILE_PX, level.tileH * TILE_PX
    -- (CROP: el trozo [x0, x0 + W) x [y0, y0 + H) del nivel, en píxeles)
    local x0, y0 = 0, 0
    local crop = os.getenv('CROP')
    if crop and crop ~= '' then
        local c0, r0, c1, r1 = crop:match('^(%d+),(%d+),(%d+),(%d+)$')
        assert(c0, 'CROP=c0,r0,c1,r1')
        c0, r0 = math.max(1, tonumber(c0)), math.max(1, tonumber(r0))
        c1, r1 = math.min(level.tileW, tonumber(c1)), math.min(level.tileH, tonumber(r1))
        x0, y0 = (c0 - 1) * TILE_PX, (r0 - 1) * TILE_PX
        W, H = (c1 - c0 + 1) * TILE_PX, (r1 - r0 + 1) * TILE_PX
    end
    -- (sin suelo —`openBottom`, los niveles Flappy—: también la franja que el juego ve por debajo del nivel, a 720 de
    --  alto; la última fila sigue en ella: Level:render)
    if level.openBottom and y0 + H >= level.heightPx then H = H + math.max(0, 720 - level.heightPx) end
    local out = love.graphics.newCanvas(math.ceil(W * k), math.ceil(H * k))
    WINDOW_W, WINDOW_H = 1280, 720
    -- (VIEWER: un jugador de mentira para los renderOverlay, con el Input de verdad para los botones del aparato)
    local viewer
    local vs = os.getenv('VIEWER')
    if vs and vs ~= '' then
        local vc, vr, vq = vs:match('^(%d+),(%d+),?(%d*)$')
        assert(vc, 'VIEWER=col,fila[,carga]')
        viewer = { x = (tonumber(vc) - 0.5) * TILE_PX, y = (tonumber(vr) - 0.5) * TILE_PX, charge = tonumber(vq) or 0 }
        Input = require 'input'
        Input.lastDevice = os.getenv('DEVICE') or 'keyboard'
        FONT_SMALL = FONT_SMALL or love.graphics.newFont('assets/fonts/PressStart2P.ttf', 16)
    end
    local view = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
    local water = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
    local warned
    for oy = 0, H - 1, WINDOW_H do
        for ox = 0, W - 1, WINDOW_W do
            local cx, cy = x0 + ox, y0 + oy
            love.graphics.setCanvas(view)
            love.graphics.clear(0, 0, 0, 1)
            love.graphics.setColor(1, 1, 1, 1)
            Atlas.begin()
            Sky.render(level, cx, cy)
            level:renderBackPlane(cx, cy)
            Entities.renderBack(es, cx, cy)                    -- (como SceneLayers: la cantera del Océano, los escenarios)
            level:render(cx, cy, true)
            level:renderFoliageBack(cx, cy)
            require('src/fx/Edge').level = level              -- (el borde de contraste: src/fx/Edge.lua)
            local mm = level.mirror or os.getenv('MIRROR') == '1'        -- (la mente del espejo: los cuadros negros)
            local MM = mm and require('src/fx/MirrorMarks')
            local SL = require('src/world/level/SceneLayers')
            for _, e in ipairs(es) do if e.alive and not e:drawsInFront() then SL.drawEntity(e, cx, cy); if MM then MM.face(e, cx, cy) end end end
            if level.mud then require('src/world/systems/FlightMud').render(level, cx, cy) end     -- (el lodo de los Flappy)
            for _, e in ipairs(es) do if e.alive and e:drawsInFront() then SL.drawEntity(e, cx, cy); if MM then MM.face(e, cx, cy) end end end
            level:renderFoliage(cx, cy)
            SL.drawMarks(es, cx, cy)
            Atlas.finish()
            -- el AGUA (tinte, olas, distorsión): se dibuja la escena ya hecha en OTRO lienzo con el agua encima (antes
            -- se le pedía dibujar `view` sobre sí mismo: el error se tragaba con pcall y el agua no salía en las fotos)
            if level.renderWaterEffect then
                love.graphics.setCanvas(water)
                love.graphics.clear(0, 0, 0, 1)
                love.graphics.setColor(1, 1, 1, 1)
                local ok, err = pcall(level.renderWaterEffect, level, cx, cy, view)
                if not ok and not warned then warned = true; print('[agua] ' .. tostring(err)) end
                love.graphics.setCanvas(view)
                love.graphics.setColor(1, 1, 1, 1)
                if ok then love.graphics.draw(water, 0, 0) end
            end
            -- la LUZ AMBIENTE del nivel (atardecer, noche, cueva, a oscuras; src/fx/Darkness.lua), con un "jugador"
            -- en su salida para ver el halo (LIGHT=0: sin luz, el nivel tal cual)
            if os.getenv('LIGHT') ~= '0' and Darkness.active(level) then
                local sx, sy = level:getSpawnPx()
                Darkness.render(level, cx, cy, { { x = sx, y = sy, facing = 1, on = true } })
                Darkness.renderGlow(level, es, cx, cy)
            end
            if os.getenv('HITBOX') == '1' then
                love.graphics.setLineWidth(2)
                for _, e in ipairs(es) do if e.alive and e.renderDebug then e:renderDebug(cx, cy) end end
                love.graphics.setLineWidth(1)
            end
            if viewer then
                love.graphics.setCanvas(view)
                Entities.renderOverlays(es, cx, cy, viewer, 1)
            end
            local shown = view
            if level.mirror or os.getenv('MIRROR') == '1' then          -- (la mente del espejo, por pantalla)
                love.graphics.setCanvas()
                shown = require('src/fx/MirrorMind').apply(view)
            end
            love.graphics.setCanvas(out)
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.draw(shown, math.floor(ox * k), math.floor(oy * k), 0, k, k)
        end
    end
    love.graphics.setCanvas()
    local tag = os.getenv('TAG')
    local name = 'shot_' .. path:match('([^/]+)%.json$') .. ((tag and tag ~= '') and ('_' .. tag) or '') .. '.png'
    out:newImageData():encode('png', name)
    print('guardado ' .. love.filesystem.getSaveDirectory() .. '/' .. name)
end

function love.load(arg)
    local bad = 0
    for i = 1, #arg do
        if arg[i]:match('%.json$') then
            local ok, err = pcall(shot, arg[i])
            if not ok then bad = bad + 1; print('FALLA ' .. arg[i] .. ': ' .. tostring(err)) end
        end
    end
    print(bad == 0 and 'TODO OK' or ('FALLOS: ' .. bad))
    love.event.quit(bad == 0 and 0 or 1)
end
