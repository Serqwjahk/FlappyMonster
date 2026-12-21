#!/usr/bin/env python3
"""Cavernas Cristalinas (7-1): TRES CRISTALES (docs/design/progression-ideas.md § 10; el usuario, 2026-12-21: «la versión
completa con las tres alas»). Parche de una vez sobre el JSON (el nivel lleva las manos del usuario: no se reconstruye);
se niega a pasar dos veces.
  · UNA puerta (123,28) que cuenta (`need` = 3 cristales; hasta la 0.5.330, dos de tres). Fuera los dos Activadores de dentro de la geoda y la
    segunda puerta (su sitio en la lista lo ocupa una estrella: las vidas extra se guardan por posición).
  · Tres alas en la roca, cada una un lazo: se entra por una boca de la geoda, el Activador está al final y se vuelve
    cayendo por un pozo de ≥ 4 casillas con gravedad normal (no se sube):
      1 arriba a la izquierda, el viento · 2 abajo a la izquierda, los pinchos que caen · 3 abajo a la derecha, los saltos
  · Cada Activador enciende su camino de cristal (Bloques ON): 1 el puente · 2 el porche del ala 1 · 3 la escalera derecha.

    python3 tools/levelgen/geoda_tres_alas.py --apply
"""
import json, os, sys
ARGS = sys.argv[1:]
sys.argv = sys.argv[:1]
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import retheme

