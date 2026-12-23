#!/usr/bin/env python3
# tools/music/rompehielos.py
# icebreaker_boss "¡Avante Toda!": el tema del ROMPEHIELOS, jefe de la Tundra (zona 5 de la campaña Flappy). De la misma familia
# que jefes_flappy.py, sopladunas.py y talapinos.py (su motor, su reparto y su mezcla se usan tal cual, importados) y con las mismas citas
# de tuffi. Las pistas de la zona (niveles y mapa) están en tundra.py. NO SE HA ESCUCHADO: solo números.
#
#   Si♭ menor (el tono de la zona, con Fa7), 4/4 a 140 BPM, 8 + 72 compases (13,71 + 123,43 s)
#
# EL GANCHO (2 compases): FAAA fa Sol♭ Fa RE♭ | Mi♭ Do La Do SI♭. LA BOCINA: "buuuuh, bu", y detrás una saloma de marineros que cierra
#   en su Fa7. La bocina de verdad (tuba y trombón) da con él el bocinazo largo y el corto, y las máquinas llevan el pulso.
# Forma: intro (dos bocinazos en la niebla; LA LLAMADA en negras) · A · A2 · F EL FOCO TE BUSCA (notas largas, cada compás un escalón más
#   arriba; empieza como la aurora de los niveles) · E LA EMBESTIDA (bocinazos con salto, y la carrera; en Do♭ —el ♭II, el giro oscuro—) ·
#   X EL CRISTAL (el gancho de los NIVELES, bajito: el jugador detrás del cristal, que se va llenando; en el 5 devuelve el FOGONAZO y el
#   barco se queda ciego: la bocina, desafinada) · P LA PERSIANA (el tema: cerrada, de puntillas; abierta, con todo; cada dos compases) ·
#   C · C2 estribillo (la saloma a coro) · R (acaba como la intro)
# TUFFI: · F y C: sus acordes (VI V i VII); la célula 1ª-3ª-7ª la canta la melodía en el compás 5 de C (Sol♭ Si♭ Fa), y la caña la
#          contesta solo donde la melodía se queda quieta · el bajo del usuario en los compases 4 de F, de C y de C2
#        · A: la célula en las semicorcheas flojas de las máquinas. La melodía del usuario no suena nunca entera.
#
#   ~/.venvs/fm-music/bin/python tools/music/rompehielos.py    previas en FlappyMonster_pruebas/tundra_musica/
#   REPORT=1 → solo números · INSTALL=1 → además, assets/music/bosses/icebreaker_boss_intro|_loop.ogg + mid/
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import famicom as F
from famicom import SR
import jefes_flappy as JF
import sopladunas as SD
import tundra as TU

J = JF.J
TRACK = 'icebreaker_boss'
PRUEBAS = TU.PRUEBAS

# ══ LA COMPOSICIÓN ═══════════════════════════════════════════════════════════════════════════════════════════════
ESCALA = {10, 0, 1, 3, 5, 6, 8, 9}                                   # Si♭ menor (La natural solo con Fa7; el Do♭, con su acorde)
IN = ("Bbm Bbm Bbm Bbm Gb Ebm F7 F7", [
    "", "",
    "0:F4/4 4:Bb4/4 8:Db5/4 12:F5/4", "0:F5/6 6:Gb5/2 8:F5/6",
    "0:Gb5/6 6:Ab5/2 8:Bb5/4 12:Gb5/4", "0:Eb5/4 4:Gb5/4 8:Bb5/6",
    "0:A5/6 6:Bb5/2 8:C6/4 12:Eb6/4", "0:C6/4 4:A5/4 8:F5/3"])
A6 = ["0:F5/6 6:F5/2 8:Gb5/2 10:F5/2 12:Db5/4",
      "0:Eb5/2 2:C5/2 4:A4/2 6:C5/2 8:Bb4/6",
      "0:Gb5/6 6:Gb5/2 8:Ab5/2 10:Gb5/2 12:Db5/4",
      "0:Eb5/2 2:F5/2 4:Gb5/2 6:F5/2 8:Eb5/6",
      "0:F5/6 6:F5/2 8:Bb5/2 10:C6/2 12:Db6/4",
      "0:Eb6/2 2:Db6/2 4:Bb5/2 6:Gb5/2 8:Eb5/6"]
