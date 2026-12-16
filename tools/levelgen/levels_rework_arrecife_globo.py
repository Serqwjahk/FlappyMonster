"""La costa, nivel 4: "Arrecife Globo" (Puffer Reef) — CUATRO INMERSIONES (rework general, 2026-12-16).

Diseño aprobado: docs/design/level-rework-2026-12.md § 7 / § 11 (2-4), con las reglas del mundo 1 (§ 13). Antes: una
franja plana arriba y la MISMA poza de 30 columnas cuatro veces. Ahora la superficie es una CADENA DE ISLOTES (saltando
de uno a otro, en seco, o vadeando por los bancos de arena a ras del agua) y debajo hay cuatro inmersiones distintas:
  1 el JARDÍN de los peces globo (pilares de coral, cuatro peces globo),
  2 el BARCO HUNDIDO: la corriente hacia abajo de su escotilla te mete en la bodega; se sale por la popa,
  3 la CUEVA bajo el islote largo (oscura, un respiradero; la estrella escondida en un hueco del techo),
  4 la TORRE DE CORAL y, a su pie, el camino a la SALIDA SECRETA (la de siempre: lleva a la guarida del Mega Crabby).

LO QUE OBLIGA A EXPLORAR: un MURO DEL MAR corta la superficie antes del final; solo se pasa por abajo, por una PUERTA
del arrecife que abre el Activador del fondo de la bodega del barco (un ground pound nadando). Un cartel lo dice.

Las 16 últimas columnas (126-141: la meta, el bolsillo de la salida secreta y su túnel) se copian TAL CUAL del nivel de
antes (constante KEEP, sacada del archivo de git): la salida secreta no se mueve.

Cómo se hace:
    python3 tools/levelgen/build.py --only arrecife_globo
    python3 tools/levelgen/retheme.py --tiles arrecife_globo
    python3 tools/levelgen/retheme.py --bg --force arrecife_globo
    python3 tools/levelgen/retheme.py --dense=2 arrecife_globo
Comprobación: level_solve DOORS=1 (la puerta abierta) llega a la meta; sin DOORS, no.
"""
import os, json, subprocess
from lib import *

ID_HIGH = 2 ** 17


