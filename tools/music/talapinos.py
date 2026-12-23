#!/usr/bin/env python3
# tools/music/talapinos.py
# pinechopper_boss "¡Árbol Va!": el tema del TALAPINOS, jefe de la Taiga (zona 4 de la campaña Flappy). De la misma familia
# que jefes_flappy.py y sopladunas.py (su motor, su reparto y su mezcla se usan tal cual, importados) y con las mismas citas de
# tuffi. Las pistas de la zona (niveles y mapa) están en taiga.py. NO SE HA ESCUCHADO: solo números.
#
#   Do# menor (el tono de la zona, con Sol#7), 4/4 a 147 BPM, 8 + 72 compases (13,06 + 117,55 s)
#
# LOS ZANCOS Y LA SIERRA: el tema alterna dos andares. Compás impar, los ZANCOS: 6+2+6+2, dos pisotones cojos. Compás par, la
#   SIERRA de la zona: 1+2+3+4+3+2+1, que va y viene. Los comparten melodía, bajo, bombo y motor.
# Forma: intro (se acerca a zancadas; LA LLAMADA) · A · A2 · T LOS TRONCOS (la marca parpadea tres veces, y el tronco cae) ·
#   V LA SIERRA CRUZA Y VUELVE (notas largas; los compases 5-8 son los 4-1 DEL REVÉS, melodía y acordes) · J LA NIEVE EN LA
#   CALDERA (el tema hundido en Re, el ♭II, el giro oscuro; el motor se ahoga, se sacude y arranca) · P EL PARAGUAS (el tema de
#   puntillas; la primera sacudida se lo cierra y vuelve la sierra) · C · C2 estribillo · R (acaba como la intro)
# TUFFI: · V y C: sus acordes (VI V i VII) y la célula 1ª-3ª-7ª (en C la canta la melodía: La Do# Sol#); la campana y la caña la
#          contestan solo donde la melodía se queda quieta · el bajo del usuario en los compases 4 de V, de C y de C2
#        · A: la célula en las semicorcheas flojas del motor. La melodía del usuario no suena nunca entera.
#
#   ~/.venvs/fm-music/bin/python tools/music/talapinos.py    previas en FlappyMonster_pruebas/taiga_musica/
#   REPORT=1 → solo números · INSTALL=1 → además, assets/music/bosses/pinechopper_boss_intro|_loop.ogg + mid/
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import famicom as F
from famicom import SR
import jefes_flappy as JF
import sopladunas as SD
import taiga as TG

J = JF.J
TRACK = 'pinechopper_boss'
PRUEBAS = TG.PRUEBAS

# ══ LA COMPOSICIÓN ═══════════════════════════════════════════════════════════════════════════════════════════════
ESCALA = {1, 3, 4, 6, 8, 9, 11, 0}                                   # Do# menor (Si# solo con Sol#7; el Re, con su acorde)
IN = ("C#m C#m C#m C#m A F#m G#7 G#7", [
    "", "", "0:G#4/6 6:C#5/2 8:E5/4 12:G#5/4",                       # LA LLAMADA (Sol#-Do#-Mi-Sol#), a zancadas
    "0:G#5/1 1:F#5/2 3:E5/3 6:C#5/4 10:E5/6",
    "0:C#5/6 6:E5/2 8:A5/4 12:C#6/4", "0:C#6/1 1:B5/2 3:A5/3 6:F#5/4 10:A5/3 13:C#6/3",
    "0:C6/6 6:D#6/2 8:F#6/4 12:D#6/2 14:C6/2", "0:G#5/3 3:C6/3 6:D#6/4"])
A7 = ["0:C#5/6 6:G#5/2 8:E5/6 14:D#5/2", "0:C#5/1 1:D#5/2 3:E5/3 6:C#6/4 10:G#5/3 13:F#5/2 15:E5/1",
      "0:A5/6 6:E5/2 8:C#5/6 14:B4/2", "0:A4/1 1:B4/2 3:C#5/3 6:F#5/4 10:A5/3 13:G#5/2 15:F#5/1",
      "0:G#5/6 6:C#6/2 8:E6/6 14:D#6/2", "0:C#6/1 1:B5/2 3:A5/3 6:E5/4 10:A5/3 13:B5/2 15:C#6/1",
      "0:D#6/6 6:C6/2 8:G#5/4 12:F#5/2 14:D#5/2"]
