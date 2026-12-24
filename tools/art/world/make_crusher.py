#!/usr/bin/env python3
"""El APLASTADOR (types/mechanisms/crusher.lua; docs/design/puzzle-rooms.md § 5): un cubo amarillo de cara feliz con una
flecha en la barriga que dice hacia dónde sale lanzado. Pocos colores, planos.

    crusher-Sheet.png   5 cuadros de 16x16: feliz, empujado, furioso A, furioso B, atascado
    arrow-Sheet.png     4 cuadros de 8x8: derecha, izquierda, arriba, abajo

    python3 tools/art/world/make_crusher.py [--apply]     (sin --apply: solo la vista previa en FlappyMonster_pruebas)
"""
import os, sys
from PIL import Image
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
OUT = os.path.join(ROOT, 'assets/images/mechanisms/crusher')
PREV = os.path.expanduser('~/FlappyMonster_pruebas/aplastador')
INK, WHITE = (52, 32, 44, 255), (255, 250, 236, 255)
CALM = {'b': (240, 184, 66, 255), 'l': (255, 222, 122, 255), 'd': (190, 122, 44, 255), 'p': (118, 66, 40, 255)}
MAD = {'b': (222, 74, 58, 255), 'l': (255, 140, 100, 255), 'd': (150, 38, 48, 255), 'p': (92, 24, 38, 255)}


def cube(pal):
    """El cuerpo: contorno, luz arriba y a la izquierda, sombra abajo y a la derecha, y el hueco de la flecha"""
    im = Image.new('RGBA', (16, 16), INK)
    for y in range(1, 15):
        for x in range(1, 15):
            c = pal['b']
            if y == 1 or x == 1: c = pal['l']
            if y == 14 or x == 14: c = pal['d']
            im.putpixel((x, y), c)
    for x, y in ((0, 0), (15, 0), (0, 15), (15, 15)): im.putpixel((x, y), (0, 0, 0, 0))      # (esquinas romas)
    for y in range(7, 14):
        for x in range(4, 12): im.putpixel((x, y), pal['p'])
    return im


def put(im, pts, c):
    for x, y in pts: im.putpixel((x, y), c)


def rect(x0, y0, x1, y1): return [(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)]


def happy():
    im = cube(CALM)
    for x in (3, 11): put(im, rect(x, 2, x + 1, 4), INK); put(im, [(x, 2)], WHITE)
    put(im, [(6, 4), (9, 4), (7, 5), (8, 5)], INK)                                             # (sonrisa)
    return im


def pushed():
    im = cube(CALM)
    put(im, [(3, 4), (4, 3), (5, 4), (10, 4), (11, 3), (12, 4)], INK)                          # (ojos ^ ^)
    put(im, rect(7, 4, 8, 5), INK)                                                             # (boca: ¡oh!)
    return im


def mad(flip):
    im = cube(MAD)
    put(im, [(3, 2), (4, 3), (12, 2), (11, 3), (5, 3), (10, 3)], INK)                          # (cejas)
    for x in (4, 10): put(im, rect(x, 4, x + 1, 4), WHITE)
    put(im, rect(6, 5, 9, 5), INK)                                                             # (dientes)
    put(im, [(6, 5), (8, 5)] if flip else [(7, 5), (9, 5)], WHITE)
    return im


def stuck():
    im = cube(CALM)
    put(im, [(3, 2), (4, 3), (3, 4), (5, 2), (5, 4), (10, 2), (12, 2), (11, 3), (10, 4), (12, 4)], INK)   # (ojos x x)
    put(im, [(7, 5), (8, 5)], INK)
    return im


ARROW = ['........',
         '....#...',
         '....##..',
         '.######.',
         '.######.',
         '....##..',
         '....#...',
         '........']


def arrow():
    im = Image.new('RGBA', (8, 8))
    for y, row in enumerate(ARROW):
        for x, ch in enumerate(row):
            if ch == '#': im.putpixel((x, y), WHITE)
    return im


def strip(frames):
    w, h = frames[0].size
    im = Image.new('RGBA', (w * len(frames), h))
    for i, f in enumerate(frames): im.paste(f, (i * w, 0))
    return im


def main():
    a = arrow()
    arrows = strip([a, a.transpose(Image.FLIP_LEFT_RIGHT), a.transpose(Image.ROTATE_90), a.transpose(Image.ROTATE_270)])
    frames = [happy(), pushed(), mad(False), mad(True), stuck()]
    body = strip(frames)
    os.makedirs(PREV, exist_ok=True)
    k = 8
    prev = Image.new('RGBA', (5 * 16 * k + 6 * 16, 2 * 16 * k + 48), (60, 80, 60, 255))
    for i, f in enumerate(frames):
        for row in range(2):
            g = f.copy()
            if row or i in (2, 3): g.alpha_composite(arrows.crop((8 * (i % 4), 0, 8 * (i % 4) + 8, 8)), (4, 7))
            elif i: g.alpha_composite(arrows.crop((0, 0, 8, 8)), (4, 7))
            else: g.alpha_composite(arrows.crop((0, 0, 8, 8)), (4, 7))
            g = g.resize((16 * k, 16 * k), Image.NEAREST)
            prev.alpha_composite(g, (16 + i * (16 * k + 16), 16 + row * (16 * k + 16)))
    prev.save(os.path.join(PREV, 'vista_previa.png'))
    if '--apply' in sys.argv:
        os.makedirs(OUT, exist_ok=True)
        body.save(os.path.join(OUT, 'crusher-Sheet.png')); arrows.save(os.path.join(OUT, 'arrow-Sheet.png'))
        print('escrito', OUT)


if __name__ == '__main__': main()
