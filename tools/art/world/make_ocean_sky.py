#!/usr/bin/env python3
# tools/art/world/make_ocean_sky.py
# El OCÉANO (zona 6 de la campaña Flappy, docs/design/flappy-zone-6-ocean.md): fondo de SUPERFICIE `ocean`. Mar abierto y día claro: el
# ARCHIPIÉLAGO en el horizonte (el volcán y, a su pie, la isla fortaleza del Monstruo Malvado con su cantera), su flota de chatarra y olas grandes.
# Arte a 1x; el juego lo dibuja a x4.
#   ocean_far    las islas en el horizonte y el mar de lejos
#   ocean_mid    lomas de agua con tres barcos de la flota y una roca con gaviotas (Sky.lua la hace ir a la deriva)
#   ocean_near   las olas de cerca, con su espuma, y una boya (a la deriva, más deprisa)
#   + 3 degradados propios (día / atardecer / noche), cuadros 36..38 de gradients.png
# El monstruo es NEGRO y el agua que hace daño es más oscura y con el borde blanco: el fondo va claro y lavado, sin blancos puros. Nada alto y
# estrecho en pie: no debe parecer un pilar ni una tromba.
# Por defecto solo hace la VISTA PREVIA (fuera del repo): ~/FlappyMonster_pruebas/oceano/fondo/
# --apply escribe en assets/ (no pisa lo que exista; los degradados se AÑADEN a gradients.png tras los de la Tundra).
#     ~/.venvs/fm-music/bin/python tools/art/world/make_ocean_sky.py [--apply]
import math, os, sys, random
from PIL import Image

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
os.chdir(REPO)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
_argv, sys.argv = sys.argv, sys.argv[:1]          # (los demás leen sys.argv al importarse)
import make_desert_sky as D
sys.argv = _argv
J, FC, L, rgb, W, S = D.J, D.FC, D.L, D.rgb, D.W, D.S
hline = FC.hline

APPLY = '--apply' in sys.argv
PREV = os.path.expanduser('~/FlappyMonster_pruebas/oceano/fondo')
ID, FIRST = 'ocean', 36

GRADS = {
    'day':   ['58b4ec', '78c6f0', '9cd8f2', 'c0e8f2', 'e4f4ea'],
    'dusk':  ['5a5cae', '9068b4', 'd080a4', 'f0a48c', 'fcd098'],
    'night': ['1e3470', '2a4c8a', '3a68a2', '5086b4', '74a6c0'],
}
SEAF, SEAFL, SEAFD = rgb('86c4dc'), rgb('a6d8e6'), rgb('72b4d2')
ISLE = (rgb('a4c6c4'), rgb('8cb2b8'), rgb('7a9eae'))
VOLC = (rgb('b0b4c8'), rgb('9ca2bc'), rgb('8a92b0'))
SMOKE = rgb('d2dce4')
FORT = (rgb('9c94ac'), rgb('867e9c'), rgb('736c8c'))
QUAR = rgb('c4b8b0')
SEAM, SEAML, SEAMD = rgb('6cb2d0'), rgb('98d0e0'), rgb('589fc4')
HULL = (rgb('8c7c94'), rgb('74667f'), rgb('5e526c'))
RUST = rgb('a87078')
ROCK = (rgb('8ea4b2'), rgb('748c9e'), rgb('5e768c'))
SEAN, SEANL, SEAND = rgb('509ec4'), rgb('86c6da'), rgb('408ab4')
BUOY, BUOYL = rgb('b06a6c'), rgb('d0b4ac')


def mound(lay, cx, base, w, h, pal, k=1.6, flat=0):
    """una isla: loma de `w` de ancho y `h` de alto (flat = lo que tiene de meseta)"""
    for x in range(int(cx - w / 2), int(cx + w / 2) + 1):
        d = max(0, abs(x - cx) / (w / 2) - flat) / (1 - flat)
        t = h * (1 - d ** k) + math.sin(x * .9) * .8
        for y in range(int(t)): lay.put(x, base - y, pal[0] if y > t - 2.2 else pal[2] if x > cx + w * .16 + y * .3 else pal[1])


