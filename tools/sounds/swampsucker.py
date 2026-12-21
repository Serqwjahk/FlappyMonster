#!/usr/bin/env python3
# tools/sounds/swampsucker.py — sonidos del Chupaciénagas (jefe del Pantano; docs/bosses/swampsucker.md), con el tramo
# más fuerte de 100 ms a -12 dBFS (los de ambiente, algo más bajos). Ruido filtrado y senos, estilo retro, como los del
# Redcóptero (tools/sounds/netcopter.py: sus utilidades). Nadie los ha escuchado aún.
#   bosses/swampsucker/suck_rev.wav     el aviso de aspirar: el motor se revoluciona (sube) + traqueteo
#   bosses/swampsucker/suck_air.wav     un tramo de aspirar: aire que entra por la boquilla (se limita en el jefe)
#   bosses/swampsucker/gas_gulp.wav     se traga una burbuja: «glup» grave con burbujeo
#   bosses/swampsucker/choke_bang.wav   el gas se enciende dentro: estampido sordo, como dentro de un bidón
#   bosses/swampsucker/cough.wav        tose humo negro: tres toses de motor ahogado
#   bosses/swampsucker/clang.wav        un golpe que no le hace nada (sin gas): chapa de hierro
#   bosses/swampsucker/blow_rev.wav     el aviso de soplar: el motor baja y se da la vuelta (fase 2)
#   bosses/swampsucker/spit_mud.wav     escupe una plasta de barro: «plof» húmedo
#   bosses/swampsucker/spit_log.wav     escupe un tronco: golpe de madera hueca + silbido
#   bosses/swampsucker/bag_rip.wav      la bolsa se rasga (fase 2): tela que se raja + fuga
#   bosses/swampsucker/motor_putt.wav   un «put» del motor al ralentí (se limita en el jefe)
#
#   python3 tools/sounds/swampsucker.py            → previas en FlappyMonster_pruebas/chupacienagas/sonidos/
#   python3 tools/sounds/swampsucker.py --apply    → assets/sounds/bosses/swampsucker/
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
_argv, sys.argv = sys.argv, sys.argv[:1]
import netcopter as NC
sys.argv = _argv
import jungle_enemies as JE
from jungle_enemies import SR, t_, band, low, noise, env, place, thud, click
from scorpion import write

PREV = os.path.expanduser('~/FlappyMonster_pruebas/chupacienagas/sonidos')
JE.rng = np.random.default_rng(3107)
fade, sweep_band, tone = NC.fade, NC.sweep_band, NC.tone


