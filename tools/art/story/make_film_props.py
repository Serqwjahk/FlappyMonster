#!/usr/bin/env python3
# tools/art/story/make_film_props.py
# Lo que solo sale en las CINEMÁTICAS de la campaña Flappy y de la intro (assets/images/story/film/):
#   evil-Sheet.png     el MONSTRUO MALVADO a pie, 5 cuadros 9x16: quieto · brazos arriba (intenta aletear) · triste (cabeza
#                      baja) · agachado · tirado (la cara en blanco: los ojos, aparte — EvilMonster.drawEyes —). Montado con
#                      las piezas de los suyos (bosses/netcopter/pilot*-Sheet.png): si aquellos cambian, se regenera.
#                      Andar = los cuadros 1 y 2 de pilot-Sheet. NO tiene alas (ni aletea: es de lo que va la historia)
#   hammer-Sheet.png   el martillo, 2 cuadros 13x13: en alto · golpeando
#   junk.png           el MONTÓN DE CHATARRA que se encuentra, 44x20 (tablas, una pala de hélice, un tubo, un cubo)
#   rubble-Sheet.png   los ESCOMBROS de la cantera, 2 trozos de 32x10 (tapan los bajos de los restos del Armatoste)
#   eyes-Sheet.png     dos OJOS que se encienden a oscuras, 3 cuadros 11x5: una rendija · abiertos · entrecerrados
#   ~/.venvs/fm-music/bin/python tools/art/story/make_film_props.py
import os, random
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'assets', 'images')
OUT = os.path.join(ROOT, 'story', 'film')
K, W = (0, 0, 0, 255), (255, 255, 255, 255)
STEEL = [(24, 26, 36, 255), (78, 86, 104, 255), (138, 148, 168, 255), (206, 214, 226, 255)]
WOOD = [(40, 24, 18, 255), (104, 62, 32, 255), (150, 94, 48, 255), (190, 130, 72, 255)]
RED = [(74, 20, 24, 255), (150, 40, 44, 255), (206, 60, 54, 255), (240, 122, 88, 255)]
ROCK = [(48, 34, 46, 255), (74, 54, 68, 255), (116, 84, 88, 255), (196, 160, 124, 255)]


def new(w, h): return Image.new('RGBA', (w, h), (0, 0, 0, 0))
def src(n): return Image.open(os.path.join(ROOT, 'bosses', 'netcopter', n)).convert('RGBA')


def rect(im, x0, y0, x1, y1, c):
    for y in range(max(0, y0), min(im.height, y1 + 1)):
        for x in range(max(0, x0), min(im.width, x1 + 1)): im.putpixel((x, y), c)


def box(im, x0, y0, x1, y1, pal):
    """una plancha con su contorno, luz arriba y sombra abajo"""
    rect(im, x0, y0, x1, y1, pal[0]); rect(im, x0 + 1, y0 + 1, x1 - 1, y1 - 1, pal[2])
    rect(im, x0 + 1, y0 + 1, x1 - 1, y0 + 1, pal[3]); rect(im, x0 + 1, y1 - 1, x1 - 1, y1 - 1, pal[1])


def save(im, name, n):
    os.makedirs(OUT, exist_ok=True)
    im.save(os.path.join(OUT, name)); print('  story/film/%s %dx%d (%d)' % (name, im.width, im.height, n))


