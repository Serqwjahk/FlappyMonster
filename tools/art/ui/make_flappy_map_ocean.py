#!/usr/bin/env python3
# tools/art/ui/make_flappy_map_ocean.py
# El MAPA DE ZONA del OCÉANO (zona 6 de la campaña Flappy; docs/gameplay/flappy-campaign.md § The zone map), como los del Valle
# (make_flappy_map.py, del que toma el nido, el mercader y el cartel) y las demás zonas. Arte a 1x; el juego lo dibuja a x4.
#   oceano_bg.png           el cielo `ocean` de día con sus tres capas (make_ocean_sky.py: el archipiélago en el horizonte) y el mar delante
#   oceano_pillar.png       el PILAR DE ROCA de delante (18x160): losa con algas arriba, percebes y abajo (10 filas de base) la espuma
#   oceano_nest-Sheet.png   el nido de una etapa (24x22 ×3): el del Valle con algas y un percebe
#   oceano_boss-Sheet.png   el icono del jefe: el ARMATOSTE en pequeño (colores de make_armatoste.py), 24x26 ×3: abierto, vencido (caído
#                           sobre el pilar: el rotor partido y el motor apagado), cerrado
#   oceano_shop-Sheet.png   la tienda: el mercader del Valle con algas en el nido (30x24 ×2)
#   oceano_sign.png         el cartel de la tienda (el del Valle)
# Por defecto solo la VISTA PREVIA (fuera del repo): ~/FlappyMonster_pruebas/oceano/mapa_vista_previa.png (+ mapa_sprites.png)
# --apply escribe en assets/images/flappy/map/ (no pisa lo que exista; --force sí: nadie los ha retocado a mano).
# Desde la raíz del repo:
#     ~/.venvs/fm-music/bin/python tools/art/ui/make_flappy_map_ocean.py [--apply [--force]]
import os, sys, random
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
for d in ('tools/art/world', 'tools/art/bosses'): sys.path.insert(0, os.path.join(REPO, d))
sys.path.insert(0, HERE)
_argv, sys.argv = sys.argv, sys.argv[:1]          # (los generadores importados leen sys.argv al importarse)
import make_flappy_map as M                       # nido, mercader, cartel, vista previa del mapa
import make_ocean_sky as OS                       # el cielo del Océano
import make_armatoste as AR                       # la paleta del Armatoste
sys.argv = _argv

APPLY = '--apply' in sys.argv
FORCE = '--force' in sys.argv
PREV = os.path.expanduser('~/FlappyMonster_pruebas/oceano')
OUT = M.OUT
J, hx, px, rows, new, grey, sheet = M.J, M.hx, M.px, M.rows, M.new, M.grey, M.sheet
PILLAR_H, BASE_H, GROUND = M.PILLAR_H, M.BASE_H, M.GROUND
# (los colores del agua, la roca y las algas de make_flappy_ocean.py, que escribe al importarse)
O = hx('16263f')
FOAM, FOAM2 = hx('ffffff'), hx('c8ecf6')
S1, S2, S3, S4 = [hx(c) for c in ('5cc0dc', '3498c8', '2478b0', '1a5c98')]
RK = [hx(c) for c in ('2a2c3e', '4a4e62', '6c7084', '8e92a2', 'b4b8c0')]
WEED, WEEDL = hx('2e7a56'), hx('58b06c')
BARN, BARND = hx('f0e4cc'), hx('b49c84')
# los sitios de Zones.lua (solo para la vista previa)
M.EXAMPLE = [('shop', 0.08, 0.57), ('open', 0.27, 0.46), ('locked', 0.47, 0.55), ('locked', 0.66, 0.41), ('boss', 0.88, 0.44)]


