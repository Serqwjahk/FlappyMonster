"""Las montañas, nivel 1: "Cumbres de Escarcha" (Frost Peaks) — LA TRAVESÍA DE LA CRESTA (rework general, 2026-12-16).

Diseño: docs/design/level-rework-2026-12.md § World 5 (5-1), con las reglas del usuario (§ 13-15: explorar, nada lineal ni
solo vertical, enemigos libres, el monstruo NO nada — toda el agua tiene salida —, carteles sencillos). Una travesía en
horizontal por la cresta, subiendo y bajando cumbres:
  1. el campamento al pie y la PRIMERA CUMBRE, con Bolas de Nieve que bajan rodando hacia ti;
  2. la CORNISA de hielo fino sobre la garganta (el camino corto: se rompe bajo los pies) y, abajo, la CUEVA DE HIELO
     que pasa bajo el lago (el camino largo: un montón de nieve con la vida extra, y sube por un pozo a la segunda);
  3. el IBÓN HELADO entre dos cumbres: hielo fino sobre agua helada (poco hondo: se sale saltando) con un islote;
  4. la SEGUNDA CUMBRE, de hielo, con un Pingüino que se tira cuesta abajo;
  5. el PASO DE LA VENTISCA: viento de lado, con dos ABRIGOS de roca (cada uno resguarda de un lado) y una GRIETA que
     baja a la GRUTA de debajo de la tercera cumbre;
  6. la TERCERA CUMBRE con un ALUD que cae de su saliente, y en lo alto EL REFUGIO con la meta: su puerta está
     CERRADA CON LLAVE. La llave está enterrada en un MONTÓN DE NIEVE PRENSADA (la nieve prensada esconde cosas, como la
     arena sospechosa) en la gruta: hay que volver a bajar por la grieta, encontrarla y subirla por el pozo de la gruta
     hasta la cima. Otros montones tienen una estrella o nada. Un cartel junto a la puerta lo dice.

    python3 tools/levelgen/build.py --only cumbres_escarcha
    python3 tools/levelgen/retheme.py --tiles cumbres_escarcha
    python3 tools/levelgen/retheme.py --bg --force cumbres_escarcha
    python3 tools/levelgen/retheme.py --dense=2 cumbres_escarcha
    python3 tools/levelgen/levels_rework_cumbres_escarcha.py --plane
Comprobación: run.sh level_solve DOORS=all (la puerta abierta) llega a la meta; sin abrirla, no. watertraps: el ibón.
"""
from lib import *

ID_HIGH = 2 ** 17


