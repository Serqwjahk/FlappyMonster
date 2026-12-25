#!/usr/bin/env python3
"""Las SALAS 6 y 7 de los dos niveles de puzles de la FORTALEZA (docs/design/puzzle-rooms-fortress.md): el Bloque esquina y las cintas.
AÑADE: lee el nivel tal y como está, no toca ni una casilla de las salas 1 a 5 (la Línea la edita el usuario a mano) y escribe a partir de la
columna siguiente, con la salida corrida hasta el final. Se niega si el nivel ya tiene más de cinco salas: `--otra-vez` las tira y las rehace
(¡pisa lo que el usuario haya cambiado en ellas!).
La solución de cada sala la ejecuta tools/tests/puzzle_rules (prensa_6, prensa_7, linea_6, linea_7).

    python3 tools/levelgen/puzles_fortaleza.py prensa_abandonada | linea_de_montaje  [--otra-vez]
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from lib import DROP, FINISH, SOLID, Level
from puzles_lib import LEVELS, Puzzle, Theme

IRON = Theme(SOLID, SOLID, SOLID, SOLID, 'fortress', None)
KEYS = ('name', 'width', 'height', 'playerStart', 'tiles', 'bgTiles', 'entities', 'foliage', 'vents', 'music')


class Longer(Puzzle):
    """El nivel que ya existe, cortado en la columna `cut` (el final de su sala 5) y con sitio para las salas nuevas"""
    def __init__(self, ident, cut, widths, tail, sign, par):
        data = json.load(open(os.path.join(LEVELS, ident + '.json')))
        rooms = data['rooms']
        if rooms[4]['col'] + rooms[4]['w'] - 1 != cut: sys.exit('la sala 5 no acaba en la columna %d: míralo a mano' % cut)
        if len(rooms) > 5 and '--otra-vez' not in sys.argv: sys.exit('ya tiene %d salas (--otra-vez las rehace)' % len(rooms))
        self.t, self.h, self.solid, self.dy, self.sign, self.cut = IRON, data['height'], False, 0, sign, cut
        self.widths = [r['w'] for r in rooms[:5]] + list(widths)
        self.off, self.tail, self.w = 0, tail, cut + sum(widths) + tail
        L = self.L = Level(data['name'], self.w, self.h, tuple(data['playerStart']))
        L.g = [row[:cut] + [0] * (self.w - cut) for row in data['tiles']]
        L.bg = [row[:cut] + [0] * (self.w - cut) for row in data['bgTiles']]
        L.entities = [e for e in data['entities'] if e['col'] <= cut]
        L.foliage, L.vents = ([d for d in data.get(k, []) if d['col'] <= cut] for k in ('foliage', 'vents'))
        L.music = data['music']
        L.extra = {k: v for k, v in data.items() if k not in KEYS}
        self.rooms, self.links = rooms[:5], [k for k in data['links'] if k['col'] <= cut]
        L.extra.update(rooms=self.rooms, links=self.links, parTime=par)
        self.ident = max(e.get('props', {}).get('id', 0) for e in L.entities)
        self.before = self.kept()
        for box in ((cut + 1, 1, self.w, 1), (cut + 1, 12, self.w, self.h), (self.w, 1, self.w, self.h)): self.rect(*box, SOLID)

    def kept(self):
        """Lo de las salas 1 a 5, para comprobar que sale igual"""
        L, c = self.L, self.cut
        return json.dumps([[r[:c] for r in L.g], [r[:c] for r in L.bg], [e for e in L.entities if e['col'] <= c], [d for d in L.foliage if d['col'] <= c],
                           [k for k in self.links if k['col'] <= c], self.rooms[:5]], sort_keys=True)

    def windows(self, rows):
        """La nave: su pared del fondo, con ventanas de 3 casillas como las de las salas 1 a 5 (en `rows`)"""
        for m in self.rooms[5:]:
            for c in range(m['col'], m['col'] + m['w']):
                pane = (c - m['col']) % 8 in (4, 5, 6)
                for r in range(2, self.h):
                    if not (pane and r in rows): self.L.set_bg(c, r, SOLID)
        for c in range(self.w - self.tail + 1, self.w + 1):
            for r in range(2, self.h): self.L.set_bg(c, r, SOLID)

    def finish(self, rows):
        """El tramo de después de la última sala, con la meta, y la pared del fondo"""
        self.off, end = self.w - self.tail, self.tail
        self.rect(1, 2, end - 1, 8, SOLID); self.rect(end - 3, 9, end - 3, 11, FINISH)
        self.windows(rows)
        assert self.kept() == self.before, 'las salas 1 a 5 han cambiado'
        return self.L

    # la Línea de Montaje: el suelo del Gummy, en la fila 6 (dos más arriba que en las salas 1 a 5: hace falta sitio para trabajar debajo)
    def line(self, goal, sign):
        w = self.room(goal, sign)
        self.rect(w, 2, w, 5, SOLID); self.rect(1, 6, w, 6, SOLID); self.rect(1, 7, 1, 8, SOLID)
        go = self.switch(5, 9)
        self.driven(go, 'trailgummy', 3, 5, dir='right')
        self.ent('burrow', *goal)
        self.way_out(goal, w)
        return go

    def belt(self, source, c0, c1, r, speed):                                # (empieza yendo hacia la izquierda; su Activador la invierte)
        self.dig(c0, r, c1, r)
        self.driven(source, 'conveyor', c0, r, dir=-1, speed=speed, corner={'col': self.off + c1, 'row': r})

    def duct(self, c0, c1, r=10):                                            # (el túnel de la cinta: tapado, y con la Reja de paso en la boca)
        self.rect(c0, r, c1, r, SOLID); self.ent('grate', c0, r + 1, height=1)


def prensa_abandonada():
    P = Longer('prensa_abandonada', 120, (24, 30), 8, 'press', par=420)
    # 6 ─ solo sabe caer: la esquina, colgada debajo de él y a la altura que deja pasar por la fila 10
    w = P.room((24, 10), sign=9)
    go = P.switch(4, 9)
    P.rect(6, 10, 7, 10, DROP); P.rect(9, 8, 12, 8, DROP)
    P.ent('corner', 10, 7, open='up-right')
    P.driven(go, 'crusher', 13, 3, dir='down')
    P.rect(18, 2, 18, 9, SOLID); P.rect(16, 11, 16, 11, SOLID)
    P.crack(w, 11, 3, 1)
    # 7 ─ el camino entero: el de abajo abre el agujero; el de arriba va, baja por él y vuelve a girar hacia la salida
    w = P.room((30, 10), sign=9)
    # (una PLACA que solo funciona una vez y no un Activador: con dos golpes se abría la grieta y el de arriba se bajaba a mano por el agujero,
    # sin la esquina de abajo — el usuario, 2026-12-25 —. En su repisa, fuera del camino: no se pisa sin querer)
    P.rect(1, 8, 3, 8, SOLID); go = P.plate(1, 7, 'latch')
    P.rect(1, 2, 4, 2, SOLID); P.rect(1, 4, 4, 4, SOLID)
    P.driven(go, 'crusher', 3, 3, dir='right')
    P.rect(12, 7, w - 1, 7, SOLID); P.dig(20, 7, 22, 7); P.crack(20, 7, 1, 3)
    P.rect(13, 5, 23, 5, DROP); P.ent('corner', 15, 4, open='down-left')
    P.rect(6, 10, 8, 10, DROP); P.rect(9, 8, 11, 8, DROP)
    P.driven(go, 'crusher', 11, 11, dir='up')
    P.rect(14, 10, 22, 10, DROP); P.ent('corner', 16, 9, open='up-right')
    # (el muro de la 13 y el pilar de dos: sin ellos, con las dos esquinas a la izquierda del piso el de arriba salía por las filas 9 y 10 sin
    # abrir la grieta. A la 13 y no a la 12: pegado al Aplastador de abajo obligaría a pasar agachado)
    P.rect(13, 8, 13, 9, SOLID); P.rect(26, 10, 26, 11, SOLID)
    P.crack(w, 11, 3, 1)
    return P.finish((3, 4, 5))


def linea_de_montaje():
    P = Longer('linea_de_montaje', 132, (30, 36), 6, 'line', par=450)
    # 6 ─ la cinta hace tu trabajo: lleva la caja por las dos placas mientras tú pisas la tercera
    go = P.line((27, 5), sign=7)
    P.belt(go, 10, 20, 12, 64)
    P.rect(9, 11, 9, 11, SOLID); P.rect(21, 11, 21, 11, SOLID); P.duct(12, 21)
    P.driven(P.plate(15, 11), 'popspikes', 14, 5); P.driven(P.plate(18, 11), 'popspikes', 21, 5)
    P.rect(24, 2, 24, 3, SOLID); P.driven(P.plate(27, 11), 'door', 24, 5, height=2, width=1, stay=False)
    P.ent('smallbox', 8, 11)
    # 7 ─ el freno: marca el paso sobre una cinta en contra mientras preparas el muelle y la caja; el otro Activador invierte las dos cintas
    P.line((33, 5), sign=8)
    P.rect(11, 7, 11, 8, SOLID); P.driven(P.plate(8, 5, 'latch'), 'door', 11, 11, height=3, width=1, stay=True)
    turn = P.switch(32, 9)
    P.belt(turn, 12, 16, 6, 144)
    P.dig(20, 6, 21, 6); P.ent('popblock', 20, 6, item='trampoline', power=1.5)
    P.belt(turn, 15, 28, 12, 64)
    P.rect(14, 11, 14, 11, SOLID); P.rect(29, 11, 29, 11, SOLID); P.duct(17, 29)
    P.driven(P.plate(21, 11), 'popspikes', 29, 5)
    P.ent('smallbox', 13, 11)
    return P.finish((3, 4))


if __name__ == '__main__':
    MAKERS = {f.__name__: f for f in (prensa_abandonada, linea_de_montaje)}
    names = [a for a in sys.argv[1:] if not a.startswith('--')]
    if len(names) != 1 or names[0] not in MAKERS: sys.exit('uso: puzles_fortaleza.py ' + '|'.join(MAKERS) + ' [--otra-vez]')
    lv = MAKERS[names[0]]()
    open(os.path.join(LEVELS, names[0] + '.json'), 'w').write(lv.to_json())
    print('hecho:', names[0], lv.w, 'x', lv.h)
