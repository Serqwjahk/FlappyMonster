#!/usr/bin/env python3
# tools/music/pantano.py
# La música del PANTANO, la zona 2 de la campaña Flappy. Dos pistas del mismo mundo y con el mismo motivo:
#
#   flappy_pantano      "Burbujas en el Lodo" — los NIVELES: Sol menor (dórico: el IV es Do MAYOR), 126 BPM, intro 4 +
#                       bucle de 64 compases (7,62 + 121,90 s)
#   map_flappy_pantano  "Niebla Verde" — el MAPA de la zona: Sol menor, 100 BPM, A · B · A' = 24 compases = 57,6 s, un archivo
#
# EL MOTIVO, "la burbuja": una nota se menea en el barro (Si♭-La-Si♭: la nota y su vecina de abajo), se suelta y sube, y
# cae. En el nivel va con el ritmo de la zona, 4+3+4+3+2 (golpes 0·4·7·11·14: un paso que se hunde y tira de la pierna), que
# es también el del bajo y el bombo; en el mapa, el mismo dibujo en notas el doble de largas.
#
# Forma del nivel (cada parte es algo del pantano; crece a su manera):
#   intro  el barro: fagot grave, güiro y burbujas · A la melodía (Sol m - Do, taimada; acaba en pregunta) · A' (cierra)
#   B      por encima de la niebla: Si♭ mayor, notas largas; la cierra LA LLAMADA (Fa-Si♭-Re-Fa), una vez
#   M      EL LODO TE ATRAPA: el fagot manda con paradas de la banda y el clarinete intenta salir; cada intento llega
#          más alto y el cuarto se escapa
#   C      LAS BURBUJAS EN CADENA: el estribillo; los acordes suben (Sol m - Si♭ - Do - Mi♭) y la melodía con ellos
#   N      LA NIEBLA: casi sin batería, la voz del mapa; el GIRO OSCURO (La♭, el ♭II), una vez
#   A''    la melodía con el fagot en contracanto · C' el estribillo con la octava y todo el reparto; su último compás
#          (Re7) baja hasta el La, a un paso del Si♭ con el que empieza el bucle
# Reparto: clarinete y fagot, banjo, cuerdas en pizzicato y güiro GM (gm.py) SOBRE el reparto de la casa (N163, pulso,
# triángulo, DPCM, ruido). Acento: LA BURBUJA (N163 redonda que sube a su nota: 5ª · raíz · 3ª), solo notas del acorde y
# solo donde la melodía descansa.
# Dos variantes de cada pista (misma composición):  A "clarinete" · B "chip" (la voz es solo de consola;
# la INSTALADA por defecto: la eligió el usuario, 2026-12-22)
# Todo a tiempo: el driver va a una cadencia en la que la semicorchea son frames justos, y cada capa GM se adelanta su
# propio ataque medido. NO se ha escuchado: solo números.
#
#   ~/.venvs/fm-music/bin/python tools/music/pantano.py [flappy_pantano map_flappy_pantano]
#                          previas en FlappyMonster_pruebas/musica/pantano/ (+ LEEME.txt)
#   REPORT=1 …             solo números
#   INSTALL=1 [PANTANO=A|B] [MAPA_PANTANO=A|B] …   además escribe assets/music/ y tools/music/mid/
import collections, glob, os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import famicom as F
from famicom import SR, wavetable, q_n163, q_tri
import tentacle_nes as TN
import gloomy_nes as GN
import gm as GM
import jungla_nes as J
from worlds_nes import P

MAJ, MIN, DOM = (0, 4, 7), (0, 3, 7), (0, 4, 7, 10)
SOL_M = {7, 9, 10, 0, 2, 3, 4, 5, 6}          # Sol menor con Mi / Mi♭ y Fa / Fa# (el La♭ solo entra con su acorde)
PRUEBAS = os.path.join(os.environ.get('FM_PRUEBAS', os.path.expanduser('~/FlappyMonster_pruebas')), 'musica', 'pantano')
F.PATHS.update({'flappy_pantano': 'flappy/flappy_pantano', 'map_flappy_pantano': 'map/map_flappy_pantano'})
nm = J.nm

# ══ LA COMPOSICIÓN: "semicorchea:nota/duración" ══════════════════════════════════════════════════════════════════
A = ["0:Bb4/3 3:A4/1 4:Bb4/3 7:D5/4 11:Bb4/3 14:G4/2",                      # la burbuja: se menea, se suelta, sube y cae
     "0:C5/3 3:Bb4/1 4:C5/3 7:E5/4 11:C5/3 14:G4/2",                        # en secuencia sobre Do mayor (el Mi natural)
     "0:Bb4/3 3:A4/1 4:Bb4/3 7:D5/4 11:G5/2 14:D5/2",                       # arriba, ¡pop!
     "0:E5/3 3:D5/1 4:C5/3 7:G4/4",
     "0:G4/4 4:Bb4/3 7:Eb5/4 11:D5/1 12:Eb5/2 14:Bb4/2",
     "0:D5/3 3:C5/1 4:D5/3 7:Bb4/4 11:D5/3 14:Bb4/2",
     "0:C5/3 3:D5/1 4:Eb5/3 7:G5/4 11:F5/1 12:Eb5/2 14:C5/2",
     "0:D5/3 3:Eb5/1 4:D5/3 7:A4/4"]
A_CH = "Gm C Gm C Eb Gm Cm D"
A1 = A[:4] + ["0:G5/4 4:Eb5/3 7:Bb4/4 11:Eb5/5",
              "0:D5/3 3:Eb5/1 4:D5/3 7:G4/4 11:A4/1 12:Bb4/4",
              "0:Eb5/4 4:C5/4 8:D5/3 11:C5/3 14:A4/2",
              "0:Bb4/3 3:A4/1 4:G4/6"]