A1 = ("Bbm F7|Bbm Gb Ebm Bbm Ebm7 F7 F7", A6 + ["0:F5/6 6:F5/2 8:A5/2 10:Bb5/2 12:C6/4", "0:Eb6/2 2:C6/2 4:A5/2 6:C6/2 8:F5/6"])
A2 = ("Bbm F7|Bbm Gb Ebm Bbm Ebm7 F7 Bbm", A6 + ["0:F5/6 6:F5/2 8:A5/2 10:C6/2 12:A5/4", "0:Bb5/2 2:F5/2 4:Db5/2 6:C5/2 8:Bb4/6"])
FO = ("Gbmaj7 F7 Bbm7 Ab7 Gbmaj7 F7 Bbm7 F7", [
    "0:Db5/4 4:Gb5/4 8:Bb5/8", "0:A5/6 6:Bb5/2 8:C6/6",
    "0:F5/4 4:Bb5/4 8:Db6/8", "0:Eb6/6 6:Db6/2 8:C6/6",
    "0:Db6/6 6:Bb5/2 8:Gb5/8", "0:C6/6 6:A5/2 8:F5/6",
    "0:Db6/4 4:Bb5/4 8:Db6/4 12:F6/4", "0:Eb6/4 4:C6/4 8:A5/6"])
E = ("Ebm Ebm Bbm7 Bbm7 Cb Cb F7 F7", [
    "0:Eb5/6 6:Eb5/2 8:Bb5/8", "0:Bb5/2 2:Ab5/2 4:Gb5/2 6:F5/2 8:Eb5/6",
    "0:F5/6 6:F5/2 8:Bb5/8", "0:Db6/2 2:C6/2 4:Bb5/2 6:Ab5/2 8:F5/6",
    "0:Gb5/6 6:Gb5/2 8:Cb6/8", "0:Eb6/2 2:Db6/2 4:Cb6/2 6:Db6/2 8:Eb6/6",
    "0:F6/2 2:Eb6/2 4:C6/2 6:A5/2 8:F5/4 12:A5/4", "0:C6/4 4:A5/4 8:F5/3"])
X = ("Bbm7 Bbm7 Ebm7 Ab7 Db Gb Ebm7 F7", [
    "0:F5/4 4:Db5/2 6:Eb5/2 8:F5/2 10:Bb5/6", "0:Ab5/2 2:F5/2 4:Gb5/2 6:F5/2 8:Db5/6",
    "0:Gb5/4 4:Eb5/2 6:F5/2 8:Gb5/2 10:Bb5/6", "0:Ab5/4 4:C6/4 8:Eb6/8",
    "0:F6/12", "0:Db6/4 4:Bb5/4 8:Gb5/6",
    "0:Bb5/4 4:Db6/4 8:Bb5/4 12:Gb5/4", "0:A5/4 4:C6/4 8:F5/3"])
C7 = ["0:Bb5/6 6:C6/2 8:Db6/4 12:F6/4",
      "0:Eb6/4 4:C6/4 8:A5/8",
      "0:Db6/6 6:Eb6/2 8:F6/4 12:Db6/4",
      "0:Eb6/4 4:C6/4 8:Ab5/8",
      "0:Gb5/4 4:Bb5/4 8:F5/8",
      "0:Gb5/4 4:Bb5/4 8:Eb6/4 12:Db6/4",
      "0:C6/6 6:Db6/2 8:Eb6/4 12:A5/4"]
C1 = ("Gbmaj7 F7 Bbm7 Ab7 Gbmaj7 Ebm7 F7 Bbm", C7 + ["0:Bb5/10"])
C2 = ("Gbmaj7 F7 Bbm7 Ab7 Gbmaj7 Ebm7 F7 Bbm", C7[:4] + [
    "0:Db6/6 6:C6/2 8:Bb5/4 12:Gb5/4", "0:Gb5/4 4:Bb5/4 8:Db6/4 12:Eb6/4",
    "0:Eb6/6 6:F6/2 8:Eb6/4 12:C6/4", "0:Bb5/12"])


def partes(v):
    return [(t, ch, mel, 16, '') for t, (ch, mel) in (('intro', IN), ('A', A1), ('A2', A2), ('F', FO), ('E', E), ('X', X), ('P', A2),
                                                     ('C', C1), ('C2', C2), ('R', IN))]


