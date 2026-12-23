-- src/flappy/Zones.lua
-- LA CAMPAÑA FLAPPY, como datos (docs/design/flappy-prequel.md): las ZONAS en orden y, dentro de cada una, sus
-- etapas en orden con su JEFE (una máquina del Evil Monster) al final. Reordenar o añadir = tocar esta tabla.
--   id      identificador de la zona (su nombre: clave de idioma `flappy.zone.<id>`)
--   stages  etapas (nombre del archivo de assets/levels sin .json; niveles con "flappy": true), en orden
--   boss    la etapa del jefe (falta mientras no exista: la zona acaba en su última etapa)
--   bossPar s de referencia de la etapa del jefe (Score.flight: hasta ahí, el tiempo entero): ~22 s de vuelo + la pelea
--   food    la COMIDA de la zona (types/items/apple.lua: el aspecto 'auto' en sus etapas)
--   map     su MAPA (src/states/flappy/FlappyMapState.lua): `art` = prefijo del arte en assets/images/flappy/map/
--           (<art>_bg, _pillar, _nest-Sheet, _boss-Sheet, _shop-Sheet, _sign: tools/art/ui/make_flappy_map.py)
--           `music` = su música (id de assets/music/index.json; sin él, 'menus')
--           `at[etapa]` =
--           { x, y } de la boca del pilar de ese nodo (normalizados: x en el ancho del mapa —la pantalla, 1280 como
--           mucho, centrado—, y en el alto); `shop` = el de la TIENDA (el nido del mercader: no es una etapa, no cuenta
--           para el progreso). Un nodo sin sitio se reparte solo a lo ancho
--           `bossStands` = true: el icono del jefe va posado en su pilar (no se mece: no vuela)
--           `window` = { x, y } (px del fondo del mapa) del trozo de 50x50 que se ve por la ventana de la tienda (sin él, el centro)
-- Los ids de las etapas van en las partidas: nunca se renombran.
local Zones = {}

