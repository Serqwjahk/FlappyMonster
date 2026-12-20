#!/usr/bin/env python3
"""El Cañón Trampolines (2-3) con el CRABBY LADRÓN (docs/design/progression-ideas.md § 5; el usuario, 2026-12-20): fuera la
llave, su puerta, el Activador y el muro rojo; la meta, UN solo bloque (lo que un Crabby puede llevar). Parche de una vez
sobre el JSON que el usuario terminó a mano: no reconstruye nada y se niega a pasar dos veces.

    python3 tools/levelgen/canon_ladron.py --apply
"""
import json, os, sys
ARGS = sys.argv[1:]
sys.argv = sys.argv[:1]
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import retheme

PATH = os.path.join(HERE, '..', '..', 'assets', 'levels', 'canon_trampolines.json')
ROCK, OFF, FINISH, SWITCH = 262147, 131083, 11, 14


def pts(*cells): return [{'col': c, 'row': r} for c, r in cells]


def patch(d):
    T, ents = d['tiles'], d['entities']
    assert not any(e['type'] == 'flagthief' for e in ents), 'ya está puesto'
    cell = lambda c, r: T[r - 1][c - 1]
    def put(c, r, v): T[r - 1][c - 1] = v
    for c in (115, 116):
        for r in (12, 13, 14):
            assert cell(c, r) == FINISH, (c, r, cell(c, r)); put(c, r, ROCK if r == 14 else 0)
    put(115, 13, FINISH)
    for r in range(10, 14):
        assert cell(113, r) == OFF; put(113, r, 0)
    assert cell(115, 6) == SWITCH; put(115, 6, 0)
    ents[:] = [e for e in ents if e['type'] not in ('door', 'key')]
    ent = lambda t, c, r, **p: ents.append(dict(col=c, row=r, type=t, **({'props': p} if p else {})))
    # lo que escondían: una sorpresa en su arena y un premio en la cámara de la llave (se entra con el trampolín de 112)
    ent('star', 103, 16)
    for c in (114, 116): ent('star', c, 7)
    ent('apple', 115, 8)
    ent('flagthief', 12, 17,
        stage1=pts((37, 17), (32, 17), (42, 17)),          # entre los trampolines de 30 y 43
        stage2=pts((62, 16), (58, 16), (68, 16)),          # bajo el tejado que se rompe (60-64) o se baja (65-68)
        stage3=pts((109, 15), (98, 15), (115, 13)))        # bajo las plataformas de 93-96 y de 100-107
    # un trampolín para subir a ese tejado; el Saltarín que andaba por ahí, a su derecha
    ent('trampoline', 55, 16)
    for e in ents:
        if e['type'] == 'hopper' and e['col'] == 57: e['props'] = {'patrol': {'left': 56, 'right': 63}}
    ent('hint', 33, 17, solo=True, radius=3, text='tut.thief_up')
    ent('hint', 118, 13, solo=True, radius=3, text='tut.thief_gone')
    busy = {(e['col'], e['row']) for e in ents if e['type'] in ('hint', 'trampoline')}
    d['foliage'] = [f for f in d['foliage'] if (f['col'], f['row']) not in busy]


if __name__ == '__main__':
    if '--apply' not in ARGS: sys.exit(__doc__)
    d = json.load(open(PATH)); patch(d); retheme.save(PATH, d); print('hecho:', PATH)
