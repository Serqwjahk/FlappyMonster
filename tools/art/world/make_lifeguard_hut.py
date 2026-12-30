#!/usr/bin/env python3
# tools/art/world/make_lifeguard_hut.py
# LA CABAÑA DEL SOCORRISTA de la Playa de los Rebotes (2-1), en la que se entra: decoración `lifeguard_hut` (src/world/decorations/types/tropical_set.lua).
#   lifeguard_hut        el marco: el tejado a rayas (la fila de arriba), la pared de la izquierda y el suelo de tablas (la de abajo)
#   lifeguard_hut_front  la fachada con las contraventanas echadas y el flotador: tapa el hueco y se abre al entrar (DecoFx.opened)
# Las dos del mismo tamaño y en su sitio. La cabaña son 5 x 4 casillas (los troncos los pone el nivel), desde x = 8, y = 4 del dibujo. Arte a 1x (1 casilla = 16 px).
#   sin nada    solo la vista previa: ~/FlappyMonster_pruebas/cabana_socorrista/vista_previa.png
#   --apply     escribe las imágenes y registra sus animaciones (no pisa: --force)
#     ~/.venvs/fm-music/bin/python tools/art/world/make_lifeguard_hut.py [--apply [--force]]
import os, sys
from PIL import Image

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
DECO = 'assets/images/world/decorations/tropical/'
rgb = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
pal = lambda s: [rgb(c) for c in s.split()]
WOOD = pal('4a2c1c 8a5a34 b07a48 cf9c62')            # (contorno, sombra, base, luz)
WALL = pal('5a6a72 a8b8b4 d4dccc f4f0dc')            # la tabla pintada de blanco
RED = pal('5c1620 a83238 d8503f f08a62')
W, H, X0, X1, Y0, Y1 = 96, 84, 8, 87, 4, 67          # (la cabaña: X0..X1, Y0..Y1; debajo, una fila para el ancla)


def hut():
    frame, front = Image.new('RGBA', (W, H)), Image.new('RGBA', (W, H))
    hole = lambda x, y: X0 + 16 <= x <= X1 and Y0 + 16 <= y <= Y1 - 16
    def put(x, y, c):
        if 0 <= x < W and 0 <= y < H: (front if hole(x, y) else frame).putpixel((x, y), c)
    def rect(x0, y0, x1, y1, f):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1): put(x, y, f(x, y))
    # la pared: tablas tumbadas de 6 px, pintadas de blanco y gastadas por el sol
    def plank(x, y):
        k = (y - Y0) % 6; row = (y - Y0) // 6
        if x in (X0, X1): return WALL[0]
        if k == 5: return WALL[0] if (x + row * 7) % 23 > 2 else WALL[1]
        if (x - row * 17) % 41 == 0: return WALL[1]                                       # (la junta entre dos tablas)
        return WALL[3] if k == 0 else WALL[1] if k == 4 and (x + row) % 2 else WALL[2]
    rect(X0, Y0 + 12, X1, Y1 - 12, plank)
    # dos ventanas con las contraventanas ECHADAS: lamas rojas y su aldaba
    for x0 in (26, 62):
        x1, y0, y1 = x0 + 17, 25, 44
        rect(x0 - 2, y0 - 2, x1 + 2, y1 + 2, lambda x, y: WOOD[0] if x in (x0 - 2, x1 + 2) or y in (y0 - 2, y1 + 2) else WOOD[2])
        mid = x0 + 9
        def slat(x, y):
            if x in (x0, mid - 1, mid, x1): return RED[0] if x in (mid - 1, mid) else RED[1]
            k = (y - y0) % 4
            return RED[3] if k == 0 else RED[2] if k < 3 else RED[1]
        rect(x0, y0, x1, y1, slat)
        rect(mid - 3, y0 + 9, mid + 2, y0 + 10, lambda x, y: WOOD[3] if y == y0 + 9 else WOOD[1])
        rect(x0 - 3, y1 + 3, x1 + 3, y1 + 4, lambda x, y: WOOD[3] if y == y1 + 3 else WOOD[1])   # el alféizar
    # el flotador colgado entre las dos: blanco y rojo, con su cuerda
    cx, cy = 52.5, 35.5
    for y in range(26, 46):
        for x in range(43, 63):
            d = (x - cx) ** 2 + (y - cy) ** 2
            if 14 <= d <= 58:
                edge = d > 47 or d < 19
                stripe = abs(x - cx) < 2.4 or abs(y - cy) < 2.4
                put(x, y, (RED[1] if edge else RED[2]) if stripe else (WALL[0] if edge else WALL[3]))
    # el suelo de tablas, con el canto y las cabezas de las vigas
    def deck(x, y):
        if y in (Y1 - 12, Y1) or x in (X0 - 3, X1 + 3): return WOOD[0]
        if y == Y1 - 11: return WOOD[3]
        if y < Y1 - 7: return WOOD[2] if (x // 7) % 5 else WOOD[1]
        if y == Y1 - 7: return WOOD[0]
        return WOOD[0] if (x - X0) % 16 in (0, 15) else WOOD[1] if (x - X0) % 16 > 11 or y > Y1 - 3 else WOOD[2]
    rect(X0 - 3, Y1 - 12, X1 + 3, Y1, deck)
    # el tejado: un toldo a rayas rojas y blancas, con su ribete de ondas
    def roof(x, y):
        red = ((x - X0 + 5) // 9) % 2 == 0; tone = RED if red else WALL
        if y == Y0 - 4 or x in (X0 - 6, X1 + 6): return tone[0]
        return tone[3] if y < Y0 else tone[2] if y < Y0 + 9 else tone[1]
    for y in range(Y0 - 4, Y0 + 17):
        for x in range(X0 - 6, X1 + 7):
            inset = max(0, 3 - (y - (Y0 - 4)))                                             # (las esquinas de arriba, a escalones)
            k = (x - X0 + 5) % 9
            low = Y0 + 12 + (3 if 2 <= k <= 6 else 2 if k in (1, 7) else 0)                # (las ondas)
            if x < X0 - 6 + inset or x > X1 + 6 - inset or y > low: continue
            put(x, y, (RED if ((x - X0 + 5) // 9) % 2 == 0 else WALL)[0] if y == low or y == Y0 - 4 else roof(x, y))
    return frame, front


if __name__ == '__main__':
    frame, front = hut()
    pieces = [('lifeguard_hut', frame), ('lifeguard_hut_front', front)]
    if '--apply' in sys.argv:
        for n, im in pieces:
            full = os.path.join(REPO, DECO + n + '.png'); os.makedirs(os.path.dirname(full), exist_ok=True)
            if os.path.exists(full) and '--force' not in sys.argv: print('ya existe, no se toca (--force):', n)
            else: im.save(full); print(DECO + n + '.png', im.size)
        sys.path.insert(0, os.path.join(REPO, 'tools', 'anim'))
        from common import add_anims
        print('animaciones nuevas:', add_anims('world/decorations/tropical', [(n, DECO + n + '.png', None, None) for n, _ in pieces]))
    out = os.path.expanduser('~/FlappyMonster_pruebas/cabana_socorrista'); os.makedirs(out, exist_ok=True)
    K = 6; bg = Image.new('RGBA', (2 * W * K, H * K), rgb('6ab4f0'))
    for i, layers in enumerate(((frame, front), (frame,))):
        for im in layers: bg.alpha_composite(im.resize((W * K, H * K), 0), (i * W * K, 0))
    bg.convert('RGB').save(os.path.join(out, 'vista_previa.png'))
