#!/usr/bin/env python3
"""Los dos niveles de PUZLES de las Montañas Heladas (docs/design/puzzle-rooms-mountains.md; docs/gameplay/puzzle-rooms.md): los Aplastadores GEMELOS.
  glaciar_gemelos     1 al revés · 2 la piedra de paso · 3 la distancia · 4 los dos a la vez · 5 todo
  expedicion_gummy    1 el puente · 2 su techo · 3 tres cosas a la vez · 4 el mismo puente · 5 todo
Cada sala ES su dibujo, casilla a casilla, el mismo del diseño (aprobado por el usuario). La solución de cada una la ejecuta tools/tests/puzzle_rules.
Dibujo: # roca · = plataforma · A B Activadores · T el gemelo que mueves, t su hermano · D la puerta de salida · X muro agrietado · P placa de una vez ·
p q placas de pisar · M pinchos fuera · } { flechas · g Gummy · o madriguera

    python3 tools/levelgen/puzles_montana.py glaciar_gemelos | expedicion_gummy      escribe el nivel (¡pisa lo que haya!)
"""
from lib import FINISH
from puzles_lib import SW_OFF, Puzzle, Theme, main, tid

SNOW, ROCK, PLAT, ICE = tid(29), tid(51), tid(57), tid(52)      # (la repisa de hielo no: resbala, y empujando hay que parar en seco)
WAY = {'>': ('right', 'left'), '<': ('left', 'right'), '^': ('up', 'up'), 'v': ('down', 'down')}


class Drawn(Puzzle):
    """Un nivel macizo en el que cada sala es un dibujo. Todas comparten la fila del suelo (`top`, la última libre): lo que una tiene de más, va hacia arriba"""
    def __init__(self, name, name_en, rooms, sign, top, h, par, music):
        theme = Theme(ROCK, SNOW, ROCK, ROCK, 'snow', music)
        super().__init__(theme, name, name_en, [len(r.split('\n')[0]) for r in rooms], 6, sign, False, h, par, solid=True, start=(3, top))
        self.top, self.maps = top, [r.split('\n') for r in rooms]
        self.L.extra.update(snow=True, time='day')
        self.L.g = [[ROCK] * self.w for _ in range(h)]

    def drawn(self, floor, look, sign, way='^', wires=None, back=(), pit=None):
        """`floor` = la última fila libre del dibujo; `wires` = qué mueve cada fuente: {'A': 'Tt', 'B': 'D'}; `back` = cámaras del hermano, con pared de hielo al fondo; `pit` = la grieta, de roca"""
        rows = self.maps[len(self.rooms)]
        self.room(look, sign, dy=self.top - floor, floor=floor + 1)
        self.rooms[-1]['h'] = len(rows)
        n, at = len(self.rooms), {}
        for r, line in enumerate(rows, 1):
            for c, ch in enumerate(line, 1):
                at.setdefault(ch, []).append((c, r))
                self.rect(c, r, c, r, {'#': ROCK, '=': PLAT, 'A': SW_OFF, 'B': SW_OFF}.get(ch, 0))
        if n > 1:                                                           # (se entra a la altura a la que se sale)
            for r, line in enumerate(rows, 1):
                if line[-1] in 'DX.': self.rect(1, r, 1, r, 0)
        for (c0, r0, c1, r1), wall in [(b, ICE) for b in back] + ([(pit, ROCK)] if pit else []):
            for r in range(r0, r1 + 1):
                for c in range(c0, c1 + 1): self.L.set_bg(self.off + c, self.dy + r, wall)
        source = {k: src for src, moved in (wires or {}).items() for k in moved}
        def put(ch, typ, c, r, **props):
            if ch in source: self.driven(at[source[ch]][0], typ, c, r, **props)
            else: self.ident += 1; self.ent(typ, c, r, id=self.ident, **props)
        for i, ch in enumerate('Tt'): put(ch, 'crusher', *at[ch][0], dir=WAY[way][i], twin=1)
        for ch in 'pqP':
            for c, r in at.get(ch, []): self.plate(c, r, 'latch' if ch == 'P' else 'hold')
        for ch, typ, props in (('g', 'trailgummy', {'dir': 'right'}), ('}', 'turnarrow', {'dir': 'right'}), ('{', 'turnarrow', {'dir': 'left'})):
            for c, r in at.get(ch, []): put(ch, typ, c, r, **props)
        for i, (c, r) in enumerate(at.get('M', [])): self.driven(at['pq'[i]][0], 'popspikes', c, r)
        for c, r in at.get('o', []): self.ent('burrow', c, r)
        if 'X' in at: self.crack(*at['X'][-1], len(at['X']), 1)
        if 'D' in at: self.driven(at[source['D']][0], 'door', *at['D'][-1], width=1, height=len(at['D']), stay=True)

    def snowed(self):
        """La meta, y nieve sobre la roca que tiene aire encima"""
        L, W, top = self.L, self.w, self.top
        L.rect(W - 5, top - 2, W - 1, top, 0)
        for r in range(top - 2, top + 1): L.set(W - 2, r, FINISH)
        for r in range(1, self.h):
            for c in range(1, W + 1):
                if L.g[r][c - 1] == ROCK and L.g[r - 1][c - 1] in (0, FINISH, PLAT): L.g[r][c - 1] = SNOW
        return L


