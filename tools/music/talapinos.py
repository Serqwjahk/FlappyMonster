#!/usr/bin/env python3
# tools/music/talapinos.py
# pinechopper_boss "¡Árbol Va!": el tema del TALAPINOS, jefe de la Taiga (zona 4 de la campaña Flappy). De la misma familia
# que jefes_flappy.py y sopladunas.py (su motor, su reparto y su mezcla se usan tal cual, importados) y con las mismas citas de
# tuffi. Las pistas de la zona (niveles y mapa) están en taiga.py. NO SE HA ESCUCHADO: solo números.
#
#   Do# menor (el tono de la zona, con Sol#7), 4/4 a 147 BPM, 8 + 72 compases (13,06 + 117,55 s)
#
# v2 (2026-12-23). El usuario, tras oír la v1 (los tres temas de la zona), en resumen: están bien, pero la melodía y su progresión/desarrollo es algo
#   rara, algo no muy disfrutable… que intente algo más estándar. En la v1 cada compás llevaba otro andar (6+2+6+2, y luego el palíndromo
#   de la sierra) y la melodía cojeaba con ellos; la sección V volvía del revés. Ahora manda la CANCIÓN.
#
# EL GANCHO (2 compases): DO# SOL# Sol# Fa# Mi Re# | DO# SOL# DO#. LOS ZANCOS: dos zancadas en negras, unos pasitos en corcheas, y tres
#   pisotones. Los da toda la banda (slap, bombo, taiko y caldera), y la sierra zumba por encima.
# Forma: intro (se acerca a zancadas; LA LLAMADA en negras) · A · A2 · T LOS TRONCOS (la marca parpadea tres veces, y el tronco cae) ·
#   V LA SIERRA CRUZA (notas largas) · J LA NIEVE EN LA CALDERA (el gancho hundido en Re, el ♭II, el giro oscuro; el motor se ahoga, se
#   sacude y arranca) · P EL PARAGUAS (el tema de puntillas; la primera sacudida se lo cierra y vuelve la sierra) · C · C2 estribillo ("¡áaaar-bol
#   va!": una nota larga arriba que cae y rebota, cada vez) · R (acaba como la intro)
# TUFFI: · V y C: sus acordes (VI V i VII); la célula 1ª-3ª-7ª la canta la melodía en el compás 5 de C (La Do# Sol#), y la caña la
#          contesta solo donde la melodía se queda quieta · el bajo del usuario en los compases 4 de V, de C y de C2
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
    "", "",
    "0:G#4/4 4:C#5/4 8:E5/4 12:G#5/4", "0:F#5/2 2:E5/2 4:D#5/2 6:E5/2 8:C#5/6",
    "0:A4/4 4:C#5/4 8:E5/4 12:A5/4", "0:G#5/2 2:A5/2 4:G#5/2 6:F#5/2 8:C#5/6",
    "0:G#5/4 4:C6/4 8:D#6/4 12:F#6/4", "0:D#6/4 4:C6/4 8:G#5/3"])
A6 = ["0:C#5/4 4:G#5/4 8:G#5/2 10:F#5/2 12:E5/2 14:D#5/2",
      "0:C#5/4 4:G#4/4 8:C#5/6",
      "0:C#5/4 4:A5/4 8:A5/2 10:G#5/2 12:F#5/2 14:E5/2",
      "0:E5/4 4:C#5/4 8:A4/6",
      "0:E5/4 4:C#6/4 8:C#6/2 10:B5/2 12:A5/2 14:G#5/2",
      "0:F#5/4 4:C#5/4 8:A5/6"]
A1 = ("C#m C#m A A C#m F#m G#7 G#7", A6 + ["0:G#5/4 4:D#6/4 8:D#6/2 10:C#6/2 12:C6/2 14:G#5/2", "0:F#5/4 4:D#5/4 8:G#5/6"])
A2 = ("C#m C#m A A C#m F#m G#7 C#m", A6 + ["0:G#5/4 4:D#6/4 8:C6/2 10:G#5/2 12:F#5/2 14:D#5/2", "0:C#5/4 4:G#4/4 8:C#5/6"])
T = ("C#m C#m A A F#m F#m G#7 G#7", [
    "0:G#5/2 4:G#5/2 8:G#5/2", "0:C#6/2 2:G#5/2 4:E5/2 6:D#5/2 8:C#5/6",
    "0:A5/2 4:A5/2 8:A5/2", "0:C#6/2 2:B5/2 4:A5/2 6:E5/2 8:C#5/6",
    "0:C#6/2 4:C#6/2 8:C#6/2", "0:F#6/2 2:C#6/2 4:A5/2 6:G#5/2 8:F#5/6",
    "0:D#6/2 4:D#6/2 8:D#6/2 12:F#6/4", "0:D#6/4 4:C6/4 8:G#5/3"])