def sounds():
    out = {}
    # ── el motor se revoluciona: zumbido cuadrado que sube + traqueteo (0,8 s)
    d = 0.8
    tt = t_(d)
    f = 70 + 260 * (tt / d) ** 1.5
    sq = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR))
    rattle = 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 23 * tt))
    out['suck_rev'] = fade((low(sq, 1400) * 0.45 + band(noise(d), 200, 1500) * 0.4) * rattle *
                           np.interp(tt, [0, 0.1, d - 0.05, d], [0, 0.7, 1, 0]), 0.01, 0.05)
    # ── aire que entra por la boquilla: ruido que sube de tono, como sorber (0,5 s)
    d = 0.5
    tt = t_(d)
    out['suck_air'] = fade(sweep_band(noise(d), 600, 1800, q=0.4) * np.interp(tt, [0, 0.12, 0.35, d], [0, 1, 0.9, 0]) * 1.2, 0.03, 0.1)
    # ── glup: un seno que cae con un burbujeo encima (0,45 s)
    d = 0.45
    tt = t_(d)
    gulp = tone(260, 90, 0.25, 0.5) * np.interp(t_(0.25), [0, 0.02, 0.25], [0, 1, 0]) * 0.9
    bubbles = [(a, tone(f0, f0 * 1.6, 0.05, 0.2) * env(0.05, 0.004, 0.02) * 0.45) for a, f0 in ((0.18, 500), (0.25, 650), (0.31, 420), (0.37, 720))]
    out['gas_gulp'] = fade(place(d, [(0, gulp)] + bubbles))
    # ── estampido sordo dentro del bidón: golpe grave + ruido muy filtrado + resonancia metálica (1,0 s)
    d = 1.0
    tt = t_(d)
    boom = thud(110, 35, 0.6, 0.15) * 1.4 + low(noise(0.6), 500) * env(0.6, 0.002, 0.2) * 1.2
    ring = tone(180, 170, 0.9, 0.6) * np.interp(t_(0.9), [0, 0.02, 0.9], [0, 1, 0]) * 0.25
    out['choke_bang'] = fade(place(d, [(0, boom), (0.01, ring)]), 0.0005, 0.15)
    # ── tres toses: golpes de ruido grave que se apagan (0,9 s)
    d = 0.9
    parts = []
    for a, g in ((0, 1.0), (0.28, 0.8), (0.55, 0.6)):
        parts.append((a, (band(noise(0.18), 150, 1200) * env(0.18, 0.004, 0.08) + np.pad(thud(140, 70, 0.12, 0.03), (0, int(SR * 0.06))) * 0.6) * g))
    out['cough'] = fade(place(d, parts))
    # ── chapa: dos parciales metálicos que suenan un rato (0,5 s)
    d = 0.5
    tt = t_(d)
    clang = (np.sin(2 * np.pi * 820 * tt) * 0.6 + np.sin(2 * np.pi * 1370 * tt) * 0.4 + np.sin(2 * np.pi * 2210 * tt) * 0.25) * np.exp(-tt * 9)
    out['clang'] = fade(place(d, [(0, clang), (0, click(3000, 0.015, 0.003) * 0.7)]), 0.0005, 0.06)
    # ── el motor baja y se da la vuelta: zumbido que cae, golpe y vuelve a subir (0,8 s)
    d = 0.8
    tt = t_(d)
    f = np.where(tt < 0.35, 300 - 220 * tt / 0.35, 80 + 220 * (tt - 0.35) / (d - 0.35))
    sq = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR))
    out['blow_rev'] = fade(place(d, [(0, low(sq, 1400) * 0.45 * np.interp(tt, [0, 0.05, d - 0.05, d], [0, 1, 1, 0])),
                                     (0.35, click(800, 0.04, 0.01) * 0.8)]), 0.01, 0.05)
    # ── plof de barro: ruido grave húmedo que baja (0,3 s)
    d = 0.3
    out['spit_mud'] = fade(place(d, [(0, sweep_band(noise(0.25), 900, 250, q=0.5) * env(0.25, 0.003, 0.08) * 1.3),
                                     (0, thud(170, 80, 0.12, 0.03) * 0.8)]))
    # ── tronco: madera hueca + silbido (0,45 s)
    d = 0.45
    wood = (np.sin(2 * np.pi * 320 * t_(0.2)) * 0.6 + np.sin(2 * np.pi * 610 * t_(0.2)) * 0.3) * np.exp(-t_(0.2) * 25)
    out['spit_log'] = fade(place(d, [(0, wood), (0, thud(200, 90, 0.15, 0.04) * 0.8),
                                     (0.05, sweep_band(noise(0.35), 1400, 700, q=0.3) * env(0.35, 0.02, 0.1) * 1.6)]))
    # ── la bolsa se rasga: tela que se raja (ruido a tirones) + fuga (0,8 s)
    d = 0.8
    tt = t_(0.35)
    tear = band(noise(0.35), 1500, 6000) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 45 * tt))) * env(0.35, 0.003, 0.1) * 1.1
    out['bag_rip'] = fade(place(d, [(0, tear), (0.25, sweep_band(noise(0.5), 3000, 1500, q=0.3) * env(0.5, 0.02, 0.2) * 0.7)]))
    # ── put del motor al ralentí (0,14 s)
    d = 0.14
    out['motor_putt'] = fade(thud(90, 55, d, 0.03) * 0.9 + low(noise(d), 600) * env(d, 0.002, 0.04) * 0.6, 0.002, 0.04)
    return out


LEVELS = {'motor_putt': -16, 'suck_air': -15, 'cough': -13}

if __name__ == '__main__':
    dest = 'assets/sounds/bosses/swampsucker' if '--apply' in sys.argv else PREV
    for name, x in sounds().items():
        write(os.path.join(dest, name + '.wav'), x, LEVELS.get(name, -12))
