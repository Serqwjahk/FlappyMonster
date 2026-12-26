#!/usr/bin/env python3
# tools/art/world/make_belfry.py
# EL CAMPANARIO HUNDIDO (los dos niveles de puzles de las Cuevas; docs/design/puzzle-rooms-caves.md): un campanario que se tragó la
# cueva. Decoraciones de src/world/decorations/types/belfry_set.lua:
#   belfry_frame   el armazón de vigas con una campana vieja colgada y otra soga cortada (al fondo, 5 casillas y media)
#   belfry_top     lo alto de la torre asomando de la roca: su tejadillo, el arco y una campana rajada (la entrada, en 7-1)
#   broken_bell    una campana caída, rajada, con verdín
#   cut_rope       una soga cortada que cuelga del techo (se mece)
# y la Campana del Eco COLGADA (types/mechanisms/echobell: la que no tiene suelo debajo), con la misma campana de siempre:
#   assets/images/mechanisms/echobell/hung-Sheet.png (3 cuadros 16x20: el yugo, sin los postes) y rope.png (16x16: sus dos sogas, hasta el techo)
# Arte a 1x (1 casilla = 16 px), con las piezas y los colores de make_frozen_coast_decor.py.
#   sin nada    solo la vista previa: ~/FlappyMonster_pruebas/puzles_cuevas/decoracion.png
#   --apply     escribe las imágenes y registra sus animaciones (no pisa: --force)
#     ~/.venvs/fm-music/bin/python tools/art/world/make_belfry.py [--apply [--force]]
import os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
_argv, sys.argv = sys.argv, sys.argv[:1]          # (los módulos importados leen sys.argv al importarse)
from make_frozen_coast_decor import Canvas, poly, stroke, R, AND, U, minus, pad, ell, rgb, line, WOOD, WOOD_D, ROPE, KELP
from make_jungle_decor import m
import make_echo_bell as EB
sys.argv = _argv
from PIL import Image

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
DECO, BELL = 'assets/images/world/decorations/belfry/', 'assets/images/mechanisms/echobell/'
BRONZE = (rgb('3a2410'), rgb('84542a'), rgb('b0803c'), rgb('dcb464'))          # (más apagada que la del Eco: no es una campana que suene)
VERDI = (rgb('2e5a50'), rgb('4c8674'), rgb('74ac92'))
STONE = (rgb('2c2830'), rgb('4a444e'), rgb('6a6270'), rgb('8c8492'))
STONE_D = (rgb('201c24'), rgb('342f38'), rgb('4a444e'), rgb('605866'))
DARK = (rgb('120f16'), rgb('1a161f'), rgb('1f1a25'), rgb('262030'))


def bell(cx, top, h, half):
    """La silueta de una campana: hombros redondos, talle, y el labio que se abre"""
    def r(t):
        if t < 0.18: return half * (0.30 + 0.9 * t)
        if t < 0.72: return half * (0.46 + 0.34 * (t - 0.18) / 0.54)
        return half * (0.80 + 0.20 * ((t - 0.72) / 0.28) ** 1.6)
    return lambda x, y: top <= y <= top + h and abs(x - cx) <= r((y - top) / h)


def verdigris(c, mask, spots):
    for x, y, k in spots:
        if mask(x, y): c.dot(x, y, VERDI[k])


