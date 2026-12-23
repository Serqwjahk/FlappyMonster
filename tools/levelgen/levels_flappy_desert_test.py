#!/usr/bin/env python3
# tools/levelgen/levels_flappy_desert_test.py
# La ETAPA DE PRUEBA del Desierto (docs/design/flappy-zone-3-desert.md): assets/levels/_flappy_desierto.json, para que el usuario
# juzgue lo nuevo de la zona; no es un nivel de la campaña (empieza por '_'). Se entra por el menú de depuración, con gafas y
# anclas para probar. Tramos: 1 cortinas de arena entre columnas, sobre arenas movedizas; 2 espejismos: columnas que parecen
# enteras y tienen el hueco tapado por un trozo falso, columnas falsas en medio, cargas falsas; 3 la tormenta: rachas a la derecha
# y luego hacia arriba; 4 todo junto. Escribe SOLO ese archivo.
#   python3 tools/levelgen/levels_flappy_desert_test.py
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from flappy_lib import write, ent, H

GAPS = [(20, 5, 4), (28, 3, 4), (36, 6, 4), (44, 3, 4), (52, 5, 4)]                                   # 1 cortinas
GAPS += [(64, 4, 4), (71, 6, 4), (78, 3, 4), (92, 5, 4), (99, 2, 4)]                                  # 2 espejismos
GAPS += [(114, 4, 4), (122, 6, 4), (130, 3, 4), (142, 5, 4), (150, 3, 4)]                             # 3 la tormenta
GAPS += [(166, 5, 4), (174, 3, 4), (182, 6, 4), (190, 4, 4)]                                          # 4 todo junto


def fake(col, row, rows): return ent('mirage', col, row, look='pillar', rows=rows)
def lie(col, row): return ent('mirage', col, row, look='charge')
def plug(i): c, top, h = GAPS[i]; return fake(c, top, h)          # (el hueco de verdad, tapado: la columna parece entera)
def storm(c0, c1, **p): return ent('sandstorm', c0, 1, corner={'col': c1, 'row': H}, **p)


ents = [ent('sandfall', c, 1, **p) for c, p in [(24, {}), (32, {'first': 1.0}), (40, {'cols': 3}), (48, {'cols': 3, 'first': 2.0})]]
ents += [plug(6), fake(82, 1, H), fake(85, 1, 6), plug(8), fake(95, 5, 7), plug(9)]
ents += [lie(75, 2), lie(88, 9), lie(103, 9)]
ents += [storm(108, 134), storm(137, 154, dir_right=False, dir_up=True, power=0.6)]
ents += [storm(160, 192), ent('sandfall', 170, 1, cols=2), fake(178, 1, H), plug(17), lie(186, 9)]
ents += [ent('flapcharge', c, r) for c, r in [(36, 7), (71, 7), (99, 3), (130, 4), (182, 7)]]
ents += [ent('apple', c, r) for c, r in [(57, 5), (106, 5), (156, 5)]]
write('assets/levels/_flappy_desierto.json', "Desierto de prueba", "Test desert", 206, GAPS, entities=ents, background='desert', mud='sand')
