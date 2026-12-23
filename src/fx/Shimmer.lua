-- src/fx/Shimmer.lua
-- EL TEMBLOR DE LO QUE NO ESTÁ (docs/design/flappy-zone-3-desert.md): los espejismos (traps/mirage.lua), las copias del Sopladunas
-- (bosses/sandblaster.lua) y sus bombas falsas (traps/glowbomb.lua) se dibujan a tiras de 2 px de arte, cada una corrida un píxel
-- de arte a un lado u otro, como el aire caliente. Una sola regla en todo el Desierto: lo que tiembla no está. Solo dibujo.
local Shimmer = {}

-- Las tiras de un cuadro (x, 0, w, h) de una imagen, de arriba abajo
function Shimmer.rows(img, x, w, h)
    local out = {}
    for r = 0, math.ceil(h / 2) - 1 do out[r + 1] = love.graphics.newQuad(x, r * 2, w, math.min(2, h - r * 2), img:getDimensions()) end
    return out
end

-- Lo que se corre (px) la tira que está a la altura `y`, a escala `s`
function Shimmer.dx(y, t, s) return s * math.floor(math.sin(t * 5 + y * 0.035) * 0.9 + 0.5) end

-- Dibuja el cuadro con su esquina en (x, y); flipY = cabeza abajo; mirror = en espejo (x sigue siendo su esquina izquierda)
function Shimmer.draw(img, rows, x, y, t, s, flipY, mirror)
    local step = 2 * s
    local w = 0
    if mirror then local _, _, qw = rows[1]:getViewport(); w = qw * s end
    for r = 0, #rows - 1 do
        local dx = Shimmer.dx(y + r * step, t, s)
        love.graphics.draw(img, rows[r + 1], x + dx + w, flipY and y + (#rows - r) * step or y + r * step, 0, mirror and -s or s, flipY and -s or s)
    end
end

return Shimmer
