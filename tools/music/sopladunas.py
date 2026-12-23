#!/usr/bin/env python3
# tools/music/sopladunas.py
# sandblaster_boss "Levantapolvo": el tema del SOPLADUNAS, jefe del Desierto (zona 3 de la campaña Flappy). De la misma
# familia que jefes_flappy.py (su motor, su reparto y su mezcla se usan tal cual, importados) y con las mismas citas de tuffi.
# Las pistas de la zona (niveles y mapa) están en desierto.py. NO SE HA ESCUCHADO: solo números.
#
#   Mi menor (el v del La menor de la zona), 4/4 a 150 BPM, 8 + 72 compases (12,8 + 115,2 s)
#
# v2 (2026-12-23). El usuario, tras oír la v1 (los tres temas de la zona), en resumen: están bien, pero la melodía y su progresión/desarrollo es algo
#   rara, algo no muy disfrutable… que intente algo más estándar. En la v1 el compás que se acelera (4+3+3+2+2+1+1) lo mandaba todo,
#   la melodía incluida: el tiempo 3 no sonaba nunca. Ahora manda la CANCIÓN; el ventilador se queda en la intro, la tormenta y el motor.
#
# EL GANCHO (2 compases): Mi Mi SI — La Sol Fa# | Sol La Sol Fa# MI. "Puf, puf, PUUUH": dos soplidos cortos y uno largo que salta arriba, y
#   cae por grados. Es el gancho de la zona (salta, se queda y rueda) en corcheas, con mala uva. La banda da los dos soplidos con él.
# Forma: intro (el ventilador arranca; LA LLAMADA en negras) · A · A2 · V la tormenta (notas largas) · E LAS COPIAS (a golpes: la cabeza del
#   gancho, y su copia que tiembla la repite; en Fa —el ♭II, el giro oscuro— también; la de verdad trae la banda) · A3 · D la cortina de
#   arena (el gancho grave y lento, contestado con el final del tema de los niveles; la arena cae en semicorcheas) · C · C2 estribillo · R
# TUFFI: · V y C: sus acordes (VI V i VII); la célula 1ª-3ª-7ª la canta la melodía en el compás 5 de C (Do Mi Si), y la caña la
#          contesta solo donde la melodía se queda quieta · el bajo del usuario en los compases 4 de V y de C
#        · A: la célula en las aspas (semicorcheas flojas). La melodía del usuario no suena nunca entera.
#
#   ~/.venvs/fm-music/bin/python tools/music/sopladunas.py    previas en FlappyMonster_pruebas/desierto_musica/
#   REPORT=1 → solo números · INSTALL=1 → además, assets/music/bosses/sandblaster_boss_intro|_loop.ogg + mid/
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import famicom as F
from famicom import SR
import jefes_flappy as JF
import desierto as DS
import pantano as PT
import worlds_nes as W

J, T = JF.J, JF.T
TRACK = 'sandblaster_boss'
PRUEBAS = DS.PRUEBAS

# ══ LA COMPOSICIÓN ═══════════════════════════════════════════════════════════════════════════════════════════════
ESCALA = {4, 6, 7, 9, 11, 0, 2}                                      # Mi menor (Re# solo con Si7; Fa natural solo con su acorde)
IN = ("Em Em Em Em C Am B7 B7", [
    "", "",
    "0:B4/4 4:E5/4 8:G5/4 12:B5/4", "0:G5/2 2:A5/2 4:G5/2 6:F#5/2 8:E5/6",
    "0:C5/4 4:E5/4 8:G5/4 12:C6/4", "0:C6/2 2:B5/2 4:A5/2 6:E5/2 8:A5/6",
    "0:B5/2 2:B5/2 4:D#6/6 10:E6/2 12:F#6/4", "0:D#6/4 4:B5/4 8:B5/3"])
