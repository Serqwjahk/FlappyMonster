#!/usr/bin/env python3
"""El Templo del Eco (7-4) con la CAMPANA DEL ECO (docs/design/progression-ideas.md § 7; el usuario, 2026-12-20: «que vuelva
a la campana»). Parche de una vez sobre el JSON (el nivel tiene retoques a mano: no se reconstruye); se niega a pasar dos veces.
  · La Campana junto a la gran puerta (columna 60, fila 45): escucha 22 s.
  · La gran puerta (63,45), en un jugador, se cierra a los 8 s (`soloClose`): su Activador del ala izquierda (8,25) queda
    demasiado lejos para llegar solo; el eco lo golpea mientras esperas. Online se queda abierta, como siempre.
  · Un cartel junto a la campana (solo en un jugador) y el cartel importante de arriba enseña también la campana.

    python3 tools/levelgen/eco_campana.py --apply
"""
import json, os, sys
ARGS = sys.argv[1:]
sys.argv = sys.argv[:1]
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import retheme

PATH = os.path.join(HERE, '..', '..', 'assets', 'levels', 'templo_del_eco.json')


def patch(d):
    ents, T = d['entities'], d['tiles']
    assert not any(e['type'] == 'echobell' for e in ents), 'ya está puesto'
    for c in (58, 60): assert T[45 - 1][c - 1] == 0 and T[46 - 1][c - 1] != 0, c
    door = [e for e in ents if e['type'] == 'door' and (e['col'], e['row']) == (63, 45)]
    assert len(door) == 1
    door[0].setdefault('props', {})['soloClose'] = 8
    ents.append({'col': 60, 'row': 45, 'type': 'echobell', 'props': {'time': 22}})
    ents.append({'col': 58, 'row': 45, 'type': 'hint', 'props': {'radius': 3, 'solo': True, 'text': 'tut.echobell'}})
    sign = [e for e in ents if e['type'] == 'hint' and (e['col'], e['row']) == (45, 12)]
    assert len(sign) == 1
    sign[0]['props']['look'] = [{'col': 63, 'row': 45}, {'col': 60, 'row': 45}]


if __name__ == '__main__':
    d = json.load(open(PATH))
    patch(d)
    if '--apply' in ARGS:
        retheme.save(PATH, d); print('  ' + PATH)
    else:
        print('  (vista: sin --apply no se escribe nada)')
