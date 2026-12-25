#!/usr/bin/env python3
"""Los dos niveles de PUZLES de la Costa (docs/design/puzzle-rooms-coast.md; docs/gameplay/puzzle-rooms.md), cuatro salas cada uno: no se
puede estar en dos sitios, así que algo tiene que hacer tu trabajo. Se llega por la cabaña del socorrista de la Playa de los Rebotes.
  muelle_aplastador   1 la caja en la placa · 2 la caja aguanta la reja y el Aplastador pasa · 3 el peso está en un estante agrietado ·
                      4 la caja aguanta la reja y el Aplastador, al otro lado del agua, es el segundo peso
  rumbo_gummy         1 girar la flecha · 2 girarla otra vez mientras anda · 3 a la vuelta cae por el hueco · 4 todo junto
Atajos que las salas cierran a propósito: el Aplastador no puede hacer de peso de la reja (2: está sobre un poste; 3 y 4: la placa está en
un foso bajo un techo, la caja cae dentro y él pasa flotando). Las puertas de las placas son
`stay=False`: siguen a su placa (con el valor por defecto bastaría pisarla una vez). La solución de cada sala la ejecuta tools/tests/puzzle_rules.

    python3 tools/levelgen/puzles_costa.py muelle_aplastador|rumbo_gummy      escribe ESE nivel (¡pisa lo que haya!)
"""
from lib import DROP, FINISH, LEFT, WATER
from puzles_lib import Puzzle, Theme, main, tid

SAND, WOOD = tid(35), tid(72)
COAST = Theme(WOOD, SAND, SAND, WOOD, 'coast', 'costa_1')


def backdrop(P, floor):
    """El fondo (solo dibujo): los postes del muelle"""
    for c in range(1, P.w + 1):
        if c % 12 == 4:
            for r in range(2, floor + 1): P.L.set_bg(c, r, WOOD)


def muelle_aplastador():
    P = Puzzle(COAST, 'El Muelle del Aplastador', "The Crusher's Pier", (20, 24, 24, 34), 8, 'pier', False, 14, 200)
    # 1 ─ deja algo en tu sitio
    P.room((20, 10))
    P.ent('box', 8, 11)
    P.way_out(P.plate(14, 11), 20, stay=False)
    P.deco('young_palm', 11); P.deco('starfish', 17)
    # 2 ─ aguántale la reja (el Aplastador, sobre un poste: ni se empuja ni se baja)
    P.room((24, 10), 4)                      # (el cartel, nunca bajo el Activador: saltar junto a él lanzaría el Aplastador)
    P.ent('box', 6, 11)
    P.driven(P.switch(5, 9), 'crusher', 14, 10, dir='right')
    P.rect(14, 11, 14, 11, WOOD)
    P.rect(18, 2, 18, 8, WOOD)
    P.driven(P.plate(10, 11), 'door', 18, 11, width=1, height=3, stay=False)
    P.crack(24, 11, 3, 1)
    P.deco('shell', 12); P.deco('tiki_torch', 21, 11, None)
    # 3 ─ el peso está arriba
    P.room((17, 12), 4)
    P.rect(1, 8, 24, 8, SAND); P.rect(10, 8, 12, 8, 0); P.crack(10, 8, 1, 3)
    P.rect(9, 6, 9, 7, WOOD); P.rect(13, 6, 13, 7, WOOD)
    P.ent('box', 11, 7)
    P.driven(P.switch(5, 9), 'crusher', 6, 11, dir='up')
    P.rect(14, 9, 20, 9, SAND); P.rect(17, 12, 17, 12, 0)
    P.way_out(P.plate(17, 12), 24, stay=False)
    P.deco('young_palm', 19, 7); P.deco('shell', 22); P.deco('starfish', 8, 11, 4)
    # 4 ─ todo tiene su peso
    P.room((27, 11), 4)
    P.ent('box', 6, 11)
    P.rect(8, 10, 10, 10, DROP)
    P.driven(P.switch(5, 9), 'crusher', 10, 9, dir='right')
    P.rect(13, 9, 19, 9, SAND); P.rect(14, 12, 14, 12, 0); P.rect(19, 2, 19, 8, WOOD)
    P.driven(P.plate(14, 12), 'door', 19, 11, width=1, height=2, stay=False)        # (a 5 columnas: a 3, agachado se colaba bajo la hoja)
    P.rect(20, 12, 24, 12, WATER); P.rect(21, 13, 23, 13, WATER)                 # (un escalón en cada orilla: del fondo, dos brazadas a destiempo no llegaban)
    P.rect(28, 11, 28, 11, WOOD)
    P.way_out(P.plate(27, 11), 34, stay=False)
    P.deco('beach_rocks', 31, 11, None); P.deco('starfish', 17)
    L, W = P.L, P.w
    L.finish(W - 4, 11)
    L.deco('young_palm', W - 6, 11)
    backdrop(P, 11)
    return L


def rumbo_gummy():
    P = Puzzle(COAST, 'El Rumbo del Gummy', "The Gummy's Course", (23, 29, 22, 27), 6, 'course', True, 13, 200)
    # 1 ─ dale la vuelta
    P.trail((3, 7), 12, gummy=8, release=9)
    P.arrow(15, 'right', 15)
    P.rect(23, 6, 23, 7, WOOD); P.L.spikes(22, 22, 6, LEFT); P.L.spikes(22, 22, 7, LEFT)
    P.deco('young_palm', 19); P.deco('shell', 5, 7)
    # 2 ─ cambia de idea por el camino
    P.trail((3, 7), 13, gummy=9, release=10)
    P.gate(P.plate(22, 7, 'latch'), 5)
    P.arrow(16, 'right', 16)
    P.arrow(25, 'left')
    P.deco('starfish', 20); P.deco('young_palm', 24)
    # 3 ─ por dónde cae
    P.trail((4, 11), 13)
    P.pop(8); P.rect(9, 8, 10, 8, 0)
    P.arrow(16, 'right', 16)
    P.deco('shell', 19)
    # 4 ─ todo
    P.trail((4, 11), 18)
    P.pop(8); P.rect(9, 8, 10, 8, 0)
    P.arrow(14, 'left', 14)
    P.driven(P.plate(20, 7, 'latch'), 'door', 6, 11, width=1, height=1, stay=True)
    P.arrow(23, 'left')
    P.deco('young_palm', 22); P.deco('starfish', 25)
    L, W = P.L, P.w
    L.rect(W - 5, 2, W - 1, 7, WOOD); L.rect(W - 5, 8, W - 1, 8, SAND)
    for r in (9, 10, 11): L.set(W - 2, r, FINISH)
    backdrop(P, 7)
    return L


if __name__ == '__main__': main((muelle_aplastador, rumbo_gummy))