PATH = os.path.join(HERE, '..', '..', 'assets', 'levels', 'cavernas_cristal.json')
ID_HIGH = 2 ** 17
def enc(i): return i % 16 + (i // 16) * ID_HIGH
def tid(v): return (v & 15) + (v // ID_HIGH % 16) * 16
ROCK, SHELL, LEDGE, BRICK, SW_OFF, ON_X, SPIKES = 1, enc(61), enc(68), 12, 14, enc(19), 73728

# Activador de cada ala → sus Bloques ON en la geoda (c0, c1, fila)
A1, A2, A3 = (88, 4), (87, 31), (132, 31)
PATHS = {A1: ((104, 105, 29), (108, 110, 31), (117, 118, 30)),
         A2: ((97, 98, 26), (94, 96, 17)),
         A3: ((119, 120, 25), (117, 118, 22), (120, 121, 19), (116, 117, 16))}


def patch(d):
    ents, T, fol = d['entities'], d['tiles'], d['foliage']
    assert not any((e.get('props') or {}).get('need') for e in ents), 'ya está puesto'
    get = lambda c, r: T[r - 1][c - 1]
    def put(c, r, v): T[r - 1][c - 1] = v
    def dig(c0, r0, c1, r1):
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                assert get(c, r) in (0, ROCK, SHELL), ('no es roca', c, r, get(c, r))
                put(c, r, 0)
    def fill(*rects):                                   # (bultos de roca: que no sean cajas)
        for c0, r0, c1, r1 in rects:
            for r in range(r0, r1 + 1):
                for c in range(c0, c1 + 1):
                    assert get(c, r) == 0, ('ocupado', c, r)
                    put(c, r, ROCK)
    def line(c0, c1, r, v):
        for c in range(c0, c1 + 1):
            assert get(c, r) == 0, ('ocupado', c, r, get(c, r))
            put(c, r, v)
    def add(ty, c, r, props=None, **kw):
        assert get(c, r) == 0, (ty, c, r, get(c, r))
        assert not any((e['col'], e['row']) == (c, r) and e['type'] != 'gravityzone' for e in ents), (ty, c, r)
        e = {'col': c, 'row': r, 'type': ty}; e.update(kw)
        if props: e['props'] = props
        ents.append(e)
    def deco(ty, *cells):
        for c, r in cells:
            assert get(c, r) == 0, (ty, c, r)
            fol.append({'col': c, 'row': r, 'type': ty})

    # la salida: una puerta que cuenta
    assert d['links'] == [{'col': 98, 'row': 9, 'to': 1}, {'col': 113, 'row': 35, 'to': 2}], d['links']
    assert get(98, 9) == SW_OFF and get(113, 35) == SW_OFF
    put(98, 9, 0); put(113, 35, 0)
    door = next(e for e in ents if e['type'] == 'door' and e['col'] == 123)
    door['props'] = {'need': 3, 'reveal': True}
    old = next(e for e in ents if e['type'] == 'door' and e['col'] == 125)
    old.clear(); old.update({'col': 81, 'row': 10, 'type': 'star'})
    hint = next(e for e in ents if e['type'] == 'hint' and (e['col'], e['row']) == (95, 28))
    hint['props']['look'] = [{'col': 123, 'row': 28}, {'col': 94, 'row': 15}, {'col': 99, 'row': 36}, {'col': 119, 'row': 36}]
    hint['props']['lookTime'] = 1.2

    # ── 1. El viento (arriba a la izquierda) ──
    dig(64, 4, 92, 6)                                   # la galería de arriba…
    dig(64, 7, 69, 16)                                  # …la subida…
    dig(77, 7, 78, 8); dig(84, 7, 85, 8)                # …dos agujeros en su suelo…
    dig(70, 9, 88, 16)                                  # …y la cámara de las repisas
    dig(89, 14, 94, 16)                                 # la boca
    dig(91, 7, 92, 11); dig(93, 10, 97, 11)             # el pozo de salida y su ventana a la geoda
    fill((64, 4, 64, 6), (66, 4, 68, 4), (79, 4, 81, 4), (72, 9, 74, 9), (80, 9, 82, 9), (88, 9, 88, 11), (87, 16, 88, 16))
    line(73, 86, 16, SPIKES)
    line(83, 84, 15, LEDGE); line(78, 80, 14, LEDGE); line(73, 75, 13, LEDGE)
    line(65, 66, 15, LEDGE); line(68, 70, 13, LEDGE); line(64, 65, 11, LEDGE); line(67, 68, 9, LEDGE)
    put(*A1, SW_OFF)
    add('gust', 76, 10); add('gust', 81, 5)
    for c, r in ((74, 11), (65, 5), (87, 13)): add('star', c, r)
    deco('glow_mushroom', (89, 16), (71, 16), (72, 6)); deco('cave_crystals', (91, 16), (87, 6))
    deco('stalactite', (71, 9), (87, 9), (74, 4))

    # ── 2. Los pinchos que caen (abajo a la izquierda) ──
    dig(84, 35, 98, 35); dig(84, 36, 99, 37); dig(84, 38, 87, 39)            # la boca y su escalón
    dig(63, 37, 83, 41)                                 # la carrera
    dig(63, 31, 67, 36)                                 # la subida
    dig(68, 31, 90, 33); dig(89, 34, 90, 34)            # la galería de vuelta y el pozo a la boca
    fill((63, 31, 63, 32), (71, 31, 73, 31), (90, 31, 90, 31), (86, 35, 88, 35), (94, 35, 95, 35), (74, 41, 75, 41), (83, 41, 83, 41))
    line(77, 78, 41, SPIKES); line(71, 72, 41, SPIKES)
    line(63, 64, 40, LEDGE); line(66, 67, 38, LEDGE); line(63, 64, 36, LEDGE)
    put(*A2, SW_OFF)
    for c, s in ((82, 1), (80, 2), (77, 1), (75, 2), (73, 1), (70, 2)):
        add('spikefall', c, 37, {'detectRange': 7}, sub=s)
    for c in (74, 81): add('crabby_cave', c, 33, {'patrol': False, 'wallWalk': True})
    for c, r in ((77, 39), (71, 39), (64, 32), (79, 32)): add('star', c, r)
    deco('glow_mushroom', (93, 37), (68, 41), (70, 33)); deco('cave_crystals', (96, 37), (85, 33))
    deco('stalactite', (92, 35), (78, 31))

    # ── 3. Los saltos (abajo a la derecha) ──
    dig(118, 35, 137, 37)                               # la boca
    dig(134, 38, 137, 43); dig(138, 41, 139, 43)        # el pozo de ladrillos
    line(134, 137, 38, BRICK); line(134, 137, 41, BRICK)
    dig(140, 36, 147, 43); dig(148, 31, 153, 40); dig(148, 41, 148, 43)     # la cueva de los trampolines
    dig(129, 31, 147, 33); dig(129, 34, 130, 34)        # la galería de vuelta y el pozo a la boca
    fill((122, 35, 124, 35), (133, 35, 135, 35), (152, 31, 153, 32), (140, 36, 140, 37), (153, 39, 153, 40), (136, 31, 138, 31))
    line(144, 148, 43, SPIKES); line(141, 142, 33, SPIKES)
    line(145, 146, 39, LEDGE)
    put(*A3, SW_OFF)
    add('trampoline', 142, 43); add('trampoline', 149, 40)
    add('hopper', 137, 33, {'patrol': {'left': 134, 'right': 139}})
    for c, r in ((135, 40), (145, 37), (151, 34), (141, 31)): add('star', c, r)
    deco('glow_mushroom', (124, 37), (139, 43), (146, 33)); deco('cave_crystals', (121, 37), (134, 33))
    deco('stalactite', (126, 35), (141, 36), (144, 31))

    # los tres enlaces y los caminos de cristal
    d['links'] = [{'col': a[0], 'row': a[1], 'to': 1} for a in (A1, A2, A3)]
    bl = d.setdefault('blockLinks', [])
    assert not bl
    for a, runs in PATHS.items():
        for c0, c1, r in runs:
            for c in range(c0, c1 + 1):
                assert not any((e['col'], e['row']) == (c, r) for e in ents), (c, r)
            line(c0, c1, r, ON_X)
            bl.extend({'col': c, 'row': r, 'from': list(a)} for c in range(c0, c1 + 1))
    d['revealBlocks'] = [{'col': a[0], 'row': a[1]} for a in (A1, A2, A3)]


if __name__ == '__main__':
    if '--apply' not in ARGS: sys.exit(__doc__)
    d = json.load(open(PATH)); patch(d); retheme.save(PATH, d); print('hecho:', PATH)