def enc(i): return i % 16 + (i // 16) * ID_HIGH


ICE, THIN, PACKED, LEDGE = enc(30), enc(31), enc(37), enc(58)
STRUCT = BORDER
W, H = 150, 32
FLOOR = 29                      # el suelo de las cuevas (fila que se pisa)


class P(Level):
    def __init__(self):
        Level.__init__(self, 'Cumbres de Escarcha', W, H, (4, 25), music='montana_1', modes=['race', 'hunt', 'hide'])
        self.extra.update(name_en='Frost Peaks', background='snow', snow=True, spikeSkin='ice', coldWater=4)

    def surf(self, c0, c1, top, v=SOLID):
        """La cresta: de `top` hasta abajo"""
        self.rect(c0, top, c1, H - 1, v)

    def ledges(self, c0, c1, r_low, r_high, step=2):
        """Repisas de hielo traspasables cada `step` filas para subir por un pozo"""
        r = r_low
        while r >= r_high:
            self.plat(c0, c1, r, LEDGE)
            r -= step

    def drift(self, c0, c1, r, hide=None, **props):
        """Un MONTÓN de nieve prensada (una fila) y lo que esconde en su casilla del medio"""
        self.rect(c0, r, c1, r, PACKED)
        if hide: self.ent(hide, (c0 + c1) // 2, r, **props)


def cumbres_escarcha():
    L = P()
    F = FLOOR                                                 # (la fila que se pisa en las cuevas: suelo en F + 1)
    # ── LA CRESTA (de izquierda a derecha; luego se excavan las cuevas) ─────────────────────────────────────────────
    L.surf(2, 14, 26); L.surf(15, 17, 24); L.surf(18, 20, 22); L.surf(21, 23, 20); L.surf(24, 26, 18)
    L.surf(27, 33, 16)                                        # 1 · la primera cumbre
    L.surf(34, 45, F + 1)                                     # 2 · la garganta (bajo la cornisa)
    L.surf(46, 47, 18); L.surf(48, 60, 21); L.surf(61, 62, 18)   # 3 · el ibón (su lecho en la 21)
    L.surf(63, 66, 16); L.surf(67, 67, 14)
    L.surf(68, 76, 12); L.rect(68, 12, 76, 13, ICE)           # 4 · la segunda cumbre, de hielo
    L.surf(77, 78, 14); L.surf(79, 80, 17)
    L.surf(81, 102, 20)                                       # 5 · el paso de la ventisca
    L.surf(103, 106, 18); L.surf(107, 108, 16); L.surf(109, 111, 14)
    L.surf(112, 149, 12)                                      # 6 · la tercera cumbre y la cima
    # ── LAS CUEVAS ──────────────────────────────────────────────────────────────────────────────────────────────────
    L.clear(34, 25, 64, F)                                    # la CUEVA DE HIELO (filas 25-29), bajo el ibón
    L.rect(47, 25, 47, 26)                                    # (una estalactita)
    L.clear(65, 17, 66, F); L.ledges(65, 66, F - 1, 17)          # su pozo hasta la segunda cumbre
    L.plat(65, 66, 16, LEDGE)                                 # (arriba, a ras del suelo)
    L.clear(101, 20, 102, 23)                                 # LA GRIETA del paso
    L.clear(101, 24, 131, F)                                  # la GRUTA (filas 24-29), bajo la tercera cumbre
    L.rect(110, 24, 112, 26)                                  # (una roca en el techo)
    L.clear(128, 13, 129, 23); L.ledges(128, 129, F - 1, 14)     # su pozo hasta la cima
    L.plat(128, 129, 12, LEDGE)
    # ── 1 · el campamento y la primera cumbre ───────────────────────────────────────────────────────────────────────
    L.ent('gummy_ice', 11, 25); L.ent('hopper', 8, 25)
    L.ent('snowball', 30, 15); L.ent('snowball', 25, 17)      # (ruedan cuesta abajo hacia quien sube)
    L.ent('star', 19, 18)
    # ── 2 · la cornisa de hielo fino; en la cueva, la vida extra en un montón de nieve ──────────────────────────────
    L.plat(34, 45, 16, THIN)
    L.drift(40, 41, F, hide='star')
    L.drift(55, 57, F, hide='extralife')
    L.ent('gummy_ice', 37, F); L.ent('crabby_ice', 52, F); L.ent('star', 61, 27)
    # ── 3 · el ibón: hielo fino sobre agua helada POCO HONDA (2 filas: se sale saltando) y un islote ────────────────
    L.water(48, 19, 60, 20)
    L.plat(48, 60, 18, THIN)
    L.rect(53, 17, 55, 20, ICE)
    L.drift(54, 54, 16, hide='star')
    L.ent('gust', 54, 12)
    L.ent('checkpoint', 62, 17)
    # ── 4 · la segunda cumbre ───────────────────────────────────────────────────────────────────────────────────────
    L.ent('penguin', 73, 11); L.ent('snowball', 70, 11); L.ent('star', 72, 8)
    # ── 5 · el paso: viento de lado y dos ABRIGOS de roca (cada uno resguarda de un lado) ───────────────────────────
    L.rect(85, 14, 89, 15); L.rect(89, 16, 89, 19)            # (resguarda del viento que viene de la derecha)
    L.rect(96, 14, 100, 15); L.rect(96, 16, 96, 19)           # (resguarda del que viene de la izquierda)
    L.rect(92, 18, 93, 19, ICE)
    L.ent('blizzard', 81, 2, corner={'col': 104, 'row': 19}, dir_up=False, dir_down=False, firstDelay=2, gapMin=3,
          gapMax=6, power=0.8, warn=1.2)
    L.ent('gust', 94, 11); L.ent('crabby_ice', 95, 19); L.ent('hopper', 84, 19)
    L.ent('star', 87, 18); L.ent('apple', 98, 18)
    # la gruta: tres montones — una estrella, LA LLAVE y nada —
    L.drift(107, 109, F, hide='star')
    L.drift(118, 120, F, hide='key')
    L.drift(123, 124, F)
    L.ent('gummy_ice', 114, F); L.ent('crabby_ice', 126, F)
    # ── 6 · la tercera cumbre: el alud, la cima y EL REFUGIO (puerta con llave, la meta dentro) ─────────────────────
    L.ent('checkpoint', 105, 17)
    L.rect(114, 5, 120, 6)                                    # el saliente del que cae el ALUD
    L.ent('avalanche', 115, 7, width=3, length=5, period=6, pour=2, delay=1, damage=True)
    L.ent('snowball', 122, 11)
    L.drift(124, 125, 11, hide='star')
    L.rect(135, 6, 148, 6, STRUCT)                            # el tejado
    L.rect(135, 7, 135, 8, STRUCT); L.rect(148, 7, 148, 11, STRUCT)
    L.ent('door', 135, 11, source='key')
    L.ent('hint', 132, 11, text='tut.snowkey')
    L.finish(143, 11)
    L.ent('gummy_ice', 139, 11)
    return L


BUILDERS = [cumbres_escarcha]


# ── El plano de fondo HECHO A MANO: roca detrás de las cuevas y los pozos (sin ella se veía el cielo bajo tierra) ──
UNDER = [(34, 25, 64, FLOOR), (65, 17, 66, FLOOR), (101, 24, 131, FLOOR), (101, 20, 102, 23), (128, 13, 129, 23)]


def plane(path=None):
    import json, os
    import retheme as R
    path = path or os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'levels', 'cumbres_escarcha.json')
    lv = json.load(open(path))
    H_, W_ = len(lv['tiles']), len(lv['tiles'][0])
    bg = lv.get('bgTiles') or [[0] * W_ for _ in range(H_)]
    for c0, r0, c1, r1 in UNDER:
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1): bg[r - 1][c - 1] = enc(51)
    lv['foliage'] = [f for f in lv.get('foliage', []) if not (any(c0 <= f['col'] <= c1 and r0 <= f['row'] <= r1 for c0, r0, c1, r1 in UNDER)
                                                               and (f.get('plane') == 'bg' or (f.get('props') or {}).get('plane') == 'bg'))]
    order = {}
    for k, v in lv.items():
        order[k] = v
        if k == 'tiles': order['bgTiles'] = bg
    R.save(path, order)
    print('plano a mano: roca detrás de las cuevas')


if __name__ == '__main__':
    import sys
    if '--plane' in sys.argv: plane()
    else: print(__doc__)
