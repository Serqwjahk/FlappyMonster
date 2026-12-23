#!/usr/bin/env python3
# tools/music/desierto.py
# La música del DESIERTO, la zona 3 de la campaña Flappy. Dos pistas del mismo mundo y con el mismo motivo (el tema del
# jefe, el Sopladunas, está en sopladunas.py):
#
#   flappy_desierto      "Tiembla el Horizonte" — los NIVELES: La menor, 135 BPM, intro 4 + bucle de 64 compases (7,11 + 113,78 s)
#   map_flappy_desierto  "Huellas en la Duna"   — el MAPA: La menor, 98 BPM, A · B · A' = 24 compases = 58,8 s, un archivo
#
# LA IDEA: lo del sitio no es una escala "árabe", son tres cosas.
#   1 EL PASO: la zancada larga-corta de quien anda por arena, 3+2+3 en cada medio compás (golpes 0·3·5·8·11·13). La comparten
#     melodía, bajo, bombo y guitarra. La melodía es pentatónica menor que cae desde arriba sobre un La que no se mueve
#     (blues del desierto), sin sensible: la 7ª es siempre Sol natural.
#   2 EL ESPEJISMO: la melodía se queda en una nota y lo que hay debajo resulta ser otra cosa. Acordes a distancia de 3ª con
#     una nota en común (La - Fa con el La; Do - La con el Mi): el Do# que se veía era un Do.
#   3 LO QUE TIEMBLA NO ESTÁ: el acento es un eco de la melodía que tiembla, solo donde ella descansa (como las columnas falsas).
#
# Forma del nivel:
#   intro  viento, palmas y la guitarra sobre el La · A la melodía (acaba en pregunta) · A' (cierra; entra el colchón)
#   B      LAS RUINAS: notas largas en Fa / Do; la cierra LA LLAMADA (Sol-Do-Mi-Sol), una vez
#   M      EL ESPEJISMO: casi sin batería; los acordes cambian debajo de la nota tenida
#   S      LA TORMENTA: rachas de semicorcheas que empujan hacia arriba; el GIRO OSCURO (Si♭, el ♭II) y medio compás de silencio
#   C      EL ESTRIBILLO · A'' con contracanto · C' el estribillo con la octava; su último compás baja hasta un paso del bucle
# Dos variantes de cada pista (misma composición):  A "guitarra" (guitarra limpia GM + caña N163) · B "chip" (la voz es el
# pulso del 2A03; la INSTALADA por defecto: en el Pantano el usuario eligió la de consola)
# NO se ha escuchado: solo números.
#
#   ~/.venvs/fm-music/bin/python tools/music/desierto.py [flappy_desierto map_flappy_desierto]
#                          previas en FlappyMonster_pruebas/desierto_musica/ (+ LEEME.txt)
#   REPORT=1 …             solo números
#   INSTALL=1 [DESIERTO=A|B] [MAPA_DESIERTO=A|B] …   además escribe assets/music/ y tools/music/mid/
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import famicom as F
from famicom import SR, wavetable, q_n163, q_tri
import gloomy_nes as GN
import jungla_nes as J
import pantano as PT
import worlds_nes as W

nm, voces, grave = J.nm, PT.voces, PT.grave
MAJ, MIN, MIN7 = (0, 4, 7), (0, 3, 7), (0, 3, 7, 10)
LA_M = {9, 11, 0, 2, 4, 5, 7}                 # La menor natural (Do#, Fa# y Si♭ solo entran con su acorde)
PRUEBAS = os.path.join(os.environ.get('FM_PRUEBAS', os.path.expanduser('~/FlappyMonster_pruebas')), 'desierto_musica')
F.PATHS.update({'flappy_desierto': 'flappy/flappy_desierto', 'map_flappy_desierto': 'map/map_flappy_desierto'})


def CH(txt):
    """'Am7 F|D' → acordes por compás (tríadas y m7: el Sol sobre La menor es del acorde)"""
    def uno(t):
        r = t[:2] if t[1:2] in ('#', 'b') and t[1:2] else t[:1]
        pc = (W._PC[r[0]] + (1 if r[1:] == '#' else -1 if r[1:] == 'b' else 0)) % 12
        return pc, {'': MAJ, 'm': MIN, 'm7': MIN7}[t[len(r):]]
    return [tuple(uno(x) for x in t.split('|')) if '|' in t else uno(t) for t in txt.split()]


# ══ LA COMPOSICIÓN: "semicorchea:nota/duración" ══════════════════════════════════════════════════════════════════
A = ["0:E5/3 3:E5/2 5:A5/5 10:G5/1 11:E5/2 13:D5/1 14:C5/2",                 # la llamada desde la duna: sube y cae rodando
     "0:A4/3 3:C5/2 5:E5/5",
     "0:D5/3 3:D5/2 5:G5/5 10:A5/1 11:G5/2 13:D5/3",
     "0:E5/3 3:D5/2 5:C5/3 8:A4/4",
     "0:C5/3 3:C5/2 5:F5/5 10:G5/1 11:A5/2 13:F5/3",
     "0:G5/5 5:E5/3 8:C5/3 11:D5/2 13:E5/3",
     "0:D5/3 3:B4/2 5:G4/3 8:B4/3 11:D5/2 13:G5/3",
     "0:E5/3 3:G5/2 5:B4/5"]                                                  # (pregunta)
