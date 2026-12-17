#!/usr/bin/env python3
"""tools/art/world/make_snow_under.py — lo que hay DEBAJO de las montañas del fondo de nieve (2026-12-17, el usuario: en
niveles con la línea del fondo alta — cumbres_escarcha —, en la parte baja no se veían las montañas sino un blanco liso,
el color de la última fila de la capa cercana "estirado").

  assets/images/world/sky/snow_under.png   320x64, se repite en horizontal y en vertical bajo la capa snow_near
                                           (Sky.BIOMES: `under`): la ladera que sigue bajando — hileras de abetos
                                           nevados al tresbolillo y sombras de ventisquero —, del color de la capa

Estilo del juego: pocos colores (los de snow_near: nieve f4f8ff, sombra dde6f2, abeto 5c7a8c, su nieve ffffff).
    ~/.venvs/fm-music/bin/python tools/art/world/make_snow_under.py [--preview]
"""
import os, random, sys
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
W, H = 320, 64


def rgb(h): return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


SNOW, SHADE, FIR, CAP = rgb('f4f8ff'), rgb('dde6f2'), rgb('5c7a8c'), rgb('ffffff')


def fir(im, cx, base, h):
    """Un abeto como los de snow_near: triángulo estrecho de `h` de alto, la base en `base`, la punta nevada"""
    for i in range(h):
        half = (h - i) * 2 // 5
        for x in range(cx - half, cx + half + 1):
            im.putpixel((x % W, (base - i) % H), CAP if i >= h - 2 and x == cx else FIR)


def main():
    import math
    rnd = random.Random(17)
    im = Image.new('RGBA', (W, H), SNOW)
    # DOS LOMAS por baldosa (se repite en vertical: la ladera sigue bajando): una línea ondulada; debajo de ella, una
    # franja de sombra (la loma de delante tapa a la de detrás) y abetos sueltos sobre la cresta
    for k, (y0, ph) in enumerate(((16, 0.0), (48, 2.1))):
        crest = [y0 + int(round(3 * math.sin(x * 2 * math.pi / 160 + ph) + 2 * math.sin(x * 2 * math.pi / 64 + ph * 2)))
                 for x in range(W)]
        for x in range(W):
            for d in range(4): im.putpixel((x, (crest[x] + d) % H), SHADE)
        x = 8 + k * 23
        while x < W:
            fir(im, x, crest[x % W] - 1, rnd.choice((8, 10, 12)))
            if rnd.random() < 0.5: fir(im, x + 5, crest[(x + 5) % W] - 1, rnd.choice((6, 7)))
            x += rnd.choice((26, 34, 44, 58))
    p = os.path.join(ROOT, 'assets/images/world/sky/snow_under.png'); im.save(p); print(' ', p)
    if '--preview' in sys.argv:
        near = Image.open(os.path.join(ROOT, 'assets/images/world/sky/snow_near.png')).convert('RGBA')
        prev = Image.new('RGBA', (W, 60 + H * 3), rgb('7894c4'))
        prev.alpha_composite(near, (0, 0))
        for k in range(3): prev.alpha_composite(im, (0, 60 + k * H))
        d = os.path.expanduser('~/FlappyMonster_pruebas/fondo_nieve'); os.makedirs(d, exist_ok=True)
        prev.resize((W * 3, prev.height * 3), Image.NEAREST).save(os.path.join(d, 'vista_previa.png'))
        print('  vista previa:', os.path.join(d, 'vista_previa.png'))


if __name__ == '__main__':
    main()
