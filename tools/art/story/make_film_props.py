#!/usr/bin/env python3
# tools/art/story/make_film_props.py
# Lo que solo sale en las CINEMÁTICAS de la campaña Flappy y de la intro (assets/images/story/film/):
#   evil-Sheet.png     el MONSTRUO MALVADO a pie, cuadros de 13x16 (POSES, en orden): los CUERPOS son los del monstruo (monstrito1-5 y
#                      sus poses de acción, player/actions/) en negro puro, y la CABEZA, la suya, abovedada (make_netcopter.evil_head).
#                      Enfadado = pilot_angry; la risa = pilot_laugh-Sheet. NO tiene alas (ni aletea: es de lo que va la historia)
#   wreck-Sheet.png    los RESTOS del Armatoste, 5 trozos de 40x36 (cortados de su casco destrozado, el esqueleto de la segunda mitad: la mandíbula rota, la popa, el
#                      motor apagado, la hélice partida con su mástil, planchas y la sierra), apoyados abajo
#   ship_build-Sheet.png  LA NAVE pequeña hecha con esos trozos, 3 cuadros de 26x21 (la silueta de miniboss1/ship.png): el fondo ·
#                      con los costados · con la cúpula. El fragmento la convierte en la de verdad
#   hammer-Sheet.png   el martillo, 2 cuadros 13x13: en alto · golpeando
#   junk.png           el MONTÓN DE CHATARRA que se encuentra, 44x20 (tablas, una pala de hélice, un tubo, un cubo)
#   rubble-Sheet.png   los ESCOMBROS de la cantera, 2 trozos de 32x10 (tapan los bajos de los restos del Armatoste)
#   eyes-Sheet.png     SUS OJOS encendidos a oscuras, 2 cuadros de 6x2 a media densidad (×3): rendija · abiertos
#   ~/.venvs/fm-music/bin/python tools/art/story/make_film_props.py
import os, random, sys
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'assets', 'images')
OUT = os.path.join(ROOT, 'story', 'film')
K, W = (0, 0, 0, 255), (255, 255, 255, 255)
STEEL = [(24, 26, 36, 255), (78, 86, 104, 255), (138, 148, 168, 255), (206, 214, 226, 255)]
WOOD = [(40, 24, 18, 255), (104, 62, 32, 255), (150, 94, 48, 255), (190, 130, 72, 255)]
RED = [(74, 20, 24, 255), (150, 40, 44, 255), (206, 60, 54, 255), (240, 122, 88, 255)]
ROCK = [(40, 34, 40, 255), (74, 74, 86, 255), (118, 80, 46, 255), (180, 129, 96, 255)]           # los de la cantera (make_quarry.py)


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


sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'bosses'))
import make_netcopter as NC                                              # (su cabeza y sus colores)

BODY_OF = lambda n: Image.open(os.path.join(ROOT, 'player', n + '.png')).convert('RGBA')
# (nombre, cuerpo del monstruo, antenas, ojos: nil = la cara en blanco (los pone el juego), cuánto baja la cabeza)
POSES = [('idle', 'monstrito3', 'curl', 0, 0), ('glide', 'monstrito1', 'up', 0, 0), ('jump', 'monstrito2', 'curl', 0, 0),
         ('dead', 'monstrito4', 'droop', None, 0), ('crouch', 'monstrito5', 'curl', 0, 0), ('sad', 'monstrito3', 'droop', 0, 1),
         ('land1', 'actions/land_hard1', 'droop', 0, 0), ('land2', 'actions/land_hard2', 'curl', 0, 0),
         ('push1', 'actions/push1', 'curl', 0, 0), ('push2', 'actions/push2', 'curl', 0, 0), ('throw', 'actions/throw', 'up', 0, 0),
         ('cheer1', 'actions/victory1', 'curl', 0, 0), ('cheer2', 'actions/victory2', 'up', 0, 0), ('cheer3', 'actions/victory3', 'up', 0, 0),
         ('look_up', 'actions/look_up', 'up', -1, 0), ('walk1', 'walk1', 'curl', 0, 0), ('walk2', 'walk2', 'curl', 0, 0)]


