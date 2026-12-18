#!/usr/bin/env python3
"""EL OTRO LADO — la última pelea con el Espejo, dentro de su mente, AL REVÉS («Eres el Espejo»,
docs/design/mente-del-espejo-jefe.md; el rival: src/world/entities/types/bosses/mirror_hero.lua; los ataques del
jugador: src/player/PlayerMirror.lua). Se llega al acabar la Mente del Espejo (`nextLevel`).

  · LA ARENA DE LA PELEA ORIGINAL vista desde el otro lado: las casillas de la zona del Espejo en Ruta del Espejo
    (sus muros, su suelo y sus plataformas) con la izquierda y la derecha cambiadas. Se entra por la DERECHA (en la
    original, por la izquierda) y la meta queda a la izquierda, tras el muro.
  · El Monstruo donde estaba el Espejo (reflejado); el cristal roto de su zona, solo en la última fase.
  · `mirrorPlayer`: el jugador es el Espejo. Sin música del nivel (silencio): la pelea trae la suya.
  (1.ª versión, 0.5.278-0.5.280: El Reflejo bajo un suelo de cristal — mirror_mind —; el usuario: "algo raro, ni muy
  divertido ni muy difícil ni intuitivo": rehecha entera.)

  python3 tools/levelgen/mente_espejo_jefe.py            → enseña lo que haría
  python3 tools/levelgen/mente_espejo_jefe.py --write    → assets/levels/mente_espejo_jefe.json (no lo sobrescribe si
                                                            existe: puede llevar retoques del usuario; --force)
"""
import argparse
import json
import os
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
OUT = os.path.join(ROOT, 'assets', 'levels', 'mente_espejo_jefe.json')
SRC = os.path.join(ROOT, 'assets', 'levels', 'ruta_del_espejo.json')

W, H = 35, 15
# la zona del Espejo en Ruta del Espejo (columnas 1-based) y sus muros
OZ0, OZ1 = 92, 109
OW0, OW1 = OZ0 - 3, OZ1 + 3                   # 89..112: muro izquierdo, zona, muro derecho
Z0 = 9                                        # la zona, aquí (columnas 9-26)
FLIP = lambda c: Z0 + (OZ1 - c)              # columna de allí → columna de aquí (reflejada)
STONE, FINISH = 4, 11


def build():
    src = json.load(open(SRC, encoding='utf-8'))
    T = src['tiles']
    floor_top, floor = T[13][OW0 - 1], T[14][OW0 - 1]        # (las del borde: el suelo fuera de la arena)
    g = [[0] * W for _ in range(H)]
    for r in range(H):
        g[r][0] = g[r][W - 1] = STONE
    for c in range(W):
        g[0][c] = STONE
        g[13][c], g[14][c] = floor_top, floor
    for oc in range(OW0, OW1 + 1):                            # la arena, reflejada
        c = FLIP(oc)
        for r in range(H):
            g[r][c - 1] = T[r][oc - 1]
    for r in range(9, 13):                                    # la meta, tras el muro de la izquierda
        g[r][1] = g[r][2] = FINISH
    zone = [z for z in src['bossZones'] if z['col'] == OZ0][0]
    ents = []
    for e in src['entities']:
        if e['type'] == 'mirror':
            ents.append({'type': 'mirror_hero', 'col': FLIP(e['col']), 'row': e['row'], 'props': {}})
        elif e['type'] == 'bosswall':
            c0, c1 = FLIP(e['props']['corner']['col']), FLIP(e['col'])
            ents.append({'type': 'bosswall', 'col': c0, 'row': e['row'],
                         'props': {**e['props'], 'corner': {'col': c1, 'row': e['props']['corner']['row']}}})
        elif e['type'] == 'bossglass':
            ents.append({'type': 'bossglass', 'col': FLIP(e['props']['corner']['col']), 'row': e['row'],
                         'props': {'corner': {'col': FLIP(e['col']), 'row': e['props']['corner']['row']},
                                   # (pronto y a menudo, y al pasar a cada fase: el usuario — solo en la última
                                   #  fase salía cuando ya casi estaba muerto —)
                                   'first': 8, 'every': 16, 'phase1': 0.67, 'phase2': 0.34}})
    lvl = {
        'name': 'El otro lado', 'name_en': 'The Other Side', 'width': W, 'height': H,
        'playerStart': [W - 3, 13],
        'tiles': g,
        'entities': ents,
        'foliage': [
            {'type': 'mirror_tear_tall', 'col': 12, 'row': 6, 'plane': 'bg'},
            {'type': 'mirror_tear_wide', 'col': 21, 'row': 3},
            {'type': 'mirror_tear_tall', 'col': 31, 'row': 9, 'plane': 'bg'},
            {'type': 'mirror_tear_small', 'col': 4, 'row': 4, 'sub': 2},
            {'type': 'mirror_tear_small', 'col': 24, 'row': 11, 'sub': 3},
        ],
        'vents': [],
        'bossZones': [{**zone, 'col': Z0, 'music': 'level'}],
        'mirror': True, 'mirrorPlayer': True, 'echo': True, 'light': 'dusk', 'background': 'volcano',
        'time': 'night', 'timeLimit': 600, 'surfaceRow': src.get('surfaceRow', 13),
    }
    return lvl


def to_json(lvl):
    """una fila de casillas por línea (como el editor)"""
    out = ['{']
    keys = [k for k in lvl if k != 'tiles']
    for k in ('name', 'name_en', 'width', 'height', 'playerStart'):
        out.append('  %s: %s,' % (json.dumps(k), json.dumps(lvl[k], ensure_ascii=False, separators=(',', ':'))))
    out.append('  "tiles": [')
    out.append(',\n'.join('    ' + json.dumps(r, separators=(',', ':')) for r in lvl['tiles']))
    out.append('  ],')
    rest = [k for k in keys if k not in ('name', 'name_en', 'width', 'height', 'playerStart')]
    for i, k in enumerate(rest):
        v = lvl[k]
        if isinstance(v, list) and v:
            body = ',\n'.join('    ' + json.dumps(x, ensure_ascii=False, separators=(',', ':')) for x in v)
            txt = '  %s: [\n%s\n  ]' % (json.dumps(k), body)
        else:
            txt = '  %s: %s' % (json.dumps(k), json.dumps(v, ensure_ascii=False, separators=(',', ':')))
        out.append(txt + (',' if i < len(rest) - 1 else ''))
    out.append('}')
    return '\n'.join(out) + '\n'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--write', action='store_true')
    ap.add_argument('--force', action='store_true')
    a = ap.parse_args()
    lvl = build()
    print(f'el otro lado: {W} x {H}, zona {Z0}-{Z0 + OZ1 - OZ0}, {len(lvl["entities"])} entidades: '
          + ', '.join(f'{e["type"]} ({e["col"]},{e["row"]})' for e in lvl['entities']))
    for r in lvl['tiles']: print(''.join('#' if t else '.' for t in r))
    if not a.write:
        print('(sin --write: no se escribe nada)'); return
    if os.path.exists(OUT) and not a.force:
        sys.exit(f'{OUT} ya existe (puede llevar retoques del usuario): --force para rehacerlo')
    open(OUT, 'w', encoding='utf-8').write(to_json(lvl))
    json.load(open(OUT, encoding='utf-8'))
    print('escrito', os.path.relpath(OUT, ROOT))


if __name__ == '__main__':
    main()
