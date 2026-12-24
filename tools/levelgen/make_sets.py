#!/usr/bin/env python3
# tools/levelgen/make_sets.py
# DECORADOS de las cinemáticas de la historia: son NIVELES de verdad (mismos bloques, decoraciones, fondo y luz
# que cualquier nivel; se abren en el editor: love . --editor assets/story/sets/crater.json), que la película
# dibuja con el motor del juego (src/story/Stage.lua). No se juegan ni salen en ninguna lista.
#   crater.json   el interior del volcán, donde está el ESPEJO: suelo de ceniza sobre basalto, dos charcas de
#                 lava, un pedestal para el espejo y una chimenea arriba a la izquierda (por donde entra y sale)
#   ladera.json        la LADERA del volcán al atardecer (como "La Huida del Espejo"): la película de antes de la
#                      persecución y el principio de la de antes del jefe (la huida acaba en el lago de lava)
#   ladera_noche.json  la misma ladera, DE NOCHE (como "Ruta del Espejo"): el Reflejo se ha ido; hay que seguirlo
#   valle.json         el VALLE DE LOS PILARES (nivel Flappy): los pilares por donde vuela la raza, el pilar ROTO y el
#                      saliente de hierba donde el Monstruo Malvado encuentra la chatarra, y un tramo de pilares bajos
#                      (la primera captura y la persecución: la máquina pasa por encima)
#   cantera.json       el FONDO de la cantera de la isla fortaleza, donde cayó el Armatoste (el final de la campaña y la intro)
#   python3 tools/levelgen/make_sets.py [nombre ...]      (sin nombres, todos)
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets', 'story', 'sets')
EMPTY, LAVA, BORDER = 0, 3, 4
BASALT, ASH = 262150, 262151          # (ids 38 y 39: la parte alta va en los bits 17+, src/world/tiles/TileCodec.lua)
DIRT, GRASS, DEEP, PILLAR, SOLID = 131072, 131073, 262148, 393227, 1        # (ids 16, 17, 36, 59 y 1)


def crater():
    W, H = 22, 13
    g = [[EMPTY] * W for _ in range(H)]

    def rect(c0, r0, c1, r1, v):
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                g[r - 1][c - 1] = v

    rect(1, 1, W, 2, BASALT)                       # techo
    rect(4, 1, 8, 2, EMPTY)                        # la chimenea del cráter
    rect(1, 1, 1, H, BASALT); rect(W, 1, W, H, BASALT)
    rect(2, 3, 2, 5, BASALT); rect(W - 1, 3, W - 1, 6, BASALT); rect(W - 2, 3, W - 2, 4, BASALT)   # paredes irregulares
    rect(1, 11, W, H, BASALT)                      # suelo
    rect(5, 11, 18, 11, ASH)                       # ceniza arriba
    rect(2, 11, 4, 11, LAVA); rect(19, 11, W - 1, 11, LAVA)        # charcas de lava a los lados
    rect(14, 10, 16, 10, ASH)                      # pedestal del espejo (centro: columna 15)
    fol = [
        {'col': 3, 'row': 3, 'type': 'lava_fall'},
        {'col': 20, 'row': 5, 'type': 'lava_fall'},
        {'col': 10, 'row': 3, 'type': 'stalactite', 'props': {'layer': 'back'}},
        {'col': 12, 'row': 3, 'type': 'stalactite', 'props': {'layer': 'back', 'flip': True}},
        {'col': 18, 'row': 3, 'type': 'stalactite', 'props': {'layer': 'back'}},
        {'col': 6, 'row': 10, 'sub': 3, 'type': 'basalt_pebbles', 'props': {'layer': 'back'}},
        {'col': 11, 'row': 10, 'sub': 4, 'type': 'ash_pile', 'props': {'layer': 'back'}},
        {'col': 12, 'row': 10, 'sub': 3, 'type': 'glow_rock', 'props': {'layer': 'back'}},
        {'col': 18, 'row': 10, 'sub': 3, 'type': 'glow_rock', 'props': {'layer': 'back', 'flip': True}},
        {'col': 17, 'row': 10, 'sub': 4, 'type': 'basalt_pebbles', 'props': {'layer': 'back'}},
        {'col': 5, 'row': 10, 'type': 'basalt_rock', 'props': {'layer': 'back'}},
    ]
    return {'name': 'Cráter del Espejo (decorado)', 'name_en': 'Mirror Crater (set)', 'width': W, 'height': H,
            'playerStart': [8, 10], 'background': 'volcano', 'time': 'dusk', 'depth': 'magma', 'surfaceRow': 1,
            'light': 'cave', 'echo': False, 'modes': [], 'tiles': g, 'entities': [], 'foliage': fol, 'vents': []}