A6 = ["0:E5/2 2:E5/2 4:B5/6 10:A5/2 12:G5/2 14:F#5/2",
      "0:G5/2 2:A5/2 4:G5/2 6:F#5/2 8:E5/6",
      "0:E5/2 2:E5/2 4:C6/6 10:B5/2 12:A5/2 14:G5/2",
      "0:A5/2 2:B5/2 4:C6/2 6:B5/2 8:A5/6",
      "0:E5/2 2:E5/2 4:B5/6 10:A5/2 12:G5/2 14:F#5/2",
      "0:G5/2 2:A5/2 4:B5/2 6:D6/2 8:B5/6"]
A1 = ("Em Em C Am Em G Am B7", A6 + ["0:C6/4 4:B5/2 6:A5/2 8:E5/4 12:A5/4", "0:B5/2 2:C6/2 4:B5/2 6:A5/2 8:F#5/4 12:D#5/4"])
A2 = ("Em Em C Am Em G B7 Em", A6 + ["0:B5/2 2:C6/2 4:B5/2 6:A5/2 8:F#5/4 12:D#5/4", "0:G5/2 2:F#5/2 4:E5/9"])
V = ("Cmaj7 B7 Em7 D7 Cmaj7 B7 Em7 B7", [
    "0:G5/4 4:E5/4 8:G5/4 12:C6/4", "0:B5/6 6:A5/2 8:F#5/6",
    "0:B5/4 4:G5/4 8:B5/4 12:E6/4", "0:D6/6 6:C6/2 8:A5/6",
    "0:E6/4 4:C6/4 8:G5/4 12:C6/4", "0:D#6/4 4:F#6/4 8:B5/6",
    "0:E6/4 4:B5/4 8:G5/4 12:B5/4", "0:A5/4 4:F#5/4 8:B5/6"])
E = ("Em Em F F Em Am B7 B7", [
    "0:E5/2 2:E5/2 4:B5/6", "0:E5/2 2:E5/2 4:B5/6",
    "0:F5/2 2:F5/2 4:C6/6", "0:F5/2 2:F5/2 4:C6/6",
    "0:E5/2 2:E5/2 4:B5/6 10:A5/2 12:G5/4", "0:A5/2 2:A5/2 4:E6/6 10:D6/2 12:C6/4",
    "0:B5/2 2:B5/2 4:D#6/2 6:B5/2 8:F#6/4 12:D#6/4", "0:B5/4 4:B5/4 8:B5/3"])
D = ("Am Am C G Am C B7 B7", [
    "0:A4/4 4:A4/4 8:E5/8", "0:E5/2 2:D5/2 4:C5/4 8:A4/6",
    "0:C5/4 4:C5/4 8:G5/8", "0:A5/2 2:B5/2 4:G5/4 8:D5/6",
    "0:C5/4 4:C5/4 8:A5/8", "0:G5/2 2:A5/2 4:G5/4 8:E5/6",
    "0:B4/2 2:D#5/2 4:F#5/2 6:A5/2 8:B5/4 12:D#6/4", "0:F#6/4 4:D#6/4 8:B5/3"])
C6 = ["0:C6/2 2:C6/2 4:E6/6 10:D6/2 12:C6/2 14:B5/2",
      "0:B5/2 2:B5/2 4:D#6/6 10:E6/2 12:D#6/2 14:B5/2",
      "0:B5/2 2:B5/2 4:G6/6 10:F#6/2 12:E6/2 14:D6/2",
      "0:D6/2 2:E6/2 4:D6/2 6:C6/2 8:A5/6",
      "0:C6/4 4:E6/4 8:B5/6 14:G5/2",
      "0:A5/4 4:C6/4 8:E6/6"]
C1 = ("Cmaj7 B7 Em7 D7 Cmaj7 Am B7 Em", C6 + ["0:D#6/2 2:E6/2 4:D#6/2 6:B5/2 8:F#5/4 12:B5/4", "0:G5/2 2:F#5/2 4:E5/9"])
C2 = ("Cmaj7 B7 Em7 D7 Cmaj7 Am B7 Em", C6 + ["0:D#6/2 2:E6/2 4:D#6/2 6:B5/2 8:F#6/4 12:D#6/4", "0:G6/2 2:F#6/2 4:E6/9"])


