-- src/fx/Sky.lua
-- Cielo y fondo con paralaje de los niveles (solo dibujo). Dos partes:
--   SUPERFICIE  (JSON "background", bioma con cielo o sin él) hasta la línea de
--               superficie: por defecto 2 casillas por encima de la salida del jugador, o la fila
--               "surfaceRow" del JSON (el suelo de esa fila); sus capas de suelo se apoyan
--               en esa línea
--   PROFUNDIDAD (JSON "depth", opcional: cueva, submarino, abismo, cueva helada,
--               subsuelo) por debajo de la línea; se ve según baja la cámara (la línea
--               va con el mundo y casi siempre la tapa el propio suelo del nivel)
-- y una HORA (JSON "time", "clouds"; editor: pestaña Nivel → Fondo y clima):
--   cielo   degradado en franjas de píxel según la hora (o el de cueva / submarino)
--   astros  sol (día, atardecer: bajo y anaranjado) o luna + estrellas (noche)
--   nubes   a la deriva, con un poco de paralaje (se pueden quitar)
--   capas   siluetas que se repiten a lo ancho, cada una a su velocidad (las de
--           lejos se mueven menos): las de suelo se apoyan en el fondo del nivel
--           (en niveles altos se van quedando abajo y se ve más cielo) y las de
--           techo (cueva) cuelgan de arriba del nivel
-- De noche / al atardecer las capas y nubes se tiñen. Arte en assets/images/world/sky/
-- (tools/art/world/make_sky.py). Un bioma nuevo = sus PNG + una entrada en BIOMES.
--   Sky.render(level, camX, camY)   (antes que el nivel, en lugar del fondo; el editor
--   también lo dibuja bajo el mapa, con WINDOW_W/H = la zona visible)
--   Sky.view = { x, y, w, h }   lo que se ve del lienzo, si es mayor que la pantalla (src/ui/RoomView.lua): el fondo se coloca en
--   ESE rectángulo, no en el lienzo entero (nil = todo el lienzo)
local Clip = require 'src/ui/Clip'

local Sky = {}

local DIR = 'assets/images/world/sky/'
local S = 4                              -- escala del arte

-- Degradados (cuadros de gradients.png)
local GRAD = { day = 1, dusk = 2, night = 3, cave = 4, water = 5, abyss = 6, icecave = 7, underground = 8, volcano = 9, magma = 10,
               jungle_day = 11, jungle_dusk = 12, jungle_night = 13, temple = 14,
               frozen_coast_day = 15, frozen_coast_dusk = 16, frozen_coast_night = 17,
               valley_day = 18, valley_dusk = 19, valley_night = 20,
               starway_day = 21, starway_dusk = 22, starway_night = 23,
               swamp_day = 24, swamp_dusk = 25, swamp_night = 26,
               desert_day = 27, desert_dusk = 28, desert_night = 29,
               taiga_day = 30, taiga_dusk = 31, taiga_night = 32,
               tundra_day = 33, tundra_dusk = 34, tundra_night = 35,
               ocean_day = 36, ocean_dusk = 37, ocean_night = 38 }

Sky.TIMES = {
    { id = 'day',   label = 'Día',       tint = { 1, 1, 1 } },
    { id = 'dusk',  label = 'Atardecer', tint = { 1, 0.8, 0.72 } },
    { id = 'night', label = 'Noche',     tint = { 0.42, 0.48, 0.72 } },
}

