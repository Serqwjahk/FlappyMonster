#!/usr/bin/env python3
# tools/art/ui/make_flappy_map_taiga.py
# El MAPA DE ZONA de la TAIGA (zona 4 de la campaña Flappy; docs/gameplay/flappy-campaign.md § The zone map), como los del Valle
# (make_flappy_map.py, del que toma el nido, el mercader y el cartel), el Pantano y el Desierto. Arte a 1x; el juego lo dibuja a x4.
#   taiga_bg.png           degradado de día del cielo `taiga` + sus tres capas (make_taiga_sky.py) y nieve honda delante
#   taiga_pillar.png       el PINO TALADO de delante (18x160): el corte con sus anillos y nieve, corteza con nudos y muñones con nieve (los
#                          colores de los pilares del nivel: make_flappy_taiga) y abajo (las 10 filas de la base) raíces y nieve amontonada
#   taiga_nest-Sheet.png   el nido de una etapa (24x22 ×3): el del Valle con nieve en el borde y un carámbano
#   taiga_boss-Sheet.png   el icono del jefe: el TALAPINOS en pequeño (colores de make_pinechopper.py), 24x26 ×3: abierto, vencido (sin
#                          zancos, la sierra en el suelo y la caldera llena de nieve), cerrado
#   taiga_shop-Sheet.png   la tienda: el mercader del Valle con nieve en el nido (30x24 ×2)
#   taiga_sign.png         el cartel de la tienda (el del Valle)
# Por defecto solo la VISTA PREVIA (fuera del repo): ~/FlappyMonster_pruebas/taiga/mapa_vista_previa.png (+ mapa_sprites.png)
# --apply escribe en assets/images/flappy/map/ (no pisa lo que exista; --force sí: nadie los ha retocado a mano).
# Desde la raíz del repo:
#     ~/.venvs/fm-music/bin/python tools/art/ui/make_flappy_map_taiga.py [--apply [--force]]
import os, sys, random
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
for d in ('tools/art/world', 'tools/art/bosses'): sys.path.insert(0, os.path.join(REPO, d))
sys.path.insert(0, HERE)
_argv, sys.argv = sys.argv, sys.argv[:1]          # (los generadores importados leen sys.argv al importarse)
import make_flappy_map as M                       # nido, mercader, cartel, vista previa del mapa
import make_taiga_sky as TS                       # el cielo de la Taiga
import make_flappy_taiga as FT                    # la corteza de sus pinos y su nieve
import make_pinechopper as PC                     # la paleta del Talapinos
sys.argv = _argv

APPLY = '--apply' in sys.argv
FORCE = '--force' in sys.argv
PREV = os.path.expanduser('~/FlappyMonster_pruebas/taiga')
OUT = M.OUT
J, hx, px, rows, new, grey, sheet = M.J, M.hx, M.px, M.rows, M.new, M.grey, M.sheet
PILLAR_H, BASE_H, GROUND = M.PILLAR_H, M.BASE_H, M.GROUND
O, W, SL, SM, SD = FT.O, FT.SW, FT.SL, FT.SM, FT.SD
# los sitios de Zones.lua (solo para la vista previa)
M.EXAMPLE = [('shop', 0.08, 0.58), ('open', 0.27, 0.46), ('locked', 0.47, 0.56), ('locked', 0.66, 0.40), ('boss', 0.88, 0.50)]


