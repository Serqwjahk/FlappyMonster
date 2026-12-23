#!/usr/bin/env python3
# tools/music/oceano.py
# La música del OCÉANO, la zona 6 y última de la campaña Flappy. Dos pistas del mismo mundo y con el mismo gancho (el jefe
# final no lleva tema nuevo: es `tuffi`, reservado por el usuario; aquí no se toca, solo se anuncia):
#
#   flappy_oceano      "Tierra a la Vista"  — los NIVELES: La mayor, 12/8, 144 BPM, intro 4 + bucle de 64 compases (6,67 + 106,67 s)
#   map_flappy_oceano  "Mar en Calma"       — el MAPA: La mayor, 12/8, 80 BPM, A · B · A' = 24 compases = 72 s, un archivo
#
# Misma receta que las zonas aprobadas (Desierto y Taiga v2, Tundra): manda la CANCIÓN, y lo del sitio es color. Lo que la separa de
#   ellas: es la única en MAYOR desde el Valle y la única en 12/8 (el vaivén del mar; un compás = una ola que va y vuelve).
#
# EL GANCHO (2 compases, el mismo ritmo largo-corto-largo-LARGO en los dos): Mi Fa# La DO#—— | Si La Sol# MI——. La ola sube y la ola baja.
#   Vuelve en los compases 1, 3, 5 y 7 de cada frase, y cada ola llega más alto (Do#, Re, Mi):
#   La · Mi · Re · La · Fa#m7 · Sim7 · Re-Mi7 · Mi7 (pregunta) o Sim7-Mi7 · La (cierre).
# LO DEL SITIO, en el acompañamiento: el arpa sube y baja por el acorde (la ola), el acordeón de marinero, el pandero, el oleaje (ruido que
#   crece y rompe), la campana del barco, y el acento, LA GAVIOTA: donde la melodía descansa, dos graznidos (8ª y 5ª, que caen a su nota).
# TUFFI ASOMA: sus acordes (Re maj7 · Do#7 · Fa#m7 · Mi7) son los de esta tonalidad, y su célula (1ª-3ª-7ª: Re-Fa#-Do#; en 12/8, tres notas
#   iguales) contesta, floja, debajo de las notas largas del estribillo y de la flota.
#
# Forma del nivel (64 compases):
#   intro  la campana, el oleaje y el arpa · A el gancho (acaba en pregunta) · A' (cierra, y tres notas suben al estribillo)
#   C      EL ESTRIBILLO: empieza en la cresta (Fa#6) y rueda; Re · Mi · Do#m · Fa#m · Re · Mi · Re-Mi · La
#   V      LA SALOMA: uno llama abajo (la sierra) y todos contestan arriba, con los pisotones
#   B      EL ARCHIPIÉLAGO en el horizonte: casi sin batería, la flauta (el centro del mapa); LA LLAMADA (Mi-La-Do#-Mi), una vez
#   A''    el gancho con contracanto · S LA FLOTA: Fa# menor; el GIRO OSCURO (Sol), y Do#7: el Mi# sube medio tono a…
#   C'     … el Fa# del estribillo, con todo; su último compás baja por Mi7 hasta el Mi del bucle
# La voz es el pulso del 2A03 (la variante "chip", la que el usuario ha elegido en todas las zonas).
# NO se ha escuchado: solo números y la partitura.
#
#   ~/.venvs/fm-music/bin/python tools/music/oceano.py [flappy_oceano map_flappy_oceano]
#                          previas en FlappyMonster_pruebas/oceano_musica/ (+ LEEME.txt)
#   REPORT=1 …             solo números
#   INSTALL=1 …            además escribe assets/music/ y tools/music/mid/
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import famicom as F
from famicom import SR, wavetable, q_n163, q_saw
import gloomy_nes as GN
import jungla_nes as J
import pantano as PT
import desierto as DS
import worlds_nes as W

nm, grave = J.nm, PT.grave
CAL = {'': (0, 4, 7), 'm': (0, 3, 7), 'm7': (0, 3, 7, 10), '7': (0, 4, 7, 10), 'maj7': (0, 4, 7, 11)}
NOMBRE = {q: k for k, q in CAL.items()}
ESCALA = {9, 11, 1, 2, 4, 6, 8}               # La mayor (el Sol y el Mi# solo entran con su acorde)
PASOS, MEDIO = 12, 6                          # 12/8: corcheas; 3 por pulso
PRUEBAS = os.path.join(os.environ.get('FM_PRUEBAS', os.path.expanduser('~/FlappyMonster_pruebas')), 'oceano_musica')
F.PATHS.update({'flappy_oceano': 'flappy/flappy_oceano', 'map_flappy_oceano': 'map/map_flappy_oceano'})


def CH(txt):
    """'F#m7 D|E7' → acordes por compás, uno o dos (el segundo entra a medio compás)"""
    def uno(t):
        r = t[:2] if t[1:2] == '#' else t[:1]
        return (W._PC[r[0]] + len(r) - 1) % 12, CAL[t[len(r):]]
    return [tuple(uno(x) for x in t.split('|')) if '|' in t else uno(t) for t in txt.split()]


# ══ LA COMPOSICIÓN: "corchea:nota/duración" (12 por compás) ══════════════════════════════════════════════════════
A = ["0:E5/2 2:F#5/1 3:A5/3 6:C#6/6",                                          # la ola sube…
     "0:B5/2 2:A5/1 3:G#5/3 6:E5/5",                                          # … y baja
     "0:F#5/2 2:G#5/1 3:A5/3 6:D6/6",                                         # la segunda, un escalón más
     "0:C#6/2 2:B5/1 3:A5/3 6:E5/5",
     "0:A5/2 2:B5/1 3:C#6/3 6:E6/6",                                          # la tercera, la grande
     "0:D6/2 2:C#6/1 3:B5/2 5:A5/1 6:F#5/5",
     "0:F#5/2 2:G#5/1 3:A5/3 6:B5/3 9:D6/3",
     "0:B5/2 2:A5/1 3:G#5/3 6:B5/5"]