A_CH = "Am7 Am7 G Am7 F C G Em7"
A1 = A[:4] + ["0:C5/3 3:C5/2 5:A5/5 10:G5/1 11:F5/2 13:C5/3",
              "0:E5/3 3:G5/2 5:C6/6 11:G5/2 13:E5/3",
              "0:D5/3 3:G5/2 5:B5/3 8:G5/3 11:E5/2 13:B4/3",
              "0:C5/3 3:B4/2 5:A4/6"]
A1_CH = "Am7 Am7 G Am7 F C G|Em7 Am7"
B = ["0:A5/8 8:G5/2 10:F5/3 13:C5/3", "0:E5/5 5:G5/8",
     "0:B5/8 8:A5/2 10:G5/3 13:D5/3", "0:E5/5 5:C5/3 8:A4/5",
     "0:F5/3 3:A5/2 5:C6/6 11:B5/2 13:A5/3", "0:G5/8 8:E5/3 11:G5/2 13:C6/3",
     "0:A5/3 3:F5/2 5:D5/3 8:B4/3 11:D5/2 13:B4/3",
     "0:G4/3 3:C5/2 5:E5/3 8:G5/8"]                                           # LA LLAMADA, con el paso de la zona
B_CH = "F C G Am7 F C Dm7|G C"
M = ["0:E5/3 3:C#5/2 5:A5/9", "0:G5/5 5:E5/9",                                # (el La y el Mi no se mueven: cambia lo de debajo)
     "0:F5/3 3:C5/2 5:A5/9", "0:B5/5 5:G5/8",
     "0:E6/3 3:C#6/2 5:A5/3 8:F5/3 11:A5/2 13:C6/3",                          # la misma figura, y el Do# era un Do
     "0:G5/3 3:C6/2 5:E6/3 8:E6/3 11:C#6/2 13:A5/3",
     "0:C6/3 3:A5/2 5:F5/3 8:F#5/3 11:A5/2 13:D6/3", "0:B5/8 8:G5/5"]
M_CH = "A|F C|A F|D G|Em7 A|F C|A F|D Em7"
S = ["0:A4/1 1:C5/1 2:E5/1 3:A5/5 8:G5/1 9:E5/1 10:D5/1 11:C5/5",             # la racha: empuja, y te suelta
     "2:E5/1 3:G5/1 4:A5/1 5:C6/6 11:A5/2 13:G5/3",
     "0:F4/1 1:A4/1 2:C5/1 3:F5/5 8:A5/1 9:G5/1 10:F5/1 11:C5/5",
     "2:C5/1 3:F5/1 4:A5/1 5:C6/6 11:A5/2 13:F5/3",
     "0:D5/1 1:F5/1 2:A5/1 3:D6/5 8:C6/1 9:A5/1 10:G5/1 11:F5/5",
     "2:A5/1 3:C6/1 4:D6/1 5:F6/6 11:D6/2 13:A5/3",
     "0:Bb5/1 1:D6/1 2:F6/1 3:D6/5 8:F6/1 9:D6/1 10:C6/1 11:Bb5/5",           # Si♭: el giro oscuro
     "0:F5/3 3:Bb5/2 5:D6/3"]                                                  # … y se para el aire
S_CH = "Am7 Am7 F F Dm7 Dm7 Bb Bb"
C = ["0:A5/3 3:C6/2 5:F6/6 11:C6/2 13:A5/3", "0:B5/3 3:A5/2 5:G5/3 8:B5/3 11:D6/2 13:B5/3",
     "0:C6/3 3:D6/2 5:E6/6 11:D6/2 13:C6/3", "0:A5/5 5:G5/3 8:E5/5",
     "0:A5/3 3:C6/2 5:F6/6 11:C6/2 13:F6/3", "0:D6/5 5:B5/3 8:G5/3 11:B5/2 13:D6/3",
     "0:E6/3 3:D6/2 5:C6/3 8:D6/3 11:B5/2 13:G5/3", "0:A5/3 3:G5/2 5:A5/6"]
C_CH = "F G Am7 Am7 F G C|G Am7"
C1 = C[:7] + ["0:B5/3 3:G5/2 5:E5/3 8:D5/3 11:B4/2 13:D5/3"]                   # (la vuelta: a un paso del Mi)
C1_CH = "F G Am7 Am7 F G C|G Em7"

# El mapa: el mismo motivo, el doble de largo
MA = ["0:E5/4 4:E5/2 6:A5/6 12:G5/4", "0:F5/6 6:C5/5",
      "0:G4/4 4:C5/2 6:E5/6 12:D5/2 14:C5/2", "0:D5/4 4:B4/6",
      "0:C5/4 4:C5/2 6:E5/6 12:G5/4", "0:A5/6 6:F5/2 8:C5/5",
      "0:D5/4 4:E5/2 6:F5/2 8:A5/4 12:F5/4", "0:E5/4 4:B4/6"]
