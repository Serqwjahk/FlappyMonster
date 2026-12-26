#!/usr/bin/env python3
"""El APLASTADOR (types/mechanisms/crusher.lua; docs/design/puzzle-rooms.md § 5): un cubo amarillo de cara feliz con una
flecha en la barriga que dice hacia dónde sale lanzado. Pocos colores, planos.

    crusher-Sheet.png   6 cuadros de 16x16: feliz, empujado, furioso A, furioso B, atascado, apretando (un imán tira y alguien lo aguanta)
    arrow-Sheet.png     4 cuadros de 8x8: derecha, izquierda, arriba, abajo
    twin-Sheet.png      3 cuadros de 16x20: lo que lleva puesto un GEMELO (gorro y bufanda de punto), un color por pareja: rojo, verde, morado.
                        Se dibuja encima del cubo, con los 4 px de arriba asomando
    flake.png           8x8: el copo del jersey, en la barriga del gemelo que no tiene Activador (no sale lanzado: sin flecha)
y lo del reinicio de sala (types/mechanisms/roomreset.lua, src/ui/RoomWipe.lua):
    mechanisms/roomreset/roomreset-Sheet.png   2 cuadros de 16x16: el botón (un poste con la flecha en redondo), y pulsado
    mechanisms/roomreset/mark.png              8x8: la flecha en redondo, para la etiqueta de ARRIBA
    ui/transition/crushers.png                 3 cuadros de 16x16: los bloques que cierran la pantalla (cara, liso A, liso B)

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


def pressing():
    """Ojos apretados (> <), dientes apretados y una gota de sudor: hace fuerza"""
    im = cube(CALM)
    put(im, [(2, 2), (3, 2), (4, 3), (3, 4), (2, 4), (13, 2), (12, 2), (11, 3), (12, 4), (13, 4)], INK)
    put(im, rect(6, 4, 9, 5), INK); put(im, [(6, 4), (8, 4), (7, 5), (9, 5)], WHITE)
    put(im, [(14, 6), (14, 7), (13, 7)], (150, 214, 246, 255)); put(im, [(14, 8)], (92, 160, 224, 255))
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


ROUND = ['..###.#.',
         '.#...##.',
         '#...###.',
         '#.......',
         '#.....#.',
         '.#...#..',
         '..###...',
         '........']


def round_arrow(c):
    im = Image.new('RGBA', (8, 8))
    for y, row in enumerate(ROUND):
        for x, ch in enumerate(row):
            if ch == '#': im.putpixel((x, y), c)
    return im


def button(down):
    """Un poste corto con una placa: la flecha en redondo; pulsado, la placa baja un píxel y se enciende"""
    im = Image.new('RGBA', (16, 16))
    put(im, rect(6, 12, 9, 15), INK); put(im, rect(7, 12, 8, 15), CALM['d'])
    put(im, rect(4, 15, 11, 15), INK)
    y0 = 1 if down else 0
    put(im, rect(2, y0, 13, y0 + 11), INK)
    put(im, rect(3, y0 + 1, 12, y0 + 10), (70, 196, 168, 255) if down else (44, 142, 132, 255))
    put(im, rect(3, y0 + 1, 12, y0 + 1), (150, 236, 206, 255) if down else (92, 196, 174, 255))
    im.alpha_composite(round_arrow(WHITE), (4, y0 + 3))
    return im


NIGHT = {'b': (134, 78, 48, 255), 'l': (172, 108, 62, 255), 'd': (94, 50, 40, 255), 'p': (134, 78, 48, 255)}


def wall(face):
    im = Image.new('RGBA', (16, 16), INK)
    for y in range(1, 15):
        for x in range(1, 15):
            im.putpixel((x, y), NIGHT['l'] if y == 1 or x == 1 else NIGHT['d'] if y == 14 or x == 14 else NIGHT['b'])
    if face == 1:
        for x in (4, 10): put(im, rect(x, 5, x + 1, 8), INK)
        put(im, [(6, 10), (9, 10), (7, 11), (8, 11)], INK)
    if face == 2:
        for x, y in ((3, 3), (12, 3), (3, 12), (12, 12)): put(im, [(x, y)], NIGHT['d'])
    return im


WOOL = [((206, 54, 62, 255), (244, 112, 104, 255), (130, 28, 50, 255)),
        ((46, 150, 98, 255), (116, 206, 138, 255), (24, 92, 76, 255)),
        ((136, 82, 188, 255), (190, 142, 232, 255), (84, 44, 128, 255))]
FUR, FUR_D = (255, 250, 236, 255), (206, 214, 232, 255)


def twin(wool):
    """Gorro (borla, lana y vuelta de pelo) y bufanda con la punta colgando; las filas van 4 px por encima del cubo"""
    b, l, d = wool
    im = Image.new('RGBA', (16, 20))
    put(im, rect(4, 1, 11, 4), INK); put(im, rect(6, 0, 9, 0), INK); put(im, rect(2, 3, 13, 4), INK); put(im, rect(3, 2, 12, 2), INK)
    put(im, rect(4, 2, 11, 3), b); put(im, rect(3, 3, 12, 3), b); put(im, rect(4, 2, 6, 2), l); put(im, [(3, 3)], l); put(im, [(11, 2), (11, 3), (12, 3)], d)
    put(im, rect(6, 0, 9, 1), FUR); put(im, rect(6, 1, 9, 1), FUR_D); put(im, [(5, 0), (10, 0)], (0, 0, 0, 0))
    put(im, rect(1, 4, 14, 5), FUR); put(im, rect(1, 5, 14, 5), FUR_D); put(im, [(0, 4), (0, 5), (15, 4), (15, 5)], INK)
    put(im, rect(0, 10, 15, 11), b); put(im, rect(1, 10, 11, 10), l); put(im, rect(0, 11, 11, 11), d); put(im, [(0, 10), (15, 10), (15, 11)], INK)
    put(im, rect(12, 10, 14, 15), b); put(im, rect(12, 11, 12, 15), l); put(im, rect(14, 11, 14, 15), d)
    put(im, [(12, 16), (14, 16)], b)
    return im


FLAKE = ['...#....',
         '.#.#.#..',
         '..###...',
         '###.###.',
         '..###...',
         '.#.#.#..',
         '...#....',
         '........']


def flake():
    im = Image.new('RGBA', (8, 8))
    for y, row in enumerate(FLAKE):
        for x, ch in enumerate(row):
            if ch == '#': im.putpixel((x, y), WHITE)
    return im


MOTE = ['........', '...o....', '..oYo...', '.oYWYo..', 'oYWWWYo.', '.oYWYo..', '..oYo...', '...o....']


def mote():
    """la mota de polvo de estrellas: la lleva en la barriga el que solo mueve el polvo"""
    im = Image.new('RGBA', (8, 8))
    pal = {'o': (74, 62, 112, 255), 'Y': (255, 226, 138, 255), 'W': (255, 255, 255, 255)}
    for y, row in enumerate(MOTE):
        for x, ch in enumerate(row):
            if ch in pal: im.putpixel((x, y), pal[ch])
    return im


def strip(frames):
    w, h = frames[0].size
    im = Image.new('RGBA', (w * len(frames), h))
    for i, f in enumerate(frames): im.paste(f, (i * w, 0))
    return im


def main():
    a = arrow()
    arrows = strip([a, a.transpose(Image.FLIP_LEFT_RIGHT), a.transpose(Image.ROTATE_90), a.transpose(Image.ROTATE_270)])
    frames = [happy(), pushed(), mad(False), mad(True), stuck(), pressing()]
    body = strip(frames)
    os.makedirs(PREV, exist_ok=True)
    k = 8
    prev = Image.new('RGBA', (6 * 16 * k + 7 * 16, 2 * 16 * k + 48), (60, 80, 60, 255))
    for i, f in enumerate(frames):
        for row in range(2):
            g = f.copy()
            if row or i in (2, 3): g.alpha_composite(arrows.crop((8 * (i % 4), 0, 8 * (i % 4) + 8, 8)), (4, 7))
            elif i: g.alpha_composite(arrows.crop((0, 0, 8, 8)), (4, 7))
            else: g.alpha_composite(arrows.crop((0, 0, 8, 8)), (4, 7))
            g = g.resize((16 * k, 16 * k), Image.NEAREST)
            prev.alpha_composite(g, (16 + i * (16 * k + 16), 16 + row * (16 * k + 16)))
    prev.save(os.path.join(PREV, 'vista_previa.png'))
    twins = [twin(w) for w in WOOL]
    prev = Image.new('RGBA', (6 * 16 * k + 7 * 16, 3 * 20 * k + 64), (150, 180, 206, 255))
    for i, f in enumerate(frames):
        for row, tw in enumerate(twins):
            g = Image.new('RGBA', (16, 20)); g.paste(f, (0, 4))
            g.alpha_composite(flake() if i in (0, 4) else arrows.crop((8 * (i % 4), 0, 8 * (i % 4) + 8, 8)), (4, 11))
            g.alpha_composite(tw)
            prev.alpha_composite(g.resize((16 * k, 20 * k), Image.NEAREST), (16 + i * (16 * k + 16), 16 + row * (20 * k + 16)))
    prev.save(os.path.join(PREV, 'gemelos.png'))
    if '--apply' in sys.argv:
        os.makedirs(OUT, exist_ok=True)
        body.save(os.path.join(OUT, 'crusher-Sheet.png')); arrows.save(os.path.join(OUT, 'arrow-Sheet.png'))
        strip(twins).save(os.path.join(OUT, 'twin-Sheet.png')); flake().save(os.path.join(OUT, 'flake.png'))
        mote().save(os.path.join(OUT, 'mote.png'))
        base = os.path.join(ROOT, 'assets/images')
        os.makedirs(os.path.join(base, 'mechanisms/roomreset'), exist_ok=True)
        strip([button(False), button(True)]).save(os.path.join(base, 'mechanisms/roomreset/roomreset-Sheet.png'))
        round_arrow((255, 217, 102, 255)).save(os.path.join(base, 'mechanisms/roomreset/mark.png'))
        strip([wall(1), wall(0), wall(2)]).save(os.path.join(base, 'ui/transition/crushers.png'))
        print('escrito', OUT)


if __name__ == '__main__': main()
