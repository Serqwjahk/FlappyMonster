#!/usr/bin/env python3
"""El CRABBY LADRÓN (items/flagthief; el usuario, 2026-12-20): el Crabby de siempre con ANTIFAZ y las pinzas del Mega Crabby
en chiquito. Parte de los dibujos del Crabby (assets/images/enemies/crabby, hechos a mano: solo se leen).

    python3 tools/art/enemies/make_flag_thief.py --apply     (sin --apply: solo la vista previa en FlappyMonster_pruebas)
"""
import json, os, sys
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
SRC = os.path.join(ROOT, 'assets/images/enemies/crabby')
DIR = 'assets/images/enemies/flagthief'
OUT = os.path.join(ROOT, DIR)
MASK, KNOT, EYE = (46, 38, 74, 255), (92, 74, 140, 255), (255, 255, 255, 255)
PAL = {'a': (30, 30, 42, 255), 'b': (255, 255, 255, 255), 'c': (242, 242, 246, 255), 'd': (196, 200, 214, 255)}
CLAW = ["aaaaaa.aaaaaa.", "abbccca" "abbccca", "abcaaa.abcaaaa", "aca....acddda.", "addda..aaaaa..", ".aaa.........."]


def masked(name, eye_y, eyes=(6, 9)):
    im = Image.open(os.path.join(SRC, name + '.png')).convert('RGBA')
    for x in range(4, 12): im.putpixel((x, eye_y), MASK)             # la banda, de lado a lado
    for x in eyes:
        for dx in (-1, 0, 1):                                        # alrededor de cada ojo
            if eye_y + 1 < im.height: im.putpixel((x + dx, eye_y + 1), MASK)
        im.putpixel((x, eye_y), EYE)
    for x, y, c in ((3, eye_y, MASK), (2, eye_y, KNOT), (1, eye_y - 1, KNOT), (1, eye_y + 1, KNOT)):   # el nudo, detrás
        if 0 <= y < im.height: im.putpixel((x, y), c)
    return im


def claws():
    im = Image.new('RGBA', (14, 6), (0, 0, 0, 0))
    for y, row in enumerate(CLAW):
        assert len(row) == 14, (y, len(row))
        for x, ch in enumerate(row):
            if ch != '.': im.putpixel((x, y), PAL[ch])
    return im


def main():
    ims = {n: masked(n, 2) for n in ('crab1', 'crab2', 'crab3')}
    ims['meat'] = masked('MeatCrabby', 2)
    ims['lookin'] = masked('lookin', 0)
    ims['hid'] = Image.open(os.path.join(SRC, 'hid.png')).convert('RGBA')
    dead = Image.open(os.path.join(SRC, 'dead.png')).convert('RGBA')
    for x in range(4, 16): dead.putpixel((x, 2), MASK)
    for x in (7, 8, 11, 12): dead.putpixel((x, 2), EYE)
    ims['dead'] = dead
    ims['claw_left-Sheet'] = claws()
    prev = os.path.expanduser('~/FlappyMonster_pruebas/crabby_ladron'); os.makedirs(prev, exist_ok=True)
    sheet = Image.new('RGBA', (1180, 330), (120, 170, 210, 255)); x = 10
    flag = Image.open(os.path.join(ROOT, 'assets/images/world/tiles/finish.png')).convert('RGBA').resize((128, 128), 0)
    for n in ('crab1', 'crab2', 'crab3', 'meat', 'lookin', 'dead', 'claw_left-Sheet'):
        im = ims[n]; b = im.resize((im.width * 8, im.height * 8), 0); sheet.alpha_composite(b, (x, 20)); x += b.width + 16
    body = ims['crab2'].resize((128, 72), 0); sheet.alpha_composite(flag, (40, 120)); sheet.alpha_composite(body, (40, 244))
    cl = ims['claw_left-Sheet'].crop((7, 0, 14, 6)).resize((56, 48), 0)
    sheet.alpha_composite(cl, (8, 214)); sheet.alpha_composite(cl.transpose(Image.FLIP_LEFT_RIGHT), (144, 214))
    sheet.save(os.path.join(prev, 'vista_previa.png'))
    if '--apply' not in sys.argv: return
    os.makedirs(OUT, exist_ok=True)
    for n, im in ims.items(): im.save(os.path.join(OUT, n + '.png'))
    F = lambda n: {'image': '%s/%s.png' % (DIR, n)}
    frames = [F('crab1'), F('crab2'), F('crab3'), F('dead'), dict(F('hid'), inset=1), F('lookin'), F('meat'),
              dict(F('claw_left-Sheet'), x=0, y=0, w=7, h=6), dict(F('claw_left-Sheet'), x=7, y=0, w=7, h=6)]
    A = lambda fps, fr, loop: {'fps': fps, 'frames': fr, 'loop': loop}
    data = {'id': 'enemies/flagthief', 'scale': 4, 'origin': [0.5, 1], 'fallback': 'walk',
            'meta': {'usedBy': 'src/world/entities/types/items/flagthief.lua'}, 'frames': frames,
            'anims': {'walk': A(12, [1, 2, 3], True), 'idle': A(4, [2], True), 'dead': A(5, [4], False), 'hidden': A(5, [5], True),
                      'unhide': A(8, [5, 6, 7, 2], False), 'claw_open': A(8, [8], True), 'claw_snap': A(8, [9], True)}}
    with open(os.path.join(ROOT, 'assets/anim/enemies/flagthief.json'), 'w') as f: json.dump(data, f, indent=2); f.write('\n')
    print('escrito', OUT)


if __name__ == '__main__': main()