# ── El fondo: el día de la Taiga, sus tres capas y la nieve honda ────────────────────────────────────────────────
def background():
    WI, H = 320, 180
    grads, layers = TS.build()
    cv = grads['day'].resize((WI, H), Image.NEAREST).convert('RGBA')
    for name in ('far', 'mid', 'near'):
        im = layers[name]
        cv.alpha_composite(im, (0, H - im.height))
    r = random.Random(12)
    for x in range(WI):                                       # (desde donde se hunden los troncos: bultos suaves)
        top = GROUND + 2 + (0, 0, 1, 1, 1, 0, 0, 0, 1, 1)[(x // 4) % 10]
        for y in range(top, H):
            cv.putpixel((x, y), W if y < top + 2 else SL if y < top + 7 else SM if y < top + 17 else SD)
    for _ in range(40):                                       # hoyos y destellos
        x, y, n = r.randrange(WI), GROUND + 6 + r.randrange(H - GROUND - 7), 3 + r.randrange(6)
        for i in range(n): cv.putpixel(((x + i) % WI, y), W if y < GROUND + 10 else SL if y < GROUND + 20 else SM)
    return cv


# ── El pino talado de delante (18 de ancho; el tronco, 14 con contorno) ──────────────────────────────────────────
BARK = [O, FT.BL, FT.BM, FT.BM, FT.BM, FT.BM, FT.BM, FT.BM, FT.BM, FT.BD, FT.BD, FT.BK, FT.BK, O]


def stub(im, y, right):
    """un muñón de rama con su montoncito de nieve"""
    x0, d = (15, 1) if right else (2, -1)
    for i in range(3): px(im, x0 + d * i if i < 2 else x0 + d * 2, y, W if i else SL)
    for i in range(2):
        px(im, x0 + d * i, y + 1, FT.BM); px(im, x0 + d * i, y + 2, O)
    px(im, x0 + d * 2, y + 1, O)


def pillar():
    im = new(18, PILLAR_H)
    r = random.Random(23)
    for y in range(6, PILLAR_H):
        for i, c in enumerate(BARK): px(im, 2 + i, y, c)
    for _ in range(46):                                       # la corteza: surcos verticales, partidos
        x, y, n = 4 + r.randrange(9), 8 + r.randrange(PILLAR_H - 24), 3 + r.randrange(5)
        for i in range(n): px(im, x, y + i, FT.BD if x < 11 else FT.BK)
    for (x, y) in ((6, 34), (9, 66), (5, 97), (8, 128)):       # nudos
        rows(im, x, y, ['.kk.', 'kLdk', 'kddk', '.kk.'], {'k': FT.BK, 'L': FT.BL, 'd': FT.BD})
    # el corte: la testa con sus anillos, y la nieve que se le ha quedado encima por la izquierda
    rows(im, 1, 0, ['..oooooooooooo..', '.owwwwwwwwwwwwo.', 'owwwllllwcccmmwo', 'olwwwwlllcmmccmo', 'odlllwlcccccccdo', '.oddllddddddddo.', '..oolnoooolnoo..'],
         {'o': O, 'w': W, 'l': SL, 'n': SM, 'c': FT.WL, 'm': FT.WM, 'd': FT.BD})
    for (y, right) in ((22, True), (52, False), (84, True), (113, False)): stub(im, y, right)
    # la base: raíces que se abren y la nieve amontonada
    b = PILLAR_H - BASE_H
    for y in range(b + 3, PILLAR_H):
        k = (y - b - 3) // 3
        if k: px(im, 2 - min(k, 2), y, O); px(im, 15 + min(k, 2), y, O)
        for j in range(1, min(k, 2) + 1): px(im, 2 - j + 1, y, FT.BL); px(im, 15 + j - 1, y, FT.BK)
    for x in range(18):
        h = (3, 4, 4, 5, 5, 4, 4, 3, 3, 3, 3, 3, 4, 4, 5, 4, 4, 3)[x]
        for y in range(PILLAR_H - h, PILLAR_H): px(im, x, y, W if y < PILLAR_H - h + 2 else SL)
    assert im.getpixel((9, b))[3] == 255
    return im


# ── El nido: el del Valle con nieve en el borde y un carámbano ───────────────────────────────────────────────────
def snowy(im, y0, x0, x1):
    for x in range(x0, x1 + 1):
        if (x * 5) % 7 < 5: px(im, x, y0, W); px(im, x, y0 + 1, SL if x % 3 else SM)
    for x, n in ((x0 + 3, 3), (x1 - 4, 2)):
        for i in range(n): px(im, x, y0 + 2 + i, SL if i < n - 1 else SM)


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
        im = im.copy()
        snowy(im, 18, 3, 20)
        out.append(im)
    return out


# ── El Talapinos en pequeño (24x26), mirando a la izquierda como los otros ───────────────────────────────────────
R_, S_, W_, C_, H_, N_ = PC.RED, PC.STEEL, PC.WOOD, PC.CUT, PC.HOT, PC.SNOW
PAL = {'o': R_[0], 'r': R_[1], 'm': R_[2], 'l': R_[3], 'k': S_[0], 'g': S_[1], 's': S_[2], 'w': S_[3], 'O': W_[0], 'D': W_[1], 'B': W_[2], 'L': W_[3],
       'c': C_[0], 'e': C_[2], 'h': H_[2], 'H': H_[1], 'n': N_[3], 'N': N_[2], 'b': N_[1]}
FUNNEL = ['ooooooooo', 'ohhhhhhho', '.olmmmro.', '.olmmmro.', '..olmro..']
FULL   = ['..nnnnN..', '.nnNnnNb.', 'oNNnNNbNo', '.oNmmbro.', '..olmro..']
CABIN  = ['OOOOOOOOOOOOOO', 'eLLLLLLLLLLLLc', 'cDDDDDDDDDDDDe', 'OLLLLkkkLLLLLO', 'eBBBBkhkBBBBBc', 'cDDDDkkkDDDDDe', 'OLLLLLLLLLLLLO', 'eDDDDDDDDDDDDc', 'oooooooooooooo', 'olmmmmmmmmmmro', 'oooooooooooooo']
SAW    = ['..k.kk.k.', '.kswsskk.', 'kswssssgk', '.sssrrsgk', 'kksrmmrsk', 'kgsrmmrww', 'kgssrrwsk', 'kggsswsk.', '.kkggssk.', '..k.kk.k.']
SAWLOW = ['..kkkkkk..', 'kgswrrwsgk', '..kkkkkk..']


def machine(beaten=False):
    im = new(24, 26)
    y = 4 if not beaten else 10
    rows(im, 12, y, FULL if beaten else FUNNEL, PAL)
    rows(im, 21, y - 1, ['oo', 'mo', 'mo', 'mo', 'mo', 'mo'], PAL)              # el respaldo del asiento
    if beaten: rows(im, 2, 23, SAWLOW, PAL)                                   # la sierra, tumbada, medio debajo
    rows(im, 9, y + 5, CABIN, PAL)
    if beaten:
        px(im, 15, y + 9, S_[1])                                              # (la caldera, apagada)
        for x in (10, 11, 14, 15, 18, 21): px(im, x, 25, N_[2])
    else:
        for x in (9, 15): rows(im, x, 20, ['OLO', 'OLO', 'kgk', 'OLO', 'OLO', 'OLO'], PAL)           # los zancos, sobre el corte
        for x in (8, 14): rows(im, x, 25, ['OOOOO'], PAL)
        rows(im, 1, 9, SAW, PAL)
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
    for name, im in (('taiga_bg', bg), ('taiga_pillar', pil), ('taiga_nest-Sheet', sheet(nst)),
                     ('taiga_boss-Sheet', sheet(bos)), ('taiga_shop-Sheet', sheet(shp)), ('taiga_sign', M.sign_sheet())):
        path = os.path.join(OUT, name + '.png')
        if os.path.exists(path) and not FORCE: print('  %s ya existe: no se toca (--force)' % os.path.relpath(path, REPO)); continue
        im.save(path); print('  %-46s %dx%d' % (os.path.relpath(path, REPO), im.width, im.height))


if __name__ == '__main__':
    main()
