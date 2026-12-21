#!/usr/bin/env python3
# tools/art/world/make_flappy_swamp.py
# El PANTANO de la campaña Flappy (docs/design/flappy-zone-2-swamp.md). Aspecto PROVISIONAL, de la etapa de prueba:
#   mud.png              el lodo, 2 cuadros de 16x16 (la superficie se mueve), se repite a lo ancho   (systems/FlightMud.lua)
#   gasbubble-Sheet.png  la burbuja de gas, 3 cuadros de 24x24: dos de vaivén y la encendida           (traps/gasbubble.lua)
#   gasvent.png          el respiradero, 16x8
#   rottentrunk.png      el tronco podrido, 16x16, se repite a lo alto                                (mechanisms/crackwall.lua)
# Todo a 1 px de arte = 1 px (el juego lo dibuja ×4).
#   python3 tools/art/world/make_flappy_swamp.py
#   (nada de esto está retocado a mano: se puede volver a generar)
import os
from PIL import Image

OUT = 'assets/images/world/flappy/'
DARK, MID, TOP, SHINE = (44, 36, 30, 255), (66, 52, 40, 255), (104, 82, 56, 255), (142, 116, 78, 255)


def save(im, name):
    im.save(OUT + name)
    print('escrito', OUT + name, im.size)


def mud():
    im = Image.new('RGBA', (32, 16))
    for f in range(2):
        for x in range(16):
            top = 1 if (x + f * 4) % 8 < 4 else 0
            for y in range(top, 16):
                c = SHINE if y == top else TOP if y < top + 3 else MID if y < 8 else DARK
                im.putpixel((f * 16 + x, y), c)
        for x, y in ((3, 6), (4, 6), (11, 5), (12, 5), (8, 10), (9, 10)):      # manchas
            im.putpixel((f * 16 + (x + f) % 16, y), TOP if y > 8 else DARK)
    save(im, 'mud.png')


def bubble():
    im = Image.new('RGBA', (72, 24))
    for f in range(3):
        rx, ry = ((10.5, 9.5), (9.5, 10.5), (11.5, 11.5))[f]
        rim, body, glow = ((112, 150, 52, 255), (170, 210, 84, 70), (232, 250, 170, 255)) if f < 2 else \
                          ((255, 150, 40, 255), (255, 214, 90, 200), (255, 255, 220, 255))
        for y in range(24):
            for x in range(24):
                d = ((x - 11.5) / rx) ** 2 + ((y - 11.5) / ry) ** 2
                if d <= 1:
                    edge = ((x - 11.5) / (rx - 1.6)) ** 2 + ((y - 11.5) / (ry - 1.6)) ** 2 > 1
                    im.putpixel((f * 24 + x, y), rim if edge else body)
        for x, y in ((6, 7), (6, 8), (7, 6), (7, 7), (8, 5), (8, 6), (16, 17), (17, 16)):
            im.putpixel((f * 24 + x, y), glow)
    save(im, 'gasbubble-Sheet.png')


def vent():
    im = Image.new('RGBA', (16, 8))
    rows = ['....oooooooo....', '..oolLLLLLLloo..', '.olGGGGGGGGGGlo.', '.oLLGGGGGGGGLLo.',
            'oLLLLLLLLLLLLLLo', 'olLLLLLLLLLLLLlo', 'ollLLLLLLLLLLllo', 'ollllLLLLLLllllo']
    pal = {'.': (0, 0, 0, 0), 'o': DARK, 'l': MID, 'L': TOP, 'G': (150, 196, 66, 255)}
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            im.putpixel((x, y), pal[ch])
    save(im, 'gasvent.png')


def trunk():
    rows = ['odLbbbdbbbbLbdso', 'odLbbbdbbbbLbdso', 'odLbbbdbooobbdso', 'odLbbbdoggbobdso',
            'odLbdbboggbobdso', 'odLbdbbbooobbdso', 'odLbdbbbbbbdbdso', 'oGGbbbbbbbbdbdso',
            'oGGGbbLbbbbdbdso', 'odGGbbLbbdbbbdso', 'odLbbbLbbdbbGGso', 'odLbdbbbbdbGGGGo',
            'odLbdbbbbbbbGGso', 'odLbdbbdbbbbbdso', 'odLbbbbdbbbLbdso', 'odLbbbdbbbbLbdso']
    pal = {'o': (30, 24, 20, 255), 'd': (70, 50, 36, 255), 'L': (140, 106, 70, 255), 'b': (104, 76, 50, 255),
           's': (52, 38, 28, 255), 'g': (18, 14, 12, 255), 'G': (110, 150, 60, 255)}
    im = Image.new('RGBA', (16, 16))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            im.putpixel((x, y), pal[ch])
    save(im, 'rottentrunk.png')


os.makedirs(OUT, exist_ok=True)
mud(); bubble(); vent(); trunk()
