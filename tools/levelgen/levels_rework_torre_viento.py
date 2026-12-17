"""Las montañas, nivel 3: "Torre del Viento" (Wind Tower) — LA SUBIDA CON VENTISCA (rework general, 2026-12-17).

Diseño: docs/design/level-rework-2026-12.md § World 5 (5-3). El original: 25 tablones iguales de 6 en zig-zag, toda la
torre bajo una VENTISCA (cuatro direcciones). El usuario rechazó la primera versión del rework (dos caminos, uno a
cubierto: «el viento tiene que afectar a todo el nivel, al jugador y a los enemigos; la parte de dentro era mucho más
fácil e invalidaba el objetivo del nivel»). Ahora, como el original, UNA subida y TODO bajo la ventisca, pero sin el
tablón repetido:
  1. LA BASE: un zig-zag ancho de repisas de anchos y materiales distintos (hielo que resbala, hielo fino que se
     rompe, nieve prensada, tablones traspasables), con un hueco en el muro de la derecha (estrella) y una repisa suelta
     a la izquierda (otra) — desvíos con el viento en contra —; primer punto de control bajo un tejadillo.
  2. LA CHIMENEA: entre dos muros, repisas que salen de una pared y de la otra: el viento de lado casi no entra, pero
     el de arriba / abajo sí (subir con viento hacia abajo cuesta). Una estrella encima del muro de fuera.
  3. LA CIMA: repisas cortas de hielo y hielo fino al aire libre, el segundo punto de control con su tejadillo, un
     Soplón y la meta arriba a la izquierda.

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
W, H = 46, 60
GROUND = 58                     # el suelo (fila sólida); se pisa en la 57


class T(Level):
    def __init__(self):
        Level.__init__(self, 'Torre del Viento', W, H, (5, GROUND - 1), music='flying_machine', modes=['race'])
        self.extra.update(name_en='Wind Tower', background='snow', snow=True, spikeSkin='ice', time='night')

    def ledge(self, c0, c1, r, v=SOLID):
        self.rect(c0, r, c1, r, v)


def torre_viento():
    L = T()
    L.ground(2, W - 1, GROUND)
    # ── 1 · LA BASE (filas 57-38) ───────────────────────────────────────────────────────────────────────────────────
    L.ledge(10, 15, 55, ICE)
    L.ledge(19, 22, 53, LEDGE)
    L.ledge(26, 31, 51, PACKED)
    L.ledge(34, 37, 49, THIN)
    L.ledge(39, 45, 47)
    L.rect(44, 43, 45, 45); L.ent('star', 45, 46)                # el hueco del muro (a la derecha, sobre la repisa)
    L.ledge(31, 35, 45, LEDGE)
    L.ledge(23, 28, 43, ICE)
    L.ledge(16, 20, 41, THIN)
    L.ledge(6, 12, 39)                                           # el primer punto de control, bajo un tejadillo
    L.ledge(6, 9, 35, STRUCT)
    L.ent('checkpoint', 7, 38)
    L.ledge(2, 4, 48, LEDGE); L.ent('star', 3, 47)              # la repisa suelta de la izquierda
    L.ent('gummy_ice', 28, 50); L.ent('crabby_ice', 41, 46); L.ent('gummy_ice', 25, 42); L.ent('hopper', 20, 57)
    L.ent('snowball', 13, 54)
    # ── 2 · LA CHIMENEA (filas 37-22), entre los muros de las columnas 16 y 29 ──────────────────────────────────────
    L.rect(16, 22, 16, 33, STRUCT); L.rect(29, 23, 29, 38, STRUCT)   # (la izquierda acaba arriba: se entra por debajo)
    L.ledge(13, 15, 37, LEDGE)                                   # la entrada (por debajo del muro de la izquierda)
    for i, r in enumerate(range(35, 22, -2)):
        if i % 2 == 0: L.ledge(17, 20, r, (ICE, PACKED, SOLID, ICE)[i // 2 % 4])
        else: L.ledge(25, 28, r, (LEDGE, THIN, LEDGE)[i // 2 % 3])
    L.ent('gummy_ice', 18, 30); L.ent('crabby_ice', 26, 28)
    L.ledge(25, 28, 21, LEDGE)                                   # la salida: por encima del muro de la derecha
    L.ent('star', 16, 21)                                        # encima del muro de la izquierda
    # ── 3 · LA CIMA (filas 21-8) ────────────────────────────────────────────────────────────────────────────────────
    L.ledge(31, 35, 21, ICE)
    L.ledge(38, 43, 19)                                          # el segundo punto de control, con tejadillo
    L.ledge(41, 44, 16, STRUCT)
    L.ent('checkpoint', 42, 18)
    L.ledge(32, 35, 17, THIN)
    L.ledge(24, 28, 15, LEDGE)
    L.ledge(17, 21, 13, ICE)
    L.ledge(10, 13, 11, THIN)
    L.ledge(3, 9, 9)                                             # la cima
    L.finish(4, 8)
    L.ent('star', 44, 12); L.ledge(43, 45, 13, LEDGE)            # (la repisa de la estrella, a la derecha, con viento)
    L.ent('gust', 24, 7)
    L.ent('crabby_ice', 26, 14); L.ent('gummy_ice', 7, 8); L.ent('snowball', 19, 12)
    # ── LA VENTISCA: TODA la torre, las cuatro direcciones (como el original) ───────────────────────────────────────
    L.ent('blizzard', 2, 2, corner={'col': W - 1, 'row': GROUND - 1}, gapMin=4, gapMax=8, power=0.8)
    return L


BUILDERS = [torre_viento]

if __name__ == '__main__':
    print(__doc__)