MA_CH = "Am7 F C G Am7 F Dm7 Em7"
MA1 = MA[:6] + ["0:D5/4 4:E5/2 6:F5/2 8:E5/4 12:B4/4", "0:A4/8"]
MA1_CH = "Am7 F C G Am7 F Dm7|Em7 Am7"
MB = ["0:C#5/4 4:E5/2 6:A5/9", "0:G5/6 6:E5/8", "0:C5/4 4:F5/2 6:A5/8", "0:B5/6 6:G5/2 8:D5/5",
      "0:A5/6 6:G5/2 8:F5/2 10:C5/6", "0:G4/4 4:C5/4 8:E5/4 12:G5/4",         # LA LLAMADA
      "0:F5/6 6:D5/2 8:Bb4/5", "0:B4/4 4:D5/4 8:G5/3"]                         # el giro oscuro, y la vuelta
MB_CH = "A|F C|A F|D G F C Bb G"

VAR = {'A': 'guitarra', 'B': 'chip'}
# frames = frames del driver por semicorchea (justos: 135 BPM = 4900 muestras = 7 × 700; 98 BPM = 6750 = 9 × 750)
TRACKS = {
    'flappy_desierto': dict(bpm=135, frames=7, intro=4, title='Tiembla el Horizonte', lufs=-11.0, env='DESIERTO', secs=lambda v: [
        ('intro', "Am7 Am7 G Am7", [''] * 4, 16, ''), ('A', A_CH, A, 16, ''), ('A', A1_CH, A1, 16, 'pad'), ('B', B_CH, B, 16, 'pad'),
        ('M', M_CH, M, 16, 'pad'), ('S', S_CH, S, 16, ''), ('C', C_CH, C, 16, 'pad'), ('A', A1_CH, A1, 16, 'pad cm'),
        ('C', C1_CH, C1, 16, 'pad dbl')]),
    'map_flappy_desierto': dict(bpm=98, frames=9, intro=0, title='Huellas en la Duna', lufs=-11.5, env='MAPA_DESIERTO', secs=lambda v: [
        ('A', MA_CH, MA, 16, ''), ('B', MB_CH, MB, 16, 'pad'), ('A', MA1_CH, MA1, 16, 'pad')]),
}
for k, t in TRACKS.items(): J.TRACKS[k] = dict(t, scale=LA_M, tonic=(9, MIN))


def cancion(track, v):
    antes, J.CH = J.CH, CH                                                    # (J.Song lee los acordes con J.CH)
    try: sg = J.Song(track, v)
    finally: J.CH = antes
    sg.INTRO = TRACKS[track]['intro']
    return sg


# ══ INSTRUMENTOS ═════════════════════════════════════════════════════════════════════════════════════════════════
P_LIMPIA, P_APAGADA, P_TAIKO = 27, 28, 116
PALMA, CABASA, MARACAS, CONGA_O, CONGA_L = 39, 69, 70, 63, 64
ONDAS = [wavetable([1.0, 0.1, 0.45, 0.06, 0.2, 0.03, 0.1]),       # 0 caña
         wavetable([1.0, 0.3, 0.1]),                               # 1 colchón
         wavetable([1.0, 0.0, 0.35, 0.0, 0.12]),                   # 2 espejismo (hueca)
         wavetable([1.0, 0.5, 0.18, 0.06])]                        # 3 flauta (el centro del mapa)
I_CANA = {'vol': [9, 12, 14, 14, 13, 13], 'sus': 12, 'vib': (16, 0.18, 5.3), 'duty': 0}
I_VOZ = {'vol': [14, 14, 13, 13, 12, 12], 'sus': 12, 'vib': (14, 0.2, 5.6), 'duty': [0.125, 0.125, 0.25, 0.25, 0.5], 'drop': [-0.8, -0.3]}
I_FLAUTA = {'vol': [9, 12, 14, 14, 13, 13], 'sus': 12, 'vib': (14, 0.22, 5.0), 'duty': 3}
I_ESP = {'vol': [10, 6, 12, 6, 11, 5, 9, 4, 7, 3, 5, 2], 'sus': 2, 'vib': (0, 0.45, 14), 'duty': 2}     # tiembla
I_OCT = {'vol': [8, 7, 6, 6, 5, 5], 'sus': 5, 'duty': 0.125}
I_PAD = {'vol': [2, 3, 4, 5, 5, 5], 'sus': 5, 'vib': (24, 0.12, 4.5), 'duty': 1}
I_CM = {'vol': [6, 9, 11, 11, 10, 9], 'sus': 9, 'duty': 0}
HAT, HAT_F, CRASH = PT.HAT, PT.HAT_F, PT.CRASH


