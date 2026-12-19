"""La Costa Helada, JEFE: "Glaciar del Cangrejo" (Crab Glacier) — LA GRIETA DEL GLACIAR (rework general, 2026-12-19).

Solo el CAMINO (columnas 1-85): la arena del Mega Crabby helado (de la 86 en adelante: tiles, entidades, decoraciones,
zona de jefe) se COPIA tal cual del nivel que hay — tiene retoques del usuario —, en las mismas casillas. Diseño:
docs/design/level-rework-2026-12.md § 16 (6-boss): una antesala corta que enseña lo que hará el jefe (Crabbies que
esperan en el techo con su carámbano, montones de nieve que no lo son, hielo que cede).
  1 2-23   LA SUPERFICIE: un muro de glaciar cierra el paso; a sus pies, la GRIETA, por la que se baja
  2 16-44  LA GALERÍA: columnas de hielo y Crabbies en el techo. Punto de control 1
  3 45-64  EL PUENTE de hielo fino sobre la sima: abajo, el lago helado (dos columnas de burbujas, una en cada lado)
  4 65-75  LA PARED: repisas arriba hasta la PUERTA DE HIELO, cerrada. Cartel (tut.icegate)
  5 24-46  LA CUEVA DE ABAJO (bajo la galería; se entra por la orilla del lago): el Activador de la puerta, al fondo,
           y la vida extra en un montón de nieve. La puerta se enseña al abrirse (`reveal`)
  6 76-85  LA ENTRADA de la arena: punto de control 2 y la manzana

LO QUE OBLIGA A EXPLORAR: la puerta no se abre sin el Activador de la cueva. Primero se ve la puerta (el problema).

    python3 tools/levelgen/build.py --only glaciar_cangrejo
    python3 tools/levelgen/levels_rework_glaciar_cangrejo.py --dress      (viste SOLO el camino: retheme y decoraciones)
"""
import json, os
from lib import *

ID_HIGH = 2 ** 17


def enc(i): return i % 16 + (i // 16) * ID_HIGH


ICE, THIN, PACKED, LEDGE = enc(30), enc(31), enc(37), enc(58)
GLACIER, PILLAR = enc(53), enc(55)
SW_OFF = 14
W, H = 120, 34
ARENA = 86                      # la primera columna de la arena: de aquí en adelante, lo que haya
G = 13                          # la superficie (de pie en G - 1)
F2 = 22                         # la galería y el puente (de pie en F2 - 1)
LAKE = 27                       # la superficie del lago y su orilla
BED = 32                        # el fondo del lago
CAVE = 29                       # el suelo de la cueva de abajo
PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'levels', 'glaciar_cangrejo.json')