V = ("Amaj7 G#7 C#m7 B7 Amaj7 G#7 C#m7 G#7", [
    "0:E5/4 4:A5/4 8:C#6/8", "0:C6/6 6:D#6/2 8:G#5/6",
    "0:G#5/4 4:C#6/4 8:E6/8", "0:F#6/6 6:D#6/2 8:B5/6",
    "0:E6/6 6:D#6/2 8:C#6/8", "0:D#6/6 6:C#6/2 8:C6/6",
    "0:C#6/4 4:G#5/4 8:C#6/4 12:E6/4", "0:D#6/4 4:C6/4 8:G#5/6"])
JJ = ("D D C#m C#m D D G#7 G#7", [
    "0:D5/4 4:A5/4 8:F#5/2 10:E5/2 12:D5/4", "0:D5/4 4:A4/4 8:D5/6",
    "0:C#5/4 4:G#5/4 8:E5/2 10:D#5/2 12:C#5/4", "0:C#5/4 4:G#4/4 8:C#5/6",
    "0:F#5/2 2:F#5/2 4:A5/6", "0:A5/2 2:A5/2 4:D6/6",
    "0:G#5/2 2:F#5/2 4:G#5/2 6:C6/2 8:D#6/2 10:C6/2 12:D#6/2 14:F#6/2", "0:D#6/4 4:C6/4 8:G#5/3"])
C7 = ["0:E6/6 6:D#6/2 8:C#6/2 10:A5/2 12:C#6/4",
      "0:D#6/6 6:C#6/2 8:C6/2 10:G#5/2 12:D#6/4",
      "0:G#6/6 6:F#6/2 8:E6/2 10:C#6/2 12:E6/4",
      "0:F#6/6 6:E6/2 8:D#6/4 12:B5/4",
      "0:A5/4 4:C#6/4 8:G#5/8",
      "0:F#5/4 4:A5/4 8:C#6/4 12:A5/4",
      "0:G#5/4 4:C6/4 8:D#6/4 12:F#6/4"]
C1 = ("Amaj7 G#7 C#m7 B7 Amaj7 F#m G#7 C#m", C7 + ["0:E6/2 2:D#6/2 4:C#6/8"])
C2 = ("Amaj7 G#7 C#m7 B7 Amaj7 F#m G#7 C#m", C7[:4] + [
    "0:E6/6 6:D#6/2 8:C#6/4 12:A5/4", "0:F#5/4 4:A5/4 8:C#6/4 12:F#6/4",
    "0:G#6/4 4:F#6/4 8:D#6/4 12:C6/4", "0:C#6/12"])


def partes(v):
    return [(t, ch, mel, 16, '') for t, (ch, mel) in (('intro', IN), ('A', A1), ('A2', A2), ('T', T), ('V', V), ('J', JJ), ('P', A2),
                                                     ('C', C1), ('C2', C2), ('R', IN))]


# ══ EL ARREGLO ═══════════════════════════════════════════════════════════════════════════════════════════════════
SB = 28                                                              # (la nota más grave del slap: Mi1)
ZANCOS = ((0, 4), (4, 4), (8, 2), (10, 2), (12, 2), (14, 2))         # dos zancadas y unos pasitos
PISOTONES = ((0, 4), (4, 4), (8, 6))
FR = 6                                                               # frames del driver por semicorchea
I_PUNTILLAS = {'vol': [13, 9, 6, 3], 'sus': 2, 'duty': 0.25}
andar = lambda k: ZANCOS if k % 2 else PISOTONES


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
        for st in range(0, 14, 2): R.sl(b, st, r + (12 if st in (4, 12) else 0), 2, 114 if st % 4 == 0 else 96)
    else:                                                            # zancada a la raíz, zancada a la octava, y anda (o pisa)
        R.sl(b, 0, r, 3, 116); R.sl(b, 4, r + 12, 3, 104)
        for st, d in ((8, 2), (10, 2), (12, 2)) if k % 2 else ((8, 4),): R.sl(b, st, r, d, 112 if st == 8 else 96)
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
    for st, a in ((0, 1.1), (8, 1.0), (10, 0.6)) if imp else ((0, 1.1), (6, 0.6), (8, 1.05)): R.kick(b, st, a)
    if nivel >= 3: R.kick(b, 14, 0.6)
    for st in (0, 4) if imp else (0, 4, 8): R.taiko(b, st, 104 - st)  # (los zancos: dos zancadas; tres pisotones)
    for st in (4, 12): R.snare(b, st, 0.95 if nivel >= 2 else 0.85)
    if nivel >= 2: R.snare(b, 7, 0.28); R.snare(b, 15, 0.3)
    if k % 4 == 0: R.snare(b, 14, 0.5); R.snare(b, 15, 0.7)
    for st in range(16):
        if st % 2 == 0 or nivel >= 2: R.hat(b, st, JF.HAT if st % 4 == 2 else JF.HAT_F if st % 2 == 0 else [2, 1])


