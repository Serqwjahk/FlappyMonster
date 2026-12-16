"""La costa, nivel 2: "Jungla Colgante" (Hanging Jungle) — LA JUNGLA DE LOS ACANTILADOS (rework general, 2026-12-16).

Diseño aprobado: docs/design/level-rework-2026-12.md § 11 (2-2), con las reglas del mundo 1 (§ 13: explorar, enemigos
libres). Una jungla colgada sobre el mar, en TRES BANDAS unidas por todas partes: ARRIBA los salientes de la jungla (con
huecos de 5: el que falla, cae a la banda de abajo, no muere), EN MEDIO repisas colgadas y pozas, ABAJO el mar con
islotes y lianas para volver a subir. Lo nuevo: la CORRIENTE DE BURBUJAS HACIA ABAJO.

LO QUE OBLIGA A EXPLORAR: un CABO de roca corta las tres bandas a mitad del nivel (por arriba y por en medio no se
pasa). El único paso es un TÚNEL en el fondo del mar, bajo el cabo; la corriente hacia abajo junto al cabo te lleva
deprisa hasta él (sin ella, bajando poco a poco, el aire no llega), con una bolsa de aire a mitad. Al otro lado, una
corriente hacia arriba te devuelve a la superficie y se vuelve a subir hasta la meta, arriba del todo.

Cómo se hace (en este orden):
    python3 tools/levelgen/build.py --only jungla_colgante
    python3 tools/levelgen/retheme.py --tiles jungla_colgante
    python3 tools/levelgen/retheme.py --bg --force jungla_colgante
    python3 tools/levelgen/retheme.py jungla_colgante

Tramos (columnas; T = los salientes de arriba, M = las repisas de en medio, SEA = la superficie del mar):
  1  2-58    la jungla colgada: salientes arriba (huecos de 5), repisas en medio con lianas, el mar abajo (peces globo,
             islotes con lianas); una poza en una repisa con estrellas
  2  59-66   el CABO: roca de arriba abajo; el túnel en el fondo del mar, la bolsa de aire; la corriente hacia ABAJO
             junto a su cara izquierda (punto de control 1 en el islote de al lado)
  3  67-134  el otro lado: la corriente hacia ARRIBA, islotes y lianas, las repisas — en una, una poza cuya corriente
             hacia ABAJO te mete en una cueva con la vida extra (y te aleja del aire: la salida, por unos tablones
             sumergidos) —, los salientes de arriba (punto de control 2) y la meta
"""
import os
from lib import *

ID_HIGH = 2 ** 17


