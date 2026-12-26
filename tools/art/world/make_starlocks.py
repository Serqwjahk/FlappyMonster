#!/usr/bin/env python3
# tools/art/world/make_starlocks.py
# LAS ESCLUSAS ESTELARES (los dos niveles de puzles de la Isla Estelar; docs/design/puzzle-rooms-starway.md) y el GRAN TELESCOPIO del
# Observatorio (8-3), por el que se entra. Decoraciones de src/world/decorations/types/starlocks_set.lua:
#   hanging_gauge   un manómetro que cuelga de su tubería: la aguja tiembla (3 cuadros)
#   lock_wheel      la rueda de una esclusa, en su pedestal
#   moored_buoy     una boya amarrada con su cadena, que flota en el aire ligero (se mece)
#   launch_pad      un cohete pequeño en su plataforma
#   moon_flag       la bandera del Gummy, clavada en el suelo (ondea, 3 cuadros)
#   great_telescope       el gran telescopio, por delante: `great_telescope` (el marco: los bordes, los aros, la lente y el soporte),
#                         `great_telescope_side` (el costado, que se abre al entrar) y `great_telescope_in` (su interior, por detrás).
#     Las tres del mismo tamaño y en su sitio: 14 casillas de ancho; el tubo son 12 x 4 casillas, desde x = 8, y = 4 del dibujo.
# Arte a 1x (1 casilla = 16 px), con las piezas de make_frozen_coast_decor.py y los colores de la isla (make_starway_decor.py).
#   sin nada    solo la vista previa: ~/FlappyMonster_pruebas/puzles_estelar/decoracion.png
#   --apply     escribe las imágenes y registra sus animaciones (no pisa: --force)
#     ~/.venvs/fm-music/bin/python tools/art/world/make_starlocks.py [--apply [--force]]
import math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
_argv, sys.argv = sys.argv, sys.argv[:1]          # (los módulos importados leen sys.argv al importarse)
from make_frozen_coast_decor import Canvas, poly, stroke, R, AND, U, pad, ell, rgb, line
from make_jungle_decor import m
sys.argv = _argv
from PIL import Image

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
DECO = 'assets/images/world/decorations/starlocks/'
pal = lambda s: tuple(rgb(c) for c in s.split())
MET = pal('2a2840 4a4a68 76769a a8a8c8')
MET_D = pal('1e1c30 34324c 4a4a68 66668a')
GLD = pal('6a4a1a b08a3a e8c860 fff0b0')
BRASS = pal('3e2a18 7a5428 b8843a e8bc62')
BRASS_D = pal('2a1c14 4c341e 6e4c26 8e6632')
CRY = pal('3c3466 5a5090 7a70b4 c4bee8')
RED = pal('4a1428 8a2a4a c84a6a f08aa0')
CYAN = pal('164a5c 2a8296 5cc4d2 c4f2f4')
WHITE = pal('5a5a80 b0b0d0 dcdcf0 ffffff')
GUM = pal('1f4a2a 3e8a44 6ec25a b4ec8a')
DARK = pal('100e1e 16142a 1c1a34 24213e')
SOLID = lambda c: (c, c, c, c)


def rgba(c): return c if len(c) == 4 else c + (255,)
def ring(cx, cy, r, w): return lambda x, y: (r - w) ** 2 <= (x - cx) ** 2 + (y - cy) ** 2 <= r * r + r * 0.6


def gauge(f):
    c = Canvas(22, 36)
    c.part(R(9, 0, 12, 14), MET_D, 0.4)                                              # la tubería
    c.part(R(7, 4, 14, 7), MET, 0.5)                                                 # su abrazadera
    c.part(ell(10.5, 24, 10, 10), BRASS, 0.3)
    c.part(ell(10.5, 24, 7.4, 7.4), WHITE, 0.9)
    for a in range(-120, 121, 40):                                                   # las marcas
        x, y = 10.5 + 5.7 * math.sin(math.radians(a)), 24 - 5.7 * math.cos(math.radians(a))
        c.dot(round(x), round(y), RED[1] if a >= 80 else MET[1])
    a = math.radians((-58, -44, -52)[f])
    for k in range(6): c.dot(round(10.5 + k * math.sin(a)), round(24 - k * math.cos(a)), RED[1])
    c.dot(10, 24, BRASS[0]); c.dot(11, 24, BRASS[0])
    return pad(c.image())


def wheel():
    c = Canvas(34, 38)
    c.part(poly([(12, 37), (14, 22), (19, 22), (21, 37)]), MET_D, 0.4)
    c.part(R(8, 34, 25, 37), MET, 0.5)
    c.part(ring(16.5, 15, 14, 3.4), RED, 0.35)
    for a in (0, 60, 120):
        dx, dy = 11 * math.cos(math.radians(a + 15)), 11 * math.sin(math.radians(a + 15))
        c.part(m(stroke(line(16.5 - dx, 15 - dy, 16.5 + dx, 15 + dy), lambda t: 1.2)), RED, 0.4)
    c.part(ell(16.5, 15, 3.6, 3.6), GLD, 0.4)
    c.dot(16, 15, GLD[0]); c.dot(17, 15, GLD[0])
    return pad(c.image())


