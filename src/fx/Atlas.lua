-- src/fx/Atlas.lua
-- EL ATLAS DE DIBUJO (0.5.346, docs/testing/performance.md § Atlas): LÖVE junta en UNA llamada de dibujo los dibujos
-- seguidos con la MISMA textura; cada tile con su imagen, su borde en rectángulos (sin textura) y cada decoración con la
-- suya cortaban el lote, y una escena salía en 300-700 llamadas. En la Switch 2 cada llamada pasa por Zink (unos 20 µs):
-- eran más de la mitad del fotograma. Aquí, mientras se dibuja la escena (Atlas.begin / Atlas.finish, SceneLayers), las
-- imágenes pequeñas se copian a UNA textura grande y se dibujan desde ella, y los rectángulos rellenos, con su píxel
-- blanco: todo seguido va en el mismo lote.
--
-- Nada cambia en el dibujo (las fotos de level_shots con el atlas y sin él son idénticas, píxel a píxel):
--   · el atlas copia los píxeles TAL CUAL del mismo archivo PNG (la imagen original sigue cargada: las medidas y lo que
--     no entra en el atlas la usan), con 1 px de borde repetido alrededor (nearest + clamp: lo mismo que se leía fuera)
--   · solo entran imágenes cargadas de un ARCHIVO (love.graphics.newImage con ruta), con filtro nearest, sin mipmaps,
--     con borde clamp y de hasta MAX_SIDE px; los quads que se salen de su imagen, los dibujos con un SHADER puesto
--     (un shader puede usar las coordenadas de la textura) y lo demás (lienzos, mallas, textos) van como siempre
--   · un rectángulo relleno = el píxel blanco del atlas estirado: los mismos dos triángulos, el mismo color
-- Las imágenes entran en la cola al CARGARSE (casi siempre con el nivel) y se suben al empezar la escena siguiente
-- (Image:replacePixels del trozo nuevo: ni texturas nuevas ni subir el atlas entero); dentro del juego no se crea nada
-- (un solo quad al que se le cambia el trozo antes de cada dibujo). Lleno el atlas, lo que no cabe sigue con su imagen.
-- FM_ATLAS=0 lo apaga (para comparar).
local Atlas = {}

local SIZE = 2048                -- (2048x2048 RGBA: 16 MB; el máximo que aceptan todos los aparatos de sobra)
local MAX_SIDE = 256             -- (lo más grande que entra: tiles, decoraciones, enemigos; los fondos no)
local PAD = 1

local lg = love.graphics
local origDraw, origRect, origSetShader, origPop, origReset = lg.draw, lg.rectangle, lg.setShader, lg.pop, lg.reset
local origNewImage = lg.newImage

local enabled = os.getenv('FM_ATLAS') ~= '0'
local srcOf = setmetatable({}, { __mode = 'k' })      -- Image → la ruta de su archivo
local region = setmetatable({}, { __mode = 'k' })     -- Image → { x, y, w, h, quad, qmap } (o false: no entra)
local image, white, scratch                            -- el atlas, el quad de su píxel blanco y el quad de todo
local shelfX, shelfY, shelfH = 0, 0, 0                 -- el empaquetado por estantes
local full = false
local depth = 0
local shaderOn = false

-- (todas las imágenes de archivo: así se sabe de dónde sacar sus píxeles, y entran en la cola AL CARGARSE — casi siempre
--  al cargar el nivel —: dentro del juego no se crea nada; no cambia lo que devuelve)
-- (la cola, de claves débiles: una imagen que se suelta antes de subirse no se queda viva por estar aquí)
local pending = setmetatable({}, { __mode = 'k' })
function lg.newImage(a, ...)
    local img = origNewImage(a, ...)
    if type(a) == 'string' then
        srcOf[img] = a
        if enabled and not full then pending[img] = true end
    end
    return img
end

-- Sitio para w x h (con su borde); nil si no cabe
local function place(w, h)
    local W, H = w + 2 * PAD, h + 2 * PAD
    if shelfX + W > SIZE then shelfX, shelfY, shelfH = 0, shelfY + shelfH, 0 end
    if shelfY + H > SIZE then full = true; return nil end
    local x, y = shelfX, shelfY
    shelfX, shelfH = shelfX + W, math.max(shelfH, H)
    return x, y
