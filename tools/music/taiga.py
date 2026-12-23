#!/usr/bin/env python3
# tools/music/taiga.py
# La música de la TAIGA, la zona 4 de la campaña Flappy. Dos pistas del mismo mundo y con el mismo motivo (el tema del
# jefe, el Talapinos, está en talapinos.py):
#
#   flappy_taiga      "Mira Arriba"  — los NIVELES: Do# menor, 140 BPM, intro 4 + bucle de 64 compases (6,86 + 109,71 s)
#   map_flappy_taiga  "Nieve Honda"  — el MAPA: Do# menor, 90 BPM, A · B · A' = 24 compases = 64 s, un archivo
#
# LA IDEA: lo del sitio no es la nieve (ni cascabeles ni aire ruso): es que las cosas CUELGAN Y CAEN, y que hay una serrería.
#   1 LO QUE CUELGA: la melodía salta hacia arriba y se queda en una nota que no es de donde va a parar el acorde (la 4ª: un
#     retardo). El acorde ya ha cambiado y ella sigue colgada; en el golpe 10 se suelta y baja rodando (4ª-3ª-2ª-1ª), y el bajo
#     y el bombo caen con ella. Acordes sus que se resuelven a mitad de compás.
#   2 LA SIERRA DE DOS: 1+2+3+4+3+2+1 (golpes 0·1·3·6·10·13·15), igual al derecho y al revés: la hoja va y viene, y lo
#     que cuelga de la 4 cae cada vez más deprisa (3, 2, 1). Lo comparten melodía, salterio y caja china. En
#     la serrería, un leñador canta una frase y el otro la devuelve DEL REVÉS, nota por nota.
#   3 LA RESINA: una nota pegada (Mi) de la que la melodía tira cada vez más lejos (3ª, 4ª, 5ª, 6ª…) hasta que se suelta a la 8ª.
#   Acento: LA CARGA — donde la melodía descansa, notas del acorde caen de rama en rama y acaban en un golpe sordo.
#
# Forma del nivel:
#   intro  la sierra y el salterio sobre Do# · A la melodía (acaba en pregunta) · A' (cierra; entra el colchón)
#   S      LA SERRERÍA: los dos leñadores; el GIRO OSCURO (Re, el ♭II), el tronco que cae y medio compás de silencio
#   C      EL ESTRIBILLO: sube por escalones y en cada uno cuelga y cae · R LA RESINA: casi sin batería; se suelta al final
#   B      POR ENCIMA DE LOS PINOS: Mi mayor, notas largas; la cierra LA LLAMADA (Si-Mi-Sol#-Si), una vez
#   A''    el segundo leñador contesta a la melodía · C' el estribillo con todo; su último compás acaba a un paso del bucle
# Dos variantes de cada pista (misma composición):  A "violin" (violín popular GM + caña N163) · B "chip" (la voz es el pulso
# del 2A03; la INSTALADA por defecto: en el Pantano y en el Desierto el usuario eligió la de consola)
# NO se ha escuchado: solo números.
#
#   ~/.venvs/fm-music/bin/python tools/music/taiga.py [flappy_taiga map_flappy_taiga]
#                          previas en FlappyMonster_pruebas/taiga_musica/ (+ LEEME.txt)
#   REPORT=1 …             solo números
#   INSTALL=1 [TAIGA=A|B] [MAPA_TAIGA=A|B] …   además escribe assets/music/ y tools/music/mid/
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

nm, voces, grave = J.nm, PT.voces, PT.grave
CAL = {'': (0, 4, 7), 'm': (0, 3, 7), 'm7': (0, 3, 7, 10), 'sus': (0, 5, 7)}
NOMBRE = {q: k for k, q in CAL.items()}
ESCALA = {1, 3, 4, 6, 8, 9, 11}               # Do# menor natural (el Re solo entra con su acorde)
PRUEBAS = os.path.join(os.environ.get('FM_PRUEBAS', os.path.expanduser('~/FlappyMonster_pruebas')), 'taiga_musica')
F.PATHS.update({'flappy_taiga': 'flappy/flappy_taiga', 'map_flappy_taiga': 'map/map_flappy_taiga'})


def CH(txt):
    """'C#sus|C#m A' → acordes por compás, uno o dos (el segundo entra en el golpe 8)"""
    def uno(t):
        r = t[:2] if t[1:2] == '#' else t[:1]
        return (W._PC[r[0]] + len(r) - 1) % 12, CAL[t[len(r):]]
    return [tuple(uno(x) for x in t.split('|')) if '|' in t else uno(t) for t in txt.split()]


# ══ LA COMPOSICIÓN: "semicorchea:nota/duración" ══════════════════════════════════════════════════════════════════
A = ["0:C#5/1 1:C#5/2 3:G#5/3 6:F#5/4 10:E5/3 13:D#5/2 15:C#5/1",             # salta, se queda colgada, y cae cada vez más deprisa
     "0:B4/1 1:C#5/2 3:E5/3 6:A4/4",
     "0:E5/1 1:E5/2 3:B5/3 6:A5/4 10:G#5/3 13:F#5/2 15:E5/1",                  # lo mismo, una rama más arriba
     "0:E5/1 1:F#5/2 3:D#5/3 6:B4/4",
     "0:C#5/1 1:C#5/2 3:F#5/3 6:A5/4 10:F#5/3 13:E5/2 15:C#5/1",
     "0:G#5/4 4:E5/2 6:B5/4 10:G#5/3 13:F#5/2 15:E5/1",
     "0:E5/1 1:C#5/2 3:E5/3 6:A5/4 10:G#5/1 11:F#5/2 13:D#5/3",
     "0:D#5/1 1:G#5/2 3:D#5/3 6:C#5/4 10:B4/5"]                                # (pregunta)
