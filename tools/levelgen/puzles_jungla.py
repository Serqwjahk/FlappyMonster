#!/usr/bin/env python3
"""El segundo nivel de PUZLES de la Jungla (docs/design/puzzle-rooms-jungle.md; docs/gameplay/puzzle-rooms.md), cuatro salas: una cosa pone en marcha otra.
  safari_gummy        1 un Activador, dos pinchos · 2 la Reja: él pasa y te abre · 3 la carrera · 4 por turnos
El primero, `ruinas_aplastador`, lo editó el usuario a mano (2026-12-25) y ya no sale de aquí: se cambia en el editor.
La solución de cada sala la ejecuta tools/tests/puzzle_rules.

    python3 tools/levelgen/puzles_jungla.py safari_gummy      escribe el nivel (¡pisa lo que haya!)
"""
from lib import FINISH
from puzles_lib import Puzzle, Theme, main, tid

MUD, GRASS, BRICK, PLAT, ON = tid(40), tid(41), tid(42), tid(43), tid(19)      # (ON: bloque ON, todavía sin encender)
JUNGLE = Theme(BRICK, GRASS, MUD, BRICK, 'jungle', 'jungla_1')


def safari_gummy():
    P = Puzzle(JUNGLE, 'El Safari del Gummy', "The Gummy's Safari", (24, 26, 32, 39), 6, 'safari', False, 13, 200)
    # 1 ─ un Activador, dos pinchos: siempre hay uno fuera
    P.trail((22, 7), 4)
    P.rect(1, 8, 24, 8, GRASS)
    b = P.switch(14, 9)
    P.driven(b, 'popspikes', 10, 7); P.driven(b, 'popspikes', 18, 7, out=False)
    P.deco('jungle_fern', 14, 7, None); P.deco('banana_plant', 20, 11, None)

    def shared(goal, gummy, w):                                               # (el Gummy, en tu mismo suelo)
        w = P.room(goal, 4)
        P.driven(P.switch(5, 9), 'trailgummy', gummy, 11, dir='right')
        P.ent('burrow', *goal); P.way_out(goal, w, stay=True)

    def split(c, plate):                                                      # (la Reja abajo, la puerta arriba y su placa, al otro lado)
        P.rect(c, 2, c, 5, BRICK); P.rect(c - 3, 8, c, 8, GRASS); P.rect(c + 1, 8, c + 3, 8, PLAT)
        P.ent('grate', c, 11, height=3)
        P.driven(P.plate(plate, 11, 'latch'), 'door', c, 7, width=1, height=2, stay=True)

    def arrow(c, way, switch=None):
        if switch: return P.driven(P.switch(switch, 9), 'turnarrow', c, 11, dir=way)
        P.ident += 1; P.ent('turnarrow', c, 11, dir=way, id=P.ident)
    # 2 ─ él pasa por donde tú no
    shared((24, 11), 7, 26)
    P.rect(8, 10, 9, 10, PLAT); split(13, 17)
    arrow(15, 'right'); arrow(22, 'left', 20)
    P.deco('jungle_fern', 11, 7, None); P.deco('elephant_ear', 18, 11, None)
    # 3 ─ la carrera: el Activador de los pinchos, al final, cierra el paso de vuelta
    P.trail((30, 7), 4)
    P.rect(1, 8, 32, 8, GRASS)
    b = P.switch(25, 9)
    P.driven(b, 'popspikes', 26, 7)
    P.rect(16, 9, 16, 11, ON)
    P.L.extra['blockLinks'] = [{'col': P.off + 16, 'row': r, 'from': [P.off + b[0], b[1]]} for r in (9, 10, 11)]
    P.deco('jungle_fern', 12, 7, None); P.deco('heliconia', 20, 11, None); P.deco('banana_plant', 29, 11, None)
    # 4 ─ por turnos (39 de ancho y la reja de la entrada: 40 columnas es lo más que enseña la cámara de una sala en 16:9)
    shared((38, 11), 6, 39)
    P.driven(P.switch(10, 9), 'popspikes', 8, 11)
    P.rect(7, 10, 8, 10, PLAT); split(12, 16)
    arrow(14, 'right'); arrow(22, 'left', 20)
    P.rect(19, 10, 20, 10, PLAT); split(24, 25)
    P.driven(P.switch(30, 9), 'popspikes', 37, 11)              # (lejos: andando sobra más de 1 s)
    P.deco('jungle_fern', 11, 7, None); P.deco('jungle_fern', 23, 7, None); P.deco('elephant_ear', 18, 11, None); P.deco('heliconia', 31, 11, None)
    L, W = P.L, P.w
    L.rect(W - 5, 2, W - 1, 8, BRICK)
    for r in (9, 10, 11): L.set(W - 2, r, FINISH)
    return L


if __name__ == '__main__': main((safari_gummy,))