-- capas: { archivo, paralaje, top = cuelga de arriba, add = aditiva, time = solo a esa hora ('night': la aurora),
--          drift = px/s que se mueve sola (la aurora de la Tundra; negativo, hacia el otro lado),
--          under = baldosa que se repite DEBAJO de la capa en lugar del color liso de su última fila }
-- degradado: `grad` = uno propio que la hora tiñe; `grads` = uno propio POR HORA ({ day, dusk, night }: sin teñir)
-- `tints` = el tinte de las capas y nubes a una hora, si no es el de siempre (la Tundra: noche clara)
Sky.BIOMES = {
    { id = 'meadow',   label = 'Pradera',   sky = true, layers = { { 'meadow_far', 0.1 }, { 'meadow_mid', 0.22 }, { 'meadow_near', 0.4 } } },
    { id = 'coast',    label = 'Costa',     sky = true, layers = { { 'coast_far', 0.08 }, { 'coast_mid', 0.22 }, { 'coast_near', 0.4 } } },
    { id = 'mountain', label = 'Montaña',   sky = true, layers = { { 'mountain_far', 0.08 }, { 'mountain_mid', 0.2 }, { 'mountain_near', 0.38 } } },
    { id = 'snow',     label = 'Nieve',     sky = true, layers = { { 'snow_far', 0.08 }, { 'snow_mid', 0.2 }, { 'snow_near', 0.38, under = 'snow_under' } } },
    { id = 'forest',   label = 'Bosque', sky = true, layers = { { 'forest_far', 0.1 }, { 'forest_mid', 0.22 }, { 'forest_near', 0.4 } } },
    { id = 'fortress', label = 'Fortaleza', sky = true, layers = { { 'fortress_far', 0.08 }, { 'fortress_mid', 0.25 } } },
    -- (isla volcánica: cielo de ceniza al rojo, propio, que la hora tiñe)
    { id = 'volcano',  label = 'Volcán',    sky = true, grad = 'volcano',
      layers = { { 'volcano_far', 0.08 }, { 'volcano_mid', 0.2 }, { 'volcano_near', 0.38 } } },
    -- (la JUNGLA, 0.5.83: bruma húmeda, pirámides lejanas, dosel; hojas y lianas que cuelgan de arriba del nivel;
    -- tools/art/world/make_jungle_sky.py)
    { id = 'jungle',   label = 'Jungla',    sky = true, grads = { day = 'jungle_day', dusk = 'jungle_dusk', night = 'jungle_night' },
      layers = { { 'jungle_far', 0.08 }, { 'jungle_mid', 0.2 }, { 'jungle_near', 0.38 }, { 'jungle_top', 0.42, top = true } } },
    -- (estos también valen de PROFUNDIDAD: depth = true)
    -- (la COSTA HELADA, la isla del Mega Crabby de hielo: mar polar a nivel del mar — tools/art/world/make_frozen_coast_sky.py —;
    -- de noche, una aurora: capa aditiva con `time = 'night'`, se apoya en el fondo del nivel con poco paralaje)
    { id = 'frozen_coast', label = 'Costa helada', sky = true,
      grads = { day = 'frozen_coast_day', dusk = 'frozen_coast_dusk', night = 'frozen_coast_night' },
      layers = { { 'frozen_coast_aurora', 0.03, add = true, time = 'night' }, { 'frozen_coast_far', 0.08 },
                 { 'frozen_coast_mid', 0.2 }, { 'frozen_coast_near', 0.38 } } },
    -- (el VALLE DE LOS PILARES, zona 1 de la campaña Flappy: columnas huecas de basalto con nidos y flappies posados o
    -- volando, sin alas — tools/art/world/make_valley_sky.py —; claro y apagado: los pilares del nivel se leen delante)
    { id = 'valley',   label = 'Valle',     sky = true, grads = { day = 'valley_day', dusk = 'valley_dusk', night = 'valley_night' },
      layers = { { 'valley_far', 0.08 }, { 'valley_mid', 0.2 }, { 'valley_near', 0.38 } } },
    -- (la VÍA ESTELAR, el nivel de los Bloques Beep: noche sobre un mar de nubes, la Vía Láctea y constelaciones de
    -- figuras del juego, agujas de cristal rosa y cian — tools/art/world/make_starway_sky.py —; pensado para `time` night)
    { id = 'starway',  label = 'Cielo estelar', sky = true, grads = { day = 'starway_day', dusk = 'starway_dusk', night = 'starway_night' },
      layers = { { 'starway_milky', 0.02, add = true }, { 'starway_const', 0.04, add = true },
                 { 'starway_far', 0.08 }, { 'starway_near', 0.3 } } },
    -- Pantano (zona 2 de Flappy: cipreses con musgo colgando, árbol seco, juncos y bruma verde —
    -- tools/art/world/make_swamp_sky.py —; claro y apagado: los troncos del nivel se leen delante)
    { id = 'swamp',    label = 'Pantano',   sky = true, grads = { day = 'swamp_day', dusk = 'swamp_dusk', night = 'swamp_night' },
      layers = { { 'swamp_far', 0.08 }, { 'swamp_mid', 0.2 }, { 'swamp_near', 0.38 } } },
    -- Desierto (zona 3 de Flappy: mesetas, pirámides, ruinas medio enterradas y cactus de higos —
    -- tools/art/world/make_desert_sky.py —; malva y rosa: el ocre es de lo que se juega)
    { id = 'desert',   label = 'Desierto',  sky = true, grads = { day = 'desert_day', dusk = 'desert_dusk', night = 'desert_night' },
      layers = { { 'desert_far', 0.08 }, { 'desert_mid', 0.2 }, { 'desert_near', 0.38 } } },
    -- Taiga (zona 4 de Flappy: cordales de abetos, el aserradero del Monstruo Malvado, troncos apilados y tocones —
    -- tools/art/world/make_taiga_sky.py —; verde azulado: el marrón, el blanco y el ámbar son de lo que se juega)
    { id = 'taiga',    label = 'Taiga',     sky = true, grads = { day = 'taiga_day', dusk = 'taiga_dusk', night = 'taiga_night' },
      layers = { { 'taiga_far', 0.08 }, { 'taiga_mid', 0.2 }, { 'taiga_near', 0.38 } } },
    -- Tundra (zona 5 de Flappy: noche polar clara con dos cortinas de aurora que se cruzan, barcos atrapados en el hielo y la torre con
    -- el foco del Monstruo Malvado — tools/art/world/make_tundra_sky.py —); pensado para `time` night
    { id = 'tundra',   label = 'Tundra',    sky = true, grads = { day = 'tundra_day', dusk = 'tundra_dusk', night = 'tundra_night' },
      tints = { night = { 0.74, 0.84, 0.96 } },
      layers = { { 'tundra_aurora', 0.03, add = true, time = 'night', drift = 7 }, { 'tundra_aurora2', 0.05, add = true, time = 'night', drift = -11 },
                 { 'tundra_far', 0.08 }, { 'tundra_mid', 0.2 }, { 'tundra_near', 0.38 } } },
    -- Océano (zona 6 de Flappy: mar abierto a pleno día, el archipiélago con el volcán y la fortaleza en el horizonte, y los barcos de la
    -- flota — tools/art/world/make_ocean_sky.py —)
    { id = 'ocean',    label = 'Océano',    sky = true, grads = { day = 'ocean_day', dusk = 'ocean_dusk', night = 'ocean_night' },
      layers = { { 'ocean_far', 0.06 }, { 'ocean_mid', 0.18, drift = -5 }, { 'ocean_near', 0.38, drift = -12 } } },
    { id = 'cave',     label = 'Cueva',     grad = 'cave', depth = true,
      wall = 'cave_wall', layers = { { 'cave_far', 0.12 }, { 'cave_mid', 0.28 }, { 'cave_top', 0.2, top = true } } },
    { id = 'underwater', label = 'Submarino', grad = 'water', depth = true, wall = 'underwater_wall',
      layers = { { 'underwater_far', 0.12 }, { 'underwater_mid', 0.28 }, { 'rays', 0.1, top = true, add = true } } },
    { id = 'abyss',    label = 'Abismo',    grad = 'abyss', depth = true, onlyDepth = true, wall = 'abyss_wall',
      layers = { { 'abyss_far', 0.12 }, { 'abyss_mid', 0.28 }, { 'abyss_top', 0.2, top = true } } },
    { id = 'icecave',  label = 'Cueva helada', grad = 'icecave', depth = true, onlyDepth = true, wall = 'icecave_wall',
      layers = { { 'icecave_far', 0.12 }, { 'icecave_mid', 0.28 }, { 'icecave_top', 0.2, top = true } } },
    { id = 'magma',    label = 'Magma (bajo el volcán)', grad = 'magma', depth = true, onlyDepth = true, wall = 'magma_wall',
      layers = { { 'magma_far', 0.12 }, { 'magma_mid', 0.28 }, { 'magma_top', 0.2, top = true } } },
    { id = 'underground', label = 'Subsuelo', grad = 'underground', depth = true, onlyDepth = true, wall = 'underground_wall',
      layers = { { 'underground_far', 0.12 }, { 'underground_mid', 0.28 }, { 'underground_top', 0.2, top = true } } },
    -- (dentro del templo de la jungla: arcadas con lianas, techo de sillares con raíces)
    { id = 'temple',   label = 'Templo (bajo la jungla)', grad = 'temple', depth = true, onlyDepth = true, wall = 'temple_wall',
      layers = { { 'temple_far', 0.12 }, { 'temple_mid', 0.28 }, { 'temple_top', 0.2, top = true } } },
}
Sky.byId = {}
for _, b in ipairs(Sky.BIOMES) do Sky.byId[b.id] = b end
Sky.timeById = {}
for _, t in ipairs(Sky.TIMES) do Sky.timeById[t.id] = t end
Sky.DEFAULT = 'meadow'

