#!/usr/bin/env python3
# tools/sounds/trailgummy.py — los SONIDOS del camino del Gummy (docs/design/puzzle-rooms.md §§ 6, 7). Las piezas (ruido
# filtrado, envolventes, guardar a ≈ −12 dBFS) son las de tools/sounds/door.py.
#   platePress   (mechanics/plate_press.wav, 0,16 s) la placa se hunde: golpe corto y un clic
#   plateRelease (mechanics/plate_release.wav, 0,14 s) la placa sube: el clic y un toque más agudo
#   python3 tools/sounds/trailgummy.py [--apply]     (sin --apply: solo a FlappyMonster_pruebas/gummy_camino/sonidos/)
# Se comprueban con números: NO se han escuchado.
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from door import ROOT, n_, t_, noise, band, low, env, sweep, mix, at, fades, save

PRUEBAS = os.path.join(os.environ.get('FM_PRUEBAS', os.path.expanduser('~/FlappyMonster_pruebas')), 'gummy_camino', 'sonidos')


def click(f, k=1.0): return sweep(f, f * 0.7, 0.02) * env(n_(0.02), 0.0005, 0.006) * k


def plate_press():
    thud = sweep(210, 110, 0.12) * env(n_(0.12), 0.001, 0.035)
    return fades(mix(thud, band(noise(0.05), 300, 1400) * env(n_(0.05), 0.001, 0.012) * 0.4, at(click(1500, 0.5), 0.05), np.zeros(n_(0.16))), 0.001, 0.02)


def plate_release():
    return fades(mix(click(1900, 0.6), at(sweep(190, 300, 0.09) * env(n_(0.09), 0.002, 0.03) * 0.8, 0.02), np.zeros(n_(0.14))), 0.001, 0.02)


SOUNDS = [('plate_press', plate_press), ('plate_release', plate_release)]


def main():
    for name, fn in SOUNDS:
        x = fn()
        save(os.path.join(PRUEBAS, name + '.wav'), x.copy())
        if '--apply' in sys.argv: save(os.path.join(ROOT, 'assets/sounds/mechanics', name + '.wav'), x.copy())


if __name__ == '__main__': main()
