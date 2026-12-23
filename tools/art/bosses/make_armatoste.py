#!/usr/bin/env python3
# tools/art/bosses/make_armatoste.py — el ARMATOSTE (jefe final de la campaña Flappy; docs/design/flappy-zone-6-ocean.md): lo que quedó de
# las cinco máquinas del Monstruo Malvado, atornillado: el rotor del Redcóptero, la boquilla del Chupaciénagas, la tolva del Sopladunas,
# la sierra del Talapinos y el foco del Rompehielos. Arte a ×6, mirando a la IZQUIERDA (el juego lo pone en espejo).
#   ~/.venvs/fm-music/bin/python tools/art/bosses/make_armatoste.py            → ~/FlappyMonster_pruebas/armatoste/vista_previa.png
#   … --apply                                                                   → assets/images/bosses/armatoste/
# Anclas (arte, en el cuadro 64x56; su centro (32, 30) = la entidad): el piloto (9x16) con su esquina en (35, 8), DETRÁS de la baranda; el
# motor (engine-Sheet, 3 cuadros 15x15: encendido ×2, parado) con su centro en (46, 33); la boca del cañón en (1, 26); la de la boquilla en
# (2, 37), que tapa una plancha hasta la fase 2; el foco (lamp-Sheet, 2 cuadros 11x11) en (33, 49), tapado hasta la 3; la sierra (saw-Sheet,
# 2 cuadros 17x17) en (17, 47), detrás del casco; rotor-Sheet, 4 cuadros 64x56: parado y tres girando.
# hull-Sheet: un cuadro por fase. pilot_fall-Sheet: 3 cuadros 28x32 (con el paraguas; con el paraguas del revés ×2; el centro del cuerpo en (14, 22)).
# EL DUELO (su segunda parte, 0.6.45; armatoste_duel.lua): pack-Sheet, 4 cuadros 29x27 (el rotor a la espalda: parado y tres girando; va DETRÁS del
# piloto, que tiene su esquina en (10, 10)); brolly-Sheet, 7 cuadros 33x33 con la mano en (16, 16): el paraguas en guardia, echado atrás,
# golpeando, de lanza, abierto de escudo y, abierto de frente, dos girando.
import math, os, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, HERE)
_argv, sys.argv = sys.argv, sys.argv[:1]
import make_netcopter as N
sys.argv = _argv
hx, new, rect, px, ellipse, sheet = N.hx, N.new, N.rect, N.px, N.ellipse, N.sheet
RED = [hx(c) for c in ('2a1214', '6e2c2c', 'a8443a', 'd87856')]
STEEL = [hx(c) for c in ('1c2026', '5a6474', '98a4b4', 'd8e0e8')]
WOOD = [hx(c) for c in ('2c1a14', '6c4430', 'a87040', 'd8a468')]
GREEN = [hx(c) for c in ('16281e', '3a5a3c', '5c8450', '8cb070')]           # la chapa del Chupaciénagas
SAND = [hx(c) for c in ('33241a', '94683a', 'c89a58', 'ecc888')]            # la del Sopladunas
CREAM = [hx(c) for c in ('2a2420', 'a08c74', 'd8c8a8', 'f6ecd2')]
FIRE = [hx(c) for c in ('5a2a0a', 'f0842c', 'ffd866', 'fffbd8')]
COLD = [hx(c) for c in ('16161c', '2c2a34', '46424e', '6a6472')]
FW, FH = 64, 56
OUT = os.path.expanduser('~/FlappyMonster_pruebas/armatoste')
DEST = os.path.join(ROOT, 'assets', 'images', 'bosses', 'armatoste')


def plate(im, x0, y0, x1, y1, pal, rivets=True):
    rect(im, x0, y0, x1, y1, pal[0]); rect(im, x0 + 1, y0 + 1, x1 - 1, y1 - 1, pal[2])
    rect(im, x0 + 1, y0 + 1, x1 - 1, y0 + 1, pal[3]); rect(im, x0 + 1, y1 - 1, x1 - 1, y1 - 1, pal[1])
    if rivets:
        for (x, y) in ((x0 + 2, y0 + 2), (x1 - 2, y0 + 2), (x0 + 2, y1 - 2), (x1 - 2, y1 - 2)): px(im, x, y, pal[0])