def buoy():
    c = Canvas(24, 66)
    for i in range(9):                                                               # la cadena
        y = 28 + i * 4
        if i % 2: c.part(R(11, y, 12, y + 3), SOLID(MET[2]), 0.5)
        else: c.part(AND(R(10, y, 13, y + 3), lambda x, yy, y=y: not (x in (11, 12) and yy in (y + 1, y + 2))), SOLID(MET[3]), 0.6)
    c.part(R(6, 62, 17, 65), MET_D, 0.5)
    c.part(ell(11.5, 18, 11, 9.4), RED, 0.35)
    c.part(AND(ell(11.5, 18, 11, 9.4), R(0, 16, 23, 20)), WHITE, 0.5)
    c.part(R(9, 5, 14, 9), MET, 0.5)
    c.part(poly([(11.5, -1), (13.2, 2.2), (16.5, 2.6), (14, 4.8), (14.8, 8), (11.5, 6.2), (8.2, 8), (9, 4.8), (6.5, 2.6), (9.8, 2.2)]), GLD, 0.7)
    return pad(c.image())


def rocket():
    c = Canvas(66, 88)
    # la torre de servicio
    for x in (50, 60): c.part(R(x, 14, x + 2, 82), MET, 0.5)
    for i in range(6): 
        y = 16 + i * 11
        c.part(m(stroke(line(51, y + (0 if i % 2 else 10), 61, y + (10 if i % 2 else 0)), lambda t: 0.8)), MET_D, 0.5)
        c.part(R(49, y - 1, 63, y), MET_D, 0.6)
    c.part(R(34, 40, 52, 42), MET, 0.6)                                              # la pasarela
    # la plataforma
    c.part(R(4, 82, 63, 87), MET, 0.6)
    for x in range(6, 62, 8): c.dot(x, 85, MET[0]); c.dot(x + 1, 85, MET[0])
    # el cohete: aletas, tobera, cuerpo, morro, ojo de buey
    c.part(poly([(12, 60), (2, 72), (2, 81), (14, 76)]), RED, 0.4); c.part(poly([(35, 60), (45, 72), (45, 81), (33, 76)]), RED, 0.4)
    c.part(poly([(18, 74), (29, 74), (32, 81), (15, 81)]), MET_D, 0.4)
    body = AND(ell(23.5, 46, 14, 44), R(0, 18, 60, 74))
    c.part(body, WHITE, 0.3)
    c.part(AND(ell(23.5, 46, 14, 44), R(0, 0, 60, 18)), RED, 0.3)
    c.part(AND(body, R(0, 62, 60, 65)), RED, 0.3)
    c.part(ell(23.5, 38, 7, 7), BRASS, 0.4); c.part(ell(23.5, 38, 4.8, 4.8), CYAN, 0.3)
    for x, y in ((21, 36), (22, 35), (21, 37)): c.dot(x, y, CYAN[3])
    for y in (52, 57): 
        for x in (14, 23, 32): c.dot(x, y, WHITE[0])
    return pad(c.image())


def flag(f):
    c = Canvas(26, 36)
    c.part(R(3, 0, 5, 35), MET, 0.5); c.dot(4, 0, GLD[2])
    top = lambda x: 2 + round(1.4 * math.sin((x - 6) * 0.42 + f * 2.09))
    c.part(lambda x, y: 6 <= x <= 24 and top(x) <= y <= top(x) + 14, CYAN, 0.35)
    dy = top(15) - 2                                                                  # la cara del Gummy
    c.part(lambda x, y: ell(15, 10 + dy, 5, 4.4)(x, y), GUM, 0.5)
    for x in (13, 17): c.dot(x, 9 + dy, GUM[0]); c.dot(x, 10 + dy, GUM[0])
    for x in (14, 15, 16): c.dot(x, 12 + dy, GUM[0])
    c.part(R(1, 34, 7, 35), MET_D, 0.5)
    return pad(c.image())


# ── El gran telescopio ───────────────────────────────────────────────────────────
W, H, X0, X1, Y0, Y1 = 224, 116, 8, 199, 4, 67                                       # (el tubo)
RINGS = (38, 100, 162)                                                                # (dónde empiezan sus aros; 7 px)


