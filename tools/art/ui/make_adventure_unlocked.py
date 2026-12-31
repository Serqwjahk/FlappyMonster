#!/usr/bin/env python3
# tools/art/ui/make_adventure_unlocked.py
# El arte del aviso «¡MODO AVENTURA DESBLOQUEADO!» (src/states/flappy/AdventureUnlockedState.lua; docs/gameplay/flappy-campaign.md
# § The end of the campaign), en assets/images/ui/unlock/ (se dibuja a x6):
#   gift-Sheet.png   40x40 ×2   el regalo sin tapa · la tapa con su lazo (misma rejilla: encajan una sobre otra)
#   lock-Sheet.png   26x32 ×2   el candado: cuerpo · grillete (misma rejilla)
#   shard-Sheet.png  8x8 ×3     trozos del candado al romperse
#   badge.png        20x20 (x4) la chapa roja de NUEVO (9 piezas de 4 · 12 · 4)
#   ~/.venvs/fm-music/bin/python tools/art/ui/make_adventure_unlocked.py            → vista previa en FlappyMonster_pruebas/final_flappy/
#   … --apply  escribe lo que no exista · --force  lo reescribe
import os, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
_argv, sys.argv = sys.argv, sys.argv[:1]
import make_flappy_map as M
sys.argv = _argv
hx, new, px, sheet = M.hx, M.new, M.px, M.sheet
OUT = os.path.join(M.REPO, 'assets/images/ui/unlock')
PREV = os.path.expanduser('~/FlappyMonster_pruebas/final_flappy')

# papel verde de la isla (el color del botón de AVENTURA), cinta dorada; el contorno, el tono más oscuro de cada cosa
GO, G1, G2, G3, G4 = [hx(c) for c in ('12362c', '1f6b4a', '2f9460', '4cbb74', '9be39a')]
YO, Y1, Y2, Y3, Y4 = [hx(c) for c in ('5a3210', 'b8721c', 'e8a62c', 'ffd45a', 'fff2b0')]
IO, I1, I2, I3, I4 = [hx(c) for c in ('1c2136', '4a5470', '7884a2', 'aab6cc', 'e4ecf6')]


def rect(im, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1): px(im, x, y, c)


def slab(im, x0, y0, x1, y1, o, d, m, l, h):
    """Una pieza maciza: contorno, luz arriba a la izquierda, sombra abajo a la derecha."""
    rect(im, x0, y0, x1, y1, o)
    rect(im, x0 + 1, y0 + 1, x1 - 1, y1 - 1, m)
    rect(im, x0 + 1, y0 + 1, x1 - 1, y0 + 1, h)
    rect(im, x0 + 1, y0 + 1, x0 + 1, y1 - 1, l)
    rect(im, x0 + 2, y1 - 2, x1 - 1, y1 - 1, d)
    rect(im, x1 - 2, y0 + 2, x1 - 1, y1 - 1, d)


def gift_body():
    im = new(40, 40)
    slab(im, 5, 20, 34, 38, GO, G1, G2, G3, G3)
    for (x, y) in ((9, 25), (13, 32), (28, 26), (31, 33), (10, 35), (27, 34)):        # el dibujo del papel: puntos de 2x2
        rect(im, x, y, x + 1, y + 1, G3)
    rect(im, 16, 20, 23, 38, YO)                                                     # la cinta
    rect(im, 17, 20, 22, 37, Y2)
    rect(im, 17, 20, 18, 37, Y3)
    rect(im, 22, 20, 22, 37, Y1)
    rect(im, 6, 20, 33, 21, G1)                                                      # la sombra de la tapa
    rect(im, 17, 20, 22, 21, Y1)
    return im


def gift_lid():
    im = new(40, 40)
    slab(im, 3, 12, 36, 20, GO, G1, G2, G3, G4)
    rect(im, 15, 12, 24, 20, YO)
    rect(im, 16, 13, 23, 19, Y2)
    rect(im, 16, 13, 17, 19, Y3)
    rect(im, 23, 13, 23, 19, Y1)
    # el lazo: dos vueltas y el nudo
    loop = ['...ooooo....',
            '..oyyyyyoo..',
            '.oyyhhyyyyo.',
            'oyyhoooyyyyo',
            'oyyo...ooyyo',
            'oyyoo..oyydo',
            'oyyyyooyyddo',
            '.oyyyyyyddo.',
            '..oooodddo..',
            '......ooo...']
    pal = {'o': YO, 'y': Y2, 'h': Y4, 'd': Y1}
    for y, r in enumerate(loop):
        for x, ch in enumerate(r):
            if ch in pal:
                px(im, 8 + x, 2 + y, pal[ch])
                px(im, 31 - x, 2 + y, pal[ch] if ch != 'h' else Y3)
    slab(im, 16, 6, 23, 13, YO, Y1, Y2, Y3, Y4)
    return im


