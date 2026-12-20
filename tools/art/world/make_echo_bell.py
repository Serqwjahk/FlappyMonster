#!/usr/bin/env python3
"""LA CAMPANA DEL ECO (`echobell`, el Templo del Eco; docs/design/progression-ideas.md § 7): una campana de bronce colgada
de un arco de piedra del templo. 3 cuadros de 16x20 en fila: quieta, balanceada a la izquierda y a la derecha (escucha /
suena). Pixel art de rectángulos duros, sin rotar nada.

    python3 tools/art/world/make_echo_bell.py [--apply]     (sin --apply: vista previa en FlappyMonster_pruebas)
"""
import os, sys
from PIL import Image
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
OUT = os.path.join(ROOT, 'assets/images/mechanisms/echobell/bell-Sheet.png')
PREV = os.path.expanduser('~/FlappyMonster_pruebas/campana_eco/vista_previa.png')
W, H = 16, 20
OUTL = (28, 20, 18, 255)
STONE, STONE_D, STONE_L = (112, 100, 92, 255), (78, 68, 62, 255), (150, 138, 126, 255)
BRONZE, BRONZE_D, BRONZE_L, SHINE = (196, 136, 52, 255), (132, 84, 32, 255), (232, 184, 92, 255), (255, 236, 170, 255)
ROPE = (150, 118, 80, 255)

# La campana (9 de ancho, 9 de alto), filas de arriba abajo: (desde x, hasta x) relativo a su centro
BELL = [(-1, 1), (-2, 2), (-2, 2), (-3, 3), (-3, 3), (-3, 3), (-4, 4), (-4, 4), (-4, 4)]


def frame(shift):
    im = Image.new('RGBA', (W, H))
    px = im.putpixel
    # el arco: dos postes y la viga
    for x0 in (0, 13):
        for y in range(2, H):
            for x in range(x0, x0 + 3):
                c = STONE_L if x == x0 else (STONE_D if x == x0 + 2 else STONE)
                if y in (7, 13): c = STONE_D                           # (juntas de los sillares)
                px((x, y), c)
            px((x0 - 1 if x0 else 0, y), OUTL) if x0 else None
    for y in range(0, 3):
        for x in range(0, W):
            px((x, y), STONE_L if y == 0 else (STONE_D if y == 2 else STONE))
    for x in range(W): px((x, H - 1), OUTL)                            # (la base)
    # la cuerda y la campana, desplazadas `shift` px (balanceo)
    cx = 8 + shift
    for y in (3, 4): px((8 + (shift if y == 4 else 0) // 2, y), ROPE)
    top = 5
    for i, (a, b) in enumerate(BELL):
        y = top + i
        for x in range(cx + a, cx + b):
            c = BRONZE
            if x == cx + a: c = BRONZE_L
            elif x >= cx + b - 2: c = BRONZE_D
            px((x, y), c)
        px((cx + a - 1, y), OUTL); px((cx + b, y), OUTL)
    for x in range(cx - 5, cx + 5): px((x, top + len(BELL)), OUTL)       # (el borde de abajo)
    for x in range(cx - 4, cx + 4): px((x, top + len(BELL) - 1), BRONZE_D)
    px((cx - 1, top + 2), SHINE); px((cx - 2, top + 4), SHINE)
    px((cx - 1, top - 1), OUTL); px((cx, top - 1), OUTL)
    # el badajo
    px((cx - shift - 1 if shift else cx - 1, top + len(BELL) + 1), OUTL)
    return im


def build():
    sheet = Image.new('RGBA', (W * 3, H))
    for i, s in enumerate((0, -2, 2)): sheet.paste(frame(s), (i * W, 0))
    return sheet


if __name__ == '__main__':
    im = build()
    if '--apply' in sys.argv:
        os.makedirs(os.path.dirname(OUT), exist_ok=True); im.save(OUT); print('  ' + OUT)
    os.makedirs(os.path.dirname(PREV), exist_ok=True)
    im.resize((im.width * 8, im.height * 8), Image.NEAREST).save(PREV); print('  ' + PREV)