def shade(y, tones=BRASS):
    """El latón de un cilindro tumbado: contorno, brillo arriba, y cada vez más oscuro hacia abajo"""
    k = (y - Y0) / (Y1 - Y0)
    if y in (Y0, Y1): return tones[0]
    if k < 0.08: return tones[2]
    if k < 0.24: return tones[3] if k < 0.17 or y % 2 == 0 else tones[2]
    if k < 0.62: return tones[2]
    if k < 0.70: return tones[2] if y % 2 else tones[1]
    return tones[1]


def telescope():
    """(el marco, el costado): el marco tapa los ladrillos (la fila de arriba, la de abajo y el fondo); el costado, el hueco"""
    frame, side = Image.new('RGBA', (W, H)), Image.new('RGBA', (W, H))
    hole = lambda x, y: 24 <= x and Y0 + 16 <= y <= Y1 - 16
    def put(x, y, c, both=False):
        if not (0 <= x < W and 0 <= y < H): return
        (side if hole(x, y) else frame).putpixel((x, y), rgba(c))
    for y in range(Y0, Y1 + 1):
        for x in range(X0, X1 + 1): put(x, y, shade(y))
    for y in (Y0 + 21, Y0 + 47):                                                      # las juntas de la chapa, con sus remaches
        for x in range(X0 + 8, X1 - 6):
            put(x, y, BRASS[1])
            if x % 12 == 4: put(x, y + 2, BRASS[0]); put(x, y + 1, BRASS[3])
    for x0 in RINGS:                                                                  # los aros: sobresalen dos píxeles
        for x in range(x0, x0 + 7):
            for y in range(Y0 - 2, Y1 + 3):
                edge = x in (x0, x0 + 6) or y in (Y0 - 2, Y1 + 2)
                put(x, y, BRASS[0] if edge else shade(min(max(y, Y0 + 1), Y1 - 1), (BRASS[0], BRASS[1], BRASS[3], rgb('fce8a8')) if x < x0 + 4 else BRASS))
    # la lente, a la izquierda: el cristal que asoma y su aro
    for y in range(Y0 + 4, Y1 - 3):
        k = (y - (Y0 + Y1) / 2) / 28.5
        w = round(5 * math.sqrt(max(0, 1 - k * k)))
        for x in range(8 - w, 9): put(x, y, CYAN[0] if x == 8 - w else (CYAN[3] if k < -0.35 and x < 7 else CYAN[2] if k < 0.35 else CYAN[1]))
    for x in range(8, 23):
        for y in range(Y0 - 4, Y1 + 5):
            edge = x in (8, 22) or y in (Y0 - 4, Y1 + 4)
            put(x, y, BRASS[0] if edge else shade(min(max(y, Y0 + 1), Y1 - 1), (BRASS[0], BRASS[1], BRASS[3], rgb('fce8a8')) if 9 <= x < 13 else BRASS))
    # la boca, a la derecha: el tubo está abierto, y dentro está oscuro
    cx, cy, rx, ry = X1 + 1, (Y0 + Y1) / 2, 9, 35.5
    for y in range(H):
        for x in range(X1 - 12, W):
            d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            if d <= 1:
                di = ((x - cx - 0.5) / (rx - 3)) ** 2 + ((y - cy) / (ry - 4)) ** 2
                if di <= 1: c = DARK[1] if x < cx - 1 else DARK[0]
                elif d > 0.84: c = BRASS[0]
                else: c = rgb('fce8a8') if y < cy - 14 else BRASS[3] if y < cy + 6 else BRASS[2]
                put(x, y, c)
    # el soporte: de la barriga del tubo a la pared de la torre
    c = Canvas(W, H)
    c.part(m(stroke(line(150, 70, 202, 110), lambda t: 2.6)), BRASS_D, 0.4)
    c.part(R(136, 68, 166, 72), BRASS_D, 0.5)
    c.part(ell(150, 73, 4.5, 4.5), BRASS, 0.5)
    under = c.image()
    for y in range(Y1 + 1, H):
        for x in range(0, X1 + 1):
            p = under.getpixel((x, y))
            if p[3] and not frame.getpixel((x, y))[3]: frame.putpixel((x, y), p)
    # unas constelaciones grabadas en el costado, para que se lea «telescopio de observatorio»
    for pts in (((58, 40), (66, 33), (74, 37), (83, 30), (88, 41)), ((118, 32), (126, 40), (136, 37), (144, 43), (150, 33))):
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            n = max(abs(bx - ax), abs(by - ay))
            for i in range(0, n + 1, 2): put(round(ax + (bx - ax) * i / n), round(ay + (by - ay) * i / n), BRASS[1])
        for x, y in pts:
            for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)): put(x + dx, y + dy, rgb('fce8a8') if dx == dy == 0 else BRASS[3])
    return frame, side


