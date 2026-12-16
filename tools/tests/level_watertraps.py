#!/usr/bin/env python3
"""tools/tests/level_watertraps.py — ¿hay POZOS TRAMPA? (2026-12-16, el usuario: «dejas huecos enormes de agua por los que,
una vez dentro, es imposible salir... te quedarías ahí atorado hasta morir ahogado»). El monstruo NO NADA: se hunde y
solo sale con su doble salto, corrientes de burbujas y trampolines.

    tools/tests/run.sh watertraps [VAR=valor ...] -- assets/levels/x.json [y.json ...]

Para cada masa de agua quieta del nivel (casillas de agua o encharcadas; las inundaciones no), deja al jugador en el
FONDO de una de cada 4 columnas y pregunta a level_solve (GOALDRY=1: la meta es estar de pie en suelo seco, con la
física de verdad, las corrientes y los trampolines) si sale. Las que no salen son trampas. En paralelo (FM_JOBS).
VAR=valor pasa a cada level_solve (MAXN=, DOORS=, BREAK=1...). Sale con 0 si no hay ninguna.
"""
import json, os, re, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
STEP = int(os.environ.get('WT_STEP', '4'))


def tid(r): return r % 16 + 16 * ((r >> 17) % 16)


SOLID = None


def solid_ids():
    """Los ids de tile con choque sólido (de src/world/tiles/types/*.lua: collision = 'solid')"""
    out = set()
    tdir = os.path.join(ROOT, 'src/world/tiles/types')
    for f in os.listdir(tdir):
        txt = open(os.path.join(tdir, f), encoding='utf-8').read()
        for m in re.finditer(r"id = (\d+)[^\n]*\n?[^{}]*?collision = '(\w+)'", txt):
            if m.group(2) == 'solid': out.add(int(m.group(1)))
        m = re.search(r"def\((\d+),[^)]*\)", txt)
    return out


def starts(path):
    d = json.load(open(os.path.join(ROOT, path)))
    T = d['tiles']; H, W = len(T), len(T[0])
    wet = lambda c, r: 0 <= r < H and 0 <= c < W and tid(T[r][c]) not in SOLID and (tid(T[r][c]) == 9 or (T[r][c] & 16))   # (un bloque encharcado no es agua)
    seen, out = set(), []
    for r in range(H):
        for c in range(W):
            if wet(c, r) and (c, r) not in seen:
                reg, st = [], [(c, r)]; seen.add((c, r))
                while st:
                    x, y = st.pop(); reg.append((x, y))
                    for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                        if wet(nx, ny) and (nx, ny) not in seen: seen.add((nx, ny)); st.append((nx, ny))
                bottom = {}
                for x, y in reg:
                    if tid(T[y + 1][x]) in SOLID if y + 1 < H else True:
                        if x not in bottom or y > bottom[x]: bottom[x] = y
                cols = sorted(bottom)
                for i, x in enumerate(cols):
                    if i % STEP == 0 or i == len(cols) - 1:
                        out.append((x + 1, bottom[x] + 1))
    return out


def run(path, start, envs, slot):
    env = dict(os.environ, FM_TEST_SLOT=str(80 + slot))
    cmd = ['bash', os.path.join(ROOT, 'tools/tests/run.sh'), 'level_solve', 'GOALDRY=1', 'START=%d,%d' % start] + envs + ['--', path]
    p = subprocess.run(cmd, cwd=ROOT, env=env, capture_output=True, text=True)
    return start, any(l.startswith('OK') for l in p.stdout.splitlines())


def main():
    global SOLID
    SOLID = solid_ids()
    args = sys.argv[1:]
    envs = [a for a in args if '=' in a and not a.endswith('.json')]
    if not any(a.startswith('MAXN=') for a in envs): envs.append('MAXN=4000')
    files = [a for a in args if a.endswith('.json')]
    if not files: print(__doc__); return 2
    jobs = int(os.environ.get('FM_JOBS') or os.cpu_count() or 4)
    bad = 0
    for f in files:
        st = starts(f); t0 = time.time()
        with ThreadPoolExecutor(max_workers=jobs) as ex:
            res = list(ex.map(lambda a: run(f, a[1], envs, a[0] % 40), enumerate(st)))
        traps = [s for s, ok in res if not ok]
        if traps: bad += 1
        print('%s %-40s → %d fondos de agua probados, %d sin salida%s (%.0f s)' % ('OK   ' if not traps else 'FALLA', f, len(st),
              len(traps), (': ' + ' '.join('(%d,%d)' % t for t in traps)) if traps else '', time.time() - t0))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
