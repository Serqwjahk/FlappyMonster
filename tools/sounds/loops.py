#!/usr/bin/env python3
# tools/sounds/loops.py — BUCLES para lo que suena mientras dura (src/audio/Voices.lua; 0.6.66): <sonido>_loop.wav, junto al suyo.
# No inventa nada: coge del sonido que ya existe su tramo sostenido (el más largo sin caer de la mitad de su fuerza). Los de RUIDO
# (viento, arena, agua, vapor): LONG s de ruido con el mismo espectro que ese tramo, que da la vuelta sin costura (repetir el tramo,
# de 0,2 s, se oiría como un aleteo). Los que tienen TONO: el propio tramo, cruzando su final con su principio a igual potencia.
# Desde la raíz del repo:  python3 tools/sounds/loops.py      Comprobados con números (la vuelta y la fuerza): NO se han escuchado.
import os, wave
import numpy as np

CROSS = 0.12                       # s de cruce entre el final y el principio
LONG = 1.9                         # s de los bucles de ruido
rng = np.random.default_rng(66)
NOISE = ['flappy/sand_pour', 'flappy/spout_up', 'flappy/frost_blow', 'bosses/sandblaster/sand_blow', 'bosses/swampsucker/suck_air',
         'props/wind_gust', 'props/steam_hiss', 'props/geyser_burst', 'traps/cryo_blast', 'water/flood_rise', 'water/flood_fall']
TONE = ['flappy/saw_buzz', 'mechanics/cablecar_move']


def read(p):
    with wave.open(p) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(float) / 32768
        return x.reshape(-1, w.getnchannels()).mean(1), w.getframerate()


def rms(x, n): return np.sqrt(np.convolve(x * x, np.ones(n) / n, 'same') + 1e-12)


def held(x, sr):
    e = rms(x, int(sr * 0.05))
    on = e > e.max() * 0.5
    best, start = (0, 0), None                                  # (el tramo seguido más largo)
    for i, v in enumerate(np.append(on, False)):
        if v and start is None: start = i
        elif not v and start is not None:
            if i - start > best[1] - best[0]: best = (start, i)
            start = None
    return x[best[0]:best[1]], e.max()


def noisy(y, sr):
    n, w = int(sr * LONG), 2048
    parts = [np.abs(np.fft.rfft(y[i:i + w] * np.hanning(w), w)) ** 2 for i in range(0, max(1, len(y) - w), w // 4)]
    mag = np.sqrt(np.interp(np.linspace(0, 1, n // 2 + 1), np.linspace(0, 1, w // 2 + 1), np.mean(parts, 0)))
    mag[0] = 0
    return np.fft.irfft(mag * np.exp(2j * np.pi * rng.uniform(0, 1, len(mag))), n)


def tonal(y, sr):
    c = min(int(sr * CROSS), len(y) // 3)
    k = np.linspace(0, np.pi / 2, c)
    out = y[:-c].copy()
    out[:c] = y[:c] * np.sin(k) + y[-c:] * np.cos(k)
    return out


if __name__ == '__main__':
    for s in NOISE + TONE:
        x, sr = read(f'assets/sounds/{s}.wav')
        y, top = held(x, sr)
        y = (noisy if s in NOISE else tonal)(y, sr)
        y = y * min(0.95 / np.abs(y).max(), top / np.sqrt(np.mean(y * y)))     # (tan fuerte como el sonido del que sale)
        path = f'assets/sounds/{s}_loop.wav'
        with wave.open(path, 'wb') as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
            w.writeframes((y * 32767).astype('<i2').tobytes())
        step = abs(y[0] - y[-1]) / np.percentile(np.abs(np.diff(y)), 99)
        e = rms(np.tile(y, 3), int(sr * 0.05))[len(y):2 * len(y)]
        print(f'{path:58} {len(y) / sr:4.2f} s  vuelta x{step:4.2f}  fuerza {20 * np.log10(e.min() / e.max()):5.1f} dB  rms {20*np.log10(np.sqrt(np.mean(y*y))):5.1f}')
