#!/usr/bin/env python3
# tools/levelgen/monstruo_phase2_arena.py
# LA ARENA DE CRISTAL de la fase 2 de EL MONSTRUO (docs/design/mirror-phase-2.md § El Monstruo), debajo de su arena en
# assets/levels/mente_espejo_jefe.json: la misma que la del Espejo (tools/levelgen/mirror_phase2_arena.py) bajo la zona 1
# de este nivel, vestida con la ESTÁTICA de la mente (el usuario, 2026-12-22: "el aspecto de la mente", en vez del fuego
# y la lava de la del Espejo): roturas de estática delante, sobre el suelo, y detrás, en la pared. Solo AÑADE: filas
# nuevas por debajo (basalto), la arena dentro, la zona 2, el suelo de la cámara (`cameraFloor` 15) y las props de la
# fase 2 de El Monstruo. Se niega a correr dos veces (ya hay una zona 2).
#
# Filas y columnas como en el juego (empiezan en 1). La zona 1 = columnas 9-26, filas 4-13 (su suelo, filas 13-15, lo
# rompe el giro). La zona 2 = columnas 9-26, filas 16-26; aire en las 16-25, suelo de cristal en las 26-28, plataformas
# traspasables de cristal en la fila 23 (columnas 12-15 y 20-23); detrás del aire, pared de cristal (bgTiles).
#   Desde la raíz:  python3 tools/levelgen/monstruo_phase2_arena.py
#
# --salida (otro paso, también una sola vez; el usuario, 2026-12-22: "una vez derroto a la fase 2 me quedo atorado ahí…
# en freeplay"): en el juego libre el nivel acaba en la META, a la izquierda de la zona 1 (columnas 2-3, filas 10-13).
# Un pasillo a la izquierda de la zona 2 (filas 24-25, columnas 6-8) que cierra un muro de jefe de la zona 2 mientras se
# pelea, y un pozo (columnas 2-5, filas 15-25) con repisas traspasables cada 2 filas, alternando lados, y su tapa
# traspasable en la fila 14 (por encima se anda como antes), debajo de la meta. Detrás, basalto en el plano de fondo.
#   Desde la raíz:  python3 tools/levelgen/monstruo_phase2_arena.py --salida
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
PLATFORM_DROP = 10             # tile `platform_drop` (id 10: la misma codificación, < 16)
CORRIDOR = (range(6, 9), range(24, 26))
SHAFT = (range(2, 6), range(15, 26))
LEDGES = [(24, range(4, 6)), (22, range(2, 4)), (20, range(4, 6)), (18, range(2, 4)), (16, range(4, 6)),
          (14, range(2, 6))]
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


def salida():
    d = json.load(open(PATH))
    if not any(z.get('id') == 2 for z in d.get('bossZones', [])):
        sys.exit('mente_espejo_jefe aún no tiene la arena de cristal: primero sin --salida')
    if any(e['type'] == 'bosswall' and e.get('props', {}).get('zone') == 2 for e in d['entities']):
        sys.exit('mente_espejo_jefe ya tiene la salida: no se vuelve a escribir')

    def put(c, r, v): d['tiles'][r - 1][c - 1] = v
    for cols, rows in (CORRIDOR, SHAFT):
        for r in rows:
            for c in cols:
                put(c, r, 0)
                d['bgTiles'][r - 1][c - 1] = BASALT
    for r, cols in LEDGES:
        for c in cols:
            put(c, r, PLATFORM_DROP)
            d['bgTiles'][r - 1][c - 1] = BASALT
    d['entities'].append({'type': 'bosswall', 'col': 8, 'row': 24,
                          'props': {'corner': {'col': 8, 'row': 25}, 'material': 'basalt', 'zone': 2}})
    save(PATH, d)
    print('mente_espejo_jefe: salida de la arena de cristal (pasillo, muro de la zona 2 y pozo hasta la meta)')


if __name__ == '__main__':
    salida() if '--salida' in sys.argv[1:] else main()