A_CH = "A E D A F#m7 Bm7 D|E7 E7"
CIERRE = "0:D6/2 2:C#6/1 3:B5/3 6:G#5/3 9:B5/3"
A1 = A[:6] + [CIERRE, "0:A5/8 9:C#6/2 11:E6/1"]                                # (y sube al Fa# del estribillo)
A2 = A[:6] + [CIERRE, "0:A5/8"]
A1_CH = "A E D A F#m7 Bm7 Bm7|E7 A"
C = ["0:F#6/5 5:E6/1 6:D6/3 9:A5/3",
     "0:E6/5 5:D6/1 6:B5/6",
     "0:E6/5 5:D6/1 6:C#6/3 9:G#5/3",
     "0:A5/2 2:B5/1 3:C#6/8",
     "0:F#6/5 5:E6/1 6:D6/3 9:A5/3",
     "0:E6/5 5:F#6/1 6:E6/3 9:B5/3",
     "0:D6/2 2:E6/1 3:F#6/3 6:E6/3 9:D6/3",
     "0:C#6/9"]
C_CH = "Dmaj7 E7 C#m7 F#m7 Dmaj7 E7 D|E7 A"
C1 = C[:7] + ["0:C#6/6 6:B5/2 8:A5/1 9:G#5/3"]                                # (la vuelta, por Mi7)
C1_CH = "Dmaj7 E7 C#m7 F#m7 Dmaj7 E7 D|E7 A|E7"
LLAMA = "0:A4/3 3:A4/2 5:B4/1 6:C#5/3 9:E5/2"
V = [LLAMA, "0:A5/3 3:A5/2 5:G#5/1 6:F#5/5",
     LLAMA, "0:G#5/3 3:G#5/2 5:F#5/1 6:E5/5",
     LLAMA, "0:C#6/3 3:C#6/2 5:B5/1 6:A5/5",
     CIERRE, "0:A5/8"]
V_CH = "A D A E A F#m7 Bm7|E7 A"
B = ["0:F#5/6 6:A5/6",
     "0:C#6/8 8:B5/1 9:A5/3",
     "0:F#5/6 6:B5/6",
     "0:A5/8 8:G#5/1 9:F#5/3",
     "0:F#5/6 6:A5/3 9:D6/3",
     "0:E5/3 3:A5/3 6:C#6/3 9:E6/3",                                          # LA LLAMADA
     "0:D6/5 5:C#6/1 6:B5/6",
     "0:G#5/6 6:B5/5"]
B_CH = "D A Bm7 F#m7 D A Bm7 E7"
S = ["0:F#5/2 2:G#5/1 3:A5/3 6:F#5/3 9:C#5/3",
     "0:F#5/2 2:G#5/1 3:A5/2 5:B5/1 6:C#6/5",
     "0:D6/2 2:C#6/1 3:D6/3 6:A5/3 9:F#5/3",
     "0:G#5/2 2:A5/1 3:B5/2 5:A5/1 6:G#5/5",
     "0:F#5/2 2:G#5/1 3:A5/3 6:F#5/3 9:C#5/3",
     "0:F#5/2 2:G#5/1 3:A5/3 6:D6/6",
     "0:D6/2 2:E6/1 3:D6/3 6:B5/3 9:G5/3",                                    # SOL: el giro oscuro
     "0:G#5/3 3:C#6/3 6:F6/5"]                                                # (Mi#: a medio tono del Fa# del estribillo)
S_CH = "F#m7 F#m7 Dmaj7 E7 F#m7 Dmaj7 G C#7"

# El mapa: la misma canción, en calma
MA = A[:5] + ["0:D6/2 2:C#6/1 3:B5/3 6:F#5/5"] + A[6:]
MA1 = MA[:6] + [CIERRE, "0:A5/9"]
MB = B[:6] + ["0:D6/5 5:C#6/1 6:B5/6", "0:G#5/6 6:B5/5"]                       # (el Sol, debajo de la misma melodía)
MB_CH = "D A Bm7 F#m7 D A G E7"

VAR = {'B': 'chip'}
# frames = frames del driver por corchea (justos: 144 BPM = 6125 muestras = 7 × 875; 80 BPM = 11025 = 15 × 735)
TRACKS = {
    'flappy_oceano': dict(bpm=144, frames=7, intro=4, title='Tierra a la Vista', lufs=-11.0, secs=lambda v: [
        ('intro', "A A D E7", [''] * 4, 12, ''), ('A', A_CH, A, 12, ''), ('A', A1_CH, A1, 12, 'pad'),
        ('C', C_CH, C, 12, 'pad'), ('V', V_CH, V, 12, ''), ('B', B_CH, B, 12, 'pad'),
        ('A', A1_CH, A2, 12, 'pad cm'), ('S', S_CH, S, 12, 'pad'), ('C', C1_CH, C1, 12, 'pad dbl')]),
    'map_flappy_oceano': dict(bpm=80, frames=15, intro=0, title='Mar en Calma', lufs=-11.5, secs=lambda v: [
        ('A', A_CH, MA, 12, ''), ('B', MB_CH, MB, 12, 'pad'), ('A', A1_CH, MA1, 12, 'pad')]),
}
for k, t in TRACKS.items(): J.TRACKS[k] = dict(t, scale=ESCALA, tonic=(9, CAL['']))


def cancion(track, v):
    antes, J.CH = J.CH, CH                                                    # (J.Song lee los acordes con J.CH)
    try: sg = J.Song(track, v)
    finally: J.CH = antes
    sg.INTRO = TRACKS[track]['intro']
    return sg


