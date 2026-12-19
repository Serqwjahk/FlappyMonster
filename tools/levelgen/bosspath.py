"""Lo común a los CAMINOS de los jefes: la arena se copia casilla a casilla y solo se viste lo de antes de ella."""
import json, os, subprocess, sys
from lib import *

HERE = os.path.dirname(os.path.abspath(__file__))


def path_of(name): return os.path.join(HERE, '..', '..', 'assets', 'levels', name + '.json')


def load(name): return json.load(open(path_of(name), encoding='utf-8'))


def copy_arena(L, old, arena, w, h):
    """De la columna `arena` en adelante, lo que haya en `old` (mismas casillas); debajo de lo viejo, roca"""
    n = len(old['tiles'])
    for c in range(arena, w + 1):
        for r in range(1, h + 1):
            if r < n or n == h: v = old['tiles'][r - 1][c - 1]
            else: v = BORDER if c == w or r == h else SOLID
            L.set(c, r, v)
            b = old.get('bgTiles') or []
            if r <= len(b) and b[r - 1][c - 1]: L.set_bg(c, r, b[r - 1][c - 1])
    L.entities += [e for e in old['entities'] if e['col'] >= arena]
    L.foliage = [f for f in old.get('foliage', []) if f['col'] >= arena]
    L.boss_zones = old['bossZones']
    sub = [s for s in old.get('subtiles', []) if s['col'] >= arena]
    if sub: L.extra['subtiles'] = sub
    for k in ('name_en', 'background', 'time', 'dark', 'surfaceRow'):
        if k in old: L.extra[k] = old[k]


def dress(name, arena, keep_bg=()):
    """retheme solo en el CAMINO (recién construido). keep_bg: tiles del plano de fondo puestos por el módulo, que se
    quedan por encima del plano generado"""
    import retheme as R
    path = path_of(name)
    keep = load(name)
    bare = dict(keep, foliage=[]); bare.pop('bgTiles', None)
    R.save(path, bare)
    for a in (['--tiles'], ['--bg', '--force'], ['--dense=2']):
        p = subprocess.run([sys.executable, os.path.join(HERE, 'retheme.py')] + a + [name], capture_output=True, text=True)
        print(p.stdout.strip().split('\n')[-1], p.stderr.strip()[-300:])
    d = load(name)
    for key in ('tiles', 'bgTiles'):
        if not d.get(key): continue
        src = keep.get(key) or [[0] * len(r) for r in keep['tiles']]
        for r in range(len(d[key])):
            d[key][r][arena - 1:] = src[r][arena - 1:]
            if key == 'bgTiles':
                for c in range(arena - 1):
                    if src[r][c] in keep_bg: d[key][r][c] = src[r][c]
    d['foliage'] = [f for f in d['foliage'] if f['col'] < arena] + [f for f in keep.get('foliage', []) if f['col'] >= arena]
    R.save(path, d)
    print('camino vestido; la arena, como estaba')
