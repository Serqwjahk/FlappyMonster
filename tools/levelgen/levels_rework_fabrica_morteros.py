"""La fortaleza, nivel 1: "Fábrica de Morteros" (Mortar Factory) — LA CADENA DE MONTAJE (rework general, 2026-12-16).

Diseño: docs/design/level-rework-2026-12.md § 7 (4-1), con las reglas del usuario (§ 13-14: explorar, enemigos libres,
carteles sencillos). La fábrica SE MUEVE: las CINTAS TRANSPORTADORAS se presentan aquí.
  1 2-21    el patio: una cinta corta que ayuda (se aprende a montar), un mortero en su torre
  2 22-55   la nave de montaje: abajo, una cinta que va EN CONTRA sobre un foso de pinchos y trae cajas; arriba, la
            pasarela (pinchos que caen, un mortero). Punto de control 1 al final
  3 56-84   la sala de prensas: la ESCALERA MECÁNICA (cinta en diagonal) sube a las pasarelas y a la SALA DE CONTROL
            (el Activador de la cadena principal, visible desde abajo por la ventana); morteros en la pasarela
  4 85-114  la cadena principal: una cinta larga sobre pinchos que va HACIA ATRÁS (te tira al foso) y acaba en una
            PERSIANA cerrada; el Activador de la sala de control invierte la cadena y abre la persiana. Punto de control 2
            antes
  5 115-128 la meta, en el muelle de carga

LO QUE OBLIGA A EXPLORAR: la cadena principal no se cruza tal como empieza; el Activador que la invierte está arriba,
en la sala de control (la rama de arriba de la sala de prensas). Sin cartel (mundo 4: ya se sabe lo que es).

    python3 tools/levelgen/build.py --only fabrica_morteros
    python3 tools/levelgen/retheme.py --tiles fabrica_morteros
    python3 tools/levelgen/retheme.py --bg --force fabrica_morteros
    python3 tools/levelgen/retheme.py --dense=2 fabrica_morteros
    python3 tools/levelgen/levels_rework_fabrica_morteros.py --plane
Comprobación: la cadena principal es una entidad (el resolvedor la ve como un cuerpo); LINE=fwd escribe la variante
con la cadena ya hacia delante (el Activador en ON).
"""
import os
from lib import *

ID_HIGH = 2 ** 17