# ══ INSTRUMENTOS ═════════════════════════════════════════════════════════════════════════════════════════════════
P_ARPA, P_ACORDEON, P_CAMPANA, P_TREM, P_TAIKO = 46, 21, 14, 44, 116
RIM, PANDERO, SHAKER = 37, 54, 82
ONDAS = [wavetable([1.0, 0.1, 0.45, 0.06, 0.2, 0.03, 0.1]),       # 0 contracanto
         wavetable([1.0, 0.3, 0.1]),                               # 1 colchón
         wavetable([1.0, 0.7, 0.2, 0.3, 0.05]),                    # 2 gaviota (nasal)
         wavetable([1.0, 0.5, 0.18, 0.06])]                        # 3 flauta (el archipiélago)
I_VOZ, I_OCT, I_CM, I_FLAUTA, I_PAD = DS.I_VOZ, DS.I_OCT, DS.I_CM, DS.I_FLAUTA, DS.I_PAD
I_GAV = {'vol': [6, 11, 13, 11, 8, 5, 3, 2], 'sus': 1, 'duty': 2, 'drop': [1.6, 1.2, 0.7, 0.3]}         # cae a su nota: «kiaa»
I_CEL = {'vol': [9, 8, 6, 5, 4, 3], 'sus': 2, 'duty': 0.25}                                          # la célula de tuffi, seca
I_SIERRA = {'vol': [12, 13, 13, 12, 12], 'sus': 11, 'vib': (18, 0.15, 5.2)}
HAT, HAT_F, CRASH = PT.HAT, PT.HAT_F, PT.CRASH
VOZ = ('lead', 'flauta', 'sierra')                                             # (la melodía, la cante quien la cante)
OLA = (0, 1, 2, 3, 4, 5, 6, 5, 4, 3, 2, 1)                                   # (el arpa: sube y baja una vez por compás)
JIGA = (0, 2, 3, 5, 6, 8, 9, 11)                                              # largo-corto en cada pulso


def voces(c, lo, cuantas=3, raiz=True):
    """las notas del acorde de lo hacia arriba; con la 7ª mayor, sin la raíz (no se tocan a medio tono: la raíz la da el bajo)"""
    r, q = c
    q = [i for i in q if i or 11 not in q]
    return [p for p in range(lo, lo + 40) if (p - r) % 12 in q][:cuantas]


class Rig(DS.Rig):
    def __init__(self, sg):
        super().__init__(sg)
        NF = len(self.Cn['lead'].f)
        for k in ('gaviota', 'celula', 'sierra'): self.Cn[k] = F.Chan(NF)
        self.NZ['oleaje'] = F.Noise(NF); self.NZ['oleaje'].exact = True

    def roza(self, b, st, n, d): return self.rub(b, st, n, d, VOZ)

    def oleaje(self, b, st, pasos, tope, sube=0.65):
        """UNA OLA: el ruido crece y se aclara, rompe a `sube` del camino y se retira, cada vez más grave"""
        n = pasos * TRACKS[self.sg.track]['frames']
        c = int(n * sube)
        x = [(i / c) ** 1.6 if i < c else (1 - (i - c) / (n - c)) ** 1.3 for i in range(n)]
        self.NZ['oleaje'].hit(self.sg.t(b, st), [int(round(9 - 4 * v)) for v in x], [int(round(tope * v)) for v in x])


def huecos(sg, b):
    """dónde descansa la melodía al final del compás (paso en el que calla)"""
    ms = [m for m in sg.mel if m[0] == b]
    return ms[-1][1] + ms[-1][3] if ms else PASOS


def gaviota(sg, R, b, st):
    """EL ACENTO: dos graznidos que caen a su nota, la 8ª y la 5ª del acorde (solo notas del acorde y sin rozar la melodía)"""
    r, q = sg.chord(b, st)
    a = 86 + (r - 86) % 12
    for s, n, d in ((st, a, 2), (st + 2, a - 5, 1)):
        if s < PASOS and not R.roza(b, s, n, d): R.chip('gaviota', b, s, n, d, I_GAV, q=q_n163, release=3)


def tuffi_asoma(sg, R, b, lo=62):
    """LA CÉLULA DE TUFFI (1ª-3ª-7ª) donde la melodía se queda en una nota de 5 pasos o más: contesta, no compite"""
    for _, st, n, d in [m for m in sg.mel if m[0] == b and m[3] >= 5]:
        r, q = sg.chord(b, st)
        if len(q) < 4: continue
        base = lo + (r - lo) % 12
        for i in range(d - 1):
            p = base + (q[0], q[1], q[3])[i % 3]
            if sg.chord(b, st + 1 + i) == (r, q) and not R.roza(b, st + 1 + i, p, 1):
                R.chip('celula', b, st + 1 + i, p, 1, I_CEL, gate=0.7, release=1)


def canta(sg, R, b, tag, var, k):
    for bb, st, n, d in [m for m in sg.mel if m[0] == b]:
        if tag == 'B': R.chip('flauta', b, st, n, d, I_FLAUTA, q=q_n163, gate=0.96, release=4)
        elif tag == 'V' and k in (1, 3, 5): R.chip('sierra', b, st, n, d, I_SIERRA, q=q_saw, release=2, gate=0.86)
        else: R.chip('lead', b, st, n, d, I_VOZ, release=2, gate=0.94)
        if 'dbl' in var: R.chip('dbl', b, st, n - 12, d, I_OCT, release=2)     # (una octava ABAJO, y la misma en toda la parte)


def colchon(sg, R, b):
    for h in (0, 1):
        for ch, n in zip(('pad1', 'pad2', 'pad3'), voces(sg.chords[b - 1][h], 55)):
            if not R.roza(b, h * MEDIO, n, MEDIO): R.chip(ch, b, h * MEDIO, n, MEDIO, I_PAD, q=q_n163, gate=0.97, release=5)


