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
--   · una casilla dando su saltito (level.tileAnim), o que acaba de cambiar, y sus vecinas: vivas hasta que el trozo se graba otra
--     vez, a ratos (setLive, ahead)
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
-- `flips(raw)` (opcional): si es de los que van y vienen (ON/OFF, Beep), la casilla en su otro estado; si no, false. Su trozo
-- guarda los DOS estados grabados.
function TileCache.new(tiles, W, H, drawCell, nonEmpty, flips)
    return { flips = flips, tiles = tiles, W = W, H = H, drawCell = drawCell, nonEmpty = nonEmpty, chunks = {}, sig = nil, made = false }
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
local function changed(c, ch, shadow)
    local tiles, sh, i = c.tiles, shadow or ch.shadow, 0
    for row = ch.r0 - 1, ch.r1 + 1 do
        local tr = tiles[row]
        for col = ch.c0 - 1, ch.c1 + 1 do
            i = i + 1
            if sh[i] ~= (tr and tr[col] or 0) then return true end
        end
    end
    return false
end
local flipOf = {}                        -- [raw] = la casilla en su otro estado, o false
local function snapshot(c, ch)
    local tiles, sh, i, flips = c.tiles, ch.shadow, 0, c.flips
    ch.flips = false
    for row = ch.r0 - 1, ch.r1 + 1 do
        local tr = tiles[row]
        for col = ch.c0 - 1, ch.c1 + 1 do
            i = i + 1
            local raw = tr and tr[col] or 0
            sh[i] = raw
            if flips and raw ~= 0 then
                local o = flipOf[raw]
                if o == nil then o = flips(raw); flipOf[raw] = o end
                if o then ch.flips = true end
            end
        end
    end
end

-- La caja (en el mundo) de cada sprite grabado, para el orden con las casillas vivas: [4 (i-1) + 1..4] = x0, y0, x1, y1
local MARGIN = 16          -- (px alrededor de una casilla viva: lo que puede salirse de ella — la hierba asoma 16 —)
local function spriteBox(boxes, i, b, k)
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

-- GRABAR UN TROZO es un TRABAJO que se puede hacer de una vez o a ratos (0.6.92): grabar 256 casillas de golpe eran 20-30 ms en
-- la Switch 1, un tirón cada vez que entraba un trozo nuevo por el borde. Ahora se graba POR ADELANTADO, STEP casillas por
-- fotograma, y casi nunca llega a la pantalla sin grabar (si llega, se termina de golpe, como antes).
--   ch.pos[k] / ch.num[k] = cuántos sprites hay grabados antes de la casilla k del trozo, y cuántos son suyos
local function begin(c, owner, ch, batch)
    snapshot(c, ch)
    ch.stale = false
    batch:clear()
    return { ch = ch, batch = batch, row = ch.r0, col = ch.c0, count = 0, live = {}, liveN = 0, retry = false, pos = {}, num = {},
             uploads = Atlas.uploads }
end

-- Graba hasta `limit` casillas con algo (nil = todas) → true si acabó
local function advance(c, owner, job, rctx, limit)
    local T, ch, batch, live = TILE_PX, job.ch, job.batch, job.live
    scratch = scratch or love.graphics.newQuad(0, 0, 1, 1, Atlas.texture():getDimensions())
    local size = select(2, Atlas.texture())
    local tiles, drawCell, nonEmpty = c.tiles, c.drawCell, c.nonEmpty
    local pos, num, left = job.pos, job.num, limit or math.huge
    local r, g, b, a = love.graphics.getColor()
    local row, col = job.row, job.col
    while row <= ch.r1 do
        local tr = tiles[row]
        while col <= ch.c1 do
            if left <= 0 then
                job.row, job.col = row, col
                love.graphics.setColor(r, g, b, a)
                return false
            end
            local raw = tr and tr[col] or 0
            local k = (row - ch.r0) * CW + col - ch.c0 + 1
            pos[k], num[k] = job.count, 0
            if raw ~= 0 or (nonEmpty and nonEmpty(owner, col, row)) then
                left = left - 1
                Atlas.recordBegin(buf)
                drawCell(owner, rctx, col, row, raw, (col - 1) * T, (row - 1) * T)
                Atlas.recordEnd()
                if buf.fail or buf.time then
                    local n = job.liveN
                    live[n + 1], live[n + 2], live[n + 3], live[n + 4], live[n + 5] = col, row, raw, job.count, false
                    job.liveN = n + 5
                    job.retry = job.retry or buf.retry
                    local w = buf.why or '?'
                    TileCache.why[w] = (TileCache.why[w] or 0) + 1
                else
                    for i = 0, buf.n - 1, REC do
                        scratch:setViewport(buf[i + 1], buf[i + 2], buf[i + 3], buf[i + 4], size, size)
                        batch:setColor(buf[i + 14], buf[i + 15], buf[i + 16], buf[i + 17])
                        batch:add(scratch, buf[i + 5], buf[i + 6], buf[i + 7], buf[i + 8], buf[i + 9], buf[i + 10],
                                  buf[i + 11], buf[i + 12], buf[i + 13])
                        job.count = job.count + 1
                        if job.liveN > 0 then
                            job.boxes = job.boxes or {}
                            spriteBox(job.boxes, job.count, buf, i)
                        end
                    end
                    num[k] = job.count - pos[k]
                end
            end
            col = col + 1
        end
        row, col = row + 1, ch.c0
    end
    job.row, job.col = row, col
    love.graphics.setColor(r, g, b, a)
    return true
