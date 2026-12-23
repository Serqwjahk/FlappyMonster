#!/usr/bin/env python3
# tools/sounds/tundra.py — los SONIDOS de la Tundra de la campaña Flappy (docs/design/flappy-zone-5-tundra.md) y del señuelo, con las
# herramientas de door.py (ruido filtrado, senos, envolventes; ≈ −12 dBFS). En assets/sounds/flappy/:
#   ice_creak / ice_shoot      el pincho avisa, sale              frost_warn / frost_blow   el chorro avisa, sopla
#   ice_shot_fire / ice_tink   el tiro sale, se rompe             light_lock                el foco te encuentra
#   ice_splash                 caer en el mar helado              decoy_pop                 el muñeco se deshace
#   ~/.venvs/fm-music/bin/python tools/sounds/tundra.py            → comprueba (vistas previas en FlappyMonster_pruebas)
#   ~/.venvs/fm-music/bin/python tools/sounds/tundra.py --apply    → además assets/sounds/…
# Se comprueban con números: NO se han escuchado.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from door import ROOT, PRUEBAS, n_, t_, noise, band, env, sweep, mix, at, fades, save, np


def hit(f0, f1, d, k): return sweep(f0, f1, d) * env(n_(d), 0.002, k)
def puff(d, lo, hi, a, k): return band(noise(d), lo, hi) * env(n_(d), a, k)
def bell(f, d, k): return (np.sin(2 * np.pi * f * t_(d)) + 0.5 * np.sin(2 * np.pi * f * 2.76 * t_(d))) * env(n_(d), 0.001, k)


def creak():
    d = 0.4
    t = t_(d)
    grains = (np.sin(2 * np.pi * np.cumsum(np.linspace(30, 64, n_(d))) / (n_(d) / d)) > 0.8).astype(float)
    return fades(mix(band(noise(d), 1800, 5200) * grains * np.sin(np.pi * t / d), sweep(1200, 1900, d) * grains * 0.25), 0.01, 0.06)


SOUNDS = {
    'ice_creak': creak,
    'ice_shoot': lambda: fades(mix(puff(0.16, 1600, 7000, 0.002, 0.04), sweep(500, 1700, 0.09) * env(n_(0.09), 0.002, 0.04) * 0.8, at(bell(2300, 0.22, 0.05) * 0.4, 0.05)), 0.001, 0.05),
    'frost_warn': lambda: fades(band(noise(0.6), 2600, 7200) * (t_(0.6) / 0.6) ** 1.5 * (0.7 + 0.3 * np.sin(2 * np.pi * 17 * t_(0.6))), 0.05, 0.08),
    'frost_blow': lambda: fades(mix(band(noise(0.9), 1400, 6400) * np.sin(np.pi * t_(0.9) / 0.9) ** 0.6, band(noise(0.9), 300, 900) * np.sin(np.pi * t_(0.9) / 0.9) * 0.6), 0.03, 0.2),
    'ice_shot_fire': lambda: fades(mix(hit(900, 320, 0.14, 0.04), puff(0.12, 2000, 7000, 0.001, 0.03) * 0.8, at(bell(3100, 0.18, 0.04) * 0.35, 0.02)), 0.001, 0.05),
    'ice_tink': lambda: fades(mix(bell(2700, 0.2, 0.045), at(bell(3500, 0.16, 0.035) * 0.7, 0.045), puff(0.06, 3000, 9000, 0.001, 0.015) * 0.6), 0.001, 0.05),
    'light_lock': lambda: fades(mix(*[at((np.sign(np.sin(2 * np.pi * f * t_(0.1))) * 0.5 + np.sin(2 * np.pi * f * t_(0.1))) * env(n_(0.1), 0.003, 0.06), k * 0.13) for k, f in enumerate((740, 988))]), 0.002, 0.04),
    'ice_splash': lambda: fades(mix(hit(260, 90, 0.2, 0.06), puff(0.36, 700, 3600, 0.006, 0.1), at(bell(2100, 0.2, 0.05) * 0.4, 0.08)), 0.002, 0.08),
    'decoy_pop': lambda: fades(mix(hit(420, 160, 0.14, 0.04), puff(0.3, 1200, 5200, 0.004, 0.08)), 0.002, 0.08),
}

if __name__ == '__main__':
    for name, fn in SOUNDS.items():
        x = fn()
        save(os.path.join(os.path.dirname(os.path.dirname(PRUEBAS)), 'tundra', 'sonidos', name + '.wav'), x.copy())
        if '--apply' in sys.argv: save(os.path.join(ROOT, 'assets', 'sounds', 'flappy', name + '.wav'), x.copy())
