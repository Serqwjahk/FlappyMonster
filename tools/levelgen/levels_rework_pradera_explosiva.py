"""AVISO (2026-12-16): el usuario retocó el nivel en el editor después de construirlo (más roca, sin el Botón
temporizador, la bomba andante del cráter, enemigos sin ruta fija...): el JSON manda. NO reconstruir con este módulo
sin rehacer antes sus cambios aquí (docs/design/level-rework-2026-12.md § 13).

La pradera, nivel 2: "Pradera Explosiva" (Boom Meadow) — LA PRADERA BOMBARDEADA (rework general, 2026-12-16).

Diseño aprobado por el usuario: docs/design/level-rework-2026-12.md § 11 (1-2). Sustituye al nivel del esqueleto del
lote 2 (levels_batch2.py ya no lo construye). Dos capas en todo el nivel: la SUPERFICIE (abierta, rápida: Gummies y
el Soplón) y las MADRIGUERAS debajo (cerradas, se abren con bombas o ground pound: el botín). El verbo es la bomba:
se enciende al tocarla, rompe lo agrietado, cae de la colina pateada y una enciende a la siguiente.

REGLA (aprendida en el lote 2): el camino OBLIGATORIO nunca depende de una bomba. Cada bomba abre un atajo o un botín;
siempre hay un camino por arriba.

Cómo se hace (en este orden, como la jungla; la comida la pone el propio módulo: add_apples no hace falta):
    python3 tools/levelgen/build.py --only pradera_explosiva
    python3 tools/levelgen/retheme.py --tiles pradera_explosiva
    python3 tools/levelgen/retheme.py --bg --force pradera_explosiva
    python3 tools/levelgen/retheme.py pradera_explosiva
    python3 tools/levelgen/levels_rework_pradera_explosiva.py --plane

Comprobación: `level_solve` no rompe bloques: `OPEN=1` escribe la variante RESUELTA (sin bloques rompibles) para
`level_solve EXPLORE=1` (¿se llega a todo?); la normal tiene que llegar a la meta tal cual (camino por arriba).
    OPEN=1 python3 tools/levelgen/build.py --only pradera_explosiva --out <carpeta>

Tramos (columnas; S = fila de la superficie):
  1  2-31    los cráteres: una ROCA AGRIETADA (solo las bombas la rompen) con una bomba al pie (el cartel); por encima,
             un montículo y un doble salto (estrellas). La bomba también abre el suelo de roca: la madriguera A (comida,
             estrellas), que también se alcanza por su salida
  2  32-62   la colina: bombas arriba (pateadas ruedan cuesta abajo) y el Soplón al otro lado de la cresta; al pie, a la
             derecha, un hueco con una estrella tapado con roca. Debajo, la madriguera B (se entra con ground pound: el
             cartel): el BOTÓN TEMPORIZADOR (su techo de ladrillos y la tapia se vuelven estrellas) o la bomba de dentro
             abren la tapia: la vida extra
  3  63-92   la granja bombardeada (punto de control 1 antes): por DENTRO (la puerta tapiada se abre con la bomba; los
             pisos rompibles se bajan con ground pound o se suben a cabezazos) o por el TEJADO (tablones fuera; la
             chimenea baja al desván). En el desván, tras una pared falsa, la estrella escondida (se ve por la ventana)
  4  93-124  el gran cráter (punto de control 2 antes): por el borde sobre terrones, o por el fondo; en el fondo, tres
             bombas en fila (una enciende la siguiente) junto al suelo de ROCA (solo así se abre): la cámara de la vida
             extra, que sale por un pozo junto a la meta
  5  125-139 la meta en la loma
"""
import os
from lib import *

ID_HIGH = 2 ** 17
OPEN = bool(os.environ.get('OPEN'))


