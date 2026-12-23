#!/usr/bin/env python3
# tools/art/world/make_taiga_sky.py
# La TAIGA (zona 4 de la campaña Flappy, docs/design/flappy-zone-4-taiga.md): fondo de SUPERFICIE `taiga`.
# Bosque de abetos hasta donde se ve, con sol bajo de invierno; en medio, el aserradero del Monstruo Malvado y lo que ya ha talado.
# Arte a 1x; el juego lo dibuja a x4.
#   taiga_far    lomas cubiertas de bosque, dos cordales, y una sierra pálida detrás
#   taiga_mid    abetos grandes, el aserradero (chimenea, sierra parada, cinta) y el claro con tocones
#   taiga_near   abetos jóvenes, troncos apilados, tocones y piñas (la comida de la zona) sobre la nieve
#   + 3 degradados propios (día frío con horizonte cálido / atardecer / noche), cuadros 30..32 de gradients.png
# Todo en VERDE AZULADO apagado y sin blanco puro: el marrón, el blanco, el ámbar y el verde oscuro son de lo que se juega (troncos,
# nieve que cae, resina, ramas). Ningún tronco pelado en pie ni rama suelta con nieve: el fondo no debe parecer un pilar ni una rama.
# Por defecto solo hace la VISTA PREVIA (fuera del repo): ~/FlappyMonster_pruebas/taiga/fondo/
# --apply escribe en assets/ (no pisa lo que exista; los degradados se AÑADEN a gradients.png tras los del Desierto).
#     ~/.venvs/fm-music/bin/python tools/art/world/make_taiga_sky.py [--apply]
import math, os, sys, random
from PIL import Image

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
os.chdir(REPO)                                    # (make_jungle_sky usa rutas relativas a la raíz)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
_argv, sys.argv = sys.argv, sys.argv[:1]          # (los demás leen sys.argv al importarse)
import make_desert_sky as D                       # (sillares, columnas de la escena, composición)
sys.argv = _argv
J, FC, L, rgb, W, S = D.J, D.FC, D.L, D.rgb, D.W, D.S

APPLY = '--apply' in sys.argv
PREV = os.path.expanduser('~/FlappyMonster_pruebas/taiga/fondo')
SKY = os.path.join(REPO, 'assets/images/world/sky')
ID, FIRST = 'taiga', 30                           # FIRST = primer cuadro de gradients.png de este bioma

GRADS = {
    'day':   ['7d9fc4', '9cb8d0', 'bccfd8', 'dadfd8', 'f0e2cc'],     # azul frío arriba → sol bajo, crema
    'dusk':  ['2c3560', '5a4a7c', '9a6286', 'd48a80', 'f0bc8c'],
    'night': ['08121f', '0d1c2c', '142a3a', '1d3a48', '284a54'],
}
# (luz, cuerpo, sombra); cuanto más lejos, más claro
PEAK = (rgb('d3dce2'), rgb('c0cdd8'), rgb('b0c0ce'))
HILL1 = (rgb('b4c8cc'), rgb('a0b8c0'), rgb('93adb7'))
HILL2 = (rgb('98b4b8'), rgb('86a4ab'), rgb('78979f'))
MID = (rgb('86a8a6'), rgb('668c90'), rgb('52777f'))
MIDSNOW = (rgb('c2d2d8'), rgb('acc0ca'), rgb('98afbc'))
HUT = (rgb('9c9498'), rgb('827a86'), rgb('6a6474'))
NEAR = (rgb('4f7a7c'), rgb('3c6268'), rgb('2e4e58'))
NSNOW = (rgb('a4bccb'), rgb('8ba6b9'), rgb('7490a6'))
LOG = (rgb('8a7c84'), rgb('6e6270'), rgb('564e60'))
CONE = (rgb('8c6a62'), rgb('6c5058'))