def enc(i): return i % 16 + (i // 16) * ID_HIGH


JPLAT = enc(43)                 # tablones de liana (la jungla)
W, H = 136, 36
T, M, SEA, FLOOR = 10, 20, 28, 35          # salientes, repisas, superficie del mar, fondo del mar (sólido)


class J(Level):
    def __init__(self):
        Level.__init__(self, 'Jungla Colgante', W, H, (4, T - 1), music='costa_2', modes=['race', 'hunt', 'hide'])
        self.extra.update(name_en='Hanging Jungle', background='coast')
        self.rect(2, FLOOR, W - 1, H - 1)                     # el fondo del mar
        self.rect(2, SEA, W - 1, FLOOR - 1, WATER)            # el mar

    def mass(self, c0, c1, r0, r1):
        """Un saliente / una repisa de roca. Por debajo se ESTRECHA (dos filas, cada una más corta: una cúpula al revés,
        no una losa cuadrada — el usuario no quiere muros planos —); solo en casillas vacías (nunca en el agua)"""
        self.rect(c0, r0, c1, r1)
        for k, inset in ((1, 1), (2, 3)):
            a, b = c0 + inset + (k % 2), c1 - inset
            if b - a < 1: break
            for c in range(a, b + 1):
                if self.get(c, r1 + k) == EMPTY: self.set(c, r1 + k, SOLID)

    def liana(self, c, r_top, r_bottom, step=3):
        """Escalera de tablones de liana (traspasables), uno cada `step` filas: se sube y se baja por ellos"""
        r = r_bottom
        while r >= r_top:
            self.plat(c, c + 1, r, JPLAT)
            r -= step

    def islet(self, c0, c1):
        """Islote: roca del fondo a la superficie (se sale del agua a su cara de arriba)"""
        self.rect(c0, SEA, c1, FLOOR - 1)

    def area(self, c0, r0, c1, r1):
        return [{'col': c0, 'row': r0}, {'col': c1, 'row': r0}, {'col': c1, 'row': r1}, {'col': c0, 'row': r1}]

    def puffer(self, c, r, c0, r0, c1, r1):
        self.ent('pufferfish', c, r, area=self.area(c0, r0, c1, r1))


def jungla_colgante():
    L = J()

    # ── 1 · la jungla colgada (2-58) ────────────────────────────────────────────────────────────────────────────────
    # salientes de arriba (3 de grueso), huecos de 5
    for c0, c1 in ((2, 14), (20, 32), (38, 50), (54, 58)):
        L.mass(c0, c1, T, T + 2)
    L.ent('crabby', 10, T - 1); L.ent('crabby', 26, T - 1); L.ent('crabby', 44, T - 1)
    L.ent('gust', 35, T - 3)
    L.ent('star', 17, T - 3); L.ent('star', 52, T - 3)
    # repisas de en medio (colgadas), con lianas desde los salientes
    L.mass(8, 16, M, M + 1); L.mass(42, 50, M, M + 1)
    L.mass(24, 34, M, M + 4)                                  # la repisa gruesa, con su poza
    L.clear(26, M, 32, M + 2); L.rect(26, M, 32, M + 2, WATER)
    L.ent('star', 28, M + 2); L.ent('star', 30, M + 2)
    L.ent('bubbles_up', 31, M + 2, width=1)                   # (te saca de la poza)
    L.liana(16, T + 3, M - 1); L.liana(36, T + 3, M - 1)   # (en los huecos de arriba: de la repisa al saliente)
    L.ent('hopper', 12, M - 1, patrol={'left': 9, 'right': 15})
    L.ent('crabby', 46, M - 1)
    # el mar: islotes con lianas hasta las repisas
    for c0, c1 in ((18, 19), (37, 38), (52, 53)):            # (en los huecos entre repisas)
        L.islet(c0, c1)
        L.liana(c0, M + 2, SEA - 3)                           # del islote a la repisa de al lado
    L.puffer(26, 31, 21, 29, 34, 34); L.puffer(45, 31, 40, 29, 50, 34)
    L.ent('apple', 37, SEA - 1)

    # ── 2 · el cabo (59-66) ─────────────────────────────────────────────────────────────────────────────────────────
    L.ent('checkpoint', 53, SEA - 1)
    L.rect(59, 2, 66, FLOOR - 4)                              # el cabo, del techo hasta encima del túnel
    L.rect(59, FLOOR - 3, 66, FLOOR - 1, WATER)               # el túnel (3 de alto, en el fondo)
    L.clear(62, FLOOR - 6, 63, FLOOR - 4)                     # la bolsa de aire, a mitad del túnel
    L.ent('bubbles_down', 55, FLOOR - 1, width=3)             # junto a la cara del cabo: te lleva al fondo deprisa
    L.ent('hint', 54, T - 1, text='tut.bubbles_down')

    # ── 3 · el otro lado (67-134) ───────────────────────────────────────────────────────────────────────────────────
    L.ent('bubbles_up', 67, FLOOR - 1, width=2)               # a la salida del túnel: te sube a la superficie
    L.rect(69, SEA - 1, 70, SEA - 1)                          # la repisa a la que te asoma la corriente
    L.liana(68, M + 1, SEA - 4)                               # y de ella a la repisa de en medio
    L.puffer(80, 31, 74, 29, 86, 34); L.puffer(110, 31, 104, 29, 118, 34)
    # repisas de en medio; en la gruesa, la POZA DE LA CORRIENTE HACIA ABAJO y su cueva
    L.mass(70, 78, M, M + 1)
    L.mass(84, 98, M, M + 7)
    L.clear(87, M, 95, M + 2); L.rect(87, M, 95, M + 2, WATER)         # la poza (3)
    # la cueva de debajo (3 de alto), con techo de roca y DOS bocas: por la derecha se entra (la corriente hacia abajo
    # tira de la poza a la cueva), por la izquierda se sale (tablones sumergidos: bajo el agua se sube así)
    L.clear(89, M + 4, 95, M + 6); L.rect(89, M + 4, 95, M + 6, WATER)
    L.rect(94, M + 3, 95, M + 3, WATER); L.rect(89, M + 3, 90, M + 3, WATER)
    L.ent('bubbles_down', 94, M + 6, width=2)
    L.ent('extralife', 92, M + 6)
    for r in (M + 5, M + 3): L.plat(89, 90, r, JPLAT)
    L.ent('bubbles_up', 87, M + 2, width=1)                   # y la de la poza te saca a la repisa
    L.mass(104, 112, M, M + 1); L.mass(118, 124, M, M + 1)
    L.ent('hopper', 108, M - 1, patrol={'left': 105, 'right': 111})
    for c0 in (81, 100, 114):                                 # islotes con liana, en los huecos entre repisas
        L.islet(c0, c0 + 1); L.liana(c0, M + 2, SEA - 3)
    L.liana(80, T + 3, M - 1); L.liana(99, T + 3, M - 1); L.liana(115, T + 3, M - 1)   # de las repisas a los salientes
    # salientes de arriba y la meta
    for c0, c1 in ((67, 78), (84, 96), (102, 112), (118, W - 1)):
        L.mass(c0, c1, T, T + 2)
    L.ent('checkpoint', 104, T - 1)
    L.ent('crabby', 90, T - 1); L.ent('crabby', 108, T - 1)
    L.ent('gust', 99, T - 3); L.ent('gust', 115, T - 3)
    L.ent('star', 99, M - 3)                                  # (la escondida: entre los salientes, sobre el hueco)
    L.ent('apple', 122, T - 1)
    L.finish(130, T - 1)
    return L


BUILDERS = [jungla_colgante]

if __name__ == '__main__':
    print(__doc__)
