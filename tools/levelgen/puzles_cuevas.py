#!/usr/bin/env python3
"""Los dos niveles de PUZLES de las Cuevas (docs/design/puzzle-rooms-caves.md; docs/gameplay/puzzle-rooms.md): el ENSAYO de la Campana del Eco.
  campanario_hundido  1 en dos sitios a la vez · 2 sin vuelta · 3 el ascensor · 4 el escalón que ya no está · 5 la puerta que se acuerda · 6 todo
  gummy_espeleologo   1 a cuatro pies · 2 a cuatro manos · 3 el puente es la escalera · 4 primero sujeta, luego golpea · 5 todo
Cada sala ES su dibujo, casilla a casilla (puzles_lib.Drawn), el mismo del diseño (aprobado por el usuario). La solución de cada una la ejecuta tools/tests/puzzle_rules.
Dibujo, además de lo de Drawn: b d campanas (`bells` = {'b': segundos}) · R r botones de reinicio (el de la entrada lo pone Drawn) · T U Aplastadores ·
  K reja que solo se abre mientras su fuente está encendida · N Y pinchos fuera hasta que cambia su fuente · Q W pinchos que salen cuando cambia

    python3 tools/levelgen/puzles_cuevas.py campanario_hundido | gummy_espeleologo      escribe el nivel (¡pisa lo que haya!)
"""
import sys
from puzles_lib import Drawn, Theme, main, tid

ROCK = tid(1)


class Echo(Drawn):
    PLAT = tid(10)

    def heard(self, floor, look, sign, bells, wires=None, cubes=None, bars=()):
        """`Drawn.drawn`, más las campanas, las rejas de placa, los pinchos y el segundo reinicio"""
        at = {}
        for r, line in enumerate(self.maps[len(self.rooms)], 1):
            for c, ch in enumerate(line, 1): at.setdefault(ch, []).append((c, r))
        self.drawn(floor, look, sign, wires, cubes, bars=bars)
        self.taken = {(sign, floor)} | {cell for ch, cells in at.items() if ch not in '#.' for cell in cells}
        source = {k: at[src][0] for src, moved in (wires or {}).items() for k in moved}
        if 'K' in at: self.driven(source['K'], 'door', *at['K'][-1], width=1, height=len(at['K']), stay=False)
        for ch, out in (('N', True), ('Y', True), ('Q', False), ('W', False)):
            for c, r in at.get(ch, []): self.driven(source[ch], 'popspikes', c, r, out=out)
        for ch, time in bells.items(): self.ent('echobell', *at[ch][0], time=time)
        for c, r in at.get('r', []): self.ent('roomreset', c, r)

    def dress(self, **spots):
        """Lo de la cueva: `st` estalactitas y `rope` sogas cortadas (en la casilla de debajo del techo); `sm` estalagmitas, `cry` cristales y
        `bone` huesos, `glow` setas (en la casilla de encima del suelo). Nada en el aire ni encima de lo que hay que mirar"""
        rows, wrong = self.maps[len(self.rooms) - 1], []
        kind = dict(st=('stalactite', None), rope=('cut_rope', None), sm=('stalagmite', None), cry=('cave_crystals', None), bone=('bones', 3), glow=('glow_mushroom', 4))
        for name, cells in spots.items():
            for c, r in cells:
                if rows[r - 1][c - 1] != '.' or rows[r - 2 if name in ('st', 'rope') else r][c - 1] != '#' or (c, r) in self.taken: wrong.append((name, c, r))
                self.deco(kind[name][0], c, r, kind[name][1])
        if wrong: sys.exit('sala %d, adornos mal puestos: %s' % (len(self.rooms), wrong))


def level(name, name_en, rooms, sign, top, h, par, music):
    return Echo(Theme(ROCK, ROCK, ROCK, ROCK, 'cave', music), name, name_en, rooms, sign, top, h, par, {})


