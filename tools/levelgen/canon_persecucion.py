#!/usr/bin/env python3
"""El Cañón Trampolines (2-3), segunda vuelta del Crabby ladrón (el usuario, 2026-12-20): espera EN LA META, y al llegar a
ella la roba y huye por un TRAMO NUEVO (columnas 120-224) tras la antigua pared del final. Lo de antes se queda como estaba.
Parche de una vez sobre el JSON: se niega a pasar dos veces. Online la meta sigue en la columna 115.

    python3 tools/levelgen/canon_persecucion.py --apply

Dos caminos todo el rato: abajo (por donde corre él) y arriba (losas y trampolines), desde donde se le cae encima.
"""
import json, os, sys
ARGS = sys.argv[1:]
sys.argv = sys.argv[:1]
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import retheme

PATH = os.path.join(HERE, '..', '..', 'assets', 'levels', 'canon_trampolines.json')
WALL, DEEP, SAND, SLAB, DROP, BRICK, SPIKES = 4, 1, 262147, 2, 10, 12, 73728
W = 224
# (desde, hasta, fila donde se está de pie); lo que falta = foso de pinchos
GROUND = [(120, 126, 13), (132, 136, 15), (137, 138, 12), (142, 160, 15), (161, 163, 12), (176, 194, 14), (195, 196, 11),
          (205, 211, 15), (212, 214, 11), (215, 223, 15)]
# losas (desde, hasta, fila, material)
PLATS = [(128, 130, 15, SLAB), (141, 145, 8, SLAB), (148, 154, 10, SLAB), (158, 160, 9, SLAB),
         (166, 168, 14, SLAB), (171, 173, 12, SLAB), (165, 168, 8, SLAB), (172, 174, 8, SLAB),
         (179, 180, 9, DROP), (181, 189, 9, BRICK), (190, 191, 9, DROP),
         (198, 199, 13, SLAB), (202, 203, 13, SLAB), (195, 197, 8, SLAB), (200, 202, 8, SLAB), (205, 206, 8, SLAB),
         (209, 211, 7, DROP), (215, 217, 7, DROP)]


def pts(*cells): return [{'col': c, 'row': r} for c, r in cells]


def patch(d):
    assert d['width'] == 120, 'ya está alargado'
    T, ents = d['tiles'], d['entities']
    for r, row in enumerate(T, 1):
        row[119] = WALL if r == 1 else DEEP if r < 10 else 0
        row += [WALL if r == 1 else 0] * (W - 120)
        row[W - 1] = WALL
    for row in d['bgTiles']: row += [0] * (W - len(row))
    d['width'] = W
    top = {c: st + 1 for a, b, st in GROUND for c in range(a, b + 1)}
    for c in range(120, W):
        t = top.get(c, 19)
        if c not in top: T[17][c - 1] = SPIKES
        for r in range(t, 21): T[r - 1][c - 1] = SAND if r < max(t + 3, 18) + (c * 7 // 5) % 2 else DEEP
    for a, b, r, m in PLATS:
        for c in range(a, b + 1): T[r - 1][c - 1] = m
    ents[:] = [e for e in ents if e['type'] not in ('flagthief', 'hint')]
    ent = lambda t, c, r, **p: ents.append(dict(col=c, row=r, type=t, **({'props': p} if p else {})))
    ent('flagthief', 115, 13,
        stage1=pts((151, 15), (146, 15), (156, 15)),
        stage2=pts((185, 14), (180, 14), (190, 14)),
        stage3=pts((213, 11), (209, 15), (218, 15)))
    ent('hint', 124, 13, solo=True, radius=3, text='tut.thief_up')
    for c, r in ((121, 13), (162, 12), (206, 15)): ent('checkpoint', c, r)
    for c, r in ((137, 12), (143, 15), (159, 15), (172, 11), (177, 14), (193, 14), (208 - 1, 15), (221, 15)): ent('trampoline', c, r)
    ent('crabby', 134, 15, patrol={'left': 132, 'right': 136})
    ent('gummy', 149, 15); ent('gummy', 187, 14)
    ent('crabby', 151, 9, patrol={'left': 148, 'right': 154})
    for c, r in ((129, 12), (143, 6), (167, 6), (173, 6), (201, 6), (213, 5)): ent('star', c, r)
    ent('apple', 195, 11)
    F = d['foliage']
    def deco(t, c, r, **p): F.append({'col': c, 'row': r, 'type': t, 'props': dict(layer='back', **p)})
    deco('palmtree', 126, 13); deco('coconut_palm', 135, 15); deco('twin_palm', 149, 15); deco('palmtree', 157, 15, flip=True)
    deco('young_palm', 163, 12); deco('coconut_palm', 182, 14); deco('palmtree', 188, 14); deco('young_palm', 195, 11, flip=True)
    deco('palmtree', 210, 15); deco('coconut_palm', 219, 15, flip=True)
    for i, (c, r) in enumerate(((122, 13), (133, 15), (145, 15), (154, 15), (179, 14), (191, 14), (211, 15), (216, 15), (223, 15))):
        F.append({'col': c, 'row': r, 'sub': 3, 'type': ('shell', 'starfish', 'pineapple')[i % 3], 'props': {'layer': 'back'}})


if __name__ == '__main__':
    if '--apply' not in ARGS: sys.exit(__doc__)
    d = json.load(open(PATH)); patch(d); retheme.save(PATH, d); print('hecho:', PATH)
