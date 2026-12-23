#!/usr/bin/env python3
# tools/music/desierto.py
# La música del DESIERTO, la zona 3 de la campaña Flappy. Dos pistas del mismo mundo y con el mismo motivo (el tema del
# jefe, el Sopladunas, está en sopladunas.py):
#
#   flappy_desierto      "Tiembla el Horizonte" — los NIVELES: La menor, 135 BPM, intro 4 + bucle de 64 compases (7,11 + 113,78 s)
#   map_flappy_desierto  "Huellas en la Duna"   — el MAPA: La menor, 98 BPM, A · B · A' = 24 compases = 58,8 s, un archivo
#
# v2 (2026-12-23). El usuario, tras oír la v1, en resumen: están bien, pero la melodía y su progresión/desarrollo es algo rara, algo no muy
#   disfrutable… que intente algo más estándar manteniendo el estilo de la zona. En la v1 mandaban las ideas (el paso 3+2+3, la nota
#   tenida sobre un acorde que cambia) y la cabeza del tema no volvía nunca. Ahora manda la CANCIÓN y las ideas son color.
#
# EL GANCHO (2 compases, en La menor): Mi - LA — Sol Mi Re Do | Mi Re Do - LA. Salta una 4ª, se queda arriba y cae rodando por la duna.
#   Vuelve tres veces en cada frase de 8 (la 2ª, un tono más abajo, sobre Sol): La m · Sol7 · La m - Re m · … Mi7 (pregunta) o La m (cierre).
# LO DEL SITIO, en el acompañamiento: el MAQSUM (dum en 0 y 8, tak en 2 · 6 · 12: bombo, congas, bajo y guitarra), la arena (cabasa), el
#   viento, y EL ESPEJISMO: donde la melodía descansa, sus dos últimas notas vuelven una octava arriba, temblando.
#
# Forma del nivel (64 compases):
#   intro  viento, palmas y la guitarra · A el gancho (acaba en pregunta, en Mi7) · A' (cierra; entra el colchón)
#   C      EL ESTRIBILLO: Fa · Sol · Do; sube un escalón por compás y se queda en cada uno
#   B      LAS RUINAS: casi sin batería, la flauta, notas largas en Do mayor; la cierra LA LLAMADA (Sol-Do-Mi-Sol), una vez
#   A''    con contracanto · S LA TORMENTA: rachas de corcheas que suben (el GIRO OSCURO, Si♭) y se para el aire
#   C' C'' el estribillo dos veces, la 2ª con la octava; su último compás (Mi7) baja al Mi con el que empieza el bucle
# El mapa es la misma canción en calma: el gancho en negras y corcheas, y en medio las ruinas del nivel.
# La voz es el pulso del 2A03 (la variante "chip", la que eligió el usuario; la de guitarra ya no se hace: está en git, 0.6.38).
# NO se ha escuchado: solo números.
#
#   ~/.venvs/fm-music/bin/python tools/music/desierto.py [flappy_desierto map_flappy_desierto]
#                          previas en FlappyMonster_pruebas/desierto_musica/ (+ LEEME.txt)
#   REPORT=1 …             solo números
#   INSTALL=1 …            además escribe assets/music/ y tools/music/mid/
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
MAJ, MIN, MIN7, DOM = (0, 4, 7), (0, 3, 7), (0, 3, 7, 10), (0, 4, 7, 10)
LA_M = {9, 11, 0, 2, 4, 5, 7}                 # La menor natural (Sol# y Si♭ solo entran con su acorde)
PRUEBAS = os.path.join(os.environ.get('FM_PRUEBAS', os.path.expanduser('~/FlappyMonster_pruebas')), 'desierto_musica')
F.PATHS.update({'flappy_desierto': 'flappy/flappy_desierto', 'map_flappy_desierto': 'map/map_flappy_desierto'})


