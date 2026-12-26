#!/usr/bin/env python3
"""El IMÁN de la Costa Helada (types/mechanisms/magnet.lua; docs/design/puzzle-rooms-frozen-coast.md): una herradura de grúa atornillada a su placa de hierro,
con la boca hacia donde llama. Encendido, roja y con los ojos abiertos; apagado, gris y dormido: se distingue de lejos.

    mechanisms/magnet/magnet-Sheet.png   12 cuadros de 16x16: dormido, despierto y llamando, por cada boca: derecha, izquierda, arriba, abajo
    mechanisms/magnet/pull-Sheet.png     4 cuadros de 16x16: por donde llama (boca a la derecha; las otras, girado): puntas que van hacia el imán
    mechanisms/crusher/iron.png          8x8: una tuerca, en la barriga del Aplastador al que solo mueven los imanes (ninguno lo lanza: sin flecha)

    python3 tools/art/world/make_magnet.py [--apply]     (sin --apply: solo la vista previa en FlappyMonster_pruebas/costa_helada_puzles)
"""
import os, sys
from PIL import Image
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
OUT = os.path.join(ROOT, 'assets/images/mechanisms/magnet')
PREV = os.path.expanduser('~/FlappyMonster_pruebas/costa_helada_puzles')


def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


INK, PLATE_D, PLATE, PLATE_L = (rgb(c) for c in ('#1a1a2a', '#343e58', '#4a5876', '#8296b8'))
HOLE, WHITE = rgb('#20243a'), rgb('#fffaec')
RED = {'b': rgb('#e23a40'), 'l': rgb('#ff8a78'), 'd': rgb('#96203a'), 't': rgb('#f2f6ff'), 'u': rgb('#a8b8d4')}
GREY = {'b': rgb('#766c80'), 'l': rgb('#9c94a6'), 'd': rgb('#4c4458'), 't': rgb('#aab2c2'), 'u': rgb('#7a8296')}
SPARK = rgb('#ffe678')

# la herradura con la boca ARRIBA: # cuerpo, T puntas, . hueco (fondo de la placa)
UP = ['................',
      '.TTTT......TTTT.',
      '.TTTT......TTTT.',
      '.####......####.',
      '.####......####.',
      '.####......####.',
      '.#####....#####.',
      '.##############.',
      '.##############.',
      '.##############.',
      '.##############.',
      '..############..',
      '...##########...',
      '................',
      '................',
      '................']


def turned(way):
    """El dibujo de UP con la boca hacia `way`"""
    g = [list(r) for r in UP]
    if way == 'down': g = g[::-1]
    if way == 'left': g = [[UP[x][y] for x in range(16)] for y in range(16)]
    if way == 'right': g = [[UP[15 - x][y] for x in range(16)] for y in range(16)]
    return g


EYES = {'up': (4, 8), 'down': (4, 5), 'left': (9, 6), 'right': (4, 6)}              # (la esquina de la cara, 8 de ancho: siempre derecha)


def frame(way, look):
    pal = GREY if look == 0 else RED
    g = turned(way)
    im = Image.new('RGBA', (16, 16), INK)
    px = im.load()
    for y in range(1, 15):
        for x in range(1, 15): px[x, y] = PLATE
    for i in range(1, 15): px[i, 1] = px[1, i] = PLATE_L
    for i in range(1, 15): px[i, 14] = px[14, i] = PLATE_D
    on = {(x, y) for y in range(16) for x in range(16) if g[y][x] != '.'}
    for x, y in on:                                                                 # (contorno)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + dx, y + dy)
            if 0 <= q[0] < 16 and 0 <= q[1] < 16 and q not in on: px[q] = INK
    for x, y in on:
        tip = g[y][x] == 'T'
        c = pal['t' if tip else 'b']
        if (x, y - 1) not in on or (x - 1, y) not in on: c = WHITE if tip else pal['l']
        if (x, y + 1) not in on or (x + 1, y) not in on: c = pal['u' if tip else 'd']
        px[x, y] = c
    # (la cara)
    ex, ey = EYES[way]
    narrow = way in ('left', 'right')
    spots = ((ex - 1, ex, ey), (ex + 2, ex + 3, ey)) if narrow else ((ex + 1, ex + 2, ey), (ex + 5, ex + 6, ey))
    for x0, x1, y0 in spots:
        if look == 0:
            for x in (x0, x1): px[x, y0 + 2] = INK
        else:
            for x in (x0, x1):
                for y in range(y0, y0 + 3): px[x, y] = WHITE
            tx, ty = {'right': (x1, y0 + 1), 'left': (x0, y0 + 1), 'up': (x0 if x0 > 7 else x1, y0), 'down': (x0 if x0 > 7 else x1, y0 + 2)}[way]
            px[tx, ty] = INK
            if look == 2: px[tx, ty - 1 if ty > y0 else ty + 1] = INK
    if look == 2:                                                                   # (chispas entre las puntas)
        for x, y in {'up': ((6, 1), (9, 2), (7, 3)), 'down': ((6, 14), (9, 13), (7, 12)), 'left': ((1, 6), (2, 9), (3, 7)), 'right': ((14, 6), (13, 9), (12, 7))}[way]: px[x, y] = SPARK
    return im


def pull(k):
    """Puntas hacia la izquierda (el imán está a la izquierda, con la boca a la derecha), 4 px más cerca en cada cuadro"""
    im = Image.new('RGBA', (16, 16))
    px = im.load()
    for i in range(7):
        y, off = 5 + i, abs(i - 3)
        for w, c in ((0, RED['l']), (1, RED['b'])): px[(6 + off + w - 4 * k) % 16, y] = c
    return im


NUT = ['..####..',
       '.######.',
       '###..###',
       '##....##',
       '##....##',
       '###..###',
       '.######.',
       '..####..']


def iron():
    im = Image.new('RGBA', (8, 8))
    for y, row in enumerate(NUT):
        for x, ch in enumerate(row):
            if ch == '#': im.putpixel((x, y), WHITE if y < 4 else rgb('#c8d2e4'))
    return im


def strip(frames):
    w, h = frames[0].size
    im = Image.new('RGBA', (w * len(frames), h))
    for i, f in enumerate(frames): im.paste(f, (i * w, 0))
    return im


def main():
    ways = ('right', 'left', 'up', 'down')
    frames = [frame(w, look) for w in ways for look in range(3)]
    pulls = [pull(k) for k in range(4)]
    os.makedirs(PREV, exist_ok=True)
    k = 8
    prev = Image.new('RGBA', (12 * 18 * k // 2 + 16, 4 * 18 * k), (126, 158, 190, 255))
    for i, f in enumerate(frames): prev.alpha_composite(f.resize((16 * k, 16 * k), Image.NEAREST), (16 + (i % 3) * 18 * k, (i // 3) * 18 * k + 8))
    for i, f in enumerate(pulls): prev.alpha_composite(f.resize((16 * k, 16 * k), Image.NEAREST), (16 + 3 * 18 * k, i * 18 * k + 8))
    prev.alpha_composite(iron().resize((8 * k, 8 * k), Image.NEAREST), (16 + 4 * 18 * k + 32, 8))
    prev.save(os.path.join(PREV, 'iman.png'))
    if '--apply' in sys.argv:
        os.makedirs(OUT, exist_ok=True)
        strip(frames).save(os.path.join(OUT, 'magnet-Sheet.png')); strip(pulls).save(os.path.join(OUT, 'pull-Sheet.png'))
        iron().save(os.path.join(ROOT, 'assets/images/mechanisms/crusher/iron.png'))
        print('escrito', OUT)


if __name__ == '__main__': main()