GLACIER = ('''\
######################
#..........#...B....##
#..........#........##
#..........#........##
#..........#......t.##
#..........###########
#....................#
#....................#
#...A................D
#....................D
#......T.............D
######################''', '''\
##########################
#......###...............#
#......###...............#
#......###...............#
#......###...............#
#......###...............#
#...T..###..........t....#
#..===.###...............#
#.........................
#.===.....................
#.........................
##########........########
##########........########
##########=.......########
##########........########
##########################''', '''\
##########################
#..........###.......t####
#..........#####.#########
#..........#####.#########
#..........#####B#########
#..........###############
#........................#
#........................#
#...A....................D
#..........#.............D
#......T...#.............D
##########################''', '''\
##############################
#............#################
#............#################
##...........#################
#B...........#################
##...........#################
#........===.#################
#........T...#.......#.......#
#......=====.D....t..#.......X
#...===......D...............X
#..........P.D.....#.........X
##############################''', '''\
###################################
#...............................###
#...............................###
##..............................###
#B..............................###
##.========.....................###
#.............................P.###
#.==...T.....................######
#.=========..........##........X..D
#....................#t#..===..X..D
#....====......................X..D
################.......############
################.......############
################=......############
################.......############
###################################''')


def glaciar_gemelos():
    P = Drawn('El Glaciar de los Gemelos', "The Twins' Glacier", GLACIER, 'twins', 11, 16, 250, 'montana_2')
    # 1 ─ a la derecha el tuyo, a la izquierda su hermano
    P.drawn(11, (22, 10), 4, '^', {'A': 'Tt', 'B': 'D'}, back=[(13, 2, 20, 5)])
    P.deco('icicle', 14, 7, None); P.deco('snow_rock', 14, 11, None); P.deco('snowy_fir_small', 19, 11, None)
    # 2 ─ el hermano es la piedra de paso (grieta de 8 y roca hasta casi el suelo antes de ella: un doble salto TARDÍO cruza 7 desde el suelo y más de 9 desde lo alto)
    P.drawn(11, (25, 10), 7, pit=(11, 12, 18, 15))
    P.deco('snowy_pine', 21, 11, None); P.deco('snowy_fir_small', 24, 11, None)
    # 3 ─ primero hacia donde no es: la distancia
    P.drawn(11, (26, 10), 4, 'v', {'A': 'Tt', 'B': 'D'}, back=[(15, 2, 22, 2), (17, 3, 17, 4)])
    P.deco('icicle', 19, 7, None); P.deco('snowman', 20, 11, None); P.deco('snow_rock', 16, 11, None)
    # 4 ─ cada uno a lo suyo, y a la vez
    P.drawn(11, (30, 10), 4, '<', {'P': 'Tt', 'B': 'D'})
    P.deco('snow_rock', 24, 11, None); P.deco('snowy_fir_small', 27, 11, None)
    # 5 ─ todo (la roca de la derecha del hermano: lanzado sin haberlo bajado, no llega al muro)
    P.drawn(11, (35, 10), 4, '<', {'P': 'Tt', 'B': 'D'}, pit=(17, 12, 23, 15))
    P.deco('snowy_fir_small', 14, 11, None)
    return P.snowed()


EXPEDITION = ('''\
########################
#......................#
#......................#
#................t.....#
#.g..................o.#
############.###########
#...........#..........#
#......................#
#....T...........A.....#
#...=========..........D
#......................D
########################''', '''\
########################
#.........#......t.....#
#.........#............#
#......................#
#.g..................o.#
########.###############
#.......#..............#
#......................#
#......................#
#.==...................#
#....T............A....D
#...============.......D
#......................D
########################''', '''\
##########################
#..............#.........#
#..............#.........#
#..............#..t......#
#.g................MM..o.#
############.#############
#...........#............#
#........................#
#...T..................A.#
#.=========..............D
#....====...p......q.....D
##########################''', '''\
##############################
#............................#
#............................#
#.............t..............#
#.g.........}...{..........o.#
########.##########.##########
#.......#..........#.........#
#............................#
#.............T..............#
#........==============......#
#...A.....................B..D
#.....................==.....D
#............................D
##############################''', '''\
################################
################################
################################
#.............t...........X....#
#.g..........}........{...X..o.#
########.#######################
##......#......................#
#B.............................#
##...........T.................#
#........=============.........#
#...A........................P.D
#.................===.......==.D
#..............................D
################################''')


def expedicion_gummy():
    P = Drawn('La Expedición del Gummy', "The Gummy's Expedition", EXPEDITION, 'expedition', 13, 14, 300, 'montana_1')
    # 1 ─ el hermano, de puente
    P.drawn(11, (22, 5), 4, wires={'A': 'g', 'o': 'D'})
    P.deco('snow_rock', 21, 11, None); P.deco('icicle', 16, 7, None)
    # 2 ─ su techo: subir el tuyo antes de bajarlo
    P.drawn(13, (22, 5), 4, wires={'A': 'g', 'o': 'D'})
    P.deco('snowy_fir_small', 21, 13, None); P.deco('icicle', 14, 7, None)
    # 3 ─ tres cosas a la vez
    P.drawn(11, (24, 5), 4, wires={'A': 'g', 'o': 'D'})
    P.deco('icicle', 17, 7, None); P.deco('snow_rock', 17, 11, None)
    # 4 ─ el mismo puente, dos veces
    P.drawn(13, (28, 5), 4, wires={'A': 'g', 'B': '{', 'o': 'D'})
    P.deco('snowman', 12, 13, None); P.deco('icicle', 23, 7, None); P.deco('snowy_fir_small', 18, 13, None)
    # 5 ─ todo
    P.drawn(13, (30, 5), 4, '<', {'A': 'g', 'P': 'Tt', 'B': '{', 'o': 'D'})
    P.deco('snow_rock', 12, 13, None); P.deco('icicle', 24, 7, None); P.deco('snowy_fir_small', 17, 13, None)
    return P.snowed()


if __name__ == '__main__': main((glaciar_gemelos, expedicion_gummy))
