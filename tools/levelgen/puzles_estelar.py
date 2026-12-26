#!/usr/bin/env python3
"""Los dos niveles de PUZLES de la Isla Estelar (docs/design/puzzle-rooms-starway.md; docs/gameplay/puzzle-rooms.md): el POLVO DE ESTRELLAS y los Bloques Beep.
  esclusas_estelares  1 va a donde va el polvo · 2 cuenta los de debajo · 3 las esclusas · 4 la vía muerta · 5 dos pozos, un disparo · 6 todo
  gummy_astronauta    1 el salto lunar · 2 dale la vuelta a medio camino · 3 al compás · 4 los suelos se turnan · 5 sujétamela · 6 todo
Cada sala ES su dibujo, casilla a casilla (puzles_lib.Drawn), el mismo del diseño (aprobado por el usuario). La solución de cada una la ejecuta tools/tests/puzzle_rules.
Dibujo, además de lo de Drawn: 1 2 cristales rosas y cian · ^ v pinchos · t trampolín · i bloque que esconde uno · b cinta · R r botones de reinicio (el de la entrada lo pone
  Drawn) · T U V Aplastadores. Las zonas de gravedad no se ven en el dibujo entero: van aparte (`zones`), con la letra de su Activador si la mueve uno.
Cada sala tiene su fila de entrada (`enter`): la puerta de una da al suelo de la siguiente, y las salas suben y bajan.

    python3 tools/levelgen/puzles_estelar.py esclusas_estelares | gummy_astronauta      escribe el nivel (¡pisa lo que haya!)
"""
import sys
from lib import DOWN, FINISH, UP
from puzles_lib import Drawn, Theme, main, tid

ROCK, TOP = tid(62), tid(61)
PINK, CYAN = tid(45), tid(47)
BELT = 144


