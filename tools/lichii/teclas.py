#!/usr/bin/env python3
"""Pulsa teclas en la pantalla virtual de lichii_nro.sh (XTEST). teclas.py "20:c 22:Down 25:Right*1.5" = segundo:tecla[*duración].
Mando por defecto de Lichii: A=c B=x X=v Y=z  L=q R=e  +=m -=n  cruceta=flechas  palanca izquierda=w/a/s/d"""
import sys
import threading
import time

from Xlib import X, XK, display
from Xlib.ext import xtest

t0 = time.time()
d = display.Display()
cerrojo = threading.Lock()


def pulsa(t, tecla, dur):
    kc = d.keysym_to_keycode(XK.string_to_keysym(tecla))
    time.sleep(max(0, t - (time.time() - t0)))
    for tipo, espera in ((X.KeyPress, dur), (X.KeyRelease, 0)):
        with cerrojo:
            xtest.fake_input(d, tipo, kc)
            d.sync()
        time.sleep(espera)
    print(f'{t:.1f}s {tecla} {dur:.2f}s (código {kc})', flush=True)


# (un hilo por pulsación: así se pueden mantener dos a la vez, p. ej. correr y saltar)
for p in sys.argv[1].split():
    t, resto = p.split(':', 1)
    tecla, _, dur = resto.partition('*')
    threading.Thread(target=pulsa, args=(float(t), tecla, float(dur or 0.15))).start()
