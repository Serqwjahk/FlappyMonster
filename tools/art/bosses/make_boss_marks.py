#!/usr/bin/env python3
# tools/art/bosses/make_boss_marks.py — las MARCAS de los jefes (docs/bosses/system.md § Can it be hurt now?):
#   assets/images/bosses/common/weak_arrow.png   la flecha dorada que bota sobre un jefe cuando se le puede dar (13x12)
#   assets/images/bosses/common/shield.png       2 cuadros de 11x13: 1 = escudo entero (no le hace nada), 2 = roto (¡ahora!)
#   assets/images/bosses/common/use_mark-Sheet.png   2 cuadros de 13x13: «pasa por debajo» (nieve y flecha abajo): 1 = espera (azul), 2 = ¡ahora! (dorada)
#   ~/.venvs/fm-music/bin/python tools/art/bosses/make_boss_marks.py     (desde la raíz del repo)
import os
from PIL import Image

OUT = 'assets/images/bosses/common'
PAL = {'.': (0, 0, 0, 0), 'k': (24, 16, 32, 255),
       'y': (255, 214, 64, 255), 'w': (255, 248, 196, 255), 'o': (232, 142, 32, 255),
       'b': (74, 118, 190, 255), 'c': (150, 200, 244, 255), 'n': (240, 248, 255, 255), 'm': (176, 206, 236, 255),
       's': (150, 166, 190, 255), 'l': (214, 226, 240, 255), 'd': (92, 104, 132, 255)}

ARROW = [
    '...kkkkkkk...',
    '...kwwyyok...',
    '...kwyyyok...',
    '...kwyyyok...',
    'kkkkwyyyokkkk',
    'kwwwwyyyooook',
    '.kwyyyyyyyok.',
    '..kwyyyyyok..',
    '...kwyyyok...',
    '....kwyok....',
    '.....kok.....',
    '......k......',
]
WHOLE = [
    '.kkkkkkkkk.',
    'kllllsssddk',
    'klssssssddk',
    'klssssssddk',
    'klssssssddk',
    'klssssssddk',
    'klssssssddk',
    'klssssssddk',
    '.klsssssdk.',
    '.klssssddk.',
    '..klssddk..',
    '...klddk...',
    '....kkk....',
]
BROKEN = [
    '.kkkk.kkkk.',
    'kwwyk.kyyok',
    'kwyyyk.kyok',
    'kwyyk.kyyok',
    'kwyk.kyyyok',
    'kwyyk.kyyok',
    'kwyyyk.kyok',
    'kwyyk.kyyok',
    '.kwk.kyyok.',
    '.kwyk.kyok.',
    '..kk.kyok..',
    '....k.kk...',
    '...........',
]

# la nieve, y debajo la flecha (F = claro, f = medio, g = sombra: según el cuadro)
USE = [
    '....kkkkk....',
    '..kknnnnnkk..',
    '.knnnnnnnnmk.',
    '.knnnnnnnmmk.',
    '..kmmmmmmmk..',
    '...kkkkkkk...',
    '....kFfgk....',
    '.kkkkFfgkkkk.',
    '.kFFFfffgggk.',
    '..kFfffffgk..',
    '...kFfffgk...',
    '....kFfgk....',
    '.....kkk.....',
]


def grid(rows):
    w = len(rows[0])
    assert all(len(r) == w for r in rows), [len(r) for r in rows]
    im = Image.new('RGBA', (w, len(rows)))
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            im.putpixel((x, y), PAL[c])
    return im


grid(ARROW).save(os.path.join(OUT, 'weak_arrow.png'))
a, b = grid(WHOLE), grid(BROKEN)
sheet = Image.new('RGBA', (a.width * 2, a.height))
sheet.paste(a, (0, 0))
sheet.paste(b, (a.width, 0))
sheet.save(os.path.join(OUT, 'shield.png'))
use = Image.new('RGBA', (26, 13))
for i, cols in enumerate(('ncb', 'wyo')):
    use.paste(grid([r.translate(str.maketrans('Ffg', cols)) for r in USE]), (i * 13, 0))
use.save(os.path.join(OUT, 'use_mark-Sheet.png'))
print('weak_arrow.png, shield.png, use_mark-Sheet.png')