def evil():
    L = src('pilot_laugh-Sheet.png')
    f = lambda i: L.crop((i * 9, 0, i * 9 + 9, 16))                    # brazos abajo · arriba · cabeza arriba · cabeza abajo
    im = new(45, 16)

    def put(i, body, head, dy=0, eyes=None, y0=0):
        c = new(9, 16)
        c.alpha_composite(f(body)); c.alpha_composite(f(head), (0, dy) if dy >= 0 else (0, 0))
        for (x, y) in eyes or (): c.putpixel((x, y), K)
        im.alpha_composite(c, (i * 9, y0))
    put(0, 0, 2, 0, ((3, 5), (5, 5)))
    put(1, 1, 2, 0, ((3, 5), (5, 5)))
    put(2, 0, 3, 1, ((3, 6), (5, 6)))                                   # mira al suelo, antenas caídas
    # agachado: la cabeza baja y los pies pegados a ella (como el monstrito5)
    c = new(9, 16); h = f(3); c.alpha_composite(h, (0, 6))
    c.putpixel((3, 11), K); c.putpixel((5, 11), K)
    rect(c, 2, 14, 6, 14, K); rect(c, 1, 15, 3, 15, K); rect(c, 5, 15, 7, 15, K)
    im.alpha_composite(c, (27, 0))
    put(4, 1, 3, 1)                                                     # tirado: sin ojos
    save(im, 'evil-Sheet.png', 5)


def hammer():
    im = new(26, 13)
    rect(im, 3, 4, 5, 12, WOOD[0]); rect(im, 4, 5, 4, 11, WOOD[3]); box(im, 0, 0, 9, 4, STEEL)
    rect(im, 13, 7, 21, 9, WOOD[0]); rect(im, 14, 8, 20, 8, WOOD[3]); box(im, 21, 3, 25, 12, STEEL)
    save(im, 'hammer-Sheet.png', 2)


def junk():
    im = new(44, 20)
    rect(im, 27, 1, 30, 19, STEEL[0]); rect(im, 28, 2, 28, 18, STEEL[3]); rect(im, 29, 2, 29, 18, STEEL[1])     # la pala de hélice, de pie
    box(im, 4, 9, 21, 14, WOOD); box(im, 9, 4, 24, 9, WOOD)                                                       # tablas
    box(im, 1, 14, 26, 19, WOOD)
    box(im, 22, 12, 36, 19, STEEL); rect(im, 33, 13, 35, 18, STEEL[0])                                            # el tubo (será el cañón)
    box(im, 35, 9, 43, 19, RED); rect(im, 34, 9, 43, 10, RED[0]); rect(im, 36, 13, 42, 13, RED[3])                # un cubo rojo
    for (x, y) in ((6, 11), (19, 11), (11, 6), (22, 6), (3, 16), (15, 16)): im.putpixel((x, y), WOOD[0])
    save(im, 'junk.png', 1)


def rubble():
    im, r = new(64, 10), random.Random(7)
    for k in range(2):
        for x in range(32):
            h = 3 + min(x, 31 - x) // 3 + r.choice((0, 0, 1))
            h = min(9, h)
            for y in range(10 - h, 10):
                im.putpixel((k * 32 + x, y), ROCK[3] if y == 10 - h else ROCK[2] if y < 12 - h else ROCK[1])
        for (x, y, w) in ((6, 6, 5), (16, 4, 6), (23, 7, 4), (11, 8, 5)):                                          # piedras sueltas
            x = 31 - x - w if k else x
            rect(im, k * 32 + x, y, k * 32 + x + w, y + 2, ROCK[0]); rect(im, k * 32 + x + 1, y, k * 32 + x + w - 1, y, ROCK[2])
    save(im, 'rubble-Sheet.png', 2)


def eyes():
    R, Y, HOT = (150, 24, 20, 255), (255, 190, 60, 255), (255, 246, 196, 255)
    im = new(33, 5)
    for x in (0, 7): rect(im, x, 2, x + 3, 2, R)
    for x in (11, 18): rect(im, x, 0, x + 3, 4, R); rect(im, x, 1, x + 3, 3, Y); rect(im, x + 1, 1, x + 2, 3, HOT)
    for (x, s) in ((22, 1), (29, -1)):                                                                             # entrecerrados: malos
        for i in range(4):
            y0 = i // 2 + 1 if s > 0 else (3 - i) // 2 + 1
            rect(im, x + i, y0, x + i, 3, Y); im.putpixel((x + i, y0 - 1), R)
    save(im, 'eyes-Sheet.png', 3)


if __name__ == '__main__':
    evil(); hammer(); junk(); rubble(); eyes()
