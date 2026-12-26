#!/usr/bin/env python3
# tools/art/story/make_puzzles.py
# LOS PUZLES de la Colección (docs/gameplay/puzzle-rooms.md): cada isla con dos niveles de puzles da dos PIEZAS (una por
# nivel) que juntas forman un DIBUJO.
#   assets/images/story/puzzles/<mundo>.png          el dibujo entero, 64x48 (la Fortaleza: el Aplastador y el Gummy del
#                                                    camino, lado a lado en una cinta; la Pradera: los dos, a la sombra de un
#                                                    roble; la Costa: en la orilla, bajo una palmera; la Jungla: ante un arco en
#                                                    ruinas, al atardecer; las Montañas: en una cumbre, los dos GEMELOS y el
#                                                    Gummy, atados a la misma cuerda; la Costa Helada: en el muelle, al
#                                                    atardecer, el IMÁN de la grúa se lleva al Aplastador con el Gummy dormido
#                                                    encima; las Cuevas: el Aplastador de BADAJO de una campana enorme, y el
#                                                    Gummy, con casco de minero, tapándose los oídos, con su eco; la Isla
#                                                    Estelar: ante la Luna, el Gummy, con una pecera por escafandra, rebota en un
#                                                    Aplastador de muy mal humor: cada pieza enseña a uno o dos)
#   assets/images/story/puzzles/piece_1.png, piece_2.png   la FORMA de cada pieza, en blanco sobre el lienzo del dibujo
#                                                    (el juego recorta el dibujo con ella y la tiñe de oscuro si falta);
#                                                    las comparten todas las islas
#   assets/images/story/collectibles/pieza_<mundo>_1.png, _2.png   el icono de cada pieza, 17x13 (mapa y resultados)
# Los personajes salen de sus propias hojas (no se redibujan). Separado de make_collectibles.py para no reescribir sus imágenes.
#   python3 tools/art/story/make_puzzles.py           → solo la vista previa (~/FlappyMonster_pruebas/puzles_coleccion)
#   python3 tools/art/story/make_puzzles.py --apply   → escribe los assets
import os, sys
from PIL import Image, ImageDraw
from make_collectibles import ROOT, rgb, from_map, outline, palette, up

MECH = os.path.join(ROOT, 'assets', 'images', 'mechanisms')
PUZ = os.path.join(ROOT, 'assets', 'images', 'story', 'puzzles')
ICO = os.path.join(ROOT, 'assets', 'images', 'story', 'collectibles')
PREV_DIR = os.path.expanduser('~/FlappyMonster_pruebas/puzles_coleccion')
W, H = 64, 48
CUT = 32                    # la columna del corte
OAK = 'oak_tree.png'
ARCH = 'ruined_arch.png'
PALM = ('trunk.png', 'fronds.png')        # (la palmera joven va por capas)
KNOB = (36, 12, 4.6)        # el pezón de la pieza 1: centro x, centro y, radio (arriba: abajo están los personajes)


def cell(path, i, w=16, h=16, row=0):
    im = Image.open(os.path.join(MECH, path)).convert('RGBA')
    return im.crop((i * w, row * h, (i + 1) * w, (row + 1) * h))


def fortress():
    im = Image.new('RGBA', (W, H), rgb('#4a4468'))
    d = ImageDraw.Draw(im)
    # la nave: hiladas de sillares, a junta alterna
    for r, y in enumerate(range(0, 32, 8)):
        d.line((0, y + 7, W, y + 7), fill=rgb('#3a3454'))
        for x in range(3 if r % 2 else 11, W, 16):
            d.line((x, y, x, y + 7), fill=rgb('#3a3454'))
    # la ventana del fondo, con la tarde fuera
    for x0 in (8, 42):
        d.rectangle((x0, 3, x0 + 13, 13), fill=rgb('#2a2440'))
        d.rectangle((x0 + 1, 4, x0 + 12, 12), fill=rgb('#f0a860'))
        d.rectangle((x0 + 1, 4, x0 + 12, 6), fill=rgb('#d97a5c'))
        d.line((x0 + 6, 4, x0 + 6, 12), fill=rgb('#2a2440'))
    # la cinta: su goma, los dos engranajes y el suelo
    d.rectangle((0, 32, W, 47), fill=rgb('#2f2a46'))
    for x in range(0, W, 16):
        im.alpha_composite(cell('conveyor/flat-Sheet.png', 0, row=1), (x, 32))
    # los dos, con los pies en la goma
    im.alpha_composite(cell('crusher/crusher-Sheet.png', 0), (8, 16))
    im.alpha_composite(cell('trailgummy/trailgummy-Sheet.png', 1), (40, 16))
    return im


