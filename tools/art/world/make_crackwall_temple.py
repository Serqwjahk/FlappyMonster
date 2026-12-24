#!/usr/bin/env python3
"""El MURO AGRIETADO de piedra (crackwall con `breakBy = ram`, el Templo de los Pesos; el usuario, 2026-12-20): sillares del
templo (assets/images/world/tiles/temple_brick.png, a su escala de arte) con una grieta que baja por las tres casillas.
Solo lo rompe algo que EMBISTE (el Escarabajo, el Aplastador). 16x48: arriba, medio (se repite si es más alto) y abajo.
Y el TUMBADO (`rows` 1, `cols` > 1: un tabique de suelo o de techo), 48x16: izquierda, medio y derecha (crackwall_temple_h.png).

    python3 tools/art/world/make_crackwall_temple.py [--apply]     (sin --apply: vista previa en FlappyMonster_pruebas)
"""
import os, sys
from PIL import Image
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
OUT = os.path.join(ROOT, 'assets/images/world/crackwall_temple.png')
OUT_H = os.path.join(ROOT, 'assets/images/world/crackwall_temple_h.png')
DARK, DEEP, LIT = (38, 30, 26, 255), (22, 17, 15, 255), (214, 196, 160, 255)
# la grieta: (x, y) en el dibujo de 16x48, de arriba abajo, con ramas
CRACK = [(9, 0), (9, 1), (8, 2), (8, 3), (7, 4), (7, 5), (8, 6), (8, 7), (9, 8), (10, 9), (10, 10), (9, 11), (8, 12), (7, 13),
         (7, 14), (6, 15), (6, 16), (7, 17), (7, 18), (8, 19), (8, 20), (9, 21), (9, 22), (8, 23), (7, 24), (6, 25), (6, 26),
         (7, 27), (8, 28), (8, 29), (9, 30), (10, 31), (10, 32), (9, 33), (9, 34), (8, 35), (7, 36), (7, 37), (6, 38), (6, 39),
         (7, 40), (8, 41), (8, 42), (9, 43), (9, 44), (8, 45), (8, 46), (9, 47)]
BRANCH = [(10, 4), (11, 3), (12, 3), (5, 16), (4, 17), (3, 17), (10, 21), (11, 20), (12, 20), (13, 19), (5, 26), (4, 27),
          (11, 32), (12, 33), (13, 33), (5, 38), (4, 37), (10, 44), (11, 45)]


def build():
    src = Image.open(os.path.join(ROOT, 'assets/images/world/tiles/temple_brick.png')).convert('RGBA')
    art = src.resize((src.width // 4, src.height // 4), Image.NEAREST)          # (a su escala de arte: 64x64)
    im = Image.new('RGBA', (16, 48))
    for k in range(3): im.paste(art.crop((0, 16 * k, 16, 16 * k + 16)), (0, 16 * k))
    for x, y in CRACK:
        im.putpixel((x, y), DEEP)
        if x + 1 < 16: im.putpixel((x + 1, y), DARK)
        if x - 1 >= 0 and im.getpixel((x - 1, y))[3]: im.putpixel((x - 1, y), LIT)    # (el canto con luz)
    for x, y in BRANCH: im.putpixel((x, y), DARK)
    for y in range(48):                                                       # (bordes de la columna, como un sillar suelto)
        for x in (0, 15): im.putpixel((x, y), DEEP if y % 16 in (0, 15) else DARK)
    return im


def build_h():
    """El tumbado: la misma grieta y ramas, de izquierda a derecha, sobre los sillares SIN girar."""
    src = Image.open(os.path.join(ROOT, 'assets/images/world/tiles/temple_brick.png')).convert('RGBA')
    art = src.resize((src.width // 4, src.height // 4), Image.NEAREST)
    im = Image.new('RGBA', (48, 16))
    for k in range(3): im.paste(art.crop((16 * k, 0, 16 * k + 16, 16)), (16 * k, 0))
    for y, x in CRACK:
        im.putpixel((x, y), DEEP)
        if y + 1 < 16: im.putpixel((x, y + 1), DARK)
        if y - 1 >= 0: im.putpixel((x, y - 1), LIT)
    for y, x in BRANCH: im.putpixel((x, y), DARK)
    for x in range(48):
        for y in (0, 15): im.putpixel((x, y), DEEP if x % 16 in (0, 15) else DARK)
    for y in range(16):
        for x in (0, 47): im.putpixel((x, y), DARK)
    return im


def main():
    im, hz = build(), build_h()
    prev = os.path.expanduser('~/FlappyMonster_pruebas/muro_agrietado'); os.makedirs(prev, exist_ok=True)
    src = Image.open(os.path.join(ROOT, 'assets/images/world/tiles/temple_brick.png')).convert('RGBA')
    sheet = Image.new('RGBA', (16 * 8 * 4, 48 * 8), (60, 80, 60, 255))
    for i in range(4): sheet.paste(src.resize((128, 128), Image.NEAREST).crop((0, 0, 128, 128)), (i * 128, 0))
    for i in range(4): sheet.paste(src.resize((128, 128), Image.NEAREST), (i * 128, 256))
    sheet.paste(im.resize((128, 384), Image.NEAREST), (128, 0), im.resize((128, 384), Image.NEAREST))
    sheet.paste(hz.resize((384, 128), Image.NEAREST), (128, 256))
    sheet.save(os.path.join(prev, 'vista_previa.png'))
    if '--apply' in sys.argv: hz.save(OUT_H); im.save(OUT); print('escrito', OUT, OUT_H)


if __name__ == '__main__': main()