def enc(i): return i % 16 + (i // 16) * ID_HIGH


SW_OFF, SW_ON = 14, 13
STRUCT = BORDER
W, H, S = 130, 20, 17          # ancho, alto, el suelo de la fábrica (de pie, S-1)
CAT = 10                       # las pasarelas de arriba
FWD = os.environ.get('LINE') == 'fwd'


class F(Level):
    def __init__(self):
        Level.__init__(self, 'Fábrica de Morteros', W, H, (3, S - 1), music='fortaleza_1', modes=['race'])
        self.extra.update(name_en='Mortar Factory', background='fortress', time='dusk')
        self.ground(2, W - 1, S)
        self.links = []

    def belt(self, c0, r0, c1, r1, d=1, speed=128, **kw):
        """Cinta de (c0, r0) a (c1, r1) (misma fila: plana; otra: escalera mecánica); d = 1 derecha / sube"""
        return self.ent('conveyor', c0, r0, corner={'col': c1, 'row': r1}, dir=d, speed=speed, **kw)

    def to_json(self):
        if self.links: self.extra['links'] = self.links
        return Level.to_json(self)


def fabrica_morteros():
    L = F()

    # ── 1 · el patio (2-21) ─────────────────────────────────────────────────────────────────────────────────────────
    L.belt(8, S - 1, 15, S - 1, 1, 128)                       # una cinta que ayuda (encima del suelo)
    L.rect(17, S - 3, 18, S - 1, STRUCT)                      # la torre del mortero (3: se salta y se sube)
    L.ent('mortar', 17, S - 4)
    L.ent('crabby_fortress', 12, S - 1)
    L.ent('star', 11, S - 4); L.ent('star', 13, S - 4)

    # ── 2 · la nave de montaje (22-55) ──────────────────────────────────────────────────────────────────────────────
    L.clear(24, S, 50, S + 1); L.spikes(24, 50, S + 1)       # el foso de pinchos (2 de hondo)
    L.belt(24, S, 50, S, -1, 150)                             # la cinta EN CONTRA, a ras de suelo, sobre el foso
    for c in (30, 38, 46): L.ent('box', c, S - 1, respawn=4)   # cajas que trae la cinta (se saltan o se empujan)
    # la pasarela de arriba: tablones, pinchos que caen del techo, un mortero al final
    L.plat(23, 52, CAT)
    L.rect(22, CAT + 1, 22, S - 1, STRUCT)                    # su pilar (se sube por los tablones de al lado)
    for r in (S - 3, S - 6): L.plat(19, 21, r)
    L.rect(23, 2, 52, 3, STRUCT)                              # el techo de la nave
    for c in (28, 33, 40, 45): L.ent('spikefall', c, 4)
    L.ent('mortar', 50, CAT - 1)
    L.ent('star', 36, CAT - 2); L.ent('gummy_fortress', 30, CAT - 1)
    L.plat(53, 55, CAT + 3)                                   # para bajar de la pasarela
    L.ent('checkpoint', 55, S - 1)

    # ── 3 · la sala de prensas (56-84) y la sala de control ─────────────────────────────────────────────────────────
    L.belt(58, S - 1, 66, S - 9, 1, 120)                      # la ESCALERA MECÁNICA: del suelo a la pasarela (sube)
    L.plat(67, 82, CAT - 2)                                   # la pasarela alta
    L.ent('mortar', 74, CAT - 3); L.ent('mortar', 81, CAT - 3)
    # la sala de control: una cabina colgada del techo sobre la pasarela alta (muros 69 y 79 hasta la fila 5: por
    # debajo se pasa), el Activador en su techo (a 3 de la pasarela, como siempre)
    L.rect(69, 2, 79, 3, STRUCT); L.rect(69, 4, 69, 5, STRUCT); L.rect(79, 4, 79, 5, STRUCT)
    L.set(74, 4, SW_ON if FWD else SW_OFF)                     # EL ACTIVADOR de la cadena principal (cabezazo)
    L.links.append({'col': 74, 'row': 4, 'to': 1}); L.links.append({'col': 74, 'row': 4, 'to': 2})   # (la cadena y su persiana)
    L.ent('extralife', 77, CAT - 3)
    # las prensas del suelo: bloques que hay que saltar, con pinchos que caen entre ellas
    for c in (62, 70, 78):
        L.rect(c, S - 2, c + 1, S - 1, STRUCT)
    for c in (66, 74): L.ent('spikefall', c, CAT - 1)
    L.ent('crabby_fortress', 74, S - 1); L.ent('hopper', 67, S - 1, patrol={'left': 64, 'right': 69})
    L.plat(82, 84, CAT + 2)                                   # bajar de la pasarela alta

    # ── 4 · la cadena principal (85-114) ────────────────────────────────────────────────────────────────────────────
    L.ent('checkpoint', 86, S - 1)
    L.clear(88, S, 113, S + 1); L.spikes(88, 113, S + 1)     # el foso, más largo
    L.belt(88, S, 113, S, 1 if FWD else -1, 240, id=1)        # LA CADENA: hacia atrás (rápida) hasta que se invierte
    # la PERSIANA del final de la cadena: la abre el mismo Activador (saltando contra la cadena se llegaba igual)
    L.rect(114, 2, 115, S - 4, STRUCT)
    if not FWD: L.ent('door', 114, S - 1, id=2, height=3, width=2)
    L.ent('gust', 101, S - 4)
    for c in (94, 106): L.ent('mortar', c, 5)                 # morteros colgados de las vigas (disparan a la cadena)
    for c in (92, 104): L.rect(c - 1, 6, c + 1, 6, STRUCT)
    L.ent('star', 100, S - 4)

    # ── 5 · el muelle de carga (115-128) ────────────────────────────────────────────────────────────────────────────
    L.rect(118, S - 2, 122, S - 1, STRUCT)                    # cajones de carga
    L.ent('gummy_fortress', 116, S - 1)
    L.ent('apple', 120, S - 3)
    L.finish(125, S - 1)
    return L


BUILDERS = [fabrica_morteros]


# ── El plano de fondo HECHO A MANO: la pared de la fábrica detrás de la nave, la sala de prensas y la de control ──
HAND_PLANE = [(23, 4, 52, S - 1), (56, 3, 84, S - 1)]


def plane(path=None):
    import json
    import retheme as R
    path = path or os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'levels', 'fabrica_morteros.json')
    lv = json.load(open(path))
    H_, W_ = len(lv['tiles']), len(lv['tiles'][0])
    bg = lv.get('bgTiles') or [[0] * W_ for _ in range(H_)]
    n = 0
    for c0, r0, c1, r1 in HAND_PLANE:
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                if not bg[r - 1][c - 1]: bg[r - 1][c - 1] = STRUCT; n += 1
    order = {}
    for k, v in lv.items():
        order[k] = v
        if k == 'tiles': order['bgTiles'] = bg
    R.save(path, order)
    print('plano a mano: +%d bloques' % n)


if __name__ == '__main__':
    import sys
    if '--plane' in sys.argv: plane()
    else: print(__doc__)
