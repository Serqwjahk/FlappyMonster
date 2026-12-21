#!/usr/bin/env python3
"""tools/art/world/make_balloon_fish.py — el PEZ GLOBO GLOBO (amistoso, se monta) y su INFLADOR de baloncesto (2026-12-21).

    ~/.venvs/fm-music/bin/python tools/art/world/make_balloon_fish.py [--preview]

  assets/images/mechanisms/balloonfish/fish-Sheet.png   7 cuadros de 64x44 (×4), mirando a la derecha: desinflado, un
                                                        poco, casi, GLOBO (48 = 3 casillas justas, lomo plano hasta
                                                        las puntas), pitando (mareado), perdiendo aire grande y mediano
  assets/images/items/pump/pump-Sheet.png               2 cuadros de 14x15 (×4): el mango arriba / abajo
  assets/images/items/pump/hose.png                     3x3 (×4): un trozo de la manguera

Los colores del Pez globo de la Costa (el del usuario), más redondo y con cara de bueno: ojo con brillo y mofletes.
Sin púas de pinchar: no hace daño. --preview → ~/FlappyMonster_pruebas/globo/vista_previa.png
"""
import os, sys
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
def rgb(h): return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

LINE, TOP, HI, SPOT = rgb('5e3b12'), rgb('e3b84e'), rgb('f8e08e'), rgb('b5842c')
BELLY, BELLY2, FIN, FIN2, EYE = rgb('fff4d4'), rgb('e9d3a0'), rgb('e58b3a'), rgb('a9561c'), rgb('140c06')
WHITE, CHEEK = (255, 255, 255, 255), rgb('f0a08a')
FW, FH = 64, 44
BASE = 42                                    # (la fila de abajo del cuerpo: todos los tamaños se apoyan en ella)


