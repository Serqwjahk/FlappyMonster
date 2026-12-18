"""La Costa Helada, nivel 1: "Fábrica Criogénica" (Cryo Works) — LA FÁBRICA QUE CONGELA EL MAR (rework general, 2026-12-18).

Diseño: docs/design/level-rework-2026-12.md § 16 (6-1), con las reglas del usuario (§ 13-15: explorar, nada lineal,
enemigos libres, el monstruo NO nada — toda el agua tiene salida desde el fondo —, carteles sencillos). La planta del
Monstruo Malvado en la orilla: tres alturas (la planta baja, el primer piso y el tejado) y el muelle.
  1 2-28    LA TOMA DE AGUA: el canal de agua helada cruza la planta baja. Un Congelador en la orilla dispara por encima
            del agua y la hiela un rato (la regla nueva, `iceTime`): se cruza mientras dura. Arriba, el rack de tuberías
            (tablones), más lento, con un Gummy y comida. Cartel (tut.cryoice)
  2 29-62   LA PRENSA DE HIELO: la tubería suelta ICEBERGS sobre una cinta que los echa a la piscina de enfriamiento
            (agua helada): el primer témpano; luego dos quietos y, desde la otra orilla, otro Congelador hiela la mitad
            de allá (se espera en el último témpano). Arriba, la pasarela con Crabbies y
            un Congelador colgado que dispara hacia abajo. Punto de control 1 en la orilla
  3 63-87   LA SALA DE BOMBAS (sube al primer piso): dos TANQUES de agua helada con columnas de burbujas (el corto), o
            las repisas de la izquierda al ALMACÉN FRÍO del primer piso (suelo de hielo, Pingüinos, tres montones de nieve
            prensada: la vida extra en uno) y el puente de tuberías por encima de la sala (el largo). La estrella
            escondida: detrás de una pared falsa del tanque grande
  4 88-124  EL PRIMER PISO y la trampilla al tejado; en el tejado, la SALA DE CONTROL (una caseta a la izquierda) y el
            punto de control 2
  5 125-149 EL MUELLE: el mar abierto, demasiado ancho; el CAÑÓN DEL MUELLE (Congelador conectado al Activador de la sala
            de control) está quieto. Cartel (tut.coldgun). Hay que volver a subir por la pared, ir a la sala de control,
            darle al Activador y bajar corriendo: el mar se hiela 18 s. La meta, en el primer témpano de la otra orilla

LO QUE OBLIGA A EXPLORAR: el muelle no se cruza sin el cañón, y su Activador está en la caseta del tejado, a la
izquierda de la trampilla por la que se sube (la rama que parece de más).

    python3 tools/levelgen/build.py --only fabrica_criogenica
    python3 tools/levelgen/retheme.py --tiles fabrica_criogenica
    python3 tools/levelgen/retheme.py --bg --force fabrica_criogenica
    python3 tools/levelgen/retheme.py --dense=2 fabrica_criogenica
    python3 tools/levelgen/levels_rework_fabrica_criogenica.py --plane
Comprobación (level_solve no hiela el agua ni suelta icebergs: variantes): ICE=1 escribe el nivel con el agua que
hielan los Congeladores ya helada (la toma, la mitad de la piscina, el mar), FLOES=1 con el témpano que deja la
prensa ya en la piscina.
"""
import os
from lib import *

ID_HIGH = 2 ** 17


