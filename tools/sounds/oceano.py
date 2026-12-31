#!/usr/bin/env python3
# tools/sounds/oceano.py — los SONIDOS del Océano de la campaña Flappy (docs/design/flappy-zone-6-ocean.md), de sus dos power-ups y del
# Armatoste, con las herramientas de door.py y tundra.py. En assets/sounds/flappy/:
#   sea_in / sea_pull / sea_out     caer al mar, tirar hacia arriba, salir      swell_up               la marea va a subir
#   fish_bubbles / fish_leap        el pez avisa, salta                         spout_warn / spout_up  la tromba avisa, sube
#   cannon_aim / cannon_fire        el cañón se enciende, dispara               ball_break / boat_sink la bala se rompe, el barco se hunde
#   racket_hit / float_boing        la raqueta devuelve, el flotador rebota
#   engine_hit / engine_start       el Armatoste se traga su bomba, arranca     plate_off / quarry_thud  se le cae una plancha, cae a la cantera
#   weapon_hot / weapon_blast       un arma suya se pone al rojo, salta en pedazos      flak_burst  su proyectil estalla
#   chain_shot / fire_vent          la sierra sale con su cadena, los escapes echan fuego
#   orb_charge / orb_shot           el duelo: va a lanzar un dibujo de balas, salen     storm_rise  empieza la tormenta de balas
#   ~/.venvs/fm-music/bin/python tools/sounds/oceano.py            → comprueba (vistas previas en FlappyMonster_pruebas)
#   ~/.venvs/fm-music/bin/python tools/sounds/oceano.py --apply    → además assets/sounds/…
# Se comprueban con números: NO se han escuchado.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tundra import hit, puff, bell
from door import ROOT, PRUEBAS, n_, t_, noise, band, env, sweep, mix, at, fades, save, np


def swell(d, lo, hi, k=1.0): return band(noise(d), lo, hi) * np.sin(np.pi * t_(d) / d) ** k
def saw(f0, f1, d): return np.sign(sweep(f0, f1, d)) * 0.5
def drops(d, n, f0, f1): return mix(*[at(hit(f0 + (f1 - f0) * k / n, (f0 + (f1 - f0) * k / n) * 1.5, 0.07, 0.025), k * (d - 0.08) / n) for k in range(n)])