# ══ EL ARREGLO ═══════════════════════════════════════════════════════════════════════════════════════════════════
SB = 28                                                              # (la nota más grave del slap: Mi1)
FR = 7                                                               # frames del driver por semicorchea
TROMBON = 57
BOCINA = ((0, 6), (6, 2))                                            # "buuuuh, bu"
I_PUNTILLAS = {'vol': [13, 9, 6, 3], 'sus': 2, 'duty': 0.25}
I_CIEGO = {'vol': [13, 15, 14, 13, 12, 11], 'sus': 10, 'vib': (0, 0.55, 4.5), 'duty': 3}      # (mareada: da tumbos)
CERRADA = (1, 2, 5, 6)                                               # P: compases con la persiana cerrada


def voz(sg, R, v):
    for b, st, n, d in sg.mel:
        tag, k = sg.tag[b - 1], sg.pos[b - 1]
        if tag == 'P' and k in CERRADA:                              # la persiana, cerrada: de puntillas
            R.chip('lead', b, st, n, d, I_PUNTILLAS, release=2, gate=0.7); R.gm('xilo', JF.XYLO, b, st, n, min(d, 2), 96, gate=0.8)
            continue
        if tag == 'X' and k <= 4:                                    # el jugador, detrás del cristal
            R.chip('lead', b, st, n, d, JF.I_VOZ, release=3); R.chip('cita', b, st, n, d, JF.I_CAMPANA, q=F.q_n163, release=3)
            continue
        if tag in ('intro', 'R'):
            R.gm('horn', JF.TRUMPET, b, st, n, d, 100, gate=0.88)
            if tag == 'R': R.chip('dbl', b, st, n, d, J.I_DBL, release=2)
        else: R.chip('lead', b, st, n, d, JF.I_VOZ, release=2, gate=0.92)
        R.chip('sawlead', b, st, n - 12, d, JF.I_SIERRA, q=F.q_saw, release=2, gate=0.92)
        if tag in ('P', 'C2'): R.chip('dbl', b, st, n, d, J.I_DBL, release=2)
        if tag == 'X' and k > 5: R.chip('fagot', b, st, n - 12, d, I_CIEGO, q=F.q_n163, release=3)


def bocina(sg, R, b, golpes=BOCINA, vel=108):
    """LA BOCINA del barco: raíz y 5ª, graves, en tuba y trombón"""
    for st, d in golpes:
        r = JF.raiz(sg, b, st, 38)
        for n, prog, k in ((r, JF.TUBA, 'bocina'), (r + 7, TROMBON, 'bocina2')):
            if not R.rz(b, st, n, d): R.gm(k, prog, b, st, n, d, vel if d > 2 else vel - 8, gate=0.92)


