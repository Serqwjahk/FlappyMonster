-- src/fx/WaterSurface.lua
-- Superficie del agua con olas (pixel art, columnas de 4 px). Lo usan el agua
-- normal (Level:renderWaterEffect) y las inundaciones (world/Floods.lua).
--
-- El tinte de la franja de la superficie se dibuja por columnas cuya parte de
-- arriba SIGUE a la ola: así no queda ningún borde recto de agua "seca"
-- detrás de la ola (antes el tinte era un rectángulo plano y asomaba donde la
-- ola bajaba). La ola depende de la X del mundo: celdas vecinas empalman.

local WaterSurface = {}

WaterSurface.STEP   = 4        -- px por columna
WaterSurface.MARGIN = 4        -- px bajo la superficie sin distorsión (la ola la tapa)

-- Desplazamiento vertical de la ola en la X del mundo `wx`
function WaterSurface.offset(wx, t, amp)
    return math.floor(math.sin(wx * 0.045 + t * 2.2) * amp + math.sin(wx * 0.11 - t * 1.3))
end

-- Franja de superficie entre wx0 y wx1 (mundo): tinte desde la ola hasta
-- `bottomY` y, encima, la línea clara de la ola.
--   surfY, bottomY en px de mundo; tint = color del material
local RUN = {}            -- (los tramos de la franja que se dibuja: x, ancho, y; reutilizada)
function WaterSurface.draw(wx0, wx1, surfY, bottomY, camX, camY, tint, amp, t)
    local S = WaterSurface.STEP
    local sy = math.floor(surfY - camY)
    local by = math.floor(bottomY - camY)
    -- (las columnas seguidas a la misma altura, un solo rectángulo; y los tres colores en tres pasadas: las columnas no
    --  se pisan, así que sale lo mismo con la mitad de dibujos y tres cambios de color en vez de tres por columna)
    local n, runX, runO = 0, nil, nil
    for wx = wx0, wx1 - S, S do
        local o = WaterSurface.offset(wx, t, amp)
        if o ~= runO then
            local px = math.floor(wx - camX)
            if runO then RUN[n + 1], RUN[n + 2], RUN[n + 3] = runX, px - runX, sy + runO; n = n + 3 end
            runX, runO = px, o
        end
    end
    if not runO then return end
    RUN[n + 1], RUN[n + 2], RUN[n + 3] = runX, math.floor(wx0 - camX) + math.floor((wx1 - wx0) / S) * S - runX, sy + runO
    n = n + 3
    local g = love.graphics
    g.setColor(tint)
    for i = 1, n, 3 do
        if by > RUN[i + 2] then g.rectangle('fill', RUN[i], RUN[i + 2], RUN[i + 1], by - RUN[i + 2]) end
    end
    g.setColor(0.55, 0.8, 1, 0.55)
    for i = 1, n, 3 do g.rectangle('fill', RUN[i], RUN[i + 2], RUN[i + 1], 4) end
    g.setColor(0.85, 0.95, 1, 0.7)
    for i = 1, n, 3 do g.rectangle('fill', RUN[i], RUN[i + 2], RUN[i + 1], 2) end
end

return WaterSurface
