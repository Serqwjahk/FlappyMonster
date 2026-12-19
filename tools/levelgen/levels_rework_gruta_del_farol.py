"""Las Cuevas, JEFE: "Gruta del Farol" (Lantern Grotto) — LA GRUTA DE LAS POLILLAS (rework general, 2026-12-19).

Solo el CAMINO (columnas 1-83): la arena del Saltarín Gigante (de la 84 en adelante) se COPIA tal cual, en las mismas
casillas. Diseño: docs/design/level-rework-2026-12.md § 19 (7-boss). Enseña lo que pide el jefe: la luz ATRAE a las
polillas (los Saltarines de cueva), una roca tapa la luz y un ruido fuerte las asusta.
  1 2-22    LA ENTRADA, con el cartel
  2 23-60   LA GRAN GRUTA, con dos caminos: por arriba, de isla en isla; por abajo, entre rocas y polillas
  3 61-75   LA VERJA, cerrada con llave (punto de control 1 y cartel)
  4 4-20    EL NIDO, abajo a la izquierda: la llave. Se vuelve por las repisas de un lado o del otro
  5 76-83   LA ENTRADA de la arena: punto de control y manzana

LO QUE OBLIGA A EXPLORAR: la verja se ve antes que la llave, y la llave está en el fondo, al otro lado.

    python3 tools/levelgen/build.py --only gruta_del_farol
    python3 tools/levelgen/levels_rework_gruta_del_farol.py --dress      (viste SOLO el camino)
"""
import json, os
from lib import *


def enc(i): return i % 16 + (i // 16) * 2 ** 17


W, H = 125, 32
ARENA = 84
G, B = 13, 28                   # el suelo de arriba (el de la arena) y el de la gruta
PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'levels', 'gruta_del_farol.json')


def gruta_del_farol():
    old = json.load(open(PATH, encoding='utf-8'))
    L = Level('Gruta del Farol', W, H, (4, G - 1), music=old['music'])
    L.rect(2, 2, ARENA - 1, H - 1)

    # ── 1 · la entrada ──────────────────────────────────────────────────────────────────────────────────────────────
    L.clear(2, 7, 22, G - 1); L.clear(13, 5, 22, 6)
    L.ent('hint', 8, G - 1, text='tut.moths'); L.ent('star', 12, G - 3)
    L.rect(16, G - 2, 16, G - 1)                                # la primera roca: detrás, la luz no llega
    L.ent('hopper', 20, G - 1)

    # ── 2 · la gran gruta ───────────────────────────────────────────────────────────────────────────────────────────
    L.clear(23, 3, 60, B - 1)
    L.rect(27, 14, 30, 15); L.rect(41, 14, 43, 16)              # por arriba: islas y repisas
    for c0, c1, r in ((34, 37, 13), (47, 50, 13), (54, 57, 14), (36, 39, 10), (42, 45, 8)):
        L.plat(c0, c1, r)
    L.ent('star', 35, 12); L.ent('star', 48, 12); L.ent('star', 37, 9); L.ent('extralife', 44, 7)
    L.ent('gust', 39, 17); L.ent('hopper', 42, G)
    for c0, c1, r in ((58, 60, 17), (54, 56, 20), (58, 60, 23), (54, 56, 26)): L.plat(c0, c1, r)      # para subir, a la derecha
    for c0, c1, r in ((23, 25, 16), (27, 29, 19), (23, 25, 22), (27, 29, 25)): L.plat(c0, c1, r)      # …y a la izquierda
    for c in (32, 40, 50): L.rect(c, B - 2, c + 1, B - 1)       # abajo: las rocas
    L.rect(35, 20, 38, 22); L.rect(45, 19, 47, 22)              # lo que cuelga
    L.ent('hopper', 36, B - 1); L.ent('hopper', 46, B - 1); L.ent('gummy_cave', 44, B - 1)
    L.ent('gloomy', 46, 23)
    L.ent('star', 41, B - 4); L.ent('star', 51, B - 4); L.ent('star', 36, 19)

    # ── 3 · la verja ────────────────────────────────────────────────────────────────────────────────────────────────
    L.clear(61, 7, ARENA - 1, G - 1)
    L.ent('checkpoint', 63, G - 1)
    L.ent('hint', 67, G - 1, text='tut.mothkey', important=True, look=[{'col': 8, 'row': B - 1}], lookTime=1.6)
    L.rect(72, 7, 75, 9); L.ent('door', 73, G - 1, source='key', reveal=True)

    # ── 4 · el nido ─────────────────────────────────────────────────────────────────────────────────────────────────
    L.clear(4, 20, 22, B - 1); L.rect(19, 20, 22, 23)
    L.rect(13, B - 2, 14, B - 1); L.rect(4, B - 1, 9, B - 1)
    L.ent('key', 7, B - 2)
    L.ent('hopper', 11, B - 1); L.ent('hopper', 17, B - 1); L.ent('star', 13, B - 4)

    # ── 5 · la entrada de la arena ──────────────────────────────────────────────────────────────────────────────────
    L.ent('checkpoint', 79, G - 1); L.ent('apple', 82, G - 1)

    # ── LA ARENA, COPIADA; debajo, roca ─────────────────────────────────────────────────────────────────────────────
    n = len(old['tiles'])
    for c in range(ARENA, W + 1):
        for r in range(1, H + 1):
            if r < n or n == H: v = old['tiles'][r - 1][c - 1]
            else: v = BORDER if c == W or r == H else SOLID
            L.set(c, r, v)
            b = old.get('bgTiles') or []
            if r <= len(b) and b[r - 1][c - 1]: L.set_bg(c, r, b[r - 1][c - 1])
    L.entities += [e for e in old['entities'] if e['col'] >= ARENA]
    L.foliage = [f for f in old.get('foliage', []) if f['col'] >= ARENA]
    L.boss_zones = old['bossZones']
    for k in ('name_en', 'background', 'time', 'dark'):
        if k in old: L.extra[k] = old[k]
    return L


BUILDERS = [gruta_del_farol]


def dress():
    """retheme solo en el CAMINO: se viste una copia entera y de ella se cogen las columnas de antes de la arena"""
    import subprocess, sys
    import retheme as R
    here = os.path.dirname(os.path.abspath(__file__))
    keep = json.load(open(PATH, encoding='utf-8'))
    bare = dict(keep, foliage=[]); bare.pop('bgTiles', None)
    R.save(PATH, bare)
    for a in (['--tiles'], ['--bg', '--force'], ['--dense=2']):
        print(subprocess.run([sys.executable, os.path.join(here, 'retheme.py')] + a + ['gruta_del_farol'],
                             capture_output=True, text=True).stdout.strip().split('\n')[-1])
    d = json.load(open(PATH, encoding='utf-8'))
    for key in ('tiles', 'bgTiles'):
        if not d.get(key): continue
        src = keep.get(key) or [[0] * W for _ in range(H)]
        for r in range(H): d[key][r][ARENA - 1:] = src[r][ARENA - 1:]
    d['foliage'] = [f for f in d['foliage'] if f['col'] < ARENA] + [f for f in keep.get('foliage', []) if f['col'] >= ARENA]
    R.save(PATH, d)
    print('camino vestido; la arena, como estaba')


if __name__ == '__main__':
    import sys
    if '--dress' in sys.argv: dress()
    else: print(__doc__)
