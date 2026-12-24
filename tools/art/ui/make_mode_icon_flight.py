#!/usr/bin/env python3
"""Icono del modo en línea «Vuelo limpio» (src/world/modes/flight.lua): el hueco entre dos pilares con una mota de luz.
Uso: python3 tools/art/ui/make_mode_icon_flight.py  → assets/images/ui/icons/flight.png"""
from pathlib import Path
from PIL import Image

OUT = Path(__file__).resolve().parents[3] / 'assets/images/ui/icons/flight.png'
PAL = {'.': (0, 0, 0, 0), 'g': (89, 204, 89, 255), 'd': (56, 148, 64, 255), 'y': (255, 204, 46, 255), 'w': (255, 255, 255, 255)}
ART = [
    '..ggddd..',
    'ggggddddd',
    'ggggddddd',
    '.........',
    '....y....',
    '...ywy...',
    '....y....',
    '.........',
    'ggggddddd',
    'ggggddddd',
    '..ggddd..',
]
im = Image.new('RGBA', (len(ART[0]), len(ART)))
for y, row in enumerate(ART):
    for x, c in enumerate(row):
        im.putpixel((x, y), PAL[c])
im.save(OUT)
print(OUT)
