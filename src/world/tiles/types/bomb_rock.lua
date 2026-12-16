-- Roca agrietada: bloque ROMPIBLE solo con EXPLOSIONES (bombas, Bloque Trueno: systems/Explosions). Ni el cabezazo ni el
-- ground pound la rompen, ni el Botón temporizador la convierte en estrella: así las bombas tienen un uso de verdad
-- donde un bloque rompible normal se abriría a cabezazos (el usuario, 2026-12-16). La regla, en la base: `blastOnly`
-- (TileTypes.hitBreaks). Textura: assets/images/world/tiles/bomb_rock.png (tools/art/world/make_bomb_rock.py).
return {
    id = 71, name = 'bomb_rock', label = 'Roca agrietada (solo bombas)', category = 'Terreno',
    collision = 'solid', material = 'stone', breakable = true, blastOnly = true,
    editorColor = { 0.55, 0.52, 0.47 },
    texture = { image = 'assets/images/world/tiles/bomb_rock.png' },
    debris = { { 0.72, 0.69, 0.64 }, { 0.55, 0.52, 0.47 }, { 0.43, 0.4, 0.36 } },
}
