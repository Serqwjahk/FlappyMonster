#!/usr/bin/env python3
# tools/music/tundra.py
# La música de la TUNDRA, la zona 5 de la campaña Flappy. Dos pistas del mismo mundo y con el mismo gancho (el tema del
# jefe, el Rompehielos, está en rompehielos.py):
#
#   flappy_tundra      "Que No Te Vean"    — los NIVELES: Si♭ menor, 125 BPM, intro 4 + bucle de 56 compases (7,68 + 107,52 s)
#   map_flappy_tundra  "Noche de Aurora"   — el MAPA: Si♭ menor, 84 BPM, A · B · A' = 24 compases = 68,57 s, un archivo
#
# Hecha desde el principio como las v2 del Desierto y de la Taiga (veredicto del usuario, 2026-12-23: «Todo ok»): manda la CANCIÓN, y lo
#   del sitio es color.
#
# EL GANCHO (2 compases): FA – Re♭ Mi♭ Fa SI♭—— | La♭ Fa Sol♭ Fa RE♭——. Se asoma abajo, vuelve y salta a la nota larga, adelantada media parte;
#   y baja por grados a esconderse. Vuelve en los compases 1, 3, 5 y 7 de cada frase, con la rueda de quintas de debajo:
#   Si♭m7 · Si♭m7 · Mi♭m7 · La♭7 · Re♭ · Sol♭ · Mi♭m · Fa7 (pregunta) o Mi♭m-Fa7 · Si♭m (cierre).
# LO DEL SITIO, en el acompañamiento: el piano eléctrico de cristal sube y baja por el acorde como el foco que barre; las castañuelas son
#   el hielo que cruje (y los dientes que castañetean al final de cada frase); un triángulo; el haz (un ruido que pasa); y el acento, EL
#   DESTELLO: donde la melodía descansa, la luz da en el hielo (raíz, 5ª y 8ª que suben, con eco).
#
# Forma del nivel (56 compases):
#   intro  el foco barre · A el gancho (acaba en pregunta, en Fa7) · A' (cierra, y dos notas suben al estribillo)
#   C      EL ESTRIBILLO, la aurora se abre: Re♭ mayor (Re♭ · La♭ · Si♭m · Sol♭); la misma figura, cada vez más arriba
#   S      EL FOCO TE BUSCA: de puntillas en negras, y quieto; el GIRO OSCURO (Do♭, el ♭II), Fa7, y todo contiene el aliento
#   N      LA AURORA QUIETA: el Fa7 no va a Si♭m sino a Sol♭; casi sin batería, la flauta (el centro del mapa); LA LLAMADA (La♭-Re♭-Fa-La♭), una vez
#   A''    el gancho con contracanto · C' el estribillo con todo; su último compás baja por Fa7 hasta un paso del Fa del bucle
# El mapa es la misma canción en calma, con la aurora quieta del nivel en medio.
# La voz es el pulso del 2A03 (la variante "chip", la que el usuario ha elegido en todas las zonas).
# NO se ha escuchado: solo números y la partitura.
#
#   ~/.venvs/fm-music/bin/python tools/music/tundra.py [flappy_tundra map_flappy_tundra]
#                          previas en FlappyMonster_pruebas/tundra_musica/ (+ LEEME.txt)
#   REPORT=1 …             solo números
#   INSTALL=1 …            además escribe assets/music/ y tools/music/mid/
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import famicom as F
from famicom import SR, wavetable, q_n163
import gloomy_nes as GN
import jungla_nes as J
import pantano as PT
import desierto as DS
import worlds_nes as W

nm, voces, grave = J.nm, PT.voces, PT.grave
CAL = {'': (0, 4, 7), 'm': (0, 3, 7), 'm7': (0, 3, 7, 10), '7': (0, 4, 7, 10)}
NOMBRE = {q: k for k, q in CAL.items()}
ESCALA = {10, 0, 1, 3, 5, 6, 8}               # Si♭ menor natural (el La natural y el Do♭ solo entran con su acorde)
PRUEBAS = os.path.join(os.environ.get('FM_PRUEBAS', os.path.expanduser('~/FlappyMonster_pruebas')), 'tundra_musica')
F.PATHS.update({'flappy_tundra': 'flappy/flappy_tundra', 'map_flappy_tundra': 'map/map_flappy_tundra'})


def CH(txt):
    """'Bbm7 Ebm|F7' → acordes por compás, uno o dos (el segundo entra en el golpe 8)"""
    def uno(t):
        r = t[:2] if t[1:2] == 'b' else t[:1]
        return (W._PC[r[0]] - len(r) + 1) % 12, CAL[t[len(r):]]
    return [tuple(uno(x) for x in t.split('|')) if '|' in t else uno(t) for t in txt.split()]