A_CH = "C#sus|C#m A Esus|E B F#m7 C#m7 A|B G#sus|G#m"
A1 = A[:4] + ["0:C#5/1 1:C#5/2 3:F#5/3 6:A5/4 10:E5/3 13:F#5/2 15:G#5/1",
              "0:G#5/1 1:G#5/2 3:B5/3 6:C#6/4 10:B5/3 13:A5/2 15:G#5/1",
              "0:A5/1 1:C#6/2 3:A5/3 6:E5/2 8:D#5/2 10:F#5/3 13:D#5/2 15:B4/1",
              "0:C#5/1 1:C#5/2 3:B4/3 6:C#5/5"]
A1_CH = "C#sus|C#m A Esus|E B F#m7 C#m7 A|B C#m7"
IDA = ["0:C#5/1 1:D#5/2 3:E5/3 6:G#5/4 10:B5/3 13:A5/2 15:G#5/1",              # un leñador tira…
       "0:F#5/1 1:G#5/2 3:A5/3 6:C#6/4 10:E6/3 13:D#6/2 15:C#6/1",
       "0:C#5/1 1:D#5/2 3:E5/3 6:A5/4 10:C#6/3 13:B5/2 15:A5/1"]


def vuelta(txt, oct_=-12):
    """… y el otro devuelve la frase del revés (las notas y las duraciones), una octava más abajo"""
    N = ('C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B')
    return ' '.join(f'{16 - st - d}:{N[(n + oct_) % 12]}{(n + oct_) // 12 - 1}/{d}' for _, st, n, d in reversed(W.P(1, txt)))


S = [x for t in IDA for x in (t, vuelta(t))] + [
    "0:D5/1 1:E5/2 3:F#5/3 6:A5/4 10:D6/3 13:C#6/2 15:D6/1",                   # Re: el giro oscuro (el tronco, arriba)
    "0:D#6/1 1:C#6/1 2:B5/1 3:A5/1 4:G#5/1 5:F#5/1 6:E5/1 7:D#5/2"]            # … cae, y silencio
S_CH = "C#m7 C#m7 F#m7 F#m7 A A D G#m"
C = ["0:C#6/6 6:B5/1 7:A5/3 10:E5/3 13:A5/3", "0:D#6/6 6:C#6/1 7:B5/3 10:F#5/3 13:B5/3",      # cuelga arriba y cae…
     "0:E6/6 6:D#6/1 7:C#6/3 10:G#5/3 13:C#6/3", "0:B5/1 1:B5/2 3:G#5/3 6:D#5/4",                    # … cada vez desde más alto
     "0:C#6/6 6:B5/1 7:A5/3 10:E5/3 13:A5/3", "0:G#5/4 4:B5/2 6:E6/4 10:B5/3 13:G#5/3",
     "0:A5/1 1:C#6/2 3:A5/3 6:E6/4 10:D#6/3 13:B5/2 15:F#5/1", "0:C#6/1 1:C#6/2 3:B5/3 6:C#6/5"]
C_CH = "A B C#m7 G#m A E F#m7|B C#m7"
C1 = C[:7] + ["0:C#6/1 1:C#6/2 3:B5/3 6:G#5/4 10:D#5/3 13:B4/3"]                        # (la vuelta: a un paso del Do#)
C1_CH = "A B C#m7 G#m A E F#m7|B C#m7|G#m"
RE = ["0:E5/1 1:E5/2 3:E5/3 6:G#5/4 10:E5/6", "0:E5/1 1:E5/2 3:E5/3 6:A5/4 10:E5/6",          # pegada al Mi: tira a la 3ª, a la 4ª…
      "0:E5/1 1:E5/2 3:E5/3 6:B5/4 10:E5/6", "0:E5/3 3:C#6/3 6:E5/3 9:C#6/3 12:E5/4",
      "0:E5/3 3:C#6/3 6:E5/2 8:A5/2 10:B5/1 11:C#6/2 13:E5/3",
      "0:E5/2 2:B5/2 4:E5/2 6:B5/2 8:E5/2 10:F#5/2 12:B5/4",
      "0:E5/1 1:G#5/1 2:C#6/1 3:E6/10", "0:E6/8 8:D#6/2 10:B5/3 13:F#5/3"]      # … ¡suelta!, a la 8ª; cuelga y baja