def far():
    lay = L(96)
    HZ = 52
    for y in range(HZ, 96):
        for x in range(W): lay.put(x, y, SEAF)
    # el volcán, con su humo tumbado por el viento
    for y in range(40):
        a, b = 8 + (39 - y) * .0 + y * .95, 8 + y * 1.05
        for x in range(int(-a), int(b) + 1): lay.put(214 + x, HZ - 39 + y, VOLC[0] if x < -a + 3 else VOLC[2] if x > b * .3 else VOLC[1])
    for i in range(46):
        r = 2 + i * .11
        cy = HZ - 43 - i * .16 + math.sin(i * .5) * 1.2
        for dy in range(int(-r), int(r) + 1): lay.put(214 - i, cy + dy, SMOKE)
    mound(lay, 262, HZ, 64, 15, ISLE); mound(lay, 176, HZ, 50, 11, ISLE); mound(lay, 24, HZ, 60, 13, ISLE, 1.8); mound(lay, 76, HZ, 34, 7, ISLE); mound(lay, 306, HZ, 30, 6, ISLE)
    # la isla fortaleza: meseta con murallas bajas y el tajo claro de la cantera
    mound(lay, 126, HZ, 66, 14, FORT, 3, .4)
    for (x0, w, h) in ((108, 34, 7), (112, 9, 12), (128, 12, 15)):
        for x in range(x0, x0 + w):
            t = h + (2 if (x - x0) % 4 < 2 else 0)
            for y in range(t): lay.put(x, HZ - 12 - y, FORT[0] if x == x0 or y == t - 1 else FORT[2] if x > x0 + w * .6 else FORT[1])
    for k in range(4):
        for x in range(100 + k, 109 + k * 2):
            for y in (HZ - 2 - k * 3, HZ - 3 - k * 3):
                if lay.im.getpixel((x, y))[3]: lay.put(x, y, QUAR)
    hline(lay, 0, W, HZ, SEAFL)
    r = random.Random(3)
    for i, y in enumerate((55, 59, 64, 71, 79, 88)):
        x = r.randrange(W)
        while x < W + 40:
            n = 5 + i * 2 + r.randrange(10)
            hline(lay, x, x + n, y, SEAFL if (x // 7) % 3 else SEAFD)
            x += 18 + i * 5 + r.randrange(24)
    return lay.im


def swellsea(lay, base, pal, waves, crest):
    """una lámina de agua con lomas: el borde claro y, tras cada cresta, su sombra. → su altura en cada columna"""
    top = [int(round(base - sum(a * math.sin(2 * math.pi * n * x / W + f) for a, n, f in waves))) for x in range(W)]
    for x in range(W):
        s = top[(x + 3) % W] - top[x - 3]
        for y in range(top[x], lay.im.height):
            k = y - top[x]
            lay.put(x, y, pal[1] if k < crest else pal[2] if s > 1 and k < 12 and (x + k) % 2 == 0 and k < 5 + s * 3 else pal[0])
    return top


def boat(lay, x, base, w, face=-1):
    """un barco de chatarra de la flota: casco, caseta, chimenea con humo y un cañón"""
    l_, m_, d_ = HULL
    P = lambda i, y, c: lay.put(x + (i if face < 0 else w - 1 - i), base - y, c)
    h = w // 5
    for y in range(h):
        for i in range(max(0, (h - y) // 2), w - (h - y) // 4): P(i, y, l_ if y == h - 1 else d_ if y < 2 else (RUST if (i // 5 + y) % 6 == 0 else m_))
    for y in range(h, h + w // 5):
        for i in range(int(w * .45), int(w * .8)): P(i, y, l_ if y == h + w // 5 - 1 else m_ if i < w * .66 else d_)
    for y in range(h + w // 5, h + w // 5 + w // 6):
        for i in range(3): P(int(w * .62) + i, y, d_ if i == 2 else RUST)
    for i in range(int(w * .1), int(w * .34)):
        for y in (h + 1, h + 2): P(i, y, d_ if y == h + 1 else l_)
    for y in range(3): P(int(w * .3), h + y, d_)


def mid():
    lay = L(78)
    top = swellsea(lay, 40, (SEAM, SEAML, SEAMD), ((4, 2, .3), (2.5, 5, 1.4)), 2)
    for (x, w, f) in ((40, 46, -1), (150, 36, -1), (262, 40, 1)):
        b = max(top[(x + i) % W] for i in range(w)) + 2
        boat(lay, x, b, w, f)
        for i in range(-2, w + 3):                              # el agua que rompe en el casco
            for k in range(3): lay.put(x + i, b - 1 + k + (i % 3 == 0), SEAML if k == 0 else SEAM)
    bx = 214                                                    # una roca, ancha y baja, con gaviotas
    for i in range(26):
        h = int(9 * math.sin(math.pi * (i + 1) / 27) + 1.2 * math.sin(i * .7))
        for k in range(h): lay.put(bx + i, top[(bx + i) % W] + 3 - k, ROCK[0] if k == h - 1 else ROCK[2] if i > 16 else ROCK[1])
    for (gx, gy) in ((222, 9), (229, 10)):
        for (dx, dy, c) in ((0, 0, SEAFL), (1, 0, SEAFL), (2, 0, ROCK[2]), (0, -1, SEAFL), (-1, -1, BUOYL)): lay.put(gx + dx, top[gx] - gy + 3 + dy, c)
    r = random.Random(6)
    for y in (52, 60, 69):
        x = r.randrange(W)
        while x < W + 30:
            n = 8 + r.randrange(16)
            hline(lay, x, x + n, y, SEAML); hline(lay, x + 2, x + n + 2, y + 1, SEAMD)
            x += 34 + r.randrange(36)
    return lay.im


def near():
    lay = L(48)
    top = swellsea(lay, 24, (SEAN, SEANL, SEAND), ((5, 3, 1), (2, 7, 0)), 2)
    for x in range(W):                                          # la espuma que resbala por la cresta
        if top[x] < 21 and (x * 7) % 5 < 3: lay.put(x, top[x] + 3, SEANL)
        if top[x] < 20 and (x * 5) % 7 < 3: lay.put(x, top[x] + 5, SEANL)
    b = 262
    for i in range(9):                                          # la boya
        for k in range(5): lay.put(b + i, top[b] + 1 - k, BUOYL if k == 3 else BUOY)
    for k in range(7):
        for i in range(3 + k // 4 * 2): lay.put(b + 3 - k // 4 + i, top[b] - 4 - k, BUOY if k != 3 else BUOYL)
    for i in range(-2, 11): lay.put(b + i, top[(b + i) % W] + 1, SEANL)
    r = random.Random(9)
    for y in (34, 41):
        x = r.randrange(W)
        while x < W + 30:
            n = 10 + r.randrange(18)
            hline(lay, x, x + n, y, SEANL); hline(lay, x + 2, x + n + 3, y + 1, SEAND)
            x += 38 + r.randrange(36)
    return lay.im


PAR = (('far', 0.06), ('mid', 0.18), ('near', 0.38))


def build(): return {t: J.grad_frame(c) for t, c in GRADS.items()}, {'far': far(), 'mid': mid(), 'near': near()}


def background(time, grads, layers, camX=900):
    cv = FC.sky_base(grads[time], time)
    for name, p in PAR:
        J.draw_layer(cv, layers[name], p, camX, J.WIN_H - layers[name].height * S, J.TIMES[time])
    return cv


def fl(name): return Image.open(os.path.join(REPO, 'assets/images/world/flappy', name)).convert('RGBA')


def scene(cv):
    body, cap, under = (D.tile('pillar_ocean' + s) for s in ('', '_cap', '_under'))
    k, oy = 64, -48
    for (c, g0, g1) in ((3, 4, 7), (8, 2, 5), (13, 5, 8), (17, 3, 6)):
        for rr in range(1, 12):
            if g0 <= rr <= g1: continue
            cv.alpha_composite(under if rr == g0 - 1 else (cap if rr == g1 + 1 else body), (c * k, oy + rr * k))
    t = J.up(fl('sea.png').crop((0, 0, 16, 16)), 4)
    for x in range(0, cv.width, 64): cv.alpha_composite(t, (x, 664))
    cv.alpha_composite(J.up(Image.open('assets/images/player/monstrito1.png').convert('RGBA'), 6), (5 * 64 + 20, oy + 5 * 64))
    return cv


def main():
    os.makedirs(PREV, exist_ok=True)
    grads, layers = build()
    D.ID = ID
    out = Image.new('RGB', (1280, 720 * 2))
    for j, tm in enumerate(('day', 'dusk')):
        out.paste(scene(background(tm, grads, layers, 900 + j * 1200)).convert('RGB'), (0, j * 720))
    p = os.path.join(PREV, 'vista_previa.png'); out.save(p); print('vista previa:', p)
    if APPLY:
        D.ID, D.FIRST = ID, FIRST
        D.apply(grads, layers)


if __name__ == '__main__':
    main()