-- ¿Tiene la imagen algún píxel INCANDESCENTE (rojo-anaranjado vivo)? Casi ninguna, y mirarlo píxel a píxel desde Lua eran unos
-- 40 ms por capa en la Switch 1 (sin JIT). Se busca en los bytes con string.find (en C): r >= 0.6, b <= 0.3 y algo de alfa;
-- lo que salga desalineado o no cumpla lo del verde se salta y se sigue
local function isGlow(r, g, b, a) return a > 0 and r >= 0.6 and g <= r * 0.72 and b <= 0.3 end
local HOT = '[\153-\255].[%z\1-\76][\1-\255]'
local function hasGlow(data)
    if data:getFormat() ~= 'rgba8' then return true end        -- (otro formato: a la manera larga)
    local s, i = data:getString(), 1
    while true do
        i = s:find(HOT, i)
        if not i then return false end
        if (i - 1) % 4 == 0 then
            local r, g, b, a = s:byte(i, i + 3)
            if isGlow(r / 255, g / 255, b / 255, a / 255) then return true end
        end
        i = i + 1
    end
end

-- (las que no son capas del paisaje: su brillo no se dibuja nunca)
local PLAIN = { gradients = true, stars = true, moon = true, sun = true, clouds = true, blend = true }

local cache = {}
local function img(name)
    if cache[name] == nil then
        local ok, im = pcall(love.graphics.newImage, DIR .. name .. '.png')
        if ok then
            im:setFilter('nearest', 'nearest')
            -- color de la fila del borde (abajo / arriba) para rellenar fuera de la capa
            local okd, data = pcall(love.image.newImageData, DIR .. name .. '.png')
            local function at(y)
                if not okd then return { 0, 0, 0, 0 } end
                local r, g, b, a = data:getPixel(math.floor(data:getWidth() / 2), y)
                return { r, g, b, a }
            end
            cache[name] = { img = im, w = im:getWidth(), h = im:getHeight(),
                            bottom = at(im:getHeight() - 1), top = at(0) }
            -- Lo INCANDESCENTE de la capa (cráteres, coladas, vetas de magma: píxeles rojo-anaranjados vivos):
            -- se vuelve a dibujar encima de la luz ambiente (Sky.renderGlow), así de noche sigue brillando
            if okd and not PLAIN[name] and hasGlow(data) then
                local glow, any = love.image.newImageData(data:getWidth(), data:getHeight()), false
                glow:mapPixel(function(x, y)
                    local r, g, b, a = data:getPixel(x, y)
                    if isGlow(r, g, b, a) then any = true; return r, g, b, a end
                    return 0, 0, 0, 0
                end)
                if any then
                    cache[name].glow = love.graphics.newImage(glow)
                    cache[name].glow:setFilter('nearest', 'nearest')
                    -- y su "molde": alfa 0 donde hay brillo y 1 en el resto (para marcar el lienzo: ver Sky.punch)
                    local hole = love.image.newImageData(data:getWidth(), data:getHeight())
                    hole:mapPixel(function(x, y)
                        local _, _, _, a = glow:getPixel(x, y)
                        return 1, 1, 1, a > 0 and 0 or 1
                    end)
                    cache[name].hole = love.graphics.newImage(hole)
                    cache[name].hole:setFilter('nearest', 'nearest')
                end
            end
        else
            cache[name] = false
        end
    end
    return cache[name]
