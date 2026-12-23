#!/usr/bin/env python3
# tools/art/ui/make_flappy_shop.py
# El INTERIOR DE LA TIENDA de la campaña Flappy (src/states/flappy/FlappyShopState.lua; docs/gameplay/flappy-campaign.md
# § Shop), el mismo en todas las zonas: solo cambia lo que se ve por la VENTANA (un agujero del cuarto: el juego dibuja
# detrás el fondo del mapa de la zona). En assets/images/flappy/shop/:
#   room.png            288x120 (×6)  la pared de tablas, la viga, la ventana redonda, el estante y los trastos de los lados
#                                     (los 160 px del medio se ven siempre — 960 de ancho —; el resto, en pantallas anchas)
#   counter.png         288x44 (×6)   el mostrador: el tablero y el frente
#   merchant-Sheet.png  30x30 ×6 (×6)   el mercader del mapa, de cerca: quieto · parpadea · habla · enseña · contento · apenado
#   sack.png            13x14 (×6)    su saco de monedas
#   bubble.png          24x24 (×4)    el bocadillo (se estira por piezas de 8) · bubble_tail.png 26x15, la punta que va a su boca
#   stand.png           24x6 (×6)     el cojín donde se posa cada artículo · halo.png 30x26 (×6) la luz de detrás del artículo
# MENOS DETALLE desde 2026-12-22 (el usuario: «muy bueno, pero quizá demasiado: distrae la mirada»): tablas el doble de altas,
# sin vetas ni clavos, juntas suaves, sin estante detrás de los artículos y los trastos, pocos, grandes y casi en silueta. Lo que
# manda: él, su bocadillo y lo que vende
#   tag.png             24x24 (×4)    la etiqueta de precio, igual
#   ~/.venvs/fm-music/bin/python tools/art/ui/make_flappy_shop.py            → vista previa en FlappyMonster_pruebas/tienda/
#   … --apply  escribe lo que no exista · --force  lo reescribe
import os, sys, random
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_flappy_map as M

hx, new, px, rows, sheet = M.hx, M.new, M.px, M.rows, M.sheet
OUT = os.path.join(M.REPO, 'assets/images/flappy/shop')
PREV = os.path.expanduser('~/FlappyMonster_pruebas/tienda')
W, H = 288, 120
WIN = (84, 33, 14)                                    # la ventana: centro y radio del hueco
WALL = [hx(c) for c in ('3a2628', '442c2d', '4a3031', '503535')]      # junta, sombra, tabla, luz
BEAM = [hx(c) for c in ('2a1a1a', '3a241f', '4a2f27', '5c3e31')]
TOP = [hx(c) for c in ('3a2010', '8a5a30', 'b07c46', 'd4a566')]       # el tablero
FRONT = [hx(c) for c in ('4a2d1a', '5e3b23', '6b4429', '774d30')]
GOLD, BURLAP, IRON = M.GOLD, M.BURLAP, M.IRON
JARS = [(hx('41403f'), hx('4b4c49')), (hx('553333'), hx('613c3a')), (hx('443a48'), hx('4f4554')), (hx('57442f'), hx('645038'))]


def rect(im, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1): px(im, x, y, c)


def planks(im, y0, y1, h, pal, rnd):
    """tablas horizontales: luz arriba, sombra abajo y juntas; nada más"""
    k = 0
    for y in range(y0, y1 + 1, h):
        b = min(y + h - 1, y1)
        rect(im, 0, y, W - 1, b, pal[2]); rect(im, 0, y, W - 1, y, pal[3]); rect(im, 0, b, W - 1, b, pal[0])
        if b - 1 > y: rect(im, 0, b - 1, W - 1, b - 1, pal[1])
        x = 20 + (k * 47) % 60
        while x < W:
            rect(im, x, y, x, b, pal[0])
            x += 88 + rnd.randrange(24)
        k += 1


def jar(im, x, y, w, h, pal):
    """un tarro o un libro del estante, apagado (que no compita con lo que se vende); y = su base"""
    dark = hx('332223')
    rect(im, x, y - h, x + w - 1, y - 1, dark); rect(im, x + 1, y - h + 1, x + w - 2, y - 2, pal[0]); rect(im, x + 1, y - h + 1, x + 1, y - 2, pal[1])