def partes(v):
    return [(t, ch, mel, 16, '') for t, (ch, mel) in (('intro', IN), ('A', A1), ('A2', A2), ('V', V), ('E', E), ('A3', A2), ('D', D),
                                                     ('C', C1), ('C2', C2), ('R', IN))]


# ══ EL ARREGLO ═══════════════════════════════════════════════════════════════════════════════════════════════════
SB = 28                                                              # (la nota más grave del slap: Mi1)
SOPLIDO = ((0, 2), (2, 2), (4, 4), (8, 4), (12, 4))                  # puf, puf, PUUUH
VUELTAS = ((0, 4), (4, 3), (7, 3), (10, 2), (12, 2), (14, 1), (15, 1))
I_COPIA = {'vol': [13, 9, 13, 8, 12, 7, 11, 6, 10, 6], 'sus': 7, 'vib': (0, 0.4, 14), 'duty': 0.125}      # tiembla: es falsa
I_ARENA = {'vol': [12, 8, 5, 3], 'sus': 2, 'duty': 0.25}


def voz(sg, R, v):
    for b, st, n, d in sg.mel:
        tag, k = sg.tag[b - 1], sg.pos[b - 1]
        if tag == 'E' and k in (2, 4):                               # la copia: la misma frase, temblando
            R.chip('lead', b, st, n, d, I_COPIA, release=1, gate=0.85); R.chip('cita', b, st, n, d, JF.I_CAMPANA, q=F.q_n163, release=2)
            continue
        if tag in ('intro', 'R'):
            R.gm('horn', JF.TRUMPET, b, st, n, d, 100, gate=0.88)
            if tag == 'R': R.chip('dbl', b, st, n, d, J.I_DBL, release=2)
        else: R.chip('lead', b, st, n, d, JF.I_VOZ, release=2, gate=0.92)
        R.chip('sawlead', b, st, n - 12, d, JF.I_RONCA if tag == 'D' else JF.I_SIERRA, q=F.q_saw, release=2, gate=0.92)
        if tag in ('A3', 'C2'): R.chip('dbl', b, st, n, d, J.I_DBL, release=2)
        if tag == 'D': R.chip('fagot', b, st, n, d, JF.I_FAGOT, q=F.q_n163, release=3)


def viento(R, b, st, pasos, tope=12):
    """una racha que crece y se va (canal 'tos': ruido hondo)"""
    n = pasos * JF.PISTAS[TRACK]['fr']['A']
    R.NZ['tos'].hit(R.sg.t(b, st), [int(round(8 - 3 * np.sin(np.pi * i / n))) for i in range(n)],
                    [max(0, int(round(tope * np.sin(np.pi * (i / n) ** 1.4)))) for i in range(n)])


def bajo(sg, R, b, lleno):
    r = JF.raiz(sg, b, 0, SB)
    if lleno:                                                        # corcheas, con la octava en 4 y 12 (con la caja)
        for st in range(0, 14, 2): R.sl(b, st, r + (12 if st in (4, 12) else 0), 2, 114 if st % 4 == 0 else 96)
    else:
        for st, d, iv in ((0, 2, 0), (2, 2, 0), (4, 4, 12), (8, 3, 0), (12, 2, 0)): R.sl(b, st, r + iv, d, 114 if st in (0, 8) else 102)
    R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 98)


def motor(sg, R, b, vs, ritmo=SOPLIDO):
    """el ventilador: la raíz en la sierra; con VUELTAS, cada vez más seguida"""
    for st, d in ritmo:
        R.chip('motor', b, st, JF.raiz(sg, b, st, 40), d, {'vol': [x * vs for x in (6, 11, 14, 12, 9, 6, 4)], 'sus': 3 * vs, 'drop': [-2, -1, -0.4]}, q=F.q_saw, release=1, gate=0.8)


