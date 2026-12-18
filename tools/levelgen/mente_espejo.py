#!/usr/bin/env python3
"""DENTRO DE LA MENTE DEL ESPEJO — el nivel (docs/design/mente-del-espejo.md): una AMALGAMA de trozos de los niveles
del juego, cosidos en uno solo y algo desordenados, como los recuerda el Espejo.

  · EL ORDEN (el usuario): la historia AL REVÉS — del volcán (donde estaba el Espejo) a la pradera (donde empezó el
    monstruo) —, un trozo grande por isla (el comienzo de uno de sus niveles), y entre medias pequeñas INCRUSTACIONES
    de otros niveles sin un orden claro (semilla fija: siempre las mismas).
  · Cada trozo es una franja de BAND filas alrededor del suelo de su nivel, colocada a la misma altura (su suelo en la
    fila FLOOR); las COSTURAS entre trozos son 3 columnas de suelo con roturas de estática y un checkpoint.
  · Cada trozo lleva su cielo y su luz (`scenes`, `followScenes`: el cielo sigue al jugador), sin oscuridad; el
    efecto del Espejo (`mirror`) lo pone todo pálido y gris.
  · Lo que no tiene sentido fuera de su nivel se queda fuera (jefes, directores, puertas y llaves, inundaciones,
    teleférico, carteles de ayuda, objetos de compás, la meta de cada uno); la meta va al final.
  · LAS RAREZAS (src/world/systems/OddMinds.lua), al azar con semilla: reflejo, disco rayado, no lo mires, tamaño
    equivocado; estrellas y comida a veces son RECUERDOS FALSOS (nunca las vidas). Y roturas de estática en los tres
    planos.

  python3 tools/levelgen/mente_espejo.py            → enseña lo que haría (no escribe)
  python3 tools/levelgen/mente_espejo.py --write    → assets/levels/mente_espejo.json (NO lo sobrescribe si ya existe:
                                                      el usuario puede haberlo retocado; --force para rehacerlo)
  --seed N   otra mezcla
Las tablas de tiles (colisión) y entidades (categoría) salen de docs/reference/ (generadas: run.sh docs_reference).
"""
import argparse
import json
import os
import random
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import Level  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
LV = os.path.join(ROOT, 'assets', 'levels')
OUT = os.path.join(LV, 'mente_espejo.json')

FLOOR = 17            # la fila del suelo de todos los trozos
H = 22                # alto del nivel (con el borde)
ABOVE, BELOW = 15, 4  # filas de cada trozo por encima y por debajo de su suelo (de la 2 a la 21)
SEAM = 3              # columnas de cada costura

# (isla, nivel, columnas): la historia al revés, el comienzo de un nivel de cada isla (que se cruce sin entidades que
# lleven: témpanos_a_la_deriva — icebergs — y playa_rebotes — trampolines — no pasaban el resolvedor; taller_trampas
# como incrustación dejaba un pozo de agua sin salida)
MAIN = [('final', 'caldera_roja', 46), ('cuevas', 'cavernas_cristal', 44), ('costa_helada', 'fabrica_criogenica', 44),
        ('nieve', 'cumbres_escarcha', 44), ('fortaleza', 'fabrica_morteros', 44), ('jungla', 'senda_del_dosel', 44),
        ('costa', 'arrecife_globo', 44), ('pradera', 'valle_soleado', 46)]
# de dónde salen las incrustaciones (cualquier trozo de 10-13 columnas con suelo)
INSERTS = ['carrera01', 'nivel01', 'canon_trampolines', 'rio_revuelto', 'cantera_dinamita',
           'bajo_el_hielo', 'pradera_explosiva', 'arrecife_globo', 'bahia_de_las_mareas', 'el_teleferico',
           'jungla_colgante', 'bosque_interruptores', 'cripta_del_silencio', 'isla_flotante']

DROP_CATS = {'Jefes', 'Directores', 'Flappy'}
DROP_TYPES = {'bosswall', 'bossglass', 'door', 'key', 'flood', 'cablecar', 'hint', 'beatspring', 'metronome',
              'phaseblock', 'pointarea', 'timerswitch', 'avalanche', 'blizzard', 'cryo', 'checkpoint'}
