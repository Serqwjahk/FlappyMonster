#!/usr/bin/env python3
# tools/levelgen/levels_flappy_pantano_boss.py
# La etapa del JEFE del Pantano (zona 2 de la campaña Flappy, src/flappy/Zones.lua; Plan 6,
# docs/design/flappy-plan-6-swamp-sucker.md): ~40 columnas de troncos al ritmo del Pantano (huecos de 4, unas burbujas, cargas y
# una comida), la ARENA del Chupaciénagas (flappy_lib.boss_arena: una pantalla, la cámara se para en ella; dos respiraderos de
# gas a los tercios —que siempre haya burbujas que tragar— y un tronco corto colgando para cubrirse) y ~8 columnas hasta la
# meta. LODO en el fondo y el cielo del Pantano. Escribe SOLO assets/levels/pantano_chupacienagas.json (el id va en las
# partidas: nunca se renombra).
#   python3 tools/levelgen/levels_flappy_pantano_boss.py
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import flappy_lib
from flappy_lib import H, ent

# Troncos: huecos de 4 cada 8 columnas, alturas suaves; dos respiraderos entre ellos (5 columnas o más hasta el siguiente)
gaps, col = [], 18
for t in [4, 5, 3, 6, 4, 5, 4]:
    gaps.append((col, t, 4)); col += 8
ents = []
for i in [0, 2, 4]:                      # cargas en el centro del hueco
    c, top, h = gaps[i]
    ents.append(ent('flapcharge', c, top + (h - 1) // 2))
c, top, h = gaps[3]                      # la comida (el aspecto de la zona: 'auto')
ents.append(ent('apple', c, top + (h - 1) // 2))
ents.append(ent('gasvent', gaps[1][0] + 3, H))
ents.append(ent('gasvent', gaps[4][0] + 3, H, first=1))

# La arena: empieza 6 columnas después del último tronco; un tronco corto colgando del techo (filas 1-2) en el centro
a0 = col - 8 + 6
arena = flappy_lib.boss_arena(a0, 'swampsucker', stubs=[(9, 3, H - 2)])
arena['entities'] += [ent('gasvent', a0 + 6, H, every=2.2), ent('gasvent', a0 + 13, H, every=2.2, first=1.1)]
arena['entities'] += flappy_lib.mote_arc(gaps[5], gaps[6], 2)      # motas (puntos), al final de la lista
width = a0 + 20 + 9
flappy_lib.write(os.path.join(flappy_lib.ROOT, 'assets', 'levels', 'pantano_chupacienagas.json'), "El Chupaciénagas",
                 "The Swamp-Sucker", width, gaps, entities=ents, arena=arena, background='swamp', mud=True)
