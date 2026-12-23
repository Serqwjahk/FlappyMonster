#!/usr/bin/env python3
# tools/levelgen/arenas/make_swampsucker_arena.py
# La ARENA DE PRUEBA del Chupaciénagas (tools/levelgen/arenas/SwampsuckerArena.json: la usan swampsucker_rules, boss_intro,
# boss_frames; docs/bosses/swampsucker.md): una sala Flappy de 40 x 11 con LODO en el fondo (`"mud": true`) y el fondo del
# Pantano (`swamp`), un tronco colgando del techo (columna 9, filas 1-3) y otro que sube desde abajo (columna 13, filas
# 8-11), la zona del jefe (columnas 17-36, toda la altura, música swampsucker_boss) con DOS respiraderos de gas a los tercios
# (columnas 23 y 30: siempre hay burbujas que tragar) y el Chupaciénagas en (32, 5). Escribe SOLO ese archivo.
#   python3 tools/levelgen/arenas/make_swampsucker_arena.py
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
    ('name', "SwampsuckerArena"),
    ('name_en', "Swamp-Sucker arena"),
    ('width', W), ('height', H),
    ('playerStart', [3, 5]),
    ('tiles', tiles),
    ('entities', [flappy_lib.ent('swampsucker', 32, 5), flappy_lib.ent('gasvent', 23, H, every=2.2),
                  flappy_lib.ent('gasvent', 30, H, every=2.2, first=1.1)]),
    ('bossZones', [{"id": 1, "col": 17, "row": 1, "w": 20, "h": H, "music": "swampsucker_boss"}]),
    ('music', 'flappy'),
    ('flappy', True),
    ('background', 'swamp'),
    ('mud', True),
]
out = os.path.join(HERE, 'SwampsuckerArena.json')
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
