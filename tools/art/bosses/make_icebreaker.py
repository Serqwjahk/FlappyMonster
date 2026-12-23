#!/usr/bin/env python3
# tools/art/bosses/make_icebreaker.py — el Rompehielos (jefe de la Tundra, campaña Flappy; docs/design/flappy-zone-5-tundra.md). Un barco
# rompehielos de verdad: proa de acero dentada, puente, chimenea, y en el MÁSTIL un FOCO con el cañón pegado debajo; el Monstruo Malvado
# al timón, en la cubierta de atrás. Y lo suyo: el CRISTAL de hielo que cuelga en su arena y la BOLA de nieve del mortero.
# Arte del barco a ×6, mirando a la IZQUIERDA (el juego lo pone en espejo); cristal y bola, a ×4.
#   ~/.venvs/fm-music/bin/python tools/art/bosses/make_icebreaker.py          → ~/FlappyMonster_pruebas/rompehielos/vista_previa.png
#   … --apply                                                                 → assets/images/bosses/icebreaker/ y world/flappy/
# Anclas (arte, en el cuadro del barco 60x52; su centro (30, 26) = la entidad): la línea del agua en y 47; el eje del foco en (24, 8)
# (lamp-Sheet, 7 cuadros 25x25 con el eje en su centro: de -67° —hacia arriba— a +67°, cada 22,5°); el piloto (9x16) con su esquina en
# (41, 6), DETRÁS de la barandilla; la chimenea en x 52..57, y 14.
import math, os, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..', 'world'))
_argv, sys.argv = sys.argv, sys.argv[:1]
import make_netcopter as N
import make_tundra_sky as S
sys.argv = _argv
hx, new, rect, px, ellipse, sheet = N.hx, N.new, N.rect, N.px, N.ellipse, N.sheet
J, up = S.J, S.J.up
RED = [hx(c) for c in ('2a1214', '6e2c2c', 'a8443a', 'd87856')]        # la chapa del Monstruo Malvado
HULL = [hx(c) for c in ('16181f', '2c3140', '444c60', '66708a')]
STEEL = [hx(c) for c in ('1c2026', '5a6474', '98a4b4', 'd8e0e8')]
CREAM = [hx(c) for c in ('2a2420', 'a08c74', 'd8c8a8', 'f6ecd2')]
LAMP = [hx(c) for c in ('5a3a0a', 'f0a82c', 'ffe08a', 'fffbe0')]
ICE = [hx(c) for c in ('1c3050', '4a94c4', '8fd0f0', 'e8faff')]
DIM = [hx(c) for c in ('1c2438', '3e5470', '5c7490', '8ca4b8')]
SNOW = [hx(c) for c in ('26365a', '96b2d6', 'd0e0f2', 'ffffff')]
FW, FH = 60, 52
PILOT_AT, LAMP_AT = (41, 6), (24, 8)
OUT = os.path.expanduser('~/FlappyMonster_pruebas/rompehielos')
DEST = os.path.join(ROOT, 'assets', 'images', 'bosses', 'icebreaker')
WORLD = os.path.join(ROOT, 'assets', 'images', 'world', 'flappy')


