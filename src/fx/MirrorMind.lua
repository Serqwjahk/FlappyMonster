-- src/fx/MirrorMind.lua
-- "DENTRO DE LA MENTE DEL ESPEJO" (docs/design/mente-del-espejo.md): el EFECTO DE PANTALLA de un nivel con `mirror`
-- (clave del JSON): la realidad como la ve el Espejo. Solo dibujo (regla de oro 1): la escena ya terminada pasa por un
-- shader antes de ir a la pantalla (src/world/level/SceneLayers.lua); el HUD queda limpio.
--   · PÁLIDO Y GRIS: casi todo en escala de grises, con los colores aún distinguibles (el usuario: "principalmente
--     pálido y en escala de grises pero que los colores se puedan distinguir ligeramente"): COLOR de color y el
--     contraste bajado hacia un gris claro (PALE)
--   · una DISTORSIÓN suave y constante (dos ondas lentas) y una ABERRACIÓN CROMÁTICA horizontal de ~1,5 px
--   · de vez en cuando, una BANDA de filas desplazada unos fotogramas (el fallo de la imagen); con el ajuste de
--     DESTELLOS apagado (AYUDAS: Settings.flashes) no hay bandas y la onda es la mitad
--   · una VIÑETA que oscurece los bordes suavemente (la propuso el usuario)
--   (0.5.293, el usuario: "más distorsión, más estática y más grande, y algún otro efecto de distorsión en el nivel")
--   · UNA FILA DE CASILLAS SE DESLIZA: a ratos, la banda de una fila del nivel (nunca la del jugador) se corre de lado
--     y vuelve (ROW_*)
--   · VISIÓN DOBLE: a ratos, una copia tenue de la escena, corrida, que aparece y se va (GHOST_*)
--   · LA IMAGEN SE CONGELA: a ratos, un instante, la pantalla se queda en un fotograma y luego salta al de ahora
--     (FREEZE_*; la partida sigue)
--   · RÁFAGAS DE ESTÁTICA: trozos grandes de estática con bordes rasgados (las roturas, a ×6-×12) aquí y allá (BURST_*)
--   Con DESTELLOS apagado: sin congelados ni ráfagas, y la fila y la visión doble a la mitad.
-- Sin shaders (alguna plataforma, o no compila): el nivel se ve normal (MirrorMind.apply devuelve el lienzo tal cual).
--   MirrorMind.active(level)       ¿lleva el efecto?
--   MirrorMind.apply(canvas[, level, camX, camY])  → un lienzo con la escena pasada por el efecto (o el mismo si no hay
--                                                    shader); con el nivel, también la fila que se desliza
local Shaders = require 'src/fx/Shaders'

local MirrorMind = {}

MirrorMind.COLOR = 0.24          -- lo que queda del color (0 = gris; el usuario: que se distinga ligeramente)
MirrorMind.PALE  = 0.30          -- cuánto se aclara y aplana hacia el gris claro
MirrorMind.WAVE  = 1.0           -- la onda (px de pantalla, aprox. ×2)
MirrorMind.CA    = 1.5           -- la aberración cromática (px de pantalla)
MirrorMind.VIGN  = 0.45          -- lo que oscurece la viñeta en las esquinas
MirrorMind.ROW_EVERY    = { 2.5, 6.0 }    -- s entre filas que se deslizan (de … a …)
MirrorMind.ROW_FOR      = { 0.35, 0.7 }   -- lo que dura (va y vuelve)
MirrorMind.ROW_SHIFT    = { 14, 44 }      -- px de pantalla
MirrorMind.GHOST_EVERY  = { 6.0, 13.0 }   -- s entre visiones dobles
MirrorMind.GHOST_FOR    = { 1.2, 2.2 }
MirrorMind.GHOST_A      = 0.32            -- lo que se ve la copia, en lo más alto
MirrorMind.GHOST_OFF    = { 6, 16 }       -- px de pantalla
MirrorMind.FREEZE_EVERY = { 5.0, 12.0 }   -- s entre congelados
MirrorMind.FREEZE_FOR   = { 0.07, 0.16 }
MirrorMind.BURST_EVERY  = { 1.0, 3.0 }    -- s entre ráfagas de estática
MirrorMind.BURST_FOR    = { 0.10, 0.38 }
MirrorMind.BURST_N      = { 1, 3 }        -- roturas por ráfaga
MirrorMind.BURST_SCALE  = { 5, 10 }       -- su escala (las decoraciones van a ×4)

Shaders.define('mirror_mind', [[
    uniform float time;
    uniform vec2  size;
    uniform float colorK;
    uniform float pale;
    uniform float wave;
    uniform float ca;
    uniform float vign;
    uniform vec3  glitch;          // (centro de la banda 0-1, media altura 0-1, desplazamiento en px)
    uniform vec3  rowband;         // (la fila que se desliza: arriba 0-1, abajo 0-1, desplazamiento en px)
    uniform vec3  ghost;           // (visión doble: alfa, desplazamiento x e y en px)
    vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
        vec2 p = uv;
        float px = 1.0 / size.x;
        p.x += (sin(uv.y * 17.0 + time * 0.9) * 1.1 + sin(uv.y * 3.3 - time * 0.43) * 0.9) * wave * px;
        p.y += sin(uv.x * 9.0 + time * 0.71) * 0.8 * wave / size.y;
        if (abs(uv.y - glitch.x) < glitch.y) p.x += glitch.z * px;
        if (uv.y >= rowband.x && uv.y < rowband.y) p.x += rowband.z * px;
        float o = ca * px;
        vec3 col = vec3(Texel(t, p + vec2(o, 0.0)).r, Texel(t, p).g, Texel(t, p - vec2(o, 0.0)).b);
        if (ghost.x > 0.0) col = mix(col, Texel(t, p + vec2(ghost.y * px, ghost.z / size.y)).rgb, ghost.x);
        float lum = dot(col, vec3(0.299, 0.587, 0.114));
        col = mix(vec3(lum), col, colorK);
        col = col * (1.0 - pale) + vec3(0.80, 0.79, 0.78) * pale * 0.80;
        vec2 d = uv - 0.5;
        d.x *= size.x / size.y;
        float v = smoothstep(0.42, 1.02, length(d));
        col *= 1.0 - vign * v;
        return vec4(col, 1.0) * c;
    }
]])