def body_of(name):
    """el cuerpo (sin cabeza ni antenas) en negro, con la sombra del torso; y dónde iba su cabeza: x del centro, fila de la barbilla"""
    walk = {'walk1': 0, 'walk2': 1}.get(name)
    im = BODY_OF('monstrito3' if walk is not None else name)
    face = [(x, y) for y in range(16) for x in range(im.width) if im.getpixel((x, y))[3] and sum(im.getpixel((x, y))[:3]) > 450]
    x0, x1 = min(p[0] for p in face), max(p[0] for p in face)
    top, chin = min(p[1] for p in face), max(p[1] for p in face) + 1
    out = new(13, 16); dx = (13 - im.width) // 2
    for y in range(16):
        for x in range(im.width):
            p = im.getpixel((x, y))
            if not p[3]: continue
            if y <= chin and (x0 - 1 <= x <= x1 + 1 or y < top): continue           # la cabeza y las antenas (los brazos en alto, no)
            if walk is not None and y >= 13: continue
            out.putpixel((x + dx, y), NC.SHADE if sum(p[:3]) > 110 else K)
    if walk is not None:
        legs = new(9, 16); NC.draw_rows(legs, 13, NC.LEGS[walk]); out.alpha_composite(legs, (2, 0))
    return out, (x0 + x1) // 2 + dx, chin


def evil():
    im = new(13 * len(POSES), 16)
    for i, (_, body, ant, eyes, down) in enumerate(POSES):
        c, cx, chin = body_of(body)
        h = NC.evil_head(ant)
        if eyes is not None:
            for x in (3, 5): h.putpixel((x, 5 + eyes), K)
        full = new(13, 24); full.alpha_composite(c, (0, 8)); full.alpha_composite(h, (cx - 4, chin - 7 + down + 8))
        im.alpha_composite(full.crop((0, 8, 13, 24)), (i * 13, 0))
    save(im, 'evil-Sheet.png', len(POSES))


# ── Los restos del Armatoste y la nave ────────────────────────────────────────────────────────────────
def outline(im, c=(24, 18, 24, 255)):
    """un borde oscuro por donde se rompió"""
    out = im.copy()
    for y in range(im.height):
        for x in range(im.width):
            if im.getpixel((x, y))[3]: continue
            if any(0 <= x + a < im.width and 0 <= y + b < im.height and im.getpixel((x + a, y + b))[3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), c)
    return out


