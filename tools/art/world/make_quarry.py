#!/usr/bin/env python3
# tools/art/world/make_quarry.py
# LA CANTERA de la isla fortaleza, UNA SOLA en todo el juego (el usuario, 2026-12-23: «la cantera en el modo aventura del juego es bastante
# diferente a como se ve la cantera en el propio modo Flappy, en la batalla final y en las cinemáticas»). Manda el nivel de Aventura,
# `cantera_dinamita`: bancales de TIERRA sobre PIEDRA, con tablones para subirlos. Las texturas salen de sus propios bloques
# (world/tiles/dirt.png y stone.png). Lo que era solo de la campaña Flappy (grúas y vagonetas) pasa también al nivel, como decoración.
#   world/flappy/quarry.png             320x82 (×4, una pantalla de ancho): la costa y la mina, la arena del Armatoste (mechanisms/quarry.lua) y
#                                       las películas (story/films/common.lua). La superficie, en la fila SURF
#   world/decorations/fortress/quarry_crane.png  38x42, mine_cart.png  20x15    decoraciones (decorations/types/fortress_set.lua)
#   ~/.venvs/fm-music/bin/python tools/art/world/make_quarry.py      (nada de esto está retocado a mano)
import os, random
from PIL import Image

I = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'assets', 'images', 'world')


def hx(c): return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


O = hx('1c1620')
WL, WM, WD, WK = hx('d8a468'), hx('a87040'), hx('6c4430'), hx('38241c')              # madera
ML, MM, MD, MK = hx('c8ccda'), hx('8e92a6'), hx('585c72'), hx('2e303e')              # hierro
RL, RR, RD, RK = hx('ec8a68'), hx('c2483e'), hx('862e34'), hx('48181e')              # la chapa roja del Monstruo Malvado
SURF = 44


def new(w, h): return Image.new('RGBA', (w, h))


def put(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height: im.putpixel((int(x), int(y)), c)


def box(im, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1): put(im, x, y, c)


def plank(im, x0, y0, x1, y1):
    box(im, x0, y0, x1, y1, O); box(im, x0 + 1, y0 + 1, x1 - 1, y1 - 1, WM)
    if x1 - x0 > y1 - y0: box(im, x0 + 1, y0 + 1, x1 - 1, y0 + 1, WL)
    else: box(im, x0 + 1, y0 + 1, x0 + 1, y1 - 1, WL)


def crane():
    """la grúa de madera: poste con su tirante, brazo, polea y el cubo de hierro colgando"""
    im = new(38, 42)
    for k in range(12): put(im, 9 + k, 16 - k, O); put(im, 9 + k, 15 - k, WD); put(im, 9 + k, 14 - k, O)      # el tirante
    plank(im, 5, 2, 9, 41)
    plank(im, 0, 3, 36, 7)
    box(im, 1, 8, 4, 12, O); box(im, 2, 8, 3, 11, MM)                                                        # contrapeso
    box(im, 3, 38, 11, 41, O); box(im, 4, 39, 10, 41, WD); box(im, 4, 39, 10, 39, WM)
    box(im, 30, 6, 34, 10, O); box(im, 31, 7, 33, 9, MM); put(im, 32, 8, MK)                                 # polea
    box(im, 32, 11, 32, 23, MK)
    box(im, 28, 24, 36, 32, O); box(im, 29, 25, 35, 31, MM); box(im, 29, 25, 35, 25, ML); box(im, 34, 26, 35, 31, MD); box(im, 29, 28, 35, 28, MD)
    return im


def cart():
    """la vagoneta roja, cargada de piedra"""
    im = new(20, 15)
    for x, y in ((4, 3), (5, 2), (6, 2), (7, 1), (8, 1), (9, 2), (10, 1), (11, 1), (12, 1), (13, 2), (14, 2), (15, 3)):
        box(im, x, y, x, 4, hx('8a8a98')); put(im, x, y, hx('b0b0bc')); put(im, x, y - 1, O)
    box(im, 1, 4, 18, 11, O)
    for y in range(5, 11):
        d = (y - 5) // 3
        box(im, 2 + d, y, 17 - d, y, RL if y == 5 else RD if y > 9 else RR)
    for y in range(8, 12): put(im, 1, y, (0, 0, 0, 0)); put(im, 18, y, (0, 0, 0, 0))
    for x in (6, 13): box(im, x, 6, x, 9, RD); put(im, x, 6, RL)
    for x in (3, 12): box(im, x, 11, x + 4, 14, O); box(im, x + 1, 12, x + 3, 13, MM); put(im, x + 2, 12, ML)
    return im


def tile(name):
    t = Image.open(os.path.join(I, 'tiles', name + '.png')).convert('RGBA')
    t = t.resize((t.width // 4, t.height // 4), Image.NEAREST)
    return lambda x, y, k=1.0: tuple(int(c * k) for c in t.getpixel((x % t.width, y % t.height))[:3]) + (255,)


def quarry():
    """la costa por delante y, detrás, los bancales que se hunden hacia el centro, fuera de la pantalla: como el nivel"""
    WI, H, rng = 320, SURF + 38, random.Random(5)
    im, dirt, stone = new(WI, H), tile('dirt'), tile('stone')
    # la altura de cada bancal (de fuera adentro), en columnas de 8 px: los de dentro, más hondos
    STEPS = ((0, 0), (60, 10), (80, 20), (100, 30), (120, 99))
    def top(x):
        e = min(x, WI - 1 - x)
        return SURF + [h for (x0, h) in STEPS if e >= x0][-1]
    # la pared del fondo: tierra y luego piedra, en penumbra
    for x in range(60, WI - 60):
        edge = SURF + 14 + (x // 8 * 7 % 3) * 2
        for y in range(SURF + 6, H):
            k = .62 if y < SURF + 16 else .5 if y < SURF + 28 else .4
            put(im, x, y, (dirt if y < edge else stone)(x + 5, y, k))
        put(im, x, SURF + 6, dirt(x, SURF + 6, .82))
    for x in range(WI):
        t = top(x)
        deep = t + 9 + (x // 8 * 5 % 3) * 2                                              # (donde la tierra pasa a piedra, a escalones)
        for y in range(t, H): put(im, x, y, (dirt if y < deep else stone)(x, y))
        if t < H: put(im, x, t, hx('b48160'))                                              # el canto claro de los bloques de tierra
    for x in range(1, WI):                                                                # los cantos de cada bancal
        a, b = top(x - 1), top(x)
        for y in range(min(a, b), min(H, max(a, b))): put(im, x if b < a else x - 1, y, hx('8c6240'))
    for e in (60, 80, 100):                                                               # tablones que salen de los bancales
        y = top(e) - 5
        for x0 in (e, WI - e - 14):
            box(im, x0, y, x0 + 13, y + 2, O); box(im, x0, y, x0 + 13, y, WL); box(im, x0, y + 1, x0 + 13, y + 1, WM)
    c, k = crane(), cart()
    im.alpha_composite(c, (34, SURF - 42)); im.alpha_composite(c.transpose(Image.FLIP_LEFT_RIGHT), (WI - 34 - 38, SURF - 42))
    im.alpha_composite(k, (8, SURF - 15)); im.alpha_composite(k, (WI - 30, SURF - 15))
    return im


def save(im, *path):
    p = os.path.join(I, *path); im.save(p); print('escrito', os.path.relpath(p, I), im.size)


if __name__ == '__main__':
    save(quarry(), 'flappy', 'quarry.png')
    save(crane(), 'decorations', 'fortress', 'quarry_crane.png')
    save(cart(), 'decorations', 'fortress', 'mine_cart.png')
