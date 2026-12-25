#!/usr/bin/env python3
# tools/sounds/beetle.py — LO SUYO del Escarabajo Rinoceronte Gigante (0.6.66; antes usaba los del Mega Crabby y ráfagas de viento):
# assets/sounds/bosses/giantbeetle/*.wav. Es un caparazón enorme: golpes huecos de quitina, no de pinza; y no ruge, CHIRRÍA (los
# escarabajos rinoceronte frotan el abdomen contra las alas).
#   roar      el chirrido: raspado muy rápido que se abre y se cierra, con un gruñido debajo
#   windup    rasca el suelo con la pata y baja el cuerno, cada vez más rápido (acaba al salir: `fit` en las voces)
#   step      una pata pesada: golpe seco y el roce de la uña
#   slam      aterriza: grave hondo y el caparazón que resuena
#   crash     embiste la pared: golpe, roca que cruje y cascotes; empieza YA (el retumbo de antes tardaba 0,46 s en oírse)
#   flop      cae de espaldas: el caparazón hueco contra el suelo y se balancea
#   hurt      chirrido corto que se rompe hacia abajo
#   toss      arranca el trozo de suelo
#   wings_loop / flail_loop   bucles: el zumbido de las alas · patas arriba, pataleando
# y assets/sounds/bosses/fall_loop.wav: el aire de algo enorme que cae (el tono lo pone su velocidad de verdad: las voces, `tone`).
# Desde la raíz del repo:  python3 tools/sounds/beetle.py      Comprobados con números: NO se han escuchado.
import os, wave
import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
rng = np.random.default_rng(666)
OUT = 'assets/sounds/bosses/giantbeetle'


def t_(d): return np.arange(int(SR * d)) / SR
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def band(x, lo, hi): return sosfilt(butter(2, [lo, hi], btype='band', fs=SR, output='sos'), x)
def env(d, a, k): return np.clip(t_(d) / a, 0, 1) * np.exp(-t_(d) / k)
def tone(f): return np.sin(2 * np.pi * np.cumsum(f) / SR)


def put(y, x, at, g=1.0):
    i = int(SR * at)
    n = min(len(x), len(y) - i)
    if n > 0: y[i:i + n] += x[:n] * g


def save(path, x, loop=False):
    x = x - np.mean(x)
    n = int(SR * 0.1)
    best = max(np.mean(x[i:i + n] ** 2) for i in range(0, max(1, len(x) - n + 1), n // 4))
    x = np.tanh(x * (10 ** (-12 / 20) / np.sqrt(best + 1e-12)) * 1.1) / 1.1
    if not loop: x[:16] *= np.linspace(0, 1, 16); x[-256:] *= np.linspace(1, 0, 256)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -0.98, 0.98) * 32767).astype('<i2').tobytes())
    print('  %-52s %.2f s  pico %.2f' % (path, len(x) / SR, np.abs(x).max()))


# caparazón: modos inarmónicos muy amortiguados
def shell(f, d, k):
    t = t_(d)
    return sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t / (k / (0.6 + 0.4 * m))) for m, a in ((1, 1), (1.62, 0.7), (2.41, 0.5), (3.77, 0.3)))
def thump(f0, f1, d, k): return tone(np.geomspace(f0, f1, int(SR * d))) * env(d, 0.002, k)
# raspado: ruido a golpes, `rate` por segundo (una lista: lo que va cambiando)
def rasp(rate, lo, hi, sharp=3): return band(rng.uniform(-1, 1, len(rate)), lo, hi) * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(rate) / SR)) ** sharp


def roar():
    d = 0.95; n = int(SR * d); u = np.linspace(0, 1, n)
    y = rasp(70 + 60 * np.sin(np.pi * u), 900, 4200) * np.sin(np.pi * u ** 0.6) * 1.6
    f = 85 + 45 * np.sin(np.pi * u ** 0.8)
    return y + np.tanh(3 * tone(f) * (0.7 + 0.3 * tone(np.full(n, 31.0)))) * np.sin(np.pi * u ** 0.7) * 0.5


def windup():
    d = 0.7; y = np.zeros(int(SR * d)); at, gap, g = 0.0, 0.17, 0.6
    while at < d - 0.09:
        put(y, rasp(np.linspace(120, 210, int(SR * 0.1)), 500, 2600, 2) * env(0.1, 0.012, 0.035), at, 1.5 * g)
        put(y, thump(120, 70, 0.08, 0.03), at, 0.8 * g)
        at += gap; gap = max(0.055, gap * 0.78); g = min(1, g + 0.09)
    u = np.linspace(0, 1, len(y))
    return y + tone(70 + 90 * u ** 2) * u ** 2 * 0.5


