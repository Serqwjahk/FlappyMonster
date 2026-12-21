#!/usr/bin/env python3
# tools/art/ui/make_flappy_map_swamp.py
# El MAPA DE ZONA del PANTANO (zona 2 de la campaña Flappy; docs/gameplay/flappy-campaign.md § The zone map), como el del
# Valle (make_flappy_map.py, del que toma el nido, el mercader y el cartel). Arte a 1x; el juego lo dibuja a x4.
#   pantano_bg.png           degradado de día del cielo `swamp` + sus tres capas (make_swamp_sky.py): cipreses, bruma, orillas
#   pantano_pillar.png       el TRONCO de delante (18x160, como el pilar del Valle): cortado arriba (lleva el nido), corteza
#                            oscura con musgo colgando, y abajo (las 10 filas de la base) raíces que se hunden en el lodo
#   pantano_nest-Sheet.png   el nido de una etapa (24x22 ×3): el del Valle con musgo en la taza
#   pantano_boss-Sheet.png   el icono del jefe: el CHUPACIÉNAGAS en pequeño (balsa, depósito, bolsa, manguera y boquilla; los
#                            colores de make_swampsucker.py), 24x26 ×3: abierto, vencido (bolsa rota, boquilla caída), cerrado
#   pantano_shop-Sheet.png   la tienda: el mercader del Valle en un nido con musgo (30x24 ×2)
#   pantano_sign.png         el cartel de la tienda (el del Valle)
# Por defecto solo la VISTA PREVIA (fuera del repo): ~/FlappyMonster_pruebas/pantano/mapa_vista_previa.png (+ mapa_sprites.png)
# --apply escribe en assets/images/flappy/map/ (no pisa lo que exista; --force sí: nadie los ha retocado a mano).
# Desde la raíz del repo:
#     ~/.venvs/fm-music/bin/python tools/art/ui/make_flappy_map_swamp.py [--apply [--force]]
import os, sys, random
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(REPO, 'tools/art/world'))
sys.path.insert(0, os.path.join(REPO, 'tools/art/bosses'))
_argv, sys.argv = sys.argv, sys.argv[:1]          # (los generadores importados leen sys.argv al importarse)
import make_flappy_map as M                       # nido, mercader, cartel, vista previa del mapa
import make_swamp_sky as SW                       # el cielo del Pantano
import make_swampsucker as SS                     # la paleta del Chupaciénagas
sys.argv = _argv

APPLY = '--apply' in sys.argv
FORCE = '--force' in sys.argv
PREV = os.path.expanduser('~/FlappyMonster_pruebas/pantano')
OUT = M.OUT
J, hx, px, rows, new, grey, sheet = M.J, M.hx, M.px, M.rows, M.new, M.grey, M.sheet
PILLAR_H, BASE_H, GROUND = M.PILLAR_H, M.BASE_H, M.GROUND

# ── Paleta ───────────────────────────────────────────────────────────────────────────────────────────────────────
BARK = (hx('5a4c3c'), hx('3e342a'), hx('2a221c'))   # luz, cuerpo, sombra (los troncos del nivel, casi negros)
BO = hx('16120e')                                    # contorno
BJ = hx('241e18')                                    # grietas de la corteza
CUT = (hx('b4946a'), hx('8a6c4a'), hx('5e4834'))     # el corte de arriba: anillos
MOSS = (hx('a4b86a'), hx('7a9450'), hx('56703a'))    # musgo
MUDC = SS.MUD                                        # lodo (el del Chupaciénagas: oscuro → claro)


