#!/usr/bin/env python3
# tools/sounds/crown.py — sonidos de LA CORONA (modo en línea, src/world/modes/crown.lua), con el tramo más fuerte de 100 ms a -12 dBFS:
#   crown_take   alguien se la pone: tres campanillas que suben y un destello
#   crown_lose   se le cae a quien la llevaba: dos notas que bajan y un rebote metálico
# Desde la raíz del repo:  python3 tools/sounds/crown.py
import numpy as np
from items import SR, save, t_, pulse


def bell(f, d):
    t = t_(d)
    return (np.sin(2 * np.pi * f * t) + 0.45 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t / 0.05)) * np.exp(-t / (d * 0.3))


def put(y, x, at, k=1.0):
    a = int(SR * at)
    y[a:a + len(x)] += x[:len(y) - a] * k


if __name__ == '__main__':
    y = np.zeros(int(SR * 0.55))
    for i, f in enumerate((784.0, 1046.5, 1568.0)):          # sol5 · do6 · sol6
        put(y, bell(f, 0.32), i * 0.07, 0.8)
        put(y, pulse(f, 0.08, 0.25), i * 0.07, 0.25)
    save('crown_take', y)
    y = np.zeros(int(SR * 0.5))
    for i, f in enumerate((698.5, 466.2)):                   # fa5 → la#4
        put(y, pulse(f, 0.14, 0.25), i * 0.09, 0.5)
    for at, k in ((0.22, 0.8), (0.33, 0.4)):
        put(y, bell(1244.5, 0.14), at, k)
    save('crown_lose', y)
