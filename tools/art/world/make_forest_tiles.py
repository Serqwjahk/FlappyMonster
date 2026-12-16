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


BARK_PAL = {'D': rgb('3b2416'), 'd': rgb('4f311d'), '.': rgb('654026'), 'l': rgb('7a5131'), 'L': rgb('8f6440'),
            'k': rgb('2c1a10')}
BARK = [
    "d.l..dd.L.l.d..l",
    "d.l..d..L.l.d.ll",
    "d.l.dd..L..ld.l.",
    "d..l.d.lL..ld.l.",
    "dd.l.d.l.L.l.dl.",
    ".d.l.d.l.L.l.d.l",
    ".d.l..dl.L..ld.l",
    ".dl...d.lL..l.dl",
    ".dl..dd.l.L.l.d.",
    "d.l..dd.l.L.l.d.",
    "d.l..dd.l.L.ld..",
    "d..l..d..lL.ld..",
    "dd.l..d..l.Ll.d.",
    ".d.l.dd..l.L.ld.",
    ".d..ld..l..L.ld.",
    ".d..ld..l.L..ld.",
]
LEAF_PAL = {'D': rgb('1f4a2a'), 'd': rgb('2b6235'), '.': rgb('377a3f'), 'l': rgb('4c9a4a'), 'L': rgb('6dbb5c'),
            ' ': None}
FOLIAGE = [
    "d.lL.d.l.dd.lL.d",
    ".lLl..dl.d.lLl..",
    "..l.dD.l..d.l.dD",
    "d...d..dl.D..d..",
    ".dl.lL..lLl.dl.l",
    "lLl..l.d.l..lLl.",
    ".l.dD..d...d.l.d",
    "..d..dl.dlL.d..d",
    "dlL.d.lLl.l..dl.",
    ".l..D..l..d.lLl.",
    "d.d..d...dD..l..",
    ".dlLl.dl.l..d.dl",
    "..l..lLl..dlL...",
    "D..d..l.d..l.dD.",
    ".d.lL..d.lL.d..l",
    "l.dl..D..l..dl.L",
]
LEAF_PLATFORM = [
    " lL. lLl  .lL l ",
    "lLl.lLl..lLl.lLl",
    ".lLl.l.lLl.lLl..",
    "d.l.d.lL.l.d.l.d",
    "kkkkkkkkkkkkkkkk",
    "bbbbbbbbbbbbbbbb",
    "dD d.D  d.d D d.",
    " d  .   D d  .  ",
    " .  d     .  d  ",
    "    .        .  ",
    "                ",
    "                ",
    "                ",
    "                ",
    "                ",
    "                ",
]
PLAT_PAL = dict(LEAF_PAL, k=rgb('3b2416'), b=rgb('654026'))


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