def chunk(src, box_, seed, jag=(1, 1, 1, 1), turn=0):
    """un trozo del casco con los cantos a mordiscos (izquierda, arriba, derecha, abajo)"""
    p, r = src.crop(box_), random.Random(seed)
    w, h = p.size
    L = [r.choice((0, 1, 2, 3)) for _ in range(h)]; R = [r.choice((0, 1, 2, 3)) for _ in range(h)]
    U = [r.choice((0, 1, 2, 3)) for _ in range(w)]; D = [r.choice((0, 1, 2, 3)) for _ in range(w)]
    for y in range(h):
        for x in range(w):
            if (jag[0] and x < L[y // 2 * 2]) or (jag[2] and x >= w - R[y // 2 * 2]) or (jag[1] and y < U[x // 2 * 2]) or (jag[3] and y >= h - D[x // 2 * 2]):
                p.putpixel((x, y), (0, 0, 0, 0))
    return p.rotate(turn, Image.NEAREST, expand=True) if turn else p


def wreck():
    A = os.path.join(ROOT, 'bosses', 'armatoste')
    o = lambda n: Image.open(os.path.join(A, n)).convert('RGBA')
    hull, parts, rotor, eng = o('hull-Sheet.png').crop((14 * 64, 0, 15 * 64, 60)), o('parts.png'), o('rotor-Sheet.png').crop((0, 0, 64, 56)), o('engine-Sheet.png').crop((30, 0, 45, 15))
    W, H, im = 40, 36, new(40 * 5, 36)

    def put(i, *layers):
        f = new(W, H)
        for (p, x, base) in layers: f.alpha_composite(p, (x, H - base - p.height)) if x >= 0 and H - base - p.height >= 0 else None
        im.alpha_composite(outline(f), (i * W, 0))
    put(0, (chunk(hull, (2, 19, 32, 54), 3, (0, 0, 1, 0)), 5, 0))                                       # la proa: la mandíbula abierta y los faros apagados
    put(1, (chunk(hull, (38, 17, 63, 47), 5, (1, 0, 0, 1)), 8, 0))                                      # la popa
    e = new(23, 21); e.alpha_composite(chunk(hull, (36, 24, 59, 45), 9), (0, 0)); e.alpha_composite(eng, (4, 3))
    put(2, (e, 8, 0))                                                                                    # el motor, apagado, en su trozo de casco
    mast = chunk(hull, (22, 5, 44, 25), 4, (0, 0, 0, 1)); blade = rotor.crop((0, 0, 34, 16)); blade = blade.crop(blade.getbbox())
    put(3, (mast, 14, 0), (blade.rotate(28, Image.NEAREST, expand=True), 0, 2))                         # el mástil y media hélice
    pt = [parts.crop((k * 16, 0, k * 16 + 16, 16)) for k in range(4)]; pt = [q.crop(q.getbbox()) for q in pt]
    put(4, (pt[0], 2, 0), (pt[3], 14, 0), (pt[2], 22, pt[3].height - 1), (pt[1], 6, pt[0].height))      # planchas, la sierra y un palo
    save(im, 'wreck-Sheet.png', 5)


def ship_build():
    ship = Image.open(os.path.join(ROOT, 'bosses', 'miniboss1', 'ship.png')).convert('RGBA')
    GREEN = [(24, 44, 30, 255), (52, 96, 60, 255), (86, 142, 82, 255), (128, 178, 108, 255)]
    im = new(26 * 3, 21)

    def part(x, y):                                                      # 0 = el fondo, 1 = los costados, 2 = la cúpula
        return 2 if y < 11 else 0 if 7 <= x <= 18 else 1
    for f in range(3):
        c = new(26, 21)
        for y in range(21):
            for x in range(26):
                p = ship.getpixel((x, y))
                if not p[3] or part(x, y) > f: continue
                lum = sum(p[:3]) / 3
                if lum < 12: q = K
                elif part(x, y) == 2:                                    # la cúpula: el cristal de la cabina, remendado con una tabla
                    q = (150, 176, 178, 255) if (x + y) % 9 in (0, 1) else (104, 134, 142, 255)
                    if x - y in (6, 7, 8): q = WOOD[2] if x - y == 7 else WOOD[1]
                elif part(x, y) == 0: q = RED[3] if y < 13 else RED[1] if y > 17 else RED[2]
                elif x < 13: q = GREEN[3] if y < 14 else GREEN[1] if y > 17 else GREEN[2]      # un costado, de la bocina
                else: q = STEEL[3] if y < 14 else STEEL[1] if y > 17 else STEEL[2]             # el otro, de una plancha
                c.putpixel((x, y), q)
        for (x, y) in ((10, 14), (15, 17), (3, 15), (22, 16), (5, 18), (20, 18)):               # remaches
            if c.getpixel((x, y))[3]: c.putpixel((x, y), K)
        im.alpha_composite(c if f == 2 else c, (f * 26, 0))
    save(im, 'ship_build-Sheet.png', 3)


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
    """SUS ojos a oscuras: los dos puntos de su cara, encendidos, del mismo tamaño y a la misma distancia (el usuario, 2026-12-23: «los
    ojos brillantes se ven mucho más grandes que los del monstruito malvado»). Cuadros: rendija (a media densidad) · abiertos"""
    im = new(12, 2)
    for x in (0, 4):
        rect(im, x, 1, x + 1, 1, (230, 120, 40, 255)); rect(im, 6 + x, 0, 6 + x + 1, 1, (255, 226, 120, 255))
    save(im, 'eyes-Sheet.png', 2)


if __name__ == '__main__':
    evil(); wreck(); ship_build(); hammer(); junk(); rubble(); eyes()
