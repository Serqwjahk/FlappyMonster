#!/usr/bin/env python3
# tools/art/bosses/make_mirror_phase2.py
# LA FASE 2 DEL ESPEJO (docs/design/mirror-phase-2.md): lo que se ve de su poder nuevo.
#   orbit_shard-Sheet.png  los 8 fragmentos que le giran alrededor (y vuela, se clavan, vuelven): 8 cuadros de 8x12 en
#                          la fila de arriba (cristal claro con el brillo de color de cada uno) y los mismos en blanco
#                          en la de abajo (el parpadeo al apuntar). A 1x: el juego los dibuja a x4.
#   p2_aura.png            el halo detrás de su cuerpo (40x40, blanco con alfa en escalones y un tramado: se tiñe al
#                          dibujar con el color del fragmento que toque)
# Sin --apply: la hoja en ~/FlappyMonster_pruebas/espejo_fase2/vista_previa.png. --apply escribe los PNG en
# assets/images/bosses/mirror/ (ninguno está retocado a mano: se pueden regenerar).
#   Desde la raíz:  python3 tools/art/bosses/make_mirror_phase2.py [--apply]
import os, sys, math
from PIL import Image

OUT = 'assets/images/bosses/mirror'
PREV = os.path.expanduser('~/FlappyMonster_pruebas/espejo_fase2')


def rgb(h, a=255): return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


CLEAR = (0, 0, 0, 0)
# los colores de los ocho fragmentos (uno por jefe de la historia: oro, coral, verde, ámbar, hielo, violeta, lava, cian)
GLINT = [rgb(c) for c in ('ffd54a', 'ff7a6a', '6fe07a', 'ffb03a', 'a8e8ff', 'c08cff', 'ff5a3a', '5ae0e0')]
EDGE = rgb('e8f6ff')            # el filo del cristal
BODY = rgb('9cc8e8')            # el cristal
DARK = rgb('3a5a8a')            # su sombra
# las formas: un fragmento alargado e inclinado, con variaciones (filas de 12, columnas de 8; '#' filo, '+' cristal,
# '-' sombra, '*' brillo de color)
SHAPES = [
    ["   #    ", "  #+#   ", "  #++#  ", " #+*+#  ", " #++-#  ", "#++*+-# ", "#+++--# ", " #+--#  ", " #+-#   ", "  #-#   ", "  ##    ", "        "],
    ["    #   ", "   #+#  ", "  #++#  ", "  #+*+# ", " #++++# ", " #+*+-# ", "#+++--# ", "#++--#  ", " #+-#   ", " #-#    ", " ##     ", "        "],
    ["  ##    ", "  #+#   ", " #++#   ", " #+*+#  ", "#+++-#  ", "#+*+--# ", " #++--# ", " #++-#  ", "  #+-#  ", "  #-#   ", "   ##   ", "        "],
    ["   ##   ", "  #++#  ", "  #+*#  ", " #+++#  ", " #+*-#  ", "#+++-#  ", "#++--#  ", " #+--#  ", " #+-#   ", "  #-#   ", "  #     ", "        "],
]
COL = {'#': EDGE, '+': BODY, '-': DARK}


def shard(i, flash=False):
    im = Image.new('RGBA', (8, 12), CLEAR)
    for y, row in enumerate(SHAPES[i % len(SHAPES)]):
        for x, ch in enumerate(row):
            if ch == ' ': continue
            c = GLINT[i] if ch == '*' else COL[ch]
            if flash: c = rgb('ffffff') if ch != '-' else rgb('d8f0ff')
            im.putpixel((x, y), c)
    return im


def sheet():
    im = Image.new('RGBA', (64, 24), CLEAR)
    for i in range(8):
        im.alpha_composite(shard(i), (i * 8, 0))
        im.alpha_composite(shard(i, True), (i * 8, 12))
    return im


def aura():
    """halo: anillos de alfa en escalones (pixel art, sin degradado suave) con un tramado entre escalones"""
    n = 40
    im = Image.new('RGBA', (n, n), CLEAR)
    c = (n - 1) / 2
    for y in range(n):
        for x in range(n):
            d = math.sqrt((x - c) ** 2 + (y - c) ** 2) / c
            if d > 1: continue
            if d < 0.55: a = 150
            elif d < 0.72: a = 110 if (x + y) % 2 else 150
            elif d < 0.86: a = 70
            elif d < 0.95: a = 70 if (x + y) % 2 else 0
            else: a = 0
            if a: im.putpixel((x, y), (255, 255, 255, a))
    return im


def main():
    sh, au = sheet(), aura()
    os.makedirs(PREV, exist_ok=True)
    # la hoja: los ocho a x4 en un anillo alrededor del halo teñido, sobre la noche
    cv = Image.new('RGBA', (420, 300), rgb('0c1226'))
    big = au.resize((160, 160), Image.NEAREST)
    tint = Image.new('RGBA', big.size, (160, 220, 255, 0))
    tint.putalpha(big.getchannel('A'))
    cv.alpha_composite(tint, (130, 70))
    for i in range(8):
        a = i * 2 * math.pi / 8
        s4 = shard(i).resize((32, 48), Image.NEAREST)
        cv.alpha_composite(s4, (int(210 + math.cos(a) * 110 - 16), int(150 + math.sin(a) * 110 - 24)))
    for i in range(8):
        cv.alpha_composite(shard(i).resize((24, 36), Image.NEAREST), (8 + i * 30, 256))
        cv.alpha_composite(shard(i, True).resize((24, 36), Image.NEAREST), (260 + (i % 4) * 30, 8 + (i // 4) * 40))
    cv.convert('RGB').save(os.path.join(PREV, 'vista_previa.png'))
    print('vista previa:', os.path.join(PREV, 'vista_previa.png'))
    if '--apply' in sys.argv:
        os.makedirs(OUT, exist_ok=True)
        sh.save(os.path.join(OUT, 'orbit_shard-Sheet.png')); print('  escrito orbit_shard-Sheet.png')
        au.save(os.path.join(OUT, 'p2_aura.png')); print('  escrito p2_aura.png')


if __name__ == '__main__':
    main()