FINISH = 11


def table_rows(path):
    for line in open(path, encoding='utf-8'):
        if line.startswith('| ') and not line.startswith('| Id') and not line.startswith('|---'):
            yield [c.strip() for c in line.strip().strip('|').split('|')]


def load_tables():
    solid, cat, flags = {}, {}, {}
    for c in table_rows(os.path.join(ROOT, 'docs', 'reference', 'tiles.md')):
        if c[0].isdigit():
            solid[int(c[0])] = c[4].split(' ')[0]                       # solid / oneway / none
    current = None
    for line in open(os.path.join(ROOT, 'docs', 'reference', 'entities.md'), encoding='utf-8'):
        m = re.match(r'^## (.+)$', line)
        if m: current = m.group(1).strip()
        m = re.match(r'^\| `([^`]+)` \|[^|]*\|[^|]*\|([^|]*)\|', line)
        if m and current:
            cat[m.group(1)] = current
            flags[m.group(1)] = m.group(2).strip()
    return solid, cat, flags


SOLID_T, CAT, FLAGS = load_tables()


def tid(raw):
    raw = int(raw or 0)
    return raw % 16 + 16 * ((raw >> 17) % 16)


def is_solid(d, c, r):
    if not (1 <= c <= d['width'] and 1 <= r <= d['height']): return True
    return SOLID_T.get(tid(d['tiles'][r - 1][c - 1]), 'none') == 'solid'


def surface_under(d, c, r):
    """la primera fila sólida debajo de (c, r)"""
    for rr in range(r, d['height'] + 1):
        if is_solid(d, c, rr): return rr
    return None


def common_surface(d, c0, c1):
    """el suelo más repetido de unas columnas: la casilla sólida más baja con dos libres encima"""
    seen = {}
    for c in range(c0, c1 + 1):
        best = None
        for r in range(3, d['height']):
            if is_solid(d, c, r) and not is_solid(d, c, r - 1) and not is_solid(d, c, r - 2): best = r
        if best: seen[best] = seen.get(best, 0) + 1
    return max(seen, key=seen.get) if seen else None


def is_water(d, c, r):
    v = int(d['tiles'][r - 1][c - 1] or 0) if 1 <= c <= d['width'] and 1 <= r <= d['height'] else 0
    return tid(v) == 9 or (v >> 4) % 2 == 1


FIXES = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'mente_espejo_fixes.json')
SUB_SHIFTS = (5, 8, 11, 14)


def load_fixes():
    return json.load(open(FIXES)) if os.path.exists(FIXES) else {}


def strip_spikes(v, only_up=False):
    """quita los pinchos de la casilla (los de suelo — hacia arriba — o todos); el tipo y el agua se quedan"""
    v = int(v or 0)
    for sh in SUB_SHIFTS:
        present = (v >> (sh + 2)) & 1
        direction = (v >> sh) & 3
        if present and (not only_up or direction == 0):
            v &= ~(7 << sh)
    return v


def fill_pit(L, c, r):
    """un POZO SIN SALIDA: desde la casilla donde se queda atrapado, las columnas vecinas cuyo suelo está más hondo que el
    de todos (FLOOR) se rellenan de piedra hasta FLOOR — el pozo desaparece, el camino de arriba sigue igual —. Un HUECO
    más arriba del suelo de todos: se le sube el fondo una fila (la fila de pie, de pared a pared); --check lo repite hasta
    que se sale"""
    if r < FLOOR - 1:
        solid = lambda cc, rr: SOLID_T.get(tid(L.get(cc, rr)), 'none') == 'solid'
        c0 = c
        while c0 - 1 > 1 and not solid(c0 - 1, r) and solid(c0 - 1, r + 1) and c - c0 < 12: c0 -= 1
        c1 = c
        while c1 + 1 < L.w and not solid(c1 + 1, r) and solid(c1 + 1, r + 1) and c1 - c < 12: c1 += 1
        for cc in range(c0, c1 + 1):
            L.set(cc, r, 1)
        return
    def ground(cc):
        for rr in range(FLOOR, H):
            if SOLID_T.get(tid(L.get(cc, rr)), 'none') == 'solid': return rr
        return H
    cols = [c]
    for step in (-1, 1):
        cc = c + step
        while 1 < cc < L.w and ground(cc) > FLOOR: cols.append(cc); cc += step
    for cc in cols:
        for rr in range(FLOOR, ground(cc)):
            L.set(cc, rr, 1)