A1_CH = "Gm C Gm C Eb Gm Cm|D Gm"
B = ["0:G5/6 6:F5/2 8:Eb5/2 10:Bb4/6",
     "0:A4/3 3:C5/3 6:F5/5",
     "0:D5/6 6:Eb5/2 8:F5/2 10:Bb4/6",
     "0:G4/3 3:Bb4/3 6:D5/5",
     "0:Eb5/3 3:G5/3 6:Bb5/6 12:A5/2 14:G5/2",
     "0:A5/6 6:G5/2 8:F5/2 10:C5/6",
     "0:Eb5/3 3:D5/1 4:C5/2 6:G4/2 8:A4/3 11:C5/3 14:A4/2",
     "0:F4/4 4:Bb4/3 7:D5/4 11:F5/5"]                                        # LA LLAMADA, con el ritmo de la zona
B_CH = "Eb F Bb Gm Eb F Cm|F Bb"
M = ["0:G3/2 2:G3/1 3:Bb3/3 6:A3/1 7:G3/3 10:D3/2 12:G3/4",                  # el lodo (fagot)
     "2:G4/1 3:A4/1 4:Bb4/3 7:G4/5",                                        # 1er intento
     "0:G3/2 2:G3/1 3:Bb3/3 6:A3/1 7:G3/3 10:D3/2 12:G3/4",
     "2:Bb4/1 3:C5/1 4:D5/3 7:G4/5",                                        # 2º
     "0:C4/2 2:C4/1 3:Eb4/3 6:D4/1 7:C4/3 10:G3/2 12:C4/4",
     "2:C5/1 3:D5/1 4:Eb5/3 7:G5/5",                                        # 3º: ya no cae
     "0:D4/2 2:D4/1 3:F#4/3 6:E4/1 7:D4/3 10:A3/2 12:D4/4",
     "0:A4/1 1:Bb4/1 2:C5/2 4:D5/1 5:E5/1 6:F#5/1 7:A5/5"]                  # se escapa, y un respiro
M_CH = "Gm Gm Gm Gm Cm Cm D D"
C = ["0:G4/2 2:Bb4/1 3:D5/4 7:G5/4 11:A5/1 12:G5/4",
     "0:Bb4/2 2:D5/1 3:F5/4 7:Bb5/4 11:C6/1 12:Bb5/4",
     "0:C5/2 2:E5/1 3:G5/4 7:C6/3 10:Bb5/1 11:A5/1 12:G5/4",
     "0:Bb5/4 4:G5/3 7:Eb5/1 8:F5/1 9:G5/2",
     "0:G4/2 2:Bb4/1 3:D5/4 7:G5/4 11:A5/1 12:G5/4",
     "0:Bb4/2 2:D5/1 3:F5/4 7:Bb5/4 11:C6/1 12:Bb5/4",
     "0:C6/3 3:D6/1 4:C6/3 7:G5/4 11:E5/3 14:G5/2",
     "0:F#5/3 3:G5/1 4:A5/3 7:D6/4 11:C6/3 14:A5/2"]
C1 = C[:7] + ["0:F#5/3 3:G5/1 4:F#5/3 7:D5/4 11:C5/3 14:A4/2"]              # (la vuelta: baja hasta el La)
C_CH = "Gm Bb C Eb Gm Bb C D"
N = ["0:Bb4/6 6:A4/1 7:Bb4/5 12:D5/4", "0:D5/7 7:Bb4/4 11:G4/5",
     "0:G4/6 6:F4/1 7:G4/4 11:Bb4/5", "0:Eb5/7 7:Bb4/4 11:G4/5",
     "0:Eb5/6 6:D5/1 7:C5/4 11:G5/5", "0:Ab5/6 6:G5/1 7:F5/1 8:Eb5/3 11:C5/5",      # La♭: el giro oscuro
     "0:D5/6 6:Eb5/1 7:D5/4 11:A4/5", "0:F#4/3 3:A4/4 7:C5/4 11:D5/3"]
N_CH = "Gm Gm Eb Eb Cm Ab D D"

# El mapa: el mismo motivo, el doble de largo
MA = ["0:Bb4/4 4:A4/2 6:Bb4/2 8:D5/6 14:Bb4/2", "0:C5/4 4:Bb4/2 6:C5/2 8:E5/6",
      "0:D5/6 6:Bb4/2 8:G4/6 14:Bb4/2", "0:C5/4 4:G4/6",
      "0:G4/4 4:F4/2 6:G4/2 8:Bb4/4 12:Eb5/4", "0:D5/6 6:Bb4/2 8:F4/3",
      "0:Eb5/4 4:D5/2 6:C5/2 8:G4/4 12:C5/4", "0:A4/8"]
MA_CH = "Gm C Gm C Eb Bb Cm D"
MA1 = MA[:6] + ["0:Eb5/4 4:D5/2 6:C5/2 8:A4/4 12:F#4/4", "0:G4/8"]
MA1_CH = "Gm C Gm C Eb Bb Cm|D Gm"
MB = ["0:G5/6 6:F5/2 8:Eb5/2 10:Bb4/6", "0:C5/6 6:F5/2 8:C5/2 10:A4/6",
      "0:F4/4 4:Bb4/4 8:D5/4 12:F5/4",                                       # LA LLAMADA en Si♭
      "0:D5/6 6:Bb4/2 8:G4/3", "0:Eb5/6 6:D5/2 8:C5/2 10:G5/6",
      "0:Ab5/6 6:G5/1 7:F5/1 8:Eb5/3",                                       # el giro oscuro
      "0:D5/6 6:Eb5/2 8:D5/2 10:A4/6", "0:F#4/4 4:A4/4 8:D5/3"]
MB_CH = "Eb F Bb Gm Cm Ab D D"