def step():
    y = np.zeros(int(SR * 0.2))
    put(y, thump(130, 60, 0.14, 0.04), 0, 1); put(y, shell(310, 0.08, 0.014), 0, 0.4)
    put(y, rasp(np.full(int(SR * 0.07), 190.0), 1200, 4000) * env(0.07, 0.004, 0.02), 0.03, 0.7)
    return y


def slam():
    y = np.zeros(int(SR * 0.55))
    put(y, thump(105, 38, 0.5, 0.16), 0, 1.3); put(y, shell(190, 0.3, 0.07), 0, 0.6)
    put(y, band(noise(0.25), 120, 900) * env(0.25, 0.001, 0.05), 0, 1.2)
    return y


def crash():
    y = np.zeros(int(SR * 0.95))
    put(y, thump(95, 34, 0.45, 0.14), 0, 1.3); put(y, shell(240, 0.25, 0.05), 0, 0.8)
    put(y, band(noise(0.3), 250, 2400) * env(0.3, 0.001, 0.05), 0, 1.4)
    for i in range(11):                                         # (la roca que cruje y los cascotes que se sueltan)
        at = 0.06 + 0.8 * (i / 11) ** 1.2
        put(y, band(noise(0.06), 300, 1900) * env(0.06, 0.001, 0.014), at + rng.uniform(0, 0.03), 0.9 * 0.84 ** i)
        put(y, thump(rng.uniform(110, 190), 70, 0.06, 0.02), at, 0.6 * 0.84 ** i)
    return y


def flop():
    y = np.zeros(int(SR * 0.62))
    put(y, thump(120, 46, 0.35, 0.1), 0, 1.2); put(y, shell(165, 0.4, 0.11), 0, 1.0)
    put(y, band(noise(0.12), 200, 1500) * env(0.12, 0.001, 0.03), 0, 1)
    for at, g in ((0.2, 0.5), (0.34, 0.3), (0.45, 0.18)): put(y, shell(205, 0.14, 0.04), at, g)     # (se balancea)
    return y


def hurt():
    d = 0.42; n = int(SR * d); u = np.linspace(0, 1, n)
    y = rasp(170 - 110 * u, 1100, 5000) * env(d, 0.003, 0.14) * 1.6
    return y + np.tanh(2 * tone(420 - 270 * u)) * env(d, 0.003, 0.1) * 0.45


def toss():
    y = np.zeros(int(SR * 0.3))
    put(y, band(noise(0.18), 200, 1700) * env(0.18, 0.004, 0.05), 0, 1.4); put(y, thump(90, 150, 0.12, 0.05), 0, 0.9)
    put(y, shell(280, 0.1, 0.02), 0.02, 0.4)
    return y


# BUCLES: todo con un número entero de vueltas en `d`, así el final empalma con el principio sin cruzar nada
def ring(d, lo, hi):                                            # ruido que da la vuelta (bandas en la frecuencia)
    n = int(SR * d); f = np.fft.rfftfreq(n, 1 / SR)
    m = np.exp(-((np.log2(np.maximum(f, 1)) - np.log2((lo * hi) ** 0.5)) / (np.log2(hi / lo) / 2)) ** 4)
    x = np.fft.irfft(m * np.exp(1j * rng.uniform(0, 2 * np.pi, len(f))), n)
    return x / np.abs(x).max()


def wings():
    d = 0.5; t = t_(d); beat = 2 * np.pi * 34 * t                # (34 aleteos por segundo)
    flap = (0.5 + 0.5 * np.sin(beat)) ** 2
    buzz = sum(np.sin(k * beat) / k for k in range(1, 14))
    return buzz * 0.35 + ring(d, 300, 2200) * flap * 1.1


def flail():
    d = 1.2; n = int(SR * d); y = np.zeros(n)
    def add(x, at, g): np.add.at(y, (int(SR * at) + np.arange(len(x))) % n, x * g)
    for i in range(12):                                         # (las uñas al aire y contra el caparazón)
        add(rasp(np.full(int(SR * 0.05), 230.0), 1300, 4500) * env(0.05, 0.003, 0.014), i * 0.1 + rng.uniform(0, 0.03), rng.uniform(0.5, 1))
    for at, g in ((0.0, 0.9), (0.6, 0.7)): add(shell(150, 0.2, 0.05), at, g)
    return y


def fall():
    d = 0.8; t = t_(d); w = 2 * np.pi * t
    whistle = np.sin(w * 880 + 1.1 * np.sin(w * 5)) + 0.35 * np.sin(w * 1320 + 0.8 * np.sin(w * 5))
    return whistle * 0.35 + ring(d, 350, 1800) * 0.9


if __name__ == '__main__':
    for f in (roar, windup, step, slam, crash, flop, hurt, toss): save(f'{OUT}/{f.__name__}.wav', f())
    save(f'{OUT}/wings_loop.wav', wings(), True); save(f'{OUT}/flail_loop.wav', flail(), True)
    save('assets/sounds/bosses/fall_loop.wav', fall(), True)