end

-- Carga YA lo que va a dibujar el cielo de `lv` (un nivel o una de sus escenas: background, depth, timeOfDay); si no, cada
-- capa se cargaba la primera vez que salía, en plena partida (src/world/level/LevelWarm.lua)
function Sky.warm(lv)
    local time = Sky.timeOf(lv).id
    for _, b in ipairs({ Sky.biomeOf(lv), Sky.depthOf(lv) or nil }) do
        for _, L in ipairs(b.layers) do
            if not L.time or L.time == time then
                img(L[1])
                if L.under then img(L.under) end
            end
        end
        if b.wall then img(b.wall) end
    end
    for _, n in ipairs({ 'gradients', 'stars', 'moon', 'sun', 'clouds', 'blend' }) do img(n) end
end

local quadCache = {}
local function quad(name, i, fw, e)
    local k = name .. i
    if not quadCache[k] then quadCache[k] = love.graphics.newQuad((i - 1) * fw, 0, fw, e.h, e.w, e.h) end
    return quadCache[k]
end

-- Una capa REPETIDA en una sola llamada (sin JIT cada llamada a love.graphics.draw desde Lua cuesta: el tramado de 8 px de la franja
-- eran 40 por fotograma): las copias que caben en la pantalla, y una de más por lado, grabadas una vez. Se dibuja en la esquina
-- de la primera.
local tiled = {}
local function drawTiled(e, x, y, nx, ny)
    local t = tiled[e]
    if not t or t.nx < nx or t.ny < ny then
        t = { nx = nx, ny = ny, batch = love.graphics.newSpriteBatch(e.img, nx * ny, 'static') }
        for j = 0, ny - 1 do for i = 0, nx - 1 do t.batch:add(i * e.w * S, j * e.h * S, 0, S, S) end end
        tiled[e] = t
    end
    love.graphics.draw(t.batch, x, y)
