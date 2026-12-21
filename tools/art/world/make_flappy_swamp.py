#!/usr/bin/env python3
# tools/art/world/make_flappy_swamp.py
# El PANTANO de la campaña Flappy (docs/design/flappy-zone-2-swamp.md). Aspecto PROVISIONAL, de la etapa de prueba:
#   mud.png              el lodo, 2 cuadros de 16x16 (la superficie se mueve), se repite a lo ancho   (systems/FlightMud.lua)
#   gasbubble-Sheet.png  la burbuja de gas, 3 cuadros de 24x24: dos de vaivén y la encendida           (traps/gasbubble.lua)
#   gasvent.png          el respiradero, 16x8
#   rottentrunk.png      el tronco podrido, 16x16, se repite a lo alto                                (mechanisms/crackwall.lua)
#   vine-Sheet.png       liana: eslabón, eslabón con hojas y el tronco de la punta, 3 cuadros de 16x16 (traps/vine.lua)
#   sparklamp-Sheet.png  farol: apagado, encendido y chispas, 3 cuadros de 16x16; spark-Sheet.png, 2 de 32x32 (traps/sparklamp.lua)
#   ../tiles/pillar_swamp.png, pillar_swamp_cap.png  los pilares del Pantano, troncos (tiles/types/pillar.lua), 64x64 como los demás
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


def grid(rows, pal):
    im = Image.new('RGBA', (len(rows[0]), len(rows)))
    for y, r in enumerate(rows):
        assert len(r) == len(rows[0]), (y, r, len(r))
        for x, ch in enumerate(r):
            im.putpixel((x, y), pal[ch])
    return im


def vine():
    V = {'.': (0, 0, 0, 0), 'd': (38, 62, 30, 255), 'g': (78, 122, 48, 255), 'l': (132, 176, 74, 255),
         'o': (30, 24, 20, 255), 'b': (104, 76, 50, 255), 'c': (196, 158, 104, 255), 'r': (150, 112, 70, 255)}
    link = ['......dgd.......', '......dgld......', '.......dgd......', '.......dgld.....', '......dgld......', '......dgd.......',
            '......dgd.......', '......dgld......'] + ['................'] * 8
    leaf = ['..dd..dgd..dd...', '.dlgd.dgld.dlgd.', '..dggddgddggd...', '...dd..dgld.d...', '......dgld......', '......dgd.......',
            '......dgd.......', '......dgld......'] + ['................'] * 8
    log = Image.new('RGBA', (16, 16))
    for y in range(16):
        for x in range(16):
            d = ((x - 7.5) ** 2 + (y - 7.5) ** 2) ** 0.5
            if d <= 7.9:
                c = 'o' if d > 7.0 else 'b' if d > 5.4 else 'c' if d > 4.2 else 'r' if d > 3.2 else 'c' if d > 1.6 else 'r'
                log.putpixel((x, y), V[c])
    im = Image.new('RGBA', (48, 16))
    im.paste(grid(link, V), (0, 0)); im.paste(grid(leaf, V), (16, 0)); im.paste(log, (32, 0))
    save(im, 'vine-Sheet.png')


def lamp():
    rows = ['.......oo.......', '......oMMo......', '....ooMMMMoo....', '...oMLLLLLLMo...', '..oMMMMMMMMMMo..', '...oGGGGGGGGo...',
            '...oGWGGGGGGo...', '...oGWGGGGGGo...', '...oGGGGGGGGo...', '...oGGGGGGGGo...', '....oGGGGGGo....', '...oMMMMMMMMo...',
            '....oMMLLMMo....', '.....oo..oo.....', '....oM....Mo....', '....o......o....']
    im = Image.new('RGBA', (48, 16))
    for f, (g, w) in enumerate([((92, 70, 40, 255), (140, 110, 66, 255)), ((255, 196, 60, 255), (255, 246, 190, 255)),
                                ((190, 240, 255, 255), (255, 255, 255, 255))]):
        im.paste(grid(rows, {'.': (0, 0, 0, 0), 'o': (20, 20, 28, 255), 'M': (84, 86, 104, 255), 'L': (140, 144, 164, 255), 'G': g, 'W': w}), (f * 16, 0))
    save(im, 'sparklamp-Sheet.png')
    import random
    rng = random.Random(7)
    sp = Image.new('RGBA', (64, 32))
    for f in range(2):
        for (dx, dy) in ((1, 0), (-1, 0), (0, 1), (1, 1), (-1, 1), (1, -1), (-1, -1)):
            x, y = 16 + dx * 7, 16 + dy * 7
            for k in range(8):
                for px, py, c in ((x, y, (255, 255, 230, 255)), (x + 1, y, (255, 214, 80, 255))):
                    if 0 <= px < 32 and 0 <= py < 32:
                        sp.putpixel((f * 32 + int(px), int(py)), c)
                x += dx if rng.random() < 0.75 else rng.choice((-1, 1)); y += dy if rng.random() < 0.75 else rng.choice((-1, 1))
    save(sp, 'spark-Sheet.png')


def swamp_pillar():
    P = {'.': (0, 0, 0, 0), 'o': (22, 20, 20, 255), 'L': (112, 96, 74, 255), 'b': (72, 60, 48, 255), 'd': (52, 42, 36, 255),
         's': (38, 32, 28, 255), 'G': (92, 128, 58, 255), 'g': (62, 92, 44, 255), 'c': (168, 138, 94, 255)}
    body = ['.oLbbbdbbbbdsso.', '.oLbbbdbbbbdsso.', '.oLbbdbbLbbbdso.', '.oLbbdbbLbbbdso.', '.oLbbdbbLbbbdso.', '.oGbbbdbbbbbdso.',
            '.oGGbbdbbbbdsso.', '.ogGbbdbbdbdsso.', '.ogbbbdbbdbdsso.', '.oLbbdbbbdbbdso.', '.oLbbdbbbbbbdso.', '.oLbdbbbbbLbdso.',
            '.oLbdbbbbbLbdso.', '.oLbdbbdbbLbdgo.', '.oLbbbbdbbbdgGo.', '.oLbbbdbbbbdsgo.']
    cap = ['..o..oo...o..o..', '.oco.oco.oco.oo.', '.occoocooccocco.', 'oLccccccccccccso', 'oLbccbccccbccdso', 'oGGbbbbbbbbbbdso', 'ogGGbGbbbbGGbdso',
           '.ogGGgbbbGGgdso.'] + body[8:]
    for name, rows in (('pillar_swamp', body), ('pillar_swamp_cap', cap)):
        path = 'assets/images/world/tiles/' + name + '.png'
        grid(rows, P).resize((64, 64), Image.NEAREST).save(path)
        print('escrito', path)


os.makedirs(OUT, exist_ok=True)
mud(); bubble(); vent(); trunk(); vine(); lamp(); swamp_pillar()