def hielo(R, b, st, pasos, tope=11):
    """el casco parte el hielo (canal 'tos'): ruido hondo que cruje a trozos"""
    n = pasos * FR
    R.NZ['tos'].hit(R.sg.t(b, st), [(9, 11, 8, 12, 10)[(i // 3) % 5] for i in range(n)],
                    [max(0, int(round(tope * np.sin(np.pi * (i + 0.5) / n) ** 0.6 * (1.0, 0.75, 0.35)[i % 3]))) for i in range(n)])


def bajo(sg, R, b, lleno):
    r = lambda st: JF.raiz(sg, b, st, SB)
    if lleno:                                                        # corcheas, con la octava en la caja
        for st in range(0, 14, 2): R.sl(b, st, r(st) + (12 if st in (4, 12) else 0), 2, 114 if st % 4 == 0 else 96)
    else:                                                            # el bocinazo largo y el corto, y anda
        for st, d, iv in ((0, 4, 0), (4, 2, 12), (6, 2, 0), (8, 4, 0), (12, 2, 12)): R.sl(b, st, r(st) + iv, d, 114 if st in (0, 8) else 100)
    R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 98)


def maquinas(sg, R, b, vs, ritmo=((0, 4), (4, 4), (8, 4), (12, 4))):
    """los pistones: la raíz en la sierra, un golpe por tiempo"""
    for st, d in ritmo:
        R.chip('motor', b, st, JF.raiz(sg, b, st, 40), d, {'vol': [x * vs for x in (6, 11, 14, 12, 9, 6, 4)], 'sus': 2 * vs, 'drop': [-2, -1, -0.4]}, q=F.q_saw, release=1, gate=0.7)


def bateria(sg, R, b, nivel, k):
    for st, a in ((0, 1.1), (6, 0.7), (8, 1.0)) + (((10, 0.6),) if nivel >= 2 else ()) + (((14, 0.6),) if nivel >= 3 else ()): R.kick(b, st, a)
    R.taiko(b, 0, 104)
    if nivel >= 2: R.taiko(b, 8, 94)
    for st in (4, 12): R.snare(b, st, 0.95 if nivel >= 2 else 0.85)
    if nivel >= 2: R.snare(b, 7, 0.28); R.snare(b, 15, 0.3)
    if k % 4 == 0: R.snare(b, 14, 0.5); R.snare(b, 15, 0.7)
    for st in range(16):
        if st % 2 == 0 or nivel >= 2: R.hat(b, st, JF.HAT if st % 4 == 2 else JF.HAT_F if st % 2 == 0 else [2, 1])


def golpes3(sg, R, b):
    r = JF.raiz(sg, b, 0, SB)
    for i, st in enumerate((0, 4, 8)):
        R.sl(b, st, r + (0, 0, 12)[i], 2, 106 + 5 * i); R.kick(b, st); R.snare(b, st, 0.65 + 0.15 * i)
        R.acorde('stab', JF.BRASS, b, st, 2, 98 + 6 * i, 54, gate=0.7)


def sin_do(sg, R, b, gm):
    """los acordes tenidos del compás en que entra el bajo del usuario (en Re♭): sin el Do del acorde, en su primera mitad"""
    for h in (0, 8):
        for ch, n in zip(('pad1', 'pad2', 'pad3'), J.place(None, sg.chord(b, h), 55)):
            if (h or n % 12 != 0) and not R.rz(b, h, n, 8): R.chip(ch, b, h, n, 8, JF.M.I_PAD, q=F.q_n163, gate=0.97, release=5)
        for key, prog, vel, lo in gm:
            for n in J.place(None, sg.chord(b, h), lo)[:3]:
                if (h or n % 12 != 0) and not R.rz(b, h, n, 8): R.gm(key, prog, b, h, n, 8, vel, gate=0.98)


def final(sg, R, b):
    """el último compás de la intro y de R (iguales): tres golpes, y todo queda en el aire"""
    golpes3(sg, R, b); R.golpe(b, 8, 108); R.timp(b, 8, 5, 3, 114); R.subida(b)


def banda(sg, R, v):
    for b in range(1, sg.NB + 1):
        tag, k, L = sg.tag[b - 1], sg.pos[b - 1], sg.slen[b - 1]
        if k == L and tag in ('intro', 'R'): final(sg, R, b); continue
        r = JF.raiz(sg, b, 0, SB)
        pah = lambda vel, sts=(2, 6, 10, 14): [R.acorde('pizz', JF.PIZZ, b, st, 2, vel, 58, gate=0.7) for st in sts]
        golpes = lambda vel, sts: [R.acorde('stab', JF.BRASS, b, st, 1, vel, 54, gate=0.7) for st in sts]
        zumba = lambda vs, p='maquinas': JF.helice(sg, R, b, vs, p)
        if tag == 'intro' and k <= 2:                                # dos bocinazos en la niebla, y las máquinas arrancan
            bocina(sg, R, b, ((0, 6), (6, 2), (8, 8)) if k == 1 else BOCINA, 116); hielo(R, b, 0, 14, 7 + 2 * k)
            for st in (0, 4, 8, 12): R.sl(b, st, r + (12 if st % 8 else 0), 3, 98 + 4 * k); R.kick(b, st, 1.0 if st % 8 == 0 else 0.6)
            R.taiko(b, 0, 108); R.taiko(b, 8, 100)
            for st in (0, 8): R.hat(b, st, [7, 4, 2, 1], 6)
            maquinas(sg, R, b, 0.6 + 0.2 * k)
            if k == 1: R.crash(b); R.timp(b, 0, 10, 6, 106)
            else: zumba(0.9); R.redoble(b, 12, 0.3, 0.8)
        elif tag in ('intro', 'R'):
            lleno = tag == 'R' or k >= 5
            bajo(sg, R, b, lleno); bateria(sg, R, b, 2 if lleno else 1, k); maquinas(sg, R, b, 0.7); zumba(0.9); pah(84)
            if lleno: R.colchon(b, 'trem', JF.TREM, 70)
            if tag == 'R' and k <= 2: bocina(sg, R, b, ((0, 6), (6, 2), (8, 8)) if k == 1 else BOCINA, 112)
            if k in (3, 5) or (tag == 'R' and k == 1): R.crash(b)
            if k == L - 1: R.redoble(b, 8, 0.3, 0.95); R.toms(b)
        elif tag in ('A', 'A2') or (tag == 'P' and k not in CERRADA):
            niv = {'A': 1, 'A2': 2, 'P': 3}[tag]
            bajo(sg, R, b, niv > 1); bateria(sg, R, b, niv, k); pah(90 if niv == 1 else 84); maquinas(sg, R, b, 0.7); zumba(0.8)
            if k % 2 == 1: bocina(sg, R, b)
            if niv > 1: R.colchon(b); golpes(88, (0, 6) if k % 2 else (0, 8))
            if niv == 3: R.colchon(b, 'trem', JF.TREM, 74); R.quinta(b, 0, 3, 92); R.quinta(b, 6, 2, 86); hielo(R, b, 0, 14, 8)
            if k == 1 or (niv == 3 and k in (3, 7)): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 4, 112)
            if niv == 3 and k == 3: R.golpe(b)
            if k == L: R.toms(b, 84)
        elif tag == 'P':                                             # LA PERSIANA, cerrada
            for st in (0, 4, 8): R.sl(b, st, JF.raiz(sg, b, st, SB) + (12 if st == 4 else 0), 2, 92)
            pah(82, (4, 12)); R.kick(b, 0, 0.75); R.kick(b, 8, 0.6)
            for st in range(0, 16, 2): R.hat(b, st, JF.HAT_F)
            R.snare(b, 4, 0.35); R.snare(b, 12, 0.4)
            if k % 2 == 0: R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 96); R.redoble(b, 12, 0.3, 0.95)      # (y se abre)
            if k == 2: R.subida(b)
        elif tag == 'F':                                             # EL FOCO TE BUSCA
            fuerte = k > 4
            if k == 4: JF.camina(sg, R, b, SB + 12)
            else: bajo(sg, R, b, fuerte)
            bateria(sg, R, b, 2 if fuerte else 1, k); maquinas(sg, R, b, 0.7)
            if k == 4: sin_do(sg, R, b, (('trem', JF.TREM, 70, 50),))
            else: R.colchon(b); R.colchon(b, 'trem', JF.TREM, 62 + 2 * k)
            if fuerte: R.colchon(b, 'coro', JF.CHOIR, 70, 57)
            if k in (1, 3, 5): JF.responde(sg, R, b, 'cana', JF.I_CANA, 63, 2, 'foco', 1.0, gate=0.8)
            if k in (1, 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 5, 110)
            if k == L: R.redoble(b, 8, 0.3, 0.95)
        elif tag == 'E':                                             # LA EMBESTIDA
            if k == L: golpes3(sg, R, b); R.golpe(b, 8, 106); R.subida(b, 96); continue
            if k % 2 and k < 7:                                      # el aviso: el bocinazo
                bocina(sg, R, b, ((0, 6), (6, 2), (8, 8)), 116); golpes(92, (0, 6, 8)); R.colchon(b, 'trem', JF.TREM, 66)
                for st, d in ((0, 6), (6, 2), (8, 6)): R.sl(b, st, r, d, 114); R.kick(b, st, 1.05)
                R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 96); R.taiko(b, 0, 110); R.snare(b, 8, 0.95)
                for st in range(0, 16, 4): R.hat(b, st, [6, 3, 1], 4)
                R.redoble(b, 12, 0.3, 0.8); R.crash(b)
            else:                                                    # la carrera: parte el hielo
                bajo(sg, R, b, True); bateria(sg, R, b, 3, k); maquinas(sg, R, b, 0.8, [(st, 2) for st in range(0, 16, 2)]); hielo(R, b, 0, 15, 12)
                R.colchon(b, 'trem', JF.TREM, 70); R.quinta(b, 0, 3, 92); R.quinta(b, 8, 3, 88)
                if k == 7: R.redoble(b, 8, 0.3, 0.95)
        elif tag == 'X':                                             # EL CRISTAL
            if k == L: golpes3(sg, R, b); R.golpe(b, 8, 104); R.subida(b, 94); continue
            if k <= 4:                                               # se va llenando de luz
                R.sl(b, 0, r, 6, 92); R.sl(b, 8, r + 7, 4, 84); R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 88)
                R.kick(b, 0, 0.75); R.kick(b, 10, 0.55); R.snare(b, 12, 0.35 + 0.08 * k)
                for st in range(0, 16, 2 if k < 3 else 1): R.hat(b, st, JF.HAT_F if st % 2 == 0 else [2, 1])
                R.colchon(b); JF.celula(sg, R, b, 'arp', dict(JF.I_ARP, vol=[x * (0.45 + 0.1 * k) for x in JF.I_ARP['vol']]), 66, 2, 'cristal', q=F.q_pulse)
                if k >= 3: R.colchon(b, 'trem', JF.TREM, 48 + 6 * k)
                if k == 4: R.redoble(b, 8, 0.2, 0.9); R.subida(b)
            elif k == 5:                                             # ¡FOGONAZO!
                R.golpe(b, 0, 114); R.crash(b); R.timp(b, 0, 1, 8, 114); R.taiko(b, 0, 114); R.kick(b, 0, 1.15); R.snare(b, 0, 1.0)
                golpes(100, (0,)); R.colchon(b); R.colchon(b, 'coro', JF.CHOIR, 76, 57); R.colchon(b, 'trem', JF.TREM, 72)
                R.sl(b, 0, r, 8, 114); R.sl(b, 8, r + 12, 4, 98); R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 94)
                for st in (8, 12): R.kick(b, st, 0.7)
                for st in range(0, 16, 2): R.hat(b, st, JF.HAT)
            else:                                                    # ciego: a tientas, um-pa de borracho
                for st in (0, 8): R.sl(b, st, r, 3, 106); R.kick(b, st, 0.95)
                for st in (4, 12): R.sl(b, st, r + 7, 2, 94); R.snare(b, st, 0.7)
                R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, SB), 2, 92)
                pah(92, (4, 12)); bocina(sg, R, b, ((0, 2), (8, 2)), 100); R.colchon(b)
                for st in range(0, 16, 4): R.hat(b, st + 2, JF.HAT)
                if k == 7: R.redoble(b, 8, 0.25, 0.9)
        else:                                                        # EL ESTRIBILLO
            tenidos = (('coro', JF.CHOIR, 74, 57), ('trem', JF.TREM, 74, 50))
            if k == 4: JF.camina(sg, R, b, SB + 12); sin_do(sg, R, b, tenidos)
            else:
                bajo(sg, R, b, True)
                for key, prog, vel, lo in tenidos: R.colchon(b, key, prog, vel, lo)
            bateria(sg, R, b, 3, k); maquinas(sg, R, b, 0.6); zumba(0.7, 'estribillo'); golpes(96, (0, 8))
            for st, d in ((0, 3), (4, 3), (8, 3), (12, 3)) if tag == 'C2' else ((0, 3), (8, 3)):
                if k != 4: R.quinta(b, st, d, 98 if st == 0 else 82, 0.8)
            if tag == 'C2': hielo(R, b, 0, 14, 8)
            if tag == 'C2' and k in (1, 3, 5, 7): bocina(sg, R, b, vel=100)
            if k in (1, 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 4, 114)
            if k == 1: R.golpe(b)
            if k == L: R.toms(b, 92)


JF.PISTAS[TRACK] = dict(secs=partes, scale=ESCALA, tonic=(10, JF.MIN), title='¡Avante Toda!', env='ICEBREAKER',
                        bpm={'A': 140}, fr={'A': FR}, vname={'A': 'bocina'})
JF.ARREGLO[TRACK] = (voz, banda)
JF.LV[TRACK] = {'A': {'lead': -2.5, 'sawlead': -4.5, 'gtr': -11.5, 'tos': -12, 'cana': -9, 'xilo': -9, 'stab': -10.5, 'trem': -11, 'pad': -12, 'pizz': -9, 'motor': -11,
                      'bocina': -8, 'bocina2': -10, 'cita': -9, 'arp': -11}}


if __name__ == '__main__':
    res = JF.construye(TRACK, 'A')
    JF.informe(TRACK, 'A', *res)
    sg, R, y, n, at = res[0], res[1], res[4], res[5], res[6]
    print('  choques entre voces del acompañamiento:', TU.entre_voces(sg, R, JF.VOCES + ('xilo', 'fagot', 'cita', 'hit', 'timp', 'taiko', 'revcym')) or 'ninguno')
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
