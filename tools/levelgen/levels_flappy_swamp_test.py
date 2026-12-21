#!/usr/bin/env python3
# tools/levelgen/levels_flappy_swamp_test.py
# La ETAPA DE PRUEBA del Pantano (docs/design/flappy-zone-2-swamp.md): assets/levels/_flappy_pantano.json, para que el usuario
# juzgue cómo se sienten el LODO y las BURBUJAS DE GAS; no es un nivel de la campaña. Oculto (empieza por '_'): es un caso de prueba
# de tools/tests/flappy_flight y menu_flow (estuvo en el menú de depuración hasta 0.5.340). Tramos: 1 el lodo (huecos bajos, a ras de él); 2 burbujas como ascensor (huecos altos justo detrás);
# 3 un tronco podrido cierra un túnel de arriba: se abre haciendo explotar la burbuja que pasa por delante; 4 todo junto, con
# respiraderos seguidos (la cadena). Escribe SOLO ese archivo.
#   python3 tools/levelgen/levels_flappy_swamp_test.py
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from flappy_lib import write, ent, tunnel

V = 11            # (fila de los respiraderos: la del lodo)
GAPS = [(20, 5, 4), (27, 7, 4), (34, 7, 4), (41, 7, 4), (48, 5, 4)]                       # 1 el lodo
GAPS += [(60, 1, 4), (69, 7, 4), (78, 1, 4)]                                              # 2 los ascensores
UNDER = [(101, 7, 4), (107, 7, 4)]                                                        # 3 por debajo del túnel
wall, solids, air = tunnel(97, 110, UNDER, floor=5)
wall[0]['props'] = {'breakBy': 'blast', 'rows': 4}
GAPS += UNDER + [(124, 4, 4), (131, 1, 4), (138, 6, 4), (145, 3, 4)]                      # 4 todo junto

ents = [ent('gasvent', c, V, **p) for c, p in [
    (55, {}), (73, {}), (74, {'first': 1.2}),
    (95, {'every': 1.8}),
    (118, {}), (119, {'first': 0.6}), (120, {'first': 1.2}), (128, {}), (141, {})]]
ents += [ent('flapcharge', c, r) for c, r in [(41, 8), (60, 2), (69, 8), (78, 2), (84, 5), (88, 5), (113, 5), (116, 5)]]
ents += [ent('apple', c, r) for c, r in [(34, 8), (100, 3), (103, 3), (106, 3), (124, 5)]]
write('assets/levels/_flappy_pantano.json', "Pantano de prueba", "Test swamp", 160, GAPS, entities=ents + wall, solids=solids,
      air=air, background='valley', mud=True)
