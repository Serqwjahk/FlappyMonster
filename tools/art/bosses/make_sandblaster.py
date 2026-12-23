#!/usr/bin/env python3
# tools/art/bosses/make_sandblaster.py — el Sopladunas (jefe del Desierto, campaña Flappy;
# docs/design/flappy-plan-7-sand-blaster.md, concepto aprobado por el usuario el 2026-12-23). Un aerodeslizador de chatarra: un
# VENTILADOR enorme con su jaula, una TOLVA de arena encima que lo alimenta, un faldón de lona remendada y el Monstruo Malvado
# conduciendo detrás. Arte a ×6, mirando a la IZQUIERDA; el juego lo pone en espejo.
#   ~/.venvs/fm-music/bin/python tools/art/bosses/make_sandblaster.py          → ~/FlappyMonster_pruebas/sopladunas/vista_previa.png
#   … --apply                                                                 → assets/images/bosses/sandblaster/
# Anclas (arte, en el cuadro de la máquina 50x40; su centro (25, 20) = la entidad): el ventilador (fan-Sheet, 22x30) con su
# esquina en (0, 5), centro (11, 20); la tolva en x 17..35, y 0..12; el piloto (9x16, el del Redcóptero) con su esquina en (36, 4),
# DETRÁS del borde de la cabina (y 20); el faldón hasta y 38. El espejismo (copy-Sheet) es la máquina entera con el piloto en
# un solo cuadro: más clara y SIN LADO EN SOMBRA (la regla de los espejismos), y su contorno para las gafas.
import math, os, sys, random
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, HERE)
_argv, sys.argv = sys.argv, sys.argv[:1]
import make_netcopter as N
sys.path.insert(0, os.path.join(HERE, '..', 'world'))
import make_desert_sky as D
sys.argv = _argv
hx, new, rect, px, ellipse, sheet = N.hx, N.new, N.rect, N.px, N.ellipse, N.sheet
OUT = os.path.expanduser('~/FlappyMonster_pruebas/sopladunas')
DEST = os.path.join(ROOT, 'assets', 'images', 'bosses', 'sandblaster')

# contorno, sombra, medio, luz
RED = [hx(c) for c in ('2a1214', '6e2c2c', 'a8443a', 'd87856')]        # la chapa pintada
STEEL = [hx(c) for c in ('1c2026', '4a5460', '7c8a96', 'b8c4cc')]      # jaula y aspas
SAND = [hx(c) for c in ('5a3a18', '9e6834', 'e2b264', 'fade96')]
CANVAS = [hx(c) for c in ('2c2a20', '6a6448', '9a9068', 'c6bc90')]     # el faldón
HOT = [hx(c) for c in ('5a140a', 'c83214', 'ff7a28', 'ffe08a')]
FW, FH = 50, 40
FAN_W, FAN_H, FAN_AT = 22, 30, (0, 5)
PILOT_AT = (36, 4)
CLEAR = (0, 0, 0, 0)


