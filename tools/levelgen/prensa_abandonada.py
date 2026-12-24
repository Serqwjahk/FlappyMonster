#!/usr/bin/env python3
"""LA PRENSA ABANDONADA, nivel secreto de la Fortaleza (docs/gameplay/puzzle-rooms.md; plan: docs/design/puzzle-rooms-plan-3.md,
tarea 1): cinco salas para el Aplastador. Se llega por la salida secreta de la Cantera Dinamita.
  1  bajarlo una casilla y lanzarlo por debajo del pilar
  2  también PESA: llevarlo por la repisa, sobre la lava, hasta la placa
  3  el lanzamiento lleva el peso adonde no se le puede empujar
  4  uno le abre el camino al otro (el Activador del segundo está en el piso de arriba)
  5  un Activador para dos Aplastadores: se usa dos veces
La solución de cada sala la ejecuta tools/tests/puzzle_rules (prensa_1..5); que sin ella no se llega, level_solve.

    python3 tools/levelgen/prensa_abandonada.py          escribe assets/levels/prensa_abandonada.json (¡pisa lo que haya!)
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from lib import DROP, FINISH, SOLID, Level

PATH = os.path.join(HERE, '..', '..', 'assets', 'levels', 'prensa_abandonada.json')
SW_OFF, LAVA = 14, 3
WIDTHS = (22, 24, 26, 24, 24)
W, H = sum(WIDTHS) + 8, 13


def build():
    L = Level('La Prensa Abandonada', W, H, (3, 11))
    L.rect(1, 1, W, 1); L.rect(1, 12, W, 13); L.rect(1, 1, 1, H); L.rect(W, 1, W, H)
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
        link(source, ident[0])
    def link(source, to): links.append({'col': off[0] + source[0], 'row': source[1], 'to': to})
    def switch(c, r): rect(c, r, c, r, SW_OFF); return (c, r)
    def plate(c, r): ent('plate', c, r, mode='hold'); return (c, r)
    def crack(c, r, rows, cols): ent('crackwall', c, r, breakBy='ram', rows=rows, cols=cols)
    def exit_wall(): crack(rooms[-1]['w'], 11, 3, 1)          # (la fila de abajo)
    def exit_door(source): driven(source, 'door', rooms[-1]['w'], 11, width=1, height=3, stay=False)
    def room(look):
        n = len(rooms) + 1
        off[0] = sum(WIDTHS[:n - 1])
        w = WIDTHS[n - 1]
        rooms.append({'id': n, 'col': off[0] + 1, 'row': 1, 'w': w, 'h': H, 'entry': [off[0] + 3, 11]})
        rect(w, 2, w, 8)
        ent('roomreset', 2, 11)
        c, r = look or (w, 10)
        # (enseña adónde hay que llegar, no cómo)
        ent('hint', 7, 11, important=True, text='puzzle.press_%d' % n, radius=1, lookTime=1.6, look=[{'col': off[0] + c, 'row': r}])

    # 1 ─ apuntar y lanzar
    room(None)
    rect(3, 10, 7, 10, DROP); rect(15, 2, 15, 8)
    driven(switch(5, 7), 'crusher', 9, 8, dir='right')
    exit_wall()

    # 2 ─ también pesa
    room(None)
    rect(3, 8, 13, 8, DROP); rect(2, 10, 3, 10, DROP); rect(9, 12, 12, 12, LAVA)
    loose('crusher', 6, 8, dir='right')
    exit_door(plate(18, 11))

    # 3 ─ el lanzamiento lleva el peso
    room(None)
    rect(3, 10, 6, 10, DROP); rect(10, 12, 17, 12, LAVA); rect(20, 11, 20, 11)
    for c in (11, 14, 17): rect(c, 10, c, 10, DROP)
    driven(switch(5, 7), 'crusher', 8, 8, dir='right')
    exit_door(plate(19, 11))

    # 4 ─ uno le abre el camino al otro
    room((9, 2))
    rect(1, 5, 23, 5); rect(11, 5, 13, 5, 0); crack(11, 5, 1, 3)
    rect(22, 6, 22, 9)
    rect(2, 10, 3, 10, DROP); rect(15, 10, 17, 10, DROP); rect(12, 9, 13, 9, DROP); rect(11, 7, 13, 7, DROP)
    driven(switch(9, 2), 'crusher', 5, 8, dir='right')
    driven(switch(11, 9), 'crusher', 9, 10, dir='up')
    exit_wall()

    # 5 ─ un Activador para dos
    room(None)
    rect(5, 6, 23, 6); rect(18, 6, 20, 6, 0); crack(18, 6, 1, 3)
    for r in (10, 8, 6): rect(2, r, 4, r, DROP)
    rect(21, 7, 21, 8)
    both = switch(5, 9)
    driven(both, 'crusher', 15, 4, dir='down')
    driven(both, 'crusher', 15, 8, dir='right')
    exit_wall()

    # la nave por dentro: pared del fondo (solo dibujo) con un ventanal cada ocho columnas
    for r in rooms:
        c0, c1 = r['col'], r['col'] + r['w'] - 1
        for c in range(c0, c1 + 1):
            for f in range(2, H):
                window = 3 <= f <= 5 and (c - c0) % 8 in (4, 5, 6)
                if not window: L.set_bg(c, f, SOLID)
    for c in range(rooms[-1]['col'] + rooms[-1]['w'], W + 1):
        for f in range(2, H): L.set_bg(c, f, SOLID)

    # el final
    L.rect(W - 7, 2, W - 1, 8)
    for r in (9, 10, 11): L.set(W - 3, r, FINISH)
    L.extra.update(name_en='The Abandoned Press', background='fortress', time='dusk', modes=[], music='fortaleza_1', parTime=300, timeLimit=1800, links=links, rooms=rooms)
    return L


if __name__ == '__main__':
    lv = build()
    warn = lv.check()
    if warn: sys.exit('\n'.join(warn))
    open(PATH, 'w').write(lv.to_json())
    print('hecho:', os.path.relpath(PATH))