def fir(lay, cx, base, h, pal, seed, snow=None):
    """abeto: pisos de ramas dentados, luz a la izquierda y sombra a la derecha; `snow` = un toque en los bordes de luz"""
    l_, m_, d_ = pal
    r = random.Random(seed)
    tier, y0 = max(4, h // 6), base - h
    for y in range(y0, base):
        t = y - y0
        k = t % tier
        half = 0.6 + (t - k) * 0.24 + k * 0.62
        if t < 3: half = t * 0.4
        jag = r.randrange(2) if k == tier - 1 else 0
        for x in range(int(round(cx - half - jag)), int(round(cx + half + jag)) + 1):
            f = (x - cx) / (half + 0.01)
            c = l_ if f < -0.45 else (d_ if f > 0.25 or k == 0 and t > 3 else m_)
            if snow and k >= tier - 2 and f < -0.35 and t > 4: c = snow
            lay.put(x, y, c)


def ground(lay, base, waves, pal, seed=0, marks=0):
    """nieve suave: suma de ondas que casan en el borde; una línea de luz arriba"""
    l_, m_, d_ = pal
    top = []
    for x in range(W):
        y = base - sum(a * math.sin(2 * math.pi * n * x / W + p) for a, n, p in waves)
        top.append(int(round(y)))
        for yy in range(top[-1], lay.h): lay.put(x, yy, l_ if yy < top[-1] + 2 else m_)
    r = random.Random(seed)
    for _ in range(marks):
        x = r.randrange(W); y = top[x] + 3 + r.randrange(14)
        for k in range(3 + r.randrange(7)):
            if y > top[(x + k) % W] + 2 and y < lay.h: lay.put(x + k, y, d_)
    return top


def ridge(lay, base, waves, pal, seed, size):
    """cordal cubierto de bosque: las puntas de los abetos hacen el borde; manchas de sombra dentro"""
    l_, m_, d_ = pal
    r = random.Random(seed)
    ys = [base - sum(a * math.sin(2 * math.pi * n * x / W + p) for a, n, p in waves) for x in range(W)]
    for x in range(W):
        for y in range(int(ys[x]), lay.h): lay.put(x, y, m_)
    for row in range(5):                                # filas de copas, de atrás a delante
        x = r.randrange(4)
        while x < W:
            h = size + r.randrange(size)
            b = int(ys[x]) + row * size + 3
            for t in range(h):
                half = t * 0.42
                for dx in range(-int(half), int(half) + 1):
                    if b - h + t < lay.h: lay.put(x + dx, b - h + t, l_ if dx < 0 and t < h * .6 else (d_ if dx > half * .3 else m_))
            x += size - 1 + r.randrange(size)


def far():
    lay = L(112)
    for x in range(W):                                  # la sierra pálida
        y = 30 - 13 * math.sin(2 * math.pi * 2 * x / W + .6) - 8 * abs(math.sin(2 * math.pi * 3.5 * x / W)) - 4 * math.sin(2 * math.pi * 7 * x / W)
        for yy in range(int(y), 112):                   # (la cara de sombra, en diagonal ladera abajo)
            u = x - (yy - y) * .7
            s = math.cos(2 * math.pi * 2 * u / W + .6) + .8 * math.cos(2 * math.pi * 7 * u / W)
            lay.put(x, yy, PEAK[0] if yy < y + 5 + (x * 7 % 5) else (PEAK[2] if s < -0.1 else PEAK[1]))
    ridge(lay, 60, ((8, 1, .4), (5, 3, 2)), HILL1, 4, 5)
    ridge(lay, 84, ((7, 2, 3.4), (3, 5, 1)), HILL2, 5, 7)
    return lay.im


def stump(lay, x, base, w, h, pal):
    l_, m_, d_ = pal
    for y in range(base - h, base + 2):
        for k in range(w): lay.put(x + k, y, l_ if k == 0 else (d_ if k >= w - 2 else m_))
    for k in range(w): lay.put(x + k, base - h, l_)


def sawmill(lay, x0, base):
    """el aserradero: nave de tablas con tejado a un agua nevado, chimenea, la sierra parada en la fachada y la cinta con un tronco"""
    l_, m_, d_ = HUT
    for y in range(base - 24, base + 3):                # la nave
        for x in range(x0, x0 + 50): lay.put(x, y, l_ if x < x0 + 2 else (d_ if (x - x0) % 6 == 5 or x > x0 + 44 else m_))
    for y in range(base - 12, base + 3):                # el portón
        for x in range(x0 + 32, x0 + 43): lay.put(x, y, d_)
    for x in range(x0 + 36, x0 + 42):                   # la chimenea
        for y in range(base - 52, base - 28): lay.put(x, y, l_ if x == x0 + 36 else (d_ if x > x0 + 39 else m_))
    for x in range(x0 + 35, x0 + 43): lay.put(x, base - 53, d_)
    for i in range(-4, 55):                             # el tejado, más alto a la derecha, con su nieve
        y = base - 24 - i // 5
        for k in range(8): lay.put(x0 + i, y - k, d_ if k < 3 else (MIDSNOW[0] if k > 5 else MIDSNOW[1]))
    cx, cy = x0 + 15, base - 9                          # la sierra
    for y in range(cy - 9, cy + 10):
        for x in range(cx - 9, cx + 10):
            d = math.hypot(x - cx, y - cy)
            tooth = 7.2 + (1.4 if int((math.atan2(y - cy, x - cx) + 4) * 4.4) % 2 else 0)
            if d < tooth: lay.put(x, y, MIDSNOW[2] if d > 2.4 else d_)
    for i in range(30):                                 # la cinta, bajando a la izquierda
        y = base - 10 + i // 4
        for k in range(3): lay.put(x0 - i, y + k, m_ if k == 0 else d_)
        if i % 9 == 8:
            for yy in range(y + 3, base + 6): lay.put(x0 - i, yy, d_)
    for i in range(6, 20):
        for k in range(5): lay.put(x0 - i, base - 15 + i // 4 + k, l_ if k < 2 else m_)


def mid():
    lay = L(104)
    B = 88
    for (x, h, s) in ((6, 62, 1), (22, 48, 2), (40, 72, 3), (58, 54, 4), (74, 40, 5), (212, 52, 6), (230, 74, 7), (250, 58, 8), (268, 46, 9), (284, 68, 10), (304, 52, 11)):
        fir(lay, x, B + 4, h, MID, s)
    sawmill(lay, 140, B - 2)
    ground(lay, B, ((4, 1, 1.2), (2, 3, .4)), MIDSNOW, 3, 90)
    for (x, w, h) in ((94, 7, 6), (106, 5, 4), (196, 6, 5)): stump(lay, x, B + 3, w, h, HUT)
    return lay.im


def cone(lay, x, y):
    for (dx, dy) in ((1, 0), (2, 0), (0, 1), (1, 1), (2, 1), (3, 1), (0, 2), (1, 2), (2, 2), (3, 2), (1, 3), (2, 3)):
        lay.put(x + dx, y + dy, CONE[(dx + dy) % 2])


def near():
    lay = L(60)
    B = 46
    for (x, h, s) in ((18, 36, 21), (34, 24, 22), (128, 30, 23), (222, 40, 24), (240, 26, 25), (206, 20, 26)):
        fir(lay, x, B + 4, h, NEAR, s, NSNOW[0])
    l_, m_, d_ = LOG                                    # troncos apilados, vistos de frente
    for (cx, cy) in ((66, 44), (76, 44), (86, 44), (71, 36), (81, 36)):
        for y in range(-5, 6):
            for x in range(-5, 6):
                d = math.hypot(x, y)
                if d < 5.2: lay.put(cx + x, cy + y, d_ if d > 4.1 else (l_ if int(d) % 2 == 0 else m_))
    ground(lay, B, ((3, 2, .3), (1.6, 5, 2)), NSNOW, 8, 70)
    for (x, w, h) in ((160, 10, 8), (178, 7, 5), (284, 9, 7)): stump(lay, x, B + 3, w, h, LOG)
    for (x, y) in ((104, 46), (112, 48), (150, 47), (262, 47), (300, 48)): cone(lay, x, y)
    BAY = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))        # la sombra del pie, tramada
    for x in range(W):
        for y in range(46, 60):
            if (y - 46) / 12.0 > (BAY[y % 4][x % 4] + 0.5) / 16.0: lay.put(x, y, NSNOW[2])
    return lay.im


