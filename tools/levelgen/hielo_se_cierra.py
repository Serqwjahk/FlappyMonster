#!/usr/bin/env python3
"""Bajo el Hielo (6-4) con EL CAMINO QUE SE CIERRA DETRÁS (docs/design/progression-ideas.md § 9; el usuario, 2026-12-20:
los agujeros se quedan congelados PARA SIEMPRE). Parche de una vez sobre el JSON (el nivel tiene retoques del usuario: no se
reconstruye); se niega a pasar dos veces.
  · Fuera la puerta (125,11), su enlace y su Activador bajo el hielo (137,17: vuelve a ser agua).
  · AGUJEROS QUE SE CONGELAN (`freezehole`) en 13-14, 35-36, 53-54 (nuevo: el hielo de ahí se abre), 94-95, 113-114 y
    134-135: tirarse por uno lo cierra; bajo el hielo hay que salir por otro de delante.
  · Tres tramos con elección: superficie (rápida, enemigos, hielo fino) o bajo el hielo (lenta, más estrellas: 4 nuevas).
  · Un cartel junto al primer agujero.

    python3 tools/levelgen/hielo_se_cierra.py --apply
"""
import json, os, sys
ARGS = sys.argv[1:]
sys.argv = sys.argv[:1]
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import retheme

PATH = os.path.join(HERE, '..', '..', 'assets', 'levels', 'bajo_el_hielo.json')
def tid(raw): return raw % 16 + ((raw >> 17) * 16)


def patch(d):
    ents, T = d['entities'], d['tiles']
    get = lambda c, r: T[r - 1][c - 1]
    def put(c, r, v): T[r - 1][c - 1] = v
    assert not any(e['type'] == 'freezehole' for e in ents), 'ya está puesto'
    door = [e for e in ents if e['type'] == 'door' and (e['col'], e['row']) == (125, 11)]
    assert len(door) == 1
    ents.remove(door[0])
    assert d['links'] == [{'col': 137, 'row': 17, 'to': 1}], d['links']
    d['links'] = []
    assert tid(get(137, 17)) == 14 and tid(get(136, 17)) in (0, 9), (get(137, 17), get(136, 17))
    put(137, 17, get(136, 17))
    # el agujero nuevo (53-54): hielo → agua (como el de al lado, 13-14)
    water = get(13, 12)
    for c in (53, 54):
        assert tid(get(c, 12)) == 30 and tid(get(c, 13)) in (0, 9), c
        put(c, 12, water)
    for c in (13, 35, 53, 94, 113, 134):
        for k in (0, 1): assert tid(get(c + k, 12)) in (0, 9), (c + k)
        ents.append({'col': c, 'row': 12, 'type': 'freezehole', 'props': {'width': 2}})
    for c, r in ((25, 14), (47, 17), (105, 13), (130, 17)):
        assert tid(get(c, r)) in (0, 9) and not any((e['col'], e['row']) == (c, r) for e in ents), (c, r)
        ents.append({'col': c, 'row': r, 'type': 'star'})
    ents.append({'col': 10, 'row': 11, 'type': 'hint', 'props': {'radius': 3, 'text': 'tut.freezehole'}})


if __name__ == '__main__':
    if '--apply' not in ARGS: sys.exit(__doc__)
    d = json.load(open(PATH)); patch(d); retheme.save(PATH, d); print('hecho:', PATH)