end

local function setTint(t, a) love.graphics.setColor(t[1], t[2], t[3], a or 1) end

-- Estrellas fijas (posiciones deterministas en la pantalla)
local STARS = {}
for i = 1, 70 do
    local v = math.sin(i * 12.9898) * 43758.5453
    local u = math.sin(i * 78.233) * 12345.678
    STARS[i] = { x = (v - math.floor(v)), y = (u - math.floor(u)) * 0.62, f = i % 3 + 1, ph = i * 0.7 }
end

local CLOUDS = {
    { x = 0.05, y = 70, v = 1, sp = 6 }, { x = 0.32, y = 140, v = 2, sp = 4 }, { x = 0.58, y = 95, v = 3, sp = 7 },
    { x = 0.81, y = 180, v = 1, sp = 5 }, { x = 1.1, y = 120, v = 2, sp = 6 }, { x = 1.4, y = 60, v = 3, sp = 4 },
    { x = 1.7, y = 160, v = 1, sp = 5 },
}

function Sky.biomeOf(level)
    local b = Sky.byId[level.background or Sky.DEFAULT]
    return (b and not b.onlyDepth) and b or Sky.byId[Sky.DEFAULT]
end
function Sky.depthOf(level) local d = level.depth and Sky.byId[level.depth]; return d and d.depth and d or nil end
function Sky.timeOf(level) return Sky.timeById[level.timeOfDay or 'day'] or Sky.TIMES[1] end

-- Línea de superficie por defecto: 2 casillas por encima de la salida del jugador
-- (el JSON "surfaceRow" / el editor la cambian)
Sky.AUTO_ABOVE = 2
function Sky.autoSurfaceRow(level)
    local ps = level.playerStart or level.spawn
    local r = 1
    if type(ps) == 'table' then r = ps[2] or ps.row or 1 end
    return math.max(1, r - Sky.AUTO_ABOVE)
end

-- Línea de superficie en px de mundo (arriba de la fila del suelo)
function Sky.surfaceY(level)
    if not level._skySurf then
        local row = (level.surfaceRow and level.surfaceRow > 0) and level.surfaceRow or Sky.autoSurfaceRow(level)
        level._skySurf = (row - 1) * TILE_PX
    end
    return level._skySurf
end

-- Capas de un bioma. ground(p, h) / top(p) = y de pantalla de las capas de suelo
-- (arriba del dibujo) y de techo, según su paralaje
-- Sky.punch = true (lo ponen los estados de nivel antes de Sky.render cuando hay luz ambiente): marca lo
-- incandescente en el alfa del lienzo de la escena (ver más abajo). Sin ello el fondo se dibuja normal.
Sky.punch = false
-- Sky.punched = si en el último Sky.render se marcó algo de verdad (Darkness solo repone los píxeles marcados
-- si lo hay: es una pasada de pantalla entera)
Sky.punched = false


