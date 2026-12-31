#!/usr/bin/env python3
# tools/tests/changed.py — elige las pruebas de la batería que tocan según los ARCHIVOS QUE HAN CAMBIADO.
#
#   tools/tests/run.sh changed [--list]    lo cambiado frente a lo publicado (origin/master), también sin confirmar
#   tools/tests/run.sh release [--list]    lo mismo + el grupo fijo (@fijas): antes de publicar
#   --list = decir cuáles y por qué, sin pasarlas · --base <commit> = comparar con ese · --files a b c = como si fueran esos
#   tools/tests/run.sh battery_rules       comprueba las reglas y casos conocidos (va en la batería)
#
# Las reglas, a mano: tools/tests/changes.txt. Lo que sale solo (qué nombra a una entidad, qué nivel la lleva, quién usa un
# módulo): aquí. Ante la duda, la batería ENTERA: un archivo del juego sin regla no se queda sin pruebas.
import fnmatch, functools, glob, os, re, subprocess, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
RULES = os.path.join(ROOT, 'tools/tests/changes.txt')
TYPES = 'src/world/entities/types/'
FEW = 6                         # (`@usan`: hasta cuántas entidades son «unas pocas»)
ROOTS = ('src/', 'assets/', 'server/', 'libs/', 'tools/', 'docs/')
NO_AUTO = {'perf', 'project_check', 'docs_reference'}   # (nombran a todo: solo por su regla)


@functools.lru_cache(None)
def read(path):
    try:
        with open(os.path.join(ROOT, path), encoding='utf-8', errors='replace') as f:
            return f.read()
    except OSError:
        return ''


def load_rules():
    groups, rules = {}, []
    for line in read('tools/tests/changes.txt').splitlines():
        line = line.strip()
        if not line or line.startswith('#'):
            continue
        if line.startswith('@'):
            k, v = line.split('=', 1)
            groups[k.strip()] = v.split()
        else:
            k, v = line.split(' : ', 1)
            rules.append((k.strip(), v.split()))
    return groups, rules


