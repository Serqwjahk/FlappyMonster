"""Los otros tres niveles solo online, PULIDOS y no rehechos (rework general, 2026-12-19; design doc § 22): tienen retoques
del usuario (el lago de la mina, las repisas de la cascada), así que se parte del nivel tal como estaba en el commit
BASE y se cambia solo lo que hay aquí. Se puede repetir cuantas veces haga falta, pero NO después de que el usuario los
vuelva a retocar.
  mina_inundada    cuatro módulos iguales → cada pozo con lo suyo, dos desvanes nuevos en la roca de arriba
  coliseo_pinchos  las gradas y los arcos del coliseo, en el plano de fondo; antorchas y estandartes
  cascada_dorada   la cascada de arena dorada, en el plano de fondo; plantas, conchas y algas
Lo que se toca en los dos de Rey de la Colina no cambia nada del juego (solo fondo y decoraciones).

    python3 tools/levelgen/polish_online_levels.py --apply
"""
import json, os, subprocess, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
BASE = '8e8cb993'


def enc(i): return i % 16 + (i // 16) * 2 ** 17


SOLID, DROP, BREAK, DIRT, SAND = 1, 10, 12, enc(16), enc(35)


class P:
    """Un nivel ya hecho, con las operaciones de lib.Level que hacen falta"""
    def __init__(self, name):
        raw = subprocess.check_output(['git', 'show', '%s:assets/levels/%s.json' % (BASE, name)], cwd=ROOT)
        self.name, self.d = name, json.loads(raw)
        if not self.d.get('bgTiles'): self.d['bgTiles'] = [[0] * self.d['width'] for _ in range(self.d['height'])]

    def rect(self, c0, r0, c1, r1, v, key='tiles'):
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1): self.d[key][r - 1][c - 1] = v

    def back(self, c0, r0, c1, r1, v): self.rect(c0, r0, c1, r1, v, 'bgTiles')

    def clear(self, c0, r0, c1, r1):
        self.rect(c0, r0, c1, r1, 0)
        self.d['foliage'] = [f for f in self.d['foliage'] if not (c0 <= f['col'] <= c1 and r0 - 1 <= f['row'] <= r1 + 1)]

    def ent(self, t, c, r, **props):
        e = {'type': t, 'col': c, 'row': r}
        if props: e['props'] = props
        self.d['entities'].append(e)

    def deco(self, t, c, r, sub=None, **props):
        f = {'type': t, 'col': c, 'row': r}
        if sub: f['sub'] = sub
        if props: f['props'] = props
        self.d['foliage'].append(f)

    def save(self):
        import retheme as R
        R.save(os.path.join(ROOT, 'assets', 'levels', self.name + '.json'), self.d)
        print(self.name, 'decoraciones', len(self.d['foliage']), 'entidades', len(self.d['entities']))


def mina_inundada():
    L = P('mina_inundada')
    for e in L.d['entities']:                                   # los de suelo, a su aire (regla general: sin ruta fija)
        if e['type'] in ('gummy_cave', 'crabby_cave', 'hopper') and not e.get('props', {}).get('wallWalk'): e.get('props', {}).pop('patrol', None)
    # los pozos: el 1 (16-18), como estaba, de suelo rompible; el 2, abierto y con cama elástica; el 3, escalera de
    # tablas; el 4, tapado (al lado están las repisas)
    L.clear(38, 12, 40, 14); L.ent('trampoline', 39, 17)
    L.clear(60, 12, 62, 14); L.rect(60, 12, 62, 12, DROP); L.rect(60, 15, 62, 15, DROP)
    L.rect(84, 12, 86, 14, DIRT)
    # la galería de arriba: el pilar 3 es ahora un montón de roca que se salta; la de en medio, sin el túnel 3
    L.clear(68, 8, 69, 10); L.rect(66, 11, 72, 11, DIRT); L.rect(68, 10, 70, 10, DIRT); L.ent('star', 69, 8)
    for e in L.d['entities']:
        if 66 <= e['col'] <= 72 and e['row'] == 11 and e['type'] != 'star': e['col'] = 74
    L.clear(76, 15, 81, 16); L.rect(77, 17, 80, 17, DIRT)
    # las dos pozas de los extremos no tenían salida (no se sabe nadar): un peldaño más en la orilla
    L.rect(11, 24, 11, 24, SAND); L.rect(13, 22, 13, 22, SAND); L.rect(91, 22, 91, 22, SAND); L.rect(89, 24, 89, 24, SAND)
    # EL DESVÁN DE LAS LÁMPARAS y EL DE LOS CRISTALES, en la roca de arriba
    L.clear(24, 3, 42, 6); L.back(24, 3, 42, 7, SOLID); L.clear(31, 7, 33, 7); L.rect(31, 9, 33, 9, DROP); L.rect(36, 5, 38, 6, DIRT)
    L.ent('gummy_cave', 27, 6); L.ent('crabby_cave', 40, 6); L.ent('star', 37, 3)
    for c in (25, 29, 35, 41): L.deco('torch', c, 6, 2)
    L.clear(72, 3, 93, 6); L.back(72, 3, 93, 7, SOLID); L.clear(76, 7, 78, 7); L.clear(88, 7, 90, 7); L.rect(76, 9, 78, 9, DROP); L.rect(88, 9, 90, 9, DROP)
    L.rect(82, 3, 84, 4, SOLID)
    L.ent('gummy_cave', 74, 6); L.ent('crabby_cave', 81, 6); L.ent('hopper', 86, 6); L.ent('star', 92, 5)
    for c in (73, 80, 85, 92): L.deco('cave_crystals', c, 6)
    for c in (26, 39, 75, 87): L.deco('stalactite', c, 3, flip=True)
    L.save()