def shelf(im, x0, x1, y, rnd):
    x = x0 + 3
    while x < x1 - 8:
        w, h = rnd.choice(((8, 9), (7, 7), (10, 8)))
        jar(im, x, y, w, h, rnd.choice(JARS))
        x += w + rnd.choice((4, 7, 10))
    rect(im, x0, y, x1, y + 2, BEAM[0]); rect(im, x0 + 1, y, x1 - 1, y, BEAM[3]); rect(im, x0 + 1, y + 1, x1 - 1, y + 1, BEAM[2])
    for bx in range(x0 + 6, x1 - 4, 40):
        rect(im, bx, y + 3, bx + 2, y + 5, BEAM[0]); rect(im, bx, y + 3, bx + 1, y + 4, BEAM[2])


def barrel(im, x, y):
    """un barril de 24x34; y = su base"""
    for j in range(34):
        e = 2 if j in (0, 1, 32, 33) else (1 if j in (2, 3, 4, 29, 30, 31) else 0)
        rect(im, x + e, y - 34 + j, x + 23 - e, y - 34 + j, FRONT[0])
        c = IRON if j in (6, 7, 26, 27) else None
        rect(im, x + e + 1, y - 34 + j, x + 22 - e, y - 34 + j, c[1] if c else FRONT[2])
        rect(im, x + e + 2, y - 34 + j, x + e + 5, y - 34 + j, c[2] if c else FRONT[3])
        rect(im, x + 18 - e, y - 34 + j, x + 22 - e, y - 34 + j, c[0] if c else FRONT[1])
        if not c:
            for s in (8, 14): px(im, x + s, y - 34 + j, FRONT[1])
    rect(im, x + 3, y - 34, x + 20, y - 34, FRONT[0]); rect(im, x + 3, y - 1, x + 20, y - 1, FRONT[0])


def lantern(im, x, y0):
    rect(im, x, 5, x, y0, BEAM[0])
    glow = hx('ffdf8a')
    rs = ['..o..', '.ooo.', 'ooooo', 'olgdo', 'oggdo', 'oggdo', 'ooooo', '.ooo.']
    rows(im, x - 2, y0, rs, {'o': IRON[0], 'l': hx('fff6cc'), 'g': glow, 'd': hx('f0a83c')})


def lit(im, x, y, r, k):
    """la luz del farol sobre la pared, en dos escalones"""
    for yy in range(max(6, y - r), min(H, y + r)):
        for xx in range(max(0, x - r), min(W, x + r)):
            d = (xx - x) ** 2 + (yy - y) ** 2
            if d < r * r:
                rr, g, b, a = im.getpixel((xx, yy))
                if a: im.putpixel((xx, yy), (min(255, rr + k), min(255, g + int(k * .7)), min(255, b + int(k * .25)), a))


def room():
    rnd = random.Random(7)
    im = new(W, H)
    planks(im, 0, H - 1, 24, WALL, rnd)
    for bx in (60, 226):                                  # los postes
        rect(im, bx, 0, bx + 5, H - 1, BEAM[2]); rect(im, bx, 0, bx, H - 1, BEAM[3]); rect(im, bx + 4, 0, bx + 5, H - 1, BEAM[1])
        rect(im, bx - 1, 0, bx - 1, H - 1, BEAM[0]); rect(im, bx + 6, 0, bx + 6, H - 1, BEAM[0])
    for x, y, r, k in ((214, 24, 34, 9), (46, 26, 30, 9)): lit(im, x, y, r, k)
    shelf(im, 236, 284, 56, rnd)
    shelf(im, 6, 54, 56, rnd)
    # la viga del techo
    rect(im, 0, 0, W - 1, 6, BEAM[2]); rect(im, 0, 0, W - 1, 0, BEAM[3]); rect(im, 0, 5, W - 1, 5, BEAM[1]); rect(im, 0, 6, W - 1, 6, BEAM[0])
    lantern(im, 214, 16); lantern(im, 46, 18)
    # la ventana redonda: marco de ramitas del nido y cruz; el hueco, transparente
    cx, cy, r = WIN
    for y in range(cy - r - 4, cy + r + 5):
        for x in range(cx - r - 4, cx + r + 5):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            if d <= r + 0.3: im.putpixel((x, y), (0, 0, 0, 0))
            elif d <= r + 3.4:
                t = M.TW
                c = t[3] if (d > r + 2.6 or d <= r + 0.9) else (t[0] if (x + y * 2) % 5 < 2 and y < cy else (t[1] if (x - y) % 4 else t[2]))
                px(im, x, y, c)
    for k in range(-r, r + 1):
        px(im, cx, cy + k, M.TW[2]); px(im, cx + 1, cy + k, M.TW[3]); px(im, cx + k, cy, M.TW[2]); px(im, cx + k, cy + 1, M.TW[3])
    barrel(im, 14, 104); barrel(im, 246, 106)
    return im