def golpes3(sg, R, b, fuerte=1.0, r8=12):
    r = JF.raiz(sg, b, 0, SB)
    for i, st in enumerate((0, 4, 8)):
        R.sl(b, st, r + (0, 0, r8)[i], 2, 106 + 5 * i); R.kick(b, st); R.snare(b, st, (0.65 + 0.15 * i) * fuerte)
        R.acorde('stab', JF.BRASS, b, st, 2, 98 + 6 * i, 54, gate=0.7)


def sin_re(sg, R, b):
    """el colchón del compás en que entra el bajo del usuario (en Mi): sin el Re# del acorde encima, en su primera mitad"""
    for h in (0, 8):
        for ch, n in zip(('pad1', 'pad2', 'pad3'), J.place(None, sg.chord(b, h), 55)):
            if (h or n % 12 != 3) and not R.rz(b, h, n, 8): R.chip(ch, b, h, n, 8, JF.M.I_PAD, q=F.q_n163, gate=0.97, release=5)
        for n in J.place(None, sg.chord(b, h), 50)[:3]:
            if (h or n % 12 != 3) and not R.rz(b, h, n, 8): R.gm('trem', JF.TREM, b, h, n, 8, 70, gate=0.98)


def final(sg, R, b):
    """el último compás de la intro y de R (iguales): tres golpes, y todo queda en el aire"""
    golpes3(sg, R, b); R.golpe(b, 8, 108); R.timp(b, 8, 8, 3, 114); R.subida(b)


