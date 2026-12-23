#!/usr/bin/env python3
# tools/art/world/make_flappy_taiga.py
# La TAIGA de la campaña Flappy (docs/design/flappy-zone-4-taiga.md). Aspecto PROVISIONAL, de la etapa de prueba:
#   world/flappy/deepsnow.png          la nieve honda, 2 cuadros de 16x16, se repite a lo ancho             (systems/FlightMud.lua)
#   world/flappy/snowbranch-Sheet.png  la rama, 2 cuadros de 32x16: con nieve, sin ella; el tronco, a la derecha (traps/snowbranch.lua)
#   world/flappy/snowclump-Sheet.png   la nieve que cae, 2 cuadros de 24x12: entera, deshecha
#   world/flappy/resin-Sheet.png       la resina, 4 cuadros de 16x16: arriba, medio, abajo (el tronco, a la derecha), hebras (traps/resin.lua)
#   world/flappy/resindrip-Sheet.png   el goterón, 3 cuadros de 16x16: raíz, medio, punta
#   world/flappy/logchute.png          la rampa, 32x16 · falllog-Sheet.png el tronco, 2 cuadros de 28x10     (traps/logchute.lua)
#   world/flappy/sawblade-Sheet.png    la sierra, 3 cuadros de 24x24 · sawrail.png el raíl vertical, 16x16   (traps/sawblade.lua)
#   world/tiles/pillar_taiga.png, _cap, _under   los pilares: pinos (tiles/types/pillar.lua), 64x64
#   fx/snowload.png                    la nieve encima del monstruo, 20x10                                   (player/PlayerRender.lua)
# Todo a 1 px de arte = 1 px (el juego lo dibuja ×4).
#   ~/.venvs/fm-music/bin/python tools/art/world/make_flappy_taiga.py      (nada de esto está retocado a mano)
import math, random
from PIL import Image

W = 'assets/images/world/flappy/'
T = 'assets/images/world/tiles/'
O = (38, 34, 52, 255)                                                      # contorno
SW, SL, SM, SD = (255, 255, 255, 255), (226, 238, 252, 255), (186, 208, 236, 255), (150, 178, 214, 255)      # nieve
BL, BM, BD, BK = (170, 112, 72, 255), (128, 80, 54, 255), (94, 58, 44, 255), (66, 42, 38, 255)               # corteza
GL, GM, GD = (92, 150, 104, 255), (56, 108, 82, 255), (36, 74, 66, 255)                                      # agujas
WL, WM = (236, 196, 130, 255), (204, 152, 90, 255)                                                           # madera cortada
RL, RM, RD, RK = (255, 226, 130, 255), (250, 176, 52, 255), (212, 118, 28, 255), (142, 68, 22, 255)          # resina
ML, MM, MD = (232, 238, 246, 255), (168, 178, 198, 255), (108, 116, 142, 255)                                # metal


def new(w, h): return Image.new('RGBA', (w, h))


def save(im, path):
    im.save(path)
    print('escrito', path, im.size)


def outline(im, c=O):
    """contorno de 1 px por fuera de lo dibujado"""
    out, (w, h) = im.copy(), im.size
    for y in range(h):
        for x in range(w):
            if im.getpixel((x, y))[3] == 0 and any(0 <= x + dx < w and 0 <= y + dy < h and im.getpixel((x + dx, y + dy))[3] == 255
                                                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), c)
    return out


def ellipse(im, cx, cy, rx, ry, col):
    for y in range(im.height):
        for x in range(im.width):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1: im.putpixel((x, y), col)


def deepsnow():
    im = new(32, 16)
    for f in range(2):
        for x in range(16):
            top = [1, 1, 0, 0, 0, 1, 1, 2, 2, 1, 1, 0, 0, 1, 2, 2][x]
            for y in range(top, 16):
                im.putpixel((f * 16 + x, y), SW if y < top + 2 else SL if y < 6 + (x % 3 == 0) else SM if y < 11 + (x % 4 == 1) else SD)
        for k, (x, y) in enumerate(((3, 4), (11, 5), (7, 8), (14, 9), (2, 12), (9, 13))):          # destellos: se turnan
            if k % 2 == f: im.putpixel((f * 16 + x, y), SW)
    save(im, W + 'deepsnow.png')


def snow_heap(im, cx, base, half, high):
    """un montón de nieve apoyado en la fila `base`"""
    for x in range(cx - half, cx + half + 1):
        k = 1 - abs(x - cx) / (half + 0.5)
        h = max(1, int(round(high * math.sqrt(k) + (0.6 if (x * 7) % 5 == 0 else 0))))
        for y in range(base - h + 1, base + 1):
            im.putpixel((x, y), SW if y <= base - h + 2 else SL if y < base else SM)


