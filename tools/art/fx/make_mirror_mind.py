#!/usr/bin/env python3
# tools/art/fx/make_mirror_mind.py — el arte de "DENTRO DE LA MENTE DEL ESPEJO" (docs/design/mente-del-espejo.md):
#   assets/images/fx/mirror/censor.png        el CUADRO NEGRO que tapa caras y partes del cuerpo: una pieza de 9
#                                             (6 x 6 px de arte; esquinas 2x2, bordes de 2 px, centro 2x2) con el borde
#                                             tramado y medio transparente — "borroso" en píxeles, sin suavizar — que
#                                             src/fx/MirrorMarks.lua estira por casillas al tamaño de cada cara (×4)
#   assets/images/fx/mirror/tear_small-Sheet.png   las ROTURAS DE ESTÁTICA (decoración `mirror_tear`): ruido gris que
#   assets/images/fx/mirror/tear_wide-Sheet.png    parpadea, con rayas horizontales y bordes rasgados; 6 cuadros
#   assets/images/fx/mirror/tear_tall-Sheet.png    (16x8, 48x12 y 12x40 px de arte, ×4)
#   assets/images/fx/mirror/tear_big-Sheet.png     la GRANDE (64x40 px de arte; 2026-12-18: "más estática y más grande")
# Pixel art: píxeles duros, sin suavizado; semilla fija (siempre la misma salida).
#   python3 tools/art/fx/make_mirror_mind.py
import os
import random
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')
OUT = os.path.join(ROOT, 'assets', 'images', 'fx', 'mirror')
os.makedirs(OUT, exist_ok=True)
INK = (8, 8, 11)


def censor():
    im = Image.new('RGBA', (6, 6), (0, 0, 0, 0))
    for y in range(6):
        for x in range(6):
            ring = min(x, y, 5 - x, 5 - y)               # 0 = el borde de fuera, 2 = el centro
            if ring == 0:
                a = 150 if (x + y) % 2 == 0 else 60        # trama: lo "borroso"
            elif ring == 1:
                a = 225
            else:
                a = 255
            im.putpixel((x, y), INK + (a,))
    im.save(os.path.join(OUT, 'censor.png'))
    censor_sizes(im)


def censor_sizes(im, n=15):
    """La pieza ya montada en cada tamaño (de 2x2 a n x n casillas de 2 px): el juego dibuja cada cuadro de una vez."""
    at = lambda k: k * (k - 1) - 2                       # dónde empieza el tamaño k en la hoja
    side = at(n) + 2 * n
    sheet = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    for w in range(2, n + 1):
        for h in range(2, n + 1):
            for r in range(h):
                for c in range(w):
                    qc, qr = 0 if c == 0 else 2 if c == w - 1 else 1, 0 if r == 0 else 2 if r == h - 1 else 1
                    sheet.paste(im.crop((qc * 2, qr * 2, qc * 2 + 2, qr * 2 + 2)), (at(w) + c * 2, at(h) + r * 2))
    sheet.save(os.path.join(OUT, 'censor_sizes.png'))


def tear(name, w, h, frames=6, seed=1):
    rnd = random.Random(seed)
    # borde rasgado: cuánto se mete cada fila por cada lado, y cada columna por arriba y abajo (igual en los cuadros)
    insL = [rnd.choice((0, 0, 1, 1, 2, 3)) for _ in range(h)]
    insR = [rnd.choice((0, 0, 1, 1, 2, 3)) for _ in range(h)]
    insT = [rnd.choice((0, 0, 0, 1, 2)) for _ in range(w)]
    insB = [rnd.choice((0, 0, 0, 1, 2)) for _ in range(w)]
    sheet = Image.new('RGBA', (w * frames, h), (0, 0, 0, 0))
    for f in range(frames):
        cut = rnd.randrange(h) if rnd.random() < 0.6 else -1          # una fila cortada (hueco) en algunos cuadros
        streak = [rnd.random() < 0.18 for _ in range(h)]                 # filas más claras (rayas)
        for y in range(h):
            if y == cut:
                continue
            for x in range(w):
                if x < insL[y] or x >= w - insR[y] or y < insT[x] or y >= h - insB[x]:
                    continue
                v = rnd.randint(40, 215)
                if streak[y]:
                    v = min(255, v + 45)
                edge = x == insL[y] or x == w - insR[y] - 1 or y == insT[x] or y == h - insB[x] - 1
                a = 170 if edge else 235
                sheet.putpixel((f * w + x, y), (v, v, v + 4 if v < 251 else v, a))
    sheet.save(os.path.join(OUT, name + '-Sheet.png'))