class Rig(J.Rig):
    def __init__(self, sg):
        super().__init__(sg)
        for k in ('esp', 'flauta', 'pad3'): self.Cn[k] = F.Chan(len(self.Cn['lead'].f))
        self.NZ['viento'] = F.Noise(len(self.Cn['lead'].f))
        for z in self.NZ.values(): z.exact = True

    def roza(self, b, st, n, d): return self.rub(b, st, n, d, ('lead', 'flauta'))

    def viento(self, b, st, pasos, tope=5, per=5):
        """una racha: ruido que crece y se va, sin llegar a nota tenida"""
        n = pasos * TRACKS[self.sg.track]['frames']
        self.NZ['viento'].hit(self.sg.t(b, st), per, [max(0, int(round(tope * np.sin(np.pi * (i / n) ** 1.5)))) for i in range(n)])


def espejismo(sg, R, b):
    """EL ACENTO: donde la melodía descansa 3 semicorcheas o más, sus dos últimas alturas vuelven una octava arriba, temblando"""
    ms = [m for m in sg.mel if m[0] == b]
    if not ms: return
    fin = ms[-1][1] + ms[-1][3]
    if 16 - fin < 3: return
    ac = sg.tones(b, fin)
    ns = [m[2] for m in ms if m[2] % 12 in ac][-2:]
    for i, (st, n) in enumerate(zip((fin, fin + 1, fin + 2, fin + 3), (ns * 2)[:4])):
        if st < 16 and n + 12 <= 96: R.chip('esp', b, st, n + 12, 1, I_ESP, q=q_n163, release=2)


def canta(sg, R, v, b, tag, var):
    for bb, st, n, d in [m for m in sg.mel if m[0] == b]:
        if tag == 'B' and sg.INTRO == 0: R.chip('flauta', b, st, n, d, I_FLAUTA, q=q_n163, gate=0.96, release=4)
        elif v == 'A':
            R.gm('lead', P_LIMPIA, b, st, n, d, 104 if tag in 'SC' else 96, gate=0.96)
            R.chip('lead', b, st, n, d, I_CANA, q=q_n163, release=2)
        else: R.chip('lead', b, st, n, d, I_VOZ, release=2)
        if 'dbl' in var: R.chip('dbl', b, st, n, d, I_OCT, release=2)          # (una sola octava en toda la parte: la de la voz)


def colchon(sg, R, b):
    for h in (0, 1):
        for ch, n in zip(('pad1', 'pad2', 'pad3'), voces(sg.chords[b - 1][h], 55)):
            if not R.roza(b, h * 8, n, 8): R.chip(ch, b, h * 8, n, 8, I_PAD, q=q_n163, gate=0.97, release=5)


def contracanto(sg, R, b, prev):
    for h in (0, 1):
        r, q = sg.chords[b - 1][h]
        c = [p for p in range(50, 63) if (p - r) % 12 in q[:3]]
        c = [p for p in c if not R.roza(b, h * 8, p, 8)] or c
        prev = min(c, key=lambda p: (abs(p - prev) if p != prev else 2.5, p))
        R.chip('cm', b, h * 8, prev, 8, I_CM, q=q_n163, gate=0.94, release=3)
    return prev


def acerca(sg, R, b, st, d):
    """la nota del bajo que lleva por grado a la raíz del compás siguiente"""
    g = grave((sg.chords[b] if b < sg.NB else sg.chords[sg.INTRO])[0][0])
    ac = sg.tones(b, st)
    ap = [p for p in (g - 2, g + 2, g - 1, g + 1, g - 3, g + 3) if (p % 12 in ac or p % 12 in LA_M and
          not {(p + 1) % 12, (p - 1) % 12} & ac) and not R.roza(b, st, p, d)]
    return ap[0] if ap else grave(sg.chord(b, st)[0])


def punteo(sg, R, b, pasos, vel, prog=P_APAGADA, k='guit'):
    """la guitarra: el pulgar en la raíz y los dedos arriba, siempre con notas del acorde"""
    for i, st in enumerate(pasos):
        vs = voces(sg.chord(b, st), 57, 5)
        n = vs[(0, 2, 3, 1, 4, 2)[i % 6] if len(vs) > 4 else 0]
        d = (pasos[i + 1] if i + 1 < len(pasos) else 16) - st
        if not R.roza(b, st, n, d): R.gm(k, prog, b, st, n, min(d, 3), vel if st % 8 == 0 else vel - 14, gate=0.9)


PASO = (0, 3, 5, 8, 11, 13)