RE_CH = "C#m7 A E F#m7 A Bsus C#m7 Bsus|B"
B = ["0:G#5/8 8:F#5/2 10:E5/3 13:B4/3", "0:C#5/6 6:E5/7",
     "0:A5/8 8:G#5/2 10:F#5/3 13:C#5/3", "0:D#5/6 6:F#5/7",
     "0:G#5/3 3:B5/3 6:C#6/6 12:B5/1 13:G#5/3", "0:A5/6 6:G#5/1 7:F#5/1 8:E5/2 10:C#5/5",
     "0:E5/6 6:F#5/4 10:D#5/3 13:F#5/3", "0:B4/3 3:E5/3 6:G#5/4 10:B5/6"]        # LA LLAMADA, con el ritmo de la sierra
B_CH = "E A F#m7 B C#m7 A Bsus|B E"

# El mapa: el mismo motivo, el doble de largo (2+4+6 y suelta)
MA = ["0:C#5/2 2:G#5/4 6:F#5/6 12:E5/4", "0:E5/2 2:C#5/8",
      "0:E5/2 2:B5/4 6:A5/6 12:G#5/4", "0:F#5/2 2:D#5/8",
      "0:C#5/2 2:E5/4 6:A5/6 12:F#5/4", "0:G#5/6 6:E5/4 10:B4/5",
      "0:C#5/2 2:E5/4 6:A5/4 10:G#5/1 11:F#5/1 12:D#5/4", "0:D#5/2 2:G#4/4 6:C#5/4 10:B4/5"]
MA_CH = "C#sus|C#m A Esus|E B F#m7 C#m7 A|B G#sus|G#m"
MA1 = MA[:6] + ["0:C#5/2 2:E5/4 6:C#5/2 8:D#5/4 12:B4/4", "0:C#5/6 6:G#4/5"]
MA1_CH = "C#sus|C#m A Esus|E B F#m7 C#m7 A|G#m C#m7"
MB = ["0:G#5/8 8:F#5/2 10:E5/6", "0:C#5/4 4:E5/9", "0:A5/6 6:G#5/2 8:F#5/2 10:C#5/6",
      "0:B4/4 4:E5/4 8:G#5/4 12:B5/4",                                          # LA LLAMADA
      "0:C#6/6 6:B5/2 8:A5/7", "0:B5/6 6:F#5/2 8:G#5/7",
      "0:F#5/6 6:A5/2 8:F#5/2 10:D5/6", "0:C#5/6 6:D#5/2 8:B4/6"]                # el giro oscuro, y la vuelta
MB_CH = "E A F#m7 E C#m7|A B|G#m D G#sus|G#m"

VAR = {'A': 'violin', 'B': 'chip'}
# frames = frames del driver por semicorchea (justos: 140 BPM = 4725 muestras = 7 × 675; 90 BPM = 7350 = 10 × 735)
TRACKS = {
    'flappy_taiga': dict(bpm=140, frames=7, intro=4, title='Mira Arriba', lufs=-11.0, env='TAIGA', secs=lambda v: [
        ('intro', "C#sus|C#m C#sus|C#m Bsus|B C#sus|C#m", [''] * 4, 16, ''), ('A', A_CH, A, 16, ''), ('A', A1_CH, A1, 16, 'pad'),
        ('S', S_CH, S, 16, ''), ('C', C_CH, C, 16, 'pad'), ('R', RE_CH, RE, 16, 'pad'), ('B', B_CH, B, 16, 'pad'),
        ('A', A1_CH, A1, 16, 'pad cm dos'), ('C', C1_CH, C1, 16, 'pad dbl')]),
    'map_flappy_taiga': dict(bpm=90, frames=10, intro=0, title='Nieve Honda', lufs=-11.5, env='MAPA_TAIGA', secs=lambda v: [
        ('A', MA_CH, MA, 16, ''), ('B', MB_CH, MB, 16, 'pad'), ('A', MA1_CH, MA1, 16, 'pad')]),
}
for k, t in TRACKS.items(): J.TRACKS[k] = dict(t, scale=ESCALA, tonic=(1, CAL['m']))


def cancion(track, v):
    antes, J.CH = J.CH, CH                                                    # (J.Song lee los acordes con J.CH)
    try: sg = J.Song(track, v)
    finally: J.CH = antes
    sg.INTRO = TRACKS[track]['intro']
    return sg


# ══ INSTRUMENTOS ═════════════════════════════════════════════════════════════════════════════════════════════════
P_VIOLIN, P_SALTERIO, P_PIZZ, P_TAIKO, P_TOM = 110, 15, 45, 116, 117
WOOD_H, WOOD_L, RIM = 76, 77, 37
ONDAS = [wavetable([1.0, 0.1, 0.45, 0.06, 0.2, 0.03, 0.1]),       # 0 caña (debajo del violín)
         wavetable([1.0, 0.3, 0.1]),                               # 1 colchón
         wavetable([1.0, 0.0, 0.3, 0.0, 0.0, 0.2]),                # 2 la carga (madera hueca)
         wavetable([1.0, 0.5, 0.18, 0.06])]                        # 3 flauta (la resina; por encima de los pinos; el centro del mapa)
