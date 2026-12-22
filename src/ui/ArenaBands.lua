-- src/ui/ArenaBands.lua
-- BANDAS DE ARENA (0.5.352; el usuario: «si se llegara a ver fuera de la área de pelea, el juego puede poner las
-- propias bandas negras a propósito para tapar lo que sobre, con una suave animación»). Con la vista PANORÁMICA de un
-- jugador (src/ui/View.lua: el ancho lógico sigue a la pantalla) una zona de jefe más estrecha que la pantalla dejaría
-- ver fuera de la arena: dos bandas negras entran desde los lados y tapan lo que una vista de 1280 no enseñaba (la zona
-- o, si es más estrecha que 1280, la franja de 1280 centrada en ella: lo de siempre). Al salir, se van. También tapan,
-- al momento, lo que queda fuera del nivel si el nivel es más estrecho que la pantalla.
-- Solo dibujo: la cámara y la zona son las de siempre (BossZones.cameraZone). En línea la vista va fija a 1280×720 y
-- las bandas nunca hacen falta.
--   ArenaBands.update(holder, level, x, y, dt)   cada fotograma (holder = el estado: guarda la animación)
--   ArenaBands.draw(holder, level, camX, camY)    en coordenadas de pantalla del mundo (dentro del zoom)
--   ArenaBands.window(level, z)                   x0, x1 del mundo que se puede ver en la zona z (lo usan las pruebas)
local ArenaBands = {}

ArenaBands.TIME = 0.45          -- s que tardan en entrar / salir
ArenaBands.BASE_W = 1280        -- lo que se veía antes de la panorámica (lo que se sigue enseñando, como mínimo)

function ArenaBands.window(level, z)
    local cx = (z.x0 + z.x1) / 2
    local half = math.max(z.x1 - z.x0, ArenaBands.BASE_W) / 2
    return cx - half, cx + half
end

function ArenaBands.update(holder, level, x, y, dt)
    local BZ = require 'src/world/systems/BossZones'
    local z = x and BZ.cameraZone(level, x, y)
    -- (solo si la zona no llena la pantalla: con una zona ancha la cámara ya no sale de ella)
    if z and (z.x1 - z.x0) >= WINDOW_W then z = nil end
    if z then holder._bandZone = z end
    local k = holder._bandK or 0
    k = z and math.min(1, k + dt / ArenaBands.TIME) or math.max(0, k - dt / ArenaBands.TIME)
    holder._bandK = k
    if k <= 0 then holder._bandZone = nil end
end

local function ease(k) return k * k * (3 - 2 * k) end

function ArenaBands.draw(holder, level, camX, camY)
    local W, H = WINDOW_W, WINDOW_H
    local l, r = 0, 0                                           -- (ancho de cada banda, px de pantalla)
    -- (fuera del nivel, si es más estrecho que la pantalla: al momento)
    if level.widthPx and level.widthPx < W then
        l = math.max(0, -camX); r = math.max(0, camX + W - level.widthPx)
    end
    local z, k = holder._bandZone, holder._bandK or 0
    if z and k > 0 then
        local x0, x1 = ArenaBands.window(level, z)
        local e = ease(k)
        l = math.max(l, math.floor((x0 - camX) * e + 0.5))
        r = math.max(r, math.floor((camX + W - x1) * e + 0.5))
    end
    if l <= 0 and r <= 0 then return end
    love.graphics.setColor(0, 0, 0, 1)
    if l > 0 then love.graphics.rectangle('fill', -W, -H, W + l, H * 3) end          -- (de sobra: el zoom y el temblor)
    if r > 0 then love.graphics.rectangle('fill', W - r, -H, W * 2, H * 3) end
    love.graphics.setColor(1, 1, 1, 1)
end

return ArenaBands