A1 = ("C#m C#m A F#m C#m A G#7 G#7", A7 + ["0:C5/1 1:C#5/2 3:D#5/3 6:G#5/4 10:F#5/3 13:D#5/3"])
A2 = ("C#m C#m A F#m C#m A G#7 C#m", A7 + ["0:C#5/1 1:C#5/2 3:G#5/3 6:E5/4 10:C#5/4"])
T = ("C#m C#m A A F#m F#m G#7 G#7", [
    "0:G#5/2 2:G#5/2 4:G#5/2 8:E6/1 9:C#6/1 10:G#5/1 11:E5/1 12:C#5/4", "0:C#5/1 1:D#5/2 3:E5/3 6:G#5/4",
    "0:A5/2 2:A5/2 4:A5/2 8:E6/1 9:C#6/1 10:A5/1 11:E5/1 12:C#5/4", "0:E5/1 1:E5/2 3:A5/3 6:C#6/4",
    "0:C#6/2 2:C#6/2 4:C#6/2 8:F#6/1 9:C#6/1 10:A5/1 11:F#5/1 12:C#5/4", "0:F#5/1 1:G#5/2 3:A5/3 6:C#6/4 10:A5/4",
    "0:D#6/1 1:C6/1 2:G#5/2 4:F#6/1 5:D#6/1 6:C6/2 8:D#6/1 9:C6/1 10:G#5/2 12:C6/1 13:G#5/1 14:F#5/2",      # (fase 2: cinco carriles)
    "0:D#5/1 1:E5/2 3:F#5/3 6:G#5/4"])
V = ("Amaj7 G#7 C#m7 B7 B7 C#m7 G#7 Amaj7", [
    "0:C#6/6 6:G#5/4 10:E6/6", "0:D#6/6 6:C6/4 10:F#5/6", "0:E6/6 6:B5/4 10:G#5/6", "0:F#5/3 3:B5/3 6:A5/4 10:F#5/6",
    "0:F#5/6 6:A5/4 10:B5/3 13:F#5/3", "0:G#5/6 6:B5/4 10:E6/6", "0:F#5/6 6:C6/4 10:D#6/6", "0:E6/6 6:G#5/4 10:C#6/6"])
JJ = ("D D C#m C#m D D G#7 G#7", [
    "0:D5/6 6:A5/2 8:F#5/6 14:E5/2", "0:D5/1 1:E5/2 3:F#5/3 6:A5/4", "0:C#5/6 6:G#5/2 8:E5/6 14:D#5/2", "0:C#5/1 1:D#5/2 3:E5/3 6:G#5/4",
    "0:F#5/2 3:F#5/2 6:A5/4 10:F#5/5", "0:A5/2 3:A5/2 6:D6/4 10:A5/5",                                       # (se ahoga)
    "0:G#5/2 2:F#5/2 4:G#5/2 6:C6/2 8:D#6/2 10:C6/2 12:D#6/2 14:F#6/2", "0:D#6/3 3:C6/3 6:G#5/4"])         # se sacude
C4 = ["0:A5/3 3:C#6/3 6:G#6/4 10:E6/3 13:C#6/3", "0:G#5/3 3:C6/3 6:F#6/4 10:D#6/3 13:C6/3",                 # (La-Do#-Sol#: la célula)
      "0:E6/6 6:C#6/2 8:G#5/4 12:B5/2 14:C#6/2", "0:B5/3 3:D#6/3 6:F#6/4 10:B5/2 12:A5/2 14:F#5/2"]
C1 = ("Amaj7 G#7 C#m7 B7 A F#m G#7 C#m", C4 + [
    "0:E6/6 6:C#6/2 8:A5/6 14:B5/2", "0:C#6/1 1:B5/2 3:A5/3 6:F#5/4 10:A5/3 13:B5/2 15:C#6/1",
    "0:D#6/6 6:F#6/2 8:D#6/4 12:C6/2 14:G#5/2", "0:C#6/3 3:G#5/3 6:E5/4 10:G#5/5"])