local canvas, held
local SIZE, GLITCH, ROWB, GHOST = { 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }   -- (reutilizadas: sin basura)
local rnd = function(r) return r[1] + love.math.random() * (r[2] - r[1]) end
local sgn = function() return love.math.random() < 0.5 and -1 or 1 end
-- (los relojes de cada efecto: cuándo empieza el siguiente, cuándo acaba el de ahora y sus datos)
local row   = { next = 3.0, t0 = 0, t1 = 0, r = 0, shift = 0 }
local ghostS = { next = 7.0, t0 = 0, t1 = 0, dx = 0, dy = 0 }
local freeze = { next = 6.0, t1 = 0, on = false }
local burst = { next = 1.5, t1 = 0, n = 0, items = {} }
for i = 1, 3 do burst.items[i] = { k = 'wide', x = 0, y = 0, s = 6, f = 0 } end
local glitchT, glitchNext, gy, gh, gs = 0, 2.5, 0.5, 0, 0

function MirrorMind.active(level)
    return level and level.mirror == true
end

-- La banda del fallo: cada pocos segundos (al azar de la pantalla, no el de la partida), unos fotogramas
local function updateGlitch(now)
    local Settings = require 'src/core/Settings'
    if Settings.flashes == false then gh = 0; return end
    if now >= glitchNext then
        glitchT = now + 0.06 + love.math.random() * 0.12
        glitchNext = now + 2.5 + love.math.random() * 5.0
        gy, gh = love.math.random(), 0.01 + love.math.random() * 0.035
        gs = (love.math.random() < 0.5 and -1 or 1) * (6 + love.math.random() * 18)
    end
    if now > glitchT then gh = 0 end
end