def hull(phase):
    im = new(FW, FH)
    rect(im, 31, 5, 34, 24, STEEL[0]); rect(im, 32, 5, 33, 24, STEEL[2]); rect(im, 32, 5, 32, 24, STEEL[3])                         # el eje del rotor
    for i in range(12): px(im, 30 - i, 11 + i, STEEL[0]); px(im, 35 + i * 2, 11 + i, STEEL[0]); px(im, 36 + i * 2, 11 + i, STEEL[0])     # tirantes
    # la tolva del Sopladunas y su chimenea, detrás
    for k in range(9): rect(im, 50 + k // 3, 13 + k, 62 - k // 3, 13 + k, SAND[0]); rect(im, 51 + k // 3, 13 + k, 61 - k // 3, 13 + k, SAND[3] if k == 1 else SAND[2] if k < 6 else SAND[1])
    rect(im, 49, 12, 63, 13, SAND[0]); rect(im, 50, 12, 62, 12, SAND[3])
    # el cañón de la flota
    rect(im, 2, 23, 22, 29, STEEL[0]); rect(im, 3, 24, 21, 28, STEEL[1]); rect(im, 3, 24, 21, 25, STEEL[2]); rect(im, 3, 24, 21, 24, STEEL[3])
    rect(im, 0, 22, 3, 30, STEEL[0]); rect(im, 1, 23, 2, 29, STEEL[2]); rect(im, 9, 23, 10, 29, STEEL[0]); rect(im, 15, 23, 16, 29, STEEL[0])
    # el casco: planchas de cada máquina
    for y in range(22, 45):
        k = y - 22
        a = 12 + max(0, k - 14) // 2; b = 59 - max(0, k - 12) * 2 // 3
        rect(im, a - 1, y, b + 1, y, RED[0]); rect(im, a, y, b, y, RED[3] if k == 1 else RED[1] if k > 18 else RED[2])
    rect(im, 13, 22, 58, 22, RED[0])
    plate(im, 22, 24, 33, 33, GREEN); plate(im, 24, 34, 35, 42, WOOD, False)
    for y in (37, 40): rect(im, 25, y, 34, y, WOOD[1])
    plate(im, 54, 25, 59, 33, SAND); plate(im, 14, 24, 21, 30, CREAM)
    for (x, y) in ((36, 25), (36, 41), (40, 42), (52, 41), (38, 24)): px(im, x, y, RED[0])
    # la baranda del piloto
    rect(im, 27, 19, 48, 20, STEEL[0]); rect(im, 28, 19, 47, 19, STEEL[2])
    for x in (28, 33, 41, 46): rect(im, x, 20, x, 23, STEEL[1])
    # la boquilla, bajo su plancha
    if phase >= 2:
        for k in range(12):
            h = 7 - min(k, 9) * 4 // 9
            rect(im, 2 + k, 37 - h, 2 + k, 37 + h, GREEN[0]); rect(im, 2 + k, 38 - h, 2 + k, 36 + h, GREEN[3] if k < 2 else GREEN[2]); rect(im, 2 + k, 38, 2 + k, 36 + h, GREEN[1])
        rect(im, 2, 32, 2, 42, COLD[0]); rect(im, 3, 33, 3, 41, COLD[1]); rect(im, 14, 33, 20, 41, GREEN[0]); rect(im, 14, 34, 19, 40, GREEN[2])
    else: plate(im, 9, 31, 20, 42, STEEL)
    # el sitio del foco, bajo la suya
    if phase >= 3: rect(im, 30, 43, 36, 45, STEEL[0]); rect(im, 31, 43, 35, 44, STEEL[2])
    else: plate(im, 26, 42, 40, 47, STEEL)
    if phase >= 2:                                                                                                                  # rasguños
        for (x, y) in ((37, 28), (38, 29), (38, 30), (39, 31), (17, 26), (18, 27), (18, 28)): px(im, x, y, RED[0])
    if phase >= 3:
        for (x, y) in ((56, 27), (55, 28), (56, 29), (57, 30), (27, 36), (28, 37), (28, 38), (29, 39), (51, 24), (52, 25), (51, 26)): px(im, x, y, RED[0])
        rect(im, 46, 21, 51, 23, WOOD[0]); rect(im, 47, 22, 50, 22, WOOD[3])                                                          # un parche de tablas
    # patas del soporte de la sierra
    rect(im, 15, 42, 18, 46, STEEL[0]); rect(im, 16, 42, 17, 46, STEEL[2])
    return im


def engine(kind):
    """la ventana del motor: el mismo brillo que la bomba luminosa; kind 0, 1 = encendido, 2 = parado"""
    im = new(15, 15)
    ellipse(im, 7.5, 7.5, 7.3, 7.3, STEEL)
    pal = COLD if kind == 2 else FIRE
    ellipse(im, 7.5, 7.5, 5, 5, pal)
    if kind < 2:
        ellipse(im, 7.5, 8, 2.6 + kind * .7, 2.6 + kind * .7, [FIRE[1], FIRE[2], FIRE[3], FIRE[3]])
    else:
        for (x, y) in ((6, 4), (7, 5), (7, 6), (8, 7), (7, 8), (6, 9), (5, 9), (9, 8), (10, 9)): px(im, x, y, COLD[3])
    for a in range(6): px(im, 7 + round(6.2 * math.cos(a * math.pi / 3)), 7 + round(6.2 * math.sin(a * math.pi / 3)), STEEL[0])
    return im


def rotor(f):
    im = new(FW, FH)
    rect(im, 29, 3, 36, 6, RED[0]); rect(im, 30, 4, 35, 5, RED[3] if f else RED[2])
    if f == 0:
        for (a, b, s) in ((3, 29, 1), (36, 62, 1)):                                                                                  # parado: palas caídas
            for x in range(a, b + 1):
                d = abs(x - 32.5) / 30
                y = 3 + int(d * d * 5)
                rect(im, x, y, x, y + 2, WOOD[0]); px(im, x, y + 1, WOOD[3] if x % 9 else WOOD[1])
    else:
        w = (31, 24, 28)[f - 1]
        for x in range(32 - w, 33 + w):
            d = abs(x - 32) / w
            c = WOOD[3] if (x + f * 5) % 11 < 6 else WOOD[2]
            px(im, x, 3, c[:3] + (int(255 * (1 - d * .45)),)); px(im, x, 4, WOOD[1][:3] + (int(230 * (1 - d * .5)),))
            if d < .75: px(im, x, 2, CREAM[3][:3] + (120,))
        rect(im, 30, 2, 35, 5, RED[2]); rect(im, 30, 2, 35, 2, RED[3])
    return im


def saw(f):
    im = new(17, 17)
    for y in range(17):
        for x in range(17):
            dx, dy = x - 8, y - 8
            r, a = math.hypot(dx, dy), math.atan2(dy, dx) + f * math.pi / 10
            tooth = (a * 10 / (2 * math.pi)) % 1
            R = 8.3 - 2.3 * tooth
            if r <= R: px(im, x, y, STEEL[0] if r > R - 1.1 else STEEL[3] if (dx - dy) < -3 else STEEL[2] if r > 3 else STEEL[1])
    ellipse(im, 8.5, 8.5, 2.2, 2.2, RED)
    return im


def lamp(on):
    im = new(11, 11)
    ellipse(im, 5.5, 5.5, 5.3, 5.3, RED); ellipse(im, 4.6, 5.8, 3.4, 3.4, [FIRE[1], FIRE[2], FIRE[3], FIRE[3]] if on else COLD)
    return im


def parts():
    im = new(64, 16)
    p = new(16, 16); plate(p, 2, 2, 13, 13, STEEL); im.alpha_composite(p, (0, 0))
    p = new(16, 16); p.alpha_composite(rotor(0).crop((36, 0, 52, 10)), (0, 3)); im.alpha_composite(p, (16, 0))
    p = new(16, 16); p.alpha_composite(saw(0).crop((0, 0, 16, 16))); im.alpha_composite(p, (32, 0))
    p = new(16, 16); plate(p, 0, 4, 14, 10, STEEL); px(p, 7, 7, RED[2]); im.alpha_composite(p, (48, 0))
    return im


def falling(f):
    """0: colgado del paraguas viejo; 1, 2: del revés, pataleando"""
    im = new(28, 32)
    for y in range(8 if f == 0 else 6, 16): px(im, 14, y, WOOD[1]); px(im, 15, y, WOOD[0])
    for x in range(2, 27):
        d = (x - 14) / 12.5
        if f == 0:
            y0 = 1 + int(7 * d * d); y1 = 9 - (1 if x % 6 in (2, 3) else 0)
        else:
            y1 = 8 - int(6 * d * d); y0 = y1 - 2 - (x + f) % 3
        for y in range(max(0, y0), y1 + 1):
            c = RED[0] if y in (max(0, y0), y1) or x in (2, 26) else RED[3] if (x // 5) % 2 else CREAM[2]
            px(im, x, y, c)
    im.alpha_composite(N.pilot('pedal1' if f < 2 else 'pedal2'), (10, 14))
    return im


def pack(f):
    im = new(29, 27)
    rect(im, 18, 17, 22, 23, STEEL[0]); rect(im, 19, 18, 21, 22, RED[2]); rect(im, 19, 18, 21, 18, RED[3]); px(im, 20, 20, FIRE[2])     # la mochila
    for (x, y) in ((13, 18), (14, 18), (15, 18), (16, 18), (17, 19), (14, 21), (15, 21), (16, 21), (17, 21)): px(im, x, y, WOOD[1])    # las correas
    for (x, y) in ((20, 16), (20, 15), (20, 14), (20, 13), (20, 12), (20, 11), (20, 10), (19, 9), (18, 8), (17, 7), (16, 6), (15, 5)): # el mástil, por detrás de la cabeza
        px(im, x, y, STEEL[2]); px(im, x + 1, y, STEEL[0])
    if f == 0:
        for x in range(1, 28):
            d = abs(x - 14) / 13
            y = 3 + int(d * d * 5); px(im, x, y, WOOD[0]); px(im, x, y + 1, WOOD[3] if x % 7 else WOOD[1])
    else:
        w = (14, 10, 12)[f - 1]
        for x in range(14 - w, 15 + w):
            d = abs(x - 14) / w
            px(im, x, 3, (WOOD[3] if (x + f * 3) % 7 < 4 else WOOD[2])[:3] + (int(255 * (1 - d * .4)),)); px(im, x, 4, WOOD[1][:3] + (int(230 * (1 - d * .5)),))
    rect(im, 12, 2, 16, 5, RED[0]); rect(im, 13, 3, 15, 4, RED[3] if f else RED[2])
    return im


def closed(dx, dy, n=16):
    """el paraguas cerrado, desde la mano (16, 16) hacia (dx, dy): mango curvo detrás, tela enrollada y punta"""
    im = new(33, 33)
    L = math.hypot(dx, dy); ux, uy = dx / L, dy / L
    def dab(t, k, c): px(im, 16 + round(ux * t - uy * k), 16 + round(uy * t + ux * k), c)
    for t in range(-4, n + 1): dab(t, 0, WOOD[1])
    for k in (1, 2): dab(-4, k, WOOD[1])
    dab(-3, 2, WOOD[1])
    for i in range((n - 3) * 2):
        t = 3 + i / 2; w = 2.2 * (1 - (t - 3) / (n - 1)) + .6
        for j in range(-6, 7):
            k = j / 2
            if abs(k) <= w + .8: dab(t, k, RED[0])
    for i in range((n - 4) * 2):
        t = 3.5 + i / 2; w = 2.2 * (1 - (t - 3) / (n - 1)) + .6
        for j in range(-6, 7):
            k = j / 2
            if abs(k) <= w - .3: dab(t, k, RED[3] if int(t + k) // 3 % 2 else CREAM[2])
    dab(n, 0, STEEL[3]); dab(n + 1, 0, STEEL[2])
    return im


def shield():
    """abierto hacia la izquierda, de perfil: la tela en arco y el mango hasta la mano"""
    im = new(33, 33)
    for x in range(6, 17): px(im, x, 16, WOOD[1])
    for y in range(3, 30):
        d = abs(y - 16) / 13
        x0 = 3 + int(8 * d * d); x1 = 7 + int(6 * d * d) - (1 if y % 6 in (2, 3) else 0)
        for x in range(x0, x1 + 1): px(im, x, y, RED[0] if x in (x0, x1) or y in (3, 29) else RED[3] if (y // 4) % 2 else CREAM[2])
    px(im, 2, 16, STEEL[3]); px(im, 1, 16, STEEL[2])
    return im


def spinning(f):
    """abierto, visto de frente: ocho gajos"""
    im = new(33, 33)
    for y in range(33):
        for x in range(33):
            a = math.atan2(y - 16, x - 16) + f * math.pi / 8
            r = math.hypot(x - 16, y - 16); g = (a / (math.pi / 4)) % 1
            R = 14 - 2.2 * math.sin(g * math.pi)
            if r <= R:
                seg = int(math.floor(a / (math.pi / 4))) % 2
                px(im, x, y, RED[0] if r > R - 1.2 or (r > 3 and min(g, 1 - g) * r * .78 < .5) else RED[3] if seg else CREAM[2])
    ellipse(im, 16.5, 16.5, 2, 2, STEEL)
    return im


def build():
    return {'hull-Sheet.png': sheet([hull(1), hull(2), hull(3)]), 'engine-Sheet.png': sheet([engine(0), engine(1), engine(2)]),
            'rotor-Sheet.png': sheet([rotor(f) for f in range(4)]), 'saw-Sheet.png': sheet([saw(0), saw(1)]), 'lamp-Sheet.png': sheet([lamp(False), lamp(True)]),
            'pack-Sheet.png': sheet([pack(f) for f in range(4)]),
            'brolly-Sheet.png': sheet([closed(-7, -10), closed(8, -10), closed(-12, 1), closed(-1, 0, 16), shield(), spinning(0), spinning(1)]),
            'parts.png': parts(), 'pilot_fall-Sheet.png': sheet([falling(0), falling(1), falling(2)])}


def whole(phase=1, stalled=False):
    im = new(FW, FH)
    im.alpha_composite(saw(0), (9, 39)); im.alpha_composite(N.pilot('pedal1'), (35, 8)); im.alpha_composite(hull(phase))
    im.alpha_composite(rotor(0 if stalled else 1)); im.alpha_composite(engine(2 if stalled else 1), (39, 26))
    if phase == 3: im.alpha_composite(lamp(True), (28, 44))
    return im


def duelist(p, b, dx=0, dy=0):
    im = new(48, 40)
    im.alpha_composite(pack(p), (10, 6)); im.alpha_composite(N.pilot('pedal1'), (20, 16))
    im.alpha_composite((closed(-7, -10), closed(8, -10), closed(-12, 1), closed(-1, 0), shield(), spinning(0), spinning(1))[b], (20 - 16 + dx, 26 - 16 + dy))
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    A = build()
    out = Image.new('RGBA', (1240, 760), (150, 206, 232, 255))
    up = lambda im, k: im.resize((im.width * k, im.height * k), Image.NEAREST)
    for i, (p, s) in enumerate(((1, False), (2, False), (3, True))): out.alpha_composite(up(whole(p, s), 6), (10 + i * 405, 10))
    x = 10
    for n in ('parts.png', 'pilot_fall-Sheet.png', 'engine-Sheet.png', 'saw-Sheet.png', 'lamp-Sheet.png'):
        w = up(A[n], 5); out.alpha_composite(w, (x, 400)); x += w.width + 12
        if x > 1000: x = 10
    for i, (a, b) in enumerate(((1, 0), (2, 1), (3, 2), (1, 3), (2, 4), (0, 0))): out.alpha_composite(up(duelist(a, b), 4), (10 + i * 200, 575))
    p = os.path.join(OUT, 'vista_previa.png'); out.convert('RGB').save(p); print('vista previa:', p)
    if '--apply' in sys.argv:
        os.makedirs(DEST, exist_ok=True)
        for n, im in A.items(): im.save(os.path.join(DEST, n)); print('  ', os.path.relpath(os.path.join(DEST, n), ROOT), im.size)


if __name__ == '__main__':
    main()
