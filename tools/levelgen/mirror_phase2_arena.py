#!/usr/bin/env python3
# tools/levelgen/mirror_phase2_arena.py
# LA ARENA DE CRISTAL de la fase 2 del Espejo (docs/design/mirror-phase-2.md), debajo de su arena de siempre en
# assets/levels/ruta_del_espejo.json. Solo AÑADE: filas nuevas por debajo (de basalto, como el fondo del nivel), la
# arena de cristal dentro, la zona de jefe 2, el suelo de la cámara (`cameraFloor` = la última fila de antes: fuera de
# las zonas de jefe la cámara no baja más que antes) y las props de la fase 2 del Espejo. Nada de lo de arriba cambia
# (los retoques a mano del nivel se quedan). Se niega a correr dos veces (ya hay una zona 2).
#
# Filas y columnas como en el juego (empiezan en 1). La arena de siempre: zona 1 = columnas 92-109, filas 4-13, su
# suelo son las filas 13-15 (el giro lo rompe). La de cristal: zona 2 = columnas 92-109, filas 16-26; aire en las 16-25,
# suelo de cristal en las 26-28 y dos plataformas de cristal (fila 23: columnas 95-98 y 103-106); las paredes de los
# lados son el basalto de las filas nuevas; detrás del aire, una pared de cristal en el plano de fondo (bgTiles).
#   Desde la raíz:  python3 tools/levelgen/mirror_phase2_arena.py
#
# --salida (otro paso, también una sola vez): LA SALIDA de la arena de cristal (en el juego libre el nivel acaba en la
# meta, a la derecha de la zona 1): un pasillo a la derecha de la zona 2 (filas 24-25, columnas 110-112) que cierra un
# muro de jefe de la zona 2 mientras se pelea, y un pozo (columnas 113-117, filas 14-25) con repisas traspasables cada
# 2 filas, alternando lados, hasta el camino de la meta (fila 13). Detrás, basalto en el plano de fondo.
#   Desde la raíz:  python3 tools/levelgen/mirror_phase2_arena.py --salida
#
# --plataformas (una sola vez, en un nivel hecho antes del cambio): las dos plataformas de cristal macizo pasan a ser
# traspasables de cristal (tile 83). Un nivel hecho desde cero ya las trae así.
#
# --fuego (una sola vez): lo de "lava atrás y delante" (el usuario, 2026-12-22): fuego en primer plano abajo del todo
# (capa Delante) y cascadas de lava por las paredes de la arena de cristal (capa Detrás). Un nivel hecho desde cero ya
# lo trae.
#   Desde la raíz:  python3 tools/levelgen/mirror_phase2_arena.py --fuego
import json, sys

