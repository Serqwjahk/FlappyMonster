"""Final, JEFE SECRETO: "Isla del Groove" (Groove Island) — LA TARIMA (pulido del camino, 2026-12-19).

Solo el CAMINO (columnas 1-45), que era una playa llana; el duelo (de la 46 en adelante) se COPIA tal cual. Diseño:
docs/design/level-rework-2026-12.md § 21. Dos caminos: la arena, entre los cangrejos tambor, o las tarimas de arriba (a
las que se llega por las dunas o botando en un tambor). La roca del final se sube por la tarima o de un bote.

    python3 tools/levelgen/build.py --only isla_del_groove
    python3 tools/levelgen/levels_rework_isla_del_groove.py --dress      (viste SOLO el camino)
"""
from lib import *
import bosspath

NAME = 'isla_del_groove'
W, H = 85, 15
ARENA = 46
G = 13


def isla_del_groove():
    old = bosspath.load(NAME)
    L = Level('Isla del Groove', W, H, (4, G - 1), music=old['music'])
    L.rect(2, G, ARENA - 1, H - 1)
    L.rect(9, 11, 11, 12); L.rect(26, 11, 27, 12); L.rect(39, 8, 41, 12)
    for c0, c1, r in ((13, 16, 8), (20, 23, 7), (28, 32, 7), (35, 37, 10)): L.plat(c0, c1, r)
    for c in (14, 18, 24, 33): L.ent('crabbytramp', c, G - 1)
    L.ent('crabby', 21, G - 1); L.ent('hopper', 30, G - 1)
    L.ent('star', 14, 6); L.ent('star', 21, 5); L.ent('star', 40, 6); L.ent('extralife', 31, 5)
    L.ent('checkpoint', 43, G - 1)
    bosspath.copy_arena(L, old, ARENA, W, H)
    return L


BUILDERS = [isla_del_groove]

if __name__ == '__main__':
    import sys
    if '--dress' in sys.argv: bosspath.dress(NAME, ARENA)
    else: print(__doc__)
