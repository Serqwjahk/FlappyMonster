"""El Volcán 8-1: "Sendero Relámpago" (Lightning Trail) — LA LADERA, EL SENDERO Y EL BORDE DEL CRÁTER (rework, 2026-12-19).

Se AMPLÍA: el sendero de siempre (96 columnas) se copia casilla a casilla, 12 filas más abajo y 60 columnas a la
derecha, y gana un principio y un final. Diseño: docs/design/level-rework-2026-12.md § 20.
  1 2-61     LA LADERA: se sube entre coladas de lava. Por fuera, de columna en columna de basalto; o por dentro, por el
             TUBO DE LAVA. Arriba, una pared de roca agrietada cierra el paso
  2 62-155   EL SENDERO de siempre (columnas viejas 2-95)
  3 156-205  EL BORDE DEL CRÁTER: el último lago. Por arriba, de piedra en piedra con el viento; por abajo, por los
             islotes a ras de lava (la vida extra). La meta, en el borde

LO QUE OBLIGA A EXPLORAR: la roca agrietada solo la rompe una bomba, y la bomba está en el tubo de lava.

    python3 tools/levelgen/build.py --only carrera01
"""
import json, os
from lib import *


def enc(i): return i % 16 + (i // 16) * 2 ** 17


LAVA, BASALT, ROCK = 3, enc(38), enc(71)
W, H = 206, 40
DX, DY = 60, 12                 # lo viejo: tantas columnas a la derecha y tantas filas abajo
OLD_W = 96
PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'levels', 'carrera01.json')


def carrera01():
    old = json.load(open(PATH, encoding='utf-8'))
    if old['width'] != OLD_W: raise SystemExit('carrera01 ya está ampliado: no se reconstruye desde sí mismo (git show 4a7d30c4:…)')
    L = Level(old['name'], W, H, (4, 26), music=old['music'], modes=old['modes'])

    # ── 2 · el sendero, copiado (debajo, roca) ──────────────────────────────────────────────────────────────────────
    for c in range(2, OLD_W):
        for r in range(2, 18):              # (la última fila también: es el suelo de los huecos de abajo)
            v = old['tiles'][r - 1][c - 1]
            L.set(c + DX, r + DY, EMPTY if v == FINISH else v)
        for r in range(18 + DY, H): L.set(c + DX, r, BASALT)
    for e in old['entities']:
        e = json.loads(json.dumps(e)); p = e.get('props') or {}
        if e['type'] == 'spikefall' or p.get('attach') == 'ceiling': continue        # (colgaban del marco: ahora hay cielo)
        e['col'] += DX; e['row'] += DY
        if p.get('patrol'): p['patrol'] = {k: v + DX for k, v in p['patrol'].items()}
        L.entities.append(e)
    L.vents = [dict(v, col=v['col'] + DX, row=v['row'] + DY) for v in old['vents']]
    L.extra['subtiles'] = [dict(s, col=s['col'] + DX, row=s['row'] + DY) for s in old.get('subtiles', [])]

    # ── 1 · la ladera ───────────────────────────────────────────────────────────────────────────────────────────────
    for c0, c1, top in ((2, 12, 27), (13, 17, 27), (18, 26, 25), (27, 30, 25), (31, 40, 22), (41, 46, 23), (47, 61, 25)):
        L.ground(c0, c1, top, BASALT)
    for c0, c1, top in ((13, 17, 27), (27, 30, 25), (41, 46, 23)):      # las coladas
        L.clear(c0, top, c1, top); L.rect(c0, top + 1, c1, top + 2, LAVA)
    L.rect(15, 26, 15, 29, BASALT)                                      # columnas de basalto para cruzarlas
    L.rect(43, 21, 44, 25, BASALT)
    L.ent('crabby_lava', 20, 24); L.ent('gummy_magma', 35, 21); L.ent('hopper', 38, 21)
    L.ent('mortar', 47, 24, range=10)
    L.ent('star', 15, 24); L.ent('star', 28, 21); L.ent('star', 43, 19)
    # el tubo de lava: se entra por la grieta de la segunda colina y se sale por el pozo del géiser
    L.clear(23, 25, 25, 37); L.clear(23, 32, 51, 37)
    for c0, c1 in ((29, 32), (40, 43)): L.rect(c0, 38, c1, 38, LAVA)
    L.rect(34, 32, 35, 34, BASALT)
    L.plat(23, 24, 28); L.plat(24, 25, 31); L.plat(23, 24, 34)
    L.clear(49, 25, 51, 31)
    L.plat(49, 50, 34); L.plat(50, 51, 31); L.plat(49, 50, 28)
    L.ent('geyser', 47, 37, height=4, interval=2.5)
    L.ent('bombobject', 36, 37, respawn=5)
    L.ent('crabby_lava', 37, 32, attach='ceiling', dropOnSight=True)
    L.ent('gummy_magma', 38, 37); L.ent('star', 31, 36); L.ent('star', 42, 36)
    # la pared
    L.rect(55, 2, 60, 18, BASALT); L.rect(57, 19, 58, 24, ROCK)
    L.ent('checkpoint', 53, 24)
    L.ent('hint', 55, 24, text='tut.rockwall', important=True, look=[{'col': 36, 'row': 37}], lookTime=1.6)

    # ── 3 · el borde del cráter ─────────────────────────────────────────────────────────────────────────────────────
    L.ground(156, 165, 22, BASALT)
    L.ground(166, 188, 35, BASALT); L.rect(166, 32, 188, 34, LAVA)
    L.ground(189, W - 1, 18, BASALT)
    L.ent('checkpoint', 159, 21); L.ent('crabby_lava', 163, 21)
    for c0, c1, r in ((169, 171, 20), (175, 177, 18), (181, 183, 17)): L.rect(c0, r, c1, r, BASALT)
    L.ent('gust', 173, 14); L.ent('gust', 179, 13); L.ent('star', 176, 16); L.ent('star', 182, 15)
    for c0, c1 in ((168, 170), (174, 176), (180, 182)): L.rect(c0, 30, c1, 34, BASALT)      # los islotes
    L.plat(165, 167, 26)
    L.ent('hopper', 175, 29); L.ent('geyser', 181, 29, height=9, interval=2.5)
    L.clear(189, 24, 193, 27); L.ent('extralife', 192, 27)      # la cueva de la pared
    L.plat(185, 187, 27); L.plat(184, 186, 24); L.plat(186, 188, 21)
    L.ent('mortar', 194, 17, range=10); L.ent('gummy_magma', 198, 17)
    L.finish(203, 17)

    for k in ('name_en', 'background', 'depth'):
        if k in old: L.extra[k] = old[k]
    L.extra['surfaceRow'] = 25        # (lo hondo, desde el suelo del sendero)
    return L


BUILDERS = [carrera01]
