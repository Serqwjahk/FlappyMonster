-- src/world/level/TileCache.lua
-- LA CACHÉ DE BLOQUES (0.5.348, docs/testing/performance.md § Caché de bloques). Dibujar los bloques era lo que más Lua
-- gastaba del fotograma: cada casilla visible, en cada fotograma, preguntaba a sus vecinos (bordes, franjas de mezcla,
-- costuras) y hacía decenas de llamadas, para dibujar lo MISMO que el fotograma anterior. Sin JIT (Switch, Android) eso
-- eran milisegundos. Aquí el nivel se parte en TROZOS de CW x CH casillas; la primera vez que un trozo se ve, sus
-- casillas se dibujan UNA vez GRABANDO (src/fx/Atlas.lua: Atlas.recordBegin — nada sale a la pantalla, cada dibujo se
-- apunta) en un SpriteBatch del atlas, y después el trozo entero es UNA llamada de dibujo sin Lua por casilla.
--
-- Qué NO se graba (se dibuja como siempre, en cada fotograma, después de su trozo):
--   · lo que el atlas no puede apuntar (imagen fuera del atlas, shader, otras figuras, transformaciones) y lo que mira
--     el reloj (animado) — lo decide la grabación, casilla a casilla —
--   · lo que el dueño marca como vivo (Atlas: buf.fail = true; p. ej. los bloques que dependen de un estado del nivel)
--   · un trozo con una casilla dando su saltito (level.tileAnim): ese fotograma, el trozo entero como siempre
-- Cuándo se vuelve a grabar un trozo: cuando cambia cualquier casilla de dentro o de su borde de una casilla (los bordes,
-- las mezclas y las costuras miran a los vecinos): se compara con una copia de esas casillas — solo si cambió la
-- VERSIÓN de la rejilla (`level.tileVersion`, la suben los sitios que escriben casillas), y además un trozo visible por
-- fotograma, por turnos, por si algo escribe sin subirla —; y cuando cambia la `firma` del dueño (lo que vale para todo
-- el nivel: los modos que esconden la meta, el aspecto de los pinchos…).
--
-- FM_TILECACHE=0 la apaga (para comparar: level_shots FIXED=1 con y sin ella).
local Atlas = require 'src/fx/Atlas'

local TileCache = {}

local CW, CH = 32, 8
TileCache.CW, TileCache.CH = CW, CH
local enabled = os.getenv('FM_TILECACHE') ~= '0'
local REC = Atlas.REC

local buf = { n = 0 }
TileCache.why = {}               -- (para los arneses: por qué no se grabaron las casillas vivas: [motivo] = cuántas)
local scratch                     -- (un quad para poner cada trozo del atlas en el SpriteBatch)

function TileCache.enabled() return enabled end
-- (mientras se graba una casilla: no se graba, se dibuja cada fotograma — su dibujo depende de un estado —; fuera de una
--  grabación no hace nada)
function TileCache.markLive() buf.fail = true; buf.why = buf.why or 'vivo' end
function TileCache.setEnabled(v) enabled = v and true or false end

-- Una caché para la rejilla `tiles` (filas de números; 0 = nada) de W x H casillas.
-- `drawCell(owner, ctx, col, row, raw, px, py)` dibuja una casilla con su esquina en (px, py); `nonEmpty(owner, col,
-- row, raw)` (opcional) dice si una casilla de valor 0 dibuja algo (los mini bloques del aire).
function TileCache.new(tiles, W, H, drawCell, nonEmpty)
    return { tiles = tiles, W = W, H = H, drawCell = drawCell, nonEmpty = nonEmpty, chunks = {}, sig = nil, made = false }
end

local function chunkKey(cx, cy) return cy * 4096 + cx end

-- ¿Algo que dibujar en el trozo? (los trozos de aire no llevan SpriteBatch)
local function hasAny(c, owner, ch)
    local tiles = c.tiles
    for row = ch.r0, ch.r1 do
        local tr = tiles[row]
        for col = ch.c0, ch.c1 do
            local raw = tr and tr[col] or 0
            if raw ~= 0 or (c.nonEmpty and c.nonEmpty(owner, col, row)) then return true end
        end
    end
    return false
end

