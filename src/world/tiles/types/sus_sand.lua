-- ARENA SOSPECHOSA (2026-12-16, el usuario): arena como la de siempre pero con marcas de haber sido removida. Se
-- ROMPE con un ground pound, un cabezazo o una explosión (rompible normal) y lo que estaba ENTERRADO en ella sale
-- (`buries`: una entidad colocada en su casilla empieza fuera de juego — Sim.buryPlaced — y Level:unbury la saca al
-- romperse el bloque). La llave suele estar en una de varias. El Botón temporizador NO la convierte en estrella.
-- Textura: assets/images/world/tiles/sus_sand.png (tools/art/items/make_key.py: la arena con marcas).
local TileTypes = require 'src/world/tiles/TileTypes'
local TEX = { image = 'assets/images/world/tiles/sus_sand.png' }
return {
    id = 75, name = 'sus_sand', label = 'Arena sospechosa (rompible, esconde cosas)', category = 'Terreno',
    collision = 'solid', material = 'sand', joinGroup = 'ground', breakable = true, buries = true,
    editorColor = { 0.78, 0.64, 0.4 },
    texture = TEX,
    debris = { { 0.92, 0.82, 0.6 }, { 0.86, 0.74, 0.49 }, { 0.69, 0.54, 0.31 } },
    draw = function(t, ctx)
        TileTypes.drawTexture(TEX, ctx)
        love.graphics.setColor(0.95, 0.86, 0.64, 1)
        TileTypes.drawEdges(ctx, TileTypes.edges(t, ctx), 2)
    end,
}
