-- tools/tests/tile_cache — LA CACHÉ DE BLOQUES (src/world/level/TileCache.lua; docs/testing/performance.md § Tile cache).
-- Cada caso dibuja una sala con Level:render dentro de una escena con atlas (Atlas.begin / finish, como SceneLayers) dos
-- veces — con la caché y sin ella — y las dos fotos tienen que ser IGUALES píxel a píxel (reloj parado):
--   igual        la sala recién cargada (arena con sus franjas, tierra, césped con sus tallitos, piedra, basalto, nieve
--                sobre la tierra, mini bloques, pinchos, lava animada, plano de fondo con su sombra)
--   romper       Level:breakTile de un bloque (sube la versión): el trozo se vuelve a grabar, y sus vecinos con él
--   borde        una casilla JUSTO fuera de un trozo cambia los bordes de las de dentro: se vuelve a grabar igual
--   en_linea     Level:setTileRaw (lo que llega del servidor)
--   sin_version  una casilla escrita a mano, sin subir la versión: la red de seguridad (un trozo visible por fotograma)
--                la ve en unos fotogramas
--   lava         la lava (animada: viva) cambia de cuadro con el reloj, con la caché también
--   invisible    el bloque invisible (`live`): aparece cuando alguien lo toca
--   saltito      una casilla dando su saltito (level.tileAnim): ese trozo, como siempre
--   van_y_vienen bloques Beep y ON/OFF: su otro estado se graba por adelantado y al cambiar no se graba nada de golpe
--   recursos     dentro del juego no se crea nada: moviendo la cámara por toda la sala, ningún newSpriteBatch más
--   atlas_vacio  el atlas se VACÍA (Atlas.compact, al cambiar de nivel con él lleno): el primer fotograma sale igual (lo
--                que ya no está dentro, desde su imagen), luego todo vuelve a entrar y la caché se graba de nuevo, igual;
--                y cambiar de nivel con el atlas por encima de COMPACT_AT lo vacía (Atlas.gen sube), con el mismo nivel no
--   ventana      tras cambiar el modo de la ventana (LÖVE vuelve a subir las imágenes), todo sigue dibujándose igual
-- SHOT=1 guarda <save>/tile_cache_<caso>_{con,sin}.png.
--
--   tools/tests/run.sh tile_cache
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
local Atlas = require 'src/fx/Atlas'                 -- (antes de cargar imágenes: las apunta al cargarse)
Sound = setmetatable({}, { __index = function() return function() end end })
local Level = require 'src/world/level/Level'
local TileTypes = require 'src/world/tiles/TileTypes'
local TileCodec = require 'src/world/tiles/TileCodec'
local TileCache = require 'src/world/level/TileCache'
local T = TILE_PX
local W, H = 1280, 720
local CAM = 20 * T              -- (la cámara: columnas 21-41, con el borde entre los dos trozos — 32 | 33 — en medio)

local clock = 100
love.timer.getTime = function() return clock end