# ══ LA COMPOSICIÓN: "semicorchea:nota/duración" ══════════════════════════════════════════════════════════════════
A = ["0:F5/4 4:Db5/2 6:Eb5/2 8:F5/2 10:Bb5/6",
     "0:Ab5/2 2:F5/2 4:Gb5/2 6:F5/2 8:Db5/5",
     "0:Gb5/4 4:Eb5/2 6:F5/2 8:Gb5/2 10:Bb5/6",
     "0:Gb5/2 2:Eb5/2 4:F5/2 6:Eb5/2 8:C5/5",
     "0:F5/4 4:Db5/2 6:Eb5/2 8:F5/2 10:Ab5/6",
     "0:Bb5/2 2:Gb5/2 4:Ab5/2 6:Gb5/2 8:Db5/5",
     "0:Gb5/4 4:Eb5/2 6:F5/2 8:Gb5/2 10:Bb5/6",
     "0:A5/2 2:Bb5/2 4:A5/4 8:F5/5"]
A_CH = "Bbm7 Bbm7 Ebm7 Ab7 Db Gb Ebm F7"
A1 = A[:6] + ["0:Gb5/4 4:F5/2 6:Eb5/2 8:F5/4 12:A5/4",
              "0:Bb5/9 12:F5/2 14:Gb5/2"]                                    # (y sube al La♭ del estribillo)
A1_CH = "Bbm7 Bbm7 Ebm7 Ab7 Db Gb Ebm|F7 Bbm"
C = ["0:Ab5/4 4:Db6/2 6:Eb6/2 8:F6/6 14:Eb6/2",
     "0:Eb6/6 6:Db6/2 8:C6/7",
     "0:Bb5/4 4:C6/2 6:Db6/2 8:F6/6 14:Eb6/2",
     "0:Db6/6 6:Eb6/2 8:Db6/2 10:Bb5/5",
     "0:Ab5/4 4:Db6/2 6:Eb6/2 8:F6/6 14:Eb6/2",
     "0:Eb6/6 6:Db6/2 8:C6/4 12:Eb6/4",
     "0:Eb6/2 2:Db6/2 4:Bb5/4 8:A5/4 12:C6/4",
     "0:Bb5/12"]
C_CH = "Db Ab Bbm Gb Db Ab Ebm7|F7 Bbm"
C1 = C[:7] + ["0:Bb5/7 8:C6/2 10:A5/2 12:F5/2 14:Eb5/2"]                    # (la vuelta: a un paso del Fa)
C1_CH = "Db Ab Bbm Gb Db Ab Ebm7|F7 Bbm|F7"
S = ["0:Bb4/2 4:C5/2 8:Db5/2 10:Eb5/2 12:F5/4",
     "0:Gb5/6 6:F5/2 8:Eb5/5",
     "0:Bb4/2 4:C5/2 8:Db5/2 10:Eb5/2 12:F5/4",
     "0:Gb5/6 6:Ab5/2 8:Bb5/5",
     "0:Eb5/2 4:F5/2 8:Gb5/2 10:Ab5/2 12:Bb5/4",
     "0:Cb6/6 6:Db6/2 8:Eb6/5",
     "0:Eb6/4 4:C6/4 8:A5/4 12:C6/4",
     "0:A5/2 2:Bb5/2 4:A5/4 8:F5/4"]
S_CH = "Bbm Ebm Bbm Gb Ebm Cb F7 F7"                                          # (Do♭: el giro oscuro)
N = ["0:Db5/4 4:Gb5/4 8:Bb5/8",
     "0:Ab5/6 6:Gb5/2 8:F5/7",
     "0:C5/4 4:Eb5/4 8:Ab5/8",
     "0:F5/6 6:Eb5/2 8:Db5/7",
     "0:Db5/4 4:Gb5/4 8:Bb5/8",
     "0:Ab4/4 4:Db5/4 8:F5/4 12:Ab5/4",                                      # LA LLAMADA
     "0:Gb5/6 6:F5/2 8:Eb5/4 12:C5/4",
     "0:Db5/7 8:C5/4 12:Eb5/4"]
N_CH = "Gb Db Ab Bbm Gb Db Ebm|Ab7 Db|F7"

# El mapa: la misma canción, en calma
MA = ["0:F5/4 4:Db5/2 6:Eb5/2 8:F5/4 12:Bb5/4",
      "0:Ab5/2 2:F5/2 4:Gb5/2 6:F5/2 8:Db5/5",
      "0:Gb5/4 4:Eb5/2 6:F5/2 8:Gb5/4 12:Bb5/4",
      "0:Gb5/2 2:Eb5/2 4:F5/2 6:Eb5/2 8:C5/5",
      "0:F5/4 4:Db5/2 6:Eb5/2 8:F5/4 12:Ab5/4",
      "0:Bb5/2 2:Gb5/2 4:Ab5/2 6:Gb5/2 8:Db5/5",
      "0:Gb5/4 4:Eb5/4 8:Gb5/4 12:Bb5/4",
      "0:A5/6 6:Bb5/2 8:A5/5"]
