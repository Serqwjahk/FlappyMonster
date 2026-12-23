#!/usr/bin/env python3
# tools/art/bosses/make_pinechopper.py — el Talapinos (jefe de la Taiga, campaña Flappy; docs/design/flappy-plan-8-pine-chopper.md,
# concepto aprobado por el usuario el 2026-12-23). Un aserradero que anda: una cabaña de troncos sobre dos ZANCOS que se estiran, una
# SIERRA enorme delante, la boca de la CALDERA abierta arriba (ahí le cae la nieve), troncos detrás y el Monstruo Malvado al mando.
# En la fase 2 tapa la caldera con el PARAGUAS que nunca pagó al mercader. Arte a ×6, mirando a la IZQUIERDA; el juego lo pone en espejo.
#   ~/.venvs/fm-music/bin/python tools/art/bosses/make_pinechopper.py          → ~/FlappyMonster_pruebas/talapinos/vista_previa.png
#   … --apply                                                                  → assets/images/bosses/pinechopper/
# Anclas (arte, en el cuadro de la máquina 52x40; su centro (26, 20) = la entidad): la sierra (saw-Sheet, 23x23) con su esquina en
# (0, 12); la boca de la caldera en x 19..34, y 7..16; el paraguas (28x15) con su esquina en (13, -8), DETRÁS de la boca; el piloto (9x16, el
# del Redcóptero) con su esquina en (36, 1), DETRÁS del asiento; los zancos (stilt.png, 5x9, se repite hacia abajo) en x 22 y 40 desde
# y 38, con su raqueta (foot.png, 13x3) al final.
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
hx, new, rect, px, ellipse, sheet = N.hx, N.new, N.rect, N.px, N.ellipse, N.sheet
J, up = S.J, S.J.up
# contorno, sombra, medio, luz
WOOD = [hx(c) for c in ('2a1a16', '6a4030', '98603e', 'c48a58')]
CUT = [hx(c) for c in ('6a4030', 'c08c52', 'e4bc7c', 'f6dca4')]       # la madera cortada (testas)
RED = [hx(c) for c in ('2a1214', '6e2c2c', 'a8443a', 'd87856')]        # la chapa del Monstruo Malvado
STEEL = [hx(c) for c in ('1c2026', '5a6474', '98a4b4', 'd8e0e8')]
HOT = [hx(c) for c in ('5a140a', 'c83214', 'ff7a28', 'ffe08a')]
SNOW = [hx(c) for c in ('26223a', '96b2d6', 'd0e0f2', 'ffffff')]
UMB = [hx(c) for c in ('1a1428', '3a2c5a', '5c4488', '8a6cb8')]
FW, FH = 52, 40
SAW_AT, PILOT_AT, UMB_AT, STILTS = (0, 12), (36, 1), (13, -8), (22, 40)
OUT = os.path.expanduser('~/FlappyMonster_pruebas/talapinos')
DEST = os.path.join(ROOT, 'assets', 'images', 'bosses', 'pinechopper')


def saw(spin=0, snow=False):
    """dientes, disco de acero y buje rojo (23x23)"""
    im = new(23, 23)
    c, r = 11.5, 11.4
    for y in range(23):
        for x in range(23):
            dx, dy = x + .5 - c, y + .5 - c
            d, a = math.hypot(dx, dy), (math.degrees(math.atan2(dy, dx)) + spin) % 360
            edge = r - 2.4 * ((a % 36) / 36.0)
            if d < edge: px(im, x, y, STEEL[0] if d > edge - 1 else (STEEL[3] if (a + d * 3) % 120 < 24 else STEEL[1] if d > r - 4.4 else STEEL[2]))
    ellipse(im, c, c, 3.2, 3.2, RED)
    if snow: ellipse(im, 11, 3, 7, 2.6, [SNOW[1], SNOW[1], SNOW[2], SNOW[3]])
    return im