def frame():
    c = Canvas(88, 62)
    # el muro caído del fondo
    for x0, x1, y0 in ((2, 13, 44), (14, 27, 51), (66, 77, 49), (76, 86, 41)): c.part(R(x0, y0, x1, 61), STONE_D, 0.6)
    for x, y in ((5, 49), (6, 49), (9, 55), (10, 55), (18, 56), (19, 56), (70, 54), (71, 54), (80, 47), (81, 47), (79, 55)): c.dot(x, y, STONE_D[0])
    # astillas donde iba el tejado, riostras, postes y la viga
    c.part(poly([(8, 7), (15, 7), (11, 0.5)]), WOOD_D, 0.5); c.part(poly([(73, 7), (80, 7), (78, 1.5)]), WOOD_D, 0.5)
    for x0, x1 in ((23, 36), (65, 52)): c.part(m(stroke(line(x0, 26, x1, 11), lambda t: 1.7)), WOOD_D, 0.5)
    c.part(R(17, 6, 22, 61), WOOD, 0.4); c.part(R(65, 6, 70, 61), WOOD, 0.4)
    c.part(R(7, 5, 81, 11), WOOD, 0.35)
    for x in (12, 13, 29, 30, 31, 47, 48, 59, 60, 74): c.dot(x, 8, WOOD[1])                                                 # vetas
    for y in (17, 18, 30, 31, 32, 44, 45, 53): c.dot(19, y, WOOD[1]); c.dot(68, y + 3 if y < 50 else y, WOOD[1])
    for x, y in ((19, 8), (68, 8)): c.part(R(x - 1, y - 1, x + 1, y + 1), STONE_D, 0.5)                                       # pernos
    # la campana que aún cuelga, con su yugo
    c.part(R(36, 12, 51, 15), WOOD_D, 0.5)
    c.part(U(R(39, 8, 40, 13), R(47, 8, 48, 13)), ROPE, 0.5)
    b = bell(43.5, 16, 25, 13)
    c.part(R(41, 40, 46, 45), BRONZE, 0.4)
    c.part(b, BRONZE, 0.35)
    for x in range(33, 55):
        if b(x, 34) and b(x - 1, 34) and b(x + 1, 34): c.dot(x, 34, BRONZE[1])
        if b(x, 24) and b(x - 1, 24) and b(x + 1, 24) and x % 2: c.dot(x, 24, BRONZE[1])
    verdigris(c, b, [(36, 38, 1), (37, 38, 1), (37, 39, 0), (38, 37, 2), (49, 30, 0), (50, 31, 0), (50, 32, 1), (51, 33, 0), (41, 19, 1), (42, 19, 2), (40, 20, 1), (52, 38, 0), (51, 39, 0)])
    # la soga cortada
    c.part(m(stroke(lambda t: (58 + 1.2 * (t > 0.6), 12 + 13 * t), lambda t: 0.9)), ROPE, 0.5)
    for x, y in ((57, 26), (59, 27), (61, 26)): c.dot(x, y, ROPE[2])
    return pad(c.image())


def tower():
    c = Canvas(58, 47)
    roof = poly([(29, 0), (53, 17), (5, 17)])
    c.part(R(28, 0, 30, 6), WOOD_D, 0.5)
    c.part(roof, WOOD, 0.4)
    for y in (7, 11, 15):
        for x in range(58):
            if roof(x, y) and roof(x - 1, y) and roof(x + 1, y): c.dot(x, y, WOOD[1])
    c.part(R(4, 17, 54, 20), STONE, 0.5)
    c.part(R(8, 20, 50, 46), STONE, 0.45)
    arch = U(R(18, 30, 40, 46), ell(29.5, 30, 11.5, 8.5))
    c.part(arch, DARK, 0.2)
    b = bell(29.5, 25, 17, 9)
    c.part(R(28, 22, 30, 25), ROPE, 0.5)
    c.part(b, BRONZE, 0.35)
    for x, y in ((31, 42), (31, 41), (32, 40), (31, 39), (31, 38), (32, 37), (33, 36), (32, 35)): c.dot(x, y, DARK[0])          # la raja
    verdigris(c, b, [(24, 40, 1), (25, 40, 0), (25, 39, 1), (35, 38, 0), (36, 39, 0), (27, 28, 1), (28, 28, 2)])
    for y in (25, 31, 37, 43):                                                                                               # sillares
        for x in range(9, 50):
            if not arch(x, y) and not arch(x - 1, y) and not arch(x + 1, y): c.dot(x, y, STONE[1])
    for x, y in ((13, 27), (13, 28), (13, 29), (11, 34), (11, 35), (15, 40), (45, 27), (45, 28), (47, 34), (47, 35), (44, 40), (44, 41)): c.dot(x, y, STONE[1])
    for x0, n in ((9, 6), (13, 3), (42, 4), (47, 8), (6, 2), (52, 3)):                                                         # algas de la cornisa
        c.part(m(stroke(line(x0, 20, x0 + 0.6, 20 + n), lambda t: 0.8)), KELP, 0.5)
    return pad(c.image())


