#!/usr/bin/env python3
# tools/levelgen/arenas/make_armatoste_arena.py
# La ARENA DE PRUEBA del Armatoste (tools/levelgen/arenas/ArmatosteArena.json: boss_intro, boss_frames; docs/bosses/armatoste.md):
# una sala Flappy de 40 x 11 con el MAR (`"mud": "sea"`), el fondo del Océano y la zona del jefe (columnas 17-36, toda la altura) sobre la
# CANTERA, sin mar debajo, como en su etapa. Escribe SOLO ese archivo.
#   python3 tools/levelgen/arenas/make_armatoste_arena.py
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..'))
import flappy_lib
from flappy_lib import H, AIR

W = 40
tiles = [[AIR] * W for _ in range(H)]

lvl = [
    ('name', "ArmatosteArena"),
    ('name_en', "Contraption arena"),
    ('width', W), ('height', H),
    ('playerStart', [3, 5]),
    ('tiles', tiles),
    ('entities', [flappy_lib.ent('armatoste', 32, 5), flappy_lib.ent('quarry', 17, H, corner={'col': 36, 'row': H})]),
    ('bossZones', [{"id": 1, "col": 17, "row": 1, "w": 20, "h": H, "music": "tuffi"}]),
    ('music', 'flappy_oceano'),
    ('flappy', True),
    ('background', 'ocean'),
    ('mud', 'sea'),
    ('time', 'day'),
    ('light', 'none'),
]
out = os.path.join(HERE, 'ArmatosteArena.json')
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
