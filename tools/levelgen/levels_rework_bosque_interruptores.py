"""La pradera, nivel 3: "Bosque de los Interruptores" (Switch Woods) — EL BOSQUE QUE CAMBIA CON EL INTERRUPTOR (rework
general, 2026-12-16).

Diseño aprobado por el usuario: docs/design/level-rework-2026-12.md § 11 (1-3). Sustituye al nivel del esqueleto del
lote 2. Un bosque en TRES PISOS: el SUELO (raíces, cangrejos, espinas), los TRONCOS (la pasarela de ramas, Gummies) y
las COPAS (hojas a las que se sube con trampolines, Soplones). Los bloques ON/OFF hacen que un piso u otro sea el
camino. Cada Bloque ON/OFF sigue a SU Activador (el enlazado aquí, `blockLinks`): no hay un estado común. Por eso cada
Activador está DENTRO de la pasarela de los troncos con un montículo debajo en el suelo: se golpea con la cabeza desde
el suelo o con un ground pound desde la pasarela, y desde cualquier lado de lo que abre o cierra (nunca te deja
encerrado).

Cómo se hace (en este orden):
    python3 tools/levelgen/build.py --only bosque_interruptores
    python3 tools/levelgen/retheme.py --tiles bosque_interruptores
    python3 tools/levelgen/retheme.py --bg --force bosque_interruptores
    python3 tools/levelgen/retheme.py bosque_interruptores
    python3 tools/levelgen/levels_rework_bosque_interruptores.py --plane

Comprobación: `level_solve` no golpea Activadores. SWON=<nombres> escribe la variante con esos Activadores ya en ON
(A1..A4, K1..K3; `all` = todos): el camino del SUELO tiene que llegar con A1 y los tres sellos en ON, y el de los
TRONCOS con todos en ON:
    SWON=A1,K1,K2,K3 python3 tools/levelgen/build.py --only bosque_interruptores --out <carpeta>
    SWON=all python3 tools/levelgen/build.py --only bosque_interruptores --out <carpeta>

Tramos (columnas; suelo en la fila S, pasarela de los troncos en TR, copas en CA):
  1  2-23    el claro: el Activador A1 (el cartel), una puerta de troncos (Bloques OFF) que se abre y una escalera
             (Bloques ON) que aparece hacia la pasarela
  2  24-57   la arboleda: los tres pisos a la vez. Suelo: espinas y cangrejos; con A2 en ON, una pared de troncos lo
             cierra. Troncos: dos huecos de 7 que solo cruzan los puentes ON de A2 (A2 en medio, estrella encima).
             Copas: dos trampolines suben (suelo → troncos → copas), Soplones y la vida extra
  3  58-77   el árbol hueco (punto de control 1 antes): se entra por la raíz, por la pasarela o por las copas, y se sale
             por tres agujeros; dentro, A3 en el piso de en medio: con A3 en ON aparecen los escalones al piso alto
             (salida a las copas). Comida dentro; en la copa, tras una corteza falsa, una estrella
  4  78-111  la espesura: espinas en el suelo con tocones (de tocón en tocón); arriba, el puente de troncos se cruza en dos
             mitades: la primera de Bloques OFF hasta el tocón de A4, ground pound → ON: la primera se va y aparece la
             segunda (Bloques ON). La jaula de Bloques OFF del suelo (estrella) solo se abre en ON. Copas con Soplones
  5  112-131 la puerta del bosque (punto de control 2 antes): un arco de troncos cerrado por TRES SELLOS — tres columnas
             de Bloques OFF, cada una de un Activador escondido fuera del camino: K1 en la rama de hojas del fondo de las
             copas de la arboleda, K2 en el piso alto del árbol hueco (hace falta A3 en ON para subir), K3 en el tocón
             de en medio de las espinas de la espesura —. Ir hacia delante pulsando lo justo ya no basta: hay que
             explorar los tres pisos (el usuario, 2026-12-16). El cartel lo dice (tut.seals)
"""
import os
from lib import *

ID_HIGH = 2 ** 17


