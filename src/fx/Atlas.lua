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
-- (los trozos salen de una reserva de quads; al que le cambian el trozo, un solo quad `scratch`). Lleno el atlas, lo que no cabe sigue con su imagen;
-- al cambiar de nivel con él casi lleno se vacía y se vuelve a llenar con lo que se dibuje (Atlas.compact).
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
-- (master: los datos con los que se creó — LÖVE los guarda igualmente mientras exista la imagen: no ocupa más —. Al cambiar
--  el modo de la ventana, o en Android al volver del fondo, la tarjeta pierde las texturas y LÖVE vuelve a subir cada una
--  desde sus datos: si no llevaran lo que se ha ido metiendo, el atlas volvería vacío y casi todo desaparecería)
local master
local image, white, scratch                            -- el atlas, el quad de su píxel blanco y el quad de todo
local shelfX, shelfY, shelfH = 0, 0, 0                 -- el empaquetado por estantes
local full = false
local depth = 0
local useSeq = 0                                       -- (cuántos cambios de nivel van: cada sitio apunta en `u` el último en que se dibujó)
local shaderOn = false

-- (todas las imágenes de archivo: así se sabe de dónde sacar sus píxeles, y entran en la cola AL CARGARSE — casi siempre
--  al cargar el nivel —: dentro del juego no se crea nada; no cambia lo que devuelve)
-- (la cola, de claves débiles: una imagen que se suelta antes de subirse no se queda viva por estar aquí)
local pending = setmetatable({}, { __mode = 'k' })
function lg.newImage(a, ...)
    local img = origNewImage(a, ...)
    if type(a) == 'string' then
        srcOf[img] = a
        if enabled and not full and not Atlas.holding then pending[img] = true end
    end
    return img
end

-- Cargar sin meter en la cola (la precarga del arranque: lo que igual no sale nunca no ocupa atlas; entra al dibujarse)
function Atlas.hold(f, ...)
    Atlas.holding = true
    local ok, err = pcall(f, ...)
    Atlas.holding = false
    if not ok then error(err, 0) end
end

-- LOS TROZOS YA HECHOS (0.6.91, consolas): poner el trozo a `scratch` y leer el del quad en CADA dibujo costaba más que
-- dibujar (sin JIT, cientos de sprites por fotograma). Un quad al que nadie le cambia el trozo — todos menos los que alguna
-- vez pasaron por setViewport — tiene su quad del atlas guardado en el sitio de su imagen (`r.qs[quad]`; la imagen entera,
-- `r.q`). Salen de una reserva creada con el atlas: dentro del juego no se crea nada; agotada, se sigue con `scratch`.
local QUADS = 1536
local spare = {}
local moved = setmetatable({}, { __mode = 'k' })       -- quad → true: le cambian el trozo (se lee en cada dibujo)
local kept = setmetatable({}, { __mode = 'k' })        -- quad → true: está en algún `qs`
local WEAK = { __mode = 'k' }
local setViewport                                      -- (la de LÖVE)
local regions                                          -- (region y flatRegion, para olvidar un trozo)
do
    local ok, q = pcall(lg.newQuad, 0, 0, 1, 1, 1, 1)
    local mt = ok and q and type(q) == 'userdata' and getmetatable(q)
    local methods = mt and type(mt.__index) == 'table' and mt.__index
    setViewport = methods and methods.setViewport
    if setViewport and not Atlas.viewportHook then
        Atlas.viewportHook = true
        methods.setViewport = function(self, ...)
            if not moved[self] then
                moved[self] = true
                if kept[self] then
                    for _, t in ipairs(regions) do
                        for _, r in pairs(t) do if r and r.qs then r.qs[self] = nil end end
                    end
                end
            end
            return setViewport(self, ...)
        end
    end
end
local function atlasQuad(x, y, w, h)
    local n = #spare
    local q = setViewport and spare[n]
    if not q then return nil end
    spare[n] = nil
    setViewport(q, x, y, w, h, SIZE, SIZE)
    return q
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
    master:paste(piece, x, y, 0, 0, W, H)              -- (y a sus datos: si la tarjeta pierde las texturas, LÖVE la sube de ahí)
    piece:release()
end