def fish(w, h, mood, e=3.0):
    """El cuerpo es una superelipse de w x h con la panza en BASE; `mood`: sad | ok | big | zoom | leak; `e`: lo cuadrado que es"""
    im = Image.new('RGBA', (FW, FH), (0, 0, 0, 0))
    cx, cy = FW / 2, BASE - h / 2
    def inside(x, y, g=0.0):
        q = e if y + .5 < cy else min(e, 2.7)                      # (el lomo plano, la panza redonda)
        return abs((x + .5 - cx) / (w / 2 - g)) ** q + abs((y + .5 - cy) / (h / 2 - g)) ** q <= 1
    def put(x, y, c):
        if 0 <= x < FW and 0 <= y < FH: im.putpixel((int(x), int(y)), c)
    # la cola, detrás del cuerpo
    tx, th = int(cx - w / 2), max(5, int(h * 0.36))
    ty = int(cy - th / 2 + (h * 0.1 if mood == 'sad' else 0))
    for i in range(7):
        x = tx - 6 + i
        half = th / 2 * (1 - i * 0.1)
        for y in range(int(ty + th / 2 - half), int(ty + th / 2 + half) + 1):
            notch = i < 2 and abs(y - (ty + th / 2)) < 1.5
            edge = i == 0 or y in (int(ty + th / 2 - half), int(ty + th / 2 + half))
            if not notch: put(x, y, FIN2 if edge else FIN)
    for y in range(FH):
        for x in range(FW):
            if not inside(x, y): continue
            if not inside(x, y, 1.0): put(x, y, LINE); continue
            v = (y - (cy - h / 2)) / h
            if v > 0.62: c = BELLY2 if (v > 0.86 or x > cx + w * 0.34) else BELLY
            elif v < 0.24 and x < cx + w * 0.3: c = HI
            else: c = TOP
            put(x, y, c)
    # manchas del lomo (cuadraditas)
    for fx, fy in ((-.30, .30), (-.12, .16), (-.02, .42), (.10, .22), (-.20, .50), (-.38, .46)):
        x, y = int(cx + w * fx), int(cy - h / 2 + h * fy)
        for dx in range(2):
            for dy in range(2 if h > 16 else 1): put(x + dx, y + dy, SPOT)
    # aleta de encima y la del costado
    top = int(cy - h / 2)
    if mood != 'sad':
        for i, n in enumerate((8, 6, 3)):
            for x in range(n): put(int(cx - w * .12) - n // 2 + x, top - 1 - i, FIN if i < 2 and 0 < x < n - 1 else FIN2)
    ax, ay = int(cx - w * .10), int(cy + h * .10)
    fl = 7 if h > 16 else 5
    for i in range(3 if h > 16 else 2):
        for x in range(fl - i * 2): put(ax - x + 1, ay + i, FIN2 if (x == fl - i * 2 - 1) else FIN)
    # la cara
    ex, ey = int(cx + w * .27), int(cy - h * .08)
    if mood == 'sad':                                              # ojo a medio cerrar y boca hacia abajo
        for x in range(4): put(ex + x, ey, LINE); put(ex + x, ey + 1, EYE)
        mx, my = int(cx + w * .36), int(cy + h * .22)
        for x, y in ((0, 1), (1, 0), (2, 0), (3, 1)): put(mx + x, my + y, LINE)
    else:
        k = 4 if h < 22 else 5
        if mood == 'zoom':                                         # mareado: un aspa
            for i in range(5): put(ex + i, ey - 1 + i, EYE); put(ex + 4 - i, ey - 1 + i, EYE)
        elif mood == 'leak':                                       # ojos como platos
            for x in range(7):
                for y in range(7):
                    if (x in (0, 6)) and (y in (0, 6)): continue
                    put(ex - 1 + x, ey - 2 + y, LINE if x in (0, 6) or y in (0, 6) else WHITE)
            for x in range(2):
                for y in range(2): put(ex + 2 + x, ey + 1 + y, EYE)
        else:
            for x in range(k):
                for y in range(k): put(ex + x, ey + y - 1, EYE)
            for x in range(2):
                for y in range(2 if k > 4 else 1): put(ex + x + 1, ey + y, WHITE)
        for x in range(3): put(ex - 3 + x, ey + k + 1, CHEEK); put(ex - 3 + x, ey + k + 2, CHEEK)
        mx, my = int(cx + w * .40), int(cy + h * .16)
        if mood in ('zoom', 'leak'):                                         # la boca abierta, soltando el aire
            for x in range(4):
                for y in range(5): put(mx + x, my - 1 + y, LINE if x in (0, 3) or y in (0, 4) else EYE)
        else:                                                      # sonrisa
            for x, y in ((-2, 0), (-1, 1), (0, 1), (1, 1), (2, 0)): put(mx + x, my + y, LINE)
    return im


SIZES = [(40, 13, 'sad'), (42, 20, 'ok', 3.4), (44, 27, 'ok', 4.0), (48, 34, 'big', 5.0), (34, 20, 'zoom', 2.4),
         (48, 34, 'leak', 5.0), (44, 25, 'leak', 4.0)]   # (= SIZES de balloonfish.lua)

PUMP_PAL = {'o': rgb('3a1c10'), 'R': rgb('d8452e'), 'r': rgb('a52c1e'), 'g': rgb('c9ced6'), 'G': rgb('8d95a3'),
            'B': rgb('ee8a34'), 'b': rgb('b95f1d'), 'k': rgb('2a2a30')}
PUMP_UP = [
    "..oooooooooo..",
    ".okkkkkkkkkko.",
    "..oooooooooo..",
    "......gG......",
    "......gG......",
    "......gG......",
    "....oooooo....",
    "....oBBBbo....",
    "....oBoBbo....",
    "....oooooo....",
    "....oBoBbo....",
    "....oBBBbo....",
    "....oBBBbo....",
    ".oooooooooooo.",
    ".oGgggggggGGo.",
]
PUMP_DOWN = ["." * 14] * 3 + PUMP_UP[:3] + PUMP_UP[6:]
HOSE = ["kkk", "kGk", "kkk"]


def draw(rows, pal):
    im = Image.new('RGBA', (len(rows[0]), len(rows)), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        assert len(r) == im.width, (y, r)
        for x, ch in enumerate(r):
            if pal.get(ch): im.putpixel((x, y), pal[ch])
    return im


def sheet(ims):
    s = Image.new('RGBA', (sum(i.width for i in ims), ims[0].height), (0, 0, 0, 0))
    x = 0
    for i in ims: s.paste(i, (x, 0)); x += i.width
    return s


def save(im, rel):
    p = os.path.join(ROOT, 'assets/images', rel); os.makedirs(os.path.dirname(p), exist_ok=True); im.save(p); print('  ', rel)


if __name__ == '__main__':
    f = sheet([fish(*s) for s in SIZES])
    p = sheet([draw(PUMP_UP, PUMP_PAL), draw(PUMP_DOWN, PUMP_PAL)])
    save(f, 'mechanisms/balloonfish/fish-Sheet.png'); save(p, 'items/pump/pump-Sheet.png')
    save(draw(HOSE, PUMP_PAL), 'items/pump/hose.png')
    if '--preview' in sys.argv:
        pv = Image.new('RGBA', (f.width * 4, (f.height + 20) * 4), (120, 190, 225, 255))
        pv.alpha_composite(f.resize((f.width * 4, f.height * 4), 0), (0, 0))
        pv.alpha_composite(p.resize((p.width * 4, p.height * 4), 0), (40, f.height * 4 + 8))
        d = os.path.expanduser('~/FlappyMonster_pruebas/globo'); os.makedirs(d, exist_ok=True)
        pv.save(os.path.join(d, 'vista_previa.png')); print('  vista previa:', d)
