#!/usr/bin/env python3
"""tools/art/ui/make_achievements.py — LOS ICONOS DE LOS LOGROS (docs/gameplay/achievements.md):
assets/images/ui/achievements/
  <id>.png          16x16, uno por logro de src/achievements/Catalog.lua (a los que aún no están construidos, también)
  hidden.png        el de los secretos sin conseguir
  tab_<seccion>.png las ocho pestañas de la pantalla
  trophy-Sheet.png  20x20 x2: el trofeo del menú principal (normal, elegido)
Con los sprites del propio juego (recortados, NUNCA reescalados) y, donde no hay uno, dibujados aquí. Se ven sobre el
recuadro (84, 104, 164) de la ficha y del aviso. El monstruo no tiene alas en ninguno. Sin PIL. No retocados a mano.
  python3 tools/art/ui/make_achievements.py              los escribe (y la hoja ~/FlappyMonster_pruebas/logros/iconos.png)
  python3 tools/art/ui/make_achievements.py --play DIR   los de Google Play, 512x512 (x32, sin suavizar) en DIR
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, os.path.join(HERE, '..', 'lib'))
import png

IMG = os.path.join(ROOT, 'assets', 'images')
OUT = os.path.join(IMG, 'ui', 'achievements')
BOX = (84, 104, 164, 255)
T = (0, 0, 0, 0)
PAL = {k: v + (255,) for k, v in dict(
    O=(26, 28, 44), H=(255, 246, 200), L=(255, 224, 104), G=(245, 184, 46), D=(184, 112, 24), W=(120, 88, 72), B=(84, 58, 52),
    w=(240, 240, 235), v=(200, 202, 214), g=(150, 150, 165), s=(120, 122, 140), S=(84, 86, 104), k=(50, 52, 70),
    b=(70, 150, 235), c=(170, 225, 255), d=(38, 84, 170), r=(214, 52, 44), q=(140, 24, 34), o=(245, 120, 30), y=(255, 210, 80),
    e=(96, 196, 72), f=(40, 124, 58), p=(170, 96, 220), m=(96, 48, 150), i=(255, 140, 180), t=(70, 210, 200), n=(190, 130, 80)).items()}


# ── lo mínimo para componer ──────────────────────────────────────────────────
def art(txt):
    rows = [r for r in txt.split('\n') if r.strip()]
    w = max(len(r) for r in rows)
    return [[PAL.get(c, T) for c in r.ljust(w, '.')] for r in rows]
_cache = {}
def spr(path, x=0, y=0, w=None, h=None):
    if path not in _cache: _cache[path] = png.read(os.path.join(IMG, path + '.png'))
    im = _cache[path]
    return [r[x:x + w if w else None] for r in im[y:y + h if h else None]]
def full(bg=None, w=16, h=16): return [[PAL[bg] if isinstance(bg, str) else (bg + (255,) if bg else T) for _ in range(w)] for _ in range(h)]
def put(dst, src, x=0, y=0):
    for j, r in enumerate(src):
        for i, p in enumerate(r):
            if p[3] > 100 and 0 <= y + j < len(dst) and 0 <= x + i < len(dst[0]): dst[y + j][x + i] = p[:3] + (255,)
    return dst
def box(im, x, y, w, h, c):
    return put(im, full(c, w, h), x, y)
def trim(im):
    ys = [j for j, r in enumerate(im) if any(p[3] > 100 for p in r)]
    xs = [i for i in range(len(im[0])) if any(r[i][3] > 100 for r in im)]
    return [r[xs[0]:xs[-1] + 1] for r in im[ys[0]:ys[-1] + 1]]
def mid(src, dx=0, dy=0, bg=None):
    s = trim(src)
    return put(full(bg), s, (16 - len(s[0])) // 2 + dx, (16 - len(s)) // 2 + dy)
def flip(im): return [r[::-1] for r in im]
def flop(im): return im[::-1]
def turn(im): return [list(r) for r in zip(*im[::-1])]
def paint(im, f): return [[(f(*p[:3]) + (p[3],)) if p[3] else p for p in r] for r in im]
def tint(im, c, k=0.6): return paint(im, lambda r, g, b: tuple(int(v * (1 - k) + u * k) for v, u in zip((r, g, b), c)))
def swap(im, m):
    m = {PAL[a][:3]: PAL[b][:3] for a, b in m.items()}
    return paint(im, lambda *c: m.get(c, c))
def edge(im, c='O'):
    """un borde de un píxel alrededor (lo claro sobre claro, lo negro sobre oscuro)"""
    out = [list(r) for r in im]
    for y in range(len(im)):
        for x in range(len(im[0])):
            if im[y][x][3] < 100 and any(0 <= y + b < len(im) and 0 <= x + a < len(im[0]) and im[y + b][x + a][3] > 100
                                         for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): out[y][x] = PAL[c]
    return out
def sky(a, b, horizon=10):
    """un fondo de dos colores"""
    return box(full(a), 0, horizon, 16, 16 - horizon, b)

FONT = {'1': '.#.|##.|.#.|.#.|###', '2': '##.|..#|.#.|#..|###', '7': '###|..#|.#.|.#.|.#.', 'x': '...|#.#|.#.|#.#|...', '0': '###|#.#|#.#|#.#|###',
        'S': '.###|#...|.##.|...#|###.', 'A': '.##.|#..#|####|#..#|#..#', '?': '###|..#|.#.|...|.#.', '5': '###|#..|##.|..#|##.'}
def text(im, s, x, y, c='w', k=1, shade='O'):
    for col, o in ((shade, 1), (c, 0)):
        if not col: continue
        cx = x
        for ch in s:
            g = FONT[ch].split('|')
            for j, r in enumerate(g):
                for i, p in enumerate(r):
                    if p == '#': box(im, cx + i * k + o, y + j * k + o, k, k, col)
            cx += (len(g[0]) + 1) * k
    return im

# ── piezas ───────────────────────────────────────────────────────────────────
MON = spr('player/monstrito1')
HEAD = [r[:] for r in MON[:9]]
FLA = lambda i, f=0: spr('items/cage/flappies-Sheet', f * 9, i * 16, 9, 16)
GUM = spr('enemies/gummy/gummy')
HEART, NOHEART = spr('ui/flappy/hud-Sheet', 0, 0, 8, 8), spr('ui/flappy/hud-Sheet', 8, 0, 8, 8)
SKULL, FLAG, CHECK, LOCK = (spr('ui/icons/' + n) for n in ('skull', 'flag', 'check', 'lock'))
PLANT = lambda i: spr('enemies/carnivoreplant/plant-Sheet', i * 26, 0, 26, 24)
CROWN = spr('items/crown/crown-Sheet', 0, 0, 13, 10)
BOMB = spr('enemies/bomb/bombObject-Sheet', 0, 0, 15, 16)
BOOM = spr('enemies/bomb/explosion-Sheet', 48, 0, 48, 48)
SMALLSTAR = art('..O..\n.OLO.\nOLHLO\n.OLO.\n..O..')
LAVA = art('y.yy.yy.y.yy.yy.\nyoyyoyyoyoyyoyyo\noooooroooooroooo\norooooooroooooor')
SPIKES = art('..O....O....O...\n..O....O....O...\n.OwO..OwO..OwO..\n.OwO..OwO..OwO..\nOwwgOOwwgOOwwgO.\nOwwgOOwwgOOwwgO.')
SPARK = art('..w..\n..w..\nwwHww\n..w..\n..w..')
ZED = art('www\n..w\n.w.\nwww')
PAPER = art('''
OOOOOOOOOOO..
OwwwwwwwwwOO.
OwwwwwwwwwOOO
OwwwwwwwwwwwO
OwwwwwwwwwwwO
OwwwwwwwwwwwO
OwwwwwwwwwwwO
OwwwwwwwwwwwO
OwwwwwwwwwwwO
OwwwwwwwwwwwO
OwwwwwwwwwwwO
OwwwwwwwwwwwO
OwwwwwwwwwwwO
OwwwwwwwwwwwO
OOOOOOOOOOOOO''')
def paper(): return put(full(), PAPER, 1, 0)
TROPHY = art('''
....................
....OOOOOOOOOOOO....
....OHLLLLLGGGDO....
.OOOOHLLGGGGGGDOOOO.
.OGGOHLLGGGGGGDOGDO.
.OGOOHLGGGGGGGDOOGO.
.OGOOHLGGGGGGGDOOGO.
.OGGOHLGGGGGGDDOGDO.
..OGGOLGGGGGGDOGDO..
...OOOOLGGGGDOOOO...
......OLGGGDDO......
.......OOGDOO.......
........OGDO........
........OGDO........
.......OGGDDO.......
.....OOOOOOOOOO.....
.....OWWWWWWWWO.....
.....OBBBBBBBBO.....
.....OOOOOOOOOO.....
....................''')
CUP = art('''
................
...OOOOOOOOOO...
...OHLLGGGGDO...
.OOOHLGGGGGDOOO.
.OGOHLGGGGGDOGO.
.OGOHLGGGGGDOGO.
.OOGOLGGGGDOGOO.
..OOOOLGGDOOOO..
.....OLGGDO.....
......OGDO......
......OGDO......
.....OGGDDO.....
....OOOOOOOO....
....OWWWWWWO....
....OOOOOOOO....
................''')
DISC = art('''
...OOOOOO...
..OxxxxxxO..
.OxxxxxxxxO.
OxxxxxxxxxxO
OxxxxxxxxxxO
OxxxxxxxxxxO
OxxxxxxxxxxO
OxxxxxxxxxxO
.OxxxxxxxxO.
..OxxxxxxO..
...OOOOOO...'''.replace('x', 'G'))

def medal(n, a, b):
    """una medalla con n puntos, como la cara de un dado: la dificultad"""
    im = full()
    for i in range(5): box(im, 2 + i, i, 3, 1, a); box(im, 11 - i, i, 3, 1, b)
    put(im, swap(DISC, {'G': a}), 2, 5)
    at = {1: [(4, 4)], 2: [(2, 2), (6, 6)], 3: [(2, 2), (4, 4), (6, 6)], 4: [(2, 2), (6, 2), (2, 6), (6, 6)],
          5: [(2, 2), (6, 2), (4, 4), (2, 6), (6, 6)]}[n]
    for x, y in at: box(im, 3 + x, 6 + y, 2, 2, 'w')
    return im
def rank(i, n, c):
    """un flappy y sus galones: la dificultad de la campaña"""
    im = put(full(), FLA(i), 0, 0)
    for k in range(n): put(im, art('..O..\n.OxO.\nOxOxO\nxO.Ox'.replace('x', c)), 10, 11 - k * 5)
    return im
def picture(w, x, y):
    """un trozo del dibujo de una isla, con marco"""
    return put(box(full('D'), 0, 0, 16, 1, 'L'), spr('story/puzzles/' + w, x, y, 14, 14), 1, 1)
def calendar(n, c):
    im = put(full(), art('.OOOOOOOOOOOOOO.\n' + '.OxxxxxxxxxxxxO.\n'.replace('x', c) * 3 + '.OwwwwwwwwwwwwO.\n' * 10 + '.OOOOOOOOOOOOOO.'), 0, 1)
    box(im, 4, 0, 2, 3, 'O'); box(im, 10, 0, 2, 3, 'O')
    return text(im, n, 5, 5, 'k', 2, None)
def island(a, b, ground, top, *things):
    im = sky(a, b)
    for s, x, y in things: put(im, s, x, y)
    box(im, 0, 13, 16, 3, ground); box(im, 0, 13, 16, 1, top)
    return im
def zone(i, a, b, ground, *things):
    im = sky(a, b, 9)
    for s, x, y in things: put(im, s, x, y)
    box(im, 0, 14, 16, 2, ground)
    return put(im, FLA(i), 4, -1)
def crab(path, x, y, im=None, h=9): return put(im or full(), spr(path, 0, 0, None, h), x, y)
def lines(im, *at):
    for x, y, w in at: box(im, x, y, w, 1, 'w')
    return im

SUN = art('.LL.\nLHHL\nLHHL\n.LL.')
F = 'story/features/'
I = {}
# ── Historia ─────────────────────────────────────────────────────────────────
I['tutorial'] = mid(spr('items/hint/sign-Sheet', 0, 0, 12, 16))
I['isla_pradera'] = island('c', 'c', 'f', 'e', (SUN, 11, 1), (spr(F + 'hill'), -5, 2), (spr(F + 'jungle_tree', 0, 0, 18, 19), 5, 3))
I['isla_costa'] = island('c', 'b', 'y', 'H', (SUN, 1, 1), (art('...fef.\n.feeefe\nfeOefOe\ne..n..f\n...n...\n..nn...\n..n....\n..n....\n..n....\n..nn...'), 6, 3), (spr(F + 'dune'), -9, 9))
I['isla_jungla'] = island((250, 170, 90), (60, 140, 80), 'B', 'f', (SUN, 11, 1), (spr(F + 'ruin'), -1, -1), (spr(F + 'jungle_tree', 0, 0, 18, 19), 6, 3))
I['isla_fortaleza'] = island((86, 74, 120), (60, 50, 90), 'k', 'S', (spr('story/castle-Sheet', 0, 0, 16, 16), 0, -1))
I['isla_nieve'] = island('b', 'b', 'c', 'w', (spr(F + 'peak'), -3, -1))
I['isla_costa_helada'] = island('c', 'd', 'd', 'b', (art('....OO......\n...OwwO..O..\n..OwwwcOOwO.\n..OwwccOwwcO\n.OwwwcccwccO\nOwwwcccccccO\nOwcccccccbcO\nOccccccbbbbO'), 2, 4))
I['isla_cuevas'] = island((44, 36, 78), (44, 36, 78), 'S', 's', (spr(F + 'cave_mouth'), 0, -1), (art('i\ni'), 2, 12), (art('t.t\n.t.'), 6, 11))
I['isla_estelar'] = island((38, 30, 92), (70, 50, 140), 'p', 't', (spr('world/sky/moon', 2, 2, 16, 16), 4, 0), (art('w'), 1, 2), (art('w'), 3, 6), (art('w'), 14, 9), (art('w'), 1, 10))
I['isla_final'] = put(sky((70, 24, 40), (120, 36, 40)), art('.....ooy.oo.....\n......yoo.......\n.....OyyyO......\n....OqoyooO.....\n....OqqoyqO.....\n...OqqqoyqqO....\n...OqqqyoqqO....\n..OqBqqoqqqqO...\n..OqqqqoyBqqO...\n.OqqBqqyoqqqqO..\n.OqqqqqoyqqBqO..\nOqqqBqqooqqqqqO.\nOqqqqqoyyoqqqqqO\nyoyyooyyoyyooyyo\noooooroooooroooo\noroooooorooooroo'), 0, 0)
for n, (d, a, b) in enumerate((('easy', 'e', 'f'), ('normal', 'b', 'd'), ('hard', 'o', 'D'), ('extreme', 'r', 'q'), ('xtra', 'p', 'm')), 1):
    I['fin_' + d] = medal(n, a, b)
I['diez_s'] = text(paper(), 'S', 3, 3, 'r', 2, None)
I['isla_nota'] = put(text(paper(), 'A', 3, 3, 'f', 2, None), SMALLSTAR, 10, 10)
I['sin_rasguno'] = put(mid(spr('bosses/common/shield', 0, 0, 11, 13)), CHECK, 4, 4)
I['todas_estrellas'] = art('''
.......OO.......
......OLLO......
......OLLO......
.....OHLLGO.....
OOOOOOHLLGOOOOOO
OLHHHHHLLLGGGGDO
.OLHHLOLLOLGGDO.
..OLLLOLLOLGDO..
...OLLLLLLGDO...
...OLLLLLLGGO...
..OHLLLLLGGGDO..
..OHLLGOOGGGDO..
.OHLGOO..OOGGDO.
.OLGO......OGDO.
.OOO........OOO.
................''')
I['por_los_pelos'] = put(put(put(full(), HEART, 4, 0), NOHEART, 0, 8), NOHEART, 8, 8)
I['a_ciegas'] = put(put(full('O'), art('wwww...wwww\nwOOw...wOOw\nwOOw...wOOw\nwwww...wwww'), 3, 3), spr('ui/flashlight-Sheet', 9, 0, 9, 8), 4, 8)
I['sin_rival'] = text(put(full(), spr('ui/icons/crown'), 2, -2), 'x2', 1, 5, 'w', 2)
# ── Jefes ────────────────────────────────────────────────────────────────────
I['jefe_megagummy'] = put(put(full(), spr('bosses/megagummy/body-Sheet', 0, 0, 16, 16), 0, 1), CROWN, 1, -4)
I['jefe_giantpuffer'] = mid(spr('enemies/pufferfish/puffer_fish-Sheet', 32, 0, 16, 16))
I['jefe_giantbeetle'] = put(full(), flop(spr('bosses/giantbeetle/body-Sheet', 0, 0, 22, 20)), -1, -2)
I['jefe_miniboss1'] = put(put(full(), spr('bosses/miniboss1/ship', 5, 0, 16, 16)), spr('story/film/evil-Sheet', 0, 0, 13, 9), 2, 3)
I['jefe_snowboss'] = put(full(), spr('bosses/snowboss/roll_angry-Sheet', 0, 0, 16, 16))
I['jefe_megacrabby_ice'] = put(put(full(), spr('bosses/megacrabby_ice/crab1'), -1, 3), art('..c..\n.cwc.\ncwbwc\n.cbc.\n..b..'), 5, 11)
I['jefe_gianthopper'] = put(full(), spr('enemies/hopper/cueva-Sheet', 0, 0, 16, 21), 0, -2)
I['jefe_orrery'] = put(full(), spr('bosses/orrery/core_open', 4, 9, 16, 16))
I['jefe_mirror'] = put(put(full(), art('''
.....OOOOOO.....
....OLLLLGDO....
...OLccccccDO...
..OLccccccccDO..
..OLcwcccccbDO..
..OLwcccccbbDO..
..OLcccccbbbDO..
..OLccccbbbbDO..
..OLccccbbbbDO..
..OLcccbbbbbDO..
..OLcccbbbbbDO..
...OLcbbbbbDO...
....OGGGGDDO....
.....OOOOOO.....
....OGGDDDDO....
....OOOOOOOO....''')), flop(flop(tint(MON[:10], (60, 40, 110), 0.35))), 4, 3)
I['jefe_megacrabby'] = put(put(full(), spr('bosses/megacrabby/crab1'), 0, 7), spr('bosses/megacrabby/wear_crown'), 3, 2)
I['jefe_carnqueen'] = put(full(), spr('bosses/carnqueen/flower_open', 1, 0, 17, 17), 0, 0)
I['jefe_tifon'] = art('''
.....OOOOO......
...OOgggggOOO...
..OgggggggggsOO.
.OggggggggggssgO
OgggssggggssgggO
OggHOOgggOOHgssO
OsggHHgggHHgsssO
.OssggggggggssO.
..OOSssssssSOO..
....OSssssSO....
.....OvsssO.....
.....OSsssSO....
......OvssO.....
.......OSsO.....
.....OOssO......
......OOO.......''')
I['jefe_megagloomy'] = put(put(full((24, 24, 48)), spr('bosses/megagloomy/body-Sheet', 11, 0, 16, 21), 0, 0), spr('bosses/megagloomy/wear_amulet'), 3, 8)
stinger = lambda n, i: trim(spr('bosses/giantscorpion/stinger%d-Sheet' % n, i * 21, 0, 21, 21))
I['jefe_giantscorpion'] = put(put(put(full(), stinger(1, 3), 0, 1), stinger(2, 3), 5, 4), stinger(3, 3), 10, 1)
I['jefe_groovecrab'] = put(put(full(), spr('bosses/groovecrab/discoball-Sheet', 0, 0, 12, 12), 2, -3), spr('bosses/groovecrab/body-Sheet', 0, 0, 18, 10), -1, 7)
I['jefe_crabmashup'] = crab('bosses/groovecrab/body-Sheet', -1, 9, crab('bosses/megacrabby_ice/crab1', -1, 4, put(crab('bosses/megacrabby/crab1', 0, 1, None, 6), spr('bosses/megacrabby/wear_crown'), 3, -3), 7), 7)
I['jefe_mirror_hero'] = put(full((70, 20, 60)), spr('story/film/evil-Sheet', 0, 0, 13, 16), 2, 0)
I['jefe_netcopter'] = art('''
....OOOOOOOO....
..OOorrrrrrOOO..
.OorrrrrrrrrrqO.
.OorrbbrrrrrrqO.
.OrrrbbrrryrqqO.
.OrrrrrrrrrrqqO.
..OrrrrrrrqqqO..
...OOqqqqqqOO...
....yOOOOOOy....
....y......y....
.....y....y.....
.....OOOOOO.....
....OnnnnnnO....
....OWWWWWWO....
....OWWBBWWO....
.....OOOOOO.....''')
I['jefe_swampsucker'] = put(full(), spr('bosses/swampsucker/nozzle-Sheet', 0, 0, 18, 14), 0, 1)
I['jefe_sandblaster'] = art('''
.....yyyyyy.....
...yyyHHyyyyy...
..OOOOOOOOOOOO..
..OrrrrrrrrrqO..
...OrrrrrrrqO...
....OrrrrrqO....
..OOOOOOOOOOOO..
..OrrrrrrrrrqO..
.OrrOOOOOrrrqOO.
.OrOvgSvgOrrqOyy
.OrOgSrSgOrrqOyy
.OrOSrrrSOrrqOyy
.OrOgSrSgOrrqOOy
.OrOvgSvgOrrqO..
.OqqOOOOOqqqqO..
.OOOOOOOOOOOOO..''')
I['jefe_pinechopper'] = put(put(full(), art('.OOOOOOOOOOOOOO.\nOnnnnnnnnnOyyyyO\nOWWWnnWWWWOynnyO\nOWWWWWWWWWOyyyyO\n.OOOOOOOOOOOOOO.'), 0, 11), spr('bosses/armatoste/saw-Sheet', 0, 0, 17, 13), 0, 0)
I['jefe_icebreaker'] = art('''
..........OO....
..........rr....
...S......ww....
...S.OOOO.rr....
...SOyyyyOrr....
..SSOyOyOyOr....
.S.SOyyyyyyO....
SOOOOOOOOOOOOOO.
OwwkkkkkkkkkkkkO
.OwwkkykkykkykkO
..OwwkkkkkkkkkO.
..OrrrrrrrrrrrO.
...OqqqqqqqqqO..
cc..OOOOOOOOO.cc
bccbbccbbccbbccb
bbbbbbbbbbbbbbbb''')
I['jefe_armatoste'] = art('''
..n...DDDD...n..
...nnnnOOnnnn...
.......OO..OOOO.
.......OO..OyyO.
.OOOOOOOOOOOyyOO
OgOrrrrrrrrrrrrO
OgOreeerrvvvrrrO
.OOreeerrvvvrrqO
.OvvveerrrrrrrqO
.OvvvrrnnnnrrqO.
.OvvvrrWWWWrqO..
..OOOrrrrrrqqO..
....OOqqqqqOO...
......OOOOO.....
.....OsO.OsO....
.....OOO.OOO....''')
I['jefe_intocable'] = put(mid(paint(spr('bosses/common/shield', 0, 0, 11, 13), lambda a, b, c: (a, b, c) if a + b + c < 150 else (min(255, a + 70), min(255, a + 20), 60)), 0, 2), spr('ui/icons/crown'), 2, 0)
I['jefe_furia'] = put(put(full(), art('''
......o...o.....
..o..oo..oo..o..
..oo.oyo.oyo.oo.
.oyooyyooyyooyo.
.oyyoyyyoyyyoyo.
ooyyyyyyyyyyyyoo
oyyyyyyyyyyyyyyo
oyyyyyyyyyyyyyyo
royyyyyyyyyyyyor
rooyyyyyyyyyyoor
.rooyyyyyyyyoor.
.rrooyyyyyyoorr.
..rroooooooorr..
...rrrrrrrrrr...
................
................''')), SKULL, 3, 5)
arrow = lambda c, n: tuple([a := art('...x...\n..xxx..\n.xxxxx.\nxxxxxxx\n..xxx..\n..xxx..\n..xxx..'.replace('x', c))] + [a := turn(a) for _ in range(n)])[-1]
I['duelo_ritmo'] = put(put(put(put(full('k'), arrow('i', 3), 1, 1), arrow('c', 0), 8, 1), arrow('e', 2), 1, 8), arrow('y', 1), 8, 8)
# ── Secretos ─────────────────────────────────────────────────────────────────
I['salida_1'] = put(put(art('''
................
OOOOO.OOOOO.OOOO
OHHHnOHHHHnOHHnO
OHHHHnHHHHHnHHHO
OHeeHnHHHHHnHHHO
OHeeHHnHHHHnHHHO
OHHHHHnHHHHHnHHO
OHHHHHHHHHHHHHHO
OHHHHHHHHHHHHHHO
OHHHHHHHHHHHHHHO
OHHHHHHHHHHHbbHO
OHHHHHHHHHHbbbHO
OHHnOHHHHnOHHHnO
OOOOOOOOOOOOOOOO
................
................'''), art('n.n.n.'), 3, 9), art('r...r\n.r.r.\n..r..\n.r.r.\nr...r'), 8, 5)
KEY = spr('items/key/key')
I['salida_todas'] = put(put(put(full(), art('..OOOOO.\n.OgggggO\nOgOOOOgO\nOgO..OgO\nOgOOOOgO\n.OggggO.\n..OOOO..'), 4, 0), edge(put(full(None, 14, 14), swap(tint(KEY, (200, 205, 225), 0.8), {}), 1, 1)), -1, 3), edge(put(full(None, 14, 14), KEY, 1, 1)), 4, 3)
for w, x, y in (('pradera', 41, 12), ('costa', 43, 15), ('jungla', 40, 18), ('fortaleza', 41, 8), ('nieve', 33, 20), ('costa_helada', 24, 21), ('cuevas', 34, 26), ('estelar', 43, 8)):
    I['puzle_' + w] = picture(w, x, y)
I['puzle_a_la_primera'] = put(put(full(), spr('mechanisms/crusher/crusher-Sheet', 0, 0, 16, 16)), edge(swap(put(full(None, 11, 10), CHECK, 1, 1), {'w': 'w'}), 'O'), 5, 6)
I['coleccion'] = art('''
.......OO.......
.....OOwwOO.....
...OOwwLLwwOO...
.OOwwwLGGLwwwOO.
OwwwwwwwwwwwwwwO
OOOOOOOOOOOOOOOO
.OvvO.OvvO.OvvO.
.OwgO.OwgO.OwgO.
.OwgOkOwgOkOwgO.
.OwgOkOwgOkOwgO.
.OwgOkOwgOkOwgO.
.OwgOkOwgOkOwgO.
.OvvOkOvvOkOvvO.
OOOOOOOOOOOOOOOO
OwwwwwwwwwwwwwwO
OOOOOOOOOOOOOOOO''')
# ── Flappy ───────────────────────────────────────────────────────────────────
I['vuelo_easy'], I['vuelo_normal'], I['vuelo_hard'] = rank(1, 1, 'L'), rank(4, 2, 'L'), rank(5, 3, 'L')
pillar = lambda c, d: art(('OxxyO\n' * 16).replace('x', c).replace('y', d))
I['zona_valle'] = zone(1, 'c', 'e', 'f', (pillar('e', 'f'), -2, 5), (pillar('e', 'f'), 13, 3))
I['zona_pantano'] = zone(3, (150, 160, 110), (90, 104, 60), 'B', (art('..e\n.ee\n..e\nee.\n.e.\n.e.\n.e.'), 0, 7), (art('e..\nee.\ne..\n.ee\n.e.\n.e.\n.e.'), 13, 7))
I['zona_desierto'] = zone(2, (250, 190, 110), (232, 150, 70), 'n', (SUN, 0, 0), (art('.e.\n.ee\nee.\n.e.\n.e.\n.e.'), 13, 8))
fir = art('..O..\n.OwO.\n.OfO.\nOwffO\nOfffO\nOOWOO')
I['zona_taiga'] = zone(5, 'c', (150, 190, 200), 'w', (fir, -1, 8), (fir, 12, 8))
I['zona_tundra'] = zone(0, (120, 170, 230), (210, 232, 250), 'b', (art('.w\nwc\nwc\ncc\ncb'), 0, 9), (art('.w.\nwcc\nwcb\nccb\ncbb'), 13, 9))
I['zona_oceano'] = zone(6, (90, 190, 240), (30, 90, 180), 'd', (art('ww..\n..ww'), 0, 10), (art('ww..\n..ww'), 12, 11))
I['primera_jaula'] = put(put(full(), art('''
.....OOOOO......
...OOgggggOO....
..OggO.O.OggO...
.OgO.O.O.O.OgO..
.OgO.O.O.O.OgO..
.OgO.......OgO..
.OgO.......OgO..
.OgO.......OgO.O
.OgO.......OgOOg
.OgO.......OgOgg
.OgO.......OgOgg
.OgO.......OgOgg
.OgO.......OgOgg
OOOOOOOOOOOOOOOg
OgggggggggggggOO
OOOOOOOOOOOOOOO.''')), FLA(4)[:13], 3, 2)
I['vuelo_limpio'] = put(put(put(full(), FLA(1), 3, 0), SPARK, 11, 0), art('.w.\nwHw\n.w.'), 0, 10)
MOTE = trim(spr('items/mote'))
I['todas_motas'] = put(put(put(full(), MOTE, 4, 0), MOTE, 0, 8), MOTE, 8, 8)
I['zona_nota'] = text(put(full(), art('OOOOOOOOOOOOOOOO\nObbbbbbbbbbObccO\nOdbbbbbbbbbbbccO\n.OdbbbbbbbbObcO.\n.OdbbbbbbbbbbcO.\n.OdbbbbbbbbObcO.\n.OdbbbbbbbbbbcO.\nOdbbbbbbbbbObccO\nOddddddddddddbbO\nOOOOOOOOOOOOOOOO'), 0, 3), 'A', 4, 5, 'L')
I['carga_plena'] = put(full(), trim(spr('items/flapcharge')), 4, 0)
for k in range(5): put(I['carga_plena'], art('.OO\nOcO\nOcO\nObO\nObO\nOO.' if k == 0 else 'OOO\nOcO\nOcO\nObO\nObO\nOOO'), k * 3, 10)
PU = lambda i: spr('ui/powerups/icons-Sheet', i * 12, 0, 12, 12)
I['raqueta'] = put(put(full(), PU(15), -1, 3), art('.OOO.\nOyyrO\nOyrrO\nOrrqO\n.OOO.'), 10, 0)
I['catalogo'] = put(put(full(), art('OOOOOOOOOOOOOOO.\n' + 'OqrrrrrrrrrrrrO.\n' * 13 + 'OwwwwwwwwwwwwwO.\nOOOOOOOOOOOOOOO.')), PU(2), 2, 1)
I['segundo_cliente'] = put(mid(spr('flappy/shop/sack'), -1, 0), art('.OOO.\nOLHGO\nOLGDO\nOGDDO\n.OOO.'), 11, 11)
I['solo_aqui'] = put(art('''
......OOOOOOOOO.
.....OrrrrrrrrrO
....OrrrrrrOOrrO
...OrrrrrrrOOrrO
..OrrrrrrrrrrrrO
.OrrrrrrrrrrrrrO
OrrrrrrrrrrrrrrO
OrrrrrrrrrrrrrrO
OrrrrrrrrrrrrrqO
.OrrrrrrrrrrrqO.
..OrrrrrrrrrqO..
...OrrrrrrrqO...
....OrrrrrqO....
.....OqqqqO.....
......OOOO......
................'''), art('..L..\n..L..\nLLHLL\n.LLL.\n.L.L.'), 5, 5)
I['historia_mercader'] = put(full(), trim(spr('flappy/shop/merchant-Sheet', 0, 0, 30, 30)), -3, 0)
# ── En línea ─────────────────────────────────────────────────────────────────
I['online_1'] = art('''
.....OOOOOO.....
...OObbeeebOO...
..ObbeeeeebbbO..
.ObcbeeeebbbebO.
.ObbbbeebbbeeeO.
ObbbbbebbbbeeedO
ObbbbbbeebbbeedO
ObbbbbeeeebbbbdO
ObbbbbeeeeebbbdO
ObbbbbbeeeebbddO
ObbbbbbeeebbbddO
.ObbbbbeebbbddO.
.OdbbbbebbbdddO.
..OddbbbbdddeO..
...OOddddddOO...
.....OOOOOO.....''')
CROSS = art('''
......rrrr......
....rr.rr.rr....
...r...rr...r...
..r....rr....r..
.r............r.
.r............r.
r..............r
rrrr........rrrr
rrrr........rrrr
r..............r
.r............r.
.r............r.
..r....rr....r..
...r...rr...r...
....rr.rr.rr....
......rrrr......''')
I['gana_hunt'] = put(crab('enemies/crabby_river/crab1', -1, 4), CROSS)
I['gana_race'] = put(full(), art('OO..............\nOwOOOOOOOOOOOOOO\n' + 'OgOwwwOOOwwwOOOO\nOgOwwwOOOwwwOOOO\nOgOOOOwwwOOOwwwO\nOgOOOOwwwOOOwwwO\n' * 2 + 'OgOOOOOOOOOOOOOO\n' + 'OgO.............\n' * 5))
I['gana_koth'] = put(put(full(), spr(F + 'hill'), -2, 8), CROWN, 1, 0)
I['gana_flight'] = put(put(put(full(), pillar('e', 'f')[:5] + art('OOOOO'), 1, 0), art('OOOOO') + pillar('e', 'f')[:5], 1, 10), put(put(full(None, 9, 16), FLA(1)), full(None, 1, 1)), 7, 0)
I['gana_last'] = art('''
.....OOOOOO.....
...OOyyyyyyOO...
..OyyHHyyyyyGO..
..OyHHyyyyyyGO..
..OyHyyyyyyyGO..
..OyyyyyyyyyGO..
..OyyyOyyOyGGO..
...OyyyOOyyGO...
....OyyOOyGO....
....OyyOOyGO....
.....OOOOOO.....
.....OvvggO.....
.....OggssO.....
.....OvvggO.....
......OssO......
.......OO.......''')
I['gana_crown'] = put(put(full(), MON, 3, 6), CROWN, 1, 0)
I['todos_modos'] = full('O')
for k, c in enumerate('robeyp'): box(I['todos_modos'], 1 + (k % 3) * 5, 1 + (k // 3) * 7, 4, 7, c)
put(I['todos_modos'], edge(put(full(None, 13, 12), swap(CUP, {})[1:13], -2, 0)), 2, 2)
I['coop_jefe'] = put(put(put(full(), MON, -1, 0), tint(flip(MON), (40, 70, 190), 0.25), 8, 0), SKULL, 4, 7)
I['diario_1'], I['diario_7'] = calendar('1', 'r'), calendar('7', 'b')
I['roba_corona'] = put(put(full(), CROWN, 3, 0), art('''
....OOO.OOO.....
...OwwwOwwwO....
...OwwwOwwwOOO..
.OOOwwwOwwwOwwO.
OwwOwwwwwwwwwwO.
OwwwwwwwwwwwwO..
.OwwwwwwwwwwwO..
..OwwwwwwwwwO...'''), 1, 8)
I['empujon'] = put(put(full(), spr('player/actions/push1'), -1, 0), art('r..y..r\n.r.y.r.\n..yHy..\nyyHHHyy\n..yHy..\n.r.y.r.\nr..y..r'), 9, 4)
# ── Combate ──────────────────────────────────────────────────────────────────
I['pisotones_100'] = put(put(full(), MON, 3, -5), spr('enemies/gummy/dead'), 0, 0)
I['vencidos_1000'] = put(put(put(full(), SKULL, 4, 0), SKULL, 0, 7), SKULL, 7, 7)
I['bomba'] = put(put(full(), BOMB, 0, 0), art('y.r.y\n.yHy.\nrHwHr\n.yHy.'), 7, 0)
I['bomba_doble'] = text(put(full(), BOOM, -16, -16), 'x2', 1, 3, 'w', 2)
I['caja_trueno'] = put(put(full(), spr('mechanisms/thunder/crate-Sheet', 0, 0, 12, 12), 0, 4), art('...OOO\n..OyyO\n.OyyO.\nOyyyyO\n.OOyyO\n..OyO.\n..OO..'), 10, 0)
I['planta_come'] = put(put(full(), PLANT(4), -5, -8), GUM[:9], 0, -3)
I['planta_bomba'] = put(put(full(), PLANT(4), -5, -8), art('....y\n..OO.\n.OSkO\nOSkkkO\nOkkkkO\n.OkkO.\n..OO..'), 5, 0)
I['planta_escape'] = put(put(full(), PLANT(0), -5, -8), MON, 4, -3)
I['rodillo_strike'] = put(put(full(), spr('enemies/rollbug/pradera-Sheet', 32, 0, 16, 14), -4, 3), art('.OOO.\nOwwwO\nOwwwO\nOrrrO\n.OwO.\nOwwwO\nOwwwO\nOwwwO\nOwwwO\nOwwwO\n.OwO.\n.OOO.'), 11, 2)
I['escarabajo_lanzado'] = lines(put(full(), spr('enemies/beetle/beetle-Sheet', 0, 0, 22, 20), -4, -3), (0, 2, 3), (0, 14, 5), (8, 15, 4))
I['bola_nieve'] = lines(put(crab('enemies/crabby_lava/crab1', 2, 7), art('...w.w.\n.OOOO.w\nOwwwwOw\nOwwwwvO\nOwwwvvO\n.OvvvO.\n..OOO..'), 5, 0), (0, 1, 3), (1, 4, 3))
I['racha'] = put(put(full(), MON, 3, -3), LAVA, 0, 12)
I['a_la_lava'] = put(put(full(), GUM, 0, 0), art('.i..i\n') if False else LAVA, 0, 12)
put(I['a_la_lava'], art('w.w\n.w.\nw.w'), 0, 1); put(I['a_la_lava'], art('o\nO'), 14, 9); box(I['a_la_lava'], 0, 10, 16, 2, 'o')
I['a_los_pinchos'] = put(put(full(), crab('enemies/crabby_river/crab1', -1, 1)), SPIKES, 0, 10)
BRICK = art('OOOOOO\nOnnnWO\nOnWWWO\nOWWWBO\nOOOOOO')
I['sin_suelo'] = put(put(put(put(full(), BRICK, -2, 0), BRICK, 12, 0), GUM, 0, 3), art('n....W\n......\n..W...'), 5, 0)
I['ladron'] = put(put(full(), spr('items/checkpoint_on')[:9], 5, 0), spr('enemies/flagthief/crab1'), 0, 7)
I['traca'] = art('''
.......y........
..r....y....b...
...r...y...b....
....r.....b.....
.........b......
.y...OHHO...y...
..yy.HwwH.yy....
.....HwwH.......
..yy.OHHO.yy....
.y..........y...
....e.....p.....
...e...y...p....
..e....y....p...
.......y........
......OnO.......
......OnO.......''')
def blob(c, d):
    return art('.OOOOO.\nOxxxxxO\nOxOxOxO\nOxOxOxO\nOxxxxxO\nOxxxxzO\nOzzzzzO\n.OOOOO.'.replace('x', c).replace('z', d))
I['todos_gummies'] = put(put(put(put(full(), blob('w', 'g'), 0, 0), blob('e', 'f'), 8, 0), blob('c', 'b'), 0, 8), blob('i', 'p'), 8, 8)
I['todos_crabbies'] = put(put(full(), art('.OOOOOOOOOOOOOO.\nOwwwwwwwwwwwwwwO\n.OvvvvvvvvvvvvO.\n..OOOOOOOOOOOO..'), 0, 12), spr('enemies/crabby_ice/crab1'), -1, 1)
# ── Bromas ───────────────────────────────────────────────────────────────────
I['causas'] = art('''
.....OOOOOO.....
......OwcO......
......OwcO......
......OwcO......
......OwcO......
.....OwccO......
.....OweeeO.....
....OwceeeeO....
....OeeeHeeeO...
...OweeeeeeeO...
...OeeHeeeeefO..
..OeeeeeeHeefO..
..OeeeeeeeeefO..
..OffffffffffO..
...OOOOOOOOOO...
................''')
I['muertes_100'] = put(put(full(), art('''
...OOOOOOOO.....
..OvvvvvvvgO....
.OvvvvvvvvggO...
.OvvvvvvvvggO...
.OvvvvvvvvggO...
.OvvvvvvvvggO...
.OvvvvvvvvggO...
.OvvvvvvvvggO...
.OvvvvvvvvggO...
.OvvvvvvvvggO...
.OvvvvvvvvggO...
.OvvvvvvvvggO...
eOvvvvvvvvggOe.e
eeeeeeeeeeeeeeee
ffffffffffffffff'''), 1, 1), SKULL, 3, 4)
I['techo'] = put(full(), MON, 4, 4)
put(I['techo'], art('sssssssOsssssssO\nsssssssOsssssssO\nsssOsssssssOssss\nOOOOOOOOOOOOOOOO'), 0, 0)
put(I['techo'], art('y\n.y'), 1, 5); put(I['techo'], art('.y\ny.'), 13, 5)
I['pinguino'] = put(put(full(), spr('enemies/penguin/penguin-Sheet', 24 * 9 + 2, 6, 20, 14), -1, 5), MON[:9], 3, 0)
I['aire'] = put(art('''
.....OOOOOO.....
...OObbbbbbOO...
..ObbbbbbbbbbO..
.ObbccbbbbbbbbO.
.ObccbbbbbbbbbO.
ObbcbbbbbbbbbbbO
ObbbbbbbbbbbbbbO
ObbbbbbbbbbbbbbO
ObbbbbbbbbbbbbbO
ObbbbbbbbbbbbbbO
ObbbbbbbbbbbcbbO
.ObbbbbbbbbccbO.
.ObbbbbbbbccbbO.
..ObbbbbbbbbbO..
...OObbbbbbOO...
.....OOOOOO.....'''), HEAD, 4, 4)
I['sombrero'] = put(put(full(), MON, 3, 6), trim(spr('enemies/gummy/casco')), 2, 0)
I['terco'] = put(full(), art('.....r..............\n'), 0, 0)
I['terco'] = put(full('n'), art('OOOOOOOOOOOOOOOO\n' + 'OWWWWWWWWWWWWWWO\n' * 14 + 'OOOOOOOOOOOOOOOO'))
for k in range(2):
    for j in range(4): box(I['terco'], 2 + j * 2, 2 + k * 6, 1, 5, 'w')
    for j in range(4): box(I['terco'], 1 + j * 2 + 1, 5 + k * 6 - j, 2, 1, 'y')
box(I['terco'], 12, 4, 2, 8, 'r')
I['perdon_gummy'] = put(put(full(), tint(spr('mechanisms/trailgummy/trailgummy-Sheet', 16, 0, 16, 16), (200, 225, 255), 0.5), 0, 2), art('..yyyyyy..\n.y......y.\n..yyyyyy..'), 3, 0)
I['creditos'] = put(full(), art('''
..OOOOOOOOOOOO..
.OvOwwwwwwwwOvO.
.OvOwwwwwwwwOvO.
..OOwwkkkkwwOO..
...OwwwwwwwwO...
...OwkkkkkkwO...
...OwwwwwwwwO...
...OwwkkkkwwO...
...OwwwwwwwwO...
...OwkkkkkkwO...
...OwwwwwwwwO...
..OOwwkkkkwwOO..
.OvOwwwwwwwwOvO.
.OvOwwwwwwwwOvO.
..OOOOOOOOOOOO..
................'''))
I['claudio'] = mid(spr('enemies/claudio/claudio1'))
I['checkpoint'] = put(put(full(), spr('items/checkpoint_on'), -1, 0), SKULL, 7, 7)
I['tan_cerca'] = put(put(put(full(), art('w\n' * 15), 7, 0), FLAG, 7, 0), art('.OwwwO.\nOwwwwwO\nOwOwOwO\nOwwwwwO\n.OwOwO.'), 0, 10)
put(I['tan_cerca'], art('OOOOOOOOOOOOOOOO'), 0, 15)
I['drama'] = art('''
.OOOOOOOOOOOOOO.
.OwwwwwwwwwwwvO.
.OwkkwwwwwwkkvO.
.OkwwwwwwwwwwkO.
.OwkkkwwwwkkkvO.
.OwkkkwwwwkkkvO.
.OwwbwwwwwwbwvO.
.OwwbwwwwwwbwvO.
.OwwwwkkkkwwwvO.
.OwwwkkkkkkwwvO.
..OwwkkkkkkwvO..
..OwwkwwwwkwvO..
...OwwwwwwwvO...
....OwwwwvvO....
.....OOOOOO.....
................''')
I['fuego_amigo'] = put(put(full(), BOMB, 0, 0), HEART, 8, 8)
I['boing'] = put(put(full(), spr('mechanisms/trampoline/extended', 0, 1, 16, 15), 0, 5), art('..w..\n.www.\nw.w.w\n..w..\n..w..'), 1, 0)
put(I['boing'], art('..w..\n.www.\nw.w.w\n..w..\n..w..'), 10, 0)
I['quieto'] = put(put(put(full(), spr('player/actions/idle_blink'), 1, 0), ZED, 12, 5), art('wwww\n..w.\n.w..\nwwww'), 11, 0)
I['director_tecnico'] = art('''
................
..........OOOO..
.........OggggO.
....y....Og..gO.
..y..y...OggggO.
...y..OOOOOOOO..
.....OrrrrrrrrO.
OOOOOOriirrrrrO.
OrrrrrrirOOrrrO.
OrriirrrOkkOrrO.
OOOOOOrrOkkOrrO.
.....OrrrOOrrqO.
.....OqrrrrrqqO.
......OqqqqqqO..
.......OOOOOO...
................''')
I['tostadora'] = art('''
...nnnn..nnnn...
..nHHHHnnHHHHn..
..nHHHHnnHHHHn..
.OOOOOOOOOOOOOO.
.OvvOOOOOOOOvvO.
OvwwwwwwwwwwwwgO
OvwOOwwwwwwOOwgO
OvwOOwwwwwwOOwgO
OvwwwwwwwwwwwwgO
OvwwOwwwwwwOwwgO
OvwwwOOOOOOwwwgO
OvwwwwwwwwwwwwgO
OggggggggggggggO
.OOOOOOOOOOOOOO.
..OkO......OkO..
..OOO......OOO..''')
I['madrugada'] = put(put(full((26, 26, 70)), spr('world/sky/moon', 1, 1, 18, 18), 1, 0), full(None, 1, 1))
put(I['madrugada'], ZED, 11, 1); put(I['madrugada'], art('w'), 2, 3); put(I['madrugada'], art('w'), 13, 12); put(I['madrugada'], art('y'), 9, 7)
GREY = {'H': 'w', 'L': 'v', 'G': 'g', 'D': 's', 'W': 'S', 'B': 'k'}
I['no_cuenta'] = put(swap(CUP, GREY), art('OO.....OO\nOrO...OrO\n.OrO.OrO.\n..OrOrO..\n...OrO...\n..OrOrO..\n.OrO.OrO.\nOrO...OrO\nOO.....OO'), 7, 7)
I['platino'] = put(put(swap(CUP, {'H': 'w', 'L': 'w', 'G': 'c', 'D': 'b', 'W': 'p', 'B': 'm'}), SPARK, 0, 9), art('.w.\nwHw\n.w.'), 13, 0)
# ── Lo demás de la pantalla ──────────────────────────────────────────────────
I['hidden'] = art('''
................
.....OOOOOO.....
....OwwwwwwO....
...OwwOOOOwwO...
...OwwO..OwwO...
...OOO...OwwO...
........OwwO....
.......OwwO.....
......OwwO......
......OwwO......
......OOOO......
................
......OOOO......
......OwwO......
......OOOO......
................''')
I['tab_all'] = CUP
I['tab_story'] = mid(spr('items/checkpoint_on'))
I['tab_bosses'] = mid(CROWN)
I['tab_secrets'] = mid(KEY)
I['tab_flappy'] = mid(FLA(4))
I['tab_online'] = mid(spr('player/icon'))
I['tab_combat'] = mid(BOMB)
I['tab_jokes'] = put(full(), GUM)


def big(im, k): return [[p for p in r for _ in range(k)] for r in im for _ in range(k)]
def main():
    if '--play' in sys.argv:
        d = sys.argv[sys.argv.index('--play') + 1]
        os.makedirs(d, exist_ok=True)
        for n, im in I.items():
            if not n.startswith('tab_'): png.write(os.path.join(d, n + '.png'), big(put(full(BOX[:3]), im), 32))
        return
    os.makedirs(OUT, exist_ok=True)
    for n, im in I.items():
        assert len(im) == 16 and all(len(r) == 16 for r in im), (n, len(im), {len(r) for r in im})
        png.write(os.path.join(OUT, n + '.png'), im)
    lit = swap(TROPHY, {'H': 'w', 'L': 'H', 'G': 'L', 'D': 'G', 'W': 'n', 'B': 'W', 'O': 'O'})
    png.write(os.path.join(OUT, 'trophy-Sheet.png'), [a + b for a, b in zip(TROPHY, lit)])
    print(len(I), 'iconos')
    prev = os.path.expanduser('~/FlappyMonster_pruebas/logros')
    if os.path.isdir(prev):
        cols, k = 16, 4
        names = list(I)
        sheet = full((30, 34, 56), cols * 76 + 12, -(-len(names) // cols) * 76 + 12)
        for i, n in enumerate(names):
            x, y = 12 + i % cols * 76, 12 + i // cols * 76
            box(sheet, x - 4, y - 4, 72, 72, BOX[:3]); put(sheet, big(I[n], k), x, y)
        png.write(os.path.join(prev, 'iconos.png'), sheet)

if __name__ == '__main__': main()