def CH(txt):
    """'Am7 F|D' → acordes por compás (tríadas, m7 y 7: el Sol sobre La menor es del acorde)"""
    def uno(t):
        r = t[:2] if t[1:2] in ('#', 'b') and t[1:2] else t[:1]
        pc = (W._PC[r[0]] + (1 if r[1:] == '#' else -1 if r[1:] == 'b' else 0)) % 12
        return pc, {'': MAJ, 'm': MIN, 'm7': MIN7, '7': DOM}[t[len(r):]]
    return [tuple(uno(x) for x in t.split('|')) if '|' in t else uno(t) for t in txt.split()]


# ══ LA COMPOSICIÓN: "semicorchea:nota/duración" ══════════════════════════════════════════════════════════════════
A = ["0:E5/3 3:A5/5 8:G5/2 10:E5/2 12:D5/2 14:C5/2",
     "0:E5/2 2:D5/2 4:C5/4 8:A4/5",
     "0:D5/3 3:G5/5 8:F5/2 10:D5/2 12:C5/2 14:B4/2",
     "0:D5/2 2:C5/2 4:B4/4 8:G4/5",
     "0:E5/3 3:A5/5 8:G5/2 10:E5/2 12:D5/2 14:C5/2",
     "0:D5/2 2:E5/2 4:F5/4 8:A5/5",
     "0:A5/3 3:C6/5 8:B5/2 10:A5/2 12:G5/2 14:F5/2",
     "0:E5/2 2:F5/2 4:E5/4 8:B4/5"]
A_CH = "Am7 Am7 G7 G7 Am7 Dm7 F E7"
A1 = A[:6] + ["0:D5/3 3:G5/5 8:F5/2 10:D5/2 12:C5/2 14:B4/2",
              "0:C5/2 2:B4/2 4:A4/9"]
A1_CH = "Am7 Am7 G7 G7 Am7 Dm7 G7 Am7"
C = ["0:A5/3 3:C6/9 12:B5/2 14:A5/2",
     "0:B5/3 3:D6/9 12:C6/2 14:B5/2",
     "0:C6/3 3:E6/9 12:D6/2 14:C6/2",
     "0:C6/2 2:B5/2 4:A5/9",
     "0:A5/3 3:C6/9 12:B5/2 14:A5/2",
     "0:B5/3 3:D6/9 12:C6/2 14:B5/2",
     "0:C6/4 4:A5/4 8:B5/4 12:G5/4",
     "0:A5/11"]
C_CH = "F G C Am7 F G F|G Am7"
C1 = C[:7] + ["0:G#5/4 4:B5/4 8:E5/6"]                                  # (la vuelta: Mi7, y baja al Mi)
C1_CH = "F G C Am7 F G F|G E7"
B = ["0:A5/6 6:G5/2 8:F5/4 12:C5/4",
     "0:E5/4 4:G5/9",
     "0:A5/6 6:G5/2 8:A5/4 12:C6/4",
     "0:B5/4 4:G5/9",
     "0:A5/6 6:G5/2 8:F5/4 12:C5/4",
     "0:E5/4 4:G5/4 8:C6/6",
     "0:A5/4 4:F5/4 8:D5/4 12:B4/4",
     "0:G4/4 4:C5/4 8:E5/4 12:G5/4"]                                        # LA LLAMADA
B_CH = "F C F G F C Dm|G C"
S = ["0:A4/2 2:C5/2 4:E5/2 6:C5/2 8:A5/6",
     "0:G5/2 2:A5/2 4:G5/2 6:E5/2 8:C5/6",
     "0:A4/2 2:C5/2 4:F5/2 6:C5/2 8:A5/6",
     "0:G5/2 2:A5/2 4:G5/2 6:F5/2 8:C5/6",
     "0:D5/2 2:F5/2 4:A5/2 6:F5/2 8:D6/6",
     "0:C6/2 2:D6/2 4:C6/2 6:A5/2 8:F5/6",
     "0:D5/2 2:F5/2 4:Bb5/2 6:F5/2 8:D6/6",
     "0:E6/4 4:D6/4 8:B5/4"]
S_CH = "Am7 Am7 F F Dm7 Dm7 Bb E7"                                         # (Si♭: el giro oscuro; en el Mi7 se para el aire)