local function ensureAtlas()
    if image then return end
    master = love.image.newImageData(SIZE, SIZE)              -- (vacío)
    image = origNewImage(master)
    image:setFilter('nearest', 'nearest')
    local px = love.image.newImageData(1, 1)
    px:setPixel(0, 0, 1, 1, 1, 1)
    local x, y = place(1, 1)
    blit(px, x, y)
    px:release()
    white = lg.newQuad(x + PAD, y + PAD, 1, 1, SIZE, SIZE)
    scratch = lg.newQuad(0, 0, 1, 1, SIZE, SIZE)
    for i = 1, QUADS do spare[i] = lg.newQuad(0, 0, 1, 1, SIZE, SIZE) end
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
    Atlas.uploads = Atlas.uploads + 1               -- (la caché de bloques vuelve a grabar lo que esperaba en la cola)
    src:release()
    if not x then return false end
    return { x = x + PAD, y = y + PAD, w = w, h = h, q = atlasQuad(x + PAD, y + PAD, w, h), qs = setmetatable({}, WEAK) }
end

local flatRegion = setmetatable({}, { __mode = 'k' })  -- Image → el sitio de su copia plana (o false)
regions = { region, flatRegion }
-- Las carpetas de PERSONAJES (lo que lleva el borde de contraste): su copia plana se sube con la imagen
Atlas.FLAT_DIRS = { 'assets/images/player/', 'assets/images/enemies/', 'assets/images/bosses/', 'assets/images/items/',
                    'assets/images/mechanisms/', 'assets/images/traps/' }