def contracanto(sg, R, b, prev):
    """una nota del acorde por medio compás, por el camino más corto, debajo de la melodía"""
    for h in (0, 1):
        r, q = sg.chords[b - 1][h]
        c = [p for p in range(50, 63) if (p - r) % 12 in q[:3]]
        c = [p for p in c if not R.roza(b, h * MEDIO, p, MEDIO)] or c
        prev = min(c, key=lambda p: (abs(p - prev) if p != prev else 2.5, p))
        R.chip('cm', b, h * MEDIO, prev, MEDIO, I_CM, q=q_n163, gate=0.94, release=3)
    return prev


def acerca(sg, R, b, st, d):
    """la nota del bajo que lleva por grado a la raíz del compás siguiente"""
    g = grave((sg.chords[b] if b < sg.NB else sg.chords[sg.INTRO])[0][0])
    ac = sg.tones(b, st)
    ap = [p for p in (g - 2, g + 2, g - 1, g + 1, g - 3, g + 3) if (p % 12 in ac or p % 12 in ESCALA and
          not {(p + 1) % 12, (p - 1) % 12} & ac) and not R.roza(b, st, p, d)]
    return ap[0] if ap else grave(sg.chord(b, st)[0])


def arpa(sg, R, b, vel, lo=57, pasos=range(PASOS)):
    pasos = list(pasos)
    for i, st in enumerate(pasos):
        d = (pasos[i + 1] if i + 1 < len(pasos) else PASOS) - st
        n = voces(sg.chord(b, st), lo, 7)[OLA[st]]
        if not R.roza(b, st, n, d): R.gm('arpa', P_ARPA, b, st, n, d, vel - (0 if st % MEDIO == 0 else 8 if st % 3 == 0 else 14), gate=0.95)


def acordeon(sg, R, b, golpes, vel, lo=59):
    for st, d in golpes:
        for n in voces(sg.chord(b, st), lo):
            if not R.roza(b, st, n, d): R.gm('acordeon', P_ACORDEON, b, st, n, d, vel, gate=0.8)


def cortina(sg, R, b, vel):
    for h in (0, MEDIO):
        for n in voces(sg.chord(b, h), 58):
            if not R.roza(b, h, n, MEDIO): R.gm('trem', P_TREM, b, h, n, MEDIO, vel, gate=0.98)


ATRAS = ((2, 1), (5, 1), (8, 1), (11, 1))                                     # (el «pa» de la jiga)