def inside():
    """Lo que se ve al entrar: la chapa por dentro, con sus costillas, más clara hacia la boca"""
    im = Image.new('RGBA', (W, H))
    for x in range(24, X1 + 1):
        for y in range(Y0 + 16, Y1 - 15):
            rib = (x - 24) % 32
            c = BRASS_D[0] if rib == 0 else BRASS_D[2] if rib in (1, 2) else BRASS_D[1]
            if rib > 2 and (y == Y0 + 16 or y == Y1 - 16): c = BRASS_D[0]
            if rib in (6, 28) and y in (Y0 + 20, Y1 - 20): c = BRASS_D[3]
            if x > X1 - 28 and rib > 2 and (x + y) % (2 if x > X1 - 14 else 4) == 0: c = BRASS_D[2]
            im.putpixel((x, y), rgba(c))
    # LA PUERTA a la que apunta (el cartel lo dice): una escotilla redonda por arriba, con las estrellas al otro lado. Está donde la salida (la 3.ª casilla del tubo)
    x0, x1, y0, y1 = 38, 57, Y0 + 17, Y1 - 16
    top = [6, 4, 3, 2, 1, 1]                                                          # (la curva de arriba, a escalones)
    for y in range(y0, y1 + 1):
        cut = top[y - y0] if y - y0 < len(top) else 0
        for x in range(x0 + cut, x1 - cut + 1):
            e = min(x - x0 - cut, x1 - cut - x, y - y0)
            deep = (y - y0) / (y1 - y0)
            c = BRASS[0] if e == 0 else (rgb('fce8a8') if x < x0 + 8 or y < y0 + 4 else BRASS[3]) if e == 1 else BRASS[1] if e == 2 else rgb('16163c') if deep < .4 else rgb('2a2468') if deep < .7 else rgb('4a3a94')
            im.putpixel((x, y), rgba(c))
    for x, y, c in ((44, 8, 'ffffff'), (51, 11, 'c4bcf0'), (47, 15, 'c4bcf0'), (43, 20, 'ffffff'), (52, 21, 'ffffff'), (49, 26, 'c4bcf0')): im.putpixel((x, y0 + y), rgba(rgb(c)))
    for x, y in ((48, 9), (47, 10), (48, 10), (49, 10), (48, 11)): im.putpixel((x, y0 + y - 2), rgba(CYAN[3] if (x, y) == (48, 10) else CYAN[2]))
    for y in range(y0 + 7, y1 + 1):                                                   # (su luz en la chapa de al lado)
        for x in (x0 - 2, x1 + 2, x1 + 4):
            if (x + y) % 2 == 0 and im.getpixel((x, y))[3]: im.putpixel((x, y), rgba(BRASS_D[3]))
    return im


def strip(frames):
    out = Image.new('RGBA', (sum(f.width for f in frames), frames[0].height))
    for i, f in enumerate(frames): out.paste(f, (i * f.width, 0))
    return out


if __name__ == '__main__':
    frame, side = telescope()
    pieces = [('hanging_gauge', strip([gauge(f) for f in range(3)]), 3, 3), ('lock_wheel', wheel(), None, None), ('moored_buoy', buoy(), None, None),
              ('launch_pad', rocket(), None, None), ('moon_flag', strip([flag(f) for f in range(3)]), 3, 5),
              ('great_telescope', frame, None, None), ('great_telescope_side', side, None, None), ('great_telescope_in', inside(), None, None)]
    name = lambda n, count: DECO + n + ('-Sheet' if count else '') + '.png'
    if '--apply' in sys.argv:
        for n, im, count, _ in pieces:
            full = os.path.join(REPO, name(n, count)); os.makedirs(os.path.dirname(full), exist_ok=True)
            if os.path.exists(full) and '--force' not in sys.argv: print('ya existe, no se toca (--force):', n)
            else: im.save(full); print(name(n, count), im.size)
        sys.path.insert(0, os.path.join(REPO, 'tools', 'anim'))
        from common import add_anims
        print('animaciones nuevas:', add_anims('world/decorations/starlocks', [(n, name(n, count), im.width // count if count else None, {'fps': fps} if fps else None) for n, im, count, fps in pieces]))
    out = os.path.expanduser('~/FlappyMonster_pruebas/puzles_estelar'); os.makedirs(out, exist_ok=True)
    K = 5; bg = Image.new('RGBA', (W * K + 40, 88 * K + 2 * (H * K + 20) + 60), (38, 34, 74, 255)); x = 20
    for n, im, _, _ in pieces[:5]:
        big = im.resize((im.width * K, im.height * K), 0); bg.alpha_composite(big, (x, 20 + 90 * K - big.height)) if x + big.width < bg.width else None; x += big.width + 20
    y = 90 * K + 30
    for layers in ((pieces[7][1], pieces[5][1], pieces[6][1]), (pieces[7][1], pieces[5][1])):
        for im in layers: bg.alpha_composite(im.resize((W * K, H * K), 0), (20, y))
        y += H * K + 10
    bg.convert('RGB').save(os.path.join(out, 'decoracion.png')); print(bg.size)