def ladera(time):
    # 80 x 12 casillas: suelo arriba en la fila 10 (y = 576 px; la cámara, en y = 48, ve 11,25 filas)
    W, H = 80, 12
    g = [[EMPTY] * W for _ in range(H)]

    def rect(c0, r0, c1, r1, v):
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                g[r - 1][c - 1] = v

    rect(1, 11, W, H, BASALT)                      # basalto
    rect(1, 10, W, 10, ASH)                        # ceniza arriba
    rect(28, 10, 29, 10, LAVA)                     # una zanja de lava (la salta al huir)
    # (las decoraciones de subcelda — 'sub' en DecorationTypes — necesitan su `sub`: sin él van a la subcelda 1, la de
    # arriba, y flotan medio bloque sobre el suelo)
    rect(43, 10, 45, 10, LAVA)                     # el LAGO de lava (3 casillas: con un salto no llega; con el doble, sí)
    fol = [
        {'col': 3, 'row': 9, 'sub': 3, 'type': 'basalt_pebbles', 'props': {'layer': 'back'}},
        {'col': 6, 'row': 9, 'type': 'charred_tree', 'props': {'layer': 'back'}},
        {'col': 11, 'row': 9, 'sub': 4, 'type': 'dead_bush', 'props': {'layer': 'back'}},
        {'col': 14, 'row': 9, 'sub': 3, 'type': 'glow_rock', 'props': {'layer': 'back'}},
        {'col': 20, 'row': 9, 'type': 'basalt_rock', 'props': {'layer': 'back'}},
        {'col': 24, 'row': 9, 'sub': 4, 'type': 'ash_pile', 'props': {'layer': 'back'}},
        {'col': 33, 'row': 9, 'sub': 4, 'type': 'lava_vent', 'props': {'layer': 'back'}},
        {'col': 34, 'row': 9, 'type': 'charred_tree', 'props': {'layer': 'back', 'flip': True}},
        {'col': 38, 'row': 9, 'sub': 3, 'type': 'dead_bush', 'props': {'layer': 'back'}},
        {'col': 41, 'row': 9, 'sub': 3, 'type': 'glow_rock', 'props': {'layer': 'back', 'flip': True}},
        {'col': 50, 'row': 9, 'sub': 4, 'type': 'basalt_pebbles', 'props': {'layer': 'back'}},
        {'col': 53, 'row': 9, 'type': 'basalt_rock', 'props': {'layer': 'back'}},
        {'col': 57, 'row': 9, 'type': 'charred_tree', 'props': {'layer': 'back'}},
        {'col': 60, 'row': 9, 'sub': 3, 'type': 'ash_pile', 'props': {'layer': 'back'}},
        {'col': 62, 'row': 9, 'sub': 3, 'type': 'lava_vent', 'props': {'layer': 'back'}},
        {'col': 66, 'row': 9, 'sub': 3, 'type': 'glow_rock', 'props': {'layer': 'back'}},
        {'col': 69, 'row': 9, 'type': 'basalt_rock', 'props': {'layer': 'back', 'flip': True}},
        {'col': 73, 'row': 9, 'type': 'charred_tree', 'props': {'layer': 'back'}},
        {'col': 77, 'row': 9, 'sub': 4, 'type': 'dead_bush', 'props': {'layer': 'back'}},
    ]
    night = time == 'night'
    return {'name': 'Ladera del volcán (decorado%s)' % (', noche' if night else ''),
            'name_en': 'Volcano slope (set%s)' % (', night' if night else ''), 'width': W, 'height': H,
            'playerStart': [8, 9], 'background': 'volcano', 'time': time, 'modes': [], 'tiles': g, 'entities': [],
            'foliage': fol, 'vents': []}


