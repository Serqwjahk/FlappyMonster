#!/usr/bin/env python3
# tools/sounds/breaks.py — ROMPERSE según el material (Materials.breakSound; 0.6.65): assets/sounds/traps/break_*.wav, con el
# tramo más fuerte de 100 ms a -12 dBFS. La piedra (block_break), la madera (props/box_break) y el hielo ya tenían el suyo.
#   break_dirt   un terrón: golpe sordo y grumos que caen          (tierra, césped, barro)
#   break_sand   se deshace: un soplo de arena que se derrama      (arena, ceniza)
#   break_snow   crujido apretado y blando, sin graves             (nieve)
#   break_metal  chasquido con anillo inarmónico y dos rebotes     (llave, casco, pincho suelto…)
#   enemy_burst  un enemigo revienta: golpe grave y estallido de pedacitos (antes, el ladrillo roto)
# Desde la raíz del repo:  python3 tools/sounds/breaks.py      Comprobados con números: NO se han escuchado.
import os, wave
import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
rng = np.random.default_rng(665)


def t_(d): return np.arange(int(SR * d)) / SR
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def band(x, lo, hi): return sosfilt(butter(2, [lo, hi], btype='band', fs=SR, output='sos'), x)
def env(d, a, k): return np.clip(t_(d) / a, 0, 1) * np.exp(-t_(d) / k)


def put(y, x, at, g=1.0):
    i = int(SR * at)
    n = min(len(x), len(y) - i)
    y[i:i + n] += x[:n] * g


def save(name, x):
    x = x - np.mean(x)
    n = int(SR * 0.1)
    best = max(np.mean(x[i:i + n] ** 2) for i in range(0, max(1, len(x) - n + 1), n // 4))
    x = np.clip(x * (10 ** (-12 / 20) / np.sqrt(best + 1e-12)), -0.98, 0.98)
    k = int(SR * 0.004)
    x[:16] *= np.linspace(0, 1, 16); x[-k:] *= np.linspace(1, 0, k)
    path = os.path.join('assets/sounds/traps', name + '.wav')
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    print('  %s  %.2f s  pico %.2f' % (path, len(x) / SR, np.max(np.abs(x))))


def dirt():
    y = np.zeros(int(SR * 0.42))
    f = np.geomspace(170, 70, int(SR * 0.14))
    put(y, np.sin(2 * np.pi * np.cumsum(f) / SR) * env(0.14, 0.002, 0.05)[:len(f)], 0, 0.9)
    put(y, band(noise(0.16), 250, 1500) * env(0.16, 0.001, 0.04), 0, 1.6)
    for i in range(7):                                       # (los grumos)
        put(y, band(noise(0.04), 300, 1100) * env(0.04, 0.001, 0.01), 0.07 + i * 0.04 + rng.uniform(0, 0.02), 0.9 * 0.78 ** i)
    return y


def sand():
    d = 0.5
    y = band(noise(d), 1500, 6500) * env(d, 0.012, 0.11)
    grain = (rng.uniform(0, 1, len(y)) > 0.985) * rng.uniform(-1, 1, len(y))       # (granos sueltos que se derraman)
    y += band(grain, 2500, 8000) * env(d, 0.05, 0.2) * 2.2
    put(y, band(noise(0.08), 180, 700) * env(0.08, 0.002, 0.025), 0, 0.9)
    return y


def snow():
    y = np.zeros(int(SR * 0.34))
    for i in range(9):                                       # (crujidos muy juntos: nieve apretada que cede)
        put(y, band(noise(0.035), 900, 3600) * env(0.035, 0.001, 0.009), i * 0.013 + rng.uniform(0, 0.006), 1.3 * 0.86 ** i)
    put(y, band(noise(0.3), 700, 2600) * env(0.3, 0.01, 0.07), 0.02, 0.45)
    return y


def metal():
    y = np.zeros(int(SR * 0.5))
    def clink(f, d, k):
        ring = sum(a * np.sin(2 * np.pi * f * r * t_(d)) for r, a in ((1, 1), (2.76, 0.55), (5.4, 0.25)))
        return ring * env(d, 0.0008, k) * 0.6 + band(noise(d), 2500, 9000) * env(d, 0.0005, 0.007)
    put(y, clink(740, 0.3, 0.06), 0)
    put(y, clink(980, 0.2, 0.035), 0.12, 0.45)
    put(y, clink(1240, 0.15, 0.025), 0.2, 0.25)
    return y


def burst():
    y = np.zeros(int(SR * 0.45))
    f = np.geomspace(240, 55, int(SR * 0.2))
    put(y, np.sin(2 * np.pi * np.cumsum(f) / SR) * env(0.2, 0.002, 0.07)[:len(f)], 0, 1.0)
    put(y, band(noise(0.25), 500, 3200) * env(0.25, 0.001, 0.05), 0, 1.3)
    for i in range(8):
        put(y, band(noise(0.03), 900, 4000) * env(0.03, 0.001, 0.007), 0.08 + i * 0.035 + rng.uniform(0, 0.02), 0.9 * 0.82 ** i)
    return y


if __name__ == '__main__':
    save('break_dirt', dirt()); save('break_sand', sand()); save('break_snow', snow()); save('break_metal', metal())
    save('enemy_burst', burst())