def coliseo_pinchos():
    L = P('coliseo_pinchos')
    L.back(1, 1, 64, 20, 0)
    top = 8
    for c0 in range(5, 54, 8):                                  # los arcos: dos pisos (10-12 y 14-17), pilares de 2
        L.back(c0, top, c0 + 7, 17, SOLID)
        for r0, r1 in ((10, 12), (14, 17)):
            L.back(c0 + 3, r0, c0 + 5, r1, 0); L.back(c0 + 2, r0 + 1, c0 + 6, r1, 0)
    for c in range(5, 61, 3): L.back(c, top - 1, c, top - 1, SOLID)     # el borde, roto
    L.back(20, top - 1, 24, top + 1, 0); L.back(45, top - 1, 47, top, 0)
    have = {(f['col'], f['row']) for f in L.d['foliage']}
    L.d['foliage'] = [f for f in L.d['foliage'] if f['type'] != 'cypress']
    for c, r in ((3, 16), (62, 16), (5, 15), (60, 15), (7, 14), (58, 14), (25, 14), (40, 14), (10, 17), (55, 17)):
        if (c, r) not in have: L.deco('torch', c, r, 2)
    for c in (11, 19, 43, 51): L.d['foliage'].append({'type': 'banner', 'col': c, 'row': 9, 'plane': 'bg'})
    for c in (19, 23, 42, 46): L.deco('bones', c, 17, 3)
    L.save()


def cascada_dorada():
    L = P('cascada_dorada')
    # la cascada: de la peña de la zona al fondo, cada vez más ancha; dos hilos a los lados
    L.back(17, 13, 23, 18, SAND); L.back(16, 19, 24, 22, SAND); L.back(14, 23, 26, 25, SAND)
    L.back(40, 12, 42, 21, SAND); L.back(39, 22, 43, 25, SAND); L.back(7, 14, 8, 22, SAND); L.back(6, 23, 10, 25, SAND)
    for t, c, r, s in (('hibiscus', 17, 10, 2), ('hibiscus', 23, 10, 3), ('fern', 16, 10, None), ('young_palm', 44, 10, None),
                       ('pineapple', 40, 10, 2), ('fern', 28, 12, None), ('hibiscus', 32, 12, 2), ('tropical_bush', 10, 12, None),
                       ('fern', 14, 14, None), ('hibiscus', 36, 14, 1), ('fern', 40, 14, None), ('starfish', 32, 16, 2),
                       ('shell', 36, 16, 3), ('starfish', 5, 18, 2), ('shell', 10, 18, 2), ('shell', 23, 18, 3), ('starfish', 42, 17, 2),
                       ('starfish', 14, 20, 2), ('shell', 45, 19, 2), ('starfish', 37, 21, 3), ('shell', 5, 22, 2)):
        L.deco(t, c, r, s)
    for c in (3, 12, 28, 46): L.deco('seaweed', c, 25)
    for c in (16, 23, 41): L.deco('coral', c, 25)
    for c in (13, 31, 37): L.deco('anemone', c, 25, 2)
    L.save()


if __name__ == '__main__':
    if '--apply' in sys.argv: mina_inundada(); coliseo_pinchos(); cascada_dorada()
    else: print(__doc__)
