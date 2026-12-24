#!/usr/bin/env python3
"""LA CORONA del modo en línea «La corona» (src/world/modes/crown.lua).
  assets/images/items/crown/crown-Sheet.png   4 cuadros de 13x10 (×4): un brillo la recorre. La misma suelta y puesta (src/fx/CrownView.lua)
  assets/images/ui/icons/crownmode.png        el icono del modo: la corona, más pequeña
Uso: python3 tools/art/items/make_crown.py   (nada retocado a mano: se puede volver a generar)"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[3] / 'assets/images'
PAL = {'.': (0, 0, 0, 0), 'O': (120, 62, 18, 255), 'g': (244, 184, 40, 255), 'l': (255, 226, 110, 255), 'd': (206, 128, 28, 255),
       'r': (226, 58, 78, 255), 'p': (255, 150, 160, 255), 'b': (80, 150, 240, 255), 'w': (255, 255, 240, 255)}
ART = [
    '......O......',
    '..O..OpO..O..',
    '.OlO.OrO.OgO.',
    '.OlO.OlO.OgO.',
    '.OlgOlgdOgdO.',
    '.OlglggdgddO.',
    '.OlgggggggdO.',
    '.OgbggrggbdO.',
    '.OdddddddddO.',
    '.OOOOOOOOOOO.',
]
for r in ART: assert len(r) == 13, (r, len(r))
W, H, N = 13, len(ART), 4


def draw(im, art, ox, oy=0):
    for y, row in enumerate(art):
        for x, c in enumerate(row):
            if c != '.': im.putpixel((ox + x, oy + y), PAL[c])


sheet = Image.new('RGBA', (W * N, H))
for f in range(N):
    art = [list(r) for r in ART]
    if f > 0:                                     # el brillo: una diagonal de 2 px que pasa por el oro
        for y in range(2, 9):
            for x in (f * 4 - 2 - (y - 6) // 2, f * 4 - 1 - (y - 6) // 2):
                if 0 <= x < W and art[y][x] in 'gld': art[y][x] = 'w' if art[y][x] == 'l' else 'l'
    draw(sheet, art, f * W)
out = ROOT / 'items/crown/crown-Sheet.png'
out.parent.mkdir(parents=True, exist_ok=True)
sheet.save(out)

ICON = [
    '.....O.....',
    '.O..OrO..O.',
    'OlO.OlO.OgO',
    'OlgOlgdOgdO',
    'OlglggdgddO',
    'OlgggggggdO',
    'OgbggrggbdO',
    'OOOOOOOOOOO',
]
ic = Image.new('RGBA', (11, len(ICON)))
draw(ic, ICON, 0)
ic.save(ROOT / 'ui/icons/crownmode.png')
print(out)