-- LA FILA QUE SE DESLIZA: una fila de casillas visible (no la del jugador ni las de al lado), ida y vuelta (seno)
local function updateRow(now, level, camY, h, soft)
    ROWB[1], ROWB[2], ROWB[3] = 0, 0, 0
    if not level then return end
    if now >= row.next then
        local T = TILE_PX
        local r0, r1 = math.floor(camY / T), math.floor((camY + h) / T)
        local pa = level.players and level.players[1]
        local pr = pa and math.floor(pa.y / T) or -99
        local pick
        for _ = 1, 8 do
            local r = love.math.random(r0, r1)
            if math.abs(r - pr) > 1 then pick = r; break end
        end
        row.next = now + rnd(MirrorMind.ROW_EVERY)
        if pick then
            row.r, row.t0 = pick, now
            row.t1 = now + rnd(MirrorMind.ROW_FOR)
            row.shift = sgn() * rnd(MirrorMind.ROW_SHIFT)
        end
    end
    if now < row.t1 then
        local u = (now - row.t0) / (row.t1 - row.t0)
        local T = TILE_PX
        ROWB[1], ROWB[2] = (row.r * T - camY) / h, ((row.r + 1) * T - camY) / h
        ROWB[3] = math.floor(math.sin(u * math.pi) * row.shift * soft + 0.5)
    end
end

-- LA VISIÓN DOBLE: sube y baja (seno), con su desplazamiento
local function updateGhost(now, soft)
    if now >= ghostS.next then
        ghostS.t0, ghostS.t1 = now, now + rnd(MirrorMind.GHOST_FOR)
        ghostS.dx, ghostS.dy = sgn() * rnd(MirrorMind.GHOST_OFF), sgn() * rnd(MirrorMind.GHOST_OFF) * 0.4
        ghostS.next = ghostS.t1 + rnd(MirrorMind.GHOST_EVERY)
    end
    GHOST[1], GHOST[2], GHOST[3] = 0, ghostS.dx, ghostS.dy
    if now < ghostS.t1 then
        local u = (now - ghostS.t0) / (ghostS.t1 - ghostS.t0)
        GHOST[1] = math.sin(u * math.pi) * MirrorMind.GHOST_A * soft
    end
end

-- LAS RÁFAGAS DE ESTÁTICA: las roturas (assets/images/fx/mirror/tear_*-Sheet.png), grandes, encima de la escena
local tears = {}
local TEAR_W = { small = 16, wide = 48, tall = 12, big = 64 }
local TEAR_K = { 'small', 'wide', 'wide', 'tall', 'big' }
local function tearStrip(k)
    if tears[k] == nil then
        local ok, st = pcall(require('src/fx/SpriteStrip').load, 'assets/images/fx/mirror/tear_' .. k .. '-Sheet.png', TEAR_W[k])
        tears[k] = ok and st or false
    end
    return tears[k]