end

-- Copia `src` (ImageData) en (x, y) con el borde repetido y sube ese trozo
local function blit(src, x, y)
    local w, h = src:getDimensions()
    local W, H = w + 2 * PAD, h + 2 * PAD
    local piece = love.image.newImageData(W, H)
    piece:paste(src, 1, 1, 0, 0, w, h)
    piece:paste(src, 1, 0, 0, 0, w, 1)                 -- (arriba y abajo: la primera y la última fila)
    piece:paste(src, 1, H - 1, 0, h - 1, w, 1)
    piece:paste(piece, 0, 0, 1, 0, 1, H)               -- (a los lados: la primera y la última columna, esquinas incluidas)
    piece:paste(piece, W - 1, 0, W - 2, 0, 1, H)
    image:replacePixels(piece, 1, 1, x, y, false)
    piece:release()
end

local function ensureAtlas()
    if image then return end
    local data = love.image.newImageData(SIZE, SIZE)          -- (vacío; solo para crearlo: luego se suelta)
    image = origNewImage(data)
    data:release()
    image:setFilter('nearest', 'nearest')
    local px = love.image.newImageData(1, 1)
    px:setPixel(0, 0, 1, 1, 1, 1)
    local x, y = place(1, 1)
    blit(px, x, y)
    px:release()
    white = lg.newQuad(x + PAD, y + PAD, 1, 1, SIZE, SIZE)
    scratch = lg.newQuad(0, 0, 1, 1, SIZE, SIZE)
end

-- ¿Puede entrar? (se mira al subirla: el filtro y el borde se ponen después de cargarla)
local function fitsRaw(img)
    if not srcOf[img] or not img.typeOf or not img:typeOf('Image') then return false end
    local w, h = img:getDimensions()
    if w > MAX_SIDE or h > MAX_SIDE then return false end
    local mn, mg = img:getFilter()
    if mn ~= 'nearest' or mg ~= 'nearest' then return false end
    local wh, wv = img:getWrap()
    if wh ~= 'clamp' or wv ~= 'clamp' then return false end
    return img:getMipmapCount() <= 1 and img:getDPIScale() == 1
end
-- (con pcall: una imagen que alguien soltó con release() mientras esperaba en la cola — ModeSelectMenu.clearPreviews —
--  ya no se puede ni medir)
local function fits(img)
    local ok, yes = pcall(fitsRaw, img)
    return ok and yes
end
-- (una imagen que no pasó por la cola — cargada antes que este módulo —: a la cola, y ese dibujo, desde la suya)
local function consider(img)
    region[img] = false
    if full or not srcOf[img] then return end
    pending[img] = true
end

-- Una imagen (o su COPIA PLANA: blanca con su misma transparencia — la silueta del borde, ver Atlas.flatBegin —) al
-- atlas → su sitio, o false si no entra
local function upload(img, flat)
    local ok, src = false, nil
    if not full and fits(img) then ok, src = pcall(love.image.newImageData, srcOf[img]) end
    if not (ok and src) then return false end
    local w, h = src:getDimensions()
    local iw, ih = img:getDimensions()
    local x, y
    if w == iw and h == ih then x, y = place(w, h) end
    if x and flat then src:mapPixel(function(_, _, _, _, _, a) return 1, 1, 1, a end) end
    if x then blit(src, x, y) end
    src:release()
    return x and { x = x + PAD, y = y + PAD, w = w, h = h } or false
end

local flatRegion = setmetatable({}, { __mode = 'k' })  -- Image → el sitio de su copia plana (o false)
-- Las carpetas de PERSONAJES (lo que lleva el borde de contraste): su copia plana se sube con la imagen
Atlas.FLAT_DIRS = { 'assets/images/player/', 'assets/images/enemies/', 'assets/images/bosses/', 'assets/images/items/',
                    'assets/images/mechanisms/', 'assets/images/traps/' }
