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
-- dibuja por casillas a ×SCALE, sin estirar el borde tramado (un solo tamaño de píxel); tiembla 1 px de arte a ratos.
local MirrorMarks = {}

MirrorMarks.SCALE = 4
MirrorMarks.SHARE = 0.8
local CATS = { Enemigos = true, Jefes = true, Objetos = true, Trampas = true, Flappy = true }
local DEFAULT = { 0.08, -0.20, 0.80, 0.52 }

local img, quads, batch
local function load()
    if img ~= nil then return img end
    local ok, i = pcall(love.graphics.newImage, 'assets/images/fx/mirror/censor.png')
    img = ok and i or false
    if img then
        img:setFilter('nearest', 'nearest')
        quads = {}
        for r = 0, 2 do for c = 0, 2 do quads[r * 3 + c + 1] = love.graphics.newQuad(c * 2, r * 2, 2, 2, 6, 6) end end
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
    local S = MirrorMarks.SCALE
    local cell = 2 * S                                             -- un trozo de la pieza, en px de pantalla
    local cw = math.max(3, math.floor(w0 * fb[3] / cell + 0.5))    -- (al menos un trozo de cada: esquina, borde, centro)
    local ch = math.max(3, math.floor(h0 * fb[4] / cell + 0.5))
    local facing = (g.facing or 1) < 0 and -1 or 1
    if g.flipped then by = -by end                                 -- (boca abajo: la cara, abajo)
    local cx = g.x + facing * (bx + fb[1] * w0) - camX
    local cy = g.y + by + (g.flipped and -1 or 1) * fb[2] * h0 - camY
    -- tiembla un píxel de arte a ratos (reloj de pantalla: no toca la partida)
    local t = math.floor(love.timer.getTime() * 8) + (g.col or 0) * 7
    local jx = (t % 5 == 0) and S or ((t % 7 == 0) and -S or 0)
    local x0 = math.floor(cx - cw * cell / 2 + 0.5) + jx
    local y0 = math.floor(cy - ch * cell / 2 + 0.5)
    -- (un lote por cuadro: una sola llamada de dibujo, y el lote se reutiliza — sin basura —)
    batch = batch or love.graphics.newSpriteBatch(img, 256, 'stream')
    batch:clear()
    for r = 0, ch - 1 do
        local qr = r == 0 and 0 or (r == ch - 1 and 2 or 1)
        for c = 0, cw - 1 do
            local qc = c == 0 and 0 or (c == cw - 1 and 2 or 1)
            batch:add(quads[qr * 3 + qc + 1], x0 + c * cell, y0 + r * cell, 0, S, S)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(batch)
end

-- LO RARO, a la vista (src/world/systems/OddMinds.lua): el DISCO RAYADO, al saltar atrás, un instante de estática
-- encima (la rotura pequeña, del tamaño de su cuerpo); NO LO MIRES, congelado, la estática apenas parpadea encima
local tear
function MirrorMarks.odd(g, camX, camY)
    local a = g.mmSkipT and 0.9 or (g.mmFrozen and 0.18 or nil)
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
