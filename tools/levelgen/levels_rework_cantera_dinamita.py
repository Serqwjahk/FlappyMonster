"""La fortaleza, nivel 2: "Cantera Dinamita" (Dynamite Quarry) — LA CANTERA BAJO EL FUEGO (rework general, 2026-12-16).

Diseño: docs/design/level-rework-2026-12.md § 7 (4-2), con las reglas del usuario (§ 13-14: explorar, nada lineal ni
solo vertical, enemigos libres, la ROCA AGRIETADA hace que las bombas sirvan). Una cantera a cielo abierto: se BAJA por
las terrazas de la izquierda hasta el fondo y se SUBE por las de la derecha, con los morteros del borde disparando.
  - El CASCO se presenta aquí: en una repisa sobre el borde izquierdo (un desvío); con él, los pinchos que caen del
    saliente de la derecha rebotan en la cabeza.
  - El BLOQUE TRUENO: en el depósito de dinamita del fondo. La SALIDA de la cantera está tapada con roca agrietada y solo
    un estallido la abre: hay que SUBIR el Bloque Trueno por las terrazas de la derecha y lanzárselo (si se pierde,
    vuelve al depósito). Eso es lo que obliga a recorrer el fondo y volver arriba con carga.
  - Un atajo: en la segunda terraza, un suelo de roca agrietada que abre la bomba de la primera; baja por el túnel de
    los mineros (estrella) hasta el fondo.

    python3 tools/levelgen/build.py --only cantera_dinamita
    python3 tools/levelgen/retheme.py --tiles cantera_dinamita
    python3 tools/levelgen/retheme.py --bg --force cantera_dinamita
    python3 tools/levelgen/retheme.py --dense=2 cantera_dinamita
    python3 tools/levelgen/levels_rework_cantera_dinamita.py --plane
Comprobación: BREAK=1 (la roca rota) llega a la meta; sin él, la salida tapada no se pasa.
"""
from lib import *

ID_HIGH = 2 ** 17