def walkable(d, c0, w, fl):
    """una incrustación que se cruza andando y saltando: en cada columna el suelo a ±2 filas del suyo, sin agua y con
    tres casillas libres encima (los primeros intentos metían un pozo de agua sin salida o una pared)"""
    for c in range(c0, c0 + w):
        top = None
        for r in range(max(2, fl - 3), min(d['height'], fl + 3)):
            if is_solid(d, c, r) and not is_solid(d, c, r - 1): top = r; break
        if top is None or abs(top - fl) > 2: return False
        for r in range(top - 3, top):
            if is_solid(d, c, r) or is_water(d, c, r): return False
    return True


def shift_props(p, dc, dr):
    """las coordenadas que llevan las props (rutas, puntos) con el trozo"""
    if isinstance(p, dict):
        out = {}
        for k, v in p.items():
            if k == 'patrol' and isinstance(v, dict):
                out[k] = {'left': v['left'] + dc, 'right': v['right'] + dc}
            elif isinstance(v, dict) and 'col' in v and 'row' in v:
                out[k] = dict(v, col=v['col'] + dc, row=v['row'] + dr)
            elif isinstance(v, list) and v and all(isinstance(q, dict) and 'col' in q for q in v):
                out[k] = [dict(q, col=q['col'] + dc, row=q['row'] + dr) for q in v]
            else:
                out[k] = v
        return out
    return p