I_CANA, I_VOZ, I_OCT, I_CM = DS.I_CANA, DS.I_VOZ, DS.I_OCT, DS.I_CM
I_FLAUTA = DS.I_FLAUTA
I_TIRA = dict(I_FLAUTA, drop=[-2.0, -1.6, -1.2, -0.8, -0.4])                  # la nota que tira: se estira hasta su altura
I_CARGA = {'vol': [13, 9, 6, 4, 3, 2], 'sus': 1, 'duty': 2}
I_SIERRA = {'vol': [12, 14, 14, 13, 13, 12], 'sus': 12, 'vib': (14, 0.16, 5.4), 'drop': [-0.6, -0.3]}
HAT, HAT_F, CRASH = PT.HAT, PT.HAT_F, PT.CRASH
VOZ = ('lead', 'flauta', 'dos')                                               # (la melodía, la cante quien la cante)
SIERRA = (0, 1, 3, 6, 10, 13, 15)


class Rig(DS.Rig):
    def __init__(self, sg):
        super().__init__(sg)
        for k in ('carga', 'dos', 'resp'): self.Cn[k] = F.Chan(len(self.Cn['lead'].f))
        self.NZ['hoja'] = F.Noise(len(self.Cn['lead'].f)); self.NZ['hoja'].exact = True

    def roza(self, b, st, n, d): return self.rub(b, st, n, d, VOZ)

    def hoja(self, b, st, pasos, tope, ida=True):
        """una pasada de la sierra: ruido con dientes, que sube de tono al tirar y baja al empujar"""
        n = pasos * TRACKS[self.sg.track]['frames']
        self.NZ['hoja'].hit(self.sg.t(b, st), [int(round((5 - 2 * i / n) if ida else (3 + 2 * i / n))) for i in range(n)],
                            [max(0, int(round(tope * np.sin(np.pi * (i + 0.5) / n) ** 0.7 * (1.0 if i % 4 < 2 else 0.45)))) for i in range(n)])


def carga(sg, R, b):
    """EL ACENTO: donde la melodía descansa 4 semicorcheas o más, la rama suelta su carga: cuatro notas del acorde que caen
    (de arriba abajo, de una en una) y un golpe sordo en la nieve"""
    ms = [m for m in sg.mel if m[0] == b]
    if not ms: return
    fin = ms[-1][1] + ms[-1][3]
    if 16 - fin < 3: return
    ac = [p for p in range(90, 60, -1) if p % 12 in sg.tones(b, min(fin, 15))]
    for i in range(min(4, 16 - fin)):
        if not R.roza(b, fin + i, ac[2 * i], 1): R.chip('carga', b, fin + i, ac[2 * i], 1, I_CARGA, q=q_n163, release=3)
    if fin + 4 < 16: R.gm('tronco', P_TOM, b, fin + 4, 41, 2, 74)


def canta(sg, R, v, b, tag, var, k):
    mapa = sg.INTRO == 0
    for bb, st, n, d in [m for m in sg.mel if m[0] == b]:
        if tag == 'R' or (tag == 'B' and mapa):
            R.chip('flauta', b, st, n, d, I_TIRA if tag == 'R' and n % 12 != 4 else I_FLAUTA, q=q_n163, gate=0.96, release=4)
        elif tag == 'S' and k in (2, 4, 6): R.chip('dos', b, st, n, d, I_SIERRA, q=q_saw, release=2)      # el otro leñador
        elif v == 'A':
            R.gm('lead', P_VIOLIN, b, st, n, d, 106 if tag in 'SC' else 98, gate=0.97)
            R.chip('lead', b, st, n, d, I_CANA, q=q_n163, release=2)
        else: R.chip('lead', b, st, n, d, I_VOZ, release=2)
        if 'dbl' in var: R.chip('dbl', b, st, n, d, I_OCT, release=2)          # (una sola altura en toda la parte)


def contesta(sg, R, b):
    """A'': donde la melodía descansa, el segundo leñador baja por el acorde con el final del ritmo de la sierra (10 · 13 · 15)"""
    if any(m[0] == b and m[1] + m[3] > 10 for m in sg.mel): return
    ac = [p for p in range(66, 46, -1) if p % 12 in sg.tones(b, 10)]
    for (st, d), n in zip(((10, 3), (13, 2), (15, 1)), ac):
        if not R.roza(b, st, n, d): R.chip('resp', b, st, n, d, I_SIERRA, q=q_saw, release=2)


def acerca(sg, R, b, st, d):
    """la nota del bajo que lleva por grado a la raíz del compás siguiente"""
    g = grave((sg.chords[b] if b < sg.NB else sg.chords[sg.INTRO])[0][0])
    ac = sg.tones(b, st)
    ap = [p for p in (g - 2, g + 2, g - 1, g + 1, g - 3, g + 3) if (p % 12 in ac or p % 12 in ESCALA and
          not {(p + 1) % 12, (p - 1) % 12} & ac) and not R.roza(b, st, p, d)]
    return ap[0] if ap else grave(sg.chord(b, st)[0])


def salterio(sg, R, b, pasos, vel, k='salt', lo=56):
    """las cuerdas golpeadas: notas del acorde, de ida y de vuelta (0 1 2 1 0…), como la hoja"""
    for i, st in enumerate(pasos):
        vs = voces(sg.chord(b, st), lo, 5)
        n = vs[(0, 2, 4, 3, 1, 2, 4, 3)[i % 8] % len(vs)]
        d = (pasos[i + 1] if i + 1 < len(pasos) else 16) - st
        if not R.roza(b, st, n, d): R.gm(k, P_SALTERIO, b, st, n, min(d, 4), vel if st in (0, 6) else vel - 14, gate=0.95)


