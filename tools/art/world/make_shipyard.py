#!/usr/bin/env python3
# tools/art/world/make_shipyard.py
# EL BARCO A MEDIO HACER del Astillero Helado (docs/design/puzzle-rooms-frozen-coast.md): un casco en las gradas, la proa ya
# forrada de tablas y la popa todavía en costillas, con nieve en la borda y carámbanos. Decoración `ship_hull` de
# frozen_coast_set (src/world/decorations/types/), siempre en el plano de fondo: no es una plataforma y no debe parecerlo.
# Arte a 1x (1 casilla = 16 px), con las piezas y los colores de make_frozen_coast_decor.py.
#   sin nada    solo la vista previa, a x4: ~/FlappyMonster_pruebas/costa_helada_puzles/barco.png
#   --apply     escribe assets/images/world/decorations/frozen_coast/ship_hull.png y registra su animación (no pisa: --force)
#     ~/.venvs/fm-music/bin/python tools/art/world/make_shipyard.py [--apply [--force]]
import os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
_argv, sys.argv = sys.argv, sys.argv[:1]          # (los módulos importados leen sys.argv al importarse)
from make_frozen_coast_decor import Canvas, poly, stroke, R, AND, pad, WOOD, WOOD_D, SNOW, ICE_L, IRON
from make_jungle_decor import m
sys.argv = _argv

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
PATH = 'assets/images/world/decorations/frozen_coast/ship_hull.png'
W, H = 118, 62
KEEL, DECK = 52, 16                               # la quilla y la borda (en el centro)
MID = 62                                          # hasta aquí hay tablas; desde aquí, solo costillas


def deck(x): return DECK - 9 * max(0, (30 - x) / 30) ** 1.6 - 6 * max(0, (x - 86) / 30) ** 1.8          # (la borda sube hacia las puntas)


def bow(y): return 3 + 25 * max(0, (y - 6) / (KEEL - 6)) ** 1.9            # (la roda: la proa se mete hacia la quilla)


def stern(y): return 113 - 11 * max(0, (y - 10) / (KEEL - 10)) ** 2.2


def hull(x, y): return deck(x) <= y <= KEEL and bow(y) <= x <= stern(y)


def ship():
    c = Canvas(W, H)
    # las gradas: puntales detrás y picaderos debajo de la quilla
    for x0, x1 in ((24, 14), (106, 114)): c.part(m(stroke(lambda t, a=x0, b=x1: (a + (b - a) * t, 30 + 31 * t), lambda t: 1.6)), WOOD_D, 0.5)
    c.part(AND(hull, lambda x, y: x >= MID and y >= deck(x) + 30 - (x - MID) * 0.1), WOOD_D, 0.9)                   # (el fondo del casco, por dentro)
    # la popa: costillas y dos listones que las atan
    for k, x in enumerate(range(MID + 5, 112, 9)):
        c.part(AND(hull, lambda px, y, x=x: x <= px + (y > 44) * (y - 44) // 3 <= x + 2), WOOD, 0.5)
    for dy in (12, 24): c.part(AND(hull, lambda x, y, dy=dy: MID <= x <= 107 and round(deck(x)) + dy <= y <= round(deck(x)) + dy + 1), WOOD, 0.5)
    # la proa, forrada: tablas que siguen la borda
    edge = lambda y: MID + (3, -4, 1, -2, 5, -1)[int(max(0, y - 6)) // 7 % 6]                                   # (tablas de distinto largo)
    plank = AND(hull, lambda x, y: x <= edge(y))
    c.part(plank, WOOD, 0.35)
    for x in range(W):
        top = deck(x)
        for k in range(1, 7):
            y = round(top + k * 7 * (KEEL - top) / 42)
            if plank(x, y) and plank(x - 1, y) and plank(x + 1, y): c.dot(x, y, WOOD[0] if k == 2 else WOOD[1])
        for y in range(int(top) + 3, KEEL, 7):
            if x % 13 == 5 and plank(x, y) and plank(x + 2, y): c.dot(x, y, IRON[3])                                 # clavos
    c.part(lambda x, y: KEEL <= y <= KEEL + 2 and 27 <= x <= 104, WOOD_D, 0.5)
    c.part(AND(lambda x, y: bow(y) - 1 <= x <= bow(y) + 2, lambda x, y: 5 <= y <= KEEL + 1), WOOD_D, 0.5)           # la roda
    c.part(lambda x, y: deck(x) - 1 <= y <= deck(x) + 1 and bow(y) - 1 <= x <= 114, WOOD_D, 0.6)                   # la borda
    c.part(lambda x, y: deck(x) - 5 <= y <= deck(x) - 1 and (5 <= x <= 40 or 47 <= x <= 71 or 92 <= x <= 112), SNOW, 0.6)
    for x0, n in ((12, 6), (22, 4), (33, 7), (50, 5), (70, 4), (96, 6)):                                             # carámbanos bajo la borda
        y0 = round(deck(x0)) + 2
        c.part(poly([(x0, y0), (x0 + 5, y0), (x0 + 2.5, y0 + n + 3)]), ICE_L, 0.6)
    for x0 in (30, 60, 92): c.part(R(x0, KEEL + 3, x0 + 9, H - 1), WOOD, 0.5)                                          # picaderos
    for x0 in (29, 59, 91): c.part(R(x0, H - 2, x0 + 11, H - 1), SNOW, 0.6)
    return pad(c.image())


if __name__ == '__main__':
    im = ship()
    if '--apply' in sys.argv:
        path = os.path.join(REPO, PATH)
        if os.path.exists(path) and '--force' not in sys.argv: print('ya existe: no se toca (--force)')
        else: im.save(path); print(PATH, im.size)
        sys.path.insert(0, os.path.join(REPO, 'tools', 'anim'))
        from common import add_anims
        print('animaciones nuevas:', add_anims('world/decorations/frozen_coast', [('ship_hull', PATH, None, None)]))
    out = os.path.expanduser('~/FlappyMonster_pruebas/costa_helada_puzles'); os.makedirs(out, exist_ok=True)
    big = im.resize((im.width * 6, im.height * 6), 0)
    from PIL import Image
    bg = Image.new('RGBA', big.size, (140, 180, 205, 255)); bg.alpha_composite(big); bg.save(os.path.join(out, 'barco.png'))