BELFRY = ('''\
########################
########################
#T..........K........E##
########################
#......................#
#......................#
#......................#
#......................#
#...B..b...............D
#......................D
#R..................p..D
########################''', '''\
########################
#......................#
#......................#
#......................#
#......................#
#......................#
#......................#
#.........T............#
#...b....===...........X
#......==..............X
#R.....................X
#############...########
#############...########
#############...########
#############...########
#############...########
#############A..########
#############...########
#############..r########
########################''', '''\
########################
#########..............#
#########..............#
#########..............#
#########..............#
#########..............#
#########...###........#
#########...###........#
#...........###........#
#...........###........#
#..b.....T..###.........
#...........###.........
#R...###....###.........
########################''', '''\
########################
#......................#
#......................#
#..........A...........#
#......................#
#......................#
#......................#
#.........###..........#
#..b...................D
#......................D
#R...T.................D
########.......#########
########.......E########
########################''', '''\
##########################
##########################
#.A...Kb.................#
#.....K..................#
#r....K..................#
##########...............#
#........................#
#...........==...........#
#........................X
#..........==.G..........X
#R.....T......p....#.....X
###############...########
###############...########
##########################''', '''\
########################
#..........#############
#..........#############
#....d.....#############
#..........#############
#..#.......#############
#..#####...#############
#..#####...#############
#r.#####...............#
##A#####...............#
########..T....b.......X
#......................X
#R..........#..........X
########################''')


def campanario_hundido():
    P = level('El Campanario Hundido', 'The Sunken Belfry', BELFRY, 'belfry', 14, 24, 300, 'cuevas_1')
    RIGHT = dict(dir='right')
    # 1 ─ en dos sitios a la vez
    P.heard(11, (23, 10), 3, {'b': 10}, {'B': 'T', 'p': 'K', 'E': 'D'}, {'T': RIGHT})
    P.deco('belfry_frame', 13, 11, None)
    P.dress(st=[(3, 5), (18, 5), (23, 5)], cry=[(19, 11)], glow=[(4, 11), (17, 11)])
    # 2 ─ sin vuelta
    P.heard(11, (23, 10), 3, {'b': 10}, {'A': 'T'}, {'T': RIGHT})
    P.deco('broken_bell', 20, 11, None)
    P.dress(rope=[(15, 2)], st=[(3, 2), (10, 2), (19, 2), (22, 2)], glow=[(12, 11), (18, 11)], bone=[(15, 19)])
    # 3 ─ el ascensor
    P.heard(13, (23, 12), 3, {'b': 12}, None, {'T': RIGHT})
    P.deco('belfry_frame', 19, 13, None)
    P.dress(rope=[(7, 9)], st=[(12, 2), (17, 2), (22, 2)], sm=[(14, 6)], glow=[(11, 13), (22, 13)], cry=[(16, 13)])
    # 4 ─ el escalón que ya no está
    P.heard(11, (23, 10), 3, {'b': 14}, {'A': 'T', 'E': 'D'}, {'T': RIGHT})
    P.deco('broken_bell', 19, 11, None)
    P.dress(rope=[(7, 2), (18, 2)], st=[(2, 2), (14, 2), (22, 2)], glow=[(17, 11), (22, 11)], bone=[(14, 13)])
    # 5 ─ la puerta que se acuerda
    P.heard(11, (25, 10), 3, {'b': 14}, {'A': 'T', 'p': 'K'}, {'T': RIGHT}, bars=[(15, 11)])
    P.deco('belfry_top', 23, 11, None)
    P.dress(rope=[(18, 3)], st=[(12, 3), (22, 3), (4, 7)], glow=[(11, 11), (21, 11)], cry=[(5, 11)])
    # 6 ─ todo
    P.heard(13, (23, 12), 3, {'b': 12, 'd': 14}, {'A': 'T'}, {'T': RIGHT})
    P.deco('broken_bell', 19, 13, None)
    P.dress(rope=[(18, 9)], st=[(2, 2), (10, 2), (22, 9)], glow=[(8, 13), (22, 13)], cry=[(5, 13)])
    return P.snowed()