local layerTime                          -- (la hora del nivel que se dibuja: las capas con `time` solo salen a esa hora)
local function drawLayers(biome, tint, camX, ground, top, now)
    local W, H = WINDOW_W, WINDOW_H
    local mode, am = love.graphics.getBlendMode()
    for _, L in ipairs(biome.layers) do
        local e = (not L.time or L.time == layerTime) and img(L[1])
        if e then
            local p = L[2]
            local w, h = e.w * S, e.h * S
            local x0 = -((camX * p + (L.drift and math.floor(now * L.drift / S) * S or 0)) % w)
            local y = math.floor(L.top and top(p) or ground(p, h))
            if L.add then
                love.graphics.setBlendMode('add')
                love.graphics.setColor(1, 1, 1, 0.35 + 0.1 * math.sin(now * 0.7 + (L.drift or 0)))
            else
                setTint(tint)
            end
            local x = math.floor(x0)
            while x < W do
                love.graphics.draw(e.img, x, y, 0, S, S)
                if e.glow and Sky.punch then
                    Sky.punched = true
                    -- Lo incandescente no se oscurece de noche. Antes se VOLVÍA A DIBUJAR encima de la luz ambiente:
                    -- tapaba bloques, muros de jefe y personajes que estaban delante, y se salía de la zona de
                    -- juego (a las bandas negras). Ahora se marca en el propio lienzo de la escena: se pinta sin
                    -- teñir y se deja su ALFA a 0; todo lo que se dibuje encima después lo vuelve a poner a 1, así
                    -- que al final solo queda marcado lo que de verdad se ve. Darkness.render repone esos píxeles.
                    local r_, g_, b_, a_ = love.graphics.getColor()
                    local bm, bam = love.graphics.getBlendMode()
                    love.graphics.setBlendMode('alpha')
                    love.graphics.setColor(1, 1, 1, 0.92)
                    love.graphics.draw(e.glow, x, y, 0, S, S)
                    -- (solo el canal alfa, y 'replace': el modo 'subtract' de LÖVE NO toca el alfa del destino — con él
                    -- no se marcaba nada y el brillo dejó de verse de noche)
                    love.graphics.setColorMask(false, false, false, true)
                    love.graphics.setBlendMode('replace', 'premultiplied')
                    love.graphics.setColor(1, 1, 1, 1)
                    love.graphics.draw(e.hole, x, y, 0, S, S)
                    love.graphics.setColorMask(true, true, true, true)
                    love.graphics.setBlendMode(bm, bam)
                    love.graphics.setColor(r_, g_, b_, a_)
                end
                x = x + w
            end
            -- DEBAJO de una capa de suelo, su baldosa `under` repetida (la ladera sigue bajando; el usuario, 2026-12-17: con
            -- la línea del fondo alta, en lo bajo del nivel se veía un blanco liso — la última fila estirada —)
            local u = not L.top and not L.add and L.under and y + h < H and img(L.under)
            if u then
                local uw, uh = u.w * S, u.h * S
                local yy = y + h
                if yy + uh < 0 then yy = yy + math.floor(-yy / uh) * uh end        -- (las filas de encima de la pantalla, no)
                if yy < H then drawTiled(u, math.floor(x0), math.floor(yy), math.ceil(W / uw) + 1, math.ceil(H / uh) + 1) end
            elseif not L.add then
                local c = L.top and e.top or e.bottom
                if c[4] > 0 then
                    love.graphics.setColor(c[1] * tint[1], c[2] * tint[2], c[3] * tint[3], 1)
                    if L.top and y > 0 then love.graphics.rectangle('fill', 0, 0, W, y) end
                    if not L.top and y + h < H then love.graphics.rectangle('fill', 0, y + h, W, H - y - h) end
                end
            end
            love.graphics.setBlendMode(mode, am)
        end
    end
end

-- Color de la última fila de un cuadro de gradients.png (relleno de lo más hondo)
local gradData
local function gradBottom(frame)
    if gradData == nil then
        local ok, d = pcall(love.image.newImageData, DIR .. 'gradients.png')
        gradData = ok and d or false
    end
    if not gradData then return { 0, 0, 0 } end
    local r, g, b = gradData:getPixel((frame - 1) * 8, gradData:getHeight() - 1)
    return { r, g, b }
end

