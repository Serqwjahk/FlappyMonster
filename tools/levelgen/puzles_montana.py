#!/usr/bin/env python3
"""Los dos niveles de PUZLES de las Montañas Heladas (docs/design/puzzle-rooms-mountains.md; docs/gameplay/puzzle-rooms.md): los Aplastadores GEMELOS.
  glaciar_gemelos     1 al revés · 2 la piedra de paso · 3 la distancia · 4 los dos a la vez · 5 todo
  expedicion_gummy    1 el puente · 2 su techo · 3 tres cosas a la vez · 4 el mismo puente · 5 todo
Cada sala ES su dibujo, casilla a casilla, el mismo del diseño (aprobado por el usuario). La solución de cada una la ejecuta tools/tests/puzzle_rules.
Dibujo: # roca · = plataforma · A B Activadores · T el gemelo que mueves, t su hermano · D la puerta de salida · X muro agrietado · P placa de una vez ·
p q placas de pisar · M pinchos fuera · } { flechas · g Gummy · o madriguera

    python3 tools/levelgen/puzles_montana.py glaciar_gemelos | expedicion_gummy      escribe el nivel (¡pisa lo que haya!)
"""
from puzles_lib import Drawn, Theme, main, tid

SNOW, ROCK, ICE = tid(29), tid(51), tid(52)      # (las plataformas, tablas heladas: la repisa de hielo no: resbala, y empujando hay que parar en seco)
WAY = {'>': ('right', 'left'), '<': ('left', 'right'), '^': ('up', 'up'), 'v': ('down', 'down')}


class Twins(Drawn):
    """Salas dibujadas (puzles_lib.Drawn) con dos gemelos, T y t"""
    def __init__(self, name, name_en, rooms, sign, top, h, par, music):
        super().__init__(Theme(ROCK, SNOW, ROCK, ROCK, 'snow', music), name, name_en, rooms, sign, top, h, par, dict(snow=True, time='day'))

    def drawn(self, floor, look, sign, way='^', wires=None, back=(), pit=None):
        """`way` = hacia dónde salen; `back` = cámaras del hermano, con pared de hielo al fondo; `pit` = la grieta, de roca"""
        super().drawn(floor, look, sign, wires, {ch: dict(dir=WAY[way][i], twin=1) for i, ch in enumerate('Tt')},
                      back=[(b, ICE) for b in back] + ([(pit, ROCK)] if pit else []))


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
    P = Twins('El Glaciar de los Gemelos', "The Twins' Glacier", GLACIER, 'twins', 11, 16, 250, 'montana_2')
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
    P = Twins('La Expedición del Gummy', "The Gummy's Expedition", EXPEDITION, 'expedition', 13, 14, 300, 'montana_1')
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
