#!/usr/bin/env python3
"""Decoraciones pequeñas (de subcelda) FLOTANDO (el usuario, 2026-12-21): las que no traen `sub` o están en la mitad de
arriba de una casilla con suelo justo debajo → a la mitad de abajo, sobre él. No toca las que cuelgan (`hang`), las que
no se apoyan en nada (`floats`), las antorchas (van en la pared) ni el plano de fondo. Solo cambia el `sub`, línea a línea
(el resto del archivo, igual). Se puede repetir: la segunda vez no encuentra nada.

    python3 tools/levelgen/fix_floating_deco.py [--apply]
"""
import glob, json, os, re, sys
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
WALL = {'torch'}


def small_types():
    """Las de subcelda, de la tabla generada (docs/reference: sale del registro del juego), menos las que no se apoyan"""
    ref = open(os.path.join(ROOT, 'docs/reference/decorations-and-modes.md'), encoding='utf-8').read()
    out = {m[1] for m in re.finditer(r'^\| `(\w+)` \|[^|]*\|[^|]*\| sub \|', ref, re.M)}
    for f in glob.glob(os.path.join(ROOT, 'src/world/decorations/types/*.lua')):
        s = open(f, encoding='utf-8').read()
        names = list(re.finditer(r"\bname\s*=\s*'(\w+)'", s))
        for i, m in enumerate(names):
            seg = s[m.end():names[i + 1].start() if i + 1 < len(names) else len(s)]
            if re.search(r'\b(hang|floats)\s*=\s*true', seg): out.discard(m[1])
    return out - WALL


def main():
    small, total = small_types(), 0
    files = glob.glob(os.path.join(ROOT, 'assets/levels/*.json')) + glob.glob(os.path.join(ROOT, 'assets/story/sets/*.json'))
    for p in sorted(files):
        text = open(p, encoding='utf-8').read(); d = json.loads(text); t = d.get('tiles')
        if not t: continue
        tid = lambda c, r: (t[r - 1][c - 1] & 15) + (t[r - 1][c - 1] >> 17) * 16 if 1 <= r <= len(t) and 1 <= c <= len(t[0]) else 1
        n = 0
        for f in d.get('foliage', []):
            if f['type'] not in small or f.get('plane') == 'bg': continue
            sub = f.get('sub')
            if sub in (3, 4) or tid(f['col'], f['row'] + 1) in (0, 9) or tid(f['col'], f['row']) not in (0, 9): continue
            old = json.dumps(f, ensure_ascii=False, separators=(',', ':'), sort_keys=True)
            f['sub'] = 3 if sub in (None, 1) else 4
            new = json.dumps(f, ensure_ascii=False, separators=(',', ':'), sort_keys=True)
            assert text.count(old) >= 1, (p, old)
            text = text.replace(old, new, 1); n += 1
        if n:
            assert json.loads(text) == d, p
            total += n; print('%-44s %d' % (os.path.relpath(p, ROOT), n))
            if '--apply' in sys.argv: open(p, 'w', encoding='utf-8').write(text)
    print('total', total)


if __name__ == '__main__': main()
