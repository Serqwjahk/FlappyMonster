#!/usr/bin/env python3
"""EL CAMINO DEL GUMMY (docs/design/puzzle-rooms.md §§ 6, 7): la imagen de cada objeto de sus salas de puzle. 16 px por
casilla, pocos colores planos. Todas en assets/images/mechanisms/<objeto>/.

    plate/plate-Sheet.png   2 cuadros de 16x16: suelta (tapa roja, como un Activador en OFF) y pisada (verde, como en ON)

    python3 tools/art/world/make_trailgummy.py [--apply]     (sin --apply: solo la vista previa en FlappyMonster_pruebas)
"""
import os, sys
from PIL import Image
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
OUT = os.path.join(ROOT, 'assets/images/mechanisms')
PREV = os.path.expanduser('~/FlappyMonster_pruebas/gummy_camino')
INK, WHITE = (38, 32, 46, 255), (255, 250, 236, 255)
STEEL, STEEL_L = (104, 108, 128, 255), (156, 162, 182, 255)
RED, RED_L, GREEN, GREEN_L = (206, 44, 50, 255), (255, 112, 98, 255), (62, 170, 74, 255), (150, 226, 120, 255)


def blank(w=16, h=16): return Image.new('RGBA', (w, h), (0, 0, 0, 0))


def rect(im, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1): im.putpixel((x, y), c)


def sheet(frames):
    w, h = frames[0].size
    im = Image.new('RGBA', (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames): im.paste(f, (i * w, 0))
    return im


def plate(down):
    im = blank()
    rect(im, 1, 14, 14, 15, INK); rect(im, 2, 14, 13, 14, STEEL)                    # (la base, a ras de suelo)
    top, c, l = (13, GREEN, GREEN_L) if down else (11, RED, RED_L)
    rect(im, 2, top - 1, 13, 13, INK)
    rect(im, 3, top, 12, 13, c); rect(im, 3, top, 12, top, l)
    return im


SHEETS = {'plate/plate-Sheet.png': lambda: sheet([plate(False), plate(True)])}


def main():
    done = [(name, fn()) for name, fn in SHEETS.items()]
    k, pad = 6, 12
    W = max(im.width for _, im in done) * k + pad * 2
    H = sum(im.height * k + pad for _, im in done) + pad
    prev, y = Image.new('RGBA', (W, H), (120, 160, 200, 255)), pad
    for name, im in done:
        big = im.resize((im.width * k, im.height * k), Image.NEAREST)
        prev.paste(big, (pad, y), big); y += big.height + pad
        if '--apply' in sys.argv:
            path = os.path.join(OUT, name)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            im.save(path); print('  ' + os.path.relpath(path, ROOT))
    os.makedirs(PREV, exist_ok=True)
    prev.save(os.path.join(PREV, 'vista_previa.png'))
    print('vista previa: ' + os.path.join(PREV, 'vista_previa.png'))


if __name__ == '__main__': main()
