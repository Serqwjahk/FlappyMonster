"""Las Cuevas 7-4: "Templo del Eco" (Echo Temple) — EL TEMPLO QUE ESCUCHA (rework general, 2026-12-19).

Ancho y alto (104 × 50), a oscuras. Todo lo que suena atrae a los lúgubres; andar y saltar, no. En cada sala se elige:
el camino CALLADO (túneles agachado, repisas) o el RUIDOSO (romper el suelo, el trampolín, la campana). Las CAMPANAS
son Activadores: abren algo y, a la vez, llaman a los lúgubres a su lado. Diseño:
docs/design/level-rework-2026-12.md § 19.
  1 arriba izq.   EL ATRIO: el cartel. Callado: el túnel hasta el balcón. Ruidoso: el suelo roto, que sale más abajo
  2 centro        LA NAVE: de arriba abajo. En el fondo, la GRAN PUERTA cerrada (el cartel la enseña)
  3 izquierda     EL ALA DE LA CAMPANA (boca a media altura): túnel o galería de abajo, y la campana que abre la puerta;
                  se vuelve por el pozo y la cripta (solo de ida)
  4 arriba dcha.  EL ALA DE LOS TESOROS (de paso libre): la vida extra y, bajo un suelo roto, la SALIDA SECRETA
  5 abajo dcha.   EL SANTUARIO: el foso. Tocar la campana (sale el puente, vienen los lúgubres) o ir por las repisas
                  de arriba, en silencio, con pinchos que caen. La meta

LO QUE OBLIGA A EXPLORAR: la puerta del fondo no se abre sin la campana del ala.

    python3 tools/levelgen/build.py --only templo_del_eco
"""
from lib import *

ID_HIGH = 2 ** 17


