#!/usr/bin/env python3
# tools/art/ui/make_clouds.py
# El BANCO DE NUBES del viaje entre zonas del mapa Flappy (src/ui/menu/Transition.lua, estilo 'travel'):
#   assets/images/ui/transition/clouds.png   288x180 (×4): borde de delante (64), cuerpo que se repite a lo ancho (160), borde
#                                            de atrás (64). Tres tonos planos: luz, cuerpo y sombra
#   ~/.venvs/fm-music/bin/python tools/art/ui/make_clouds.py            → vista previa en FlappyMonster_pruebas/tienda/
#   … --apply  escribe lo que no exista · --force  lo reescribe
import os, sys, random
from PIL import Image

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
OUT = os.path.join(REPO, 'assets/images/ui/transition/clouds.png')
PREV = os.path.expanduser('~/FlappyMonster_pruebas/tienda/nubes.png')
E, B, H = 64, 160, 180
hx = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
LIGHT, BODY, SHADE = hx('e8eef7'), hx('d4deee'), hx('b6c4dc')


def bumps(rnd, sizes, spread):
    """un contorno de bolas de arriba abajo: (y, radio, cuánto entra)"""
    out, y = [], -6
    while y < H + 12:
        r = rnd.choice(sizes); out.append((y + r // 2, r, rnd.randrange(spread))); y += int(r * 1.05)
    return out


def edge(rnd):
    """el borde de delante: tres bancos, uno tras otro — sombra, cuerpo y luz —, cada uno un contorno de bolas FUNDIDAS (sin
    contornos por dentro: es una nube, no canicas); a la derecha, todo luz"""
    im = Image.new('RGBA', (E, H), (0, 0, 0, 0)); px = im.load()
    for c, off, sizes in ((SHADE, 0, (10, 16, 22)), (BODY, 12, (9, 15, 20)), (LIGHT, 24, (8, 13, 18))):
        for cy, r, d in bumps(rnd, sizes, 5):
            x0 = off + d + sizes[-1]                       # (las grandes asoman más)
            for y in range(max(0, cy - r), min(H, cy + r + 1)):
                w = int((r * r - (y - cy) ** 2) ** 0.5 + 0.5)
                for x in range(max(0, x0 - w), E): px[x, y] = c
    return im


def body(rnd):
    """el cuerpo: luz, con jirones (unas bolas juntas de base plana) que da la vuelta a lo ancho"""
    im = Image.new('RGBA', (B, H), LIGHT); px = im.load()
    for cx, cy, k in ((30, 34, 1.0), (104, 62, 0.7), (58, 104, 0.8), (128, 128, 1.0), (24, 160, 0.65)):
        for c, dy in ((SHADE, 3), (BODY, 0)):
            for ox, r in ((-20, 8), (-8, 13), (8, 10), (20, 6)):
                ox, r = int(ox * k), max(3, int(r * k))
                for y in range(cy - r, cy + 1):
                    w = int((r * r - (y - cy) ** 2) ** 0.5 + 0.5)
                    for x in range(cx + ox - w, cx + ox + w + 1):
                        if 0 <= y + dy < H: px[x % B, y + dy] = c
    return im


def build():
    rnd = random.Random(11)
    im = Image.new('RGBA', (E + B + E, H), (0, 0, 0, 0))
    im.paste(edge(rnd), (0, 0)); im.paste(body(rnd), (E, 0))
    im.paste(edge(rnd).transpose(Image.FLIP_LEFT_RIGHT), (E + B, 0))
    return im


if __name__ == '__main__':
    im = build()
    os.makedirs(os.path.dirname(PREV), exist_ok=True)
    pv = Image.new('RGBA', im.size, hx('5a8ac0')); pv.alpha_composite(im)
    pv.resize((im.width * 4, im.height * 4), Image.NEAREST).convert('RGB').save(PREV); print('vista previa:', PREV)
    if '--apply' in sys.argv:
        if os.path.exists(OUT) and '--force' not in sys.argv: sys.exit('ya existe: no se toca (--force)')
        os.makedirs(os.path.dirname(OUT), exist_ok=True); im.save(OUT); print(OUT)
