"""La Costa Helada, BONUS: "Lago de Cristal" (Glass Lake) — EL LAGO HELADO QUE SE ROMPE (rework general, 2026-12-19).

Rey de la Colina contra el bot. Diseño: docs/design/level-rework-2026-12.md § 16 (6-B). Antes: la arena del lote 2
reflejada (la misma que otros cuatro bonus). Ahora un lago de HIELO FINO entre dos orillas nevadas, con una ISLA de roca
en medio: el suelo se agrieta, se rompe y se rehace mientras se pelea encima.
  · Zona 1 (la más céntrica): la isla, bajo un saliente con dos Congeladores que se turnan.
  · Zonas 2 y 3: MONTADAS en dos témpanos encajados en el hielo (`ride`). Con el hielo de alrededor roto, los Soplones
    y los empujones los llevan a la deriva, con su zona. Aguantan a los dos jugadores.
  · En cada orilla, un Congelador barre el hielo: hiela el agujero de pesca un rato y a quien pille.
  · Dos caminos a la isla: por el hielo (corto) o por las repisas de arriba (firme, más largo).
  · AGUA: dos AGUJEROS DE PESCA por lado (junto a la orilla y a la isla), siempre abiertos, con su columna de burbujas:
    el monstruo no nada, y así nadie se queda atrapado bajo el hielo.
JUSTO: todo lo que está en el camino a las zonas es simétrico respecto al centro (el bot sale en la columna W − col + 1).
Lo de los extremos, detrás de las salidas, es distinto: el iglú (izquierda) y la torre de hielo (derecha).

    python3 tools/levelgen/build.py --only lago_de_cristal
    python3 tools/levelgen/retheme.py --tiles lago_de_cristal
    python3 tools/levelgen/retheme.py --bg --force lago_de_cristal
    python3 tools/levelgen/retheme.py --dense=2 lago_de_cristal
    tools/tests/run.sh bot_nav BUILD=1 -- assets/levels/lago_de_cristal.json
"""
from lib import *

ID_HIGH = 2 ** 17


def enc(i): return i % 16 + (i // 16) * ID_HIGH


THIN, PACKED, BRICK, LEDGE = enc(31) + 16, enc(37), enc(50), enc(58)      # (+16: hielo fino con su agua)
W, H = 86, 26
G = 17                          # la superficie del lago y el suelo de las orillas (de pie en G - 1)
BED = 23                        # el fondo del lago
ISLE = G - 2                    # lo alto de la isla (de pie en ISLE - 1)


def M(c): return W + 1 - c      # (la columna en espejo)


class C(Level):
    def __init__(self):
        Level.__init__(self, 'Lago de Cristal', W, H, (10, G - 1), music='nieve_bonus', modes=['koth', 'hide'],
                       match_time=100)
        self.extra.update(name_en='Glass Lake', background='frozen_coast', time='dusk', snow=True, spikeSkin='ice',
                          coldWater=4)

    def both(self, typ, c, r, **props):
        """La misma entidad a los dos lados (en espejo)"""
        self.ent(typ, c, r, **props); self.ent(typ, M(c), r, **dict(props))

    def plat2(self, c0, c1, r, kind=LEDGE):
        self.plat(c0, c1, r, kind); self.plat(M(c1), M(c0), r, kind)

    def zone(self, c0, r0, c1, r1, **props):
        self.ent('pointarea', c0, r0, corner={'col': c1, 'row': r1}, **props)


def lago_de_cristal():
    L = C()
    # ── el terreno: las orillas (2-17), el lago (18-36) y la isla (37-50: su playa, 37-38, y lo alto, 39-48), en espejo ────────────────────────────────
    L.ground(2, W - 1, G)
    for a, b in ((18, 36), (M(36), M(18))): L.water(a, G, b, BED - 1)
    L.rect(39, ISLE, M(39), G - 1)                             # (37-38: su orilla, a ras del agua: por ahí se sale)
    # el hielo: 20-24 y 30-34; agua abierta en los agujeros de pesca (18-19 y 35-36) y bajo el témpano (25-29)
    for a, b in ((20, 24), (30, 34)):
        L.plat2(a, b, G, THIN)
    L.both('bubbles_up', 18, BED - 1); L.both('bubbles_up', 36, BED - 1)
    L.both('bubbles_up', 27, BED - 1)      # (bajo el témpano: uno a la deriva puede tapar un agujero, nunca dos)
    # ── las zonas: la isla primero; luego los témpanos ──────────────────────────────────────────────────────────────
    L.zone(39, ISLE - 3, M(39), ISLE - 1, points=4)
    for c in (25, M(29)):
        L.ent('iceberg', c, G, width=5, capacity=3, float=0.2)     # (0.2: a ras, se sube andando: escalón de 16 px como mucho)
        L.zone(c, G - 3, c + 4, G - 1, points=4, ride=True)
    # ── los Congeladores: uno por orilla y dos en el saliente sobre la isla, que se turnan ──────────────────────────
    L.ent('cryo', 17, G - 1, dir='right', range=7, interval=5, firstDelay=4, windup=0.8, iceTime=3, freezeTime=1.5)
    L.ent('cryo', M(17), G - 1, dir='left', range=7, interval=5, firstDelay=4, windup=0.8, iceTime=3, freezeTime=1.5)
    L.rect(41, 7, M(41), 7)
    L.ent('cryo', 42, 8, dir='down', range=7, interval=6, firstDelay=3, windup=0.9, freezeTime=1.5)
    L.ent('cryo', M(42), 8, dir='down', range=7, interval=6, firstDelay=6, windup=0.9, freezeTime=1.5)
    # ── el camino de arriba: repisas de hielo de la orilla a la isla (y al saliente, con la manzana) ────────────────
    L.plat2(12, 15, G - 3); L.plat2(18, 22, G - 5); L.plat2(26, 29, G - 7); L.plat2(33, 36, G - 6)
    L.ent('apple', 43, 6)
    # ── quien estorba: lo mismo a los dos lados ─────────────────────────────────────────────────────────────────────
    L.both('crabby_ice', 14, G - 1, respawn=8, points=6)
    L.both('gummy_ice', 27, G - 8, respawn=8, points=4)
    L.both('gust', 22, G - 8, respawn=8, points=6)
    for a, b in ((22, 33), (M(33), M(22))):
        L.ent('pufferfish', (a + b) // 2, BED - 2, area=[{'col': a, 'row': G + 2}, {'col': b, 'row': G + 2},
                                                         {'col': b, 'row': BED - 1}, {'col': a, 'row': BED - 1}])
    # (las estrellas del fondo: zambullirse tiene premio)
    L.both('star', 31, BED - 1)
    # ── los extremos: el iglú (una estrella enterrada en su montón de nieve) y la torre de hielo (una arriba) ───────
    L.rect(2, G - 4, 7, G - 4, BRICK); L.rect(2, G - 5, 5, G - 5, BRICK)
    L.rect(3, G - 1, 5, G - 1, PACKED); L.ent('star', 4, G - 1)
    L.rect(82, G - 7, 85, G - 1, BRICK)
    L.plat(79, 81, G - 3, LEDGE); L.plat(78, 80, G - 6, LEDGE)
    L.ent('star', 84, G - 8)
    return L


BUILDERS = [lago_de_cristal]

if __name__ == '__main__':
    print(__doc__)