# ── El fondo: el cielo de día, sus tres capas y el mar delante ───────────────────────────────────────────────────
def background():
    WI, H = 320, 180
    grads, layers = OS.build()
    cv = grads['day'].resize((WI, H), Image.NEAREST).convert('RGBA')
    for (x, y, k) in ((62, 22, 1), (170, 14, 0), (250, 34, 1)):   # nubes
        rows(cv, x, y, ['......wwwwww.........', '...wwwwwwwwwwww......', '.wwwwwwwwwwwwwwwwww..', 'wwwwwwwwwwwwwwwwwwwww', '.lllllllllllllllllll.'][k:], {'w': hx('f6fbff'), 'l': hx('d8e6f4')})
    for name in ('far', 'mid', 'near'):
        im = layers[name]
        for x in range(0, WI, im.width): cv.alpha_composite(im.crop((0, 0, min(im.width, WI - x), im.height)), (x, H - im.height))
    r = random.Random(31)
    for y in range(GROUND + 2, H):
        k = y - GROUND - 2
        for x in range(WI): cv.putpixel((x, y), FOAM if k == 0 else S1 if k < 4 else S2 if k < 12 else S3 if k < 26 else S4)
    for x in range(WI):                                       # la espuma de la orilla
        if (x * 7) % 11 < 6: cv.putpixel((x, GROUND + 3), FOAM2)
        if (x // 5 * 3) % 7 < 3: cv.putpixel((x, GROUND + 1), FOAM)
    for _ in range(56):                                        # brillos del agua
        x, y, n = r.randrange(WI - 8), GROUND + 6 + r.randrange(H - GROUND - 7), 2 + r.randrange(5)
        for i in range(n): cv.putpixel((x + i, y), S1 if y < GROUND + 15 else S2)
    return cv


# ── El pilar de roca de delante (18 de ancho; el cuerpo, 14 con contorno) ────────────────────────────────────────
ROCK = [O, RK[3], RK[3], RK[2], RK[2], RK[2], RK[2], RK[2], RK[2], RK[1], RK[1], RK[1], RK[0], O]


def pillar():
    im = new(18, PILLAR_H)
    r = random.Random(8)
    for y in range(6, PILLAR_H):
        for i, c in enumerate(ROCK): px(im, 2 + i, y, c)
    for _ in range(26):                                        # grietas
        x, y, n = 4 + r.randrange(7), 12 + r.randrange(PILLAR_H - 30), 2 + r.randrange(3)
        for i in range(n): px(im, x + i, y, RK[1]); px(im, x + i, y + 1, RK[3] if r.random() < .4 else RK[2])
    for _ in range(18):                                        # percebes, más cuanto más abajo
        x, y = 4 + r.randrange(9), 18 + int((r.random() ** .6) * (PILLAR_H - 40))
        px(im, x, y, BARN); px(im, x + 1, y, BARND); px(im, x, y + 1, BARND)
    rows(im, 1, 0, ['..oooooooooooo..', '.o44444444433ro.', 'o4443444344333ro', 'og44333333333rgo', 'oGgGgggGggGgggGo', '.oGogGooGgogGoo.', '..o.oo..oo.oo...'],
         {'o': O, '4': RK[4], '3': RK[3], 'r': RK[2], 'g': WEED, 'G': WEEDL})
    for (x, n) in ((4, 6), (7, 3), (9, 8), (13, 5)):
        for i in range(n): px(im, x + (i // 3) % 2, 6 + i, WEEDL if i % 3 == 0 else WEED)
    b = PILLAR_H - BASE_H
    for y in range(b, PILLAR_H - 3):                           # la marca de la marea: algas
        for x in range(3, 15):
            if (x * 5 + y * 3) % 7 < 4: px(im, x, y, WEED if (x + y) % 3 else WEEDL)
    for x in range(18):                                        # y la espuma, alrededor
        h = (2, 3, 3, 4, 3, 3, 2, 2, 3, 3, 2, 2, 3, 4, 4, 3, 3, 2)[x]
        for y in range(PILLAR_H - h, PILLAR_H): px(im, x, y, FOAM if y < PILLAR_H - h + 2 else FOAM2)
    assert im.getpixel((9, b))[3] == 255
    return im


# ── El nido y la tienda: los del Valle con algas ─────────────────────────────────────────────────────────────────
def weedy(im, y0, x0, x1):
    for x, n in ((x0 + 1, 3), (x0 + 4, 5), (x0 + 5, 3), (x1 - 7, 2), (x1 - 4, 4), (x1 - 1, 3)):
        for i in range(n): px(im, x + (i // 2) % 2, y0 + i, WEEDL if i % 2 == 0 else WEED)
    x = (x0 + x1) // 2 + 2
    px(im, x, y0 + 2, BARN); px(im, x + 1, y0 + 2, BARN); px(im, x, y0 + 3, BARND); px(im, x + 1, y0 + 3, BARND)


def nests():
    out = []
    for i, im in enumerate(M.nests()):
        im = im.copy()
        if i < 2: weedy(im, 16, 3, 20)
        out.append(im)
    return out


def shops():
    out = []
    for im in M.shops():
        im = im.copy(); weedy(im, 18, 3, 20); out.append(im)
    return out


# ── El Armatoste en pequeño (24x26), mirando a la izquierda como los otros ───────────────────────────────────────
R_, T_, W_, G_, D_, C_, F_, K_ = AR.RED, AR.STEEL, AR.WOOD, AR.GREEN, AR.SAND, AR.CREAM, AR.FIRE, AR.COLD
PAL = {'o': R_[0], 'r': R_[1], 'm': R_[2], 'l': R_[3], 'K': T_[0], 'g': T_[1], 's': T_[2], 'w': T_[3], 'b': W_[0], 'B': W_[2], 'v': W_[3], 'G': G_[0], 'n': G_[2],
       'N': G_[3], 'D': D_[0], 'e': D_[1], 'd': D_[2], 'f': D_[3], 'c': C_[2], 'y': F_[1], 'Y': F_[2], 'x': F_[3], 'k': K_[0], 'h': K_[2]}
ROTOR = ['vvvvvvvvvoooovvvvvvvvv', 'bbbbbbbbbolmobbbbbbbbb', '.........oooo.........']
BROKEN = ['.........oooo.........', '.....vvvvolmovvb......', '....vbbbboooobbvb.....', '...vb..........bv.....']
HULL = ['.KK....KKKKKKKKK.KsKsKs.',
        'KsggKKKg..g..g.g.KgKgKg.',
        'KgKKggKooooooooobbbbbbbb',
        '.K.KKKolllllllllbBvBvBvb',
        '..oollKKmmmmGGGGmmmmmmo.',
        '.oKyYKyYYKmmGNnGmKKKKmo.',
        '.oKKYKKYxKmmGnnGKyyyyKo.',
        'KggggggggKmmGGGGKyxxYKo.',
        'KwKwKwKwKKmmbBBbKyxYyKo.',
        '.KwKwKwKKsKmbBvbmKyyKmo.',
        'KKKwKwKwKsKrrrrrrrKKrro.',
        'KgggggggggKoooooooooooo.',
        '.KKKKKKKKK...KwKs.......',
        '............KwsgsK......',
        '............KsoogK......',
        '............KgoosK......',
        '............KsgsKK......',
        '.............KK.K.......']


def machine(beaten=False):
    im = new(24, 26)
    d = 6 if beaten else 0                                     # (vencido: caído sobre el pilar, sin sierra)
    for y in range(3 + d, 9 + d): px(im, 11, y, T_[0]); px(im, 12, y, T_[2]); px(im, 13, y, T_[0])
    rows(im, 1, d, BROKEN if beaten else ROTOR, PAL)
    rows(im, 0, 8 + d, HULL[:12], {**PAL, 'y': K_[1], 'Y': K_[2], 'x': K_[3]}) if beaten else rows(im, 0, 8, HULL, PAL)
    if beaten:
        for (x, y) in ((16, 13), (17, 10), (16, 7), (18, 4)):             # un hilo de humo
            for (dx, dy) in ((0, 0), (1, 0), (0, 1), (1, 1)): px(im, x + dx, y + dy, C_[2])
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
    for name, im in (('oceano_bg', bg), ('oceano_pillar', pil), ('oceano_nest-Sheet', sheet(nst)),
                     ('oceano_boss-Sheet', sheet(bos)), ('oceano_shop-Sheet', sheet(shp)), ('oceano_sign', M.sign_sheet())):
        path = os.path.join(OUT, name + '.png')
        if os.path.exists(path) and not FORCE: print('  %s ya existe: no se toca (--force)' % os.path.relpath(path, REPO)); continue
        im.save(path); print('  %-46s %dx%d' % (os.path.relpath(path, REPO), im.width, im.height))


if __name__ == '__main__':
    main()