# Los pilares del valle: columna → última fila de arriba, primera de abajo (0 = sin esa parte). common.lua (K.VALLEY)
# lee de aquí mismo — del propio nivel — por dónde se pasa
VALLEY = {4: (3, 9), 11: (1, 7), 18: (4, 10), 25: (2, 7), 32: (3, 9),
          42: (0, 7),                                              # el pilar ROTO, donde se posa el Monstruo Malvado
          70: (0, 9), 77: (0, 10), 84: (0, 9), 91: (0, 10), 98: (0, 9), 105: (0, 10), 112: (0, 9), 119: (0, 10)}


def valle():
    W, H = 126, 12
    g = [[EMPTY] * W for _ in range(H)]
    for c, (top, bottom) in VALLEY.items():
        for r in range(1, H + 1):
            if r <= top or r >= bottom: g[r - 1][c - 1] = PILLAR
    for c in range(46, 66):                                        # el saliente de hierba
        g[9][c - 1] = GRASS
        for r in (11, 12): g[r - 1][c - 1] = DIRT
    return {'name': 'Valle de los Pilares (decorado)', 'name_en': 'Valley of the Pillars (set)', 'width': W, 'height': H,
            'playerStart': [2, 6], 'flappy': True, 'background': 'valley', 'modes': [], 'tiles': g, 'entities': [],
            'foliage': [], 'vents': []}


def cantera():
    W, H = 22, 13
    g = [[EMPTY] * W for _ in range(H)]

    def rect(c0, r0, c1, r1, v):
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1): g[r - 1][c - 1] = v
    # (los materiales del nivel `cantera_dinamita`: la MISMA cantera — el usuario, 2026-12-23 —: tierra sobre piedra, en terrazas)
    def terrace(c0, c1, r0):
        rect(c0, r0, c1, H, SOLID); rect(c0, r0, c1, r0 + 1, DIRT)
    terrace(1, W, 11)                                              # el fondo
    terrace(1, 1, 1); terrace(2, 2, 3); terrace(3, 3, 7); terrace(4, 4, 9)                      # terrazas a la izquierda
    terrace(W, W, 1); terrace(W - 1, W - 1, 4); terrace(W - 2, W - 2, 6); terrace(W - 3, W - 3, 9)
    bg = [[EMPTY] * W for _ in range(H)]                           # la pared del fondo, también en terrazas
    for c0, c1, r0 in ((1, 6, 4), (7, 9, 6), (10, 14, 8), (15, 17, 6), (18, W, 4)):
        for r in range(r0, H + 1):
            for c in range(c0, c1 + 1): bg[r - 1][c - 1] = DIRT if r < r0 + 2 else SOLID
    fol = [
        {'col': 5, 'plane': 'bg', 'row': 3, 'type': 'quarry_crane'},
        {'col': 18, 'plane': 'bg', 'row': 3, 'type': 'mine_cart', 'props': {'flip': True}},
        {'col': 11, 'row': 10, 'sub': 3, 'type': 'torch', 'props': {'layer': 'back'}},
    ]
    return {'name': 'Fondo de la cantera (decorado)', 'name_en': 'Bottom of the quarry (set)', 'width': W, 'height': H,
            'playerStart': [8, 10], 'background': 'fortress', 'time': 'dusk', 'depth': 'stone', 'surfaceRow': 1,
            'light': 'cave', 'echo': False, 'modes': [], 'tiles': g, 'bgTiles': bg, 'entities': [], 'foliage': fol, 'vents': []}


def write(name, d):
    os.makedirs(OUT, exist_ok=True)
    rows = ',\n'.join('    ' + json.dumps(r) for r in d['tiles'])
    head = {k: v for k, v in d.items() if k not in ('tiles', 'bgTiles')}
    if 'bgTiles' in d: rows += '\n  ],\n  "bgTiles": [\n' + ',\n'.join('    ' + json.dumps(r) for r in d['bgTiles'])
    txt = json.dumps(head, ensure_ascii=False, indent=2)
    txt = txt[:-2] + ',\n  "tiles": [\n' + rows + '\n  ]\n}\n'
    open(os.path.join(OUT, name), 'w').write(txt)
    print('  assets/story/sets/' + name)


SETS = {'crater': crater, 'ladera': lambda: ladera('dusk'), 'ladera_noche': lambda: ladera('night'), 'valle': valle, 'cantera': cantera}

if __name__ == '__main__':
    for name in sys.argv[1:] or SETS: write(name + '.json', SETS[name]())