CAVING = ('''\
##########################
#........................#
#........................#
#........................#
#.g.........N..Y......o..#
##########################
#........................#
#........................#
#........................#
#........................#
#.......b..B.............D
#........................D
#R..p.................q..D
##########################''', '''\
############################
#..........................#
#.g.....Q...W...N...Y....o.#
############################
#.................#........#
#...B..b..........#........D
#.................#........D
#R................#........D
#########...##....#....#####
#########...##....#...=#####
#########...##....#.C..#####
#########...##.......==#####
#########r..##.........#####
##########A#################
############################''', '''\
########################
#....................###
#....................###
#..................B.###
#....................###
#....................###
#...........############
#.....b..............###
#....................###
#.......g..........o.###
#....######T##########.D
#......................D
#R.#...................D
########################''', '''\
##########################
#........................#
#.g......................#
######T#######U####..#####
#........................#
#.o...................{..#
######.#######.###########
#.....#.......#.K........#
#....b..B.......K...C....D
#...............K........D
#R.......p......K........D
##########...#############
##########...#############
##########...#############
##########...#############
##########r..#############
###########A##############
##########################''', '''\
##############################
#............................#
#............C...............#
#............................#
#............................#
#######.################..####
#.g.......W..N...Y...o.#..####
#######.################..####
#....................#.......#
#....................#.......#
#..b...T..B..........#.......D
#....................#.......D
#R...#.=.......p.....#.......D
##############################''')


def gummy_espeleologo():
    P = level('El Gummy Espeleólogo', 'The Caving Gummy', CAVING, 'caving', 14, 24, 330, 'cuevas_2')
    DOWN = dict(dir='down')
    # 1 ─ a cuatro pies
    P.heard(13, (23, 5), 3, {'b': 12}, {'B': 'g', 'p': 'N', 'q': 'Y', 'o': 'D'})
    P.deco('belfry_frame', 18, 13, None)
    P.dress(st=[(2, 2), (9, 2), (20, 2), (4, 7), (22, 7)], glow=[(9, 13), (21, 13)], cry=[(8, 5)])
    # 2 ─ a cuatro manos
    P.heard(8, (26, 3), 3, {'b': 10}, {'B': 'g', 'A': 'QN', 'C': 'WY', 'o': 'D'})
    P.deco('broken_bell', 25, 8, None)
    P.dress(rope=[(14, 5)], st=[(5, 2), (15, 2), (24, 2), (3, 5), (22, 5)], glow=[(5, 8), (24, 8)], bone=[(12, 13), (17, 13)])
    # 3 ─ el puente es la escalera
    P.heard(13, (20, 10), 5, {'b': 14}, {'B': 'g', 'o': 'D'}, {'T': dict(dir='right')})
    P.deco('broken_bell', 18, 13, None)
    P.dress(rope=[(16, 2)], st=[(3, 2), (10, 2), (14, 8)], glow=[(6, 13), (21, 13)], cry=[(14, 13)])
    # 4 ─ primero sujeta, luego golpea
    P.heard(11, (3, 6), 3, {'b': 12}, {'B': 'g', 'A': 'T', 'C': 'U', 'p': 'K', 'o': 'D'}, {'T': DOWN, 'U': DOWN})
    P.deco('broken_bell', 23, 11, None)
    P.dress(rope=[(24, 2)], st=[(3, 2), (11, 2), (12, 5), (18, 5), (19, 8)], glow=[(5, 11), (19, 11)], bone=[(13, 16)])
    # 5 ─ todo
    P.heard(13, (22, 7), 3, {'b': 17}, {'B': 'g', 'C': 'WY', 'p': 'N', 'o': 'D'}, {'T': dict(dir='up')})
    P.deco('belfry_frame', 19, 13, None)
    P.dress(rope=[(24, 9)], st=[(3, 2), (10, 2), (19, 2), (27, 2), (3, 9), (14, 9)], glow=[(9, 13), (28, 13)], cry=[(25, 13)])
    return P.snowed()


if __name__ == '__main__': main((campanario_hundido, gummy_espeleologo))
