"""Lo COMÚN de los niveles de PUZLES de cada isla (docs/gameplay/puzzle-rooms.md): un nivel de salas en fila, con su botón de reinicio, su
cartel y su salida. Cada isla pone su `Theme` y sus salas: puzles_pradera.py, puzles_costa.py, puzles_jungla.py, puzles_montana.py, puzles_costa_helada.py.
Las salas de siempre comparten suelo (la fila 12). Con `solid=True` el nivel nace MACIZO y cada sala se excava (`dig`) a su altura (`dy`, `floor`)."""
import os
import sys
from collections import namedtuple

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from lib import DOWN, FINISH, Level

LEVELS = os.path.join(HERE, '..', '..', 'assets', 'levels')
SW_OFF = 14
Theme = namedtuple('Theme', 'top floor soil wall background music')          # (los cuatro primeros, tiles)


def tid(i): return i % 16 + (i // 16) * 2 ** 17          # (src/world/tiles/TileCodec.lua)


SIGNS = ('pen_1', 'pen_2', 'stroll_1', 'belfry_1')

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
        # (cartel, solo en las salas de SIGNS: lo que no se ve jugando — el usuario, 2026-12-30; docs/design/signs-and-secrets-audit.md —)
        if '%s_%d' % (self.sign, n) in SIGNS: self.ent('hint', sign, foot, important=True, text='puzzle.%s_%d' % (self.sign, n), radius=1, lookTime=1.6,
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


class Drawn(Puzzle):
    """Un nivel macizo en el que cada sala ES su dibujo, casilla a casilla (las Montañas y la Costa Helada). Todas comparten la fila del suelo (`top`, la última
    libre): lo que una tiene de más, va hacia arriba. `theme.wall` es la roca y `theme.floor` lo que la cubre donde le da el aire.
    Dibujo: # roca · = plataforma · A B C E Activadores · X muro agrietado · D la puerta de salida · P placa de una vez · p q placas de pisar · M pinchos fuera ·
    G reja · } { flechas · g Gummy · o madriguera; y las letras de `cubes` (Aplastadores) y `magnets` (imanes)"""
    PLAT, ACTS = tid(57), 'ABCE'

    def __init__(self, theme, name, name_en, rooms, sign, top, h, par, extra):
        super().__init__(theme, name, name_en, [len(r.split('\n')[0]) for r in rooms], 6, sign, False, h, par, solid=True, start=(3, top))
        self.top, self.maps = top, [r.split('\n') for r in rooms]
        self.L.extra.update(extra)
        self.L.g = [[theme.wall] * self.w for _ in range(h)]

    def drawn(self, floor, look, sign, wires=None, cubes=None, magnets=None, back=(), bars=()):
        """`floor` = la última fila libre del dibujo; `wires` = qué mueve cada fuente: {'A': 'Tt', 'B': 'D'}; `cubes` = {'T': props}; `magnets` = {'1': (hacia, encendido)};
        `back` = trozos de pared al fondo: ((c0, r0, c1, r1), tile); `bars` = casillas de reja que en el dibujo son otra cosa (una placa)"""
        rows, wall = self.maps[len(self.rooms)], self.t.wall
        self.room(look, sign, dy=self.top - floor, floor=floor + 1)
        self.rooms[-1]['h'] = len(rows)
        n, at = len(self.rooms), {}
        tiles = dict({'#': wall, '=': self.PLAT}, **{a: SW_OFF for a in self.ACTS})
        for r, line in enumerate(rows, 1):
            for c, ch in enumerate(line, 1):
                at.setdefault(ch, []).append((c, r))
                self.rect(c, r, c, r, tiles.get(ch, 0))
        if n > 1:                                                           # (se entra a la altura a la que se sale)
            for r, line in enumerate(rows, 1):
                if line[-1] in 'DX.': self.rect(1, r, 1, r, 0)
        for (c0, r0, c1, r1), tile in back:
            for r in range(r0, r1 + 1):
                for c in range(c0, c1 + 1): self.L.set_bg(self.off + c, self.dy + r, tile)
        source = {k: src for src, moved in (wires or {}).items() for k in moved}
        def put(ch, typ, c, r, **props):
            if ch in source: self.driven(at[source[ch]][0], typ, c, r, **props)
            else: self.ident += 1; self.ent(typ, c, r, id=self.ident, **props)
        for ch, (way, on) in (magnets or {}).items(): put(ch, 'magnet', *at[ch][0], dir=way, on=on)
        for ch, props in (cubes or {}).items(): put(ch, 'crusher', *at[ch][0], **props)
        for ch in 'pqP':
            for c, r in at.get(ch, []): self.plate(c, r, 'latch' if ch == 'P' else 'hold')
        for ch, typ, props in (('g', 'trailgummy', {'dir': 'right'}), ('}', 'turnarrow', {'dir': 'right'}), ('{', 'turnarrow', {'dir': 'left'})):
            for c, r in at.get(ch, []): put(ch, typ, c, r, **props)
        for i, (c, r) in enumerate(at.get('M', [])): self.driven(at['pq'[i]][0], 'popspikes', c, r)
        for c, r in at.get('o', []): self.ent('burrow', c, r)
        at.setdefault('G', []).extend(bars)
        for c, r in at['G']:                                        # (la reja se pone en su casilla de abajo)
            if (c, r + 1) in at['G']: continue
            rows_ = 1
            while (c, r - rows_) in at['G']: rows_ += 1
            self.ent('grate', c, r, height=rows_)
        if 'X' in at: self.crack(*at['X'][-1], len(at['X']), 1)
        if 'D' in at:                                         # (con varias casillas de su letra, las pide todas)
            src = at[source['D']]
            self.driven(src[0], 'door', *at['D'][-1], width=1, height=len(at['D']), stay=True, **({'need': len(src)} if len(src) > 1 else {}))
            for c, r in src[1:]: self.links.append({'col': self.off + c, 'row': self.dy + r, 'to': self.ident})

    def snowed(self):
        """La meta, y nieve sobre la roca que tiene aire encima"""
        L, W, top = self.L, self.w, self.top
        L.rect(W - 5, top - 2, W - 1, top, 0)
        for r in range(top - 2, top + 1): L.set(W - 2, r, FINISH)
        for r in range(1, self.h):
            for c in range(1, W + 1):
                if L.g[r][c - 1] == self.t.wall and L.g[r - 1][c - 1] in (0, FINISH, self.PLAT): L.g[r][c - 1] = self.t.floor
        return L


def main(makers):
    makers = {f.__name__: f for f in makers}
    if len(sys.argv) != 2 or sys.argv[1] not in makers: sys.exit('uso: ' + os.path.basename(sys.argv[0]) + ' ' + '|'.join(makers))
    lv = makers[sys.argv[1]]()
    warn = [w for w in lv.check() if w != 'inicio sin suelo debajo']      # (lib solo conoce la piedra; aquí se pisa otra cosa)
    if warn: sys.exit('\n'.join(map(str, warn)))
    open(os.path.join(LEVELS, sys.argv[1] + '.json'), 'w').write(lv.to_json())
    print('hecho:', sys.argv[1], lv.w, 'x', lv.h)
