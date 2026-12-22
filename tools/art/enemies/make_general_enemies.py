#!/usr/bin/env python3
# LOS DOS ENEMIGOS GENERALES NUEVOS (docs/design/general-enemies-2026-12.md; el usuario eligió A y C, 2026-12-22):
#   RODILLO  una cochinilla de placas: anda, se hace BOLA y rueda; contra la pared, mareado
#   GLOBO    una bola hinchada que flota subiendo y bajando; pisarlo te lanza alto y lo DESINFLA (3 pisotones: revienta)
# Píxeles a mano en rejillas de 16 (como el Saltarín y el Gummy), un aspecto por isla (Isles.IDS) con su paleta y su
# adorno. Aún solo VISTA PREVIA: el usuario la aprueba antes de que el juego las use.
#   python3 tools/art/enemies/make_general_enemies.py           → ~/FlappyMonster_pruebas/enemigos_nuevos/vista_previa.png
#   python3 tools/art/enemies/make_general_enemies.py --apply   → assets/images/enemies/{rollbug,balloon}/<isla>-Sheet.png
#                                                                  y assets/anim/enemies/{rollbug,balloon}.json (una
#                                                                  variante por isla; el usuario aprobó los dos, 2026-12-22)
import os, sys, json
from PIL import Image

OUT = os.path.expanduser('~/FlappyMonster_pruebas/enemigos_nuevos')
NAVY = '1c1830'


def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


# (isla, fondo, paleta: h claro · b cuerpo · s sombra · x adorno · e pupila · w ojo · c mejilla)
ISLES = [
    ('pradera', '8cc8f0', dict(h='c8f090', b='7cc850', s='3e8c3c', x='f0f0a0', c='e88aa0')),
    ('costa', '9cdcf0', dict(h='fff4c0', b='f0d088', s='c89a50', x='3cb4b4', c='f0907c')),
    ('fortaleza', '8a8ea8', dict(h='eef2f6', b='b8c0cc', s='7c8698', x='d23c3c', c='e89aa8')),
    ('nieve', 'b8d4f0', dict(h='ffffff', b='bee4fa', s='78acde', x='ffffff', c='f0b4c8')),
    ('cueva', '3a3450', dict(h='efe6ff', b='c9b8e0', s='8c78b4', x='7ff0e0', c='e0a0d0')),
    ('volcan', '6a2c2c', dict(h='9a5242', b='5c2a26', s='3e1a1c', x='ff9a2a', c='ff7a3a', e='ffb040', w='3e1a1c')),
    ('jungla', '5c9a6e', dict(h='b0e8a0', b='4fae5c', s='2c6e3c', x='ffd23c', c='f09a6a')),
    ('estelar', '241a44', dict(h='e4dcff', b='9c8cf0', s='5a48b8', x='fff3a0', c='f0a0e0')),
]


def paint(rows, pal, extra=()):
    p = dict(o=NAVY, e=NAVY, w='ffffff')
    p.update(pal)
    h, w = len(rows), max(len(r) for r in rows)
    im = Image.new('RGBA', (w, h))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch != '.': im.putpixel((x, y), rgb(p[ch]))
    for x, y, ch in extra:
        if 0 <= x < w and 0 <= y < h: im.putpixel((x, y), rgb(p[ch]))
    return im


