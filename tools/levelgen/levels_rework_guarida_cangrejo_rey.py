"""La costa, JEFE SECRETO: "Guarida del Cangrejo Rey" (King Crab's Lair) — LA CALA DE LOS CANGREJOS (rework, 2026-12-19).

Solo el CAMINO (columnas 1-83): la arena del Mega Crabby (de la 84 en adelante, con los retoques del usuario) se COPIA
tal cual. Diseño: docs/design/level-rework-2026-12.md § 21. Enseña lo del jefe: cangrejos que andan por paredes y
techos, y el GROUND POUND, que es lo que le hace daño.
  1 2-20    LA PLAYA, con el cartel
  2 21-58   LA CALA, con dos caminos: por los peñones de arriba o por el fondo, entre cangrejos y una charca
  3 59-75   LA PUERTA del Rey, cerrada (punto de control y cartel importante)
  4 59-82   EL SALÓN, bajo la puerta: su suelo agrietado se rompe con un ground pound; debajo, el Activador
  5 4-20    LA MADRIGUERA, abajo a la izquierda (opcional): la vida extra
  6 76-83   LA ENTRADA de la arena

LO QUE OBLIGA A EXPLORAR: la puerta se ve antes que su Activador, y el Activador está debajo de un suelo que hay que romper.

    python3 tools/levelgen/build.py --only guarida_cangrejo_rey
    python3 tools/levelgen/levels_rework_guarida_cangrejo_rey.py --dress      (viste SOLO el camino)
"""
from lib import *
import bosspath

NAME = 'guarida_cangrejo_rey'
W, H = 122, 33
ARENA = 84
G, B = 14, 28                   # el suelo de arriba (el de la arena) y el de la cala
HALL, CELLAR = 25, 31           # el suelo del salón y el del sótano
SW_OFF = 14
SAND = 3 + 2 * 2 ** 17          # (la arena de la arena: id 35)


def guarida_cangrejo_rey():
    old = bosspath.load(NAME)
    L = Level('Guarida del Cangrejo Rey', W, H, (3, G - 1), music=old['music'])
    L.rect(2, G, ARENA - 1, H - 1)

    def climber(c, r): L.ent('crabby', c, r, patrol=False, speed=60, wallWalk=True)

    # ── 1 · la playa ────────────────────────────────────────────────────────────────────────────────────────────────
    L.ent('hint', 7, G - 1, text='tut.kinglair'); L.ent('crabby', 12, G - 1)
    L.rect(16, G - 2, 17, G - 1); L.ent('star', 16, G - 4); climber(18, G - 1)

    # ── 2 · la cala ─────────────────────────────────────────────────────────────────────────────────────────────────
    L.clear(21, G, 58, B - 1)
    for c0, c1, r0, r1 in ((24, 27, 13, 14), (31, 34, 11, 13), (38, 42, 12, 14), (46, 49, 11, 13), (53, 55, 13, 13)):
        L.rect(c0, r0, c1, r1)                                  # por arriba: los peñones
    climber(33, 10); climber(48, 10); L.ent('gummy', 40, 11); L.ent('gust', 44, 7)
    for c, r in ((25, 11), (32, 8), (47, 8)): L.ent('star', c, r)
    for c0, c1, r in ((21, 22, 17), (24, 26, 20), (21, 22, 23), (24, 26, 25)): L.plat(c0, c1, r)      # subidas
    for c0, c1, r in ((56, 58, 16), (57, 58, 19), (53, 54, 22), (57, 58, HALL)): L.plat(c0, c1, r)
    L.rect(30, 19, 32, 21); L.rect(46, 18, 48, 20)              # las rocas de en medio, con quien las rodea
    climber(31, 18); climber(47, 17); L.ent('star', 31, 17); L.ent('star', 47, 16)
    L.rect(35, B, 44, B, WATER); L.rect(37, B + 1, 42, B + 1, WATER); L.plat(39, 40, B - 2)      # la charca (con un escalón a cada lado para salir)
    L.ent('pufferfish', 37, B + 1, area=[{'col': 37, 'row': B}, {'col': 42, 'row': B}, {'col': 42, 'row': B + 1}, {'col': 37, 'row': B + 1}])
    L.ent('star', 39, B - 4); L.ent('crabby', 30, B - 1); L.ent('hopper', 49, B - 1)

    # ── 3 · la puerta del Rey ───────────────────────────────────────────────────────────────────────────────────────
    L.ent('checkpoint', 62, G - 1)
    L.ent('hint', 66, G - 1, text='tut.kingdoor', important=True, look=[{'col': 76, 'row': HALL}], lookTime=1.6)
    L.rect(71, 2, 75, G - 4, SAND); L.ent('door', 73, G - 1, id=1, height=3, reveal=True)

    # ── 4 · el salón y su sótano ────────────────────────────────────────────────────────────────────────────────────
    L.clear(59, 20, 82, HALL - 1); L.rect(65, 20, 67, 21); L.rect(72, HALL - 1, 73, HALL - 1)
    climber(66, 22); L.ent('star', 70, HALL - 2); L.ent('star', 81, HALL - 2)
    L.clear(61, HALL + 1, 82, CELLAR - 1); L.rect(61, HALL + 1, 74, HALL + 1); L.rect(79, HALL + 1, 82, HALL + 1)
    L.clear(75, HALL, 78, HALL); L.rect(75, HALL, 78, HALL, BREAK)
    L.plat(75, 76, CELLAR - 3)                                  # para volver a subir por el agujero
    L.rect(71, CELLAR - 1, 71, CELLAR - 1); climber(69, CELLAR - 1)
    L.set(63, CELLAR - 1, SW_OFF); L.extra['links'] = [{'col': 63, 'row': CELLAR - 1, 'to': 1}]

    # ── 5 · la madriguera ───────────────────────────────────────────────────────────────────────────────────────────
    L.clear(4, 22, 20, B - 1); L.rect(10, 22, 12, 25); L.rect(4, B - 1, 6, B - 1)
    climber(11, 26); climber(16, B - 1); L.ent('extralife', 5, B - 2); L.ent('star', 14, B - 3)

    # ── 6 · la entrada de la arena ──────────────────────────────────────────────────────────────────────────────────
    L.ent('checkpoint', 79, G - 1); L.ent('star', 82, G - 3)
    bosspath.copy_arena(L, old, ARENA, W, H)
    return L


BUILDERS = [guarida_cangrejo_rey]

if __name__ == '__main__':
    import sys
    if '--dress' in sys.argv: bosspath.dress(NAME, ARENA)
    else: print(__doc__)