class Build:
    def __init__(self, seed):
        self.rng = random.Random(seed)
        self.parts = []          # (col0, w, nombre, isla, fuente)
        self.cols = []           # columnas: (fuente o None, columna de la fuente, desplazamiento de fila)
        self.ents, self.decos, self.subs, self.vents, self.fake_looks = [], [], [], [], []
        self.scenes, self.bg_any = [], False
        self.odd_count = {}
        self.start = [3, FLOOR - 1]

    def add_piece(self, d, src_name, c0, w, floor_src, isle):
        dc = len(self.cols) + 1 - c0          # columna fuente → columna del nivel
        dr = FLOOR - floor_src                # fila fuente → fila del nivel
        col0 = len(self.cols) + 1
        for c in range(c0, c0 + w):
            self.cols.append((d, c, dr))
        self.parts.append((col0, w, src_name, isle, d))
        if d.get('bgTiles'): self.bg_any = True
        inside = lambda c, r: c0 <= c < c0 + w and 2 <= r + dr <= H - 1
        for e in d.get('entities', []):
            t = e['type']
            if not inside(e['col'], e['row']) or t in DROP_TYPES or CAT.get(t) in DROP_CATS: continue
            q = dict(e, col=e['col'] + dc, row=e['row'] + dr)
            if 'props' in q: q['props'] = shift_props(q['props'], dc, dr)
            self.ents.append(q)
        for f in d.get('foliage', []):
            if inside(f['col'], f['row']): self.decos.append(dict(f, col=f['col'] + dc, row=f['row'] + dr))
        for s in d.get('subtiles', []):
            if inside(s['col'], s['row']): self.subs.append(dict(s, col=s['col'] + dc, row=s['row'] + dr))
        for v in d.get('vents', []):
            if inside(v['col'], v['row']): self.vents.append(dict(v, col=v['col'] + dc, row=v['row'] + dr))
        for v in d.get('fakeLooks', []):
            if inside(v['col'], v['row']): self.fake_looks.append(dict(v, col=v['col'] + dc, row=v['row'] + dr))
        sc = {'col': col0, 'w': w, 'dark': False, 'echo': True}
        for k in ('background', 'time', 'clouds', 'snow', 'spikeSkin', 'depth'):
            if d.get(k) is not None: sc[k] = d[k]
        if d.get('surfaceRow'): sc['surfaceRow'] = d['surfaceRow'] + dr
        if d.get('light') and d['light'] != 'none': sc['light'] = d['light'] if d['light'] != 'cave' else 'dusk'
        self.scenes.append(sc)

    def add_seam(self, checkpoint=True):
        col0 = len(self.cols) + 1
        for _ in range(SEAM):
            self.cols.append((None, 0, 0))
        if checkpoint:
            self.ents.append({'type': 'checkpoint', 'col': col0 + 1, 'row': FLOOR - 1})
        # roturas de estática en la costura: alta en el fondo, ancha detrás, pequeña delante (la cámara)
        self.decos.append({'type': 'mirror_tear_tall', 'col': col0 + 1, 'row': self.rng.randint(6, FLOOR - 3), 'plane': 'bg'})
        self.decos.append({'type': 'mirror_tear_wide', 'col': col0 + self.rng.randint(0, 2),
                           'row': self.rng.randint(4, FLOOR - 5), 'layer': 'back'})
        self.decos.append({'type': 'mirror_tear_small', 'col': col0 + self.rng.randint(0, 2),
                           'row': self.rng.randint(3, FLOOR - 6), 'sub': self.rng.randint(1, 4)})
        return col0

    def tears_in(self, col0, w):
        """roturas sueltas por el trozo: una en cada plano"""
        r = self.rng
        self.decos.append({'type': 'mirror_tear_tall', 'col': col0 + r.randint(2, w - 3), 'row': r.randint(5, FLOOR - 4), 'plane': 'bg'})
        self.decos.append({'type': 'mirror_tear_wide', 'col': col0 + r.randint(2, w - 3), 'row': r.randint(3, FLOOR - 6), 'layer': 'back'})
        self.decos.append({'type': r.choice(['mirror_tear_small', 'mirror_tear_wide']), 'col': col0 + r.randint(2, w - 3),
                           'row': r.randint(3, 7), 'sub': None})

    def oddities(self):
        r = self.rng
        for e in self.ents:
            t, cat = e['type'], CAT.get(e['type'])
            p = e.setdefault('props', {})
            if cat == 'Enemigos':
                k = r.random()
                odd = ('stutter', 'backwards', 'wrongmem')[int(k / 0.17 * 3)] if k < 0.17 else 'rewind' if k < 0.35 else 'watch' if k < 0.52 else None
                if odd:
                    p['odd'] = odd
                    self.odd_count[odd] = self.odd_count.get(odd, 0) + 1
                if r.random() < 0.13 and 'no scale' not in FLAGS.get(t, ''):
                    p['scale'] = r.choice([0.6, 0.7, 1.6, 1.8])
                    self.odd_count['scale'] = self.odd_count.get('scale', 0) + 1
            elif t == 'star' and r.random() < 0.3 or t == 'apple' and r.random() < 0.2:
                p['fake'] = True
                self.odd_count['fake'] = self.odd_count.get('fake', 0) + 1
            if not p: del e['props']

    def finish(self):
        W = len(self.cols) + 2
        L = Level('Dentro de la mente del espejo', W, H, list(self.start), music='mente_espejo')
        bg = [[0] * W for _ in range(H)] if self.bg_any else None
        for i, (d, c, dr) in enumerate(self.cols):
            col = i + 2                                   # (la 1 es el borde)
            if d is None:                                 # costura: suelo plano
                for r in range(FLOOR, H): L.set(col, r, 1)
                continue
            for r in range(2, H):
                sr = r - dr
                v = d['tiles'][sr - 1][c - 1] if 1 <= sr <= d['height'] else 1
                if tid(v) == FINISH: v = 0
                if tid(v) == 4: v = 1                         # (el borde de su nivel, piedra)
                L.set(col, r, v)
                if bg is not None and d.get('bgTiles') and 1 <= sr <= d['height']:
                    bg[r - 1][col - 1] = d['bgTiles'][sr - 1][c - 1]
        # (todo se movió una columna: la 1 es el borde)
        for lst in (self.ents, self.decos, self.subs, self.vents, self.fake_looks):
            for e in lst:
                e['col'] += 1
                if 'props' in e: e['props'] = shift_props(e['props'], 1, 0)
                if e.get('sub') is None: e.pop('sub', None)
        for sc in self.scenes: sc['col'] += 1
        # LOS ARREGLOS que encontró --check (tools/levelgen/mente_espejo_fixes.json): pozos sin salida rellenados hasta el
        # suelo de todos (FLOOR) y tramos sin pinchos de suelo (o sin ninguno) donde no se podía pasar sin daño
        fx = load_fixes()
        for c, r in fx.get('fill', []):
            fill_pit(L, c, r)
        for c0, c1, mode in fx.get('despike', []):
            for c in range(c0, c1 + 1):
                for r in range(2, H):
                    v = L.get(c, r)
                    L.set(c, r, strip_spikes(v, only_up=(mode == 'floor')))
        # la META: al final, dos columnas por tres filas sobre el suelo
        for c in (W - 3, W - 2):
            for r in range(FLOOR - 3, FLOOR): L.set(c, r, FINISH)
        L.entities = self.ents
        L.foliage = self.decos
        L.vents = self.vents
        if bg is not None: L.bg = bg
        L.extra.update({'name_en': 'Inside the Mirror\'s Mind', 'mirror': True, 'echo': True, 'followScenes': True,
                        'scenes': self.scenes, 'subtiles': self.subs, 'fakeLooks': self.fake_looks,
                        'timeLimit': 900, 'background': self.scenes[0].get('background', 'volcano')})
        return L


