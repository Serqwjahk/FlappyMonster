#!/usr/bin/env python3
"""Los dos niveles de PUZLES de la Jungla (docs/design/puzzle-rooms-jungle.md; docs/gameplay/puzzle-rooms.md), cuatro salas cada uno: una cosa pone
en marcha otra. Se llega por la repisa escondida bajo el camino de Río Revuelto.
  ruinas_aplastador   1 el Aplastador golpea el Activador que tú no alcanzas · 2 uno lanza al otro · 3 el Bloque lanzador · 4 los dos a la vez
  safari_gummy        1 un Activador, dos pinchos · 2 la Reja: él pasa y te abre · 3 la carrera · 4 por turnos
Las Ruinas nacen macizas y cada sala se excava: las tres primeras, nueve filas más abajo que la última (se sale de ellas por los aires).
La solución de cada sala la ejecuta tools/tests/puzzle_rules.

    python3 tools/levelgen/puzles_jungla.py ruinas_aplastador|safari_gummy      escribe ESE nivel (¡pisa lo que haya!)
"""
from lib import FINISH
from puzles_lib import Puzzle, Theme, main, tid

MUD, GRASS, BRICK, PLAT, ON = tid(40), tid(41), tid(42), tid(43), tid(19)      # (ON: bloque ON, todavía sin encender)
JUNGLE = Theme(BRICK, GRASS, MUD, BRICK, 'jungle', 'jungla_1')
DOWN = 9                                                                       # (filas que bajan las salas 1-3 de las Ruinas)


def inside(P, c0, r0, c1, r1, windows=True):
    """El fondo (solo dibujo): el muro del templo, con ventanas caídas a la jungla. Sin fondo de profundidad (`depth`): lo oscurecía todo, también lo que hay que ver"""
    for c in range(c0, c1 + 1):
        for r in range(r0, r1 + 1):
            k, low = (c - c0) % 8, r1 - 4
            top = (r0 + 1, r0 + 2, r0 + 1, r0 + 3)[min(3, max(0, k - 3))] if 3 <= k <= 6 else 99      # (el borde de arriba, roto)
            if windows and 3 <= k <= 6 and c <= c1 - 1 and top <= r <= low: continue
            P.L.set_bg(P.off + c, P.dy + r, BRICK)


def ruinas_aplastador():
    P = Puzzle(JUNGLE, 'Las Ruinas del Aplastador', "The Crusher's Ruins", (22, 26, 28, 30), 8, 'ruins', False, 26, 200, True, (3, 11 + DOWN))
    P.L.extra.update(time='dusk')
    # 1 ─ él también golpea
    P.room((17, 11), 4, DOWN)
    P.dig(2, 2, 21, 11); P.dig(22, 9, 22, 11)
    P.rect(8, 10, 9, 10, PLAT)
    P.driven(P.switch(5, 9), 'crusher', 8, 9, dir='right')
    P.rect(17, 10, 17, 10, BRICK)
    P.way_out(P.switch(17, 11), 22, stay=True)
    P.deco('stone_brazier', 12, 11, None); P.deco('jungle_fern', 20, 11, None); inside(P, 1, 2, 22, 11)
    # 2 ─ uno lanza al otro: el segundo está en el camino del primero
    P.room((17, 12), 4, DOWN, 16, 11)
    P.dig(1, 2, 24, 11); P.dig(2, 13, 26, 15)
    P.rect(6, 10, 17, 10, PLAT)
    P.driven(P.switch(5, 9), 'crusher', 8, 9, dir='right')
    P.driven(P.switch(25, 9), 'crusher', 12, 9, dir='down')
    P.dig(16, 12, 18, 12); P.crack(16, 12, 1, 3)
    P.deco('stone_brazier', 21, 11, None); P.deco('broken_pillar', 6, 15, None); P.deco('stone_brazier', 13, 15, None); inside(P, 1, 2, 25, 12); inside(P, 1, 13, 26, 15, False)
    # 3 ─ el lanzador: la salida, nueve filas más arriba
    P.room((21, 15), 5, DOWN, 16)
    P.dig(2, 2, 22, 15); P.dig(1, 13, 1, 15); P.dig(23, 2, 27, 6); P.dig(28, 4, 28, 6)
    P.rect(1, 10, 2, 12, BRICK)
    P.driven(P.switch(19, 13), 'crusher', 16, 13, dir='left')
    P.dig(21, 16, 22, 16)
    P.driven(P.switch(2, 11), 'launcher', 21, 16)
    P.ent('launcher', 22, 16, id=P.ident)                                      # (dos casillas, el mismo Activador)
    P.deco('stone_idol', 11, 15, None); P.deco('stone_brazier', 25, 6, None); inside(P, 1, 2, 28, 6); inside(P, 1, 7, 22, 16)
    # 4 ─ los dos a la vez: uno abre el techo y el otro dispara el lanzador
    P.room((18, 15), 4, 0, 16)
    P.dig(2, 9, 29, 15); P.dig(1, 13, 1, 15); P.dig(2, 2, 29, 7); P.dig(30, 5, 30, 7)
    P.rect(1, 10, 2, 12, BRICK); P.rect(8, 14, 17, 14, PLAT)
    a = P.switch(21, 13)
    P.driven(a, 'crusher', 11, 13, dir='up'); P.driven(a, 'crusher', 25, 13, dir='left')
    P.dig(18, 16, 18, 16); P.driven(P.switch(2, 11), 'launcher', 18, 16)
    P.dig(17, 8, 19, 8); P.crack(17, 8, 1, 3)
    P.deco('stone_brazier', 28, 15, None); P.deco('stone_idol', 8, 15, None); P.deco('ruined_arch', 25, 7, None); inside(P, 1, 9, 29, 16); inside(P, 2, 2, 30, 8)
    L, W = P.L, P.w
    L.rect(W - 7, 2, W - 1, 7, 0); L.rect(W - 7, 8, W, 8, GRASS)
    L.finish(W - 4, 7)
    L.deco('jungle_fern', W - 6, 7)
    return L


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


if __name__ == '__main__': main((ruinas_aplastador, safari_gummy))