def machine(worn=False, jam=False):
    """sin la sierra, el paraguas ni el piloto"""
    im = new(FW, FH)
    for cy in (32, 24): ellipse(im, 47, cy, 4.4, 4.4, CUT); px(im, 47, cy, CUT[0]); px(im, 46, cy, CUT[0])       # los troncos, detrás
    for i in range(4):                                                                                       # la cabaña: troncos tumbados
        y = 17 + i * 5
        rect(im, 18, y, 44, y + 4, WOOD[0]); rect(im, 18, y, 44, y + 3, WOOD[2]); rect(im, 18, y, 44, y, WOOD[3]); rect(im, 18, y + 3, 44, y + 3, WOOD[1])
        ellipse(im, 18, y + 2, 2.4, 2.4, CUT)
    rect(im, 16, 36, 46, 38, RED[0]); rect(im, 17, 36, 45, 37, RED[2]); rect(im, 17, 36, 45, 36, RED[3])               # el bastidor
    ellipse(im, 30, 27, 5, 5, STEEL); ellipse(im, 30, 27, 3.2, 3.2, SNOW if jam else HOT)                              # la puerta de la caldera
    for i in range(8):                                                                                       # su boca: un embudo de chapa
        a, b, y = 20 + i // 3, 33 - i // 3, 9 + i
        rect(im, a - 1, y, b + 1, y, RED[0]); rect(im, a, y, b, y, RED[2]); px(im, a, y, RED[3]); rect(im, b - 2, y, b, y, RED[1])
    rect(im, 18, 7, 35, 9, RED[0]); rect(im, 19, 8, 34, 8, SNOW[2] if jam else HOT[2])
    if worn:                                                                                                 # fase 2: rajas
        for (x, y) in ((40, 22), (40, 23), (39, 24), (40, 25), (41, 26), (40, 27), (40, 28), (39, 29), (22, 11), (23, 12), (23, 13), (24, 14)): px(im, x, y, WOOD[0])
    if jam:
        for (cx, cy, rx, ry) in ((26, 6, 8.5, 4), (23, 4, 4.6, 3.4), (30, 4, 4.4, 3.2)): ellipse(im, cx, cy, rx, ry, [SNOW[1], SNOW[1], SNOW[2], SNOW[3]])
        for (x, n) in ((19, 4), (24, 3), (32, 5)): rect(im, x, 9, x + 1, 9 + n, SNOW[2])
    rect(im, 36, 16, 45, 17, RED[0]); rect(im, 45, 9, 46, 17, RED[0]); px(im, 45, 9, RED[2])                       # el asiento
    rect(im, 10, 21, 19, 25, STEEL[0]); rect(im, 10, 22, 19, 24, STEEL[1]); rect(im, 10, 22, 19, 22, STEEL[2])           # el brazo de la sierra
    return im