MA_CH = "Bbm7 Bbm7 Ebm7 Ab7 Db Gb Ebm F7"
MA1 = MA[:6] + ["0:Gb5/4 4:Eb5/4 8:F5/4 12:C5/4", "0:Db5/2 2:C5/2 4:Bb4/8"]
MA1_CH = "Bbm7 Bbm7 Ebm7 Ab7 Db Gb Ebm|F7 Bbm"
MB = N[:6] + ["0:Gb5/6 6:Ab5/2 8:Gb5/4 12:Eb5/4", "0:F5/6 6:Eb5/2 8:C5/5"]                 # el giro oscuro, y la vuelta
MB_CH = "Gb Db Ab Bbm Gb Db Cb F7"

VAR = {'B': 'chip'}
# frames = frames del driver por semicorchea (justos: 125 BPM = 5292 muestras = 7 × 756; 84 BPM = 7875 = 9 × 875)
TRACKS = {
    'flappy_tundra': dict(bpm=125, frames=7, intro=4, title='Que No Te Vean', lufs=-11.0, secs=lambda v: [
        ('intro', "Bbm Bbm Gb F7", [''] * 4, 16, ''), ('A', A_CH, A, 16, ''), ('A', A1_CH, A1, 16, 'pad'),
        ('C', C_CH, C, 16, 'pad'), ('S', S_CH, S, 16, ''), ('N', N_CH, N, 16, 'pad'),
        ('A', A1_CH, A1, 16, 'pad cm'), ('C', C1_CH, C1, 16, 'pad dbl')]),
    'map_flappy_tundra': dict(bpm=84, frames=9, intro=0, title='Noche de Aurora', lufs=-11.5, secs=lambda v: [
        ('A', MA_CH, MA, 16, ''), ('N', MB_CH, MB, 16, 'pad'), ('A', MA1_CH, MA1, 16, 'pad')]),
}
for k, t in TRACKS.items(): J.TRACKS[k] = dict(t, scale=ESCALA, tonic=(10, CAL['m']))


def cancion(track, v):
    antes, J.CH = J.CH, CH                                                    # (J.Song lee los acordes con J.CH)
    try: sg = J.Song(track, v)
    finally: J.CH = antes
    sg.INTRO = TRACKS[track]['intro']
    return sg


# ══ INSTRUMENTOS ═════════════════════════════════════════════════════════════════════════════════════════════════
P_CRISTAL, P_PIZZ, P_TREM, P_TAIKO = 5, 45, 44, 116                            # (5 = piano eléctrico FM: frío, de cristal)
RIM, SHAKER, TRI_M, TRI_O, CASTA = 37, 82, 80, 81, 85
ONDAS = [wavetable([1.0, 0.1, 0.45, 0.06, 0.2, 0.03, 0.1]),       # 0 contracanto
         wavetable([1.0, 0.3, 0.1]),                               # 1 colchón
         wavetable([1.0, 0.0, 0.0, 0.4, 0.0, 0.0, 0.15]),          # 2 destello (cristal)
         wavetable([1.0, 0.5, 0.18, 0.06])]                        # 3 flauta (la aurora quieta)
I_VOZ, I_OCT, I_CM, I_FLAUTA = DS.I_VOZ, DS.I_OCT, DS.I_CM, DS.I_FLAUTA
I_DEST = {'vol': [13, 10, 8, 6, 5, 4, 3, 2], 'sus': 1, 'duty': 2}
HAT, HAT_F, CRASH = PT.HAT, PT.HAT_F, PT.CRASH
VOZ = ('lead', 'flauta')                                                      # (la melodía, la cante quien la cante)
CORCHEAS, NEGRAS = tuple(range(0, 16, 2)), (0, 4, 8, 12)


class Rig(DS.Rig):
    def __init__(self, sg):
        super().__init__(sg)
        self.Cn['dest'] = F.Chan(len(self.Cn['lead'].f))
        for k in ('haz', 'crujido'): self.NZ[k] = F.Noise(len(self.Cn['lead'].f)); self.NZ[k].exact = True

    def roza(self, b, st, n, d): return self.rub(b, st, n, d, VOZ)

    def haz(self, b, st, pasos, tope, ida=True):
        """EL FOCO pasa: un soplo de ruido que se aclara al acercarse (o se apaga al irse)"""
        n = pasos * TRACKS[self.sg.track]['frames']
        self.NZ['haz'].hit(self.sg.t(b, st), [int(round((7 - 4 * i / n) if ida else (3 + 4 * i / n))) for i in range(n)],
                           [max(0, int(round(tope * np.sin(np.pi * (i + 0.5) / n)))) for i in range(n)])

    def cruje(self, b, st, a=1.0):
        """el hielo que se raja: un chasquido metálico (ruido corto) y su astilla"""
        self.NZ['crujido'].hit(self.sg.t(b, st), 2, [int(12 * a), int(7 * a), 0, int(9 * a), int(4 * a), 1], 1)

    def dientes(self, b, st0, vel):
        """castañetean: semicorcheas hasta el final del compás, cada vez más flojas"""
        for i, st in enumerate(range(st0, 16)): self.dr('casta', b, st, CASTA, vel - 5 * i)


