#!/usr/bin/env python3
# tools/sounds/lava.py — la LAVA al entrar y al salir (assets/sounds/lava/): un "glop" espeso y grave (una burbuja gorda
# que baja al entrar y sube al salir) con un siseo corto de quemado. Nadie los ha escuchado aún.
# Desde la raíz del repo:  python3 tools/sounds/lava.py      (necesita numpy)
import os, wave
import numpy as np

SR = 44100
rng = np.random.default_rng(315)


def glop(dur, f0, f1, hiss):
    n = int(SR * dur)
    t = np.arange(n) / SR
    f = f0 * (f1 / f0) ** (t / dur)
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.sin(ph) * np.exp(-t / (dur * 0.35))
    for at, fb in ((0.09, 130), (0.17, 180), (0.24, 110)):          # burbujas que revientan detrás
        k = t >= at
        tt = t[k] - at
        y[k] += 0.4 * np.sin(2 * np.pi * (fb * tt + 420 * tt * tt)) * np.exp(-tt / 0.04)
    nz = rng.normal(size=n)
    nz = nz - np.convolve(nz, np.ones(9) / 9, mode='same')          # (solo lo agudo: siseo)
    y += hiss * nz * np.exp(-t / (dur * 0.3))
    y *= np.minimum(1, t / 0.004) * np.minimum(1, (dur - t) / 0.03)
    return y / np.abs(y).max() * 0.7


def save(name, y):
    path = os.path.join('assets', 'sounds', 'lava', name + '.wav')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(y, -1, 1) * 32767).astype('<i2').tobytes())
    print(path, '%.2f s' % (len(y) / SR))


if __name__ == '__main__':
    save('splash_in', glop(0.45, 170, 55, 0.10))
    save('splash_out', glop(0.34, 80, 190, 0.06))
