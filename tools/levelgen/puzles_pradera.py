#!/usr/bin/env python3
"""Los dos niveles de PUZLES de la Pradera (docs/design/puzzle-rooms-meadow.md; docs/gameplay/puzzle-rooms.md): los primeros de la
historia, tres salas cada uno, una idea por sala. Se llega por la casita del árbol del Bosque de los Interruptores.
  corral_aplastador   1 lanzarlo · 2 ponerlo bajo el techo agrietado y lanzarlo hacia arriba · 3 de lado y dos cabezazos
  paseo_gummy         1 abrirle la reja · 2 darle un trampolín para el escalón · 3 tres Bloques sorpresa, y uno sobra
La solución de cada sala la ejecuta tools/tests/puzzle_rules (corral_1..3, paseo_1..3); que sin ella no se llega, level_solve.

    python3 tools/levelgen/puzles_pradera.py corral_aplastador|paseo_gummy      escribe ESE nivel (¡pisa lo que haya!)
"""
from lib import FINISH
from puzles_lib import Puzzle, Theme, main, tid

DIRT, GRASS, BARK, HEDGE, LEAF = tid(16), tid(17), tid(72), tid(73), tid(74)
MEADOW = Theme(HEDGE, GRASS, DIRT, BARK, 'forest', 'pradera_1')


def backdrop(P, floor):
    """El fondo (solo dibujo): una copa de bordes irregulares y un tronco de vez en cuando, que no llega a lo que se juega"""
    for c in range(1, P.w + 1):
        for r in range(2, 4 + (c * 7 // 3) % 2): P.L.set_bg(c, r, HEDGE)
        if c % 11 in (5, 6):
            for r in range(2, floor + 1): P.L.set_bg(c, r, BARK)


def corral_aplastador():
    P = Puzzle(MEADOW, 'El Corral del Aplastador', "The Crusher's Pen", (18, 20, 22), 8, 'pen', False)
    # 1 ─ lanzarlo
    P.room((18, 10), 6)
    P.driven(P.switch(5, 9), 'crusher', 8, 11, dir='right')
    P.crack(18, 11, 3, 1)
    P.deco('round_bush', 12); P.deco('tall_grass', 15)
    # 2 ─ ponerlo en su sitio
    P.room((12, 6))
    P.rect(1, 6, 16, 6, GRASS); P.rect(11, 6, 13, 6, 0); P.crack(11, 6, 1, 3)
    P.rect(16, 7, 16, 11, BARK)
    P.rect(11, 8, 13, 8, LEAF); P.rect(11, 10, 13, 10, LEAF)
    P.driven(P.switch(4, 9), 'crusher', 7, 11, dir='up')
    P.deco('red_mushroom', 14); P.deco('tulip', 3, 5)
    # 3 ─ de lado y hacia arriba
    P.room((22, 7))
    P.rect(7, 2, 7, 7, BARK); P.rect(9, 9, 9, 9, BARK)                 # (el pilar, una fila más arriba que el Aplastador: si no, a 20 FPS es él quien para al que empuja)
    P.rect(3, 10, 6, 10, LEAF); P.rect(17, 10, 18, 10, LEAF); P.rect(18, 8, 21, 8, LEAF)
    P.rect(22, 6, 22, 7, 0); P.crack(22, 7, 2, 1)
    P.rect(22, 8, 22, 11, BARK)
    P.driven(P.switch(4, 7), 'crusher', 7, 9, dir='right')
    P.deco('fern', 12); P.deco('tall_grass', 15)
    # el final, a la altura de la salida
    L, W = P.L, P.w
    L.rect(W - 7, 8, W - 1, 8, GRASS); L.rect(W - 7, 9, W - 1, 13, DIRT)
    L.finish(W - 4, 7)
    backdrop(P, 11)
    return L


def paseo_gummy():
    P = Puzzle(MEADOW, 'El Paseo del Gummy', "The Gummy's Stroll", (20, 22, 32), 6, 'stroll', True)
    # 1 ─ abrirle paso
    P.trail((17, 7))
    P.gate(P.switch(10, 9), 12)
    P.deco('tulip', 14, 11)
    # 2 ─ darle un salto
    P.trail((18, 5))
    P.pop(9); P.step(11, 22)
    P.deco('round_bush', 14); P.deco('tall_grass', 19)
    # 3 ─ ¿cuáles?
    P.trail((30, 5))
    P.pop(9); P.rect(10, 8, 11, 8, 0)
    P.pop(16); P.rect(15, 2, 20, 4, BARK); P.spikes(15, 20, 5)
    P.gate(P.switch(20, 9), 21)
    P.pop(24); P.step(26, 32)
    P.deco('fern', 12); P.deco('red_mushroom', 27)
    L, W = P.L, P.w
    L.rect(W - 5, 2, W - 1, 7, HEDGE); L.rect(W - 5, 8, W - 1, 8, GRASS)
    for r in (9, 10, 11): L.set(W - 2, r, FINISH)
    backdrop(P, 7)
    return L


if __name__ == '__main__': main((corral_aplastador, paseo_gummy))
