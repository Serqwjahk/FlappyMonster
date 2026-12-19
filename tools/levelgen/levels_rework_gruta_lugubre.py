"""Las Cuevas, JEFE SECRETO: "Gruta Lúgubre" (Gloomy Grotto) — EL PUENTE ROTO (rework general, 2026-12-19).

Solo el CAMINO (columnas 1-82): la arena del Mega Crabby lúgubre (de la 83 en adelante) se COPIA tal cual. Diseño:
docs/design/level-rework-2026-12.md § 21. Enseña la regla del jefe: ataca donde SUENA. A oscuras y sin pinchos ni fosos
que maten: el peligro es lo que no se ve.
  1 2-21    LA ENTRADA, con el cartel y el primer lúgubre
  2 22-58   EL PUENTE ROTO: por arriba, de trozo en trozo; por abajo, agachado bajo la roca (callado) o con la cama
            elástica (ruidosa)
  3 59-74   LA PARED AGRIETADA (punto de control y cartel importante)
  4 59-80   LA DESPENSA, debajo: la bomba. Se sube con ella por las repisas
  5 4-21    EL ESCONDRIJO, abajo a la izquierda (opcional): se entra agachado; la vida extra
  6 75-82   LA ENTRADA de la arena

LO QUE OBLIGA A EXPLORAR: la pared solo la rompe la bomba de la despensa… y la explosión la oyen todos.

    python3 tools/levelgen/build.py --only gruta_lugubre
    python3 tools/levelgen/levels_rework_gruta_lugubre.py --dress      (viste SOLO el camino)
"""
from lib import *
import bosspath


def enc(i): return i % 16 + (i // 16) * 2 ** 17


NAME = 'gruta_lugubre'
BRICK, RUBBLE, PILLAR, BROKEN, WINDOW = enc(76), enc(77), enc(78), enc(79), enc(80)
ROCK = enc(71)
W, H = 124, 32
ARENA = 83
G, B = 13, 28                   # el suelo de arriba (el de la arena) y el del fondo


def gruta_lugubre():
    old = bosspath.load(NAME)
    L = Level('Gruta Lúgubre', W, H, (4, G - 1), music=old['music'])
    L.rect(2, 2, ARENA - 1, H - 1)

    # ── 1 · la entrada ──────────────────────────────────────────────────────────────────────────────────────────────
    L.clear(2, 6, 21, G - 1); L.ent('hint', 7, G - 1, text='tut.gloomylair')
    L.rect(13, G - 2, 14, G - 1, BRICK); L.ent('star', 13, G - 4); L.ent('gloomy', 19, G - 1)

    # ── 2 · el puente roto ──────────────────────────────────────────────────────────────────────────────────────────
    L.clear(22, 3, 58, B - 1)
    deck = ((22, 25, 13), (29, 32, 13), (36, 38, 12), (42, 45, 13), (49, 51, 12), (55, 58, 13))
    for c0, c1, r in deck: L.rect(c0, r, c1, r, BRICK)
    for c0, r0 in ((30, 14), (43, 14)):                         # los pilares del puente, en el plano de fondo
        for r in range(r0, B): L.set_bg(c0, r, PILLAR); L.set_bg(c0 + 1, r, PILLAR)
    for r in range(13, 16): L.set_bg(37, r, BROKEN); L.set_bg(50, r, BROKEN)
    for c in (30, 37, 50): L.ent('star', c, 10)
    L.ent('gloomy', 34, 3); L.ent('gloomy', 47, 3); L.ent('hopper', 44, 12)
    for c0, c1, r in ((26, 27, 16), (23, 24, 19), (26, 27, 22), (23, 24, 25)): L.plat(c0, c1, r)
    for c0, c1, r in ((53, 54, 16), (56, 57, 19), (53, 54, 22), (56, 57, 25)): L.plat(c0, c1, r)
    L.rect(33, 23, 39, B - 2); L.plat(29, 30, 25)               # la roca: por debajo, agachado; por encima, a saltos
    L.ent('gloomy', 36, 22); L.ent('star', 36, B - 1); L.ent('star', 38, 20)
    L.ent('gummy_cave', 43, B - 1); L.rect(46, B - 2, 47, B - 1)
    L.ent('trampoline', 50, B - 1); L.ent('hopper', 55, B - 1)

    # ── 3 · la pared agrietada ──────────────────────────────────────────────────────────────────────────────────────
    L.clear(59, 6, ARENA - 1, G - 1)
    L.ent('checkpoint', 61, G - 1)
    L.ent('hint', 65, G - 1, text='tut.gloomywall', important=True, look=[{'col': 76, 'row': B - 1}], lookTime=1.6)
    L.rect(70, 6, 73, G - 4); L.rect(71, G - 3, 72, G - 1, ROCK)

    # ── 4 · la despensa ─────────────────────────────────────────────────────────────────────────────────────────────
    L.clear(59, 21, 79, B - 1); L.rect(59, 21, 60, 23); L.rect(66, 21, 68, B - 3, BRICK)
    L.rect(74, B - 1, 79, B - 1); L.ent('bombobject', 76, B - 2, respawn=5)
    L.ent('gloomy', 63, 21); L.ent('gloomy', 72, 21); L.ent('star', 67, B - 1)

    # ── 5 · el escondrijo ───────────────────────────────────────────────────────────────────────────────────────────
    L.clear(4, 21, 21, B - 1); L.rect(16, 21, 19, B - 2); L.rect(4, B - 1, 7, B - 1)
    L.ent('extralife', 5, B - 2); L.ent('star', 13, B - 1); L.ent('hopper', 11, B - 1)

    # ── 6 · la entrada de la arena ──────────────────────────────────────────────────────────────────────────────────
    L.ent('checkpoint', 78, G - 1); L.ent('star', 81, G - 3)

    def ruin(c0, c1, top, floor, seed=0):                       # (muros en ruinas, en el plano de fondo)
        for i, c in enumerate(range(c0, c1 + 1)):
            for r in range(top + (0, 1, 0, 0, 2, 3, 1, 0)[(i + seed) % 8], floor):
                L.set_bg(c, r, WINDOW if (i % 4 == 2 and r == floor - 3) else RUBBLE if (i + r) % 7 < 2 else BRICK)
    ruin(8, 12, 8, G); ruin(62, 68, 8, G, 3); ruin(76, 80, 8, G, 2); ruin(69, 74, 22, B, 1); ruin(8, 13, 23, B, 4)
    bosspath.copy_arena(L, old, ARENA, W, H)
    return L


BUILDERS = [gruta_lugubre]

if __name__ == '__main__':
    import sys
    if '--dress' in sys.argv: bosspath.dress(NAME, ARENA, (BRICK, RUBBLE, PILLAR, BROKEN, WINDOW))
    else: print(__doc__)