C2 = ("Amaj7 G#7 C#m7 B7 A F#m G#7 C#m", C4 + [
    "0:E6/1 1:E6/2 3:C#6/3 6:A5/4 10:C#6/3 13:D#6/2 15:E6/1", "0:F#6/6 6:C#6/2 8:A5/4 12:C#6/2 14:F#6/2",
    "0:G#6/6 6:F#6/2 8:D#6/4 12:C6/2 14:D#6/2", "0:C#6/3 3:E6/3 6:G#5/4 10:C#6/6"])


def partes(v):
    return [(t, ch, mel, 16, '') for t, (ch, mel) in (('intro', IN), ('A', A1), ('A2', A2), ('T', T), ('V', V), ('J', JJ), ('P', A2),
                                                     ('C', C1), ('C2', C2), ('R', IN))]


# ══ EL ARREGLO ═══════════════════════════════════════════════════════════════════════════════════════════════════
SB = 28                                                              # (la nota más grave del slap: Mi1)
ZANCOS = ((0, 6), (6, 2), (8, 6), (14, 2))
HOJA = ((0, 1), (1, 2), (3, 3), (6, 4), (10, 3), (13, 2), (15, 1))
FR = 6                                                               # frames del driver por semicorchea
I_PUNTILLAS = {'vol': [13, 9, 6, 3], 'sus': 2, 'duty': 0.25}
andar = lambda k: ZANCOS if k % 2 else HOJA


def voz(sg, R, v):
    for b, st, n, d in sg.mel:
        tag, k = sg.tag[b - 1], sg.pos[b - 1]
        if tag == 'P' and k <= 4:                                    # de puntillas, debajo del paraguas
            R.chip('lead', b, st, n, d, I_PUNTILLAS, release=2, gate=0.7); R.gm('xilo', JF.XYLO, b, st, n, min(d, 2), 96, gate=0.8)
            continue
        if tag in ('intro', 'R'):
            R.gm('horn', JF.TRUMPET, b, st, n, d, 100, gate=0.88)
            if tag == 'R': R.chip('dbl', b, st, n, d, J.I_DBL, release=2)
        else: R.chip('lead', b, st, n, d, JF.I_VOZ, release=2, gate=0.92)
        R.chip('sawlead', b, st, n - 12, d, JF.I_RONCA if tag == 'J' else JF.I_SIERRA, q=F.q_saw, release=2, gate=0.92)
        if tag in ('P', 'C2'): R.chip('dbl', b, st, n, d, J.I_DBL, release=2)
        if tag == 'J': R.chip('fagot', b, st, n, d, JF.I_FAGOT, q=F.q_n163, release=3)


def dientes(R, b, st, pasos, tope=10, ida=True):
    """una pasada de la hoja (canal 'tos'): ruido con dientes, que sube de tono al tirar y baja al volver"""
    n = pasos * FR
    R.NZ['tos'].hit(R.sg.t(b, st), [int(round((6 - 3 * i / n) if ida else (3 + 3 * i / n))) for i in range(n)],
                    [max(0, int(round(tope * np.sin(np.pi * (i + 0.5) / n) ** 0.6 * (1.0 if i % 4 < 2 else 0.4)))) for i in range(n)])


def bajo(sg, R, b, k, lleno):
    r = JF.raiz(sg, b, 0, SB)
    if lleno:
        for st in range(0, 14, 2): R.sl(b, st, r + (12 if st in (6, 12) else 7 if st == 8 and not R.rz(b, st, r + 7, 2) else 0), 2, 114 if st in (0, 6, 8) else 94)
    elif k % 2: R.sl(b, 0, r, 5, 116); R.sl(b, 6, r + 12, 2, 98); R.sl(b, 8, r, 5, 112)
    else:
        for (st, d), iv in zip(HOJA[:5], (0, 0, 12, 0, 7)): R.sl(b, st, r + (iv if iv != 7 or not R.rz(b, st, r + 7, 3) else 0), min(d, 3), 114 if st in (0, 6) else 98)
    R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 98)


def motor(sg, R, b, k, vs):
    """la caldera: la raíz en la sierra, con el andar del compás"""
    for st, d in andar(k):
        R.chip('motor', b, st, JF.raiz(sg, b, st, 40), d, {'vol': [x * vs for x in (6, 11, 14, 12, 9, 6, 4)], 'sus': 3 * vs, 'drop': [-2, -1, -0.4]}, q=F.q_saw, release=1, gate=0.8)