PAR = (('far', 0.08), ('mid', 0.2), ('near', 0.38))


def build():
    return {t: J.grad_frame(c) for t, c in GRADS.items()}, {'far': far(), 'mid': mid(), 'near': near()}


def background(time, grads, layers, camX=900):
    cv = FC.sky_base(grads[time], time)
    for name, p in PAR:
        J.draw_layer(cv, layers[name], p, camX, J.WIN_H - layers[name].height * S, J.TIMES[time])
    return cv


def fl(name): return Image.open(os.path.join(REPO, 'assets/images/world/flappy', name)).convert('RGBA')


def snowfloor(cv, y=664):
    t = J.up(fl('deepsnow.png').crop((0, 0, 16, 16)), 4)
    for x in range(0, cv.width, 64): cv.alpha_composite(t, (x, y))


def scene(cv):
    """pilares, ramas, resina y nieve honda de verdad delante, y el monstruo"""
    body, cap, under = (D.tile('pillar_taiga' + s) for s in ('', '_cap', '_under'))
    k, oy = 64, -48
    for (c, g0, g1) in ((3, 4, 7), (8, 2, 5), (13, 5, 8), (17, 3, 6)):
        for rr in range(1, 12):
            if g0 <= rr <= g1: continue
            cv.alpha_composite(under if rr == g0 - 1 else (cap if rr == g1 + 1 else body), (c * k, oy + rr * k))
    br = J.up(fl('snowbranch-Sheet.png').crop((0, 0, 32, 16)), 4)
    for (c, r) in ((1, 3), (11, 4)): cv.alpha_composite(br, (c * k, oy + r * k))
    snowfloor(cv)
    cv.alpha_composite(J.up(Image.open('assets/images/player/monstrito1.png').convert('RGBA'), 6), (5 * 64 + 20, oy + 5 * 64))
    return cv


def main():
    os.makedirs(PREV, exist_ok=True)
    grads, layers = build()
    D.ID = ID
    D.layer_sheet(grads, layers).convert('RGB').save(os.path.join(PREV, 'capas.png'))
    out = Image.new('RGB', (1280, 720 * 3))
    for j, tm in enumerate(('day', 'dusk', 'night')):
        out.paste(scene(background(tm, grads, layers)).convert('RGB'), (0, j * 720))
        J.label(out, tm, (16, j * 720 + 16), 16)
    p = os.path.join(PREV, 'vista_previa.png'); out.save(p); print('vista previa:', p)
    if APPLY:
        D.ID, D.FIRST = ID, FIRST
        D.apply(grads, layers)


if __name__ == '__main__':
    main()
