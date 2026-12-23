#!/usr/bin/env python3
# tools/art/ui/make_flappy_map_tundra.py
# El MAPA DE ZONA de la TUNDRA (zona 5 de la campaña Flappy; docs/gameplay/flappy-campaign.md § The zone map), como los del Valle
# (make_flappy_map.py, del que toma el nido, el mercader y el cartel), el Pantano, el Desierto y la Taiga. Arte a 1x; el juego lo dibuja a x4.
#   tundra_bg.png           la noche del cielo `tundra` con su aurora y sus tres capas (make_tundra_sky.py) y el mar helado delante
#   tundra_pillar.png       el PILAR DE HIELO de delante (18x160): nieve arriba, vetas, carámbanos y abajo (10 filas de base) la placa rota
#   tundra_nest-Sheet.png   el nido de una etapa (24x22 ×3): el del Valle con nieve en el borde y carámbanos
#   tundra_boss-Sheet.png   el icono del jefe: el ROMPEHIELOS en pequeño (colores de make_icebreaker.py), 24x26 ×3: abierto, vencido (el
#                           foco roto y caído, y el casco atrapado en hielo), cerrado
#   tundra_shop-Sheet.png   la tienda: el mercader del Valle con nieve en el nido (30x24 ×2)
#   tundra_sign.png         el cartel de la tienda (el del Valle)
# Por defecto solo la VISTA PREVIA (fuera del repo): ~/FlappyMonster_pruebas/tundra/mapa_vista_previa.png (+ mapa_sprites.png)
# --apply escribe en assets/images/flappy/map/ (no pisa lo que exista; --force sí: nadie los ha retocado a mano).
# Desde la raíz del repo:
#     ~/.venvs/fm-music/bin/python tools/art/ui/make_flappy_map_tundra.py [--apply [--force]]
import os, sys, random
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
for d in ('tools/art/world', 'tools/art/bosses'): sys.path.insert(0, os.path.join(REPO, d))
sys.path.insert(0, HERE)
_argv, sys.argv = sys.argv, sys.argv[:1]          # (los generadores importados leen sys.argv al importarse)
import make_flappy_map as M                       # nido, mercader, cartel, vista previa del mapa
import make_tundra_sky as TS                      # el cielo de la Tundra
import make_icebreaker as IB                      # la paleta del Rompehielos
sys.argv = _argv

APPLY = '--apply' in sys.argv
FORCE = '--force' in sys.argv
PREV = os.path.expanduser('~/FlappyMonster_pruebas/tundra')
OUT = M.OUT
J, hx, px, rows, new, grey, sheet = M.J, M.hx, M.px, M.rows, M.new, M.grey, M.sheet
PILLAR_H, BASE_H, GROUND = M.PILLAR_H, M.BASE_H, M.GROUND
# (los colores del hielo, la nieve y el mar de make_flappy_tundra.py, que escribe al importarse)
O = hx('182242')
IW, IL, IM, ID, IK = [hx(c) for c in ('ffffff', 'ceeeff', '86c4f0', '528ece', '325ea0')]
W, SL, SM = [hx(c) for c in ('ffffff', 'deecfc', 'b2ccec')]
WL, WM, WD, WK = [hx(c) for c in ('4084b0', '245a8a', '163a60', '0e2846')]
# los sitios de Zones.lua (solo para la vista previa)
M.EXAMPLE = [('shop', 0.08, 0.57), ('open', 0.27, 0.45), ('locked', 0.47, 0.55), ('locked', 0.66, 0.41), ('boss', 0.88, 0.51)]