class Star(Drawn):
    PLAT, feet = tid(68), None

    def star(self, enter, look, sign, wires=None, cubes=None, zones=(), pops=None):
        """`enter` = la fila en la que se entra; `zones` = (tipo, c0, r0, c1, r1[, letra de su Activador]); `pops` = {letra: potencia de su trampolín}"""
        n, w = len(self.rooms), self.widths[len(self.rooms)]
        rows, at = self.maps[n], {}
        for r, line in enumerate(rows, 1):
            if len(line) != w: sys.exit('sala %d, fila %d: mide %d y no %d' % (n + 1, r, len(line), w))
            for c, ch in enumerate(line, 1): at.setdefault(ch, []).append((c, r))
        dy = (self.feet or self.top) - enter
        self.room(look, sign, dy=dy, floor=enter + 1)
        self.rooms[-1]['h'] = len(rows)
        self.taken = {(sign, enter)} | {cell for ch, cells in at.items() if ch not in '#.' for cell in cells}
        tiles = dict({'#': self.t.wall, '=': self.PLAT, '1': PINK, '2': CYAN}, **{a: 14 for a in self.ACTS})
        for r, line in enumerate(rows, 1):
            for c, ch in enumerate(line, 1): self.rect(c, r, c, r, tiles.get(ch, 0))
        for ch, way in (('^', UP), ('v', DOWN)):
            for c, r in at.get(ch, []): self.spikes(c, c, r, way)
        if n: self.dig(1, enter - 1, 1, enter)                              # (se entra a la altura a la que se sale de la de antes)
        source = {k: src for src, moved in (wires or {}).items() for k in moved}

        def obey(cells, typ, c, r, **props):                                # (lo mueve cualquiera de esas casillas)
            self.driven(cells[0], typ, c, r, **props)
            for cc, rr in cells[1:]: self.links.append({'col': self.off + cc, 'row': self.dy + rr, 'to': self.ident})
        def put(ch, typ, c, r, **props):
            if ch in source: obey(at[source[ch]], typ, c, r, **props)
            else: self.ident += 1; self.ent(typ, c, r, id=self.ident, **props)
        for kind, c0, r0, c1, r1, *act in zones:
            box = dict(kind=kind, corner={'col': self.off + c1, 'row': self.dy + r1})
            if act: obey(at[act[0]], 'gravityzone', c0, r0, **box)
            else: self.ent('gravityzone', c0, r0, id=0, **box)
        for ch, props in (cubes or {}).items(): put(ch, 'crusher', *at[ch][0], **props)
        for ch in 'pqP':
            for c, r in at.get(ch, []): self.plate(c, r, 'latch' if ch == 'P' else 'hold')
        for ch, typ, way in (('g', 'trailgummy', 'right'), ('}', 'turnarrow', 'right'), ('{', 'turnarrow', 'left')):
            for c, r in at.get(ch, []): put(ch, typ, c, r, dir=way)
        for ch, power in (pops or {}).items():
            for c, r in at.get(ch, []):
                if ch == 't': self.ent('trampoline', c, r, power=power)
                else: self.rect(c, r, c, r, 0); self.ent('popblock', c, r, item='trampoline', power=power)
        if 'b' in at:
            (c0, r0), (c1, _) = at['b'][0], at['b'][-1]
            put('b', 'conveyor', c0, r0, dir=-1, speed=BELT, corner={'col': self.off + c1, 'row': self.dy + r0})
        for c, r in at.get('o', []): self.ent('burrow', c, r)
        for c, r in at.get('r', []): self.ent('roomreset', c, r)
        if 'X' in at: self.crack(at['X'][0][0], at['X'][-1][1], len({r for _, r in at['X']}), len({c for c, _ in at['X']}))
        if 'D' in at: obey(at[source['D']], 'door', *at['D'][-1], width=1, height=len(at['D']), stay=True)
        self.feet = dy + max(r for r, line in enumerate(rows, 1) if line[-1] in 'DX.')

    def dress(self, **spots):
        """Los adornos: `gauge`, que cuelga, va en la casilla de debajo del techo; lo demás, en la de encima del suelo. Nada en el aire ni encima de lo que hay que mirar"""
        rows, wrong = self.maps[len(self.rooms) - 1], []
        for key, cells in spots.items():
            name, sub = NAMES[key]
            for c, r in cells:
                if rows[r - 1][c - 1] != '.' or rows[r - 2 if key == 'gauge' else r][c - 1] != '#' or (c, r) in self.taken: wrong.append((key, c, r))
                self.deco(name, c, r, sub)
        if wrong: sys.exit('sala %d, adornos mal puestos: %s' % (len(self.rooms), wrong))

    def ended(self):
        """La meta, a la altura a la que se sale de la última; y piedra lunar sobre la roca que tiene aire encima"""
        L, W, feet = self.L, self.w, self.feet
        L.rect(W - 5, feet - 2, W - 1, feet, 0)
        for r in range(feet - 2, feet + 1): L.set(W - 2, r, FINISH)
        for r in range(1, self.h):
            for c in range(1, W + 1):
                if L.g[r][c - 1] == self.t.wall and L.g[r - 1][c - 1] in (0, FINISH, self.PLAT): L.g[r][c - 1] = self.t.floor
        return L


NAMES = dict(gauge=('hanging_gauge', None), wheel=('lock_wheel', None), buoy=('moored_buoy', None), rocket=('launch_pad', None), flag=('moon_flag', None),
             lamp=('star_lantern', None), flower=('moon_flower', 3), shard=('crystal_shard', 4))


def level(name, name_en, rooms, sign, top, h, par):
    # (de noche, pero con toda la luz: hay que distinguir los colores)
    return Star(Theme(ROCK, TOP, ROCK, ROCK, 'starway', 'via_estelar'), name, name_en, rooms, sign, top, h, par,
                {'beat': {'period': 4, 'start': 'pink'}, 'time': 'night', 'light': 'none'})


