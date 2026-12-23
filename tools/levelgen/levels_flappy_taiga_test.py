#!/usr/bin/env python3
# tools/levelgen/levels_flappy_taiga_test.py
# La ETAPA DE PRUEBA de la Taiga (docs/design/flappy-zone-4-taiga.md): assets/levels/_flappy_taiga.json, para que el usuario juzgue lo
# nuevo de la zona; no es un nivel de la campaña (empieza por '_'). Se entra por el menú de depuración, con paraguas y jabones para
# probar. Tramos: 1 ramas nevadas, sobre nieve honda; 2 resina en los troncos, huecos justos; 3 la serrería: troncos que caen y
# sierras; 4 todo junto. Escribe SOLO ese archivo.
#   python3 tools/levelgen/levels_flappy_taiga_test.py
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from flappy_lib import write, ent, H

GAPS = [(21, 4, 4), (29, 6, 4), (37, 4, 4), (45, 6, 4), (53, 5, 4)]                                   # 1 ramas
GAPS += [(65, 5, 4), (72, 3, 4), (79, 6, 4), (86, 4, 4), (93, 6, 4), (100, 3, 4)]                     # 2 resina
GAPS += [(113, 5, 4), (122, 4, 4), (131, 6, 4), (141, 4, 4), (150, 5, 4)]                             # 3 la serrería
GAPS += [(162, 4, 4), (171, 6, 4), (180, 4, 4), (189, 5, 4)]                                          # 4 todo junto
BY_COL = {c: (top, h) for c, top, h in GAPS}


def branch(c, row, side='right'):
    """una rama en la fila `row`, pegada al tronco de la columna c (a su izquierda; side='left': a su derecha)"""
    top, _ = BY_COL[c]
    assert row < top, ('la rama no toca el tronco de arriba', c, row)
    return ent('snowbranch', c - 2 if side == 'right' else c + 1, row, side=side)


def resin(c, where, rows=3):
    """resina en la cara de delante del tronco c: 'up' encima del hueco, 'down' debajo"""
    top, h = BY_COL[c]
    r = top - rows if where == 'up' else top + h
    assert r >= 1 and r + rows - 1 <= H, ('la resina se sale', c, where)
    return ent('resin', c - 1, r, rows=rows, side='right')


def log(c, **p): return ent('logchute', c, 1, **p)
def saw(c, row, tiles, axis='v', **p): return ent('sawblade', c, row, axis=axis, tiles=tiles, **p)


ents = [branch(21, 2), branch(29, 3), branch(29, 2, 'left'), branch(37, 2), branch(45, 4), branch(45, 2, 'left'), branch(53, 3)]
ents += [resin(65, 'down'), resin(72, 'down', 4), resin(79, 'up', 4), resin(86, 'down', 3), resin(86, 'up', 3), resin(93, 'up', 5),
         resin(100, 'down', 4)]
ents += [log(117), saw(126, 2, 8), log(135, first=0.7), log(138, first=1.9), saw(145, 3, 7, first=1.0)]
ents += [branch(162, 2), log(166, first=0.5), resin(171, 'up', 3), branch(171, 2, 'left'), saw(176, 3, 7), resin(180, 'down', 3), log(184), branch(189, 3)]
ents += [ent('flapcharge', c, r) for c, r in [(37, 6), (72, 4), (100, 4), (131, 8), (171, 8)]]
ents += [ent('apple', c, r) for c, r in [(59, 5), (107, 5), (156, 5)]]
write('assets/levels/_flappy_taiga.json', "Taiga de prueba", "Test taiga", 205, GAPS, entities=ents, background='taiga', mud='snow')
