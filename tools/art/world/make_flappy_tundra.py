#!/usr/bin/env python3
# tools/art/world/make_flappy_tundra.py
# La TUNDRA de la campaña Flappy (docs/design/flappy-zone-5-tundra.md):
#   world/flappy/icesea.png             el mar helado, 2 cuadros de 16x16, se repite a lo ancho               (systems/FlightMud.lua)
#   world/flappy/icespike-Sheet.png     el pincho, 3 cuadros de 16x16 hacia abajo: raíz, medio, punta         (traps/icespike.lua)
#   world/flappy/icesocket.png          la raíz del pincho, 16x16: una costra de hielo agarrada al pilar (base/Spurt.lua)
#   world/flappy/frostjet-Sheet.png     el chorro, 6 cuadros de 16x16: raíz, medio, punta, dos veces · frostvent.png su boca (traps/frostjet.lua)
#   world/flappy/searchlight-Sheet.png  el foco colgado, 5 cuadros de 24x24: de mirar a la izquierda a la derecha  (traps/searchlight.lua)
#   world/flappy/iceshot-Sheet.png      el tiro de hielo, 3 cuadros de 10x10: dos de vuelo, roto              (traps/iceshot.lua)
#   world/flappy/whiteout.png           320x320: lo que tapa la ventisca, con su círculo claro · snowgust-Sheet.png, 3 cuadros de 32x8 (mechanisms/whiteout.lua)
#   world/tiles/pillar_tundra.png, _cap, _under   los pilares, de hielo (tiles/types/pillar.lua), 64x64
# Todo a 1 px de arte = 1 px (el juego lo dibuja ×4).
#   ~/.venvs/fm-music/bin/python tools/art/world/make_flappy_tundra.py      (nada de esto está retocado a mano)
import math, random
from PIL import Image

W = 'assets/images/world/flappy/'
T = 'assets/images/world/tiles/'
O = (24, 34, 66, 255)                                                                                         # contorno
IW, IL, IM, ID, IK = (255, 255, 255, 255), (206, 238, 255, 255), (134, 196, 240, 255), (82, 142, 206, 255), (50, 94, 160, 255)     # hielo
SW, SL, SM = (255, 255, 255, 255), (222, 236, 252, 255), (178, 204, 236, 255)                                  # nieve
WL, WM, WD = (64, 132, 176, 255), (36, 90, 138, 255), (22, 58, 96, 255)                                        # agua
ML, MM, MD, MK = (214, 220, 232, 255), (148, 156, 178, 255), (94, 100, 126, 255), (56, 60, 84, 255)            # metal
RR, RD = (206, 66, 58, 255), (138, 38, 46, 255)
YL, YM = (255, 250, 206, 255), (255, 218, 110, 255)


def new(w, h): return Image.new('RGBA', (w, h))


def save(im, path):
    im.save(path)
    print('escrito', path, im.size)


def outline(im, c=O):
    out, (w, h) = im.copy(), im.size
    for y in range(h):
        for x in range(w):
            if im.getpixel((x, y))[3] == 0 and any(0 <= x + dx < w and 0 <= y + dy < h and im.getpixel((x + dx, y + dy))[3] == 255
                                                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), c)
    return out


def icesea():
    im = new(32, 16)
    for f in range(2):
        for x in range(16):
            for y in range(1, 16):
                im.putpixel((f * 16 + x, y), IL if y == 1 else WL if y < 5 else WM if y < 10 else WD)
            if (x + f * 3) % 8 < 3: im.putpixel((f * 16 + x, 5), WL)
            if (x + 5 - f * 3) % 11 < 4: im.putpixel((f * 16 + x, 10), WM)
        for x0, w, y in ((0, 6, 0), (9, 5, 0)):                                                    # placas de hielo flotando
            for x in range(x0, x0 + w):
                im.putpixel((f * 16 + x, y), SW)
                im.putpixel((f * 16 + x, y + 1), IW if x < x0 + w - 1 else IM)
                im.putpixel((f * 16 + x, y + 2), IM if x0 < x < x0 + w - 1 else WL)
        for x, y in (((4, 7), (12, 12)), ((6, 8), (11, 13)))[f]: im.putpixel((f * 16 + x, y), IL)
    save(im, W + 'icesea.png')


def spike():
    im = new(48, 16)
    root = [7, 7, 6, 6, 6, 5, 5, 6, 6, 5, 5, 5, 5, 5, 5, 5]
    mid = [5, 5, 5, 5, 4, 4, 5, 5, 5, 5, 4, 4, 5, 5, 5, 5]
    tip = [5, 4, 4, 4, 4, 3, 3, 3, 3, 2, 2, 2, 1, 1, 1, 0]
    for f, half in enumerate((root, mid, tip)):
        for y, k in enumerate(half):
            for x in range(8 - k - 1, 8 + k + 1):
                d, r = x - (8 - k - 1), 8 + k - x
                c = O if d == 0 or r == 0 else IW if d == 1 else IL if x < 7 else IM if x < 10 else ID
                if c not in (O, IW) and (x * 2 + y + f * 5) % 9 == 0: c = IW if x < 8 else IK
                im.putpixel((f * 16 + x, y), c)
    save(im, W + 'icespike-Sheet.png')
    save(socket([11, 12, 13, 12, 11, 12, 13, 14, 13, 12, 13, 14, 13, 12, 13, 11], 3), W + 'icesocket.png')