def bateria(sg, R, b, nivel, k):
    for st, a in ((0, 1.0), (2, 0.7), (8, 0.95)) + (((10, 0.65),) if nivel >= 2 else ()) + (((14, 0.6),) if nivel >= 3 else ()): R.kick(b, st, a)
    for st in (4, 12): R.snare(b, st, 0.95 if nivel >= 2 else 0.85)
    if nivel >= 2: R.snare(b, 7, 0.26); R.snare(b, 15, 0.3)
    if k % 4 == 0: R.snare(b, 14, 0.5); R.snare(b, 15, 0.7)
    for st in range(16):
        if st % 2 == 0 or nivel >= 2: R.hat(b, st, JF.HAT if st % 4 == 2 else JF.HAT_F if st % 2 == 0 else [2, 1])


def arena(sg, R, b, vs):
    """la cortina: el acorde cae en semicorcheas, dos octavas, y vuelve a caer"""
    for st in range(16):
        vs_ = J.place(None, sg.chord(b, st), 64)[:6]
        n = vs_[::-1][st % 6]
        if not R.rz(b, st, n, 1): R.chip('arp', b, st, n, 1, dict(I_ARENA, vol=[x * vs * (1 if st % 6 == 0 else 0.75) for x in I_ARENA['vol']]), release=1)


def final(sg, R, b):
    """el último compás de la intro y de R (iguales): tres golpes de aspa y se para el aire"""
    for i, st in enumerate((0, 4, 8)):
        r = JF.raiz(sg, b, 0, SB)
        R.sl(b, st, r + (0, 0, 12)[i], 2, 106 + 5 * i); R.kick(b, st); R.snare(b, st, 0.65 + 0.15 * i)
        R.acorde('stab', JF.BRASS, b, st, 2, 98 + 6 * i, 54, gate=0.7)
    R.golpe(b, 8, 108); R.timp(b, 8, 11, 3, 114); R.subida(b)


