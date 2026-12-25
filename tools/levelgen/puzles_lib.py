"""Lo COMÚN de los niveles de PUZLES de cada isla (docs/gameplay/puzzle-rooms.md): un nivel de salas en fila, con su botón de reinicio, su
cartel y su salida. Cada isla pone su `Theme` y sus salas: puzles_pradera.py, puzles_costa.py, puzles_jungla.py.
Las salas de siempre comparten suelo (la fila 12). Con `solid=True` el nivel nace MACIZO y cada sala se excava (`dig`) a su altura (`dy`, `floor`)."""
import os
import sys
from collections import namedtuple

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from lib import DOWN, Level

LEVELS = os.path.join(HERE, '..', '..', 'assets', 'levels')
SW_OFF = 14
Theme = namedtuple('Theme', 'top floor soil wall background music')          # (los cuatro primeros, tiles)


def tid(i): return i % 16 + (i // 16) * 2 ** 17          # (src/world/tiles/TileCodec.lua)


class Puzzle:
    """Un nivel de salas en fila. Las columnas de todo (y las filas, si baja) son las de la sala en curso"""
    def __init__(self, theme, name, name_en, widths, tail, sign, upper, h=13, par=150, solid=False, start=(3, 11)):
        self.t, self.h, self.solid, self.dy = theme, h, solid, 0
        self.widths, self.sign, self.off, self.ident = widths, sign, 0, 0
        self.w = sum(widths) + tail
        L = self.L = Level(name, self.w, h, start)
        if solid: L.rect(1, 1, self.w, h, theme.wall)
        else:
            L.rect(1, 1, self.w, 1, theme.top); L.rect(1, 12, self.w, 12, theme.floor); L.rect(1, 13, self.w, h, theme.soil)
            if upper: L.rect(1, 8, self.w, 8, theme.floor)                      # (el suelo del Gummy, techo del jugador)
            L.rect(1, 1, 1, 11, theme.wall); L.rect(self.w, 1, self.w, 11, theme.wall)
        self.links, self.rooms = [], []
        L.extra.update(name_en=name_en, background=theme.background, modes=[], music=theme.music, parTime=par, timeLimit=1800,
                       links=self.links, rooms=self.rooms)

    def rect(self, c0, r0, c1, r1, v): self.L.rect(self.off + c0, self.dy + r0, self.off + c1, self.dy + r1, v)
    def dig(self, c0, r0, c1, r1): self.rect(c0, r0, c1, r1, 0)
    def ent(self, typ, c, r, **props): return self.L.ent(typ, self.off + c, self.dy + r, **props)
    def spikes(self, c0, c1, r, way=DOWN): self.L.spikes(self.off + c0, self.off + c1, self.dy + r, way)
    def deco(self, typ, c, r=11, sub=3, **props):
        self.L.deco(typ, self.off + c, self.dy + r, sub)
        self.L.foliage[-1]['props'] = dict(layer='back', **props)
    def driven(self, source, typ, c, r, **props):                          # (algo que mueve la fuente de esa casilla)
        self.ident += 1
        self.ent(typ, c, r, id=self.ident, **props)
        self.links.append({'col': self.off + source[0], 'row': self.dy + source[1], 'to': self.ident})
    def switch(self, c, r): self.rect(c, r, c, r, SW_OFF); return (c, r)
    def crack(self, c, r, rows, cols): self.ent('crackwall', c, r, breakBy='ram', rows=rows, cols=cols)
    def pop(self, c): self.rect(c, 8, c, 8, 0); self.ent('popblock', c, 8, item='trampoline', power=1.5)
    def step(self, c0, c1): self.rect(c0, 6, c1, 6, self.t.floor); self.rect(c0, 7, c1, 8, self.t.soil)
    def gate(self, source, c):                                              # (una reja en el pasillo del Gummy, colgada del seto)
        self.rect(c, 2, c, 5, self.t.wall)
        self.driven(source, 'door', c, 7, width=1, height=2, stay=True)
    def way_out(self, source, w, **props): self.driven(source, 'door', w, 11, width=1, height=3, **props)

    def room(self, look, sign=5, dy=0, floor=12, foot=None):                  # (`foot`: la fila en la que se entra, si no es la del suelo)
        n = len(self.rooms) + 1
        self.off, w, self.dy = sum(self.widths[:n - 1]), self.widths[n - 1], dy
        foot = foot or floor - 1
        self.rooms.append({'id': n, 'col': self.off + 1, 'row': 1 + dy, 'w': w, 'h': floor + 1 if self.solid else self.h, 'entry': [self.off + 3, dy + foot]})
        if not self.solid: self.rect(w, 2, w, 8, self.t.wall)
        self.ent('roomreset', 2, foot)
        # (el cartel enseña adónde hay que llegar, no cómo)
        self.ent('hint', sign, foot, important=True, text='puzzle.%s_%d' % (self.sign, n), radius=1, lookTime=1.6,
                 look=[{'col': self.off + look[0], 'row': dy + look[1]}])
        return w

    def trail(self, goal, sign=7, gummy=3, release=5):
        w = self.room(goal, sign)
        self.driven(self.switch(release, 9), 'trailgummy', gummy, 7, dir='right')
        self.ent('burrow', *goal)
        self.way_out(goal, w, stay=True)
    def arrow(self, c, way, switch=None):                                   # (con Activador, se gira; sin él, `id` propio: la 1 es de otro)
        if switch: return self.driven(self.switch(switch, 9), 'turnarrow', c, 7, dir=way)
        self.ident += 1; self.ent('turnarrow', c, 7, dir=way, id=self.ident)
    def plate(self, c, r, mode='hold'): self.ent('plate', c, r, mode=mode); return (c, r)


def main(makers):
    makers = {f.__name__: f for f in makers}
    if len(sys.argv) != 2 or sys.argv[1] not in makers: sys.exit('uso: ' + os.path.basename(sys.argv[0]) + ' ' + '|'.join(makers))
    lv = makers[sys.argv[1]]()
    warn = [w for w in lv.check() if w != 'inicio sin suelo debajo']      # (lib solo conoce la piedra; aquí se pisa otra cosa)
    if warn: sys.exit('\n'.join(map(str, warn)))
    open(os.path.join(LEVELS, sys.argv[1] + '.json'), 'w').write(lv.to_json())
    print('hecho:', sys.argv[1], lv.w, 'x', lv.h)