def banda(sg, R, v):
    for b in range(1, sg.NB + 1):
        tag, k, L = sg.tag[b - 1], sg.pos[b - 1], sg.slen[b - 1]
        if k == L and tag in ('intro', 'R'): final(sg, R, b); continue
        r = JF.raiz(sg, b, 0, SB)
        pah = lambda vel, sts=(2, 6, 10, 14): [R.acorde('pizz', JF.PIZZ, b, st, 2, vel, 58, gate=0.7) for st in sts]
        golpes = lambda vel, sts: [R.acorde('stab', JF.BRASS, b, st, 1, vel, 54, gate=0.7) for st in sts]
        zumba = lambda vs, p='motor': JF.helice(sg, R, b, vs, p)
        if tag == 'intro' and k <= 2:                                # se acerca: los pisotones, y la sierra que arranca
            for st in (0, 4, 8, 12): R.sl(b, st, r + (12 if st % 8 else 0), 3, 100 + 4 * k); R.kick(b, st, 1.0 if st % 8 == 0 else 0.6)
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
            if k % 2 == 0: dientes(R, b, 0, 7, 8, True); dientes(R, b, 8, 7, 8, False)
            if niv > 1: R.colchon(b); golpes(88, (0, 4) if k % 2 else (0, 4, 8))
            if niv == 3: R.colchon(b, 'trem', JF.TREM, 74); R.quinta(b, 0, 3, 92); R.quinta(b, 4, 3, 86)
            if k == 1 or (niv == 3 and k == 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 4, 112)
            if niv == 3 and k == 5: R.golpe(b)
            if k == L: R.toms(b, 84)
        elif tag == 'P':                                             # EL PARAGUAS: de puntillas
            for st in (0, 4, 8): R.sl(b, st, r + (12 if st == 4 else 0), 2, 92)
            pah(82, (4, 12)); R.kick(b, 0, 0.75); R.kick(b, 8, 0.6)
            for st in range(0, 16, 2): R.hat(b, st, JF.HAT_F)
            R.snare(b, 4, 0.35); R.snare(b, 12, 0.4)
            if k == 4: acelera(sg, R, b, 8, 8, 1.0); R.redoble(b, 8, 0.25, 0.95); R.subida(b)      # vuelve la sierra
        elif tag == 'T':                                             # LOS TRONCOS: la marca, y cae
            if k == L: golpes3(sg, R, b); R.golpe(b, 8, 104); R.subida(b, 94)
            elif k % 2:                                              # la marca: tres parpadeos y un silencio que tiembla
                for st in (0, 4, 8): R.hat(b, st, [6, 3, 1], 1, 1); R.sl(b, st, r + 12, 2, 104); R.kick(b, st, 0.8); golpes(90, (st,))
                R.colchon(b, 'trem', JF.TREM, 60 + 2 * k); R.redoble(b, 12, 0.25, 0.7 if k < 7 else 0.95)
                if k == 7: R.crash(b)
            else:                                                    # el tronco cae dando tumbos, y ¡pum!
                for i in range(4): R.dr('toms', b, 2 * i, JF.TOM_L + 7 - 2 * i, 90 + 5 * i)
                for st in (0, 2, 4, 6): R.sl(b, st, r + (12 if st < 4 else 0), 2, 100); R.hat(b, st, JF.HAT)
                R.kick(b, 0, 0.9); R.snare(b, 4, 0.8)
                R.sl(b, 8, r, 6, 118); R.kick(b, 8, 1.15); R.taiko(b, 8, 114); R.timp(b, 8, sg.chord(b, 8)[0], 4, 112); R.crash(b, 8); golpes(98, (8,))
                R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 96); dientes(R, b, 8, 7, 9, True)
        elif tag == 'V':                                             # LA SIERRA CRUZA
            fuerte = k > 4
            if k == 4: JF.camina(sg, R, b, SB + 12)
            else: bajo(sg, R, b, k, fuerte)
            bateria(sg, R, b, 2 if fuerte else 1, k)
            if k in (1, 5): acelera(sg, R, b, 0, 16, 1.0)
            else: motor(sg, R, b, 2, 0.75)
            dientes(R, b, 0, 7, 7 + k // 2, True); dientes(R, b, 8, 7, 7 + k // 2, False)
            if k == 4: sin_re(sg, R, b)
            else: R.colchon(b); R.colchon(b, 'trem', JF.TREM, 62 + 2 * k)
            if fuerte: R.colchon(b, 'coro', JF.CHOIR, 70, 57)
            if k in (1, 3, 5): JF.responde(sg, R, b, 'cana', JF.I_CANA, 63, 2, 'cruce', 1.0, gate=0.8)
            if k in (1, 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 5, 110)
            if k == L: R.redoble(b, 8, 0.3, 0.95)
        elif tag == 'J':                                             # LA NIEVE EN LA CALDERA
            if k == L: golpes3(sg, R, b); R.golpe(b, 8, 106); R.subida(b, 96); continue
            if k == 1: R.golpe(b, 0, 114); R.crash(b); R.timp(b, 0, 2, 8, 116); R.taiko(b, 0, 116); R.NZ['tos'].hit(sg.t(b, 0), 9, [14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1])
            if k <= 4:                                               # hundido: medio tiempo
                R.sl(b, 0, r, 6, 112); R.sl(b, 8, r, 4, 100); R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 96)
                R.kick(b, 0, 1.1); R.kick(b, 6, 0.6); R.snare(b, 8, 0.95)
                for st in range(0, 16, 4): R.hat(b, st, [6, 3, 1], 4)
                R.colchon(b, 'trem', JF.TREM, 58 + 3 * k)
                if k % 2 == 0: R.colchon(b, 'coro', JF.CHOIR, 66, 57)
            elif k <= 6:                                             # tose: arranca y se cala
                for st in (0, 2, 4): R.sl(b, st, r, 2, 110); R.kick(b, st); JF.tos(R, b, st, 0.9)
                R.snare(b, 4, 0.9); golpes(92, (0, 2, 4)); acelera(sg, R, b, 8, 6, 0.8, -7)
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
            golpes(96, (0, 8))
            for st, d in ((0, 3), (4, 3), (8, 3), (12, 3)) if tag == 'C2' else ((0, 3), (8, 3)): R.quinta(b, st, min(d, 3), 98 if st == 0 else 82, 0.8)
            if tag == 'C2': dientes(R, b, 0, 7, 8, True); dientes(R, b, 8, 7, 8, False)
            if k in (1, 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 4, 114)
            if k == 1: R.golpe(b)
            if k == L: R.toms(b, 92)


JF.PISTAS[TRACK] = dict(secs=partes, scale=ESCALA, tonic=(1, JF.MIN), title='¡Árbol Va!', env='PINECHOPPER',
                        bpm={'A': 147}, fr={'A': FR}, vname={'A': 'zancos'})
JF.ARREGLO[TRACK] = (voz, banda)
JF.LV[TRACK] = {'A': {'lead': -2.5, 'sawlead': -4.5, 'gtr': -11.5, 'tos': -12, 'cana': -9, 'xilo': -9, 'stab': -10.5, 'trem': -11, 'pad': -12, 'pizz': -9, 'motor': -11}}


if __name__ == '__main__':
    res = JF.construye(TRACK, 'A')
    JF.informe(TRACK, 'A', *res)
    sg, R, y, n, at = res[0], res[1], res[4], res[5], res[6]
    SD.compara.__globals__['TRACK'] = TRACK                          # (que no se compare consigo misma)
    SD.compara(sg)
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
