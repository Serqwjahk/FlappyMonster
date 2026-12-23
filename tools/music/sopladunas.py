#!/usr/bin/env python3
# tools/music/sopladunas.py
# sandblaster_boss "Levantapolvo": el tema del SOPLADUNAS, jefe del Desierto (zona 3 de la campaña Flappy). De la misma
# familia que jefes_flappy.py (su motor, su reparto y su mezcla se usan tal cual, importados) y con las mismas citas de tuffi.
# Las pistas de la zona (niveles y mapa) están en desierto.py. NO SE HA ESCUCHADO: solo números.
#
#   Mi menor (el v del La menor de la zona), 4/4 a 150 BPM, 8 + 72 compases (12,8 + 115,2 s)
#
# EL VENTILADOR COGE VUELTAS: el compás se acelera, 4+3+3+2+2+1+1 (golpes 0·4·7·10·12·14·15). Es la cabeza de la melodía,
#   del bajo, del bombo y del motor; ningún otro tema del juego lo tiene.
# Forma: intro (el ventilador arranca; LA LLAMADA acelerando) · A · A2 · V la tormenta (notas largas y rachas) · E LAS COPIAS
#   (la figura sale en varios sitios y tiembla; en Fa —el ♭II, el giro oscuro— es la falsa; la de verdad contesta en Mi menor) ·
#   A3 · D la cortina de arena (el tema grave y al doble de lento, y la arena cae en semicorcheas) · C · C2 estribillo · R (acaba como la intro)
# TUFFI: · V y C: sus acordes (VI V i VII) y la célula 1ª-3ª-7ª (en C la canta la melodía: Do Mi Si); la campana y la caña la
#          contestan solo donde la melodía se queda quieta · el bajo del usuario en los compases 4 de V y de C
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
    "", "", "0:B4/4 4:E5/3 7:G5/3 10:B5/6",                          # LA LLAMADA (Si-Mi-Sol-Si), cogiendo vueltas
    "0:B5/4 4:G5/3 7:E5/3 10:G5/2 12:F#5/2 14:E5/2",
    "0:C5/4 4:E5/3 7:G5/3 10:C6/6", "0:C6/4 4:A5/3 7:E5/3 10:A5/2 12:B5/2 14:C6/2",
    "0:B5/4 4:D#6/3 7:F#6/3 10:D#6/2 12:B5/2 14:A5/1 15:F#5/1", "0:D#5/4 4:F#5/3 7:B5/3"])
A7 = ["0:E5/4 4:B5/3 7:G5/3 10:E5/2 12:F#5/2 14:G5/1 15:A5/1", "0:B5/4 4:E6/3 7:B5/3 10:G5/4",
      "0:A5/4 4:C6/3 7:E6/3 10:C6/2 12:B5/2 14:A5/2", "0:B5/4 4:G5/3 7:E5/6",
      "0:G5/4 4:E6/3 7:C6/3 10:G5/2 12:A5/2 14:B5/1 15:C6/1", "0:E6/4 4:C6/3 7:A5/3 10:E5/2 12:A5/2 14:C6/2",
      "0:B5/4 4:D#6/3 7:F#6/3 10:E6/2 12:D#6/2 14:B5/2"]
A1 = ("Em Em Am Em C Am B7 B7", A7 + ["0:A5/4 4:F#5/3 7:B4/3 10:D#5/2 12:F#5/4"])
A2 = ("Em Em Am Em C Am B7 Em", A7 + ["0:E6/4 4:B5/3 7:G5/3 10:E5/5"])
V = ("Cmaj7 B7 Em7 D7 Cmaj7 B7 Em7 D7", [
    "0:G5/7 7:B5/3 10:E6/6", "0:D#6/7 7:B5/3 10:F#5/6", "0:G5/7 7:B5/3 10:D6/6", "0:C6/4 4:A5/3 7:F#5/8",
    "0:E5/1 1:G5/1 2:B5/1 3:E6/7 10:D6/2 12:C6/2 14:G5/2", "0:D#5/1 1:F#5/1 2:B5/1 3:F#6/7 10:D#6/2 12:B5/2 14:F#5/2",
    "0:E5/1 1:G5/1 2:B5/1 3:E6/7 10:D6/2 12:B5/2 14:G5/2", "0:F#5/3 3:A5/3 6:C6/3 9:A5/3 12:F#5/3"])