end

-- Lo grabado pasa a ser lo que se dibuja; el SpriteBatch de antes queda de repuesto
local function finish(c, job)
    local T, ch, live, boxes = TILE_PX, job.ch, job.live, job.boxes
    job.batch:flush()
    -- EL ORDEN: una casilla viva va DESPUÉS de su trozo; si algo grabado después de ella en el bucle de siempre (el
    -- vecino de la derecha, los de la fila de abajo) se le mete encima — la hierba asoma por arriba, un borde… —, ahí el
    -- trozo se corta en dos (setDrawRange) para que ella quede debajo, como siempre
    for k = 1, job.liveN, 5 do
        local x0, y0 = (live[k] - 1) * T - MARGIN, (live[k + 1] - 1) * T - MARGIN
        local x1, y1 = x0 + T + 2 * MARGIN, y0 + T + 2 * MARGIN
        for i = live[k + 3] + 1, job.count do
            local j = (i - 1) * 4
            if boxes[j + 1] < x1 and boxes[j + 3] > x0 and boxes[j + 2] < y1 and boxes[j + 4] > y0 then
                live[k + 4] = true
                break
            end
        end
    end
    if ch.batch ~= job.batch then
        if ch.ranged then ch.batch:setDrawRange() end
        c.spare = ch.batch
        ch.batch = job.batch
    end
    ch.ok, ch.live, ch.liveN, ch.count, ch.pos, ch.num, ch.ranged = true, live, job.liveN, job.count, job.pos, job.num, false
    -- (una imagen que aún no estaba en el atlas: entra en una escena siguiente; el trozo se vuelve a grabar cuando el atlas
    --  haya subido algo desde ahora — Atlas.uploads —, no a ciegas: al vaciarse el atlas puede tardar unos fotogramas)
    ch.waitUp = job.retry and job.uploads or nil
    if c.job == job then c.job = nil end
end

-- LOS QUE VAN Y VIENEN (bloques ON/OFF y Beep): a cada cambio se grababa otra vez lo mismo que hacía dos cambios. Lo grabado se
-- guarda (`ch.alt`) y, si las casillas vuelven a ser esas, se pone sin grabar nada. Y el otro estado se graba POR ADELANTADO
-- (`ahead`), con las casillas puestas un momento como quedarán (`swapped`)
local FIELDS = { 'batch', 'live', 'liveN', 'count', 'pos', 'num', 'shadow', 'waitUp', 'flips' }
local function altOf(ch)
    if not ch.alt then
        ch.alt = { c0 = ch.c0, r0 = ch.r0, c1 = ch.c1, r1 = ch.r1, shadow = {}, live = {}, liveN = 0, count = 0, full = false,
                   batch = love.graphics.newSpriteBatch((Atlas.texture()), 256, 'static') }
    end
    return ch.alt
end
local kept = {}                          -- (lo que había: fila, columna, casilla)
local function swapTiles(c, ch)
    local tiles, n = c.tiles, 0
    for row = ch.r0 - 1, ch.r1 + 1 do
        local tr = tiles[row]
        for col = ch.c0 - 1, tr and ch.c1 + 1 or -1 do
            local raw = tr[col]
            if raw and raw ~= 0 then
                local o = flipOf[raw]
                if o == nil then o = c.flips(raw); flipOf[raw] = o end
                if o then
                    kept[n + 1], kept[n + 2], kept[n + 3] = tr, col, raw
                    n, tr[col] = n + 3, o
                end
            end
        end
    end
    return n
