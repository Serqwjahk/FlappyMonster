#!/usr/bin/env python3
# tools/art/bosses/make_armatoste_machine.py — LA MÁQUINA del Armatoste, rehecha (docs/design/flappy-final-boss-rework.md § Its new look; el arte lo
# aprobó el usuario el 2026-12-30). Lo del duelo, el rotor, el motor y los trozos que caen siguen en make_armatoste.py.
#   ~/.venvs/fm-music/bin/python tools/art/bosses/make_armatoste_machine.py   → ~/FlappyMonster_pruebas/armatoste/nuevo/ (vista_previa.png, movimiento.gif)
#   … --apply                                                                  → assets/images/bosses/armatoste/ y assets/images/world/flappy/ (sheets(), al final)
# Cada arma es una pieza suelta, con cuatro estados (entera, al rojo, rajada, volada). Los miembros (el brazo de la sierra, la lengua-boquilla, el
# cuello del foco) son una fila de eslabones sobre una curva: el juego los movería igual, sin girar píxeles.
# Arte a ×6, mirando a la IZQUIERDA. Coordenadas del casco: las del cuadro 64x56 de hoy (motor (46, 33), piloto (35, 8)).
import math, os, sys
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
_argv, sys.argv = sys.argv, sys.argv[:1]
import make_armatoste as A
sys.argv = _argv
N, hx, new, rect, px, ellipse, plate = A.N, A.hx, A.new, A.rect, A.px, A.ellipse, A.plate
RED, STEEL, WOOD, GREEN, SAND, CREAM, FIRE, COLD = A.RED, A.STEEL, A.WOOD, A.GREEN, A.SAND, A.CREAM, A.FIRE, A.COLD
IRON = [hx(c) for c in ('17171f', '34343f', '55566a', '8a8ca4')]             # hierro negro: la mandíbula y las armas
HOT = [hx(c) for c in ('6e1a0c', 'd8401c', 'ff8a2c', 'ffe27a')]              # al rojo
LIGHT = [hx(c) for c in ('5a86b0', 'a8d4f0', 'e8f8ff', 'ffffff')]             # la luz del foco: fría, para que «al rojo» sea solo lo que se puede golpear
BURNT = [hx(c) for c in ('14100f', '2a2221', '40332f', '5c4a42')]
OUT = os.path.expanduser('~/FlappyMonster_pruebas/armatoste/nuevo')
OX, OY, CW, CH = 14, 8, 92, 82                                                # el casco dentro del lienzo de la máquina entera


def recolor(im, pal, keep=()):
    """la pieza con otra paleta, por luminosidad (al rojo, quemada)"""
    out = new(*im.size)
    for y in range(im.height):
        for x in range(im.width):
            p = im.getpixel((x, y))
            if p[3] == 0: continue
            if p in keep: px(out, x, y, p); continue
            l = (p[0] * 3 + p[1] * 5 + p[2] * 2) / 10
            px(out, x, y, pal[0 if l < 45 else 1 if l < 105 else 2 if l < 170 else 3])
    return out