def enc(i): return i % 16 + (i // 16) * ID_HIGH


SW_OFF = 14
BARK = enc(72)
W, H = 142, 28
SURF, FLOOR = 12, 22            # la superficie del agua (primera fila de agua) y el fondo (sólido)
KEEP = 126                      # de esta columna a la derecha, el nivel de antes, tal cual


def old_tiles():
    """Las casillas del nivel de antes (la versión de git anterior al rework: la del commit 22bfbe67)"""
    root = os.path.join(os.path.dirname(__file__), '..', '..')
    raw = subprocess.check_output(['git', 'show', '22bfbe67:assets/levels/arrecife_globo.json'], cwd=root)
    return json.loads(raw)['tiles']


class A(Level):
    def __init__(self):
        Level.__init__(self, 'Arrecife Globo', W, H, (4, SURF - 2), music='costa_2', modes=['race', 'hunt', 'hide'])
        self.extra.update(name_en='Puffer Reef', background='coast', depth='underwater', surfaceRow=SURF)
        self.rect(2, FLOOR, W - 1, H - 1)
        self.rect(2, SURF, W - 1, FLOOR - 1, WATER)
        self.links = []

    def islet(self, c0, c1, top=SURF - 1, root=SURF + 2):
        """Islote: arena de `top` (1 sobre el agua) a `root` (sus raíces bajo el agua; debajo se nada)"""
        self.rect(c0, top, c1, root)

    def bar(self, c0, c1):
        """Banco de arena a ras del agua (se vadea y se sale del agua a él): del fondo a la superficie"""
        self.rect(c0, SURF, c1, FLOOR - 1)

    def area(self, c0, r0, c1, r1):
        return [{'col': c0, 'row': r0}, {'col': c1, 'row': r0}, {'col': c1, 'row': r1}, {'col': c0, 'row': r1}]

    def puffer(self, c, r, c0, r0, c1, r1):
        self.ent('pufferfish', c, r, area=self.area(c0, r0, c1, r1))

    def to_json(self):
        if self.links: self.extra['links'] = self.links
        return Level.to_json(self)


def arrecife_globo():
    L = A()
    old = old_tiles()
    for r in range(1, H + 1):                                 # el final de antes, tal cual
        for c in range(KEEP, W + 1):
            L.set(c, r, old[r - 1][c - 1])

    # la isla del principio
    L.rect(2, SURF - 1, 13, FLOOR - 1)
    L.ent('crabby', 9, SURF - 2)

    # ── 1 · el jardín de los peces globo (14-45) ────────────────────────────────────────────────────────────────────
    for c0, c1 in ((18, 21), (32, 35)):
        L.islet(c0, c1)
    L.bar(25, 27); L.bar(39, 41)                              # bancos a ras del agua entre islotes
    for c in (23, 30, 37, 43):                                # pilares de coral en el fondo
        L.rect(c, FLOOR - 4, c, FLOOR - 1)
    for c, c0, c1 in ((22, 15, 24), (29, 28, 31), (36, 36, 38), (44, 42, 45)):
        L.puffer(c, FLOOR - 3, c0, SURF + 3, c1, FLOOR - 1)
    L.ent('star', 23, FLOOR - 5); L.ent('star', 37, FLOOR - 5)
    L.ent('gust', 29, SURF - 4)

    # ── 2 · el barco hundido (46-75) ────────────────────────────────────────────────────────────────────────────────
    L.islet(46, 49); L.ent('checkpoint', 47, SURF - 2)
    B0, B1, DK = 53, 71, 16                                   # el casco en el fondo y su cubierta
    L.rect(B0, DK, B1, DK, BARK); L.rect(B0, DK, B0, FLOOR - 1, BARK); L.rect(B1, DK, B1, FLOOR - 3, BARK)
    L.clear(60, DK, 61, DK); L.set(60, DK, WATER); L.set(61, DK, WATER)       # la escotilla
    L.ent('bubbles_down', 60, FLOOR - 1, width=2)            # desde la superficie te lleva a la bodega
    L.set(66, FLOOR - 1, SW_OFF)                              # EL ACTIVADOR de la puerta, en el fondo de la bodega
    L.links.append({'col': 66, 'row': FLOOR - 1, 'to': 1})
    L.ent('star', 68, FLOOR - 1)
    L.puffer(57, FLOOR - 3, 54, DK + 1, 59, FLOOR - 1)
    L.islet(56, 59); L.islet(66, 69)                          # islotes por encima del barco
    L.bar(73, 75)
    L.ent('crabby', 57, SURF - 2)

    # ── 3 · la cueva bajo el islote largo (76-104) ──────────────────────────────────────────────────────────────────
    L.islet(80, 102, SURF - 1, SURF + 3)                      # el islote largo: su raíz es el techo de la cueva
    L.clear(94, SURF + 2, 95, SURF + 3); L.rect(94, SURF + 2, 95, SURF + 3, WATER)   # un hueco en el techo...
    L.ent('star', 94, SURF + 2)                               # ...con la estrella escondida
    L.vent(88, FLOOR - 1)
    L.puffer(84, FLOOR - 2, 81, SURF + 5, 92, FLOOR - 1)
    L.ent('hopper', 90, SURF - 2, patrol={'left': 84, 'right': 98})
    L.ent('gust', 99, SURF - 4)
    L.ent('apple', 101, SURF - 2)

    # ── 4 · el muro del mar, la puerta del arrecife y la torre de coral (105-125) ───────────────────────────────────
    L.islet(104, 106); L.ent('checkpoint', 105, SURF - 2)
    L.ent('hint', 104, SURF - 2, text='tut.reef_gate')
    L.rect(108, 4, 110, FLOOR - 4)                            # el muro del mar: del cielo hasta 3 sobre el fondo
    L.ent('door', 108, FLOOR - 1, id=1, height=3, width=3)    # LA PUERTA del arrecife, todo el ancho bajo el muro
    L.rect(118, FLOOR - 9, 119, FLOOR - 1)                    # la torre de coral (sube hasta 2 bajo la superficie)
    for r in (FLOOR - 3, FLOOR - 6, FLOOR - 9):
        L.ent('star', 120, r)
    L.ent('bubbles_up', 116, FLOOR - 1, width=2)              # al pie de la torre: te sube para pasarla por arriba
    L.ent('bubbles_up', 123, FLOOR - 1, width=2)              # te sube a la orilla de la meta
    L.puffer(113, FLOOR - 4, 111, SURF + 3, 114, FLOOR - 1)
    # (lo de siempre del final: la vida extra del bolsillo secreto y el Saltarín de la meta)
    L.ent('extralife', 138, FLOOR); L.ent('hopper', 129, SURF - 1, patrol={'left': 128, 'right': 133})
    return L


BUILDERS = [arrecife_globo]

if __name__ == '__main__':
    print(__doc__)