# El mapa: la misma canción, en calma
MA = ["0:E5/4 4:A5/6 10:G5/2 12:E5/4",
      "0:E5/2 2:D5/2 4:C5/4 8:A4/5",
      "0:D5/4 4:G5/6 10:F5/2 12:D5/4",
      "0:D5/2 2:C5/2 4:B4/4 8:G4/5",
      "0:C5/4 4:F5/6 10:G5/2 12:A5/4",
      "0:G5/2 2:F5/2 4:E5/4 8:C5/5",
      "0:D5/4 4:F5/6 10:E5/2 12:D5/4",
      "0:D5/2 2:C5/2 4:B4/9"]
MA_CH = "Am7 Am7 G7 G7 F C Dm7 E7"
MA1 = MA[:6] + ["0:D5/4 4:F5/4 8:E5/4 12:B4/4", "0:C5/2 2:B4/2 4:A4/8"]
MA1_CH = "Am7 Am7 G7 G7 F C Dm7|E7 Am7"
MB = B[:4] + ["0:G4/4 4:C5/4 8:E5/4 12:G5/4", "0:A5/6 6:G5/2 8:E5/6",                 # LA LLAMADA
              "0:F5/6 6:D5/2 8:Bb4/6", "0:B4/4 4:E5/9"]                                # el giro oscuro, y la vuelta
MB_CH = "F C F G C Am7 Bb E7"

