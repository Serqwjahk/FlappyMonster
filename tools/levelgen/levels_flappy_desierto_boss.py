#!/usr/bin/env python3
# tools/levelgen/levels_flappy_desierto_boss.py
# La etapa del JEFE del Desierto (zona 3 de la campaña Flappy, src/flappy/Zones.lua; Plan 7,
# docs/design/flappy-plan-7-sand-blaster.md): ~50 columnas con un repaso de la zona, que es lo que pide la pelea (una cortina de
# arena, un hueco de verdad tapado por un espejismo y una racha a favor), tres cargas y una comida; la ARENA del Sopladunas
# (flappy_lib.boss_arena: una pantalla, la cámara se para en ella; una columna corta colgando que para sus bolas) y ~8 columnas
# hasta la meta. ARENAS MOVEDIZAS en el fondo y el cielo del Desierto. Escribe SOLO assets/levels/desierto_sopladunas.json (el id
# va en las partidas: nunca se renombra).
# Música: la del Redcóptero hasta que tenga la suya (`sandblaster_boss`).
#   python3 tools/levelgen/levels_flappy_desierto_boss.py
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import flappy_lib
from flappy_lib import H, Course

s = Course(start=18, background='desert', mud='sand')
g = s.pillars(8, [(4, 4), (5, 4), (3, 4), (5, 4), (4, 4), (6, 4), (4, 4)])
s.mid('flapcharge', g[0])
s.curtain(g[1][0] + 4)                                   # la cortina, camino de un hueco más alto: se espera el descanso
s.plug(g[2]); s.mid('flapcharge', g[2])                  # el hueco tapado, con carga dentro
s.mid('apple', g[3])
s.storm(g[3][0] + 3, g[6][0] + 2, 'right', power=0.8)    # la racha, a favor, como la primera de la etapa 3
s.mid('flapcharge', g[5])

a0 = g[-1][0] + 6
arena = flappy_lib.boss_arena(a0, 'sandblaster', stubs=[(9, 3, H - 2)], music='netcopter_boss')
arena['entities'] += flappy_lib.mote_arc(g[0], g[1], 9)  # motas (puntos), al final de la lista; fuera de la racha
flappy_lib.write(os.path.join(flappy_lib.ROOT, 'assets', 'levels', 'desierto_sopladunas.json'), "El Sopladunas",
                 "The Sand-Blaster", a0 + 20 + 9, s.gaps, entities=s.entities(), arena=arena, background='desert', mud='sand')
