#!/usr/bin/env python3
"""LÍNEA DE MONTAJE, segundo nivel secreto de la Fortaleza (docs/gameplay/puzzle-rooms.md; plan: docs/design/puzzle-rooms-plan-3.md,
tarea 2): cinco salas para el Gummy del camino. Se abre al terminar La Prensa Abandonada. El Gummy va por arriba (filas 2-7, su
suelo es la fila 8) y el jugador por abajo (filas 9-11, suelo en la 12; en los FOSOS, en la 13).
  1  prepararlo todo antes: un trampolín y una reja
  2  una cinta en contra, y dos rejas a la vez: una caja en una placa y el jugador en la otra
  3  el Aplastador, de puente
  4  andar con él: esconderle los pinchos por turnos, sin pisar la placa de en medio
  5  todo junto
La solución de cada sala la ejecuta tools/tests/puzzle_rules (linea_1..5); que sin ella no se llega, level_solve.

    python3 tools/levelgen/linea_de_montaje.py          escribe assets/levels/linea_de_montaje.json (¡pisa lo que haya!)
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from lib import DROP, FINISH, SOLID, Level

PATH = os.path.join(HERE, '..', '..', 'assets', 'levels', 'linea_de_montaje.json')
SW_OFF = 14
WIDTHS = (24, 26, 24, 26, 32)
W, H = sum(WIDTHS) + 6, 15


def build():
    L = Level('Línea de Montaje', W, H, (3, 11))
    L.rect(1, 1, W, 1); L.rect(1, 12, W, H); L.rect(1, 1, 1, H); L.rect(W, 1, W, H)
    L.rect(1, 8, W, 8, SOLID)                                                 # (el suelo del Gummy, techo del jugador)
    links, rooms, ident, off = [], [], [0], [0]
    # (columnas de la sala en curso: `off` = lo que hay que sumarles)
    def rect(c0, r0, c1, r1, v=SOLID): L.rect(off[0] + c0, r0, off[0] + c1, r1, v)
    def ent(typ, c, r, **props): return L.ent(typ, off[0] + c, r, **props)
    def loose(typ, c, r, **props):                                            # (sin fuente: con SU id; sin él obedecería a la 1)
        ident[0] += 1
        ent(typ, c, r, id=ident[0], **props)
    def driven(source, typ, c, r, **props):                                   # (algo que mueve la fuente de esa casilla)
        ident[0] += 1
        ent(typ, c, r, id=ident[0], **props)
        links.append({'col': off[0] + source[0], 'row': source[1], 'to': ident[0]})
    def switch(c): rect(c, 9, c, 9, SW_OFF); return (c, 9)
    def plate(c, mode='hold'): ent('plate', c, 11, mode=mode); return (c, 11)
    def pop(c): rect(c, 8, c, 8, 0); ent('popblock', c, 8, item='trampoline', power=1.5)
    def gate(source, c, stay):                                                # (una reja en el pasillo del Gummy, colgada de piedra)
        rect(c, 2, c, 5)
        driven(source, 'door', c, 7, width=1, height=2, stay=stay)
    def belt(source, c0, c1):
        rect(c0, 8, c1, 8, 0)
        driven(source, 'conveyor', c0, 8, corner={'col': off[0] + c1, 'row': 8}, dir=-1, speed=160)
    def pit(c0, c1, gap, ledge):                                              # (el foso del Aplastador, con su repisa y el hueco de arriba)
        rect(c0, 12, c1, 12, 0); rect(gap, 8, gap, 8, 0)
        rect(ledge, 11, gap - 1, 11, DROP)
        loose('crusher', 8, 10, dir='up')
    def room(goal, release):
        n = len(rooms) + 1
        off[0] = sum(WIDTHS[:n - 1])
        w = WIDTHS[n - 1]
        rooms.append({'id': n, 'col': off[0] + 1, 'row': 1, 'w': w, 'h': H, 'entry': [off[0] + 3, 11]})
        rect(w, 2, w, 8)
        ent('roomreset', 2, 11)
        driven(switch(release), 'trailgummy', 3, 7, dir='right')
        ent('burrow', *goal)
        driven(goal, 'door', w, 11, width=1, height=3, stay=True)
        # (enseña la madriguera, no la solución)
        ent('hint', 6, 11, important=True, text='puzzle.line_%d' % n, radius=1, lookTime=1.6, look=[{'col': off[0] + goal[0], 'row': goal[1]}])

    # 1 ─ prepararlo todo antes
    room((21, 7), 5)
    pop(8); rect(9, 8, 10, 8, 0)
    gate(switch(14), 16, True)

    # 2 ─ un peso y tú
    room((24, 7), 5)
    belt(switch(10), 8, 13)
    ent('smallbox', 12, 11)
    gate(plate(17), 17, False); gate(plate(9), 18, False)

    # 3 ─ de puente
    room((20, 7), 4)
    pit(7, 19, 13, 7)

    # 4 ─ andar con él
    room((23, 7), 5)
    driven(plate(9), 'popspikes', 9, 7)
    driven(plate(12, 'latch'), 'popspikes', 18, 7, out=False)
    driven(plate(15), 'popspikes', 15, 7)

    # 5 ─ todo junto
    room((15, 5), 4)
    pit(7, 17, 11, 7)
    rect(14, 6, 25, 6)
    belt(switch(21), 20, 24)
    pop(27)
    driven(switch(24), 'turnarrow', 31, 7, dir='right')
    driven(plate(19), 'popspikes', 19, 5)

    # la nave por dentro: pared del fondo (solo dibujo) con un ventanal cada ocho columnas
    for r in rooms:
        c0, c1 = r['col'], r['col'] + r['w'] - 1
        for c in range(c0, c1 + 1):
            for f in range(2, H):
                window = 3 <= f <= 4 and (c - c0) % 8 in (4, 5, 6)
                if not window: L.set_bg(c, f, SOLID)
    for c in range(rooms[-1]['col'] + rooms[-1]['w'], W + 1):
        for f in range(2, H): L.set_bg(c, f, SOLID)

    # el final
    L.rect(W - 5, 2, W - 1, 8)
    for r in (9, 10, 11): L.set(W - 2, r, FINISH)
    L.extra.update(name_en='Assembly Line', background='fortress', modes=[], music='fortaleza_2', parTime=330, timeLimit=1800, links=links, rooms=rooms)
    return L


if __name__ == '__main__':
    lv = build()
    warn = lv.check()
    if warn: sys.exit('\n'.join(warn))
    open(PATH, 'w').write(lv.to_json())
    print('hecho:', os.path.relpath(PATH))