def destello(sg, R, b):
    """EL ACENTO: donde la melodía descansa 3 semicorcheas o más, la luz da en el hielo: raíz, 5ª y 8ª que suben, con eco"""
    ms = [m for m in sg.mel if m[0] == b]
    if not ms: return
    fin = ms[-1][1] + ms[-1][3]
    if 16 - fin < 3: return
    r, q = sg.chord(b, fin)
    r = 82 + (r - 82) % 12
    for i, n in enumerate((r, r + 7, r + 12) if r + 12 <= 100 else (r - 12, r - 5, r)):
        if not R.roza(b, fin + i, n, 1): R.chip('dest', b, fin + i, n, 1, I_DEST, q=q_n163, release=4)


def canta(sg, R, b, tag, var):
    for bb, st, n, d in [m for m in sg.mel if m[0] == b]:
        if tag == 'N': R.chip('flauta', b, st, n, d, I_FLAUTA, q=q_n163, gate=0.96, release=4)
        else: R.chip('lead', b, st, n, d, I_VOZ, release=2, gate=0.8 if tag == 'S' and d == 2 else 0.94)      # (de puntillas)
        if 'dbl' in var: R.chip('dbl', b, st, n, d, I_OCT, release=2)          # (una sola altura en toda la parte)


def acerca(sg, R, b, st, d):
    """la nota del bajo que lleva por grado a la raíz del compás siguiente"""
    g = grave((sg.chords[b] if b < sg.NB else sg.chords[sg.INTRO])[0][0])
    ac = sg.tones(b, st)
    ap = [p for p in (g - 2, g + 2, g - 1, g + 1, g - 3, g + 3) if (p % 12 in ac or p % 12 in ESCALA and
          not {(p + 1) % 12, (p - 1) % 12} & ac) and not R.roza(b, st, p, d)]
    return ap[0] if ap else grave(sg.chord(b, st)[0])


def cristal(sg, R, b, pasos, vel, lo=56):
    """el piano de cristal: el acorde sube y baja (0 1 2 3 4 3 2 1), como el foco que barre el hielo"""
    for i, st in enumerate(pasos):
        vs = voces(sg.chord(b, st), lo, 5)
        n = vs[(0, 1, 2, 3, 4, 3, 2, 1)[i % 8]]
        d = (pasos[i + 1] if i + 1 < len(pasos) else 16) - st
        if not R.roza(b, st, n, d): R.gm('cristal', P_CRISTAL, b, st, n, d, vel if st in (0, 8) else vel - 12, gate=0.95)


def pizzicato(sg, R, b, pasos, vel, cuantas=3):
    for st in pasos:
        for n in voces(sg.chord(b, st), 58)[:cuantas]:
            if not R.roza(b, st, n, 2): R.gm('pizz', P_PIZZ, b, st, n, 2, vel, gate=0.8)


def cortina(sg, R, b, vel, lo=58):
    """la aurora: el acorde en trémolo de cuerdas, muy flojo"""
    for h in (0, 8):
        for n in voces(sg.chord(b, h), lo):
            if not R.roza(b, h, n, 8): R.gm('trem', P_TREM, b, h, n, 8, vel, gate=0.98)


