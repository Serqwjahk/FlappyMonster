#!/usr/bin/env python3
# tools/art/world/make_tundra_sky.py
# La TUNDRA (zona 5 de la campaña Flappy, docs/design/flappy-zone-5-tundra.md): fondo de SUPERFICIE `tundra`. Noche polar sobre el mar
# helado: aurora que se mueve, montes de hielo, barcos atrapados y, en medio, la base del Monstruo Malvado con su foco encendido.
# Arte a 1x; el juego lo dibuja a x4.
#   tundra_aurora, tundra_aurora2   dos cortinas de aurora (capas aditivas, de noche; Sky.lua las hace ir a la deriva, una a cada lado)
#   tundra_far    montes de hielo y la barrera, con tres barcos atrapados a lo lejos
#   tundra_mid    la banquisa: la torre de vigilancia (foco ámbar), un barco grande escorado y témpanos bajos
#   tundra_near   crestas de presión, un agujero de pesca y un secadero con pescado (la comida de la zona)
#   + 3 degradados propios (día pálido / atardecer / noche), cuadros 33..35 de gradients.png
# El monstruo es NEGRO: la noche es azul verdosa y CLARA (el bioma lleva su propio tinte de noche en Sky.lua), nunca oscura. Nada alto,
# estrecho y claro en pie: el fondo no debe parecer un pilar de hielo.
# Por defecto solo hace la VISTA PREVIA (fuera del repo): ~/FlappyMonster_pruebas/tundra/fondo/
# --apply escribe en assets/ (no pisa lo que exista; los degradados se AÑADEN a gradients.png tras los de la Taiga).
#     ~/.venvs/fm-music/bin/python tools/art/world/make_tundra_sky.py [--apply]
import math, os, sys, random
from PIL import Image, ImageChops

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
os.chdir(REPO)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
_argv, sys.argv = sys.argv, sys.argv[:1]          # (los demás leen sys.argv al importarse)
import make_desert_sky as D
sys.argv = _argv
J, FC, L, rgb, W, S = D.J, D.FC, D.L, D.rgb, D.W, D.S
poly, hline, vline, crystal, ice_wall = FC.poly, FC.hline, FC.vline, FC.crystal, FC.ice_wall

APPLY = '--apply' in sys.argv
PREV = os.path.expanduser('~/FlappyMonster_pruebas/tundra/fondo')
SKY = os.path.join(REPO, 'assets/images/world/sky')
ID, FIRST = 'tundra', 33
NIGHT = (0.74, 0.84, 0.96)                        # = Sky.BIOMES tundra.tints.night

GRADS = {
    'day':   ['8fb6d8', 'a4c6e0', 'bad4e6', 'd0e0ea', 'e6ece8'],
    'dusk':  ['46508a', '6c629c', '9a78a8', 'c896a8', 'eec0b0'],
    'night': ['20406e', '285284', '356896', '4a82a6', '68a0b4'],     # noche polar CLARA
}
PEAK = (rgb('9fc0d4'), rgb('86a8c2'), rgb('7496b4'))
WALL = (rgb('b4d2e0'), rgb('92b6cc'), rgb('7a9ebc'))
SEAF, SEAFL = rgb('6c94b2'), rgb('88aec6')
SHIPF = (rgb('6a7c98'), rgb('56688a'), rgb('4c5c7c'))
SEAM, SEAML, SEAMD = rgb('8cb0c6'), rgb('aecbd8'), rgb('7498b4')
ICEM = (rgb('b8d4e0'), rgb('94b8cc'), rgb('7698b6'))
HULL = (rgb('6e6c84'), rgb('565670'), rgb('44445c'))
RUST = rgb('86606a')
LAMP = rgb('f09a2c')                              # (ámbar: Sky.lua lo ve incandescente y brilla)
SNOW, SNOWL, SNOWD = rgb('b0c8d8'), rgb('d0e0ea'), rgb('90acc4')
ICEN = (rgb('9cc0d4'), rgb('7ca4c0'), rgb('5e86a8'))
WOOD, WOODL = rgb('54506a'), rgb('6e6a82')
FISH, FISHL = rgb('6e90ac'), rgb('9ab8c8')


