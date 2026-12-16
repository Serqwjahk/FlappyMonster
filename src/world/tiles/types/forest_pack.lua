-- El PAQUETE DEL BOSQUE (2026-12-16, rework de Bosque de los Interruptores): no había madera ni hojas en bloques (los
-- árboles solo eran decoraciones de 5-8 casillas, y un bosque en tres pisos — suelo, troncos, copas — no se leía).
-- Arte: tools/art/world/make_forest_tiles.py.
--   bark          CORTEZA: tronco macizo (troncos, el árbol hueco, arcos; en el plano de fondo, los troncos de detrás)
--   foliage       FOLLAJE: hojas macizas que llenan la casilla (copas en el plano de fondo, que solo admite bloques con
--                 choque — BackPlane.allows —; delante, un seto)
--   leaf_platform PLATAFORMA DE HOJAS: rama con hojas, traspasable como la de madera (las copas por donde se anda)
local T = 'assets/images/world/tiles/'
return {
    { id = 72, name = 'bark', label = 'Corteza (tronco)', category = 'Terreno',
      collision = 'solid', material = 'wood', joinGroup = 'bark',
      editorColor = { 0.4, 0.25, 0.15 },
      texture = { image = T .. 'bark.png' } },
    { id = 73, name = 'foliage', label = 'Follaje (seto)', category = 'Terreno',
      collision = 'solid', material = 'grass', joinGroup = 'foliage',
      editorColor = { 0.22, 0.48, 0.25 },
      texture = { image = T .. 'foliage.png' } },
    { id = 74, name = 'leaf_platform', label = 'Plataforma de hojas (traspasable)', category = 'Plataformas',
      collision = 'oneway', dropThrough = true, material = 'grass',
      hitbox = { x = 0, y = 0, w = 1, h = 0.36 },
      editorColor = { 0.3, 0.62, 0.3 },
      texture = { image = T .. 'leaf_platform.png' } },
}