# ── RODILLO ──────────────────────────────────────────────────────────────────
# de lado, mirando a la derecha: placas separadas por surcos (s), ojo delante, patitas abajo
ROD_WALK = [
    "............o...",
    "....oooooooo.o..",
    "..oohbhbhbhbooo.",
    ".ohbbsbbsbbsohho",
    "ohbbbsbbsbbsohbo",
    "ohbbbsbbsbbsowwo",
    "obbbbsbbsbbsoweo",
    "osbbbsbbsbbsobbo",
    ".osssssssssssoo.",
    "..o.o.o.o.o.o...",
]
ROD_WALK2 = ROD_WALK[:-1] + [".o.o.o.o.o.o...."]
ROD_BALL = [
    "....oooooo......",
    "..oohhbbbboo....",
    ".ohhbbsbbbbso...",
    ".ohbbbsbbbbbso..",
    "ohbbbsbbbbbbso..",
    "obbbbsbbbbsbso..",
    "obbbsbbbbbsbso..",
    "osbbsbbbbsbsso..",
    ".osbsbbbbsbso...",
    ".ossbsbbsbsso...",
    "..oossssssoo....",
    "....oooooo......",
]
ROD_DIZZY = [                                   # boca arriba, patitas al aire, ojo en cruz
    "..o.o.o.o.o.o...",
    ".osssssssssssoo.",
    "osbbbsbbsbbsobbo",
    "obbbbsbbsbbsoewo",
    "ohbbbsbbsbbsowe.",
    "ohbbbsbbsbbsohbo",
    ".ohbbsbbsbbsohho",
    "..oohbhbhbhbooo.",
    "....oooooooo.o..",
    "............o...",
]
ROD_DEAD = [
    "..oooooooooooo..",
    ".ohbhbhbhbhbhbo.",
    ".osssssssssssso.",
    "..oooooooooooo..",
]
# adorno de isla sobre las placas (x, y, color)
ROD_DECO = {
    'pradera': [(5, 2, 'x'), (9, 2, 'x')],                       # florecitas
    'costa': [(6, 3, 'x'), (10, 4, 'x')],                        # motas turquesa
    'fortaleza': [(4, 4, 'x'), (7, 4, 'x'), (10, 4, 'x')],       # remaches rojos
    'nieve': [(4, 1, 'x'), (5, 1, 'x'), (6, 1, 'x'), (7, 1, 'x'), (8, 1, 'x'), (9, 1, 'x')],   # escarcha arriba
    'cueva': [(6, 3, 'x'), (9, 5, 'x'), (12, 3, 'x')],           # motas de luz
    'volcan': [(5, 3, 'x'), (5, 4, 'x'), (8, 5, 'x'), (11, 3, 'x')],   # grietas encendidas
    'jungla': [(5, 2, 'x'), (6, 1, 'x'), (9, 2, 'x')],           # musgo con flor
    'estelar': [(6, 3, 'x'), (11, 5, 'x')],                      # estrellitas
}


def rodillo(isle, pal):
    deco = ROD_DECO[isle]
    walk = paint(ROD_WALK, pal, deco)
    walk2 = paint(ROD_WALK2, pal, deco)
    ball = paint(ROD_BALL, pal, [(x - 1, y + 1, c) for x, y, c in deco if x < 12])
    rolls = [ball.rotate(-a) for a in (0, 90, 180, 270)]
    dizzy = paint(ROD_DIZZY, pal, [(x, 9 - y, c) for x, y, c in deco])
    dead = paint(ROD_DEAD, pal)
    return [walk, walk2, rolls[0], rolls[1], rolls[2], dizzy, dead]