def enc(i): return i % 16 + (i // 16) * ID_HIGH


SW_ON, SW_OFF = 13, 14
ONB, ONB_X, OFFB, OFFB_X = enc(18), enc(19), enc(27), enc(28)
STRUCT = BORDER
BARK, FOLIAGE, LEAFP = enc(72), enc(73), enc(74)     # el paquete del bosque (src/world/tiles/types/forest_pack.lua)
FAKE = enc(20)                  # pared falsa (sin colisión), con aspecto de corteza (fakeLooks): la de la copa del árbol
W, H = 132, 26
S, TR, CA = 22, 16, 10          # suelo (lo que se pisa), pasarela de los troncos, copas

_sw = os.environ.get('SWON', '')
SWON = set(_sw.split(',')) if _sw else set()


class B(Level):
    def __init__(self):
        Level.__init__(self, 'Bosque de los Interruptores', W, H, (3, S - 1), music='pradera_1',
                       modes=['race', 'hunt', 'hide'])
        self.extra.update(name_en='Switch Woods', background='forest', time='dusk')
        self.ground(2, W - 1, S)
        self.blinks = []
        self.acts = {}
        self.fake_looks = []

    def walk(self, typ, c0, c1, r=S - 1, **props):
        """Un enemigo en (c0 + c1) / 2. Los de suelo (Gummy, Crabby) andan LIBRES, sin ruta fija (el usuario lo dejó así
        en Pradera Explosiva); el Saltarín conserva su tramo"""
        if typ == 'hopper': return self.ent(typ, (c0 + c1) // 2, r, patrol={'left': c0, 'right': c1}, **props)
        return self.ent(typ, (c0 + c1) // 2, r, **props)

    def on_now(self, name):
        return 'all' in SWON or name in SWON

    def act(self, name, c, r, mound=True):
        """Activador `name` en (c, r) — dentro de la pasarela —, con un montículo de 2 debajo, en el suelo, para darle
        con la cabeza (de pie a 3 de él, como siempre)"""
        self.set(c, r, SW_ON if self.on_now(name) else SW_OFF)
        if mound: self.rect(c - 1, S - 2, c + 1, S - 1)
        self.acts[name] = (c, r)
        return name

    def blocks(self, kind, c0, r0, c1, r1, name):
        """Bloques ON (kind 'on': sólidos con su Activador en ON) u OFF ('off': sólidos en OFF), enlazados a `name`"""
        on = self.on_now(name)
        if kind == 'on': v = ONB if on else ONB_X
        else: v = OFFB_X if on else OFFB
        src = self.acts[name]
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                self.set(c, r, v)
                self.blinks.append({'col': c, 'row': r, 'from': list(src)})

    def to_json(self):
        self.extra['blockLinks'] = self.blinks
        if self.fake_looks: self.extra['fakeLooks'] = self.fake_looks
        return Level.to_json(self)


def bosque_interruptores():
    L = B()

    # ── 1 · el claro (2-23) ─────────────────────────────────────────────────────────────────────────────────────────
    L.walk('gummy', 5, 9)
    L.ent('hint', 8, S - 1, text='tut.bump')
    L.act('A1', 12, S - 4)                                    # (bajo, sin pasarela: solo el montículo)
    L.rect(16, 5, 17, S - 7, BARK)                            # un tronco enorme con un hueco abajo...
    L.blocks('off', 16, S - 6, 17, S - 1, 'A1')               # ...cerrado con troncos (Bloques OFF): se abre con A1 en ON
    L.blocks('on', 19, S - 2, 20, S - 2, 'A1')                # y aparece la escalera hacia la pasarela
    L.blocks('on', 21, S - 4, 22, S - 4, 'A1')

    # ── 2 · la arboleda (24-57) ─────────────────────────────────────────────────────────────────────────────────────
    # pasarela de los troncos: 23-29 · hueco 30-36 (puente ON de A2) · 37-43 con A2 · hueco 44-50 (puente ON) · 51-57
    L.plat(23, 29, TR); L.plat(37, 39, TR); L.plat(41, 43, TR); L.plat(51, 59, TR)   # (hasta el agujero del árbol)
    L.act('A2', 40, TR)
    L.blocks('on', 30, TR, 36, TR, 'A2'); L.blocks('on', 44, TR, 50, TR, 'A2')
    L.ent('star', 40, TR - 3)
    L.walk('gummy', 51, 56, TR - 1)
    # el suelo: espinas (de 3) y cangrejos; la pared de troncos (Bloques ON de A2) cierra el suelo en ON
    L.spikes(31, 33, S - 1); L.spikes(45, 47, S - 1)
    L.walk('crabby_river', 24, 29); L.walk('crabby_river', 52, 57)
    L.blocks('on', 49, S - 4, 49, S - 1, 'A2')
    L.ent('trampoline', 26, S - 1)                            # suelo → pasarela
    L.ent('trampoline', 43, S - 1)                            # (otra junto al montículo de A2)
    L.ent('trampoline', 28, TR - 1)                           # pasarela → copas
    # las copas: hojas con huecos de 3, Soplones, la vida extra
    for c0, c1 in ((25, 30), (34, 38), (42, 46), (50, 56)):
        L.plat(c0, c1, CA, LEAFP)
    L.ent('gust', 40, CA - 2); L.ent('star', 36, CA - 1); L.ent('star', 44, CA - 1)
    L.act('K1', 53, CA, mound=False)                          # SELLO 1: en la rama de hojas del fondo (ground pound)
    L.ent('extralife', 55, CA - 1)
    L.walk('hopper', 50, 56, CA - 1)

    # ── 3 · el árbol hueco (58-77) ──────────────────────────────────────────────────────────────────────────────────
    L.ent('checkpoint', 57, S - 1)
    T0, T1 = 60, 76                                           # muros del tronco
    L.rect(T0, 4, T0, S - 1, BARK); L.rect(T1, 4, T1, S - 1, BARK); L.rect(T0, 3, T1, 3, BARK)
    for c in (T0, T1):                                        # los agujeros: raíz, pasarela, copa (3 de alto)
        L.clear(c, S - 3, c, S - 1); L.clear(c, TR - 3, c, TR - 1); L.clear(c, CA - 3, c, CA - 1)
    L.plat(T0 + 1, T1 - 1, TR); L.plat(T0 + 1, T1 - 1, CA)    # el piso de en medio y el alto (traspasables)
    L.plat(61, 63, S - 3)                                     # un tablón para subir del suelo al piso de en medio
    L.act('A3', 66, TR)                                       # en el piso de en medio, el montículo dentro
    L.blocks('on', 71, TR - 3, 73, TR - 3, 'A3')              # los escalones al piso alto (ON)
    L.blocks('on', 67, TR - 5, 69, TR - 5, 'A3')
    L.ent('apple', 72, S - 1)
    L.act('K2', 63, CA, mound=False)                          # SELLO 2: en el piso alto (solo con A3 en ON se sube)
    L.walk('gummy', 69, 74, TR - 1)
    # la copa del árbol: encima del piso alto; por la corteza falsa del lado derecho, una repisa con la estrella
    L.set(T1, CA - 4, FAKE); L.set(T1, CA - 5, FAKE); L.fake_looks.append({'col': T1, 'row': CA - 5, 'look': 'bark'})
    L.plat(T1 + 1, T1 + 3, CA - 3, LEAFP)
    L.ent('star', T1 + 2, CA - 4)

    # ── 4 · la espesura (78-111) ────────────────────────────────────────────────────────────────────────────────────
    L.walk('crabby_river', 78, 83)
    L.spikes(84, 104, S - 1)                                  # espinas
    for c in (88, 93, 98, 103):                               # tocones (de 4 en 4... salvo el de A4)
        L.rect(c, S - 2, c, S - 1)
    L.act('K3', 98, S - 2, mound=False)                       # SELLO 3: el tocón de en medio de las espinas
    L.walk('hopper', 97, 99, S - 3)
    # el puente de troncos: pasarela 77-83 · 84-91 Bloques OFF · A4 (92) · 93 tablón · 94-101 Bloques ON · 102-111
    L.plat(77, 83, TR)
    L.act('A4', 92, TR, mound=False)
    L.rect(91, S - 2, 93, S - 1)                              # (su montículo: un tocón ancho entre las espinas)
    L.plat(93, 93, TR)
    L.blocks('off', 84, TR, 91, TR, 'A4')
    L.blocks('on', 94, TR, 101, TR, 'A4')
    L.plat(102, 111, TR)
    # la jaula de Bloques OFF del suelo, con su estrella: solo se abre con A4 en ON
    # (baja: 3 de alto, se salta por encima: no corta el camino del suelo)
    L.blocks('off', 106, S - 3, 108, S - 3, 'A4'); L.blocks('off', 106, S - 2, 106, S - 1, 'A4')
    L.blocks('off', 108, S - 2, 108, S - 1, 'A4')
    L.ent('star', 107, S - 1)
    # las copas: hojas con Soplones sobre las espinas (largo y con riesgo)
    for c0, c1 in ((77, 82), (86, 89), (93, 96), (100, 103), (107, 111)):
        L.plat(c0, c1, CA, LEAFP)
    L.ent('gust', 91, CA - 2); L.ent('gust', 105, CA - 2)

    # ── 5 · la puerta del bosque (112-131) ──────────────────────────────────────────────────────────────────────────
    L.ent('checkpoint', 112, S - 1)
    L.ent('apple', 104, TR - 1)
    L.ent('hint', 115, S - 1, text='tut.seals')
    G0, G1 = 119, 121                                         # el arco: troncos de 119 a 121, de la fila 8 al suelo
    L.rect(G0, 8, G1, S - 1, BARK)
    L.clear(G0, S - 3, G1, S - 1)
    # LOS TRES SELLOS: una columna de troncos (Bloques OFF) por cada Activador escondido; abiertos los tres, se pasa
    L.blocks('off', G0, S - 3, G0, S - 1, 'K1')
    L.blocks('off', G0 + 1, S - 3, G0 + 1, S - 1, 'K2')
    L.blocks('off', G1, S - 3, G1, S - 1, 'K3')
    L.walk('gummy', 123, 127)
    L.finish(128, S - 1)
    return L


BUILDERS = [bosque_interruptores]


# ── El plano de fondo HECHO A MANO (después de retheme, que aquí no encuentra sitio para sus árboles: los pisos ocupan
# todo el alto): el BOSQUE de detrás — troncos de corteza del suelo a las copas y copas de follaje alrededor de las
# plataformas de hojas —, el interior del árbol hueco y del arco (corteza: se leen como troncos por dentro). Solo
# casillas vacías del plano.
#     python3 tools/levelgen/levels_rework_bosque_interruptores.py --plane
TRUNKS = [21, 33, 47, 55, 85, 97, 109]                          # (columna izquierda de cada tronco de 2)
CROWN_TOP = 4


def crowns():
    """Casillas de copa: alrededor de lo alto de cada tronco, con los bordes recortados (no un rectángulo)"""
    out = set()
    for i, c in enumerate(TRUNKS):
        w = 6 + (i % 3)
        for r in range(CROWN_TOP, CA + 2):
            k = 0 if CROWN_TOP < r < CA + 1 else 2                  # (la fila de arriba y la de abajo, más cortas)
            k += (i + r) % 2                                        # (borde irregular)
            for x in range(c - w + k, c + 1 + w - k + 1):
                out.add((x, r))
    return out


def plane(path=None):
    import json
    import retheme as R
    path = path or os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'levels', 'bosque_interruptores.json')
    lv = json.load(open(path))
    H_, W_ = len(lv['tiles']), len(lv['tiles'][0])
    bg = lv.get('bgTiles') or [[0] * W_ for _ in range(H_)]
    n = 0

    def put(c, r, v):
        nonlocal n
        if 2 <= c <= W_ - 1 and 2 <= r <= H_ - 1 and not bg[r - 1][c - 1]:
            bg[r - 1][c - 1] = v; n += 1
    for c0, r0, c1, r1 in [(61, 4, 75, 21), (119, 8, 121, 21)]:       # dentro del árbol hueco y del arco
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1): put(c, r, BARK)
    for c in TRUNKS:                                                # troncos: antes que las copas (delante de ellas)
        for r in range(CA, S):
            put(c, r, BARK); put(c + 1, r, BARK)
    for (c, r) in sorted(crowns()):
        if not (58 <= c <= 78):                                     # (el árbol hueco ya tiene su copa)
            put(c, r, FOLIAGE)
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