def run_solve(env, timeout=900):
    import subprocess
    e = dict(os.environ); e.update({k: str(v) for k, v in env.items()})
    r = subprocess.run([os.path.join(ROOT, 'tools', 'tests', 'run.sh'), 'level_solve', '--', 'assets/levels/mente_espejo.json'],
                       cwd=ROOT, env=e, capture_output=True, text=True, timeout=timeout)
    return r.stdout + r.stderr


ONLY = None


def check():
    """cada TRAMO (una escena = un trozo, de la costura de antes a la de después): (1) se cruza SIN DAÑO (NOHURT) y
    (2) no hay POZOS sin salida: se exploran sus casillas de pie y, desde la más baja de cada columna bajo el suelo de
    todos, se pide llegar a la costura de después. Devuelve los arreglos que hacen falta."""
    d = json.load(open(OUT, encoding='utf-8'))
    scenes = d['scenes']
    fills, despike = [], []
    for i, sc in enumerate(scenes):
        a, b = sc['col'], sc['col'] + sc['w'] - 1
        if ONLY and a not in ONLY: continue
        goal = scenes[i + 1]['col'] - 1 if i + 1 < len(scenes) else d['width'] - 2
        start = '%d,%d' % tuple(d['playerStart']) if i == 0 else '%d,%d' % (a - 2, FLOOR - 1)
        out = run_solve({'START': start, 'GOALCOL': goal, 'NOHURT': 1, 'VENTS': 1, 'BREAK': 1, 'MAXN': 40000})
        hurt_ok = '\nOK ' in '\n' + out or out.startswith('OK')
        # (cada casilla donde se puede estar de PIE — vacía, sin agua, con suelo sólido o plataforma debajo —, a cualquier
        #  altura, leída de las casillas: el explorador del resolvedor se quedaba corto — su descarte de estados corta
        #  caminos —; de cada tramo horizontal seguido a la misma altura, una sola)
        T = d['tiles']
        col = lambda c, r: SOLID_T.get(tid(T[r - 1][c - 1]), 'none') if 1 <= r <= d['height'] else 'solid'
        wet = lambda c, r: tid(T[r - 1][c - 1]) == 9 or (int(T[r - 1][c - 1]) >> 4) % 2 == 1
        stand = {(c, r) for c in range(a, b + 1) for r in range(2, d['height'])
                 if col(c, r) == 'none' and not wet(c, r) and col(c, r + 1) in ('solid', 'oneway')}
        cands = [(c, r) for (c, r) in sorted(stand) if (c - 1, r) not in stand or c == a]
        traps = []
        if cands:
            out2 = run_solve({'STARTS': ';'.join('%d,%d' % x for x in cands), 'GOALCOL': goal, 'VENTS': 1, 'BREAK': 1,
                              'MAXN': 25000})
            for ln in out2.splitlines():
                if ln.startswith('TRAMPA'):
                    c, r = map(int, ln.split()[1].split(',')); traps.append((c, r))
        print(f'  tramo {a:4d}-{b:4d} → {goal:4d}: sin daño {"sí" if hurt_ok else "NO"} · {len(cands)} sitios de pie probados, '
              f'sin salida: {traps or "ninguno"}')
        fills += traps
        if not hurt_ok: despike.append((a, b))
    return fills, despike


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--check', action='store_true', help='comprueba el nivel escrito (pozos, daño) y guarda los arreglos')
    ap.add_argument('--only', help='--check solo de los tramos que empiezan en esas columnas (a,b,…)')
    ap.add_argument('--write', action='store_true')
    ap.add_argument('--force', action='store_true')
    ap.add_argument('--seed', type=int, default=17)
    a = ap.parse_args()
    if a.check:
        global ONLY
        if a.only: ONLY = {int(x) for x in a.only.split(',')}
        fills, despike = check()
        fx = load_fixes()
        old_d = {(c0, c1): m for c0, c1, m in fx.get('despike', [])}
        for c0, c1 in despike:                          # (primero los de suelo; si no basta, todos)
            old_d[(c0, c1)] = 'all' if (c0, c1) in old_d else 'floor'
        fx['despike'] = [[c0, c1, m] for (c0, c1), m in sorted(old_d.items())]
        fx['fill'] = sorted(set(map(tuple, fx.get('fill', []))) | set(fills))
        json.dump(fx, open(FIXES, 'w'), indent=1)
        print(('arreglos nuevos: %d pozos, %d tramos con pinchos — vuelve a construir con --write --force y otra vez --check'
               % (len(fills), len(despike))) if fills or despike else 'TODO OK: sin pozos sin salida y todo se cruza sin daño')
        sys.exit(1 if fills or despike else 0)
    B = Build(a.seed)
    load = lambda n: json.load(open(os.path.join(LV, n + '.json'), encoding='utf-8'))
    pool = list(INSERTS)
    B.rng.shuffle(pool)
    for i, (isle, name, w) in enumerate(MAIN):
        d = load(name)
        sc, sr = d['playerStart']
        f = surface_under(d, sc, sr)
        c0 = max(2, sc - 2)
        col0 = len(B.cols) + 1
        if i == 0: B.start = [col0 + (sc - c0) + 1, sr + FLOOR - f]      # (la salida de su nivel; +1: el borde)
        B.add_piece(d, name, c0, min(w, d['width'] - c0), f, isle)
        B.tears_in(col0, w)
        if i < len(MAIN) - 1:
            B.add_seam()
            # una o dos incrustaciones de otros niveles, sin orden claro
            for _ in range(B.rng.choice((1, 1, 2))):
                for _try in range(30):
                    src = pool.pop() if pool else B.rng.choice(INSERTS)
                    dd = load(src)
                    iw = B.rng.randint(10, 13)
                    if dd['width'] < iw + 24: continue
                    ic0 = B.rng.randint(12, dd['width'] - iw - 8)
                    fl = common_surface(dd, ic0, ic0 + iw - 1)
                    if fl is None or fl - ABOVE < -10 or not walkable(dd, ic0, iw, fl): continue
                    B.add_piece(dd, src, ic0, iw, fl, 'incrustación')
                    B.add_seam(checkpoint=False)
                    break
    B.add_seam(checkpoint=False)
    B.oddities()
    L = B.finish()
    print(f'mente_espejo: {L.w} x {L.h}, {len(B.parts)} trozos, {len(L.entities)} entidades, {len(L.foliage)} decoraciones')
    for col0, w, name, isle, _ in B.parts:
        print(f'  col {col0 + 1:4d}  +{w:2d}  {isle:13s} {name}')
    print('  rarezas: ' + ', '.join(f'{k} {v}' for k, v in sorted(B.odd_count.items())))
    warn = L.check()
    if warn: print('  avisos: ' + '; '.join(warn[:12]) + (' …' if len(warn) > 12 else ''))
    if not a.write:
        print('(sin --write: no se escribe nada)')
        return
    if os.path.exists(OUT) and not a.force:
        sys.exit(f'{OUT} ya existe (puede llevar retoques del usuario): --force para rehacerlo')
    open(OUT, 'w', encoding='utf-8').write(L.to_json())
    print('escrito', os.path.relpath(OUT, ROOT))


if __name__ == '__main__':
    main()
