#!/usr/bin/env python3
# tools/art/bosses/make_sandblaster.py — CONCEPTO del Sopladunas (jefe del Desierto, campaña Flappy;
# docs/design/flappy-plan-7-sand-blaster.md, pendiente de aprobar). Un aerodeslizador de chatarra: un VENTILADOR enorme con su
# jaula, una TOLVA de arena encima que lo alimenta, un faldón de lona remendada y el Monstruo Malvado conduciendo detrás.
# Arte a ×6, mirando a la IZQUIERDA. De momento SOLO la vista previa (no escribe nada en assets/):
#   ~/.venvs/fm-music/bin/python tools/art/bosses/make_sandblaster.py → ~/FlappyMonster_pruebas/sopladunas/vista_previa.png
import os, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, HERE)
_argv, sys.argv = sys.argv, sys.argv[:1]
import make_netcopter as N
sys.path.insert(0, os.path.join(HERE, '..', 'world'))
import make_desert_sky as D
sys.argv = _argv
hx, new, rect, px, ellipse = N.hx, N.new, N.rect, N.px, N.ellipse
OUT = os.path.expanduser('~/FlappyMonster_pruebas/sopladunas')

# contorno, sombra, medio, luz
RED = [hx(c) for c in ('2a1214', '6e2c2c', 'a8443a', 'd87856')]        # la chapa pintada
STEEL = [hx(c) for c in ('1c2026', '4a5460', '7c8a96', 'b8c4cc')]      # jaula y aspas
SAND = [hx(c) for c in ('5a3a18', '9e6834', 'e2b264', 'fade96')]
CANVAS = [hx(c) for c in ('2c2a20', '6a6448', '9a9068', 'c6bc90')]     # el faldón
HOT = [hx(c) for c in ('5a140a', 'c83214', 'ff7a28', 'ffe08a')]
FW, FH = 60, 50