# ── El fondo: la noche, la aurora, las tres capas y el mar helado con sus placas ─────────────────────────────────
def background():
    WI, H = 320, 180
    grads, layers = TS.build()
    cv = grads['night'].resize((WI, H), Image.NEAREST).convert('RGBA')
    for name in ('aurora', 'aurora2'):                       # (la luz se SUMA, como en el juego)
        im = layers[name]
        for x in range(WI):
            for y in range(min(H, im.height)):
                c, d = im.getpixel((x % im.width, y)), cv.getpixel((x, y))
                if c[3]: cv.putpixel((x, y), tuple(min(255, d[i] + int(c[i] * .55)) for i in range(3)) + (255,))
    for name in ('far', 'mid', 'near'):
        r_, g_, b_, a_ = layers[name].split()                   # (y con el tono de la noche: Sky.lua, `tints`)
        im = Image.merge('RGBA', [c.point(lambda v, k=k: int(v * k)) for c, k in ((r_, .74), (g_, .84), (b_, .96))] + [a_])
        for x in range(0, WI, im.width): cv.alpha_composite(im.crop((0, 0, min(im.width, WI - x), im.height)), (x, H - im.height))
    r = random.Random(31)
    for y in range(GROUND + 2, H):
        k = y - GROUND - 2
        for x in range(WI): cv.putpixel((x, y), IL if k == 0 else WL if k < 5 else WM if k < 13 else WD if k < 26 else WK)
    x = 0
    while x < WI:                                              # las placas de la orilla: hielo, casi seguido
        n = 10 + r.randrange(16)
        for i in range(x, min(WI, x + n)):
            cv.putpixel((i, GROUND + 1), W); cv.putpixel((i, GROUND + 2), IW)
            if x < i < x + n - 1: cv.putpixel((i, GROUND + 3), IM)
        x += n + 1 + r.randrange(3)
    for _ in range(9):                                        # y sueltas, más abajo
        x, y, n = r.randrange(WI - 20), GROUND + 9 + r.randrange(max(1, H - GROUND - 14)), 6 + r.randrange(9)
        for i in range(n):
            cv.putpixel((x + i, y), SL)
            if 0 < i < n - 1: cv.putpixel((x + i, y + 1), IM); cv.putpixel((x + i, y + 2), ID)
    for _ in range(46):                                        # brillos del agua (la aurora, verde)
        x, y, n = r.randrange(WI - 8), GROUND + 6 + r.randrange(H - GROUND - 7), 2 + r.randrange(5)
        c = hx('3fae9a') if y < GROUND + 16 and r.random() < .4 else WL if y < GROUND + 15 else WM
        for i in range(n):
            if cv.getpixel((x + i, y))[:3] in (WL[:3], WM[:3], WD[:3], WK[:3]): cv.putpixel((x + i, y), c)
    return cv


# ── El pilar de hielo de delante (18 de ancho; el cuerpo, 14 con contorno) ───────────────────────────────────────
ICE = [O, IW, IL, IL, IM, IM, IM, IM, IM, IM, ID, ID, IK, O]


