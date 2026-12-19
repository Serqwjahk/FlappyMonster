#!/usr/bin/env python3
"""tools/bosstest/analyze.py — read a boss balance test session (love . --bosstest) and write its report.

    python3 tools/bosstest/analyze.py                 # the latest session in the game's save folder
    python3 tools/bosstest/analyze.py <session dir>   # a given one
    python3 tools/bosstest/analyze.py --all           # every session, merged (the last attempt of each boss × difficulty wins)

Writes <session>/report.md (per attempt + scaling tables) and <session>/summary.csv (one row per attempt).
Format of the recordings: src/core/BossRecorder.lua; docs/testing/boss-balance-test.md.
"""
import csv
import gzip
import json
import os
import statistics
import sys
from collections import Counter, defaultdict

SAVE = os.path.expanduser('~/.local/share/love/FlappyMonster/bosstest')
DIFFS = ['easy', 'normal', 'hard', 'extreme', 'xtra']


def load(path):
    out = []
    opener = gzip.open if path.endswith('.gz') else open
    with opener(path, 'rt', encoding='utf-8') as f:
        for line in f:
            line = line.strip()
            if line:
                try:
                    out.append(json.loads(line))
                except json.JSONDecodeError:
                    pass
    return out


def fight_window(recs):
    """(start, end) of the fight in game time: first zone 'fight' → first 'cleared' (or the end)."""
    start = end = None
    for r in recs:
        if r['ev'] == 'zone':
            if r.get('st') == 'fight' and start is None:
                start = r['t']
            if r.get('st') == 'cleared' and start is not None and end is None:
                end = r['t']
    last = recs[-1]['t'] if recs else 0
    return start, end if end is not None else last


