#!/usr/bin/env python3
# tools/art/world/make_swamp_sky.py
# El PANTANO (zona 2 de la campaña Flappy, docs/design/flappy-zone-2-swamp.md): fondo de SUPERFICIE `swamp`.
# Ciénaga brumosa: cipreses y manglares retorcidos con musgo colgando, raíces en arco sobre el agua quieta, juncos
# y espadañas cerca y bruma verde que espesa hacia abajo. Arte a 1x; el juego lo dibuja a x4.
#   swamp_far    cipreses lejanos (bruma clara) sobre una línea de agua
#   swamp_mid    árboles más grandes y retorcidos, uno seco sin copa, musgo largo
#   swamp_near   orillas de barro con juncos y espadañas que se hunden en la bruma
#   + 3 degradados propios (día verdoso / atardecer ocre / noche), cuadros 24..26 de gradients.png
# Colores claros y apagados: los troncos del nivel (pilares del Pantano, casi negros) se leen siempre por delante.
# Por defecto solo hace la VISTA PREVIA (fuera del repo):
#   ~/FlappyMonster_pruebas/pantano/   (vista_previa.png: las tres horas con troncos de verdad delante,
#                                       capas.png, capas/ con cada PNG a su tamaño)
# --apply escribe en assets/ (no pisa lo que exista; los degradados se AÑADEN a gradients.png como cuadros 24..26:
# tras make_valley_sky.py --apply y make_starway_sky.py --apply).
# Desde la raíz del repo:
#     ~/.venvs/fm-music/bin/python tools/art/world/make_swamp_sky.py [--apply]
import os, sys, random
from PIL import Image

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
os.chdir(REPO)                                    # (make_jungle_sky usa rutas relativas a la raíz)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
_argv, sys.argv = sys.argv, sys.argv[:1]          # (make_jungle_sky lee sys.argv al importarse)
import make_jungle_sky as J                       # capa L, degradados, composición como Sky.lua, etiquetas
import make_frozen_coast_sky as FC                # sky_base con degradado propio
sys.argv = _argv

APPLY = '--apply' in sys.argv
PREV = os.path.expanduser('~/FlappyMonster_pruebas/pantano')
SKY = os.path.join(REPO, 'assets/images/world/sky')
W, S = J.W, J.S
rgb, L = J.rgb, J.L
ID = 'swamp'
FIRST = 24                                        # primer cuadro de gradients.png de este bioma

GRADS = {
    'day':   ['86a49a', '98b2a2', 'acc0a6', 'c0cca8', 'd2d6b0'],     # gris verdoso arriba → bruma amarillenta abajo
    'dusk':  ['3a3c5c', '5a4c66', '86646a', 'ae8a6a', 'c6aa76'],
    'night': ['08120e', '0c1914', '10201a', '152820', '1a3026'],
}

# árboles: (luz, cuerpo, sombra) por capa; cuanto más lejos, más claro (bruma)
FAR = (rgb('b6c4b2'), rgb('a4b4a4'), rgb('94a698'))
FAR_MOSS = rgb('aabca2')
FAR_WATER = (rgb('b2c2b6'), rgb('c2d0c0'))
MID = (rgb('8e9e88'), rgb('7a8c7a'), rgb('66786a'))
MID_MOSS = rgb('84987a')
MID_WATER = (rgb('94a69a'), rgb('a6b6a8'))
NEAR = (rgb('6a7660'), rgb('56624e'), rgb('444e3e'))
REED = (rgb('74845e'), rgb('5c6c4a'))
CATTAIL = rgb('6e5a44')
HAZE = (rgb('92a290'), rgb('687a66'), rgb('465444'))


def hline(lay, x0, x1, y, c):
    for x in range(int(x0), int(x1) + 1): lay.put(x, y, c)