-- Todos los trozos, al primer dibujo (con el nivel: dentro del juego no se crea nada; los de aire, sin SpriteBatch)
local function makeAll(c, owner)
    c.made = true
    local img = Atlas.texture()
    for cy = 0, math.floor((c.H - 1) / CH) do
        for cx = 0, math.floor((c.W - 1) / CW) do
            local ch = { c0 = cx * CW + 1, r0 = cy * CH + 1, c1 = math.min(c.W, (cx + 1) * CW), r1 = math.min(c.H, (cy + 1) * CH),
                         ok = false, count = 0, live = {}, liveN = 0, shadow = {} }
            if hasAny(c, owner, ch) then ch.batch = love.graphics.newSpriteBatch(img, 256, 'static') end
            c.chunks[chunkKey(cx, cy)] = ch
        end
    end
end

-- ¿Cambió alguna casilla del trozo o de su borde desde que se grabó?
local function changed(c, ch)
    local tiles, sh, i = c.tiles, ch.shadow, 0
    for row = ch.r0 - 1, ch.r1 + 1 do
        local tr = tiles[row]
        for col = ch.c0 - 1, ch.c1 + 1 do
            i = i + 1
            if sh[i] ~= (tr and tr[col] or 0) then return true end
        end
    end
    return false
end
local function snapshot(c, ch)
    local tiles, sh, i = c.tiles, ch.shadow, 0
    for row = ch.r0 - 1, ch.r1 + 1 do
        local tr = tiles[row]
        for col = ch.c0 - 1, ch.c1 + 1 do
            i = i + 1
            sh[i] = tr and tr[col] or 0
        end
    end
end

-- La caja (en el mundo) de cada sprite grabado, para el orden con las casillas vivas: [4 (i-1) + 1..4] = x0, y0, x1, y1
local boxes = {}
local MARGIN = 16          -- (px alrededor de una casilla viva: lo que puede salirse de ella — la hierba asoma 16 —)
local function spriteBox(i, b, k)
    local w, h = b[k + 3], b[k + 4]
    local x, y, r, sx, sy, ox, oy = b[k + 5], b[k + 6], b[k + 7], b[k + 8], b[k + 9], b[k + 10], b[k + 11]
    local j = (i - 1) * 4
    if b[k + 12] ~= 0 or b[k + 13] ~= 0 then                    -- (inclinado: una caja enorme, sin pensar)
        boxes[j + 1], boxes[j + 2], boxes[j + 3], boxes[j + 4] = -math.huge, -math.huge, math.huge, math.huge
        return
    end
    local cs, sn = math.cos(r), math.sin(r)
    local ax, ay, bx, by = math.huge, math.huge, -math.huge, -math.huge
    for cu = 0, 1 do
        for cv = 0, 1 do
            local X, Y = (cu * w - ox) * sx, (cv * h - oy) * sy
            local px, py = x + cs * X - sn * Y, y + sn * X + cs * Y
            if px < ax then ax = px end
            if px > bx then bx = px end
            if py < ay then ay = py end
            if py > by then by = py end
        end
    end
    boxes[j + 1], boxes[j + 2], boxes[j + 3], boxes[j + 4] = ax, ay, bx, by
end

