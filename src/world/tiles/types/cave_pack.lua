-- EL PAQUETE DE LAS CUEVAS (2026-12-19; el usuario: el Templo del Eco llevaba los sillares de la jungla): ruinas viejas
-- y gastadas, con piel por capas (TileTypes.drawSkin). Todos van también al plano de fondo; la hornacina está pensada
-- para él. Texturas: tools/art/world/make_cave_tiles.py (assets/images/world/tiles/cave_*.png).
--   76 cave_brick          Sillar gastado                sólido; cantos comidos, alguna grieta
--   77 cave_rubble         Sillar gastado con huecos     sólido; lo mismo, con sillares que faltan
--   78 cave_pillar         Columna gastada               sólido; capitel arriba y basa abajo donde acaba
--   79 cave_pillar_broken  Columna rota                  sólido; astillada arriba (se une con la columna entera)
--   80 cave_window         Hornacina gastada             sólido; el sillar con una hornacina en arco
--   81 cave_ledge          Repisa gastada                traspasable (se baja agachado), piedra
local T = 'assets/images/world/tiles/'
local function img(n, span) return { image = T .. n .. '.png', span = span } end

local TOP   = img('cave_top')
local EDGES = { left = { 0.52, 0.49, 0.61 }, right = { 0.25, 0.23, 0.32 }, bottom = { 0.18, 0.165, 0.235 } }
local CAP   = { { 0.64, 0.61, 0.72 }, 1 }
local COLOR = { 0.41, 0.38, 0.49 }

local function block(id, name, label, body, over)
    return { id = id, name = name, label = label, category = 'Terreno',
        collision = 'solid', material = 'stone', joinGroup = 'ground', editorColor = COLOR,
        texture = over or body,
        skin = { body = body, over = over, top = TOP, edges = EDGES, capEdge = CAP } }
end
local function pillar(id, name, label, top)
    return { id = id, name = name, label = label, category = 'Terreno',
        collision = 'solid', material = 'stone', joinGroup = 'cave_pillar', editorColor = COLOR,
        texture = img('cave_pillar'),
        skin = { body = img('cave_pillar'), top = img(top), bottom = img('cave_pillar_bottom') } }
end

return {
    block(76, 'cave_brick',  'Sillar gastado',            img('cave_brick', 4)),
    block(77, 'cave_rubble', 'Sillar gastado con huecos', img('cave_rubble', 4)),
    pillar(78, 'cave_pillar',        'Columna gastada', 'cave_pillar_top'),
    pillar(79, 'cave_pillar_broken', 'Columna rota',    'cave_pillar_broken_top'),
    block(80, 'cave_window', 'Hornacina gastada', img('cave_brick', 4), img('cave_window')),
    {
        id = 81, name = 'cave_ledge', label = 'Repisa gastada (traspasable)', category = 'Plataformas',
        collision = 'oneway', dropThrough = true, material = 'stone',
        hitbox = { x = 0, y = 0, w = 1, h = 0.36 },
        editorColor = COLOR,
        texture = img('cave_ledge'),
    },
}