# ── GLOBO ────────────────────────────────────────────────────────────────────
GLO_BIG = [
    "....oooooooo....",
    "..oohhhbbbbboo..",
    ".ohhhbbbbbbbbso.",
    ".ohhbbbbbbbbbso.",
    "ohhbbbbbbbbbbbso",
    "ohbbwwbbbbwwbbso",
    "ohbbwebbbbwebbso",
    "obbbbbbbbbbbbbso",
    "obccbbbbbbbbccso",
    "obbbbbboobbbbbso",
    ".obbbbbbbbbbbso.",
    ".osbbbbbbbbbsso.",
    "..ossbbbbbbsso..",
    "...oossssssoo...",
    "......osso......",
    ".......oo.......",
]
GLO_MED = [
    "...oooooooo...",
    ".oohhbbbbbbso.",
    ".ohbbbbbbbbbso",
    "ohbwwbbbbwwbso",
    "ohbwebbbbwebso",
    "obccbbbbbbccso",
    "obbbbboobbbbso",
    ".osbbbbbbbbso.",
    "..oossssssoo..",
    ".....osso.....",
    "......oo......",
]
GLO_SMALL = [
    "..oooooooo..",
    ".ohbbbbbbso.",
    "ohbwebbwebso",
    "obccbbbbccso",
    "obbbboobbbso",
    ".ossssssssso",
    "..oooooooo..",
    ".....oo.....",
]
GLO_SQUASH = [
    "....oooooooooo....",
    "..oohhhbbbbbbboo..",
    ".ohhbbbbbbbbbbbbso",
    "ohbbbwwbbbbbbwwbso",
    "obbbbeebbbbbbeebso",
    "obccbbbbboobbbccso",
    ".ossbbbbbbbbbbsso.",
    "..oossssssssssoo..",
    "........oo........",
]
GLO_POP = [                                       # el estallido: trozos y una nube
    "..x.....x.....x.",
    "....o.......o...",
    ".x...ss...ss..x.",
    "......b...b.....",
    "..ss.........ss.",
    "x.....o...o....x",
    "..ss.........ss.",
    "......b...b.....",
    ".x...ss...ss..x.",
    "....o.......o...",
    "..x.....x.....x.",
]
# lo de la cabeza: (dx desde el centro, dy desde arriba)
GLO_CAP = {
    'pradera': [(0, -1, 'x'), (0, -2, 's'), (1, -2, 'b'), (-1, -3, 'b')],     # un brote
    'costa': [(-1, -1, 'x'), (0, -1, 'x'), (1, -1, 'x'), (0, -2, 'x')],       # una concha
    'fortaleza': [(0, -1, 'x'), (0, -2, 'x'), (1, -2, 'x'), (1, -3, 'x')],    # penacho
    'nieve': [(-2, -1, 'x'), (-1, -1, 'x'), (0, -1, 'x'), (1, -1, 'x'), (-1, -2, 'x'), (0, -2, 'x')],   # gorro de nieve
    'cueva': [(0, -1, 'x'), (0, -2, 'x'), (1, -3, 'x')],                       # cristal
    'volcan': [(0, -1, 'x'), (0, -2, 'x'), (1, -2, 'x'), (0, -3, 'x')],       # llama
    'jungla': [(0, -1, 's'), (-1, -2, 'x'), (1, -2, 'x')],                     # flor
    'estelar': [(0, -1, 'x'), (-1, -2, 'x'), (0, -2, 'x'), (1, -2, 'x'), (0, -3, 'x')],   # estrella
}


def with_cap(rows, pal, isle, pad=4):
    body = paint(rows, pal)
    im = Image.new('RGBA', (body.width, body.height + pad))
    im.paste(body, (0, pad), body)
    cx = body.width // 2
    p = dict(o=NAVY, e=NAVY, w='ffffff'); p.update(pal)
    for dx, dy, c in GLO_CAP[isle]:
        x, y = cx + dx, pad + dy
        if 0 <= x < im.width and 0 <= y < im.height: im.putpixel((x, y), rgb(p[c]))
    return im


# (2026-12-22, el usuario: «más estilizado, como un globo REAL, y con ojos más grandes»): un óvalo que se estrecha
# abajo (forma de huevo), un brillo arriba a la izquierda, nudito y CUERDA que cuelga ondulando; ojos grandes de 3x4.
# La forma sale de la elipse (rx, ry): el grande, el pisado (más ancho y bajo) y los que van quedando tras cada pisotón.
import math


