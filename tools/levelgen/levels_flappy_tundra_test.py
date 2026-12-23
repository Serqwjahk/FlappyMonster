#!/usr/bin/env python3
# tools/levelgen/levels_flappy_tundra_test.py
# La ETAPA DE PRUEBA de la Tundra (docs/design/flappy-zone-5-tundra.md): assets/levels/_flappy_tundra.json; no es un nivel de la campaña
# (empieza por '_'): la usan las pruebas (flappy_flight, menu_flow). Tramos: 1 pinchos de hielo; 2 chorros de frío; 3 la ventisca;
# 4 focos; 5 todo junto. Escribe SOLO ese archivo.
#   python3 tools/levelgen/levels_flappy_tundra_test.py
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from flappy_lib import Course

s = Course(start=21, background='tundra', mud='ice')
a = s.pillars(9, [(4, 4), (5, 5), (3, 5), (6, 4), (4, 5)])                               # 1 pinchos
s.spike(a[1], 'up'); s.spike(a[2], 'down'); s.spike(a[3], 4, 4); s.spike(a[4], 'up'); s.spike(a[4], 'down', first=1.7)
s.mid('flapcharge', a[2])
s.skip(4)
b = s.pillars(10, [(4, 4), (3, 5), (6, 5), (4, 5)])                                      # 2 chorros
s.jet(b[1], 'up'); s.jet(b[2], 'down'); s.jet(b[3], 'up', first=1); s.jet(b[3], 9, 4)
s.mid('flapcharge', b[2]); s.put('apple', b[3][0] + 5, 5)
s.skip(6)
c = s.pillars(9, [(4, 5), (6, 5), (3, 5), (5, 5), (2, 5)])                               # 3 la ventisca
s.blizzard(c[0][0] - 5, c[-1][0] + 3, hail=0.9)
s.mid('flapcharge', c[3]); s.put('apple', c[4][0] + 6, 5)
s.skip(6)
d = s.pillars(12, [(5, 5), (4, 5), (6, 5), (4, 5)])                                      # 4 focos
s.light(d[0][0] + 6); s.light(d[1][0] + 6, first=1.5, tilt=-10); s.light(d[2][0] + 6, first=3)
s.mid('flapcharge', d[2])
s.skip(4)
e = s.pillars(11, [(5, 5), (3, 5), (6, 5), (4, 5)])                                      # 5 todo junto
s.spike(e[0], 'up'); s.jet(e[1], 'down'); s.light(e[1][0] + 5, first=2); s.spike(e[2], 'up'); s.blizzard(e[2][0] - 4, e[3][0] + 4, 'right', hail=0.9)
s.write('_flappy_tundra', "Tundra de prueba", "Test tundra", 205)