def meadow():
    im = Image.new('RGBA', (W, H), rgb('#8fd3f4'))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 18, W, 32), fill=rgb('#b8e6f8'))
    # dos nubes y las lomas del fondo, a escalones
    for x, y in ((3, 5), (48, 9)):
        d.rectangle((x, y + 2, x + 12, y + 4), fill=rgb('#ffffff'))
        d.rectangle((x + 3, y, x + 8, y + 2), fill=rgb('#ffffff'))
    for x0, x1, y in ((0, 13, 25), (0, 9, 23), (45, 64, 26), (50, 64, 23), (54, 64, 21)):
        d.rectangle((x0, y, x1, 32), fill=rgb('#86cf78'))
    # el roble de siempre, en medio, con su sombra en la hierba
    oak = Image.open(os.path.join(ROOT, 'assets', 'images', 'world', 'decorations', 'meadow', OAK)).convert('RGBA')
    oak = oak.crop(oak.getbbox())
    im.alpha_composite(oak, ((W - oak.width) // 2, max(0, 33 - oak.height)), (0, max(0, oak.height - 33)))
    d.rectangle((0, 32, W, 47), fill=rgb('#8a5a34'))
    d.rectangle((0, 32, W, 36), fill=rgb('#5cc060'))
    d.line((0, 32, W, 32), fill=rgb('#a4e87c'))
    d.rectangle((14, 34, 49, 35), fill=rgb('#3f9c50'))
    for x in range(0, W, 8):                                  # (la hierba cuelga a dientes; piedrecitas en la tierra)
        d.rectangle((x, 37, x + 3, 38), fill=rgb('#3f9c50'))
        d.point((x + 5, 42 + (x // 8) % 3), fill=rgb('#6b4226'))
    im.alpha_composite(cell('crusher/crusher-Sheet.png', 0), (8, 16))
    im.alpha_composite(cell('trailgummy/trailgummy-Sheet.png', 1), (40, 16))
    return im


def coast():
    im = Image.new('RGBA', (W, H), rgb('#7cc4f4'))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 10, W, 22), fill=rgb('#b0e0f8'))
    # el sol y una nube, a lo lejos
    d.rectangle((5, 3, 11, 9), fill=rgb('#fff0a0')); d.rectangle((4, 4, 12, 8), fill=rgb('#fff0a0')); d.rectangle((6, 4, 10, 8), fill=rgb('#ffdc58'))
    d.rectangle((46, 6, 58, 8), fill=rgb('#ffffff')); d.rectangle((49, 4, 54, 6), fill=rgb('#ffffff'))
    d.rectangle((0, 21, W, 32), fill=rgb('#3c8ce0')); d.line((0, 21, W, 21), fill=rgb('#a8dcf8'))
    for x, y in ((2, 25), (27, 24), (36, 27), (20, 29), (58, 25)): d.line((x, y, x + 4, y), fill=rgb('#78b8f4'))
    # la palmera, en medio, con su sombra; la arena moja en la orilla
    palm = Image.new('RGBA', (46, 45), (0, 0, 0, 0))
    for part in PALM:
        palm.alpha_composite(Image.open(os.path.join(ROOT, 'assets', 'images', 'world', 'decorations', 'tropical', 'young_palm', part)).convert('RGBA'))
    palm = palm.crop(palm.getbbox())
    d.rectangle((0, 31, W, 47), fill=rgb('#e0c080')); d.line((0, 30, W, 30), fill=rgb('#f4fcff')); d.rectangle((0, 31, W, 32), fill=rgb('#c8a468'))
    im.alpha_composite(palm, ((W - palm.width) // 2, max(0, 36 - palm.height)), (0, max(0, palm.height - 36)))
    d.rectangle((20, 36, 45, 37), fill=rgb('#c8a468'))
    for x in range(3, W, 9): d.point((x, 40 + (x // 9) % 4), fill=rgb('#c8a468')); d.point((x + 4, 43 - (x // 9) % 3), fill=rgb('#f4dca0'))
    im.alpha_composite(cell('crusher/crusher-Sheet.png', 0), (6, 19))
    im.alpha_composite(cell('trailgummy/trailgummy-Sheet.png', 1), (42, 19))
    return im


def jungle():
    im = Image.new('RGBA', (W, H), rgb('#e0704c'))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, W, 5), fill=rgb('#a04a68')); d.rectangle((0, 14, W, 37), fill=rgb('#f4a45c'))
    # el sol, bajo, y dos nubes; la selva del fondo, a escalones
    d.rectangle((49, 8, 57, 16), fill=rgb('#ffe08c')); d.rectangle((48, 9, 58, 15), fill=rgb('#ffe08c'))
    d.rectangle((2, 7, 12, 8), fill=rgb('#f8b48c')); d.rectangle((52, 3, 62, 4), fill=rgb('#d08078'))
    for x0, x1, y in ((0, 6, 17), (7, 13, 21), (14, 24, 24), (25, 40, 26), (41, 50, 23), (51, 57, 20), (58, 64, 16)):
        d.rectangle((x0, y, x1, 38), fill=rgb('#3c6a48')); d.line((x0, y, x1, y), fill=rgb('#5a8c58'))
    # el arco en ruinas, en medio, con su sombra en la hierba
    arch = Image.open(os.path.join(ROOT, 'assets', 'images', 'world', 'decorations', 'jungle', ARCH)).convert('RGBA')
    arch = arch.crop(arch.getbbox())
    d.rectangle((0, 38, W, 47), fill=rgb('#5c4030'))
    d.rectangle((0, 38, W, 41), fill=rgb('#4c9c48')); d.line((0, 38, W, 38), fill=rgb('#8cd068'))
    im.alpha_composite(arch, ((W - arch.width) // 2, 39 - arch.height))
    d.rectangle((9, 40, 54, 40), fill=rgb('#357a3c'))
    for x in range(0, W, 8):                                  # (la hierba cuelga a dientes; piedrecitas en la tierra)
        d.rectangle((x + 2, 42, x + 5, 42), fill=rgb('#357a3c'))
        d.point((x + 6, 44 + (x // 8) % 3), fill=rgb('#8a6248'))
    im.alpha_composite(cell('crusher/crusher-Sheet.png', 0), (8, 24))
    im.alpha_composite(cell('trailgummy/trailgummy-Sheet.png', 1), (40, 24))
    return im


def mountains():
    im = Image.new('RGBA', (W, H), rgb('#5c9ce0'))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 8, W, 17), fill=rgb('#7cb8ec')); d.rectangle((0, 18, W, 40), fill=rgb('#a4d4f4'))
    # el sol y dos nubes; las cumbres del fondo, a escalones y con su nieve
    d.rectangle((49, 4, 55, 10), fill=rgb('#ffe890')); d.rectangle((48, 5, 56, 9), fill=rgb('#ffe890'))
    d.rectangle((3, 6, 13, 7), fill=rgb('#f4faff')); d.rectangle((5, 5, 10, 5), fill=rgb('#f4faff')); d.rectangle((20, 12, 27, 13), fill=rgb('#f4faff'))
    for cx, top, half in ((6, 17, 12), (28, 14, 13), (58, 16, 12)):
        for y in range(top, 40):
            w = min(half, (y - top) * 2 // 3)
            d.line((cx - w, y, cx + w, y), fill=rgb('#f4faff') if y < top + 4 else rgb('#c4d4ec')); d.line((cx + w // 2, y, cx + w, y), fill=rgb('#d4e4f8') if y < top + 4 else rgb('#a8bcdc'))
    # la cumbre donde están los tres
    d.rectangle((0, 40, W, 47), fill=rgb('#5c6c94')); d.rectangle((0, 40, W, 43), fill=rgb('#dce8fc')); d.line((0, 40, W, 40), fill=rgb('#ffffff'))
    for x in range(0, W, 8):
        d.rectangle((x + 1, 44, x + 4, 44), fill=rgb('#dce8fc')); d.point((x + 6, 46), fill=rgb('#8494b8'))
    wool = Image.open(os.path.join(MECH, 'crusher/twin-Sheet.png')).convert('RGBA').crop((0, 0, 16, 20))
    for x in (9, 32):
        im.alpha_composite(cell('crusher/crusher-Sheet.png', 0), (x, 24)); im.alpha_composite(cell('crusher/flake.png', 0, 8, 8), (x + 4, 31)); im.alpha_composite(wool, (x, 20))
    im.alpha_composite(cell('trailgummy/trailgummy-Sheet.png', 1), (48, 24))
    # la cuerda: del uno al otro por la barriga, colgando un poco
    for x0, x1, y, sag in ((25, 31, 33, 2),):
        for x in range(x0, x1 + 1):
            k = (x - x0) / (x1 - x0); yy = y + round(sag * 4 * k * (1 - k))
            d.point((x, yy), fill=rgb('#f0c880')); d.point((x, yy + 1), fill=rgb('#8a5a34'))
    d.line((47, 34, 50, 34), fill=rgb('#f0c880')); d.line((47, 35, 50, 35), fill=rgb('#8a5a34'))
    return im


def frozen_coast():
    im = Image.new('RGBA', (W, H), rgb('#4a3e78'))
    d = ImageDraw.Draw(im)
    # el atardecer, el mar y dos icebergs, a facetas
    d.rectangle((0, 12, W, 21), fill=rgb('#7c5490')); d.rectangle((0, 22, W, 30), fill=rgb('#c0688c')); d.rectangle((0, 27, W, 32), fill=rgb('#f09c84'))
    d.rectangle((0, 33, W, 47), fill=rgb('#3a6494')); d.rectangle((0, 33, W, 33), fill=rgb('#7ca8c8'))
    for pts, lit, shade in (([(36, 33), (39, 27), (43, 29), (46, 33)], '#f4dce4', '#a898c4'), ([(53, 33), (56, 23), (60, 20), (63, 24), (63, 33)], '#ffe8e4', '#b09cc8')):
        d.polygon(pts, fill=rgb(shade)); d.polygon([pts[0], pts[1], pts[2], (pts[2][0] - 1, 33)], fill=rgb(lit))
    for x, y, n in ((30, 37, 6), (48, 36, 9), (40, 41, 7), (55, 43, 6), (27, 45, 5)): d.line((x, y, x + n, y), fill=rgb('#5c8cb8'))
    d.rectangle((44, 45, 52, 46), fill=rgb('#e4f0fc')); d.line((44, 46, 52, 46), fill=rgb('#a8c4e4'))
    # el muelle, con su nieve
    d.rectangle((0, 40, 21, 47), fill=rgb('#4c3440')); d.rectangle((0, 40, 21, 41), fill=rgb('#f4faff')); d.line((0, 42, 21, 42), fill=rgb('#b4c8e4'))
    for x in (4, 11, 18): d.line((x, 43, x, 47), fill=rgb('#2c1c2c'))
    # la grúa: el mástil y el brazo, en celosía; el cable
    ink, iron, lite = rgb('#241c34'), rgb('#5c5878'), rgb('#9c98b8')
    for x0, y0, x1, y1 in ((5, 2, 11, 39), (2, 2, 33, 7)): d.rectangle((x0, y0, x1, y1), fill=ink)
    d.rectangle((6, 8, 10, 39), fill=rgb('#6c4c80')); d.rectangle((3, 3, 32, 6), fill=rgb('#5c447c'))
    d.line((6, 3, 6, 39), fill=lite); d.line((10, 3, 10, 39), fill=iron); d.line((3, 3, 32, 3), fill=lite); d.line((3, 6, 32, 6), fill=iron)
    for y in range(9, 38, 6): d.line((7, y, 9, y + 2), fill=iron); d.line((9, y + 3, 7, y + 5), fill=iron)
    for x in range(13, 31, 6): d.line((x, 5, x + 1, 4), fill=iron); d.line((x + 3, 4, x + 4, 5), fill=iron)
    d.rectangle((1, 3, 4, 12), fill=ink); d.rectangle((2, 4, 3, 11), fill=iron)
    d.line((30, 8, 30, 19), fill=ink); d.line((31, 8, 31, 19), fill=lite)
    # el imán, el Aplastador que se lleva y el Gummy, dormido encima (los ojos, cerrados)
    im.alpha_composite(cell('magnet/magnet-Sheet.png', 2), (23, 20)); im.alpha_composite(cell('crusher/crusher-Sheet.png', 0), (39, 20))
    g = cell('trailgummy/trailgummy-Sheet.png', 1); px = g.load(); face = px[8, 7]
    for x in (4, 5, 6, 7, 8, 9, 10):
        for y in (5, 6, 7):
            if px[x, y][3] and sum(px[x, y][:3]) < 200: px[x, y] = face
    for x in (4, 5, 8, 9): px[x, 7] = rgb('#241c34')
    im.alpha_composite(g, (39, 4))
    for x, y, n in ((56, 8, 2), (59, 3, 3)):                                      # (zz)
        d.line((x, y, x + n, y), fill=rgb('#f4faff')); d.line((x + n, y, x, y + n), fill=rgb('#f4faff')); d.line((x, y + n, x + n, y + n), fill=rgb('#f4faff'))
    return im


# (el casco en lugar del sombrero, con su lámpara; los ojos apretados y las manos en los oídos)
CAVER = [
    ".....KKKKKK.....",
    "...KKyyYYYYKK...",
    "..KyyYYYYLLLYK..",
    "..KyYYYYYLWLYK..",
    ".KyyYYYYYLLLYYK.",
    ".KKKKKKKKKKKKKK.",
    "KKKKwwwwwwwwKKKK",
    "KwwKKwwwwwKwKwwK",
    "KwwKwKwwwKwwKwwK",
    "KwwKKwwwwwKwKwwK",
    "KKKKwwwKKwwgKKKK",
    "..KKwwwKKwggKK..",
    "...KKKKKKKKKK...",
    ".....K...K......",
    ".....K...K......",
    "....KKK.KKK.....",
]


def caver():
    ink = {'K': '#1e1e2a', 'y': '#ffe48c', 'Y': '#f0b440', 'L': '#8c5a28', 'W': '#fffce0', 'w': '#f2f2f6', 'g': '#c4c8d6'}
    im = Image.new('RGBA', (16, 16), (0, 0, 0, 0))
    for y, row in enumerate(CAVER):
        for x, ch in enumerate(row):
            if ch != '.': im.putpixel((x, y), rgb(ink[ch]))
    return im


def caves():
    im = Image.new('RGBA', (W, H), rgb('#241f3a'))
    d = ImageDraw.Draw(im)
    # la cueva: el fondo a escalones, estalactitas, el suelo y dos cristales
    for x0, x1, y in ((0, 6, 30), (30, 40, 33), (52, 64, 27), (57, 64, 22)): d.rectangle((x0, y, x1, 40), fill=rgb('#2f2850'))
    for x, w, h in ((1, 4, 7), (33, 5, 5), (43, 6, 9), (50, 3, 5), (57, 6, 8)):
        for k in range(h):
            a = k * w // (2 * h); d.line((x + a, k, x + w - 1 - a, k), fill=rgb('#4a4274')); d.point((x + a, k), fill=rgb('#6c64a0'))
    d.rectangle((0, 40, W, 47), fill=rgb('#3c3560')); d.line((0, 40, W, 40), fill=rgb('#8078b4'))
    for x in range(2, W, 7): d.line((x, 43 + (x // 7) % 3, x + 2, 43 + (x // 7) % 3), fill=rgb('#2f2850'))
    # la campana, enorme: la viga, el yugo, el bronce a franjas; el Aplastador le hace de BADAJO
    ink = rgb('#2c1620')
    d.rectangle((0, 1, 31, 4), fill=ink); d.rectangle((0, 2, 31, 3), fill=rgb('#7c4c34')); d.line((0, 2, 31, 2), fill=rgb('#a87048'))
    d.rectangle((12, 4, 19, 7), fill=ink); d.rectangle((13, 5, 18, 6), fill=rgb('#c88838'))
    half = [5, 7, 8, 9, 9, 10, 10, 10, 10, 11, 11, 11, 11, 12, 12, 13, 14, 15]
    for k, h in enumerate(half):
        y = 7 + k
        d.line((15 - h, y, 16 + h, y), fill=ink)
        for x in range(16 - h, 16 + h):
            t = (x - (16 - h)) / (2 * h - 1)
            d.point((x, y), fill=rgb('#fff0a4' if .14 < t < .24 else '#f4c048' if t < .5 else '#d08c30' if t < .82 else '#94582c'))
        if k in (4, 14): d.line((16 - h, y, 15 + h, y), fill=rgb('#94582c'))
    d.line((2, 7, 11, 7), fill=rgb('#241f3a')); d.line((20, 7, 29, 7), fill=rgb('#241f3a')); d.line((10, 7, 21, 7), fill=ink)
    d.rectangle((0, 25, 31, 26), fill=ink)
    d.line((15, 25, 15, 28), fill=rgb('#a87048')); d.line((16, 25, 16, 28), fill=rgb('#7c4c34'))
    d.rectangle((7, 25, 24, 39), fill=ink)
    im.alpha_composite(cell('crusher/crusher-Sheet.png', 1).crop((0, 0, 16, 15)), (8, 25))
    # el Gummy del camino, con casco y las manos en los oídos; su eco, detrás, hecho de luz
    g = caver(); echo = Image.new('RGBA', (16, 16), (0, 0, 0, 0))
    for y in range(16):
        for x in range(16):
            r, gr, b, a = g.getpixel((x, y))
            if a:
                v = (r + gr + b) / 765; echo.putpixel((x, y), (int(60 + 100 * v), int(120 + 110 * v), int(190 + 65 * v), 150))
    im.alpha_composite(echo, (48, 24)); im.alpha_composite(g, (33, 25))
    # el tañido: arcos a escalones hacia el Gummy
    for x, y, n in ((33, 14, 5), (36, 12, 8)):
        d.line((x, y, x, y + n), fill=rgb('#a8dcff')); d.point((x - 1, y - 1), fill=rgb('#a8dcff')); d.point((x - 1, y + n + 1), fill=rgb('#a8dcff'))
    for x, y, h, c in ((1, 34, 6, '#a078e4'), (4, 37, 3, '#7c58c4')):
        d.rectangle((x, y, x + 2, y + h), fill=rgb(c)); d.line((x, y, x, y + h), fill=rgb('#dcc8ff'))
    return im


def starway():
    im = Image.new('RGBA', (W, H), rgb('#141230'))
    d = ImageDraw.Draw(im)
    # la noche: la banda de la nebulosa, a escalones, y las estrellas
    for k, c in enumerate(('#1c1840', '#2a2054', '#1c1840')):
        for x in range(0, W, 4): d.rectangle((x, 38 - x // 3 + k * 5, x + 3, 42 - x // 3 + k * 5), fill=rgb(c))
    for x, y, c in ((3, 4, '#ffffff'), (9, 13, '#8c84c8'), (5, 24, '#c4bcf0'), (13, 2, '#8c84c8'), (58, 3, '#c4bcf0'), (61, 14, '#ffffff'), (51, 2, '#8c84c8'), (60, 27, '#8c84c8'), (2, 35, '#8c84c8')):
        d.point((x, y), fill=rgb(c))
    for x, y in ((57, 33), (6, 9)):
        d.line((x - 1, y, x + 1, y), fill=rgb('#c4bcf0')); d.line((x, y - 1, x, y + 1), fill=rgb('#c4bcf0')); d.point((x, y), fill=rgb('#ffffff'))
    # la Luna, grande, con su borde en sombra y sus cráteres
    cx, cy, r = 29.5, 20.5, 17.4
    for y in range(H):
        for x in range(W):
            q = (x - cx) ** 2 + (y - cy) ** 2
            if q <= r * r:
                lit = (x - cx + 4) ** 2 + (y - cy + 3) ** 2
                im.putpixel((x, y), rgb('#f4f0dc' if lit < 11.5 ** 2 else '#dcd6c4' if lit < 17 ** 2 else '#b0a8b0'))
    for x, y, w, h in ((19, 9, 6, 4), (29, 6, 4, 3), (33, 14, 5, 4), (20, 20, 3, 2), (30, 31, 5, 3), (40, 24, 3, 3)):
        d.ellipse((x, y, x + w, y + h), fill=rgb('#b8b0b4')); d.line((x + 1, y + h, x + w - 1, y + h), fill=rgb('#fffcf0'))
    # el Aplastador, flotando en el polvo que sube, de muy mal humor: le están usando de trampolín
    im.alpha_composite(cell('crusher/crusher-Sheet.png', 2), (10, 27))
    for x, y in ((8, 45), (13, 46), (20, 45), (27, 44), (29, 38), (7, 38), (24, 47)): d.point((x, y), fill=rgb('#a8dcff'))
    for x, y in ((11, 24), (18, 22), (25, 24)): d.line((x, y, x + (x > 18) - (x < 18), y - 2), fill=rgb('#fffce0'))      # (el rebote)
    for x, y in ((29, 24), (31, 20), (34, 17), (37, 15)): d.rectangle((x, y, x + 1, y + 1), fill=rgb('#6c5ca8'))              # (por dónde ha ido)
    # el Gummy del camino, con una pecera por escafandra
    im.alpha_composite(cell('trailgummy/trailgummy-Sheet.png', 2), (42, 8))
    glass = Image.new('RGBA', (W, H), (0, 0, 0, 0)); g = ImageDraw.Draw(glass)
    rows = [4, 6, 8, 9, 10, 10, 11, 11, 11, 11, 11, 10, 10, 9, 8]
    for k, h in enumerate(rows):
        y = 5 + k
        g.line((50 - h, y, 49 + h, y), fill=(168, 220, 255, 46))
        prev = rows[k - 1] if k else 0
        for e in range(min(prev, h), h + 1): g.point((50 - e, y), fill=rgb('#a8dcff')); g.point((49 + e, y), fill=rgb('#6ca4d8'))
    g.line((47, 4, 52, 4), fill=rgb('#dcf4ff')); g.line((42, 9, 42, 12), fill=rgb('#ffffff')); g.line((43, 7, 43, 8), fill=rgb('#ffffff'))
    g.rectangle((42, 20, 57, 21), fill=rgb('#565a80')); g.line((42, 20, 57, 20), fill=rgb('#d4d8ec'))
    for x, y in ((46, 22), (52, 22)):           # (las botas de astronauta: las patas negras no se ven de noche)
        g.rectangle((x - 1, y, x + 2, y + 3), fill=rgb('#1e1e2a')); g.line((x, y, x, y + 1), fill=rgb('#d4d8ec')); g.line((x, y + 2, x + 1, y + 2), fill=rgb('#f08c48'))
    im.alpha_composite(glass)
    return im


def shapes():
    out = []
    kx, ky, kr = KNOB
    for n in (1, 2):
        im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        for y in range(H):
            for x in range(W):
                left = x < CUT or (x - kx) ** 2 + (y - ky) ** 2 <= kr * kr
                if left == (n == 1):
                    im.putpixel((x, y), (255, 255, 255, 255))
        out.append(im)
    return out


# Los iconos: la pieza del pezón (dorada, el Aplastador) y la del hueco (verde, el banderín del Gummy)
ICON_1 = [
    "aaaaaaaaaa.....",
    "aAAAAAAAAd.....",
    "aAAAAAAAAd.aa..",
    "aAAAAAAAAdaAAa.",
    "aAAAAAAAAAAAAAd",
    "aAAAAAAAAAAAAAd",
    "aAAAAAAAAAAAAAd",
    "aAAAAAAAAddAAd.",
    "aAAAAAAAAd.dd..",
    "aAAAAAAAAd.....",
    "dddddddddd.....",
]
ICON_2 = [
    "aaaaaaaaaaaaaaa",
    "aAAAAAAAAAAAAAd",
    "aAA...AAAAAAAAd",
    "aA.....AAAAAAAd",
    ".......aAAAAAAd",
    ".......aAAAAAAd",
    ".......aAAAAAAd",
    "aA.....AAAAAAAd",
    "aAA...AAAAAAAAd",
    "aAAAAAAAAAAAAAd",
    "ddddddddddddddd",
]
GOLD = palette(({'a': rgb('#ffdc78'), 'A': rgb('#f0b440'), 'd': rgb('#b87828')}, rgb('#5a3418')))
BLUE = palette(({'a': rgb('#b8ecff'), 'A': rgb('#58b4ec'), 'd': rgb('#2c74b8')}, rgb('#163a64')))
ROSE = palette(({'a': rgb('#ffc4cc'), 'A': rgb('#f07c90'), 'd': rgb('#b8445c')}, rgb('#5a1a30')))
GREEN = palette(({'a': rgb('#b4ec90'), 'A': rgb('#5cc060'), 'd': rgb('#2f8a4c')}, rgb('#174a34')))


ORANGE = palette(({'a': rgb('#ffd0a0'), 'A': rgb('#f49048'), 'd': rgb('#b85a28')}, rgb('#5a2814')))
TEAL = palette(({'a': rgb('#a8f4e0'), 'A': rgb('#3cc0a8'), 'd': rgb('#20807c')}, rgb('#12404a')))
VIOLET = palette(({'a': rgb('#dcc8ff'), 'A': rgb('#a078e4'), 'd': rgb('#6444a4')}, rgb('#2e1c58')))
MOSS = palette(({'a': rgb('#e4ec94'), 'A': rgb('#a8b844'), 'd': rgb('#6c7c28')}, rgb('#363e12')))
FROST = palette(({'a': rgb('#ffffff'), 'A': rgb('#c4dcf4'), 'd': rgb('#7c9cc8')}, rgb('#2c3c64')))
WOOL = palette(({'a': rgb('#ffa49c'), 'A': rgb('#d8444c'), 'd': rgb('#8c2038')}, rgb('#44101f')))
STEEL = palette(({'a': rgb('#d4d8ec'), 'A': rgb('#8c90b4'), 'd': rgb('#565a80')}, rgb('#24263e')))
BRONZE = palette(({'a': rgb('#ffe0a0'), 'A': rgb('#d08c30'), 'd': rgb('#8a5024')}, rgb('#3c2014')))
ECHO = palette(({'a': rgb('#dcf4ff'), 'A': rgb('#8cc8f4'), 'd': rgb('#4c7cb8')}, rgb('#1e2c50')))
DUSK = palette(({'a': rgb('#ffd0c0'), 'A': rgb('#f08c84'), 'd': rgb('#a8486c')}, rgb('#4a1c40')))

MOON = palette(({'a': rgb('#fffcf0'), 'A': rgb('#dcd6c4'), 'd': rgb('#9c94a0')}, rgb('#38324a')))
NIGHT = palette(({'a': rgb('#b4a8f4'), 'A': rgb('#6c5cc4'), 'd': rgb('#40348c')}, rgb('#1a1440')))

PICS = {'pradera': (meadow, BLUE, ROSE), 'costa': (coast, ORANGE, TEAL), 'jungla': (jungle, VIOLET, MOSS),
        'fortaleza': (fortress, GOLD, GREEN), 'nieve': (mountains, FROST, WOOL),
        'costa_helada': (frozen_coast, STEEL, DUSK), 'cuevas': (caves, BRONZE, ECHO),
        'estelar': (starway, MOON, NIGHT)}       # isla → su dibujo y el color de sus dos piezas


def main():
    p1, p2 = shapes()
    os.makedirs(PREV_DIR, exist_ok=True)
    pv = Image.new('RGBA', (1000, 430 * len(PICS)), (46, 52, 78, 255))
    done = {}
    for r, (world, (draw, c1, c2)) in enumerate(PICS.items()):
        pic, y0 = draw(), 430 * r
        ico = {'pieza_%s_1' % world: outline(*from_map(ICON_1, c1)), 'pieza_%s_2' % world: outline(*from_map(ICON_2, c2))}
        done[world] = (pic, ico)
        pv.alpha_composite(up(pic, 8), (20, y0 + 20))
        for i, m in enumerate((p1, p2)):
            cut = Image.new('RGBA', (W, H), (0, 0, 0, 0))
            cut.paste(pic, (0, 0), m)
            pv.alpha_composite(up(cut, 3), (560 + i * 215, y0 + 20))
        for i, im in enumerate(ico.values()):
            pv.alpha_composite(up(im, 10), (560 + i * 200, y0 + 220))
    pv.save(os.path.join(PREV_DIR, 'vista_previa.png'))
    if '--apply' not in sys.argv:
        return
    os.makedirs(PUZ, exist_ok=True)
    p1.save(os.path.join(PUZ, 'piece_1.png'))
    p2.save(os.path.join(PUZ, 'piece_2.png'))
    for world, (pic, ico) in done.items():
        pic.save(os.path.join(PUZ, world + '.png'))
        for name, im in ico.items():
            assert im.size == (17, 13), (name, im.size)
            im.save(os.path.join(ICO, name + '.png'))


if __name__ == '__main__':
    main()