E = ("Em F Em Em Am F B7 B7", [
    "0:E5/2 2:G5/1 3:B5/4 8:G5/2 10:B5/1 11:E6/4", "0:F5/2 2:A5/1 3:C6/4 8:A5/2 10:C6/1 11:F6/4",   # las copias
    "0:B5/3 3:A5/1 4:G5/3 7:E5/5", "8:B4/2 10:E5/2 12:G5/3",                                       # la de verdad
    "0:A5/2 2:C6/1 3:E6/4 8:E5/2 10:A5/1 11:C6/4", "0:F5/2 2:A5/1 3:C6/4 8:A5/2 10:C6/1 11:F6/4",
    "0:F#6/3 3:E6/1 4:D#6/3 7:B5/5 12:A5/2 14:F#5/2", "0:D#5/4 4:F#5/3 7:B5/3"])
D = ("Am Am Em Em C C B7 B7", [
    "0:A4/8 8:C5/6 14:B4/2", "0:A4/4 4:E5/3 7:C5/3 10:A4/5", "0:G4/8 8:B4/6 14:A4/2", "0:G4/4 4:E5/3 7:B4/3 10:G4/5",
    "0:C5/8 8:E5/6 14:D5/2", "0:C5/4 4:G5/3 7:E5/3 10:C5/5", "0:D#5/4 4:F#5/3 7:A5/3 10:B5/2 12:D#6/2 14:F#6/2",
    "0:F#6/4 4:D#6/3 7:B5/3"])
C4 = ["0:C6/4 4:E6/3 7:B5/3 10:E6/2 12:D6/2 14:C6/2", "0:B5/4 4:D#6/3 7:A5/3 10:B5/2 12:D#6/4",  # (Do-Mi-Si: la célula de tuffi)
      "0:E6/4 4:G6/3 7:D6/3 10:B5/2 12:D6/2 14:E6/2", "0:D6/4 4:F#6/3 7:A5/3 10:C6/2 12:D6/4"]
C1 = ("Cmaj7 B7 Em7 D7 C Am B7 Em", C4 + [
    "0:E6/4 4:C6/3 7:G5/3 10:C6/2 12:D6/2 14:E6/2", "0:C6/4 4:E6/3 7:A5/3 10:B5/2 12:C6/4",
    "0:D#6/4 4:B5/3 7:F#5/3 10:A5/2 12:B5/2 14:D#6/2", "0:E6/4 4:B5/3 7:G5/3 10:B5/6"])
C2 = ("Cmaj7 B7 Em7 D7 C Am B7 Em", C4 + [
    "0:G6/4 4:E6/3 7:C6/3 10:E6/2 12:D6/2 14:C6/2", "0:E6/4 4:C6/3 7:A5/3 10:C6/2 12:B5/2 14:A5/2",
    "0:B5/4 4:D#6/3 7:F#6/3 10:E6/2 12:D#6/2 14:B5/2", "0:E6/4 4:G6/3 7:B5/3 10:E6/6"])


def partes(v):
    return [(t, ch, mel, 16, '') for t, (ch, mel) in (('intro', IN), ('A', A1), ('A2', A2), ('V', V), ('E', E), ('A3', A2), ('D', D),
                                                     ('C', C1), ('C2', C2), ('R', IN))]


# ══ EL ARREGLO ═══════════════════════════════════════════════════════════════════════════════════════════════════
SB = 28                                                              # (la nota más grave del slap: Mi1)
VUELTAS = ((0, 4), (4, 3), (7, 3), (10, 2), (12, 2), (14, 1), (15, 1))
I_COPIA = {'vol': [13, 9, 13, 8, 12, 7, 11, 6, 10, 6], 'sus': 7, 'vib': (0, 0.4, 14), 'duty': 0.125}      # tiembla: es falsa
I_ARENA = {'vol': [12, 8, 5, 3], 'sus': 2, 'duty': 0.25}


