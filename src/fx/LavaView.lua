-- src/fx/LavaView.lua
-- BAJO LA LAVA (el usuario, 0.5.315): la pantalla del jugador LOCAL ondula por el calor y se tiñe de naranja, con una
-- viñeta fuerte. SOLO dibujo: lo mira de su posición (nada viaja). Se aplica al lienzo de la escena ya terminada
-- (src/world/level/SceneLayers.lua); el HUD queda limpio.
--   LavaView.track(level, pa, others)  cada fotograma, antes de la escena: pa = el jugador local (nil = espectador);
--                                      others = los demás (online), solo para LavaFx.cover
--   LavaView.apply(canvas, level)      → el lienzo con el efecto (o el mismo, si no hay)
-- Fuerza: la cabeza dentro = 1; solo el cuerpo = WADE; con RESISTENCIA AL FUEGO (pa:fireResist()) × RESIST.
local Shaders = require 'src/fx/Shaders'

local LavaView = { WADE = 0.4, RESIST = 0.35, IN = 7, OUT = 4 }

Shaders.define('lava_view', [[
    extern float time;
    extern vec2 size;
    extern float k;
    extern float heat;
    vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
        // (en bloques de 4 px, como el arte del juego; el calor sube)
        vec2 p = floor(uv * size / 4.0) * 4.0;
        float dx = sin(p.y * 0.045 + time * 5.0) * 5.0 + sin(p.y * 0.13 + time * 8.0 + p.x * 0.01) * 3.0;
        float dy = cos(p.x * 0.030 + time * 3.0) * 4.0;
        vec2 q = clamp(uv + floor(vec2(dx, dy) * heat * k + 0.5) / size, 0.0, 1.0);
        vec3 s = Texel(t, q).rgb;
        float light = dot(s, vec3(0.3, 0.59, 0.11));
        // (todo, hacia el naranja: lo oscuro a rojo, lo claro a amarillo)
        vec3 hot = mix(vec3(0.45, 0.07, 0.02), vec3(1.0, 0.72, 0.25), light);
        s = mix(s, hot, 0.5 * k);
        vec2 d = (floor(uv * size / 8.0) * 8.0 / size - 0.5) * 2.0;
        float v = smoothstep(0.35, 1.45, length(d) + 0.06 * sin(time * 2.5));
        s = mix(s, vec3(0.85, 0.24, 0.03), v * 0.95 * k);
        return vec4(s, 1.0) * c;
    }
]])

local function inLava(level, x, y)
    local t = level:getDefAt(x, y)
    return t.lava == true
end

-- Cuánto quiere verse para este jugador (0-1)
function LavaView.want(level, pa)
    if not pa or pa.alive == false then return 0 end
    local hx, hy = pa:getHeadPoint()
    local k = inLava(level, hx, hy) and 1 or (pa.liquid and pa.liquid.viscous) and LavaView.WADE or 0
    if k > 0 and pa.fireResist and pa:fireResist() then k = k * LavaView.RESIST end
    return k
end

function LavaView.track(level, pa, others)
    local want, k = LavaView.want(level, pa), level._lavaK or 0
    local dt = math.min(0.05, love.timer.getDelta())
    k = k + (want - k) * math.min(1, (want > k and LavaView.IN or LavaView.OUT) * dt)
    if want == 0 and k < 0.01 then k = 0 end
    level._lavaK = k
    level._lavaWho, level._lavaOthers = pa, others
end

local canvas
local SIZE = { 1, 1 }
function LavaView.apply(src, level)
    local k = level._lavaK or 0
    if k <= 0 then return src end
    local w, h = src:getDimensions()
    if not canvas or canvas:getWidth() ~= w or canvas:getHeight() ~= h then canvas = love.graphics.newCanvas(w, h) end
    local sh = Shaders.get('lava_view')
    local prev = love.graphics.getCanvas()
    love.graphics.push('all')
    love.graphics.origin()
    love.graphics.setScissor()
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0, 0, 0, 1)
    if sh then
        sh:send('time', love.timer.getTime() % 1000)
        SIZE[1], SIZE[2] = w, h
        sh:send('size', SIZE)
        sh:send('k', k)
        sh:send('heat', require('src/core/Settings').flashes == false and 0.4 or 1)     -- (sin destellos: ondula menos)
        love.graphics.setShader(sh)
    end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setBlendMode('replace', 'premultiplied')
    love.graphics.draw(src, 0, 0)
    love.graphics.setShader()
    love.graphics.setBlendMode('alpha')
    if not sh then                                                -- (sin shaders: al menos el velo)
        love.graphics.setColor(0.9, 0.3, 0.05, 0.5 * k)
        love.graphics.rectangle('fill', 0, 0, w, h)
    end
    love.graphics.pop()
    love.graphics.setCanvas(prev)
    return canvas
end

return LavaView