def counter():
    rnd = random.Random(3)
    im = new(W, 44)
    planks(im, 9, 43, 18, FRONT, rnd)
    rect(im, 0, 0, W - 1, 7, TOP[2]); rect(im, 0, 0, W - 1, 0, TOP[3]); rect(im, 0, 5, W - 1, 6, TOP[1]); rect(im, 0, 7, W - 1, 8, TOP[0])
    for _ in range(9):
        x, y = rnd.randrange(W), 2 + rnd.randrange(2)
        rect(im, x, y, x + 8 + rnd.randrange(12), y, TOP[3])
    return im


# el mercader del mapa (M.MERCHANT, 9x12) de cerca: el doble de grande, con la cara a la densidad del cuarto; mismos colores
A = {'a': M.MB, 'F': M.MF, 's': M.MS, 'e': M.ME, 'h': M.HAT[0], 'H': M.HAT[1], 'P': M.APRON[0], 'p': M.APRON[1], 'r': hx('f08a96')}
HEAD = ['..hhhhh..', '.HHHHHHH.', '.aFFFFsa.', '.aFFFFsa.', '.aFFsssa.', '..aaaaa..']
ANT = {'up': ['..a...a..', '...a.a...'], 'tilt': ['.a.....a.', '..aa.aa..'], 'down': ['.........', '.aaa.aaa.']}
ARMS = {'down': ((4, 9), (3, 10), (2, 11), (10, 9), (11, 10), (12, 11)), 'show': ((4, 9), (3, 10), (2, 11), (10, 9), (11, 9), (12, 8), (13, 8), (14, 7)),
        'up': ((4, 9), (3, 8), (2, 7), (1, 6), (10, 9), (11, 8), (12, 7), (13, 6)), 'in': ((4, 9), (3, 10), (4, 11), (10, 9), (11, 10), (10, 11))}
# la cara, a la densidad del cuarto (×6): x, y desde la esquina de los ojos (los ojos de siempre: 2x2 en 0 y en 4)
EYES = {'open': ['ee..ee', 'ee..ee'], 'blink': ['......', 'ee..ee'], 'joy': ['.e...e.', 'e.e.e.e'], 'sad': ['.e..e.', 'ee..ee', 'ee..ee']}


def merchant(eyes, ant, arms, mouth=None):
    im = new(15, 15)
    rows(im, 3, 1, ANT[ant], A)
    rows(im, 3, 3, HEAD, A)
    rows(im, 3, 9, ['..PPPPP..', '..PPpPP..', '..PPpPP..', '..PPpPP..', '..PPpPP..', '..aaaaa..'], A)
    for x, y in ARMS[arms]: px(im, x, y, M.MB)
    im = im.resize((30, 30), Image.NEAREST)
    ex, ey = 12, 12
    rows(im, ex, ey - (1 if eyes == 'sad' else 0), EYES[eyes], A)
    if mouth == 'talk': rect(im, ex + 2, ey + 3, ex + 3, ey + 4, M.ME)
    elif mouth == 'smile': rect(im, ex + 2, ey + 3, ex + 4, ey + 3, M.ME); rect(im, ex + 2, ey + 4, ex + 4, ey + 4, A['r'])
    elif mouth == 'frown': rect(im, ex + 2, ey + 3, ex + 3, ey + 3, M.ME); px(im, ex + 1, ey + 4, M.ME); px(im, ex + 4, ey + 4, M.ME)
    return im


def merchants():
    return [merchant('open', 'up', 'down'), merchant('blink', 'up', 'down'), merchant('open', 'tilt', 'down', 'talk'),
            merchant('open', 'up', 'show'), merchant('joy', 'up', 'up', 'smile'), merchant('sad', 'down', 'in', 'frown')]


def sack():
    im = new(13, 14)
    b = {'o': BURLAP[0], 'm': BURLAP[1], 'l': BURLAP[2], 'r': M.ROPE, 'g': GOLD[1], 'G': GOLD[0], 'd': GOLD[2]}
    rows(im, 0, 0, ['....oooo.....', '...ollmmo....', '....olmo.....', '....rrrr.....', '...ollmmo....', '..ollllmmo...', '.olllggmmmo..',
                    'ollllgGdmmmo.', 'olllggGdmmmo.', 'ollllgGdmmmo.', 'ollllggdmmmo.', '.olllllmmmo.g', '.ollllmmmmogG', '..ooooooooogg'], b)
    return im