def arregla_nivel(sg, R, v):
    for b in range(1, sg.NB + 1): canta(sg, R, b, sg.tag[b - 1], sg.var[b - 1])
    prev = 58
    for b in range(1, sg.NB + 1):
        tag, var, k, L = sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1], sg.slen[b - 1]
        ult = k == L
        r, r2 = sg.chord(b, 0)[0], sg.chord(b, 8)[0]
        t = lambda st: sg.t(b, st)
        bj = lambda st, n, d, gate=0.88: PT.bajo(R, b, st, n, d, gate)
        quieto = tag == 'S' and ult                                            # (todo contiene el aliento)
        lleno = tag == 'C'
        # ── EL BAJO: raíz, la octava en la caja, y se adelanta con el gancho (0 · 4 · 6 · 10); en S, de puntillas ──
        if quieto: bj(0, grave(r), 8, 0.97); bj(8, grave(r) + 12, 4)
        elif tag == 'N' or (tag == 'intro' and k <= 2):
            bj(0, grave(r), 8, 0.97); bj(8, grave(r2) if r2 != r else grave(r + 7), 8, 0.97)
        elif tag == 'S':
            for st, n in ((0, grave(r)), (4, grave(r + 7)), (8, grave(r))): bj(st, n, 2, 0.8)
            bj(12, acerca(sg, R, b, 12, 4), 2, 0.8)
        else:
            bj(0, grave(r), 4); bj(4, grave(r) + 12, 2); bj(6, grave(r), 2)
            if r2 != r: bj(8, grave(r2), 4)
            else: bj(8, grave(r + 7), 2); bj(10, grave(r), 2)
            bj(12, grave(r2) + 12, 2); bj(14, acerca(sg, R, b, 14, 2), 2)
        # ── EL CRISTAL (el foco que barre), el pizzicato y la cortina de la aurora ──
        if tag == 'intro': cristal(sg, R, b, CORCHEAS, 92)
        elif tag == 'A':
            cristal(sg, R, b, CORCHEAS, 82)
            if var: pizzicato(sg, R, b, (4, 12), 70, 2)
        elif lleno:
            cristal(sg, R, b, CORCHEAS, 84); pizzicato(sg, R, b, (2, 6, 10, 14), 78); cortina(sg, R, b, 66)
        elif tag == 'S':
            if not quieto: pizzicato(sg, R, b, NEGRAS, 90)
            if k >= 5: cortina(sg, R, b, 52 + 4 * k)
        elif tag == 'N': cristal(sg, R, b, NEGRAS if k < 5 else CORCHEAS, 72); cortina(sg, R, b, 50)
        if 'pad' in var: DS.colchon(sg, R, b)
        if 'cm' in var: prev = DS.contracanto(sg, R, b, prev)
        if not quieto: destello(sg, R, b)
        # ── EL FOCO y el hielo ──
        if tag == 'intro' and k in (1, 3): R.haz(b, 0, 16, 8, True); R.haz(b + 1, 0, 14, 8, False)
        if tag == 'S' and k % 2 == 1 and k < 7: R.haz(b, 0, 16, 7 + k // 2, True); R.haz(b + 1, 0, 14, 7 + k // 2, False)
        if tag == 'S' and k in (2, 4, 6): R.cruje(b, 0, 0.8); R.cruje(b, 14, 0.5)
        if (tag == 'A' and k in (4, 8)) or (tag == 'intro' and k == 2): R.dientes(b, 13 if tag == 'A' else 12, 82)
        if lleno and ult: R.haz(b, 6, 10, 6, True)
        # ── LA BATERÍA: bombo en 0 · 6 · 10 (donde empuja el gancho), caja en 2 y 4 ──
        for st in range(16):
            if tag == 'intro':
                if st in (0, 10) and k >= 2: R.kick(b, st, 0.85 if st == 0 else 0.6)
                if st in NEGRAS: R.dr('tri', b, st, TRI_O if st == 0 else TRI_M, 74 if st == 0 else 58)
                if k >= 3:
                    if st % 2 == 0: R.NZ['hat'].hit(t(st), 1, HAT_F)
                    if st in (4, 12) and not ult: R.dr('palo', b, st, RIM, 84)
                if ult and st >= 10: R.snare(b, st, 0.3 + 0.1 * (st - 10))
                continue
            if tag == 'N':                                                     # (la aurora: el bombo, un triángulo y poco más)
                if st == 0 or (st == 10 and k > 4): R.kick(b, st, 0.65)
                if st == 8 and k % 2 == 1: R.dr('tri', b, st, TRI_O, 60)
                if st == 12 and k > 4: R.dr('palo', b, st, RIM, 64)
                if k > 4 and st % 4 == 2: R.NZ['hat'].hit(t(st), 1, HAT_F)
                if ult and st >= 8: R.snare(b, st, 0.2 + 0.09 * (st - 8))
                continue
            if quieto:
                if st == 0: R.kick(b, 0, 1.0); R.NZ['crash'].hit(t(0), 5, CRASH); R.gm('taiko', P_TAIKO, b, 0, 41, 4, 104)
                if st in (4, 6): R.kick(b, st, 0.5 if st == 4 else 0.4)          # (el corazón)
                if st in (12, 14): R.kick(b, st, 0.5 if st == 12 else 0.4)
                continue
            if tag == 'S':
                if st in (0, 8): R.kick(b, st, 0.9 if st == 0 else 0.75)
                if st in (4, 12): R.dr('palo', b, st, RIM, 96); R.snare(b, st, 0.35 if k < 5 else 0.6)
                if st in (2, 6, 7, 10, 14, 15) and k % 2 == 1: R.dr('casta', b, st, CASTA, 74 if st % 4 == 2 else 56)
                if st % 2 == 0 and k >= 5: R.NZ['hat'].hit(t(st), 1, HAT_F)
                if st in (0, 8) and k >= 5: R.gm('taiko', P_TAIKO, b, st, 41, 3, 92 if st == 0 else 78)
                if k == 7 and st >= 8: R.snare(b, st, 0.25 + 0.08 * (st - 8))
                continue
            if st in (0, 6, 10): R.kick(b, st, (1.0, 0.7, 0.9)[(0, 6, 10).index(st)])
            if st in (4, 12): R.snare(b, st, 0.95 if lleno else 0.8)
            if st in (7, 15) and not ult: R.snare(b, st, 0.26)
            if st in (2, 14): R.dr('tri', b, st, TRI_M, 60)
            if st == 8 and k % 2 == 0: R.dr('tri', b, st, TRI_O, 66)
            if st == 0 and lleno and k % 2 == 1: R.gm('taiko', P_TAIKO, b, st, 41, 3, 92)
            R.NZ['hat'].hit(t(st), 1 if lleno else 2, HAT if st % 4 == 2 else HAT_F if st % 2 == 0 or lleno else [1])
            if st == 0 and (k == 1 or (k == 5 and 'dbl' in var)): R.NZ['crash'].hit(t(0), 3, CRASH)
            if ult and st >= 12: R.snare(b, st, 0.4 + 0.12 * (st - 12))


def arregla_mapa(sg, R, v):
    for b in range(1, sg.NB + 1): canta(sg, R, b, sg.tag[b - 1], sg.var[b - 1])
    for b in range(1, sg.NB + 1):
        tag, var, k, seg = sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1], sg.sidx[b - 1]
        r, r2 = sg.chord(b, 0)[0], sg.chord(b, 8)[0]
        PT.bajo(R, b, 0, grave(r), 6, 0.97)
        PT.bajo(R, b, 6, grave(r + 7), 2); PT.bajo(R, b, 8, grave(r2), 8, 0.97)
        cristal(sg, R, b, (NEGRAS, NEGRAS, CORCHEAS)[seg], 78 if tag == 'A' else 66)
        if 'pad' in var: DS.colchon(sg, R, b)
        if tag == 'N': cortina(sg, R, b, 48)
        destello(sg, R, b)
        if k in (4, 8): R.haz(b, 4, 12, 4, k == 4)                             # (un foco, muy lejos)
        R.kick(b, 0, 0.6)
        if k % 2 == 0: R.kick(b, 10, 0.45)
        R.dr('tri', b, 0 if k % 2 else 8, TRI_O, 56)
        if tag == 'A': R.dr('palo', b, 12, RIM, 56)
        if tag == 'A' and seg == 2:
            for st in (2, 6, 10, 14): R.NZ['hat'].hit(sg.t(b, st), 2, HAT_F)


