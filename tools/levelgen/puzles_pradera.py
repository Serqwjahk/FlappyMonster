#!/usr/bin/env python3
"""Los dos niveles de PUZLES de la Pradera (docs/design/puzzle-rooms-meadow.md; docs/gameplay/puzzle-rooms.md): los primeros de la
historia, tres salas cada uno, una idea por sala. Se llega por la casita del árbol del Bosque de los Interruptores.
  corral_aplastador   1 lanzarlo · 2 ponerlo bajo el techo agrietado y lanzarlo hacia arriba · 3 de lado y dos cabezazos
  paseo_gummy         1 abrirle la reja · 2 darle un trampolín para el escalón · 3 tres Bloques sorpresa, y uno sobra
La solución de cada sala la ejecuta tools/tests/puzzle_rules (corral_1..3, paseo_1..3); que sin ella no se llega, level_solve.

    python3 tools/levelgen/puzles_pradera.py corral_aplastador|paseo_gummy      escribe ESE nivel (¡pisa lo que haya!)
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from lib import DOWN, DROP, FINISH, Level

LEVELS = os.path.join(HERE, '..', '..', 'assets', 'levels')
SW_OFF = 14


def tid(i): return i % 16 + (i // 16) * 2 ** 17          # (src/world/tiles/TileCodec.lua)


DIRT, GRASS, BARK, HEDGE, LEAF = tid(16), tid(17), tid(72), tid(73), tid(74)
H = 13


class Puzzle:
    """Un nivel de salas en fila. Las columnas de todo son las de la sala en curso"""
    def __init__(self, name, name_en, widths, tail, sign, upper):
        self.widths, self.sign, self.off, self.ident = widths, sign, 0, 0
        self.w = sum(widths) + tail
        L = self.L = Level(name, self.w, H, (3, 11))
        L.rect(1, 1, self.w, 1, HEDGE); L.rect(1, 12, self.w, 12, GRASS); L.rect(1, 13, self.w, 13, DIRT)
        if upper: L.rect(1, 8, self.w, 8, GRASS)                          # (el suelo del Gummy, techo del jugador)
        L.rect(1, 1, 1, 11, BARK); L.rect(self.w, 1, self.w, 11, BARK)
        self.links, self.rooms = [], []
        L.extra.update(name_en=name_en, background='forest', modes=[], music='pradera_1', parTime=150, timeLimit=1800,
                       links=self.links, rooms=self.rooms)

    def rect(self, c0, r0, c1, r1, v): self.L.rect(self.off + c0, r0, self.off + c1, r1, v)
    def ent(self, typ, c, r, **props): return self.L.ent(typ, self.off + c, r, **props)
    def spikes(self, c0, c1, r): self.L.spikes(self.off + c0, self.off + c1, r, DOWN)
    def deco(self, typ, c, r=11, sub=3, **props):
        self.L.deco(typ, self.off + c, r, sub)
        self.L.foliage[-1]['props'] = dict(layer='back', **props)
    def driven(self, source, typ, c, r, **props):                          # (algo que mueve la fuente de esa casilla)
        self.ident += 1
        self.ent(typ, c, r, id=self.ident, **props)
        self.links.append({'col': self.off + source[0], 'row': source[1], 'to': self.ident})
    def switch(self, c, r): self.rect(c, r, c, r, SW_OFF); return (c, r)
    def crack(self, c, r, rows, cols): self.ent('crackwall', c, r, breakBy='ram', rows=rows, cols=cols)
    def pop(self, c): self.rect(c, 8, c, 8, 0); self.ent('popblock', c, 8, item='trampoline', power=1.5)
    def step(self, c0, c1): self.rect(c0, 6, c1, 6, GRASS); self.rect(c0, 7, c1, 8, DIRT)
    def gate(self, source, c):                                              # (una reja en el pasillo del Gummy, colgada del seto)
        self.rect(c, 2, c, 5, BARK)
        self.driven(source, 'door', c, 7, width=1, height=2, stay=True)

    def room(self, look, sign=5):
        n = len(self.rooms) + 1
        self.off, w = sum(self.widths[:n - 1]), self.widths[n - 1]
        self.rooms.append({'id': n, 'col': self.off + 1, 'row': 1, 'w': w, 'h': H, 'entry': [self.off + 3, 11]})
        self.rect(w, 2, w, 8, BARK)
        self.ent('roomreset', 2, 11)
        # (el cartel enseña adónde hay que llegar, no cómo)
        self.ent('hint', sign, 11, important=True, text='puzzle.%s_%d' % (self.sign, n), radius=1, lookTime=1.6,
                 look=[{'col': self.off + look[0], 'row': look[1]}])
        return w

    def trail(self, goal):
        w = self.room(goal, 7)
        self.driven(self.switch(5, 9), 'trailgummy', 3, 7, dir='right')
        self.ent('burrow', *goal)
        self.driven(goal, 'door', w, 11, width=1, height=3, stay=True)

    def backdrop(self, floor):
        """El fondo (solo dibujo): una copa de bordes irregulares y un tronco de vez en cuando, que no llega a lo que se juega"""
        for c in range(1, self.w + 1):
            for r in range(2, 4 + (c * 7 // 3) % 2): self.L.set_bg(c, r, HEDGE)
            if c % 11 in (5, 6):
                for r in range(2, floor + 1): self.L.set_bg(c, r, BARK)


def corral_aplastador():
    P = Puzzle('El Corral del Aplastador', "The Crusher's Pen", (18, 20, 22), 8, 'pen', False)
    # 1 ─ lanzarlo
    P.room((18, 10), 6)
    P.driven(P.switch(5, 9), 'crusher', 8, 11, dir='right')
    P.crack(18, 11, 3, 1)
    P.deco('round_bush', 12); P.deco('tall_grass', 15)
    # 2 ─ ponerlo en su sitio
    P.room((12, 6))
    P.rect(1, 6, 16, 6, GRASS); P.rect(11, 6, 13, 6, 0); P.crack(11, 6, 1, 3)
    P.rect(16, 7, 16, 11, BARK)
    P.rect(11, 8, 13, 8, LEAF); P.rect(11, 10, 13, 10, LEAF)
    P.driven(P.switch(4, 9), 'crusher', 7, 11, dir='up')
    P.deco('red_mushroom', 14); P.deco('tulip', 3, 5)
    # 3 ─ de lado y hacia arriba
    P.room((22, 7))
    P.rect(7, 2, 7, 7, BARK); P.rect(9, 9, 9, 9, BARK)                 # (el pilar, una fila más arriba que el Aplastador: si no, a 20 FPS es él quien para al que empuja)
    P.rect(3, 10, 6, 10, LEAF); P.rect(17, 10, 18, 10, LEAF); P.rect(18, 8, 21, 8, LEAF)
    P.rect(22, 6, 22, 7, 0); P.crack(22, 7, 2, 1)
    P.rect(22, 8, 22, 11, BARK)
    P.driven(P.switch(4, 7), 'crusher', 7, 9, dir='right')
    P.deco('fern', 12); P.deco('tall_grass', 15)
    # el final, a la altura de la salida
    L, W = P.L, P.w
    L.rect(W - 7, 8, W - 1, 8, GRASS); L.rect(W - 7, 9, W - 1, 13, DIRT)
    L.finish(W - 4, 7)
    P.backdrop(11)
    return L


def paseo_gummy():
    P = Puzzle('El Paseo del Gummy', "The Gummy's Stroll", (20, 22, 32), 6, 'stroll', True)
    # 1 ─ abrirle paso
    P.trail((17, 7))
    P.gate(P.switch(10, 9), 12)
    P.deco('tulip', 14, 11)
    # 2 ─ darle un salto
    P.trail((18, 5))
    P.pop(9); P.step(11, 22)
    P.deco('round_bush', 14); P.deco('tall_grass', 19)
    # 3 ─ ¿cuáles?
    P.trail((30, 5))
    P.pop(9); P.rect(10, 8, 11, 8, 0)
    P.pop(16); P.rect(15, 2, 20, 4, BARK); P.spikes(15, 20, 5)
    P.gate(P.switch(20, 9), 21)
    P.pop(24); P.step(26, 32)
    P.deco('fern', 12); P.deco('red_mushroom', 27)
    L, W = P.L, P.w
    L.rect(W - 5, 2, W - 1, 7, HEDGE); L.rect(W - 5, 8, W - 1, 8, GRASS)
    for r in (9, 10, 11): L.set(W - 2, r, FINISH)
    P.backdrop(7)
    return L


if __name__ == '__main__':
    makers = {f.__name__: f for f in (corral_aplastador, paseo_gummy)}
    if len(sys.argv) != 2 or sys.argv[1] not in makers: sys.exit('uso: puzles_pradera.py ' + '|'.join(makers))
    lv = makers[sys.argv[1]]()
    warn = [w for w in lv.check() if w != 'inicio sin suelo debajo']      # (lib solo conoce la piedra; aquí se pisa césped)
    if warn: sys.exit('\n'.join(map(str, warn)))
    open(os.path.join(LEVELS, sys.argv[1] + '.json'), 'w').write(lv.to_json())
    print('hecho:', sys.argv[1], lv.w, 'x', lv.h)