def branch():
    im = new(64, 16)
    for f in range(2):
        b = new(32, 16)
        for x in range(4, 32):                                                                    # la rama, más gorda hacia el tronco
            y0 = 9 if x > 20 else 10
            for y in range(y0, y0 + (3 if x > 18 else 2)): b.putpixel((x, y), BL if y == y0 else BD if y > y0 + 1 else BM)
        for x0 in range(2, 29, 3):                                                                # agujas que cuelgan
            ln = 3 + (x0 * 5) % 3
            for k in range(ln):
                b.putpixel((max(0, x0 - k // 2), min(15, 11 + k)), GM if k < 2 else GD)
                b.putpixel((max(0, x0 + 1 - k // 2), min(15, 11 + k)), GL if k == 0 else GM)
        for x in range(1, 30):
            if b.getpixel((x, 9))[3] == 0 and x % 2: b.putpixel((x, 9), GL)
        if f == 0: snow_heap(b, 14, 9, 11, 7)
        else:
            for x in (6, 7, 13, 14, 15, 22, 23): b.putpixel((x, 8), SL)
        im.paste(outline(b), (f * 32, 0))
    save(im, W + 'snowbranch-Sheet.png')


def clump():
    im = new(48, 12)
    b = new(24, 12)
    ellipse(b, 11.5, 6, 10, 4.6, SM); ellipse(b, 11, 5.2, 9.4, 3.8, SL); ellipse(b, 9, 4.2, 6, 2.2, SW)
    im.paste(outline(b), (0, 0))
    rng = random.Random(4)
    for _ in range(26):
        x, y = rng.randrange(1, 22), rng.randrange(2, 11)
        c = rng.choice([SW, SL, SM])
        for dx, dy in ((0, 0), (1, 0), (0, 1))[:rng.randrange(1, 4)]: im.putpixel((24 + x + dx, min(11, y + dy)), c)
    save(im, W + 'snowclump-Sheet.png')
    s = new(20, 10)
    ellipse(s, 9.5, 5.4, 8.4, 3.6, SM); ellipse(s, 9.2, 4.8, 7.8, 3, SL); ellipse(s, 7.8, 3.8, 5, 1.8, SW)
    for x, h in ((3, 2), (8, 1), (15, 2)):                                                        # goterones
        for k in range(h): s.putpixel((x, 8 + min(k, 0)), SL)
    save(outline(s), 'assets/images/fx/snowload.png')


def resin():
    im = new(64, 16)
    # borde izquierdo de la mancha en cada fila (x menor = más gorda); el tronco queda a la derecha
    mid = [9, 8, 8, 8, 9, 9, 10, 9, 9, 8, 8, 9, 10, 10, 9, 9]
    top = [16, 16, 15, 14, 13, 12, 11, 10, 9, 9, 8, 8, 9, 10, 10, 9]
    bot = [9, 8, 8, 9, 10, 10, 9, 9, 10, 11, 11, 12, 12, 13, 14, 16]
    for f, edge in enumerate((top, mid, bot)):
        for y, e in enumerate(edge):
            for x in range(e, 16):
                d = x - e
                im.putpixel((f * 16 + x, y), RK if d == 0 else RL if d == 2 and y % 7 in (2, 3, 4) else RM if d < 5 else RD)
    for x, y in ((11, 6), (12, 6), (13, 11)): im.putpixel((16 + x, y), RL)
    for x0, y0, ln in ((2, 5, 13), (4, 9, 12), (1, 12, 14)):                                      # hebras: del monstruo al tronco
        for k in range(ln):
            y = y0 + int(round(1.6 * math.sin(math.pi * k / (ln - 1))))
            im.putpixel((48 + min(15, x0 + k), min(15, y)), RM if k % 5 else RL)
    save(im, W + 'resin-Sheet.png')


def drip():
    """el goterón: raíz ancha, medio y punta (medio ancho en cada fila)"""
    im = new(48, 16)
    root = [7, 7, 7, 6, 6, 6, 5, 5, 5, 6, 6, 5, 5, 5, 5, 5]
    mid = [5, 5, 5, 4, 4, 5, 5, 6, 6, 5, 5, 4, 4, 5, 5, 5]
    tip = [7, 7, 6, 6, 5, 5, 5, 4, 4, 5, 5, 5, 4, 3, 2, 0]
    for f, half in enumerate((root, mid, tip)):
        for y, k in enumerate(half):
            for x in range(8 - k, 8 + k):
                d = min(x - (8 - k), 7 + k - x)
                last = f == 2 and y >= 13
                im.putpixel((f * 16 + x, y), RK if d == 0 or (last and y == 14) else RL if x - (8 - k) == 2 and y % 6 in (1, 2, 3) and k > 3 else RD if x >= 7 + k - 2 else RM)
    save(im, W + 'resindrip-Sheet.png')


def chute():
    b = new(32, 16)
    for y in range(0, 12):                                                                        # tolva de tablones, más estrecha abajo
        inset = y // 5
        for x in range(1 + inset, 31 - inset):
            plank = (x - 1) // 6
            b.putpixel((x, y), WL if (x - 1) % 6 == 0 else BK if (x - 1) % 6 == 5 else (WM if plank % 2 else (190, 138, 82, 255)))
    for x in range(1, 31):
        for y, c in ((2, MM), (3, MD), (9, MM), (10, MD)):
            if b.getpixel((x, y))[3]: b.putpixel((x, y), c)
    for x in (4, 15, 16, 27):
        for y in (2, 9): b.putpixel((x, y), ML)
    save(outline(b), W + 'logchute.png')
    im = new(56, 10)
    for f in range(2):
        g = new(28, 10)
        for y in range(1, 9):
            for x in range(1, 27):
                c = BL if y < 3 else BM if y < 6 else BD
                if (x * 3 + y * 5 + f * 7) % 11 == 0: c = BK
                g.putpixel((x, y), c)
        for x0 in (1, 24):                                                                        # los cortes
            for y in range(1, 9):
                for x in range(x0, x0 + 3): g.putpixel((x, y), WL if (y + f) % 3 else WM)
        im.paste(outline(g), (f * 28, 0))
    save(im, W + 'falllog-Sheet.png')


def saw():
    im = new(72, 24)
    for f in range(3):
        g = new(24, 24)
        for y in range(24):
            for x in range(24):
                dx, dy = x - 11.5, y - 11.5
                r, a = math.hypot(dx, dy), math.atan2(dy, dx) - f * (2 * math.pi / 12) / 3
                tooth = (a / (2 * math.pi / 12)) % 1                                              # 12 dientes en rampa
                if r <= 8.6 + 2.4 * tooth: g.putpixel((x, y), MM if r < 7 else ML if tooth > 0.5 else MM)
                if 4.6 < r <= 5.6: g.putpixel((x, y), MD)
                if r <= 3.2: g.putpixel((x, y), (206, 66, 58, 255))
                if r <= 1.2: g.putpixel((x, y), O)
        for k in range(3):                                                                        # brillo que gira
            a = f * (2 * math.pi / 12) / 3 - 2.2 + k * 0.12
            g.putpixel((int(11.5 + 7 * math.cos(a)), int(11.5 + 7 * math.sin(a))), (255, 255, 255, 255))
        im.paste(outline(g), (f * 24, 0))
    save(im, W + 'sawblade-Sheet.png')
    r = new(16, 16)
    for y in range(16):
        for x, c in ((6, O), (7, MD), (8, MM), (9, O)): r.putpixel((x, y), c)
    for x, y in ((7, 3), (8, 3), (7, 11), (8, 11)): r.putpixel((x, y), ML if x == 8 else O)
    save(r, W + 'sawrail.png')


BODY = ['.oLbbmbbbmbbdso.', '.oLbbmbkbmbbdso.', '.oLbbmbkbbbbdso.', '.oLbbbbkbmbbdso.', '.oLbmbbbbmbkdso.', '.oLbmbbbbmbkdso.',
        '.oLbmbbmbbbkdso.', '.oLbbbbmbbbbdso.', '.oLkbbbmbbmbdso.', '.oLkbmbbbbmbdso.', '.oLkbmbbbbmbdso.', '.oLbbmbbkbbbdso.',
        '.oLbbbbbkbbbdso.', '.oLbbbbbkmbbdso.', '.oLbbmbbbmbbdso.', '.oLbbmbbbmbbdso.']
CAP = ['....oooooooo....', '..oowwwwwwwwoo..', '.owwwwwwwwwwwwo.', 'owwwwwwwwwwwwwlo', 'owwwwwwwwwwwwllo', 'olwwllwwwwllwlno',
       '.onlnnlllnnlnno.', '.oLnbmnnbmnbdso.'] + BODY[8:]
UNDER = BODY[:9] + ['.oLbbmbbbbmbdso.', 'oLbbbmbbbbmbbdso', 'oLcccccccccccdso', 'occwccwwwccwcccо'.replace('о', 'o'), 'occcwwccccwwccco', '.occccwwwwcccco.', '..oooooooooooo..']
PINE = {'.': (0, 0, 0, 0), 'o': O, 'L': BL, 'b': BM, 'm': (112, 68, 48, 255), 'd': BD, 's': BK, 'k': BK, 'w': SW, 'l': SL, 'n': SM, 'c': WL}


def pillars():
    PINE_UNDER = dict(PINE, w=WM)
    for name, rows, pal in (('pillar_taiga', BODY, PINE), ('pillar_taiga_cap', CAP, PINE), ('pillar_taiga_under', UNDER, PINE_UNDER)):
        assert len(rows) == 16 and all(len(r) == 16 for r in rows), (name, [len(r) for r in rows])
        im = new(16, 16)
        for y, r in enumerate(rows):
            for x, ch in enumerate(r): im.putpixel((x, y), pal[ch])
        im.resize((64, 64), Image.NEAREST).save(T + name + '.png')
        print('escrito', name)


if __name__ == '__main__':
    deepsnow(); branch(); clump(); resin(); drip(); chute(); saw(); pillars()
