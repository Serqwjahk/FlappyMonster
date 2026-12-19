# tools/art/bosses/make_orrery.py → assets/images/bosses/orrery/ (EL PLANETARIO, el jefe de El Santuario del Compás desde
# 2026-12-19: C2 de docs/design/boss-balance-2026-12-r2.md; sustituye al Gólem Metrónomo). Pocas tintas y zonas planas
# (docs/art/style-rules.md; el usuario: "simple y original"), a ×6 en el juego como los demás jefes grandes.
#   core_closed  el NÚCLEO cerrado: cuatro pétalos de cristal sobre la lente, anillo de latón y PINCHOS arriba
#   core_lit     el aviso: las juntas de los pétalos se encienden (va a abrirse)
#   core_open    abierto: los pétalos plegados a los lados y la lente-estrella al descubierto (su ocasión)
#   planet_rock  planeta de piedra estelar (se monta: plataforma que gira)
#   planet_ember planeta ascua (quema), 2 cuadros
#   orbit_dot    un punto de la órbita (se dibujan muchos: el camino que hará)
#   python3 tools/art/bosses/make_orrery.py          (escribe assets/ y la vista previa en ~/FlappyMonster_pruebas/orrery/)
import math
import os
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
OUT = os.path.join(ROOT, 'assets/images/bosses/orrery')
PREV = os.path.expanduser('~/FlappyMonster_pruebas/orrery')


def hx(s):
    s = s.lstrip('#')
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


LINE = hx('#170f2e')
BRASS, BRASS_D, BRASS_L = hx('#c8902a'), hx('#7a4e18'), hx('#ffd86a')
GLASS, GLASS_D, GLASS_L = hx('#6a4ec8'), hx('#36267a'), hx('#b8a2ff')
LENS, LENS_L, LENS_C = hx('#3ae0e0'), hx('#c8ffff'), hx('#ffffff')
SPIKE, SPIKE_L = hx('#e6e0ff'), hx('#ffffff')
LIT = hx('#ff6ad0')
ROCK, ROCK_D, ROCK_L = hx('#7a6ab0'), hx('#463a78'), hx('#b8aee0')
EMB, EMB_D, EMB_L, EMB_C = hx('#ff6a2a'), hx('#a8281e'), hx('#ffc04a'), hx('#fff2a8')


def outlined(im):
    px, out = im.load(), im.copy()
    op = out.load()
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y][3]:
                continue
            if any(0 <= x + a < im.width and 0 <= y + b < im.height and px[x + a, y + b][3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                op[x, y] = LINE
    return out


def raster(w, h, fn):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    p = im.load()
    for y in range(h):
        for x in range(w):
            c = fn(x + 0.5, y + 0.5)
            if c:
                p[x, y] = c
    return outlined(im)


N, NH = 24, 30              # (el núcleo: 24x30 — la bola de 21 de alto y los pinchos encima —; la lente en el centro)
C, CY = N / 2, 18.5


def core(mode):
    """mode: 'closed' | 'lit' | 'open'"""
    def fn(x, y):
        dx, dy = x - C, y - CY
        d = math.hypot(dx, dy)
        # pinchos de arriba (cerrado y avisando): tres púas sobre el anillo
        if mode != 'open' and dy < -9.5:
            for sx in (-4.5, 0, 4.5):
                if abs(dx - sx) <= (dy + 17.0) * 0.28 and dy > -17.0:
                    return SPIKE_L if dx - sx < 0 else SPIKE
            return None
        if 8.2 <= d <= 10.2:                                   # el anillo de latón
            return BRASS_L if dx + dy < -6 else (BRASS if dx + dy < 5 else BRASS_D)
        if d < 8.2:
            if mode == 'open':
                # pétalos plegados a los lados; la lente-estrella al descubierto
                if abs(dx) > 5.2:
                    return GLASS_L if dy < 0 else GLASS_D
                a = math.atan2(dy, dx)
                star = 3.2 + 1.8 * abs(math.cos(a * 2))
                if d < 1.3:
                    return LENS_C
                if d < star:
                    return LENS_L if d < star * 0.55 else LENS
                return GLASS_D
            # cerrado: cuatro pétalos con sus juntas en cruz (encendidas al avisar)
            if abs(dx) < 0.8 or abs(dy) < 0.8:
                return LIT if mode == 'lit' else LINE
            return GLASS_L if dx + dy < -4 else (GLASS if dx + dy < 4 else GLASS_D)
        return None
    return raster(N, NH, fn)


def planet(kind, frame=0):
    n = 14
    c = n / 2

    def fn(x, y):
        dx, dy = x - c, y - c
        d = math.hypot(dx, dy)
        if d > 6.3:
            return None
        if kind == 'rock':
            for (cx, cy, r) in ((2.0, 1.5, 1.6), (-2.5, -1.0, 1.1), (0.5, -3.4, 0.8)):
                if math.hypot(dx - cx, dy - cy) < r:
                    return ROCK_D
            if d > 5.0 and dx + dy > 2:
                return ROCK_D
            return ROCK_L if dx + dy < -4 else ROCK
        # ascua: borde brillante que late, centro caliente
        if d < 2.2 + frame * 0.6:
            return EMB_C
        if d < 4.0:
            return EMB_L
        if dx + dy > 3:
            return EMB_D
        return EMB
    return raster(n, n, fn)


def orbit_dot():
    im = Image.new('RGBA', (2, 2), hx('#d8c8ff'))
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    out = {'core_closed.png': core('closed'), 'core_lit.png': core('lit'), 'core_open.png': core('open'),
           'planet_rock.png': planet('rock'), 'orbit_dot.png': orbit_dot()}
    em = Image.new('RGBA', (28, 14), (0, 0, 0, 0))
    em.alpha_composite(planet('ember', 0), (0, 0))
    em.alpha_composite(planet('ember', 1), (14, 0))
    out['planet_ember-Sheet.png'] = em
    for name, im in out.items():
        im.save(os.path.join(OUT, name))
        print('  ', os.path.relpath(os.path.join(OUT, name), ROOT))
    # vista previa: las piezas a ×6 sobre el cielo estelar
    os.makedirs(PREV, exist_ok=True)
    K = 6
    canv = Image.new('RGBA', (5 * 26 * K, 30 * K), hx('#14122e'))
    x = 10
    for name in ('core_closed.png', 'core_lit.png', 'core_open.png', 'planet_rock.png', 'planet_ember-Sheet.png'):
        im = out[name]
        canv.alpha_composite(im.resize((im.width * K, im.height * K), Image.NEAREST), (x, 2 * K))
        x += (im.width + 4) * K
    canv.save(os.path.join(PREV, 'vista_previa_piezas.png'))
    print('   vista previa:', PREV)


if __name__ == '__main__':
    main()
