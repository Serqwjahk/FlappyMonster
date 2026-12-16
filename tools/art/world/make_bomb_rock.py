#!/usr/bin/env python3
"""tools/art/world/make_bomb_rock.py — la ROCA AGRIETADA (tile `bomb_rock`, 2026-12-16): un bloque que solo rompen las
explosiones (bombas, Bloque Trueno); ni cabezazo ni ground pound.

Tiene que leerse distinto de la piedra (gris azulado oscuro, liso) y del bloque rompible (ladrillo marrón): un PEÑASCO
gris cálido, con relieve fuerte (luz arriba a la izquierda, sombra abajo a la derecha) y GRIETAS negras que salen del
centro como un estallido (la pista: aquí hace falta una explosión).

    ~/.venvs/fm-music/bin/python tools/art/world/make_bomb_rock.py [--preview]

Escribe assets/images/world/tiles/bomb_rock.png (16x16 a x4 = 64x64, como breakable.png). --preview además guarda
~/FlappyMonster_pruebas/roca_bomba/vista_previa.png (la roca sola, en muro, junto a la piedra y al ladrillo).
"""
import os, sys
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
OUT = os.path.join(ROOT, 'assets/images/world/tiles/bomb_rock.png')


def rgb(h): return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


PAL = {
    'o': rgb('2a2622'),     # contorno
    'L': rgb('b8b0a2'),     # luz
    'l': rgb('a29a8c'),     # media luz
    '.': rgb('8c8577'),     # base
    'd': rgb('6f695e'),     # sombra
    'D': rgb('565148'),     # sombra fuerte
    'k': rgb('1e1b18'),     # grieta
}

ROWS = [
    "oooooooooooooooo",
    "oLLLLLLLLLLLLLlo",
    "oLll.....k...ldo",
    "oLl.......k...do",
    "oL.k......k..d.o",
    "oL..k....k...d.o",
    "oL...k..k....d.o",
    "oL....kk.kkk.d.o",
    "oL.kkkkk.....d.o",
    "oL.....kk....d.o",
    "oL....k..k...d.o",
    "oL...k....k..d.o",
    "oL..k......k.ddo",
    "oLd.k.......kddo",
    "oldddddddddddDDo",
    "oooooooooooooooo",
]


def tile():
    im = Image.new('RGBA', (16, 16))
    for y, r in enumerate(ROWS):
        assert len(r) == 16, (y, r)
        for x, ch in enumerate(r): im.putpixel((x, y), PAL[ch])
    return im


def main():
    t = tile()
    big = t.resize((64, 64), Image.NEAREST)
    big.save(OUT)
    print('  %s 64x64' % os.path.relpath(OUT, ROOT))
    if '--preview' in sys.argv:
        tiles = os.path.join(ROOT, 'assets/images/world/tiles')
        brick = Image.open(os.path.join(tiles, 'breakable.png')).convert('RGBA')
        stone = Image.open(os.path.join(tiles, 'stone.png')).convert('RGBA').crop((0, 0, 64, 64))
        W = 64 * 11
        prev = Image.new('RGBA', (W, 64 * 4), (120, 170, 220, 255))
        for x in range(0, W, 64): prev.paste(stone, (x, 64 * 3))                   # suelo de piedra
        for r in range(3): prev.paste(big, (64 * 1, 64 * r))                       # columna de rocas
        prev.paste(big, (64 * 3, 64 * 2))                                          # una sola
        for r in range(2): prev.paste(brick, (64 * 5, 64 * (r + 1)))              # ladrillos (rompibles)
        for c in range(3): prev.paste(big, (64 * (7 + c), 64 * 2))                # fila de rocas
        prev.paste(stone, (64 * 7, 64 * 1))                                        # piedra normal encima
        d = os.path.expanduser('~/FlappyMonster_pruebas/roca_bomba')
        os.makedirs(d, exist_ok=True)
        prev.resize((W * 2 // 2, 64 * 4)).save(os.path.join(d, 'vista_previa.png'))
        print('  vista previa: %s' % os.path.join(d, 'vista_previa.png'))


if __name__ == '__main__':
    main()