function Atlas.wantsFlat(path)
    if not path then return false end
    for _, d in ipairs(Atlas.FLAT_DIRS) do if path:sub(1, #d) == d then return true end end
    return false
end
local pendingFlat = {}

-- Sube las imágenes de la cola (las cargadas desde la escena anterior) y las copias planas pedidas; `limit` = cuántas
-- como mucho en esta escena (en mitad de un nivel: lo que va apareciendo, poco a poco; lo demás sigue en la cola)
local function flushPending(limit)
    if next(pending) == nil and #pendingFlat == 0 then return end
    ensureAtlas()
    local n, clock = 0, love.timer.getTime
    local stop = clock() + Atlas.UPLOAD_TIME
    for img in pairs(pending) do
        -- (y como mucho UPLOAD_TIME s: descomprimir un PNG grande cuesta varios ms en una consola, y cuatro seguidos eran un
        --  fotograma de 20-40 ms al aparecer algo nuevo en mitad del nivel. Siempre entra al menos una)
        if limit and (n >= limit or (n > 0 and clock() > stop)) then break end
        region[img] = upload(img, false)
        -- (los PERSONAJES llevan ya su copia plana: así el borde no la crea en mitad de la partida la primera vez que
        --  uno entra en lo oscuro; las carpetas de personajes ocupan ~17 % del atlas)
        if region[img] and flatRegion[img] == nil and Atlas.wantsFlat(srcOf[img]) then flatRegion[img] = upload(img, true) end
        pending[img] = nil
        n = n + 1
    end
    while #pendingFlat > 0 and not (limit and (n >= limit or (n > 0 and clock() > stop))) do
        local img = pendingFlat[#pendingFlat]
        pendingFlat[#pendingFlat] = nil
        if not flatRegion[img] then flatRegion[img] = upload(img, true) end      -- (no dos veces: Atlas.compact)
        n = n + 1
    end
end

-- ── Los sustitutos, solo entre begin y finish ─────────────────────────────────
-- (UN quad para todo, `scratch`: se le pone el trozo justo antes de cada dibujo — LÖVE lo lee al dibujar —; así no se
--  crean quads)
-- El trozo del atlas para dibujar `a` (nil/número: la imagen entera; un quad: su trozo) de la imagen en `r`; false si no
-- se puede (el quad se sale de la imagen, o no es un quad). El trozo del quad se lee EN CADA DIBUJO: hay quien reutiliza
-- un quad cambiándole el trozo (DecoFx.wave: una franja que se mueve fila a fila); lo que se apunta es solo si es un quad
local FULL, PIECE = {}, { 0, 0, 0, 0 }
-- (por quad: false si no lo es, o el ancho de su textura apuntado — se vuelve a leer si no coincide con la imagen: hay
--  quads que cambian de textura con setViewport —; el alto, en quadH)
local isQuad = setmetatable({}, { __mode = 'k' })
local quadH = setmetatable({}, { __mode = 'k' })
local function piece(r, a)
    if a == nil or type(a) == 'number' then return FULL end
    local tw = isQuad[a]
    if tw == nil then
        if a.typeOf and a:typeOf('Quad') then
            local qw, qh = a:getTextureDimensions()
            tw, quadH[a] = qw, qh
        else
            tw = false
        end
        isQuad[a] = tw
    end
    if not tw then return false end
    local x, y, w, h = a:getViewport()
    local th = quadH[a]
    if tw ~= r.w or th ~= r.h then                  -- (un quad compartido entre hojas — DecoFx.wave —: se vuelve a leer)
        tw, th = a:getTextureDimensions()
        isQuad[a], quadH[a] = tw, th
    end
    if tw ~= r.w or th ~= r.h or x < 0 or y < 0 or x + w > r.w or y + h > r.h then return false end
    PIECE[1], PIECE[2], PIECE[3], PIECE[4] = r.x + x, r.y + y, w, h
    return PIECE
end

-- (el quad `a` cae en el trozo `v` del sitio `r`: se guarda ya hecho, si nadie le cambia el trozo)
local function keep(r, a, v)
    if moved[a] then return end
    local q = atlasQuad(v[1], v[2], v[3], v[4])
    if q then r.qs[a] = q; kept[a] = true end
end

local function draw(d, a, ...)
    local r = region[d]
    if r == nil then consider(d); return origDraw(d, a, ...) end
    if not r or shaderOn then return origDraw(d, a, ...) end
    r.u = useSeq
    if a then
        local q = r.qs[a]
        if q then return origDraw(image, q, ...) end
        if r.q and type(a) == 'number' then return origDraw(image, r.q, a, ...) end
    end
    local v = piece(r, a)
    if v == FULL then
        scratch:setViewport(r.x, r.y, r.w, r.h, SIZE, SIZE)
        return origDraw(image, scratch, a, ...)
    end
    if not v then return origDraw(d, a, ...) end
    keep(r, a, v)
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

-- VACIAR EL ATLAS al cambiar de nivel (0.5.350): las imágenes de los niveles anteriores se quedaban dentro para siempre
-- y, tras unos cuantos niveles, se llenaba — lo de los niveles siguientes ya no entraba y las llamadas de dibujo volvían
-- a cientos (perf con los 83 niveles seguidos: laberinto_submarino 40 → 768) —. Lleno más del COMPACT_AT al empezar la
-- escena de OTRO nivel, se vacía: lo que se dibuje vuelve a la cola en su primer dibujo (consider) y se sube en la
-- escena siguiente. Atlas.gen sube: quien guardó coordenadas del atlas (la caché de bloques) las vuelve a grabar.
Atlas.gen = 0
Atlas.uploads = 0                 -- (cuántas imágenes han entrado: sube con cada una)
local startScenes = 0             -- (escenas del principio del nivel en las que todo entra sin límite)
Atlas.COMPACT_AT = tonumber(os.getenv("FM_ATLAS_COMPACT")) or 0.8   -- (FM_ATLAS_COMPACT=0: en cada cambio de nivel — pruebas —)
Atlas.UPLOADS_PER_SCENE = 4      -- (en mitad de un nivel, lo que entra por escena: el resto, en las siguientes)
Atlas.UPLOAD_TIME = 0.002        -- (… y los s que puede llevarse, tras la primera)
Atlas.START_SCENES = 30           -- (las primeras escenas de un nivel, sin ese límite)
Atlas.KEEP_AREA = 0.45            -- (lo que se vuelve a meter al vaciarlo: lo usado más hace poco, hasta este trozo del área)
local curLevel = setmetatable({}, { __mode = 'v' })
-- keepFrom: lo dibujado desde ese cambio de nivel (el nivel anterior) vuelve a la cola enseguida — se sube todo junto al
-- empezar el nivel, no a ratos en mitad de la partida al ir apareciendo —
function Atlas.compact(keepFrom)
    local keep, keepFlat = {}, {}
    if keepFrom then
        -- (lo del nivel anterior, siempre; luego lo de los anteriores, de lo más reciente a lo más viejo, mientras quepa en
        --  KEEP_AREA del atlas: lo de siempre — el jugador, el HUD, los enemigos comunes, los bloques — no sale nunca)
        local all = {}
        for img, r in pairs(region) do if r and r.u then all[#all + 1] = img end end
        for img, r in pairs(flatRegion) do if r and r.u then all[#all + 1] = img end end
        local stamp = {}
        for _, img in ipairs(all) do
            local r, fr = region[img], flatRegion[img]
            stamp[img] = math.max(r and r.u or -1, fr and fr.u or -1)
        end
        table.sort(all, function(a, b) return stamp[a] > stamp[b] end)
        local area, budget, seen = 0, SIZE * SIZE * Atlas.KEEP_AREA, {}
        for _, img in ipairs(all) do
            if not seen[img] then
                seen[img] = true
                local r, fr = region[img], flatRegion[img]
                local a = 0
                if r then a = a + (r.w + 2 * PAD) * (r.h + 2 * PAD) end
                if fr then a = a + (fr.w + 2 * PAD) * (fr.h + 2 * PAD) end
                if stamp[img] < keepFrom and area + a > budget then break end
                area = area + a
                if r then keep[#keep + 1] = img end
                if fr then keepFlat[#keepFlat + 1] = img end
            end
        end
    end
    for _, t in ipairs(regions) do                     -- (sus trozos hechos vuelven a la reserva)
        for k, r in pairs(t) do
            if r then
                if r.q then spare[#spare + 1] = r.q end
                for _, q in pairs(r.qs) do spare[#spare + 1] = q end
            end
            t[k] = nil
        end
    end
    for i = #pendingFlat, 1, -1 do pendingFlat[i] = nil end
    for _, img in ipairs(keep) do pending[img] = true end
    for _, img in ipairs(keepFlat) do pendingFlat[#pendingFlat + 1] = img end
    shelfX, shelfY, shelfH, full = 0, 0, 0, false
    if image then                                     -- (el píxel blanco, el primero otra vez)
        local px = love.image.newImageData(1, 1)
        px:setPixel(0, 0, 1, 1, 1, 1)
        local x, y = place(1, 1)
        blit(px, x, y)
        px:release()
        white:setViewport(x + PAD, y + PAD, 1, 1, SIZE, SIZE)
    end
    Atlas.gen = Atlas.gen + 1
end

-- level: el nivel que se dibuja (cambiar de nivel puede vaciar el atlas: Atlas.compact)
function Atlas.begin(level)
    if not enabled then return end
    depth = depth + 1
    if depth > 1 then return end
    local limit
    if level and curLevel[1] ~= level then
        curLevel[1] = level
        useSeq = useSeq + 1
        startScenes = Atlas.START_SCENES
        if full or shelfY + shelfH > SIZE * Atlas.COMPACT_AT then Atlas.compact(useSeq - 1) end
    elseif level then
        -- (al empezar el nivel entra todo lo que se dibuja; luego, unas pocas por fotograma — lo que va apareciendo —)
        if startScenes > 0 then startScenes = startScenes - 1 else limit = Atlas.UPLOADS_PER_SCENE end
    end
    flushPending(limit)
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
        -- (se pide solo si la imagen ya está dentro; si no, se queda sin marcar — antes se marcaba `false` para siempre y
        --  ese personaje dibujaba sus 8 copias con el shader, una llamada cada una: los Mega Crabby del Mashup —; al
        --  subirse la imagen, su copia va con ella: flushPending)
        if region[d] then flatRegion[d] = false; pendingFlat[#pendingFlat + 1] = d end
        r = false
    end
    if r then
        r.u = useSeq
        local q = a and r.qs[a]
        if q then
            local cr, cg, cb, ca = origGetColor()
            origSetColor(flatTint[1], flatTint[2], flatTint[3], ca * flatTint[4])
            origDraw(image, q, ...)
            return origSetColor(cr, cg, cb, ca)
        end
    end
    local v = r and piece(r, a)
    if not v then return viaShader(origDraw, d, a, ...) end
    if v ~= FULL then keep(r, a, v) end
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

-- ── GRABAR (la caché de bloques: src/world/level/TileCache.lua) ───────────────
-- Entre recordBegin y recordEnd NADA se dibuja: cada dibujo que saldría del atlas se APUNTA en `buf` (19 números por
-- trozo: el trozo del atlas x, y, w, h; x, y, r, sx, sy, ox, oy, kx, ky; el color r, g, b, a; y con `buf.flat`, dónde
-- empieza el mismo trozo en su COPIA PLANA — el borde simple: Atlas.replayFlat —) para ponerlo luego en un
-- SpriteBatch del atlas, que dibuja lo mismo en UNA llamada y sin Lua por trozo. Lo que no se puede apuntar (una imagen
-- fuera del atlas, un shader, otra figura, otro modo de mezcla…) marca `buf.fail` (esa casilla se
-- dibuja como siempre, cada fotograma); mirar el reloj marca `buf.time` (algo animado: también). Una imagen que aún no
-- estaba en el atlas marca además `buf.retry` (entra al empezar la escena siguiente: se vuelve a grabar).
Atlas.REC = 19
local recBuf
local recSaved = {}
local REC_FAIL = { 'line', 'polygon', 'circle', 'ellipse', 'arc', 'points', 'print', 'printf', 'drawInstanced',
                   'drawLayer', 'clear', 'stencil', 'setStencilTest', 'setScissor', 'intersectScissor', 'setCanvas' }
local recFailFns = {}
for _, n in ipairs(REC_FAIL) do recFailFns[n] = function() recBuf.fail = true; recBuf.why = recBuf.why or n end end

-- LAS TRANSFORMACIONES (0.5.350) sí se graban: se hacen de verdad y cada trozo dibujado con una puesta lleva la
-- transformación METIDA en sus propios números (x, y, giro, escala y sesgo: una transformación afín cualquiera se puede
-- escribir así), relativa a la que había al empezar a grabar. Así lo grabado se pone luego sin ellas — en el
-- SpriteBatch, o las copias del borde — y los jefes que se dibujan con push/translate/scale graban sus copias una vez
-- en vez de dibujarse 9 veces. La de partida (B) se lee la primera vez que algo la cambia; sin cambios, nada que hacer.
local REC_XF = { 'translate', 'rotate', 'scale', 'shear', 'origin', 'applyTransform', 'replaceTransform' }
local recXf = false
local B11, B12, B21, B22, BX, BY            -- (la de partida: x' = B11 x + B12 y + BX…)
local recXfFns = {}
for _, n in ipairs(REC_XF) do
    recXfFns[n] = function(...)
        if not recXf then
            recXf = true
            local tp = lg.transformPoint
            BX, BY = tp(0, 0)
            local ax, ay = tp(1, 0)
            local bx, by = tp(0, 1)
            B11, B21, B12, B22 = ax - BX, ay - BY, bx - BX, by - BY
        end
        return recSaved[n](...)
    end
end
-- Mete la transformación actual (relativa a B) en los números de un dibujo → x, y, r, sx, sy, kx (sin origen ni ky)
local function folded(x, y, ro, sx, sy, ox, oy, kx, ky)
    local tp = lg.transformPoint
    local cx, cy = tp(0, 0)
    local ax, ay = tp(1, 0)
    local bx, by = tp(0, 1)
    local c11, c21, c12, c22 = ax - cx, ay - cy, bx - cx, by - cy
    -- M = B⁻¹ · C
    local det = B11 * B22 - B12 * B21
    local i11, i12, i21, i22 = B22 / det, -B12 / det, -B21 / det, B11 / det
    local m11, m12 = i11 * c11 + i12 * c21, i11 * c12 + i12 * c22
    local m21, m22 = i21 * c11 + i22 * c21, i21 * c12 + i22 * c22
    local dx, dy = cx - BX, cy - BY
    local mx, my = i11 * dx + i12 * dy, i21 * dx + i22 * dy
    -- L = el dibujo: translate(x, y) · rotate(ro) · scale(sx, sy) · shear(kx, ky) · translate(-ox, -oy)
    local c, s = math.cos(ro), math.sin(ro)
    local l11, l12 = c * sx - s * sy * ky, c * sx * kx - s * sy
    local l21, l22 = s * sx + c * sy * ky, s * sx * kx + c * sy
    local lx, ly = x - (l11 * ox + l12 * oy), y - (l21 * ox + l22 * oy)
    -- A = M · L
    local a11, a12 = m11 * l11 + m12 * l21, m11 * l12 + m12 * l22
    local a21, a22 = m21 * l11 + m22 * l21, m21 * l12 + m22 * l22
    local tx, ty = m11 * lx + m12 * ly + mx, m21 * lx + m22 * ly + my
    -- (sin giro ni sesgo — lo más común: espejos, escalas, el Crabby boca abajo —: exacto, sin pasar por senos)
    local E = 1e-9
    if math.abs(a21) < E and math.abs(a12) < E then return tx, ty, 0, a11, a22, 0 end
    -- A = rotate(r) · scale(qx, qy) · shear(k, 0)
    local qx = math.sqrt(a11 * a11 + a21 * a21)
    if qx < 1e-9 then return nil end
    local r = math.atan2(a21, a11)
    local cr, sr = a11 / qx, a21 / qx
    local m = cr * a12 + sr * a22
    local qy = -sr * a12 + cr * a22
    return tx, ty, r, qx, qy, m / qx
end
local whiteX, whiteY
local function recPut(fx, fy, vx, vy, vw, vh, x, y, ro, sx, sy, ox, oy, kx, ky)
    if x ~= nil and type(x) ~= 'number' then recBuf.fail = true; recBuf.why = recBuf.why or 'transform'; return end      -- (con un Transform: no)
    local b, n = recBuf, recBuf.n
    local cr, cg, cb, ca = origGetColor()
    sx = sx or 1
    if recXf then
        local fx_, fy_, fr, fsx, fsy, fkx = folded(x or 0, y or 0, ro or 0, sx, sy or sx, ox or 0, oy or 0, kx or 0, ky or 0)
        if not fx_ then return end                     -- (escala 0: no se ve)
        x, y, ro, sx, sy, ox, oy, kx, ky = fx_, fy_, fr, fsx, fsy, 0, 0, fkx, 0
    end
    b[n + 1], b[n + 2], b[n + 3], b[n + 4] = vx, vy, vw, vh
    b[n + 5], b[n + 6], b[n + 7], b[n + 8], b[n + 9] = x or 0, y or 0, ro or 0, sx, sy or sx
    b[n + 10], b[n + 11], b[n + 12], b[n + 13] = ox or 0, oy or 0, kx or 0, ky or 0
    b[n + 14], b[n + 15], b[n + 16], b[n + 17] = cr, cg, cb, ca
    b[n + 18], b[n + 19] = fx, fy
    b.n = n + 19
end
local function recDraw(d, a, ...)
    local r = region[d]
    if r == nil then consider(d) end
    if not r then
        -- (en la cola: entra al empezar la escena siguiente — se vuelve a grabar —; si no, no entra)
        recBuf.fail = true
        if pending[d] then recBuf.retry = true; recBuf.why = recBuf.why or 'en cola'
        else recBuf.why = recBuf.why or ('fuera: ' .. tostring(srcOf[d])) end
        return
    end
    r.u = useSeq
    local v = piece(r, a)
    if not v then recBuf.fail = true; recBuf.why = recBuf.why or ('trozo: ' .. tostring(srcOf[d])); return end
    -- (la copia plana, si se pide: la misma posición dentro de ella; sin copia aún, se pide — entra en la escena siguiente —)
    local fx, fy = 0, 0
    if recBuf.flat then
        local fr = flatRegion[d]
        if fr == nil then
            flatRegion[d] = false
            pendingFlat[#pendingFlat + 1] = d
        end
        if not fr then recBuf.noflat = true
        else
            fr.u = useSeq
            local px, py = (v == FULL) and r.x or v[1], (v == FULL) and r.y or v[2]
            fx, fy = fr.x + px - r.x, fr.y + py - r.y
        end
    end
    if v == FULL then return recPut(fx, fy, r.x, r.y, r.w, r.h, a, ...) end
    return recPut(fx, fy, v[1], v[2], v[3], v[4], ...)
end
local function recRect(mode, x, y, w, h, rx)
    if mode ~= 'fill' or rx then recBuf.fail = true; recBuf.why = recBuf.why or 'rect'; return end
    return recPut(whiteX, whiteY, whiteX, whiteY, 1, 1, x, y, 0, w, h)
end
local function recSetShader(s) if s ~= nil then recBuf.fail = true; recBuf.why = recBuf.why or 'shader' end end
local function recBlend(mode, am)
    if mode ~= 'alpha' or (am ~= nil and am ~= 'alphamultiply') then recBuf.fail = true; recBuf.why = recBuf.why or 'mezcla' end
end
local function recGetTime() recBuf.time = true; recBuf.why = recBuf.why or 'reloj'; return recSaved.getTime() end
-- (el AZAR también: lo que sale distinto cada vez no se puede grabar)
local function recRandom(...) recBuf.time = true; recBuf.why = recBuf.why or 'azar'; return recSaved.random(...) end
local function recLRandom(...) recBuf.time = true; recBuf.why = recBuf.why or 'azar'; return recSaved.lrandom(...) end

-- ¿Se puede grabar ahora? (dentro de una escena con atlas y sin shader puesto)
function Atlas.canRecord() return enabled and depth > 0 and white ~= nil and not shaderOn and not flatOn end
function Atlas.texture() return image, SIZE end
function Atlas.recordBegin(buf)
    recBuf = buf
    buf.n, buf.fail, buf.retry, buf.time, buf.why, buf.noflat = 0, false, false, false, nil, false
    if not whiteX then whiteX, whiteY = white:getViewport() end
    recSaved.draw, recSaved.rectangle, recSaved.setShader, recSaved.setBlendMode = lg.draw, lg.rectangle, lg.setShader, lg.setBlendMode
    lg.draw, lg.rectangle, lg.setShader, lg.setBlendMode = recDraw, recRect, recSetShader, recBlend
    for _, n in ipairs(REC_FAIL) do recSaved[n] = lg[n]; lg[n] = recFailFns[n] end
    recXf = false
    for _, n in ipairs(REC_XF) do recSaved[n] = lg[n]; lg[n] = recXfFns[n] end
    recSaved.getTime, recSaved.random, recSaved.lrandom = love.timer.getTime, math.random, love.math.random
    love.timer.getTime, math.random, love.math.random = recGetTime, recRandom, recLRandom
end
-- Dibuja lo grabado en `buf` (con buf.flat y sin buf.noflat) desde las COPIAS PLANAS, corrido (dx, dy), con el color
-- (tinte, alfa de cada trozo × `alpha`): lo mismo que flatBegin + el dibujo + flatEnd, sin volver a llamar al dibujo
-- (el borde simple: las 8 copias de un personaje — src/fx/Edge.lua —)
function Atlas.replayFlat(buf, dx, dy, tint, alpha)
    local cr, cg, cb, ca = origGetColor()
    local tr, tg, tb = tint[1], tint[2], tint[3]
    for i = 0, buf.n - 1, 19 do
        origSetColor(tr, tg, tb, buf[i + 17] * alpha)
        scratch:setViewport(buf[i + 18], buf[i + 19], buf[i + 3], buf[i + 4], SIZE, SIZE)
        origDraw(image, scratch, buf[i + 5] + dx, buf[i + 6] + dy, buf[i + 7], buf[i + 8], buf[i + 9], buf[i + 10],
                 buf[i + 11], buf[i + 12], buf[i + 13])
    end
    origSetColor(cr, cg, cb, ca)
end
function Atlas.recordEnd()
    lg.draw, lg.rectangle, lg.setShader, lg.setBlendMode = recSaved.draw, recSaved.rectangle, recSaved.setShader, recSaved.setBlendMode
    for _, n in ipairs(REC_FAIL) do lg[n] = recSaved[n] end
    for _, n in ipairs(REC_XF) do lg[n] = recSaved[n] end
    love.timer.getTime, math.random, love.math.random = recSaved.getTime, recSaved.random, recSaved.lrandom
    recBuf = nil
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