def glaciar_cangrejo():
    old = json.load(open(PATH, encoding='utf-8'))
    L = Level('Glaciar del Cangrejo', W, H, (4, G - 1), music=old['music'])
    # ── el macizo entero y lo que se vacía en él ────────────────────────────────────────────────────────────────────
    L.rect(2, G, ARENA - 1, H - 1)
    L.rect(24, 2, 75, 15, GLACIER)                                        # el muro del glaciar (hasta arriba: no se pasa por encima)
    L.clear(24, 2, 25, 5); L.clear(26, 2, 28, 3)                # (su borde, en escalones: arriba del todo, inalcanzable)
    L.clear(16, G, 23, F2 - 1)                                  # la grieta
    L.clear(24, 16, 44, F2 - 1)                                 # la galería
    L.clear(45, 14, 64, LAKE - 1)                               # la sima
    L.clear(65, 8, 72, F2 - 1); L.rect(63, F2, 73, BED - 1)     # la pared de enfrente y su hueco
    L.clear(73, 10, 75, G - 1)                                  # el paso de la puerta
    L.water(47, LAKE, 62, BED - 1)                              # el lago
    L.clear(25, 24, 44, CAVE - 1)                               # la cueva de abajo
    L.rect(40, CAVE - 1, 41, CAVE - 1); L.rect(42, LAKE, 46, CAVE - 1)

    # ── 1 · la superficie y la grieta ───────────────────────────────────────────────────────────────────────────────
    L.ent('crabby_ice', 11, G - 1)
    L.plat(20, 23, 16, LEDGE); L.plat(16, 19, 19, LEDGE)
    L.ent('star', 22, 15)

    # ── 2 · la galería ──────────────────────────────────────────────────────────────────────────────────────────────
    L.rect(25, F2, 43, F2, ICE)
    L.rect(29, 16, 30, 17, PILLAR); L.rect(38, 16, 39, 17, PILLAR)    # columnas que cuelgan
    L.rect(33, F2 - 2, 34, F2 - 1, PILLAR)                      # y una que sube: la estrella, encima
    L.ent('star', 34, F2 - 5)
    L.ent('crabby_ice_icicle', 26, 16, attach='ceiling', dropOnSight=True, patrol={'left': 25, 'right': 28})
    L.ent('crabby_ice_snow', 36, F2 - 1, hideChance=0.9)
    L.ent('crabby_ice_icicle', 42, 16, attach='ceiling', dropOnSight=True, patrol={'left': 40, 'right': 43})
    L.ent('checkpoint', 43, F2 - 1)

    # ── 3 · el puente y la sima ─────────────────────────────────────────────────────────────────────────────────────
    L.plat(45, 46, F2, LEDGE); L.plat(47, 53, F2, THIN); L.plat(54, 55, F2, LEDGE); L.plat(56, 60, F2, THIN)
    L.plat(61, 62, F2, LEDGE)
    L.plat(45, 46, 24, LEDGE); L.plat(60, 62, 25, LEDGE)        # (para subir: de la orilla y, al otro lado, del lago)
    L.ent('bubbles_up', 47, BED - 1); L.ent('bubbles_up', 61, BED - 1)
    L.ent('star', 55, BED - 1)
    L.ent('gummy_ice', 55, F2 - 1)

    # ── 4 · la pared y la puerta ────────────────────────────────────────────────────────────────────────────────────
    L.plat(69, 72, 19, LEDGE); L.plat(65, 68, 16, LEDGE); L.plat(70, 72, G, LEDGE)
    L.ent('crabbytramp_ice', 67, F2 - 1)
    L.ent('crabby_ice_icicle', 67, 8, attach='ceiling', dropOnSight=True, patrol={'left': 65, 'right': 69})
    L.ent('hint', 73, G - 1, text='tut.icegate')
    L.ent('door', 75, G - 1, id=1, reveal=True)

    # ── 5 · la cueva de abajo ───────────────────────────────────────────────────────────────────────────────────────
    L.rect(34, 24, 35, 25, PILLAR)
    L.ent('crabby_ice', 34, 26, attach='ceiling', wallWalk=True, patrol=False, speed=60)
    L.ent('hopper', 38, CAVE - 1)
    L.rect(29, CAVE - 1, 31, CAVE - 1, PACKED); L.ent('extralife', 30, CAVE - 1)
    L.set(26, CAVE - 4, SW_OFF)
    L.extra['links'] = [{'col': 26, 'row': CAVE - 4, 'to': 1}]

    # ── 6 · la entrada de la arena ──────────────────────────────────────────────────────────────────────────────────
    L.ent('checkpoint', 79, G - 1)
    L.ent('apple', 84, G - 1)

    # ── LA ARENA, COPIADA: las mismas casillas, entidades y decoraciones; debajo, roca ──────────────────────────────
    n = len(old['tiles'])
    for c in range(ARENA, W + 1):
        for r in range(1, H + 1):
            if r <= n: v = old['tiles'][r - 1][c - 1]
            else: v = BORDER if c == W or r == H else old['tiles'][n - 1][c - 1]
            L.set(c, r, v)
            b = (old.get('bgTiles') or [[]])
            if r <= len(b) and c <= len(b[r - 1]) and b[r - 1][c - 1]: L.set_bg(c, r, b[r - 1][c - 1])
    L.entities += [e for e in old['entities'] if e['col'] >= ARENA]
    L.foliage = [f for f in old.get('foliage', []) if f['col'] >= ARENA]
    L.boss_zones = old['bossZones']
    for k in ('name_en', 'snow', 'spikeSkin', 'background', 'time'):
        if k in old: L.extra[k] = old[k]
    L.extra.update(coldWater=7, depth='icecave', surfaceRow=G + 1)
    return L


BUILDERS = [glaciar_cangrejo]


# bajo tierra, solo lo que pega en una cueva de hielo (ni abetos, ni barcas, ni redes)
CAVE_DECO = {'icicle', 'icicle_small', 'ice_chunks', 'ice_crystal', 'snow_pile', 'snow_rock', 'kelp_rock', 'seaweed',
             'seaweed_small', 'starfish_ice', 'ice_rock'}


def dress():
    """retheme solo en el CAMINO: se viste una copia entera y de ella se cogen las columnas 1-85"""
    import subprocess, sys
    here = os.path.dirname(os.path.abspath(__file__))
    keep = json.load(open(PATH, encoding='utf-8'))
    import retheme as R
    bare = dict(keep, foliage=[]); bare.pop('bgTiles', None)      # (sin los adornos de la arena: si no, «ya re-vestido»)
    R.save(PATH, bare)
    for a in (['--tiles'], ['--bg', '--force'], ['--dense=2']):
        print(subprocess.run([sys.executable, os.path.join(here, 'retheme.py')] + a + ['glaciar_cangrejo'],
                             capture_output=True, text=True).stdout.strip().split('\n')[-1])
    d = json.load(open(PATH, encoding='utf-8'))
    for key in ('tiles', 'bgTiles'):
        if not d.get(key): continue
        src = keep.get(key) or [[0] * W for _ in range(H)]
        for r in range(H): d[key][r][ARENA - 1:] = src[r][ARENA - 1:]
    d['foliage'] = [f for f in d['foliage'] if f['col'] < ARENA
                    and (f['row'] < G or f['type'] in CAVE_DECO)] + [f for f in keep.get('foliage', []) if f['col'] >= ARENA]
    R.save(PATH, d)
    print('camino vestido; la arena, como estaba')


if __name__ == '__main__':
    import sys
    if '--dress' in sys.argv: dress()
    else: print(__doc__)