def acelera(sg, R, b, st, pasos, vs=1.0, desde=-12):
    """la sierra coge vueltas: la raíz sube una octava resbalando, con dientes"""
    n = pasos * FR
    R.chip('motor', b, st, JF.raiz(sg, b, st, 52), pasos, {'vol': [vs * (5 + 9 * i / n) * (1 if i % 4 < 2 else 0.6) for i in range(n)], 'sus': 0,
                                                          'drop': [desde * (1 - i / n) ** 1.5 for i in range(n)]}, q=F.q_saw, release=1, gate=1.0)


def bateria(sg, R, b, nivel, k):
    imp = k % 2
    for st, a in (((0, 1.1), (8, 1.05), (6, 0.6), (14, 0.65)) if imp else ((0, 1.0), (6, 0.9), (10, 0.95), (3, 0.55))): R.kick(b, st, a)
    if nivel >= 3: R.kick(b, 2 if imp else 13, 0.6)
    if imp: R.taiko(b, 0, 104); R.taiko(b, 8, 98)                    # (los zancos: dos pisotones)
    for st in (4, 12): R.snare(b, st, 0.95 if nivel >= 2 else 0.85)
    if nivel >= 2: R.snare(b, 7, 0.28); R.snare(b, 15, 0.3)
    if k % 4 == 0: R.snare(b, 14, 0.5); R.snare(b, 15, 0.7)
    for st in range(16):
        if st % 2 == 0 or nivel >= 2: R.hat(b, st, JF.HAT if st % 4 == 2 else JF.HAT_F if st % 2 == 0 else [2, 1])


def golpes3(sg, R, b, fuerte=1.0, r8=12):
    r = JF.raiz(sg, b, 0, SB)
    for i, st in enumerate((0, 3, 6)):
        R.sl(b, st, r + (0, 0, r8)[i], 2, 106 + 5 * i); R.kick(b, st); R.snare(b, st, (0.65 + 0.15 * i) * fuerte)
        R.acorde('stab', JF.BRASS, b, st, 2, 98 + 6 * i, 54, gate=0.7)


def final(sg, R, b):
    """el último compás de la intro y de R (iguales): tres golpes, y todo queda en el aire"""
    golpes3(sg, R, b); R.golpe(b, 6, 108); R.timp(b, 6, 8, 3, 114); R.subida(b)


