#!/usr/bin/env python3
"""La Senda del Dosel sin el PUENTE que desaparecía (el usuario, 2026-12-20: en el editor había tablones que al jugar
desaparecían — `soloclear` — y lo que estaba encima se caía; «cosas sin sentido»). Parche de una vez sobre el JSON, encima
de los retoques del usuario; se niega a pasar dos veces.
  · Fuera el puente (fila 18, 140-146 y 150-156) y el área `soloclear`: el barranco no tiene puente en ningún modo (online
    también se cruza por la rama, con la semilla).
  · Fuera los dos Crabbies que el usuario puso sobre el puente (143,17 y 153,17): quedaban en el aire sobre el barranco.

    python3 tools/levelgen/dosel_sin_puente.py --apply
"""
import json, os, sys
ARGS = sys.argv[1:]
sys.argv = sys.argv[:1]
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import retheme

PATH = os.path.join(HERE, '..', '..', 'assets', 'levels', 'senda_del_dosel.json')
JPLAT = 43 % 16 + (43 // 16) * 2 ** 17


def patch(d):
    ents, T = d['entities'], d['tiles']
    sc = [e for e in ents if e['type'] == 'soloclear']
    assert len(sc) == 1, 'ya está quitado'
    on_bridge = [e for e in ents if e['type'] == 'crabby_jungle' and (e['col'], e['row']) in ((143, 17), (153, 17))]
    assert len(on_bridge) == 2
    ents[:] = [e for e in ents if e not in sc and e not in on_bridge]
    for c in list(range(140, 147)) + list(range(150, 157)):
        assert T[18 - 1][c - 1] == JPLAT, c
        T[18 - 1][c - 1] = 0


if __name__ == '__main__':
    if '--apply' not in ARGS: sys.exit(__doc__)
    d = json.load(open(PATH)); patch(d); retheme.save(PATH, d); print('hecho:', PATH)
