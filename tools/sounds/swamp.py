#!/usr/bin/env python3
# tools/sounds/swamp.py — los SONIDOS del Pantano de la campaña Flappy (docs/design/flappy-zone-2-swamp.md), con las
# herramientas de door.py (ruido filtrado, senos, envolventes; ≈ −12 dBFS):
#   mudSplat (flappy/mud_splat.wav)  caer en el lodo: golpe blando y salpicón
#   mudPull  (flappy/mud_pull.wav)   cada tirón: un chupetón corto
#   mudFree  (flappy/mud_free.wav)   salir: el chupetón largo que acaba en «plop»
#   gasWrap  (flappy/gas_wrap.wav)   una burbuja te envuelve: «blup» que sube
#   gasPop   (flappy/gas_pop.wav)    revienta sin fuego
#   vineCut / lampSpark (flappy/vine_cut.wav, lamp_spark.wav)  la liana cortada; el farol de chispas
#   python3 tools/sounds/swamp.py            → comprueba (escribe las vistas previas en FlappyMonster_pruebas)
#   python3 tools/sounds/swamp.py --apply    → además assets/sounds/…
# Se comprueban con números: NO se han escuchado.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from door import ROOT, PRUEBAS, n_, t_, noise, band, env, sweep, mix, at, fades, save, np


def mud_splat():
    return fades(mix(sweep(170, 60, 0.25) * env(n_(0.25), 0.002, 0.08) * 1.3,
                     band(noise(0.35), 300, 1800) * env(n_(0.35), 0.004, 0.09), np.zeros(n_(0.4))), 0.002, 0.06)


def _suck(d, f0, f1):
    """Un chupetón: ruido grave que se cierra con burbujeo"""
    return (band(noise(d), 250, 1300) * 0.8 + sweep(f0, f1, d) * 0.7) * np.sin(np.pi * t_(d) / d) * (0.6 + 0.4 * np.sin(2 * np.pi * 38 * t_(d)))


def mud_pull():
    return fades(_suck(0.17, 150, 300), 0.004, 0.03)


def mud_free():
    return fades(mix(_suck(0.2, 140, 380), at(sweep(320, 900, 0.09) * env(n_(0.09), 0.002, 0.04) * 1.3, 0.17), np.zeros(n_(0.34))), 0.004, 0.05)


def gas_wrap():
    d = 0.26
    return fades(sweep(210, 620, d) * (1 + 0.4 * np.sin(2 * np.pi * 24 * t_(d))) * np.sin(np.pi * t_(d) / d), 0.004, 0.04)


def gas_pop():
    return fades(mix(sweep(700, 1500, 0.06) * env(n_(0.06), 0.001, 0.025), band(noise(0.18), 900, 4500) * env(n_(0.18), 0.001, 0.035) * 0.8,
                     np.zeros(n_(0.2))), 0.001, 0.04)


def vine_cut():
    """Un chasquido de fibra y el tronco que se suelta"""
    return fades(mix(band(noise(0.07), 1500, 6000) * env(n_(0.07), 0.001, 0.02) * 1.2, at(band(noise(0.22), 400, 1600) * env(n_(0.22), 0.01, 0.07), 0.04),
                     np.zeros(n_(0.3))), 0.001, 0.05)


def lamp_spark():
    """Chisporroteo eléctrico (0,5 s): zumbido cuadrado roto a ráfagas y siseo"""
    d = 0.5
    t = t_(d)
    gate = (np.sin(2 * np.pi * 17 * t) + np.sin(2 * np.pi * 41 * t) > -0.2) * 1.0
    return fades((np.sign(np.sin(2 * np.pi * 118 * t)) * 0.5 + band(noise(d), 2200, 8000)) * gate * np.exp(-t / 0.35), 0.002, 0.08)


SOUNDS = {'mud_splat': mud_splat, 'mud_pull': mud_pull, 'mud_free': mud_free, 'gas_wrap': gas_wrap, 'gas_pop': gas_pop,
          'vine_cut': vine_cut, 'lamp_spark': lamp_spark}      # (los nuevos, al final: el azar es una sola serie)

if __name__ == '__main__':
    for name, fn in SOUNDS.items():
        x = fn()
        save(os.path.join(os.path.dirname(os.path.dirname(PRUEBAS)), 'pantano', 'sonidos', name + '.wav'), x.copy())
        if '--apply' in sys.argv: save(os.path.join(ROOT, 'assets', 'sounds', 'flappy', name + '.wav'), x.copy())