LOCKS = ('''\
########################
#......................#
#......................X
#......................X
#.....'..........#######
#.....'......###########
#.....'..==..###########
#.....'......'..########
#.....'..==..'..########
#..A..'......'..########
#.....'......'..########
#R....'...T..'..########
########################''', '''\
########################
#......................#
#..A...................#
#......................#
#R....T....,....U..V...#
###########,############
###########,############
###########,############
###########,...........X
###########,.........r.X
###########,############
##########r,############
########################''', '''\
############################
############################
##T....1..........,2.....E##
##################,#########
##################,#########
############################
#..........................#
#..........................#
#....A.....................D
#..........................D
#R.........................D
############################''', '''\
########################
########################
########################
#.............##########
#.............##########
#.............##.......#
#...........,.##........
#...........,.##........
#...........,.#####X####
#.A.C.......,.......####
#...........,......=####
#R.....U..T.,.......####
########################''', '''\
##########################
#........................#
#......................P.#
#R..U..,.....T..,....#####
#######,########,#########
#######1########1......X.D
#######,########,...r..X.D
#######2########2#########
#######,########,#########
#######1##################
#######,..............E###
#######2##################
#######r##################
##########################''', '''\
########################
#......................#
#......................#
#......................#
#......................#
#......................X
#......................X
#.........111..........#
#......................#
#.A......C.............#
#......................#
#R.......U.............#
####.T.#################
########################''')


def esclusas_estelares():
    P = level('Las Esclusas Estelares', 'The Star Locks', LOCKS, 'locks', 30, 60, 330)
    RIGHT = dict(dir='right')
    # 1 ─ va a donde va el polvo
    P.star(12, (24, 4), 3, {'A': 'T'}, {'T': RIGHT}, [('low', 7, 5, 7, 12), ('low', 14, 8, 14, 12)])
    P.dress(gauge=[(4, 2), (12, 2)], wheel=[(9, 12)], buoy=[(16, 5)], lamp=[(21, 4)], flower=[(5, 12), (19, 4)], shard=[(10, 12), (16, 12)])
    # 2 ─ cuenta los que pasan por debajo
    P.star(5, (24, 10), 3, {'A': 'T'}, {'T': RIGHT, 'U': RIGHT, 'V': RIGHT}, [('high', 12, 5, 12, 12)])
    P.dress(gauge=[(8, 2), (20, 2)], buoy=[(15, 5)], lamp=[(19, 10)], flower=[(9, 5), (21, 10)], shard=[(16, 5), (14, 10)])
    # 3 ─ las esclusas
    P.star(11, (26, 3), 3, {'A': 'T', 'E': 'D'}, {'T': RIGHT}, [('high', 19, 3, 19, 5)])
    P.dress(gauge=[(9, 7), (21, 7)], wheel=[(15, 11)], buoy=[(24, 11)], lamp=[(19, 11)], flower=[(8, 11), (22, 11)], shard=[(12, 11)])
    # 4 ─ la vía muerta
    P.star(12, (20, 9), 3, {'A': 'U'}, {'T': RIGHT, 'U': dict(dir='up')}, [('high', 13, 7, 13, 12, 'C')])
    P.dress(gauge=[(3, 4), (10, 4)], wheel=[(16, 12)], lamp=[(18, 8)], flower=[(6, 12), (22, 8)], shard=[(14, 12), (23, 8)])
    # 5 ─ dos pozos, un disparo
    P.star(4, (26, 7), 3, {'P': 'TU', 'E': 'D'}, {'T': RIGHT, 'U': RIGHT}, [('high', 8, 4, 8, 13), ('high', 17, 4, 17, 9)])
    P.dress(gauge=[(6, 2), (15, 2)], wheel=[(12, 4)], lamp=[(20, 4), (12, 11)], flower=[(10, 4), (22, 7), (19, 11)], shard=[(16, 11)])
    # 6 ─ todo
    P.star(12, (24, 7), 3, {'A': 'T'}, {'T': RIGHT, 'U': RIGHT}, [('high', 2, 2, 23, 13, 'C')])
    P.dress(gauge=[(5, 2), (18, 2)], wheel=[(14, 12)], buoy=[(20, 12)], lamp=[(17, 12)], flower=[(9, 12), (22, 12)], shard=[(12, 12)])
    return P.ended()


