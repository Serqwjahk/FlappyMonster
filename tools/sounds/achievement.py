#!/usr/bin/env python3
# tools/sounds/achievement.py — el sonido de ganar un LOGRO (id 'achievement', assets/sounds/ui/achievement.wav, ~0,95 s):
# dos notas de llamada (sol5 do6) y una campanita que se queda (mi6 con sol6 y do7 por encima, triángulos que se apagan).
# Corto, agudo y suave: suena encima de la música, de los golpes y de la fanfarria del nivel sin taparlos ni
# confundirse con ella (la fanfarria sube por do mayor en la octava de abajo y acaba en do6 con vibrato).
# Con las piezas de tools/sounds/jingles.py y hurry.py; tramo más fuerte de 100 ms a -12 dBFS. Biblioteca estándar.
#   python3 tools/sounds/achievement.py
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from hurry import SR, triangle, env, flat, mul, place, finish, write, report   # noqa: E402
from jingles import hz, note, bass   # noqa: E402

OUT = 'assets/sounds/ui/achievement.wav'


def bell(f, d, decay, g):
    n = int(SR * d)
    e = [g * a * b for a, b in zip(env(n, 0.002, decay), flat(n, 0.002, 0.08))]
    return mul(triangle(f, d), e)


def achievement():
    y = []
    place(y, note(hz('G5'), 0.07, 0.25, 0.2), 0.0)
    place(y, note(hz('C6'), 0.08, 0.25, 0.2), 0.08)
    place(y, note(hz('E6'), 0.22, 0.125, 0.12), 0.17)
    place(y, bell(hz('E6'), 0.75, 0.28, 0.9), 0.17)
    place(y, bell(hz('G6'), 0.72, 0.24, 0.55), 0.20)
    place(y, bell(hz('C7'), 0.69, 0.20, 0.35), 0.23)
    place(y, bass(hz('C5'), 0.30, 0.18, 0.5), 0.17)
    return y


if __name__ == '__main__':
    y = finish(achievement())
    write(OUT, y)
    report(OUT, y)