-- Graba el trozo: cada casilla, o a su SpriteBatch, o a la lista de las vivas
local function record(c, owner, ch, rctx)
    local T = TILE_PX
    if not ch.batch and hasAny(c, owner, ch) then          -- (un trozo de aire que ahora tiene algo: raro)
        ch.batch = love.graphics.newSpriteBatch((Atlas.texture()), 256, 'static')
    end
    snapshot(c, ch)
    ch.ok, ch.liveN, ch.count = true, 0, 0
    if not ch.batch then return end
    local batch, live, retry = ch.batch, ch.live, false
    batch:clear()
    scratch = scratch or love.graphics.newQuad(0, 0, 1, 1, Atlas.texture():getDimensions())
    local size = select(2, Atlas.texture())
    local tiles, drawCell, nonEmpty = c.tiles, c.drawCell, c.nonEmpty
    local r, g, b, a = love.graphics.getColor()
    for row = ch.r0, ch.r1 do
        local tr = tiles[row]
        for col = ch.c0, ch.c1 do
            local raw = tr and tr[col] or 0
            if raw ~= 0 or (nonEmpty and nonEmpty(owner, col, row)) then
                Atlas.recordBegin(buf)
                drawCell(owner, rctx, col, row, raw, (col - 1) * T, (row - 1) * T)
                Atlas.recordEnd()
                if buf.fail or buf.time then
                    local n = ch.liveN
                    live[n + 1], live[n + 2], live[n + 3], live[n + 4], live[n + 5] = col, row, raw, ch.count, false
                    ch.liveN = n + 5
                    retry = retry or buf.retry
                    local w = buf.why or '?'
                    TileCache.why[w] = (TileCache.why[w] or 0) + 1
                else
                    for i = 0, buf.n - 1, REC do
                        scratch:setViewport(buf[i + 1], buf[i + 2], buf[i + 3], buf[i + 4], size, size)
                        batch:setColor(buf[i + 14], buf[i + 15], buf[i + 16], buf[i + 17])
                        batch:add(scratch, buf[i + 5], buf[i + 6], buf[i + 7], buf[i + 8], buf[i + 9], buf[i + 10],
                                  buf[i + 11], buf[i + 12], buf[i + 13])
                        ch.count = ch.count + 1
                        if ch.liveN > 0 then spriteBox(ch.count, buf, i) end
                    end
                end
            end
        end
    end
    love.graphics.setColor(r, g, b, a)
    batch:flush()
    -- EL ORDEN: una casilla viva va DESPUÉS de su trozo; si algo grabado después de ella en el bucle de siempre (el
    -- vecino de la derecha, los de la fila de abajo) se le mete encima — la hierba asoma por arriba, un borde… —, ahí el
    -- trozo se corta en dos (setDrawRange) para que ella quede debajo, como siempre
    for k = 1, ch.liveN, 5 do
        local x0, y0 = (live[k] - 1) * T - MARGIN, (live[k + 1] - 1) * T - MARGIN
        local x1, y1 = x0 + T + 2 * MARGIN, y0 + T + 2 * MARGIN
        for i = live[k + 3] + 1, ch.count do
            local j = (i - 1) * 4
            if boxes[j + 1] < x1 and boxes[j + 3] > x0 and boxes[j + 2] < y1 and boxes[j + 4] > y0 then
                live[k + 4] = true
                break
            end
        end
    end
    -- (una imagen que aún no estaba en el atlas: entra en una escena siguiente; el trozo se vuelve a grabar cuando el atlas
    --  haya subido algo desde ahora — Atlas.uploads —, no a ciegas: al vaciarse el atlas puede tardar unos fotogramas)
    ch.waitUp = retry and Atlas.uploads or nil
end

-- ¿Se puede usar ahora? (dentro de una escena con atlas; ni en el editor)
function TileCache.usable()
    return enabled and not EDITOR_VIEW and Atlas.canRecord()
end

-- Olvida todo lo grabado (cambió algo que vale para todo el nivel)
function TileCache.invalidate(c)
    for _, ch in pairs(c.chunks) do ch.ok = false end
end

-- Olvida solo los trozos que tocan las casillas [c0..c1] x [r0..r1] (lo de alrededor cambió de aspecto sin cambiar de casilla)
function TileCache.invalidateRect(c, c0, r0, c1, r1)
    for cy = math.floor((r0 - 1) / CH), math.floor((r1 - 1) / CH) do
        for cx = math.floor((c0 - 1) / CW), math.floor((c1 - 1) / CW) do
            local ch = c.chunks[chunkKey(cx, cy)]
            if ch then ch.ok = false end
        end
    end
end