PATH = 'assets/levels/ruta_del_espejo.json'
ADD = 13                       # 15 → 28 filas
BASALT = 262150                # el basalto del fondo del nivel (con su variante: el mismo valor que las filas 14-15)
GLASS = (82 % 16) | ((82 // 16) << 17)   # tile `glass` (id 82, src/world/tiles/types/glass.lua) con la codificación de TileCodec
C0, C1 = 92, 109               # columnas de la arena (las de la zona 1)
AIR = range(16, 26)            # filas de aire de la arena de cristal
FLOOR = range(26, 29)
PLATFORMS = [(23, range(95, 99)), (23, range(103, 107))]
# (el usuario, 2026-12-22: las de cristal macizo casi no se alcanzaban → traspasables de cristal, tile 83)
GLASS_PLATFORM = (83 % 16) | ((83 // 16) << 17)
PLATFORM_DROP = 10             # tile `platform_drop` (id 10: la misma codificación, < 16)
CORRIDOR = (range(110, 113), range(24, 26))
SHAFT = (range(113, 118), range(14, 26))
# --fuego: el fuego en primer plano (decoración fore_fire, capa Delante) en la fila de arriba del suelo, cada 3 casillas de lado a lado
# de lo que se ve de la arena, y cuatro cascadas de lava (lava_fall, capa Detrás)
FIRE_ROW = 26                   # (la última fila que enseña la cámara de la zona 2: tapa el suelo de cristal y lame los pies)
FIRE_COLS = range(85, 126, 3)
LAVA_FALL_COLS = (C0, 99, 102, C1)   # (las paredes y a los lados del espejo del centro)
LEDGES = [(24, range(116, 118)), (22, range(113, 115)), (20, range(116, 118)), (18, range(113, 115)),
          (16, range(116, 118))]


def save(path, lv):
    """Mismo formato que el editor (y que retheme.py save): una fila de tiles / un objeto por línea."""
    cj = lambda v: json.dumps(v, ensure_ascii=False, separators=(',', ':'), sort_keys=True)
    out = []
    for k, v in lv.items():
        if k == 'tiles' or (isinstance(v, list) and v and isinstance(v[0], (list, dict))):
            body = ',\n'.join('    ' + cj(x) for x in v)
            out.append('  "%s": [\n%s\n  ]' % (k, body))
        else:
            out.append('  "%s": %s' % (k, cj(v)))
    open(path, 'w').write('{\n' + ',\n'.join(out) + '\n}\n')


def main():
    d = json.load(open(PATH))
    if any(z.get('id') == 2 for z in d.get('bossZones', [])):
        sys.exit('ruta_del_espejo ya tiene la zona 2: no se vuelve a escribir')
    W, H = d['width'], d['height']
    assert H == 15, 'se esperaban 15 filas (hay %d)' % H
    last = d['tiles'][-1]                  # (los bordes de los lados, como en la última fila de antes)
    for _ in range(ADD):
        d['tiles'].append([last[0]] + [BASALT] * (W - 2) + [last[-1]])
        if d.get('bgTiles'): d['bgTiles'].append([0] * W)
    H = H + ADD
    d['height'] = H

    def put(c, r, v): d['tiles'][r - 1][c - 1] = v
    for r in AIR:
        for c in range(C0, C1 + 1): put(c, r, 0)
    # (el fondo: una pared de cristal en el plano de fondo, detrás de todo el aire de la arena — si no, se veía negro —)
    if d.get('bgTiles'):
        for r in AIR:
            for c in range(C0, C1 + 1): d['bgTiles'][r - 1][c - 1] = GLASS
    for r in FLOOR:
        for c in range(C0, C1 + 1): put(c, r, GLASS)
    for r, cols in PLATFORMS:
        for c in cols: put(c, r, GLASS_PLATFORM)

    d['bossZones'].append({'id': 2, 'col': C0, 'row': 16, 'w': C1 - C0 + 1, 'h': 11, 'music': 'mirror_boss_2'})
    d['cameraFloor'] = 15
    for e in d['entities']:
        if e['type'] == 'mirror':
            e.setdefault('props', {}).update({'zone2': 2, 'hp2': 10, 'hp2PerPlayer': 2})
    put_fire(d)
    save(PATH, d)
    print('ruta_del_espejo: %d filas, zona 2 y arena de cristal' % H)


def salida():
    d = json.load(open(PATH))
    if not any(z.get('id') == 2 for z in d.get('bossZones', [])):
        sys.exit('ruta_del_espejo aún no tiene la arena de cristal: primero sin --salida')
    if any(e['type'] == 'bosswall' and e.get('props', {}).get('zone') == 2 for e in d['entities']):
        sys.exit('ruta_del_espejo ya tiene la salida: no se vuelve a escribir')

    def put(c, r, v): d['tiles'][r - 1][c - 1] = v
    for cols, rows in (CORRIDOR, SHAFT):
        for r in rows:
            for c in cols:
                put(c, r, 0)
                if d.get('bgTiles'): d['bgTiles'][r - 1][c - 1] = BASALT
    for r, cols in LEDGES:
        for c in cols: put(c, r, PLATFORM_DROP)
    d['entities'].append({'type': 'bosswall', 'col': 110, 'row': 24,
                          'props': {'corner': {'col': 110, 'row': 25}, 'material': 'basalt', 'zone': 2}})
    save(PATH, d)
    print('ruta_del_espejo: salida de la arena de cristal (pasillo, muro de la zona 2 y pozo)')


def plataformas():
    d = json.load(open(PATH))
    cells = [(r, c) for r, cols in PLATFORMS for c in cols]
    now = {d['tiles'][r - 1][c - 1] for r, c in cells}
    if now == {GLASS_PLATFORM}:
        sys.exit('las plataformas ya son traspasables: no se vuelve a escribir')
    if now != {GLASS}:
        sys.exit('las plataformas no son las de cristal macizo (¿retocadas a mano?): no se tocan')
    for r, c in cells: d['tiles'][r - 1][c - 1] = GLASS_PLATFORM
    save(PATH, d)
    print('ruta_del_espejo: plataformas de cristal traspasables')


def put_fire(d):
    d.setdefault('foliage', [])
    for c in FIRE_COLS:
        d['foliage'].append({'type': 'fore_fire', 'col': c, 'row': FIRE_ROW, 'props': {'layer': 'front'}})
    for c in LAVA_FALL_COLS:
        d['foliage'].append({'type': 'lava_fall', 'col': c, 'row': AIR[0], 'props': {'layer': 'back'}})


def fuego():
    d = json.load(open(PATH))
    if any(f.get('type') == 'fore_fire' for f in d.get('foliage', [])):
        sys.exit('ruta_del_espejo ya tiene el fuego de la arena de cristal: no se vuelve a escribir')
    put_fire(d)
    save(PATH, d)
    print('ruta_del_espejo: fuego delante y cascadas de lava detrás en la arena de cristal')


if __name__ == '__main__':
    args = sys.argv[1:]
    if '--salida' in args: salida()
    elif '--plataformas' in args: plataformas()
    elif '--fuego' in args: fuego()
    else: main()