def frost():
    im = new(96, 16)
    rng = random.Random(12)
    for f in range(6):
        part, fr = f % 3, f // 3
        for y in range(16):
            half = [3 + y * 0.22, 6.5 + math.sin((y + fr * 5) * 0.8) * 0.9, 7.2 - max(0, y - 6) * 0.6][part]
            for x in range(16):
                d = abs(x - 7.5)
                if d > half: continue
                edge = half - d
                r = rng.random()
                if edge < 1.6 and r < 0.45: continue
                stream = (y - fr * 4 + int(x * 1.7)) % 7
                c = SW if stream < 2 else IL if edge > 2.2 else SM
                im.putpixel((f * 16 + x, y), c[:3] + ((235 if stream < 2 else 190 if edge > 2 else 120),))
    save(im, W + 'frostjet-Sheet.png')
    v = socket([13, 13, 12, 11, 10, 10, 10, 10, 10, 10, 10, 10, 11, 12, 13, 13], 5)                 # la boca: la misma costra con un cuello y su agujero oscuro
    for y in range(9, 15):
        for x in range(3, 13):
            v.putpixel((x, y), O if x in (3, 12) or y == 14 else IW if x == 4 else ID if x > 9 else IL if y < 12 else IM)
    for x in range(5, 11):
        v.putpixel((x, 13), IK); v.putpixel((x, 12), O if 5 < x < 10 else IK)
    save(v, W + 'frostvent.png')


def socket(out, seed):
    """una COSTRA de hielo que abraza el pilar por donde sale algo, hacia abajo: las filas 0-9 van ENCIMA del pilar (tapan los huecos
    entre carámbanos y las esquinas de la nieve) y las demás sobresalen. `out[x]` = su última fila. Sombreada hacia fuera: sirve girada"""
    im, rng = new(16, 16), random.Random(seed)
    top = [4, 3, 2, 3, 1, 0, 1, 2, 3, 1, 0, 1, 2, 3, 2, 4]
    for x in range(16):
        for y in range(top[x], out[x] + 1):
            edge = x in (0, 15) or y in (top[x], out[x]) or any(not top[n] <= y <= out[n] for n in (x - 1, x + 1))
            d = out[x] - y
            c = O if edge else IW if d <= 2 else IL if d <= 5 else IM
            if not edge and d > 2 and rng.random() < 0.16: c = IW if d <= 5 else ID
            im.putpixel((x, y), c)
    return im


def light():
    im = new(120, 24)
    for f in range(5):
        a = math.radians((f - 2) * 20)
        g = new(24, 24)
        ux, uy = math.sin(a), math.cos(a)                                                          # hacia donde mira (abajo = 0)
        for y in range(24):                                                                        # cuerpo: un tambor de metal con visera
            for x in range(24):
                dx, dy = x - 11.5, y - 10.5
                along, across = dx * ux + dy * uy, dx * uy - dy * ux
                if -5.5 <= along <= 5.5 and abs(across) <= 4.6 + max(0, along) * 0.35:
                    c = RR if -2 <= along < 0 else MM
                    if across < -2.4: c = RD if c == RR else MD                                    # (la luz, desde la izquierda arriba)
                    if across > 2.6: c = ML if c != RR else (236, 112, 92, 255)
                    if along > 3.6: c = MK
                    if along > 4.4 and abs(across) < 5: c = YL if abs(across) < 2.6 else YM
                    g.putpixel((x, y), c)
        for y in range(0, 10):                                                                     # el brazo, del techo al eje
            for x in (11, 12): g.putpixel((x, y), MM if x == 11 else MD)
        for x in range(7, 17):
            g.putpixel((x, 0), MD); g.putpixel((x, 1), MK)
        g.putpixel((11, 10), O); g.putpixel((12, 10), O); g.putpixel((11, 11), O); g.putpixel((12, 11), O)
        im.paste(outline(g), (f * 24, 0))
    save(im, W + 'searchlight-Sheet.png')


