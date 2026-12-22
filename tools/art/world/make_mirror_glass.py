#!/usr/bin/env python3
# tools/art/world/make_mirror_glass.py
# EL CRISTAL DE ESPEJO (2026-12-22, docs/design/mirror-phase-2.md): el bloque de la arena de cristal de la fase 2 del
# Espejo (tile 82 `glass`). Como el cristal del espejo flotante del jefe (Mirror drawPortal: azul noche con un brillo
# diagonal) pero en bloques: paneles con su marco claro, reflejos en diagonal y alguna grieta fina. Piel por capas
# (TileTypes.drawSkin): el cuerpo de 2x2 casillas sin costuras y el filo de luz solo en la cara de arriba al aire.
#   glass.png       cuerpo (32x32 a 1x → 128x128)
#   glass_top.png   el filo de arriba (16x16 a 1x → 64x64; solo las primeras filas)
#   glass_platform.png  la plataforma traspasable (tile 83): una losa fina del mismo cristal (16x16 a 1x; las 6 filas
#                   de arriba, como la de madera: su caja es 0,36 de casilla)
# Sin --apply: la hoja en ~/FlappyMonster_pruebas/espejo_fase2/cristal/vista_previa.png. --apply escribe los PNG
# (ninguno está retocado a mano: se pueden regenerar).   Desde la raíz:  python3 tools/art/world/make_mirror_glass.py
import os, sys
from PIL import Image

OUT = 'assets/images/world/tiles'
PREV = os.path.expanduser('~/FlappyMonster_pruebas/espejo_fase2/cristal')
X = 4


def rgb(h, a=255): return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


CLEAR = (0, 0, 0, 0)
# del más oscuro al más claro: el cristal (azul noche), el reflejo, el marco y el brillo
GL = [rgb(c) for c in ('101a38', '17244a', '22335e', '3a5a8a', '8cc4e6', 'd8f0ff')]


def canvas(w, h, fill=CLEAR): return Image.new('RGBA', (w, h), fill)


def up(im): return im.resize((im.width * X, im.height * X), Image.NEAREST)


def glass():
    """cuatro paneles de 16 (marco claro arriba-izquierda, sombra abajo-derecha), dentro azul noche con dos franjas de
    reflejo en diagonal (periodo 32: sin costuras) y una grieta fina en un panel"""
    im = canvas(32, 32, GL[1])
    for y in range(32):
        for x in range(32):
            u, v = x % 16, y % 16
            if u == 0 or v == 0: c = GL[4]                       # el marco, claro
            elif u == 15 or v == 15: c = GL[0]                   # su sombra
            elif u == 1 or v == 1: c = GL[3]
            else:
                d = (x + y) % 32
                if d in (6, 7): c = GL[3]                        # la franja de reflejo ancha
                elif d == 8: c = GL[2]
                elif d == 20: c = GL[2]                          # la estrecha
                else: c = GL[1]
            im.putpixel((x, y), c)
    # una grieta en el panel de abajo a la derecha (en zigzag), con un punto de luz
    for (x, y) in ((19, 18), (20, 19), (21, 20), (21, 21), (22, 22), (23, 23), (23, 24), (24, 25)):
        im.putpixel((x, y), GL[0])
    for (x, y) in ((20, 18), (22, 21)):
        im.putpixel((x, y), GL[3])
    for (x, y) in ((4, 4), (5, 3), (3, 5)):                     # un destello en el panel de arriba a la izquierda
        im.putpixel((x, y), GL[5])
    return im


def glass_top():
    """el filo de arriba: 2 px de brillo con chispas y 1 de marco (64x64 a x4: solo arriba)"""
    im = canvas(16, 16)
    for x in range(16):
        im.putpixel((x, 0), GL[5] if x % 6 else GL[4])
        im.putpixel((x, 1), GL[4])
        im.putpixel((x, 2), GL[3] if x % 4 else GL[4])
    return im


def glass_platform():
    """la losa: brillo arriba, marco, cristal con un reflejo en diagonal (periodo 16: sin costuras) y su sombra abajo.
    Más clara que la pared de cristal del fondo (si no, no se veía delante de ella)"""
    im = canvas(16, 16)
    for x in range(16):
        im.putpixel((x, 0), GL[5])
        im.putpixel((x, 1), GL[5] if x % 6 else GL[4])
        for y in (2, 3, 4):
            d = (x + y) % 16
            im.putpixel((x, y), GL[4] if d in (5, 6) else GL[5] if d == 7 else GL[3])
        im.putpixel((x, 5), GL[0])
    return im


def main():
    ims = {'glass': glass(), 'glass_top': glass_top(), 'glass_platform': glass_platform()}
    os.makedirs(PREV, exist_ok=True)
    # la hoja: un trozo de suelo de 6x3 casillas (dos cuerpos) con el filo arriba, a escala del juego (x4)
    body, top = up(ims['glass']), up(ims['glass_top'])
    cv = canvas(6 * 64 + 32, 3 * 64 + 32, rgb('0a0f22'))
    for cy in range(3):
        for cx in range(6):
            sx, sy = (cx % 2) * 64, (cy % 2) * 64
            cv.paste(body.crop((sx, sy, sx + 64, sy + 64)), (16 + cx * 64, 16 + cy * 64))
            if cy == 0: cv.alpha_composite(top, (16 + cx * 64, 16))
    # (y una plataforma traspasable de 3 casillas encima, separada)
    cv2 = canvas(cv.width, cv.height + 2 * 64, rgb('0a0f22'))
    cv2.paste(cv, (0, 2 * 64))
    plat = up(ims['glass_platform'])
    for cx in range(3): cv2.alpha_composite(plat, (16 + (cx + 1) * 64, 48))
    cv = cv2
    cv.convert('RGB').save(os.path.join(PREV, 'vista_previa.png'))
    print('vista previa:', os.path.join(PREV, 'vista_previa.png'))
    if '--apply' in sys.argv:
        for n, im in ims.items():
            up(im).save(os.path.join(OUT, n + '.png')); print('  escrito', n)


if __name__ == '__main__':
    main()