def ninepatch(edge, fill, light, shade):
    """24x24 en piezas de 8: esquinas mordidas, contorno de 1 px, luz arriba y sombra abajo"""
    im = new(24, 24)
    rect(im, 0, 0, 23, 23, edge); rect(im, 1, 1, 22, 22, fill); rect(im, 1, 1, 22, 1, light); rect(im, 1, 22, 22, 22, shade)
    for x, y in ((0, 0), (23, 0), (0, 23), (23, 23)): im.putpixel((x, y), (0, 0, 0, 0))
    for x, y in ((1, 1), (22, 1), (1, 22), (22, 22)): px(im, x, y, edge)
    return im


PAPER = (hx('3a2418'), hx('f8ecd0'), hx('fffaea'), hx('d8c49c'))


def bubble(): return ninepatch(*PAPER)


def tail():
    """la punta del bocadillo: de su esquina de abajo a la izquierda, larga, a la boca del mercader (la fila 0 tapa el borde
    de abajo del bocadillo; la punta, abajo a la izquierda)"""
    w, h = 26, 15
    im = new(w, h)
    for y in range(h):
        k = y / (h - 1)
        x0, x1 = round((1 - k) ** 1.5 * 14), round(1 + (1 - k) ** 1.05 * 23)
        rect(im, x0, y, x1, y, PAPER[1])
        px(im, x0, y, PAPER[0]); px(im, x1, y, PAPER[0])
        nx0, nx1 = round((1 - min(1, k + 1 / (h - 1))) ** 1.5 * 14), round(1 + (1 - min(1, k + 1 / (h - 1))) ** 1.05 * 23)
        for x in range(nx0, x0): px(im, x, y, PAPER[0])          # (el contorno, sin huecos)
        for x in range(nx1 + 1, x1): px(im, x, y, PAPER[0])
    px(im, 0, h - 1, PAPER[0]); px(im, 1, h - 1, PAPER[0])
    return im


def stand():
    """un cojín ciruela con ribete dorado"""
    d, m, l = hx('2c1c34'), hx('4c3258'), hx('684878')
    im = new(24, 6)
    rows(im, 0, 0, ['..oooooooooooooooooooo..', '.ollllllllllllllllllllo.', 'ommmmmmmmmmmmmmmmmmmmmmo', 'ogGgGgGgGgGgGgGgGgGgGggo', '.ommmmmmmmmmmmmmmmmmmmo.', '..oooooooooooooooooooo..'],
         {'o': d, 'm': m, 'l': l, 'g': GOLD[2], 'G': GOLD[1]})
    return im


def halo():
    """la luz detrás del artículo, en dos escalones: separa del fondo los contornos oscuros de los iconos"""
    im = new(30, 26)
    for r, c in ((14.5, 'ffcf7a4a'), (10.5, 'ffe0a05a')):
        col = tuple(int(c[i:i + 2], 16) for i in (0, 2, 4, 6))
        for y in range(26):
            for x in range(30):
                if (x - 14.5) ** 2 + ((y - 13) * 1.12) ** 2 <= r * r: im.putpixel((x, y), col)
    return im


def tag(): return ninepatch(hx('2a1810'), hx('4a2e20'), hx('6e4830'), hx('38221a'))


def build():
    return {'room': room(), 'counter': counter(), 'merchant-Sheet': sheet(merchants()), 'sack': sack(), 'bubble': bubble(),
            'bubble_tail': tail(), 'tag': tag(), 'stand': stand(), 'halo': halo()}


def main():
    f = build()
    os.makedirs(PREV, exist_ok=True)
    pv = Image.new('RGBA', (1728, 720), hx('78b0e0'))
    up = lambda im, k: im.resize((im.width * k, im.height * k), Image.NEAREST)
    pv.alpha_composite(up(f['room'], 6), (0, 0))
    ms = up(f['merchant-Sheet'], 6)
    pv.alpha_composite(ms.crop((0, 0, 180, 180)), (WIN[0] * 6 - 90, 282))
    pv.alpha_composite(up(f['counter'], 6), (0, 456))
    pv.alpha_composite(up(f['sack'], 6), (63 * 6, 390))
    pv.alpha_composite(ms, (560, 530))
    pv.convert('RGB').save(os.path.join(PREV, 'arte.png'))
    print('vista previa:', os.path.join(PREV, 'arte.png'))
    if '--apply' in M._argv:
        os.makedirs(OUT, exist_ok=True)
        for n, im in f.items():
            p = os.path.join(OUT, n + '.png')
            if os.path.exists(p) and '--force' not in M._argv: print('  ya existe: no se toca (--force)', n); continue
            im.save(p); print('  %-20s %dx%d' % (n, im.width, im.height))


if __name__ == '__main__':
    main()