def banda(sg, R, v):
    for b in range(1, sg.NB + 1):
        tag, k, L = sg.tag[b - 1], sg.pos[b - 1], sg.slen[b - 1]
        if k == L and tag in ('intro', 'R'): final(sg, R, b); continue
        r = JF.raiz(sg, b, 0, SB)
        pah = lambda vel, sts=(2, 6, 10, 14): [R.acorde('pizz', JF.PIZZ, b, st, 2, vel, 58, gate=0.7) for st in sts]
        golpes = lambda vel, sts: [R.acorde('stab', JF.BRASS, b, st, 1, vel, 54, gate=0.7) for st in sts]
        zumba = lambda vs, p='motor': JF.helice(sg, R, b, vs, p)
        if tag == 'intro' and k <= 2:                                # se acerca: los pisotones, y la sierra que arranca
            for st, d in ZANCOS: R.sl(b, st, r + (12 if d == 2 else 0), 2 if d == 2 else 5, 100 + 4 * k); R.kick(b, st, 1.0 if d > 2 else 0.6)
            R.taiko(b, 0, 108); R.taiko(b, 8, 104)
            for st in (0, 8): R.hat(b, st, [7, 4, 2, 1], 6)
            if k == 1: R.crash(b); R.timp(b, 0, 1, 6, 106); motor(sg, R, b, 1, 0.8)
            else: acelera(sg, R, b, 0, 16, 0.9); zumba(0.9); R.redoble(b, 12, 0.3, 0.8)
        elif tag in ('intro', 'R'):
            lleno = tag == 'R' or k >= 5
            bajo(sg, R, b, k, lleno); bateria(sg, R, b, 2 if lleno else 1, k); motor(sg, R, b, k, 0.7); zumba(0.9); pah(84)
            if lleno: R.colchon(b, 'trem', JF.TREM, 70)
            if k in (3, 5) or (tag == 'R' and k == 1): R.crash(b)
            if k == L - 1: R.redoble(b, 8, 0.3, 0.95); R.toms(b)
        elif tag in ('A', 'A2') or (tag == 'P' and k > 4):
            niv = {'A': 1, 'A2': 2, 'P': 3}[tag]
            bajo(sg, R, b, k, niv > 1); bateria(sg, R, b, niv, k); pah(90 if niv == 1 else 84)
            motor(sg, R, b, k, 0.7); zumba(0.8)
            if k % 2 == 0: dientes(R, b, 0, 6, 8, True); dientes(R, b, 10, 6, 8, False)
            if niv > 1: R.colchon(b); golpes(88, (0, 8) if k % 2 else (6, 10))
            if niv == 3: R.colchon(b, 'trem', JF.TREM, 74); R.quinta(b, 0, 3, 92); R.quinta(b, 8 if k % 2 else 6, 2, 84)
            if k == 1 or (niv == 3 and k == 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 4, 112)
            if niv == 3 and k == 5: R.golpe(b)
            if k == L: R.toms(b, 84)
        elif tag == 'P':                                             # EL PARAGUAS: de puntillas
            for st, d in ZANCOS if k % 2 else ((0, 2), (6, 2), (10, 2)): R.sl(b, st, r + (12 if d == 2 and st else 0), 2, 92)
            pah(82, (4, 12)); R.kick(b, 0, 0.75); R.kick(b, 8, 0.6)
            for st in range(0, 16, 2): R.hat(b, st, JF.HAT_F)
            R.snare(b, 4, 0.35); R.snare(b, 12, 0.4)
            if k == 4: acelera(sg, R, b, 8, 8, 1.0); R.redoble(b, 8, 0.25, 0.95); R.subida(b)      # vuelve la sierra
        elif tag == 'T':                                             # LOS TRONCOS: la marca, y cae
            if k == 7:
                for st in (0, 4, 8, 12): R.sl(b, st, r, 2, 110); R.kick(b, st + 2); R.taiko(b, st + 2, 100); R.snare(b, st, 0.6 + 0.03 * st); golpes(92, (st,))
                R.colchon(b, 'trem', JF.TREM, 74); R.crash(b)
            elif k == L: golpes3(sg, R, b); R.golpe(b, 6, 104); R.subida(b, 94)
            elif k % 2:
                for st in (0, 2, 4): R.hat(b, st, [6, 3, 1], 1, 1); R.sl(b, st, r + 12, 1, 88)      # la marca: tres parpadeos
                R.redoble(b, 8, 0.25, 0.6)
                for i in range(4): R.dr('toms', b, 8 + i, JF.TOM_L + 7 - 2 * i, 88 + 4 * i)
                R.sl(b, 12, r, 4, 118); R.kick(b, 12, 1.15); R.taiko(b, 12, 114); R.timp(b, 12, sg.chord(b, 12)[0], 4, 112); R.crash(b, 12)   # ¡pum!
                R.colchon(b, 'trem', JF.TREM, 60)
            else:
                bajo(sg, R, b, k, False); bateria(sg, R, b, 1, k); pah(86); motor(sg, R, b, k, 0.8); golpes(90, (0, 6))
                dientes(R, b, 10, 6, 9, True)
        elif tag == 'V':                                             # LA SIERRA CRUZA (1-4) Y VUELVE (5-8)
            fuerte = k > 4
            if k == 4: JF.camina(sg, R, b, SB + 12)
            else: bajo(sg, R, b, k, fuerte)
            bateria(sg, R, b, 2 if fuerte else 1, k)
            if k in (1, 5): acelera(sg, R, b, 0, 16, 1.0)
            else: motor(sg, R, b, 2, 0.75)
            dientes(R, b, 0, 7, 7 + k // 2, True); dientes(R, b, 8, 7, 7 + k // 2, False)
            R.colchon(b); R.colchon(b, 'trem', JF.TREM, 62 + 2 * k)
            if fuerte: R.colchon(b, 'coro', JF.CHOIR, 70, 57)
            if k in (2, 3, 6, 7): JF.responde(sg, R, b, 'cana', JF.I_CANA, 63, 2, 'cruce', 1.0, gate=0.8)
            if k in (1, 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 5, 110)
            if k == L: R.redoble(b, 8, 0.3, 0.95)
        elif tag == 'J':                                             # LA NIEVE EN LA CALDERA
            if k == L: golpes3(sg, R, b); R.golpe(b, 6, 106); R.subida(b, 96); continue
            if k == 1: R.golpe(b, 0, 114); R.crash(b); R.timp(b, 0, 2, 8, 116); R.taiko(b, 0, 116); R.NZ['tos'].hit(sg.t(b, 0), 9, [14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1])
            if k <= 4:                                               # hundido: medio tiempo
                R.sl(b, 0, r, 6, 112); R.sl(b, 8, r, 4, 100); R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 96)
                R.kick(b, 0, 1.1); R.kick(b, 6, 0.6); R.snare(b, 8, 0.95)
                for st in range(0, 16, 4): R.hat(b, st, [6, 3, 1], 4)
                R.colchon(b, 'trem', JF.TREM, 58 + 3 * k)
                if k % 2 == 0: R.colchon(b, 'coro', JF.CHOIR, 66, 57)
            elif k <= 6:                                             # tose: arranca y se cala
                for st in (0, 3, 6): R.sl(b, st, r, 2, 110); R.kick(b, st); JF.tos(R, b, st, 0.9)
                R.snare(b, 6, 0.9); golpes(92, (0, 3)); acelera(sg, R, b, 8, 6, 0.8, -7)
                R.sl(b, 10, r + 12, 2, 96); R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 96)
                R.colchon(b, 'trem', JF.TREM, 68)
            else:                                                    # se sacude
                for st in range(0, 16, 2): R.sl(b, st, r + (12 if st % 4 == 2 else 0), 2, 96 + st); R.hat(b, st, JF.HAT)
                R.kick(b, 0); R.kick(b, 4, 0.8); R.kick(b, 8); R.kick(b, 12, 0.8); R.redoble(b, 0, 0.2, 0.95); R.colchon(b, 'trem', JF.TREM, 76)
        else:                                                        # EL ESTRIBILLO
            if k == 4: JF.camina(sg, R, b, SB + 12)
            else: bajo(sg, R, b, k, True)
            bateria(sg, R, b, 3, k); motor(sg, R, b, k, 0.6); zumba(0.7, 'estribillo')
            for key, prog, lo in (('coro', JF.CHOIR, 57), ('trem', JF.TREM, 50)):
                if k != 4: R.colchon(b, key, prog, 74, lo); continue
                for h in (0, 8):                                     # (el bajo del usuario entra en Mi: sin el Re# del acorde encima)
                    for n in J.place(None, sg.chord(b, h), lo)[:3]:
                        if not R.rz(b, h, n, 8) and (h or n % 12 != 3): R.gm(key, prog, b, h, n, 8, 74, gate=0.98)
            golpes(96, (0, 8) if k % 2 else (0, 3, 6))
            for st, d in ZANCOS if tag == 'C2' else ((0, 3), (3, 3), (6, 4)): R.quinta(b, st, min(d, 3), 98 if st == 0 else 82, 0.8)
            if tag == 'C2': dientes(R, b, 0, 7, 8, True); dientes(R, b, 8, 7, 8, False)
            if k in (1, 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 4, 114)
            if k == 1: R.golpe(b)
            if k == L: R.toms(b, 92)


JF.PISTAS[TRACK] = dict(secs=partes, scale=ESCALA, tonic=(1, JF.MIN), title='¡Árbol Va!', env='PINECHOPPER',
                        bpm={'A': 147}, fr={'A': FR}, vname={'A': 'zancos'})
JF.ARREGLO[TRACK] = (voz, banda)
JF.LV[TRACK] = {'A': {'lead': -2.5, 'sawlead': -4.5, 'gtr': -10.5, 'tos': -12, 'cana': -9, 'xilo': -9}}


if __name__ == '__main__':
    res = JF.construye(TRACK, 'A')
    JF.informe(TRACK, 'A', *res)
    sg, R, y, n, at = res[0], res[1], res[4], res[5], res[6]
    SD.compara.__globals__['TRACK'] = TRACK                          # (que no se compare consigo misma)
    SD.compara(sg)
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
