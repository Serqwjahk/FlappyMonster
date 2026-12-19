"""El Volcán 8-2: "Caldera Roja" (Red Caldera) — DENTRO DEL CRÁTER (rework general, 2026-12-19).

Tres lagos de lava, cada uno se cruza de otra manera y por dos caminos. Diseño:
docs/design/level-rework-2026-12.md § 20.
  1 2-58     EL LABIO Y EL PRIMER LAGO: por las BALANZAS (se hunden con tu peso) o por los islotes, a ras de lava
  2 59-72    EL REPECHO: la verja cerrada (cartel) y el pozo que baja
  3 15-66    (abajo) EL SEGUNDO LAGO: dos CINTAS que te llevan al revés, bajo pinchos que caen (hay un CASCO), o las
             repisas de encima. Al fondo, el Activador de la verja y la vida extra; la vuelta, a favor de las cintas
  4 73-98    EL TERCER LAGO, de GRAVEDAD ALTA: saltos cortos y exactos, bajando. O por encima de la zona, con viento
  5 99-137   LA SALIDA: por arriba, con morteros y pinchos que caen, o por el túnel. Tras la CORTINA DE LAVA FALSA, la
             salida secreta (el Escorpión Triple Aguijón)

LO QUE OBLIGA A EXPLORAR: la verja se ve antes que su Activador, y está al otro lado del segundo lago.

    python3 tools/levelgen/build.py --only caldera_roja
"""
from lib import *


def enc(i): return i % 16 + (i // 16) * 2 ** 17


LAVA, BASALT, CURTAIN, SECRET = 3, enc(38), enc(23), enc(44)
SW_OFF = 14
W, H = 140, 42


def caldera_roja():
    L = Level('Caldera Roja', W, H, (4, 11), music='volcan_1', modes=['race', 'hunt', 'hide'])
    L.rect(2, 2, W - 1, H - 1, BASALT)

    def scale(c, r, row, span, travel):
        L.ent('scale', c, r, span=span, drop=row - r - 1 + 0.375, travel=travel)

    # ── 1 · el labio y el primer lago (a cielo abierto: el cráter) ──────────────────────────────────────────────────
    L.clear(2, 2, 58, 11); L.clear(25, 12, 58, 21); L.rect(25, 22, 58, 24, LAVA)
    L.rect(13, 10, 15, 11, BASALT)
    L.ent('gummy_magma', 10, 11); L.ent('crabby_lava', 20, 11); L.ent('star', 14, 8)
    scale(33, 5, 13, 8, 3); scale(48, 5, 13, 8, 3)              # platillos en 29, 37, 44 y 52
    L.ent('star', 33, 10); L.ent('star', 48, 10); L.ent('gust', 41, 8)
    for c in (30, 37, 45, 52): L.rect(c, 20, c + 1, 24, BASALT)  # los islotes
    L.plat(25, 26, 17); L.plat(56, 58, 18); L.plat(55, 57, 15)
    L.ent('hopper', 46, 19); L.ent('star', 38, 18); L.ent('star', 53, 18)

    # ── 2 · el repecho ──────────────────────────────────────────────────────────────────────────────────────────────
    L.clear(59, 5, 72, 11)
    L.ent('checkpoint', 60, 11)
    L.ent('hint', 68, 11, text='tut.caldera', important=True, look=[{'col': 18, 'row': 30}], lookTime=1.6)
    L.rect(70, 5, 72, 8, BASALT); L.ent('door', 71, 11, id=1, reveal=True)
    L.clear(62, 12, 66, 33)
    for c0, r in ((62, 30), (65, 27), (62, 24), (65, 21), (62, 18), (65, 15)): L.plat(c0, c0 + 1, r)
    L.ent('star', 65, 20)

    # ── 3 · el segundo lago: las cintas ─────────────────────────────────────────────────────────────────────────────
    L.clear(15, 26, 66, 33); L.clear(22, 34, 56, 35); L.rect(22, 36, 56, 38, LAVA)
    L.ent('helmet', 59, 33)
    for a, b in ((24, 37), (41, 54)): L.ent('conveyor', a, 34, corner={'col': b, 'row': 34}, dir=1, speed=128)
    for c in (30, 36, 42, 49): L.ent('spikefall', c, 26)
    for c0, c1 in ((51, 53), (45, 47), (38, 40), (32, 34), (26, 28)): L.plat(c0, c1, 30)
    L.ent('star', 46, 29); L.ent('star', 33, 29); L.ent('star', 39, 32)
    L.ent('crabby_lava', 28, 26, attach='ceiling', dropOnSight=True)
    L.set(18, 30, SW_OFF); L.rect(17, 26, 19, 29, BASALT)
    L.extra['links'] = [{'col': 18, 'row': 30, 'to': 1}]
    L.ent('extralife', 15, 33); L.ent('gummy_magma', 20, 33)

    # ── 4 · el tercer lago: pesa ────────────────────────────────────────────────────────────────────────────────────
    L.clear(73, 4, 98, 24); L.rect(73, 25, 98, 27, LAVA); L.rect(73, 12, 74, 27, BASALT)
    L.ent('gravityzone', 75, 10, corner={'col': 98, 'row': 24}, kind='high')
    for c0, r in ((77, 14), (82, 16), (87, 18), (92, 19)): L.rect(c0, r, c0 + 2, r + 1, BASALT)
    for c0, r in ((76, 9), (82, 8), (88, 8), (94, 9)): L.plat(c0, c0 + 2, r)
    L.ent('star', 83, 14); L.ent('star', 93, 17); L.ent('star', 89, 6); L.ent('gust', 86, 5)
    L.ent('crabby_lava', 88, 17)

    # ── 5 · la salida ───────────────────────────────────────────────────────────────────────────────────────────────
    L.clear(99, 6, 137, 19)
    L.ent('checkpoint', 100, 19); L.ent('apple', 102, 19)
    L.rect(109, 17, 111, 19, BASALT); L.ent('mortar', 110, 16, range=10)
    L.rect(118, 6, 127, 13, BASALT)                             # la mole que cuelga…
    L.clear(119, 10, 124, 12); L.rect(118, 10, 118, 12, CURTAIN)   # …con su cortina de lava, falsa
    L.set(124, 12, SECRET); L.ent('star', 120, 12)
    L.plat(112, 113, 15); L.plat(114, 116, 13)
    L.ent('spikefall', 119, 14); L.ent('spikefall', 122, 14); L.ent('spikefall', 125, 14)
    L.ent('gummy_magma', 115, 19); L.ent('hopper', 124, 19)
    L.clear(104, 20, 106, 26); L.clear(104, 23, 130, 26); L.clear(127, 20, 130, 26)      # el túnel
    for c in (111, 119): L.rect(c, 27, c + 2, 27, LAVA)
    L.plat(127, 128, 24); L.plat(129, 130, 22)
    L.ent('crabby_lava', 115, 23, attach='ceiling', dropOnSight=True); L.ent('gummy_magma', 124, 26)
    L.ent('star', 112, 25); L.ent('star', 120, 25); L.plat(104, 105, 23)
    L.finish(135, 19)

    L.extra.update(name_en='Red Caldera', background='volcano', time='dusk', depth='magma', surfaceRow=15)
    return L


BUILDERS = [caldera_roja]
