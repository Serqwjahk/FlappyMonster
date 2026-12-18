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
-- Sin shaders (alguna plataforma, o no compila): el nivel se ve normal (MirrorMind.apply devuelve el lienzo tal cual).
--   MirrorMind.active(level)       ¿lleva el efecto?
--   MirrorMind.apply(canvas)       → un lienzo con la escena pasada por el efecto (o el mismo si no hay shader)
local Shaders = require 'src/fx/Shaders'

local MirrorMind = {}

MirrorMind.COLOR = 0.24          -- lo que queda del color (0 = gris; el usuario: que se distinga ligeramente)
MirrorMind.PALE  = 0.30          -- cuánto se aclara y aplana hacia el gris claro
MirrorMind.WAVE  = 1.0           -- la onda (px de pantalla, aprox. ×2)
MirrorMind.CA    = 1.5           -- la aberración cromática (px de pantalla)
MirrorMind.VIGN  = 0.45          -- lo que oscurece la viñeta en las esquinas

Shaders.define('mirror_mind', [[
    uniform float time;
    uniform vec2  size;
    uniform float colorK;
    uniform float pale;
    uniform float wave;
    uniform float ca;
    uniform float vign;
    uniform vec3  glitch;          // (centro de la banda 0-1, media altura 0-1, desplazamiento en px)
    vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
        vec2 p = uv;
        float px = 1.0 / size.x;
        p.x += (sin(uv.y * 17.0 + time * 0.9) * 1.1 + sin(uv.y * 3.3 - time * 0.43) * 0.9) * wave * px;
        p.y += sin(uv.x * 9.0 + time * 0.71) * 0.8 * wave / size.y;
        if (abs(uv.y - glitch.x) < glitch.y) p.x += glitch.z * px;
        float o = ca * px;
        vec3 col = vec3(Texel(t, p + vec2(o, 0.0)).r, Texel(t, p).g, Texel(t, p - vec2(o, 0.0)).b);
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

local canvas
local SIZE, GLITCH = { 0, 0 }, { 0, 0, 0 }                     -- (reutilizadas: sin basura por fotograma)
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

function MirrorMind.apply(src)
    local sh = Shaders.get('mirror_mind')
    if not sh then return src end
    local w, h = src:getDimensions()
    if not canvas or canvas:getWidth() ~= w or canvas:getHeight() ~= h then canvas = love.graphics.newCanvas(w, h) end
    local now = love.timer.getTime()
    updateGlitch(now)
    local soft = require('src/core/Settings').flashes == false and 0.5 or 1.0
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
