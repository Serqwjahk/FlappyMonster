#!/usr/bin/env python3
# tools/art/world/make_fore_fire.py — EL FUEGO EN PRIMER PLANO (decoración `fore_fire`, src/world/decorations/types/
# volcano_set.lua): una fila de llamas sobre escombro de basalto que se pone en la capa Delante, abajo del todo, para
# que la pelea se vea "detrás del fuego" (la arena de cristal de la fase 2 del Espejo; el usuario, 2026-12-22: "lava
# o algo atrás y delante, como en primer plano, frente a la batalla, con fuego").
#   assets/images/world/decorations/volcano/fore_fire-Sheet.png   6 cuadros de 48x32 px de arte (×4 en el juego)
# Las lenguas son senos de periodo que divide 48 y fase que da la vuelta en 6 cuadros: varias seguidas casan sin
# corte y la animación hace bucle. Píxeles duros, 4 tonos de fuego + el escombro; semilla fija.
#   ~/.venvs/fm-music/bin/python tools/art/world/make_fore_fire.py
import math, os, random
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')
OUT = os.path.join(ROOT, 'assets', 'images', 'world', 'decorations', 'volcano', 'fore_fire-Sheet.png')
W, H, N = 48, 32, 6
RED, ORANGE, YELLOW, CORE = (168, 36, 24), (236, 104, 32), (255, 188, 58), (255, 240, 176)
ROCK, ROCK2, INK = (46, 22, 24), (70, 34, 32), (22, 10, 12)
COAL = (255, 128, 40)
ROCK_TOP = 24                  # primera fila del escombro (abajo)
TAU = 2 * math.pi


def rock_profile():
    # el borde de arriba del escombro: casa por los lados (periodo 48)
    return [ROCK_TOP + round(1.5 + 1.5 * math.sin(TAU * 3 * x / W) + math.sin(TAU * 5 * x / W + 1)) for x in range(W)]


def main():
    rnd = random.Random(7)
    rock = rock_profile()
    cracks = {(x, y) for x in range(W) for y in range(H) if y > rock[x] + 1 and rnd.random() < 0.07}
    sheet = Image.new('RGBA', (W * N, H), (0, 0, 0, 0))
    for f in range(N):
        p = TAU * f / N
        for x in range(W):
            # alto de la llama en esta columna (px de arte sobre el escombro)
            h = 7 + 7 * max(0.0, math.sin(TAU * 4 * x / W + p)) + 5 * max(0.0, math.sin(TAU * 2 * x / W - 2 * p + 1)) \
                + 2 * math.sin(TAU * 7 * x / W + 3 * p)
            top = max(0, round(rock[x] - h))
            for y in range(top, rock[x] + 1):
                d = y - top                                   # px desde la punta
                c = RED if d < 2 else ORANGE if d < 5 else YELLOW if d < 9 else CORE
                sheet.putpixel((f * W + x, y), c + (255,))
            # alguna chispa suelta por encima de las lenguas altas
            if h > 15 and (x + f) % 5 == 0 and top > 3:
                sheet.putpixel((f * W + x, top - 3), ORANGE + (255,))
            # el escombro: borde oscuro, dos tonos y brasas en las grietas (parpadean)
            for y in range(rock[x], H):
                c = INK if y == rock[x] else (ROCK2 if (x // 3 + y // 2) % 3 == 0 else ROCK)
                if (x, y) in cracks and (x * 7 + y * 3 + f) % 3 != 0:
                    c = COAL
                sheet.putpixel((f * W + x, y), c + (255,))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    sheet.save(OUT)
    print('escrito', os.path.relpath(OUT, ROOT))


if __name__ == '__main__':
    main()