def enc(i): return i % 16 + (i // 16) * ID_HIGH


ROCK = enc(71)
STRUCT = BORDER
W, H = 140, 30
RIM, BOT = 10, 26               # el borde de la cantera y el fondo (filas de lo que se pisa)


class Q(Level):
    def __init__(self):
        Level.__init__(self, 'Cantera Dinamita', W, H, (4, RIM - 1), music='fortaleza_2', modes=['race', 'hunt', 'hide'])
        self.extra.update(name_en='Dynamite Quarry', background='fortress', time='dusk')

    def step(self, c0, c1, top):
        """Una terraza: roca de `top` al fondo"""
        self.rect(c0, top, c1, H - 1)

    def ladder(self, c, r_low, r_high):
        """Tablones de 2 en 2 (de r_low hacia arriba) para subir un escalón de 4"""
        r = r_low
        while r >= r_high:
            self.plat(c, c + 1, r)
            r -= 2


def cantera_dinamita():
    L = Q()
    # ── el borde izquierdo y el casco ───────────────────────────────────────────────────────────────────────────────
    L.step(2, 26, RIM)
    L.rect(8, RIM - 5, 15, RIM - 5)                           # la repisa del casco (sobre el borde)
    L.ladder(17, RIM - 2, RIM - 4)                            # tablones para subir a ella
    L.ent('helmet', 11, RIM - 6)
    L.ent('star', 14, RIM - 6)
    L.ent('mortar', 23, RIM - 1)
    L.ent('gummy_fortress', 12, RIM - 1)
    # ── las terrazas de la izquierda (bajar) ────────────────────────────────────────────────────────────────────────
    L.step(27, 36, 14); L.step(37, 46, 18); L.step(47, 56, 22)
    L.step(57, 83, BOT)                                       # el fondo
    L.ent('bombobject', 34, 13, respawn=6)                    # la bomba de la primera terraza
    L.rect(40, 18, 42, 21, ROCK)                              # el suelo de roca de la segunda (el atajo)
    L.clear(40, 22, 42, BOT - 1)                              # el túnel de los mineros, hasta el fondo
    L.clear(43, BOT - 3, 56, BOT - 1)                         # (por debajo de la tercera terraza)
    L.ent('star', 50, BOT - 1)
    L.ent('crabby_fortress', 32, 13); L.ent('hopper', 51, 21, patrol={'left': 48, 'right': 55})
    L.ent('checkpoint', 60, BOT - 1)
    # ── el fondo: el depósito de dinamita ───────────────────────────────────────────────────────────────────────────
    L.rect(68, BOT - 4, 76, BOT - 4, STRUCT)                  # el tejadillo del depósito (abierto: se pasa por debajo)
    L.ent('thunder_crate', 72, BOT - 1, respawn=6)
    L.ent('thunder_crate', 74, BOT - 1, respawn=6)
    L.ent('gummy_fortress', 64, BOT - 1, helmet=True); L.ent('crabby_fortress', 79, BOT - 1)
    L.ent('apple', 62, BOT - 1)
    # ── las terrazas de la derecha (subir, con tablones) ────────────────────────────────────────────────────────────
    L.step(84, 93, 22); L.step(94, 103, 18); L.step(104, 113, 14)
    L.ladder(82, BOT - 2, 22); L.ladder(92, 20, 18); L.ladder(102, 16, 14); L.ladder(112, 12, RIM)
    # el saliente de roca sobre las dos de arriba, con pinchos que caen (el casco)
    L.rect(94, 6, 109, 8, STRUCT)                             # (hasta la 109: el último tablón, sin techo encima)
    for c in (96, 99, 101, 104, 106, 108): L.ent('spikefall', c, 9)
    L.ent('checkpoint', 96, 17)
    L.ent('crabby_fortress', 98, 17); L.ent('gummy_fortress', 108, 13)
    # ── el borde derecho, la salida tapada y la meta ────────────────────────────────────────────────────────────────
    L.step(114, W - 1, RIM)
    L.ent('mortar', 117, RIM - 1); L.ent('mortar', 127, RIM - 1)
    L.rect(119, 2, 124, 5, STRUCT)                            # la roca de encima de la salida
    L.rect(121, 6, 122, RIM - 1, ROCK)                        # LA SALIDA, tapada con roca agrietada
    L.ent('star', 110, 11)
    L.ent('extralife', 136, RIM - 1)
    L.finish(132, RIM - 1)
    return L


BUILDERS = [cantera_dinamita]


# ── El plano de fondo HECHO A MANO: tierra detrás del túnel de los mineros (sin ella se veía el cielo bajo tierra) ──
#     python3 tools/levelgen/levels_rework_cantera_dinamita.py --plane
UNDER = [(40, 22, 42, BOT - 1), (43, BOT - 3, 56, BOT - 1)]


def plane(path=None):
    import json, os
    import retheme as R
    path = path or os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'levels', 'cantera_dinamita.json')
    lv = json.load(open(path))
    H_, W_ = len(lv['tiles']), len(lv['tiles'][0])
    bg = lv.get('bgTiles') or [[0] * W_ for _ in range(H_)]
    for c0, r0, c1, r1 in UNDER:
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1): bg[r - 1][c - 1] = enc(16)
    keep = [f for f in lv.get('foliage', []) if not (any(c0 <= f['col'] <= c1 and r0 <= f['row'] <= r1 for c0, r0, c1, r1 in UNDER)
                                                      and (f.get('plane') == 'bg' or (f.get('props') or {}).get('plane') == 'bg'))]
    lv['foliage'] = keep
    order = {}
    for k, v in lv.items():
        order[k] = v
        if k == 'tiles': order['bgTiles'] = bg
    R.save(path, order)
    print('plano a mano: tierra detrás del túnel')


if __name__ == '__main__':
    import sys
    if '--plane' in sys.argv: plane()
    else: print(__doc__)
