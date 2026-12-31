-- src/fx/MirrorMarks.lua
-- LOS CUADROS NEGROS de la Mente del Espejo (docs/design/mente-del-espejo.md): en un nivel con `mirror`, la mayoría
-- de los enemigos, jefes y objetos llevan un cuadro negro "borroso" tapándoles la cara (o una parte del cuerpo), como
-- un recuerdo censurado. Solo dibujo (regla de oro 1): lo pone SceneLayers detrás de cada entidad, con lo que ya
-- viaja (posición, tamaño, mirando a dónde).
-- Dónde va: la parte de arriba de su CUERPO VISIBLE, un poco hacia donde mira. El cuerpo visible se MIDE la primera vez
-- que se ve cada tipo: se dibuja una vez aparte, pequeño, y se miran sus píxeles opacos (las variantes de un mismo
-- enemigo tienen cuerpos de distinto alto y los dibujos llevan márgenes: la caja de golpes no servía). Un tipo puede
-- decir otra cosa con `faceBox = { dx, dy, w, h }` en su definición (fracciones de ese cuerpo, desde su centro;
-- `faceBox = false` = nunca).
-- Cuáles: las categorías de CATS, y de ellas la mayoría (SHARE), elegidas por su sitio en el nivel (siempre las mismas).
-- La pieza (assets/images/fx/mirror/censor.png, tools/art/fx/make_mirror_mind.py) es de 9 trozos de 2x2 px de arte: se
-- dibuja por casillas a ×SCALE, sin estirar el borde tramado (un solo tamaño de píxel). Desde 0.5.293 no es UN cuadro
-- sino una AMALGAMA de PIECES cuadros que cambian de sitio, tamaño y forma (cada uno a su ritmo, RATE).
local MirrorMarks = {}

MirrorMarks.SCALE = 4
MirrorMarks.SHARE = 0.8
MirrorMarks.PIECES = { 3, 6 }   -- cuadros de la amalgama de cada cara (de … a …)
MirrorMarks.RATE   = { 3, 9 }   -- cambios por segundo de cada cuadro (de … a …)
local CATS = { Enemigos = true, Jefes = true, Objetos = true, Trampas = true, Flappy = true }
local DEFAULT = { 0.08, -0.20, 0.80, 0.52 }

local SHEET = 15                -- (censor_sizes.png: la pieza ya montada en cada tamaño, de 2x2 a 15x15 casillas)
local img, quads, sizes, sizeQ
local function load()
    if img ~= nil then return img end
    local ok, i = pcall(love.graphics.newImage, 'assets/images/fx/mirror/censor.png')
    img = ok and i or false
    if img then
        img:setFilter('nearest', 'nearest')
        quads = {}
        for r = 0, 2 do for c = 0, 2 do quads[r * 3 + c + 1] = love.graphics.newQuad(c * 2, r * 2, 2, 2, 6, 6) end end
        local ok2, s = pcall(love.graphics.newImage, 'assets/images/fx/mirror/censor_sizes.png')
        if ok2 then s:setFilter('nearest', 'nearest'); sizes, sizeQ = s, {} end
    end
    return img
end

