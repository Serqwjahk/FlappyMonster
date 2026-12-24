#!/usr/bin/env python3
# tools/sounds/trailgummy.py — los SONIDOS del camino del Gummy (docs/design/puzzle-rooms.md §§ 6, 7). Las piezas (ruido
# filtrado, envolventes, guardar a ≈ −12 dBFS) son las de tools/sounds/door.py.
#   platePress   (mechanics/plate_press.wav, 0,16 s) la placa se hunde: golpe corto y un clic
#   plateRelease (mechanics/plate_release.wav, 0,14 s) la placa sube: el clic y un toque más agudo
#   trailGo      (mechanics/trail_go.wav, 0,3 s) el Gummy echa a andar: dos notas que suben
#   trailBoom    (mechanics/trail_boom.wav, 0,45 s) explota: un globo que revienta, con humo
#   trailHome    (mechanics/trail_home.wav, 0,8 s) llega a su madriguera: cuatro notas que suben y la última se queda
#   popOut       (mechanics/pop_out.wav, 0,28 s) el Bloque sorpresa saca su objeto: toque y silbido que sube
#   popIn        (mechanics/pop_in.wav, 0,24 s) lo recoge: silbido que baja y toque
#   arrowFlip    (mechanics/arrow_flip.wav, 0,2 s) la Flecha se da la vuelta: dos clics, el segundo más agudo
#   spikesOut    (mechanics/spikes_out.wav, 0,3 s) los Pinchos retráctiles salen: roce metálico y golpe
#   spikesIn     (mechanics/spikes_in.wav, 0,22 s) se esconden: el roce al revés, más flojo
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


def note(f, d, k=1.0): return (np.sin(2 * np.pi * f * t_(d)) + 0.35 * np.sign(np.sin(2 * np.pi * f * t_(d)))) * env(n_(d), 0.003, d / 3) * k


def trail_go():
    return fades(mix(np.zeros(n_(0.3)), note(523, 0.12), at(note(784, 0.17), 0.1)), 0.002, 0.03)


def trail_boom():
    pop = sweep(520, 70, 0.16) * env(n_(0.16), 0.0008, 0.04) * 1.4
    crack = band(noise(0.1), 700, 4200) * env(n_(0.1), 0.0005, 0.02)
    smoke = low(noise(0.4), 900) * env(n_(0.4), 0.01, 0.1) * 0.6
    return fades(mix(np.zeros(n_(0.45)), pop, crack, at(smoke, 0.03)), 0.001, 0.05)


def trail_home():
    parts = [np.zeros(n_(0.8))]
    for i, f in enumerate((523, 659, 784)): parts.append(at(note(f, 0.13), i * 0.09))
    parts.append(at(note(1047, 0.5, 1.1), 0.27))
    return fades(mix(*parts), 0.002, 0.08)


def pop_out():
    return fades(mix(np.zeros(n_(0.28)), click(700, 0.8), at(sweep(260, 900, 0.18) * env(n_(0.18), 0.01, 0.07), 0.03)), 0.001, 0.03)


def pop_in():
    return fades(mix(np.zeros(n_(0.24)), sweep(820, 240, 0.15) * env(n_(0.15), 0.008, 0.06), at(click(520, 0.9), 0.15)), 0.001, 0.03)


def arrow_flip():
    return fades(mix(np.zeros(n_(0.2)), click(900, 0.8), at(click(1350, 0.8), 0.08), at(note(1350, 0.08, 0.25), 0.08)), 0.001, 0.03)


def ring(d, k=1.0): return sum(np.sin(2 * np.pi * f * t_(d)) for f in (2100, 3170, 4530)) / 3 * env(n_(d), 0.001, d / 4) * k


def spikes_out():
    slide = band(noise(0.06), 1800, 6000) * np.linspace(0.2, 1, n_(0.06))
    return fades(mix(np.zeros(n_(0.3)), slide, at(mix(ring(0.22, 0.6), sweep(240, 120, 0.08) * env(n_(0.08), 0.001, 0.025)), 0.05)), 0.001, 0.05)


def spikes_in():
    slide = band(noise(0.09), 1500, 5000) * np.linspace(1, 0.1, n_(0.09)) * 0.7
    return fades(mix(np.zeros(n_(0.22)), slide, at(sweep(200, 130, 0.08) * env(n_(0.08), 0.001, 0.025), 0.08)), 0.002, 0.03)


SOUNDS = [('plate_press', plate_press), ('plate_release', plate_release), ('trail_go', trail_go), ('trail_boom', trail_boom),
          ('trail_home', trail_home), ('pop_out', pop_out), ('pop_in', pop_in),
          ('arrow_flip', arrow_flip), ('spikes_out', spikes_out), ('spikes_in', spikes_in)]


def main():
    for name, fn in SOUNDS:
        x = fn()
        save(os.path.join(PRUEBAS, name + '.wav'), x.copy())
        if '--apply' in sys.argv: save(os.path.join(ROOT, 'assets/sounds/mechanics', name + '.wav'), x.copy())


if __name__ == '__main__': main()