Zones.LIST = {
    -- 1 El Valle de los Pilares: el hogar; las tuberías de siempre son sus pilares. Tres etapas (Plan 5b,
    --   tools/levelgen/levels_flappy_valle.py: 1 aletear, cargas y comida; 2 jaulas y muros; 3 el lanzarredes) y su
    --   jefe, el Redcóptero (Plan 5: types/bosses/netcopter.lua)
    { id = 'valle', stages = { 'valle_pilares_1', 'valle_pilares_2', 'valle_pilares_3' }, boss = 'valle_redcoptero',
      food = 'valle', bossPar = 75,
      map = { art = 'valle', music = 'map_flappy', shop = { 0.08, 0.60 },
              at = { valle_pilares_1 = { 0.27, 0.52 }, valle_pilares_2 = { 0.46, 0.38 }, valle_pilares_3 = { 0.66, 0.50 },
                     valle_redcoptero = { 0.88, 0.44 } } } },
    -- 2 El Pantano (docs/design/flappy-zone-2-swamp.md; en la campaña desde 0.6.18): el lodo que atrapa y las burbujas de gas
    --   que te suben (tools/levelgen/levels_flappy_pantano.py) y su jefe, el Chupaciénagas (types/bosses/swampsucker.lua);
    --   comida, una seta; mapa, tools/art/ui/make_flappy_map_swamp.py; música, tools/music/pantano.py
    { id = 'pantano', stages = { 'pantano_1', 'pantano_2', 'pantano_3' }, boss = 'pantano_chupacienagas',
      food = 'pantano', bossPar = 90,
      map = { art = 'pantano', music = 'map_flappy_pantano', shop = { 0.08, 0.58 },
              at = { pantano_1 = { 0.27, 0.48 }, pantano_2 = { 0.47, 0.56 }, pantano_3 = { 0.66, 0.40 },
                     pantano_chupacienagas = { 0.87, 0.50 } } } },
    -- 3 El Desierto (docs/design/flappy-zone-3-desert.md; en la campaña desde 0.6.31): cortinas de arena, espejismos y la tormenta
    --   (tools/levelgen/levels_flappy_desierto.py) y su jefe, el Sopladunas (types/bosses/sandblaster.lua); comida, un higo chumbo;
    --   mapa, tools/art/ui/make_flappy_map_desert.py; música, tools/music/desierto.py
    { id = 'desierto', stages = { 'desierto_1', 'desierto_2', 'desierto_3' }, boss = 'desierto_sopladunas',
      food = 'desierto', bossPar = 100,
      map = { art = 'desierto', music = 'map_flappy_desierto', shop = { 0.08, 0.56 }, window = { 122, 98 },
              at = { desierto_1 = { 0.27, 0.44 }, desierto_2 = { 0.46, 0.56 }, desierto_3 = { 0.66, 0.42 },
                     desierto_sopladunas = { 0.88, 0.50 } } } },
    -- 4 La Taiga (docs/design/flappy-zone-4-taiga.md; en la campaña desde 0.6.38): ramas nevadas, resina y la serrería
    --   (tools/levelgen/levels_flappy_taiga.py) y su jefe, el Talapinos (types/bosses/pinechopper.lua); comida, unos piñones; mapa,
    --   tools/art/ui/make_flappy_map_taiga.py; música, tools/music/taiga.py y tools/music/talapinos.py (el jefe)
    { id = 'taiga', stages = { 'taiga_1', 'taiga_2', 'taiga_3' }, boss = 'taiga_talapinos',
      food = 'taiga', bossPar = 100,
      map = { art = 'taiga', music = 'map_flappy_taiga', shop = { 0.08, 0.58 }, bossStands = true, window = { 140, 98 },
              at = { taiga_1 = { 0.27, 0.46 }, taiga_2 = { 0.47, 0.56 }, taiga_3 = { 0.66, 0.40 },
                     taiga_talapinos = { 0.88, 0.50 } } } },
    -- 5 La Tundra (docs/design/flappy-zone-5-tundra.md; en la campaña desde 0.6.41): pinchos y chorros de hielo, la ventisca y los
    --   focos (tools/levelgen/levels_flappy_tundra.py) y su jefe, el Rompehielos (types/bosses/icebreaker.lua); comida, un pescado
    --   helado; mapa, tools/art/ui/make_flappy_map_tundra.py; música, tools/music/tundra.py y tools/music/rompehielos.py (el jefe)
    { id = 'tundra', stages = { 'tundra_1', 'tundra_2', 'tundra_3' }, boss = 'tundra_rompehielos',
      food = 'tundra', bossPar = 100,
      map = { art = 'tundra', music = 'map_flappy_tundra', shop = { 0.08, 0.57 }, bossStands = true, window = { 58, 88 },
              at = { tundra_1 = { 0.27, 0.45 }, tundra_2 = { 0.47, 0.55 }, tundra_3 = { 0.66, 0.41 },
                     tundra_rompehielos = { 0.88, 0.51 } } } },
    -- 6 El Océano (docs/design/flappy-zone-6-ocean.md; en la campaña desde 0.6.44; LA ÚLTIMA): mareas y olas, peces, trombas, la espuma y la
    --   flota (tools/levelgen/levels_flappy_oceano.py) y el jefe final, el Armatoste (types/bosses/armatoste.lua), sobre la cantera; comida,
    --   un coco; mapa, tools/art/ui/make_flappy_map_ocean.py; música, tools/music/oceano.py ('tuffi' en el jefe)
    { id = 'oceano', stages = { 'oceano_1', 'oceano_2', 'oceano_3' }, boss = 'oceano_armatoste',
      food = 'oceano', bossPar = 240,
      map = { art = 'oceano', music = 'map_flappy_oceano', shop = { 0.08, 0.57 }, window = { 92, 92 },
              at = { oceano_1 = { 0.27, 0.46 }, oceano_2 = { 0.47, 0.55 }, oceano_3 = { 0.66, 0.41 },
                     oceano_armatoste = { 0.88, 0.44 } } } },
}

-- EN OBRAS: la zona siguiente, etapa a etapa (Zones.PENDING = una zona como las de arriba; nil = ninguna). No sale en la
-- campaña: pasa a LIST cuando tenga su jefe, su mapa, su comida, su fondo y su música. flappy_flight y flappy_campaign ya
-- la miran.
Zones.PENDING = nil

function Zones.count() return #Zones.LIST end
function Zones.get(z) return Zones.LIST[z] end

-- Los nodos de la zona en orden: sus etapas y, al final, su jefe → { { id = etapa }, ... }
function Zones.nodes(z)
    local Z = Zones.LIST[z]
    if not Z then return {} end
    local out = {}
    for _, id in ipairs(Z.stages) do out[#out + 1] = { id = id } end
    if Z.boss then out[#out + 1] = { id = Z.boss, boss = true } end
    return out
end

-- La zona (su tabla) de una etapa: de LIST o la que está EN OBRAS (nil si no es de la campaña)
function Zones.zoneOf(id)
    local z = Zones.find(id)
    if z then return Zones.LIST[z] end
    local P = Zones.PENDING
    if P then
        if P.boss == id then return P end
        for _, s in ipairs(P.stages) do if s == id then return P end end
    end
end

function Zones.path(id) return 'assets/levels/' .. id .. '.json' end

-- La zona y el índice del nodo de una etapa (nil si no es de la campaña)
function Zones.find(id)
    for z = 1, #Zones.LIST do
        for k, n in ipairs(Zones.nodes(z)) do if n.id == id then return z, k end end
    end
end

return Zones