def pizzicato(sg, R, b, pasos, vel, cuantas=3):
    for st in pasos:
        for n in voces(sg.chord(b, st), 58)[:cuantas]:
            if not R.roza(b, st, n, 2): R.gm('pizz', P_PIZZ, b, st, n, 2, vel, gate=0.8)


def arregla_nivel(sg, R, v):
    for b in range(1, sg.NB + 1): canta(sg, R, v, b, sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1])
    prev = 57
    for b in range(1, sg.NB + 1):
        tag, var, k, L = sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1], sg.slen[b - 1]
        ult = k == L
        r, r2 = sg.chord(b, 0)[0], sg.chord(b, 10)[0]
        t = lambda st: sg.t(b, st)
        bj = lambda st, n, d, gate=0.9: PT.bajo(R, b, st, n, d, gate)
        cae = tag == 'S' and ult                                               # (el tronco cae y se para todo)
        # ── EL BAJO: se apoya en 0, y cae otra vez en el 10, cuando la melodía se suelta ──
        if cae: bj(0, grave(r), 6, 0.97); bj(8, grave(r), 3)
        elif tag == 'R' or (tag == 'intro' and k <= 2):
            bj(0, grave(r), 10, 0.97); bj(10, grave(r2) if r2 != r else grave(r + 7), 6, 0.97)
        elif tag == 'S':
            for st, d in ((0, 2), (3, 2), (6, 3), (10, 2)): bj(st, grave(r) + (12 if st in (3, 10) else 0), d, 0.85)
            bj(13, acerca(sg, R, b, 13, 3), 3)
        else:
            bj(0, grave(r), 5)
            if tag == 'C': bj(5, grave(r) + 12, 1)
            bj(6, grave(r + 7), 3); bj(10, grave(r2), 3); bj(13, acerca(sg, R, b, 13, 3), 3)
        # ── LAS CUERDAS GOLPEADAS y el pizzicato ──
        if tag == 'intro': salterio(sg, R, b, SIERRA, 94)
        elif tag == 'A': salterio(sg, R, b, SIERRA, 84); pizzicato(sg, R, b, (2, 8, 12) if var else (8, 12), 74, 2)
        elif tag == 'S' and not cae: pizzicato(sg, R, b, SIERRA, 88)
        elif tag == 'C': salterio(sg, R, b, tuple(range(0, 16, 2)), 86); pizzicato(sg, R, b, (3, 8, 11, 14), 84)
        elif tag == 'R': salterio(sg, R, b, (0, 6, 10) if k < 5 else SIERRA, 72)
        elif tag == 'B': salterio(sg, R, b, (0, 3, 6, 8, 11, 14), 76)
        if 'pad' in var: DS.colchon(sg, R, b)
        if 'cm' in var: prev = DS.contracanto(sg, R, b, prev)
        if 'dos' in var: contesta(sg, R, b)
        elif tag != 'S': carga(sg, R, b)
        # ── LA HOJA: va y viene ──
        if tag == 'intro' or (tag == 'S' and not cae):
            R.hoja(b, 0, 7, 11 if tag == 'S' else 9, True); R.hoja(b, 8, 7, 11 if tag == 'S' else 9, False)
        elif tag == 'A' and k % 2 == 1: R.hoja(b, 0, 6, 5, True); R.hoja(b, 10, 6, 5, False)
        elif tag == 'R' and k % 2 == 0: R.hoja(b, 0, 14, 4, k % 4 == 2)
        elif tag in 'BC' and ult: R.hoja(b, 6, 10, 6, True)
        # ── LA BATERÍA: el bombo cae en 0 · 6 · 10, caja en 2 y 4, y la caja china lleva el ritmo de la sierra ──
        lleno = tag == 'C'
        for st in range(16):
            if tag == 'intro':
                if st in SIERRA: R.dr('madera', b, st, WOOD_L if st in (0, 6) else WOOD_H, 86 if st in (0, 6) else 70)
                if k >= 2 and st in (0, 10): R.kick(b, st, 0.85)
                if k >= 3 and st % 2 == 0: R.NZ['hat'].hit(t(st), 1, HAT_F)
                if ult and st >= 11: R.snare(b, st, 0.35 + 0.11 * (st - 11))
                continue
            if cae:
                if st == 0: R.kick(b, 0, 0.8)
                if st < 7: R.snare(b, st, 0.25 + 0.09 * st)
                if st == 8:                                                    # ¡paf!
                    R.kick(b, 8, 1.1); R.snare(b, 8, 1.0); R.NZ['crash'].hit(t(8), 7, CRASH); R.gm('taiko', P_TAIKO, b, 8, 40, 4, 116)
                    R.gm('tronco', P_TOM, b, 8, 38, 4, 112)
                continue
            if tag == 'R':                                                     # (la resina: solo un pulso de madera y el bombo)
                if st == 0 or (st == 10 and k > 4): R.kick(b, st, 0.65)
                if st in ((6, 13) if k < 5 else (3, 6, 13)): R.dr('madera', b, st, WOOD_L, 62)
                if k > 4 and st % 4 == 2: R.NZ['hat'].hit(t(st), 1, HAT_F)
                if ult and st >= 8: R.snare(b, st, 0.2 + 0.09 * (st - 8))
                continue
            if tag == 'S':
                if st in (0, 6, 10): R.kick(b, st, 1.0 if st == 0 else 0.85)
                if st in (4, 12): R.snare(b, st, 0.95)
                if st in SIERRA: R.dr('madera', b, st, WOOD_H if k % 2 else WOOD_L, 88)
                if st in (0, 8): R.gm('taiko', P_TAIKO, b, st, 40, 3, 100 if st == 0 else 84)
                R.NZ['hat'].hit(t(st), 1, HAT if st % 4 == 2 else HAT_F)
                if st == 0 and k in (1, 7): R.NZ['crash'].hit(t(0), 3, CRASH)
                continue
            if st in (0, 6, 10): R.kick(b, st, (1.0, 0.7, 0.95)[(0, 6, 10).index(st)])
            if lleno and st == 13: R.kick(b, st, 0.65)
            if st in (4, 12): R.snare(b, st, 0.95 if lleno else 0.8)
            if st in (7, 15) and not ult: R.snare(b, st, 0.28)
            if st in SIERRA and tag != 'B': R.dr('madera', b, st, WOOD_L if st in (0, 6) else WOOD_H, 72 if st in (3, 13) else 60)
            if tag == 'B' and st in (3, 11): R.dr('madera', b, st, RIM, 66)
            if lleno and st == 10 and k % 2 == 1: R.gm('taiko', P_TAIKO, b, st, 40 + (r2 - 40) % 12, 3, 92)
            R.NZ['hat'].hit(t(st), 1 if lleno else 2, HAT if st % 4 == 2 else HAT_F if st % 2 == 0 or lleno else [1])
            if st == 0 and (k == 1 or (k == 5 and 'dbl' in var)): R.NZ['crash'].hit(t(0), 3, CRASH)
            if ult and st >= 13: R.snare(b, st, 0.5 + 0.12 * (st - 13))