def arregla_nivel(sg, R, v):
    for b in range(1, sg.NB + 1): canta(sg, R, b, sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1])
    prev = 57
    for b in range(1, sg.NB + 1):
        tag, var, k, L = sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1], sg.slen[b - 1]
        ult, lleno = k == L, tag == 'C'
        r, r2 = sg.chord(b, 0)[0], sg.chord(b, MEDIO)[0]
        t = lambda st: sg.t(b, st)
        bj = lambda st, n, d, gate=0.88: PT.bajo(R, b, st, n, d, gate)
        salto = tag == 'S' and ult                                             # (el Do#7: tres golpes y el aire antes de la cresta)
        pisa = tag == 'V' and k in (1, 3, 5)                                    # (la llamada de la saloma: pisotones)
        # ── EL BAJO: la jiga, raíz-raíz, octava-quinta; y busca la raíz siguiente ──
        if salto:
            for st in (0, 3, 6): bj(st, grave(r), 2)
        elif tag == 'B' or (tag == 'intro' and k <= 2):
            bj(0, grave(r), 6, 0.97); bj(6, grave(r2) if r2 != r else grave(r + 7), 6, 0.97)
        elif pisa:
            for st in (0, 3, 6, 9): bj(st, grave(r) + (0 if st % 6 == 0 else 7), 2)
            bj(11, acerca(sg, R, b, 11, 1), 1, 0.97)                            # (sin esto, un agujero de silencio antes de la respuesta)
        else:
            bj(0, grave(r), 2); bj(2, grave(r), 1); bj(3, grave(r) + 12, 2); bj(5, grave(r + 7), 1)
            bj(6, grave(r2), 2); bj(8, grave(r2), 1); bj(9, grave(r2) + 12, 2); bj(11, acerca(sg, R, b, 11, 1), 1)
        # ── LA OLA (arpa), el acordeón, el trémolo ──
        if tag == 'intro': arpa(sg, R, b, 92)
        elif tag == 'A':
            arpa(sg, R, b, 80)
            if var: acordeon(sg, R, b, ATRAS, 74)
        elif lleno: arpa(sg, R, b, 84); acordeon(sg, R, b, ATRAS, 82); cortina(sg, R, b, 64)
        elif tag == 'V': acordeon(sg, R, b, ((0, 2), (3, 2), (6, 2), (9, 2)) if pisa else ATRAS, 90 if pisa else 84)
        elif tag == 'B': arpa(sg, R, b, 70, 57, range(PASOS) if k > 4 else range(0, PASOS, 2)); cortina(sg, R, b, 46)
        elif tag == 'S' and not salto: arpa(sg, R, b, 84, 50); cortina(sg, R, b, 56 + 3 * k)
        if 'pad' in var and not salto: colchon(sg, R, b)
        if 'cm' in var: prev = contracanto(sg, R, b, prev)
        if tag in 'CS' and not salto: tuffi_asoma(sg, R, b)
        # ── LA GAVIOTA, LA CAMPANA y EL OLEAJE ──
        if tag == 'intro':
            if k in (1, 3): gaviota(sg, R, b, 7)
            if k in (1, 2): R.gm('campana', P_CAMPANA, b, 0, 81, 6, 84); R.gm('campana', P_CAMPANA, b, 3 if k == 1 else 6, 81, 6, 70)
        elif not salto and huecos(sg, b) <= 9 and b + 1 <= sg.NB: gaviota(sg, R, b, max(8, huecos(sg, b)))
        elif tag == 'B' and k == 4: gaviota(sg, R, b, 3)
        if tag == 'intro' and k in (1, 3): R.oleaje(b, 0, 24, 9)
        if tag == 'B' and k % 2 == 1: R.oleaje(b, 0, 24, 6)
        if tag in ('A', 'C') and k in (3, 7): R.oleaje(b, 0, 24, 6, 0.5)
        if tag == 'S' and k in (1, 3, 5): R.oleaje(b, 0, 24, 8)
        # ── LA BATERÍA: bombo en 1 y 3 (y la corchea que empuja), caja en 2 y 4, pandero, y el largo-corto del charles ──
        for st in range(PASOS):
            if tag == 'intro':
                if k >= 2 and st in (0, 6): R.kick(b, st, 0.85 if st == 0 else 0.65)
                if k >= 3 and st in (3, 9) and not ult: R.dr('pandero', b, st, PANDERO, 84)
                if k >= 3 and st in JIGA: R.NZ['hat'].hit(t(st), 1, HAT_F)
                if ult and st >= 6: R.snare(b, st, 0.3 + 0.1 * (st - 6))
                continue
            if tag == 'B':
                if st == 0 or (st == 6 and k > 4): R.kick(b, st, 0.62)
                if st == 9 and k > 4: R.dr('pandero', b, st, PANDERO, 58)
                if k > 4 and st in (2, 5, 8, 11): R.NZ['hat'].hit(t(st), 1, HAT_F)
                if ult and st >= 6: R.snare(b, st, 0.2 + 0.1 * (st - 6))
                continue
            if salto:
                if st in (0, 3, 6): R.kick(b, st, 1.0); R.snare(b, st, 0.7 + 0.05 * st); R.gm('taiko', P_TAIKO, b, st, 41, 3, 104)
                if st == 6: R.NZ['crash'].hit(t(st), 4, CRASH)
                continue
            if pisa:                                                           # (a pisotones en la cubierta)
                if st % 3 == 0: R.kick(b, st, 0.95 if st % 6 == 0 else 0.75); R.dr('palo', b, st, RIM, 88)
                if st in (3, 9): R.dr('pandero', b, st, PANDERO, 90); R.snare(b, st, 0.45)
                if st in (2, 5, 8, 11): R.NZ['hat'].hit(t(st), 2, HAT_F)
                if st == 0 and k == 1: R.NZ['crash'].hit(t(0), 3, CRASH)
                continue
            if st in (0, 6): R.kick(b, st, 1.0 if st == 0 else 0.92)
            if st == 5 and k % 2 == 0 or st == 11 and lleno: R.kick(b, st, 0.6)
            if st in (3, 9): R.snare(b, st, 0.95 if lleno or tag == 'S' else 0.8); R.dr('pandero', b, st, PANDERO, 84)
            if st == 8 and k % 2 == 0 and not ult: R.snare(b, st, 0.26)
            if tag == 'S':
                if st in (0, 6) or (st in (2, 8) and k >= 5): R.gm('taiko', P_TAIKO, b, st, 41, 2, 98 if st == 0 else 78)
            elif st == 0 and lleno and k % 2 == 1: R.gm('taiko', P_TAIKO, b, st, 41, 3, 92)
            if lleno or st in JIGA: R.NZ['hat'].hit(t(st), 1 if lleno else 2, HAT if st % 3 == 2 else HAT_F)
            if st == 0 and (k == 1 or (k == 5 and lleno)): R.NZ['crash'].hit(t(0), 3, CRASH)
            if ult and st >= 9: R.snare(b, st, 0.5 + 0.15 * (st - 9))


def arregla_mapa(sg, R, v):
    for b in range(1, sg.NB + 1): canta(sg, R, b, sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1])
    for b in range(1, sg.NB + 1):
        tag, var, k, seg = sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1], sg.sidx[b - 1]
        r, r2 = sg.chord(b, 0)[0], sg.chord(b, MEDIO)[0]
        PT.bajo(R, b, 0, grave(r), 5, 0.97); PT.bajo(R, b, 5, grave(r + 7), 1)
        PT.bajo(R, b, 6, grave(r2) if r2 != r else grave(r), 6, 0.97)
        arpa(sg, R, b, 78 if tag == 'A' else 68, 57, (range(0, PASOS, 2), range(PASOS), range(PASOS))[seg])
        if seg == 2: acordeon(sg, R, b, ((3, 2), (9, 2)), 58)
        if 'pad' in var: colchon(sg, R, b)
        if tag == 'B': cortina(sg, R, b, 46)
        if k in (4, 8): gaviota(sg, R, b, 3 if tag == 'B' and k == 4 else 9)
        if k % 2 == 1: R.oleaje(b, 0, 24, 5)
        R.kick(b, 0, 0.6)
        if k % 2 == 0: R.kick(b, 6, 0.45)
        if tag == 'A':
            for st in (3, 9): R.dr('pandero', b, st, PANDERO, 50)
        if seg == 2:
            for st in (2, 5, 8, 11): R.NZ['hat'].hit(sg.t(b, st), 2, HAT_F)


