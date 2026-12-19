"""El Volcán, BONUS: "Cantera Real" (Royal Quarry) — EL FOSO DE LA CANTERA (rework general, 2026-12-19).

Rey de la Colina contra el bot. Diseño: docs/design/level-rework-2026-12.md § 20 (8-B). Antes: la arena del lote 2
reflejada. Ahora un FOSO, con charcos de lava en el fondo, entre dos bordes:
  · Zona 1 (la más céntrica): la peña del medio. Se llega por las BALANZAS (se hunden con el peso) o por las repisas.
  · Zona 2: la peña de abajo, en el fondo.
  · Desde los bordes caen BOMBAS, y el viento empuja.
JUSTO: todo es simétrico respecto al centro (el bot sale en la columna W − col + 1).

    python3 tools/levelgen/build.py --only cantera_real
    tools/tests/run.sh bot_nav BUILD=1 -- assets/levels/cantera_real.json
"""
from lib import *


def enc(i): return i % 16 + (i // 16) * 2 ** 17


LAVA, BASALT = 3, enc(38)
W, H = 76, 34
G = 14                          # los bordes


def M(c): return W + 1 - c


def cantera_real():
    L = Level('Cantera Real', W, H, (8, G - 1), music='volcan_bonus', modes=['koth', 'hide'], match_time=100)

    def plat2(c0, c1, r): L.plat(c0, c1, r); L.plat(M(c1), M(c0), r)

    def ent2(t, c, r, **p): L.ent(t, c, r, **p); L.ent(t, M(c), r, **dict(p))

    L.ground(2, 20, G, BASALT); L.ground(M(20), W - 1, G, BASALT)
    L.ground(21, M(21), 31, BASALT)                             # el suelo del foso: se puede salir (el bot es inmortal: en
    for c in (24, M(26)): L.rect(c, 31, c + 2, 31, LAVA)        # un lago de lava se quedaba dentro para siempre); charcos
    L.rect(34, 20, M(34), 22, BASALT)                           # la peña
    for c in range(37, M(37) + 1):
        for r in range(23, 28): L.set_bg(c, r, BASALT)          # (su tallo, detrás: por delante partía en dos la zona de abajo)
    L.rect(32, 28, M(32), 32, BASALT)
    L.ent('pointarea', 34, 17, corner={'col': M(34), 'row': 19}, points=4)
    L.ent('pointarea', 32, 25, corner={'col': M(32), 'row': 27}, points=4)
    for c in (28, M(28)): L.ent('scale', c, 6, span=8, drop=16 - 6 - 1 + 0.375, travel=3)
    plat2(21, 22, 17); plat2(21, 22, 20); plat2(24, 26, 23); plat2(28, 30, 25); plat2(31, 32, 22)
    ent2('bomb', 15, G - 1, respawn=8, speed=40)
    ent2('crabby_lava', 18, G - 1, respawn=8, points=6)
    ent2('gust', 26, 10, respawn=8, points=6)
    ent2('gummy_magma', 35, 27, respawn=10, points=4)
    plat2(3, 5, G - 3); ent2('star', 4, G - 4); ent2('star', 21, 19); ent2('star', 25, 22)
    L.ent('apple', 38, 16)
    L.extra.update(name_en='Royal Quarry', background='volcano', time='dusk', depth='magma', surfaceRow=G + 4)
    return L


BUILDERS = [cantera_real]