end
-- f(…) con las casillas del trozo en su otro estado (la rejilla vuelve a quedar como estaba)
local function swapped(c, ch, f, ...)
    local n = swapTiles(c, ch)
    local r = f(...)
    for i = 1, n, 3 do kept[i][kept[i + 1]] = kept[i + 2]; kept[i] = false end
    return r
end
local function flip(c, owner, ch, rctx)
    if not (c.flips and ch.ok and ch.batch and ch.flips) or ch.stale then return false end
    local alt, job = altOf(ch), c.job
    if job and job.ch == ch then return false end
    if job and job.ch == alt then                           -- (se estaba grabando justo ese: se acaba)
        c.job = nil
        if not changed(c, alt) then
            advance(c, owner, job, rctx)
            finish(c, job)
            alt.full = true
        end
    end
    local back = alt.full and not changed(c, alt)
    if not back then                                        -- (solo si lo que cambió va y viene)
        local sh, i = ch.shadow, 0
        for row = ch.r0 - 1, ch.r1 + 1 do
            local tr = c.tiles[row]
            for col = ch.c0 - 1, ch.c1 + 1 do
                i = i + 1
                if sh[i] ~= (tr and tr[col] or 0) and not flipOf[sh[i]] then return false end
            end
        end
    end
    if ch.ranged then ch.batch:setDrawRange(); ch.ranged = false end
    for _, f in ipairs(FIELDS) do ch[f], alt[f] = alt[f], ch[f] end
    alt.full = true
    ch.ok = back                                            -- (si no estaba grabado, se graba ahora: record)
    return back
end

-- Graba el trozo AHORA (entero, o lo que le falte si ya se estaba grabando)
local function record(c, owner, ch, rctx)
    if not ch.batch and hasAny(c, owner, ch) then          -- (un trozo de aire que ahora tiene algo: raro)
        ch.batch = love.graphics.newSpriteBatch((Atlas.texture()), 256, 'static')
    end
    local job = c.job
    if job and job.ch == ch then
        c.job = nil
        if job.batch ~= ch.batch then c.spare = job.batch; job = nil
        elseif changed(c, ch) then job = nil end
    else job = nil end
    if not ch.batch then snapshot(c, ch); ch.ok, ch.liveN, ch.count = true, 0, 0; return end
    ch.ranged = false
    ch.batch:setDrawRange()
    job = job or begin(c, owner, ch, ch.batch)
    advance(c, owner, job, rctx)
    finish(c, job)
end

-- LO QUE CAMBIA EN PLENA PARTIDA (un bloque que se rompe, uno que rebota): grabar otra vez el trozo entero por una casilla era
-- otro tirón. Esa casilla (y sus vecinas, que cambian de borde) se QUITA de lo grabado y se dibuja viva, en su sitio exacto
-- del orden; el trozo se graba de nuevo a ratos, en otro SpriteBatch, y se cambian.
local function setLive(ch, col, row, raw)
    local k = (row - ch.r0) * CW + col - ch.c0 + 1
    local live, i = ch.live, 1
    while i <= ch.liveN do
        local lk = (live[i + 1] - ch.r0) * CW + live[i] - ch.c0 + 1
        if lk == k then live[i + 2] = raw; return end
        if lk > k then break end
        i = i + 5
    end
    for j = ch.liveN, i, -1 do live[j + 5] = live[j] end
    local p, n = ch.pos[k] or 0, ch.num[k] or 0
    live[i], live[i + 1], live[i + 2], live[i + 3], live[i + 4] = col, row, raw, p, true
    ch.liveN = ch.liveN + 5
    for id = p + 1, p + n do ch.batch:set(id, 0, 0, 0, 0, 0) end
    ch.num[k] = 0