def trunk(lay, cx, base, h, wb, wt, pal, lean=0.0, seed=0):
    """tronco que se ensancha abajo (ciprés): luz a la izquierda, sombra a la derecha; devuelve x del centro arriba"""
    l_, m_, d_ = pal
    top = base - h
    for y in range(top, base):
        t = (y - top) / float(h)                       # 0 arriba → 1 abajo
        w = wt + (wb - wt) * t * t                      # ensanche de la base
        off = lean * (1 - t) * h                        # se inclina hacia arriba
        x0 = int(round(cx + off - w / 2)); x1 = int(round(cx + off + w / 2)) - 1
        for x in range(x0, x1 + 1):
            c = m_
            if x == x0: c = l_
            elif x >= x1 - max(0, int(w) // 4): c = d_
            lay.put(x, y, c)
    return int(round(cx + lean * h))


def roots(lay, cx, base, spread, n, col, seed):
    """raíces en arco que salen del pie del tronco y bajan al agua"""
    r = random.Random(seed)
    for i in range(n):
        side = -1 if i % 2 == 0 else 1
        x1 = cx + side * (spread * (0.5 + 0.5 * r.random()))
        h = 3 + r.randrange(4)
        steps = int(abs(x1 - cx)) + 1
        for k in range(steps + 1):
            t = k / float(steps)
            x = cx + (x1 - cx) * t
            y = base - h * 4 * t * (1 - t) - 1 + t       # arco: sube y vuelve al agua
            lay.put(int(x), int(y), col)


def canopy(lay, cx, top, rx, pal, moss, seed, moss_len=(4, 12)):
    """copa plana de ciprés (unas manchas) con barbas de musgo colgando debajo"""
    l_, m_, d_ = pal
    r = random.Random(seed)
    blobs = [(cx + dx, top + dy, rr) for (dx, dy, rr) in
             ((-rx * 0.6, 3, rx * 0.45), (0, -2, rx * 0.55), (rx * 0.6, 3, rx * 0.45),
              (-rx * 0.25, 5, rx * 0.5), (rx * 0.3, 5, rx * 0.45), (-rx * 0.1, -5, rx * 0.35))]
    for (bx, by, rr) in blobs:
        lay.blob(bx, by, rr, m_, l_, d_, ry=max(3, rr * 0.75))
    # el borde de abajo de la copa y el musgo que cuelga
    for x in range(int(cx - rx), int(cx + rx) + 1):
        bottom = None
        for y in range(top + int(rx), top - int(rx), -1):
            if lay.has(x, y) and lay.get(x, y) != moss: bottom = y; break
        if bottom is None or r.random() < 0.45: continue
        ln = r.randrange(*moss_len)
        for y in range(bottom + 1, bottom + 1 + ln):
            if y == bottom + ln and r.random() < 0.5: continue
            lay.put(x, y, moss)


def branch(lay, x, y, dx, dy, n, col):
    for k in range(n):
        lay.put(int(x + dx * k), int(y + dy * k), col)


def water(lay, base, h, pal, seed):
    """agua quieta: banda plana con rayitas de reflejo"""
    r = random.Random(seed)
    for y in range(base, base + h):
        hline(lay, 0, W - 1, y, pal[0])
    for _ in range(26):
        x = r.randrange(W); y = base + 1 + r.randrange(max(1, h - 1))
        hline(lay, x, x + 2 + r.randrange(6), y, pal[1])


def cypress(lay, cx, base, h, pal, moss, seed, wb=10, wt=3, rx=14, lean=0.0, root_n=4):
    top_x = trunk(lay, cx, base, h, wb, wt, pal, lean, seed)
    roots(lay, cx, base, wb * 1.3, root_n, pal[2], seed)
    r = random.Random(seed)
    # dos ramas que salen del tronco hacia los lados
    for side in (-1, 1):
        yy = base - int(h * (0.55 + 0.15 * r.random()))
        xx = cx + lean * (base - yy)
        branch(lay, xx, yy, side * 1, -0.6, 4 + r.randrange(4), pal[2])
    canopy(lay, top_x, base - h - 2, rx, pal, moss, seed)


def dead_tree(lay, cx, base, h, pal, moss, seed):
    """árbol seco sin copa: tronco retorcido y ramas peladas con algo de musgo"""
    trunk(lay, cx, base, h, 16, 5, pal, 0.08, seed)
    roots(lay, cx, base, 12, 4, pal[2], seed)
    r = random.Random(seed)
    tops = [(cx + 0.08 * h, base - h)]
    for (fy, side, ln) in ((0.45, -1, 10), (0.62, 1, 12), (0.8, -1, 7), (0.9, 1, 6)):
        yy = base - int(h * fy)
        xx = cx + 0.08 * h * fy
        branch(lay, xx, yy, side, -0.7, ln, pal[1])
        branch(lay, xx + side, yy, side, -0.7, ln - 2, pal[2])
        ex, ey = xx + side * ln, yy - 0.7 * ln
        for k in range(r.randrange(3, 7)):           # musgo colgando de la punta
            lay.put(int(ex - side * 2), int(ey + 1 + k), moss)
        tops.append((ex, ey))


def far():
    B = 120
    lay = L(B + 8)
    r = random.Random(3)
    for (cx, h, rx) in ((14, 70, 13), (52, 88, 16), (92, 58, 12), (128, 96, 17), (170, 66, 13), (204, 84, 15),
                        (246, 62, 12), (282, 92, 16), (312, 56, 11)):
        cypress(lay, cx, B, h, FAR, FAR_MOSS, cx, wb=12, wt=5, rx=rx + 3, lean=r.choice((-0.06, 0.0, 0.05)), root_n=3)
    water(lay, B, 8, FAR_WATER, 4)
    return lay.im


def mid():
    B = 100
    lay = L(B + 8)
    cypress(lay, 40, B, 78, MID, MID_MOSS, 11, wb=22, wt=7, rx=26, lean=-0.05, root_n=6)
    dead_tree(lay, 118, B, 70, MID, MID_MOSS, 12)
    cypress(lay, 188, B, 88, MID, MID_MOSS, 13, wb=24, wt=8, rx=28, lean=0.06, root_n=6)
    cypress(lay, 268, B, 64, MID, MID_MOSS, 14, wb=18, wt=6, rx=22, lean=0.0, root_n=5)
    water(lay, B, 8, MID_WATER, 15)
    return lay.im


def reed(lay, x, base, h, col, cat=False):
    for y in range(base - h, base): lay.put(x, y, col)
    if cat:                                            # espadaña: cabeza marrón de 2x4
        for y in range(base - h - 1, base - h + 3):
            lay.put(x, y, CATTAIL); lay.put(x + 1, y, CATTAIL)
        lay.put(x, base - h - 2, col)


def near():
    lay = L(64)
    B = 64
    G = 36                                     # donde empieza la bruma del fondo
    r = random.Random(31)
    # orillas de barro: montículos bajos con borde de luz arriba
    for (x, w, h) in ((0, 40, 8), (58, 30, 12), (110, 46, 6), (170, 36, 14), (226, 40, 9), (282, 38, 11)):
        for xx in range(x, x + w):
            k = 1 - abs((xx - x) / float(w) * 2 - 1)    # 1 en el centro
            top = G - int(h * (0.4 + 0.6 * k))
            for yy in range(top, B):
                lay.put(xx, yy, NEAR[0] if yy == top else (NEAR[1] if (xx - x) < w * 0.7 else NEAR[2]))
        # juncos y espadañas sobre la orilla
        for i in range(w // 4):
            xx = x + 2 + r.randrange(max(1, w - 4))
            k = 1 - abs((xx - x) / float(w) * 2 - 1)
            top = G - int(h * (0.4 + 0.6 * k))
            reed(lay, xx, top, 5 + r.randrange(9), REED[i % 2], cat=r.random() < 0.3)
    # la bruma del fondo: tramado ordenado que espesa hacia abajo hasta una sombra sólida
    BAY = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
    for x in range(W):
        for y in range(G - 6, B):
            t = (y - (G - 6)) / float(B - 1 - (G - 6))
            if t >= 0.9: lay.put(x, y, HAZE[2]); continue
            thr = (BAY[y % 4][x % 4] + 0.5) / 16.0
            if t * 1.15 > thr:
                lay.put(x, y, HAZE[0] if t < 0.4 else (HAZE[1] if t < 0.7 else HAZE[2]))
    return lay.im


PAR = (('far', 0.08), ('mid', 0.2), ('near', 0.38))


def build():
    grads = {t: J.grad_frame(c) for t, c in GRADS.items()}
    layers = {'far': far(), 'mid': mid(), 'near': near()}
    return grads, layers


def background(time, grads, layers, camX=900):
    cv = FC.sky_base(grads[time], time)
    for name, p in PAR:
        im = layers[name]
        J.draw_layer(cv, im, p, camX, J.WIN_H - im.height * S, J.TIMES[time])
    return cv


# ── La escena: troncos de verdad (pilares del Pantano) desde arriba y abajo y el monstruo ─────────────────
TIL = os.path.join(REPO, 'assets/images/world/tiles')


def tile(name): return Image.open(os.path.join(TIL, name + '.png')).convert('RGBA')


def scene(cv):
    body, cap = tile('pillar_swamp'), tile('pillar_swamp_cap')
    capd = cap.transpose(Image.FLIP_TOP_BOTTOM)
    k, oy, rows = 64, -48, 12
    floor = rows - 1
    for (c, gap0, gap1) in ((3, 4, 7), (8, 2, 5), (13, 5, 8), (17, 3, 6)):
        for rr in range(1, floor):
            if gap0 <= rr <= gap1: continue
            im = capd if rr == gap0 - 1 else (cap if rr == gap1 + 1 else body)
            cv.alpha_composite(im, (c * k, oy + rr * k))
    p = J.up(Image.open(os.path.join(REPO, 'assets/images/player/monstrito1.png')).convert('RGBA'), 6)
    cv.alpha_composite(p, (5 * 64 + 20, oy + 5 * 64))
    return cv


def layer_sheet(grads, layers):
    out = Image.new('RGBA', (1060, 820), rgb('20242a'))
    J.label(out, 'swamp - capas a x2 (320 de ancho = se repite)', (20, 14), 12)
    y = 44
    for n in ('far', 'mid', 'near'):
        im = J.up(layers[n], 2)
        out.alpha_composite(grads['day'].resize((im.width, im.height), Image.NEAREST), (20, y))
        out.alpha_composite(im, (20, y))
        J.label(out, '%s_%s (%dx%d)' % (ID, n, layers[n].width, layers[n].height), (20, y + im.height + 4), 8)
        y += im.height + 20
    for i, t in enumerate(('day', 'dusk', 'night')):
        out.alpha_composite(grads[t].resize((40, 240), Image.NEAREST), (700 + i * 60, 60))
        J.label(out, t, (700 + i * 60, 310), 8)
    return out


def main():
    os.makedirs(os.path.join(PREV, 'capas'), exist_ok=True)
    grads, layers = build()
    for n, im in layers.items(): im.save(os.path.join(PREV, 'capas', '%s_%s.png' % (ID, n)))
    layer_sheet(grads, layers).convert('RGB').save(os.path.join(PREV, 'capas.png'))
    out = Image.new('RGB', (1280, 720 * 3), rgb('20242a'))
    for j, tm in enumerate(('day', 'dusk', 'night')):
        im = scene(background(tm, grads, layers))
        im.convert('RGB').save(os.path.join(PREV, 'escena_%s.png' % tm))
        out.paste(im.convert('RGB'), (0, j * 720))
        J.label(out, tm, (16, j * 720 + 16), 16)
    out.save(os.path.join(PREV, 'vista_previa.png'))
    print('vista previa:', os.path.join(PREV, 'vista_previa.png'))
    if APPLY: apply(grads, layers)


def apply(grads, layers):
    """escribe las capas en assets/ (no pisa nada que exista) y añade los 3 degradados (cuadros 24..26)"""
    for n, im in layers.items():
        path = os.path.join(SKY, '%s_%s.png' % (ID, n))
        if os.path.exists(path): print('  %s ya existe: no se toca' % path); continue
        im.save(path); print('  %-52s %dx%d' % (os.path.relpath(path, REPO), im.width, im.height))
    gp = os.path.join(SKY, 'gradients.png')
    g = Image.open(gp).convert('RGBA')
    if g.width == (FIRST - 1) * 8:
        ng = Image.new('RGBA', (g.width + 24, 180)); ng.paste(g, (0, 0))
        for i, t in enumerate(('day', 'dusk', 'night')): ng.paste(grads[t], (g.width + i * 8, 0))
        ng.save(gp); print('  %s: +3 cuadros (%d..%d)' % (os.path.relpath(gp, REPO), FIRST, FIRST + 2))
    else:
        print('  %s tiene %d cuadros (se esperaban %d): no se toca' % (gp, g.width // 8, FIRST - 1))


if __name__ == '__main__':
    main()
