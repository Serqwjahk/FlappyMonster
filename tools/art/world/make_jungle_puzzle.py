#!/usr/bin/env python3
"""Los dos objetos de puzle de la JUNGLA (docs/design/puzzle-rooms-jungle.md): el BLOQUE LANZADOR (types/mechanisms/launcher.lua), una cara de
piedra tallada que mira hacia arriba con una losa dorada por sombrero, y la REJA (types/mechanisms/grate.lua), barrotes viejos de bronce con hojas.

    mechanisms/launcher/launcher-Sheet.png   3 cuadros de 16x24 (la casilla, los 16 de abajo): quieto, disparando, volviendo
    mechanisms/grate/grate-Sheet.png         3 cuadros de 16x16: arriba, en medio, abajo

    python3 tools/art/world/make_jungle_puzzle.py [--apply]     (sin --apply: solo la vista previa en FlappyMonster_pruebas/jungla_puzles)
"""
import os, sys
from PIL import Image
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
OUT = os.path.join(ROOT, 'assets/images/mechanisms')
PREV = os.path.expanduser('~/FlappyMonster_pruebas/jungla_puzles')


def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


INK, DARK, MID, LIGHT, SHINE = (rgb(c) for c in ('#2c2a34', '#565064', '#868094', '#aca6b4', '#d2ccd4'))      # (piedra)
G_INK, G_D, G, G_L = (rgb(c) for c in ('#5a2c14', '#b46420', '#eca030', '#ffe07c'))                             # (la losa: oro)
EYE = rgb('#ffd45c')
B_INK, B_D, B, B_L = (rgb(c) for c in ('#2e2418', '#6c4c24', '#a87c38', '#dcb864'))                              # (bronce)
L_D, L, L_L = (rgb(c) for c in ('#1e5a30', '#3c9440', '#8cd454'))                                                # (hojas)


def rect(im, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1): im.putpixel((x, y), c)
def dots(im, pts, c):
    for p in pts: im.putpixel(p, c)


def face(im, fire):
    """La casilla: filas 8 a 23 del cuadro"""
    rect(im, 0, 11, 15, 23, INK)
    rect(im, 1, 12, 14, 22, MID)
    rect(im, 1, 12, 14, 12, LIGHT); rect(im, 1, 12, 1, 21, LIGHT)
    rect(im, 1, 22, 14, 22, DARK); rect(im, 14, 13, 14, 22, DARK)
    if fire:
        for x in (3, 10): rect(im, x, 13, x + 2, 15, INK); im.putpixel((x + 1, 14), EYE); im.putpixel((x + 1, 13), EYE)
        rect(im, 5, 17, 10, 21, INK); rect(im, 6, 18, 9, 18, SHINE); rect(im, 6, 20, 9, 21, G_D)                 # (la boca, abierta)
    else:
        for x in (3, 10): rect(im, x, 14, x + 2, 15, INK); im.putpixel((x + 1, 14), EYE)
        dots(im, [(2, 13), (3, 13), (12, 13), (13, 13)], DARK)
        rect(im, 4, 18, 11, 20, INK); rect(im, 5, 19, 10, 19, SHINE); dots(im, [(6, 19), (9, 19)], DARK)           # (los dientes)
    rect(im, 7, 14, 8, 16, LIGHT); rect(im, 7, 16, 8, 16, DARK)                                                   # (la nariz)
    dots(im, [(2, 21), (13, 20)], DARK)


def plate(im, y):
    """La losa de oro, 3 px, con la fila de arriba en `y`; debajo, el muelle de piedra"""
    if y < 8:
        rect(im, 5, y + 3, 10, 11, INK); rect(im, 6, y + 3, 9, 11, DARK)
        for k in range(y + 4, 12, 2): rect(im, 6, k, 9, k, LIGHT)
    rect(im, 0, y, 15, y + 3, G_INK)
    rect(im, 1, y, 14, y + 2, G); rect(im, 1, y, 14, y, G_L); rect(im, 1, y + 2, 14, y + 2, G_D)
    for x in (4, 8, 11): im.putpixel((x, y + 1), G_D)
    dots(im, [(7, y), (8, y)], rgb('#fff6c8'))


def launcher(k):
    im = Image.new('RGBA', (16, 24))
    face(im, k == 1)
    plate(im, (8, 0, 5)[k])
    return im


def bars(k):
    im = Image.new('RGBA', (16, 16))
    for x in (1, 6, 11):
        rect(im, x, 0, x + 3, 15, B_INK); rect(im, x + 1, 0, x + 1, 15, B_L); rect(im, x + 2, 0, x + 2, 15, B)
    if k == 1:
        rect(im, 0, 7, 15, 9, B_INK); rect(im, 0, 8, 15, 8, B)
        for x in (2, 7, 12): im.putpixel((x, 8), B_L)
    if k != 1:
        y = 0 if k == 0 else 11
        rect(im, 0, y, 15, y + 4, B_INK); rect(im, 0, y + 1, 15, y + 3, B); rect(im, 0, y + 1, 15, y + 1, B_L); rect(im, 0, y + 3, 15, y + 3, B_D)
        for x in (2, 7, 12): dots(im, [(x, y + 2)], B_INK)
    if k == 0:                                                                # (una enredadera cuelga del marco)
        for x, y in ((3, 4), (3, 5), (4, 6), (4, 7), (3, 8), (3, 9), (12, 4), (12, 5), (11, 6)): im.putpixel((x, y), L_D)
        for x, y in ((2, 5), (5, 6), (2, 8), (4, 9), (13, 5), (10, 6)): im.putpixel((x, y), L)
        for x, y in ((1, 5), (6, 6), (1, 8), (14, 5)): im.putpixel((x, y), L_L)
    if k == 2:
        for x, y in ((0, 14), (1, 13), (2, 14), (3, 15), (13, 15), (14, 14), (15, 13)): im.putpixel((x, y), L)
        for x, y in ((0, 13), (15, 12), (2, 13)): im.putpixel((x, y), L_L)
    return im


def strip(frames):
    w, h = frames[0].size
    im = Image.new('RGBA', (w * len(frames), h))
    for i, f in enumerate(frames): im.paste(f, (i * w, 0))
    return im


def main():
    sheets = {'launcher': strip([launcher(k) for k in range(3)]), 'grate': strip([bars(k) for k in range(3)])}
    os.makedirs(PREV, exist_ok=True)
    k = 8
    prev = Image.new('RGBA', (3 * 18 * k + 24 * k, 52 * k), (74, 104, 84, 255))
    for i in range(3): prev.alpha_composite(launcher(i).resize((16 * k, 24 * k), Image.NEAREST), ((1 + i * 18) * k, 14 * k))
    for i in range(3): prev.alpha_composite(bars(i).resize((16 * k, 16 * k), Image.NEAREST), (58 * k, (2 + i * 16) * k))
    prev.save(os.path.join(PREV, 'vista_previa.png'))
    if '--apply' in sys.argv:
        for name, im in sheets.items():
            os.makedirs(os.path.join(OUT, name), exist_ok=True)
            im.save(os.path.join(OUT, name, name + '-Sheet.png'))
        print('escrito', OUT)


if __name__ == '__main__': main()
