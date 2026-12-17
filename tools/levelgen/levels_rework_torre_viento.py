"""Las montañas, nivel 3: "Torre del Viento" (Wind Tower) — DOS SUBIDAS (rework general, 2026-12-16).

Diseño: docs/design/level-rework-2026-12.md § World 5 (5-3): antes, 25 tablones iguales de 6 en zig-zag. Ahora la torre
tiene DOS CAMINOS separados por un muro central con ventanas, y se cambia de uno a otro:
  - FUERA (izquierda): la cara de la torre, CON VENTISCA (rachas en las cuatro direcciones). Repisas de anchos y
    materiales distintos (hielo que resbala, hielo fino que se rompe, nieve prensada, repisas traspasables): rápido
    pero expuesto.
  - DENTRO (derecha): la escalera de la torre, SIN VIENTO. Pisos con un hueco a un lado (se sube por repisas bajo el
    hueco), enemigos que van libres por cada piso, montones de nieve con estrellas: más largo pero a cubierto.
  - Los dos PUNTOS DE CONTROL están en ABRIGOS junto a las ventanas del muro central (un techo encima): se llega a ellos
    desde los dos caminos.
  - Arriba, los dos caminos se juntan en la azotea; un Soplón cerca de la meta.

    python3 tools/levelgen/build.py --only torre_viento
    python3 tools/levelgen/retheme.py --tiles torre_viento
    python3 tools/levelgen/retheme.py --bg --force torre_viento
    python3 tools/levelgen/retheme.py --dense=2 torre_viento
"""
from lib import *

ID_HIGH = 2 ** 17


def enc(i): return i % 16 + (i // 16) * ID_HIGH


ICE, THIN, PACKED, LEDGE = enc(30), enc(31), enc(37), enc(58)
STRUCT = BORDER
W, H = 48, 60
GROUND = 58                     # el suelo (fila sólida); se pisa en la 57
MID0, MID1 = 24, 25             # el muro central
TOP = 10                        # la azotea


class T(Level):
    def __init__(self):
        Level.__init__(self, 'Torre del Viento', W, H, (5, GROUND - 1), music='flying_machine', modes=['race'])
        self.extra.update(name_en='Wind Tower', background='snow', snow=True, spikeSkin='ice', time='night')

    def drift(self, c0, c1, r, hide=None):
        self.rect(c0, r, c1, r, PACKED)
        if hide: self.ent(hide, (c0 + c1) // 2, r)


# FUERA: (col0, col1, fila, material) de abajo arriba; cada una 3 filas más arriba que la anterior
OUTSIDE = [(5, 9, 55, ICE), (11, 14, 52, LEDGE), (16, 20, 49, THIN), (10, 13, 46, PACKED), (14, 17, 43, ICE),
           (20, 23, 40, SOLID),                                                       # ← abrigo 1 (punto de control)
           (14, 17, 37, LEDGE), (7, 11, 34, ICE), (13, 16, 31, THIN),
           (20, 23, 28, SOLID),                                                       # ← abrigo 2 (punto de control)
           (14, 17, 25, LEDGE), (7, 11, 22, PACKED), (13, 16, 19, ICE), (18, 21, 16, LEDGE), (20, 23, 13, ICE)]
# DENTRO: los pisos (fila) y su hueco (col0, col1), alternando lados
FLOORS = [(52, (44, 47)), (46, (26, 29)), (40, (44, 47)), (34, (26, 29)), (28, (44, 47)), (22, (26, 29)), (16, (44, 47))]   # (huecos pegados a la pared)


def torre_viento():
    L = T()
    L.ground(2, W - 1, GROUND)
    # ── el muro central, con la puerta de abajo y las ventanas de los abrigos ──────────────────────────────────────
    L.rect(MID0, TOP + 1, MID1, GROUND - 1, STRUCT)
    L.clear(MID0, GROUND - 3, MID1, GROUND - 1)               # la puerta de abajo
    for r in (40, 28): L.clear(MID0, r - 2, MID1, r - 1)      # las ventanas (a la altura de cada abrigo)
    L.clear(MID0, 50, MID1, 51)                               # (una ventana más, para mirar)
    # ── FUERA: repisas variadas y los dos abrigos con techo ─────────────────────────────────────────────────────────
    for c0, c1, r, v in OUTSIDE:
        L.rect(c0, r, c1, r, v)
    for r in (40, 28): L.rect(20, r - 3, 23, r - 3, STRUCT)   # el techo de cada abrigo
    L.ent('checkpoint', 21, 39); L.ent('checkpoint', 21, 27)
    L.ent('blizzard', 2, 2, corner={'col': MID0 - 1, 'row': GROUND - 1}, gapMin=4, gapMax=8, power=0.8)
    L.ent('star', 4, 42); L.ent('star', 9, 30); L.ent('star', 12, 15)
    L.ent('hopper', 12, GROUND - 1)
    # ── DENTRO: los pisos con su hueco y las repisas para subir por él ──────────────────────────────────────────────
    below = GROUND
    for r, (h0, h1) in FLOORS:
        L.rect(MID1 + 1, r, W - 1, r, SOLID)
        L.clear(h0, r, h1, r)
        L.plat(h0, h1, r + 4, LEDGE); L.plat(h0, h1, r + 2, LEDGE)
        below = r
    L.drift(34, 36, 45, hide='star'); L.drift(36, 38, 21, hide='star'); L.drift(31, 32, 33)
    L.ent('gummy_ice', 36, 51); L.ent('crabby_ice', 34, 39); L.ent('gummy_ice', 38, 27); L.ent('crabby_ice', 33, 15)
    L.ent('apple', 41, 33)
    L.ent('star', 40, 56)
    # ── la azotea: se juntan los dos caminos; la meta ───────────────────────────────────────────────────────────────
    L.rect(20, TOP, W - 1, TOP, SOLID)                        # (de la columna 20: desde la última repisa de fuera)
    L.plat(44, 47, TOP + 4, LEDGE); L.plat(44, 47, TOP + 2, LEDGE)   # (y desde el último piso de dentro, por su hueco)
    L.clear(44, TOP, 47, TOP)
    L.ent('gust', 32, 6)
    L.finish(38, TOP - 1)
    return L


BUILDERS = [torre_viento]

if __name__ == '__main__':
    print(__doc__)
