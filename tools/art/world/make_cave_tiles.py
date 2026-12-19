#!/usr/bin/env python3
# tools/art/world/make_cave_tiles.py
# EL PAQUETE DE LAS CUEVAS (2026-12-19; el usuario: el Templo del Eco llevaba los sillares de la JUNGLA; «ladrillos
# similares pero para cavernas, desgastados, además de su pack de pilares»). Ruinas viejas: piedra violácea, cantos
# comidos, alguna grieta y algún ladrillo que falta. Arte de 16x16 por casilla ×4; tiles 76-81
# (src/world/tiles/types/cave_pack.lua):
#   cave_brick.png        sillares desgastados (4x4 casillas: el desgaste no se repite a cada paso)
#   cave_rubble.png       el muro roto: los mismos sillares con huecos y la piedra de detrás (4x4)
#   cave_top.png          el canto gastado de arriba (solo en las caras al aire)
#   cave_pillar.png + _top + _bottom     columna: fuste estriado y mellado, capitel y basa
#   cave_pillar_broken_top.png           el remate de la columna ROTA (astillada, sin capitel)
#   cave_window.png       hornacina en arco (capa sobre el sillar; para el plano de fondo)
#   cave_ledge.png        repisa de piedra traspasable
# Sin --apply: solo la hoja en ~/FlappyMonster_pruebas/cuevas_paquete/.   python3 tools/art/world/make_cave_tiles.py [--apply]
import os, sys
from PIL import Image

T = 'assets/images/world/tiles'
OUT = os.path.expanduser('~/FlappyMonster_pruebas/cuevas_paquete')
X = 4


def rgb(h): return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


# más clara y más violeta que la Piedra lisa (4a4a56): se lee delante de ella
O, S, M, L, H = rgb('2e2a3c'), rgb('514b66'), rgb('68617e'), rgb('857d9c'), rgb('a49cb8')
NIL = (0, 0, 0, 0)


def new(w, h, c=NIL): return Image.new('RGBA', (w, h), c)
def put(im, x, y, c): im.putpixel((x % im.width, y % im.height), c)
def hl(im, x0, x1, y, c): [put(im, x, y, c) for x in range(x0, x1 + 1)]
def vl(im, x, y0, y1, c): [put(im, x, y, c) for y in range(y0, y1 + 1)]


BW, BH = 16, 8


def brick(im, x0, y0):
    """Un sillar con su junta: luz arriba a la izquierda, sombra abajo"""
    for y in range(BH - 1): hl(im, x0, x0 + BW - 2, y0 + y, M)
    hl(im, x0, x0 + BW - 1, y0 + BH - 1, O); vl(im, x0 + BW - 1, y0, y0 + BH - 1, O)
    hl(im, x0, x0 + BW - 3, y0, L)
    hl(im, x0 + 1, x0 + BW - 2, y0 + BH - 2, S)


def corner(im, x0, y0, k):
    """Una esquina comida (k: 0 arriba izq., 1 arriba dcha., 2 abajo dcha.)"""
    r = x0 + BW - 2
    if k == 0: hl(im, x0, x0 + 2, y0, O); put(im, x0, y0 + 1, O); hl(im, x0 + 1, x0 + 2, y0 + 1, L)
    elif k == 1: hl(im, r - 1, r, y0, O); put(im, r, y0 + 1, O); put(im, r - 2, y0 + 1, S)
    else: hl(im, r - 2, r, y0 + BH - 2, O); put(im, r, y0 + BH - 3, O)


def crack(im, x, y):
    for dx, dy in ((0, 0), (0, 1), (1, 2), (1, 3), (2, 4)): put(im, x + dx, y + dy, O)
    put(im, x + 1, y + 1, L)


