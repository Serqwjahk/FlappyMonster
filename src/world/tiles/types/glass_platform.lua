-- Plataforma TRASPASABLE de cristal (2026-12-22): las de la ARENA DE CRISTAL de la fase 2 del Espejo
-- (docs/design/mirror-phase-2.md). El usuario: con las de cristal macizo «el monstrito casi nunca llega»; esta se
-- atraviesa subiendo y se baja manteniendo agachado, como la de madera. Losa fina del mismo cristal (marco claro,
-- reflejo en diagonal): assets/images/world/tiles/glass_platform.png, de tools/art/world/make_mirror_glass.py.
return {
    id = 83, name = 'glass_platform', label = 'Plataforma traspasable (cristal)', category = 'Plataformas',
    collision = 'oneway', dropThrough = true, material = 'frost_stone',
    hitbox = { x = 0, y = 0, w = 1, h = 0.36 },       -- lo que se ve (losa fina)
    editorColor = { 0.35, 0.55, 0.8 },
    texture = { image = 'assets/images/world/tiles/glass_platform.png' },
}
