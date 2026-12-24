#!/usr/bin/env python3
"""PRUEBA: EL GUMMY DEL CAMINO (docs/gameplay/puzzle-rooms.md; plan: docs/design/puzzle-rooms-plan-2.md, tarea 6): tres salas de
puzle seguidas. Fuera de la historia y de los modos en línea; está en Juego Libre. Dos pasillos: el del Gummy, arriba (filas
2-7), y el del jugador, abajo (filas 9-11); la fila 8 los separa y en ella están los Bloques sorpresa, que se golpean desde abajo.
  1 (columnas 1-22)   preparar y soltar: un hueco y un trampolín
  2 (columnas 23-46)  perder un Gummy para abrirse camino: pisa la placa de la puerta y cae por el hueco
  3 (columnas 47-70)  ida y vuelta: la Flecha lo devuelve por encima de la repisa, y alguien tiene que esconderle los pinchos
La solución de cada sala la ejecuta tools/tests/puzzle_rules (gummy_1..3); que sin ella no se llega, level_solve.

    python3 tools/levelgen/prueba_gummy_camino.py          escribe assets/levels/prueba_gummy_camino.json (¡pisa lo que haya!)
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from lib import FINISH, SOLID, Level

PATH = os.path.join(HERE, '..', '..', 'assets', 'levels', 'prueba_gummy_camino.json')
SW_OFF = 14
W, H = 76, 13


def build():
    L = Level('Prueba: el Gummy del camino', W, H, (3, 11))
    L.rect(1, 1, W, 1); L.rect(1, 12, W, 13); L.rect(1, 1, 1, H); L.rect(W, 1, W, H)
    L.rect(1, 8, W, 8, SOLID)                                                 # (el suelo del Gummy, techo del jugador)
    for c0, c1 in ((22, 22), (46, 46), (70, 75)): L.rect(c0, 2, c1, 8, SOLID)
    links, rooms, ident = [], [], [0]

    def driven(source, typ, c, r, **props):                                   # (algo que mueve la fuente de esa casilla)
        ident[0] += 1
        L.ent(typ, c, r, id=ident[0], **props)
        links.append({'col': source[0], 'row': source[1], 'to': ident[0]})
    def switch(c, r): L.set(c, r, SW_OFF); return (c, r)
    def plate(c, r, mode): L.ent('plate', c, r, mode=mode); return (c, r)
    def pop(c): L.set(c, 8, 0); L.ent('popblock', c, 8, item='trampoline', power=1.5)
    def door(source, c): driven(source, 'door', c, 11, width=1, height=3, stay=True)
    def room(n, c0, c1, gummy, release, goal):
        rooms.append({'id': n, 'col': c0, 'row': 1, 'w': c1 - c0 + 1, 'h': H, 'entry': [c0 + 2, 11]})
        L.ent('roomreset', c0 + 1, 11)
        driven(switch(*release), 'trailgummy', *gummy, dir='right')
        L.ent('burrow', *goal)
        door(goal, c1)
        # (enseña la madriguera, no la solución)
        L.ent('hint', c0 + 6, 11, important=True, text='puzzle.trail_%d' % n, radius=1, lookTime=1.6, look=[{'col': goal[0], 'row': goal[1]}])

    # 1 ─ preparar y soltar
    room(1, 1, 22, (3, 7), (5, 9), (19, 7))
    pop(9); L.rect(10, 8, 11, 8, 0)

    # 2 ─ perder uno
    room(2, 23, 46, (25, 7), (27, 9), (44, 7))
    door(plate(30, 7, 'latch'), 33)
    pop(36); L.rect(37, 8, 38, 8, 0)
    driven(switch(40, 9), 'popspikes', 42, 7)

    # 3 ─ ida y vuelta
    room(3, 47, 70, (49, 7), (51, 9), (53, 5))
    L.rect(52, 6, 63, 6, SOLID)
    pop(65)
    driven(switch(62, 9), 'turnarrow', 69, 7, dir='right')
    driven(plate(57, 11, 'hold'), 'popspikes', 57, 5)
    for r in (9, 10, 11): L.set(74, r, FINISH)

    L.extra.update(name_en='Test: the trail Gummy', background='fortress', modes=[], links=links, rooms=rooms)
    return L


if __name__ == '__main__':
    lv = build()
    warn = lv.check()
    if warn: sys.exit('\n'.join(warn))
    open(PATH, 'w').write(lv.to_json())
    print('hecho:', os.path.relpath(PATH))