def ship(lay, x, base, w, pal, lean=0, masts=2, big=False):
    """barco atrapado: casco con la proa a la izquierda, puente y palos cortos; `lean` = lo que se levanta la popa"""
    l_, m_, d_ = pal
    h = max(4, w // 5)
    for i in range(w):
        up = int(lean * i / w)
        t = h - (max(0, (w * .18 - i)) * .5 if i < w * .18 else 0)
        for k in range(int(t)):
            lay.put(x + i + (0 if k < h - 2 else 1), base - up - k, d_ if k < 2 else (l_ if k == int(t) - 1 else m_))
    bx = x + int(w * .56)
    bw, bh = max(4, w // 4), max(3, w // 6)
    up = int(lean * .7)
    for yy in range(bh):
        for xx in range(bw - (2 if yy > bh * .6 else 0)): lay.put(bx + xx, base - up - h - yy, l_ if xx == 0 else (d_ if xx > bw - 3 else m_))
    if big:
        for k in range(3): lay.put(bx + 2 + k * 3, base - up - h - bh + 3, d_)
    for k in range(masts):
        mx = x + int(w * (.3 + .18 * k)) if k else x + int(w * .3)
        mh = int(w * .42) - k * 3
        for yy in range(mh): lay.put(mx + int(yy * lean / w * .8), base - int(lean * .3) - h - yy, d_)
        for i in range(-3, 4): lay.put(mx + i + int(mh * .7 * lean / w), base - int(lean * .3) - h - int(mh * .7), d_)


def far():
    lay = L(112)
    for x in range(W):                                  # los montes: picos romos de caras planas
        y = 34 - 12 * abs(math.sin(math.pi * 3 * x / W + .5)) - 9 * abs(math.sin(math.pi * 5 * x / W + 1.1)) + 3 * math.sin(2 * math.pi * 9 * x / W)
        for yy in range(int(y), 70):
            u = (x + (yy - y) * .8) % W
            s = math.cos(math.pi * 6 * u / W + 1) + .7 * math.cos(math.pi * 10 * u / W + 2.2)
            lay.put(x, yy, PEAK[0] if yy < y + 3 + (x * 5 % 4) else (PEAK[2] if s < 0 else PEAK[1]))
    HZ = 62
    for y in range(HZ, 112):
        for x in range(W): lay.put(x, y, SEAF)
    ice_wall(lay, 20, 150, HZ, lambda x: 9, 1, WALL, SEAFL, seed=4, step=(16, 30), bevel=(1, 3))
    for (x, w, h, rd) in ((190, 26, 10, .4), (262, 34, 13, .35), (306, 12, 6, .5)): crystal(lay, x, HZ, w, h, rd, WALL, SEAFL)
    for (x, w, k) in ((164, 22, 2), (232, 26, 3), (294, 18, 1)): ship(lay, x, HZ + 1, w, SHIPF, k, 2)
    hline(lay, 0, W, HZ, SEAFL)
    r = random.Random(3)
    for i, y in enumerate((66, 71, 78, 87, 98, 109)):
        x = r.randrange(W)
        while x < W + 40:
            hline(lay, x, x + 5 + i * 2 + r.randrange(10), y, SEAFL)
            x += 18 + i * 5 + r.randrange(24)
    return lay.im


def tower(lay, cx, base):
    """la torre de vigilancia del Monstruo Malvado: patas en aspa, caseta y el foco encendido mirando a la izquierda"""
    l_, m_, d_ = HULL
    for y in range(base - 34, base + 2):
        t = (y - (base - 34)) / 36
        for sx in (-1, 1):
            x = cx + sx * (6 + t * 7)
            lay.put(x, y, m_); lay.put(x + 1, y, d_)
        k = (y - base + 34) % 12
        x = cx - (6 + t * 7) + (12 + 14 * t) * k / 12
        lay.put(x, y, d_); lay.put(2 * cx - x, y, d_)
    for y in range(base - 48, base - 33):
        for x in range(cx - 10, cx + 11): lay.put(x, y, l_ if x == cx - 10 else (d_ if x > cx + 6 else m_))
    for i in range(-13, 14):
        for k in range(3): lay.put(cx + i, base - 49 - k, SNOWL if k == 2 else SNOW)
    for y in range(base - 44, base - 38):
        for x in range(cx - 6, cx + 3): lay.put(x, y, LAMP if (x - cx + 6) % 5 != 4 else d_)
    for y in range(-4, 5):                              # el foco, en el tejado
        for x in range(-5, 5):
            if x * x + y * y < 20: lay.put(cx + 4 + x, base - 57 + y, LAMP if x < -1 else m_)


def mid():
    lay = L(106)
    B = 74
    for y in range(B, 106):
        for x in range(W): lay.put(x, y, SEAM)
    for (x, w, h, rd) in ((4, 40, 16, .35), (108, 22, 8, .5), (282, 34, 13, .4)): crystal(lay, x, B, w, h, rd, ICEM, SEAML)
    ship(lay, 176, B + 3, 74, HULL, 9, 2, True)
    for (x, y) in ((186, 6), (201, 8), (230, 13)):
        for k in range(4): lay.put(x, B + 1 - y + k, RUST)
    for i in range(-6, 84):                             # el hielo que lo aprieta
        h = 3 + int(3 * abs(math.sin(i * .5)) + 2 * abs(math.sin(i * .21 + 1)))
        for k in range(h): lay.put(176 + i, B + 3 - k, ICEM[0] if k == h - 1 else ICEM[1])
    tower(lay, 80, B + 2)
    for i in range(-20, 24):
        h = 3 + int(2 * abs(math.sin(i * .4)))
        for k in range(h): lay.put(80 + i, B + 4 - k, SNOWL if k == h - 1 else SNOW)
    hline(lay, 0, W, B, SEAML)
    r = random.Random(6)
    for y in (B + 7, B + 14, B + 23):
        x = r.randrange(W)
        while x < W + 30:
            n = 8 + r.randrange(16)
            hline(lay, x, x + n, y, SEAML); hline(lay, x + 2, x + n + 2, y + 1, SEAMD)
            x += 34 + r.randrange(36)
    return lay.im


def fish(lay, x, y):
    for (dx, dy, c) in ((1, 0, FISH), (0, 1, FISH), (1, 1, FISHL), (2, 1, FISH), (0, 2, FISH), (1, 2, FISHL), (2, 2, FISH), (0, 3, FISH), (1, 3, FISHL), (2, 3, FISH), (1, 4, FISH), (0, 5, FISH), (2, 5, FISH)):
        lay.put(x + dx, y + dy, c)


def near():
    lay = L(60)
    top = [int(round(44 - 2.5 * math.sin(2 * math.pi * 2 * x / W + .4) - 1.5 * math.sin(2 * math.pi * 5 * x / W + 2))) for x in range(W)]
    g = lambda x: top[int(x) % W]
    r = random.Random(9)
    for gx in (12, 150, 236):                           # crestas de presión: losas inclinadas, bajas y anchas
        for k in range(5):
            x0, h, lean, w = gx + k * 9 + r.randrange(3), 8 + r.randrange(13), r.choice((-7, -5, 5, 7)), 11 + r.randrange(5)
            b = g(x0) + 3
            poly(lay, [(x0, b), (x0 + lean, b - h), (x0 + lean + w, b - h + 2), (x0 + w, b)], ICEN[1])
            poly(lay, [(x0 + w * .55, b), (x0 + lean + w * .55, b - h + 1), (x0 + lean + w, b - h + 2), (x0 + w, b)], ICEN[2])
            for i in range(w + 1): lay.put(x0 + lean + i, b - h - 1 + i * 2 // w, SNOWL)
            for y in range(b - h + 1, b): lay.put(x0 + lean * (b - y) / h, y, ICEN[0])
    for px in (84, 116):                                # el secadero
        for y in range(g(px) - 20, g(px) + 1): lay.put(px, y, WOODL); lay.put(px + 1, y, WOOD)
    for i in range(80, 122): lay.put(i, g(84) - 19, WOODL); lay.put(i, g(84) - 18, WOOD)
    for x in (89, 96, 103, 110): lay.put(x + 1, g(84) - 17, WOOD); fish(lay, x, g(84) - 16)
    for x in range(W):
        for y in range(top[x], 60): lay.put(x, y, SNOWL if y == top[x] else (SNOWD if y > top[x] + 4 and (x // 3 + y * 2) % 11 == 0 else SNOW))
    for (cx, cw) in ((200, 16),):                       # el agujero de pesca, con su caña
        for x in range(cx, cx + cw):
            for y in range(g(x) + 3, g(x) + 6): lay.put(x, y, ICEN[2] if y > g(x) + 3 else SNOWD)
        for i in range(12): lay.put(cx - 4 + i * .8, g(cx) + 2 - i, WOOD)
    BAY = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
    for x in range(W):
        for y in range(48, 60):
            if (y - 48) / 11.0 > (BAY[y % 4][x % 4] + 0.5) / 16.0: lay.put(x, y, SNOWD)
    return lay.im


G, M_, C = (rgb('0e5a3c'), rgb('2ca06a')), (rgb('4a1a56'), rgb('803a86')), (rgb('0c4a5c'), rgb('2a8a94'))


def auroras():
    """dos cortinas (colores oscuros: se SUMAN al cielo)"""
    cols = {'g': G, 'm': M_, 'c': C}
    def low(im):                                        # (Sky.lua la apoya abajo: sitio de sobra debajo para que quede alta)
        out = Image.new('RGBA', (W, 176), (0, 0, 0, 0)); out.paste(im, (0, 0)); return out
    return (low(FC.aurora(cols, 5, [(52, 13, 1, .4, 30, 'g'), (66, 8, 2, 2.6, 12, 'm')])),
            low(FC.aurora(cols, 8, [(84, 11, 1, 2.4, 24, 'c'), (96, 7, 3, 1.0, 13, 'g')])))


PAR = (('far', 0.08), ('mid', 0.2), ('near', 0.38))


def build():
    a, b = auroras()
    return {t: J.grad_frame(c) for t, c in GRADS.items()}, {'far': far(), 'mid': mid(), 'near': near(), 'aurora': a, 'aurora2': b}


def background(time, grads, layers, camX=900):
    cv = FC.sky_base(grads[time], time)
    if time == 'night':
        for n in ('aurora', 'aurora2'):
            up = J.up(layers[n])
            full = Image.new('RGBA', cv.size, (0, 0, 0, 0)); full.alpha_composite(up, (0, 0))
            k = Image.new('RGB', cv.size); k.paste(full.convert('RGB'), mask=full.split()[3])
            cv = ImageChops.add(cv.convert('RGB'), k.point(lambda v: int(v * .7))).convert('RGBA')
    t = NIGHT if time == 'night' else J.TIMES[time]
    for name, p in PAR:
        J.draw_layer(cv, layers[name], p, camX, J.WIN_H - layers[name].height * S, t)
    return cv


def fl(name): return Image.open(os.path.join(REPO, 'assets/images/world/flappy', name)).convert('RGBA')


def scene(cv):
    body, cap, under = (D.tile('pillar_tundra' + s) for s in ('', '_cap', '_under'))
    k, oy = 64, -48
    for (c, g0, g1) in ((3, 4, 7), (8, 2, 5), (13, 5, 8), (17, 3, 6)):
        for rr in range(1, 12):
            if g0 <= rr <= g1: continue
            cv.alpha_composite(under if rr == g0 - 1 else (cap if rr == g1 + 1 else body), (c * k, oy + rr * k))
    t = J.up(fl('icesea.png').crop((0, 0, 16, 16)), 4)
    for x in range(0, cv.width, 64): cv.alpha_composite(t, (x, 664))
    cv.alpha_composite(J.up(Image.open('assets/images/player/monstrito1.png').convert('RGBA'), 6), (5 * 64 + 20, oy + 5 * 64))
    return cv


def main():
    os.makedirs(PREV, exist_ok=True)
    grads, layers = build()
    D.ID = ID
    out = Image.new('RGB', (1280, 720 * 2))
    for j, tm in enumerate(('night', 'day')):
        out.paste(scene(background(tm, grads, layers, 900 + j * 1200)).convert('RGB'), (0, j * 720))
    p = os.path.join(PREV, 'vista_previa.png'); out.save(p); print('vista previa:', p)
    if APPLY:
        D.ID, D.FIRST = ID, FIRST
        D.apply(grads, layers)


if __name__ == '__main__':
    main()