function Atlas.wantsFlat(path)
    if not path then return false end
    for _, d in ipairs(Atlas.FLAT_DIRS) do if path:sub(1, #d) == d then return true end end
    return false
end
local pendingFlat = {}

-- Sube las imágenes de la cola (las cargadas desde la escena anterior) y las copias planas pedidas
local function flushPending()
    if next(pending) == nil and #pendingFlat == 0 then return end
    ensureAtlas()
    for img in pairs(pending) do
        region[img] = upload(img, false)
        -- (los PERSONAJES llevan ya su copia plana: así el borde no la crea en mitad de la partida la primera vez que
        --  uno entra en lo oscuro; las carpetas de personajes ocupan ~17 % del atlas)
        if region[img] and flatRegion[img] == nil and Atlas.wantsFlat(srcOf[img]) then flatRegion[img] = upload(img, true) end
    end
    for img in pairs(pending) do pending[img] = nil end
    for i = 1, #pendingFlat do
        local img = pendingFlat[i]
        pendingFlat[i] = nil
        flatRegion[img] = upload(img, true)
    end
end

-- ── Los sustitutos, solo entre begin y finish ─────────────────────────────────
-- (UN quad para todo, `scratch`: se le pone el trozo justo antes de cada dibujo — LÖVE lo lee al dibujar —; así no se
--  crean quads)
-- El trozo del atlas para dibujar `a` (nil/número: la imagen entera; un quad: su trozo) de la imagen en `r`; false si no
-- se puede (el quad se sale de la imagen, o no es un quad). El trozo del quad se lee EN CADA DIBUJO: hay quien reutiliza
-- un quad cambiándole el trozo (DecoFx.wave: una franja que se mueve fila a fila); lo que se apunta es solo si es un quad
local FULL, PIECE = {}, { 0, 0, 0, 0 }
local isQuad = setmetatable({}, { __mode = 'k' })
local function piece(r, a)
    if a == nil or type(a) == 'number' then return FULL end
    local q = isQuad[a]
    if q == nil then q = (a.typeOf and a:typeOf('Quad')) and true or false; isQuad[a] = q end
    if not q then return false end
    local x, y, w, h = a:getViewport()
    local tw, th = a:getTextureDimensions()
    if tw ~= r.w or th ~= r.h or x < 0 or y < 0 or x + w > r.w or y + h > r.h then return false end
    PIECE[1], PIECE[2], PIECE[3], PIECE[4] = r.x + x, r.y + y, w, h
    return PIECE
end

local function draw(d, a, ...)
    local r = region[d]
    if r == nil then consider(d); return origDraw(d, a, ...) end
    if not r or shaderOn then return origDraw(d, a, ...) end
    local v = piece(r, a)
    if v == FULL then
        scratch:setViewport(r.x, r.y, r.w, r.h, SIZE, SIZE)
        return origDraw(image, scratch, a, ...)
    end
    if not v then return origDraw(d, a, ...) end
    scratch:setViewport(v[1], v[2], v[3], v[4], SIZE, SIZE)
    return origDraw(image, scratch, ...)
end

local function rectangle(mode, x, y, w, h, rx, ...)
    if mode ~= 'fill' or rx or shaderOn or not white then return origRect(mode, x, y, w, h, rx, ...) end
    return origDraw(image, white, x, y, 0, w, h)
end

local function setShader(s, ...)
    shaderOn = s ~= nil
    return origSetShader(s, ...)
end
local function pop(...)
    origPop(...)
    shaderOn = lg.getShader() ~= nil
end
local function reset(...)
    origReset(...)
    shaderOn = false
end

function Atlas.begin()
    if not enabled then return end
    depth = depth + 1
    if depth > 1 then return end
    flushPending()
    ensureAtlas()
    shaderOn = lg.getShader() ~= nil
    -- (lo que haya puesto ahora — el de LÖVE o el de un arnés que lo envuelve —: se llama a eso y se devuelve al acabar)
    origDraw, origRect, origSetShader, origPop, origReset = lg.draw, lg.rectangle, lg.setShader, lg.pop, lg.reset
    lg.draw, lg.rectangle, lg.setShader, lg.pop, lg.reset = draw, rectangle, setShader, pop, reset
end

function Atlas.finish()
    if not enabled or depth == 0 then return end
    depth = depth - 1
    if depth > 0 then return end
    lg.draw, lg.rectangle, lg.setShader, lg.pop, lg.reset = origDraw, origRect, origSetShader, origPop, origReset
end

-- ── LA SILUETA SIN SHADER (el borde del modo simple — src/fx/Edge.lua —) ──────
-- El borde simple dibuja cada personaje 8 veces con el shader `silhouette_flat` (su forma, de un color: rgb = tinte,
-- alfa = el de la textura × tinte × el del color): cambiar de shader cortaba el lote dos veces por personaje. Entre
-- flatBegin y flatEnd, lo que está en el atlas se dibuja desde su COPIA PLANA (blanca, con su alfa) con el color
-- (tinte, alfa del color × alfa del tinte): sale lo mismo sin shader (el alfa pasa por el color del vértice, de 8 bits:
-- puede diferir en 1/255 del shader). Lo que no tiene copia aún (se pide y se sube en la escena siguiente), lo que no
-- entra y las demás figuras van con el shader de siempre, como antes.
local flatTint, flatShader, flatPrev = { 0, 0, 0, 0 }, nil, nil
local flatOn = false
local flatSaved = {}
local FLAT_PRIMS = { 'circle', 'ellipse', 'polygon', 'line', 'points', 'print', 'printf', 'arc' }
local origSetColor, origGetColor = lg.setColor, lg.getColor
local function viaShader(f, ...)
    origSetShader(flatShader)
    f(...)
    origSetShader()
end
local function flatDraw(d, a, ...)
    local r = flatRegion[d]
    if r == nil then
        flatRegion[d] = false
        if region[d] then pendingFlat[#pendingFlat + 1] = d end
        r = false
    end
    local v = r and piece(r, a)
    if not v then return viaShader(origDraw, d, a, ...) end
    local cr, cg, cb, ca = origGetColor()
    origSetColor(flatTint[1], flatTint[2], flatTint[3], ca * flatTint[4])
    if v == FULL then
        scratch:setViewport(r.x, r.y, r.w, r.h, SIZE, SIZE)
        origDraw(image, scratch, a, ...)
    else
        scratch:setViewport(v[1], v[2], v[3], v[4], SIZE, SIZE)
        origDraw(image, scratch, ...)
    end
    origSetColor(cr, cg, cb, ca)
end
local function flatRect(mode, x, y, w, h, rx, ...)
    if mode ~= 'fill' or rx then return viaShader(origRect, mode, x, y, w, h, rx, ...) end
    local cr, cg, cb, ca = origGetColor()
    origSetColor(flatTint[1], flatTint[2], flatTint[3], ca * flatTint[4])
    origDraw(image, white, x, y, 0, w, h)
    origSetColor(cr, cg, cb, ca)
end
local flatPrimFns = {}
for _, n in ipairs(FLAT_PRIMS) do
    flatPrimFns[n] = function(...) return viaShader(flatSaved[n], ...) end
end

-- tint = { r, g, b }, alpha = el del tinte; shader = el `silhouette_flat` con ese tinte ya enviado (para lo que no va
-- por el atlas). → false fuera de una escena con atlas (entonces, el camino de siempre)
function Atlas.flatBegin(tint, alpha, shader)
    if not enabled or depth == 0 or flatOn or not shader then return false end
    flatOn = true
    flatTint[1], flatTint[2], flatTint[3], flatTint[4] = tint[1], tint[2], tint[3], alpha
    flatShader = shader
    flatPrev = lg.getShader()
    if flatPrev then origSetShader() end
    lg.draw, lg.rectangle = flatDraw, flatRect
    for _, n in ipairs(FLAT_PRIMS) do flatSaved[n] = lg[n]; lg[n] = flatPrimFns[n] end
    return true
end
function Atlas.flatEnd()
    if not flatOn then return end
    flatOn = false
    lg.draw, lg.rectangle = draw, rectangle
    for _, n in ipairs(FLAT_PRIMS) do lg[n] = flatSaved[n] end
    if flatPrev then origSetShader(flatPrev) end
    flatPrev = nil
end

function Atlas.enabled() return enabled end
function Atlas.setEnabled(v) Atlas.finish(); depth = 0; enabled = v and true or false end
-- (para los arneses: cuántas imágenes hay dentro y cuánto ocupa)
function Atlas.stats()
    local n = 0
    for _, r in pairs(region) do if r then n = n + 1 end end
    return n, shelfY + shelfH, SIZE, full
end

return Atlas