def static_screen(w=80, h=45, frames=4, seed=21):
    rnd = random.Random(seed)
    sheet = Image.new('RGBA', (w * frames, h), (0, 0, 0, 255))
    for f in range(frames):
        streak = [rnd.random() < 0.12 for _ in range(h)]
        for y in range(h):
            for x in range(w):
                v = rnd.randint(30, 200) + (40 if streak[y] else 0)
                v = min(255, v)
                sheet.putpixel((f * w + x, y), (v, v, v, 255))
    sheet.save(os.path.join(OUT, 'static_screen-Sheet.png'))


def seg(img, x0, y0, x1, y1, col):
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(n + 1):
        x, y = round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)
        if 0 <= x < img.width and 0 <= y < img.height: img.putpixel((x, y), col)


def crack(img, ox, w, h, rnd, depth):
    """una grieta: sale de un punto del borde de arriba y se ramifica hacia abajo"""
    LINE, SH = (236, 242, 250, 255), (20, 22, 30, 170)
    x0 = ox + w // 2 + rnd.randint(-4, 4)
    paths = []
    def grow(x, y, ang, life):
        if life <= 0 or y >= h - 1: return
        import math
        nx = x + round(math.cos(ang) * 3); ny = y + round(math.sin(ang) * 3)
        nx = max(ox, min(ox + w - 1, nx))
        paths.append((x, y, nx, ny))
        grow(nx, ny, ang + rnd.uniform(-0.6, 0.6), life - 1)
        if rnd.random() < 0.3: grow(nx, ny, ang + rnd.choice((-1, 1)) * rnd.uniform(0.6, 1.1), life - 2)
    import math
    for a in (math.pi / 2, math.pi / 2 - 0.9, math.pi / 2 + 0.9)[:depth]:
        grow(x0, 0, a + rnd.uniform(-0.2, 0.2), rnd.randint(3, 5))
    for x, y, nx, ny in paths: seg(img, x + 1, y + 1, nx + 1, ny + 1, SH)
    for x, y, nx, ny in paths: seg(img, x, y, nx, ny, LINE)


def glass_art():
    rnd = random.Random(31)
    sheet = Image.new('RGBA', (32 * 3, 16), (0, 0, 0, 0))
    for f in range(3): crack(sheet, f * 32, 32, 16, rnd, f + 1)
    sheet.save(os.path.join(OUT, 'glass_crack-Sheet.png'))
    mark = Image.new('RGBA', (16 * 4, 6), (0, 0, 0, 0))
    for f in range(4):
        r2 = random.Random(40 + f)
        x = f * 16 + 8
        pts = [(x - 6, 0), (x - 2, 2 + r2.randint(0, 1)), (x + 1, 1), (x + 4, 3 + r2.randint(0, 2)), (x + 7, 0)]
        for (a, b), (c, d) in zip(pts, pts[1:]):
            seg(mark, a, b, c, d, (250, 250, 255, 255))
            seg(mark, a, b + 1, c, d + 1, (30, 30, 40, 180))
    mark.save(os.path.join(OUT, 'glass_mark-Sheet.png'))


if __name__ == '__main__':
    censor()
    tear('tear_small', 16, 8, seed=11)
    tear('tear_wide', 48, 12, seed=12)
    tear('tear_tall', 12, 40, seed=13)
    tear('tear_big', 64, 40, seed=14)
    static_screen()
    glass_art()
    print('escrito en', os.path.normpath(OUT))
