#!/usr/bin/env python3
"""tools/art/items/make_key.py — la LLAVE, la CERRADURA de la puerta con llave y la ARENA SOSPECHOSA (2026-12-16).

    ~/.venvs/fm-music/bin/python tools/art/items/make_key.py [--preview]

  assets/images/items/key/key.png               la llave (12x12; el juego la dibuja a ×4): dorada, simple, con contorno
  assets/images/mechanisms/door/keyhole.png     la cerradura que lleva la Puerta con llave (6x8, ×4)
  assets/images/world/tiles/sus_sand.png        la arena sospechosa: LA MISMA arena (sand.png) con unas marcas más
                                                oscuras y removidas, como si alguien hubiera escarbado (64x64)
  assets/images/world/tiles/packed_snow.png     la NIEVE PRENSADA (tile 37, rompible, esconde cosas): LA MISMA nieve
                                                (snow.png) con las mismas marcas en azul, la «nieve sospechosa»
                                                (2026-12-17, el usuario: antes parecía un bloque rompible de nieve)

Estilo del juego: pocos colores, formas simples (como los demás tiles: un color de base y marcas sueltas).
--preview → ~/FlappyMonster_pruebas/llave/vista_previa.png
"""
import os, sys
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))


def rgb(h): return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def draw(rows, pal):
    h, w = len(rows), len(rows[0])
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        assert len(r) == w, (y, r)
        for x, ch in enumerate(r):
            if pal.get(ch): im.putpixel((x, y), pal[ch])
    return im


KEY_PAL = {'o': rgb('4a2e0c'), 'Y': rgb('ffd84a'), 'y': rgb('e0a92a'), 'w': rgb('fff4b8')}
KEY = [
    "............",
    "...oooo.....",
    "..oYwYYo....",
    ".oYo..oYo...",
    ".oYo..oyo...",
    "..oyyyyo....",
    "...oYYo.....",
    "....oYo.....",
    "....oYoo....",
    "....oYyYo...",
    "....oYoo....",
    "....ooo.....",
]
HOLE_PAL = {'o': rgb('20140a'), 'k': rgb('0c0805'), 'g': rgb('c9a23a')}
HOLE = [
    ".gggg.",
    "goookg",
    "gokkkg",
    "gookog",
    "g.kk.g",
    "g.kk.g",
    "g.kk.g",
    ".gggg.",
]
# las marcas de la arena sospechosa, sobre la arena de siempre (16x16 → ×4): '1' más oscuro, '2' un poco más claro
SUS = [
    "................",
    "................",
    "....1...........",
    "...121..........",
    "....1.....1.....",
    "..........21....",
    "...........1....",
    "................",
    "......1.........",
    ".....121........",
    "......1....1....",
    "..........121...",
    "...1.......1....",
    "..12............",
    "................",
    "................",
]


def main():
    out = {}
    key = draw(KEY, KEY_PAL)
    p = os.path.join(ROOT, 'assets/images/items/key/key.png'); os.makedirs(os.path.dirname(p), exist_ok=True); key.save(p)
    hole = draw(HOLE, HOLE_PAL)
    p = os.path.join(ROOT, 'assets/images/mechanisms/door/keyhole.png'); os.makedirs(os.path.dirname(p), exist_ok=True); hole.save(p)
    sand = Image.open(os.path.join(ROOT, 'assets/images/world/tiles/sand.png')).convert('RGBA')
    sus = sand.copy()
    dark, light = rgb('b08a4e'), rgb('f2dca8')
    for y, r in enumerate(SUS):
        for x, ch in enumerate(r):
            if ch in '12':
                c = dark if ch == '1' else light
                for dy in range(4):
                    for dx in range(4): sus.putpixel((x * 4 + dx, y * 4 + dy), c)
    sus.save(os.path.join(ROOT, 'assets/images/world/tiles/sus_sand.png'))
    snow = Image.open(os.path.join(ROOT, 'assets/images/world/tiles/snow.png')).convert('RGBA')
    ps = snow.copy()
    sdark, slight = rgb('94aadc'), rgb('ffffff')           # (una sombra algo más oscura que la de la nieve, y su brillo)
    for y, r in enumerate(SUS):
        for x, ch in enumerate(r):
            if ch in '12':
                c = sdark if ch == '1' else slight
                for dy in range(4):
                    for dx in range(4): ps.putpixel((x * 4 + dx, y * 4 + dy), c)
    ps.save(os.path.join(ROOT, 'assets/images/world/tiles/packed_snow.png'))
    print('  key.png, keyhole.png, sus_sand.png, packed_snow.png')
    if '--preview' in sys.argv:
        prev = Image.new('RGBA', (64 * 8, 64 * 3), (120, 170, 220, 255))
        for c in range(8):
            prev.alpha_composite(sus if c in (2, 5) else sand, (c * 64, 128))
            prev.alpha_composite(ps if c in (1, 6) else snow, (c * 64, 0))
        prev.alpha_composite(key.resize((48, 48), Image.NEAREST), (64 * 2 + 8, 64 + 8))
        prev.alpha_composite(hole.resize((24, 32), Image.NEAREST), (64 * 6 + 20, 64 + 16))
        d = os.path.expanduser('~/FlappyMonster_pruebas/llave'); os.makedirs(d, exist_ok=True)
        prev.save(os.path.join(d, 'vista_previa.png')); print('  vista previa:', os.path.join(d, 'vista_previa.png'))


if __name__ == '__main__':
    main()
