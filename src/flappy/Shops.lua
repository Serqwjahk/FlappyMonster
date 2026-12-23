-- src/flappy/Shops.lua
-- Las TIENDAS de los mapas de zona de la campaña Flappy (docs/design/powerups.md § Shops on the world maps), como datos:
-- lo que vende la tienda de cada zona y a qué precio, en puntos del MONEDERO (FlappyRun.buy). Clave = id de la zona
-- (src/flappy/Zones.lua; va en las partidas: nunca se renombra).
--   special  el artículo de ESA tienda: siempre está y no se vende en ninguna otra (el usuario, 2026-12-22: que cada tienda
--            tenga su valor especial)
--   pool     los que ROTAN: SLOTS de ellos a la vez; con cada etapa TERMINADA se va uno y entra otro (`shopTurn` de la
--            partida: salir y volver a entrar no los cambia)
-- Las zonas de más adelante venden los power-ups más raros; los precios, altos para que las jaulas sigan valiendo la
-- pena. La pantalla: src/states/flappy/FlappyShopState.lua
local Shops = { SLOTS = 2 }

Shops.LIST = {
    -- 1 El Valle de los Pilares (Plan 5b): lo básico (el imán de puntos, 150 desde el 2026-12-23 —el usuario—: a 250 casi no se
    -- pagaba solo; una etapa da como mucho 300 puntos en motas)
    valle = { special = { id = 'shield', price = 300 },
              pool = { { id = 'heart', price = 400 }, { id = 'magnet_points', price = 150 }, { id = 'magnet_items', price = 300 } } },
    -- 2 El Pantano (0.5.343): los siguientes, algo más caros
    pantano = { special = { id = 'strength', price = 450 },
                pool = { { id = 'small', price = 350 }, { id = 'ghost', price = 500 }, { id = 'magnet_all', price = 500 } } },
    -- 3 El Desierto (0.6.29; precios de la lista aprobada por el usuario, docs/design/flappy-powerups-zones-3-6.md)
    desierto = { special = { id = 'sight', price = 400 },
                 pool = { { id = 'anchor', price = 450 }, { id = 'magnet_items', price = 300 }, { id = 'heart', price = 400 } } },
    -- 4 La Taiga (0.6.36; precios de la misma lista). El paraguas: el modelo que el Monstruo Malvado nunca le pagó
    taiga = { special = { id = 'umbrella', price = 500 },
              pool = { { id = 'soap', price = 350 }, { id = 'small', price = 350 }, { id = 'heart', price = 400 } } },
    -- 5 La Tundra (0.6.41; precios de la misma lista). El señuelo: detrás de un cristal, le abre la ventana al Rompehielos
    tundra = { special = { id = 'decoy', price = 600 },
               pool = { { id = 'full_charge', price = 550 }, { id = 'anchor', price = 450 }, { id = 'ghost', price = 500 } } },
    -- 6 El Océano (0.6.44; precios de la misma lista)
    oceano = { special = { id = 'racket', price = 650 },
               pool = { { id = 'float', price = 450 }, { id = 'full_charge', price = 550 }, { id = 'heart', price = 400 } } },
}

-- Lo que vende la tienda de la zona z (su índice en Zones) en la vuelta `turn` (0, 1, 2…) → { { id, price, special }, ... },
-- el especial el primero (vacía si no tiene tienda)
function Shops.forZone(z, turn)
    local Z = require('src/flappy/Zones').get(z)
    local shop = Z and Shops.LIST[Z.id]
    if not shop then return {} end
    local out = { { id = shop.special.id, price = shop.special.price, special = true } }
    local n = #shop.pool
    for i = 0, math.min(Shops.SLOTS, n) - 1 do
        local it = shop.pool[((turn or 0) + i) % n + 1]
        out[#out + 1] = { id = it.id, price = it.price }
    end
    return out
end

return Shops
