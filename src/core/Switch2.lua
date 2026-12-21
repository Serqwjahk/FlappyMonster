-- src/core/Switch2.lua
-- Lo propio de la SWITCH 2 (kaiHEN): el módulo nativo 'switch2' que añade nuestro love.elf (resources/switch2/,
-- parche love-switch2.patch). En PC, Switch 1 y Android no existe y todo esto no hace nada.
--   el modo boost de CPU (FastLoad: CPU 1100 → 1523 MHz, pero la GPU 561 → 306 MHz): Configuración → Juego, para
--   comparar en la consola con el medidor de rendimiento cuál va mejor; los relojes (MHz) para ese medidor.
-- Ver docs/architecture/switch2.md.
local Switch2 = {}

local ok, native = pcall(require, 'switch2')
if not ok or type(native) ~= 'table' then native = nil end

function Switch2.available() return native ~= nil end

-- Pone el boost como diga la opción (sin llamar a la consola si ya está así)
function Switch2.setBoost(on)
    if not native then return end
    on = on == true
    if native.getCpuBoost() ~= on then native.setCpuBoost(on) end
end

-- MHz de CPU, GPU y RAM, y si el boost está puesto (nil fuera de la Switch 2 o si no se pudo leer)
function Switch2.clocks()
    if not native then return nil end
    local cpu, gpu, ram = native.getClocks()
    if not cpu then return nil end
    return cpu, gpu, ram, native.getCpuBoost()
end

return Switch2
