#!/usr/bin/env python3
# tools/art/ui/make_flappy_map_desert.py
# El MAPA DE ZONA del DESIERTO (zona 3 de la campaña Flappy; docs/gameplay/flappy-campaign.md § The zone map), como los del Valle
# (make_flappy_map.py, del que toma el nido, el mercader y el cartel) y el Pantano. Arte a 1x; el juego lo dibuja a x4.
#   desierto_bg.png           degradado de día del cielo `desert` + sus tres capas (make_desert_sky.py) y arenas movedizas delante
#   desierto_pillar.png       la COLUMNA EN RUINAS de delante (18x160): capitel mellado, fuste acanalado con juntas y grietas (la
#                             piedra de los pilares del nivel: make_flappy_desert.STONE) y abajo (las 10 filas de la base) la arena
#   desierto_nest-Sheet.png   el nido de una etapa (24x22 ×3): el del Valle con arena en la taza
#   desierto_boss-Sheet.png   el icono del jefe: el SOPLADUNAS en pequeño (colores de make_sandblaster.py), 24x26 ×3: abierto,
#                             vencido (el ventilador en el suelo, la tolva rajada), cerrado
#   desierto_shop-Sheet.png   la tienda: el mercader del Valle con arena en el nido (30x24 ×2)
#   desierto_sign.png         el cartel de la tienda (el del Valle)
# Por defecto solo la VISTA PREVIA (fuera del repo): ~/FlappyMonster_pruebas/desierto/mapa_vista_previa.png (+ mapa_sprites.png)
# --apply escribe en assets/images/flappy/map/ (no pisa lo que exista; --force sí: nadie los ha retocado a mano).
# Desde la raíz del repo:
#     ~/.venvs/fm-music/bin/python tools/art/ui/make_flappy_map_desert.py [--apply [--force]]
import os, sys, random
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
for d in ('tools/art/world', 'tools/art/bosses'): sys.path.insert(0, os.path.join(REPO, d))
sys.path.insert(0, HERE)
_argv, sys.argv = sys.argv, sys.argv[:1]          # (los generadores importados leen sys.argv al importarse)
import make_flappy_map as M                       # nido, mercader, cartel, vista previa del mapa
import make_desert_sky as DS                      # el cielo del Desierto
import make_flappy_desert as FD                   # la piedra de sus columnas y sus arenas
import make_sandblaster as SB                     # la paleta del Sopladunas
sys.argv = _argv

APPLY = '--apply' in sys.argv
FORCE = '--force' in sys.argv
PREV = os.path.expanduser('~/FlappyMonster_pruebas/desierto')
OUT = M.OUT
J, hx, px, rows, new, grey, sheet = M.J, M.hx, M.px, M.rows, M.new, M.grey, M.sheet
PILLAR_H, BASE_H, GROUND = M.PILLAR_H, M.BASE_H, M.GROUND
ST = FD.STONE                                     # o contorno, c luz, L claro, b medio, d oscuro, s sombra, k grieta
LIGHT, SAND, MID, DEEP = FD.LIGHT, FD.SAND, FD.MID, FD.DEEP
# los sitios de Zones.lua (solo para la vista previa)
M.EXAMPLE = [('shop', 0.08, 0.56), ('open', 0.27, 0.44), ('locked', 0.46, 0.56), ('locked', 0.66, 0.42), ('boss', 0.88, 0.50)]


