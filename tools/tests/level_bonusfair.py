#!/usr/bin/env python3
"""tools/tests/level_bonusfair.py — ¿es JUSTO el bonus? (2026-12-16, el usuario: «en todos los bonus el jugador y el
oponente aparecen en lugares opuestos y tienen que llegar a la zona; si uno aparece más cerca o su camino es más fácil,
es injusto y depende más de la suerte que de la habilidad»).

    tools/tests/run.sh bonusfair [VAR=valor ...] -- assets/levels/x.json [y.json ...]

El jugador sale de `playerStart`; el bot (src/story/BonusMatch.lua), de la columna EN ESPEJO
(ancho − columna + 1), en el suelo MÁS BAJO de esa columna (Level:findGround). Con varias zonas sólo hay una activa a
la vez y la primera es la más céntrica (PointAreas): esa es la que cuenta; las demás, de referencia. level_solve
cuenta las ACCIONES (0,1 s cada una) que necesita cada uno para ENTRAR en ella (ZONE=i), con la física de verdad. Injusto: si
uno tarda más de un 25 % (y más de 1,5 s) que el otro en llegar a alguna zona, o uno llega y el otro no (si no llega
ninguno, la zona está cerrada al empezar: el piso ON/OFF, una puerta; no cuenta). En paralelo.
"""
import json, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
sys.path.insert(0, os.path.dirname(__file__))
import level_watertraps as WT            # (los ids sólidos, leídos de los tiles)


def tid(r): return r % 16 + 16 * ((r >> 17) % 16)


def bot_start(d, solid, plat):
    T = d['tiles']; H, W = len(T), len(T[0])
    col = W - d['playerStart'][0] + 1
    for off in range(W):
        for c in ([col] if off == 0 else [col + off, col - off]):
            if not (1 <= c <= W): continue
            for r in range(H - 1, 1, -1):             # (de abajo arriba: el suelo más bajo, como findGround)
                cell, below = tid(T[r - 1][c - 1]), tid(T[r][c - 1]) if r < H else 1
                if cell not in solid and (below in solid or below in plat):
                    return (c, r)
    return None


def run(path, start, goal, envs, slot):
    env = dict(os.environ, FM_TEST_SLOT=str(90 + slot))
    cmd = ['bash', os.path.join(ROOT, 'tools/tests/run.sh'), 'level_solve', 'START=%d,%d' % start,
           'ZONE=%d' % goal] + envs + ['--', path]
    p = subprocess.run(cmd, cwd=ROOT, env=env, capture_output=True, text=True)
    m = re.search(r'^OK .* en (\d+) acciones', p.stdout, re.M)
    return int(m.group(1)) if m else None


def main():
    solid = WT.solid_ids()
    plat = {2, 10, 15, 43, 57, 58, 67, 68, 74}
    args = sys.argv[1:]
    envs = [a for a in args if '=' in a and not a.endswith('.json')]
    if not any(a.startswith('MAXN=') for a in envs): envs.append('MAXN=200000')
    if not any(a.startswith('GW=') for a in envs): envs.append('GW=24')          # (casi A*: el número de acciones es fiable)
    files = [a for a in args if a.endswith('.json')]
    if not files: print(__doc__); return 2
    bad = 0
    for f in files:
        d = json.load(open(os.path.join(ROOT, f)))
        ps = tuple(d['playerStart']); bs = bot_start(d, solid, plat)
        zones = [e for e in d['entities'] if e['type'] == 'pointarea']
        goals = []
        for z in zones:
            c2 = (z.get('props') or {}).get('corner') or {'col': z['col'], 'row': z['row']}
            goals.append(((z['col'] + c2['col']) // 2, max(z['row'], c2['row'])))      # (el centro, a la altura de los pies)
        jobs = [(ps, i + 1) for i in range(len(goals))] + [(bs, i + 1) for i in range(len(goals))]
        with ThreadPoolExecutor(max_workers=int(os.environ.get('FM_JOBS') or os.cpu_count() or 4)) as ex:
            res = list(ex.map(lambda a: run(f, a[1][0], a[1][1], envs, a[0] % 10), enumerate(jobs)))
        # (con varias zonas sólo hay UNA activa a la vez, y la PRIMERA es la más céntrica — PointAreas.order —: es la
        #  carrera desde la salida, la que tiene que ser justa; las demás se juegan desde donde esté cada uno, se
        #  muestran sólo de referencia)
        mid = len(d['tiles'][0]) / 2; first, bd = 0, None
        for i, z in enumerate(zones):
            c2 = (z.get('props') or {}).get('corner') or {'col': z['col'], 'row': z['row']}
            dd = abs((z['col'] + c2['col'] - 1) / 2 - mid)
            if bd is None or dd < bd - 1 / 64: first, bd = i, dd
        n = len(goals); unfair = []
        rows = []
        for i, g in enumerate(goals):
            a, b = res[i], res[n + i]
            rows.append('zona %d (%d,%d): jugador %s · bot %s' % (i + 1, g[0], g[1], '%.1f s' % (a / 10) if a else 'NO LLEGA',
                                                                 '%.1f s' % (b / 10) if b else 'NO LLEGA'))
            # (si NO LLEGA NINGUNO, la zona está cerrada al empezar — un piso ON/OFF, una puerta —: lo mismo para los
            #  dos, no es injusto; se avisa)
            if i != first: rows[-1] += ' (de referencia)'; continue
            if (not a) != (not b) or (a and b and abs(a - b) > 15 and max(a, b) > 1.25 * min(a, b)): unfair.append(i + 1)
        if unfair: bad += 1
        print('%s %-40s → jugador en %s, bot en %s · %s%s' % ('OK   ' if not unfair else 'FALLA', f, ps, bs, ' | '.join(rows),
              ('  ← INJUSTO: zona ' + ', '.join(map(str, unfair))) if unfair else ''))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