def arregla_mapa(sg, R, v):
    for b in range(1, sg.NB + 1): canta(sg, R, v, b, sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1])
    for b in range(1, sg.NB + 1):
        tag, var, k, seg = sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1], sg.sidx[b - 1]
        r, r2 = sg.chord(b, 0)[0], sg.chord(b, 10)[0]
        PT.bajo(R, b, 0, grave(r), 6, 0.97)
        PT.bajo(R, b, 6, grave(r + 7) if r2 == r else grave(r), 4 if r2 == r else 2)
        PT.bajo(R, b, 10 if r2 == r else 8, grave(r2), 6 if r2 == r else 8, 0.97)
        salterio(sg, R, b, (SIERRA, (0, 4, 6, 10, 14), (0, 2, 4, 6, 8, 10, 12, 14))[seg], 78 if tag == 'A' else 64)
        if 'pad' in var: DS.colchon(sg, R, b)
        carga(sg, R, b)
        if k in (4, 8): R.hoja(b, 4, 12, 4, k == 4)                            # (la serrería, muy lejos)
        R.kick(b, 0, 0.6)
        if k % 2 == 0: R.kick(b, 10, 0.45)
        if tag == 'A':
            for st in SIERRA if seg == 2 else (6, 13): R.dr('madera', b, st, WOOD_L if st in (0, 6) else WOOD_H, 54)
        else: R.dr('madera', b, 12, RIM, 50)


# ══ LA MEZCLA ════════════════════════════════════════════════════════════════════════════════════════════════════
LV = {
    'flappy_taiga': {'lead': 0, 'flauta': 0, 'dos': 0, 'resp': -5, 'dbl': -8, 'cm': -5, 'bass': 2, 'salt': -6.5, 'pizz': -6.5, 'pad': -5, 'carga': -6,
                     'kick': 3.5, 'snare': 5, 'hat': -9, 'crash': -7, 'hoja': -9, 'madera': -7, 'taiko': -3, 'tronco': -5},
    'map_flappy_taiga': {'lead': 0, 'flauta': 0, 'bass': -1, 'salt': -7, 'pad': -5, 'carga': -7, 'kick': 1, 'hoja': -15, 'madera': -14, 'tronco': -10},
}
NIVEL_PARTE = {'R': 0.8}
BATERIA = ('kick', 'snare', 'hat', 'crash', 'hoja', 'madera', 'taiko', 'tronco')
SIN_COLA = ('lead', 'pizz')
SIN_ALTURA = ('taiko', 'tronco')                                              # (golpes: no cuentan como notas)
LADO = {'salt': -0.3, 'pizz': 0.3, 'carga': 0.4, 'madera': -0.35, 'hat': 0.25, 'cm': -0.2, 'hoja': 0.2, 'dos': 0.12, 'resp': 0.25, 'tronco': 0.3}


