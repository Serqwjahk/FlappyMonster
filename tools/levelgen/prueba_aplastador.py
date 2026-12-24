#!/usr/bin/env python3
"""PRUEBA: EL APLASTADOR (docs/gameplay/puzzle-rooms.md; plan: docs/design/puzzle-rooms-plan.md, tarea 7): tres salas de
puzle seguidas, una idea cada una. Fuera de la historia y de los modos en línea; está en Juego Libre.
  1 (columnas 1-23)   un cabezazo y se lanza: tal como está choca con la piedra
  2 (columnas 24-46)  se empuja de lado desde una repisa y se baja a golpes de ground pound
  3 (columnas 47-70)  uno estorba al otro: primero sube B (y abre el hueco para subir), luego sale A
La solución de cada sala la ejecuta tools/tests/puzzle_rules (solucion_1..3); que sin ella no se llega, level_solve.

    python3 tools/levelgen/prueba_aplastador.py          escribe assets/levels/prueba_aplastador.json (¡pisa lo que haya!)
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from lib import DROP, FINISH, SOLID, Level

PATH = os.path.join(HERE, '..', '..', 'assets', 'levels', 'prueba_aplastador.json')
SW_OFF = 14
W, H = 70, 13


def build():
    L = Level('Prueba: el Aplastador', W, H, (3, 11))
    L.rect(1, 1, W, 1); L.rect(1, 12, W, 13); L.rect(1, 1, 1, H); L.rect(W, 1, W, H)
    links, rooms = [], []

    def stone(*rects):
        for c0, r0, c1, r1 in rects: L.rect(c0, r0, c1, r1, SOLID)
    def crack(c0, r0, c1, r1):                            # (el objeto va en la casilla de abajo a la izquierda)
        L.ent('crackwall', c0, r1, breakBy='ram', rows=r1 - r0 + 1, cols=c1 - c0 + 1)
    def crusher(c, r, way, ident, switch):
        L.ent('crusher', c, r, dir=way, id=ident)
        L.set(*switch, SW_OFF)
        links.append({'col': switch[0], 'row': switch[1], 'to': ident})
    def room(n, c0, c1, entry, reset, sign, look):
        rooms.append({'id': n, 'col': c0, 'row': 1, 'w': c1 - c0 + 1, 'h': H, 'entry': list(entry)})
        L.ent('roomreset', *reset)
        # (enseña el muro, no la solución)
        L.ent('hint', *sign, important=True, text='puzzle.test_%d' % n, radius=1, lookTime=1.6,
              look=[{'col': look[0], 'row': look[1]}])

    # 1 ─ cabezazo y lanzar
    room(1, 1, 23, (3, 11), (2, 11), (6, 11), (17, 8))
    stone((17, 2, 17, 6), (17, 10, 23, 11), (23, 2, 23, 7), (13, 8, 13, 8))
    crusher(8, 8, 'right', 1, (5, 9))
    crack(17, 7, 17, 9)

    # 2 ─ de lado y hacia abajo
    room(2, 24, 46, (25, 11), (24, 11), (28, 11), (40, 9))
    stone((27, 5, 28, 5), (34, 9, 34, 10), (40, 2, 40, 7), (40, 11, 46, 11), (46, 2, 46, 8))
    L.rect(24, 9, 26, 9, DROP); L.rect(24, 7, 26, 7, DROP)
    crusher(28, 4, 'right', 2, (37, 9))
    crack(40, 8, 40, 10)

    # 3 ─ uno estorba al otro
    room(3, 47, 70, (48, 11), (47, 11), (51, 11), (64, 8))
    stone((47, 6, 56, 6), (60, 6, 63, 6), (49, 7, 53, 7), (49, 9, 53, 9), (49, 8, 49, 8), (64, 2, 64, 6), (64, 10, 69, 11))
    L.rect(60, 10, 61, 10, DROP); L.rect(55, 8, 56, 8, DROP)
    crusher(51, 8, 'right', 3, (52, 3))
    crusher(58, 8, 'up', 4, (62, 9))
    crack(57, 6, 59, 6)
    crack(64, 7, 64, 9)
    for r in (7, 8, 9): L.set(66, r, FINISH)

    L.extra.update(name_en='Test: the Crusher', background='fortress', modes=[], links=links, rooms=rooms)
    return L


if __name__ == '__main__':
    lv = build()
    warn = lv.check()
    if warn: sys.exit('\n'.join(warn))
    open(PATH, 'w').write(lv.to_json())
    print('hecho:', os.path.relpath(PATH))
