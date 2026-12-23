#!/usr/bin/env python3
# tools/levelgen/arenas/make_pinechopper_arena.py
# La ARENA DE PRUEBA del Talapinos (tools/levelgen/arenas/PinechopperArena.json: boss_intro, boss_frames; docs/bosses/pinechopper.md):
# una sala Flappy de 40 x 11 con NIEVE HONDA (`"mud": "snow"`), el fondo de la Taiga y la zona del jefe (columnas 17-36, toda la altura)
# con sus dos pinos colgados, cada uno con su rama nevada, como en su etapa. Escribe SOLO ese archivo.
#   python3 tools/levelgen/arenas/make_pinechopper_arena.py
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..'))
import flappy_lib
from flappy_lib import H, AIR, PILLAR

W = 40
tiles = [[AIR] * W for _ in range(H)]
for c in (24, 29):
    tiles[0][c - 1] = PILLAR

lvl = [
    ('name', "PinechopperArena"),
    ('name_en', "Pine-Chopper arena"),
    ('width', W), ('height', H),
    ('playerStart', [3, 5]),
    ('tiles', tiles),
    ('entities', [flappy_lib.ent('pinechopper', 32, 5), flappy_lib.ent('snowbranch', 22, 1, side='right'),
                  flappy_lib.ent('snowbranch', 30, 1, side='left')]),
    ('bossZones', [{"id": 1, "col": 17, "row": 1, "w": 20, "h": H, "music": "netcopter_boss"}]),
    ('music', 'flappy'),
    ('flappy', True),
    ('background', 'taiga'),
    ('mud', 'snow'),
]
out = os.path.join(HERE, 'PinechopperArena.json')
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