def pillar():
    im = new(18, PILLAR_H)
    r = random.Random(8)
    for y in range(6, PILLAR_H):
        for i, c in enumerate(ICE): px(im, 2 + i, y, c)
    for _ in range(22):                                        # vetas en diagonal
        x, y, n = 5 + r.randrange(6), 10 + r.randrange(PILLAR_H - 34), 3 + r.randrange(4)
        for i in range(n):
            if 3 < x + i // 2 < 14: px(im, x + i // 2, y + i, IL if r.random() < .6 else ID)
    for (x, y) in ((6, 40), (9, 78), (5, 112)):                # burbujas atrapadas
        rows(im, x, y, ['.w.', 'w.d', '.d.'], {'w': IW, 'd': ID})
    # la nieve de arriba, con sus carámbanos
    rows(im, 1, 0, ['..oooooooooooo..', '.owwwwwwwwwwwwo.', 'owwwwwwwwwwwllno', 'owwwwwwwwwlllnno', 'ollwwllwwlllnnno', '.onlonnlonllonn.', '..oiooilooilooo.'],
         {'o': O, 'w': W, 'l': SL, 'n': SM, 'i': IL})
    for (x, n) in ((4, 5), (8, 3), (12, 6)):
        for i in range(n): px(im, x, 7 + i, IW if i < n - 1 else IL)
    for (y, right) in ((46, True), (92, False), (124, True)):  # repisas con nieve
        x0, d = (15, 1) if right else (2, -1)
        for i in range(3): px(im, x0 + d * i, y, W); px(im, x0 + d * i, y + 1, O if i == 2 else IM); px(im, x0 + d * i, y + 2, O if i < 2 else (0, 0, 0, 0))
    # la base: la placa rota alrededor
    b = PILLAR_H - BASE_H
    for y in range(b + 4, PILLAR_H):
        k = min(2, (y - b - 4) // 2)
        for j in range(k): px(im, 2 - j, y, IL); px(im, 15 + j, y, ID)
        px(im, 2 - k, y, O); px(im, 15 + k, y, O)
    for x in range(18):
        h = (2, 3, 3, 4, 3, 3, 2, 2, 3, 3, 2, 2, 3, 4, 4, 3, 3, 2)[x]
        for y in range(PILLAR_H - h, PILLAR_H): px(im, x, y, W if y < PILLAR_H - h + 2 else SL)
    assert im.getpixel((9, b))[3] == 255
    return im


# ── El nido y la tienda: los del Valle con nieve y carámbanos ────────────────────────────────────────────────────
def snowy(im, y0, x0, x1):
    for x in range(x0, x1 + 1):
        if (x * 5) % 7 < 5: px(im, x, y0, W); px(im, x, y0 + 1, SL if x % 3 else SM)
    for x, n in ((x0 + 2, 3), (x0 + 5, 2), (x1 - 5, 4), (x1 - 2, 2)):
        for i in range(n): px(im, x, y0 + 2 + i, IL if i < n - 1 else IM)


def nests():
    out = []
    for i, im in enumerate(M.nests()):
        im = im.copy()
        if i < 2:
            keep = im.crop((5, 0, 13, 22))                      # (donde está el huevo, ramitas: blanco sobre blanco no se ve)
            snowy(im, 16, 3, 20); im.paste(keep, (5, 0))
        out.append(im)
    return out


def shops():
    out = []
    for im in M.shops():
        im = im.copy(); snowy(im, 18, 3, 20); out.append(im)
    return out


# ── El Rompehielos en pequeño (24x26), mirando a la izquierda como los otros ─────────────────────────────────────
R_, H_, S_, C_, L_ = IB.RED, IB.HULL, IB.STEEL, IB.CREAM, IB.LAMP
PAL = {'o': R_[0], 'r': R_[1], 'm': R_[2], 'l': R_[3], 'k': H_[0], 'h': H_[1], 'H': H_[2], 'j': H_[3], 'K': S_[0], 'g': S_[1], 's': S_[2], 'w': S_[3],
       'C': C_[0], 'e': C_[1], 'c': C_[2], 'v': C_[3], 'd': L_[0], 'y': L_[1], 'Y': L_[2], 'n': W, 'N': SL, 'b': SM, 'i': IL, 'I': IM, 'D': ID, 'O': O}
LAMP_ON  = ['.ooooooo', 'YolllllO', 'Yymmmmmo', 'YymmmmmO', 'Yyrrrrro', '.ooooooo', '.KggK...']
LAMP_OUT = ['..oooo..', '.ollmmo.', 'dolmmmro', 'kdommrro', '.kdorro.', '..kooo..']
BRIDGE   = ['nnnnnnnnnn', 'CvvvvvvvvC', 'CccccccceC', 'CcCCcCCceC', 'CcyYcyYceC', 'CccccccceC']
FUNNEL   = ['kkkk', 'olro', 'occo', 'olro', 'olro', 'olro', 'olro', 'olro']
HULL     = ['jjjjjjjjjjjjjjjjjjjjjjjk', 'wsHHnHHHHHHnHHHHHHnHHHhk', '.wsHHHkkHHHkkHHHkkHHHhk', '.kwsHHkkHHHkkHHHkkHHhhk', '..kwsccccccccccccccccek', '...kwsmmmmmmmmmmmmmmrk.',
            '....kwsrrrrrrrrrrrrrrk.', '.....kkkkkkkkkkkkkkkk..']


def machine(beaten=False):
    im = new(24, 26)
    y = 18
    rows(im, 20, y - 8, FUNNEL, PAL)
    for k in range(7 if not beaten else 11, 18): px(im, 8, k, S_[3]); px(im, 9, k, S_[1]); px(im, 7, k, S_[0]); px(im, 10, k, S_[0])       # el mástil
    rows(im, 11, y - 6, BRIDGE, PAL)
    if beaten:
        for (x, k) in ((14, 16), (15, 16), (17, 16), (18, 16)): px(im, x, k, C_[0])                                                    # (ventanas apagadas)
    rows(im, 0, y, HULL, PAL)
    rows(im, 2, y - 1, ['g.g.g'], PAL)
    if not beaten: rows(im, 4, 1, LAMP_ON, PAL)
    else:
        rows(im, 1, 12, LAMP_OUT, PAL)                                                                                                 # el foco, caído en la proa
        for x in range(24):                                                                                                            # atrapado en el hielo
            h = (4, 5, 6, 5, 4, 3, 3, 2, 2, 3, 3, 2, 2, 2, 3, 4, 3, 3, 4, 5, 6, 6, 5, 3)[x]
            for k in range(h): px(im, x, 25 - k, W if k == h - 1 else IL if k > h - 3 else IM if x % 5 else ID)
        for x in range(12, 20): px(im, x, 11, W)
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
    for name, im in (('tundra_bg', bg), ('tundra_pillar', pil), ('tundra_nest-Sheet', sheet(nst)),
                     ('tundra_boss-Sheet', sheet(bos)), ('tundra_shop-Sheet', sheet(shp)), ('tundra_sign', M.sign_sheet())):
        path = os.path.join(OUT, name + '.png')
        if os.path.exists(path) and not FORCE: print('  %s ya existe: no se toca (--force)' % os.path.relpath(path, REPO)); continue
        im.save(path); print('  %-46s %dx%d' % (os.path.relpath(path, REPO), im.width, im.height))


if __name__ == '__main__':
    main()