# ══ LA MEZCLA ════════════════════════════════════════════════════════════════════════════════════════════════════
LV = {
    'flappy_oceano': {'lead': 0, 'flauta': 0, 'sierra': 0, 'dbl': -9, 'cm': -5, 'bass': 1, 'arpa': -6, 'acordeon': -9, 'trem': -11, 'pad': -5,
                      'celula': -9, 'gaviota': -9, 'campana': -8, 'kick': 3.5, 'snare': 5, 'hat': -9, 'crash': -7, 'oleaje': -8, 'pandero': -9,
                      'palo': -8, 'taiko': -3},
    'map_flappy_oceano': {'lead': 0, 'flauta': -1, 'bass': -1, 'arpa': -6, 'acordeon': -13, 'trem': -13, 'pad': -5, 'gaviota': -11, 'kick': 1,
                          'hat': -18, 'oleaje': -13, 'pandero': -16},
}
NIVEL_PARTE = {'B': 0.8}
BATERIA = ('kick', 'snare', 'hat', 'crash', 'oleaje', 'pandero', 'palo', 'taiko')
SIN_COLA = ('acordeon',)
SIN_ALTURA = ('taiko',)                                                       # (golpes: no cuentan como notas)
LADO = {'arpa': -0.3, 'acordeon': 0.3, 'trem': 0.2, 'gaviota': 0.4, 'celula': -0.35, 'hat': 0.25, 'cm': -0.2, 'oleaje': -0.15, 'pandero': 0.3, 'campana': 0.3}


