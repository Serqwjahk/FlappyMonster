#!/usr/bin/env python3
# tools/sounds/sandblaster.py — sonidos del Sopladunas (jefe del Desierto; docs/bosses/sandblaster.md), con el tramo más fuerte de
# 100 ms a -12 dBFS (el viento, algo más bajo). Ruido filtrado y senos, como los del Chupaciénagas. Nadie los ha escuchado aún.
# El resto los toma prestados: motorPutt, cough, clang (Chupaciénagas), sandPour, sandSplat, mirageGone (tools/sounds/desert.py).
#   bosses/sandblaster/sand_rev.wav       el ventilador coge vueltas: aspas cada vez más rápidas (el aviso)
#   bosses/sandblaster/sand_blow.wav      un tramo de viento cargado de arena (se limita en el jefe)
#   bosses/sandblaster/sand_shot.wav      una bola de arena sale por el ventilador
#   bosses/sandblaster/fan_cool.wav       el ventilador al rojo: frenazo y siseo (empieza la ventana)
#   bosses/sandblaster/hopper_crack.wav   la tolva se raja: chapa que cruje y arena que se escapa (fase 2)
#
#   ~/.venvs/fm-music/bin/python tools/sounds/sandblaster.py            → previas en FlappyMonster_pruebas/sopladunas/sonidos/
#   ~/.venvs/fm-music/bin/python tools/sounds/sandblaster.py --apply    → assets/sounds/bosses/sandblaster/
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
_argv, sys.argv = sys.argv, sys.argv[:1]
import netcopter as NC
sys.argv = _argv
import jungle_enemies as JE
from jungle_enemies import SR, t_, band, low, noise, env, place, thud, click
from scorpion import write

PREV = os.path.expanduser('~/FlappyMonster_pruebas/sopladunas/sonidos')
JE.rng = np.random.default_rng(4211)
fade, sweep_band, tone = NC.fade, NC.sweep_band, NC.tone


def chop(d, f0, f1, depth=0.75):
    """la modulación de unas aspas que pasan: de f0 a f1 veces por segundo"""
    tt = t_(d)
    ph = 2 * np.pi * np.cumsum(f0 + (f1 - f0) * (tt / d)) / SR
    return 1 - depth + depth * (0.5 + 0.5 * np.sin(ph)) ** 2


def sounds():
    out = {}
    # ── coge vueltas (1,0 s): zumbido que sube, cortado por las aspas cada vez más deprisa
    d = 1.0
    tt = t_(d)
    hum = np.sign(np.sin(2 * np.pi * np.cumsum(55 + 150 * (tt / d) ** 1.4) / SR))
    out['sand_rev'] = fade((low(hum, 900) * 0.5 + sweep_band(noise(d), 300, 1500, q=0.5) * 0.8) * chop(d, 7, 34) *
                           np.interp(tt, [0, 0.15, d - 0.08, d], [0, 0.6, 1, 0]), 0.02, 0.06)
    # ── viento con arena (1,1 s): racha ancha y, encima, el siseo de los granos
    d = 1.1
    tt = t_(d)
    grains = band(noise(d), 3500, 8000) * (0.4 + 0.6 * low(np.abs(noise(d)), 60) / 0.6)
    out['sand_blow'] = fade((sweep_band(noise(d), 380, 760, q=0.6) * 1.1 + grains * 0.35) * chop(d, 24, 24, 0.25) *
                            np.interp(tt, [0, 0.2, 0.75, d], [0, 1, 0.9, 0]), 0.05, 0.2)
    # ── una bola (0,3 s): golpe seco de aire y arena que raspa
    d = 0.3
    out['sand_shot'] = fade(place(d, [(0, thud(210, 80, 0.14, 0.035) * 1.0),
                                      (0, sweep_band(noise(0.26), 1700, 500, q=0.5) * env(0.26, 0.004, 0.08) * 1.2)]))
    # ── al rojo (1,1 s): las aspas frenan y sisea
    d = 1.1
    brake = low(np.sign(np.sin(2 * np.pi * np.cumsum(190 - 140 * (t_(0.45) / 0.45)) / SR)), 900) * chop(0.45, 26, 6) * np.interp(t_(0.45), [0, 0.02, 0.45], [0, 1, 0]) * 0.6
    hiss = band(noise(0.9), 3000, 7500) * env(0.9, 0.03, 0.3) * 0.9
    out['fan_cool'] = fade(place(d, [(0, brake), (0.18, hiss), (0.2, tone(1250, 1180, 0.25, 0.3) * env(0.25, 0.002, 0.07) * 0.3)]), 0.005, 0.15)
    # ── la tolva se raja (0,9 s): dos crujidos de chapa y arena que se escapa
    d = 0.9
    tt = t_(0.3)
    plate = (np.sin(2 * np.pi * 410 * tt) * 0.5 + np.sin(2 * np.pi * 1130 * tt) * 0.35) * np.exp(-tt * 16)
    out['hopper_crack'] = fade(place(d, [(0, plate), (0, click(1800, 0.03, 0.006)), (0.13, plate[::1] * 0.7), (0.13, click(1300, 0.03, 0.006) * 0.8),
                                         (0.2, band(noise(0.68), 2200, 6000) * env(0.68, 0.05, 0.25) * 0.6)]))
    return out


LEVELS = {'sand_blow': -15}

if __name__ == '__main__':
    dest = 'assets/sounds/bosses/sandblaster' if '--apply' in sys.argv else PREV
    for name, x in sounds().items():
        write(os.path.join(dest, name + '.wav'), x, LEVELS.get(name, -12))