def banda(sg, R, v):
    for b in range(1, sg.NB + 1):
        tag, k, L = sg.tag[b - 1], sg.pos[b - 1], sg.slen[b - 1]
        if k == L and tag in ('intro', 'R'): final(sg, R, b); continue
        r = JF.raiz(sg, b, 0, SB)
        pah = lambda vel: [R.acorde('pizz', JF.PIZZ, b, st, 2, vel, 58, gate=0.7) for st in (2, 6, 10, 14)]
        golpes = lambda vel, sts=(4, 12): [R.acorde('stab', JF.BRASS, b, st, 1, vel, 54, gate=0.7) for st in sts]
        aspas = lambda vs, p='aspas': JF.helice(sg, R, b, vs, p)
        if tag == 'intro' and k <= 2:                                # el ventilador arranca
            motor(sg, R, b, 0.8 + 0.1 * k, VUELTAS); viento(R, b, 0, 15, 6 + 3 * k)
            for st, d in VUELTAS:
                R.kick(b, st, 0.85); R.hat(b, st, [7, 4, 2, 1], 5)
                if k == 2: R.sl(b, st, r, d if d < 3 else 2, 98 + st // 2)
            if k == 1: R.crash(b); R.timp(b, 0, 4, 6, 106); R.sl(b, 0, r, 8, 104); R.sl(b, 8, r + 7, 8, 96)
            else: aspas(0.9); R.redoble(b, 12, 0.3, 0.8)
        elif tag in ('intro', 'R'):
            bajo(sg, R, b, tag == 'R' or k >= 5); bateria(sg, R, b, 2 if tag == 'R' or k >= 5 else 1, k); motor(sg, R, b, 0.7); aspas(0.9); pah(84)
            if tag == 'R' or k >= 5: R.colchon(b, 'trem', JF.TREM, 70)
            if k in (3, 5) or (tag == 'R' and k == 1): R.crash(b)
            if k == L - 1: R.redoble(b, 8, 0.3, 0.95); R.toms(b)
        elif tag in ('A', 'A2', 'A3'):
            niv = {'A': 1, 'A2': 2, 'A3': 3}[tag]
            bajo(sg, R, b, niv > 1); bateria(sg, R, b, niv, k); pah(90 if niv == 1 else 84)
            motor(sg, R, b, 0.7); aspas(0.8)
            if niv > 1: R.colchon(b); golpes(88)
            if niv == 3: R.colchon(b, 'trem', JF.TREM, 74); R.quinta(b, 0, 2, 92); R.quinta(b, 2, 2, 84); R.quinta(b, 4, 4, 92)
            if k == 1: R.crash(b); R.timp(b, 0, 4, 4, 112)
            if k == 1 and niv == 3: R.golpe(b)
            if k == L: R.toms(b, 84)
        elif tag == 'V':                                             # LA TORMENTA: sopla media frase y luego empuja con todo
            fuerte = k > 4
            if k == 4: JF.camina(sg, R, b, SB + 12)
            else: bajo(sg, R, b, fuerte)
            bateria(sg, R, b, 2 if fuerte else 1, k); motor(sg, R, b, 0.6 + 0.05 * k, VUELTAS if k in (4, 8) else SOPLIDO)
            viento(R, b, 0, 15, 6 + k)
            R.colchon(b); R.colchon(b, 'trem', JF.TREM, 62 + 2 * k)
            if fuerte: R.colchon(b, 'coro', JF.CHOIR, 70, 57)
            if k in (2, 4, 6): JF.responde(sg, R, b, 'cana', JF.I_CANA, 63, 2, 'tormenta', 1.0, gate=0.8)
            if k in (1, 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 5, 110)
            if k == L: R.redoble(b, 8, 0.3, 0.95)
        elif tag == 'E':                                             # LAS COPIAS: a golpes, y casi sin suelo; la de verdad trae la banda
            if k == L:
                for st in (0, 4, 8): R.sl(b, st, r, 2, 108); R.kick(b, st); R.snare(b, st, 0.8); golpes(98, (st,))
                R.subida(b, 94)
            elif k >= 5:
                bajo(sg, R, b, False); bateria(sg, R, b, 2, k); golpes(92, (0, 2, 4)); motor(sg, R, b, 0.8)
                if k == 5: R.crash(b); R.golpe(b, 0, 102)
            elif k in (1, 3):                                        # la de verdad: la banda da los tres soplidos y se calla
                for st, d in SOPLIDO[:3]:
                    R.sl(b, st, r + (12 if st == 4 else 0), d, 110); R.kick(b, st); R.snare(b, st, 0.6 + 0.08 * st); golpes(96, (st,))
                for st in range(8, 16, 2): R.hat(b, st, JF.HAT_F)
                if k == 1: R.crash(b)
            else:                                                    # la copia: solo el viento, el plato y un colchón
                R.sl(b, 0, r, 6, 96); R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 94); R.kick(b, 0, 0.7); viento(R, b, 0, 15, 6)
                for st in range(0, 16, 2): R.hat(b, st, JF.HAT_F)
                R.colchon(b, 'trem', JF.TREM, 62)
                R.redoble(b, 12, 0.25, 0.7)
        elif tag == 'D':                                             # LA CORTINA DE ARENA
            if k == L:
                for st in (0, 4, 8): R.sl(b, st, r, 2, 110); R.kick(b, st); R.snare(b, st, 0.8); golpes(100, (st,))
                R.golpe(b, 8, 106); R.subida(b, 96); continue
            R.sl(b, 0, r, 6, 110); R.sl(b, 6, r, 2, 94); R.sl(b, 8, r + 12, 5, 98); R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 96)
            R.kick(b, 0); R.kick(b, 6, 0.8); R.kick(b, 14, 0.5); R.snare(b, 8, 0.95)
            for st in range(0, 16, 4): R.hat(b, st, [6, 3, 1], 4)
            arena(sg, R, b, 0.8 + 0.03 * k); viento(R, b, 0, 15, 7)
            R.colchon(b, 'trem', JF.TREM, 56 + 3 * k)
            if k >= 5: R.colchon(b, 'coro', JF.CHOIR, 64 + 2 * k, 57)
            if k in (1, 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 8, 110)
            if k == L - 1: R.redoble(b, 0, 0.2, 0.95)
        else:                                                        # EL ESTRIBILLO
            if k == 4: JF.camina(sg, R, b, SB + 12)
            else: bajo(sg, R, b, True)
            bateria(sg, R, b, 3, k); motor(sg, R, b, 0.6); aspas(0.7, 'estribillo')
            R.colchon(b, 'coro', JF.CHOIR, 74, 57); R.colchon(b, 'trem', JF.TREM, 74); golpes(96, (0, 2, 4))
            for st, d in SOPLIDO if tag == 'C2' else SOPLIDO[:3]: R.quinta(b, st, min(d, 3), 98 if st == 0 else 82, 0.8)
            if tag == 'C2': viento(R, b, 0, 15, 6)
            if k in (1, 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 4, 114)
            if k == 1: R.golpe(b)
            if k == L: R.toms(b, 92)