SOUNDS = {
    'sea_in': lambda: fades(mix(hit(300, 90, 0.24, 0.07), puff(0.45, 500, 3200, 0.006, 0.13)), 0.002, 0.1),
    'sea_pull': lambda: fades(mix(puff(0.16, 500, 2600, 0.01, 0.05), hit(240, 420, 0.12, 0.05) * 0.7), 0.003, 0.05),
    'sea_out': lambda: fades(mix(puff(0.35, 900, 5200, 0.004, 0.09), hit(260, 700, 0.16, 0.06), at(drops(0.25, 4, 900, 1500) * 0.4, 0.1)), 0.002, 0.08),
    'swell_up': lambda: fades(mix(swell(1.1, 180, 1200, 1.4), swell(1.1, 1500, 5000, 3) * 0.4), 0.08, 0.2),
    'fish_bubbles': lambda: fades(drops(0.6, 7, 380, 900), 0.004, 0.06),
    'fish_leap': lambda: fades(mix(puff(0.25, 900, 5000, 0.004, 0.06), hit(320, 980, 0.18, 0.08)), 0.002, 0.06),
    'spout_warn': lambda: fades(swell(0.9, 300, 1800, 1.2) * (0.6 + 0.4 * np.sin(2 * np.pi * (5 + 7 * t_(0.9)) * t_(0.9))), 0.05, 0.1),
    'spout_up': lambda: fades(mix(swell(1.2, 250, 2400, 0.7), sweep(90, 260, 1.2) * np.sin(np.pi * t_(1.2) / 1.2) * 0.5), 0.02, 0.25),
    'cannon_aim': lambda: fades(band(noise(0.55), 3000, 9000) * (0.4 + 0.6 * (t_(0.55) / 0.55)) * (0.7 + 0.3 * np.sign(np.sin(2 * np.pi * 26 * t_(0.55)))), 0.01, 0.03),
    'cannon_fire': lambda: fades(mix(hit(190, 48, 0.32, 0.09) * 1.2, puff(0.3, 200, 2600, 0.001, 0.07)), 0.001, 0.08),
    'ball_break': lambda: fades(mix(hit(520, 170, 0.12, 0.03), puff(0.14, 1500, 6000, 0.001, 0.035)), 0.001, 0.04),
    'boat_sink': lambda: fades(mix(hit(200, 60, 0.3, 0.1), puff(0.3, 300, 2400, 0.002, 0.08), at(drops(0.7, 8, 700, 260) * 0.7, 0.25)), 0.001, 0.1),
    'racket_hit': lambda: fades(mix(hit(820, 610, 0.13, 0.04), bell(1240, 0.2, 0.05) * 0.5, puff(0.03, 2000, 8000, 0.001, 0.01)), 0.001, 0.05),
    'float_boing': lambda: fades(mix(sweep(210, 520, 0.28) * env(n_(0.28), 0.003, 0.11), sweep(420, 1040, 0.28) * env(n_(0.28), 0.003, 0.07) * 0.4), 0.002, 0.06),
    'engine_hit': lambda: fades(mix(hit(240, 45, 0.45, 0.14) * 1.1, puff(0.4, 200, 3000, 0.001, 0.1), at(saw(190, 38, 0.9) * np.linspace(1, 0, n_(0.9)) * 0.5, 0.2)), 0.001, 0.15),
    'engine_start': lambda: fades(mix(*[at(saw(60 + 14 * k, 78 + 14 * k, 0.1) * env(n_(0.1), 0.004, 0.06), k * (0.17 - 0.014 * k)) for k in range(7)]), 0.004, 0.06),
    'plate_off': lambda: fades(mix(bell(430, 0.5, 0.13), bell(610, 0.4, 0.1) * 0.6, puff(0.12, 900, 5000, 0.001, 0.03)), 0.001, 0.1),
    'quarry_thud': lambda: fades(mix(hit(120, 32, 0.6, 0.2) * 1.3, puff(0.9, 90, 900, 0.004, 0.25), at(puff(0.7, 800, 3500, 0.02, 0.2) * 0.4, 0.12)), 0.001, 0.2),
    'weapon_hot': lambda: fades(mix(band(noise(0.7), 2500, 9000) * np.linspace(0.2, 1, n_(0.7)) * env(n_(0.7), 0.35, 0.2) * 0.8, bell(660, 0.5, 0.16) * 0.7, at(bell(880, 0.45, 0.16) * 0.8, 0.16)), 0.005, 0.1),
    'weapon_blast': lambda: fades(mix(hit(210, 36, 0.8, 0.22) * 1.4, puff(0.8, 150, 4200, 0.001, 0.2), at(bell(390, 0.6, 0.16) * 0.5, 0.05), at(drops(0.6, 6, 900, 300) * 0.5, 0.22)), 0.001, 0.2),
    'flak_burst': lambda: fades(mix(hit(420, 90, 0.26, 0.07) * 1.1, puff(0.24, 900, 7000, 0.001, 0.05)), 0.001, 0.07),
    'chain_shot': lambda: fades(mix(puff(0.5, 700, 4000, 0.004, 0.12), *[at(bell(1150 + 90 * (k % 3), 0.08, 0.02) * 0.45, 0.045 * k) for k in range(10)]), 0.002, 0.08),
    'fire_vent': lambda: fades(mix(swell(1.7, 120, 1500, 0.35), swell(1.7, 1500, 5200, 0.6) * 0.35, puff(0.3, 200, 3000, 0.002, 0.09)), 0.004, 0.3),
    'orb_charge': lambda: fades(mix(sweep(300, 900, 0.7) * np.linspace(0.1, 1, n_(0.7)) * 0.5, sweep(452, 1350, 0.7) * np.linspace(0.1, 1, n_(0.7)) * 0.3, band(noise(0.7), 2500, 8000) * np.linspace(0, 0.35, n_(0.7))), 0.02, 0.06),
    'orb_shot': lambda: fades(mix(hit(980, 520, 0.16, 0.045), hit(1470, 790, 0.12, 0.03) * 0.4), 0.002, 0.06),
    'storm_rise': lambda: fades(mix(swell(2.0, 90, 700, 0.8), sweep(70, 210, 2.0) * np.linspace(0, 0.6, n_(2.0)), at(hit(90, 30, 1.0, 0.35) * 1.3, 0.95), at(puff(0.9, 120, 2200, 0.002, 0.25), 0.95)), 0.05, 0.3),
}

if __name__ == '__main__':
    for name, fn in SOUNDS.items():
        x = fn()
        save(os.path.join(os.path.dirname(os.path.dirname(PRUEBAS)), 'oceano', 'sonidos', name + '.wav'), x.copy())
        if '--apply' in sys.argv: save(os.path.join(ROOT, 'assets', 'sounds', 'flappy', name + '.wav'), x.copy())