ASTRO = ('''\
############################
#..........................#
#..........................#
#..........................#
#..........................#
#..........................#
#..........................#
#..........................#
#.g.............t........o.#
#######i#i#i^^###^^^^#######
#...........##########.....#
#...B......................D
#..........................D
#R....#######..............D
############################''', '''\
##################################
#...............................##
#....#######.............#########
#....#######.............#########
#....vvvvvvv.............vvvvvvv.#
#................................#
#................................#
#................................#
#.g....t.........t.........t...o.#
########^########^^^^^^####^######
#.......#.......########...#.....#
#...B...C........................D
#................................D
#R...............................D
##################################''', '''\
###################################
#.................................#
#.................................#
#.................................#
#.g.............................o.#
####1111111##2222222##1111111######
#...^^^^^^^^^^^^^^^^^^^^^^^^^.....#
#...#########################.....#
#.................................#
#....P............................D
#..===............................D
#R................................D
###################################''', '''\
############################
#.............#............#
#.............#............#
#.g...........#............#
####1111111111##############
####^^^^^^................##
##########.........}......##
##########2222222222222222##
#..........................#
#.o........{............^^^#
############################
#..........................#
#....P..A..................D
#..===.....................D
#R.........................D
############################''', '''\
##############################
#...............A...##########
#...................##########
#...........,,,,.T.,##########
#...........,,,,###,##########
#...........,,,,###,##########
#...B.......,,,,###,##########
#...........,,,,###,##########
#R..........,,,,###,##########
###################,##########
#..................,.........D
#.gq...............,...r.o...D
####bbb############,##########
##############################''', '''\
###################################
#.................................#
#...................#######.......#
#...................#######.......#
#...................vvvvvvv.......#
#.................................#
#.................................#
#.................................#
#.g...t..............t..........or#
#######^^^^^#######.##^#1111111####
#......######,,,,,,,,.##^^^^^^^#..#
#....P..C....,,,,,,,,..#########..D
#..===.......,,,,,,,,.............D
#R...........,,T,,,,,.............D
###################################''')


def gummy_astronauta():
    P = level('El Gummy Astronauta', 'The Astronaut Gummy', ASTRO, 'astro', 30, 80, 330)
    OPEN = {'B': 'g', 'o': 'D'}
    # (en las que van al compás se sale con una placa de un solo uso: el mal momento cuesta el reinicio. Con un Activador, la 3 se abría aporreándolo)
    ONCE = {'P': 'g', 'o': 'D'}
    # 1 ─ el salto lunar
    P.star(14, (26, 9), 3, OPEN, None, [('low', 5, 2, 26, 9)], {'i': 1.5, 't': 1.5})
    P.dress(rocket=[(24, 9)], flag=[(15, 9), (21, 14)], lamp=[(17, 14)], flower=[(24, 14), (6, 9)], shard=[(15, 14)])
    # 2 ─ dale la vuelta a medio camino
    P.star(14, (32, 9), 3, OPEN, None, [('low', 5, 2, 32, 9, 'C')], {'t': 1.5})
    P.dress(flag=[(14, 9), (14, 14), (31, 14)], lamp=[(20, 14), (26, 9)], flower=[(6, 14), (24, 14)], shard=[(11, 14), (30, 9)])
    # 3 ─ al compás
    P.star(12, (33, 5), 3, ONCE)
    P.dress(rocket=[(32, 12)], flag=[(31, 5), (13, 12)], lamp=[(21, 12)], flower=[(7, 12), (26, 12)], shard=[(17, 12)])
    # 4 ─ los suelos se turnan
    P.star(15, (3, 10), 3, dict(ONCE, A='{}'))
    P.dress(flag=[(17, 15), (19, 4)], lamp=[(12, 15), (7, 10)], flower=[(6, 15), (22, 15), (23, 4)], shard=[(14, 15), (18, 10)])
    # 5 ─ sujétamela
    P.star(9, (26, 12), 3, dict(OPEN, A='b'), {'T': dict(dir='right')}, [('high', 13, 4, 16, 9, 'q'), ('high', 20, 4, 20, 13, 'q')])
    P.dress(rocket=[(9, 9)], lamp=[(12, 12)], flower=[(6, 9), (17, 12)], shard=[(12, 9), (22, 12)])
    # 6 ─ todo
    P.star(14, (33, 9), 3, ONCE, {'T': dict(dir='right')}, [('low', 5, 2, 34, 9, 'C'), ('high', 14, 11, 21, 14, 'C')], {'t': 1.5})
    P.dress(rocket=[(5, 9)], flag=[(16, 9), (27, 14)], lamp=[(11, 14), (31, 14)], flower=[(7, 14), (24, 14)], shard=[(18, 9), (29, 14)])
    return P.ended()


if __name__ == '__main__': main((esclusas_estelares, gummy_astronauta))
