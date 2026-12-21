#!/usr/bin/env python3
# LA BOCA DE PIEDRA (types/mechanisms/door.lua, `source = 'toll'`, 3 × 3 casillas): 4 cuadros de 48x48 en fila:
# esperando (boca abierta, encendida por dentro), parpadeo, masticando (boca cerrada) y contenta.
#   python3 tools/art/world/make_toll_mouth.py           → FlappyMonster_pruebas/puertas/boca.png
#   python3 tools/art/world/make_toll_mouth.py --apply   → assets/images/mechanisms/door/toll-Sheet.png
import os, sys
from PIL import Image, ImageDraw
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
PRUEBAS = os.path.join(os.environ.get('FM_PRUEBAS', os.path.expanduser('~/FlappyMonster_pruebas')), 'puertas')
O, D, M, L = (36, 16, 16, 255), (62, 26, 28, 255), (92, 42, 38, 255), (128, 66, 56, 255)   # (la puerta del volcán)
F, Y, T, TD = (255, 138, 32, 255), (255, 208, 96, 255), (226, 206, 176, 255), (168, 140, 120, 255)


def face(eyes, mouth):
    im = Image.new('RGBA', (48, 48), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    r = lambda x, y, w, h, c: d.rectangle((x, y, x + w - 1, y + h - 1), fill=c)
    r(2, 0, 44, 48, O); r(3, 1, 42, 46, M)
    r(3, 1, 42, 2, L); r(3, 1, 2, 46, L); r(43, 3, 2, 44, D); r(5, 45, 40, 2, D)
    for x, y, w in ((8, 5, 5), (34, 6, 6), (21, 4, 4), (6, 20, 3), (39, 19, 3)): r(x, y, w, 1, D)      # grietas
    r(7, 9, 13, 3, L); r(28, 9, 13, 3, L); r(7, 12, 13, 1, O); r(28, 12, 13, 1, O)                      # cejas
    r(21, 14, 6, 8, L); r(22, 20, 1, 2, O); r(25, 20, 1, 2, O); r(26, 14, 1, 6, D)                      # nariz
    for x in (8, 29):
        r(x, 13, 11, 6, O)
        if eyes == 'open': r(x + 1, 14, 9, 4, F); r(x + 3, 14, 5, 4, Y); r(x + 5, 14, 2, 4, O)
        elif eyes == 'shut': r(x, 13, 11, 6, M); r(x, 16, 11, 1, O)
        else: r(x, 13, 11, 6, M); r(x + 2, 14, 7, 1, F); r(x, 15, 3, 2, F); r(x + 8, 15, 3, 2, F)       # (contenta: ^ ^)
    if mouth == 'open':
        r(7, 25, 34, 19, O); r(9, 27, 30, 15, D); r(12, 34, 24, 8, F); r(16, 37, 16, 5, Y)
        for x in (10, 17, 24, 31): r(x, 26, 6, 5, T); r(x, 30, 6, 1, TD)
        for x in (13, 21, 29): r(x, 39, 6, 4, T); r(x + 5, 39, 1, 4, TD)
    elif mouth == 'chew':
        r(7, 31, 34, 9, O)
        for x in (9, 14, 19, 24, 29, 34): r(x, 32, 4, 3, T); r(x, 36, 4, 3, T); r(x, 38, 4, 1, TD)
        r(5, 28, 3, 8, L); r(40, 28, 3, 8, L)                                                         # (carrillos llenos)
    else:
        r(7, 28, 34, 4, O); r(10, 32, 28, 4, O); r(15, 36, 18, 3, O)
        for x in (9, 15, 21, 27, 33): r(x, 29, 5, 3, T)
        r(13, 32, 22, 2, F); r(17, 34, 14, 2, Y)
    return im


def sheet():
    im = Image.new('RGBA', (192, 48), (0, 0, 0, 0))
    for i, (e, m) in enumerate((('open', 'open'), ('shut', 'open'), ('shut', 'chew'), ('happy', 'smile'))): im.paste(face(e, m), (i * 48, 0))
    return im


if __name__ == '__main__':
    os.makedirs(PRUEBAS, exist_ok=True)
    sheet().resize((1152, 288), Image.NEAREST).save(os.path.join(PRUEBAS, 'boca.png'))
    if '--apply' in sys.argv: sheet().save(os.path.join(ROOT, 'assets', 'images', 'mechanisms', 'door', 'toll-Sheet.png'))
