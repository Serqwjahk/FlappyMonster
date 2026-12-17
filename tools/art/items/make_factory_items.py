#!/usr/bin/env python3
"""tools/art/items/make_factory_items.py — lo nuevo de la fábrica (2026-12-16, el usuario):

  assets/images/items/spikebox/spikebox.png        el PINCHO SUELTO (tipo `spikebox`, 10x11): una púa como las del suelo
                                                    sobre una base de hierro; se mueve como una caja (cintas, caídas) y pincha
  assets/images/mechanisms/dispenser/dispenser-Sheet.png  la TUBERÍA DISPENSADORA (tipo `dispenser`): un tubo que baja del
                                                    techo; 2 cuadros (quieta, soltando: la boca se abre y humea)

16x16 (el juego a ×4). Estilo del juego: pocos colores, contorno oscuro, formas simples.
    ~/.venvs/fm-music/bin/python tools/art/items/make_factory_items.py [--preview]
"""
import os, sys
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))


def rgb(h): return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def draw(rows, pal):
    im = Image.new('RGBA', (len(rows[0]), len(rows)), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if pal.get(ch): im.putpixel((x, y), pal[ch])
    return im


PAL = {'c': rgb('ffffff'), 'W': rgb('f2f2f6'), 'h': rgb('c4c8d6'),
       'o': rgb('1c1a22'), 'g': rgb('6b6f7c'), 'G': rgb('8e93a2'), 'd': rgb('4a4d58'), 's': rgb('d9dde6'),
       'p': rgb('5a5e6b'), 'P': rgb('7c8191'), 'r': rgb('8a3b2a'), 'y': rgb('c8c2b0'), 'w': rgb('eeeeee')}
# EL PINCHO SUELTO (2026-12-16, el usuario: la caja con pinchos no se veía como un pincho de verdad — «más simple pero
# eficaz: un pincho individual con física» —): la púa de los pinchos del suelo (assets/images/traps/spikes/spike.png:
# contorno oscuro, cara izquierda clara, centro blanco, cara derecha gris), en grande, sobre una base de hierro
SPIKE = [                                # (10x11: un poco más grande que la púa del suelo, 8x8 — el usuario —)
    "....oo....",
    "....oo....",
    "...owwo...",
    "...owwo...",
    "..ocwwgo..",
    "..ocwwgo..",
    ".occwwggo.",
    ".occwwggo.",
    "occcwwgggo",
    "oooooooooo",
    "oddddddddo",
]
PIPE = [
    "...oPPPPPPPPo...",
    "...oPpppppPPo...",
    "...oPpppppPPo...",
    "...oPpppppPPo...",
    "..ooPPPPPPPPoo..",
    "..oPPrrrrrrPPo..",
    "..oPPPPPPPPPPo..",
    "..ooPpppppPPoo..",
    "...oPpppppPPo...",
    "...oPpppppPPo...",
    "..ooPPPPPPPPoo..",
    ".oPPPPPPPPPPPPo.",
    ".oPpppppppppPPo.",
    ".oooooooooooooo.",
    "..o..........o..",
    "................",
]
PIPE_OPEN = [r for r in PIPE[:13]] + [
    ".oooooooooooooo.",
    "..o.y.wy.yw.yo..",
    "....y.y..y.y....",
]


def main():
    sb = draw([r.replace('w', 'W').replace('g', 'h') for r in SPIKE], PAL)
    p = os.path.join(ROOT, 'assets/images/items/spikebox/spikebox.png'); os.makedirs(os.path.dirname(p), exist_ok=True); sb.save(p)
    a, b = draw(PIPE, PAL), draw(PIPE_OPEN, PAL)
    sheet = Image.new('RGBA', (32, 16), (0, 0, 0, 0)); sheet.paste(a, (0, 0)); sheet.paste(b, (16, 0))
    p = os.path.join(ROOT, 'assets/images/mechanisms/dispenser/dispenser-Sheet.png'); os.makedirs(os.path.dirname(p), exist_ok=True); sheet.save(p)
    print('  spikebox.png, dispenser-Sheet.png')
    if '--preview' in sys.argv:
        prev = Image.new('RGBA', (64 * 5, 64 * 3), (70, 60, 80, 255))
        prev.alpha_composite(a.resize((64, 64), Image.NEAREST), (64, 0))
        prev.alpha_composite(b.resize((64, 64), Image.NEAREST), (64 * 3, 0))
        prev.alpha_composite(sb.resize((64, 64), Image.NEAREST), (64, 64 * 2))
        prev.alpha_composite(sb.resize((64, 64), Image.NEAREST), (64 * 3, 64 * 2))
        d = os.path.expanduser('~/FlappyMonster_pruebas/fabrica'); os.makedirs(d, exist_ok=True)
        prev.save(os.path.join(d, 'vista_previa.png')); print('  vista previa:', os.path.join(d, 'vista_previa.png'))


if __name__ == '__main__':
    main()