# ── El fondo: el día del Pantano y sus tres capas ─────────────────────────────────────────────────────────────────
def background():
    W, H = 320, 180
    cv = J.grad_frame(SW.GRADS['day']).resize((W, H), Image.NEAREST)
    _, layers = SW.build()
    for name in ('far', 'mid', 'near'):
        im = layers[name]
        cv.alpha_composite(im, (0, H - im.height))
    # el lodo de delante: desde la fila GROUND (donde se hunden los troncos del mapa) hasta abajo, con su borde de luz
    r = random.Random(5)
    for x in range(W):
        top = GROUND + 2 + (1 if (x // 7) % 3 == 0 else 0)
        for y in range(top, H):
            c = MUDC[2] if y == top else (MUDC[1] if y < top + 5 else MUDC[0])
            cv.putpixel((x, y), c)
        if r.random() < 0.06: cv.putpixel((x, top + 3 + r.randrange(10)), MUDC[2])     # burbujitas
    return cv


# ── El tronco de delante (18 de ancho: el corte 18, el cuerpo 16 con contorno) ───────────────────────────────────
def pillar():
    im = new(18, PILLAR_H)
    r = random.Random(11)

    def body_row(y, x0=1, x1=16):
        px(im, x0, y, BO); px(im, x1, y, BO)
        for x in range(x0 + 1, x1):
            c = BARK[1]
            if x < x0 + 4: c = BARK[0]
            elif x >= x1 - 3: c = BARK[2]
            px(im, x, y, c)
    # el corte: contorno, la madera con un anillo, y el borde de corteza
    for x in range(18): px(im, x, 0, BO)
    for y in (1, 2):
        px(im, 0, y, BO); px(im, 17, y, BO)
        for x in range(1, 17):
            c = CUT[0] if y == 1 else CUT[1]
            if x in (1, 16): c = BARK[1]
            elif y == 2 and x in (5, 12): c = CUT[2]          # el anillo
            px(im, x, y, c)
    for x in range(18): px(im, x, 3, BO)
    for y in range(4, PILLAR_H - BASE_H): body_row(y)
    for _ in range(30):                                       # grietas verticales de la corteza
        x = 3 + r.randrange(11)
        y0 = r.randrange(6, PILLAR_H - BASE_H - 6)
        for y in range(y0, y0 + 3 + r.randrange(5)): px(im, x, y, BJ)
    # musgo: un ribete bajo el corte y mechones colgando
    for x in range(1, 17): px(im, x, 4, MOSS[1] if x % 3 else MOSS[0])
    for (x, n) in ((2, 7), (5, 4), (8, 9), (11, 5), (14, 8), (15, 3)):
        for y in range(5, 5 + n): px(im, x, y, MOSS[2] if y > 5 + n // 2 else MOSS[1])
        px(im, x, 5 + n, MOSS[2])
    for y0 in (40, 78, 116):                                  # manchas de musgo más abajo (se ven en los pilares altos)
        x0 = 2 + r.randrange(8)
        for (dx, dy) in ((0, 0), (1, 0), (2, 0), (1, 1), (2, 1), (1, 2)): px(im, x0 + dx, y0 + dy, MOSS[2])
        px(im, x0 + 1, y0, MOSS[1])
    # la base: las raíces se abren y se hunden en el lodo
    b = PILLAR_H - BASE_H
    for y in range(b, PILLAR_H):
        k = min(1, (y - b) // 3)
        body_row(y, 1 - k, 16 + k)
    for (x, d) in ((0, -1), (17, 1)):                         # dos raíces a los lados
        for i in range(4): px(im, x, b + 3 + i, BARK[2] if i < 3 else BO)
    for x in range(18):                                       # el lodo tapa abajo, con un borde de luz
        for y in range(PILLAR_H - 4, PILLAR_H): px(im, x, y, MUDC[1] if y < PILLAR_H - 2 else MUDC[0])
        px(im, x, PILLAR_H - 4, MUDC[2])
        if x % 4 == 1: px(im, x, PILLAR_H - 5, MUDC[2])
    return im


# ── El nido: el del Valle con musgo colgando de la taza ──────────────────────────────────────────────────────────
def mossy(im, y0, x0=1, x1=22):
    for x in range(x0, x1 + 1, 3):
        px(im, x, y0, MOSS[1])
        if x % 2: px(im, x, y0 + 1, MOSS[2])


def nests():
    out = []
    for i, im in enumerate(M.nests()):
        im = im.copy()
        if i < 2: mossy(im, 19, 2, 21)
        out.append(im)
    return out


def shops():
    out = []
    for im in M.shops():
        im = im.copy()
        mossy(im, 21, 2, 21)
        out.append(im)
    return out


# ── El Chupaciénagas en pequeño (24x26): la balsa abajo, el depósito, la bolsa a la derecha, la boquilla a la izquierda ─
def raft(im, y0=22):
    W_ = SS.WOOD
    rows(im, 1, y0, ['oooooooooooooooooooo',
                     'owmwmwmwmwmwmwmwmwmo',
                     'ommdmmmdmmmdmmmdmmmo',
                     'oooooooooooooooooooo'], {'o': W_[0], 'w': W_[3], 'm': W_[2], 'd': W_[1]})


def tank(im, x0=8, y0=11):
    T_ = SS.TANK
    rows(im, x0, y0, ['.oooooooo.',
                      'ollmmmmmdo',
                      'olmmmmmmdo',
                      'olmrmmmmdo',
                      'olmmmmmmdo',
                      'olmmmmrmdo',
                      'olmmmmmmdo',
                      'olmmmmmmdo',
                      'ooooooooo.',
                      '.oooooooo.',
                      '.o......o.'], {'o': T_[0], 'l': T_[3], 'm': T_[2], 'd': T_[1], 'r': SS.RUST[2]})
    rows(im, x0 + 6, y0 - 4, ['oo', 'go', 'oo', 'oo'], {'o': SS.SOOT[1], 'g': SS.SOOT[2]})     # el tubo de escape


def bag(im, x0=17, y0=8, kind='open'):
    B = SS.BURLAP
    if kind == 'torn':
        rows(im, x0, y0 + 7, ['.ooo.', 'ommmo', 'omdmo', 'om.mo', 'o...o'], {'o': B[0], 'm': B[2], 'd': B[1]})
        return
    rows(im, x0, y0, ['.ooo..',
                      'ommmo.',
                      'olmmmo',
                      'olmtmo',
                      'olmmmo',
                      'olmmdo',
                      'ommddo',
                      'ommddo',
                      '.ommo.',
                      '..oo..'], {'o': B[0], 'l': B[3], 'm': B[2], 'd': B[1], 't': SS.DENIM[1]})


def hose_and_nozzle(im, kind='open'):
    H_, Br = SS.HOSE, SS.BRASS
    if kind == 'beaten':                                      # la boquilla caída en el lodo
        for (x, y) in ((8, 16), (7, 17), (6, 18), (5, 19), (4, 20)): px(im, x, y, H_[2]); px(im, x, y + 1, H_[1])
        rows(im, 0, 19, ['oooo', 'obbo', 'oooo'], {'o': Br[0], 'b': Br[2]})
        return
    # la manguera sube desde el depósito y se curva hacia delante (a la izquierda)
    for (x, y) in ((8, 15), (7, 14), (6, 13), (6, 12), (5, 11), (5, 10), (5, 9), (4, 8)):
        px(im, x, y, H_[2]); px(im, x + 1, y, H_[1])
    # la boquilla: un embudo de latón con la boca a la izquierda
    rows(im, 0, 4, ['oo....',
                    'olo...',
                    'olbo..',
                    'olbbbo',
                    'olbbdo',
                    'obdo..',
                    'odo...',
                    'oo....'], {'o': Br[0], 'l': Br[3], 'b': Br[2], 'd': Br[1]})


def boss_open():
    im = new(24, 26)
    raft(im)
    bag(im)
    tank(im)
    hose_and_nozzle(im)
    return im


def boss_beaten():
    im = new(24, 26)
    raft(im)
    bag(im, kind='torn')
    tank(im)
    hose_and_nozzle(im, 'beaten')
    for (x, y) in ((15, 2), (16, 1), (14, 0)): px(im, x, y, SS.SOOT[2])        # humo negro del escape
    return im


def bosses():
    a = boss_open()
    return [a, boss_beaten(), grey(a)]


def build():
    return background(), pillar(), nests(), bosses(), shops()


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
    os.makedirs(OUT, exist_ok=True)
    for name, im in (('pantano_bg', bg), ('pantano_pillar', pil), ('pantano_nest-Sheet', sheet(nst)),
                     ('pantano_boss-Sheet', sheet(bos)), ('pantano_shop-Sheet', sheet(shp)), ('pantano_sign', M.sign_sheet())):
        path = os.path.join(OUT, name + '.png')
        if os.path.exists(path) and not FORCE: print('  %s ya existe: no se toca (--force)' % os.path.relpath(path, REPO)); continue
        im.save(path); print('  %-46s %dx%d' % (os.path.relpath(path, REPO), im.width, im.height))


if __name__ == '__main__':
    main()