def enc(i): return i % 16 + (i // 16) * ID_HIGH


FAKE, SECRET, ONB = enc(20), enc(44), enc(19)
BRICK, RUBBLE, PILLAR, BROKEN, WINDOW, LEDGE = enc(76), enc(77), enc(78), enc(79), enc(80), enc(81)     # (el paquete de las cuevas)
SW_OFF = 14
W, H = 104, 50
F = 46                          # el suelo de abajo (la nave, la cripta y el santuario)


def ruin(L, c0, c1, top, floor, seed=0):
    """Un muro en ruinas en el PLANO DE FONDO: borde de arriba roto, hornacinas y sillares que faltan"""
    for i, c in enumerate(range(c0, c1 + 1)):
        h = top + (0, 1, 0, 0, 2, 3, 1, 0)[(i + seed) % 8]
        for r in range(h, floor):
            L.set_bg(c, r, WINDOW if (i % 4 == 2 and r == floor - 3) else RUBBLE if (i + r) % 7 < 2 else BRICK)


def templo_del_eco():
    L = Level('Templo del Eco', W, H, (5, 12), music='cuevas_oscuras', modes=['race', 'hunt', 'hide'])
    L.rect(2, 2, W - 1, H - 1)

    # ── 1 · el atrio ────────────────────────────────────────────────────────────────────────────────────────────────
    L.clear(3, 5, 34, 12)
    for c in (11, 20, 30): L.rect(c, 5, c + 1, 9, PILLAR)       # columnas rotas, que cuelgan
    L.rect(15, 12, 17, 12, BRICK)
    L.ent('hint', 8, 12, text='tut.echo')
    L.ent('star', 16, 10)
    L.ent('gloomy', 25, 5)
    L.rect(24, 13, 26, 13, BREAK)                               # ruidoso: romper el suelo
    L.clear(24, 14, 28, 21); L.clear(24, 19, 41, 21)            # …y la galería que sale a la nave
    L.ent('star', 30, 20); L.ent('star', 35, 20)
    L.ent('gloomy', 33, 19); L.ent('hopper', 37, 21)
    L.clear(35, 12, 41, 12)                                     # callado: el túnel, agachado
    L.ent('star', 38, 12)

    # ── 2 · la nave ─────────────────────────────────────────────────────────────────────────────────────────────────
    L.clear(42, 5, 62, F - 1)
    L.rect(42, 13, 45, 13, BRICK)                               # el balcón
    L.ent('checkpoint', 43, 12)
    L.ent('hint', 45, 12, text='tut.echodoor', important=True, look=[{'col': 63, 'row': F - 1}], lookTime=1.8)
    L.rect(52, 5, 53, 13, PILLAR)                               # la gran columna rota
    L.rect(52, 27, 53, 29, RUBBLE); L.rect(52, F - 2, 53, F - 1, BROKEN)
    for c0, c1, r in ((54, 58, 17), (47, 51, 20), (54, 58, 23), (46, 50, 26),
                      (46, 50, 31), (54, 58, 34), (47, 51, 37), (54, 58, 40), (47, 51, 43)):
        L.plat(c0, c1, r, LEDGE)
    L.ent('star', 52, 26); L.ent('star', 56, 22); L.ent('star', 48, 36)
    L.ent('gloomy', 50, 5); L.ent('gloomy', 57, 5)
    L.ent('hopper', 57, F - 1); L.ent('gust', 59, 30)
    L.ent('door', 63, F - 1, id=1, reveal=True)

    # ── 3 · el ala de la campana ────────────────────────────────────────────────────────────────────────────────────
    L.clear(33, 25, 41, 28); L.rect(42, 29, 43, 29, BRICK)      # la boca
    L.clear(16, 28, 32, 28)                                     # callado: el túnel, con una hornacina a medio camino
    L.clear(23, 25, 26, 28)
    L.ent('star', 24, 26); L.ent('gloomy', 25, 25)
    L.rect(35, 29, 37, 29, BREAK)                               # ruidoso: romper el suelo y correr por debajo
    L.clear(35, 30, 37, 33); L.clear(11, 31, 37, 33)
    L.rect(20, 33, 21, 33, RUBBLE); L.rect(28, 33, 29, 33, RUBBLE)
    L.ent('gloomy', 24, 31); L.ent('hopper', 25, 33); L.ent('star', 18, 32); L.ent('star', 32, 32)
    L.clear(11, 29, 13, 30); L.ent('trampoline', 12, 33)        # arriba, por el trampolín (que también suena)
    L.clear(3, 21, 15, 28)                                      # la sala de la campana
    L.rect(6, 22, 11, 22, BRICK)
    L.rect(8, 23, 9, 24, BRICK); L.set(8, 25, SW_OFF); L.set(9, 25, BRICK)
    L.ent('gloomy', 14, 21); L.ent('gloomy', 4, 21)
    L.clear(3, 29, 5, 39)                                       # el pozo, solo de ida
    L.clear(3, 40, 41, F - 1)                                   # la cripta
    for c in (12, 21, 30): L.rect(c, 40, c + 2, 43, PILLAR)
    L.rect(16, F - 1, 18, F - 1, BRICK); L.rect(25, F - 2, 27, F - 1, BRICK)
    L.ent('checkpoint', 8, F - 1); L.ent('apple', 10, F - 1)
    L.ent('gloomy', 18, 40); L.ent('hopper', 35, F - 1); L.ent('star', 26, 42); L.ent('star', 17, 43)

    # ── 4 · el ala de los tesoros ───────────────────────────────────────────────────────────────────────────────────
    L.rect(60, 15, 62, 15, BRICK)
    L.clear(63, 10, 81, 14)                                     # la sala de los pilares
    L.rect(67, 10, 68, 12, PILLAR); L.rect(74, 13, 75, 14, BROKEN)
    L.ent('star', 74, 11); L.ent('gloomy', 71, 10); L.ent('gust', 79, 11)
    L.clear(79, 15, 81, 17)                                     # baja a la de abajo…
    L.clear(63, 18, 101, 22)                                    # …que vuelve a la nave por la izquierda
    L.rect(70, 18, 71, 20, PILLAR); L.rect(86, 21, 88, 22, RUBBLE)
    L.ent('hopper', 75, 22); L.ent('gloomy', 91, 18)
    L.ent('star', 87, 19); L.ent('extralife', 100, 22)
    L.rect(94, 23, 96, 23, BREAK)                               # un suelo roto: el túnel del secreto
    L.clear(94, 24, 96, 27); L.clear(86, 26, 96, 27)
    L.rect(97, 25, 97, 25, EMPTY); L.rect(96, 26, 96, 27, BRICK)
    L.ent('apple', 87, 27)
    L.rect(84, 26, 85, 27, FAKE); L.clear(81, 26, 83, 27); L.set(81, 27, SECRET)

    # ── 5 · el santuario ────────────────────────────────────────────────────────────────────────────────────────────
    L.clear(63, F - 3, 67, F - 1); L.clear(67, 33, 102, F - 1)
    L.ent('checkpoint', 66, F - 1)
    L.rect(69, 41, 71, 41, BRICK); L.set(70, 42, SW_OFF)        # la campana
    L.clear(75, F, 88, F + 1); L.spikes(75, 88, F + 1)          # el foso
    for c in range(75, 89): L.set(c, F, ONB)
    L.extra['links'] = [{'col': 8, 'row': 25, 'to': 1}]
    L.extra['blockLinks'] = [{'col': c, 'row': F, 'from': [70, 42]} for c in range(75, 89)]
    for c0, c1, r in ((73, 74, 43), (68, 69, 38), (73, 76, 37), (80, 81, 39), (85, 87, 37)):     # en silencio, por arriba
        L.plat(c0, c1, r, LEDGE)
    L.rect(80, 33, 81, 35, PILLAR)
    L.ent('spikefall', 75, 33); L.ent('spikefall', 78, 33); L.ent('spikefall', 84, 33); L.ent('spikefall', 87, 33)
    L.ent('star', 74, 36); L.ent('star', 86, 36); L.ent('star', 80, 38)
    L.ent('gloomy', 83, 33); L.ent('gloomy', 91, 33); L.ent('gloomy', 100, 33)
    L.rect(92, 33, 93, 42, PILLAR)                              # el dintel: solo se pasa por abajo
    L.ent('hopper', 96, F - 1)
    L.finish(100, F - 1)

    ruin(L, 4, 10, 9, 13); ruin(L, 22, 29, 8, 13, 3); ruin(L, 43, 46, 41, F, 2); ruin(L, 56, 61, 41, F); ruin(L, 76, 78, 12, 15, 1)
    ruin(L, 32, 40, 42, F, 4); ruin(L, 94, 99, 41, F, 5); ruin(L, 4, 12, 25, 29, 2)
    L.extra.update(name_en='Echo Temple', background='cave', time='night', dark=True)
    return L


BUILDERS = [templo_del_eco]
