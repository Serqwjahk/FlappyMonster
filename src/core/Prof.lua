-- src/core/Prof.lua
-- EL DESGLOSE del medidor de rendimiento (src/ui/PerfOverlay.lua): cuántos ms se va cada parte del fotograma — la
-- simulación (jugador, nivel, entidades, choques) y el dibujo (cielo, fondo, bloques, entidades, decoraciones, agua,
-- HUD) —, para ver EN LA CONSOLA a dónde se va el tiempo (docs/testing/performance.md § Breakdown). Sin dependencias:
-- lo usa también la simulación compartida; apagado (Prof.on = false, siempre en el servidor) no hace nada más que
-- mirar esa bandera.
--   Prof.start('bloques') … Prof.stop('bloques')   secciones que no se solapan (si se anidan, la de fuera incluye la de dentro)
--   Prof.take() → { nombre = ms acumulados, … } y pone a cero (lo lee el medidor cada medio segundo)
local Prof = { on = false }

local acc, t0 = {}, {}
local clock = love and love.timer and love.timer.getTime or os.clock

function Prof.start(name)
    if Prof.on then t0[name] = clock() end
end

function Prof.stop(name)
    if not Prof.on then return end
    local s = t0[name]
    if s then acc[name] = (acc[name] or 0) + (clock() - s) * 1000; t0[name] = nil end
end

local out = {}
function Prof.take()
    for k in pairs(out) do out[k] = nil end
    for k, v in pairs(acc) do out[k] = v; acc[k] = 0 end
    return out
end

return Prof
