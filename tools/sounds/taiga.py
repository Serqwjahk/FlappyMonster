#!/usr/bin/env python3
# tools/sounds/taiga.py — los SONIDOS de la Taiga de la campaña Flappy (docs/design/flappy-zone-4-taiga.md) y de sus dos power-ups, con las
# herramientas de door.py (ruido filtrado, senos, envolventes; ≈ −12 dBFS). En assets/sounds/flappy/:
#   branch_creak  la rama avisa        snow_thump  la nieve te cae encima     snow_drop   la nieve llega abajo
#   deep_snow_in / _pull / _out        caer en la nieve honda, cada tirón (y sacudirse la de encima), salir
#   resin_stick / _pull / _free        pegarse a la resina, cada tirón, despegarse
#   log_knock     un tronco asoma      log_crack   llega abajo                saw_buzz / saw_cut   la sierra cerca, corta
#   umbrella_tap / _close              algo resbala en el paraguas, se cierra    soap_slip   el jabón suelta lo que agarraba
#   ~/.venvs/fm-music/bin/python tools/sounds/taiga.py            → comprueba (vistas previas en FlappyMonster_pruebas)
#   ~/.venvs/fm-music/bin/python tools/sounds/taiga.py --apply    → además assets/sounds/…
# Se comprueban con números: NO se han escuchado.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from door import ROOT, PRUEBAS, n_, t_, noise, band, env, sweep, mix, at, fades, save, np


def hit(f0, f1, d, k): return sweep(f0, f1, d) * env(n_(d), 0.002, k)
def puff(d, lo, hi, a, k): return band(noise(d), lo, hi) * env(n_(d), a, k)


def creak():
    d = 0.42
    t = t_(d)
    grains = (np.sin(2 * np.pi * np.cumsum(np.linspace(26, 44, n_(d))) / (n_(d) / d)) > 0.75).astype(float)
    return fades(mix(band(noise(d), 500, 1900) * grains * np.sin(np.pi * t / d), sweep(420, 610, d) * grains * 0.25), 0.01, 0.08)


SOUNDS = {
    'branch_creak': creak,
    'snow_thump': lambda: fades(mix(hit(140, 52, 0.26, 0.08) * 1.3, puff(0.35, 700, 3200, 0.004, 0.09)), 0.002, 0.08),
    'snow_drop': lambda: fades(mix(hit(110, 50, 0.2, 0.06) * 0.7, puff(0.4, 900, 4200, 0.01, 0.1)), 0.003, 0.1),
    'deep_snow_in': lambda: fades(mix(hit(120, 48, 0.24, 0.08), puff(0.5, 600, 2800, 0.012, 0.14)), 0.003, 0.12),
    'deep_snow_pull': lambda: fades(mix(puff(0.14, 900, 3600, 0.02, 0.04), at(puff(0.08, 1800, 5200, 0.004, 0.02) * 0.6, 0.06)), 0.004, 0.03),
    'deep_snow_out': lambda: fades(mix(puff(0.34, 1100, 5600, 0.05, 0.09), at(hit(280, 640, 0.1, 0.04) * 0.8, 0.1)), 0.004, 0.08),
    'resin_stick': lambda: fades(mix(hit(260, 95, 0.2, 0.06) * 1.1, puff(0.16, 300, 1500, 0.004, 0.04)), 0.002, 0.05),
    'resin_pull': lambda: fades(mix(sweep(130, 230, 0.13) * np.sin(np.pi * t_(0.13) / 0.13), puff(0.13, 400, 1600, 0.03, 0.03) * 0.5), 0.004, 0.02),
    'resin_free': lambda: fades(mix(sweep(170, 520, 0.12) * np.sin(np.pi * t_(0.12) / 0.12), at(hit(900, 480, 0.07, 0.02) * 0.9, 0.11), at(puff(0.1, 900, 3000, 0.002, 0.03) * 0.5, 0.11)), 0.004, 0.03),
    'log_knock': lambda: fades(mix(hit(330, 210, 0.1, 0.03), at(hit(300, 190, 0.1, 0.03), 0.14), at(hit(350, 220, 0.12, 0.04) * 1.2, 0.28)), 0.001, 0.04),
    'log_crack': lambda: fades(mix(hit(190, 70, 0.22, 0.06) * 1.2, puff(0.09, 1200, 5200, 0.001, 0.02), at(puff(0.12, 700, 3000, 0.001, 0.03) * 0.7, 0.07)), 0.001, 0.06),
    'saw_buzz': lambda: fades((np.sign(np.sin(2 * np.pi * 118 * t_(0.9))) * 0.35 + band(noise(0.9), 1800, 5200) * 0.6) * (0.7 + 0.3 * np.sin(2 * np.pi * 13 * t_(0.9))) * np.sin(np.pi * t_(0.9) / 0.9), 0.08, 0.2),
    'saw_cut': lambda: fades(mix(sweep(1500, 900, 0.22) * env(n_(0.22), 0.004, 0.08) * 0.6, puff(0.26, 1600, 6500, 0.003, 0.09)), 0.002, 0.06),
    'umbrella_tap': lambda: fades(mix(hit(520, 300, 0.09, 0.025), puff(0.12, 900, 3200, 0.001, 0.03) * 0.8), 0.001, 0.03),
    'umbrella_close': lambda: fades(mix(puff(0.2, 700, 3600, 0.03, 0.05), at(hit(700, 420, 0.07, 0.02), 0.16)), 0.004, 0.03),
    'soap_slip': lambda: fades(mix(sweep(620, 1500, 0.16) * np.sin(np.pi * t_(0.16) / 0.16) * 0.8, at(hit(1500, 1900, 0.05, 0.015) * 0.6, 0.15)), 0.004, 0.02),
}

if __name__ == '__main__':
    for name, fn in SOUNDS.items():
        x = fn()
        save(os.path.join(os.path.dirname(os.path.dirname(PRUEBAS)), 'taiga', 'sonidos', name + '.wav'), x.copy())
        if '--apply' in sys.argv: save(os.path.join(ROOT, 'assets', 'sounds', 'flappy', name + '.wav'), x.copy())
