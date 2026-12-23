#!/usr/bin/env python3
# tools/levelgen/levels_flappy_oceano_test.py
# La ETAPA DE PRUEBA del Océano (docs/design/flappy-zone-6-ocean.md): assets/levels/_flappy_oceano.json; no es un nivel de la campaña
# (empieza por '_'): la usan las pruebas (flappy_flight, menu_flow). Tramos: 1 la marea y las olas; 2 peces; 3 trombas;
# 4 la espuma con tablones; 5 la flota. Escribe SOLO ese archivo.
#   python3 tools/levelgen/levels_flappy_oceano_test.py
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from flappy_lib import Course

s = Course(start=21, background='ocean', mud='sea')
a = s.pillars(10, [(4, 5), (6, 5), (6, 5), (4, 5), (6, 5)])                              # 1 marea y olas
s.tide(a[0][0] - 3, a[2][0] + 4, 2.5); s.rollers(a[3][0] - 5, a[4][0] + 6, 2)
s.mid('flapcharge', a[1])
s.skip(5)
b = s.pillars(10, [(4, 5), (5, 5), (3, 5)])                                              # 2 peces
s.fish(b[0][0] - 4); s.fish(b[0][0] + 6, first=1); s.fish(b[1][0] + 5, 7); s.fish(b[2][0] + 5, 4, -4, first=0.5)
s.mid('flapcharge', b[1]); s.put('apple', b[2][0] + 4, 4)
s.skip(6)
c = s.pillars(14, [(4, 5), (5, 5), (3, 5)])                                              # 3 trombas
s.spout(c[0][0] + 9, -4); s.spout(c[1][0] + 9, -4, 7, first=1)
s.mid('flapcharge', c[2])
s.skip(6)
d = s.pillars(10, [(4, 5), (6, 5), (3, 5), (5, 5)])                                      # 4 la espuma
s.spray(d[0][0] - 5, d[-1][0] + 3, hail=1.0)
s.mid('flapcharge', d[2]); s.put('apple', d[3][0] + 6, 5)
s.skip(6)
e = s.pillars(13, [(4, 5), (3, 5), (5, 5), (4, 5)])                                      # 5 la flota
s.boat(e[0][0] + 7); s.boat(e[1][0] + 7, 'fan', first=0.8); s.boat(e[2][0] + 7, 'lob'); s.rollers(e[2][0] + 1, e[3][0] - 1, 1.5)
s.mid('flapcharge', e[2])
s.write('_flappy_oceano', "Océano de prueba", "Test ocean", 205)
