#!/usr/bin/env python3
# LOS CRISTALES DE LA PUERTA QUE CUENTA (types/mechanisms/door.lua, prop `need`): 2 cuadros de 8x10 en fila,
# apagado (un hueco oscuro con el cristal gris dentro) y encendido (cian, el de la puerta de la cueva).
#   python3 tools/art/world/make_door_crystals.py           → FlappyMonster_pruebas/puertas/cristales.png
#   python3 tools/art/world/make_door_crystals.py --apply   → assets/images/mechanisms/door/crystals-Sheet.png
import os, sys
from PIL import Image
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
PRUEBAS = os.path.join(os.environ.get('FM_PRUEBAS', os.path.expanduser('~/FlappyMonster_pruebas')), 'puertas')
SHAPE = ["...OO...",
         "..OLMO..",
         ".OLLMMO.",
         ".OLLMDO.",
         ".OLMMDO.",
         ".OLMMDO.",
         ".OMMMDO.",
         ".OMMDDO.",
         "..OMDO..",
         "...OO..."]
OFF = {'O': '23253a', 'L': '9a9fbd', 'M': '666b8a', 'D': '474b66'}
ON = {'O': '0d3b57', 'L': 'e6fdff', 'M': '4fdcf2', 'D': '1f9cc4'}


def sheet():
    im = Image.new('RGBA', (16, 10), (0, 0, 0, 0))
    for k, pal in enumerate((OFF, ON)):
        for y, row in enumerate(SHAPE):
            for x, ch in enumerate(row):
                if ch != '.': im.putpixel((k * 8 + x, y), tuple(int(pal[ch][i:i + 2], 16) for i in (0, 2, 4)) + (255,))
    return im


if __name__ == '__main__':
    os.makedirs(PRUEBAS, exist_ok=True)
    sheet().resize((256, 160), Image.NEAREST).save(os.path.join(PRUEBAS, 'cristales.png'))
    if '--apply' in sys.argv: sheet().save(os.path.join(ROOT, 'assets', 'images', 'mechanisms', 'door', 'crystals-Sheet.png'))