end
local PATCH_MAX = 12                     -- (más casillas cambiadas de golpe: se graba entero)
-- Pone vivas las casillas cambiadas del trozo → false si son demasiadas (o no hay nada grabado que arreglar)
local function patch(c, ch)
    if not (ch.ok and ch.batch and ch.pos) then return false end
    local tiles, sh, i, n = c.tiles, ch.shadow, 0, 0
    for pass = 1, 2 do                   -- (primero se cuentan)
        i = 0
        for row = ch.r0 - 1, ch.r1 + 1 do
            local tr = tiles[row]
            for col = ch.c0 - 1, ch.c1 + 1 do
                i = i + 1
                local raw = tr and tr[col] or 0
                if sh[i] ~= raw then
                    if pass == 1 then
                        n = n + 1
                        if n > PATCH_MAX then return false end
                    else
                        sh[i] = raw
                        for r2 = math.max(ch.r0, row - 1), math.min(ch.r1, row + 1) do
                            for c2 = math.max(ch.c0, col - 1), math.min(ch.c1, col + 1) do
                                setLive(ch, c2, r2, tiles[r2] and tiles[r2][c2] or 0)
                            end
                        end
                    end
                end
            end
        end
    end
    ch.stale, ch.quiet = true, 0
    if ch.alt then ch.alt.full = false end
    return true
end

-- UN POCO de trabajo por adelantado, al acabar de dibujar: los trozos visibles con remiendos (cuando llevan QUIET fotogramas sin
-- cambiar más) y los de alrededor de la pantalla que aún no están
-- (casillas por fotograma: 3 son menos de medio millón de instrucciones, y un trozo entero está en segundo y medio — se tardan ocho en
--  cruzarlo —. El otro estado de los que van y vienen, a la mitad de ritmo)
local STEP, QUIET = 3, 20
TileCache.STEP = STEP                    -- (0 = nada por adelantado: para comparar)
local function pick(c, x0, x1, y0, y1)
    local chunks = c.chunks
    for cy = y0, y1 do
        for cx = x0, x1 do
            local ch = chunks[chunkKey(cx, cy)]
            if ch and ch.ok and ch.stale then
                ch.quiet = (ch.quiet or 0) + 1
                if ch.quiet > QUIET and not ch.anim then return ch end
            end
        end
    end
    local function other(ch)             -- (los que van y vienen: su otro estado)
        return ch and ch.ok and ch.flips and not ch.stale and not altOf(ch).full
    end
    for cy = y0, y1 do
        for cx = x0, x1 do
            local ch = chunks[chunkKey(cx, cy)]
            if other(ch) then return ch.alt, ch end
        end
    end
    for d = 0, 1 do                      -- (primero los lados; luego arriba y abajo)
        for cy = y0 - d, y1 + d do
            for _, cx in ipairs({ x1 + 1, x0 - 1 }) do
                local ch = chunks[chunkKey(cx, cy)]
                if ch and not ch.ok and ch.batch then return ch end
            end
        end
    end
    for cx = x0, x1 do
        local up, down = chunks[chunkKey(cx, y0 - 1)], chunks[chunkKey(cx, y1 + 1)]
        if up and not up.ok and up.batch then return up end
        if down and not down.ok and down.batch then return down end
    end
    for cy = y0, y1 do
        for _, cx in ipairs({ x1 + 1, x0 - 1 }) do
            local ch = chunks[chunkKey(cx, cy)]
            if other(ch) then return ch.alt, ch end
        end
    end
end
local function ahead(c, owner, rctx, ver, x0, x1, y0, y1)
    if TileCache.STEP <= 0 then return end
    local job = c.job
    if not job then
        -- (nada que hacer, lo normal: se vuelve a mirar al cambiar de trozos o de versión, o si hay remiendos)
        if c.idle and c.ix == x0 and c.jx == x1 and c.iy == y0 and c.jy == y1 and c.iver == ver and c.iup == Atlas.uploads then return end
        local ch, of = pick(c, x0, x1, y0, y1)
        if not ch then
            local wait = false
            for cy = y0, y1 do for cx = x0, x1 do
                local v = c.chunks[chunkKey(cx, cy)]
                if v and v.stale then wait = true end
            end end
            c.idle, c.ix, c.jx, c.iy, c.jy, c.iver, c.iup = not wait, x0, x1, y0, y1, ver, Atlas.uploads
            return
        end
        c.idle = false
        local batch = ch.batch
        if of then ch.ok = false end
        if ch.ok then                     -- (se está viendo: en el de repuesto)
            batch = c.spare or love.graphics.newSpriteBatch((Atlas.texture()), 256, 'static')
            c.spare = nil
        end
        -- (el otro estado de un trozo que ya se quedó atrás — fuera de la pantalla, cambió el compás — es el de ahora mismo)
        local swap = of and not changed(c, of)
        job = swap and swapped(c, ch, begin, c, owner, ch, batch) or begin(c, owner, ch, batch)
        job.ver, job.swap, job.alt = ver, swap, of ~= nil
        c.job = job
    end
    local ch = job.ch
    if job.ver ~= ver then
        job.ver = ver
        local now
        if job.swap then now = swapped(c, ch, changed, c, ch) else now = changed(c, ch) end
        if now then                            -- (cambió algo mientras se grababa: otra vez; si se ve, primero su remiendo)
            if job.batch ~= ch.batch then c.spare = job.batch end
            c.job = nil
            return
        end
    end
    local done
    local n = job.alt and math.ceil(TileCache.STEP / 2) or TileCache.STEP
    if job.swap then done = swapped(c, ch, advance, c, owner, job, rctx, n)
    else done = advance(c, owner, job, rctx, n) end
    if done then
        ch.ver = ver
        finish(c, job)
        if job.alt then ch.full = true end
    end