def lock_body():
    im = new(26, 32)
    slab(im, 2, 14, 23, 30, YO, Y1, Y2, Y3, Y4)
    for x in (2, 23):
        for y in (14, 30): px(im, x, y, (0, 0, 0, 0))
    for (x, y) in ((5, 17), (20, 17), (5, 27), (20, 27)): px(im, x, y, Y1)            # remaches
    rect(im, 11, 18, 14, 22, YO)                                                     # la cerradura
    rect(im, 10, 19, 15, 21, YO)
    rect(im, 12, 22, 13, 26, YO)
    return im


def lock_shackle():
    im = new(26, 32)
    outer = ['...oooooooooo...',
             '..ohhhhllllmmo..',
             '.ohhllllllmmmdo.',
             'ohhlloooooommmdo',
             'ohllo......ommdo']
    pal = {'o': IO, 'h': I4, 'l': I3, 'm': I2, 'd': I1}
    for y, r in enumerate(outer):
        for x, ch in enumerate(r):
            if ch in pal: px(im, 5 + x, 2 + y, pal[ch])
    for y in range(7, 16):
        for x, ch in enumerate('ohllo......ommdo'):
            if ch in pal: px(im, 5 + x, y, pal[ch])
    return im


def shards():
    out = []
    for rs in (['.oooo...', 'ohyyyo..', 'oyyyyyo.', '.oyyydo.', '..oydo..', '...oo...'],
               ['..ooo...', '.ohyyo..', 'oyyyyo..', 'oyyddo..', '.oooo...'],
               ['.ooooo..', 'ohlllmo.', '.olmmdo.', '..oddo..', '...oo...']):
        im = new(8, 8)
        M.rows(im, 0, 1, rs, {'o': YO if out != [] or 'y' in ''.join(rs) else IO, 'h': Y4, 'y': Y2, 'd': Y1, 'l': I3, 'm': I2})
        out.append(im)
    return out


def badge():
    im = new(20, 20)
    slab(im, 0, 0, 19, 19, hx('4a1020'), hx('a8283c'), hx('d8404c'), hx('f06a64'), hx('ff9c88'))
    for x in (0, 19):
        for y in (0, 19): px(im, x, y, (0, 0, 0, 0))
    return im


FILES = {'gift-Sheet.png': lambda: sheet([gift_body(), gift_lid()]), 'lock-Sheet.png': lambda: sheet([lock_body(), lock_shackle()]),
         'shard-Sheet.png': lambda: sheet(shards()), 'badge.png': badge}


def main():
    ims = {n: f() for n, f in FILES.items()}
    os.makedirs(PREV, exist_ok=True)
    cv = Image.new('RGBA', (900, 330), hx('2b3450'))
    def put(im, x, y, s=6): cv.alpha_composite(im.resize((im.width * s, im.height * s), Image.NEAREST), (x, y))
    put(gift_body(), 20, 50); put(gift_lid(), 20, 50); put(gift_body(), 280, 50)
    put(lock_body(), 540, 60); put(lock_shackle(), 540, 60)
    for i, im in enumerate(shards()): put(im, 720, 60 + i * 60)
    put(badge(), 800, 60, 4)
    cv.save(os.path.join(PREV, 'arte_aviso.png'))
    print('vista previa:', os.path.join(PREV, 'arte_aviso.png'))
    if '--apply' in sys.argv or '--force' in sys.argv:
        os.makedirs(OUT, exist_ok=True)
        for n, im in ims.items():
            p = os.path.join(OUT, n)
            if os.path.exists(p) and '--force' not in sys.argv: print('  ya existe (no se pisa):', n); continue
            im.save(p); print('  ', os.path.relpath(p, M.REPO), im.size)


if __name__ == '__main__': main()
