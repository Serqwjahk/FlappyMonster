#!/usr/bin/env python3
"""Icono del modo en línea «El último en volar» (src/world/modes/last.lua): un corazón, el único, sobre un pilar roto.
Uso: python3 tools/art/ui/make_mode_icon_last.py  → assets/images/ui/icons/last.png"""
from pathlib import Path
from PIL import Image

OUT = Path(__file__).resolve().parents[3] / 'assets/images/ui/icons/last.png'
PAL = {'.': (0, 0, 0, 0), 'r': (235, 64, 70, 255), 'd': (168, 34, 58, 255), 'w': (255, 214, 214, 255),
       'g': (89, 204, 89, 255), 'k': (56, 148, 64, 255)}
ART = [
    '.rr...rr.',
    'rwrr.rrrd',
    'rrrrrrrrd',
    '.rrrrrrd.',
    '..rrrrd..',
    '...rrd...',
    '....d....',
    '.........',
    '.g..g..k.',
    'ggg.ggkkk',
    'gggggkkkk',
]
im = Image.new('RGBA', (len(ART[0]), len(ART)))
for y, row in enumerate(ART):
    for x, c in enumerate(row):
        im.putpixel((x, y), PAL[c])
im.save(OUT)
print(OUT)
