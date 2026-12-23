#!/usr/bin/env python3
# tools/art/world/make_desert_sky.py
# El DESIERTO (zona 3 de la campaña Flappy, docs/design/flappy-zone-3-desert.md): fondo de SUPERFICIE `desert`.
# Mar de dunas con ruinas: mesetas y pirámides lejanas entre la calima, un arco roto, un templo medio enterrado y un
# obelisco torcido, y cerca dunas con cactus de higos (la comida de la zona). Arte a 1x; el juego lo dibuja a x4.
#   desert_far    mesetas y pirámides malva sobre dunas lejanas
#   desert_mid    ruinas medio enterradas en dunas rosadas
#   desert_near   dunas cercanas con ondas, cactus y sillares caídos
#   + 3 degradados propios (día turquesa → crema / atardecer / noche), cuadros 27..29 de gradients.png
# Todo en MALVA y ROSA apagados, nunca en ocre: el ocre es de lo que se juega (columnas, cortinas, espejismos, tormenta).
# Ninguna columna suelta en pie: aquí hay columnas falsas de verdad y el fondo no debe parecer otra.
# Por defecto solo hace la VISTA PREVIA (fuera del repo):
#   ~/FlappyMonster_pruebas/desierto/fondo/   (vista_previa.png: las tres horas con columnas de verdad delante,
#                                              capas.png, capas/ con cada PNG a su tamaño)
# --apply escribe en assets/ (no pisa lo que exista; los degradados se AÑADEN a gradients.png como cuadros 27..29:
# tras make_swamp_sky.py --apply).
# Desde la raíz del repo:
#     ~/.venvs/fm-music/bin/python tools/art/world/make_desert_sky.py [--apply]
import math, os, sys, random
from PIL import Image

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
os.chdir(REPO)                                    # (make_jungle_sky usa rutas relativas a la raíz)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
_argv, sys.argv = sys.argv, sys.argv[:1]          # (make_jungle_sky lee sys.argv al importarse)
import make_jungle_sky as J                       # capa L, degradados, composición como Sky.lua, etiquetas
import make_frozen_coast_sky as FC                # sky_base con degradado propio
sys.argv = _argv

APPLY = '--apply' in sys.argv
PREV = os.path.expanduser('~/FlappyMonster_pruebas/desierto/fondo')
SKY = os.path.join(REPO, 'assets/images/world/sky')
W, S = J.W, J.S
rgb, L = J.rgb, J.L
ID = 'desert'
FIRST = 27                                        # primer cuadro de gradients.png de este bioma

GRADS = {
    'day':   ['5fa9bd', '82bfc6', 'a8d2cb', 'cfe0cc', 'ece4c8'],     # turquesa arriba → calima crema abajo
    'dusk':  ['3b3566', '6a4678', 'a35f7c', 'd08a80', 'e6b896'],
    'night': ['0c1226', '121a34', '1a2342', '242c4e', '2e3458'],
}

# (luz, cuerpo, sombra) por capa; cuanto más lejos, más claro (calima)
FAR = (rgb('dccbd0'), rgb('ccb8c4'), rgb('b8a4b8'))
FAR_DUNE = (rgb('dcc8c8'), rgb('cdb4bc'), rgb('d6c0c2'))
MID = (rgb('bb9cae'), rgb('a4869e'), rgb('88708e'))
MID_DUNE = (rgb('c6a2a8'), rgb('a98698'), rgb('b6939f'))
NEAR = (rgb('8f6c84'), rgb('775a78'), rgb('5e4866'))
NEAR_DUNE = (rgb('9c7688'), rgb('755874'), rgb('88677f'))
CACT = (rgb('5f8580'), rgb('48696e'), rgb('38525c'))
FIG = rgb('c45c84')


def dunes(lay, base, spec, pal, seed=0, ripples=0):
    """dunas de media luna: spec = [(x de la cresta, alto, ancho a la izquierda, ancho a la derecha)] sobre un suelo a
    `base`. Cara de luz a la izquierda y de sombra a la derecha, separadas por una arista que serpentea hacia abajo"""
    lit, dark, mark = pal
    r = random.Random(seed)
    for x in range(W):
        best, who = base, None
        for i, (cx, h, wl, wr) in enumerate(spec):
            for k in (-W, 0, W):
                d = x - (cx + k)
                t = -d / float(wl) if d < 0 else d / float(wr)
                if t >= 1: continue
                f = (1 - t) ** 1.25 * (1 + 0.5 * t) if d < 0 else (1 - t) ** 1.6
                y = base - h * f
                if y < best: best, who = y, (cx + k, h, wr)
        for y in range(int(round(best)), lay.h):
            c = lit
            if who:
                cx, h, wr = who
                dep = y - (base - h)
                if x > cx + math.sin(dep * 0.16 + cx) * (1.5 + dep * 0.14) + dep * 0.35: c = dark
            lay.put(x, y, c)
    for _ in range(ripples):                           # ondas del viento: rayitas cortas en la cara de luz
        x, y = r.randrange(W), r.randrange(0, lay.h)
        n = 3 + r.randrange(6)
        if all(lay.get(x + k, y) == lit and lay.get(x + k, y - 1) == lit for k in range(n)):
            for k in range(n): lay.put(x + k, y, mark)


