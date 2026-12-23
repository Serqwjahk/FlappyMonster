#!/usr/bin/env python3
# tools/sounds/icebreaker.py — los SONIDOS del Rompehielos (jefe de la Tundra, campaña Flappy; docs/bosses/icebreaker.md), con las
# herramientas de door.py (ruido filtrado, senos, envolventes; ≈ −12 dBFS). En assets/sounds/bosses/icebreaker/:
#   ship_horn    la bocina: va a embestir      lamp_on      enciende el foco          crystal_fill   el cristal se llena de luz (a tramos)
#   crystal_flash  el cristal le devuelve la luz (la ventana)                          mortar_fire    el mortero
#   ~/.venvs/fm-music/bin/python tools/sounds/icebreaker.py            → comprueba (vistas previas en FlappyMonster_pruebas)
#   ~/.venvs/fm-music/bin/python tools/sounds/icebreaker.py --apply    → además assets/sounds/…
# Se comprueban con números: NO se han escuchado.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from door import ROOT, PRUEBAS, n_, t_, noise, band, env, sweep, mix, at, fades, save, np
from taiga import hit, puff
from tundra import bell


def horn():
    d = 0.95
    t = t_(d)
    tone = lambda f: sum(np.sin(2 * np.pi * f * k * t) / k for k in (1, 2, 3, 4, 5))
    return fades((tone(98) + tone(123.5) * 0.8 + band(noise(d), 200, 900) * 0.25) * np.minimum(1, t / 0.08), 0.02, 0.22)


def flash():
    chord = [at(bell(f, 0.9, 0.28) * 0.5, 0.03 * i) for i, f in enumerate((1318, 1760, 2217, 2637))]
    return fades(mix(sweep(600, 2800, 0.14) * env(n_(0.14), 0.01, 0.08), at(puff(0.5, 2600, 9000, 0.004, 0.16) * 0.6, 0.06), *chord), 0.002, 0.2)


SOUNDS = {
    'ship_horn': horn,
    'lamp_on': lambda: fades(mix(hit(320, 180, 0.08, 0.025), at(sweep(110, 230, 0.4) * env(n_(0.4), 0.1, 0.2) * 0.8, 0.05), at(bell(1480, 0.2, 0.05) * 0.3, 0.06)), 0.002, 0.08),
    'crystal_fill': lambda: fades(mix(bell(1568, 0.2, 0.06), at(bell(2093, 0.2, 0.06) * 0.7, 0.07)), 0.002, 0.05),
    'crystal_flash': flash,
    'mortar_fire': lambda: fades(mix(hit(190, 60, 0.24, 0.07) * 1.3, puff(0.2, 400, 2200, 0.002, 0.06)), 0.002, 0.06),
}

if __name__ == '__main__':
    for name, fn in SOUNDS.items():
        x = fn()
        save(os.path.join(os.path.dirname(os.path.dirname(PRUEBAS)), 'rompehielos', 'sonidos', name + '.wav'), x.copy())
        if '--apply' in sys.argv: save(os.path.join(ROOT, 'assets', 'sounds', 'bosses', 'icebreaker', name + '.wav'), x.copy())
