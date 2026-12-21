#!/usr/bin/env python3
"""Arrecife Globo (2-4): EL INFLADOR Y EL PEZ GLOBO en vez del Activador y la puerta (docs/design/progression-ideas.md § 12;
el usuario, 2026-12-21). Parche de una vez sobre el JSON (tiene los retoques del usuario: nunca se reconstruye).
  · En la bodega del barco, donde estaba el Activador, el inflador. Se lleva hasta el pez globo, delante del muro del mar.
  · El muro baja 2 filas (que quepa el globo con quien lo monta bajo el techo) y se cierra por debajo.
  · Por abajo: un túnel inundado, largo y con respiraderos, de la bodega del barco al mar del otro lado.
  · La isleta de delante del muro se junta a la orilla: el hueco (105-107) es del pez.

    python3 tools/levelgen/arrecife_inflador.py --apply
"""
import os, sys
ARGS = sys.argv[1:]
sys.argv = sys.argv[:1]
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import json, retheme

PATH = os.path.join(HERE, '..', '..', 'assets', 'levels', 'arrecife_globo.json')
def enc(i): return i % 16 + (i // 16) * 2 ** 17
WATER, ROCK, WALL, GRASS = 9, enc(36), 1, enc(17)


def patch(d):
    ents, T, fol = d['entities'], d['tiles'], d['foliage']
    assert any(e['type'] == 'door' for e in ents), 'ya está puesto'

    def rect(c0, r0, c1, r1, v, was=None):
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                assert was is None or T[r - 1][c - 1] == was, (c, r, T[r - 1][c - 1])
                T[r - 1][c - 1] = v
    # el muro: 2 filas menos y cerrado hasta el fondo
    rect(108, 4, 110, 5, 0); rect(108, 6, 110, 6, GRASS)
    rect(108, 19, 110, 21, WALL, WATER)
    # la isleta, junto a la orilla (la 103 como la 104); el agua del pez, 105-107
    for r in range(11, 15): T[r - 1][102] = T[r - 1][103]
    rect(105, 11, 106, 11, 0); rect(105, 12, 106, 14, WATER)
    # el Activador fuera; el túnel
    T[20][65] = WATER; d['links'] = []
    rect(67, 22, 70, 22, WATER, ROCK); rect(68, 23, 70, 23, WATER, ROCK); rect(69, 24, 70, 24, WATER, ROCK)   # (escalera: se puede volver a la bodega)
    rect(70, 25, 70, 25, WATER, ROCK); rect(71, 24, 113, 25, WATER, ROCK)
    rect(77, 26, 83, 26, WATER, ROCK)                    # una hondonada (respiradero)
    # a medio camino, una bolsa de AIRE (los respiraderos sueltan su burbuja al azar: de ellos no puede depender el paso)
    rect(88, 23, 97, 23, 0, ROCK); rect(91, 25, 94, 25, ROCK, WATER)
    rect(112, 22, 113, 23, WATER, ROCK)
    rect(108, 22, 110, 22, ROCK)                         # (la arena que había al pie de la puerta)
    for r in range(22, 27):                              # detrás del túnel, roca (no el mar abierto)
        for c in range(67, 114):
            if T[r - 1][c - 1] in (WATER, 0): d['bgTiles'][r - 1][c - 1] = ROCK
    d['vents'] += [{'col': 80, 'row': 27, 'sub': 1}, {'col': 101, 'row': 26, 'sub': 1}]

    def one(ty, c, r):
        f = [e for e in ents if e['type'] == ty and (e['col'], e['row']) == (c, r)]
        assert len(f) == 1, (ty, c, r)
        return f[0]
    for (ty, c, r), c1 in ((('checkpoint', 105, 10), 103), (('bombobject', 106, 10), 100), (('hint', 104, 10), 102), (('apple', 101, 10), 99)):
        one(ty, c, r)['col'] = c1
    h = one('hint', 102, 10); h['props']['look'] = [{'col': 106, 'row': 11}, {'col': 62, 'row': 17}]
    b = one('bubbles_up', 103, 21); b['col'] = 105; b['props'] = {'width': 3}
    # (la puerta deja su sitio en la lista al pez: las vidas cogidas se guardan por posición)
    door = one('door', 108, 21); door.clear()
    door.update({'col': 106, 'row': 12, 'type': 'balloonfish', 'props': {'pumps': 3, 'rise': 6.25, 'air': 10}})
    ents += [{'col': 66, 'row': 21, 'type': 'pump', 'props': {}},
             {'col': 80, 'row': 25, 'type': 'pufferfish', 'props': {'area': [{'col': 77, 'row': 24}, {'col': 83, 'row': 24}, {'col': 83, 'row': 26}, {'col': 77, 'row': 26}]}},
             {'col': 112, 'row': 25, 'type': 'bubbles_up', 'props': {'width': 2}},
             {'col': 82, 'row': 26, 'type': 'star', 'props': {}}, {'col': 107, 'row': 24, 'type': 'star', 'props': {}}]

    fol[:] = [f for f in fol if not (f['col'] == 109 and f['row'] == 21)]
    for f in fol:
        if (f['col'], f['row']) == (106, 10): f['col'] = 103
        if (f['col'], f['row']) == (70, 21): f['col'] = 56
    import copy
    def plant(kind, c, r):
        g = copy.deepcopy(next(f for f in fol if f['type'] == kind and f['row'] == 21)); g['col'], g['row'] = c, r; fol.append(g)
    for k, c, r in (('seaweed_small', 74, 25), ('anemone', 78, 26), ('seaweed', 86, 25), ('starfish', 92, 24), ('seaweed', 98, 25),
                    ('shell', 104, 25), ('seaweed_small', 109, 25)): plant(k, c, r)


if __name__ == '__main__':
    d = json.load(open(PATH, encoding='utf-8'))
    patch(d)
    if '--apply' in ARGS: retheme.save(PATH, d); print('guardado')
