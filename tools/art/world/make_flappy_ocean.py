#!/usr/bin/env python3
# tools/art/world/make_flappy_ocean.py
# El OCÉANO de la campaña Flappy (docs/design/flappy-zone-6-ocean.md):
#   world/flappy/sea.png                el mar, 2 cuadros de 16x64 (alto: las olas lo levantan), se repite a lo ancho  (systems/FlightMud.lua)
#   world/flappy/leapfish-Sheet.png     el pez saltarín, 2 cuadros de 20x14, hacia la derecha                (traps/leapfish.lua)
#   world/flappy/waterspout-Sheet.png   la tromba, 3 cuadros de 28x16 que encajan en vertical · spoutfoot-Sheet.png su pie, 3 de 40x12 (traps/waterspout.lua)
#   world/flappy/cannonball-Sheet.png   5 cuadros de 12x12: dos de la bala, el estallido, dos del tablón     (traps/cannonball.lua)
#   world/flappy/gunboat-Sheet.png      el barco cañonero, 4 cuadros de 32x28: apuntar, abanico, arco, fogonazo; agua en y 22  (traps/gunboat.lua)
#   world/flappy/spray.png              320x320: lo que tapa la espuma ciega · spraygust-Sheet.png, 3 cuadros de 32x8 (mechanisms/whiteout.lua)
#   world/flappy/quarry.png             320x44: la costa de la isla fortaleza y su cantera                    (mechanisms/quarry.lua)
#   world/tiles/pillar_ocean.png, _cap, _under   los pilares, roca de mar con percebes y algas (tiles/types/pillar.lua), 64x64
# Todo a 1 px de arte = 1 px (el juego lo dibuja ×4).
#   ~/.venvs/fm-music/bin/python tools/art/world/make_flappy_ocean.py      (nada de esto está retocado a mano)
import math, random
from PIL import Image

W = 'assets/images/world/flappy/'
T = 'assets/images/world/tiles/'


def hx(c): return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


O = hx('16263f')                                                                     # contorno
FOAM, FOAM2 = hx('ffffff'), hx('c8ecf6')
S1, S2, S3, S4, S5 = [hx(c) for c in ('5cc0dc', '3498c8', '2478b0', '1a5c98', '124a80')]   # agua, de arriba abajo
RK = [hx(c) for c in ('2a2c3e', '4a4e62', '6c7084', '8e92a2', 'b4b8c0')]             # roca
WEED, WEEDL = hx('2e7a56'), hx('58b06c')
BARN, BARND = hx('f0e4cc'), hx('b49c84')
ML, MM, MD, MK = hx('d6dce8'), hx('949cb2'), hx('5e647e'), hx('343a52')              # metal
RL, RR, RD = hx('e88a6a'), hx('c04a40'), hx('7c2c34')                                # la chapa del Monstruo Malvado
WL, WM, WD = hx('d8a468'), hx('a87040'), hx('6c4430')                                # madera
YL, YM, YO = hx('fffbd8'), hx('ffd866'), hx('f0842c')


def new(w, h): return Image.new('RGBA', (w, h))


def save(im, path):
    im.save(path)
    print('escrito', path, im.size)


def put(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height: im.putpixel((int(x), int(y)), c)


def box(im, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1): put(im, x, y, c)


def outline(im, c=O):
    out, (w, h) = im.copy(), im.size
    for y in range(h):
        for x in range(w):
            if im.getpixel((x, y))[3] == 0 and any(0 <= x + dx < w and 0 <= y + dy < h and im.getpixel((x + dx, y + dy))[3] == 255
                                                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))): out.putpixel((x, y), c)
    return out


def sheet(fs):
    im = new(sum(f.width for f in fs), fs[0].height)
    x = 0
    for f in fs: im.paste(f, (x, 0)); x += f.width
    return im


def sea():
    fs = []
    for f in range(2):
        im = new(16, 64)
        for x in range(16):
            for y in range(64):
                im.putpixel((x, y), S1 if y < 4 else S2 if y < 10 else S3 if y < 20 else S4 if y < 36 else S5)
            crest = 1 if (x + f * 8) % 16 in (2, 3, 4, 5, 6) else 0
            im.putpixel((x, 0), FOAM); im.putpixel((x, 1), FOAM if crest else FOAM2)
            if crest: im.putpixel((x, 2), FOAM2)
            for y, a, c in ((4, 3, S1), (10, 5, S2), (20, 4, S3), (36, 5, S4)):           # (los cambios de color, dentados)
                if (x + f * 4 + y) % 8 < a: im.putpixel((x, y), c)
        for x0, y, n, c in ((3, 6, 4, FOAM2), (10, 13, 5, S1), (1, 17, 3, S1), (6, 27, 5, S2), (12, 33, 3, S2), (3, 46, 5, S3)):
            for k in range(n): im.putpixel(((x0 + k + f * 5) % 16, y), c)
        fs.append(im)
    save(sheet(fs), W + 'sea.png')


