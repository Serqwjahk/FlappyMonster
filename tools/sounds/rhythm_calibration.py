#!/usr/bin/env python3
# tools/sounds/rhythm_calibration.py
# La PISTA DE CLICS para calibrar el retardo del duelo de ritmo (src/states/menu/RhythmCalibrateState.lua):
# assets/sounds/ui/rhythm_calibration.wav. 20 clics a 100 BPM (uno cada 0,6 s, el primero en 0): los 4 primeros, más
# agudos, son la entrada. Es UNA pista (no un clic por tiempo) para que suene por el mismo camino que la música.
#   python3 tools/sounds/rhythm_calibration.py      (al acabar comprueba que cada clic empieza en su sitio)
import os, sys, wave
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from ui import pulse                                                   # noqa: E402
from megacrabby import SR, env                                         # noqa: E402
import story                                                           # noqa: E402

BEAT, LEAD, N, LENGTH = 0.6, 4, 20, 12.6


def track():
    x = np.zeros(int(SR * LENGTH))
    for i in range(N):
        d = 0.09
        c = pulse(1760 if i < LEAD else 1175, d, 0.25) * env(int(SR * d), 0.0005, 0.03)
        a = int(round(i * BEAT * SR))
        x[a:a + len(c)] += c
    return x


if __name__ == '__main__':
    story.OUT = 'assets/sounds/ui'
    story.save('rhythm_calibration', track())
    with wave.open('assets/sounds/ui/rhythm_calibration.wav') as w:
        y = np.abs(np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(float))
    worst = 0
    for i in range(N):
        a = int(round(i * BEAT * SR))
        lo = max(0, a - int(0.05 * SR))
        seg = y[lo:a + int(0.05 * SR)]
        worst = max(worst, abs((lo + np.argmax(seg > seg.max() * 0.2) - a) / SR * 1000))
    print('  %d clics; el que más se desvía, %.2f ms' % (N, worst))
    assert worst < 1