end

-- ¿Se puede usar ahora? (dentro de una escena con atlas; ni en el editor)
function TileCache.usable()
    return enabled and not EDITOR_VIEW and Atlas.canRecord()
end

-- Olvida todo lo grabado (cambió algo que vale para todo el nivel)
function TileCache.invalidate(c)
    c.job, c.idle = nil, false
    for _, ch in pairs(c.chunks) do
        ch.ok = false
        if ch.alt then ch.alt.full = false end
    end
end

-- Olvida solo los trozos que tienen alguna casilla de las de `test(raw)` (cambió el aspecto de esas)
function TileCache.invalidateWith(c, test)
    for _, ch in pairs(c.chunks) do
        for _, raw in ipairs(ch.shadow) do
            if raw ~= 0 and test(raw) then
                ch.ok = false
                if ch.alt then ch.alt.full = false end
                break
            end
        end
    end
    c.job, c.idle = nil, false
end

-- Olvida solo los trozos que tocan las casillas [c0..c1] x [r0..r1] (lo de alrededor cambió de aspecto sin cambiar de casilla)
function TileCache.invalidateRect(c, c0, r0, c1, r1)
    for cy = math.floor((r0 - 1) / CH), math.floor((r1 - 1) / CH) do
        for cx = math.floor((c0 - 1) / CW), math.floor((c1 - 1) / CW) do
            local ch = c.chunks[chunkKey(cx, cy)]
            if ch then
                ch.ok = false
                if ch.alt then ch.alt.full = false end
            end
        end
    end
    c.job, c.idle = nil, false
end

-- Dibuja las casillas [c0..c1] x [r0..r1] desde la caché, con la cámara en (camX, camY).
--   ctx   = el contexto de dibujo del fotograma (con su `time`): para las casillas vivas
--   rctx  = el contexto para GRABAR (sin `time` propio: leerlo marca la casilla como animada; TileCache.recCtx)
--   sig   = la firma del dueño (si cambia, se graba todo de nuevo)
--   anims = (opcional) [fila * 65536 + columna] = …: casillas dando su saltito (se dibujan vivas; las demás del trozo, grabadas)
--   ver   = (opcional) la versión de la rejilla (sube cuando se escribe una casilla)
function TileCache.draw(c, owner, c0, c1, r0, r1, camX, camY, ctx, rctx, sig, anims, ver)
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
                do
                    if ch.waitUp and ch.waitUp ~= Atlas.uploads then ch.ok = false end
                    if not ch.ok or ((ch.ver ~= ver or vis == c.rr) and changed(c, ch) and not flip(c, owner, ch, rctx) and not patch(c, ch)) then record(c, owner, ch, rctx) end
                    ch.ver, ch.anim = ver, false
                    if anims and ch.batch then
                        for at in pairs(anims) do
                            local row, col = math.floor(at / 65536), at % 65536
                            if row >= ch.r0 and row <= ch.r1 and col >= ch.c0 and col <= ch.c1 then
                                setLive(ch, col, row, tiles[row] and tiles[row][col] or 0)
                                ch.stale, ch.quiet, ch.anim, c.idle = true, 0, true, false
                                if ch.alt then                       -- (el otro estado, sin grabarle el saltito)
                                    ch.alt.full = false
                                    if c.job and c.job.ch == ch.alt then c.job = nil end
                                end
                            end
                        end
                    end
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
    ahead(c, owner, rctx, ver, math.floor((c0 - 1) / CW), math.floor((c1 - 1) / CW), math.floor((r0 - 1) / CH), math.floor((r1 - 1) / CH))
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
