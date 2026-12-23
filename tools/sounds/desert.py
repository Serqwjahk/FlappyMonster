#!/usr/bin/env python3
# tools/sounds/desert.py — los SONIDOS del Desierto de la campaña Flappy (docs/design/flappy-zone-3-desert.md), con las
# herramientas de door.py (ruido filtrado, senos, envolventes; ≈ −12 dBFS):
#   sandSplat  (flappy/sand_splat.wav)  caer en las arenas movedizas: golpe sordo y arena
#   sandPull   (flappy/sand_pull.wav)   cada tirón: un roce seco
#   sandFree   (flappy/sand_free.wav)   salir: el roce que se abre
#   sandPour   (flappy/sand_pour.wav)   la cortina empieza a caer
#   mirageGone (flappy/mirage_gone.wav) un espejismo se deshace: destello que baja y arena
#   ~/.venvs/fm-music/bin/python tools/sounds/desert.py            → comprueba (escribe las vistas previas en FlappyMonster_pruebas)
#   ~/.venvs/fm-music/bin/python tools/sounds/desert.py --apply    → además assets/sounds/…
# Se comprueban con números: NO se han escuchado.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from door import ROOT, PRUEBAS, n_, t_, noise, band, env, sweep, mix, at, fades, save, np


def splat():
    return fades(mix(sweep(150, 55, 0.22) * env(n_(0.22), 0.002, 0.07) * 1.2, band(noise(0.45), 1200, 5200) * env(n_(0.45), 0.006, 0.12)), 0.002, 0.08)


def pull():
    d = 0.16
    return fades(band(noise(d), 1500, 5500) * np.sin(np.pi * t_(d) / d), 0.004, 0.03)


def free():
    return fades(mix(band(noise(0.3), 1300, 6000) * np.clip(t_(0.3) / 0.16, 0, 1) * np.exp(-np.clip(t_(0.3) - 0.16, 0, 1) / 0.05),
                     at(sweep(260, 620, 0.1) * env(n_(0.1), 0.002, 0.04), 0.15)), 0.004, 0.05)


def pour():
    d = 1.1
    return fades(band(noise(d), 900, 4200) * (0.8 + 0.2 * np.sin(2 * np.pi * 9 * t_(d))), 0.12, 0.6)


def gone():
    d = 0.4
    t = t_(d)
    return fades(mix(sum(sweep(f, f * 0.55, d) for f in (1320, 1760, 2210)) * np.exp(-t / 0.12) * (0.7 + 0.3 * np.sin(2 * np.pi * 19 * t)) * 0.4,
                     band(noise(d), 2200, 7000) * env(n_(d), 0.03, 0.12) * 0.6), 0.004, 0.08)


SOUNDS = {'sand_splat': splat, 'sand_pull': pull, 'sand_free': free, 'sand_pour': pour, 'mirage_gone': gone}

if __name__ == '__main__':
    for name, fn in SOUNDS.items():
        x = fn()
        save(os.path.join(os.path.dirname(os.path.dirname(PRUEBAS)), 'desierto', 'sonidos', name + '.wav'), x.copy())
        if '--apply' in sys.argv: save(os.path.join(ROOT, 'assets', 'sounds', 'flappy', name + '.wav'), x.copy())
