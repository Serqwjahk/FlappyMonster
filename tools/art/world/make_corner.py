#!/usr/bin/env python3
"""El BLOQUE ESQUINA de la Fortaleza (types/mechanisms/corner.lua; docs/design/puzzle-rooms-fortress.md): una caja de hierro remachada con un canal
que dobla de una boca a la otra. Por el canal corre un raíl dorado con una punta en cada boca: se ve de lejos por dónde se entra y se sale.

    mechanisms/corner/corner-Sheet.png   4 cuadros de 16x16: arriba-derecha, arriba-izquierda, abajo-izquierda, abajo-derecha

    python3 tools/art/world/make_corner.py [--apply]     (sin --apply: solo la vista previa en FlappyMonster_pruebas/fortaleza_puzles)
"""
import os, sys
from PIL import Image
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
OUT = os.path.join(ROOT, 'assets/images/mechanisms/corner')
PREV = os.path.expanduser('~/FlappyMonster_pruebas/fortaleza_puzles')


def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


INK, DARK, MID, LIGHT, SHINE = (rgb(c) for c in ('#1e2030', '#3c4660', '#5e7094', '#8aa2c4', '#c8dcec'))      # (hierro azulado: no se confunde con el dorado del Aplastador)
HOLE, HOLE_L = rgb('#14121e'), rgb('#2a2838')
GOLD_D, GOLD, GOLD_L = (rgb(c) for c in ('#a85c10', '#f4b428', '#fff0a0'))

# el canal, dibujado para `arriba-derecha`; las otras formas son su espejo (la luz de la caja no se refleja)
CHANNEL = [(x, y) for y in range(0, 11) for x in range(5, 11)] + [(x, y) for y in range(5, 11) for x in range(5, 16)]
RAIL = [(x, y) for y in range(3, 9) for x in (7, 8)] + [(x, y) for y in (7, 8) for x in range(7, 13)]
TIPS = [(7, 0), (8, 0), (6, 1), (7, 1), (8, 1), (9, 1), (5, 2), (6, 2), (7, 2), (8, 2), (9, 2), (10, 2)]
TIPS += [(15 - y, x) for x, y in TIPS]


def frame(k):
    flip_x, flip_y = k in (1, 2), k in (2, 3)
    def at(p): return (15 - p[0] if flip_x else p[0], 15 - p[1] if flip_y else p[1])
    im = Image.new('RGBA', (16, 16), INK)
    px = im.load()
    for y in range(1, 15):
        for x in range(1, 15): px[x, y] = MID
    for i in range(1, 15): px[i, 1] = px[1, i] = LIGHT
    for i in range(1, 15): px[i, 14] = px[14, i] = DARK
    px[1, 1] = SHINE
    hole = {at(p) for p in CHANNEL}
    for p in hole: px[p] = HOLE
    for x, y in hole:                                                              # (el borde del canal: hundido)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + dx, y + dy)
            if 0 <= q[0] < 16 and 0 <= q[1] < 16 and q not in hole: px[q] = INK
    for p in RAIL: px[at(p)] = GOLD
    for p in TIPS: px[at(p)] = GOLD
    for x, y in ((7, 0), (8, 0), (15, 7), (15, 8)): px[at((x, y))] = GOLD_L
    for x, y in ((8, 7), (7, 8), (5, 2), (10, 2), (13, 5), (13, 10)): px[at((x, y))] = GOLD_D
    for x, y in ((2, 2), (13, 2), (2, 13), (13, 13)):                              # (los remaches)
        if (x, y) not in hole and px[x, y] != INK:
            px[x, y] = SHINE
    return im


def main():
    frames = [frame(k) for k in range(4)]
    os.makedirs(PREV, exist_ok=True)
    k = 12
    prev = Image.new('RGBA', (4 * 20 * k + 4 * k, 24 * k), (112, 74, 74, 255))
    for i, f in enumerate(frames): prev.alpha_composite(f.resize((16 * k, 16 * k), Image.NEAREST), ((4 + i * 20) * k, 4 * k))
    prev.save(os.path.join(PREV, 'vista_previa.png'))
    if '--apply' in sys.argv:
        os.makedirs(OUT, exist_ok=True)
        im = Image.new('RGBA', (64, 16))
        for i, f in enumerate(frames): im.paste(f, (i * 16, 0))
        im.save(os.path.join(OUT, 'corner-Sheet.png'))
        print('escrito', OUT)


if __name__ == '__main__': main()