# ══ LA MEZCLA ════════════════════════════════════════════════════════════════════════════════════════════════════
LV = {
    'flappy_tundra': {'lead': 0, 'flauta': 0, 'dbl': -8, 'cm': -5, 'bass': 1, 'cristal': -6, 'pizz': -7, 'trem': -11, 'pad': -5, 'dest': -7,
                      'kick': 3.5, 'snare': 5, 'hat': -9, 'crash': -7, 'haz': -9, 'crujido': -4, 'casta': -4, 'tri': -14, 'palo': -8, 'taiko': -3},
    'map_flappy_tundra': {'lead': 0, 'flauta': -1, 'bass': -1, 'cristal': -6, 'trem': -13, 'pad': -5, 'dest': -8, 'kick': 1, 'hat': -18, 'haz': -15,
                          'tri': -18, 'palo': -14},
}
NIVEL_PARTE = {'N': 0.8}
BATERIA = ('kick', 'snare', 'hat', 'crash', 'haz', 'crujido', 'casta', 'tri', 'palo', 'taiko')
SIN_COLA = ('pizz',)
SIN_ALTURA = ('taiko',)                                                       # (golpes: no cuentan como notas)
LADO = {'cristal': -0.3, 'pizz': 0.3, 'trem': 0.2, 'dest': 0.4, 'casta': -0.35, 'hat': 0.25, 'cm': -0.2, 'haz': 0.2, 'tri': 0.35, 'crujido': -0.3}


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
    cero = F.tnd_dac(np.full(R.NS, 64 / 22638.0))
    ruido = lambda k: cut(F.tnd_dac(R.NZ[k].render() / 22638.0 * 12))
    X, adv = {}, {}
    for d in (R.G, R.D):
        for k, r in d.items(): X[k], adv[k] = PT.gm_a_tiempo(r, L, at / SR, n, k in SIN_COLA)
    X.update(lead=pulso('lead'), flauta=GN.delay(onda('flauta'), 3 * s16 / SR, 0.24, 3, 3000), dbl=pulso('dbl'), cm=onda('cm'),
             dest=GN.delay(onda('dest'), 3 * s16 / SR, 0.38, 3, 4500), pad=onda('pad1', 'pad2', 'pad3'),
             bass=cut(F.tnd_dac(F.render_tri(R.Cn['bass']) / 8227.0)), kick=cut(F.tnd_dac((R.dk + 64) / 22638.0) - cero),
             snare=cut(F.tnd_dac((R.sn + 64) / 22638.0) - cero) + ruido('snare'), hat=ruido('hat'), crash=ruido('crash'), haz=ruido('haz'), crujido=ruido('crujido'))
    hp = butter(2, 30, btype='high', fs=SR, output='sos')
    X = {k: GN.fold(sosfilt(hp, x), n, at) for k, x in X.items() if np.abs(x).max() > 1e-9}
    # el cristal y las cuerdas, sin filo (que no tapen la voz): el filtro va DESPUÉS de coser y dando la vuelta al bucle
    suave = butter(1, 2600, btype='low', fs=SR, output='sos')
    for k in ('cristal', 'trem'):
        if k not in X: continue
        vuelta_ = sosfilt(suave, np.concatenate([X[k][n - SR:], X[k][at:]]))[SR:]
        X[k] = np.concatenate([sosfilt(suave, X[k][:at]), vuelta_]) if at else vuelta_
    g = GN.level(X, {k: LV[track][k] for k in X}, 'lead')
    env, bar = np.ones(n), 16 * s16                                            # la aurora quieta, más bajo
    for b in sg.starts:
        if sg.tag[b - 1] in NIVEL_PARTE and at: env[(b - 1) * bar:(b - 1 + sg.slen[b - 1]) * bar] = NIVEL_PARTE[sg.tag[b - 1]]
    env = np.convolve(np.pad(env, bar // 8, mode='edge'), np.ones(bar // 4) / (bar // 4), mode='same')[bar // 8:bar // 8 + n]
    X = {k: x * env for k, x in X.items()}
    x = sum(X[k] * g[k] for k in X)
    lado = sum(w * X[k] * g[k] for k, w in LADO.items() if k in X)
    y = F.master(np.stack([x + lado, x - lado], 1), lufs=spec['lufs'], ceiling=0.75)
    return sg, R, X, g, y, n, at, adv


# ══ LAS COMPROBACIONES (números: no oyen) ════════════════════════════════════════════════════════════════════════
def entre_voces(sg, R, fuera):
    """2ª menor / 7ª mayor / tritono de una corchea o más entre dos voces del acompañamiento (menos si las dos son del acorde)"""
    ks, out = [k for k in R.notes if k not in fuera], []
    for i, a in enumerate(ks):
        for c in ks[i:]:
            for q0, q1, n1 in R.notes[a]:
                for p0, p1, n2 in R.notes[c]:
                    if p0 >= q1 or p1 <= q0: continue
                    ini = max(q0, p0)
                    b, st = int(ini // 16) + 1, ini % 16
                    if min(q1, p1) - ini >= 2 and (n1 - n2) % 12 in (1, 6, 11) and not {n1 % 12, n2 % 12} <= sg.tones(b, st):
                        out.append((sg.tag[b - 1] + str(sg.pos[b - 1]), st, a, nm(n1), c, nm(n2)))
    return sorted(set(out))


def golpes_comunes(sg, otras):
    """% de los golpes de la frase A (compases 1-7) que también da la frase A de otra pista"""
    fr = lambda s: {(b - s.starts[1], st) for b, st, _, _ in s.mel if s.starts[1] <= b < s.starts[1] + 7}
    m = fr(sg)
    return {k: (round(100 * len(m & fr(o)) / len(m)), round(100 * len(m & fr(o)) / len(m | fr(o)))) for k, o in otras.items()}


def informe(track, v, sg, R, X, g, y, n, at, adv):
    from scipy.signal import butter, sosfilt
    print(f'── {track} "{TRACKS[track]["title"]}": {sg.bpm} BPM, intro {at / SR:.3f} s + bucle {sg.NB - sg.INTRO} compases = '
          f'{(n - at) / SR:.3f} s ({at} + {n - at} muestras)')
    e = {k: np.mean((X[k][at:n] * g[k]) ** 2) for k in X}; tot = sum(e.values())
    grp = lambda ks: 100 * sum(e.get(k, 0) for k in ks) / tot
    print(f'  {F.loudness(y):.1f} LUFS, pico {np.abs(y).max():.2f}; energía: voz {grp(VOZ):.0f} %, batería {grp(BATERIA):.0f} %, bajo {grp(["bass"]):.0f} %')
    print('  ' + ' '.join(f'{k} {100 * x / tot:.1f}' for k, x in sorted(e.items(), key=lambda q: -q[1])))
    print('  capas GM adelantadas (ms): ' + ', '.join(f'{k} {1000 * a / SR:.0f}' for k, a in adv.items()))
    largas, sueltas, fuera, _ = J.check(sg)
    c = PT.cuentas(sg, sg.mel)
    print(f'  melodía: {len(sg.mel)} notas, {nm(min(m[2] for m in sg.mel))}-{nm(max(m[2] for m in sg.mel))} · ' + ' · '.join(f'{k} {x:.0f} %' for k, x in c.items()))
    print(f'  largas fuera del acorde {largas or "ninguna"} · sueltas {sueltas or "ninguna"} · fuera de la escala {fuera or "ninguna"}')
    acomp = [k for k in R.notes if k not in VOZ + ('dbl',) + SIN_ALTURA]
    for k in acomp:
        # (se perdona el choque de dos notas que son las dos del acorde: es el acorde)
        cl = [c for c in J.clashes(sg, sg.mel, R.notes[k]) if not all(x in {nm(o * 12 + p) for o in range(1, 9) for p in sg.tones(c[0], c[1])} for x in c[2:])]
        if cl: print(f'  choques melodía / {k}: {cl[:8]}')
    print('  choques entre voces del acompañamiento:', entre_voces(sg, R, VOZ + ('dbl',) + SIN_ALTURA) or 'ninguno')
    print('  acompañamiento fuera del acorde:', [(k, int(a // 16) + 1, a % 16, nm(m)) for k in acomp if k != 'bass' for a, b, m in R.notes[k]
          if m % 12 not in sg.tones(int(a // 16) + 1, a % 16)] or 'ninguno')
    print('  el bajo, apoyado (hasta el 12) fuera de raíz / 5ª:', [(int(a // 16) + 1, a % 16, nm(m)) for a, b, m in R.notes['bass'] if a % 16 < 12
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
    print('  partes: ' + ' · '.join(f'{t} {int(a / SR // 60)}:{a / SR % 60:04.1f}' for t, a, b in tr))
    ref = db(y[tr[1 if at else 0][1]:tr[1 if at else 0][2]])
    print('  sonoridad vs la 1ª A (dB): ' + ' · '.join(f'{t} {db(y[a:b]) - ref:+.1f}' for t, a, b in tr))
    for lo, hi in ((300, 4000), (1000, 5000)):
        f = butter(2, (lo, hi), btype='band', fs=SR, output='sos')
        vz = sosfilt(f, sum(X[k] * g[k] for k in VOZ + ('dbl',) if k in X)); ac = sosfilt(f, sum(X[k] * g[k] for k in X if k not in VOZ + BATERIA + ('dbl',)))
        print(f'  la voz sobre el acompañamiento con notas, {lo}-{hi} Hz (dB): ' + ' · '.join(f'{t} {db(vz[a:b]) - db(ac[a:b]):+.1f}' for t, a, b in tr if a >= at))
    print(f'  acentos (destellos): {len({int(q[0] // 16) for q in R.notes["dest"]})} compases')
    import taiga as TG
    zonas = {'flappy_pantano': PT, 'flappy_desierto': DS, 'flappy_taiga': TG}
    if at:
        ov, quien, media = J.attack_overlap(sg)
        print(f'  golpes de la frase A en común: máx. {100 * ov:.0f} % ({quien}), media {100 * media:.0f} %; con las otras zonas (y Jaccard): '
              f'{golpes_comunes(sg, {k: m.cancion(k, "B") for k, m in zonas.items()})}')
    print('  series de 7 intervalos en común con otras pistas:', {k: x for k, x in PT.parecidos(sg, track).items() if 'tundra' not in k} or 'ninguna')


LEEME = '''MUSICA DE LA TUNDRA (zona 5 de la campana Flappy). NO se ha escuchado: solo numeros y leyendo la partitura.

flappy_tundra "Que No Te Vean" (los niveles) · map_flappy_tundra "Noche de Aurora" (el mapa) ·
icebreaker_boss "¡Avante Toda!" (el jefe, el Rompehielos; tools/music/rompehielos.py)
Una version de cada una, con la voz de consola (la que has elegido en todas las zonas).

  <pista>.ogg          intro (si tiene) + el bucle dos veces
  <pista>_costura.ogg  los ultimos 8 s del bucle y los primeros 8 s, dos veces (con 1 s de silencio en medio)

LA IDEA (hecha desde el principio como las del Desierto y la Taiga que diste por buenas: primero la cancion, luego los adornos)
- Nivel: un gancho de dos compases: Fa - Re♭ Mi♭ Fa SI♭ | La♭ Fa Sol♭ Fa RE♭. Se asoma, salta a la nota larga y baja a esconderse.
  Vuelve cuatro veces en cada frase. El estribillo se abre a mayor, como la aurora. En medio, "el foco te busca", de puntillas.
  De fondo: un piano de cristal que sube y baja como un foco que barre, castanuelas (el hielo que cruje, dientes que castanetean).
- Mapa: es la misma cancion del nivel, en calma; en medio, la aurora quieta, con flauta.
- Jefe: el gancho es la bocina del barco, "buuuuh, bu", y detras una saloma de marineros. En la parte del cristal suena, bajito, el
  gancho de los niveles (eres tu, escondido); se llena de luz, FOGONAZO, y el barco se queda ciego y dando tumbos.

PARTES (minuto de la previa)
Nivel: intro 0:00 / A 0:07.7 / A' 0:23.0 / C estribillo 0:38.4 / S el foco te busca 0:53.8 (el giro oscuro 1:03.4) /
N la aurora quieta 1:09.1 (la llamada en 1:18.7) / A'' 1:24.5 / C' 1:39.8 / vuelta 1:55.2
Mapa: A 0:00 / B la aurora quieta 0:22.9 (la llamada en 0:37.1) / A' 0:45.7 / vuelta 1:08.6
Jefe: intro 0:00 (la llamada en 0:03.4) / A 0:13.7 / A2 0:27.4 / F el foco 0:41.1 / E la embestida 0:54.9 /
X el cristal 1:08.6 (el fogonazo 1:15.4) / P la persiana 1:22.3 / C estribillo 1:36.0 / C2 1:49.7 / R 2:03.4 / vuelta 2:17.1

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
            if at: PT.mide_ogg(sal + '_intro.ogg', sg.INTRO, sg.bpm)
            PT.mide_ogg(sal + ('_loop.ogg' if at else '.ogg'), sg.NB - sg.INTRO, sg.bpm)
            print('  instalada')
    if not os.environ.get('REPORT'):
        open(os.path.join(PRUEBAS, 'LEEME.txt'), 'w').write(LEEME)
        print(f'  previas en {PRUEBAS}')