def umbrella(broken=False):
    """28x15, el mango abajo; `broken` = vuelto del revés"""
    im = new(28, 15)
    rect(im, 13, 6 if not broken else 8, 14, 14, WOOD[0]); rect(im, 13, 7 if not broken else 9, 13, 14, WOOD[3])
    for x in range(28):
        k = max(0, 1 - ((x - 13.5) / 13.8) ** 2) ** .5
        if not broken:
            h, low = int(8 * k), 8 - (0 if x % 7 in (0, 6) else 1)
            a, b = 8 - h, low
        else:
            b = 5 + int(5 * k); a = b - (1 if x % 7 in (0, 6) else 2)
        for y in range(a, b + 1): px(im, x, y, UMB[0] if y in (a, b) else UMB[3] if x // 7 == 1 else UMB[1] if x // 7 == 3 else UMB[2])
    if not broken: rect(im, 17, 2, 20, 4, N.PATCH[1]); px(im, 17, 2, N.PATCH[2])
    return im


def stilt():
    im = new(5, 9)
    rect(im, 0, 0, 4, 8, WOOD[0]); rect(im, 1, 0, 3, 8, WOOD[2]); rect(im, 1, 0, 1, 8, WOOD[3]); rect(im, 0, 3, 4, 4, STEEL[1])
    return im


def foot():
    im = new(13, 3)
    rect(im, 0, 0, 12, 2, WOOD[0]); rect(im, 1, 1, 11, 1, CUT[1])
    return im


def parts():
    im = new(64, 16)
    p = new(16, 16); ellipse(p, 8, 8, 6, 6, CUT); px(p, 8, 8, CUT[0]); px(p, 7, 8, CUT[0]); im.alpha_composite(p, (0, 0))     # 0 un tronco, de punta
    p = new(16, 16); p.alpha_composite(machine().crop((18, 7, 34, 17)), (0, 3)); im.alpha_composite(p, (16, 0))              # 1 la boca de la caldera
    p = new(16, 16); rect(p, 1, 5, 14, 10, WOOD[0]); rect(p, 2, 6, 13, 9, WOOD[2]); rect(p, 2, 6, 13, 6, WOOD[3]); im.alpha_composite(p, (32, 0))
    p = new(16, 16); p.alpha_composite(saw().crop((0, 0, 12, 12)), (2, 2)); im.alpha_composite(p, (48, 0))                  # 3 un cuarto de sierra
    return im


def flee(k):
    """se va flotando, colgado del paraguas (36x30)"""
    im = new(36, 30)
    im.alpha_composite(N.pilot('pedal1' if k == 0 else 'pedal2'), (14, 14))
    im.alpha_composite(umbrella(), (5, 1 + k))
    return im


def build():
    return {
        'machine-Sheet.png': sheet([machine(), machine(True), machine(jam=True), machine(True, True)]),      # 1-2 por fase, 3-4 atascada
        'saw-Sheet.png': sheet([saw(0), saw(12), saw(24), saw(0, True)]),                                    # 1-3 gira, 4 parada, con nieve
        'umbrella-Sheet.png': sheet([umbrella(), umbrella(True)]),
        'stilt.png': stilt(), 'foot.png': foot(), 'parts.png': parts(),
        'pilot_flee-Sheet.png': sheet([flee(0), flee(1)]),
    }


def whole(worn=False, jam=False, umb=None, spin=0, pose='pedal1'):
    """entera, en un cuadro de 52x50 (10 filas más arriba: el paraguas)"""
    im = new(FW, FH + 10)
    im.alpha_composite(N.pilot(pose), (PILOT_AT[0], PILOT_AT[1] + 10))
    if umb is not None: im.alpha_composite(umbrella(umb == 'broken'), (UMB_AT[0], UMB_AT[1] + 10))
    im.alpha_composite(machine(worn, jam), (0, 10))
    im.alpha_composite(saw(spin, jam), (SAW_AT[0], SAW_AT[1] + 10))
    return im


FLOOR = 656


def put(cv, x, y, flip=False, **kw):
    """la máquina con su centro en x, y (px); los zancos llegan al suelo"""
    im = new(FW, 140)
    for sx in STILTS:
        n = (FLOOR + 12 - y) // 6 + 20
        for k in range(48, n + 10, 9): im.alpha_composite(stilt(), (sx - 2, k))
        rect(im, 0, n + 10, FW - 1, 139, (0, 0, 0, 0))
    for sx in STILTS: im.alpha_composite(foot(), (max(0, sx - 6), min(137, (FLOOR + 12 - y) // 6 + 27)))
    im.alpha_composite(whole(**kw), (0, 0))
    b = up(im, 6)
    if flip: b = b.transpose(Image.FLIP_LEFT_RIGHT)
    top = y - 180
    cv.alpha_composite(b, (x - 156, max(0, top)), (0, max(0, -top)))


def scene(kind, grads, layers):
    cv = S.background('day', grads, layers, camX=640)
    body, under = S.D.tile('pillar_taiga'), S.D.tile('pillar_taiga_under')
    br = [up(S.fl('snowbranch-Sheet.png').crop((k * 32, 0, k * 32 + 32, 16)), 4) for k in (0, 1)]
    for i, (x, side) in enumerate(((448, -1), (768, 1))):                    # los dos pinos que cuelgan, cada uno con su rama hacia fuera
        cv.alpha_composite(body, (x, -64)); cv.alpha_composite(under, (x, 0))
        b = br[1 if kind == 'jam' and i == 0 else 0]
        cv.alpha_composite(b.transpose(Image.FLIP_LEFT_RIGHT) if side > 0 else b, (x + 64 if side > 0 else x - 128, 0))
    hero = up(Image.open(os.path.join(ROOT, 'assets/images/player/monstrito1.png')).convert('RGBA'), 6)
    if kind == 'saw':
        put(cv, 900, 400, spin=14)
        for k in range(0, 720, 32): cv.paste((255, 122, 40, 255), (k, 420, k + 16, 424))
        cv.alpha_composite(hero, (470, 160))
    elif kind == 'jam':
        put(cv, 400, 420, jam=True, pose='hurt'); cv.alpha_composite(hero, (100, 260))
    else:
        put(cv, 780, 420, worn=True, umb='open'); cv.alpha_composite(hero, (520, 150))
    S.snowfloor(cv)
    return cv


def main():
    os.makedirs(OUT, exist_ok=True)
    files = build()
    grads, layers = S.build()
    out = Image.new('RGB', (1280, 400 + 720 * 3), (32, 36, 42))
    for i, (kw, name) in enumerate((({}, 'normal'), ({'jam': True, 'pose': 'hurt'}, 'atascado: ahora'), ({'worn': True, 'umb': 'open'}, 'fase 2'), ({'worn': True, 'umb': 'broken'}, 'paraguas roto'))):
        b = up(whole(**kw), 5); out.paste(b, (20 + i * 310, 40), b); J.label(out, name, (24 + i * 310, 14), 12)
    x = 20
    for n in ('saw-Sheet.png', 'umbrella-Sheet.png', 'stilt.png', 'foot.png', 'parts.png', 'pilot_flee-Sheet.png'):
        b = up(files[n], 3); out.paste(b, (x, 300), b); x += b.width + 16
    for i, (k, name) in enumerate((('saw', '1. sierra: cruza a tu altura'), ('jam', '2. sueltale una rama encima: se atasca'), ('umbrella', '3. fase 2: con paraguas la nieve resbala'))):
        out.paste(scene(k, grads, layers).convert('RGB'), (0, 400 + i * 720)); J.label(out, name, (16, 410 + i * 720), 16)
    p = os.path.join(OUT, 'vista_previa.png'); out.save(p); print('vista previa:', p)
    if '--apply' in sys.argv:
        os.makedirs(DEST, exist_ok=True)
        for n, im in files.items(): im.save(os.path.join(DEST, n)); print('  ', os.path.relpath(os.path.join(DEST, n), ROOT), im.size)


if __name__ == '__main__':
    main()