def construye(track, v):
    from scipy.signal import butter, sosfilt
    spec = TRACKS[track]
    paso = 60 * SR // spec['bpm'] // 3                                         # muestras por corchea
    assert paso * spec['bpm'] * 3 == 60 * SR and paso % spec['frames'] == 0
    F.FRAME_S = paso // spec['frames']; F.FPS = SR / F.FRAME_S
    sg = cancion(track, v); R = Rig(sg)
    (arregla_mapa if track.startswith('map') else arregla_nivel)(sg, R, v)
    bar = PASOS * paso
    n, at = sg.NB * bar, sg.INTRO * bar
    L = n + 3 * SR
    cut = lambda x: x[:L] - x[0]
    onda = lambda *ks: sum(cut(F.render_wave(R.Cn[k], ONDAS) * 0.0075) for k in ks)
    pulso = lambda k: cut(F.pulse_dac(F.render_pulse(R.Cn[k])))
    cero = F.tnd_dac(np.full(R.NS, 64 / 22638.0))
    ruido = lambda k: cut(F.tnd_dac(R.NZ[k].render() / 22638.0 * 12))
    X, adv = {}, {}
    for d in (R.G, R.D):
        for k, r in d.items(): X[k], adv[k] = PT.gm_a_tiempo(r, L, at / SR, n, k in SIN_COLA)
    X.update(lead=pulso('lead'), flauta=GN.delay(onda('flauta'), 2 * paso / SR, 0.24, 3, 3000), dbl=pulso('dbl'), cm=onda('cm'),
             gaviota=GN.delay(onda('gaviota'), 2 * paso / SR, 0.32, 3, 3500), celula=GN.delay(pulso('celula'), 3 * paso / SR, 0.25, 2, 3000),
             sierra=cut(F.render_saw(R.Cn['sierra']) * 0.0075), pad=onda('pad1', 'pad2', 'pad3'),
             bass=cut(F.tnd_dac(F.render_tri(R.Cn['bass']) / 8227.0)), kick=cut(F.tnd_dac((R.dk + 64) / 22638.0) - cero),
             snare=cut(F.tnd_dac((R.sn + 64) / 22638.0) - cero) + ruido('snare'), hat=ruido('hat'), crash=ruido('crash'), oleaje=ruido('oleaje'))
    hp = butter(2, 30, btype='high', fs=SR, output='sos')
    X = {k: GN.fold(sosfilt(hp, x), n, at) for k, x in X.items() if np.abs(x).max() > 1e-9}
    # el arpa, el acordeón y las cuerdas, sin filo (que no tapen la voz): el filtro va DESPUÉS de coser y dando la vuelta al bucle
    suave = butter(1, 2400, btype='low', fs=SR, output='sos')
    for k in ('arpa', 'acordeon', 'trem'):
        if k not in X: continue
        vuelta = sosfilt(suave, np.concatenate([X[k][n - SR:], X[k][at:]]))[SR:]
        X[k] = np.concatenate([sosfilt(suave, X[k][:at]), vuelta]) if at else vuelta
    g = GN.level(X, {k: LV[track][k] for k in X}, 'lead')
    env = np.ones(n)                                                           # el archipiélago, más bajo
    for b in sg.starts:
        if sg.tag[b - 1] in NIVEL_PARTE and at: env[(b - 1) * bar:(b - 1 + sg.slen[b - 1]) * bar] = NIVEL_PARTE[sg.tag[b - 1]]
    env = np.convolve(np.pad(env, bar // 8, mode='edge'), np.ones(bar // 4) / (bar // 4), mode='same')[bar // 8:bar // 8 + n]
    X = {k: x * env for k, x in X.items()}
    x = sum(X[k] * g[k] for k in X)
    lado = sum(w * X[k] * g[k] for k, w in LADO.items() if k in X)
    y = F.master(np.stack([x + lado, x - lado], 1), lufs=spec['lufs'], ceiling=0.75)
    return sg, R, X, g, y, n, at, adv


# ══ LAS COMPROBACIONES (números: no oyen) ════════════════════════════════════════════════════════════════════════
def donde(q): return int(q // 16) + 1, round((q % 16) * PASOS / 16, 2)        # (las notas de R van en semicorcheas de 4/4) → compás, paso


def cuentas(mel, sg):
    iv = [y[2] - x[2] for x, y in zip(mel, mel[1:])]
    return dict(acorde=np.mean([m[2] % 12 in sg.tones(m[0], m[1]) for m in mel]), grado=np.mean([1 <= abs(i) <= 2 for i in iv]),
                repetidas=np.mean([i == 0 for i in iv]), largas=np.mean([m[3] >= 3 for m in mel]), contratiempo=np.mean([m[1] % 3 != 0 for m in mel]))


def entre_voces(sg, R, fuera):
    """2ª menor / 7ª mayor / tritono de una corchea o más entre dos voces del acompañamiento (menos si las dos son del acorde)"""
    ks, out = [k for k in R.notes if k not in fuera], []
    for i, a in enumerate(ks):
        for c in ks[i:]:
            for q0, q1, n1 in R.notes[a]:
                for p0, p1, n2 in R.notes[c]:
                    if p0 >= q1 or p1 <= q0: continue
                    b, st = donde(max(q0, p0) + 1e-6)
                    if min(q1, p1) - max(q0, p0) >= 1.3 and (n1 - n2) % 12 in (1, 6, 11) and not {n1 % 12, n2 % 12} <= sg.tones(b, st):
                        out.append((sg.tag[b - 1] + str(sg.pos[b - 1]), st, a, nm(n1), c, nm(n2)))
    return sorted(set(out))


def informe(track, v, sg, R, X, g, y, n, at, adv):
    from scipy.signal import butter, sosfilt
    bar = n // sg.NB
    print(f'── {track} "{TRACKS[track]["title"]}": {sg.bpm} BPM (12/8), intro {at / SR:.3f} s + bucle {sg.NB - sg.INTRO} compases = '
          f'{(n - at) / SR:.3f} s ({at} + {n - at} muestras)')
    e = {k: np.mean((X[k][at:n] * g[k]) ** 2) for k in X}; tot = sum(e.values())
    grp = lambda ks: 100 * sum(e.get(k, 0) for k in ks) / tot
    print(f'  {F.loudness(y):.1f} LUFS, pico {np.abs(y).max():.2f}; energía: voz {grp(VOZ):.0f} %, batería {grp(BATERIA):.0f} %, bajo {grp(["bass"]):.0f} %')
    print('  ' + ' '.join(f'{k} {100 * x / tot:.1f}' for k, x in sorted(e.items(), key=lambda q: -q[1])))
    print('  capas GM adelantadas (ms): ' + ', '.join(f'{k} {1000 * a / SR:.0f}' for k, a in adv.items()))
    largas, sueltas, fuera, _ = J.check(sg)
    print(f'  melodía: {len(sg.mel)} notas, {nm(min(m[2] for m in sg.mel))}-{nm(max(m[2] for m in sg.mel))} · '
          + ' · '.join(f'{k} {100 * x:.0f} %' for k, x in cuentas(sg.mel, sg).items()))
    print(f'  largas fuera del acorde {largas or "ninguna"} · sueltas {sueltas or "ninguna"} · fuera de la escala {fuera or "ninguna"}')
    acomp = [k for k in R.notes if k not in VOZ + ('dbl',) + SIN_ALTURA]
    pc = {x: i for i, x in enumerate(J.NAMES)}
    for k in acomp:
        # (se perdona el choque de dos notas que son las dos del acorde: es el acorde)
        cl = [c for c in J.clashes(sg, sg.mel, R.notes[k], 1.3) if not {pc[x[:-1]] for x in c[2:]} <= sg.tones(c[0], c[1])]
        if cl: print(f'  choques melodía / {k}: {cl[:8]}')
    print('  choques entre voces del acompañamiento:', entre_voces(sg, R, VOZ + ('dbl',) + SIN_ALTURA) or 'ninguno')
    print('  acompañamiento fuera del acorde:', [(k, *donde(a + 1e-6), nm(m)) for k in acomp if k != 'bass' for a, b, m in R.notes[k]
          if m % 12 not in sg.tones(*donde(a + 1e-6))] or 'ninguno')
    bj = sorted(R.notes['bass'])
    print('  el bajo, en un pulso y fuera de raíz / 5ª:', [(*donde(a + 1e-6), nm(m)) for a, b, m in bj if abs(donde(a + 1e-6)[1] % 3) < 0.01
          and (m - sg.chord(*donde(a + 1e-6))[0]) % 12 not in (0, 7)] or 'ninguno')
    cn = lambda c: J.NAMES[c[0]] + NOMBRE[c[1]]
    for b in [s for s in sg.starts if s > sg.INTRO + 1] + [sg.NB + 1]:
        d = b if b <= sg.NB else sg.INTRO + 1
        ult = [m for m in sg.mel if m[0] <= b - 1][-1]; pri = [m for m in sg.mel if m[0] >= d][0]
        b1 = [x for x in bj if x[0] < (b - 1) * 16 - 1e-6][-1][2]; b2 = [x for x in bj if x[0] >= (d - 1) * 16 - 1e-6][0][2]
        print(f'    {"COSTURA" if b > sg.NB else "cambio "} c{b - 1}→c{d}: {cn(sg.chords[b - 2][1])} → {cn(sg.chords[d - 1][0])} · melodía {nm(ult[2])} → {nm(pri[2])} '
              f'({pri[2] - ult[2]:+d}) · bajo {nm(b1)} → {nm(b2)} ({b2 - b1:+d})')
    db = lambda x: 10 * np.log10(np.mean(x ** 2) + 1e-12)
    tr = [(sg.tag[b - 1], (b - 1) * bar, (b - 1 + sg.slen[b - 1]) * bar) for b in sg.starts]
    print('  partes: ' + ' · '.join(f'{t} {int(a / SR // 60)}:{a / SR % 60:04.1f}' for t, a, b in tr))
    ref = db(y[tr[1 if at else 0][1]:tr[1 if at else 0][2]])
    print('  sonoridad vs la 1ª A (dB): ' + ' · '.join(f'{t} {db(y[a:b]) - ref:+.1f}' for t, a, b in tr))
    for lo, hi in ((300, 4000), (1000, 5000)):
        f = butter(2, (lo, hi), btype='band', fs=SR, output='sos')
        vz = sosfilt(f, sum(X[k] * g[k] for k in VOZ + ('dbl',) if k in X)); ac = sosfilt(f, sum(X[k] * g[k] for k in X if k not in VOZ + BATERIA + ('dbl',)))
        print(f'  la voz sobre el acompañamiento con notas, {lo}-{hi} Hz (dB): ' + ' · '.join(f'{t} {db(vz[a:b]) - db(ac[a:b]):+.1f}' for t, a, b in tr if a >= at))
    cuantos = lambda k: len({donde(q[0] + 1e-6)[0] for q in R.notes.get(k, [])})
    print(f'  gaviotas: {cuantos("gaviota")} compases · célula de tuffi: {cuantos("celula")} compases')
    if at:
        ov, quien, media = J.attack_overlap(sg)
        print(f'  golpes de la frase A en común con las islas: máx. {100 * ov:.0f} % ({quien}), media {100 * media:.0f} %')
    print('  series de 7 intervalos en común con otras pistas:', {k: x for k, x in PT.parecidos(sg, track).items() if 'oceano' not in k} or 'ninguna')


def mide_ogg(ruta, compases, bpm):
    """lo que carga el juego: muestras exactas, pico, LUFS, silencios y el salto de la costura"""
    import soundfile as sf
    x, sr = sf.read(ruta)
    esp = compases * PASOS * (60 * SR // bpm // 3)
    m = x.mean(1); w = int(0.05 * sr)
    r = np.sqrt(np.mean(m[:len(m) // w * w].reshape(-1, w) ** 2, 1))
    salto = np.abs(x[0] - x[-1]).max(); normal = np.percentile(np.abs(np.diff(x, axis=0)).max(1), 99.9)
    print(f'  {os.path.basename(ruta)}: {len(x)} muestras (esperadas {esp}{", EXACTO" if len(x) == esp else ", ¡NO COINCIDE!"}), {sr} Hz, pico {np.abs(x).max():.3f}, '
          f'muestras ≥ 1: {(np.abs(x) >= 1).sum()}, {F.loudness(x):.1f} LUFS, tramo de 50 ms más flojo (s {r.argmin() * 0.05:.2f}) {20 * np.log10(r.min() / np.sqrt(np.mean(m ** 2)) + 1e-9):.1f} dB, '
          f'salto fin→principio {salto:.3f} (percentil 99,9 dentro: {normal:.3f})')


LEEME = '''MUSICA DEL OCEANO (zona 6, la ultima, de la campana Flappy). NO se ha escuchado: solo numeros y leyendo la partitura.

flappy_oceano "Tierra a la Vista" (los niveles) · map_flappy_oceano "Mar en Calma" (el mapa)
El jefe final no lleva tema nuevo: es "tuffi", el tuyo, sin tocar.
Una version de cada una, con la voz de consola (la que has elegido en todas las zonas).

  <pista>.ogg          intro (si tiene) + el bucle dos veces
  <pista>_costura.ogg  los ultimos 8 s del bucle y los primeros 8 s, dos veces (con 1 s de silencio en medio)

LA IDEA (primero la cancion, luego los adornos)
- Nivel: un gancho de dos compases que se mece como el mar: Mi Fa# La DO# | Si La Sol# MI. La ola sube y la ola baja; cada ola
  llega mas alto. Es la unica zona en mayor desde el Valle y la unica que se balancea de tres en tres (12/8).
  El estribillo empieza arriba del todo, en la cresta, y rueda. Luego una saloma (uno llama, todos contestan), el archipielago
  en el horizonte con flauta, y la flota del Monstruo Malvado, que devuelve al estribillo.
- De fondo: un arpa que sube y baja, acordeon, pandero, oleaje, la campana del barco y gaviotas.
- tuffi asoma: sus tres notas (Re Fa# Do#) contestan, flojitas, debajo de las notas largas del estribillo y de la flota.
- Mapa: es la misma cancion del nivel, en calma; en medio, el archipielago.

PARTES (minuto de la previa)
Nivel: intro 0:00 / A 0:06.7 / A' 0:20 / C estribillo 0:33.3 / V la saloma 0:46.7 / B el archipielago 1:00 (la llamada en 1:08.3) /
A'' 1:13.3 / S la flota 1:26.7 (el giro oscuro 1:36.7) / C' 1:40 / vuelta 1:53.3
Mapa: A 0:00 / B el archipielago 0:24 (la llamada en 0:39) / A' 0:48 / vuelta 1:12

Si algo suena raro, basta con decir el minuto.
'''

if __name__ == '__main__':
    for track in [a for a in sys.argv[1:] if a in TRACKS] or TRACKS:
        res = construye(track, 'B')
        informe(track, 'B', *res)
        if os.environ.get('REPORT'): continue
        sg, R, y, at = res[0], res[1], res[4], res[6]
        os.makedirs(PRUEBAS, exist_ok=True)
        base = os.path.join(PRUEBAS, track)
        J.enc(np.concatenate([y, y[at:]]), base + '.ogg')
        J.enc(np.concatenate([y[-8 * SR:], y[at:at + 8 * SR], np.zeros((SR, 2))] * 2), base + '_costura.ogg')
        if os.environ.get('INSTALL'):
            GN.export(track, y, at)
            J.write_mid(F.out(track, 'mid'), sg, R)
            sal = F.out(track, 'ogg')[:-4]
            if at: mide_ogg(sal + '_intro.ogg', sg.INTRO, sg.bpm)
            mide_ogg(sal + ('_loop.ogg' if at else '.ogg'), sg.NB - sg.INTRO, sg.bpm)
            print('  instalada')
    if not os.environ.get('REPORT'):
        open(os.path.join(PRUEBAS, 'LEEME.txt'), 'w').write(LEEME)
        print(f'  previas en {PRUEBAS}')