def wall(holes=()):
    im = new(64, 64, M)
    for row in range(8):
        for b in range(4):
            brick(im, b * BW + (BW // 2 if row % 2 else 0), row * BH)
    at = lambda r, b: (b * BW + (BW // 2 if r % 2 else 0), r * BH)
    for r, b, k in ((0, 1, 1), (1, 3, 0), (2, 0, 2), (3, 2, 0), (4, 3, 1), (5, 0, 0), (6, 2, 2), (7, 1, 1)):
        x, y = at(r, b); corner(im, x, y, k)
    for r, b in ((1, 1), (4, 0), (6, 3)):
        x, y = at(r, b); crack(im, x + 7, y + 1)
    for r, b in ((2, 2), (5, 2)):                      # sillares lavados: más oscuros, sin luz
        x, y = at(r, b)
        for k in range(BH - 2): hl(im, x, x + BW - 2, y + k, S)
        hl(im, x + 3, x + 5, y + 3, M)
    for r, b in holes:                                 # el sillar que falta: el hueco
        x, y = at(r, b)
        for k in range(BH - 1): hl(im, x, x + BW - 2, y + k, O)
        hl(im, x + 2, x + 6, y + BH - 2, S); hl(im, x + 9, x + 10, y + BH - 2, S); hl(im, x + 3, x + 4, y + BH - 3, S)
    return im


def top():
    im = new(16, 16)
    hl(im, 0, 15, 0, H)
    for a, b in ((0, 3), (6, 9), (13, 15)): hl(im, a, b, 1, L)
    return im


def shaft():
    im = new(16, 16, M)
    vl(im, 0, 0, 15, O); vl(im, 15, 0, 15, O); vl(im, 1, 0, 15, L); vl(im, 14, 0, 15, S); vl(im, 13, 0, 15, S)
    for x in (5, 9): vl(im, x, 0, 15, S)
    for x in (6, 10): vl(im, x, 0, 15, L)
    hl(im, 1, 2, 10, O); put(im, 1, 11, O)             # mellas
    hl(im, 13, 14, 4, O)
    return im


def cap(bottom=False):
    im = new(16, 16)
    rows = [H, L, M, S, O] if not bottom else [O, L, M, S, O]
    y0 = 0 if not bottom else 11
    for i, c in enumerate(rows): hl(im, 0, 15, y0 + i, c)
    if bottom: put(im, 0, 11, O); hl(im, 12, 15, 12, O); hl(im, 12, 13, 13, L)
    else: hl(im, 0, 2, 0, O); hl(im, 0, 1, 1, O); hl(im, 2, 3, 1, H)
    return im


def broken():
    """El remate roto: muesca en escalera (la parte de fuera, transparente no puede ser: el cuerpo va debajo → oscura)"""
    im = new(16, 16)
    prof = [3, 3, 2, 1, 1, 0, 0, 1, 2, 2, 3, 4, 4, 5, 5, 4]
    for x, d in enumerate(prof):
        for y in range(d): put(im, x, y, O)
        put(im, x, d, H)
    return im


def window():
    im = new(16, 16)
    dark = rgb('1c1928')
    for y in range(2, 14):
        for x in range(3, 13):
            if y == 2 and x in (3, 4, 11, 12) or y == 3 and x in (3, 12): continue
            put(im, x, y, O if x in (3, 12) or y == 2 or (y == 3 and x in (4, 11)) else dark)
    vl(im, 4, 5, 12, S); hl(im, 2, 13, 14, H); hl(im, 3, 13, 15, S)
    hl(im, 11, 13, 14, L)
    return im


def ledge():
    im = new(16, 16)
    hl(im, 0, 15, 0, H); hl(im, 0, 15, 1, L)
    for y in (2, 3): hl(im, 0, 15, y, M)
    hl(im, 0, 15, 4, S); hl(im, 0, 15, 5, O)
    vl(im, 10, 1, 5, O); put(im, 9, 0, L); put(im, 3, 0, L)
    hl(im, 4, 6, 5, NIL); hl(im, 4, 6, 4, O)           # el canto de abajo, comido
    put(im, 13, 6, O); hl(im, 1, 2, 6, O)
    return im


def build():
    return {'cave_brick': wall(), 'cave_rubble': wall(((0, 2), (3, 0), (5, 3), (6, 1))), 'cave_top': top(), 'cave_pillar': shaft(),
            'cave_pillar_top': cap(), 'cave_pillar_bottom': cap(True), 'cave_pillar_broken_top': broken(),
            'cave_window': window(), 'cave_ledge': ledge()}


if __name__ == '__main__':
    tex = build()
    os.makedirs(OUT, exist_ok=True)
    sh = new(1180, 300, rgb('16161c')); x = 10
    for n, im in tex.items():
        k = 4 if im.width == 64 else 6
        sh.alpha_composite(im.resize((im.width * k, im.height * k), Image.NEAREST), (x, 10)); x += im.width * k + 8
    sh.save(os.path.join(OUT, 'hoja_texturas.png')); print(os.path.join(OUT, 'hoja_texturas.png'))
    if '--apply' in sys.argv:
        for n, im in tex.items():
            im.resize((im.width * X, im.height * X), Image.NEAREST).save(os.path.join(T, n + '.png')); print('  ' + n)