def arregla_nivel(sg, R, v):
    for b in range(1, sg.NB + 1): canta(sg, R, v, b, sg.tag[b - 1], sg.var[b - 1])
    prev = 57
    for b in range(1, sg.NB + 1):
        tag, var, k, L = sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1], sg.slen[b - 1]
        ult = k == L
        r, r2 = sg.chord(b, 0)[0], sg.chord(b, 8)[0]
        t = lambda st: sg.t(b, st)
        bj = lambda st, n, d, gate=0.88: PT.bajo(R, b, st, n, d, gate)
        calma = tag == 'S' and ult                                             # (el aire se para a mitad de compás)
        # ── EL BAJO: la zancada (0 · 5 · 8 · 13); en la tormenta, corcheas ──
        if calma:
            for st in (0, 3, 5): bj(st, grave(r) + (12 if st == 3 else 0), 2)
        elif tag == 'M' or (tag == 'intro' and k <= 2):
            bj(0, grave(r), 8, 0.97); bj(8, grave(r2) if r2 != r else grave(r + 7), 8, 0.97)
        elif tag == 'S':
            for st in range(0, 14, 2): bj(st, grave(r) + (12 if st % 8 == 6 else 0), 2, 0.8)
            bj(14, acerca(sg, R, b, 14, 2), 2)
        else:
            bj(0, grave(r), 4); bj(5, grave(r + 7), 2); bj(8, grave(r2), 3)
            if tag == 'C': bj(11, grave(r2) + 12, 1)
            bj(13, acerca(sg, R, b, 13, 3), 3)
        # ── LA GUITARRA ──
        if tag == 'intro': punteo(sg, R, b, PASO if k > 1 else (0, 5, 8, 13), 92)
        elif tag == 'A': punteo(sg, R, b, PASO, 84)
        elif tag == 'B': punteo(sg, R, b, (0, 5, 8, 13), 80, P_LIMPIA, 'guit2')
        elif tag == 'M': punteo(sg, R, b, (2, 6, 10, 14), 64, P_LIMPIA, 'guit2')
        elif tag == 'S' and not calma: punteo(sg, R, b, tuple(range(0, 16, 2)), 90)
        elif tag == 'C':
            for st in (3, 6, 11, 14):                                          # acordes a contratiempo
                for n in voces(sg.chord(b, st), 60)[:3]:
                    if not R.roza(b, st, n, 2): R.gm('guit', P_APAGADA, b, st, n, 2, 88, gate=0.8)
        if 'pad' in var: colchon(sg, R, b)
        if 'cm' in var: prev = contracanto(sg, R, b, prev)
        if not calma: espejismo(sg, R, b)
        # ── EL VIENTO ──
        if tag == 'intro' and k in (1, 3): R.viento(b, 0, 28, 6)
        if tag == 'M' and k % 2 == 0: R.viento(b, 0, 16, 4, 6)
        if tag == 'S' and k % 2 == 1 and k < 8: R.viento(b, 0, 14, 8, 4)
        if ult and tag in ('A', 'B', 'M', 'C'): R.viento(b, 4, 12, 6)
        if calma: R.viento(b, 8, 8, 3, 6)
        # ── LA BATERÍA: bombo en la zancada, caja en 2 y 4, palmas, y la cabasa es la arena ──
        lleno = tag in ('B', 'C')
        for st in range(16):
            if tag == 'intro':
                if k >= 2 and st in (0, 5, 8): R.kick(b, st, 0.85 if st != 5 else 0.6)
                if st in (4, 12) or (st == 7 and k % 2 == 0): R.dr('palmas', b, st, PALMA, 84)
                R.dr('arena', b, st, CABASA, 70 if st in PASO else 40)
                if ult and st >= 12: R.snare(b, st, 0.4 + 0.12 * (st - 12))
                continue
            if tag == 'M':
                if st == 0 or (st == 8 and k > 4): R.kick(b, st, 0.65)
                if k > 4 and st == 12: R.dr('palmas', b, st, PALMA, 70)
                if st % 2 == 0: R.dr('arena', b, st, CABASA, 58 if st in PASO else 38)
                if ult and st >= 8: R.snare(b, st, 0.2 + 0.09 * (st - 8))
                continue
            if calma:
                if st in (0, 3, 5): R.kick(b, st, 1.0); R.snare(b, st, 0.7 + 0.1 * (st // 3)); R.gm('taiko', P_TAIKO, b, st, 45, 3, 104)
                if st == 5: R.NZ['crash'].hit(t(st), 3, CRASH)
                continue
            if tag == 'S':
                if st in (0, 3, 8, 11): R.kick(b, st, 1.0 if st % 8 == 0 else 0.8)
                if st in (4, 12): R.snare(b, st, 1.0)
                if st in (7, 9, 15): R.snare(b, st, 0.32)
                if st in (0, 6, 10): R.gm('taiko', P_TAIKO, b, st, 40 + (r - 40) % 12, 3, 104 if st == 0 else 84)
                R.NZ['hat'].hit(t(st), 1, HAT if st % 4 == 2 else HAT_F)
                R.dr('arena', b, st, MARACAS, 74 if st % 4 == 2 else 50)
                if st == 0 and k in (1, 5, 7): R.NZ['crash'].hit(t(0), 3, CRASH)
                continue
            if st in (0, 5, 8, 13): R.kick(b, st, (1.0, 0.7, 0.9, 0.75)[(0, 5, 8, 13).index(st)])
            if st in (4, 12): R.snare(b, st, 0.95 if lleno else 0.8); R.dr('palmas', b, st, PALMA, 78)
            if st == 7 and k % 2 == 0: R.dr('palmas', b, st, PALMA, 62)
            if st in (10, 15) and not ult: R.snare(b, st, 0.28)
            if st in (3, 6, 11, 14) and tag != 'B': R.dr('congas', b, st, CONGA_O if st % 8 == 3 else CONGA_L, 74)
            R.dr('arena', b, st, CABASA, 72 if st in PASO else 44)
            R.NZ['hat'].hit(t(st), 1 if lleno else 2, HAT if st % 4 == 2 else HAT_F if st % 2 == 0 or lleno else [1])
            if st == 0 and (k == 1 or (k == 5 and 'dbl' in var)): R.NZ['crash'].hit(t(0), 3, CRASH)
            if ult and st >= 13: R.snare(b, st, 0.5 + 0.12 * (st - 13))


def arregla_mapa(sg, R, v):
    for b in range(1, sg.NB + 1): canta(sg, R, v, b, sg.tag[b - 1], sg.var[b - 1])
    for b in range(1, sg.NB + 1):
        tag, var, k, seg = sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1], sg.sidx[b - 1]
        r, r2 = sg.chord(b, 0)[0], sg.chord(b, 8)[0]
        PT.bajo(R, b, 0, grave(r), 5, 0.97); PT.bajo(R, b, 5, grave(r + 7), 3)
        PT.bajo(R, b, 8, grave(r2) if r2 != r else grave(r), 8, 0.97)
        punteo(sg, R, b, ((0, 5, 8, 13), (2, 6, 10, 14), PASO)[seg], 78 if tag == 'A' else 62, P_LIMPIA, 'guit')
        if 'pad' in var: colchon(sg, R, b)
        espejismo(sg, R, b)
        if k in (4, 8): R.viento(b, 2, 14, 5, 6)
        R.kick(b, 0, 0.6)
        if k % 2 == 0: R.kick(b, 8, 0.45)
        if tag == 'A':
            R.dr('palmas', b, 12, PALMA, 56)
            if seg == 2: R.dr('congas', b, 5, CONGA_L, 62); R.dr('congas', b, 13, CONGA_O, 58)
        for st in PASO: R.dr('arena', b, st, CABASA, 58 if st % 8 == 0 else 46)


# ══ LA MEZCLA ════════════════════════════════════════════════════════════════════════════════════════════════════
LV = {
    'flappy_desierto': {'lead': 0, 'dbl': -8, 'cm': -5, 'bass': 2, 'guit': -4, 'guit2': -5, 'pad': -5, 'esp': -5, 'kick': 3.5, 'snare': 5,
                        'hat': -9, 'crash': -7, 'viento': -9, 'palmas': -5, 'arena': -10, 'congas': -6, 'taiko': -3},
    'map_flappy_desierto': {'lead': 0, 'flauta': 0, 'bass': -1, 'guit': -7, 'pad': -5, 'esp': -7, 'kick': 1, 'viento': -14, 'palmas': -13, 'arena': -15, 'congas': -10},
}
NIVEL_PARTE = {'M': 0.8}
VOZ = ('lead', 'flauta')
BATERIA = ('kick', 'snare', 'hat', 'crash', 'viento', 'palmas', 'arena', 'congas', 'taiko')
SIN_COLA = ('lead', 'guit', 'guit2')
LADO = {'guit': -0.3, 'guit2': 0.3, 'esp': 0.4, 'arena': -0.35, 'hat': 0.25, 'cm': -0.2, 'palmas': 0.2, 'congas': 0.25, 'viento': -0.15}


def construye(track, v):
    spec = TRACKS[track]
    s16 = 60 * SR // spec['bpm'] // 4
    assert s16 * spec['bpm'] * 4 == 60 * SR and s16 % spec['frames'] == 0
    F.FRAME_S = s16 // spec['frames']; F.FPS = SR / F.FRAME_S
    sg = cancion(track, v); R = Rig(sg)
    (arregla_mapa if track.startswith('map') else arregla_nivel)(sg, R, v)
    n, at = sg.NB * 16 * s16, sg.INTRO * 16 * s16
    L = n + 3 * SR
    from scipy.signal import butter, sosfilt
    cut = lambda x: x[:L] - x[0]
    onda = lambda *ks: sum(cut(F.render_wave(R.Cn[k], ONDAS) * 0.0075) for k in ks)
    pulso = lambda k: cut(F.pulse_dac(F.render_pulse(R.Cn[k])))
    cero = F.tnd_dac(np.full(R.NS, 64 / 22638.0))
    ruido = lambda k: cut(F.tnd_dac(R.NZ[k].render() / 22638.0 * 12))
    X, adv = {}, {}
    for d in (R.G, R.D):
        for k, r in d.items(): X[k], adv[k] = PT.gm_a_tiempo(r, L, at / SR, n, k in SIN_COLA)
    X['lead'] = X['lead'] / GN.rms_on(X['lead']) + 0.6 * onda('lead') / GN.rms_on(onda('lead')) if v == 'A' else pulso('lead')
    suave = butter(1, 2200, btype='low', fs=SR, output='sos')                  # (la guitarra, sin filo: que no tape la voz)
    X.update(flauta=GN.delay(onda('flauta'), 3 * s16 / SR, 0.26, 3, 3000), dbl=pulso('dbl'), cm=onda('cm'), esp=GN.delay(onda('esp'), 2 * s16 / SR, 0.3, 2, 3000),
             pad=onda('pad1', 'pad2', 'pad3'), bass=cut(F.tnd_dac(F.render_tri(R.Cn['bass']) / 8227.0)),
             kick=cut(F.tnd_dac((R.dk + 64) / 22638.0) - cero), snare=cut(F.tnd_dac((R.sn + 64) / 22638.0) - cero) + ruido('snare'),
             hat=ruido('hat'), crash=ruido('crash'), viento=ruido('viento'))
    hp = butter(2, 30, btype='high', fs=SR, output='sos')
    X = {k: GN.fold(sosfilt(hp, x), n, at) for k, x in X.items() if np.abs(x).max() > 1e-9}
    for k in ('guit', 'guit2'):
        # (el filtro, DESPUÉS de coser y dando la vuelta: antes, su cola contaba dos veces la entrada del primer golpe y la costura hacía clic)
        if k in X:
            vuelta = sosfilt(suave, np.concatenate([X[k][n - SR:], X[k][at:]]))[SR:]
            X[k] = np.concatenate([sosfilt(suave, X[k][:at]), vuelta]) if at else vuelta
    g = GN.level(X, {k: LV[track][k] for k in X}, 'lead')
    env, bar = np.ones(n), 16 * s16                                            # el espejismo, más bajo
    for b in sg.starts:
        if sg.tag[b - 1] in NIVEL_PARTE and at: env[(b - 1) * bar:(b - 1 + sg.slen[b - 1]) * bar] = NIVEL_PARTE[sg.tag[b - 1]]
    env = np.convolve(np.pad(env, bar // 8, mode='edge'), np.ones(bar // 4) / (bar // 4), mode='same')[bar // 8:bar // 8 + n]
    X = {k: x * env for k, x in X.items()}
    x = sum(X[k] * g[k] for k in X)
    lado = sum(w * X[k] * g[k] for k, w in LADO.items() if k in X)
    y = F.master(np.stack([x + lado, x - lado], 1), lufs=spec['lufs'], ceiling=0.75)
    return sg, R, X, g, y, n, at, adv


# ══ LAS COMPROBACIONES (números: no oyen) ════════════════════════════════════════════════════════════════════════
def informe(track, v, sg, R, X, g, y, n, at, adv):
    from scipy.signal import butter, sosfilt
    print(f'── {track} "{TRACKS[track]["title"]}" variante {v} "{VAR[v]}": {sg.bpm} BPM, intro {at / SR:.3f} s + bucle {sg.NB - sg.INTRO} compases = '
          f'{(n - at) / SR:.3f} s ({n - at} muestras)')
    e = {k: np.mean((X[k][at:n] * g[k]) ** 2) for k in X}; tot = sum(e.values())
    grp = lambda ks: 100 * sum(e.get(k, 0) for k in ks) / tot
    print(f'  {F.loudness(y):.1f} LUFS, pico {np.abs(y).max():.2f}; energía: voz {grp(VOZ):.0f} %, batería {grp(BATERIA):.0f} %, bajo {grp(["bass"]):.0f} %')
    print('  ' + ' '.join(f'{k} {100 * x / tot:.1f}' for k, x in sorted(e.items(), key=lambda q: -q[1])))
    print('  capas GM adelantadas (ms): ' + ', '.join(f'{k} {1000 * a / SR:.0f}' for k, a in adv.items()))
    largas, sueltas, fuera, _ = J.check(sg)
    c = PT.cuentas(sg, sg.mel)
    print(f'  melodía: {len(sg.mel)} notas, {nm(min(m[2] for m in sg.mel))}-{nm(max(m[2] for m in sg.mel))} · acorde {c["acorde"]:.0f} % (79-90) · por grado '
          f'{c["grado"]:.0f} % (20-44) · repetidas {c["repetidas"]:.0f} % (1-23) · largas {c["largas"]:.0f} % (11-46) · a contratiempo {c["contratiempo"]:.0f} % (56-76)')
    print(f'  largas fuera del acorde {largas or "ninguna"} · sueltas {sueltas or "ninguna"} · fuera de la escala {fuera or "ninguna"}')
    for a, b0 in enumerate(sg.starts):
        m = [x for x in sg.mel if sg.sidx[x[0] - 1] == a]
        if m: print(f'    {sg.tag[b0 - 1]:5s} c{b0:<3d} ' + ' '.join(f'{k} {x:.0f}' for k, x in PT.cuentas(sg, m).items()))
    for k in [k for k in R.notes if k not in VOZ + ('dbl', 'taiko')]:
        # (se perdona el choque de dos notas que son las dos del acorde: es el acorde)
        cl = [c for c in J.clashes(sg, sg.mel, R.notes[k]) if not all(x in {nm(o * 12 + p) for o in range(1, 9) for p in sg.tones(c[0], c[1])} for x in c[2:])]
        print(f'  choques melodía / {k}: {cl[:8] or 0}')
    acomp = [k for k in R.notes if k not in VOZ + ('dbl', 'taiko', 'bass')]
    print('  acompañamiento fuera del acorde:', [(k, int(a // 16) + 1, a % 16, nm(m)) for k in acomp for a, b, m in R.notes[k]
          if m % 12 not in sg.tones(int(a // 16) + 1, a % 16)] or 'ninguno')
    bj = sorted(R.notes['bass'])
    cn = lambda c: J.NAMES[c[0]] + {MIN: 'm', MIN7: 'm7'}.get(c[1], '')
    for b in [s for s in sg.starts if s > sg.INTRO + 1] + [sg.NB + 1]:
        d = b if b <= sg.NB else sg.INTRO + 1
        ult = [m for m in sg.mel if m[0] <= b - 1][-1]; pri = [m for m in sg.mel if m[0] >= d][0]
        b1 = [x for x in bj if x[0] < (b - 1) * 16][-1][2]; b2 = [x for x in bj if x[0] >= (d - 1) * 16][0][2]
        print(f'    {"COSTURA" if b > sg.NB else "cambio "} c{b - 1}→c{d}: {cn(sg.chords[b - 2][1])} → {cn(sg.chords[d - 1][0])} · melodía {nm(ult[2])} → {nm(pri[2])} '
              f'({pri[2] - ult[2]:+d}) · bajo {nm(b1)} → {nm(b2)} ({b2 - b1:+d})')
    bp = lambda a, b: butter(2, (a, b), btype='band', fs=SR, output='sos')
    db = lambda x: 10 * np.log10(np.mean(x ** 2) + 1e-12)
    bar = 16 * 60 * SR // sg.bpm // 4
    tr = [(sg.tag[b - 1], (b - 1) * bar, (b - 1 + sg.slen[b - 1]) * bar) for b in sg.starts]
    ref = db(y[tr[1 if at else 0][1]:tr[1 if at else 0][2]])
    print('  sonoridad vs la 1ª A (dB): ' + ' · '.join(f'{t} {db(y[a:b]) - ref:+.1f}' for t, a, b in tr))
    for lo, hi in ((300, 4000), (1000, 5000)):
        f = bp(lo, hi)
        vz = sosfilt(f, sum(X[k] * g[k] for k in VOZ + ('dbl',) if k in X)); ac = sosfilt(f, sum(X[k] * g[k] for k in X if k not in VOZ + BATERIA + ('dbl',)))
        print(f'  la voz sobre el acompañamiento con notas, {lo}-{hi} Hz (dB): ' + ' · '.join(f'{t} {db(vz[a:b]) - db(ac[a:b]):+.1f}' for t, a, b in tr if a >= at))
    print(f'  acentos (espejismos): {len({int(q[0] // 16) for q in R.notes["esp"]})} compases')
    if at:
        ov, quien, media = J.attack_overlap(sg)
        print(f'  golpes de la frase A en común: máx. {100 * ov:.0f} % ({quien}), media {100 * media:.0f} %')
    print('  series de 7 intervalos en común con otras pistas:', {k: x for k, x in PT.parecidos(sg, track).items() if 'desierto' not in k} or 'ninguna')


LEEME = '''MUSICA DEL DESIERTO (zona 3 de la campana Flappy). NO se ha escuchado: solo numeros.

flappy_desierto "Tiembla el Horizonte" (los niveles) · map_flappy_desierto "Huellas en la Duna" (el mapa) ·
sandblaster_boss "Levantapolvo" (el jefe, el Sopladunas; tools/music/sopladunas.py)
A = guitarra limpia.   B = la misma composicion con la voz de consola (INSTALADA).   El jefe, una sola version.

  <pista>_<variante>.ogg          intro (si tiene) + el bucle dos veces
  <pista>_<variante>_costura.ogg  los ultimos 8 s del bucle y los primeros 8 s, dos veces (con 1 s de silencio en medio)

Partes del nivel (minuto de la previa): intro 0:00 / A 0:07.1 / A' 0:21.3 / B las ruinas (acaba con la llamada) 0:35.6 /
M el espejismo 0:49.8 / S la tormenta 1:04.0 / C estribillo 1:18.2 / A'' 1:32.4 / C' 1:46.7 / vuelta 2:00.9
Partes del mapa: A 0:00 / B 0:19.6 (la llamada en 0:31.8) / A' 0:39.2 / vuelta 0:58.8
Partes del jefe: intro 0:00 / A 0:12.8 / A2 0:25.6 / V la tormenta 0:38.4 / E las copias 0:51.2 / A3 1:04.0 /
D la cortina de arena 1:16.8 / C estribillo 1:29.6 / C2 1:42.4 / R 1:55.2 / vuelta 2:08.0

Si algo suena raro, basta con decir el minuto. Para instalar la otra variante:
  INSTALL=1 DESIERTO=A MAPA_DESIERTO=A ~/.venvs/fm-music/bin/python tools/music/desierto.py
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
                if at: PT.mide_ogg(sal + '_intro.ogg', sg.INTRO, sg.bpm)
                PT.mide_ogg(sal + ('_loop.ogg' if at else '.ogg'), sg.NB - sg.INTRO, sg.bpm)
                print(f'  instalada la variante {v}')
    if not os.environ.get('REPORT'):
        open(os.path.join(PRUEBAS, 'LEEME.txt'), 'w').write(LEEME)
        print(f'  previas en {PRUEBAS}')