-- Dibuja las casillas [c0..c1] x [r0..r1] desde la caché, con la cámara en (camX, camY).
--   ctx   = el contexto de dibujo del fotograma (con su `time`): para las casillas vivas
--   rctx  = el contexto para GRABAR (sin `time` propio: leerlo marca la casilla como animada; TileCache.recCtx)
--   sig   = la firma del dueño (si cambia, se graba todo de nuevo)
--   skip  = (opcional) [clave de trozo] = true: trozos que este fotograma van enteros como siempre
--   ver   = (opcional) la versión de la rejilla (sube cuando se escribe una casilla)
function TileCache.draw(c, owner, c0, c1, r0, r1, camX, camY, ctx, rctx, sig, skip, ver)
    if not c.made then makeAll(c, owner) end
    if sig ~= c.sig then c.sig = sig; TileCache.invalidate(c) end
    if c.gen ~= Atlas.gen then c.gen = Atlas.gen; TileCache.invalidate(c) end      -- (el atlas se vació: Atlas.compact)
    local T, drawCell, tiles = TILE_PX, c.drawCell, c.tiles
    local lg = love.graphics
    -- (el color con el que se llamó: las casillas lo heredan — la sombra del plano de fondo no pone el suyo — al grabar y
    --  al dibujarse vivas; el SpriteBatch, con blanco: cada trozo lleva su color)
    local cr, cg, cb, ca = lg.getColor()
    ver = ver or 0
    -- (la red de seguridad: un trozo visible por fotograma se compara aunque la versión no haya cambiado)
    local nVis = (math.floor((r1 - 1) / CH) - math.floor((r0 - 1) / CH) + 1) * (math.floor((c1 - 1) / CW) - math.floor((c0 - 1) / CW) + 1)
    c.rr = ((c.rr or 0) + 1) % math.max(1, nVis)
    local vis = -1
    for cy = math.floor((r0 - 1) / CH), math.floor((r1 - 1) / CH) do
        for cx = math.floor((c0 - 1) / CW), math.floor((c1 - 1) / CW) do
            local key = chunkKey(cx, cy)
            local ch = c.chunks[key]
            vis = vis + 1
            if ch then
                lg.setColor(cr, cg, cb, ca)
                if skip and skip[key] then
                    -- (como siempre, solo lo visible del trozo)
                    for row = math.max(r0, ch.r0), math.min(r1, ch.r1) do
                        local tr = tiles[row]
                        for col = math.max(c0, ch.c0), math.min(c1, ch.c1) do
                            drawCell(owner, ctx, col, row, tr and tr[col] or 0, (col - 1) * T - camX, (row - 1) * T - camY)
                        end
                    end
                else
                    if ch.waitUp and ch.waitUp ~= Atlas.uploads then ch.ok = false end
                    if not ch.ok or ((ch.ver ~= ver or vis == c.rr) and changed(c, ch)) then record(c, owner, ch, rctx) end
                    ch.ver = ver
                    local live, batch, start = ch.live, ch.batch, 1
                    -- (si alguna viva visible va DEBAJO de lo grabado después, TODAS las visibles van en su sitio del
                    --  orden — el trozo se corta antes de cada una —: así tampoco cambia el orden entre ellas)
                    local inOrder = false
                    for i = 1, ch.liveN, 5 do
                        local col, row = live[i], live[i + 1]
                        if live[i + 4] and col >= c0 and col <= c1 and row >= r0 and row <= r1 then inOrder = true; break end
                    end
                    for i = 1, inOrder and ch.liveN or 0, 5 do
                        local col, row = live[i], live[i + 1]
                        if col >= c0 and col <= c1 and row >= r0 and row <= r1 then
                            local p = live[i + 3]
                            if p >= start then
                                lg.setColor(1, 1, 1, 1)
                                batch:setDrawRange(start, p - start + 1)
                                lg.draw(batch, -camX, -camY)
                                ch.ranged, start = true, p + 1
                            end
                            lg.setColor(cr, cg, cb, ca)
                            drawCell(owner, ctx, col, row, live[i + 2], (col - 1) * T - camX, (row - 1) * T - camY)
                        end
                    end
                    if start <= ch.count then
                        lg.setColor(1, 1, 1, 1)
                        if start > 1 then batch:setDrawRange(start, ch.count - start + 1)
                        elseif ch.ranged then batch:setDrawRange(); ch.ranged = false end
                        lg.draw(batch, -camX, -camY)
                    end
                    lg.setColor(cr, cg, cb, ca)
                    for i = 1, inOrder and 0 or ch.liveN, 5 do
                        local col, row = live[i], live[i + 1]
                        if col >= c0 and col <= c1 and row >= r0 and row <= r1 then
                            local tr = tiles[row]
                            drawCell(owner, ctx, col, row, tr and tr[col] or 0, (col - 1) * T - camX, (row - 1) * T - camY)
                        end
                    end
                end
            end
        end
    end
    lg.setColor(cr, cg, cb, ca)
end

-- Un contexto para GRABAR: como el del fotograma, pero leer `time` marca la casilla como animada
function TileCache.recCtx()
    return setmetatable({}, { __index = function(_, k)
        if k == 'time' then buf.time = true; buf.why = buf.why or 'ctx.time'; return love.timer.getTime() end
    end })
end

-- (para los arneses: trozos con SpriteBatch, sprites grabados, casillas vivas, trozos en total, trozos grabados)
function TileCache.stats(c)
    local made, sprites, live, total, rec = 0, 0, 0, 0, 0
    for _, ch in pairs(c.chunks) do
        total = total + 1
        if ch.batch then made = made + 1 end
        if ch.ok then rec = rec + 1 end
        sprites = sprites + ch.count
        live = live + ch.liveN / 5
    end
    return made, sprites, live, total, rec
end

return TileCache
