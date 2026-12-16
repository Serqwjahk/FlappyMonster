#!/usr/bin/env python3
"""tools/tests/level_explore.py — ¿se llega a TODO? (estrellas, vidas, enemigos, puntos de control) EN PARALELO.

    tools/tests/run.sh explore [VAR=valor ...] -- assets/levels/x.json [y.json ...]

Lanza `level_solve EXPLORE=1` a la vez desde el INICIO y desde CADA PUNTO DE CONTROL del nivel (un proceso por punto,
cada uno con su presupuesto MAXN), y junta lo alcanzado: algo es alcanzable si lo alcanza alguno (los puntos de control
se alcanzan desde el inicio: si uno no, sale en la lista). Antes, un solo EXPLORE desde el inicio gastaba todo el
presupuesto cerca de la salida y el final del nivel quedaba "fuera de alcance" por falta de tiempo; y había que lanzar
los tramos a mano, uno detrás de otro.

VAR=valor pasa a cada level_solve (MAXN=, BREAK=1, DOORS=, VENTS=1, WALK=1...). FM_JOBS = cuántos a la vez (por
defecto, los núcleos). Cada proceso PARA en cuanto ha alcanzado todo lo de su tramo (de su punto al siguiente: TCOL0 / TCOL1 de
level_solve); lo que alcance de más también cuenta.
Sale con 0 si todo es alcanzable.
"""
import json, os, re, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))


def starts(path):
    """El inicio y los puntos de control, por columna; cada uno con su TRAMO (hasta la columna del siguiente): para
    PARAR, cada proceso solo tiene que alcanzar lo de su tramo (lo de detrás lo cubre el anterior)"""
    d = json.load(open(os.path.join(ROOT, path)))
    pts = [tuple(d['playerStart'])] + sorted((e['col'], e['row']) for e in d.get('entities', []) if e['type'] == 'checkpoint')
    out = []
    for i, p in enumerate(pts):
        c0 = -10 ** 6 if i == 0 else p[0]
        c1 = pts[i + 1][0] if i + 1 < len(pts) else 10 ** 6
        out.append((p, c0, c1))
    return out


def run(path, spec, envs, slot):
    start, c0, c1 = spec
    env = dict(os.environ, FM_TEST_SLOT=str(60 + slot))
    cmd = (['bash', os.path.join(ROOT, 'tools/tests/run.sh'), 'level_solve', 'EXPLORE=1', 'START=%d,%d' % start,
            'TCOL0=%d' % c0, 'TCOL1=%d' % c1] + envs + ['--', path])
    t0 = time.time()
    p = subprocess.run(cmd, cwd=ROOT, env=env, capture_output=True, text=True)
    line = [l for l in p.stdout.splitlines() if l.startswith('EXPLORE')]
    if not line:
        return start, None, None, time.time() - t0, p.stdout[-600:] + p.stderr[-600:]
    m = re.search(r'(\d+) estados\. Fuera de alcance: ?(.*)$', line[-1])
    miss = set(m.group(2).split()) if m and m.group(2).strip() else set()
    total = re.search(r'(\d+)/(\d+) entidades', line[-1])
    return start, miss, int(m.group(1)) if m else 0, time.time() - t0, total.group(2) if total else '?'


def main():
    args = sys.argv[1:]
    envs = [a for a in args if '=' in a and not a.endswith('.json')]
    files = [a for a in args if a.endswith('.json')]
    if not files:
        print(__doc__); return 2
    jobs = int(os.environ.get('FM_JOBS') or os.cpu_count() or 4)
    bad = 0
    for f in files:
        st = starts(f)
        t0 = time.time()
        with ThreadPoolExecutor(max_workers=jobs) as ex:
            res = list(ex.map(lambda a: run(f, a[1], envs, a[0]), enumerate(st)))
        miss_all, total = None, '?'
        for start, miss, n, secs, info in res:
            if miss is None:
                print('  desde %s: ERROR\n%s' % (start, info)); bad += 1; continue
            total = info
            print('  desde (%d,%d): %d estados, %.0f s, sin alcanzar %d' % (start[0], start[1], n, secs, len(miss)))
            miss_all = miss if miss_all is None else miss_all & miss
        if miss_all is None:
            continue
        ok = not miss_all
        if not ok: bad += 1
        print('%s %-40s → %s de %s alcanzables desde algún punto (%d procesos a la vez, %.0f s)%s' % (
            'OK   ' if ok else 'FALLA', f, int(total) - len(miss_all) if total != '?' else '?', total, len(st),
            time.time() - t0, '' if ok else '; fuera de alcance: ' + ' '.join(sorted(miss_all))))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
