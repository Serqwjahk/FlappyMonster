"""La costa, nivel 1: "Playa de los Rebotes" (Bounce Beach) — MAREA BAJA (rework general, 2026-12-16).

Diseño aprobado: docs/design/level-rework-2026-12.md § 11 (2-1), con las reglas que el usuario dio tras jugar el mundo 1
(§ 13): hay que EXPLORAR (no basta con ir hacia delante), enemigos de suelo libres, bombas solo con roca. Una playa con
la marea baja: BANCOS DE ARENA arriba (se cruzan rebotando en los Crabby trampolín) y POZAS abajo (pez globo,
estrellas y las CORRIENTES DE BURBUJAS hacia arriba, que se presentan aquí: te sacan del agua a una orilla a la que no
llegarías saltando desde dentro).

LO QUE OBLIGA A EXPLORAR: la meta está en lo alto de un acantilado, sobre una LAGUNA SECA. Para subir hay que llenarla:
su compuerta (un Activador conectado a la inundación de la laguna) está en la CUEVA bajo el arco de roca — la rama que
parece opcional (por encima del arco se pasa sin mojarse) —. Llena, la corriente de burbujas de su fondo te sube hasta
el acantilado. Un cartel en la laguna lo dice. Con la laguna seca, unos tablones dejan salir si caes dentro.

Cómo se hace (en este orden):
    python3 tools/levelgen/build.py --only playa_rebotes
    python3 tools/levelgen/retheme.py --tiles playa_rebotes
    python3 tools/levelgen/retheme.py --bg --force playa_rebotes
    python3 tools/levelgen/retheme.py playa_rebotes

Comprobación: `level_solve` no golpea Activadores y no mueve inundaciones: FULL=1 escribe la variante con la laguna
LLENA (agua de verdad en sus casillas) para comprobar el final; la normal no tiene que llegar a la meta.
    FULL=1 python3 tools/levelgen/build.py --only playa_rebotes --out <carpeta>

Tramos (columnas; S = la arena):
  1  2-27    la playa: un Crabby trampolín (rebota a una roca con estrellas) y la POZA DE LA LECCIÓN: se cae desde la
             duna y la orilla de la derecha está un poco alta para salir nadando: la corriente de burbujas te saca
  2  28-57   las pozas: bancos de arena con Crabby trampolín por encima (estrellas en las rocas altas), pozas con peces
             globo por debajo; una corriente en cada poza te devuelve a la arena
  3  58-84   el arco de roca (punto de control 1 antes): POR ENCIMA (escalones, Soplón) o POR DEBAJO (bajo la pata del
             arco, buceando, a la CUEVA: una repisa, la compuerta de la laguna en el techo, la estrella escondida)
  4  85-114  el barco varado (punto de control 2 antes): por la CUBIERTA (Soplón, Crabby trampolín) o por la BODEGA
             inundada (se entra por el agujero del casco; pez globo, la vida extra; la corriente sube por la escotilla)
  5  111-149 las dunas y la LAGUNA: un pozo entre un muro (con su boca a ras de arena) y el acantilado; seca, con
             tablones para salir por la boca; llena (la compuerta), su corriente sube hasta lo alto del acantilado
"""
import os
from lib import *

ID_HIGH = 2 ** 17