def shot():
    im = new(30, 10)
    a = ['..........', '....oo....', '...oLWo...', '..oLWWLo..', '.oLWLLMMo.', '.oMLLMMDo.', '..oMMMDo..', '...oMDo...', '....oo....', '..........']
    b = ['..........', '..oo..oo..', '.oLWooLMo.', '.oWWLLMMo.', '..oLLLMo..', '..oLLMMo..', '.oLLMMDDo.', '.oMMooDDo.', '..oo..oo..', '..........']
    c = ['.o......o.', 'oLo....oMo', '.o..oo..o.', '...oWMo...', '....oo....', '.oo....oo.', 'oLMo..oMDo', '.oo.oo.oo.', '...oLMo...', '....oo....']
    pal = {'.': (0, 0, 0, 0), 'o': O, 'L': IL, 'W': IW, 'M': IM, 'D': ID}
    for f, rows in enumerate((a, b, c)):
        for y, r in enumerate(rows):
            for x, ch in enumerate(r): im.putpixel((f * 10 + x, y), pal[ch])
    save(im, W + 'iceshot-Sheet.png')


def whiteout():
    """el velo: opaco lejos; claro en un círculo de 36 px de arte (2,3 casillas; el usuario, 2026-12-23: «debería cegarte más»; antes, 54); entre medias, en cuatro escalones con tramado"""
    n, c = 320, 159.5
    im = new(n, n)
    BAY = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
    base = (206, 222, 242)
    for y in range(n):
        for x in range(n):
            r = math.hypot(x - c, (y - c) * 1.12)
            k = max(0.0, min(1.0, (r - 36) / 34))
            q = k * 5 + (BAY[y % 4][x % 4] + 0.5) / 16 - 0.5
            lv = max(0, min(5, int(round(q))))
            if lv: im.putpixel((x, y), base + (int(255 * lv / 5),))
    save(im, W + 'whiteout.png')
    g = new(96, 8)                                                                                 # copos corriendo, como las rachas de la arena
    for f, rows in enumerate((((2, 1, 13), (15, 4, 9), (23, 6, 6)), ((6, 2, 11), (14, 5, 12), (1, 6, 5)), ((0, 1, 9), (12, 3, 14), (19, 6, 9)))):
        for x0, y, ln in rows:
            for k in range(ln): g.putpixel((f * 32 + x0 + k, y), SW[:3] + (90 + 165 * k // ln,))
            for x, yy in ((x0 + ln, y), (x0 + ln, y - 1), (x0 + ln + 1, y)):
                if 0 <= x < 32 and yy >= 0: g.putpixel((f * 32 + x, yy), SW)
    save(g, W + 'snowgust-Sheet.png')


def pillars():
    """un pilar de hielo: cuerpo que encaja consigo mismo, boca con nieve y boca de abajo con carámbanos"""
    rng = random.Random(7)
    body = new(16, 16)
    for y in range(16):
        for x in range(1, 15):
            c = O if x in (1, 14) else IW if x == 2 else IL if x < 5 else IM if x < 10 else ID if x < 13 else IK
            body.putpixel((x, y), c)
    for x0, y0, ln, c in ((4, 2, 5, IW), (6, 9, 4, IL), (9, 4, 5, IL), (11, 11, 3, IM), (5, 13, 3, IW), (8, 0, 2, ID), (10, 8, 3, IK)):       # vetas en diagonal
        for k in range(ln):
            x, y = x0 + k // 2, (y0 + k) % 16
            if 2 < x < 13: body.putpixel((x, y), c)
    save(body.resize((64, 64), Image.NEAREST), T + 'pillar_tundra.png')
    cap = body.copy()
    top = [3, 2, 1, 1, 0, 0, 0, 0, 0, 0, 1, 1, 1, 2, 2, 3]
    low = [5, 6, 7, 6, 5, 7, 8, 7, 5, 5, 6, 8, 7, 6, 6, 5]
    for x in range(16):
        for y in range(0, 9): cap.putpixel((x, y), (0, 0, 0, 0) if x in (0, 15) or y < top[x] else cap.getpixel((x, y)))
        for y in range(top[x], low[x] + 1):
            cap.putpixel((x, y), O if y == top[x] or x in (0, 15) else SW if y < low[x] - 2 and x < 11 else SL if y < low[x] else SM)
        if x in (0, 15): cap.putpixel((x, low[x] + 1), O)
    save(cap.resize((64, 64), Image.NEAREST), T + 'pillar_tundra_cap.png')
    under = body.copy()
    drop = [0, 9, 12, 10, 14, 15, 11, 10, 13, 15, 12, 9, 11, 14, 10, 0]
    for x in range(1, 15):
        for y in range(drop[x], 16): under.putpixel((x, y), (0, 0, 0, 0))
        under.putpixel((x, drop[x] - 1), O)
        if 1 < x < 14:
            under.putpixel((x, drop[x] - 2), IL if x < 8 else IM)
            for y in range(min(drop[x], drop[x - 1], 15), drop[x] - 1):                               # paredes entre carámbanos
                if drop[x - 1] < drop[x]: under.putpixel((x, y), O)
    save(under.resize((64, 64), Image.NEAREST), T + 'pillar_tundra_under.png')


if __name__ == '__main__':
    icesea(); spike(); frost(); light(); shot(); whiteout(); pillars()