def ship(worn=False):
    """sin foco ni piloto"""
    im = new(FW, FH)
    rect(im, 52, 14, 57, 30, RED[0]); rect(im, 53, 15, 56, 30, RED[2]); rect(im, 53, 15, 53, 30, RED[3]); rect(im, 56, 15, 56, 30, RED[1])   # chimenea
    rect(im, 51, 13, 58, 15, HULL[0]); rect(im, 52, 14, 57, 14, HULL[2]); rect(im, 53, 19, 56, 21, CREAM[2])
    rect(im, 22, 12, 26, 34, STEEL[0]); rect(im, 23, 12, 25, 34, STEEL[2]); rect(im, 23, 12, 23, 34, STEEL[3])                                 # mástil
    for y in range(16, 32, 5): rect(im, 23, y, 25, y, STEEL[1])
    for i in range(14): px(im, 26 + i, 14 + i, STEEL[0]); px(im, 21 - i, 14 + i * 3 // 2, STEEL[0])                                               # jarcias
    rect(im, 28, 23, 50, 35, CREAM[0]); rect(im, 29, 24, 49, 35, CREAM[2]); rect(im, 29, 24, 49, 24, CREAM[3]); rect(im, 47, 25, 49, 35, CREAM[1])  # el puente
    for x in (31, 36, 41):
        rect(im, x, 27, x + 3, 30, CREAM[0]); rect(im, x + 1, 27, x + 3, 29, LAMP[1]); px(im, x + 1, 27, LAMP[2])
    rect(im, 38, 21, 51, 23, RED[0]); rect(im, 39, 21, 50, 22, RED[2]); rect(im, 39, 21, 50, 21, RED[3])                                           # la baranda de arriba
    rect(im, 26, 22, 37, 23, SNOW[1]); rect(im, 27, 21, 36, 22, SNOW[3])                                                                       # nieve en el techo
    for y in range(35, FH):                                                                                                               # el casco
        k = y - 35
        a = max(1, 1 + int(max(0, k - 3) * .85)); b = 58 - int(k * .25)
        rect(im, a - 1, y, b + 1, y, HULL[0]); rect(im, a, y, b, y, HULL[2] if k < 7 else HULL[1])
        if k == 0: rect(im, a, y, b, y, HULL[3])
        if k in (8, 9): rect(im, a, y, b, y, RED[2] if k == 8 else RED[1])
        if k == 7: rect(im, a, y, b, y, CREAM[2])
        rect(im, a, y, a + 7 - k // 4, y, STEEL[2] if (y + k // 2) % 4 else STEEL[1]); px(im, a, y, STEEL[3])                                       # la proa de acero
    for i in range(3):                                                                                                                    # sus dientes
        x, y = 1 + i * 3, 40 + i * 4
        for k in range(3): rect(im, max(0, x - 2 + k), y + k, x + 1, y + k, STEEL[3] if k == 0 else STEEL[2])
    for x in (22, 32, 42): ellipse(im, x + .5, 39, 2.2, 2.2, STEEL); px(im, x, 39, HULL[0]); px(im, x + 1, 39, HULL[0])                              # ojos de buey
    rect(im, 2, 33, 20, 34, HULL[0])
    for x in range(3, 21, 4): rect(im, x, 30, x, 33, STEEL[1])                                                                                # borda
    rect(im, 3, 30, 20, 30, STEEL[2])
    for (x, n) in ((10, 2), (15, 3), (28, 2), (37, 4), (47, 3)): rect(im, x, 36, x + 1, 36 + n, SNOW[2])                                            # carámbanos
    if worn:
        for (x, y) in ((33, 25), (34, 26), (34, 27), (33, 28), (34, 29), (35, 30), (35, 31), (26, 40), (27, 41), (28, 41), (29, 42), (49, 37), (48, 38), (48, 39), (47, 40), (54, 23), (55, 24), (54, 25)): px(im, x, y, HULL[0])
        rect(im, 43, 37, 47, 40, STEEL[1]); rect(im, 43, 37, 47, 37, STEEL[2]); px(im, 44, 38, HULL[0]); px(im, 46, 39, HULL[0])                 # un parche
    return im


def lamp(deg, mode='on'):
    """25x25, el eje en el centro; el cristal mira a la izquierda, `deg` hacia abajo (+). mode: on | off | shut | burn"""
    im = new(25, 25)
    c, a = 12.5, math.radians(deg)
    fx, fy = -math.cos(a), math.sin(a)
    for y in range(25):
        for x in range(25):
            dx, dy = x + .5 - c, y + .5 - c
            u, v = dx * fx + dy * fy, abs(-dx * fy + dy * fx)
            side = (-dx * fy + dy * fx) * fx                         # > 0: por debajo
            if -5 <= u <= 6 and v <= 5.2 + max(0, u) * .25:          # el tambor
                edge = u < -4 or v > 4.2 + max(0, u) * .25 or u > 5
                col = RED[0] if edge else RED[3] if side < -2 else RED[1] if side > 2 else RED[2]
                if 3.2 < u <= 5: col = {'on': LAMP[2] if v < 2.5 else LAMP[1], 'off': LAMP[0], 'shut': STEEL[1] if int(v) % 2 else STEEL[2], 'burn': LAMP[3]}[mode]
                px(im, x, y, col)
            if 4.6 <= side <= 7.6 and -3 <= u <= 9:                  # el cañón, pegado debajo
                px(im, x, y, STEEL[0] if side > 6.8 or side < 5.2 or u > 8 or u < -2 else STEEL[2] if side < 6 else STEEL[1])
    if mode == 'burn':
        for (x, y) in ((2, 3), (5, 1), (20, 2), (23, 6), (1, 19), (21, 22)): px(im, x, y, LAMP[2])
    return im


ANGLES = [-67.5 + 22.5 * i for i in range(7)]


def crystal(kind):
    """24x32: el cristal que cuelga; kind: clear | full | dark"""
    im = new(24, 32)
    pal = {'clear': ICE, 'full': [LAMP[0], LAMP[1], LAMP[2], LAMP[3]], 'dark': DIM}[kind]
    pts = lambda y: 4 + y * 1.6 if y < 5 else 11.4 if y < 20 else 11.4 - (y - 20) * .95
    for y in range(32):
        h = pts(y)
        for x in range(24):
            d = x + .5 - 12
            if abs(d) <= h:
                f = d / max(h, .1)
                col = pal[3] if f < -.45 else pal[2] if f < .2 else pal[1]
                if y < 5: col = pal[3] if f < 0 else pal[2]
                if abs(abs(d) - h) < 1 or y in (0, 31): col = pal[0]
                if kind != 'dark' and (x + y * 2) % 13 == 0 and abs(f) < .7: col = pal[3]
                px(im, x, y, col)
    if kind == 'dark':
        for (x, y) in ((12, 8), (11, 9), (12, 10), (13, 11), (12, 12), (11, 13), (10, 14), (12, 14), (13, 15), (14, 16)): px(im, x, y, DIM[0])
    return im


def chain():
    im = new(6, 8)
    rect(im, 1, 0, 4, 4, STEEL[0]); rect(im, 2, 1, 3, 3, STEEL[2]); rect(im, 2, 5, 3, 7, STEEL[0]); px(im, 2, 6, STEEL[3])
    return im


def ball(k):
    im = new(14, 14)
    ellipse(im, 7, 7, 6.6, 6.6, SNOW)
    for (x, y) in ((4, 9), (9, 5), (10, 9), (6, 4)): px(im, *((x, y) if k == 0 else (13 - y, x)), SNOW[1])
    return im


def floe(k):
    """36x26: se va remando en un témpano"""
    im = new(36, 26)
    im.alpha_composite(N.pilot('pedal1' if k == 0 else 'pedal2'), (13, 3 + 0))
    for i in range(9): px(im, 11 - i, 13 + (i if k == 0 else i // 2), CREAM[1]); px(im, 11 - i, 14 + (i if k == 0 else i // 2), CREAM[0])
    for y in range(18, 26):
        a, b = 3 + (y - 18), 33 - (y - 18)
        rect(im, a - 1, y, b + 1, y, ICE[0]); rect(im, a, y, b, y, SNOW[3] if y == 19 else ICE[2] if y < 22 else ICE[1])
    rect(im, 3, 18, 32, 18, SNOW[3])
    return im


def parts():
    im = new(64, 16)
    p = new(16, 16); p.alpha_composite(lamp(0, 'off').crop((5, 5, 21, 21))); im.alpha_composite(p, (0, 0))
    p = new(16, 16); p.alpha_composite(ship().crop((51, 13, 59, 27)), (4, 1)); im.alpha_composite(p, (16, 0))
    p = new(16, 16); p.alpha_composite(ship().crop((0, 37, 14, 51)), (1, 1)); im.alpha_composite(p, (32, 0))
    p = new(16, 16); ellipse(p, 8, 8, 6, 6, [hx('2a1214'), hx('a8443a'), hx('f6ecd2'), hx('f6ecd2')]); ellipse(p, 8, 8, 2.6, 2.6, HULL); im.alpha_composite(p, (48, 0))   # un salvavidas
    return im


def build():
    return {
        'ship-Sheet.png': sheet([ship(), ship(True)]),
        'lamp-Sheet.png': sheet([lamp(a) for a in ANGLES]), 'lamp_shut-Sheet.png': sheet([lamp(a, 'shut') for a in ANGLES]),
        'lamp_off-Sheet.png': sheet([lamp(a, 'off') for a in ANGLES]), 'lamp_burn-Sheet.png': sheet([lamp(a, 'burn') for a in ANGLES]),
        'pilot_flee-Sheet.png': sheet([floe(0), floe(1)]), 'parts.png': parts(),
    }, {'icecrystal-Sheet.png': sheet([crystal('clear'), crystal('full'), crystal('dark')]), 'icechain.png': chain(), 'snowlob-Sheet.png': sheet([ball(0), ball(1)])}


def whole(worn=False, deg=0, mode='on', pose='pedal1'):
    im = new(FW, FH + 8)
    im.alpha_composite(N.pilot(pose), (PILOT_AT[0], PILOT_AT[1] + 8))
    im.alpha_composite(ship(worn), (0, 8))
    im.alpha_composite(lamp(deg, mode), (LAMP_AT[0] - 12, LAMP_AT[1] - 12 + 8))
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    A, B = build()
    grads, layers = S.build()
    cv = S.background('night', grads, layers, 640)
    x0, sea = 1090, 660
    for cx in (416, 864):
        for r in range(2): cv.alpha_composite(S.D.tile('pillar_tundra' + ('_under' if r else '')), (cx - 32, r * 64))
        for k in range(4): cv.alpha_composite(up(chain(), 4), (cx - 12, 128 + k * 32))
        cv.alpha_composite(up(crystal('full' if cx > 800 else 'clear'), 4), (cx - 48, 232))
    b = up(whole(deg=-22.5), 6); cv.alpha_composite(b, (x0 - 180, sea - 47 * 6 - 48))
    cv.alpha_composite(up(Image.open(os.path.join(ROOT, 'assets/images/player/monstrito1.png')).convert('RGBA'), 6), (660, 130))
    t = up(S.fl('icesea.png').crop((0, 0, 16, 16)), 4)
    for x in range(0, 1280, 64): cv.alpha_composite(t, (x, 656))
    out = Image.new('RGB', (1280, 1080), (60, 84, 120)); out.paste(cv.convert('RGB'), (0, 0))
    x = 10
    for kw in ({}, {'worn': True, 'mode': 'shut'}, {'mode': 'burn', 'pose': 'hurt', 'deg': -22.5}):
        w = up(whole(**kw), 4); out.paste(w, (x, 740), w); x += 250
    for n in ('lamp-Sheet.png',): w = up(A[n], 3); out.paste(w, (760, 740), w)
    w = up(A['pilot_flee-Sheet.png'], 3); out.paste(w, (760, 820), w); w = up(A['parts.png'], 3); out.paste(w, (1000, 820), w)
    w = up(B['icecrystal-Sheet.png'], 3); out.paste(w, (760, 920), w); w = up(B['snowlob-Sheet.png'], 4); out.paste(w, (1020, 920), w)
    p = os.path.join(OUT, 'vista_previa.png'); out.save(p); print('vista previa:', p)
    if '--apply' in sys.argv:
        for d, f in ((DEST, A), (WORLD, B)):
            os.makedirs(d, exist_ok=True)
            for n, im in f.items(): im.save(os.path.join(d, n)); print('  ', os.path.relpath(os.path.join(d, n), ROOT), im.size)


if __name__ == '__main__':
    main()
