#!/usr/bin/env python3
# tools/art/fx/make_mirror_mind.py — el arte de "DENTRO DE LA MENTE DEL ESPEJO" (docs/design/mente-del-espejo.md):
#   assets/images/fx/mirror/censor.png        el CUADRO NEGRO que tapa caras y partes del cuerpo: una pieza de 9
#                                             (6 x 6 px de arte; esquinas 2x2, bordes de 2 px, centro 2x2) con el borde
#                                             tramado y medio transparente — "borroso" en píxeles, sin suavizar — que
#                                             src/fx/MirrorMarks.lua estira por casillas al tamaño de cada cara (×4)
#   assets/images/fx/mirror/tear_small-Sheet.png   las ROTURAS DE ESTÁTICA (decoración `mirror_tear`): ruido gris que
#   assets/images/fx/mirror/tear_wide-Sheet.png    parpadea, con rayas horizontales y bordes rasgados; 6 cuadros
#   assets/images/fx/mirror/tear_tall-Sheet.png    (16x8, 48x12 y 12x40 px de arte, ×4)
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


if __name__ == '__main__':
    censor()
    tear('tear_small', 16, 8, seed=11)
    tear('tear_wide', 48, 12, seed=12)
    tear('tear_tall', 12, 40, seed=13)
    static_screen()
    print('escrito en', os.path.normpath(OUT))