# ── El fondo: el día del Desierto, sus tres capas y las arenas movedizas ─────────────────────────────────────────
def background():
    W, H = 320, 180
    grads, layers = DS.build()
    cv = grads['day'].resize((W, H), Image.NEAREST).convert('RGBA')
    for name in ('far', 'mid', 'near'):
        im = layers[name]
        cv.alpha_composite(im, (0, H - im.height))
    r = random.Random(8)
    for x in range(W):                                        # (como el lodo del Pantano: desde donde se hunden las columnas)
        top = GROUND + 2 + (1 if (x // 10) % 4 == 0 else 0)
        for y in range(top, H):
            cv.putpixel((x, y), LIGHT if y == top else SAND if y < top + 4 else MID if y < top + 12 else DEEP)
    for _ in range(34):                                       # ondas de la arena
        x, y, n = r.randrange(W), GROUND + 5 + r.randrange(H - GROUND - 6), 5 + r.randrange(9)
        for i in range(n): cv.putpixel(((x + i) % W, y), LIGHT if y < GROUND + 7 else SAND if y < GROUND + 15 else MID)
    return cv


# ── La columna de delante (18 de ancho: el capitel 18, el fuste 16 con contorno) ─────────────────────────────────
FLUTE = 'oLbbdbbbdbbbddso'                        # el corte del fuste, de luz a sombra


def pillar():
    im = new(18, PILLAR_H)
    r = random.Random(19)
    for y in range(7, PILLAR_H):                              # el fuste acanalado, con una junta cada 16 filas
        k = (y - 7) % 16
        for i, ch in enumerate(FLUTE):
            if i not in (0, 15) and k == 15: ch = 'k' if i % 5 == 2 else 's'
            elif i not in (0, 15) and k == 0: ch = 'L' if i < 11 else 'd'
            px(im, 1 + i, y, ST[ch])
    # el capitel: dos losas; la de arriba, entera (lleva el nido), y mellada por la derecha
    for x in range(18):
        px(im, x, 0, ST['o'])
        for y, ch in ((1, 'c'), (2, 'L'), (3, 'b')): px(im, x, y, ST['o'] if x in (0, 17) else ST['s'] if x > 14 else ST[ch])
        px(im, x, 4, ST['o'])
        if 0 < x < 17:
            for y, ch in ((5, 'b'), (6, 's')): px(im, x, y, ST['o'] if x in (1, 16) else ST[ch])
    for (x, y) in ((17, 3), (17, 4), (16, 4)): px(im, x, y, (0, 0, 0, 0))
    px(im, 16, 3, ST['o']); px(im, 15, 4, ST['o'])
    for y0 in (18, 47, 72, 101, 128):                         # grietas en zigzag y un desconchón
        x = 4 + r.randrange(7)
        for i in range(5 + r.randrange(4)):
            px(im, x, y0 + i, ST['k'])
            if i % 2: x += r.choice((-1, 1))
            x = max(3, min(13, x))
    for y0 in (33, 88):
        for (dx, dy) in ((0, 0), (0, 1), (0, 2), (1, 1)): px(im, 1 + dx, y0 + dy, (0, 0, 0, 0) if dx == 0 else ST['o'])
    # la base: la arena amontonada contra el fuste, más alta por el lado del viento
    b = PILLAR_H - BASE_H
    for x in range(18):
        h = 3 + (9 - x) // 3 if x < 9 else 3
        for y in range(PILLAR_H - h, PILLAR_H):
            px(im, x, y, LIGHT if y == PILLAR_H - h else SAND if y < PILLAR_H - 2 else MID)
    assert im.getpixel((9, b))[3] == 255
    return im


# ── El nido: el del Valle con arena en la taza, que se escurre ───────────────────────────────────────────────────
def sandy(im, y0, x0, x1):
    for x in range(x0, x1 + 1):
        if (x * 7) % 5 < 3: px(im, x, y0, SAND if x % 3 else LIGHT)
    for x in (x0 + 3, x1 - 5):
        px(im, x, y0 + 1, SAND); px(im, x, y0 + 2, MID)


def nests():
    out = []
    for i, im in enumerate(M.nests()):
        im = im.copy()
        if i < 2: sandy(im, 18, 3, 20)
        out.append(im)
    return out


def shops():
    out = []
    for im in M.shops():
        im = im.copy()
        sandy(im, 20, 3, 20)
        out.append(im)
    return out


# ── El Sopladunas en pequeño (24x26), mirando a la izquierda como los otros ──────────────────────────────────────
R_, S_, C_, D_ = SB.RED, SB.STEEL, SB.CANVAS, SB.SAND
PAL = {'o': R_[0], 'r': R_[1], 'm': R_[2], 'l': R_[3], 'k': S_[0], 'g': S_[1], 's': S_[2], 'w': S_[3],
       'c': C_[0], 'v': C_[1], 'V': C_[2], 'L': C_[3], 'a': D_[2], 'A': D_[3], 'x': D_[1]}
HOPPER = ['...aAAa...', 'oooooooooo', 'olllmmmmro', '.olmmmmro.', '..olmmro..']
TORN   = ['..........', 'ooo..ooooo', 'ollo.ommro', '.olmo.mro.', '..olmmro..']
BODY   = ['oooooooooooooo', 'ollllllllllllo', 'ommmkkkmmmmmmo', 'ommmkwkmmmmmro', 'ommmkkkmmommro', 'orrrrrrrrrrrro', 'oooooooooooooo']
SKIRT  = ['.cccccccccccccccccc.', 'cLLLLLLLLLLLLLLLLLLc', 'cVVvVVVvVaaVvVVVvVVc', 'cvvvvvvvvaavvvvvvvvc', 'cccccccccccccccccccc']
FAN    = ['..kkkkk..', '.kwwkssk.', 'kswwkkssk', 'ksswwkssk', 'kkkswkkkk', 'kwwwrrwwk', 'kkkkwskkk', 'ksskwwssk', 'ksskkwwsk', '.ksskwwk.', '..kkkkk..']
FANLOW = ['.kkkkkkkk.', 'kswkrrkwsk', '.kkkkkkkk.']


def machine(beaten=False):
    im = new(24, 26)
    rows(im, 3, 21, SKIRT, PAL)
    rows(im, 9, 14, BODY, PAL)
    rows(im, 10, 9, TORN if beaten else HOPPER, PAL)
    rows(im, 20, 8, ['ooo', 'omo', 'omo', 'omo', 'omo', 'omo'], PAL)          # el montante de la cabina
    if beaten:
        rows(im, 0, 23, FANLOW, PAL)                                          # el ventilador, tumbado en el suelo
        for (x, y) in ((14, 5), (15, 3), (13, 2)): px(im, x, y, S_[1])          # humo
        for (x, y) in ((14, 11), (14, 12), (13, 13)): px(im, x, y, D_[2])       # arena que se escapa
    else:
        rows(im, 0, 10, FAN, PAL)
    return im


def bosses():
    a = machine()
    return [a, machine(True), grey(a)]


def build(): return background(), pillar(), nests(), bosses(), shops()


def main():
    os.makedirs(PREV, exist_ok=True)
    art = build()
    a, b = M.mock(1280, art), M.mock(960, art)
    out = Image.new('RGB', (1280, 720 * 2 + 20), hx('20242a'))
    out.paste(a.convert('RGB'), (0, 0)); out.paste(b.convert('RGB'), (0, 740))
    J.label(out, '1280', (12, 12), 12); J.label(out, '960', (12, 752), 12)
    out.save(os.path.join(PREV, 'mapa_vista_previa.png'))
    M.sprite_sheet(art).convert('RGB').save(os.path.join(PREV, 'mapa_sprites.png'))
    print('vista previa:', os.path.join(PREV, 'mapa_vista_previa.png'), '+ mapa_sprites.png')
    if APPLY: apply(art)


def apply(art):
    bg, pil, nst, bos, shp = art
    for name, im in (('desierto_bg', bg), ('desierto_pillar', pil), ('desierto_nest-Sheet', sheet(nst)),
                     ('desierto_boss-Sheet', sheet(bos)), ('desierto_shop-Sheet', sheet(shp)), ('desierto_sign', M.sign_sheet())):
        path = os.path.join(OUT, name + '.png')
        if os.path.exists(path) and not FORCE: print('  %s ya existe: no se toca (--force)' % os.path.relpath(path, REPO)); continue
        im.save(path); print('  %-46s %dx%d' % (os.path.relpath(path, REPO), im.width, im.height))


if __name__ == '__main__':
    main()