def fish():
    OR, ORL, ORD, BE = hx('f08a3c'), hx('ffc070'), hx('b8502c'), hx('fff0d4')
    fs = []
    for f in range(2):
        im = new(20, 14)
        for x in range(4, 18):
            h = 4.4 * math.sin(math.pi * min(1, (18 - x) / 13) ** .75) + .6
            for y in range(14):
                d = y - 6.5
                if abs(d) <= h: put(im, x, y, ORL if d < -h * .45 else BE if d > h * .35 else OR)
        for x in (8, 11):                                                                 # rayas
            for y in range(3, 9):
                if im.getpixel((x, y))[3]: put(im, x, y, ORD)
        up = 1 if f else 0
        for k in range(4):                                                                # cola
            for y in range(6 - k, 8 + k): put(im, 4 - k, y + (up if k > 1 else 0), OR if k < 3 else ORL)
        for k in range(3): put(im, 9 + k, 2 - (k == 1), ORD)
        put(im, 9, 9 + up, ORD); put(im, 10, 10 + up, ORD); put(im, 9, 10 + up, ORD)       # aleta
        put(im, 14, 5, FOAM); put(im, 15, 5, O); put(im, 15, 4, O); put(im, 14, 4, FOAM); put(im, 17, 8, O); put(im, 16, 8, O)
        fs.append(outline(im))
    save(sheet(fs), W + 'leapfish-Sheet.png')


def spout():
    fs = []
    for f in range(3):
        im = new(28, 16)
        for y in range(16):
            half = 9.6 + 1.4 * math.sin(2 * math.pi * y / 16 + f * 2.1)
            for x in range(28):
                d = (x - 13.5) / half
                if abs(d) > 1: continue
                band = (y * 1.0 + 4 * math.sqrt(max(0, 1 - d * d)) - f * 16 / 3) % 8          # bandas en espiral que suben
                c = FOAM if band < 1.6 else FOAM2 if band < 3 else S1 if d < .1 else S2
                if d > .62 and c not in (FOAM,): c = S3
                if abs(d) > .9: c = S4
                put(im, x, y, c)
        for (x, y) in ((1, 3), (26, 9), (2, 12)): put(im, x, (y - f * 5) % 16, FOAM2)
        fs.append(im)
    save(sheet(fs), W + 'waterspout-Sheet.png')
    fs = []
    for f in range(3):
        im = new(40, 12)
        for x in range(40):
            d = abs(x - 19.5) / 19.5
            h = 9 * (1 - d) ** .6 + 1.6 * math.sin(x * 1.3 + f * 2.1)
            for y in range(12):
                if 11 - y < h: put(im, x, y, FOAM if 11 - y > h - 2.2 else FOAM2 if (x + y + f) % 4 else S1)
        for k in range(5): put(im, (4 + k * 8 + f * 3) % 40, (1 + k * 2 + f) % 5, FOAM)
        fs.append(im)
    save(sheet(fs), W + 'spoutfoot-Sheet.png')


def ball():
    fs = []
    for f in range(2):
        im = new(12, 12)
        for y in range(12):
            for x in range(12):
                r = math.hypot(x - 5.5, y - 5.5)
                if r <= 4.4: put(im, x, y, MK if (x - 5.5) + (y - 5.5) > 1.5 else MD if r > 2 or x + y > 9 else MM)
        put(im, 3, 3, ML); put(im, 4, 3, ML); put(im, 3, 4, ML)
        for (x, y) in (((8, 3), (4, 8)), ((7, 7), (8, 4)))[f]: put(im, x, y, O)              # remaches que giran
        g = outline(im, O)
        for (x, y) in (((10, 1), (11, 4)), ((11, 2), (10, 9)))[f]: put(g, x, y, YM)            # chispas
        fs.append(g)
    im = new(12, 12)
    for a in range(8):
        for r in range(2, 6):
            c = YL if r < 3 else YM if r < 5 else YO
            put(im, round(5.5 + math.cos(a * math.pi / 4) * r), round(5.5 + math.sin(a * math.pi / 4) * r), c)
    fs.append(im)
    for f in range(2):                                                                   # el tablón
        im = new(12, 12)
        for k in range(-5, 6):
            for w in range(-1, 2):
                x, y = (5.5 + k, 5.5 + w + k * .25) if f == 0 else (5.5 + w - k * .25, 5.5 + k)
                put(im, x, y, WL if w < 0 else WM if w == 0 else WD)
        put(im, 3 if f == 0 else 5, 5 if f == 0 else 3, O); put(im, 8 if f == 0 else 5, 6 if f == 0 else 8, O)
        fs.append(outline(im))
    save(sheet(fs), W + 'cannonball-Sheet.png')