def machine(hot=False, worn=False, spin=0):
    im = new(FW, FH)
    # la tolva: embudo con la arena asomando
    for i in range(10):
        rect(im, 25 + i // 2, 7 + i, 47 - i // 2, 7 + i, RED[0])
        rect(im, 26 + i // 2, 7 + i, 46 - i // 2, 7 + i, RED[2])
        px(im, 26 + i // 2, 7 + i, RED[3]); rect(im, 44 - i // 2, 7 + i, 46 - i // 2, 7 + i, RED[1])
    rect(im, 24, 5, 48, 7, RED[0]); rect(im, 25, 6, 47, 6, RED[3])
    for x in range(26, 47):
        h = 4 - abs(x - 35) // 3
        if h > 0: rect(im, x, 5 - h, x, 4, SAND[2]); px(im, x, 5 - h, SAND[3])
        if h > 1 and x > 38: rect(im, x, 6 - h, x, 4, SAND[1])
    if worn: rect(im, 38, 8, 38, 13, RED[0]); px(im, 39, 11, RED[0]); rect(im, 39, 12, 40, 16, SAND[2])
    # el cuerpo
    rect(im, 20, 17, 55, 36, RED[0]); rect(im, 21, 18, 54, 35, RED[2])
    rect(im, 21, 18, 54, 19, RED[3]); rect(im, 21, 32, 54, 35, RED[1])
    for x in range(24, 54, 6): px(im, x, 30, RED[0]); px(im, x, 29, RED[3])
    rect(im, 27, 22, 33, 27, STEEL[0]); rect(im, 28, 23, 32, 26, STEEL[2]); rect(im, 28, 24, 32, 24, STEEL[1]); rect(im, 28, 26, 32, 26, STEEL[1])
    # la cabina abierta: el asiento (el piloto se dibuja aparte, detrás del borde)
    rect(im, 40, 15, 56, 24, (0, 0, 0, 0)); rect(im, 40, 25, 55, 25, RED[0]); rect(im, 54, 14, 56, 26, RED[0]); rect(im, 55, 15, 55, 25, RED[2])
    # el faldón de lona, con remiendos
    for y in range(37, 47):
        k = min(3, (y - 37) // 2)
        rect(im, 17 - k, y, 56 + k, y, CANVAS[0]); rect(im, 18 - k, y, 55 + k, y, CANVAS[2] if y < 43 else CANVAS[1])
    rect(im, 16, 38, 57, 38, CANVAS[3])
    for x in range(20, 56, 8): rect(im, x, 39, x, 46, CANVAS[1])
    rect(im, 30, 40, 36, 44, SAND[1]); rect(im, 31, 41, 35, 43, SAND[2])
    rect(im, 14, 47, 59, 47, CANVAS[0])
    # el ventilador, casi de frente: aro, aspas, buje y jaula
    cx, cy, rx, ry = 13, 25, 12, 17
    ellipse(im, cx, cy, rx + 0.6, ry + 0.6, [STEEL[0], STEEL[1], STEEL[2], STEEL[3]])
    for y in range(FH):
        for x in range(30):
            dx, dy = (x + .5 - cx) / (rx - 2.2), (y + .5 - cy) / (ry - 2.2)
            d = dx * dx + dy * dy
            if d < 1:
                import math
                a = (math.degrees(math.atan2(dy, dx)) + spin + d * 40) % 90
                if hot: c = HOT[2] if a < 40 else (HOT[1] if a < 62 else HOT[0])
                else: c = STEEL[3] if a < 14 else (STEEL[2] if a < 40 else STEEL[0])
                px(im, x, y, c)
    if not hot:                                                       # la jaula cerrada
        for y in range(cy - 14, cy + 15, 4):
            half = int((rx - 2) * max(0, 1 - ((y - cy) / float(ry - 2)) ** 2) ** .5)
            rect(im, cx - half, y, cx + half - 1, y, STEEL[1])
    ellipse(im, cx, cy, 3.4, 4.2, HOT if hot else RED)
    return im


def with_pilot(im):
    p = Image.open(os.path.join(ROOT, 'assets/images/bosses/netcopter/pilot-Sheet.png')).convert('RGBA').crop((0, 0, 9, 16))
    out = new(FW, FH); out.alpha_composite(p, (43, 10)); out.alpha_composite(im)
    return out


def false_copy(im):
    """como los espejismos: más clara, sin sombras y temblando (filas de 2 en 2 px corridas)"""
    import math
    out = new(FW + 4, FH)
    for y in range(FH):
        off = 2 + int(round(math.sin(y // 2 * 0.9) * 1.4))
        for x in range(FW):
            c = im.getpixel((x, y))
            if c[3]:
                m = [min(255, int(v * 0.74 + w * 0.3)) for v, w in zip(c[:3], (236, 210, 160))]
                out.putpixel((x + off, y), (m[0], m[1], m[2], 255))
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
        cv.alpha_composite(up(with_pilot(machine(spin=30))), (860, 330)); cv.alpha_composite(hero, (250, 300))
        import random
        r = random.Random(4); veil = Image.new('RGBA', cv.size, (222, 180, 110, 96))
        for _ in range(900):
            x, y, n = r.randrange(1280), r.randrange(165) * 4, 20 + r.randrange(90)
            veil.paste(r.choice([(250, 222, 150, 150), (194, 140, 74, 130), (158, 104, 52, 90)]), (x, y, x + n, y + 4))
        cv.alpha_composite(veil)
        for (x, y) in ((760, 420), (560, 350), (420, 470)):
            b = new(10, 10); ellipse(b, 5, 5, 4.6, 4.6, SAND); cv.alpha_composite(up(b), (x, y))
    else:
        real, fake = with_pilot(machine(hot=True, worn=True)), false_copy(with_pilot(machine(hot=True, worn=True)))
        cv.alpha_composite(up(fake), (850, 30)); cv.alpha_composite(up(real), (870, 350))
        cv.alpha_composite(up(fake).transpose(Image.FLIP_LEFT_RIGHT), (20, 350)); cv.alpha_composite(hero, (560, 330))
    return cv


def main():
    os.makedirs(OUT, exist_ok=True)
    out = Image.new('RGB', (1280, 720 * 2 + 340), (32, 36, 42))
    for i, im in enumerate((with_pilot(machine()), with_pilot(machine(hot=True)), with_pilot(machine(hot=True, worn=True)), false_copy(with_pilot(machine(hot=True))))):
        b = up(im, 5); out.paste(b, (10 + i * 318, 50), b)
        D.J.label(out, ('normal', 'enfriando: abierto', 'fase 2', 'espejismo')[i], (14 + i * 318, 14), 12)
    for i, k in enumerate(('blow', 'copies')):
        out.paste(scene(k).convert('RGB'), (0, 340 + i * 720))
        D.J.label(out, ('1. sopla: empuja y tapa', '2. se posa la arena: cual es?')[i], (16, 350 + i * 720), 16)
    p = os.path.join(OUT, 'vista_previa.png'); out.save(p); print('vista previa:', p)


if __name__ == '__main__':
    main()