VAR = {'A': 'clarinete', 'B': 'chip'}
# frames = frames del driver por semicorchea (justos: 126 BPM = 5250 muestras = 7 × 750; 100 BPM = 6615 = 9 × 735)
TRACKS = {
    'flappy_pantano': dict(bpm=126, frames=7, intro=4, title='Burbujas en el Lodo', lufs=-11.0, env='PANTANO', secs=lambda v: [
        ('intro', "Gm Gm C D", [''] * 4, 16, ''), ('A', A_CH, A, 16, ''), ('A', A1_CH, A1, 16, 'pad'), ('B', B_CH, B, 16, 'pad'),
        ('M', M_CH, M, 16, ''), ('C', C_CH, C, 16, 'pad'), ('N', N_CH, N, 16, 'pad'), ('A', A1_CH, A1, 16, 'pad cm'),
        ('C', C_CH, C1, 16, 'pad dbl')]),
    'map_flappy_pantano': dict(bpm=100, frames=9, intro=0, title='Niebla Verde', lufs=-11.5, env='MAPA_PANTANO', secs=lambda v: [
        ('A', MA_CH, MA, 16, ''), ('B', MB_CH, MB, 16, 'pad'), ('A', MA1_CH, MA1, 16, 'pad')]),
}
for k, t in TRACKS.items(): J.TRACKS[k] = dict(t, scale=SOL_M, tonic=(7, MIN))


def cancion(track, v):
    sg = J.Song(track, v)
    sg.INTRO = TRACKS[track]['intro']
    sg.chords = [tuple((r, DOM) if (r, q) == (2, MAJ) else (r, q) for r, q in par) for par in sg.chords]   # (Re es siempre Re7)
    return sg


# ══ INSTRUMENTOS ═════════════════════════════════════════════════════════════════════════════════════════════════
P_CLAR, P_FAGOT, P_PIZZ, P_BANJO = 71, 70, 45, 105
GUIRO_S, GUIRO_L, WOOD_H, WOOD_L, CABASA = 73, 74, 76, 77, 69
ONDAS = [wavetable([1.0, 0.08, 0.5, 0.05, 0.22, 0.03, 0.08]),    # 0 caña (armónicos impares: clarinete)
         wavetable([1.0, 0.3, 0.1]),                              # 1 colchón
         wavetable([1.0, 0.12]),                                  # 2 burbuja (casi seno)
         wavetable([1.0, 0.45, 0.2, 0.08]),                       # 3 flauta de la niebla
         wavetable([0.7, 1.0, 0.75, 0.4, 0.25, 0.12])]            # 4 fagot
I_CANA = {'vol': [9, 12, 14, 14, 13, 13], 'sus': 12, 'vib': (16, 0.18, 5.3), 'duty': 0}
I_VOZ = {'vol': [14, 14, 13, 13, 12, 12], 'sus': 12, 'vib': (14, 0.2, 5.6), 'duty': [0.125, 0.125, 0.25, 0.25, 0.5]}
I_NIEBLA = {'vol': [9, 12, 14, 14, 13, 13], 'sus': 12, 'vib': (14, 0.2, 5.0), 'duty': 3}
I_FAGOT = {'vol': [13, 15, 14, 13, 12, 11], 'sus': 10, 'duty': 4}
I_BURB = {'vol': [9, 13, 14, 11, 7, 4, 2], 'sus': 0, 'duty': 2, 'drop': [-5, -3, -1.4, -0.5]}      # sube a su nota: «blup»
I_OCT = {'vol': [8, 7, 6, 6, 5, 5], 'sus': 5, 'duty': 0.125}
I_PAD = {'vol': [2, 3, 4, 5, 5, 5], 'sus': 5, 'vib': (24, 0.12, 4.5), 'duty': 1}
I_CM = {'vol': [6, 9, 11, 11, 10, 9], 'sus': 9, 'duty': 4}
I_TRI = {'vol': [15], 'sus': 15}
HAT, HAT_F, CRASH = [5, 2, 1], [3, 1], [13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1]


class Rig(J.Rig):
    def __init__(self, sg):
        super().__init__(sg)
        for k in ('burb', 'fagot', 'niebla', 'pad3'): self.Cn[k] = F.Chan(len(self.Cn['lead'].f))
        for z in self.NZ.values(): z.exact = True


def voces(c, lo, cuantas=3):
    """las notas del acorde de lo hacia arriba"""
    r, q = c
    return [p for p in range(lo, lo + 30) if (p - r) % 12 in q][:cuantas]


grave = lambda r: 36 + (r - 36) % 12


def bajo(R, b, st, n, d, gate=0.88):
    R.chip('bass', b, st, n, d, I_TRI, q=q_tri, gate=gate, release=0)


def burbuja(sg, R, b, st0=11, vs=1.0):
    """EL ACENTO: 5ª · raíz · 3ª hacia arriba, cada una sube a su nota; calla si la melodía suena"""
    if any(bb == b and st + d > st0 for bb, st, n, d in sg.mel): return
    r, q = sg.chord(b, st0)
    f5 = 67 + (r + 7 - 67) % 12
    for st, n, d in ((st0, f5, 2), (st0 + 2, f5 + 5, 1), (st0 + 3, f5 + 5 + q[1], 2)):
        if st + d <= 17: R.chip('burb', b, st, n, d, dict(I_BURB, vol=[v * vs for v in I_BURB['vol']]), q=q_n163, release=2)


def canta(sg, R, v, b, tag, k, var):
    """La melodía: quién la toca en cada parte"""
    for bb, st, n, d in [m for m in sg.mel if m[0] == b]:
        if tag == 'M' and k % 2 == 1:                                        # el lodo: el fagot
            if v == 'A': R.gm('fagot_gm', P_FAGOT, b, st, n, d, 108, gate=0.9)
            R.chip('fagot', b, st, n, d, I_FAGOT, q=q_n163, gate=0.9, release=1)
        elif tag == 'N' or (tag == 'B' and sg.INTRO == 0):                   # la niebla (y el centro del mapa)
            R.chip('niebla', b, st, n, d, I_NIEBLA, q=q_n163, gate=0.96, release=4)
        elif v == 'A':
            R.gm('lead', P_CLAR, b, st, n, d, 104 if tag == 'C' else 96, gate=0.96)
            R.chip('lead', b, st, n, d, I_CANA, q=q_n163, release=2)
        else:
            R.chip('lead', b, st, n, d, I_VOZ, release=2)
        if 'dbl' in var: R.chip('dbl', b, st, n + 12 if n < 84 else n, d, I_OCT, release=2)