local fails = 0
local function check(case, ok, msg)
    print(('%-12s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

local function enc(name, spikes) return TileCodec.encode(TileTypes.byName[name].id, false, spikes) end

-- La sala: 60 x 14 (dos trozos de ancho, dos de alto), de todo un poco
local function room()
    local C, R = 60, 14
    local tiles, bg = {}, {}
    for r = 1, R do
        tiles[r], bg[r] = {}, {}
        for c = 1, C do
            local v = 0
            if r == R or c == 1 or c == C then v = enc('solid')
            elseif r >= 11 then v = enc((c % 7 < 3) and 'sand' or (c % 7 < 5) and 'dirt' or 'basalt')
            elseif r == 10 and c % 9 ~= 0 then v = enc((c < 30) and 'grass' or 'snow') end
            tiles[r][c] = v
            bg[r][c] = (r >= 4 and r <= 9 and c >= 20 and c <= 40) and enc('dirt') or 0
        end
    end
    tiles[9][24] = enc('sand'); tiles[9][25] = enc('dirt')                   -- (franjas de la arena hacia la tierra)
    tiles[9][31], tiles[9][32] = enc('danger'), enc('danger')               -- (lava: animada, viva)
    tiles[8][33] = enc('breakable')
    tiles[6][40] = enc('hidden_block')
    tiles[9][34] = enc('solid', { { present = true, dir = 0 }, { present = true, dir = 0 } })       -- (pinchos)
    tiles[8][32] = enc('dirt')                                                -- (justo encima de la lava; el trozo de al lado)
    local subs = { { col = 27, row = 9, sub = 3, kind = 'dirt' }, { col = 27, row = 9, sub = 4, kind = 'sand' } }
    local level = Level.fromData({ name = 'tile_cache', width = C, height = R, playerStart = { 2, R - 2 },
                                   tiles = tiles, bgTiles = bg, entities = {}, subtiles = subs })
    return level
end

local canvas
-- Una foto de la sala (cámara en camX, camY) → ImageData
local function shot(level, camX, camY, cached)
    TileCache.setEnabled(cached)
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0.2, 0.3, 0.5, 1)
    love.graphics.setColor(1, 1, 1, 1)
    Atlas.begin()
    level:render(camX, camY)
    Atlas.finish()
    love.graphics.setCanvas()
    TileCache.setEnabled(true)
    return canvas:newImageData()
end
-- (las imágenes cargadas en la primera foto entran en el atlas al empezar la siguiente: unas fotos para calentar)
local function warm(level, camX, camY) for _ = 1, 4 do shot(level, camX, camY, true) end end

local function diff(a, b)
    local n = 0
    local w, h = a:getDimensions()
    for y = 0, h - 1, 1 do
        for x = 0, w - 1, 1 do
            local r1, g1, b1 = a:getPixel(x, y)
            local r2, g2, b2 = b:getPixel(x, y)
            if r1 ~= r2 or g1 ~= g2 or b1 ~= b2 then n = n + 1 end
        end
    end
    return n
end

local function same(case, level, camX, camY, note)
    local a = shot(level, camX, camY, true)
    local b = shot(level, camX, camY, false)
    local n = diff(a, b)
    if os.getenv('SHOT') then
        a:encode('png', 'tile_cache_' .. case .. '_con.png'); b:encode('png', 'tile_cache_' .. case .. '_sin.png')
    end
    check(case, n == 0, ('%d píxeles distintos con y sin caché%s'):format(n, note and (' — ' .. note) or ''))
    return n == 0
end

local cases = {}
function cases.igual()
    local level = room()
    warm(level, CAM, 0)
    local tc = level._tileCache
    local made, sprites, live = TileCache.stats(tc)
    same('igual', level, CAM, 0, ('%d trozos, %d sprites grabados, %d casillas vivas'):format(made, sprites, live))
    check('igual', sprites > 100 and live >= 2, 'graba casi todo y deja vivas la lava (y el bloque invisible)')
end
function cases.romper()
    local level = room()
    warm(level, CAM, 0)
    local v0 = level.tileVersion
    level:breakTile(33, 8)
    check('romper', level.tileVersion ~= v0, 'romper sube la versión de la rejilla')
    same('romper', level, CAM, 0)
end
function cases.borde()
    local level = room()
    warm(level, CAM, 0)
    -- (la columna 32 es la última del primer trozo; la 33, la primera del segundo: su vecina cambia sus bordes)
    level:setTileRaw(33, 11, enc('grass'))
    level:setTileRaw(33, 12, 0)
    same('borde', level, CAM, 0)
end
function cases.en_linea()
    local level = room()
    warm(level, CAM, 0)
    level:setTileRaw(23, 11, 0); level:setTileRaw(24, 10, enc('sand'))
    same('en_linea', level, CAM, 0)
end
function cases.sin_version()
    local level = room()
    warm(level, CAM, 0)
    level.tiles[11][36] = 0
    level.tiles[10][29] = enc('basalt')
    for _ = 1, 8 do shot(level, CAM, 0, true) end          -- (≤ trozos visibles fotogramas)
    same('sin_version', level, CAM, 0, 'una escritura sin subir la versión, unos fotogramas después')
end
function cases.lava()
    local level = room()
    warm(level, CAM, 0)
    clock = 100.37
    same('lava', level, CAM, 0, 'otro momento del reloj')
    clock = 100
end
function cases.invisible()
    local level = room()
    warm(level, CAM, 0)
    level.hiddenVis = { [6 * 65536 + 40] = { age = 1, left = 0, hold = 0.25, blink = 0.9 } }
    same('invisible', level, CAM, 0, 'tocado: se ve')
end
function cases.saltito()
    local level = room()
    warm(level, CAM, 0)
    level.tileAnim = { [10 * 65536 + 26] = { kind = 'head', t = 0.05, dur = 0.2 } }
    same('saltito', level, CAM, 0)
end
-- (bloques Beep y ON/OFF repartidos por la sala, también en el borde entre dos trozos)
local function flipRoom()
    local level = room()
    for c = 22, 41 do
        level:setTileRaw(c, 8, enc((c % 2 == 0) and 'beepblock_pink' or 'beepblock_cyan_x'))
        if c % 3 == 0 then level:setTileRaw(c, 5, enc((c % 2 == 0) and 'switchblock_on' or 'switchblock_off_x')) end
    end
    return level
end
local function flipAll(level)
    for r = 1, 14 do
        for c = 1, 60 do
            local sb = level:getDef(c, r).switchBlock
            if sb then level:setTileRaw(c, r, enc(sb.other)) end
        end
    end
end
function cases.van_y_vienen()
    local level = flipRoom()
    local recs, orig = 0, Atlas.recordBegin
    Atlas.recordBegin = function(...) recs = recs + 1; return orig(...) end
    shot(level, CAM, 0, true)
    flipAll(level)
    same('van_y_vienen', level, CAM, 0, 'el primer cambio, sin tiempo de adelantar nada')
    flipAll(level); shot(level, CAM, 0, true); flipAll(level)
    for _ = 1, 9 do shot(level, CAM, 0, true) end             -- (a medio grabar el otro estado)
    flipAll(level)
    same('van_y_vienen', level, CAM, 0, 'con el otro estado a medio grabar')
    for _ = 1, 300 do shot(level, CAM, 0, true) end
    recs = 0
    for k = 1, 4 do
        flipAll(level)
        local before = recs
        shot(level, CAM, 0, true)
        if recs - before > 90 then check('van_y_vienen', false, ('el cambio %d graba %d casillas de golpe'):format(k, recs - before)) end
        same('van_y_vienen', level, CAM, 0, 'cambio ' .. k)
    end
    check('van_y_vienen', recs <= 90 * 4, ('cuatro cambios con los dos estados ya grabados: %d casillas'):format(recs))
    -- (y uno a medias: rompen uno justo antes de cambiar)
    level:setTileRaw(28, 8, 0); flipAll(level)
    same('van_y_vienen', level, CAM, 0, 'con uno roto por medio')
    for _ = 1, 300 do shot(level, CAM, 0, true) end
    same('van_y_vienen', level, CAM, 0, 'y ya reposado')
    flipAll(level)
    same('van_y_vienen', level, CAM, 0, 'y otro cambio después')
    Atlas.recordBegin = orig
end
function cases.recursos()
    local level = room()
    warm(level, CAM, 0)
    local made = 0
    local orig = love.graphics.newSpriteBatch
    love.graphics.newSpriteBatch = function(...) made = made + 1; return orig(...) end
    for camX = 0, 60 * T - W, 97 do shot(level, camX, 40, true) end
    love.graphics.newSpriteBatch = orig
    check('recursos', made == 0, ('%d SpriteBatch creados moviendo la cámara (tienen que ser 0)'):format(made))
    same('recursos', level, 60 * T - W, 40, 'al otro lado de la sala')
end

function cases.atlas_vacio()
    local level = room()
    warm(level, CAM, 0)
    local before = shot(level, CAM, 0, false)
    local gen = Atlas.gen
    Atlas.compact()
    check('atlas_vacio', Atlas.gen == gen + 1 and select(1, Atlas.stats()) == 0, 'vacío y con otra generación')
    local n = diff(shot(level, CAM, 0, true), before)
    check('atlas_vacio', n == 0, ('%d píxeles distintos en el primer fotograma tras vaciarlo'):format(n))
    warm(level, CAM, 0)
    local inside = Atlas.stats()
    local _, sprites = TileCache.stats(level._tileCache)
    check('atlas_vacio', inside > 5 and sprites > 100, ('vuelven a entrar %d imágenes; %d sprites grabados de nuevo'):format(inside, sprites))
    same('atlas_vacio', level, CAM, 0, 'tras volver a llenarse')
    -- (el disparo: al empezar la escena de OTRO nivel con el atlas por encima del límite)
    local keep = Atlas.COMPACT_AT
    Atlas.COMPACT_AT = 0
    local other = room()
    Atlas.begin(level); Atlas.finish()
    local g1 = Atlas.gen
    Atlas.begin(level); Atlas.finish()
    local g2 = Atlas.gen
    Atlas.begin(other); Atlas.finish()
    local g3 = Atlas.gen
    Atlas.COMPACT_AT = keep
    check('atlas_vacio', g2 == g1 and g3 == g1 + 1, ('el mismo nivel no lo vacía (%d → %d), otro sí (→ %d)'):format(g1, g2, g3))
end

-- La tarjeta gráfica pierde lo que tenía (cambiar el modo de la ventana; en Android, volver del fondo): LÖVE vuelve a
-- subir cada imagen desde sus datos, y el atlas tiene que volver con todo dentro (hasta 0.6.50 volvía VACÍO: el monstruo,
-- los bloques y los objetos desaparecían)
function cases.ventana()
    local level = room()
    warm(level, CAM, 0)
    local a, b = shot(level, CAM, 0, true), shot(level, CAM, 0, false)
    love.window.setMode(900, 500, { resizable = true })
    canvas = love.graphics.newCanvas(W, H)
    local n1, n2 = diff(shot(level, CAM, 0, true), a), diff(shot(level, CAM, 0, false), b)
    check('ventana', n1 == 0 and n2 == 0, ('tras cambiar el modo de la ventana: %d píxeles distintos con la caché, %d sin ella'):format(n1, n2))
end

function love.load()
    WINDOW_W, WINDOW_H = W, H
    canvas = love.graphics.newCanvas(W, H)
    canvas:setFilter('nearest', 'nearest')
    if not Atlas.enabled() then print('el atlas está apagado (FM_ATLAS=0): sin caché que probar'); love.event.quit(1); return end
    for _, n in ipairs({ 'igual', 'romper', 'borde', 'en_linea', 'sin_version', 'lava', 'invisible', 'saltito', 'van_y_vienen', 'recursos', 'atlas_vacio', 'ventana' }) do
        local ok, err = pcall(cases[n])
        if not ok then check(n, false, 'ERROR: ' .. tostring(err)) end
    end
    print(fails == 0 and 'TODO OK' or (fails .. ' FALLOS'))
    love.event.quit(fails == 0 and 0 or 1)
end
