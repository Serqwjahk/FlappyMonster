#!/usr/bin/env python3
"""La Senda del Dosel (3-1) con UNA SEMILLA Y TRES SITIOS (docs/design/progression-ideas.md § 8; el usuario, 2026-12-20:
«repartidas a lo largo del nivel»). Parche de una vez sobre el JSON (no se reconstruye con levels_jungle_1.py); se niega a
pasar dos veces. Lo de antes, para el fondo del menú: assets/story/sets/menu_jungla.json.
  · UNA semilla en el claro de la salida (7,21), dura 120 s; las dos de antes (33 y 62) fuera.
  · El río es un BARRANCO (141-155, filas 21-27, sin las piedras; agua al fondo y un Vacío): en un jugador el puente
    (fila 18) se quita (`soloclear`): la meta solo se alcanza desde ARRIBA. Online el puente sigue.
  · Una RAMA sobre el barranco (fila 12, 135-157) para cruzar.
  · Sitio 1, pronto: el montículo de 36-38 → el dosel → escalones (13, 11, 9) → el DOSEL ALTO (fila 8, 56-127, con
    huecos de 2 y dos Escarabajos) → la torre (punto de control arriba) → la rama.
  · Sitio 2, a media: lo alto de la pirámide (87) → la copa llega al dosel alto.
  · Sitio 3, tarde: el escalón de la orilla (138-139) → la copa llega a la rama. Por la galería de abajo con la semilla.
  · Estrellas nuevas: (60,6) y (100,6) en el dosel alto, (107,21) en la galería de abajo, (146,11) en la rama.

    python3 tools/levelgen/dosel_semilla.py --apply
"""
import json, os, sys
ARGS = sys.argv[1:]
sys.argv = sys.argv[:1]
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import retheme

PATH = os.path.join(HERE, '..', '..', 'assets', 'levels', 'senda_del_dosel.json')
ID_HIGH = 2 ** 17
def enc(i): return i % 16 + (i // 16) * ID_HIGH
JPLAT, WATER = enc(43), 9


def patch(d):
    ents, T = d['entities'], d['tiles']
    assert not any(e['type'] == 'soloclear' for e in ents), 'ya está puesto'
    get = lambda c, r: T[r - 1][c - 1]
    def put(c, r, v): T[r - 1][c - 1] = v
    def plank(c0, c1, r):
        for c in range(c0, c1 + 1):
            assert get(c, r) == 0, ('ocupado', c, r)
            put(c, r, JPLAT)
    # las semillas: una sola
    seeds = [e for e in ents if e['type'] == 'seed']
    assert sorted((e['col'], e['row']) for e in seeds) == [(33, 21), (62, 21)], seeds
    ents[:] = [e for e in ents if e['type'] != 'seed' and e['type'] != 'piranha']
    ents.append({'col': 7, 'row': 21, 'type': 'seed', 'props': {'life': 120}})
    ents.append({'col': 10, 'row': 21, 'type': 'hint', 'props': {'radius': 3, 'solo': True, 'text': 'tut.oneseed'}})
    # el barranco
    assert get(140, 18) == JPLAT and get(156, 18) == JPLAT
    for c in range(141, 156):
        for r in range(21, 28):
            put(c, r, WATER if r >= 26 else 0)
    ents.append({'col': 141, 'row': 24, 'type': 'void', 'props': {'corner': {'col': 155, 'row': 27}}})
    ents.append({'col': 140, 'row': 18, 'type': 'soloclear', 'props': {'corner': {'col': 156, 'row': 18}}})
    # la rama sobre el barranco
    plank(135, 157, 12)
    # sitio 1: escalones desde el dosel y el dosel alto
    plank(44, 46, 13); plank(48, 50, 11); plank(52, 54, 9)
    for c0, c1 in ((56, 66), (69, 79), (82, 94), (97, 110), (113, 127)):
        plank(c0, c1, 8)
    ents.append({'col': 61, 'row': 7, 'type': 'beetle', 'props': {'patrol': {'left': 57, 'right': 65}}})
    ents.append({'col': 103, 'row': 7, 'type': 'beetle', 'props': {'patrol': {'left': 98, 'right': 109}}})
    # sitio 2: lo alto de la pirámide, libre para crecer (filas 10-15)
    for r in range(10, 16): assert get(87, r) == 0, r
    # sitio 3: el escalón de la orilla, libre para crecer (filas 14-19)
    for r in range(14, 20): assert get(138, r) == 0, r
    # la torre: punto de control arriba
    ents.append({'col': 132, 'row': 8, 'type': 'checkpoint'})
    for c, r in ((60, 6), (100, 6), (107, 21), (146, 11)):
        ents.append({'col': c, 'row': r, 'type': 'star'})


if __name__ == '__main__':
    if '--apply' not in ARGS: sys.exit(__doc__)
    d = json.load(open(PATH)); patch(d); retheme.save(PATH, d); print('hecho:', PATH)