def colchon(sg, R, b):
    for h in (0, 1):
        for ch, n in zip(('pad1', 'pad2', 'pad3'), voces(sg.chords[b - 1][h], 55)):
            if not R.rub(b, h * 8, n, 8, ('lead', 'niebla')): R.chip(ch, b, h * 8, n, 8, I_PAD, q=q_n163, gate=0.97, release=5)


def contracanto(sg, R, b, prev):
    """A'': el fagot debajo de la melodía, una nota del acorde por medio compás, por el camino más corto y sin chocar"""
    for h in (0, 1):
        c = [p for p in range(48, 61) if (p - sg.chords[b - 1][h][0]) % 12 in sg.chords[b - 1][h][1]]
        c = [p for p in c if not R.rub(b, h * 8, p, 8)] or c
        prev = min(c, key=lambda p: (abs(p - prev) if p != prev else 2.5, p))
        R.chip('cm', b, h * 8, prev, 8, I_CM, q=q_n163, gate=0.94, release=3)
    return prev


def arregla_nivel(sg, R, v):
    for b in range(1, sg.NB + 1): canta(sg, R, v, b, sg.tag[b - 1], sg.pos[b - 1], sg.var[b - 1])
    prev = 55
    for b in range(1, sg.NB + 1):
        tag, var, k = sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1]
        ult = k == sg.slen[b - 1]
        sig = sg.chords[b if b < sg.NB else sg.INTRO][0][0]
        seg = sg.sidx[b - 1]
        parada = tag == 'M' and k % 2 == 1                                   # las paradas de la banda, con el fagot
        t = lambda st: sg.t(b, st)
        # ── EL BAJO: un paso pesado que se hunde (1 · 5ª · y se adelanta en la 7) y busca la raíz siguiente ──
        r = sg.chord(b, 0)[0]
        if parada:
            for st, d in ((0, 2), (3, 2), (6, 3)): bajo(R, b, st, grave(r), d)
        elif tag == 'N' or (tag == 'intro' and k <= 2):
            bajo(R, b, 0, grave(r), 8, 0.97); bajo(R, b, 8, grave(r + 7), 8, 0.97)
        else:
            r2 = sg.chord(b, 8)[0]
            for st, n, d in ((0, r, 3), (4, r + 7, 2), (7, r, 1), (8, r2, 2), (11, r2, 1), (12, r2 + 7, 2)): bajo(R, b, st, grave(n), d)
            g = grave(sig)
            ac = sg.tones(b, 14)                                             # (nunca a medio tono de una nota del acorde: ni Fa sobre Re7)
            ap = [p for p in (g - 2, g + 2, g - 1, g + 1, g - 3, g + 3) if (p % 12 in ac or p % 12 in SOL_M and
                  not {(p + 1) % 12, (p - 1) % 12} & ac) and not R.rub(b, 14, p, 2, ('lead', 'niebla'))]
            bajo(R, b, 14, ap[0] if ap else grave(r2), 2)
        # ── PIZZICATO: a contratiempo ──
        if tag in ('A', 'C') or (tag == 'M' and not parada) or (tag == 'intro' and k >= 3):
            for st in (2, 6, 10, 14):
                for n in voces(sg.chord(b, st), 58)[:2]:
                    if not R.rub(b, st, n, 2): R.gm('pizz', P_PIZZ, b, st, n, 2, 84 if st % 8 == 2 else 74, gate=0.8)
        if parada:
            for st in (0, 3, 6):
                for n in voces(sg.chord(b, st), 58): 
                    if not R.rub(b, st, n, 2, ('fagot',)): R.gm('pizz', P_PIZZ, b, st, n, 2, 104, gate=0.8)
        # ── BANJO: rasgueo de tres dedos (3+3+2) — entra en A', abre en B, corre en C ──
        if (tag == 'A' and var) or tag in ('B', 'C'):
            vs = voces(sg.chord(b, 0), 62, 4), voces(sg.chord(b, 8), 62, 4)
            dibujo = (0, 2, 1, 0, 3, 1, 0, 2)
            for st in range(16) if tag == 'C' else (0, 3, 6, 8, 11, 14):
                n = vs[st // 8][dibujo[st % 8]]
                if not R.rub(b, st, n, 1): R.gm('banjo', P_BANJO, b, st, n, 1 if tag == 'C' else 2, 88 if st % 8 in (0, 3, 6) else 66, gate=0.9)
        if 'pad' in var: colchon(sg, R, b)
        if 'cm' in var: prev = contracanto(sg, R, b, prev)
        burbuja(sg, R, b, 11 if tag != 'M' else 12)
        if tag == 'intro':                                                   # las burbujas suben del barro
            for st, i in ((3, 0), (6, 1)) if k % 2 else ((2, 0), (5, 1), (8, 2)):
                R.chip('burb', b, st, voces(sg.chord(b, st), 62)[i], 2, I_BURB, q=q_n163, release=2)
            if k in (1, 3): R.chip('fagot', b, 0, 43 if k == 1 else 48, 3, I_FAGOT, q=q_n163, release=2)
        # ── LA BATERÍA: bombo en 0 · 7 · 11, caja en 2 y 4 con fantasmas; el GÜIRO es la rana ──
        lleno = tag in ('B', 'C')
        for st in range(16):
            if tag == 'intro':
                if st in (0, 10) and k >= 2: R.kick(b, st, 0.8)
                if st in (4, 7, 12): R.dr('guiro', b, st, GUIRO_S, 90 if st != 7 else 70)
                if k >= 3 and st % 2 == 0: R.NZ['hat'].hit(t(st), 1, HAT_F if st % 4 else [1])
                if ult and st >= 10 and st != 11: R.snare(b, st, 0.35 + 0.09 * (st - 10))
                continue
            if tag == 'N':
                if st == 0 or (st == 10 and k % 2 == 0): R.kick(b, st, 0.7)
                if st == 4 and k % 2 == 0: R.dr('guiro', b, st, GUIRO_L, 76, 3)
                if st in (6, 14): R.NZ['hat'].hit(t(st), 1, HAT_F)
                if ult and st >= 8: R.snare(b, st, 0.25 + 0.08 * (st - 8))
                continue
            if parada:
                if st in (0, 3, 6): R.kick(b, st, 1.0); R.snare(b, st, 0.7 if st else 0.5)
                if st in (10, 12, 14): R.dr('guiro', b, st, GUIRO_S, 92)
                if k == 1 and st == 0: R.NZ['crash'].hit(t(0), 3, CRASH)
                continue
            if st in (0, 7, 11): R.kick(b, st, 1.0 if st == 0 else 0.85)
            if st in (4, 12): R.snare(b, st, 0.95 if lleno else 0.85)
            if st in (9, 15) and not ult: R.snare(b, st, 0.3)
            if st in (4, 7, 12) and tag != 'B': R.dr('guiro', b, st, GUIRO_S, 88 if st != 7 else 70)
            if st in (3, 6, 10) and (tag == 'C' or seg == 7): R.dr('madera', b, st, WOOD_H if st == 3 else WOOD_L, 78)
            R.NZ['hat'].hit(t(st), 1 if lleno else 2, HAT if st % 4 == 2 else HAT_F if st % 2 == 0 or lleno else [1])
            if st == 0 and k == 1 or (st == 0 and k == 5 and 'dbl' in var): R.NZ['crash'].hit(t(0), 3, CRASH)
            if ult and st >= 13: R.snare(b, st, 0.5 + 0.12 * (st - 13))


def arregla_mapa(sg, R, v):
    for b in range(1, sg.NB + 1): canta(sg, R, v, b, sg.tag[b - 1], sg.pos[b - 1], sg.var[b - 1])
    for b in range(1, sg.NB + 1):
        tag, var, k, seg = sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1], sg.sidx[b - 1]
        r, r2 = sg.chord(b, 0)[0], sg.chord(b, 8)[0]
        bajo(R, b, 0, grave(r), 6, 0.97)
        bajo(R, b, 6, grave(r + 7), 2)
        bajo(R, b, 8, grave(r2 if r2 != r else r + 7), 8, 0.97)
        if tag == 'A':
            for st in (4, 12) if seg == 0 else (4, 10, 12):
                for n in voces(sg.chord(b, st), 58)[:3]:
                    if not R.rub(b, st, n, 2): R.gm('pizz', P_PIZZ, b, st, n, 2, 80 if st != 10 else 62, gate=0.8)
        if tag == 'B' or seg == 2:                                           # el banjo, muy suave, en corcheas
            for st in range(0, 16, 2):
                n = voces(sg.chord(b, st), 62, 4)[(0, 2, 1, 3, 0, 2, 1, 2)[st // 2]]
                if not R.rub(b, st, n, 2, ('lead', 'niebla')): R.gm('banjo', P_BANJO, b, st, n, 2, 70 if st % 8 == 0 else 56, gate=0.9)
        if 'pad' in var: colchon(sg, R, b)
        burbuja(sg, R, b, 11 if (tag, k) != ('A', 8) else 10)
        R.kick(b, 0, 0.6)
        if k % 2 == 0: R.kick(b, 10, 0.45)
        if k % 4 == 0: R.dr('guiro', b, 4, GUIRO_L, 70, 3)
        elif tag == 'A':
            for st in (6, 12): R.dr('guiro', b, st, GUIRO_S, 62)
        for st in (2, 6, 10, 14): R.NZ['hat'].hit(sg.t(b, st), 2, HAT_F)


# ══ LA MEZCLA ════════════════════════════════════════════════════════════════════════════════════════════════════
LV = {
    'flappy_pantano': {'lead': 0, 'niebla': 0, 'fagot': 0, 'dbl': -11, 'cm': -5, 'bass': 3, 'pizz': 0, 'banjo': -8, 'pad': -5, 'burb': -3,
                       'kick': 5, 'snare': 6, 'hat': -8, 'crash': -7, 'guiro': -7, 'madera': -8},
    'map_flappy_pantano': {'lead': 0, 'niebla': 0, 'bass': -1, 'pizz': -3, 'banjo': -9, 'pad': -4, 'burb': -3, 'kick': 1, 'hat': -17, 'guiro': -13},
}
NIVEL_PARTE = {'N': 0.78}
VOZ = ('lead', 'niebla', 'fagot')
BATERIA = ('kick', 'snare', 'hat', 'crash', 'guiro', 'madera')
SIN_COLA = ('lead', 'fagot_gm', 'banjo', 'pizz')


def gm_a_tiempo(r, L, at_t, n, sin_cola):
    """La capa GM adelantada lo que tarda en sonar su instrumento (medido) y, si `sin_cola`, con cada nota callándose al
    entrar la siguiente (como montana_nes.tight_stem). Lo que suena antes del primer golpe del bucle va al final del bucle"""
    nuevo = lambda: GM.Rec(r.program, r.drums)
    t = sorted(r.ev)[len(r.ev) // 2]
    p = nuevo(); p.add(0.5, 0.5 + min(t[1] - t[0], 1.5), t[2], t[3])
    e = np.convolve(np.abs(p.render(3 * SR)), np.ones(48) / 48, mode='same')
    adv = int(np.argmax(e[SR // 2:] >= (0.25 if r.drums else 0.5) * e.max()))
    grupos = collections.defaultdict(list)
    for x in r.ev: grupos[round(x[0], 4)].append(x)
    ini = sorted(grupos)
    out, fin = np.zeros(L + SR), int(0.012 * SR)                             # (un segundo de margen por delante)
    for par in (0, 1) if sin_cola else (0,):
        rr, puerta = nuevo(), np.zeros(L + SR)
        for i in range(par, len(ini), 2 if sin_cola else 1):
            for x in grupos[ini[i]]: rr.add(x[0] + 1, x[1] + 1, x[2], x[3])
            if not sin_cola: continue
            a = int((ini[i] + 1) * SR) - adv
            s = min(max(x[1] for x in grupos[ini[i]]) + 0.10, ini[i + 1] if i + 1 < len(ini) else 1e9)
            c = min(int((s + 1) * SR), L + SR - fin)
            puerta[a:c] = 1.0
            puerta[c:c + fin] = np.maximum(puerta[c:c + fin], np.linspace(1, 0, fin))
        y = GM.cached(rr, L + SR)
        y = np.concatenate([y[adv:], np.zeros(adv)])
        if sin_cola: y = y * np.concatenate([puerta[adv:], np.zeros(adv)])
        out += y
    x = out[SR:]
    ev0 = [e_ for e_ in r.ev if abs(e_[0] - at_t) < 1e-3]
    if ev0 and adv:                                                          # (la entrada del primer golpe, al final del bucle)
        p = nuevo()
        for e_ in ev0: p.add(1.0, 1.0 + e_[1] - e_[0], e_[2], e_[3])
        x[n - adv:n] += p.render(2 * SR)[SR:SR + adv]
    return x, adv


def construye(track, v):
    spec = TRACKS[track]
    s16 = 60 * SR // spec['bpm'] // 4
    assert s16 * spec['bpm'] * 4 == 60 * SR and s16 % spec['frames'] == 0
    F.FRAME_S = s16 // spec['frames']; F.FPS = SR / F.FRAME_S
    sg = cancion(track, v); R = Rig(sg)
    (arregla_mapa if track.startswith('map') else arregla_nivel)(sg, R, v)
    n, at = sg.NB * 16 * s16, sg.INTRO * 16 * s16
    L = n + 3 * SR
    cut = lambda x: x[:L] - x[0]                                              # (el silencio, en 0: la cola no deja escalón)
    onda = lambda *ks: sum(cut(F.render_wave(R.Cn[k], ONDAS) * 0.0075) for k in ks)
    pulso = lambda k: cut(F.pulse_dac(F.render_pulse(R.Cn[k])))
    from scipy.signal import butter, sosfilt
    cero = F.tnd_dac(np.full(R.NS, 64 / 22638.0))
    ruido = lambda k: cut(F.tnd_dac(R.NZ[k].render() / 22638.0 * 12))
    S, adv = {}, {}
    for d in (R.G, R.D):
        for k, r in d.items(): S[k], adv[k] = gm_a_tiempo(r, L, at / SR, n, k in SIN_COLA)
    rms = GN.rms_on
    junta = lambda gm, chip, w: gm / rms(gm) + w * chip / rms(chip)             # (GM + un poco de N163: el color de la casa)
    S['lead'] = junta(S['lead'], onda('lead'), 0.5) if v == 'A' else pulso('lead')
    if 'fagot' in R.notes: S['fagot'] = junta(S.pop('fagot_gm'), onda('fagot'), 0.5) if v == 'A' else onda('fagot')
    suave = butter(1, 1800, btype='low', fs=SR, output='sos')                  # (el banjo, sin filo: que no tape la voz en 1-5 kHz)
    if 'banjo' in S: S['banjo'] = sosfilt(suave, S['banjo'])
    S.update(niebla=GN.delay(onda('niebla'), 3 * s16 / SR, 0.26, 3, 3000), dbl=pulso('dbl'), cm=onda('cm'), burb=onda('burb'),
             pad=onda('pad1', 'pad2', 'pad3'), bass=cut(F.tnd_dac(F.render_tri(R.Cn['bass']) / 8227.0)),
             kick=cut(F.tnd_dac((R.dk + 64) / 22638.0) - cero), snare=cut(F.tnd_dac((R.sn + 64) / 22638.0) - cero) + ruido('snare'),
             hat=ruido('hat'), crash=ruido('crash'))
    hp = butter(2, 30, btype='high', fs=SR, output='sos')
    S = {k: GN.fold(sosfilt(hp, x), n, at) for k, x in S.items() if np.abs(x).max() > 1e-9}
    g = GN.level(S, {k: LV[track][k] for k in S}, 'lead')
    # la niebla respira: esas partes, más bajas (la ganancia entra y sale en un cuarto de compás)
    env, bar = np.ones(n), 16 * s16
    for b in sg.starts:
        if sg.tag[b - 1] in NIVEL_PARTE and at:
            env[(b - 1) * bar:(b - 1 + sg.slen[b - 1]) * bar] = NIVEL_PARTE[sg.tag[b - 1]]
    env = np.convolve(np.pad(env, bar // 8, mode='edge'), np.ones(bar // 4) / (bar // 4), mode='same')[bar // 8:bar // 8 + n]
    S = {k: x * env for k, x in S.items()}
    x = sum(S[k] * g[k] for k in S)
    lado = sum(w * S[k] * g[k] for k, w in (('pizz', -0.3), ('banjo', 0.4), ('burb', 0.35), ('guiro', -0.35), ('hat', 0.25), ('cm', -0.2), ('madera', 0.3)) if k in S)
    y = F.master(np.stack([x + lado, x - lado], 1), lufs=spec['lufs'], ceiling=0.75)      # (con 0,8 el ogg pasaba de 1,0)
    return sg, R, S, g, y, n, at, adv


# ══ LAS COMPROBACIONES (números: no oyen) ════════════════════════════════════════════════════════════════════════
def cuentas(sg, mel):
    """los cuatro números de la guía + el contratiempo"""
    N_ = len(mel)
    iv = [y[2] - x[2] for x, y in zip(mel, mel[1:])]
    return dict(acorde=100 * np.mean([m[2] % 12 in sg.tones(m[0], m[1]) for m in mel]), grado=100 * np.mean([1 <= abs(i) <= 2 for i in iv]),
                repetidas=100 * np.mean([i == 0 for i in iv]), largas=100 * np.mean([m[3] >= 4 for m in mel]),
                contratiempo=100 * np.mean([m[1] % 4 != 0 for m in mel]))


def parecidos(sg, track, largo=7):
    """series de `largo` intervalos seguidos que la melodía comparte con los .mid de las demás pistas"""
    import study
    gram = lambda ns: {tuple(b - a for a, b in zip(ns[i:], ns[i + 1:i + largo + 1])) for i in range(len(ns) - largo)}
    mia, out = gram([m[2] for m in sg.mel]), {}
    for f in sorted(glob.glob(os.path.join(F.MID_DIR, '*.mid'))):
        k = os.path.basename(f)[:-4]
        if 'pantano' in k: continue
        voz = collections.defaultdict(list)
        for t, d, n, ch, tr in study.notes_of(f)[0]: voz[(tr, ch)].append(n)
        c = len(mia & set().union(*[gram(x) for x in voz.values()]))
        if c: out[k] = c
    return out


def informe(track, v, sg, R, S, g, y, n, at, adv):
    print(f'── {track} "{TRACKS[track]["title"]}" variante {v} "{VAR[v]}": {sg.bpm} BPM, intro {at / SR:.3f} s + bucle {sg.NB - sg.INTRO} compases = '
          f'{(n - at) / SR:.3f} s ({n - at} muestras)')
    e = {k: np.mean((S[k][at:n] * g[k]) ** 2) for k in S}; tot = sum(e.values())
    grp = lambda ks: 100 * sum(e.get(k, 0) for k in ks) / tot
    print(f'  {F.loudness(y):.1f} LUFS, pico {np.abs(y).max():.2f}; energía: voz {grp(VOZ):.0f} %, batería {grp(BATERIA):.0f} %, bajo {grp(["bass"]):.0f} %')
    print('  ' + ' '.join(f'{k} {100 * x / tot:.1f}' for k, x in sorted(e.items(), key=lambda q: -q[1])))
    print('  capas GM adelantadas (ms): ' + ', '.join(f'{k} {1000 * a / SR:.0f}' for k, a in adv.items()))
    largas, sueltas, fuera, _ = J.check(sg)
    c = cuentas(sg, sg.mel)
    print(f'  melodía: {len(sg.mel)} notas, {nm(min(m[2] for m in sg.mel))}-{nm(max(m[2] for m in sg.mel))} · acorde {c["acorde"]:.0f} % (79-90) · por grado '
          f'{c["grado"]:.0f} % (20-44) · repetidas {c["repetidas"]:.0f} % (1-23) · largas {c["largas"]:.0f} % (11-46) · a contratiempo {c["contratiempo"]:.0f} % (56-76)')
    print(f'  largas fuera del acorde {largas or "ninguna"} · sueltas {sueltas or "ninguna"} · fuera de la escala {fuera or "ninguna"}')
    for a, b0 in enumerate(sg.starts):
        m = [x for x in sg.mel if sg.sidx[x[0] - 1] == a]
        if m: print(f'    {sg.tag[b0 - 1]:5s} c{b0:<3d} ' + ' '.join(f'{k} {x:.0f}' for k, x in cuentas(sg, m).items()))
    # choques: la melodía contra todas las voces, y las voces entre sí (una corchea o más)
    for k in [k for k in R.notes if k not in ('lead', 'niebla', 'fagot', 'fagot_gm', 'dbl')]:
        cl = J.clashes(sg, sg.mel, R.notes[k])
        if cl: print(f'  choques melodía / {k}: {cl[:8]}')
    acomp = [k for k in ('bass', 'pizz', 'banjo', 'cm', 'burb', 'pad1', 'pad2', 'pad3') if k in R.notes]
    malas = [(k, int(a // 16) + 1, a % 16, nm(m)) for k in acomp if k != 'bass' for a, b, m in R.notes[k]
             if m % 12 not in sg.tones(int(a // 16) + 1, a % 16)]
    print('  acompañamiento fuera del acorde:', malas or 'ninguno')
    print('  bajo, notas de 3 o más fuera de raíz / 5ª:', [(int(a // 16) + 1, a % 16, nm(m)) for a, b, m in R.notes['bass'] if b - a >= 3 and
          (m - sg.chord(int(a // 16) + 1, a % 16)[0]) % 12 not in (0, 7)] or 'ninguna')
    # secciones y costura
    cn = lambda c: J.NAMES[c[0]] + {MIN: 'm', DOM: '7'}.get(c[1], '')
    bj = sorted(R.notes['bass'])
    for b in [s for s in sg.starts if s > sg.INTRO + 1] + [sg.NB + 1]:
        d = b if b <= sg.NB else sg.INTRO + 1
        ult = [m for m in sg.mel if m[0] <= b - 1][-1]; pri = [m for m in sg.mel if m[0] >= d][0]
        b1 = [x for x in bj if x[0] < (b - 1) * 16][-1][2]; b2 = [x for x in bj if x[0] >= (d - 1) * 16][0][2]
        print(f'    {"COSTURA" if b > sg.NB else "cambio "} c{b - 1}→c{d}: {cn(sg.chords[b - 2][1])} → {cn(sg.chords[d - 1][0])} · melodía {nm(ult[2])} → {nm(pri[2])} '
              f'({pri[2] - ult[2]:+d}) · bajo {nm(b1)} → {nm(b2)} ({b2 - b1:+d})')
    # nivel de cada parte y cuánto tapa el acompañamiento a la voz en 1-5 kHz
    from scipy.signal import butter, sosfilt
    bp = butter(2, (1000, 5000), btype='band', fs=SR, output='sos')
    vz = sosfilt(bp, sum(S[k] * g[k] for k in VOZ if k in S))
    ac = sosfilt(bp, sum(S[k] * g[k] for k in S if k not in VOZ + BATERIA + ('dbl',)))
    db = lambda x: 10 * np.log10(np.mean(x ** 2) + 1e-12)
    bar = 16 * 60 * SR // sg.bpm // 4
    tr = [(sg.tag[b - 1], (b - 1) * bar, (b - 1 + sg.slen[b - 1]) * bar) for b in sg.starts]
    ref = db(y[tr[1 if at else 0][1]:tr[1 if at else 0][2]])
    print('  sonoridad vs la 1ª A (dB): ' + ' · '.join(f'{t} {db(y[a:b]) - ref:+.1f}' for t, a, b in tr))
    print('  acompañamiento con notas menos voz, 1-5 kHz (dB): ' + ' · '.join(f'{t} {db(ac[a:b]) - db(vz[a:b]):+.1f}' for t, a, b in tr if a >= at))
    a, b = at + (n - at) // 8 * bool(at), at + (n - at) // 4 if at else n                         # (A': donde más se juntan)
    print('    capas menos voz en esa banda, A\' (dB): ' + ' · '.join(f'{k} {db(sosfilt(bp, S[k][a:b] * g[k])) - db(vz[a:b]):+.1f}' for k in S if k not in VOZ))
    print(f'  acentos (burbujas): {len({int(q[0] // 16) for q in R.notes["burb"]})} compases')
    if at:
        ov, quien, media = J.attack_overlap(sg)
        a0 = sg.starts[1]
        mios = {(b - a0, float(st)) for b, st, nn, d in sg.mel if a0 <= b < a0 + 7}
        jg = {k: len(mios & {(i, float(st)) for i, x in enumerate(J.J1_MEL[k]['A'][:7]) for _, st, _, _ in P(1, x)}) / len(mios) for k in 'AB'}
        print(f'  golpes de la frase A en común: máx. {100 * ov:.0f} % ({quien}), media {100 * media:.0f} %, jungla_1 (B, la instalada) {100 * jg["B"]:.0f} %')
    print('  series de 7 intervalos en común con otras pistas:', parecidos(sg, track) or 'ninguna')


def mide_ogg(ruta, compases, bpm):
    """lo que carga el juego: muestras exactas, pico, LUFS, silencios y el salto de la costura"""
    import soundfile as sf
    x, sr = sf.read(ruta)
    esp = compases * 16 * (60 * SR // bpm // 4)
    m = x.mean(1); w = int(0.05 * sr)
    r = np.sqrt(np.mean(m[:len(m) // w * w].reshape(-1, w) ** 2, 1))
    salto = np.abs(x[0] - x[-1]).max(); normal = np.percentile(np.abs(np.diff(x, axis=0)).max(1), 99.9)
    print(f'  {ruta}: {len(x)} muestras (esperadas {esp}{", EXACTO" if len(x) == esp else ", ¡NO COINCIDE!"}), {sr} Hz, pico {np.abs(x).max():.3f}, '
          f'muestras ≥ 1: {(np.abs(x) >= 1).sum()}, {F.loudness(x):.1f} LUFS, tramo de 50 ms más flojo (s {r.argmin() * 0.05:.2f}) {20 * np.log10(r.min() / np.sqrt(np.mean(m ** 2)) + 1e-9):.1f} dB, '
          f'salto fin→principio {salto:.3f} (percentil 99,9 dentro: {normal:.3f})')


LEEME = '''MUSICA DEL PANTANO (zona 2 de la campana Flappy). NO se ha escuchado: solo numeros.

flappy_pantano "Burbujas en el Lodo" (los niveles) y map_flappy_pantano "Niebla Verde" (el mapa de la zona).
A = clarinete y fagot sobre los chips de la casa.   B = la misma composicion con la voz solo de consola (instalada: la eligio el usuario).

  <pista>_<variante>.ogg          intro (si tiene) + el bucle dos veces
  <pista>_<variante>_costura.ogg  los ultimos 8 s del bucle y los primeros 8 s, dos veces (con 1 s de silencio en medio)

Partes del nivel (minuto de la previa): intro 0:00 / A 0:07.6 / A' 0:22.9 / B (Si bemol mayor, acaba con la llamada) 0:38.1 /
M el lodo te atrapa 0:53.3 / C las burbujas, estribillo 1:08.6 / N la niebla 1:23.8 / A'' 1:39.0 / C' 1:54.3 / vuelta 2:09.5
Partes del mapa: A 0:00 / B 0:19.2 (la llamada en 0:24.0) / A' 0:38.4 / vuelta 0:57.6

Si algo suena raro, basta con decir el minuto. Para instalar la otra variante:
  INSTALL=1 PANTANO=B MAPA_PANTANO=B ~/.venvs/fm-music/bin/python tools/music/pantano.py
'''

if __name__ == '__main__':
    for track in [a for a in sys.argv[1:] if a in TRACKS] or TRACKS:
        for v in 'AB':
            res = construye(track, v)
            informe(track, v, *res)
            if os.environ.get('REPORT'): continue
            sg, R, y, at = res[0], res[1], res[4], res[6]
            os.makedirs(PRUEBAS, exist_ok=True)
            base = os.path.join(PRUEBAS, f'{track}_{v}')
            J.enc(np.concatenate([y, y[at:]]), base + '.ogg')
            J.enc(np.concatenate([y[-8 * SR:], y[at:at + 8 * SR], np.zeros((SR, 2))] * 2), base + '_costura.ogg')
            if os.environ.get('INSTALL') and os.environ.get(TRACKS[track]['env'], 'B') == v:
                GN.export(track, y, at)
                J.write_mid(F.out(track, 'mid'), sg, R)
                sal = F.out(track, 'ogg')[:-4]
                if at: mide_ogg(sal + '_intro.ogg', sg.INTRO, sg.bpm)
                mide_ogg(sal + ('_loop.ogg' if at else '.ogg'), sg.NB - sg.INTRO, sg.bpm)
                print(f'  instalada la variante {v}')
    if not os.environ.get('REPORT'):
        open(os.path.join(PRUEBAS, 'LEEME.txt'), 'w').write(LEEME)
        print(f'  previas en {PRUEBAS}')
