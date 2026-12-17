#!/usr/bin/env python3
# tools/levelgen/arenas/make_escalas.py → escalas.json: cada ENEMIGO y TRAMPA (los que llevan la prop `scale` de la Mente
# del Espejo — docs/design/mente-del-espejo.md —) a tres tamaños, ×0,6, ×1 y ×1,8, cada uno en su cubículo, para ver
# si el dibujo y la caja de golpes van juntos (lo que lanzan, las cadenas, el fuego... también):
#   python3 tools/levelgen/arenas/make_escalas.py
#   tools/tests/run.sh level_shots HITBOX=1 SCALE=0.5 -- tools/levelgen/arenas/escalas.json
# La lista sale de docs/reference/entities.md (la escribe el juego): un tipo nuevo entra solo.
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
CELL_W, ROW_H = 9, 9
SCALES = (0.6, 1.0, 1.8)


def types():
    out, cat = [], None
    for line in open(os.path.join(ROOT, 'docs', 'reference', 'entities.md'), encoding='utf-8'):
        m = re.match(r'^## (.+)$', line)
        if m: cat = m.group(1).strip()
        m = re.match(r'^\| `([^`]+)` \|[^|]*\|[^|]*\|([^|]*)\|', line)
        if m and cat in ('Enemigos', 'Trampas'):
            out.append((m.group(1), 'ceiling only' in m.group(2)))
    return out


def main():
    ts = types()
    W = CELL_W * len(SCALES) * 4 + 2
    rows_n = (len(ts) + 3) // 4
    H = ROW_H * rows_n + 2
    g = [[0] * W for _ in range(H)]
    for c in range(W): g[0][c] = g[H - 1][c] = 4
    for r in range(H): g[r][0] = g[r][W - 1] = 4
    ents = []
    for i, (t, ceiling) in enumerate(ts):
        br, bc = i // 4, (i % 4) * CELL_W * len(SCALES)
        top = 1 + br * ROW_H                      # (fila del techo de la franja, 0-based)
        floor = top + ROW_H - 1
        for c in range(bc + 1, bc + 1 + CELL_W * len(SCALES)):
            g[floor][c] = 1
            g[top][c] = 1
        for k, s in enumerate(SCALES):
            c0 = bc + 1 + k * CELL_W
            for r in range(top, floor + 1): g[r][c0] = 1          # (paredes entre cubículos)
            col = c0 + CELL_W // 2 + 1
            row = (top + 2) if ceiling else floor                 # (1-based: la fila de encima del suelo)
            p = {'pauses': False, 'patrol': False, 'movement': 'static'}
            if s != 1.0: p['scale'] = s
            ents.append({'type': t, 'col': col, 'row': row, 'props': p})
    lvl = {'name': 'escalas', 'width': W, 'height': H, 'playerStart': [2, 2],
           'tiles': g, 'entities': ents, 'foliage': [], 'vents': [], 'peaceful': True}
    out = os.path.join(HERE, 'escalas.json')
    json.dump(lvl, open(out, 'w'), separators=(',', ':'))
    print(f'{out}: {len(ts)} tipos × {len(SCALES)} tamaños, {W}x{H}')


if __name__ == '__main__':
    main()
