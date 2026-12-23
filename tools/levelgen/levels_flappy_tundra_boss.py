#!/usr/bin/env python3
# tools/levelgen/levels_flappy_tundra_boss.py
# La etapa del JEFE de la Tundra (zona 5 de la campaña Flappy, src/flappy/Zones.lua; docs/design/flappy-zone-5-tundra.md): ~45 columnas
# con un repaso de la zona, que es lo que pide la pelea (un foco del que esconderse detrás de un pilar, una púa, un chorro), tres cargas
# y una comida; la ARENA del Rompehielos (flappy_lib.boss_arena: una pantalla, la cámara se para en ella; dos pilares cortos, cada uno
# con su CRISTAL DE LUZ colgando) y ~8 columnas hasta la meta. MAR HELADO en el fondo y la noche de la Tundra. Música: `flappy_tundra` de
# camino e `icebreaker_boss` en la pelea. Escribe SOLO assets/levels/tundra_rompehielos.json (el id va en las partidas: nunca se renombra).
#   python3 tools/levelgen/levels_flappy_tundra_boss.py
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import flappy_lib
from flappy_lib import Course

s = Course(start=18, background='tundra', mud='ice')
g = s.pillars(8, [(4, 4), (5, 4), (3, 5), (5, 4), (4, 4), (4, 4)])
s.mid('flapcharge', g[0])
s.spike(g[1], 'up')                                       # una púa, en la boca del hueco
s.mid('flapcharge', g[1])
s.jet(g[2], 'down', 3)                                   # el chorro que congela
s.mid('apple', g[3])
s.light(g[3][0] + 4)                                     # el foco: detrás del pilar siguiente no te ve
s.mid('flapcharge', g[4])

a0 = g[-1][0] + 6
arena = flappy_lib.boss_arena(a0, 'icebreaker', stubs=[(6, 3, 10), (13, 3, 10)])
arena['entities'] += [flappy_lib.ent('lightcrystal', a0 + 6, 5), flappy_lib.ent('lightcrystal', a0 + 13, 5)]
arena['entities'] += flappy_lib.mote_arc(g[0], g[1], 9)  # motas (puntos), al final de la lista
flappy_lib.write(os.path.join(flappy_lib.ROOT, 'assets', 'levels', 'tundra_rompehielos.json'), "El Rompehielos",
                 "The Ice-Breaker", a0 + 20 + 9, s.gaps, entities=s.entities(), arena=arena, background='tundra', mud='ice')