def voz(sg, R, v):
    for b, st, n, d in sg.mel:
        tag, k = sg.tag[b - 1], sg.pos[b - 1]
        if tag == 'E' and k in (1, 2, 5, 6):                         # las copias: la voz y la campana, que se turnan
            R.chip('lead', b, st, n, d, I_COPIA, release=1, gate=0.85)
            if st >= 8: R.chip('cita', b, st, n, d, JF.I_CAMPANA, q=F.q_n163, release=2)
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
    if lleno:                                                        # corcheas, con el acento en las vueltas
        for st in range(0, 14, 2): R.sl(b, st, r + (12 if st in (4, 10) else 7 if st == 8 and not R.rz(b, st, r + 7, 2) else 0), 2, 114 if st in (0, 4, 10) else 94)
    else:
        for (st, d), iv in zip(VUELTAS[:5], (0, 12, 0, 7, 0)): R.sl(b, st, r + iv, min(d, 3), 114 if st == 0 else 102)
    R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 98)


def motor(sg, R, b, vs):
    """el ventilador: la raíz en la sierra, cada vez más seguida"""
    for st, d in VUELTAS:
        R.chip('motor', b, st, JF.raiz(sg, b, st, 40), d, {'vol': [x * vs for x in (6, 11, 14, 12, 9, 6, 4)], 'sus': 3 * vs, 'drop': [-2, -1, -0.4]}, q=F.q_saw, release=1, gate=0.8)


def bateria(sg, R, b, nivel, k):
    for st, a in ((0, 1.0), (7, 0.85), (10, 0.9)) + (((14, 0.6),) if nivel >= 2 else ()) + (((2, 0.6),) if nivel >= 3 else ()): R.kick(b, st, a)
    for st in (4, 12): R.snare(b, st, 0.95 if nivel >= 2 else 0.85)
    if nivel >= 2: R.snare(b, 9, 0.28); R.snare(b, 15, 0.3)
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
    for i, st in enumerate((0, 4, 7)):
        r = JF.raiz(sg, b, 0, SB)
        R.sl(b, st, r + (0, 0, 12)[i], 2, 106 + 5 * i); R.kick(b, st); R.snare(b, st, 0.65 + 0.15 * i)
        R.acorde('stab', JF.BRASS, b, st, 2, 98 + 6 * i, 54, gate=0.7)
    R.golpe(b, 7, 108); R.timp(b, 7, 11, 3, 114); R.subida(b)