def enc(i): return i % 16 + (i // 16) * ID_HIGH


ICE, THIN, PACKED, LEDGE, FAKE = enc(30), enc(31), enc(37), enc(58), enc(20)
STRUCT = BORDER
SW_OFF = 14
W, H = 150, 30
G = 26                          # el suelo de la planta baja (de pie en G - 1)
F2 = 17                         # la losa del primer piso (de pie en F2 - 1)
ROOF = 9                        # el tejado (de pie en ROOF - 1)
ICED = os.environ.get('ICE') == '1'
FLOES = os.environ.get('FLOES') == '1'


class C(Level):
    def __init__(self):
        Level.__init__(self, 'Fábrica Criogénica', W, H, (4, G - 1), music='nieve_2', modes=['race', 'hunt', 'hide'])
        self.extra.update(name_en='Cryo Works', background='frozen_coast', time='night', snow=True, spikeSkin='ice',
                          depth='icecave', coldWater=2.5)
        self.links = []

    def pool(self, c0, c1, top, bottom=H - 1, ice_from=None):
        """Agua helada de c0 a c1 (de `top` al fondo); ICE=1: la fila de arriba ya helada desde `ice_from`"""
        self.clear(c0, top, c1, bottom)
        self.water(c0, top, c1, bottom)
        if ICED and ice_from is not None:
            for c in range(max(c0, ice_from[0]), min(c1, ice_from[1]) + 1): self.set(c, top, THIN)

    def drift(self, c0, c1, r, hide=None, **props):
        """Un MONTÓN de nieve prensada (una fila) y lo que esconde en su casilla del medio"""
        self.rect(c0, r, c1, r, PACKED)
        if hide: self.ent(hide, (c0 + c1) // 2, r, **props)

    def belt(self, c0, r0, c1, r1, d=1, speed=128, **kw):
        return self.ent('conveyor', c0, r0, corner={'col': c1, 'row': r1}, dir=d, speed=speed, **kw)

    def to_json(self):
        if self.links: self.extra['links'] = self.links
        return Level.to_json(self)


def fabrica_criogenica():
    L = C()
    # ── EL TERRENO: la orilla, el edificio (planta baja, primer piso, tejado), el muelle, el mar y la otra orilla ─────
    L.ground(2, W - 1, G)
    L.rect(9, ROOF, 124, ROOF, STRUCT)                          # el tejado
    L.rect(9, ROOF + 1, 9, 22, STRUCT)                          # la fachada (la puerta: filas 23-25)
    L.rect(124, ROOF + 1, 124, G - 1, STRUCT)                   # la pared del muelle (por fuera se sube)
    L.rect(10, F2, 65, F2, STRUCT)                              # el primer piso: a la izquierda de la sala de bombas
    L.rect(10, F2, 65, F2, ICE)                                 #   (el almacén frío: su suelo es hielo)
    L.rect(87, F2, 123, F2, STRUCT)                             #   y a la derecha
    L.rect(88, F2 + 1, 123, G - 1, STRUCT)                      # bajo el primer piso de la derecha: la maquinaria

    # ── 1 · LA TOMA DE AGUA (2-28) ──────────────────────────────────────────────────────────────────────────────────
    L.ent('hint', 7, G - 1, text='tut.cryoice')
    L.pool(13, 19, G, ice_from=(13, 19))                        # el canal (7 de ancho, 4 de hondo)
    L.ent('bubbles_up', 16, H - 1)                              # (quien cae, sale)
    L.ent('cryo', 12, G - 1, dir='right', range=7, interval=4, firstDelay=1, windup=0.8, iceTime=3, freezeTime=2.5)
    # el rack de tuberías: tablones por encima del canal (a 3 y 4 del suelo)
    L.rect(11, G - 2, 11, G - 1, STRUCT)                        # (un cajón para subir, pasada la puerta)
    L.plat(12, 25, G - 5)
    L.ent('spikefall', 19, F2 + 1)
    L.ent('gummy_ice', 21, G - 6); L.ent('apple', 24, G - 6)
    L.ent('gummy_ice', 25, G - 1)

    # ── 2 · LA PRENSA DE HIELO (29-62) ──────────────────────────────────────────────────────────────────────────────
    L.ent('dispenser', 31, F2 + 1, item='iceberg', iceW=2, every=5, first=0.5, max=3, life=12)
    L.clear(30, G, 40, G); L.belt(30, G, 40, G, 1, 128)          # la cinta, a ras del agua: cada iceberg empuja a los que flotan
    L.pool(41, 57, G, ice_from=(50, 57))                        # la piscina de enfriamiento
    for c in (43, 50, 55): L.ent('bubbles_up', c, H - 1)
    L.ent('cryo', 58, G - 1, dir='left', range=8, interval=4, firstDelay=2, windup=0.8, iceTime=3, freezeTime=2.5)
    # dos témpanos quietos en la piscina (la prensa deja el primero junto a la cinta; FLOES=1: también ese, para el
    # resolvedor, que no suelta icebergs)
    for c in ((41, 45, 48) if FLOES else (45, 48)): L.ent('iceberg', c, G - 1, width=2)
    # la pasarela de arriba, con un Congelador colgado que dispara hacia abajo
    L.plat(35, 37, G - 3)
    L.plat(38, 57, G - 4)
    L.ent('cryo', 48, F2 + 1, dir='down', range=3, interval=3.5, firstDelay=1.5, windup=0.9, freezeTime=2.5)
    L.ent('crabby_ice', 43, G - 5); L.ent('crabby_ice', 53, G - 5)
    L.ent('hopper', 27, G - 1)
    L.ent('star', 46, G - 3)
    L.ent('checkpoint', 61, G - 1)

    # ── 3 · LA SALA DE BOMBAS (63-87) ───────────────────────────────────────────────────────────────────────────────
    # el corto: el tanque pequeño (3 de hondo) y el grande (8), con su columna de burbujas cada uno
    L.rect(71, G - 3, 71, G - 1, STRUCT)
    L.pool(72, 77, G - 3, G - 1)
    L.ent('bubbles_up', 74, G - 1)
    L.rect(78, G - 5, 79, G - 1, STRUCT); L.rect(79, F2 + 1, 79, G - 6, STRUCT)
    L.pool(80, 86, F2 + 1, G - 1)
    L.ent('bubbles_up', 83, G - 1)
    L.rect(87, F2, 87, G - 1, STRUCT)
    # la estrella escondida: detrás de una pared falsa del tanque grande, en la maquinaria
    # (abajo del todo: se llega andando por el fondo del tanque, antes de que la columna te suba)
    L.set(87, G - 1, FAKE); L.set(87, G - 2, FAKE)
    L.clear(88, G - 2, 90, G - 1)
    L.ent('star', 89, G - 1)
    # el largo: las repisas de hielo al almacén frío
    L.plat(66, 68, G - 3, LEDGE)
    L.plat(67, 69, G - 6, LEDGE)
    L.ent('penguin', 60, F2 - 1)
    # el almacén frío (primer piso, 10-65): Pingüinos, tres montones de nieve prensada, un estante con una estrella
    L.drift(22, 23, F2 - 1, hide='apple')
    L.drift(38, 39, F2 - 1)
    L.drift(50, 52, F2 - 1, hide='extralife')
    L.ent('penguin', 30, F2 - 1); L.ent('penguin', 45, F2 - 1); L.ent('gummy_ice', 15, F2 - 1)
    L.plat(33, 35, F2 - 3, LEDGE); L.plat(36, 38, F2 - 5)
    L.ent('star', 37, F2 - 6)
    # el puente de tuberías por encima de la sala, del almacén al primer piso de la derecha
    L.plat(61, 64, F2 - 3)
    L.plat(66, 69, F2 - 4); L.plat(72, 75, F2 - 5); L.plat(78, 81, F2 - 4); L.plat(84, 86, F2 - 5)
    for c in (74, 80): L.ent('spikefall', c, ROOF + 1)

    # ── 4 · EL PRIMER PISO, LA TRAMPILLA Y EL TEJADO (88-124) ───────────────────────────────────────────────────────
    L.ent('crabby_ice', 95, F2 - 1); L.ent('hopper', 105, F2 - 1)
    for c in (100, 110): L.ent('spikefall', c, ROOF + 1)
    L.plat(113, 115, F2 - 3, LEDGE)
    L.plat(117, 119, F2 - 6, LEDGE)
    L.clear(120, ROOF, 122, ROOF); L.plat(120, 122, ROOF)       # la trampilla (se atraviesa saltando)
    L.ent('checkpoint', 116, ROOF - 1)
    # la sala de control: una caseta en el tejado, el Activador en su techo (a 3 de donde se pisa)
    L.rect(95, ROOF - 4, 103, ROOF - 4, STRUCT)
    L.rect(95, ROOF - 3, 95, ROOF - 3, STRUCT); L.rect(103, ROOF - 3, 103, ROOF - 3, STRUCT)
    L.set(99, ROOF - 4, SW_OFF)
    L.links.append({'col': 99, 'row': ROOF - 4, 'to': 1})
    L.ent('gust', 108, ROOF - 3); L.ent('gust', 88, ROOF - 4)
    L.ent('gummy_ice', 80, ROOF - 1)

    # ── 5 · EL MUELLE, EL MAR Y LA OTRA ORILLA (125-149) ────────────────────────────────────────────────────────────
    # por fuera de la pared se sube al tejado (repisas de hielo)
    for i, r in enumerate((G - 3, G - 6, G - 9, G - 12, G - 15)):
        L.plat(125 + i % 2, 127 + i % 2, r, LEDGE)
    L.ent('hint', 127, G - 1, text='tut.coldgun')
    L.ent('cryo', 129, G - 1, dir='right', range=12, mode='switch', id=1, trigger='any', windup=0.8, iceTime=18,
          freezeTime=2)
    L.pool(130, 141, G, ice_from=(130, 141))
    L.ent('bubbles_up', 131, H - 1)                             # (solo junto al muelle: quien cae, vuelve al muelle)
    L.ent('gummy_ice', 147, G - 1)
    L.finish(144, G - 1)
    return L


BUILDERS = [fabrica_criogenica]


# ── El plano de fondo HECHO A MANO: la pared de la fábrica detrás de sus dos plantas (sin ella se ve la costa) ──
HAND_PLANE = [(10, F2 + 1, 87, G - 1), (10, ROOF + 1, 123, F2 - 1)]
INDOOR = {'icicle', 'icicle_small', 'ice_chunks', 'ice_crystal', 'snow_pile', 'net_hang', 'crab_pot', 'torch',
          'seaweed', 'seaweed_small', 'kelp_rock'}


def plane(path=None):
    import json
    import retheme as R
    path = path or os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'levels', 'fabrica_criogenica.json')
    lv = json.load(open(path))
    H_, W_ = len(lv['tiles']), len(lv['tiles'][0])
    bg = lv.get('bgTiles') or [[0] * W_ for _ in range(H_)]
    n = 0
    for c0, r0, c1, r1 in HAND_PLANE:                           # (la pared de la fábrica tapa TODO el plano de dentro:
        for r in range(r0, r1 + 1):                             #  el relieve de la costa salía como ruinas detrás)
            for c in range(c0, c1 + 1):
                if bg[r - 1][c - 1] != enc(50): bg[r - 1][c - 1] = enc(50); n += 1
    # dentro de la fábrica, solo lo que pega en una planta de hielo (ni abetos ni rocas ni icebergs de adorno)
    def inside(f): return 10 <= f['col'] <= 123 and ROOF < f['row'] <= G      # (el suelo de dentro también)
    before = len(lv.get('foliage', []))
    lv['foliage'] = [f for f in lv.get('foliage', []) if not inside(f) or f['type'] in INDOOR]
    print('decoraciones fuera de la fábrica: -%d' % (before - len(lv['foliage'])))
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