def git(*a):
    r = subprocess.run(['git', '-c', 'core.fileMode=false', '-c', 'core.quotePath=false', *a], cwd=ROOT,
                       capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(f'git {" ".join(a)}: {r.stderr.strip()}')
    return r.stdout


# Un cambio que solo toca UNA cosa sabida de un archivo compartido no pide la batería entera: `archivo@nombre` en las reglas
ONLY = {
    'src/network/Protocol.lua': ('version', re.compile(r'^\s*(P\.VERSION\s*=.*|--.*)?$')),
    'src/world/entities/Entities.lua': ('lista', re.compile(r"^\s*(local TYPES = \{ *)?('\w+/\w+'[, }]*)+\s*(--.*)?$|^\s*(--.*)?$")),
}


def narrowed(path, base):
    if path not in ONLY:
        return path
    name, ok = ONLY[path]
    lines = [l[1:] for l in git('diff', '-U0', base, '--', path).splitlines() if re.match(r'^[-+](?![-+]{2} )', l)]
    return f'{path}@{name}' if lines and all(ok.match(l) for l in lines) else path


def changed_files(base):
    out = set(git('diff', '--name-only', '--no-renames', base).splitlines())
    # (los sin seguimiento de la raíz son del usuario; las copias zz_tmp_ son de otras pruebas en marcha)
    out |= {f for f in git('ls-files', '--others', '--exclude-standard').splitlines() if f.startswith(ROOTS)}
    return sorted(narrowed(f, base) for f in out if f and '/zz_tmp_' not in f)


# ── quién usa a quién ─────────────────────────────────────────────────────────
@functools.lru_cache(None)
def lua_files():
    # (server/published es la copia que reparte el servidor: no cuenta)
    return [os.path.relpath(f, ROOT) for g in ('src/**/*.lua', 'server/*.lua') for f in glob.glob(f'{ROOT}/{g}', recursive=True)] + ['game.lua']


@functools.lru_cache(None)
def code(path):                 # (sin comentarios: nombrar un módulo en uno no es usarlo)
    return re.sub(r'--.*', '', read(path))


def names_module(text, path):
    return re.search(re.escape(path[:-4]) + r'(?![\w/])', text) is not None


@functools.lru_cache(None)
def users(path):
    return [f for f in lua_files() if f != path and names_module(code(f), path)]


@functools.lru_cache(None)
def listed():
    return set(re.findall(r"'(\w+/\w+)'", read('src/world/entities/Entities.lua').split('local TYPES', 1)[-1]))


# Las entidades de un archivo: { id → categoría }; None = no es de unas pocas entidades
def entities_of(path, seen=()):
    if path in seen:
        return {}
    if path.startswith(TYPES) and path[len(TYPES):-4] in listed():
        cat = path.split('/')[4]
        ids = set(re.findall(r"\bname *= *'([a-z_0-9]+)' *,\s*label", read(path))) | {os.path.basename(path)[:-4]}
        return {i: cat for i in ids}
    by = users(path)
    if not by or (not path.startswith(TYPES) and len(by) > FEW):
        return None
    out = {}
    for u in by:
        if not u.startswith((TYPES, 'src/world/entities/base/', 'src/world/systems/')):
            return None
        e = entities_of(u, seen + (path,))
        if e is None:
            return None
        out.update(e)
    return out


@functools.lru_cache(None)
def harness_text(h):
    return '\n'.join(read(os.path.relpath(f, ROOT)) for f in glob.glob(f'{ROOT}/tools/tests/{h}/*.lua')
                     + glob.glob(f'{ROOT}/tools/tests/{h}/cases/*.lua'))


def harness(t):
    return t.split()[0]


def levels_of(t):
    return re.findall(r'[\w./-]+/[\w-]+\.json', t)


class Pick:
    def __init__(self, tests):
        self.tests, self.why, self.notes = list(tests), {}, []     # (copia: `cost` le añade pruebas que no están en la lista)
        self.groups, self.rules = load_rules()
        self.files = 0

    def add(self, t, why):
        self.why.setdefault(t, why)

    def cost(self, what, why):
        """¿Va a 60 en una consola? Lo que cuesta ese nivel o esa entidad (level_cost): no está en battery.txt, sale de lo que cambia."""
        t = f'level_cost {what}'
        if t not in self.tests:
            self.tests.append(t)
        self.add(t, why)

    def words(self, words):
        for w in words:
            if w in self.groups:
                yield from self.words(self.groups[w])
            else:
                yield w

    def match(self, word):
        if word == '*':
            return list(self.tests)
        name, _, text = word.partition(':')
        return [t for t in self.tests if fnmatch.fnmatchcase(harness(t), name) and all(x in t for x in text.split('+'))]

    def take(self, words, why):
        for w in self.words(words):
            if w != '-':
                for t in self.match(w):
                    self.add(t, why)

    def entity(self, i, cat, why):
        quoted = re.compile(rf"""['"/]{re.escape(i)}['"]""")
        inlevel = re.compile(rf'"type"\s*:\s*"{re.escape(i)}(_(up|down|left|right))?"')
        for t in self.tests:
            h = harness(t)
            if h in NO_AUTO:
                continue
            if h == 'level_solve' and cat not in ('mechanisms', 'traps', 'items'):
                continue
            if h == f'{i}_rules' or re.search(rf'(?<![a-z]){re.escape(i)}(?![a-z])', t) or (h != 'level_solve' and quoted.search(harness_text(h))) \
                    or any(inlevel.search(read(l)) for l in levels_of(t)):
                self.add(t, f'{why} → {i}')

    def file(self, f):
        self.files += 1
        path = f.split('@')[0]
        stem = os.path.basename(path).rsplit('.', 1)[0]
        rule = next((r for r in self.rules if fnmatch.fnmatchcase(f, r[0])), None)
        ents = None
        # lo que sale solo
        if path.startswith(TYPES):
            ents = entities_of(path)
            if ents is None:
                self.take(['*'], f'{f} (no se sabe de qué entidad es)')
                return
        elif rule and '@usan' in rule[1]:
            ents = entities_of(path)
        elif path.startswith('assets/images/'):
            ids = {x.split('/')[1] for x in listed()}
            cats = {x.split('/')[1]: x.split('/')[0] for x in listed()}
            ents = {p: cats[p] for p in path[:-4].split('/')[2:] if p in ids}
        for i, cat in (ents or {}).items():
            self.entity(i, cat, f)
            if path.startswith(TYPES) and cat in ('enemies', 'traps') and os.path.exists(os.path.join(ROOT, path)):
                self.cost(f'ENT={i}', f'{f} → {i}')
        if path.startswith('assets/enemies/') and path.endswith('.json') and stem != 'index' and os.path.exists(os.path.join(ROOT, path)):
            self.cost(f'ENT={stem}', f)
        if path.startswith('assets/levels/') and path.endswith('.json') and os.path.exists(os.path.join(ROOT, path)):
            self.cost(f'-- {path}', f)
        if path.startswith('src/') and '@' not in f:
            for t in self.tests:
                if harness(t) not in NO_AUTO and names_module(harness_text(harness(t)), path):
                    self.add(t, f'{f} (lo usa el arnés)')
        if path.endswith('.json') and ('levels/' in path or 'arenas/' in path or path.startswith('tools/tests/')):
            got = [t for t in self.tests if path in t]
            for t in got + [t for t in self.tests if harness(t) not in NO_AUTO and re.search(rf"\b{re.escape(stem)}\b", harness_text(harness(t)))]:
                self.add(t, f)
            if path.startswith('assets/levels/') and not any(harness(t) == 'level_solve' for t in got) and os.path.exists(os.path.join(ROOT, path)):
                self.notes.append(f'{stem}: la batería no lo resuelve; a mano: tools/tests/run.sh level_solve -- {path}')
        if path.startswith('tools/tests/lib/'):
            for t in self.tests:
                if f'lib/{stem}' in harness_text(harness(t)):
                    self.add(t, f)
        elif path.startswith('tools/tests/') and path.count('/') > 2:
            self.take([path.split('/')[2]], f)
        # su línea en changes.txt
        if rule is None:
            self.take(['*'], f'{f} (sin regla en tools/tests/changes.txt)')
        elif '@usan' in rule[1]:
            if ents is None:
                self.take([w for w in rule[1] if w != '@usan'], f'{f} (compartido)')
        else:
            self.take(rule[1], f)


def select(tests, files, release=False):
    p = Pick(tests)
    for f in files:
        p.file(f)
    p.take(['@siempre'], 'siempre')
    if release:
        p.take(['@fijas'], 'grupo fijo de publicar')
    return p


def show(p, times=None):
    n = len(p.why)
    print(f'════ {p.files} archivos cambiados → {n} de {len(p.tests)} pruebas')
    by = {}
    for t in p.tests:
        if t in p.why:
            by.setdefault(p.why[t], []).append(t)
    for why, ts in by.items():
        hs = {}
        for t in ts:
            hs[harness(t)] = hs.get(harness(t), 0) + 1
        print(f'  {why}: ' + ', '.join(h if k == 1 else f'{h} ×{k}' for h, k in hs.items()))
    for x in p.notes:
        print(f'  (ojo) {x}')


# ── las reglas, comprobadas (run.sh battery_rules) ────────────────────────────
def check(tests):
    fails = 0

    def ck(ok, name, text):
        nonlocal fails
        fails += not ok
        print(f'{"OK   " if ok else "FALLA"} {name}: {text}')
    p = Pick(tests)
    words = {w for g in p.groups.values() for w in g} | {w for _, r in p.rules for w in r}
    stale = sorted(w for w in words if w not in ('*', '-', '@usan') and (w not in p.groups if w.startswith('@') else not p.match(w)))
    ck(not stale, 'pruebas_existen', f'lo que nombra changes.txt y no hay en la batería: {" ".join(stale) or "nada"}')
    repo = git('ls-files').splitlines()
    names = repo + git('ls-files', '--others', '--exclude-standard').splitlines() + [f'{k}@{v[0]}' for k, v in ONLY.items()]
    dead = [k for k, _ in p.rules if not k.startswith('.') and not any(fnmatch.fnmatchcase(f, k) for f in names)]
    ck(not dead, 'rutas_existen', f'reglas que no encajan con ningún archivo: {" ".join(dead) or "ninguna"}')
    bare = [f for f in repo if f.startswith(('src/', 'server/', 'assets/', 'libs/')) and not any(fnmatch.fnmatchcase(f, k) for k, _ in p.rules)]
    ck(not bare, 'todo_con_regla', f'archivos del juego sin regla (pedirían la batería entera): {len(bare)} {" ".join(bare[:5])}')

    def case(name, files, yes=(), no=(), full=None, rel=False):
        s = select(tests, files, rel)
        got = list(s.why)
        miss = [w for w in yes if not any(w in t for t in got)]
        extra = [w for w in no if any(w in t for t in got)]
        good = not miss and not extra and (full is None or full == (len(got) == len(tests)))
        ck(good, name, f'{len(got)} de {len(tests)}' + (f'; faltan {miss}' if miss else '') + (f'; sobran {extra}' if extra else ''))
    A = 'src/world/entities/types/bosses/'
    case('un_jefe', [A + 'armatoste_duel.lua', 'src/world/systems/Barrage.lua', 'src/network/Protocol.lua@version', 'version.txt'],
         ('armatoste_rules', 'oceano_armatoste.json BOTS=7', 'flappy_finale'), ('level_solve', 'puzzle_rules', 'editor_open'), False)
    case('un_mecanismo', ['src/world/entities/types/mechanisms/crusher.lua'], ('level_solve', 'puzzle_rules', 'mechanics'), ('online_flappy',), False)
    case('un_enemigo', ['src/world/entities/types/enemies/mortar.lua'], ('mechanics', 'level_cost ENT=mortar'), ('level_solve',), False)
    case('un_nivel', ['assets/levels/gummy_polizon.json'], ('-- assets/levels/gummy_polizon.json', 'bot_nav', 'level_cost -- assets/levels/gummy_polizon.json'), ('prensa_abandonada', 'armatoste_rules'), False)
    case('compartido', ['src/player/PlayerAdventure.lua'], full=True)
    case('red', ['src/network/Protocol.lua'], full=True)
    case('base', ['src/world/entities/base/Entity.lua'], full=True)
    case('sin_regla', ['src/algo_nuevo/Cosa.lua'], full=True)
    case('documentos', ['docs/README.md'], ('project_check', 'docs_reference'), ('mechanics', 'menu_flow'), False)
    case('publicar', ['docs/README.md'], ('startup_intro', 'story_flow', 'online_smoke'), ('level_solve', 'mechanics'), False, True)
    rerun_check(ck)
    print('TODO OK' if not fails else f'FALLAN {fails}')
    return 1 if fails else 0


# La repetición de battery.py, con pruebas de mentira: una que falla solo la primera vez, una que falla siempre y muchas a la vez
def rerun_check(ck):
    import contextlib, io, tempfile
    import battery as b
    with tempfile.TemporaryDirectory() as d:
        run = os.path.join(d, 'run.sh')
        with open(run, 'w') as f:
            f.write(f'echo x >> {d}/$1; [ "$1" = bien ] && exit 0\n[ "$1" = a_ratos ] && [ $(wc -l < {d}/$1) -gt 1 ]\n')
        old = b.RUN, b.STATUS, b.CACHE, b.UNSTABLE, b.TMP
        b.RUN, b.STATUS, b.CACHE, b.UNSTABLE, b.TMP = run, f'{d}/st.json', f'{d}/times.json', f'{d}/unstable.json', d

        def go(tests):
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                rc = b.Battery(tests, [], 2).run()
            return rc, out.getvalue()

        def times(t):
            return len(read_now(f'{d}/{t}').splitlines())
        try:
            rc, out = go(['bien', 'a_ratos'])
            ck(rc == 0 and 'INESTABLES (1): a_ratos' in out and times('a_ratos') == 2 and times('bien') == 1, 'inestable',
               f'la que pasa a la segunda no para nada y se dice (código {rc})')
            rc, out = go(['bien', 'siempre_mal'])
            ck(rc == 1 and 'HAY FALLOS (1): siempre_mal' in out and times('siempre_mal') == 2, 'falla_dos_veces', f'falla de verdad (código {rc})')
            many = [f'mal{i}' for i in range(b.MAX_RERUN + 1)]
            rc, out = go(many)
            ck(rc == 1 and all(times(t) == 1 for t in many), 'muchas_no', f'con {len(many)} fallos no se repite ninguna (código {rc})')
        finally:
            b.RUN, b.STATUS, b.CACHE, b.UNSTABLE, b.TMP = old


def read_now(path):
    with open(path) as f:
        return f.read()


def main(args):
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import battery
    tests, alone = battery.load_list(os.path.join(ROOT, 'tools/tests/battery.txt'))
    if args[:1] == ['--check']:
        return check(tests + alone)
    release, only_list, base, files, i = False, False, 'origin/master', None, 0
    while i < len(args):
        a = args[i]
        if a == '--release':
            release = True
        elif a == '--list':
            only_list = True
        elif a == '--base' and i + 1 < len(args):
            i += 1
            base = args[i]
        elif a == '--files':
            files, i = args[i + 1:], len(args)
        else:
            sys.exit(f'No entiendo «{a}» (--list, --base <commit>, --files a b c)')
        i += 1
    files = changed_files(base) if files is None else files
    if not files and not release:
        print(f'Nada ha cambiado frente a {base}')
        return 0
    p = select(tests + alone, files, release)
    show(p)
    if only_list:
        return 0
    return battery.run_battery([t for t in p.tests if t in p.why and t not in alone], [t for t in alone if t in p.why])


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]) or 0)