def banda(sg, R, v):
    for b in range(1, sg.NB + 1):
        tag, k, L = sg.tag[b - 1], sg.pos[b - 1], sg.slen[b - 1]
        if k == L and tag in ('intro', 'R'): final(sg, R, b); continue
        r = JF.raiz(sg, b, 0, SB)
        pah = lambda vel: [R.acorde('pizz', JF.PIZZ, b, st, 2, vel, 58, gate=0.7) for st in (2, 6, 10, 14)]
        golpes = lambda vel, sts=(4, 10): [R.acorde('stab', JF.BRASS, b, st, 1, vel, 54, gate=0.7) for st in sts]
        aspas = lambda vs, p='aspas': JF.helice(sg, R, b, vs, p)
        if tag == 'intro' and k <= 2:                                # el ventilador arranca
            motor(sg, R, b, 0.8 + 0.1 * k); viento(R, b, 0, 15, 6 + 3 * k)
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
            if niv == 3: R.colchon(b, 'trem', JF.TREM, 74); R.quinta(b, 0, 3, 92); R.quinta(b, 7, 2, 84)
            if k == 1: R.crash(b); R.timp(b, 0, 4, 4, 112)
            if k == 1 and niv == 3: R.golpe(b)
            if k == L: R.toms(b, 84)
        elif tag == 'V':                                             # LA TORMENTA: sopla media frase y luego empuja con todo
            fuerte = k > 4
            if k == 4: JF.camina(sg, R, b, SB + 12)
            else: bajo(sg, R, b, fuerte)
            bateria(sg, R, b, 2 if fuerte else 1, k); motor(sg, R, b, 0.6 + 0.05 * k)
            viento(R, b, 0, 15, 6 + k)
            R.colchon(b); R.colchon(b, 'trem', JF.TREM, 62 + 2 * k)
            if fuerte: R.colchon(b, 'coro', JF.CHOIR, 70, 57)
            if k in (1, 2, 5, 6): JF.responde(sg, R, b, 'cana', JF.I_CANA, 63, 2, 'tormenta', 1.0, gate=0.8)
            if k in (1, 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 5, 110)
            if k == L: R.redoble(b, 8, 0.3, 0.95)
        elif tag == 'E':                                             # LAS COPIAS: casi sin suelo; la de verdad trae la banda
            real = k in (3, 4, 7)
            if k == L:
                for st in (0, 4, 7): R.sl(b, st, r, 2, 108); R.kick(b, st); R.snare(b, st, 0.8); golpes(98, (st,))
                R.subida(b, 94); continue
            if real:
                bajo(sg, R, b, False); bateria(sg, R, b, 2, k); golpes(92, (0, 4)); motor(sg, R, b, 0.8)
                if k in (3, 7): R.crash(b); R.golpe(b, 0, 102)
            else:
                R.sl(b, 0, r, 6, 104); R.sl(b, 8, r + 7, 4, 94); R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 94)
                R.kick(b, 0); R.kick(b, 8, 0.7); viento(R, b, 0, 15, 5)
                for st in range(0, 16, 2): R.hat(b, st, JF.HAT_F)
                R.snare(b, 12, 0.6)
                R.colchon(b, 'trem', JF.TREM, 62)
        elif tag == 'D':                                             # LA CORTINA DE ARENA
            if k == L:
                for st in (0, 4, 7): R.sl(b, st, r, 2, 110); R.kick(b, st); R.snare(b, st, 0.8); golpes(100, (st,))
                R.golpe(b, 7, 106); R.subida(b, 96); continue
            R.sl(b, 0, r, 6, 110); R.sl(b, 7, r, 3, 94); R.sl(b, 10, r + 12, 4, 98); R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 96)
            R.kick(b, 0); R.kick(b, 7, 0.8); R.kick(b, 10, 0.6); R.snare(b, 8, 0.95)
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
            R.colchon(b, 'coro', JF.CHOIR, 74, 57); R.colchon(b, 'trem', JF.TREM, 74); golpes(96, (0, 4, 7))
            for st, d in VUELTAS[:6] if tag == 'C2' else VUELTAS[:3]: R.quinta(b, st, min(d, 3), 98 if st == 0 else 82, 0.8)
            if tag == 'C2': viento(R, b, 0, 15, 6)
            if k in (1, 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 4, 114)
            if k == 1: R.golpe(b)
            if k == L: R.toms(b, 92)


JF.PISTAS[TRACK] = dict(secs=partes, scale=ESCALA, tonic=(4, JF.MIN), title='Levantapolvo', env='SANDBLASTER',
                        bpm={'A': 150}, fr={'A': 6}, vname={'A': 'ventilador'})
JF.ARREGLO[TRACK] = (voz, banda)
JF.LV[TRACK] = {'A': {'lead': -2.5, 'sawlead': -4.5, 'gtr': -10.5, 'tos': -13, 'cana': -9}}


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
        base = os.path.join(PRUEBAS, TRACK)
        J.enc(np.concatenate([y, y[at:]]), base + '.ogg')
        J.enc(np.concatenate([y[-8 * SR:], y[at:at + 8 * SR], np.zeros((SR, 2))] * 2), base + '_costura.ogg')
        print(f'  previas en {PRUEBAS}')
        if os.environ.get('INSTALL'):
            sal = os.path.join(F.MUSIC_DIR, 'bosses', TRACK)
            J.export(y, at, sal); J.write_mid(os.path.join(F.MID_DIR, TRACK + '.mid'), sg, R)
            JF.mide_ogg(sal)