JF.PISTAS[TRACK] = dict(secs=partes, scale=ESCALA, tonic=(4, JF.MIN), title='Levantapolvo', env='SANDBLASTER',
                        bpm={'A': 150}, fr={'A': 6}, vname={'A': 'ventilador'})
JF.ARREGLO[TRACK] = (voz, banda)
JF.LV[TRACK] = {'A': {'lead': -2.5, 'sawlead': -4.5, 'gtr': -11.5, 'tos': -13, 'cana': -9, 'stab': -10.5, 'trem': -11, 'pad': -12, 'pizz': -9, 'motor': -11}}


def compara(sg):
    """la serie de notas más larga en común (por intervalos) con la melodía del usuario en tuffi, y con las demás pistas"""
    iv = lambda ns: [int(q) for q in np.diff(ns)]
    usu = iv([m[2] for i, x in enumerate(T.THEME) for m in W.P(i + 1, x)]); mio = iv([m[2] for m in sg.mel])
    mejor, fila = 0, [0] * (len(usu) + 1)
    for p in mio:
        fila = [0] + [fila[j] + 1 if p == q else 0 for j, q in enumerate(usu)]
        mejor = max(mejor, *fila)
    print(f'  con la melodía de tuffi: como mucho {mejor + 1} notas seguidas de 64')
    print('  series de 7 intervalos en común con otras pistas:', {k: x for k, x in PT.parecidos(sg, TRACK).items() if k != TRACK} or 'ninguna')


if __name__ == '__main__':
    res = JF.construye(TRACK, 'A')
    JF.informe(TRACK, 'A', *res)
    sg, R, y, n, at = res[0], res[1], res[4], res[5], res[6]
    compara(sg)
    if not os.environ.get('REPORT'):
        os.makedirs(PRUEBAS, exist_ok=True)
        base = os.path.join(PRUEBAS, TRACK + '_v2')
        J.enc(np.concatenate([y, y[at:]]), base + '.ogg')
        J.enc(np.concatenate([y[-8 * SR:], y[at:at + 8 * SR], np.zeros((SR, 2))] * 2), base + '_costura.ogg')
        print(f'  previas en {PRUEBAS}')
        if os.environ.get('INSTALL'):
            sal = os.path.join(F.MUSIC_DIR, 'bosses', TRACK)
            J.export(y, at, sal); J.write_mid(os.path.join(F.MID_DIR, TRACK + '.mid'), sg, R)
            JF.mide_ogg(sal)