def block(lay, x0, y0, w, h, pal, joints=True, seed=0):
    """sillar o muro: luz arriba y a la izquierda, sombra a la derecha, juntas"""
    l_, m_, d_ = pal
    r = random.Random(seed)
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            c = m_
            if y == y0 or x == x0: c = l_
            elif x >= x0 + w - max(1, w // 5): c = d_
            lay.put(x, y, c)
    if joints:
        for y in range(y0 + 5, y0 + h, 6):
            for x in range(x0 + 1, x0 + w - 1):
                if r.random() < 0.7: lay.put(x, y, d_)


def mesa(lay, x0, w, top, base, pal, seed):
    """meseta: cima plana, paredes en escalones y vetas"""
    l_, m_, d_ = pal
    r = random.Random(seed)
    a = b = 0
    for y in range(top, base):
        if y > top + 3 and r.random() < 0.32: a += 1
        if y > top + 3 and r.random() < 0.32: b += 1
        xa, xb = x0 - a, x0 + w + b
        for x in range(xa, xb):
            c = m_
            if y < top + 2 or x < xa + 3: c = l_
            elif x > xb - (xb - xa) // 3: c = d_
            lay.put(x, y, c)
    for k in range(3):                                 # vetas horizontales, rotas
        y = top + 7 + k * 9
        for x in range(x0, x0 + w):
            if y < base and r.random() < 0.6: lay.put(x, y, d_)


def pyramid(lay, cx, h, base, pal, broken=0):
    """pirámide escalonada de dos caras; `broken` = filas que le faltan a la punta"""
    l_, m_, d_ = pal
    for y in range(base - h + broken, base):
        half = (y - (base - h)) // 2 * 2 * 0.72 + 2
        for x in range(int(cx - half), int(cx + half)):
            lay.put(x, y, l_ if x < cx + half * 0.2 else d_)
        if (y - base + h) % 2 == 0:
            for x in range(int(cx - half), int(cx + half * 0.2), 5): lay.put(x + y % 5, y, m_)


def arch(lay, x0, base, w, h, th, pal):
    """arco roto: dos pilas anchas, la rosca y un trozo que falta a la derecha"""
    l_, m_, d_ = pal
    block(lay, x0, base - h, th, h, pal, seed=1)
    block(lay, x0 + w - th - 1, base - 24, th + 4, 24, pal, seed=2)
    for k in range(th + 4):                            # la pila derecha, rota: borde mellado (nunca otra columna en pie)
        for y in range(2 * (k // 4) + (1 if k % 4 == 3 else 0)): lay.put(x0 + w - th - 1 + k, base - 24 + y, (0, 0, 0, 0))
    cx, cy, ro, ri = x0 + w / 2.0, base - h + 1, w / 2.0, w / 2.0 - th + 2
    for y in range(int(cy - ro) - 1, int(cy) + 1):
        for x in range(x0 - 1, x0 + w + 1):
            d = math.hypot(x + 0.5 - cx, y - cy)
            if d > ro or d < ri: continue
            if x > cx + ro * 0.6 - (y % 3): continue     # lo que se cayó
            ang = int(math.degrees(math.atan2(cy - y, x - cx)) / 18)
            lay.put(x, y, l_ if d > ro - 1.5 else (d_ if d < ri + 1.2 else (m_ if ang % 2 else l_ if x < cx - ro * .5 else m_)))


def temple(lay, x0, base, pal):
    """templo medio enterrado: escalinata, muro con vanos oscuros y un dintel partido"""
    l_, m_, d_ = pal
    block(lay, x0, base - 30, 62, 30, pal, seed=5)
    for i in range(4):                                 # vanos
        for y in range(base - 22, base):
            for x in range(x0 + 7 + i * 14, x0 + 14 + i * 14):
                if y == base - 22 and x in (x0 + 7 + i * 14, x0 + 13 + i * 14): continue
                lay.put(x, y, d_)
    block(lay, x0 - 4, base - 36, 44, 7, pal, joints=False)      # dintel, partido a la derecha
    block(lay, x0 + 2, base - 41, 30, 5, pal, joints=False)
    block(lay, x0 + 70, base - 9, 11, 9, pal, joints=False)      # trozo caído


def obelisk(lay, cx, base, h, pal):
    """obelisco torcido, con la punta"""
    l_, m_, d_ = pal
    for y in range(base - h, base):
        k = (y - (base - h)) / float(h)
        half = 1 + min(5, (y - (base - h)) * 0.7) + k * 2
        off = (1 - k) * h * 0.16
        for x in range(int(cx + off - half), int(cx + off + half)):
            c = l_ if x < cx + off - half * 0.2 else (m_ if x < cx + off + half * 0.35 else d_)
            lay.put(x, y, c)
        if (y - base + h) > 10 and (y - base + h) % 7 == 0: lay.put(cx + off, y, d_); lay.put(cx + off - 1, y + 2, d_)


def cactus(lay, cx, base, h, seed, arms=2):
    """cactus de brazos con higos rosas"""
    l_, m_, d_ = CACT
    r = random.Random(seed)

    def stem(x, y0, y1, w):
        for y in range(y0, y1):
            for k in range(w):
                if y == y0 and k in (0, w - 1): continue
                lay.put(x + k, y, l_ if k == 0 else (d_ if k >= w - 2 else m_))
            if y % 4 == 0: lay.put(x + w // 2, y, l_)
    stem(cx - 3, base - h, base, 6)
    lay.put(cx - 1, base - h - 1, FIG); lay.put(cx, base - h - 1, FIG); lay.put(cx, base - h - 2, FIG)
    for i in range(arms):
        s = -1 if i % 2 == 0 else 1
        y = base - int(h * (0.42 + 0.16 * r.random()))
        n = 5 + r.randrange(2)
        for k in range(3, 3 + n):
            for j in range(4): lay.put(cx + (s * k if s > 0 else -k - 1), y + j, l_ if j == 0 else (d_ if j == 3 else m_))
        up_ = 7 + r.randrange(6)
        xx = cx + (n - 1 if s > 0 else -n - 3)
        stem(xx, y - up_, y + 3, 4)
        lay.put(xx + 1, y - up_ - 1, FIG); lay.put(xx + 2, y - up_ - 1, FIG)


def far():
    lay = L(112)
    B = 112
    mesa(lay, 20, 50, 26, B, FAR, 3)
    mesa(lay, 62, 26, 46, B, FAR, 4)
    pyramid(lay, 146, 62, 100, FAR)
    pyramid(lay, 184, 40, 100, FAR, broken=4)
    mesa(lay, 236, 34, 38, B, FAR, 7)
    mesa(lay, 284, 16, 56, B, FAR, 8)
    dunes(lay, 100, ((8, 14, 60, 50), (110, 20, 60, 70), (212, 16, 50, 60), (290, 12, 40, 50)), FAR_DUNE, 9, 60)
    return lay.im


def mid():
    lay = L(96)
    B = 86
    arch(lay, 34, B, 48, 46, 12, MID)
    temple(lay, 134, B + 2, MID)
    obelisk(lay, 262, B, 66, MID)
    block(lay, 284, B - 12, 14, 12, MID, joints=False)
    dunes(lay, B, ((14, 20, 50, 40), (100, 26, 46, 44), (206, 24, 34, 60), (304, 16, 40, 40)), MID_DUNE, 12, 120)
    return lay.im


def near():
    lay = L(60)
    B = 48
    cactus(lay, 46, B + 1, 34, 21)
    cactus(lay, 196, B + 1, 30, 22, arms=1)
    cactus(lay, 212, B + 1, 14, 23, arms=0)
    block(lay, 116, B - 14, 18, 16, NEAR, seed=3)
    block(lay, 128, B - 7, 14, 10, NEAR, joints=False)
    dunes(lay, B, ((78, 24, 54, 44), (160, 16, 40, 40), (258, 28, 60, 50)), NEAR_DUNE, 24, 170)
    # la calima del pie: tramado que espesa hacia abajo hasta una sombra sólida (la última fila rellena lo de debajo)
    BAY = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
    for x in range(W):
        for y in range(44, 60):
            if (y - 44) / 14.0 > (BAY[y % 4][x % 4] + 0.5) / 16.0: lay.put(x, y, NEAR[2])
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


# ── La escena: columnas de verdad (pilares del Desierto) desde arriba y abajo y el monstruo ─────────────────
TIL = os.path.join(REPO, 'assets/images/world/tiles')


def tile(name): return Image.open(os.path.join(TIL, name + '.png')).convert('RGBA')


def scene(cv):
    body, cap = tile('pillar_desert'), tile('pillar_desert_cap')
    capd = cap.transpose(Image.FLIP_TOP_BOTTOM)
    k, oy, rows = 64, -48, 12
    floor = rows - 1
    for (c, gap0, gap1) in ((3, 4, 7), (8, 2, 5), (13, 5, 8), (17, 3, 6)):
        for rr in range(1, floor):
            if gap0 <= rr <= gap1: continue
            im = capd if rr == gap0 - 1 else (cap if rr == gap1 + 1 else body)
            cv.alpha_composite(im, (c * k, oy + rr * k))
    # las arenas movedizas (aproximadas: la banda de abajo) para ver la capa cercana sobre ellas
    for y in range(660, 720):
        c = (226, 178, 100, 255) if y < 668 else ((194, 140, 74, 255) if y < 692 else (158, 104, 52, 255))
        for x in range(cv.width): cv.putpixel((x, y), c)
    p = J.up(Image.open(os.path.join(REPO, 'assets/images/player/monstrito1.png')).convert('RGBA'), 6)
    cv.alpha_composite(p, (5 * 64 + 20, oy + 5 * 64))
    return cv


def layer_sheet(grads, layers):
    out = Image.new('RGBA', (1060, 820), rgb('20242a'))
    J.label(out, 'desert - capas a x2 (320 de ancho = se repite)', (20, 14), 12)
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
    """escribe las capas en assets/ (no pisa nada que exista) y añade los 3 degradados (cuadros 27..29)"""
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
