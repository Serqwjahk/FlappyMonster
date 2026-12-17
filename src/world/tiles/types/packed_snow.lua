-- Nieve prensada: bloque ROMPIBLE (cabezazo desde abajo o ground pound encima),
-- como el bloque rompible pero de nieve. La Gran Bola de Nieve tapa con él los
-- Activadores de su arena (fase 3). Sólido para todos: la bola rodando choca y rebota
-- (nunca lo rompe). Textura: assets/images/world/tiles/packed_snow.png
-- (tools/art/bosses/make_snowboss_sprites.py).
-- ESCONDE COSAS (`buries`, 2026-12-16, mundo 5 del rework): lo colocado en su casilla empieza enterrado y sale al
-- romperla, como en la arena sospechosa (Sim.buryPlaced / Level:unbury): en la nieve, la llave va en un montón de nieve.
return {
    id = 37, name = 'packed_snow', label = 'Nieve prensada (rompible, esconde cosas)', category = 'Terreno',
    collision = 'solid', material = 'snow', breakable = true, buries = true,
    editorColor = { 0.78, 0.84, 0.96 },
    texture = { image = 'assets/images/world/tiles/packed_snow.png' },
    debris = { { 0.95, 0.97, 1 }, { 0.8, 0.86, 0.96 }, { 0.62, 0.7, 0.86 } },
}