def broken():
    c = Canvas(34, 25)
    # tumbada: la silueta de siempre, echada, con la boca hacia la derecha y un poco levantada
    up = bell(0, 0, 25, 11.5)
    lying = lambda x, y: up(y - 14 + (x - 3) * 0.14, x - 3)
    c.part(R(1, 11, 4, 16), BRONZE, 0.4)                                                                                     # (el asa)
    c.part(lying, BRONZE, 0.35)
    c.part(ell(28, 10.6, 3.2, 11), DARK, 0.2)
    for x, y in ((25, 4), (24, 5), (23, 5), (22, 6), (21, 6), (20, 7), (19, 9), (18, 9), (17, 8), (16, 9)): c.dot(x, y, DARK[0])   # la raja
    verdigris(c, lying, [(10, 8, 2), (11, 8, 1), (12, 7, 1), (8, 14, 1), (9, 15, 0), (13, 16, 1), (14, 17, 0), (21, 15, 1), (22, 16, 0)])
    c.part(AND(U(U(ell(8, 24, 8, 5), ell(22, 25, 11, 6)), ell(15, 25, 9, 4)), lambda x, y: y <= 24), STONE_D, 0.6)               # medio enterrada
    return pad(c.image())


def rope():
    c = Canvas(9, 40)
    c.part(m(stroke(lambda t: (4.5, 34 * t), lambda t: 1.3)), ROPE, 0.5)
    for y in range(2, 34, 4): c.dot(4, y, ROPE[1]); c.dot(5, y + 1, ROPE[1])
    for x, y in ((2, 37), (3, 36), (5, 38), (6, 36), (7, 37), (4, 37)): c.dot(x, y, ROPE[2])
    return pad(c.image())


def hung():
    """La Campana del Eco sin su arco: la misma campana (los mismos píxeles) bajo un yugo de madera"""
    out = Image.new('RGBA', (EB.W * 3, EB.H))
    for i, shift in enumerate((0, -1, 1)):
        f, clean = EB.frame(shift), EB.frame(shift)
        posts = {EB.STONE, EB.STONE_D, EB.STONE_L}
        for y in range(EB.H):
            for x in range(EB.W):
                p = f.getpixel((x, y))
                if p in posts or y == EB.H - 1: clean.putpixel((x, y), (0, 0, 0, 0))
        # (el contorno negro de los postes, que se quedaría suelto)
        for y in range(3, EB.H - 1):
            for x in (11, 12):
                if clean.getpixel((x, y)) == EB.OUTL and clean.getpixel((x - 1, y))[3] == 0: clean.putpixel((x, y), (0, 0, 0, 0))
        for x in range(1, 15):
            for y, k in ((0, 0), (1, 3 if x < 6 else 2), (2, 2 if x < 10 else 1), (3, 0)): 
                if 1 < x < 14 or y in (1, 2): clean.putpixel((x, y), (WOOD[k] + (255,))[:4] if len(WOOD[k]) == 3 else WOOD[k])
        out.paste(clean, (i * EB.W, 0))
    return out


def ropes():
    im = Image.new('RGBA', (16, 16))
    for x0 in (3, 11):
        for y in range(16):
            for d in range(2):
                c = ROPE[1] if (y + d * 2) % 4 == 0 else ROPE[3 if d == 0 else 2]
                im.putpixel((x0 + d, y), c if len(c) == 4 else c + (255,))
    return im


if __name__ == '__main__':
    pieces = [('belfry_frame', DECO + 'belfry_frame.png', frame()), ('belfry_top', DECO + 'belfry_top.png', tower()), ('broken_bell', DECO + 'broken_bell.png', broken()),
              ('cut_rope', DECO + 'cut_rope.png', rope()), (None, BELL + 'hung-Sheet.png', hung()), (None, BELL + 'rope.png', ropes())]
    if '--apply' in sys.argv:
        for _, path, im in pieces:
            full = os.path.join(REPO, path); os.makedirs(os.path.dirname(full), exist_ok=True)
            if os.path.exists(full) and '--force' not in sys.argv: print('ya existe, no se toca (--force):', path)
            else: im.save(full); print(path, im.size)
        sys.path.insert(0, os.path.join(REPO, 'tools', 'anim'))
        from common import add_anims
        print('animaciones nuevas:', add_anims('world/decorations/belfry', [(n, p, None, None) for n, p, _ in pieces if n]))
    out = os.path.expanduser('~/FlappyMonster_pruebas/puzles_cuevas'); os.makedirs(out, exist_ok=True)
    K = 6; W = max(sum(p[2].width * K + 24 for p in pieces[:3]), 900); bg = Image.new('RGBA', (W, 760), (58, 62, 82, 255)); x, y, h = 12, 12, 0
    for _, _, im in pieces:
        big = im.resize((im.width * K, im.height * K), 0)
        if x + big.width > W: x, y, h = 12, y + h + 16, 0
        bg.alpha_composite(big, (x, y)); x += big.width + 24; h = max(h, big.height)
    bg.convert('RGB').save(os.path.join(out, 'decoracion.png'))
