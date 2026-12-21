#!/usr/bin/env python3
"""Caldera Roja (8-2): LA SALA ESCONDIDA, AL OTRO EXTREMO DEL LAGO (docs/design/progression-ideas.md § 11; el usuario,
2026-12-21: «debería estar más lejos» y «que tenga su propia forma de subir arriba»). Parche de una vez sobre el JSON.
  · La sala de la izquierda vuelve a ser roca. La nueva: bajo la orilla DERECHA del lago de abajo (se bucea por debajo).
  · El nivel gana N columnas detrás de la 69: ahí cabe su pozo de géiseres, que sale justo antes de la Boca por una
    plataforma de un solo sentido (desde arriba no se baja a la sala).
  · Lo que había en la sala (casco, vida, manzana, estrellas, el Gummy del usuario) se muda: mismo sitio en la lista.

    python3 tools/levelgen/caldera_sala_derecha.py --apply
"""
import os, sys
ARGS = sys.argv[1:]
sys.argv = sys.argv[:1]
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import json, retheme

PATH = os.path.join(HERE, '..', '..', 'assets', 'levels', 'caldera_roja.json')
def enc(i): return i % 16 + (i // 16) * 2 ** 17
ROCK, LAVA, ONEWAY, DROP = enc(38), 3, 2, 10
CUT, N = 69, 10                       # (columnas nuevas: CUT + 1 … CUT + N)


def patch(d):
    ents, T = d['entities'], d['tiles']
    assert d['width'] == 140, 'ya está puesto'
    # la sala vieja: roca otra vez
    for r in range(30, 39):
        for c in range(3, 22):
            if (r <= 33 and c <= 9) or r >= 34: T[r - 1][c - 1] = ROCK
    # columnas nuevas: como la 69; todo lo de la derecha, N más allá
    for row in T: row[CUT:CUT] = [row[CUT - 1]] * N
    for row in d['bgTiles']: row[CUT:CUT] = [0] * N
    d['width'] += N
    def shift(o):
        if isinstance(o, list): [shift(x) for x in o]
        elif isinstance(o, dict):
            if isinstance(o.get('col'), (int, float)) and o['col'] > CUT: o['col'] += N
            for v in o.values(): shift(v)
    for k in ('entities', 'foliage', 'vents', 'links', 'fakeLooks'): shift(d.get(k) or [])

    def rect(c0, r0, c1, r1, v, was=ROCK):
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                assert T[r - 1][c - 1] == was, (c, r, T[r - 1][c - 1])
                T[r - 1][c - 1] = v
    rect(57, 37, 62, 38, LAVA)                                     # bajo la orilla, hasta la poza
    rect(61, 35, 66, 36, 0); rect(67, 30, 75, 36, 0)               # pasillo y sala
    rect(76, 13, 77, 35, 0)                                        # el pozo: géiser, plataforma, géiser…
    for r in (28, 20): rect(76, r, 77, r, ONEWAY, 0)
    rect(76, 12, 77, 12, ONEWAY)
    rect(67, 34, 68, 34, DROP, 0); rect(71, 32, 75, 32, DROP, 0)

    def move(ty, frm, to):
        f = [e for e in ents if e['type'] == ty and (e['col'], e['row']) == frm]
        assert len(f) == 1, (ty, frm)
        f[0]['col'], f[0]['row'] = to
    move('helmet', (7, 36), (71, 36)); move('apple', (9, 36), (73, 36)); move('extralife', (8, 31), (74, 31))
    move('gummy_magma', (13, 36), (65, 36))
    for a, b in (((3, 33), (67, 33)), ((4, 31), (69, 31)), ((6, 31), (72, 31)), ((4, 36), (69, 36)), ((11, 36), (75, 36))): move('star', a, b)
    for c, r in ((76, 35), (77, 27), (76, 19)): ents.append({'col': c, 'row': r, 'type': 'geyser', 'props': {'height': 6}})


if __name__ == '__main__':
    d = json.load(open(PATH, encoding='utf-8'))
    patch(d)
    if '--apply' in ARGS: retheme.save(PATH, d); print('guardado')
