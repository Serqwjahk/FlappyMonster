-- Cristal de espejo (2026-12-22): el suelo y las paredes de la ARENA DE CRISTAL de la fase 2 del Espejo
-- (docs/design/mirror-phase-2.md). Paneles azul noche con su marco claro y reflejos en diagonal, como el espejo flotante
-- del jefe; el filo de luz solo en la cara de arriba al aire. Texturas: tools/art/world/make_mirror_glass.py
-- (glass.png de 2x2 casillas y glass_top.png). Suena como el hielo de piedra (frost_stone).
local T = 'assets/images/world/tiles/'
local BODY = { image = T .. 'glass.png', span = 2 }
local TOP  = { image = T .. 'glass_top.png' }

return {
    id = 82, name = 'glass', label = 'Cristal de espejo', category = 'Terreno',
    collision = 'solid', material = 'frost_stone', joinGroup = 'ground',
    editorColor = { 0.16, 0.24, 0.42 },
    texture = BODY,
    skin = { body = BODY, top = TOP,
             edges = { left = { 0.55, 0.77, 0.9 }, right = { 0.07, 0.1, 0.22 }, bottom = { 0.07, 0.1, 0.22 } },
             capEdge = { { 0.85, 0.94, 1 }, 2 } },
}