def analyze(path):
    recs = load(path)
    if not recs:
        return None
    meta = next((r for r in recs if r['ev'] == 'meta'), {})
    endr = next((r for r in recs if r['ev'] == 'end'), {})
    f0, f1 = fight_window(recs)
    fight = (f1 - f0) if f0 is not None else 0
    inF = (lambda t: f0 is not None and f0 <= t <= f1)
    A = {'file': meta.get('level'), 'diff': meta.get('diff'), 'n': meta.get('n'), 'outcome': endr.get('outcome') or 'crash',
         'meta_version': meta.get('version'), 'code_version': meta.get('codeVersion'),
         'fight_s': round(fight, 1), 'lives0': meta.get('lives'), 'playerHp': meta.get('playerHp'),
         'tries': endr.get('tries')}

    # ── the player: hits taken (outermost call only), deaths, by source and by the boss state that hit
    hits = [r for r in recs if r['ev'] in ('phit', 'phazard', 'pdie') and not r.get('nested') and r.get('took')]
    blocked = [r for r in recs if r['ev'] in ('phit', 'phazard') and not r.get('nested') and not r.get('took')]
    deaths = [r for r in recs if r['ev'] == 'death']
    A['hits_taken'] = len(hits)
    A['dmg_taken'] = sum(max(0, (r.get('hp0') or 0) - (0 if r.get('killed') else (r.get('hp1') or 0))) for r in hits)
    A['blocked_by_inv'] = len(blocked)
    A['deaths'] = len(deaths)
    src = Counter()
    by_state = Counter()
    for r in hits:
        key = f"{r.get('what')}/{r.get('part')}"
        src[key] += 1
        bs = r.get('bosses') or []
        if bs and r.get('what') in {b['type'] for b in bs}:
            b = next(b for b in bs if b['type'] == r.get('what'))
            by_state[f"{b['type']}:{b['st']}"] += 1
        elif bs:
            by_state[f"(minion/hazard while boss {bs[0]['st']})"] += 1
    A['hit_sources'] = dict(src.most_common())
    A['hits_by_boss_state'] = dict(by_state.most_common())
    A['death_sources'] = dict(Counter(f"{r.get('what')}/{r.get('part')}" for r in deaths).most_common())

    # ── the bosses: hits landed / refused, by kind, by state; time in each state; phases; openings
    bh = [r for r in recs if r['ev'] == 'bhit']
    land = [r for r in bh if r.get('ok')]
    A['boss_hits'] = len(land)
    A['boss_dmg'] = sum(max(0, (r.get('hp0') or 0) - (r.get('hp1') or 0)) for r in land)
    A['boss_hit_refused'] = len(bh) - len(land)
    A['boss_hit_kinds'] = dict(Counter(r.get('kind') for r in land))
    A['boss_hit_states'] = dict(Counter(f"{r.get('type')}:{r.get('st')}" for r in land).most_common())
    bsamp = [r for r in recs if r['ev'] == 'b' and inF(r['t'])]
    hpmax = {}
    for r in bsamp:
        hpmax[(r.get('id'), r.get('type'))] = r.get('hpMax')
    A['boss_hpMax'] = {f"{t}#{i}": h for (i, t), h in hpmax.items()}
    dt = 1 / (meta.get('sampleHz') or 30)
    st_time = defaultdict(float)
    phase_time = defaultdict(float)
    open_time = atk_time = vuln_time = fury_time = 0.0
    for r in bsamp:
        st_time[f"{r.get('type')}:{r.get('st')}"] += dt
        phase_time[r.get('phase')] += dt
        open_time += dt if r.get('open') else 0
        atk_time += dt if r.get('atk') else 0
        vuln_time += dt if (r.get('vuln') and (r.get('inv') or 0) <= 0) else 0
        fury_time += dt if r.get('fury') else 0
    A['boss_state_time'] = {k: round(v, 1) for k, v in sorted(st_time.items(), key=lambda kv: -kv[1])}
    A['phase_time'] = {str(k): round(v, 1) for k, v in sorted(phase_time.items(), key=lambda kv: str(kv[0]))}
    A['open_s'], A['attack_s'], A['hittable_s'], A['fury_s'] = round(open_time, 1), round(atk_time, 1), round(vuln_time, 1), round(fury_time, 1)
    # openings: entries into an 'open' state (b samples) vs hits landed while open
    opens = 0
    prev = {}
    for r in bsamp:
        k = r.get('id')
        if r.get('open') and not prev.get(k):
            opens += 1
        prev[k] = r.get('open')
    # (a boss that never reports `open` — no OPENINGS table — but is hittable only part of the time: its hittable spells
    #  are its openings; D2 of docs/design/boss-balance-2026-12-r2.md)
    A['open_src'] = 'open'
    if opens == 0 and bsamp and vuln_time / max(dt, len(bsamp) * dt) < 0.6:
        A['open_src'] = 'vuln'
        prev = {}
        for r in bsamp:
            k = r.get('id')
            v = r.get('vuln') and (r.get('inv') or 0) <= 0
            if v and not prev.get(k):
                opens += 1
            prev[k] = v
        A['open_s'] = round(vuln_time, 1)
    A['openings'] = opens
    A['hits_in_openings'] = sum(1 for r in land if (r.get('open') if A['open_src'] == 'open' else r.get('vuln')))
    # hits taken per boss phase (phase at the moment: nearest previous b sample)
    phase_at = []
    for r in bsamp:
        phase_at.append((r['t'], r.get('phase')))

    def phase_of(t):
        p = None
        for tt, ph in phase_at:
            if tt > t:
                break
            p = ph
        return p
    A['hits_taken_by_phase'] = dict(Counter(str(phase_of(r['t'])) for r in hits))
    A['boss_hits_by_phase'] = dict(Counter(str(phase_of(r['t'])) for r in land))

    # ── minions: what spawned, how many, what hurt
    sp = [r for r in recs if r['ev'] == 'spawn' and not r.get('boss')]
    A['minions'] = dict(Counter(r.get('type') for r in sp if r.get('of') or r.get('cat') == 'Enemigos'))
    A['other_in_zone'] = dict(Counter(r.get('type') for r in sp if not (r.get('of') or r.get('cat') == 'Enemigos')))

    # ── the food / lives director
    A['need_events'] = dict(Counter(r.get('need') for r in recs if r['ev'] == 'need'))
    drops = [r for r in recs if r['ev'] == 'drop']
    A['drops'] = dict(Counter(f"{r.get('kind')}{'' if r.get('ok') else '(failed)'}" for r in drops))
    A['heals'] = sum(1 for r in recs if r['ev'] == 'heal')
    A['lives_gained'] = sum(1 for r in recs if r['ev'] == 'life')

    # ── the player's play: inputs, air time, ground pounds, distance to the boss
    ins = [r for r in recs if r['ev'] == 'in' and r.get('d') == 1 and inF(r['t'])]
    A['presses'] = dict(Counter(r.get('a') for r in ins))
    ps = [r for r in recs if r['ev'] == 'p' and inF(r['t'])]
    if ps:
        A['air_pct'] = round(100 * sum(1 for r in ps if not r.get('g')) / len(ps))
        gp = 0
        last = None
        for r in ps:
            if r.get('gp') and not last:
                gp += 1
            last = r.get('gp')
        A['ground_pounds'] = gp
        # mean distance to the nearest live boss (tiles)
        bpos = defaultdict(list)
        for r in bsamp:
            bpos[round(r['t'], 2)].append((r.get('x') or 0, r.get('y') or 0))
        ds = []
        for r in ps:
            bb = bpos.get(round(r['t'], 2))
            if bb:
                ds.append(min(((r['x'] - x) ** 2 + (r['y'] - y) ** 2) ** 0.5 for x, y in bb) / 64)
        A['mean_dist_tiles'] = round(statistics.mean(ds), 1) if ds else None
        A['hp_time'] = dict(Counter(str(r.get('hp')) for r in ps))
        A['hp_time'] = {k: round(v * dt, 1) for k, v in sorted(A['hp_time'].items())}
    mins = max(fight / 60, 1e-6)
    A['dmg_taken_per_min'] = round(A['dmg_taken'] / mins, 2) if fight else None
    A['boss_dmg_per_min'] = round(A['boss_dmg'] / mins, 2) if fight else None
    return A


