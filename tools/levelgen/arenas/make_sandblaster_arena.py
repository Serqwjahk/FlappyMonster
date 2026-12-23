#!/usr/bin/env python3
# tools/levelgen/arenas/make_sandblaster_arena.py
# La ARENA DE PRUEBA del Sopladunas (tools/levelgen/arenas/SandblasterArena.json: boss_intro, boss_frames; docs/bosses/sandblaster.md):
# una sala Flappy de 40 x 11 con ARENAS MOVEDIZAS en el fondo (`"mud": "sand"`) y el fondo del Desierto, una columna colgando del
# techo (columna 9, filas 1-3) y otra que sube desde abajo (columna 13, filas 8-11), y la zona del jefe (columnas 17-36, toda la
# altura) con el Sopladunas en (32, 5). Escribe SOLO ese archivo.
#   python3 tools/levelgen/arenas/make_sandblaster_arena.py
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..'))
import flappy_lib
from flappy_lib import H, AIR, PILLAR

W = 40
tiles = [[AIR] * W for _ in range(H)]
for r in (1, 2, 3):
    tiles[r - 1][9 - 1] = PILLAR
for r in range(8, H + 1):
    tiles[r - 1][13 - 1] = PILLAR

lvl = [
    ('name', "SandblasterArena"),
    ('name_en', "Sand-Blaster arena"),
    ('width', W), ('height', H),
    ('playerStart', [3, 5]),
    ('tiles', tiles),
    ('entities', [flappy_lib.ent('sandblaster', 32, 5)]),
    ('bossZones', [{"id": 1, "col": 17, "row": 1, "w": 20, "h": H, "music": "swampsucker_boss"}]),
    ('music', 'flappy'),
    ('flappy', True),
    ('background', 'desert'),
    ('mud', 'sand'),
]
out = os.path.join(HERE, 'SandblasterArena.json')
with open(out, 'w') as f:
    f.write('{\n')
    for i, (k, v) in enumerate(lvl):
        end = '' if i == len(lvl) - 1 else ','
        if k == 'tiles':
            f.write('  "tiles": [\n')
            for j, row in enumerate(v):
                f.write('    [' + ','.join(map(str, row)) + ']' + (',' if j < len(v) - 1 else '') + '\n')
            f.write('  ]' + end + '\n')
        elif k == 'entities':
            f.write('  "entities": [' + ','.join(json.dumps({kk: vv for kk, vv in e.items() if vv != {}}, separators=(',', ':'))
                                                 for e in v) + ']' + end + '\n')
        else:
            f.write('  ' + json.dumps(k) + ': ' + json.dumps(v, ensure_ascii=False, separators=(',', ':')) + end + '\n')
    f.write('}\n')
print('escrito', out)
