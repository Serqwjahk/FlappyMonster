#!/usr/bin/env python3
# tools/art/world/make_flappy_desert.py
# El DESIERTO de la campaña Flappy (docs/design/flappy-zone-3-desert.md). Aspecto PROVISIONAL, de la etapa de prueba:
#   quicksand.png        las arenas movedizas, 2 cuadros de 16x16 (la superficie se mueve), se repite a lo ancho (systems/FlightMud.lua)
#   sandfall-Sheet.png   la cortina de arena, 3 cuadros de 16x16: chorro A, chorro B, hilillo; se repiten    (traps/sandfall.lua)
#   sandgust-Sheet.png   las rachas de la tormenta, 3 cuadros de 32x8, hacia la derecha                      (mechanisms/sandstorm.lua)
#   sandveil.png         el velo de la tormenta, 32x32, se repite en las dos direcciones                     (mechanisms/sandstorm.lua)
#   mirage-Sheet.png     columna falsa, 3 cuadros de 16x16: cuerpo, boca y contorno (gafas)                  (traps/mirage.lua)
#   ../tiles/pillar_desert.png, pillar_desert_cap.png  los pilares: columnas en ruinas (tiles/types/pillar.lua), 64x64 como los demás
# Todo a 1 px de arte = 1 px (el juego lo dibuja ×4). El espejismo es LA MISMA columna sin su lado en sombra y más clara: así se nota.
#   ~/.venvs/fm-music/bin/python tools/art/world/make_flappy_desert.py
#   (nada de esto está retocado a mano: se puede volver a generar)
import os, random
from PIL import Image

OUT = 'assets/images/world/flappy/'
CLEAR = (0, 0, 0, 0)
LIGHT, SAND, MID, DEEP = (250, 222, 150, 255), (226, 178, 100, 255), (194, 140, 74, 255), (158, 104, 52, 255)


def save(im, path):
    im.save(path)
    print('escrito', path, im.size)


def grid(rows, pal):
    im = Image.new('RGBA', (len(rows[0]), len(rows)))
    for y, r in enumerate(rows):
        assert len(r) == len(rows[0]), (y, r, len(r))
        for x, ch in enumerate(r):
            im.putpixel((x, y), pal[ch])
    return im


def quicksand():
    im = Image.new('RGBA', (32, 16))
    for f in range(2):
        for x in range(16):
            top = 1 if (x + f * 4) % 16 < 8 else 0
            for y in range(top, 16):
                im.putpixel((f * 16 + x, y), LIGHT if y == top else SAND if y < top + 3 else MID if y < 9 else DEEP)
        for x, y in ((2, 5), (3, 5), (4, 5), (9, 7), (10, 7), (11, 7), (12, 7), (5, 11), (6, 11), (7, 11)):     # ondas
            im.putpixel((f * 16 + (x + f * 2) % 16, y), SAND if y > 8 else DEEP)
    save(im, OUT + 'quicksand.png')


def sandfall():
    im = Image.new('RGBA', (48, 16))
    rng = random.Random(31)
    for f in range(2):
        for x in range(16):
            base = rng.choice([SAND, SAND, MID, LIGHT])
            a, ln = rng.randrange(16), rng.randrange(4, 9)
            for y in range(16):
                im.putpixel((f * 16 + x, y), (LIGHT if base != LIGHT else MID) if (y - a) % 16 < ln else base)
    for x, a in ((3, 0), (7, 6), (8, 11), (12, 3)):                    # el hilillo: cuatro chorritos de 5 px
        for k in range(5):
            im.putpixel((32 + x, (a + k) % 16), SAND if k < 3 else LIGHT)
    save(im, OUT + 'sandfall-Sheet.png')


def sandgust():
    im = Image.new('RGBA', (96, 8))
    for f in range(3):
        for row, x0, ln in ((1, 4 * f, 14), (4, 4 * f + 13, 10), (6, 4 * f + 22, 7)):
            for d in range(ln):
                im.putpixel((f * 32 + (x0 + d) % 32, row), (255, 240, 190, 110 + int(140 * d / ln)))
        for k, (x, y) in enumerate(((7 + 6 * f, 3), (19 + 6 * f, 5), (27 + 6 * f, 2))):
            im.putpixel((f * 32 + x % 32, y), DEEP if k % 2 else MID)
    save(im, OUT + 'sandgust-Sheet.png')


def sandveil():
    im = Image.new('RGBA', (32, 32), (216, 168, 98, 150))
    rng = random.Random(7)
    for y in range(32):
        for _ in range(2):
            x0, ln = rng.randrange(32), rng.randrange(5, 14)
            c = rng.choice([(246, 212, 144, 185), (190, 138, 76, 185), (232, 188, 116, 170)])
            for d in range(ln):
                im.putpixel(((x0 + d) % 32, y), c)
    save(im, OUT + 'sandveil.png')


BODY = ['.oLbbdbbbdbbdso.', '.oLbbdbbbdbbdso.', '.oLbbdbbbdbbdso.', '.oLbbdbbbdbbdso.', '.oLbbdbkbdbbdso.', '.oLbbdbbkdbbdso.',
        '.oLbbdbbkkbbdso.', '.oLbbdbbbdbbdso.', '.oddddddddddsso.', '.oLLLLLLLLLbdso.', '.oLbbdbbbdbbdso.', '.oLbbdbbbdbbdso.',
        '.oLkbdbbbdbbdso.', '.oLbkdbbbdbbdso.', '.oLbbdbbbdbbdso.', '.oLbbdbbbdbbdso.']
CAP = ['....ooo..oooo...', '.ooocLoooccLooo.', 'occccccccccccLdo', 'oLbbbbbbbkbbbdso', 'oLbbbbbbbbkbbdso', 'oddddddddddddsso',
       '.oooooooooooooo.', '.oLbbdbbbdbbdso.'] + BODY[8:]
STONE = {'.': CLEAR, 'o': (70, 44, 34, 255), 'c': (252, 230, 172, 255), 'L': (240, 206, 138, 255), 'b': (212, 166, 100, 255), 'd': (168, 122, 72, 255),
         's': (122, 82, 54, 255), 'k': (104, 70, 48, 255)}


def pillars():
    for name, rows in (('pillar_desert', BODY), ('pillar_desert_cap', CAP)):
        save(grid(rows, STONE).resize((64, 64), Image.NEAREST), 'assets/images/world/tiles/' + name + '.png')


def mirage():
    # la misma piedra, un poco más clara y sin sombra a la derecha (s = b)
    p = {k: (v if v == CLEAR else tuple(int(c + (255 - c) * 0.12) for c in v[:3]) + (255,)) for k, v in STONE.items()}
    p['s'] = p['b']
    p['o'] = (104, 74, 58, 255)
    line = (150, 236, 255, 255)
    im = Image.new('RGBA', (48, 16))
    im.paste(grid(BODY, p), (0, 0)); im.paste(grid(CAP, p), (16, 0))
    for k in range(16):                                    # contorno a trazos, a los dos lados
        if k % 4 < 2:
            for x in (1, 14): im.putpixel((32 + x, k), line)
    for x, y in ((7, 5), (8, 9), (6, 13)): im.putpixel((32 + x, y), line)
    save(im, OUT + 'mirage-Sheet.png')


if __name__ == '__main__':                                 # (tools/art/ui/make_flappy_map_desert.py toma su paleta)
    quicksand(); sandfall(); sandgust(); sandveil(); pillars(); mirage()