VAR = {'B': 'chip'}
# frames = frames del driver por semicorchea (justos: 135 BPM = 4900 muestras = 7 × 700; 98 BPM = 6750 = 9 × 750)
TRACKS = {
    'flappy_desierto': dict(bpm=135, frames=7, intro=4, title='Tiembla el Horizonte', lufs=-11.0, secs=lambda v: [
        ('intro', "Am7 Am7 G7 E7", [''] * 4, 16, ''), ('A', A_CH, A, 16, ''), ('A', A1_CH, A1, 16, 'pad'), ('C', C_CH, C, 16, 'pad'),
        ('B', B_CH, B, 16, 'pad'), ('A', A1_CH, A1, 16, 'pad cm'), ('S', S_CH, S, 16, ''), ('C', C_CH, C, 16, 'pad'),
        ('C', C1_CH, C1, 16, 'pad dbl')]),
    'map_flappy_desierto': dict(bpm=98, frames=9, intro=0, title='Huellas en la Duna', lufs=-11.5, secs=lambda v: [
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
ONDAS = [wavetable([1.0, 0.1, 0.45, 0.06, 0.2, 0.03, 0.1]),       # 0 contracanto
         wavetable([1.0, 0.3, 0.1]),                               # 1 colchón
         wavetable([1.0, 0.0, 0.35, 0.0, 0.12]),                   # 2 espejismo (hueca)
         wavetable([1.0, 0.5, 0.18, 0.06])]                        # 3 flauta (las ruinas)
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

    def roza(self, b, st, n, d): return self.rub(b, st, n, d, VOZ)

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
        if tag == 'B': R.chip('flauta', b, st, n, d, I_FLAUTA, q=q_n163, gate=0.96, release=4)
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


DUM, TAK = (0, 8), (2, 6, 12)                                                 # el maqsum: dum-tak · tak-dum · tak
PASO = (0, 2, 6, 8, 12, 14)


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
        # ── EL BAJO: el dum del maqsum (0 · 6 · 8 · 12); en la tormenta, corcheas ──
        if calma:
            for st in (0, 4, 8): bj(st, grave(r) + (12 if st == 4 else 0), 3)
        elif tag == 'B' or (tag == 'intro' and k <= 2):
            bj(0, grave(r), 8, 0.97); bj(8, grave(r2) if r2 != r else grave(r + 7), 8, 0.97)
        elif tag == 'S':
            for st in range(0, 14, 2): bj(st, grave(r) + (12 if st in (4, 12) else 0), 2, 0.8)
            bj(14, acerca(sg, R, b, 14, 2), 2)
        else:
            bj(0, grave(r), 4)
            if tag == 'C': bj(4, grave(r) + 12, 2)
            bj(6, grave(r + 7), 2); bj(8, grave(r2), 4); bj(12, grave(r2) + 12 if tag == 'C' else grave(r2 + 7), 2)
            bj(14, acerca(sg, R, b, 14, 2), 2)
        # ── LA GUITARRA ──
        if tag == 'intro': punteo(sg, R, b, PASO if k > 1 else (0, 6, 8, 12), 92)
        elif tag == 'A': punteo(sg, R, b, PASO, 84)
        elif tag == 'B': punteo(sg, R, b, (0, 4, 8, 12) if k <= 4 else tuple(range(0, 16, 2)), 66, P_LIMPIA, 'guit2')
        elif tag == 'S' and not calma: punteo(sg, R, b, tuple(range(0, 16, 2)), 90)
        elif tag == 'C':
            for st in (2, 6, 10, 14):                                          # acordes a contratiempo
                for n in voces(sg.chord(b, st), 60)[:3]:
                    if not R.roza(b, st, n, 2): R.gm('guit', P_APAGADA, b, st, n, 2, 88, gate=0.8)
        if 'pad' in var: colchon(sg, R, b)
        if 'cm' in var: prev = contracanto(sg, R, b, prev)
        if not calma: espejismo(sg, R, b)
        # ── EL VIENTO ──
        if tag == 'intro' and k in (1, 3): R.viento(b, 0, 28, 6)
        if tag == 'B' and k % 2 == 0: R.viento(b, 0, 16, 4, 6)
        if tag == 'S' and k % 2 == 1 and k < 8: R.viento(b, 0, 14, 8, 4)
        if ult and tag in 'ABC': R.viento(b, 4, 12, 6)
        if calma: R.viento(b, 11, 5, 3, 6)
        # ── LA BATERÍA: el maqsum en bombo y congas, caja en 2 y 4, palmas, y la cabasa es la arena ──
        lleno = tag == 'C'
        for st in range(16):
            if tag == 'intro':
                if k >= 2 and st in (0, 6, 8): R.kick(b, st, 0.85 if st != 6 else 0.6)
                if st in (4, 12): R.dr('palmas', b, st, PALMA, 84)
                if st in TAK and k >= 2: R.dr('congas', b, st, CONGA_O if st == 6 else CONGA_L, 76)
                R.dr('arena', b, st, CABASA, 70 if st in PASO else 40)
                if ult and st >= 12: R.snare(b, st, 0.4 + 0.12 * (st - 12))
                continue
            if tag == 'B':                                                     # (las ruinas: solo el dum, y luego las congas)
                if st in DUM[:1 if k <= 4 else 2]: R.kick(b, st, 0.65)
                if k > 4 and st in TAK: R.dr('congas', b, st, CONGA_L, 62)
                if st % 2 == 0: R.dr('arena', b, st, CABASA, 58 if st in PASO else 38)
                if ult and st >= 8: R.snare(b, st, 0.2 + 0.09 * (st - 8))
                continue
            if calma:
                if st in (0, 4, 8): R.kick(b, st, 1.0); R.snare(b, st, 0.7 + 0.1 * (st // 4)); R.gm('taiko', P_TAIKO, b, st, 40, 3, 104)
                if st == 8: R.NZ['crash'].hit(t(st), 3, CRASH)
                continue
            if tag == 'S':
                if st in (0, 6, 8): R.kick(b, st, 1.0 if st % 8 == 0 else 0.8)
                if st in (4, 12): R.snare(b, st, 1.0)
                if st in (7, 15): R.snare(b, st, 0.32)
                if st in (0, 8): R.gm('taiko', P_TAIKO, b, st, 40 + (r - 40) % 12, 3, 104 if st == 0 else 84)
                R.NZ['hat'].hit(t(st), 1, HAT if st % 4 == 2 else HAT_F)
                R.dr('arena', b, st, MARACAS, 74 if st % 4 == 2 else 50)
                if st == 0 and k in (1, 5, 7): R.NZ['crash'].hit(t(0), 3, CRASH)
                continue
            if st in (0, 6, 8): R.kick(b, st, (1.0, 0.65, 0.95)[(0, 6, 8).index(st)])
            if lleno and st == 14: R.kick(b, st, 0.65)
            if st in (4, 12): R.snare(b, st, 0.95 if lleno else 0.8); R.dr('palmas', b, st, PALMA, 78)
            if st == 15 and not ult: R.snare(b, st, 0.28)
            if st in TAK: R.dr('congas', b, st, CONGA_O if st == 6 else CONGA_L, 76)
            R.dr('arena', b, st, CABASA, 72 if st in PASO else 44)
            R.NZ['hat'].hit(t(st), 1 if lleno else 2, HAT if st % 4 == 2 else HAT_F if st % 2 == 0 or lleno else [1])
            if st == 0 and (k == 1 or (k == 5 and 'dbl' in var)): R.NZ['crash'].hit(t(0), 3, CRASH)
            if ult and st >= 12: R.snare(b, st, 0.4 + 0.12 * (st - 12))


def arregla_mapa(sg, R, v):
    for b in range(1, sg.NB + 1): canta(sg, R, v, b, sg.tag[b - 1], sg.var[b - 1])
    for b in range(1, sg.NB + 1):
        tag, var, k, seg = sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1], sg.sidx[b - 1]
        r, r2 = sg.chord(b, 0)[0], sg.chord(b, 8)[0]
        PT.bajo(R, b, 0, grave(r), 6, 0.97); PT.bajo(R, b, 6, grave(r + 7), 2)
        PT.bajo(R, b, 8, grave(r2) if r2 != r else grave(r), 8, 0.97)
        punteo(sg, R, b, ((0, 6, 8, 12), (0, 4, 8, 12), PASO)[seg], 78 if tag == 'A' else 62, P_LIMPIA, 'guit')
        if 'pad' in var: colchon(sg, R, b)
        espejismo(sg, R, b)
        if k in (4, 8): R.viento(b, 2, 14, 5, 6)
        R.kick(b, 0, 0.6)
        if k % 2 == 0: R.kick(b, 8, 0.45)
        if tag == 'A':
            R.dr('palmas', b, 12, PALMA, 56)
            if seg == 2: R.dr('congas', b, 6, CONGA_O, 62); R.dr('congas', b, 14, CONGA_L, 56)
        for st in PASO: R.dr('arena', b, st, CABASA, 58 if st % 8 == 0 else 46)


# ══ LA MEZCLA ════════════════════════════════════════════════════════════════════════════════════════════════════
LV = {
    'flappy_desierto': {'lead': 0, 'flauta': 0, 'dbl': -8, 'cm': -5, 'bass': 1, 'guit': -5, 'guit2': -5, 'pad': -5, 'esp': -5, 'kick': 3.5, 'snare': 5,
                        'hat': -9, 'crash': -7, 'viento': -9, 'palmas': -5, 'arena': -10, 'congas': -6, 'taiko': -3},
    'map_flappy_desierto': {'lead': 0, 'flauta': 0, 'bass': -1, 'guit': -7, 'pad': -5, 'esp': -7, 'kick': 1, 'viento': -14, 'palmas': -13, 'arena': -15, 'congas': -10},
}
NIVEL_PARTE = {'B': 0.8}
VOZ = ('lead', 'flauta')
BATERIA = ('kick', 'snare', 'hat', 'crash', 'viento', 'palmas', 'arena', 'congas', 'taiko')
SIN_COLA = ('guit', 'guit2')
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
    suave = butter(1, 2200, btype='low', fs=SR, output='sos')                  # (la guitarra, sin filo: que no tape la voz)
    X.update(lead=pulso('lead'), flauta=GN.delay(onda('flauta'), 3 * s16 / SR, 0.26, 3, 3000), dbl=pulso('dbl'), cm=onda('cm'), esp=GN.delay(onda('esp'), 2 * s16 / SR, 0.3, 2, 3000),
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
    cn = lambda c: J.NAMES[c[0]] + {MIN: 'm', MIN7: 'm7', DOM: '7'}.get(c[1], '')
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


LEEME = '''MUSICA DEL DESIERTO (zona 3 de la campana Flappy), v2. NO se ha escuchado: solo numeros y leyendo la partitura.

flappy_desierto "Tiembla el Horizonte" (los niveles) · map_flappy_desierto "Huellas en la Duna" (el mapa) ·
sandblaster_boss "Levantapolvo" (el jefe, el Sopladunas; tools/music/sopladunas.py)
Las tres, con la voz de consola (la que elegiste).

  <pista>_v2.ogg          intro (si tiene) + el bucle dos veces
  <pista>_v2_costura.ogg  los ultimos 8 s del bucle y los primeros 8 s, dos veces (con 1 s de silencio en medio)
  v1/                     lo que habia antes: los archivos del juego y, en v1/previas/, sus previas (para comparar)

QUE HA CAMBIADO (lo que pediste: una melodia mas estandar y disfrutable, sin perder la zona)
- Nivel: un gancho de dos compases que se puede tararear (Mi-LA, Sol-Mi-Re-Do, Mi-Re-Do-LA) y que vuelve tres veces en cada
  frase; antes la cabeza del tema no se repetia nunca. Frases de pregunta y respuesta, notas en los tiempos fuertes. El
  estribillo es nuevo, sube por escalones y llega a los 0:35 (antes, a 1:18). El espejismo (el eco que tiembla), el viento y
  la arena siguen, pero acompanando. Fuera la seccion en la que los acordes cambiaban debajo de una nota quieta.
- Mapa: es la misma cancion del nivel, en calma; en medio, las ruinas con flauta.
- Jefe: gancho "puf, puf, PUUUH" (Mi Mi SI, y cae). El compas que se aceleraba ya no manda en la melodia: se queda en el
  ventilador del principio. Las copias: el jefe toca la frase y su copia que tiembla la repite.

PARTES (minuto de la previa)
Nivel: intro 0:00 / A 0:07.1 / A' 0:21.3 / C estribillo 0:35.6 / B las ruinas 0:49.8 (la llamada en 1:02.2) / A'' 1:04.0 /
S la tormenta 1:18.2 / C' 1:32.4 / C'' 1:46.7 / vuelta 2:00.9
Mapa: A 0:00 / B las ruinas 0:19.6 (la llamada en 0:29.4) / A' 0:39.2 / vuelta 0:58.8
Jefe: intro 0:00 (la llamada en 0:03.2) / A 0:12.8 / A2 0:25.6 / V la tormenta 0:38.4 / E las copias 0:51.2 / A3 1:04.0 /
D la cortina de arena 1:16.8 / C estribillo 1:29.6 / C2 1:42.4 / R 1:55.2 / vuelta 2:08.0

Si algo suena raro, basta con decir el minuto.
'''

if __name__ == '__main__':
    for track in [a for a in sys.argv[1:] if a in TRACKS] or TRACKS:
        res = construye(track, 'B')
        informe(track, 'B', *res)
        if os.environ.get('REPORT'): continue
        sg, R, y, at = res[0], res[1], res[4], res[6]
        os.makedirs(PRUEBAS, exist_ok=True)
        base = os.path.join(PRUEBAS, f'{track}_v2')
        J.enc(np.concatenate([y, y[at:]]), base + '.ogg')
        J.enc(np.concatenate([y[-8 * SR:], y[at:at + 8 * SR], np.zeros((SR, 2))] * 2), base + '_costura.ogg')
        if os.environ.get('INSTALL'):
            GN.export(track, y, at)
            J.write_mid(F.out(track, 'mid'), sg, R)
            sal = F.out(track, 'ogg')[:-4]
            if at: PT.mide_ogg(sal + '_intro.ogg', sg.INTRO, sg.bpm)
            PT.mide_ogg(sal + ('_loop.ogg' if at else '.ogg'), sg.NB - sg.INTRO, sg.bpm)
            print('  instalada')
    if not os.environ.get('REPORT'):
        open(os.path.join(PRUEBAS, 'LEEME.txt'), 'w').write(LEEME)
        print(f'  previas en {PRUEBAS}')