def construye(track, v):
    from scipy.signal import butter, sosfilt
    spec = TRACKS[track]
    s16 = 60 * SR // spec['bpm'] // 4
    assert s16 * spec['bpm'] * 4 == 60 * SR and s16 % spec['frames'] == 0
    F.FRAME_S = s16 // spec['frames']; F.FPS = SR / F.FRAME_S
    sg = cancion(track, v); R = Rig(sg)
    (arregla_mapa if track.startswith('map') else arregla_nivel)(sg, R, v)
    n, at = sg.NB * 16 * s16, sg.INTRO * 16 * s16
    L = n + 3 * SR
    cut = lambda x: x[:L] - x[0]
    onda = lambda *ks: sum(cut(F.render_wave(R.Cn[k], ONDAS) * 0.0075) for k in ks)
    pulso = lambda k: cut(F.pulse_dac(F.render_pulse(R.Cn[k])))
    sierra = lambda k: cut(F.render_saw(R.Cn[k]) * 0.0035)
    cero = F.tnd_dac(np.full(R.NS, 64 / 22638.0))
    ruido = lambda k: cut(F.tnd_dac(R.NZ[k].render() / 22638.0 * 12))
    X, adv = {}, {}
    for d in (R.G, R.D):
        for k, r in d.items(): X[k], adv[k] = PT.gm_a_tiempo(r, L, at / SR, n, k in SIN_COLA)
    X['lead'] = X['lead'] / GN.rms_on(X['lead']) + 0.6 * onda('lead') / GN.rms_on(onda('lead')) if v == 'A' else pulso('lead')
    X.update(flauta=GN.delay(onda('flauta'), 3 * s16 / SR, 0.24, 3, 3000), dos=sierra('dos'), resp=sierra('resp'), dbl=pulso('dbl'), cm=onda('cm'),
             carga=GN.delay(onda('carga'), 2 * s16 / SR, 0.3, 2, 2500), pad=onda('pad1', 'pad2', 'pad3'),
             bass=cut(F.tnd_dac(F.render_tri(R.Cn['bass']) / 8227.0)), kick=cut(F.tnd_dac((R.dk + 64) / 22638.0) - cero),
             snare=cut(F.tnd_dac((R.sn + 64) / 22638.0) - cero) + ruido('snare'), hat=ruido('hat'), crash=ruido('crash'), hoja=ruido('hoja'))
    hp = butter(2, 30, btype='high', fs=SR, output='sos')
    X = {k: GN.fold(sosfilt(hp, x), n, at) for k, x in X.items() if np.abs(x).max() > 1e-9}
    # el salterio, sin filo (que no tape la voz): el filtro va DESPUÉS de coser y dando la vuelta al bucle (lección del Desierto)
    suave = butter(1, 2400, btype='low', fs=SR, output='sos')
    vuelta_ = sosfilt(suave, np.concatenate([X['salt'][n - SR:], X['salt'][at:]]))[SR:]
    X['salt'] = np.concatenate([sosfilt(suave, X['salt'][:at]), vuelta_]) if at else vuelta_
    g = GN.level(X, {k: LV[track][k] for k in X}, 'lead')
    env, bar = np.ones(n), 16 * s16                                            # la resina, más bajo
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
          f'{(n - at) / SR:.3f} s ({at} + {n - at} muestras)')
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
    # los retardos: la nota entra siendo del acorde, el acorde cambia debajo (golpe 8), y tiene que bajar por grado
    ret = [(m, x) for m, x in zip(sg.mel, sg.mel[1:]) if m[1] < 8 < m[1] + m[3] and m[2] % 12 in sg.tones(m[0], m[1]) and m[2] % 12 not in sg.tones(m[0], 8)]
    print(f'  retardos (cuelgan sobre el cambio de acorde): {len(ret)}; que NO caen por grado: {[(m[0], nm(m[2]), nm(x[2])) for m, x in ret if not 1 <= m[2] - x[2] <= 2] or "ninguno"}')
    for a, b0 in enumerate(sg.starts):
        m = [x for x in sg.mel if sg.sidx[x[0] - 1] == a]
        if m: print(f'    {sg.tag[b0 - 1]:5s} c{b0:<3d} ' + ' '.join(f'{k} {x:.0f}' for k, x in PT.cuentas(sg, m).items()))
    acomp = [k for k in R.notes if k not in VOZ + ('dbl',) + SIN_ALTURA]
    for k in acomp:
        # (se perdona el choque de dos notas que son las dos del acorde: es el acorde)
        cl = [c for c in J.clashes(sg, sg.mel, R.notes[k]) if not all(x in {nm(o * 12 + p) for o in range(1, 9) for p in sg.tones(c[0], c[1])} for x in c[2:])]
        print(f'  choques melodía / {k}: {cl[:8] or 0}')
    print('  acompañamiento fuera del acorde:', [(k, int(a // 16) + 1, a % 16, nm(m)) for k in acomp if k != 'bass' for a, b, m in R.notes[k]
          if m % 12 not in sg.tones(int(a // 16) + 1, a % 16)] or 'ninguno')
    print('  el bajo, apoyado (0 · 6 · 8 · 10) fuera de raíz / 5ª:', [(int(a // 16) + 1, a % 16, nm(m)) for a, b, m in R.notes['bass'] if a % 16 < 13
          and (m - sg.chord(int(a // 16) + 1, a % 16)[0]) % 12 not in (0, 7)] or 'ninguno')
    bj = sorted(R.notes['bass'])
    cn = lambda c: J.NAMES[c[0]] + NOMBRE[c[1]]
    for b in [s for s in sg.starts if s > sg.INTRO + 1] + [sg.NB + 1]:
        d = b if b <= sg.NB else sg.INTRO + 1
        ult = [m for m in sg.mel if m[0] <= b - 1][-1]; pri = [m for m in sg.mel if m[0] >= d][0]
        b1 = [x for x in bj if x[0] < (b - 1) * 16][-1][2]; b2 = [x for x in bj if x[0] >= (d - 1) * 16][0][2]
        print(f'    {"COSTURA" if b > sg.NB else "cambio "} c{b - 1}→c{d}: {cn(sg.chords[b - 2][1])} → {cn(sg.chords[d - 1][0])} · melodía {nm(ult[2])} → {nm(pri[2])} '
              f'({pri[2] - ult[2]:+d}) · bajo {nm(b1)} → {nm(b2)} ({b2 - b1:+d})')
    db = lambda x: 10 * np.log10(np.mean(x ** 2) + 1e-12)
    bar = 16 * 60 * SR // sg.bpm // 4
    tr = [(sg.tag[b - 1], (b - 1) * bar, (b - 1 + sg.slen[b - 1]) * bar) for b in sg.starts]
    ref = db(y[tr[1 if at else 0][1]:tr[1 if at else 0][2]])
    print('  sonoridad vs la 1ª A (dB): ' + ' · '.join(f'{t} {db(y[a:b]) - ref:+.1f}' for t, a, b in tr))
    for lo, hi in ((300, 4000), (1000, 5000)):
        f = butter(2, (lo, hi), btype='band', fs=SR, output='sos')
        vz = sosfilt(f, sum(X[k] * g[k] for k in VOZ + ('dbl',) if k in X)); ac = sosfilt(f, sum(X[k] * g[k] for k in X if k not in VOZ + BATERIA + ('dbl',)))
        print(f'  la voz sobre el acompañamiento con notas, {lo}-{hi} Hz (dB): ' + ' · '.join(f'{t} {db(vz[a:b]) - db(ac[a:b]):+.1f}' for t, a, b in tr if a >= at))
    print(f'  acentos (cargas): {len({int(q[0] // 16) for q in R.notes["carga"]})} compases')
    if at:
        ov, quien, media = J.attack_overlap(sg)
        print(f'  golpes de la frase A en común: máx. {100 * ov:.0f} % ({quien}), media {100 * media:.0f} %')
        for k, (mod, tr_) in {'flappy_pantano': (PT, 'flappy_pantano'), 'flappy_desierto': (DS, 'flappy_desierto')}.items():
            o = mod.cancion(tr_, 'B'); a0, a1 = sg.starts[1], o.starts[1]
            mios, suyos = ({(b - a, st) for b, st, _, _ in s.mel if a <= b < a + 7} for s, a in ((sg, a0), (o, a1)))
            print(f'    con {k}: {100 * len(mios & suyos) / len(mios):.0f} %')
    print('  series de 7 intervalos en común con otras pistas:', {k: x for k, x in PT.parecidos(sg, track).items() if 'taiga' not in k} or 'ninguna')


LEEME = '''MUSICA DE LA TAIGA (zona 4 de la campana Flappy). NO se ha escuchado: solo numeros.

flappy_taiga "Mira Arriba" (los niveles) · map_flappy_taiga "Nieve Honda" (el mapa) ·
pinechopper_boss "¡Arbol Va!" (el jefe, el Talapinos; tools/music/talapinos.py)
A = violin popular.   B = la misma composicion con la voz de consola (INSTALADA).   El jefe, una sola version.

  <pista>_<variante>.ogg          intro (si tiene) + el bucle dos veces
  <pista>_<variante>_costura.ogg  los ultimos 8 s del bucle y los primeros 8 s, dos veces (con 1 s de silencio en medio)

Partes del nivel (minuto de la previa): intro 0:00 / A 0:06.9 / A' 0:20.6 / S la serreria, dos que se contestan 0:34.3
(el tronco cae 0:47.1) / C estribillo 0:48.0 / R la resina 1:01.7 (se suelta 1:12.0) / B por encima de los pinos 1:15.4
(la llamada en 1:27.4) / A'' 1:29.1 / C' 1:42.9 / vuelta 1:56.6
Partes del mapa: A 0:00 / B 0:21.3 (la llamada en 0:29.3) / A' 0:42.7 / vuelta 1:04.0
Partes del jefe: intro 0:00 / A 0:13.1 / A2 0:26.1 / T los troncos 0:39.2 / V la sierra cruza y vuelve 0:52.2 /
J la nieve en la caldera 1:05.3 / P el paraguas 1:18.4 / C estribillo 1:31.4 / C2 1:44.5 / R 1:57.6 / vuelta 2:10.6

Si algo suena raro, basta con decir el minuto. Para instalar la otra variante:
  INSTALL=1 TAIGA=A MAPA_TAIGA=A ~/.venvs/fm-music/bin/python tools/music/taiga.py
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