def body(worn=False):
    im = new(FW, FH)
    # la tolva: embudo con la arena asomando
    for i in range(8):
        a, b, y = 18 + i // 2, 34 - i // 2, 5 + i
        rect(im, a - 1, y, b + 1, y, RED[0]); rect(im, a, y, b, y, RED[2]); px(im, a, y, RED[3]); rect(im, b - 2, y, b, y, RED[1])
    rect(im, 16, 3, 36, 5, RED[0]); rect(im, 17, 4, 35, 4, RED[3])
    for x in range(18, 35):
        h = 3 - abs(x - 25) // 3
        if h > 0:
            rect(im, x, 3 - h, x, 2, SAND[2]); px(im, x, 3 - h, SAND[3])
            if h > 1 and x > 28: rect(im, x, 4 - h, x, 2, SAND[1])
    if worn:                                                          # fase 2: la tolva rajada, perdiendo arena
        for (x, y) in ((29, 6), (29, 7), (30, 8), (29, 9), (30, 10)): px(im, x, y, RED[0])
        rect(im, 30, 11, 31, 15, SAND[2]); px(im, 30, 12, SAND[3]); px(im, 31, 16, SAND[2])
    # el cuerpo
    rect(im, 15, 13, 46, 28, RED[0]); rect(im, 16, 14, 45, 27, RED[2])
    rect(im, 16, 14, 45, 14, RED[3]); rect(im, 16, 25, 45, 27, RED[1])
    for x in range(24, 45, 5): px(im, x, 23, RED[0]); px(im, x, 22, RED[3])
    rect(im, 24, 16, 30, 20, STEEL[0]); rect(im, 25, 17, 29, 19, STEEL[2]); rect(im, 25, 18, 29, 18, STEEL[1])
    # la cabina abierta (el piloto se ve por encima del borde)
    rect(im, 35, 11, 47, 19, CLEAR); rect(im, 34, 14, 34, 19, RED[0]); rect(im, 35, 20, 46, 20, RED[0]); rect(im, 35, 21, 45, 21, RED[3])
    rect(im, 45, 9, 47, 21, RED[0]); rect(im, 46, 10, 46, 20, RED[2])
    # el faldón de lona, con un remiendo
    for y in range(29, 38):
        k = min(3, (y - 29) // 2)
        rect(im, 13 - k, y, 46 + k, y, CANVAS[0]); rect(im, 14 - k, y, 45 + k, y, CANVAS[2] if y < 34 else CANVAS[1])
    rect(im, 13, 30, 46, 30, CANVAS[3])
    for x in range(17, 46, 7): rect(im, x, 31, x, 37, CANVAS[1])
    rect(im, 26, 31, 31, 35, SAND[1]); rect(im, 27, 32, 30, 34, SAND[2])
    rect(im, 10, 38, 49, 38, CANVAS[0])
    return im


def fan(spin=0, hot=False):
    """el ventilador casi de frente: aro, aspas, buje y, si no está al rojo, la jaula"""
    im = new(FAN_W, FAN_H)
    cx, cy, rx, ry = 11, 15, 10, 14
    ellipse(im, cx, cy, rx + 0.4, ry + 0.4, STEEL)
    for y in range(FAN_H):
        for x in range(FAN_W):
            dx, dy = (x + .5 - cx) / (rx - 1.9), (y + .5 - cy) / (ry - 1.9)
            d = dx * dx + dy * dy
            if d < 1:
                a = (math.degrees(math.atan2(dy, dx)) + spin + d * 40) % 90
                if hot: c = HOT[2] if a < 40 else (HOT[1] if a < 62 else HOT[0])
                else: c = STEEL[3] if a < 14 else (STEEL[2] if a < 42 else STEEL[0])
                px(im, x, y, c)
    if not hot:
        for y in range(cy - 10, cy + 11, 4):
            half = int((rx - 2) * max(0, 1 - ((y - cy) / float(ry - 2)) ** 2) ** .5)
            rect(im, cx - half, y, cx + half - 1, y, STEEL[1])
    ellipse(im, cx, cy, 2.8, 3.4, HOT if hot else RED)
    return im


def pilot(kind='pedal1'): return N.pilot(kind)


def whole(worn=False, hot=False, spin=0, p='pedal1'):
    out = new(FW, FH)
    out.alpha_composite(pilot(p), PILOT_AT); out.alpha_composite(body(worn)); out.alpha_composite(fan(spin, hot), FAN_AT)
    return out


FLAT = {}                                                              # sombra → medio: sin lado en sombra
for P in (RED, STEEL, SAND, CANVAS): FLAT[P[1]] = P[2]


def false_copy(worn=False):
    """el espejismo: sin sombras y más claro (el temblor lo pone el juego: src/fx/Shimmer.lua)"""
    im = whole(worn, hot=True)
    for y in range(FH):
        for x in range(FW):
            c = im.getpixel((x, y))
            if c[3]:
                c = FLAT.get(c, c)
                im.putpixel((x, y), tuple(min(255, int(v * 0.87 + w * 0.15)) for v, w in zip(c[:3], (236, 210, 160))) + (255,))
    return im


def outline():
    """con las gafas: solo el contorno, a puntos, del color del de los otros espejismos"""
    im, out = whole(hot=True), new(FW, FH)
    for y in range(FH):
        for x in range(FW):
            if not im.getpixel((x, y))[3]: continue
            edge = any(not (0 <= x + i < FW and 0 <= y + j < FH) or not im.getpixel((x + i, y + j))[3] for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            if edge and (x + y) % 3 != 2: out.putpixel((x, y), hx('96ecff'))
    return out


def ball(k):
    im = new(10, 10)
    if k < 2:
        ellipse(im, 5, 5, 4.6, 4.6, SAND)
        for (x, y) in (((3, 6), (6, 4)) if k == 0 else ((4, 3), (6, 7))): px(im, x, y, SAND[1])
    else:
        for (x, y, w) in ((1, 6, 3), (5, 7, 4), (3, 4, 2), (7, 3, 2), (0, 2, 1), (5, 1, 1)): rect(im, x, y, x + w - 1, y + 1, SAND[2]); px(im, x, y, SAND[3])
    return im


def parts():
    im = new(64, 16)
    p = new(16, 16); p.alpha_composite(body().crop((16, 1, 32, 13)), (0, 2)); im.alpha_composite(p, (0, 0))          # 0 la tolva
    p = new(16, 16); rect(p, 2, 3, 13, 12, RED[0]); rect(p, 3, 4, 12, 11, RED[2]); rect(p, 3, 4, 12, 4, RED[3]); im.alpha_composite(p, (16, 0))
    p = new(16, 16); rect(p, 1, 4, 14, 11, CANVAS[0]); rect(p, 2, 5, 13, 10, CANVAS[2]); rect(p, 6, 6, 9, 9, SAND[2]); im.alpha_composite(p, (32, 0))
    p = new(16, 16)                                                                                                # 3 un trozo de aro
    for a in range(20, 170, 3):
        x, y = 8 + 6.5 * math.cos(math.radians(a)), 13 - 9 * math.sin(math.radians(a))
        rect(p, int(x), int(y), int(x) + 1, int(y) + 1, STEEL[2 if a > 90 else 1])
    im.alpha_composite(p, (48, 0))
    return im


def flee(k):
    """huye colgado del ventilador, puesto de hélice encima (36x30)"""
    im = new(36, 30)
    im.alpha_composite(pilot('pedal1' if k == 0 else 'pedal2'), (14, 13))
    rect(im, 17, 7, 19, 14, STEEL[0]); rect(im, 18, 7, 18, 14, STEEL[2])                 # el eje, en sus manos
    w = 17 if k == 0 else 11
    rect(im, 18 - w, 3, 18 + w, 7, STEEL[0]); rect(im, 19 - w, 4, 17 + w, 6, STEEL[2] if k == 0 else STEEL[1]); rect(im, 19 - w, 4, 17 + w, 4, STEEL[3])
    rect(im, 15, 2, 21, 8, RED[0]); rect(im, 16, 3, 20, 7, RED[2]); rect(im, 16, 3, 20, 3, RED[3])
    return im


def build():
    return {
        'machine-Sheet.png': sheet([body(False), body(True)]),
        'fan-Sheet.png': sheet([fan(0), fan(22), fan(45), fan(67), fan(10, hot=True)]),      # 1-4 gira, 5 al rojo (sin jaula)
        'copy-Sheet.png': sheet([false_copy(False), false_copy(True), outline()]),
        'ball-Sheet.png': sheet([ball(k) for k in range(3)]),
        'parts.png': parts(),
        'pilot_flee-Sheet.png': sheet([flee(k) for k in range(2)]),
    }


def wave(im):
    """el temblor del juego, para la vista previa"""
    out = new(FW + 4, FH)
    for y in range(FH):
        out.alpha_composite(im.crop((0, y, FW, y + 1)), (2 + int(round(math.sin(y // 2 * 0.9) * 0.9)), y))
    return out


def up(im, k=6): return im.resize((im.width * k, im.height * k), Image.NEAREST)


def scene(kind):
    grads, layers = D.build()
    cv = D.background('day', grads, layers, camX=1500 if kind == 'blow' else 700)
    body, cap = D.tile('pillar_desert'), D.tile('pillar_desert_cap')
    for r in range(2): cv.alpha_composite(body, (9 * 64, r * 64 - 48 + 16))
    cv.alpha_composite(cap.transpose(Image.FLIP_TOP_BOTTOM), (9 * 64, 2 * 64 - 32))
    for y in range(660, 720):
        c = (226, 178, 100, 255) if y < 668 else ((194, 140, 74, 255) if y < 692 else (158, 104, 52, 255))
        for x in range(cv.width): cv.putpixel((x, y), c)
    hero = up(Image.open(os.path.join(ROOT, 'assets/images/player/monstrito1.png')).convert('RGBA'))
    if kind == 'blow':
        cv.alpha_composite(up(whole(spin=22)), (917, 408)); cv.alpha_composite(hero, (250, 300))
        import random
        r = random.Random(4); veil = Image.new('RGBA', cv.size, (222, 180, 110, 96))
        for _ in range(900):
            x, y, n = r.randrange(1280), r.randrange(165) * 4, 20 + r.randrange(90)
            veil.paste(r.choice([(250, 222, 150, 150), (194, 140, 74, 130), (158, 104, 52, 90)]), (x, y, x + n, y + 4))
        cv.alpha_composite(veil)
        for (x, y) in ((760, 420), (560, 350), (420, 470)):
            b = new(10, 10); ellipse(b, 5, 5, 4.6, 4.6, SAND); cv.alpha_composite(up(b), (x, y))
    else:
        real, fake = whole(True, True), wave(false_copy(True))
        cv.alpha_composite(up(fake), (905, 12)); cv.alpha_composite(up(real), (917, 408))
        cv.alpha_composite(up(fake).transpose(Image.FLIP_LEFT_RIGHT), (51, 408)); cv.alpha_composite(hero, (560, 330))
    return cv


def main():
    os.makedirs(OUT, exist_ok=True)
    files = build()
    out = Image.new('RGB', (1280, 720 * 2 + 520), (32, 36, 42))
    for i, (im, n) in enumerate(((whole(), 'normal'), (whole(hot=True), 'enfriando: abierto'), (whole(True, True), 'fase 2'), (wave(false_copy()), 'espejismo'), (outline(), 'con gafas'))):
        b = up(im, 5); out.paste(b, (4 + i * 255, 50), b); D.J.label(out, n, (8 + i * 255, 14), 10)
    x = 10
    for n in ('fan-Sheet.png', 'ball-Sheet.png', 'parts.png', 'pilot_flee-Sheet.png'):
        b = up(files[n], 4); out.paste(b, (x, 300), b); x += b.width + 16
    for i, k in enumerate(('blow', 'copies')):
        out.paste(scene(k).convert('RGB'), (0, 520 + i * 720))
        D.J.label(out, ('1. sopla: empuja y tapa', '2. se posa la arena: cual es?')[i], (16, 530 + i * 720), 16)
    p = os.path.join(OUT, 'vista_previa.png'); out.save(p); print('vista previa:', p)
    if '--apply' in sys.argv:
        os.makedirs(DEST, exist_ok=True)
        for n, im in files.items(): im.save(os.path.join(DEST, n)); print('  ', os.path.relpath(os.path.join(DEST, n), ROOT), im.size)


if __name__ == '__main__':
    main()
