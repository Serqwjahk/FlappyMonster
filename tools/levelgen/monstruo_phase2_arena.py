#!/usr/bin/env python3
# tools/levelgen/monstruo_phase2_arena.py
# LA ARENA DE CRISTAL de la fase 2 de EL MONSTRUO (docs/design/mirror-phase-2.md § El Monstruo), debajo de su arena en
# assets/levels/mente_espejo_jefe.json: la misma que la del Espejo (tools/levelgen/mirror_phase2_arena.py) bajo la zona 1
# de este nivel, vestida con la ESTÁTICA de la mente (el usuario, 2026-12-22: "el aspecto de la mente", en vez del fuego
# y la lava de la del Espejo): roturas de estática delante, sobre el suelo, y detrás, en la pared. Solo AÑADE: filas
# nuevas por debajo (basalto), la arena dentro, la zona 2, el suelo de la cámara (`cameraFloor` 15) y las props de la
# fase 2 de El Monstruo. Sin salida: el nivel acaba con su derrota. Se niega a correr dos veces (ya hay una zona 2).
#
# Filas y columnas como en el juego (empiezan en 1). La zona 1 = columnas 9-26, filas 4-13 (su suelo, filas 13-15, lo
# rompe el giro). La zona 2 = columnas 9-26, filas 16-26; aire en las 16-25, suelo de cristal en las 26-28, plataformas
# traspasables de cristal en la fila 23 (columnas 12-15 y 20-23); detrás del aire, pared de cristal (bgTiles).
#   Desde la raíz:  python3 tools/levelgen/monstruo_phase2_arena.py
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mirror_phase2_arena import save, GLASS, GLASS_PLATFORM, BASALT

PATH = 'assets/levels/mente_espejo_jefe.json'
ADD = 13                       # 15 → 28 filas
C0, C1 = 9, 26
AIR = range(16, 26)
FLOOR = range(26, 29)
PLATFORMS = [(23, range(12, 16)), (23, range(20, 24))]
MUSIC2 = 'mente_espejo_jefe_2'
# La estática: (tipo, columna, fila, capa). Detrás, lejos de los 3 espejos de la sala (Mirror:panelPos: columnas
# 10-11 y 24-25 en las filas 19-20, y 17-18 en las 17-18)
TEARS = [('mirror_tear_wide', c, 26, 'front') for c in (11, 15, 19, 23)] + [
    ('mirror_tear_tall', 9, 25, 'back'), ('mirror_tear_tall', 26, 25, 'back'),
    ('mirror_tear_big', 14, 21, 'back'), ('mirror_tear_big', 21, 21, 'back'),
    ('mirror_tear_wide', 17, 25, 'back')]


def main():
    d = json.load(open(PATH))
    if any(z.get('id') == 2 for z in d.get('bossZones', [])):
        sys.exit('mente_espejo_jefe ya tiene la zona 2: no se vuelve a escribir')
    W, H = d['width'], d['height']
    assert H == 15, 'se esperaban 15 filas (hay %d)' % H
    for _ in range(ADD):
        d['tiles'].append([BASALT] * W)
    H = H + ADD
    d['height'] = H
    if not d.get('bgTiles'):
        d['bgTiles'] = [[0] * W for _ in range(H)]
    else:
        for _ in range(ADD): d['bgTiles'].append([0] * W)

    def put(c, r, v): d['tiles'][r - 1][c - 1] = v
    for r in AIR:
        for c in range(C0, C1 + 1):
            put(c, r, 0)
            d['bgTiles'][r - 1][c - 1] = GLASS
    for r in FLOOR:
        for c in range(C0, C1 + 1): put(c, r, GLASS)
    for r, cols in PLATFORMS:
        for c in cols: put(c, r, GLASS_PLATFORM)
    d['bossZones'].append({'id': 2, 'col': C0, 'row': 16, 'w': C1 - C0 + 1, 'h': 11, 'music': MUSIC2})
    d['cameraFloor'] = 15
    for e in d['entities']:
        if e['type'] == 'mirror_hero':
            e.setdefault('props', {}).update({'zone2': 2, 'hp2': 12, 'hp2PerPlayer': 2})
    d.setdefault('foliage', [])
    for ty, c, r, layer in TEARS:
        d['foliage'].append({'type': ty, 'col': c, 'row': r, 'props': {'layer': layer}})
    save(PATH, d)
    print('mente_espejo_jefe: arena de cristal de la fase 2 (zona 2), estática delante y detrás')


if __name__ == '__main__':
    main()
