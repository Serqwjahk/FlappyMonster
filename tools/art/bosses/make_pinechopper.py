#!/usr/bin/env python3
# tools/art/bosses/make_pinechopper.py — CONCEPTO del Talapinos (jefe de la Taiga, campaña Flappy;
# docs/design/flappy-plan-8-pine-chopper.md, pendiente de aprobar). Un aserradero que anda: una cabaña de troncos sobre dos ZANCOS que
# se estiran, una SIERRA enorme delante, la boca de la CALDERA abierta arriba (ahí le cae la nieve), una pila de troncos detrás y
# el Monstruo Malvado al mando. En la fase 2 tapa la caldera con el PARAGUAS que nunca pagó al mercader.
# Arte a ×6, mirando a la IZQUIERDA. De momento SOLO la vista previa (no escribe nada en assets/):
#   ~/.venvs/fm-music/bin/python tools/art/bosses/make_pinechopper.py → ~/FlappyMonster_pruebas/talapinos/vista_previa.png
import math, os, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..', 'world'))
_argv, sys.argv = sys.argv, sys.argv[:1]
import make_netcopter as N
import make_taiga_sky as S
sys.argv = _argv
hx, new, rect, px, ellipse = N.hx, N.new, N.rect, N.px, N.ellipse
J, up = S.J, S.J.up
OUT = os.path.expanduser('~/FlappyMonster_pruebas/talapinos')

# contorno, sombra, medio, luz
WOOD = [hx(c) for c in ('2a1a16', '6a4030', '98603e', 'c48a58')]
CUT = [hx(c) for c in ('6a4030', 'c08c52', 'e4bc7c', 'f6dca4')]       # la madera cortada (testas)
RED = [hx(c) for c in ('2a1214', '6e2c2c', 'a8443a', 'd87856')]        # la chapa del Monstruo Malvado
STEEL = [hx(c) for c in ('1c2026', '5a6474', '98a4b4', 'd8e0e8')]
HOT = [hx(c) for c in ('5a140a', 'c83214', 'ff7a28', 'ffe08a')]
SNOW = [hx(c) for c in ('26223a', '96b2d6', 'd0e0f2', 'ffffff')]
UMB = [hx(c) for c in ('1a1428', '3a2c5a', '5c4488', '8a6cb8')]
FW, FH = 64, 50
STILTS = (27, 47)                                                      # x de cada zanco en el cuadro


def disc(im, cx, cy, r, spin):
    """la sierra: dientes, disco de acero y buje rojo"""
    for y in range(im.height):
        for x in range(im.width):
            dx, dy = x + .5 - cx, y + .5 - cy
            d, a = math.hypot(dx, dy), (math.degrees(math.atan2(dy, dx)) + spin) % 360
            edge = r - 2.6 * ((a % 30) / 30.0)
            if d < edge: px(im, x, y, STEEL[0] if d > edge - 1 else (STEEL[3] if (a + d * 3) % 120 < 24 else STEEL[1] if d > r - 4.6 else STEEL[2]))
    ellipse(im, cx, cy, 3.4, 3.4, RED)