-- Dónde se apoyan las capas (suelo / techo) según el caso: funciones fijas que leen LY, sin cierres por fotograma
local LY = {}
local SOIL_DEFAULT = { 0.3, 0.25, 0.2, 1 }
local function pv(p) return 0.7 + 0.4 * p end
local function groundFlat(p, h) return LY.H + (LY.groundY - LY.camY - LY.H) * p - h end
local function topFlat(p) return (LY.levelTop - LY.camY) * p end
local function groundRest(p, h) return LY.restY + (LY.surfY - LY.camY - LY.restY) * pv(p) - h end
local function groundDeep(p, h) return math.max(LY.d0 + 40, LY.H + (LY.levelBottom - LY.camY - LY.H) * pv(p) - h) end
local function topDeep(p) return LY.d0 + LY.BLEND * 0.5 end

local function draw(level, camX, camY)
    Sky.punched = false
    local biome, time = Sky.biomeOf(level), Sky.timeOf(level)
    local tint = biome.tints and biome.tints[time.id] or time.tint
    layerTime = time.id
    local W, H = WINDOW_W, WINDOW_H
    local now = love.timer.getTime()
    local levelTop, levelBottom = 0, (level.tileH or 12) * TILE_PX
    local surfY = Sky.surfaceY(level)
    local g = img('gradients')

    -- ══ SUPERFICIE ══════════════════════════════════════════════════════════
    if g then
        local gi = biome.grads and GRAD[biome.grads[time.id]] or biome.grad and GRAD[biome.grad] or GRAD[time.id]
        if biome.grad and not biome.grads then setTint(tint) else love.graphics.setColor(1, 1, 1, 1) end
        love.graphics.draw(g.img, quad('gradients', gi, 8, g), 0, 0, 0, W / 8, H / g.h)
    end
    if biome.sky then
        -- ── Estrellas y astros ───────────────────────────────────────────────
        if time.id == 'night' then
            local st = img('stars')
            if st then
                st.batch = st.batch or require('src/fx/RectBatch').new(st.img, #STARS)       -- (70 sueltas eran de lo más caro del cielo)
                st.batch:begin(); st.batch:color(1, 1, 1, 0.85)
                for i = 1, #STARS do
                    local s = STARS[i]
                    local f = (math.floor(now * 1.5 + s.ph) % 7 == 0) and 2 or s.f
                    st.batch:add(quad('stars', f, 3, st), math.floor((s.x * W - camX * 0.01) % W), math.floor(s.y * H), 0, 3, 3)
                end
                st.batch:draw()
            end
            local m = img('moon')
            if m then love.graphics.setColor(1, 1, 1, 1); love.graphics.draw(m.img, math.floor(W * 0.78), 70, 0, S, S) end
        else
            local sun = img('sun')
            if sun then
                local dusk = time.id == 'dusk'
                love.graphics.setColor(1, dusk and 0.75 or 1, dusk and 0.55 or 1, 1)
                love.graphics.draw(sun.img, math.floor(W * (dusk and 0.8 or 0.76)), dusk and 330 or 60, 0, S, S)
            end
        end
        -- ── Nubes ────────────────────────────────────────────────────────────
        local cl = level.clouds ~= false and img('clouds')
        if cl then
            setTint(tint, time.id == 'night' and 0.7 or 0.95)
            local span = W * 2
            local dy = math.max(-200, math.min(200, (surfY - H - camY) * 0.04))
            for _, c in ipairs(CLOUDS) do
                local x = (c.x * W + now * c.sp - camX * 0.06) % span - 200
                if x < W and x + 48 * S > 0 then       -- (dan la vuelta en dos pantallas: la mitad no se ve)
                    love.graphics.draw(cl.img, quad('clouds', c.v, 48, cl), math.floor(x), math.floor(c.y + dy), 0, S, S)
                end
            end
        end
    end
    local depth = Sky.depthOf(level)
    local manual = level.surfaceRow and level.surfaceRow > 0
    LY.H, LY.camY, LY.levelTop, LY.levelBottom, LY.surfY = H, camY, levelTop, levelBottom, surfY
    if not depth and not manual then
        -- Sin profundidad: las capas de suelo se apoyan en el fondo del nivel (o la línea)
        local groundY = math.max(surfY, levelBottom)
        LY.groundY = groundY
        drawLayers(biome, tint, camX, groundFlat, topFlat, now)
    else
        -- Con profundidad, TODO el fondo es un corte del mismo terreno, a la velocidad
        -- de la capa de superficie más cercana (pB): el paisaje se apoya en una línea
        -- de fondo B; debajo, una franja de su suelo que se trama hacia la
        -- profundidad, de la que cuelga el techo de la profundidad.
        local restY = math.floor(H * 0.78)                 -- (donde suele verse el suelo)
        -- En vertical el fondo va casi con el mundo (si no, bien hondo aún se vería el
        -- cielo); el paralaje se nota sobre todo en horizontal
        local pB, soil = 0, nil
        for k = #biome.layers, 1, -1 do
            local L = biome.layers[k]
            if not L.top and not L.add then
                pB = math.max(pB, L[2])
                local e = img(L[1])
                if not soil and e and e.bottom[4] > 0 then soil = e.bottom end
            end
        end
        soil = soil or SOIL_DEFAULT
        local B = math.floor(restY + (surfY - camY - restY) * pv(pB))
        LY.restY = restY
        drawLayers(biome, tint, camX, groundRest, topFlat, now)
        if B < H and depth then
            local SOIL, BLEND = 6 * S, 8 * S                -- franja de suelo y tramado (px)
            local top = math.max(0, B)
            -- (recorte con la transformación actual: igual en el juego y en el editor)
            Clip.push(0, top, W, H - top)
            local d0 = B + SOIL                             -- empieza la profundidad
            if g then
                local fi = GRAD[depth.grad]
                -- (el degradado cubre TODA la profundidad del nivel: más oscuro cuanto más hondo)
                local span = math.max(H * 1.4, (levelBottom - surfY) * pv(pB) + H * 0.5)
                setTint(tint)
                love.graphics.draw(g.img, quad('gradients', fi, 8, g), 0, d0, 0, W / 8, span / g.h)
                if d0 + span < H then
                    local c = gradBottom(fi)
                    love.graphics.setColor(c[1] * tint[1], c[2] * tint[2], c[3] * tint[3], 1)
                    love.graphics.rectangle('fill', 0, d0 + span, W, H - d0 - span)
                end
            end
            -- Pared lejana que se repite en las dos direcciones: niveles muy hondos
            -- siempre tienen fondo, no solo color (paralaje lento)
            local wl = depth.wall and img(depth.wall)
            if wl then
                local ww, wh = wl.w * S, wl.h * S
                local pw = 0.18
                local ox = -math.floor((camX * pw) % ww)
                local oy = d0 + BLEND - math.floor(((camY - surfY) * pw) % wh) - wh
                setTint(tint, 0.9)
                local yy = oy
                if yy + wh <= top then yy = yy + math.floor((top - yy) / wh) * wh end       -- (las filas de encima, no)
                if yy < H then drawTiled(wl, ox, yy, math.ceil(W / ww) + 1, math.ceil(H / wh) + 1) end
            end
            -- (techo de la profundidad colgando de la franja; sus capas de suelo, en el
            -- fondo del nivel, con el mismo paralaje de fondo)
            LY.d0, LY.BLEND = d0, BLEND
            drawLayers(depth, tint, camX, groundDeep, topDeep, now)
            -- Franja del suelo de la superficie + tramado hacia abajo
            love.graphics.setColor(soil[1] * tint[1], soil[2] * tint[2], soil[3] * tint[3], 1)
            love.graphics.rectangle('fill', 0, B, W, SOIL)
            -- (el tramado va pegado al paisaje: se desplaza con su capa más cercana, no
            -- con la pantalla)
            local bl = img('blend')
            if bl then
                local bw = bl.w * S
                local x = -math.floor((camX * pB) % bw)
                drawTiled(bl, x, d0, math.ceil(W / bw) + 1, 1)
            end
            Clip.pop()
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- El fondo se coloca según el tamaño de lo que se ve (sol, degradado, capas, nubes). En una sala de puzle el lienzo es mayor que lo
-- visible: colocado en el lienzo entero, al soltar la cámara de la sala saltaba de sitio (el usuario, 2026-12-25)
function Sky.render(level, camX, camY)
    local v = Sky.view
    if not v then return draw(level, camX, camY) end
    local w, h = WINDOW_W, WINDOW_H
    WINDOW_W, WINDOW_H = v.w, v.h
    love.graphics.push()
    love.graphics.translate(v.x, v.y)
    local ok, err = pcall(draw, level, camX + v.x, camY + v.y)
    love.graphics.pop()
    WINDOW_W, WINDOW_H = w, h
    if not ok then error(err, 0) end
end

return Sky