def enc(i): return i % 16 + (i // 16) * ID_HIGH


SW_OFF, SW_ON = 14, 13
BARK = enc(72)
W, H, S = 150, 24, 18
FULL = bool(os.environ.get('FULL'))


class P(Level):
    def __init__(self):
        Level.__init__(self, 'Playa de los Rebotes', W, H, (3, S - 3), music='costa_1', modes=['race', 'hunt', 'hide'])
        self.extra.update(name_en='Bounce Beach', background='coast')
        self.ground(2, W - 1, S)
        self.links = []

    def pool(self, c0, top, c1, bottom):
        """Poza: agua de (c0, top) a (c1, bottom) (el fondo, sólido, debajo)"""
        self.rect(c0, top, c1, bottom, WATER)

    def area(self, c0, r0, c1, r1):
        return [{'col': c0, 'row': r0}, {'col': c1, 'row': r0}, {'col': c1, 'row': r1}, {'col': c0, 'row': r1}]

    def puffer(self, c, r, c0, r0, c1, r1):
        self.ent('pufferfish', c, r, area=self.area(c0, r0, c1, r1))

    def to_json(self):
        if self.links: self.extra['links'] = self.links
        return Level.to_json(self)


def playa_rebotes():
    L = P()

    # ── 1 · la playa (2-27) ─────────────────────────────────────────────────────────────────────────────────────────
    L.rect(2, S - 2, 14, S - 1)                               # la duna del principio (2 más alta)
    L.ent('crabbytramp', 9, S - 3)                            # rebota hasta la roca de las estrellas
    L.rect(10, S - 9, 12, S - 9)                              # la roca alta
    L.ent('star', 10, S - 10); L.ent('star', 12, S - 10)
    # la poza de la lección: se cae desde la duna; la orilla derecha (1 sobre el agua) no se alcanza nadando
    L.clear(15, S, 21, S + 3); L.pool(15, S, 21, S + 3)
    L.rect(22, S - 1, 27, S - 1)                              # la orilla, 1 más alta que la arena
    L.ent('bubbles_up', 20, S + 3, width=2)
    L.ent('hint', 24, S - 2, text='tut.bubbles')

    # ── 2 · las pozas (28-57) ───────────────────────────────────────────────────────────────────────────────────────
    for c0, c1 in ((31, 36), (42, 48), (52, 56)):
        L.clear(c0, S, c1, S + 3); L.pool(c0, S, c1, S + 3)
        L.ent('bubbles_up', c1 - 1, S + 3, width=1)          # (te devuelve a la arena del otro lado)
    L.puffer(45, S + 2, 42, S + 1, 48, S + 3)
    L.puffer(54, S + 2, 52, S + 1, 56, S + 3)
    L.ent('star', 33, S + 3); L.ent('star', 45, S + 3)
    L.ent('crabbytramp', 39, S - 1); L.ent('crabbytramp', 50, S - 1)
    L.rect(37, S - 7, 40, S - 7); L.rect(48, S - 8, 51, S - 8)   # rocas altas (los Crabby trampolín llegan)
    L.ent('star', 38, S - 8); L.ent('star', 50, S - 9)
    L.ent('crabby', 29, S - 1)

    # ── 3 · el arco de roca (57-84) ─────────────────────────────────────────────────────────────────────────────────
    L.ent('checkpoint', 56, S - 1)
    A0, A1 = 63, 80                                           # el arco: lo de arriba (filas 8-11) y dos patas
    L.rect(A0, 8, A1, 11)
    L.rect(A0, 12, A0 + 2, S + 1); L.rect(A1 - 2, 12, A1, S + 1)   # las patas llegan a S+1: se bucea por debajo
    # por encima: escalones de roca pegados a la pata izquierda
    L.rect(57, S - 3, 58, S - 1); L.rect(59, S - 6, 60, S - 6); L.rect(61, S - 9, 62, S - 9)   # (en diagonal)
    L.ent('gust', 72, 5)
    L.ent('star', 76, 6)
    # por debajo: la poza de fuera (60-62), el paso bajo la pata, la cueva (agua abajo, aire 12-17) y la poza de salida
    L.clear(60, S, 83, S + 4); L.pool(60, S, 83, S + 4)
    L.rect(A0, S, A0 + 2, S + 1); L.rect(A1 - 2, S, A1, S + 1)
    L.rect(70, S - 1, 73, S - 1)                              # la repisa (1 sobre el agua: nadando no se sube)
    L.ent('bubbles_up', 68, S + 4, width=2)                   # la corriente te deja en la repisa
    L.set(72, 12, SOLID)
    L.set(72, 13, SW_ON if FULL else SW_OFF)                  # LA COMPUERTA de la laguna, colgando del techo (cabezazo)
    L.links.append({'col': 72, 'row': 13, 'to': 1})
    L.ent('star', 75, S - 1)                                  # la escondida, al fondo de la cueva
    L.puffer(76, S + 3, 74, S + 2, 77, S + 4)
    L.ent('bubbles_up', 82, S + 4, width=2)                   # la poza de salida: la corriente te deja en la arena

    # ── 4 · el barco varado (84-114) ────────────────────────────────────────────────────────────────────────────────
    L.ent('checkpoint', 84, S - 1)
    H0, H1, DECK = 92, 110, 10                                # el casco (medio enterrado) y la cubierta
    L.clear(87, S, H1, S + 1)
    L.rect(H0, DECK + 1, H0, S + 1, BARK); L.rect(H1, DECK + 1, H1, S + 1, BARK); L.rect(H0, S + 2, H1, S + 2, BARK)
    L.pool(87, S, 91, S + 1)                                  # el charco de fuera, a ras de la arena
    L.pool(H0, S, H0, S + 1)                                  # el agujero del casco: se bucea a la bodega
    L.pool(H0 + 1, DECK + 1, H1 - 1, S + 1)                   # la bodega, inundada hasta arriba
    L.plat(H0 - 1, H1 + 1, DECK)                              # la cubierta (traspasable: se sube por debajo)
    L.clear(100, DECK, 101, DECK)                             # la escotilla
    L.ent('bubbles_up', 100, S + 1, width=2)                  # sube por la escotilla a la cubierta
    L.puffer(96, 15, 93, 12, 99, S + 1)
    L.ent('extralife', 106, S + 1)
    L.rect(85, S - 3, 86, S - 1, BARK)                        # cajones y un tablón para subir a la cubierta
    L.plat(87, 89, 13)
    L.ent('crabbytramp', 96, DECK - 1); L.ent('gust', 106, DECK - 2)
    L.ent('star', 104, DECK - 4)

    # ── 5 · las dunas y la laguna (111-149) ─────────────────────────────────────────────────────────────────────────
    L.rect(115, S - 1, 118, S - 1); L.rect(119, S - 2, 122, S - 1); L.rect(123, S - 1, 125, S - 1)
    L.ent('crabby', 117, S - 2); L.ent('crabby', 124, S - 2)
    LG0, LG1, CL, TOP = 128, 139, 140, 6                      # la laguna: un POZO entre un muro y el acantilado
    L.rect(LG0 - 1, TOP, LG0 - 1, S - 4)                      # el muro de la izquierda, con su boca a ras de arena (S-3..S-1)
    L.clear(LG0, S, LG1, H - 2)                               # el fondo de la laguna, bajo la arena
    L.rect(CL, TOP, W - 1, S - 1)                             # el acantilado
    L.finish(144, TOP - 1)
    L.plat(LG0, LG0 + 2, S + 2); L.plat(LG0, LG0 + 2, S)      # tablones para salir de la laguna seca por la boca
    L.ent('bubbles_up', 137, H - 2, width=2)
    L.ent('flood', LG0, TOP + 1, id=1, control='switch', corner={'col': LG1, 'row': H - 2}, startLevel=0,
          maxLevel=(H - 2) - (TOP + 1) + 1, riseSpeed=2, riseStep=0, fallSpeed=1)
    if FULL: L.pool(LG0, TOP + 1, LG1, H - 2)
    L.ent('hint', 126, S - 1, text='tut.sluice')
    L.ent('apple', 120, S - 3)
    return L


BUILDERS = [playa_rebotes]

if __name__ == '__main__':
    print(__doc__)
