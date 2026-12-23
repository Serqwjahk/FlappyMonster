#!/usr/bin/env python3
# tools/levelgen/levels_flappy_oceano_boss.py
# La etapa del JEFE FINAL (zona 6 de la campaña Flappy, src/flappy/Zones.lua; docs/design/flappy-zone-6-ocean.md): ~50 columnas con un
# repaso de la zona (una marea, un pez, un barco, una tromba), tres cargas y una comida; la ARENA del Armatoste (flappy_lib.boss_arena: una
# pantalla, la cámara se para en ella) sobre la CANTERA de la isla fortaleza, sin mar debajo, y ~8 columnas hasta la meta. Música:
# `flappy_oceano` de camino y `tuffi` en la pelea. Escribe SOLO assets/levels/oceano_armatoste.json (el id va en las partidas: nunca se renombra).
#   python3 tools/levelgen/levels_flappy_oceano_boss.py
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import flappy_lib
from flappy_lib import Course, H

s = Course(start=18, background='ocean', mud='sea')
g = s.pillars(9, [(4, 4), (6, 4), (3, 4), (5, 4), (4, 4), (4, 4)])
s.mid('flapcharge', g[0])
s.tide(g[0][0] + 2, g[1][0] + 4, 2)
s.mid('flapcharge', g[1])
s.fish(g[1][0] + 4, 7, 1); s.boat(g[2][0] + 4)
s.mid('apple', g[3])
s.spout(g[3][0] + 5, -2, first=1); s.fish(g[4][0] + 4, 7, 1, first=1)
s.mid('flapcharge', g[4])

a0 = g[-1][0] + 7
arena = flappy_lib.boss_arena(a0, 'armatoste', music='tuffi')
arena['entities'] += [flappy_lib.ent('quarry', a0 - 1, H, corner={'col': a0 + 28, 'row': H})]
arena['entities'] += flappy_lib.mote_arc(g[2], g[3], 9)  # motas (puntos), al final de la lista
flappy_lib.write(os.path.join(flappy_lib.ROOT, 'assets', 'levels', 'oceano_armatoste.json'), "El Armatoste",
                 "The Contraption", a0 + 20 + 9, s.gaps, entities=s.entities(), arena=arena, background='ocean', mud='sea')