-- ¿lleva cuadro? (estable: por su sitio de colocación)
local function wants(g)
    local def = g.def
    if not def or def.faceBox == false or not CATS[def.category] then return false end
    if def.alwaysMark then return true end                         -- (el Reflejo, el jefe de la mente: siempre)
    if g._mmWants == nil then
        local h = ((g.col or 0) * 73856093 + (g.row or 0) * 19349663 + #(def.name or '')) % 1000
        g._mmWants = h / 1000 < MirrorMarks.SHARE
    end
    return g._mmWants
end
MirrorMarks.wants = wants

-- EL CUERPO VISIBLE de un tipo: { x0, y0, x1, y1 } en px desde su centro (g.x, g.y), mirando a la derecha. Se mide
-- dibujándolo una vez en un lienzo pequeño (como mucho PROBE px) y leyendo los píxeles opacos; se guarda por tipo.
-- Si aún no dibuja nada (naciendo, en reserva), se usa su caja de golpes y se vuelve a intentar (hasta 6 veces).
local PROBE = 96
local bodies, tries = {}, {}
local probeCanvas
local function measure(g)
    local key = g.typeName or (g.def and g.def.name) or '?'
    local b = bodies[key]
    if b then return b end
    if (tries[key] or 0) >= 6 or not g.render then return nil end
    tries[key] = (tries[key] or 0) + 1
    local w0, h0 = (g.sprW or g.outerW or 32) * 1.6, (g.sprH or g.outerH or 32) * 1.6
    local k = math.min(1, PROBE / math.max(w0, h0))
    local cw, ch = math.max(8, math.ceil(w0 * k)), math.max(8, math.ceil(h0 * k))
    if not probeCanvas or probeCanvas:getWidth() < cw or probeCanvas:getHeight() < ch then
        probeCanvas = love.graphics.newCanvas(math.max(cw, PROBE), math.max(ch, PROBE))
    end
    love.graphics.push('all')
    love.graphics.setCanvas(probeCanvas)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.origin()
    love.graphics.setShader()
    love.graphics.scale(k, k)
    -- (su centro en el centro del lienzo: la cámara tal que g.x - camX = w0 / 2)
    local ok = pcall(g.render, g, g.x - w0 / 2, g.y - h0 / 2)
    love.graphics.pop()
    if not ok then return nil end
    local data = probeCanvas:newImageData(nil, nil, 0, 0, cw, ch)
    local x0, y0, x1, y1 = cw, ch, -1, -1
    for y = 0, ch - 1 do
        for x = 0, cw - 1 do
            local _, _, _, a = data:getPixel(x, y)
            if a > 0.5 then
                if x < x0 then x0 = x end
                if x > x1 then x1 = x end
                if y < y0 then y0 = y end
                if y > y1 then y1 = y end
            end
        end
    end
    data:release()
    if x1 < 0 then return nil end
    -- a px del mundo desde el centro; mirando a la derecha
    local bx0, bx1 = (x0 / k) - w0 / 2, ((x1 + 1) / k) - w0 / 2
    if (g.facing or 1) < 0 then bx0, bx1 = -bx1, -bx0 end
    b = { bx0, (y0 / k) - h0 / 2, bx1, ((y1 + 1) / k) - h0 / 2 }
    bodies[key] = b
    return b
end

-- (al cargar el nivel — src/world/level/LevelWarm.lua —: medirlo la primera vez que se veía eran 50-80 M de instrucciones en un
--  fotograma. Si aún no dibuja nada, no gasta intentos)
function MirrorMarks.warm(g)
    if not wants(g) or not load() then return end
    local key = g.typeName or (g.def and g.def.name) or '?'
    local n = tries[key]
    if not measure(g) then tries[key] = n end
end

local function r01(h, k) return ((h / (k * 7919 + 1)) % 1000) / 1000 end   -- (azar de pantalla, estable por cuadro)

function MirrorMarks.face(g, camX, camY)
    if not wants(g) or not load() then return end
    local b = measure(g)
    local bx, by, w0, h0
    if b then
        local k = g.drawScale or 1                                   -- (del tamaño equivocado: su cuerpo, a su escala)
        bx, by, w0, h0 = k * (b[1] + b[3]) / 2, k * (b[2] + b[4]) / 2, k * (b[3] - b[1]), k * (b[4] - b[2])
    else
        bx, by, w0, h0 = 0, 0, g.outerW or 0, g.outerH or 0
    end
    if w0 <= 0 or h0 <= 0 then return end
    local fb = g.def.faceBox or DEFAULT
    local facing = (g.facing or 1) < 0 and -1 or 1
    if g.odd == 'backwards' then facing = -facing end              -- (anda hacia atrás: se dibuja mirando al otro lado)
    if g.flipped then by = -by end                                 -- (boca abajo: la cara, abajo)
    local cx = g.x + facing * (bx + fb[1] * w0) - camX
    local cy = g.y + by + (g.flipped and -1 or 1) * fb[2] * h0 - camY
    MirrorMarks.cluster(cx, cy, w0 * fb[3], h0 * fb[4], (g.col or 0) * 7 + (g.row or 0) * 13)
end

-- UNA AMALGAMA de cuadros negros (el usuario, 2026-12-18: "varios juntos, que cambian de posición, tamaño y forma"),
-- centrada en (cx, cy) de la pantalla sobre una zona de fw x fh px: PIECES cuadros, cada uno cambia a su ritmo (reloj de
-- pantalla: no toca la partida); `seed` = cuál (estable). La usan las caras de las entidades y la película de la mente
-- (src/story/films/mind.lua). `S` = escala del píxel de arte (por defecto SCALE)
function MirrorMarks.cluster(cx, cy, fw, fh, seed, S)
    if not load() then return end
    S = S or MirrorMarks.SCALE
    local cell = 2 * S
    -- (cada cuadrito, un dibujo suelto de la misma imagen: LÖVE los junta en un lote, y con el atlas — src/fx/Atlas.lua —
    --  van en el mismo que todo lo demás; antes, un SpriteBatch por cara: una llamada de dibujo cada una)
    love.graphics.setColor(1, 1, 1, 1)
    local draw = love.graphics.draw
    local now = love.timer.getTime()
    local n = MirrorMarks.PIECES[1] + (seed % (MirrorMarks.PIECES[2] - MirrorMarks.PIECES[1] + 1))
    local maxW = math.max(2, math.floor(fw / cell + 0.5))
    local maxH = math.max(2, math.floor(fh / cell + 0.5))
    for i = 1, n do
        local rate = MirrorMarks.RATE[1] + ((seed + i * 5) % 7) / 6 * (MirrorMarks.RATE[2] - MirrorMarks.RATE[1])
        local tick = math.floor(now * rate + i * 0.37)
        local h1 = (tick * 2654435761 + i * 40503 + seed * 9973) % 4294967296
        -- (el primero, el más grande: tapa siempre el centro; los demás, más pequeños, alrededor)
        local big = i == 1
        local cw = math.max(2, math.floor((big and 0.6 or 0.25) * maxW + r01(h1, 1) * (big and 0.5 or 0.55) * maxW + 0.5))
        local ch = math.max(2, math.floor((big and 0.6 or 0.25) * maxH + r01(h1, 2) * (big and 0.5 or 0.55) * maxH + 0.5))
        local ox = big and (r01(h1, 3) - 0.5) * 0.3 * fw or (r01(h1, 3) - 0.5) * 1.25 * fw
        local oy = big and (r01(h1, 4) - 0.5) * 0.3 * fh or (r01(h1, 4) - 0.5) * 1.25 * fh
        local x0 = math.floor((cx + ox - cw * cell / 2) / S + 0.5) * S   -- (en la rejilla de píxel de arte)
        local y0 = math.floor((cy + oy - ch * cell / 2) / S + 0.5) * S
        -- (el cuadro entero en un solo dibujo, ya montado; los más grandes, a trozos)
        if sizes and cw <= SHEET and ch <= SHEET then
            local key = cw * 64 + ch
            local q = sizeQ[key]
            if not q then
                -- (en la hoja, la columna del ancho n empieza en 2 + 3 + … + n-1 casillas de 2 px; las filas, igual)
                q = love.graphics.newQuad(cw * (cw - 1) - 2, ch * (ch - 1) - 2, cw * 2, ch * 2, sizes:getDimensions())
                sizeQ[key] = q
            end
            draw(sizes, q, x0, y0, 0, S, S)
        else
        -- (el trozo del CENTRO es liso: todo el interior va en un solo dibujo estirado — mismos píxeles —; el borde
        --  tramado, casilla a casilla)
        if cw > 2 and ch > 2 then draw(img, quads[5], x0 + cell, y0 + cell, 0, S * (cw - 2), S * (ch - 2)) end
        for r = 0, ch - 1 do
            local qr = r == 0 and 0 or (r == ch - 1 and 2 or 1)
            local edge = qr ~= 1
            for c = 0, cw - 1 do
                local qc = c == 0 and 0 or (c == cw - 1 and 2 or 1)
                if edge or qc ~= 1 then draw(img, quads[qr * 3 + qc + 1], x0 + c * cell, y0 + r * cell, 0, S, S) end
            end
        end
        end
    end
end

-- EL RECUERDO EQUIVOCADO (`odd = 'wrongmem'`, src/world/systems/OddMinds.lua): a ratos (cada WRONG_EVERY s, durante
-- WRONG_FOR s) se dibuja como OTRO enemigo del nivel — un muñeco de otro tipo, creado una vez con su colocación, con
-- los pies donde los tiene él y mirando a donde mira —, con un chispazo de estática al cambiar. → true si lo dibujó
-- (entonces no se dibuja él). Solo dibujo; el muñeco no se mueve ni se actualiza.
MirrorMarks.WRONG_EVERY = { 1.6, 3.4 }    -- (2026-12-18: más a menudo)
MirrorMarks.WRONG_FOR   = 0.32
local Entities, EntityTypes
local function puppetFor(g, level)
    if g._mmPuppet ~= nil then return g._mmPuppet end
    g._mmPuppet = false
    if not level then return false end
    Entities = Entities or require 'src/world/entities/Entities'
    EntityTypes = EntityTypes or require 'src/world/entities/base/EntityTypes'
    local pool = {}
    for _, pl in ipairs(level.entities or {}) do
        local t = EntityTypes.get(pl.type)
        if t and pl.type ~= g.typeName and t.category == 'Enemigos' and not t.boss then pool[#pool + 1] = pl end
    end
    if #pool == 0 then return false end
    local pl = pool[((g.col or 0) * 31 + (g.row or 0) * 17) % #pool + 1]
    local props = {}
    for k, v in pairs(pl.props or {}) do if k ~= 'odd' and k ~= 'scale' then props[k] = v end end
    local ok, e = pcall(Entities.create, { type = pl.type, col = g.col or pl.col, row = g.row or pl.row, props = props })
    if ok and e then
        if e.wantsLevel then e.levelRef = level end
        g._mmPuppet = e
    end
    return g._mmPuppet
end

function MirrorMarks.wrong(g, camX, camY, level)
    if g.state == 'dead' or g.state == 'reserve' then return false end
    local now, seed = love.timer.getTime(), (g.col or 0) * 11 + (g.row or 0) * 3
    local ev = MirrorMarks.WRONG_EVERY
    local period = ev[1] + (seed % 10) / 9 * (ev[2] - ev[1])
    local ph = MirrorMarks.WRONG_FORCE and MirrorMarks.WRONG_FOR / 2 or (now + seed * 0.71) % period   -- (FORCE: arneses)
    if ph > MirrorMarks.WRONG_FOR then return false end
    local p = puppetFor(g, level)
    if not p then return false end
    p.x = g.x
    p.y = g.y + (g.outerH or 0) / 2 - (p.outerH or 0) / 2           -- (los pies donde los tiene él)
    p.facing, p.flipped, p.onGround = g.facing, g.flipped, g.onGround
    local ok = pcall(p.render, p, camX, camY)
    love.graphics.setShader(); love.graphics.setColor(1, 1, 1, 1)
    if not ok then g._mmPuppet = false; return false end
    -- (el chispazo: al entrar y al salir)
    if ph < 0.07 or ph > MirrorMarks.WRONG_FOR - 0.07 then g._mmFlash = true end
    return true
end

-- LO RARO, a la vista (src/world/systems/OddMinds.lua): el DISCO RAYADO, al saltar atrás, un instante de estática
-- encima (la rotura pequeña, del tamaño de su cuerpo); NO LO MIRES, congelado, la estática apenas parpadea encima
local tear
function MirrorMarks.odd(g, camX, camY)
    local a = (g.mmSkipT or g._mmFlash) and 0.9 or (g.mmFrozen and 0.18 or nil)
    g._mmFlash = nil
    if not a then return end
    if tear == nil then
        local ok, s = pcall(require('src/fx/SpriteStrip').load, 'assets/images/fx/mirror/tear_small-Sheet.png', 16)
        tear = ok and s or false
    end
    if not tear then return end
    local w, h = g.outerW or 32, g.outerH or 32
    local f = math.floor(love.timer.getTime() * 14) % tear.count + 1
    local img = tear.images and tear.images[f] or tear.image
    love.graphics.setColor(1, 1, 1, a)
    love.graphics.draw(img, tear.quads[f], math.floor(g.x - camX - w / 2), math.floor(g.y - camY - h / 2), 0, w / tear.w, h / tear.h)
    love.graphics.setColor(1, 1, 1, 1)
end

return MirrorMarks
