#!/usr/bin/env python3
# tools/levelgen/levels_flappy_taiga_boss.py
# La etapa del JEFE de la Taiga (zona 4 de la campaña Flappy, src/flappy/Zones.lua; Plan 8,
# docs/design/flappy-plan-8-pine-chopper.md): ~45 columnas con un repaso de la zona, que es lo que pide la pelea (ramas que sueltan su
# nieve, un goterón, un tronco que cae y una sierra), tres cargas y una comida; la ARENA del Talapinos (flappy_lib.boss_arena: una
# pantalla, la cámara se para en ella; dos pinos que cuelgan, cada uno con su rama) y ~8 columnas hasta la meta. NIEVE HONDA en el fondo
# y el cielo de la Taiga. La música, la del Redcóptero hasta que tenga la suya. Escribe SOLO assets/levels/taiga_talapinos.json (el id
# va en las partidas: nunca se renombra).
#   python3 tools/levelgen/levels_flappy_taiga_boss.py
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import flappy_lib
from flappy_lib import Course

s = Course(start=18, background='taiga', mud='snow')
g = s.pillars(8, [(4, 4), (5, 4), (3, 5), (5, 4), (4, 4), (4, 4)])
s.mid('flapcharge', g[0])
s.branch(g[1], 4); s.mid('flapcharge', g[1])             # la rama, en la boca del hueco
s.drip(g[2], up=1)                                       # un goterón: el centro no es el sitio
s.mid('apple', g[3]); s.branch(g[3], 4, 'left')
s.log(g[3][0] + 4, 1, rest=1.2)                          # el tronco que cae, entre dos pilares
s.mid('flapcharge', g[4])
s.saw(g[4][0] + 4, 6, 4, 'v')                            # la sierra, sube y baja en su raíl

a0 = g[-1][0] + 6
arena = flappy_lib.boss_arena(a0, 'pinechopper', music='netcopter_boss', stubs=[(7, 2, 11), (12, 2, 11)])
arena['entities'] += [flappy_lib.ent('snowbranch', a0 + 5, 1, side='right'), flappy_lib.ent('snowbranch', a0 + 13, 1, side='left')]
arena['entities'] += flappy_lib.mote_arc(g[0], g[1], 9)  # motas (puntos), al final de la lista
flappy_lib.write(os.path.join(flappy_lib.ROOT, 'assets', 'levels', 'taiga_talapinos.json'), "El Talapinos",
                 "The Pine-Chopper", a0 + 20 + 9, s.gaps, entities=s.entities(), arena=arena, background='taiga', mud='snow')
