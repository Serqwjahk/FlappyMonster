#!/usr/bin/env python3
"""El Templo de los Pesos (3-3) con los ESCARABAJOS COMO HERRAMIENTA (docs/design/progression-ideas.md § 6; el usuario,
2026-12-20: se quedan los Activadores, las puertas y lo de siempre, y la embestida del Escarabajo abre partes que hacen falta).
Parche de una vez sobre el JSON (el nivel tiene retoques generales: no se reconstruye); se niega a pasar dos veces.
  · Ala de la balanza: la puerta de R0 a R1 (columna 39, filas 27-29) es un MURO AGRIETADO; el Saltarín de R0 pasa a ser un
    Escarabajo: atráelo, ponte contra el muro y apártate cuando embista.
  · Ala de los túneles: la columna de 3 cajas de la columna 127 (filas 36-38) es un muro agrietado: el Escarabajo de esa sala
    tiene que embestirlo (lanzado ya no vale).
  · Los Escarabajos reaparecen si mueren (a los 6 s): nunca se queda cerrado.

    python3 tools/levelgen/templo_embestidas.py --apply
"""
import json, os, sys
ARGS = sys.argv[1:]
sys.argv = sys.argv[:1]
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import retheme

PATH = os.path.join(HERE, '..', '..', 'assets', 'levels', 'templo_de_los_pesos.json')


def patch(d):
    ents, T = d['entities'], d['tiles']
    assert not any(e['type'] == 'crackwall' for e in ents), 'ya está puesto'
    for c, r0, r1 in ((39, 27, 29), (127, 36, 38)):
        for r in range(r0, r1 + 1): assert T[r - 1][c - 1] == 0, (c, r)
    boxes = [e for e in ents if e['type'] == 'box' and e['col'] == 127]
    assert len(boxes) == 3
    hop = [e for e in ents if e['type'] == 'hopper' and (e['col'], e['row']) == (43, 29)]
    assert len(hop) == 1
    ents[:] = [e for e in ents if e not in boxes and e not in hop]
    wall = lambda c, r: ents.append({'col': c, 'row': r, 'type': 'crackwall', 'props': {'breakBy': 'ram', 'rows': 3}})
    wall(39, 29); wall(127, 38)
    ents.append({'col': 46, 'row': 29, 'type': 'beetle', 'props': {'patrol': {'left': 41, 'right': 51}, 'respawn': 6}})
    for e in ents:
        if e['type'] == 'beetle' and (e['col'], e['row']) == (119, 38): e.setdefault('props', {})['respawn'] = 6
    ents.append({'col': 52, 'row': 29, 'type': 'hint', 'props': {'radius': 3, 'text': 'tut.temple_ram'}})


if __name__ == '__main__':
    if '--apply' not in ARGS: sys.exit(__doc__)
    d = json.load(open(PATH)); patch(d); retheme.save(PATH, d); print('hecho:', PATH)