end
local function updateBurst(now, w, h)
    if now >= burst.next then
        burst.t1 = now + rnd(MirrorMind.BURST_FOR)
        burst.next = burst.t1 + rnd(MirrorMind.BURST_EVERY)
        burst.n = love.math.random(MirrorMind.BURST_N[1], MirrorMind.BURST_N[2])
        for i = 1, burst.n do
            local it = burst.items[i]
            it.k = TEAR_K[love.math.random(#TEAR_K)]
            it.s = love.math.random(MirrorMind.BURST_SCALE[1], MirrorMind.BURST_SCALE[2])
            if it.k == 'big' then it.s = math.max(4, it.s - 4) end     -- (la grande ya es grande: no tapa media pantalla)
            it.x, it.y = love.math.random(-60, w - 60), love.math.random(-40, h - 40)
            it.f = love.math.random(0, 5)
        end
    end
    if now >= burst.t1 then burst.n = 0 end
end
local function drawBurst(now)
    for i = 1, burst.n do
        local it = burst.items[i]
        local st = tearStrip(it.k)
        if st then
            local f = (it.f + math.floor(now * 14)) % st.count + 1
            local img = st.images and st.images[f] or st.image
            love.graphics.draw(img, st.quads[f], it.x, it.y, 0, it.s, it.s)
        end
    end
end

-- (los arneses: que empiece ya uno de los sucesos — 'row', 'ghost', 'burst', 'freeze' —; hud_layout espejo_rarezas)
function MirrorMind.trigger(kind)
    local e = ({ row = row, ghost = ghostS, burst = burst, freeze = freeze })[kind]
    if e then e.next = 0 end
end

function MirrorMind.apply(src, level, camX, camY)
    local sh = Shaders.get('mirror_mind')
    if not sh then return src end
    local w, h = src:getDimensions()
    if not canvas or canvas:getWidth() ~= w or canvas:getHeight() ~= h then
        canvas = love.graphics.newCanvas(w, h)
        held = love.graphics.newCanvas(w, h)
    end
    local now = love.timer.getTime()
    local Settings = require 'src/core/Settings'
    local calm = Settings.flashes == false
    local live = level ~= nil                    -- (sin nivel — fotos de los arneses —: solo el aspecto, sin sucesos)
    -- LA IMAGEN SE CONGELA: mientras dura, la pantalla es la que se guardó al empezar
    if live and not calm and now < freeze.t1 then return held end
    updateGlitch(now)
    local soft = calm and 0.5 or 1.0
    updateRow(now, level, camY or 0, h, soft)
    if live then updateGhost(now, soft) else GHOST[1] = 0 end
    if calm or not live then burst.n = 0 else updateBurst(now, w, h) end
    sh:send('time', now % 1000)
    SIZE[1], SIZE[2] = w, h
    sh:send('size', SIZE)
    sh:send('colorK', MirrorMind.COLOR)
    sh:send('pale', MirrorMind.PALE)
    sh:send('wave', MirrorMind.WAVE * soft)
    sh:send('ca', MirrorMind.CA)
    sh:send('vign', MirrorMind.VIGN)
    GLITCH[1], GLITCH[2], GLITCH[3] = gy, gh, gs
    sh:send('glitch', GLITCH)
    sh:send('rowband', ROWB)
    sh:send('ghost', GHOST)
    local prev = love.graphics.getCanvas()
    love.graphics.push('all')
    love.graphics.origin()
    love.graphics.setScissor()
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0, 0, 0, 1)
    love.graphics.setShader(sh)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setBlendMode('replace', 'premultiplied')
    love.graphics.draw(src, 0, 0)
    love.graphics.setShader()
    love.graphics.setBlendMode('alpha')
    drawBurst(now)
    -- (empieza un congelado: se guarda esta imagen, que es la que se verá mientras dure)
    if live and not calm and now >= freeze.next then
        freeze.t1 = now + rnd(MirrorMind.FREEZE_FOR)
        freeze.next = freeze.t1 + rnd(MirrorMind.FREEZE_EVERY)
        love.graphics.setCanvas(held)
        love.graphics.setBlendMode('replace', 'premultiplied')
        love.graphics.draw(canvas, 0, 0)
    end
    love.graphics.pop()
    love.graphics.setCanvas(prev)
    return canvas
end

-- EL CIELO EN ESTÁTICA (el fundido entre trozos, Scenes.follow → level.staticFade): estática pura encima del cielo,
-- con alfa `level.staticFade`; la imagen (tools/art/fx/make_mirror_mind.py) se estira a la pantalla, píxeles duros
local skyStrip
function MirrorMind.skyStatic(level) MirrorMind.screenStatic(level.staticFade or 0) end
-- ESTÁTICA a toda la pantalla con alfa `a` (el cielo entre trozos; la intro del nivel, src/states/adventure/MirrorIntro)
function MirrorMind.screenStatic(a)
    if (a or 0) <= 0 then return end
    if skyStrip == nil then
        local ok, s = pcall(require('src/fx/SpriteStrip').load, 'assets/images/fx/mirror/static_screen-Sheet.png', 80)
        skyStrip = ok and s or false
    end
    if not skyStrip then return end
    local f = math.floor(love.timer.getTime() * 15) % skyStrip.count + 1
    local img = skyStrip.images and skyStrip.images[f] or skyStrip.image
    love.graphics.setColor(1, 1, 1, a)
    love.graphics.draw(img, skyStrip.quads[f], 0, 0, 0, WINDOW_W / skyStrip.w, WINDOW_H / skyStrip.h)
    love.graphics.setColor(1, 1, 1, 1)
end

return MirrorMind
