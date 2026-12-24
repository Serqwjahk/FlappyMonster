#!/usr/bin/env python3
"""EL CAMINO DEL GUMMY (docs/design/puzzle-rooms.md §§ 6, 7): la imagen de cada objeto de sus salas de puzle. 16 px por
casilla, pocos colores planos. Todas en assets/images/mechanisms/<objeto>/ (los pinchos, en assets/images/traps/).

    plate/plate-Sheet.png   2 cuadros de 16x16: suelta (tapa roja, como un Activador en OFF) y pisada (verde, como en ON)
    trailgummy/trailgummy-Sheet.png  5 cuadros de 16x16: asomado, esperando A y B, andando A y B (el Gummy de siempre con un
                            sombrero de explorador: así no se confunde con el enemigo; su dibujo se lee, no se toca)
    trailgummy/burrow-Sheet.png      3 cuadros de 16x16: la de salida, la final (con banderín) y la final ya con él dentro
    popblock/popblock-Sheet.png      2 cuadros de 16x16: lleno (flecha hacia arriba) y vacío (apagado)
    turnarrow/turnarrow-Sheet.png    2 cuadros de 16x16: un cartel con una flecha a la derecha que late (a la izquierda, volteado)
    ../traps/popspikes/popspikes-Sheet.png   2 cuadros de 16x16: la placa de la que salen (apagada y encendida); los pinchos
                            son los del nivel (SpikeSkins)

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


GINK = (30, 30, 42, 255)                                                          # (el contorno del Gummy)
TAN, TAN_L, BAND = (204, 156, 92, 255), (238, 202, 138, 255), (138, 74, 44, 255)
DIRT, DIRT_L, DIRT_D = (138, 92, 60, 255), (182, 130, 84, 255), (98, 62, 46, 255)
GUMMY = os.path.join(ROOT, 'assets/images/enemies/gummy')


def hat(im, y=0):
    rect(im, 4, y, 11, y, GINK); rect(im, 3, y + 1, 12, y + 2, GINK)                 # (la copa)
    rect(im, 4, y + 1, 11, y + 1, TAN); rect(im, 4, y + 1, 7, y + 1, TAN_L); rect(im, 4, y + 2, 11, y + 2, BAND)
    rect(im, 0, y + 3, 15, y + 3, GINK); rect(im, 1, y + 3, 14, y + 3, TAN); rect(im, 1, y + 3, 5, y + 3, TAN_L)
    rect(im, 1, y + 4, 14, y + 4, GINK)                                              # (el ala)


def explorer(name, look=0, up=0):
    im = Image.open(os.path.join(GUMMY, name + '.png')).convert('RGBA')
    if look:                                                                       # (los ojos, hacia el camino)
        body = im.getpixel((6, 6))
        for x in (4, 8): rect(im, x, 5, x + 1, 7, body)
        for x in (4, 8): rect(im, x + 1, 5, x + 1, 7, GINK)
    out = blank()
    out.paste(im, (0, 0))
    hat(out, -up if up else 0)
    return out


def peek():
    im = blank()
    im.paste(explorer('gummy').crop((0, 0, 16, 10)), (0, 6))
    return im


def mound(final=False, home=False):
    im = blank()
    for y, x0, x1 in ((4, 5, 10), (5, 3, 12), (6, 2, 13), (7, 1, 14), (8, 1, 14), (9, 0, 15), (10, 0, 15), (11, 0, 15),
                      (12, 0, 15), (13, 0, 15), (14, 0, 15), (15, 0, 15)):
        rect(im, x0, y, x1, y, INK)
        if y > 4 : rect(im, x0 + 1, y, x1 - 1, y, DIRT)
    rect(im, 5, 5, 10, 5, DIRT_L); rect(im, 3, 6, 5, 6, DIRT_L); rect(im, 2, 7, 2, 8, DIRT_L)
    rect(im, 13, 9, 14, 15, DIRT_D); rect(im, 1, 15, 14, 15, DIRT_D)
    rect(im, 5, 8, 10, 8, INK); rect(im, 4, 9, 11, 9, INK); rect(im, 3, 10, 12, 15, INK)      # (el agujero)
    if final:
        c, l = (GREEN, GREEN_L) if home else (RED, RED_L)
        rect(im, 11, 0, 11, 5, INK); rect(im, 12, 0, 15, 2, c); rect(im, 12, 0, 15, 0, l)     # (el banderín)
    if home:
        face = Image.open(os.path.join(GUMMY, 'gummy.png')).convert('RGBA')
        for y in range(4, 11):
            for x in range(4, 12):
                im.putpixel((x, y + 5), face.getpixel((x, y)))
        rect(im, 4, 9, 11, 9, TAN); rect(im, 4, 9, 6, 9, TAN_L)
    return im


YEL, YEL_L, YEL_D = (244, 186, 60, 255), (255, 228, 128, 255), (184, 118, 40, 255)


def popblock(full):
    im = blank()
    c, l, d = (YEL, YEL_L, YEL_D) if full else (DIRT, DIRT_L, DIRT_D)
    rect(im, 0, 0, 15, 15, INK); rect(im, 1, 1, 14, 14, c)
    rect(im, 1, 1, 14, 1, l); rect(im, 1, 1, 1, 14, l); rect(im, 2, 14, 14, 14, d); rect(im, 14, 2, 14, 14, d)
    if full:
        for i in range(4): rect(im, 7 - i, 4 + i, 8 + i, 4 + i, INK)                 # (la flecha: el objeto sale por arriba)
        rect(im, 6, 8, 9, 11, INK)
    else: rect(im, 4, 7, 11, 8, d)
    return im


BLUE, BLUE_L, BLUE_D = (52, 112, 200, 255), (120, 176, 244, 255), (34, 70, 140, 255)


def turnarrow(b):
    im = blank()
    rect(im, 7, 12, 8, 15, INK)                                                      # (el poste)
    rect(im, 1, 3, 14, 12, INK); rect(im, 2, 4, 13, 11, BLUE); rect(im, 2, 4, 13, 4, BLUE_L); rect(im, 2, 11, 13, 11, BLUE_D)
    x = 4 + b
    rect(im, x, 7, x + 3, 8, WHITE)
    for i in range(3): rect(im, x + 4 + i, 5 + i, x + 4 + i, 10 - i, WHITE)
    return im


def popspikes(on):
    im = blank()
    rect(im, 0, 14, 15, 15, INK); rect(im, 1, 14, 14, 14, STEEL)
    for x in (2, 5, 9, 12): rect(im, x, 14, x + 1, 14, RED_L if on else STEEL_L)
    return im


SHEETS = {'plate/plate-Sheet.png': lambda: sheet([plate(False), plate(True)]),
          'trailgummy/trailgummy-Sheet.png': lambda: sheet([peek(), explorer('gummy'), explorer('gummy1', 1), explorer('gummy1'), explorer('gummy2')]),
          'trailgummy/burrow-Sheet.png': lambda: sheet([mound(), mound(True), mound(True, True)]),
          'popblock/popblock-Sheet.png': lambda: sheet([popblock(True), popblock(False)]),
          'turnarrow/turnarrow-Sheet.png': lambda: sheet([turnarrow(0), turnarrow(1)]),
          '../traps/popspikes/popspikes-Sheet.png': lambda: sheet([popspikes(False), popspikes(True)])}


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
            path = os.path.normpath(os.path.join(OUT, name))
            os.makedirs(os.path.dirname(path), exist_ok=True)
            im.save(path); print('  ' + os.path.relpath(path, ROOT))
    os.makedirs(PREV, exist_ok=True)
    prev.save(os.path.join(PREV, 'vista_previa.png'))
    print('vista previa: ' + os.path.join(PREV, 'vista_previa.png'))


if __name__ == '__main__': main()
