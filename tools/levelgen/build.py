"""Genera niveles en assets/levels/ desde código.

    python3 tools/levelgen/build.py --only nombre [nombre...]   # SOLO esos niveles
    python3 tools/levelgen/build.py --all [--show [nombre]]     # TODOS (ver aviso)

AVISO: con --all se reescriben TODOS los niveles generados, y se pierde lo que
se haya retocado a mano en el editor (el usuario los retoca). Sin --only ni --all
se niega a hacer nada.
"""
import os, re, sys
sys.path.insert(0, os.path.dirname(__file__))
import levels_run
mods = [levels_run]
# (la jungla: un módulo por nivel — se hicieron a la vez —; levels_jungle_bonus = la arena del bonus)
for name in ('levels_hunt', 'levels_koth', 'levels_boss', 'levels_water', 'levels_batch2', 'levels_chase',
             'levels_jungle_1', 'levels_jungle_2', 'levels_jungle_3', 'levels_jungle_4', 'levels_jungle_bonus', 'levels_montanas_bonus', 'levels_montanas_2', 'levels_montanas_1', 'levels_costa_helada_1', 'levels_costa_helada_2','levels_costa_helada_3', 'levels_via_estelar', 'levels_estelar_2', 'levels_estelar_3',
             'levels_rework_pradera_explosiva', 'levels_rework_bosque_interruptores',
             'levels_rework_playa_rebotes', 'levels_rework_jungla_colgante',
             'levels_rework_arrecife_globo', 'levels_rework_cala_de_los_muelles',
             'levels_rework_fabrica_morteros', 'levels_rework_cantera_dinamita',
             'levels_rework_ciudadela_alterna', 'levels_rework_cumbres_escarcha', 'levels_rework_torre_viento',
             'levels_rework_fabrica_criogenica', 'levels_rework_lago_de_cristal', 'levels_rework_glaciar_cangrejo',
             'levels_rework_cavernas_cristal', 'levels_rework_templo_del_eco', 'levels_rework_cripta_del_silencio',
             'levels_rework_gruta_del_farol', 'levels_rework_carrera01', 'levels_rework_caldera_roja',
             'levels_rework_cantera_real', 'levels_rework_guarida_cangrejo_rey', 'levels_rework_gruta_lugubre',
             'levels_rework_isla_del_groove', 'levels_rework_jardin_gummies', 'levels_rework_ciudadela_cangrejos'):     # (rework general 2026-12: un módulo por nivel rehecho)
    try:
        mods.append(__import__(name))
    except ImportError:
        pass
only = None
if '--only' in sys.argv:
    only = set()
    for a in sys.argv[sys.argv.index('--only') + 1:]:
        if a.startswith('--'): break
        only.add(a)
if not only and '--all' not in sys.argv:
    sys.exit('build.py: nombra los niveles con --only <nivel...>. Sin nombres reescribiría TODOS y borraría los '
             'retoques a mano; si de verdad es lo que quieres: --all.')
out = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'levels')
if '--out' in sys.argv:                 # (otra carpeta: p. ej. la variante resuelta, OPEN=1, para level_solve)
    out = sys.argv[sys.argv.index('--out') + 1]
    os.makedirs(out, exist_ok=True)
for m in mods:
    for b in m.BUILDERS:
        fn = re.sub(r'\W+', '_', b.__name__)
        if only is not None and fn not in only:
            continue
        L = b()
        w = L.check()
        if w: print(b.__name__, 'AVISOS:', *w, sep='\n  ')
        if '--show' in sys.argv and (len(sys.argv) < 3 or sys.argv[-1] == b.__name__ or sys.argv[-1] == '--show'):
            print(L.name); print(L.ascii())
        open(os.path.join(out, fn + '.json'), 'w', encoding='utf-8').write(L.to_json())
        print('escrito', fn + '.json')