def machine(spin=0, state=None, worn=False):
    """state: None | 'jam' (atascada de nieve) | 'umbrella' (fase 2: la caldera tapada)"""
    im = new(FW, FH)
    # la pila de troncos, detrás
    for (cx, cy) in ((57, 38), (57, 30), (57, 22)): ellipse(im, cx, cy, 4.6, 4.6, CUT); px(im, cx, cy, CUT[0]); px(im, cx - 1, cy, CUT[0])
    # la cabaña: troncos tumbados
    for i in range(5):
        y = 20 + i * 5
        rect(im, 22, y, 53, y + 4, WOOD[0]); rect(im, 22, y, 53, y + 3, WOOD[2]); rect(im, 22, y, 53, y, WOOD[3]); rect(im, 22, y + 3, 53, y + 3, WOOD[1])
        ellipse(im, 22, y + 2, 2.4, 2.4, CUT)
    rect(im, 21, 45, 55, 47, RED[0]); rect(im, 22, 45, 54, 46, RED[2]); rect(im, 22, 45, 54, 45, RED[3])       # el bastidor
    # la puerta de la caldera
    ellipse(im, 34, 33, 5.4, 5.4, STEEL)
    ellipse(im, 34, 33, 3.4, 3.4, SNOW if state == 'jam' else HOT)
    # la boca de la caldera, arriba: un embudo de chapa
    for i in range(9):
        rect(im, 25 + i // 3, 11 + i, 41 - i // 3, 11 + i, RED[0]); rect(im, 26 + i // 3, 11 + i, 40 - i // 3, 11 + i, RED[2])
        px(im, 26 + i // 3, 11 + i, RED[3]); rect(im, 38 - i // 3, 11 + i, 40 - i // 3, 11 + i, RED[1])
    rect(im, 24, 9, 42, 11, RED[0]); rect(im, 25, 10, 41, 10, HOT[2] if state != 'jam' else SNOW[2])
    if state == 'jam':
        for (cx, cy, rx, ry) in ((33, 8, 9.5, 5), (29, 6, 5, 4), (37, 6, 5, 3.6)): ellipse(im, cx, cy, rx, ry, [SNOW[1], SNOW[1], SNOW[2], SNOW[3]])
        for (x, n) in ((26, 5), (30, 3), (39, 6)): rect(im, x, 11, x + 1, 11 + n, SNOW[2])
    if state == 'umbrella':
        rect(im, 33, 2, 33, 12, WOOD[0])
        for x in range(20, 48):
            h = int(9 * max(0, 1 - ((x - 33.5) / 14.5) ** 2) ** .5)
            low = 7 + (0 if (x - 20) % 7 in (0, 6) else -1)
            for y in range(7 - h, low + 1): px(im, x, max(0, y), UMB[0] if y in (7 - h, low) else UMB[3] if (x - 20) // 7 == 1 else UMB[1] if (x - 20) // 7 == 3 else UMB[2])
        rect(im, 37, 3, 40, 5, N.PATCH[1])
    if worn: rect(im, 46, 26, 46, 37, WOOD[0]); px(im, 47, 31, WOOD[0]); px(im, 45, 34, WOOD[0]); rect(im, 27, 14, 29, 14, RED[0])
    # el asiento
    rect(im, 43, 14, 54, 19, (0, 0, 0, 0)); rect(im, 53, 12, 54, 20, RED[0]); rect(im, 43, 19, 54, 20, RED[0])
    # el brazo y la sierra
    rect(im, 12, 27, 24, 31, STEEL[0]); rect(im, 12, 28, 24, 30, STEEL[1]); rect(im, 12, 28, 24, 28, STEEL[2])
    disc(im, 13, 29, 13, spin)
    if state == 'jam': ellipse(im, 11, 18, 8, 3, [SNOW[1], SNOW[1], SNOW[2], SNOW[3]])
    return im


def with_pilot(im, pose=0):
    p = Image.open(os.path.join(ROOT, 'assets/images/bosses/netcopter/pilot-Sheet.png')).convert('RGBA').crop((pose * 9, 0, pose * 9 + 9, 16))
    out = new(FW, FH); out.alpha_composite(p, (44, 4)); out.alpha_composite(im)
    return out


def stilts(h, phase=0):
    """los zancos, de `h` px de arte: dos troncos con abrazaderas y raquetas de nieve"""
    im = new(FW, h)
    for i, x in enumerate(STILTS):
        lift = 5 if phase == i + 1 else 0
        rect(im, x - 2, 0, x + 2, h - 3 - lift, WOOD[0]); rect(im, x - 1, 0, x + 1, h - 3 - lift, WOOD[2]); rect(im, x - 1, 0, x - 1, h - 3 - lift, WOOD[3])
        for y in range(4, h - 6 - lift, 9): rect(im, x - 2, y, x + 2, y + 1, STEEL[1])
        rect(im, x - 7, h - 3 - lift, x + 5, h - 1 - lift, WOOD[0]); rect(im, x - 6, h - 2 - lift, x + 4, h - 2 - lift, CUT[1])
    return im


FLOOR = 672


def put(cv, x, y, phase=0, flip=False, pose=0, **kw):
    """la máquina con el centro del cuerpo en x, y (px); los zancos llegan al suelo"""
    body = up(with_pilot(machine(**kw), pose), 6)
    top = y - 150
    n = (FLOOR + 12 - (top + 47 * 6)) // 6
    legs = up(stilts(max(4, n), phase), 6)
    if flip: body, legs = (i.transpose(Image.FLIP_LEFT_RIGHT) for i in (body, legs))
    cv.alpha_composite(legs, (x - 192, top + 47 * 6)); cv.alpha_composite(body, (x - 192, max(0, top)), (0, max(0, -top)))


def flakes(cv, x0, y0, x1, y1, n, seed):
    import random
    r = random.Random(seed)
    for _ in range(n):
        x, y, k = r.randrange(x0, x1) // 4 * 4, r.randrange(y0, y1) // 4 * 4, r.choice((4, 4, 8))
        cv.paste((255, 255, 255, 255), (x, y, x + k, y + k))


def scene(kind, grads, layers):
    cv = S.background('day', grads, layers, camX=640)
    body, under = S.D.tile('pillar_taiga'), S.D.tile('pillar_taiga_under')
    br = [up(S.fl('snowbranch-Sheet.png').crop((k * 32, 0, k * 32 + 32, 16)), 4) for k in (0, 1)]
    empty = {'logs': (), 'saw': (), 'jam': (0,), 'umbrella': ()}[kind]
    for i, (x, side) in enumerate(((352, 1), (864, -1))):                    # los dos pinos que cuelgan, cada uno con su rama
        cv.alpha_composite(body, (x, -40)); cv.alpha_composite(under, (x, 24))
        b = br[1 if i in empty else 0]
        cv.alpha_composite(b.transpose(Image.FLIP_LEFT_RIGHT) if side > 0 else b, (x + 64 if side > 0 else x - 128, 8))
    hero = up(Image.open(os.path.join(ROOT, 'assets/images/player/monstrito1.png')).convert('RGBA'), 6)
    log = up(S.fl('falllog-Sheet.png').crop((0, 0, 28, 10)), 4)
    clump = up(S.fl('snowclump-Sheet.png').crop((0, 0, 24, 12)), 4)
    if kind == 'logs':
        put(cv, 1060, 330)
        for (x, y) in ((620, 90), (420, 250), (180, 60)): cv.alpha_composite(log, (x, y))
        for x in (620, 420, 180):                                           # dónde van a caer
            for k in range(0, 112, 16): cv.paste((250, 176, 52, 255), (x + k, 648, x + k + 8, 656))
        cv.alpha_composite(hero, (300, 380))
    elif kind == 'saw':
        put(cv, 900, 400, phase=1, spin=14)
        for k in range(0, 700, 32): cv.paste((255, 122, 40, 255), (k, 420, k + 16, 424))
        for (x, y) in ((690, 380), (676, 450), (704, 480), (666, 412)): cv.paste((255, 224, 138, 255), (x, y, x + 12, y + 4))
        cv.alpha_composite(hero, (470, 200))
    elif kind == 'jam':
        put(cv, 500, 420, state='jam', pose=3)
        flakes(cv, 400, 120, 640, 330, 40, 3)
        cv.alpha_composite(hero, (130, 260))
    else:
        put(cv, 780, 420, state='umbrella', worn=True)
        cv.alpha_composite(clump, (760, 120)); flakes(cv, 660, 200, 900, 260, 30, 5)
        cv.alpha_composite(hero, (520, 150))
    S.snowfloor(cv)
    return cv


def main():
    os.makedirs(OUT, exist_ok=True)
    grads, layers = S.build()
    out = Image.new('RGB', (1280, 360 + 720 * 4), (32, 36, 42))
    for i, (kw, pose, name) in enumerate((({}, 0, 'normal'), ({'state': 'jam'}, 3, 'atascado: ahora'), ({'state': 'umbrella', 'worn': True}, 0, 'fase 2: el paraguas'))):
        b = up(with_pilot(machine(**kw), pose), 6); out.paste(b, (20 + i * 420, 50), b)
        J.label(out, name, (24 + i * 420, 14), 12)
    for i, (k, name) in enumerate((('logs', '1. lanza troncos: caen de arriba'), ('saw', '2. sierra: cruza a tu altura'),
                                   ('jam', '3. sueltale una rama encima: se atasca'), ('umbrella', '4. fase 2: con paraguas la nieve resbala'))):
        out.paste(scene(k, grads, layers).convert('RGB'), (0, 360 + i * 720)); J.label(out, name, (16, 370 + i * 720), 16)
    p = os.path.join(OUT, 'vista_previa.png'); out.save(p); print('vista previa:', p)


if __name__ == '__main__':
    main()