def balloon(pal, isle, rx, ry, eye=(3, 4), wave=0, cap=True, string=True):
    W = int(2 * rx + 4)
    top, body_h = 4, int(2 * ry + 1)
    H = top + body_h + (8 if string else 3)
    p = dict(o=NAVY, e=NAVY, w='ffffff', k='e8e4f4'); p.update(pal)
    im = Image.new('RGBA', (W, H))
    cx, cy = (W - 1) / 2, top + ry

    def inside(x, y):
        dy = (y - cy) / ry
        k = 1.0 if dy < 0 else 1.0 - 0.28 * dy * dy        # (abajo se estrecha: forma de huevo)
        dx = (x - cx) / (rx * k)
        return dx * dx + dy * dy <= 1.0

    body = {(x, y) for y in range(H) for x in range(W) if inside(x, y)}
    for x, y in body:
        dxn, dyn = (x - cx) / rx, (y - cy) / ry
        c = 'b'
        if dxn + dyn > 0.75: c = 's'                          # sombra abajo a la derecha
        elif dxn + dyn < -0.55: c = 'h'                       # luz arriba a la izquierda
        im.putpixel((x, y), rgb(p[c]))
    for x, y in body:
        for ddx, ddy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + ddx, y + ddy)
            if q not in body and 0 <= q[0] < W and 0 <= q[1] < H: im.putpixel(q, rgb(p['o']))
    # brillo: dos píxeles blancos arriba a la izquierda
    bx, by = int(cx - rx * 0.5), int(cy - ry * 0.62)
    for q in ((bx, by), (bx, by + 1), (bx + 1, by)):
        if q in body: im.putpixel(q, rgb(p['w']))
    # ojos grandes (ew x eh): blanco con pupila de 2 abajo hacia dentro
    ew, eh = eye
    ey = int(cy - eh / 2)
    for side in (-1, 1):
        ex0 = int(round(cx + side * (rx * 0.42) - ew / 2 + 0.5))
        for yy in range(eh):
            for xx in range(ew):
                im.putpixel((ex0 + xx, ey + yy), rgb(p['w']))
        pxs = [ex0 + ew - 2, ex0 + ew - 1] if side < 0 else [ex0, ex0 + 1]
        for px in pxs[:max(1, ew - 1)]:
            for yy in range(1, eh):
                im.putpixel((px, ey + yy), rgb(p['e']))
        # mejilla
        im.putpixel((ex0 + (0 if side < 0 else ew - 1), ey + eh + 1), rgb(p['c']))
    # boquita
    my = ey + eh + 1
    im.putpixel((int(cx), my), rgb(p['o'])); im.putpixel((int(cx) + 1, my), rgb(p['o']))
    # nudo y cuerda
    bottom = max(y for _, y in body) + 1
    kx = int(round(cx))
    for q, c in (((kx, bottom), 'o'), ((kx - 1, bottom + 1), 'o'), ((kx, bottom + 1), 's'), ((kx + 1, bottom + 1), 'o')):
        if q[1] < H: im.putpixel(q, rgb(p[c]))
    if string:
        for n in range(6):
            x = kx + (1 if ((n + wave) // 2) % 2 else 0)
            if bottom + 2 + n < H: im.putpixel((x, bottom + 2 + n), rgb(p['k']))
    if cap:
        for dx, dy, c in GLO_CAP[isle]:
            x, y = kx + dx, top + dy
            if 0 <= x < W and 0 <= y < H: im.putpixel((x, y), rgb(p[c]))
    bb = im.getbbox()
    out = im.crop(bb)
    out.knot = (kx - bb[0], bottom - bb[1])                  # (dónde queda el nudo: el ancla en el juego)
    return out


# (el usuario, otra vez: «ojos AÚN más grandes, y que en su idle se hinchen más y luego vuelvan a no tan hinchados,
# como que la presión dentro es elevada») → ojos de 4x5 y el QUIETO respira: 4 cuadros que se hinchan y vuelven
# (rx, ry, onda de la cuerda, ojos): normal → hinchadísimo → vuelve; los OJOS crecen con él (el usuario: «cuando se
# hinche, sus ojos también se tienen que agrandar») y respira más despacio (IDLE_DT)
IDLE = [(7, 8.5, 0, (4, 5)), (7.7, 9.2, 0, (5, 5)), (8.4, 9.9, 1, (5, 6)), (7.7, 9.2, 1, (5, 5))]
IDLE_DT = 0.22


def globo_idle(isle, pal):
    return [balloon(pal, isle, rx, ry, eye=ey, wave=w) for rx, ry, w, ey in IDLE]


def globo(isle, pal):
    idle = globo_idle(isle, pal)
    return [idle[0], idle[2],
            balloon(pal, isle, 8.5, 6, eye=(4, 2)),                         # pisado: ancho y bajo, ojos apretados
            balloon(pal, isle, 6, 7, eye=(4, 4)), balloon(pal, isle, 5, 5.5, eye=(3, 3)),
            paint(GLO_POP, pal)]


def idle_gif():
    # el quieto respirando, todas las islas en fila (pies alineados abajo), ×6, IDLE_DT s por cuadro
    K, CW, CH = 6, 24, 34
    seq = [0, 1, 2, 2, 3, 0, 0]                                     # (se queda un poco hinchadísimo y un poco normal)
    frames = []
    for f in seq:
        im = Image.new('RGBA', (CW * len(ISLES), CH), rgb('101018'))
        for c, (isle, bg, pal) in enumerate(ISLES):
            cell = Image.new('RGBA', (CW, CH), rgb(bg))
            b = globo_idle(isle, pal)[f]
            cell.paste(b, ((CW - b.width) // 2, CH - b.height - 1), b)
            im.paste(cell, (c * CW, 0))
        frames.append(im.convert('RGB').resize((im.width * K, CH * K), Image.NEAREST))
    p = os.path.join(OUT, 'globo_respira.gif')
    frames[0].save(p, save_all=True, append_images=frames[1:], duration=int(IDLE_DT * 1000), loop=0)
    print(p)


def main():
    os.makedirs(OUT, exist_ok=True)
    K, CELL_W, CELL_H = 6, 24, 34
    labels_r = ['anda', 'anda', 'bola', 'rueda', 'rueda', 'mareado', 'muerto']
    labels_g = ['flota', 'flota', 'pisado', '2.º', '3.º', 'revienta']
    cols = len(labels_r) + 1 + len(labels_g)
    sheet = Image.new('RGBA', (cols * CELL_W * K, len(ISLES) * CELL_H * K), rgb('101018'))
    for r, (isle, bg, pal) in enumerate(ISLES):
        row = rodillo(isle, pal) + [None] + globo(isle, pal)
        for c, im in enumerate(row):
            cell = Image.new('RGBA', (CELL_W, CELL_H), rgb(bg))
            if im is not None:
                cell.paste(im, ((CELL_W - im.width) // 2, CELL_H - im.height - 1), im)
            else:
                cell = Image.new('RGBA', (CELL_W, CELL_H), rgb('101018'))
            sheet.paste(cell.resize((CELL_W * K, CELL_H * K), Image.NEAREST), (c * CELL_W * K, r * CELL_H * K))
    p = os.path.join(OUT, 'vista_previa.png')
    sheet.save(p)
    print(p)
    idle_gif()


# ── En el juego ──────────────────────────────────────────────────────────────
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')
# RODILLO: celdas de 16x14, los pies abajo: walk1, walk2, ball (la bola centrada en (8, 8): el juego la gira de 90 en 90
# grados alrededor de ese punto), dizzy, dead
R_CW, R_CH = 16, 14
# GLOBO: celdas de 24x30; el NUDO de cada globo en (12, G_KY) — el juego ancla ahí —; la cuerda cuelga por debajo.
# Cuadros: grande ×4 (respira), mediano ×4, pequeño ×4, aplastado grande / mediano / pequeño, estallido
G_CW, G_CH, G_KY = 24, 30, 21
G_SIZES = [   # (respira: rx, ry, ojos ×4) y (aplastado: rx, ry, ojos)
    ([(7, 8.5, (4, 5)), (7.7, 9.2, (5, 5)), (8.4, 9.9, (5, 6)), (7.7, 9.2, (5, 5))], (8.5, 6, (4, 2))),
    ([(6, 7, (4, 4)), (6.6, 7.6, (4, 5)), (7.2, 8.1, (5, 5)), (6.6, 7.6, (4, 5))], (7.2, 5, (4, 2))),
    ([(5, 5.5, (3, 3)), (5.5, 6, (4, 3)), (6, 6.4, (4, 4)), (5.5, 6, (4, 3))], (6, 4.2, (3, 2))),
]


def rollbug_sheet(isle, pal):
    deco = ROD_DECO[isle]
    cells = [paint(ROD_WALK, pal, deco), paint(ROD_WALK2, pal, deco),
             paint(ROD_BALL, pal, [(x - 1, y + 1, c) for x, y, c in deco if x < 12]),
             paint(ROD_DIZZY, pal, [(x, 9 - y, c) for x, y, c in deco]), paint(ROD_DEAD, pal)]
    sheet = Image.new('RGBA', (R_CW * len(cells), R_CH))
    for i, im in enumerate(cells):
        if i == 2: sheet.paste(im, (i * R_CW + 2, R_CH - im.height), im)          # (bola: columnas 2-13, filas 2-13)
        else: sheet.paste(im, (i * R_CW + (R_CW - im.width) // 2, R_CH - im.height), im)
    return sheet, ['walk', 'walk', 'ball', 'dizzy', 'dead']


def balloon_sheet(isle, pal):
    cells = []
    for breath, sq in G_SIZES:
        for k, (rx, ry, ey) in enumerate(breath): cells.append(balloon(pal, isle, rx, ry, eye=ey, wave=k // 2))
    for breath, (rx, ry, ey) in G_SIZES: cells.append(balloon(pal, isle, rx, ry, eye=ey))
    pop = paint(GLO_POP, pal)
    sheet = Image.new('RGBA', (G_CW * (len(cells) + 1), G_CH))
    for i, im in enumerate(cells):
        kx, ky = im.knot
        sheet.paste(im, (i * G_CW + 12 - kx, G_KY - ky), im)
    n = len(cells)
    sheet.paste(pop, (n * G_CW + 12 - pop.width // 2, G_KY - 9 - pop.height // 2), pop)
    return sheet


def anim_json(aid, folder, cw, ch, count, anims, origin):
    base = 'assets/images/enemies/%s/pradera-Sheet.png' % folder
    frames = [{'image': base, 'x': i * cw, 'y': 0, 'w': cw, 'h': ch} for i in range(count)]
    variants = {isle: {'from': base, 'to': 'assets/images/enemies/%s/%s-Sheet.png' % (folder, isle)}
                for isle, _, _ in ISLES if isle != 'pradera'}
    return {'id': aid, 'scale': 4, 'origin': origin, 'fallback': next(iter(anims)), 'frames': frames,
            'anims': anims, 'variants': variants}


def apply():
    for isle, bg, pal in ISLES:
        for folder, im in (('rollbug', rollbug_sheet(isle, pal)[0]), ('balloon', balloon_sheet(isle, pal))):
            d = os.path.join(ROOT, 'assets', 'images', 'enemies', folder)
            os.makedirs(d, exist_ok=True)
            im.save(os.path.join(d, isle + '-Sheet.png'))
    rj = anim_json('enemies/rollbug', 'rollbug', R_CW, R_CH, 5, {
        'walk': {'fps': 6, 'frames': [1, 2], 'loop': True},
        'ball': {'fps': 1, 'frames': [3], 'loop': True},
        'dizzy': {'fps': 1, 'frames': [4], 'loop': True},
        'dead': {'fps': 1, 'frames': [5], 'loop': False}}, [0.5, 1])
    # (el globo respira a IDLE_DT por cuadro, despacio: el usuario)
    fps = round(1 / IDLE_DT, 3)
    gj = anim_json('enemies/balloon', 'balloon', G_CW, G_CH, 16, {
        'idle': {'fps': fps, 'frames': [1, 2, 3, 3, 4, 1, 1], 'loop': True},
        'idle_mid': {'fps': fps, 'frames': [5, 6, 7, 7, 8, 5, 5], 'loop': True},
        'idle_small': {'fps': fps, 'frames': [9, 10, 11, 11, 12, 9, 9], 'loop': True},
        'squash': {'fps': 1, 'frames': [13], 'loop': True},
        'squash_mid': {'fps': 1, 'frames': [14], 'loop': True},
        'squash_small': {'fps': 1, 'frames': [15], 'loop': True},
        'pop': {'fps': 1, 'frames': [16], 'loop': False}}, [0.5, G_KY / G_CH])
    for name, data in (('rollbug', rj), ('balloon', gj)):
        with open(os.path.join(ROOT, 'assets', 'anim', 'enemies', name + '.json'), 'w') as f:
            json.dump(data, f, indent=2)
    print('rollbug y balloon: 8 islas, hojas y conjuntos de animación')


if __name__ == '__main__':
    if '--apply' in sys.argv: apply()
    else: main()
