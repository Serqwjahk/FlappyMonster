#!/usr/bin/env python3
# tools/levelgen/arenas/make_icebreaker_arena.py
# La ARENA DE PRUEBA del Rompehielos (tools/levelgen/arenas/IcebreakerArena.json: boss_intro, boss_frames; docs/bosses/icebreaker.md):
# una sala Flappy de 40 x 11 con el MAR HELADO (`"mud": "ice"`), el fondo de la Tundra de noche y la zona del jefe (columnas 17-36, toda la altura)
# con sus dos pilares cortos, cada uno con su cristal de luz, como en su etapa. Escribe SOLO ese archivo.
#   python3 tools/levelgen/arenas/make_icebreaker_arena.py
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..'))
import flappy_lib
from flappy_lib import H, AIR, PILLAR

W = 40
tiles = [[AIR] * W for _ in range(H)]
for c in (23, 30):
    tiles[0][c - 1] = tiles[1][c - 1] = PILLAR

lvl = [
    ('name', "IcebreakerArena"),
    ('name_en', "Ice-Breaker arena"),
    ('width', W), ('height', H),
    ('playerStart', [3, 5]),
    ('tiles', tiles),
    ('entities', [flappy_lib.ent('icebreaker', 32, 5), flappy_lib.ent('lightcrystal', 23, 5),
                  flappy_lib.ent('lightcrystal', 30, 5)]),
    ('bossZones', [{"id": 1, "col": 17, "row": 1, "w": 20, "h": H, "music": "netcopter_boss"}]),
    ('music', 'flappy'),
    ('flappy', True),
    ('background', 'tundra'),
    ('mud', 'ice'),
    ('time', 'night'),
    ('light', 'none'),
]
out = os.path.join(HERE, 'IcebreakerArena.json')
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