def cracks(im, seed):
    """grietas con brasa dentro, solo sobre la pieza"""
    import random
    r = random.Random(seed); out = im.copy()
    pts = [(x, y) for y in range(im.height) for x in range(im.width) if im.getpixel((x, y))[3] > 200]
    for _ in range(max(2, len(pts) // 70)):
        x, y = r.choice(pts)
        for i in range(6):
            if 0 <= x < im.width and 0 <= y < im.height and im.getpixel((x, y))[3] > 200: px(out, x, y, FIRE[1] if i in (2, 3) else BURNT[0])
            x += r.choice((-1, 0, 1)); y += 1 if i % 3 else 0
    return out


def look(im, st, seed=1):
    return recolor(im, HOT) if st == 'hot' else cracks(im, seed) if st == 'cracked' else im


def put(im, piece, cx, cy): im.alpha_composite(piece, (int(round(cx)) - piece.width // 2, int(round(cy)) - piece.height // 2))


# ── Las armas ────────────────────────────────────────────────────────────────
def cannon(deg):
    """la torreta: 0 = a la izquierda, + hacia abajo. 27x27, el eje en (13, 13)"""
    im = new(27, 27); a = math.radians(deg); ux, uy = -math.cos(a), math.sin(a)
    for y in range(27):
        for x in range(27):
            dx, dy = x - 13, y - 13; t = dx * ux + dy * uy; k = -dx * uy + dy * ux
            if ux < 0: k = -k
            w = 4.4 if t > 9.6 else 3.3
            if -1 <= t <= 13 and abs(k) <= w:
                edge = abs(k) > w - 1 or t > 12.1 or 9.6 < t < 10.5
                px(im, x, y, IRON[0] if edge else IRON[3] if k < -1 else IRON[2] if k < 1.2 else IRON[1])
    ellipse(im, 13.5, 13.5, 5.2, 5.2, IRON); ellipse(im, 13.5, 13.5, 1.9, 1.9, RED)
    return im


def launcher():
    """el lanzarredes: la tolva del Sopladunas con tres tubos. 17x13"""
    im = new(17, 13)
    for k in range(9): rect(im, k // 3, 4 + k, 16 - k // 3, 4 + k, SAND[0]); rect(im, 1 + k // 3, 4 + k, 15 - k // 3, 4 + k, SAND[3] if k == 1 else SAND[2] if k < 6 else SAND[1])
    rect(im, 1, 12, 15, 12, (0, 0, 0, 0)); rect(im, 3, 12, 13, 12, SAND[0])
    for x in (0, 6, 12):
        rect(im, x, 0, x + 4, 5, IRON[0]); rect(im, x + 1, 1, x + 3, 4, IRON[2]); rect(im, x + 1, 1, x + 1, 4, IRON[3]); rect(im, x + 1, 0, x + 3, 1, COLD[0])
    return im


def lift(h):
    """la tijera que lo sube: 11 x h"""
    im = new(11, max(1, h))
    for y in range(h):
        k = (y % 6) / 5
        a = round(1 + 8 * k)
        for x in (a, 10 - a): px(im, x, y, STEEL[2]); px(im, x + 1 if x < 10 else x, y, STEEL[0])
    return im


def nozzle(up=0):
    """la boca de la lengua: 13x17; el tubo le llega por la derecha, en el centro"""
    im = new(13, 17)
    for k in range(12):
        h = 7 - min(k, 9) * 4 // 9
        rect(im, 1 + k, 8 - h, 1 + k, 8 + h, GREEN[0]); rect(im, 1 + k, 9 - h, 1 + k, 7 + h, GREEN[3] if k < 2 else GREEN[2]); rect(im, 1 + k, 10, 1 + k, 7 + h, GREEN[1])
    rect(im, 1, 3, 1, 13, COLD[0]); rect(im, 2, 4, 2, 12, COLD[1])
    for y in (3, 7, 11): rect(im, 0, y, 1, y + 1, STEEL[3])                                                                       # dientes
    return im


def grille():
    """la reja que tapa el motor en la segunda mitad: hasta el último cartucho no se le puede dar"""
    im = new(15, 15)
    ellipse(im, 7.5, 7.5, 7.3, 7.3, STEEL); ellipse(im, 7.5, 7.5, 5.2, 5.2, [BURNT[0], RED[0], RED[1], RED[1]])
    for x in (4, 7, 10): rect(im, x, 2, x, 12, IRON[0])
    for y in (4, 7, 10): rect(im, 2, y, 12, y, IRON[2])
    return im


def ring(pal=GREEN):
    im = new(7, 7); ellipse(im, 3.5, 3.5, 3.4, 3.4, pal); return im


def joint(pal=STEEL):
    im = new(5, 5); ellipse(im, 2.5, 2.5, 2.4, 2.4, pal); px(im, 2, 2, pal[0]); return im


def searchlight(on):
    im = new(15, 15)
    ellipse(im, 7.5, 7.5, 7.2, 7.2, IRON); ellipse(im, 6.4, 8, 4.6, 4.6, LIGHT if on else COLD)
    rect(im, 5, 0, 9, 1, IRON[0]); rect(im, 6, 1, 8, 1, IRON[2])
    return im


def bomb():
    im = new(9, 9); ellipse(im, 4.5, 4.5, 4.2, 4.2, [FIRE[0], FIRE[1], FIRE[2], FIRE[3]]); return im


def bigsaw(f):
    """la sierra, más grande y con dientes más largos que la de hoy. 21x21"""
    im = new(21, 21)
    for y in range(21):
        for x in range(21):
            dx, dy = x - 10, y - 10; r, a = math.hypot(dx, dy), math.atan2(dy, dx) + f * math.pi / 9
            R = 10.3 - 3.4 * ((a * 9 / (2 * math.pi)) % 1)
            if r <= R: px(im, x, y, STEEL[0] if r > R - 1.1 else STEEL[3] if (dx - dy) < -4 else STEEL[2] if r > 4 else STEEL[1])
    ellipse(im, 10.5, 10.5, 2.8, 2.8, RED)
    return im


def stump(w=9):
    """lo que queda de un arma volada: hierros retorcidos con una brasa"""
    im = new(w, 11)
    rect(im, 0, 6, w - 1, 10, BURNT[0]); rect(im, 1, 7, w - 2, 9, BURNT[2]); rect(im, 1, 7, w - 2, 7, BURNT[3])
    for i, x in enumerate(range(1, w - 2, 3)):
        h = (2, 0, 3)[i % 3]; k = (1, 0, -1)[i % 3]
        rect(im, x, h + 2, x + 1, 6, BURNT[0]); rect(im, x + k, h, x + 1 + k, h + 2, BURNT[0]); px(im, x + (1 if k < 0 else 0), h + 2, BURNT[3])
    for x in range(w // 2 - 1, w // 2 + 2): px(im, x, 8, FIRE[1])
    px(im, w // 2, 8, FIRE[2])
    return im


def flame(h, f=0, up=True):
    """una lengua de fuego de 7 de ancho que acaba en punta y se mece"""
    im = new(7, h)
    for y in range(h):
        k = 1 - y / (h - 1)                                                                                                      # 0 abajo, 1 en la punta
        w = 3.3 * (1 - k) ** .7 + (.4 if k < .9 else 0); c = 3 + (math.sin(f * 1.7 + k * 3) * 1.3 * k)
        for x in range(7):
            d = abs(x - c)
            if d <= w: px(im, x, y, FIRE[3] if d < w - 2 and k < .4 else FIRE[2] if d < w - 1 and k < .7 else FIRE[1])
    return im if up else im.transpose(Image.FLIP_TOP_BOTTOM)


def smoke(im, x, y, n, t=0):
    for i in range(n):
        r = 1.6 + i * .7; g = 70 + i * 14
        cx, cy = x + math.sin(i * 1.4 + t) * 2 + i * 1.3, y - i * 4
        for yy in range(int(cy - r), int(cy + r) + 1):
            for xx in range(int(cx - r), int(cx + r) + 1):
                if (xx - cx) ** 2 + (yy - cy) ** 2 <= r * r and 0 <= xx < im.width and 0 <= yy < im.height:
                    im.alpha_composite(Image.new('RGBA', (1, 1), (g, g - 6, g, 210 - i * 28)), (xx, yy))


# ── El casco (4 estados de daño) y la mandíbula ─────────────────────────────────────────────────────────────────
def top(x): return 21 if x >= 15 else 21 + (15 - x) * 7 // 13                       # el perfil de arriba de la proa
def gum(x): return 33 - (1 if x < 6 else 0)                                         # hasta dónde baja la mandíbula de arriba


def tooth(im, x, y, h, down):
    """un diente de sierra de 4 de ancho"""
    for i in range(h):
        w = 3 - i * 3 // h
        yy = y + i if down else y - i
        rect(im, x, yy, x + w, yy, STEEL[0]);
        if w > 1: rect(im, x + 1, yy, x + w - 1, yy, STEEL[3] if i < 2 else STEEL[2])


def hull(dmg, op=0, eyes='on', glow=0):
    """dmg 0 entero · 1 abollado · 2 abierto · 3 esqueleto; op = cuánto baja la punta de la mandíbula (px)"""
    im = new(64, 60)
    rect(im, 31, 5, 34, 24, STEEL[0]); rect(im, 32, 5, 33, 24, STEEL[2]); rect(im, 32, 5, 32, 24, STEEL[3])
    for i in range(11): px(im, 35 + i, 11 + i, STEEL[0]); px(im, 30 - i, 11 + i, STEEL[0])
    # la garganta: lo oscuro entre las dos mandíbulas, con el fuego del motor al fondo
    for x in range(5, 27):
        dy = round(op * (26 - x) / 22)
        rect(im, x, 32, x, 40 + dy, BURNT[0])
        if op >= 3 and x > 12: rect(im, x, 34 + (x < 17), x, 40 + dy - (x < 17), RED[0] if x < 17 else RED[1])
    # el cuerpo
    body = RED if dmg < 3 else [BURNT[0], hx('4a2422'), hx('74352f'), hx('a8523e')]
    for y in range(21, 46):
        k = y - 21
        b = 60 - max(0, k - 13) * 2 // 3
        rect(im, 24, y, b + 1, y, RED[0]); rect(im, 25, y, b, y, body[3] if k == 1 else body[1] if k > 17 else body[2])
    rect(im, 25, 21, 61, 21, RED[0]); rect(im, 25, 45, 45, 45, RED[0])
    # la mandíbula de abajo, de hierro, con bisagra en (26, 39)
    for x in range(3, 28):
        dy = round(op * (26 - x) / 22) if x < 26 else 0
        y0 = 39 + dy; h = 6 - max(0, 7 - x) // 2
        rect(im, x, y0, x, y0 + h, IRON[0])
        if 3 < x < 27: rect(im, x, y0 + 1, x, y0 + h - 1, IRON[2]); px(im, x, y0 + 1, IRON[3]); px(im, x, y0 + h - 1, IRON[1])
        if x in (10, 17): px(im, x, y0 + 3, IRON[0])
    for i, x in enumerate((5, 10, 15, 20)):
        tooth(im, x, 39 + round(op * (26 - x - 1.5) / 22), 5, False)
    # la de arriba: la proa, chapa roja con la encía de hierro
    for x in range(2, 27):
        t, g = top(x), gum(x)
        rect(im, x, t, x, g, RED[0])
        if x > 2: rect(im, x, t + 1, x, g - 4, RED[2] if dmg < 3 else hx('74352f')); px(im, x, t + 1, RED[3] if dmg < 3 else hx('a8523e')); rect(im, x, g - 3, x, g - 1, IRON[2]); px(im, x, g - 3, IRON[3]); px(im, x, g - 4, RED[0])
    for x in (7, 14, 21): px(im, x, 31, IRON[0])
    for x in (3, 8, 13, 18, 22): tooth(im, x, 33, 5, True)
    # los faros: dos ojos bajo un ceño de chapa
    for (cx, cy, r) in ((9, 26, 2.6), (19, 25.5, 3.6)):
        ellipse(im, cx, cy + .5, r + .9, r + .9, IRON)
        pal = {'on': [FIRE[1], FIRE[2], FIRE[3], FIRE[3]], 'fury': [HOT[0], HOT[1], HOT[2], HOT[3]], 'off': COLD}[eyes]
        ellipse(im, cx, cy + .5, r, r, pal)
    for i in range(8): rect(im, 5 + i, 22 + i // 2, 5 + i, 23 + i // 2, IRON[0])                                                 # el ceño, hacia dentro
    for i in range(11): rect(im, 24 - i, 19 + i // 2, 24 - i, 21 + i // 2, IRON[0]); px(im, 24 - i, 20 + i // 2, IRON[2])
    ellipse(im, 26, 39.5, 3.2, 3.2, STEEL); px(im, 25, 39, STEEL[0])                                                              # la bisagra
    # planchas de las otras máquinas, con púas
    if dmg < 2: plate(im, 28, 24, 37, 32, GREEN)
    if dmg < 3: plate(im, 30, 34, 37, 42, WOOD, False); rect(im, 31, 38, 36, 38, WOOD[1])
    if dmg < 1: plate(im, 38, 41, 52, 47, STEEL)                                                                                 # la que cae al 75 %
    if dmg < 3: plate(im, 55, 24, 61, 31, SAND)
    for x in (27, 48, 53):
        for i in range(4): rect(im, x + i // 2, 20 - i, x + 3 - (i + 1) // 2, 20 - i, IRON[0] if i in (0, 3) else IRON[3])
    # daño
    def hole(x0, y0, x1, y1, seed):
        for y in range(y0, y1 + 1):
            j0, j1 = (y * 7 + seed) % 3, (y * 5 + seed) % 3
            rect(im, x0 + j0, y, x1 - j1, y, RED[0])
            if y0 < y < y1: rect(im, x0 + j0 + 1, y, x1 - j1 - 1, y, BURNT[0])
        for y in range(y0 + 2, y1 - 1, 4): rect(im, x0 + 3, y, x1 - 3, y, IRON[1])                                                # costillas
        for x in range(x0 + 4, x1 - 2, 5): rect(im, x, y0 + 1, x, y1 - 1, STEEL[1]); px(im, x, y0 + 2, FIRE[1])
    if dmg >= 1:
        for (x, y) in ((39, 24), (40, 25), (40, 26), (41, 27), (57, 35), (56, 36), (56, 37), (55, 38), (28, 35), (29, 36), (28, 37)): px(im, x, y, RED[0])
        for (x, y) in ((5, 27), (12, 24), (52, 23), (53, 23), (52, 24)): px(im, x, y, RED[1])
        rect(im, 40, 43, 50, 45, IRON[1]); rect(im, 40, 43, 50, 43, IRON[0])
    if dmg >= 2:
        hole(28, 24, 38, 32, 1); rect(im, 53, 38, 57, 41, RED[1])
        for (x, y) in ((14, 23), (15, 24), (14, 25), (13, 26), (13, 27), (14, 28)): px(im, x, y, RED[0])
        rect(im, 8, 33, 11, 36, BURNT[0])                                                                                        # le falta un diente
    if dmg >= 3:
        hole(29, 34, 38, 43, 2); hole(54, 24, 61, 32, 4); hole(46, 42, 54, 45, 3)
        rect(im, 22, 33, 25, 37, BURNT[0]); rect(im, 11, 34 + round(op * .5), 13, 38 + round(op * .5), BURNT[0])
    # la baranda y el escape de popa
    rect(im, 34, 18, 47, 19, STEEL[0]); rect(im, 35, 18, 46, 18, STEEL[2])
    for x in (36, 45): rect(im, x, 19, x, 21, STEEL[1])
    return im


def pipes(im, f, fire):
    for (x, y) in ((60, 34), (59, 40)):
        rect(im, OX + x, OY + y, OX + x + 7, OY + y + 4, IRON[0]); rect(im, OX + x, OY + y + 1, OX + x + 6, OY + y + 3, IRON[2]); rect(im, OX + x, OY + y + 1, OX + x + 6, OY + y + 1, IRON[3])
        rect(im, OX + x + 6, OY + y - 1, OX + x + 7, OY + y + 5, IRON[0])
        if fire: im.alpha_composite(flame(8 + (f + y) % 3, f).rotate(-90, expand=True), (OX + x + 8, OY + y - 1))
    x = 49
    rect(im, OX + x, OY + 13, OX + x + 4, OY + 21, IRON[0]); rect(im, OX + x + 1, OY + 13, OX + x + 3, OY + 21, IRON[2]); rect(im, OX + x + 1, OY + 13, OX + x + 1, OY + 21, IRON[3])
    rect(im, OX + x - 1, OY + 12, OX + x + 5, OY + 14, IRON[0]); rect(im, OX + x, OY + 13, OX + x + 4, OY + 13, IRON[3])
    if fire: im.alpha_composite(flame(8 if fire == 1 else 7, f), (OX + x - 1, OY + 12 - (8 if fire == 1 else 7)))


def curve(p0, p1, p2, n):
    return [((1 - t) ** 2 * p0[0] + 2 * t * (1 - t) * p1[0] + t * t * p2[0], (1 - t) ** 2 * p0[1] + 2 * t * (1 - t) * p1[1] + t * t * p2[1]) for t in (i / (n - 1) for i in range(n))]


def chain(im, x, y, n, t):
    for i in range(n):
        xx = OX + x + round(math.sin(t + i * .5) * i * .25)
        rect(im, xx, OY + y + i * 2, xx + (i % 2), OY + y + i * 2 + 1, IRON[0] if i % 2 else IRON[3])


WEAPONS = ('cannon', 'net', 'saw', 'nozzle', 'lamp')


def machine(dmg=0, st=None, t=0.0, aim=0, op=0, net=0, shut=False, saw='folded', tongue=None, lamp=None, racks=True, eyes='on', fire=1, rot=1, alone=None):
    """la máquina montada en CWxCH. st = {arma: whole | hot | cracked | gone}; tongue / lamp = a dónde llega la punta (coordenadas del casco), o nil"""
    s = dict.fromkeys(WEAPONS, 'whole'); s.update(st or {})
    im = new(CW, CH); f = int(t * 10); at = lambda p: (OX + p[0], OY + p[1])
    pipes(im, f, fire)
    # el lanzarredes, detrás de la cubierta de popa
    if s['net'] == 'gone': put(im, stump(13), *at((57, 17)))
    else:
        im.alpha_composite(lift(net + 2), (OX + 52, OY + 21 - net - 1)); put(im, look(launcher(), s['net'], 3), *at((57, 18 - net)))
    # las bombas, bajo la popa
    if racks:
        rect(im, OX + 48, OY + 46, OX + 61, OY + 47, IRON[0])
        for x in (50, 59): rect(im, OX + x, OY + 47, OX + x, OY + 49, IRON[2]); put(im, bomb(), OX + x, OY + 53)
    # el foco y su cuello
    if s['lamp'] == 'gone': put(im, stump(9).transpose(Image.FLIP_TOP_BOTTOM), *at((44, 48)))
    elif lamp:
        pts = curve((44, 46), (44 + (lamp[0] - 44) * .1, lamp[1] - 3), lamp, 5)
        for p in pts[:-1]: put(im, look(joint(), s['lamp']), *at(p))
        put(im, look(searchlight(s['lamp'] != 'cracked' or f % 3 > 0), s['lamp'], 5), *at(lamp))
    im.alpha_composite(N.pilot('pedal1' if f % 4 < 2 else 'pedal2'), at((35, 6)))
    im.alpha_composite(hull(dmg, op, eyes), (OX, OY))
    r = A.rotor(rot if rot == 0 else 1 + f % 3); im.alpha_composite(r, (OX, OY))
    im.alpha_composite(grille() if shut else A.engine(2 if rot == 0 else f // 2 % 2), at((39, 26)))
    # la lengua: la boquilla sale por la boca
    if s['nozzle'] == 'gone': put(im, stump(9).rotate(90, expand=True), *at((17, 38 + op // 4)))
    elif tongue:
        y0 = 37 + op * .3
        mid = ((22 + tongue[0]) / 2, y0 + 7 + 5 * math.sin(t * 3))
        for p in curve((23, y0), mid, (tongue[0] + 6, tongue[1]), 9): put(im, look(ring(), s['nozzle']), *at(p))
        put(im, look(nozzle(), s['nozzle'], 8), *at(tongue))
    # la sierra y su brazo plegable, por delante del casco
    if s['saw'] == 'gone': put(im, stump(9).transpose(Image.FLIP_TOP_BOTTOM), *at((31, 49)))
    else:
        el, sw = {'folded': ((40, 53), (28, 56)), 'out': ((18, 55), (0, 53)), 'down': ((27, 55), (14, 60))}[saw]
        sw = (sw[0], sw[1] + round(math.sin(t * 5)))
        im.alpha_composite(look(bigsaw(f % 2), s['saw'], 11), (OX + sw[0] - 10, OY + sw[1] - 10))
        for (a, b) in (((31, 46), el), (el, sw)):
            d = max(abs(b[0] - a[0]), abs(b[1] - a[1]))
            for w, c in ((2, STEEL[0]), (1, STEEL[2])):
                for i in range(int(d) + 1):
                    x, y = OX + a[0] + (b[0] - a[0]) * i / d, OY + a[1] + (b[1] - a[1]) * i / d
                    rect(im, round(x) - w, round(y) - w, round(x) + w - (0 if w == 2 else 0), round(y) + w, HOT[0 if w == 2 else 2] if s['saw'] == 'hot' else c)
        for p in ((31, 46), el, sw): put(im, joint(RED), *at(p))
    # la torreta, delante de todo
    if s['cannon'] == 'gone': put(im, stump(13), *at((24, 16)))
    else:
        rect(im, OX + 20, OY + 18, OX + 29, OY + 20, IRON[0]); rect(im, OX + 21, OY + 18, OX + 28, OY + 19, IRON[1])
        put(im, look(cannon(aim), s['cannon'], 2), *at((25, 14)))
    chain(im, 29, 46, 4, t * 3); chain(im, 60, 36, 0, t)
    # humo y fuego de lo volado
    for w, p in (('cannon', (25, 12)), ('net', (57, 12)), ('nozzle', (12, 34)), ('saw', (33, 52)), ('lamp', (46, 50))):
        if s[w] == 'gone':
            if w in ('cannon', 'net'): put(im, flame(7, f), *at((p[0], p[1]))); smoke(im, OX + p[0], OY + p[1] - 5, 3, t * 4)
    if dmg >= 2: smoke(im, OX + 27, OY + 24, 2, t * 4)
    if dmg >= 3: put(im, flame(9, f), *at((33, 32))); put(im, flame(7, f + 1), *at((58, 23)))
    return im


def up(im, k): return im.resize((im.width * k, im.height * k), Image.NEAREST)


STATES = [
    ('100 %', dict(dmg=0, saw='folded', aim=5, op=0)),
    ('75 %', dict(dmg=1, saw='down', aim=-20, op=6, tongue=(-4, 48), lamp=(46, 59), net=5)),
    ('50 %', dict(dmg=2, saw='out', aim=25, op=9, tongue=(0, 40), lamp=(48, 58), net=8, racks=False, eyes='fury', shut=True, fire=2, st=dict.fromkeys(WEAPONS, 'hot'))),
    ('3 armas menos', dict(dmg=2, saw='folded', op=8, tongue=(-3, 46), racks=False, eyes='fury', shut=True, st=dict(cannon='gone', net='gone', lamp='gone', nozzle='hot', saw='cracked'))),
    ('las últimas', dict(dmg=3, op=8, racks=False, eyes='fury', fire=2, st=dict.fromkeys(WEAPONS, 'gone'))),
]


def text(im, s, x, y, k=2):
    from PIL import ImageDraw, ImageFont
    ImageDraw.Draw(im).text((x, y), s, fill=(20, 32, 48, 255), font=ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 11 * k))


def fight(arena):
    """en su arena, al tamaño del juego (1280x720): el fondo es un fotograma de boss_frames ampliado, sin la máquina de hoy"""
    k = 384 / 90
    bg = Image.open(arena).convert('RGBA').crop((360, 254, 718, 478)); sky = bg.getpixel((180, 100))
    rect(bg, 0, 0, 357, 156, sky); rect(bg, 0, 188, 357, 223, sky)
    orig = Image.open(arena).convert('RGBA').crop((360, 254, 718, 478))
    bg.alpha_composite(orig.crop((0, 112, 100, 176)), (0, 112)); bg.alpha_composite(orig.crop((0, 176, 31, 224)), (0, 176))
    bg = bg.resize((int(358 * k), int(224 * k)), Image.NEAREST).crop((90, 70, 1370, 790))
    p = up(Image.open(os.path.join(A.ROOT, 'assets/images/player/monstrito1.png')).convert('RGBA'), 6)
    out = Image.new('RGBA', (1280, 1460), (20, 24, 32, 255))
    for i, (kw, x, y) in enumerate(((STATES[1][1], 700, 60), (STATES[3][1], 640, 40))):
        a = bg.copy(); a.alpha_composite(up(machine(t=.3 + i, **kw), 6), (x, y)); a.alpha_composite(p, (330, 250 + i * 60)); out.alpha_composite(a, (0, i * 740))
    out.convert('RGB').save(os.path.join(OUT, 'en_pelea.png'))


def movie():
    """movimiento.gif: la pelea entera en 16 s, para ver cómo se mueve cada pieza (el recorrido es de muestra)"""
    W, H, FPS = 960, 540, 15
    frames = []
    ease = lambda k: k * k * (3 - 2 * k)
    for i in range(16 * FPS):
        t = i / FPS; w = lambda f, a=1, b=0: a * math.sin(t * f + b)
        aim = round(w(1.6, 40) / 10) * 10
        kw = dict(t=t, aim=aim, op=round(4 + w(2.2, 4)), saw=('folded', 'down', 'out', 'down')[int(t * .8) % 4], eyes='on')
        tongue = (round(-3 + w(1.7, 4)), round(45 + w(2.3, 6))); lamp = (round(46 + w(1.8, 8)), 59)
        if t < 3: kw.update(dmg=0, net=round(max(0, w(1.5, 5))))
        elif t < 6: kw.update(dmg=1, net=round(max(0, w(1.5, 5))), tongue=tongue, lamp=lamp)
        else:
            order = [('cannon', 9), ('net', 10.4), ('lamp', 11.8), ('nozzle', 12.8), ('saw', 13.8)]
            st = {}
            for n, at in order: st[n] = 'gone' if t >= at else 'hot' if (t < 7.6 or t >= at - 1) and i % 6 < 4 else 'cracked' if t >= at - .4 else 'whole'
            last = t >= 13.8
            kw.update(dmg=3 if last else 2, racks=False, eyes='fury', fire=2, shut=not last, tongue=tongue, lamp=lamp, net=5, st=st, op=round(6 + w(3, 4)))
        m = up(machine(**kw), 4)
        fr = Image.new('RGBA', (W, H), (140, 176, 216, 255))
        x = 300 + round(w(.9, 230)); y = 90 + round(w(2.1, 60))
        if 6 <= t < 7.6: x, y = 300 + (i % 3 - 1) * 6, 90
        if x != 300 and math.cos(t * .9) > 0 and not 6 <= t < 7.6: m = m.transpose(Image.FLIP_LEFT_RIGHT)
        fr.alpha_composite(m, (x // 4 * 4, max(0, y // 4 * 4)))
        for at in (3, 6, 9, 10.4, 11.8, 12.8, 13.8):
            if 0 <= t - at < .14: fr.alpha_composite(Image.new('RGBA', (W, H), (255, 255, 255, 150)))
        frames.append(fr.convert('RGB').quantize(64, dither=0))
    frames[0].save(os.path.join(OUT, 'movimiento.gif'), save_all=True, append_images=frames[1:], duration=1000 // FPS, loop=0, disposal=1)
    sel = Image.new('RGB', (1920, 1080))
    for i, t in enumerate((1, 4.5, 6.8, 8.6, 10.8, 12.4, 13.4, 14.5, 15.6)): sel.paste(frames[int(t * FPS)].convert('RGB').resize((640, 360), Image.NEAREST), (i % 3 * 640, i // 3 * 360))
    if os.getenv('CHECK'): sel.save(os.getenv('CHECK'))


# ── Las hojas del juego (una fila de cuadros iguales por pieza; src/world/entities/types/bosses/armatoste_draw.lua dice dónde va cada una) ──────────
ANGLES = range(-60, 61, 15)                                                        # la torreta: 9 cuadros por estado
STUMPS = (('cannon', 13), ('net', 13), ('saw', 9), ('nozzle', 9), ('lamp', 9))     # el orden de las armas, en todas partes


def row(frames, w, h):
    im = new(w * len(frames), h)
    for i, f in enumerate(frames): im.alpha_composite(f, (i * w + (w - f.width) // 2, (h - f.height) // 2))
    return im


def column(f, w=14, h=44):
    """la columna de fuego de los escapes: nace abajo, ancha y con el corazón claro, y se deshilacha arriba"""
    im = new(w, h)
    for y in range(h):
        k = 1 - y / (h - 1)
        c = w / 2 - .5 + math.sin(k * 7 - f * 2.1) * 1.4 * k
        r = (w / 2 - 1) * (.86 + .14 * math.sin(k * 11 - f * 2.1)) * (1 if k < .72 else max(0, (1 - k) / .28) ** .6)
        for x in range(w):
            d = abs(x - c)
            if d <= r: px(im, x, y, FIRE[3] if d < r - 3.4 else FIRE[2] if d < r - 1.6 else FIRE[1] if d < r - .5 else HOT[1])
    return im


def rack():
    im = new(14, 12)
    rect(im, 0, 0, 13, 1, IRON[0])
    for x in (2, 11): rect(im, x, 1, x, 3, IRON[2])
    put(im, bomb(), 4, 7); put(im, bomb(), 9, 7)
    return im


def pipes_bare():
    im = new(CW, CH); pipes(im, 0, 0)
    return im.crop((OX + 48, OY + 12, OX + 68, OY + 46))


def flak(f):
    """el proyectil que estalla: una bola negra con púas y una banda al rojo que late"""
    im = new(12, 12)
    for (x, y) in ((5, 0), (5, 10), (0, 5), (10, 5)): rect(im, x, y, x + 1, y + 1, IRON[2])
    ellipse(im, 6, 6, 4.4, 4.4, IRON); rect(im, 2, 5, 9, 6, HOT[1 + f]); rect(im, 4, 5, 7, 6, HOT[2 + f])
    return im


def flakmark(f):
    """dónde estallará: una mira redonda que se cierra"""
    im = new(18, 18); r = 8 - f
    for y in range(18):
        for x in range(18):
            d = math.hypot(x - 8.5, y - 8.5)
            a = math.degrees(math.atan2(y - 8.5, x - 8.5)) % 90
            if abs(d - r) <= 1.5 and 14 < a < 76: px(im, x, y, HOT[2] if abs(d - r) <= .7 else hx('2a1214'))
    rect(im, 7, 7, 10, 10, hx('2a1214')); rect(im, 8, 8, 9, 9, HOT[3])
    return im


def link(f):
    im = new(5, 5)
    if f: rect(im, 1, 0, 3, 4, IRON[0]); rect(im, 2, 1, 2, 3, IRON[3])
    else: rect(im, 0, 1, 4, 3, IRON[0]); rect(im, 1, 2, 3, 2, IRON[2])
    return im


def beam(side, pal):
    im = new(5, 5); k = (5 - side) // 2
    rect(im, k, k, 4 - k, 4 - k, pal); return im


def pieces():
    """lo que se cae: la plancha del 75 % y las cinco armas, quemadas. 21x21"""
    p = new(17, 9); plate(p, 1, 1, 15, 7, STEEL)
    burnt = lambda im, s: cracks(recolor(im, BURNT), s)
    return [p] + [burnt(q, i + 3) for i, q in enumerate((cannon(20).crop((3, 3, 24, 24)), launcher(), bigsaw(0), nozzle(), searchlight(False)))]


def sheets():
    ST = ('whole', 'hot', 'cracked')
    hulls = [hull(d, o, 'on' if d < 2 else 'fury') for d in range(4) for o in (0, 5, 10)] + [hull(0, 5, 'off'), hull(1, 5, 'off'), hull(3, 10, 'off')]
    stumps = []
    for (n, w) in STUMPS:
        s = stump(w)
        stumps.append(s if n in ('cannon', 'net') else s.rotate(90, expand=True) if n == 'nozzle' else s.transpose(Image.FLIP_TOP_BOTTOM))
    B, W = 'bosses/armatoste/', 'world/flappy/'
    return {
        B + 'hull-Sheet': row(hulls, 64, 60),                                       # daño 0-3 × mandíbula cerrada, a medias, abierta; y apagado: entero, abollado, esqueleto
        B + 'cannon-Sheet': row([look(cannon(a), s, 2) for s in ST for a in ANGLES], 27, 27),
        B + 'launcher-Sheet': row([look(launcher(), s, 3) for s in ST], 17, 13),
        B + 'lift': lift(12),
        B + 'nozzle-Sheet': row([look(nozzle(), s, 8) for s in ST], 13, 17),
        B + 'ring-Sheet': row([ring(), ring(HOT)], 7, 7),
        B + 'joint-Sheet': row([joint(), joint(HOT), joint(RED)], 5, 5),
        B + 'beam-Sheet': row([beam(5, STEEL[0]), beam(3, STEEL[2]), beam(5, HOT[0]), beam(3, HOT[2])], 5, 5),
        B + 'lamp-Sheet': row([searchlight(False), searchlight(True), look(searchlight(True), 'hot'), look(searchlight(False), 'cracked', 5)], 15, 15),
        B + 'saw-Sheet': row([look(bigsaw(f), s, 11) for s in ST for f in (0, 1)], 21, 21),
        B + 'stump-Sheet': row(stumps, 13, 13),
        B + 'flame-Sheet': row([flame(12, f) for f in range(4)], 7, 12),
        B + 'vent-Sheet': row([column(f) for f in range(3)], 14, 44),
        B + 'grille': grille(), B + 'pipes': pipes_bare(), B + 'rack': rack(),
        B + 'link-Sheet': row([link(0), link(1)], 5, 5),
        B + 'pieces-Sheet': row(pieces(), 21, 21),
        W + 'flakshell-Sheet': row([flak(0), flak(1)], 12, 12), W + 'flakmark-Sheet': row([flakmark(0), flakmark(1), flakmark(2)], 18, 18),
    }


def main():
    os.makedirs(OUT, exist_ok=True)
    if '--apply' in sys.argv or os.getenv('SHEETS'):
        y, S = 0, sheets(); al = Image.new('RGBA', (980, sum(s.height + 4 for s in S.values())), (150, 206, 232, 255))
        for n, s in S.items():
            if '--apply' in sys.argv: s.save(os.path.join(A.ROOT, 'assets', 'images', n + '.png')); print('  ', n, s.size)
            al.alpha_composite(s, (0, y)); y += s.height + 4
        up(al, 2).convert('RGB').save(os.path.join(OUT, 'hojas.png'))
        return
    sky = (150, 206, 232, 255)
    out = Image.new('RGBA', (1700, 1690), sky)
    cells = [(10, 30), (575, 30), (1140, 30), (10, 520), (575, 520)]
    names = ['100 %: entero', '75 %: cae una plancha; salen la lengua y el foco', '50 %: el giro (todas las armas al rojo)', 'Segunda mitad: 3 armas voladas', 'El último cartucho: solo motor, rotor y él']
    for (x, y), (_, kw), n in zip(cells, STATES, names):
        out.alpha_composite(up(machine(t=.1, **kw), 6), (x, y)); text(out, n, x + 10, y - 22)
    text(out, 'Cada arma: entera · al rojo (se la puede golpear) · rajada · volada', 20, 1000)
    pieces = [(cannon(15), 11), (launcher(), 13), (bigsaw(0), 9), (nozzle(), 9), (searchlight(True), 9)]
    x = 20
    for i, (p, w) in enumerate(pieces):
        col, row = i % 3, i // 3
        for j, s in enumerate(('whole', 'hot', 'cracked', 'gone')):
            q = up(stump(w) if s == 'gone' else look(p, s, i + 2), 5)
            out.alpha_composite(q, (20 + col * 560 + j * 135 + (130 - q.width) // 2, 1040 + row * 150 + (135 - q.height) // 2))
    text(out, 'Motor: tapado hasta el final · a la vista', 1150, 1165)
    for i, e in enumerate((grille(), A.engine(1))): out.alpha_composite(up(e, 5), (1200 + i * 150, 1210))
    text(out, 'La torreta apunta', 20, 1360)
    for i, a in enumerate((-50, -25, 0, 25, 50)): out.alpha_composite(up(cannon(a), 5), (20 + i * 140, 1390))
    text(out, 'La mandíbula', 760, 1360)
    for i, o in enumerate((0, 5, 10)): out.alpha_composite(up(hull(0, o).crop((0, 17, 30, 58)), 6), (760 + i * 210, 1390))
    out.convert('RGB').save(os.path.join(OUT, 'vista_previa.png'))
    movie()
    if os.getenv('ARENA'): fight(os.getenv('ARENA'))                       # (ARENA = el boss_frames.png de STATES=stand ZONE=1 HOVER=1)


if __name__ == '__main__':
    main()
