#!/usr/bin/env python3
"""tools/art/world/make_forest_tiles.py — el paquete del BOSQUE (2026-12-16, rework de Bosque de los Interruptores):
no había ningún bloque de madera ni de hojas (los árboles solo eran decoraciones de 5-8 casillas).

    ~/.venvs/fm-music/bin/python tools/art/world/make_forest_tiles.py [--preview]

  assets/images/world/tiles/bark.png         CORTEZA (tile `bark`): tronco macizo; vetas verticales, se repite en vertical
                                             y en horizontal sin costura (un tronco de 2-3 de ancho se lee entero)
  assets/images/world/tiles/foliage.png      FOLLAJE (tile `foliage`): hojas macizas que llenan la casilla (copas en el
                                             plano de fondo, setos delante)
  assets/images/world/tiles/leaf_platform.png  PLATAFORMA DE HOJAS (tile `leaf_platform`, traspasable): una rama con hojas
                                             arriba (el tercio que pisa) y puntas que cuelgan

16x16 a x4 = 64x64, como los demás. --preview → ~/FlappyMonster_pruebas/bosque/vista_previa.png (un árbol hecho con
los tres: tronco, copa en el plano y ramas de hojas, sobre el cielo del atardecer).
"""
import os, sys
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
TILES = os.path.join(ROOT, 'assets/images/world/tiles')


def rgb(h, a=255): return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


# (2026-12-16, el usuario: la primera versión era demasiado detallada y densa para el estilo del juego — los demás tiles
#  son un color de base con pocas marcas sueltas, como la tierra —: ahora 3 colores y marcas escasas)
BARK_PAL = {'.': rgb('6b4428'), 'd': rgb('543420'), 'l': rgb('7f5534')}
BARK = [
    "...d.......l....",
    "...d.......l....",
    "...d............",
    "...........d....",
    "..l........d....",
    "..l........d....",
    "........d.......",
    "........d.......",
    "...d....d.......",
    "...d............",
    "...d.......l....",
    "...........l....",
    ".l.........d....",
    ".l.........d....",
    "......d....d....",
    "......d.........",
]
LEAF_PAL = {'.': rgb('3f8a45'), 'd': rgb('327038'), 'l': rgb('58a855'), ' ': None}
FOLIAGE = [
    "................",
    "..ll........d...",
    "..l.........dd..",
    "................",
    ".......d........",
    "......dd....ll..",
    "............l...",
    "................",
    "..d.............",
    "..dd.....ll.....",
    ".........l......",
    "................",
    "....ll.......d..",
    "....l.......dd..",
    "................",
    "................",
]
LEAF_PLATFORM = [
    " ..l.. ...l.. .l",
    ".l............l.",
    "..d.....d.......",
    "bbbbbbbbbbbbbbbb",
    "kkkkkkkkkkkkkkkk",
    " d     d     d  ",
    "                ",
    "                ",
    "                ",
    "                ",
    "                ",
    "                ",
    "                ",
    "                ",
    "                ",
    "                ",
]
PLAT_PAL = dict(LEAF_PAL, k=rgb('543420'), b=rgb('6b4428'))


def draw(rows, pal):
    im = Image.new('RGBA', (16, 16), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        assert len(r) == 16, (y, r)
        for x, ch in enumerate(r):
            c = pal.get(ch)
            if c: im.putpixel((x, y), c)
    return im


def main():
    out = {}
    for name, rows, pal in (('bark', BARK, BARK_PAL), ('foliage', FOLIAGE, LEAF_PAL), ('leaf_platform', LEAF_PLATFORM, PLAT_PAL)):
        big = draw(rows, pal).resize((64, 64), Image.NEAREST)
        big.save(os.path.join(TILES, name + '.png'))
        out[name] = big
        print('  assets/images/world/tiles/%s.png 64x64' % name)
    if '--preview' in sys.argv:
        W, H = 64 * 14, 64 * 12
        prev = Image.new('RGBA', (W, H), (232, 140, 96, 255))
        dark = lambda im: Image.eval(im, lambda v: v)          # (sin oscurecer aquí: el juego oscurece el plano)
        def put(im, c, r, a=255):
            t = im.copy()
            if a < 255: t.putalpha(Image.eval(t.split()[3], lambda v: v * a // 255))
            prev.alpha_composite(t, (c * 64, r * 64))
        for c in range(1, 13):                                  # copa (follaje) en el plano, filas 1-4
            for r in range(1, 5):
                if not ((c in (1, 12)) and r in (1, 4)): put(out['foliage'], c, r, 200)
        for r in range(4, 11):                                  # tronco de 2 de ancho
            put(out['bark'], 6, r); put(out['bark'], 7, r)
        for c in range(2, 6): put(out['leaf_platform'], c, 5)   # ramas de hojas
        for c in range(8, 12): put(out['leaf_platform'], c, 3)
        for c in range(14): put(out['bark'], c, 11, 120)       # (suelo de muestra)
        d = os.path.expanduser('~/FlappyMonster_pruebas/bosque')
        os.makedirs(d, exist_ok=True)
        prev.save(os.path.join(d, 'vista_previa.png'))
        print('  vista previa: %s' % os.path.join(d, 'vista_previa.png'))


if __name__ == '__main__':
    main()