def boat():
    fs = []
    for kind in ('aim', 'fan', 'lob'):
        im = new(32, 28)
        for y in range(16, 27):                                                          # casco de bañera: tablones y un parche de chapa
            k = y - 16
            a, b = 4 + k * k // 14, 28 - k * k // 18
            for x in range(a, b + 1): put(im, x, y, WL if k == 0 else WD if (k % 3 == 0) else WM if x < 20 else WD if k > 6 else WM)
        box(im, 16, 18, 21, 21, MM); box(im, 16, 18, 21, 18, ML); put(im, 17, 20, MK); put(im, 20, 20, MK)
        for y in (22, 23): box(im, 6, y, 26, y, RR if y == 22 else RD)
        box(im, 20, 9, 26, 15, RR); box(im, 20, 9, 26, 9, RL); box(im, 26, 10, 26, 15, RD); box(im, 21, 11, 23, 13, YM); put(im, 21, 11, YL)   # la cabina
        box(im, 24, 3, 25, 8, MD); put(im, 24, 3, MM)                                      # chimenea y bandera con su cara
        box(im, 27, 2, 27, 14, WD); box(im, 28, 2, 31, 5, MK); put(im, 29, 3, RL); put(im, 31, 3, RL)
        if kind == 'lob':                                                                 # mortero, hacia arriba
            for k in range(8): box(im, 9 - k // 3, 14 - k, 14 - k // 3, 14 - k, MD if k % 7 else MK); put(im, 9 - k // 3, 14 - k, MM)
            box(im, 5, 6, 12, 7, MK); box(im, 6, 7, 11, 7, MM)
        else:
            rows = (9, 10, 11, 12, 13)
            for i, y in enumerate(rows): box(im, 3, y, 17, y, (ML, MM, MM, MD, MK)[i])
            box(im, 1, 8, 3, 14, MD); box(im, 1, 8, 1, 14, MM)                              # la boca
            if kind == 'fan':                                                            # tres bocas
                for y in (6, 10, 14): box(im, 1, y, 6, y + 1, MM); box(im, 1, y + 1, 6, y + 1, MK); put(im, 0, y, MK); put(im, 0, y + 1, MK)
                box(im, 7, 6, 8, 15, MD)
            box(im, 11, 14, 16, 16, WD)
        fs.append(outline(im))
    im = new(32, 28)
    for a in range(12):                                                                  # el fogonazo
        for r in range(0, 9 if a % 2 else 6):
            put(im, round(15.5 + math.cos(a * math.pi / 6) * r), round(13.5 + math.sin(a * math.pi / 6) * r), YL if r < 3 else YM if r < 6 else YO)
    fs.append(im)
    save(sheet(fs), W + 'gunboat-Sheet.png')


def spray():
    """como el velo de la ventisca (make_flappy_tundra.py), de espuma: verde agua, con el círculo claro de 36 px"""
    n, c = 320, 159.5
    im = new(n, n)
    BAY = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
    for y in range(n):
        for x in range(n):
            r = math.hypot(x - c, (y - c) * 1.12)
            q = max(0.0, min(1.0, (r - 36) / 34)) * 5 + (BAY[y % 4][x % 4] + .5) / 16 - .5
            lv = max(0, min(5, int(round(q))))
            if lv: im.putpixel((x, y), (176, 214, 222, int(255 * lv / 5)))
    save(im, W + 'spray.png')
    g = new(96, 8)
    for f, rows in enumerate((((1, 1, 15), (18, 3, 10), (4, 6, 9)), ((5, 2, 13), (16, 5, 13), (0, 6, 6)), ((2, 1, 8), (11, 3, 16), (20, 6, 9)))):
        for x0, y, ln in rows:
            for k in range(ln): put(g, f * 32 + (x0 + k) % 32, y, (255, 255, 255, 80 + 175 * k // ln))
            put(g, f * 32 + (x0 + ln) % 32, max(0, y - 1), FOAM)
    save(g, W + 'spraygust-Sheet.png')


def quarry():
    """la costa por delante y, detrás, los bancales de la cantera que se hunden hacia el centro, fuera de la pantalla"""
    WI, H = 320, 44
    im, rng = new(WI, H), random.Random(5)
    R = [hx(c) for c in ('4c3a48', '6e5058', '94706a', 'b8947c', 'dcc09c')]
    BACK = [hx(c) for c in ('6e5058', '5a4250', '463446', '32283a')]
    for x in range(WI):
        d = abs(x - 159.5) / 160                                                          # 1 en la orilla, 0 en el centro
        top = 6 + (0 if d > .62 else 10 if d > .5 else 20 if d > .37 else 30 if d > .25 else 40)
        top += (x * 7 % 5 == 0) + (1 if (x // 9) % 3 == 0 else 0)
        for y in range(12, top):                                                          # (la pared del fondo, a oscuras hacia abajo)
            if d < .5: put(im, x, y, BACK[min(3, (y - 12) // 8)] if y > 12 + (x // 5) % 2 else R[2])
        for y in range(top, H):
            k = y - top
            c = R[4] if k < 1 else R[3] if k < 3 else R[2] if k < 7 else R[1]
            if k >= 3 and (x + (y // 4) * 5) % 11 == 0: c = R[0]                          # juntas de los bloques
            if k >= 3 and y % 6 == 0: c = R[0] if rng.random() < .7 else c
            put(im, x, y, c)
        if d > .9 and x % 3: put(im, x, top - 1, WEEDL)
    for x0 in (58, 252):                                                                  # una grúa a cada lado, y vagonetas
        s = 1 if x0 < 160 else -1
        for y in range(0, 8): put(im, x0, y, WD); put(im, x0 + 1, y, WM)
        for k in range(16): put(im, x0 + s * k, 1 + (k == 0), WM); put(im, x0 + s * k, 2, WD)
        for y in range(3, 14): put(im, x0 + s * 14, y, MD)
        box(im, x0 + s * 14 - 2, 14, x0 + s * 14 + 2, 16, MM)
    for x0 in (26, 286):
        box(im, x0, 2, x0 + 8, 5, RR); box(im, x0, 2, x0 + 8, 2, RL); put(im, x0 + 1, 6, MK); put(im, x0 + 7, 6, MK)
        for k in range(4): put(im, x0 + 1 + k * 2, 1, R[4])
    save(im, W + 'quarry.png')


def pillars():
    rng = random.Random(11)
    body = new(16, 16)
    for y in range(16):
        for x in range(1, 15):
            c = O if x in (1, 14) else RK[4] if x == 2 else RK[3] if x < 6 else RK[2] if x < 11 else RK[1]
            body.putpixel((x, y), c)
    for x0, y0, w in ((3, 3, 6), (9, 7, 4), (4, 11, 5), (8, 15, 5)):                       # grietas de la roca
        for k in range(w): body.putpixel((x0 + k, (y0 + (k > w // 2)) % 16), RK[1] if x0 + k < 9 else RK[0])
    for x, y in ((4, 6), (11, 2), (6, 14), (11, 12)):                                      # percebes
        body.putpixel((x, y), BARN); body.putpixel((x + 1, y), BARND)
        body.putpixel((x, (y + 1) % 16), BARND); body.putpixel((x + 1, (y + 1) % 16), O)
    save(body.resize((64, 64), Image.NEAREST), T + 'pillar_ocean.png')
    cap = body.copy()                                                                     # la boca: un canto más ancho con algas
    for x in range(16):
        top = (2, 1, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 1, 2)[x]
        low = (5, 7, 6, 9, 7, 6, 10, 8, 6, 7, 11, 7, 6, 9, 7, 5)[x]
        for y in range(0, 6): cap.putpixel((x, y), (0, 0, 0, 0) if y < top else O if y == top or x in (0, 15) else RK[4] if y < 3 else RK[3] if x < 9 else RK[2])
        for y in range(4, low + 1): cap.putpixel((x, y), O if x in (0, 15) or y == low else WEEDL if (x + y) % 3 == 0 or y == 4 else WEED)
    save(cap.resize((64, 64), Image.NEAREST), T + 'pillar_ocean_cap.png')
    under = body.copy()                                                                   # boca abajo: roca rota y algas que cuelgan
    drop = (9, 11, 12, 15, 12, 11, 14, 16, 13, 11, 12, 15, 13, 11, 12, 9)
    for x in range(16):
        for y in range(7, 16):
            if y >= drop[x]: under.putpixel((x, y), (0, 0, 0, 0))
            elif y == drop[x] - 1 or x in (0, 15): under.putpixel((x, y), O)
            elif y < 10: under.putpixel((x, y), O if y == 7 and x in (1, 14) else RK[3] if x < 9 else RK[2])
            else: under.putpixel((x, y), WEEDL if (x + y) % 3 == 0 else WEED)
    save(under.resize((64, 64), Image.NEAREST), T + 'pillar_ocean_under.png')


if __name__ == '__main__':
    sea(); fish(); spout(); ball(); boat(); spray(); quarry(); pillars()
