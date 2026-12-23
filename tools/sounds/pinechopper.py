#!/usr/bin/env python3
# tools/sounds/pinechopper.py — los SONIDOS del Talapinos (jefe de la Taiga, campaña Flappy; docs/design/flappy-plan-8-pine-chopper.md), con
# las herramientas de door.py (ruido filtrado, senos, envolventes; ≈ −12 dBFS). En assets/sounds/bosses/pinechopper/:
#   saw_rev      la sierra coge vueltas (el aviso)     stilt_step    un zanco pisa la nieve     log_toss   lanza un tronco hacia arriba
#   boiler_jam   la nieve apaga la caldera             boiler_lit    vuelve a encenderse         umbrella_open  abre el paraguas
#   ~/.venvs/fm-music/bin/python tools/sounds/pinechopper.py            → comprueba (vistas previas en FlappyMonster_pruebas)
#   ~/.venvs/fm-music/bin/python tools/sounds/pinechopper.py --apply    → además assets/sounds/…
# Se comprueban con números: NO se han escuchado.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from door import ROOT, PRUEBAS, n_, t_, noise, band, env, sweep, mix, at, fades, save, np
from taiga import hit, puff


def saw_rev():
    d = 1.0
    t = t_(d)
    ph = 2 * np.pi * np.cumsum(60 + 170 * (t / d) ** 1.6) * d / n_(d)
    return fades((np.sign(np.sin(ph)) * 0.35 + np.sin(ph * 6) * 0.2 + band(noise(d), 1600, 5600) * 0.5 * t / d) * (0.3 + 0.7 * t / d), 0.03, 0.08)


def boiler_jam():
    hiss = band(noise(0.9), 2200, 7500) * env(n_(0.9), 0.02, 0.3)
    return fades(mix(hit(170, 55, 0.3, 0.09) * 1.3, at(hiss, 0.05), at(sweep(210, 60, 0.5) * env(n_(0.5), 0.02, 0.2) * 0.7, 0.12)), 0.002, 0.15)


def boiler_lit():
    out = [at(hit(90 + 14 * i, 60, 0.12, 0.035), 0.13 * i) for i in range(4)]
    return fades(mix(at(puff(0.4, 300, 1800, 0.08, 0.14), 0.45), at(sweep(80, 170, 0.35) * env(n_(0.35), 0.08, 0.15), 0.45), *out), 0.002, 0.1)


SOUNDS = {
    'saw_rev': saw_rev,
    'stilt_step': lambda: fades(mix(hit(120, 60, 0.12, 0.04), puff(0.16, 900, 3600, 0.004, 0.05) * 0.8), 0.002, 0.04),
    'log_toss': lambda: fades(mix(hit(240, 130, 0.12, 0.04), at(puff(0.3, 500, 2600, 0.08, 0.1), 0.05)), 0.002, 0.08),
    'boiler_jam': boiler_jam,
    'boiler_lit': boiler_lit,
    'umbrella_open': lambda: fades(mix(puff(0.12, 600, 2600, 0.04, 0.04), at(hit(300, 170, 0.14, 0.04) * 1.2, 0.09), at(puff(0.14, 1000, 4000, 0.002, 0.04), 0.09)), 0.004, 0.05),
}

if __name__ == '__main__':
    for name, fn in SOUNDS.items():
        x = fn()
        save(os.path.join(os.path.dirname(os.path.dirname(PRUEBAS)), 'talapinos', 'sonidos', name + '.wav'), x.copy())
        if '--apply' in sys.argv: save(os.path.join(ROOT, 'assets', 'sounds', 'bosses', 'pinechopper', name + '.wav'), x.copy())