def latest_session():
    if not os.path.isdir(SAVE):
        return None
    ds = sorted(d for d in os.listdir(SAVE) if os.path.isdir(os.path.join(SAVE, d)))
    return os.path.join(SAVE, ds[-1]) if ds else None


def main():
    args = sys.argv[1:]
    if args and args[0] == '--all':
        sessions = [os.path.join(SAVE, d) for d in sorted(os.listdir(SAVE))]
        out_dir = SAVE
    else:
        s = args[0] if args else latest_session()
        if not s:
            sys.exit('no session found in ' + SAVE)
        sessions, out_dir = [s], s
    rows = {}
    order = []
    ranks = {}                  # (file, diff) → which attempt with that boss it was (1 = first contact; D2)
    for s in sessions:
        sess = json.load(open(os.path.join(s, 'session.json'))) if os.path.exists(os.path.join(s, 'session.json')) else {}
        for p in sess.get('plan', []):
            if p['file'] not in order:
                order.append(p['file'])
            if p.get('rank'):
                ranks[(p['file'], p['diff'])] = p['rank']
        for f in sorted(os.listdir(s)):
            # .jsonl sin su .gz = un intento que no terminó (el juego se cerró o se colgó)
            if f.endswith('.jsonl.gz') or (f.endswith('.jsonl') and not os.path.exists(os.path.join(s, f + '.gz'))):
                A = analyze(os.path.join(s, f))
                if A and A['outcome'] not in (None, 'closed') and A['fight_s'] > 0:
                    A['rank'] = ranks.get((A['file'], A['diff']))
                    rows[(A['file'], A['diff'])] = A
    if not rows:
        sys.exit('no attempts with a fight')
    tier = {f: i for i, f in enumerate(order)}
    keys = sorted(rows, key=lambda k: (tier.get(k[0], 999), DIFFS.index(k[1]) if k[1] in DIFFS else 9))

    # CSV
    flat = ['file', 'diff', 'rank', 'outcome', 'fight_s', 'lives0', 'playerHp', 'deaths', 'hits_taken', 'dmg_taken',
            'dmg_taken_per_min', 'blocked_by_inv', 'boss_hits', 'boss_dmg', 'boss_dmg_per_min', 'boss_hit_refused',
            'openings', 'open_src', 'hits_in_openings', 'open_s', 'attack_s', 'hittable_s', 'fury_s', 'heals', 'lives_gained',
            'air_pct', 'ground_pounds', 'mean_dist_tiles']
    with open(os.path.join(out_dir, 'summary.csv'), 'w', newline='') as f:
        w = csv.writer(f)
        w.writerow(flat)
        for k in keys:
            w.writerow([rows[k].get(c) for c in flat])

    # Markdown
    L = ['# Boss balance test — report', '']
    # (the code that ran: a session started before a release records the old code — round 2 ran 0.5.299 saying 0.5.300)
    vers = sorted({(A.get('meta_version'), A.get('code_version')) for A in rows.values()}, key=str)
    for v, c in vers:
        if c and v and c != v:
            L.append(f'**WARNING:** attempts recorded with code {c} while version.txt said {v}: the game was not restarted.')
            L.append('')
    L.append('## Scaling (one row per boss, story order)')
    L.append('')
    L.append('Cells: outcome · fight s · deaths · damage taken per minute; ¹ = the first attempt with that boss (learning)')
    L.append('')
    L.append('| Boss level | ' + ' | '.join(DIFFS) + ' |')
    L.append('|---|' + '---|' * len(DIFFS))
    for f in order:
        cells = []
        for d in DIFFS:
            A = rows.get((f, d))
            first = '¹' if A and A.get('rank') == 1 else ''
            cells.append('—' if not A else f"{A['outcome']}{first} · {A['fight_s']:.0f}s · {A['deaths']}✝ · {A['dmg_taken_per_min']}/min")
        if any(c != '—' for c in cells):
            L.append(f'| {f} | ' + ' | '.join(cells) + ' |')
    L.append('')
    # inversions: a later boss easier than an earlier one at the same difficulty (by damage taken per minute)
    L.append('## Possible tier inversions (same difficulty, later boss hurts less per minute than an earlier one)')
    L.append('')
    for d in DIFFS:
        seq = [(f, rows[(f, d)]) for f in order if (f, d) in rows and rows[(f, d)]['dmg_taken_per_min'] is not None]
        best = None
        for f, A in seq:
            if best and A['dmg_taken_per_min'] < best[1]['dmg_taken_per_min'] * 0.6:
                L.append(f"- {d}: {f} ({A['dmg_taken_per_min']}/min) < {best[0]} ({best[1]['dmg_taken_per_min']}/min)")
            if not best or A['dmg_taken_per_min'] > best[1]['dmg_taken_per_min']:
                best = (f, A)
    L.append('')
    L.append('## Every attempt')
    for k in keys:
        A = rows[k]
        L.append('')
        L.append(f"### {A['file']} · {A['diff']} → {A['outcome']}")
        L.append('')
        for key, v in A.items():
            if key in ('file', 'diff', 'outcome'):
                continue
            L.append(f'- **{key}**: {json.dumps(v, ensure_ascii=False) if isinstance(v, (dict, list)) else v}')
    open(os.path.join(out_dir, 'report.md'), 'w').write('\n'.join(L) + '\n')
    print(os.path.join(out_dir, 'report.md'))
    print(os.path.join(out_dir, 'summary.csv'))


if __name__ == '__main__':
    main()