def enc(i): return i % 16 + (i // 16) * ID_HIGH


STRUCT = BORDER                  # lo construido (la granja): roca compacta, que retheme no convierte en césped
FAKE = enc(20)                   # pared falsa (sin colisión)
ROCK = enc(71)                   # roca agrietada: SOLO la rompen las explosiones (ni cabezazo ni ground pound)
W, H, S = 140, 28, 19            # ancho, alto, fila de la superficie (lo que se pisa); de pie = S - 1
T0, T1 = S + 2, S + 4            # las madrigueras: filas 21-23 (3 de alto), techo y suelo de 2


class P(Level):
    def __init__(self):
        Level.__init__(self, 'Pradera Explosiva', W, H, (3, S - 1), music='pradera_2', modes=['race', 'hunt', 'hide'])
        self.extra.update(name_en='Boom Meadow', background='meadow')
        self.ground(2, W - 1, S)

    def brk(self, c0, r0, c1, r1):
        """Bloques rompibles (en la variante OPEN, ya rotos)"""
        self.rect(c0, r0, c1, r1, EMPTY if OPEN else BREAK)

    def rock(self, c0, r0, c1, r1):
        """Roca agrietada: solo una bomba la abre (en la variante OPEN, ya rota)"""
        self.rect(c0, r0, c1, r1, EMPTY if OPEN else ROCK)

    def walk(self, typ, c0, c1, r=S - 1, **props):
        return self.ent(typ, (c0 + c1) // 2, r, patrol={'left': c0, 'right': c1}, **props)

    def bomb(self, c, r, respawn=6):
        return self.ent('bombobject', c, r, respawn=respawn)

    def burrow(self, c0, c1):
        self.clear(c0, T0, c1, T1)

    def hole(self, c0, c1, plank_c0=None, plank_c1=None):
        """Agujero de la superficie a la madriguera, con un tablón dentro para volver a subir"""
        self.clear(c0, S, c1, S + 1)
        if plank_c0: self.plat(plank_c0, plank_c1, T0)


def pradera_explosiva():
    L = P()

    # ── 1 · los cráteres (2-31) ─────────────────────────────────────────────────────────────────────────────────────
    L.walk('gummy', 6, 9)
    L.clear(11, S, 13, S)                                     # un cráter pequeño (1 de hondo)
    L.ent('hint', 15, S - 1, text='tut.bomb')
    L.set(17, S - 1, SOLID)                                   # tocón
    L.rect(19, S - 2, 20, S - 1)                              # montículo (2 de alto): desde él, doble salto sobre la roca
    L.rock(23, S - 4, 24, S - 1)                              # la ROCA agrietada (4 de alto): solo la bomba
    L.bomb(22, S - 1)                                         # al pie de la roca
    L.ent('star', 22, S - 6); L.ent('star', 24, S - 6)        # sobre la roca: premio del doble salto
    L.rock(22, S, 24, S + 1)                                  # el suelo bajo la roca: también roca (la bomba lo abre)
    # madriguera A (21-35): comida, dos estrellas, un cangrejo; sale por el agujero 34-35
    L.burrow(21, 36)
    L.walk('crabby_river', 26, 31, T1)
    L.ent('star', 28, T1); L.ent('star', 30, T1); L.ent('apple', 32, T1)
    L.hole(34, 35, 33, 36)

    # ── 2 · la colina (32-62) ───────────────────────────────────────────────────────────────────────────────────────
    L.ent('hint', 37, S - 1, text='tut.pound')
    L.brk(39, S, 40, S + 1)                                   # la entrada de la madriguera B (ground pound)
    L.rect(42, S - 2, 44, S - 1); L.rect(45, S - 4, 47, S - 1); L.rect(48, S - 6, 53, S - 1)    # la colina
    L.rect(54, S - 4, 56, S - 1); L.rect(57, S - 2, 59, S - 1)
    L.bomb(48, S - 7); L.bomb(53, S - 7)                      # en los bordes de la cima: pateadas, ruedan cuesta abajo
    L.ent('star', 50, S - 9)
    L.ent('gust', 56, S - 8)                                  # al otro lado de la cresta
    # al pie de la colina, a la derecha: un hueco tapado con roca (las bombas pateadas desde la cima caen cerca)
    L.clear(57, S - 2, 58, S - 1); L.rock(59, S - 2, 59, S - 1)
    L.ent('star', 57, S - 1)
    # madriguera B (37-62)
    L.burrow(37, 62)
    L.plat(37, 38, T0)                                        # (para volver a subir por la entrada)
    L.walk('crabby_river', 40, 45, T1)
    L.ent('timerswitch', 43, T1, time=10)                     # el BOTÓN: techo de ladrillos y tapia → estrellas 10 s
    L.brk(45, S + 1, 50, S + 1)                               # techo de ladrillos
    L.bomb(50, T1)                                            # o la bomba, junto a la tapia
    L.brk(52, T0, 52, T1)                                     # la tapia
    L.ent('extralife', 56, T1)
    L.ent('apple', 58, T1)
    L.hole(60, 61, 59, 62)                                    # salida, junto al pie de la colina

    # ── 3 · la granja bombardeada (63-92) ───────────────────────────────────────────────────────────────────────────
    L.ent('checkpoint', 64, S - 1)
    L.walk('gummy', 89, 93)                                   # (a la salida de la granja)
    # los tablones de fuera, hasta el alero (de 2 en 2)
    L.plat(62, 64, S - 2); L.plat(65, 66, S - 4); L.plat(62, 64, S - 6); L.plat(65, 66, S - 8); L.plat(62, 64, S - 10)
    # el edificio: muros 68 y 88, tejado (alero fila 7, caballete 6), dos pisos rompibles
    L.rect(68, 6 + 2, 68, S - 1, STRUCT); L.rect(88, 6 + 2, 88, S - 1, STRUCT)
    L.rect(67, 7, 89, 7, STRUCT); L.rect(72, 6, 84, 6, STRUCT)
    L.clear(75, 6, 76, 7)                                     # la chimenea (rota): baja al desván
    L.brk(69, 11, 87, 11)                                     # suelo del desván
    L.brk(69, 15, 87, 15)                                     # suelo del primer piso
    L.brk(68, 17, 68, 18)                                     # la puerta tapiada (la bomba de fuera la abre)
    L.bomb(66, S - 1)
    L.clear(88, 17, 88, 18)                                   # la puerta de atrás, abierta
    L.clear(88, 9, 88, 9)                                     # la ventana del desván (se ve la estrella)
    # desván (filas 8-10): una bomba; tras la pared falsa, la estrella escondida
    L.bomb(71, 10)
    L.rect(84, 8, 84, 10, FAKE)
    L.ent('star', 86, 10)
    # primer piso (12-14): estrellas y un Gummy
    L.ent('star', 71, 14); L.ent('star', 73, 14)
    L.walk('gummy', 77, 86, 14)
    # planta baja (16-18): un cangrejo; un tablón para subir a cabezazos al primer piso
    L.walk('crabby_river', 71, 77, 18); L.ent('apple', 86, 18)
    L.plat(80, 82, 17)
    L.walk('gummy', 78, 84, 5, helmet=True)                   # en el caballete (con casco: solo un ground pound)

    # ── 4 · el gran cráter (93-124) ─────────────────────────────────────────────────────────────────────────────────
    L.ent('checkpoint', 92, S - 1)
    L.clear(96, S, 97, S + 1)                                 # escalón izquierdo (de pie en la fila S + 1)
    L.clear(98, S, 116, S + 3)                                # el cuenco: 4 de hondo
    L.clear(117, S, 118, S + 1)                               # escalón derecho
    for c in (99, 104, 109, 114):                             # terrones del borde (2 de ancho, 3 de hueco)
        L.rect(c, S - 2, c + 1, S - 2)
    L.ent('star', 110, S - 6)                                 # sobre los terrones
    L.bomb(101, S + 3, 8); L.bomb(104, S + 3, 8); L.bomb(107, S + 3, 8)     # en fila: una enciende la siguiente
    L.rock(108, S + 4, 110, S + 4)                            # el suelo de roca del fondo: solo la fila de bombas
    L.walk('hopper', 112, 116, S + 3)
    # la cámara de abajo (filas 24-26) y su túnel hasta el pozo junto a la meta
    L.clear(105, S + 5, 131, S + 7)
    L.ent('extralife', 113, S + 7); L.ent('apple', 108, S + 7)
    L.walk('crabby_river', 117, 124, S + 7)
    L.clear(128, S, 131, S + 4)                               # el pozo
    L.plat(128, 131, S + 5); L.plat(128, 131, S + 2)          # tablones para subir (de 3 en 3)

    # ── 5 · la meta (125-139) ───────────────────────────────────────────────────────────────────────────────────────
    L.walk('gummy', 120, 126)
    L.rect(133, S - 1, 138, S - 1)                            # la loma
    L.finish(135, S - 2)
    return L


BUILDERS = [pradera_explosiva]


# ── El plano de fondo HECHO A MANO (después de `retheme.py --bg` y `retheme.py`):
#   · la pared de atrás de la granja (se lee como un edificio, no como pisos flotando);
#   · TIERRA detrás de las madrigueras, la cámara del cráter y su pozo (sin ella se veía el cielo bajo tierra), su suelo
#     de tierra (retheme le pone césped por tener aire encima) y fuera de ellas lo que no crece bajo tierra;
#   · nada del plano generado ENCIMA del tejado de la granja (ponía una loma sobre la cumbrera).
#     python3 tools/levelgen/levels_rework_pradera_explosiva.py --plane
HAND_PLANE = [(69, 8, 87, 18), (73, 6, 83, 6)]
DIRT, GRASS = enc(16), enc(17)          # (codificados: el id 16 sin codificar sería la marca de agua)
UNDER = [(21, 21, 36, 23), (22, 19, 24, 20), (34, 19, 35, 20), (37, 21, 62, 23), (39, 19, 40, 20), (60, 19, 61, 20),
         (105, 24, 131, 26), (108, 23, 110, 23), (128, 19, 131, 23)]
ROOF_SKY = (66, 2, 90, 6)
UNDERGROUND_OK = {'red_mushroom', 'mossy_rock', 'stalactite', 'stalagmite', 'brown_mushroom'}


def plane(path=None):
    import json
    import retheme as R
    path = path or os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'levels', 'pradera_explosiva.json')
    lv = json.load(open(path))
    H_, W_ = len(lv['tiles']), len(lv['tiles'][0])
    bg = lv.get('bgTiles') or [[0] * W_ for _ in range(H_)]
    inside = lambda c, r, rc: rc[0] <= c <= rc[2] and rc[1] <= r <= rc[3]
    n = 0
    for c0, r0, c1, r1 in HAND_PLANE:
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                if not bg[r - 1][c - 1]:
                    bg[r - 1][c - 1] = STRUCT; n += 1
    c0, r0, c1, r1 = ROOF_SKY
    for r in range(r0, r1 + 1):
        for c in range(c0, c1 + 1):
            if bg[r - 1][c - 1] and not inside(c, r, (73, 6, 83, 6)): bg[r - 1][c - 1] = 0
    for c0, r0, c1, r1 in UNDER:
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                bg[r - 1][c - 1] = DIRT; n += 1
            # (el suelo de la madriguera: tierra, no césped)
            for c in range(c0, c1 + 1):
                if r == r1 and lv['tiles'][r][c - 1] == GRASS: lv['tiles'][r][c - 1] = DIRT
    keep = []
    for f in lv.get('foliage', []):
        c, r = f['col'], f['row']
        plane_bg = f.get('plane') == 'bg' or (f.get('props') or {}).get('plane') == 'bg'
        if any(inside(c, r, rc) for rc in UNDER) and (plane_bg or f['type'] not in UNDERGROUND_OK): continue
        if plane_bg and inside(c, r, ROOF_SKY): continue
        keep.append(f)
    lv['foliage'] = keep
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
