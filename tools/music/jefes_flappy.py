#!/usr/bin/env python3
# tools/music/jefes_flappy.py — los temas de los JEFES DE ZONA de la campaña Flappy y el del MONSTRUO MALVADO en Aventura.
# La composición (melodías, acordes, forma) está en jefes_flappy_temas.py; aquí, el reparto, la mezcla y los números.
# Se comprueba con números: NO SE HA ESCUCHADO.
#
# LA IDEA (del usuario): `tuffi` pasa a ser el tema FINAL (el último jefe de la campaña, el Monstruo Malvado). Cada jefe de
# zona tiene el SUYO, distinto de los demás y de tuffi, con referencias a tuffi que se reconocen al llegar al final: "esto es
# lo que citaban todos". La melodía del usuario nunca suena entera en un jefe de zona: trozos, transformados.
#   Lo que se cita de tuffi:  (1) LA CÉLULA: el acorde 1ª-3ª-7ª (Re-Fa#-Do#) que se repite en 3+3+2
#                             (2) LOS ACORDES: VI - V - i - VII (Remaj7 Do#7 Fa#m7 Mi7)
#                             (3) EL BAJO del usuario: 3ª-2ª-1ª-7ª-6ª-5ª (La Sol# Fa# Mi Re Do#) en 3+3+3+3+2+2
#
# 1 · netcopter_boss "Cacharro Volador" (Redcóptero, zona 1) — Si menor (el relativo del Re mayor del Valle), 160 BPM.
#   LA HÉLICE: el galope 2+1+1; la melodía cae y rebota por el acorde con su nota vecina (La# incluido: descarada).
#   Forma 8 + 72 compases (12 + 108 s): intro (la hélice arranca; LA LLAMADA a galope) · A 16 · L 8 la risa (parada de la
#   banda: tres golpes de hélice, ja-ja ja-ja) · X 16 la travesía (notas largas) · D 8 el globo revienta (el tema grave y
#   lento; giro oscuro Do mayor) · A3 8 · C 8 el estribillo · R 8 (acaba igual que la intro).
#   TUFFI: · A: la hélice (semicorcheas flojas del pulso) ES la célula (1) sobre los acordes propios: casi no se nota
#          · X: los acordes (2) y la célula en notas LARGAS en la melodía (Sol-Si-Fa# · Si-Re-La); la campana la toca a su
#            velocidad en los compases 1-2 y 5-6 de cada frase, solo en el medio compás en que la melodía se queda quieta;
#            el bajo (3) en los 4 y 12
#          · C: los acordes (2) y la célula dentro del galope, en la MELODÍA (Sol Sol-Si Fa#); el bajo (3) en el 4
#   A "hélice" (la de la casa): pulso del 2A03 y sierra; 4/4.   B "circo": la misma melodía en 12/8 (el galope hecho
#   tarantela), pulso con xilófono, acordeón y tuba.
#
# 2 · swampsucker_boss "Tragalodos" (Chupaciénagas, zona 2) — Sol menor con Do mayor (la zona), 12/8 a 135 BPM.
#   EL TIRÓN: larga-corta, larga-corta, y la nota de arriba entra antes de tiempo y se pega (2+1+2+4+2+1); el slap y el
#   fagot llevan un riff de blues con su nota azul (Sol Sol Si♭ Do Do# Do Si♭).
#   Forma 8 + 68 compases (14,2 + 120,9 s): intro (el motor tose y arranca) · A 16 · S 16 la boca (a medio tiempo, luego
#   entero) · T 8 la tos (paradas) · P 8 la bolsa rota (el tema abajo del todo; giro oscuro La♭) · C 16 estribillo · R 4.
#   TUFFI: · S: los acordes (2); la melodía es la célula TRAGADA, del revés (7ª-5ª-3ª-1ª: Re Si♭ Sol Mi♭) y la caña la toca
#            del derecho en tresillos (Mi♭-Sol-Re) cuando la melodía se queda quieta; el bajo (3) en los compases 4 y 12, a la fuerza en seis partes iguales
#          · C: la caña con la célula en tresillos, más arriba, solo bajo las notas largas (compases 3, 4 y 8; en C2, 3 4 7 8)
#   A "resoplido" (la de la casa): sierra ronca, órgano a contratiempo, güiro; 12/8.   B "lodazal": la misma melodía en 4/4 a
#   140 (el ritmo de la zona, 0·4·7·12·15), caja solo en el 3, el motor (sierra que vibra a tirones) y clavinete.
#
# 3 · evil_monster_boss "Ajuste de Cuentas" (el Monstruo Malvado al final de una isla) — REMEZCLA de evil_ship_boss
#   "Persecución" (no se toca), Do menor, 168 BPM (era 160). Persecución manda: su A y su B nota por nota, su sierra, su bajo
#   de corcheas que no para, su máquina metálica y su alarma.
#   Forma 8 + 72 compases (11,4 + 102,9 s): intro · A 16 · B 8 · T 8 tuffi asoma · D 8 la alarma · A3 8 · C 16 la fusión · R 8.
#   TUFFI: · intro y R: la célula a paso de gigante en las trompas (La♭-Do-Sol, Sol-Si-Fa), y Persecución contesta
#          · A2 y A3: el arpegio (1) en corcheas CONTESTA a Persecución en la mitad del compás en que ella se queda quieta
#          · T: los DOS primeros compases de tuffi tal cual (La♭-Do-Sol…, Sol-Si-Fa…) y Persecución se los quita; luego la
#            célula en 3+3+2
#          · el bajo (3): debajo de la alarma (D), cuatro veces, y en los compases 4 y 8 de T y el 4 de C y de C2
#          · C: LA FUSIÓN: la melodía de Persecución sobre los acordes de tuffi (2), con el arpegio de respuesta y los golpes 0 6 12
#   A "persecución" (la de la casa): la voz en la sierra; tuffi, por debajo.   B "duelo": en A2 y A3 se turnan compás a compás
#   (Persecución ataca, tuffi contesta: su La♭ y su Sol son los dos primeros acordes de tuffi), el pulso con eco canta y la
#   banda va en el 3+3+2 de tuffi.
#
# v2 (2026-12-22). El usuario, tras oírlas: "muy buenos, me gustan"; en algunas secciones, ligeramente desordenados o con
#   pequeños problemas para mantener la melodía cuerda. Lo encontrado (y lo que hay que respetar al tocar esto):
#   · los doblajes van a UNA octava por sección; elegirla nota a nota (n+12 si n < 79…) hacía saltar la línea en la frase
#   · la célula de tuffi no suena sin parar en el registro de la voz: CONTESTA (`responde`) donde la melodía se queda quieta
#   · si la melodía cambia de instrumento a media frase, el que cantaba sigue debajo, a la misma altura
#   · en 12/8, el 3+3+2 son tres notas iguales (`a_12`)
#   Lo cambiado, con sus tiempos: CAMBIOS (sale en el LEEME). La v1: FlappyMonster_pruebas/musica/jefes_flappy/v1/
#
#   ~/.venvs/fm-music/bin/python tools/music/jefes_flappy.py [pista ...] [A B] → previas en
#                                       FlappyMonster_pruebas/musica/jefes_flappy/ (+ LEEME.txt con todo)
#   REPORT=1 → solo números · COMPARA=1 → además, el parecido con tuffi y entre ellas (de los .ogg de las previas)
#   INSTALL=1 [NETCOPTER=A SWAMPSUCKER=A EVIL=A] → assets/music/bosses/<pista>_intro|_loop.ogg + tools/music/mid/<pista>.mid
import collections, contextlib, io, os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import famicom as F
from famicom import SR, Chan, Noise, wavetable
import tuffi as T
import gloomy_nes as GN
import jungla_nes as J
import worlds_nes as W
import montana_nes as M
import gm as GM
import jefes_flappy_temas as K

nm, MIN = J.nm, J.MIN
PRUEBAS = os.path.expanduser('~/FlappyMonster_pruebas/musica/jefes_flappy')
LUFS, CEILING = -10.0, 0.70

# fr = frames del driver por paso (justos: cada paso empieza en un frame y nada llega tarde)
PISTAS = {
    'netcopter_boss': dict(secs=K.netcopter, scale=K.N_SCALE, tonic=(11, MIN), title='Cacharro Volador', env='NETCOPTER',
                           bpm={'A': 160, 'B': 160}, fr={'A': 6, 'B': 8}, vname={'A': 'helice', 'B': 'circo'}),
    'swampsucker_boss': dict(secs=K.swampsucker, scale=K.S_SCALE, tonic=(7, MIN), title='Tragalodos', env='SWAMPSUCKER',
                             bpm={'A': 135, 'B': 140}, fr={'A': 9, 'B': 7}, vname={'A': 'resoplido', 'B': 'lodazal'}),
    'evil_monster_boss': dict(secs=K.evil, scale=K.E_SCALE, tonic=(0, MIN), title='Ajuste de Cuentas', env='EVIL',
                              bpm={'A': 168, 'B': 168}, fr={'A': 5, 'B': 5}, vname={'A': 'persecucion', 'B': 'duelo'}),
}

# ══ INSTRUMENTOS ════════════════════════════════════════════════════════════════════════════════════════════════════
PIZZ, TREM, STRINGS, TIMPANI, CHOIR, HORNS, BRASS, TRUMPET, TUBA = 45, 44, 48, 47, 52, 60, 61, 56, 58
XYLO, ACCORD, ORGAN, BARI, FAGOT, CLAV, CLARINET, BANJO = 13, 21, 17, 67, 70, 7, 71, 105
ORCH_HIT, REV_CYM, TAIKO, GTR = 55, 119, 116, 30
TOM_L, GUIRO_S, GUIRO_L, TAMB = 41, 73, 74, 54
ONDAS = [wavetable([1.0, 0.0, 0.55, 0.0, 0.0, 0.32, 0.0, 0.18]),    # 0 campana
         wavetable([1.0, 0.3, 0.1]),                                 # 1 colchón
         wavetable([1.0, 0.08, 0.5, 0.05, 0.22, 0.03, 0.08]),        # 2 caña
         wavetable([0.7, 1.0, 0.75, 0.4, 0.25, 0.12])]               # 3 fagot
I_VOZ = {'vol': [15, 14, 14, 13, 13, 12], 'sus': 12, 'vib': (14, 0.18, 5.6), 'duty': [0.125, 0.25, 0.25, 0.25, 0.5]}
I_RISA = {'vol': [15, 13, 10, 7, 5], 'sus': 4, 'duty': 0.5, 'drop': [1.0, 0.4]}                  # el ja-ja (cae a su nota)
I_SIERRA = {'vol': [15, 14, 14, 13, 13, 12], 'sus': 12, 'vib': (14, 0.18, 6)}
I_RONCA = {'vol': [13, 15, 15, 14, 14, 13], 'sus': 13, 'vib': (12, 0.22, 5.2), 'drop': [-1.0, -0.5, -0.2]}   # (sube a su nota: se despega)
I_HELICE = {'vol': [10, 7, 4, 2], 'sus': 1, 'duty': 0.125}
I_CAMPANA = {'vol': [15, 13, 11, 9, 8, 7, 6, 5, 4, 4, 3, 3], 'sus': 3, 'duty': 0}
I_CANA = {'vol': [11, 14, 13, 12, 11, 10], 'sus': 9, 'duty': 2}
I_ARP = {'vol': [14, 12, 10, 9, 8, 7], 'sus': 6, 'duty': 0.25}
I_FAGOT = {'vol': [13, 15, 14, 13, 12, 11], 'sus': 10, 'duty': 3}
I_BURB = {'vol': [9, 13, 14, 11, 7, 4, 2], 'sus': 0, 'duty': 1, 'drop': [-5, -3, -1.4, -0.5]}
HAT, HAT_F, CRASH_N = J.HAT, [3, 1], J.CRASH_N
VOCES = ('lead', 'sawlead', 'voz', 'dbl', 'horn')                    # (contra ellas se comprueba que nada roce)
SIN_COLA = ('stab', 'gtr', 'horn', 'hit', 'pizz', 'acord', 'organ', 'xilo', 'bari', 'clav', 'tuba', 'fagotgm', 'coro', 'stab2')
M.TIGHT_KEYS = tuple(dict.fromkeys(M.TIGHT_KEYS + SIN_COLA))
M.PAD_KEYS = M.PAD_KEYS + ('coro',)
CHIP = {'lead': 'pulso', 'dbl': 'pulso', 'helice': 'pulso', 'arp': 'pulso', 'sawlead': 'sierra', 'fan': 'sierra', 'motor': 'sierra',
        'cita': 'onda', 'cana': 'onda', 'fagot': 'onda', 'burb': 'onda', 'pad1': 'onda', 'pad2': 'onda', 'pad3': 'onda'}


class Rig(T.Rig):
    """el Rig de tuffi (GM a tiempo + slap + sierras) con los canales de chip de estos tres temas"""
    def __init__(self, sg):
        super().__init__(sg)
        NF = len(self.Cn['lead'].f)
        for k in CHIP: self.Cn[k] = Chan(NF)
        for k in ('metal', 'tos'): self.NZ[k] = Noise(NF)
        for z in self.NZ.values(): z.exact = True
        self.S = sg.steps[0]                                         # 16 (4/4) o 12 (12/8)
        self.B = self.S // 4
        self.gal = (0, 2, 3) if self.S == 16 else (0, 1, 2)          # el galope dentro del pulso
        self.citas = collections.Counter()                           # notas de la célula de tuffi: tocadas / pedidas, por parte

    # un pulso y un hueco dentro de él → paso ('y' = la corchea de en medio: en 12/8, la tercera del tresillo)
    def p(self, beat, sub=0): return beat * self.B + sub

    def rz(self, b, st, n, d): return self.rub(b, st, n, d, voice=VOCES)

    def acorde(self, k, prog, b, st, d, vel, lo, nn=3, gate=0.95):
        for n in J.place(None, self.sg.chord(b, st), lo)[:nn]:
            if not self.rz(b, st, n, d): self.gm(k, prog, b, st, n, d, vel, gate=gate)

    def hat(self, b, st, vol=HAT, per=0, short=0): self.NZ['hat'].hit(self.sg.t(b, st), per, vol, short)

    def subida(self, b, vel=90):
        """platillo al revés que llega a su punta en el 1 del compás siguiente"""
        self.gmt('revcym', REV_CYM, self.sg.t(b, self.S) - 1.35, self.sg.t(b, self.S) + 0.1, 60, vel)

    def golpe(self, b, st=0, vel=112):
        r = 54 + (self.sg.chord(b, st)[0] - 54) % 12
        for n in (r, r + 12): self.gm('hit', ORCH_HIT, b, st, n, 3 * self.B // 4 or 1, vel, gate=0.9)

    def quinta(self, b, st, d, vel, gate=0.9):
        r = 40 + (self.sg.chord(b, st)[0] - 40) % 12
        for n in (r, r + 7, r + 12): self.gm('gtr', GTR, b, st, n, d, vel, gate=gate)

    def redoble(self, b, st0, a=0.3, z=0.95):
        for st in range(st0, self.S): self.snare(b, st, a + (z - a) * (st - st0) / max(1, self.S - 1 - st0))

    def toms(self, b, vel=88):
        for i, st in enumerate(range(self.S - self.B, self.S)): self.dr('toms', b, st, TOM_L + 6 - 2 * i, vel + 6 * i)

    def colchon(self, b, key=None, prog=TREM, vel=70, lo=50, nn=3):
        """un acorde tenido por medio compás: N163 (key=None) o una sección GM"""
        for h in (0, self.S // 2):
            if key: self.acorde(key, prog, b, h, self.S // 2, vel, lo, nn, gate=0.98)
            else:
                for ch, n in zip(('pad1', 'pad2', 'pad3'), J.place(None, self.sg.chord(b, h), 55)):
                    if not self.rz(b, h, n, self.S // 2): self.chip(ch, b, h, n, self.S // 2, M.I_PAD, q=F.q_n163, gate=0.97, release=5)


def septima(sg, c):
    """la 7ª del acorde: la suya o la de la escala"""
    r, q = c
    if len(q) > 3: return q[3]
    return next(i for i in (10, 11) if (r + i) % 12 in sg.scale)


def celula(sg, R, b, chan, inst, lo, cada, parte, vs=1.0, desde=0, hasta=None, gate=0.7, q=F.q_n163, acento=True):
    """LA CÉLULA DE TUFFI: 1ª-3ª-7ª del acorde que suena, cada `cada` pasos, en grupos de tres (en 4/4, 3+3+2 como el
    original; en 12/8, tresillos justos). No suena la nota que roce con la voz"""
    hasta = hasta or R.S
    media = R.S // 2
    for i, st in enumerate(range(desde, hasta, cada)):
        c = sg.chord(b, st)
        r = lo + (c[0] - lo) % 12
        j = (i % (8 if R.S == 16 else 3)) % 3                        # (cuenta desde donde entra: siempre empieza por la 1ª)
        n = r + (0, c[1][1], septima(sg, c))[j]
        R.citas[parte + '/pedidas'] += 1
        if R.rz(b, st, n, cada): continue
        R.citas[parte + '/tocadas'] += 1
        v = vs * (1.0 if j == 0 or not acento else 0.8)
        R.chip(chan, b, st, n, cada, dict(inst, vol=[x * v for x in inst['vol']], sus=inst['sus'] * v), q=q, gate=gate, release=2)


def responde(sg, R, b, *a, minimo=None, **kw):
    """la célula como RESPUESTA: solo en la mitad del compás donde la melodía se queda en su nota más larga (≥ `minimo` pasos;
    si no la hay, calla). Sin parar y en el registro de la voz se oían dos melodías a la vez con acentos distintos"""
    ms = [(d, st) for bb, st, n, d in sg.mel if bb == b]
    if not ms or max(ms)[0] < (minimo or R.B): return
    d, st = max(ms)
    h = R.S // 2 if st + d / 2 >= R.S / 2 else 0
    celula(sg, R, b, *a, desde=h, hasta=h + R.S // 2, **kw)


def raiz(sg, b, st, base):
    return base + (sg.chord(b, st)[0] - base) % 12


def camina(sg, R, b, base):
    """EL BAJO DEL USUARIO: 3ª-2ª-1ª-7ª-6ª-5ª del tono, en 3+3+3+3+2+2 (en 12/8, seis partes iguales)"""
    ton = sg.tonic[0]
    r = base + (ton - base) % 12
    if r + 3 - base > 14: r -= 12
    for (st, d), iv in zip(((0, 3), (3, 3), (6, 3), (9, 3), (12, 2), (14, 2)) if R.S == 16 else [(2 * i, 2) for i in range(6)],
                           (3, 2, 0, -2, -4, -5)):
        R.sl(b, st, r + iv, d, 114 if iv in (3, 0, -4) else 102)
    R.citas['bajo'] += 1


def acercarse(sg, R, b, st, d, base):
    """la nota del bajo que lleva por grado a la raíz siguiente (o la 5ª si el acorde sigue)"""
    sig = (sg.chords[b][0] if b < sg.NB else sg.chords[sg.INTRO][0])[0]
    nx = base + (sig - base) % 12
    if sg.chord(b, st)[0] == sig: return nx + 7
    ac = sg.tones(b, st)
    c = [p for p in (nx + 2, nx - 2, nx + 1, nx - 1) if (p % 12 in ac or p % 12 in sg.scale and not {(p + 1) % 12, (p - 1) % 12} & ac)
         and p >= 28 and not R.rz(b, st, p, d)]
    return c[0] if c else raiz(sg, b, st, base)


def ultima(sg, b):
    """el paso en que se calla la melodía en el compás (0 si no canta)"""
    return max([st + d for bb, st, n, d in sg.mel if bb == b] or [0])


# ══ 1 · CACHARRO VOLADOR ════════════════════════════════════════════════════════════════════════════════════════════
NB = 36                                                              # (la nota más grave que usa como raíz: Do2 … Si2)


def net_voz(sg, R, v):
    for b, st, n, d in sg.mel:
        tag, k = sg.tag[b - 1], sg.pos[b - 1]
        fuerte = tag in ('A2', 'A3', 'X2', 'C') or (tag == 'R')
        if tag in ('intro', 'R'):                                    # la fanfarria: trompeta con sordina de chip
            R.gm('horn', TRUMPET, b, st, n, d, 104, gate=0.85)
            R.chip('sawlead', b, st, n - 12, d, I_SIERRA, q=F.q_saw, release=2, gate=0.85)
            if tag == 'R': R.chip('dbl', b, st, n + 12, d, J.I_DBL, release=2)
            continue
        if tag == 'L' and k % 2 == 0 and k < 8:                      # la risa
            R.chip('lead', b, st, n, d, I_RISA, release=1, gate=0.8)
            if v == 'B': R.gm('xilo', XYLO, b, st, n, d, 100, gate=0.8)
            continue
        if tag == 'D' and k <= 6:                                    # grave: el fagot del N163 y la sierra
            R.chip('sawlead', b, st, n - 12 if v == 'A' else n, d, I_RONCA, q=F.q_saw, release=3)     # (siempre la misma octava)
            if v == 'B': R.gm('tuba', TUBA, b, st, n - 12, d, 104, gate=0.9)
            else: R.chip('fagot', b, st, n, d, I_FAGOT, q=F.q_n163, release=3)
            continue
        corto = 0.8 if tag[0] == 'A' and d <= 2 else 0.94            # (picada: el pedaleo)
        R.chip('lead', b, st, n, d, I_VOZ, release=2, gate=corto)
        if v == 'B' and tag[0] in 'ALC': R.gm('xilo', XYLO, b, st, n, d, 104, gate=0.9)
        if fuerte or tag == 'X' or (v == 'A' and tag[0] == 'A'): R.chip('sawlead', b, st, n - 12, d, I_SIERRA, q=F.q_saw, release=2, gate=corto)
        if tag in ('A3', 'C'): R.chip('dbl', b, st, n + 12 if tag == 'A3' else n, d, J.I_DBL, release=2)   # (una octava por sección, no por nota)


def net_bajo(sg, R, b, galope):
    """um-pa (raíz · octava · 5ª · octava) o a galope"""
    base = NB
    for q in range(4):
        r = raiz(sg, b, R.p(q), base)
        otro = sg.chords[b - 1][0] != sg.chords[b - 1][1]
        n = (r, r + 12, r if otro else r + 7, r + 12)[q]
        if q == 3:
            R.sl(b, R.p(3), n, 2, 100)
            R.sl(b, R.p(3, 2), acercarse(sg, R, b, R.p(3, 2), R.B - 2, base), R.B - 2, 98)
        elif galope:
            R.sl(b, R.p(q), n, R.gal[1], 116 if q % 2 == 0 else 104)
            for g in R.gal[1:]: R.sl(b, R.p(q, g), r if q != 1 else n, 1, 84)
        else:
            R.sl(b, R.p(q), n, 2 if R.B == 3 else 3, 112 if q % 2 == 0 else 98)


def net_bateria(sg, R, b, nivel, k):
    for q in (0, 2):
        R.kick(b, R.p(q), 1.0)
        if nivel >= 2: R.kick(b, R.p(q, R.gal[2]), 0.7)
        if nivel >= 3: R.kick(b, R.p(q, R.gal[1]), 0.6)
    if nivel >= 3:
        for q in (1, 3): R.kick(b, R.p(q, R.gal[2]), 0.7)
    for q in (1, 3): R.snare(b, R.p(q), 0.95 if nivel >= 2 else 0.8)
    if k % 4 == 0: R.snare(b, R.p(3, R.gal[1]), 0.45); R.snare(b, R.p(3, R.gal[2]), 0.6)
    for q in range(4):                                               # las palas: el galope en el plato
        for g in R.gal: R.hat(b, R.p(q, g), HAT if g == R.gal[1] else HAT_F if g else [5, 2, 1])


def helice(sg, R, b, vs, parte):
    """LA HÉLICE: la célula de tuffi en semicorcheas (tresillos), floja: un zumbido con aspas"""
    celula(sg, R, b, 'helice', I_HELICE, 66, 1, parte, vs, gate=0.55, q=F.q_pulse)


def net_final(sg, R, b):
    """el último compás de la intro y de R (iguales): la banda da la hélice (0 2 3 4) y se calla"""
    for i, st in enumerate((R.p(0), R.p(0, R.gal[1]), R.p(0, R.gal[2]), R.p(1))):
        r = raiz(sg, b, 0, NB)
        R.sl(b, st, r + (12 if i == 3 else 0), 1 if i in (1, 2) else 2, 106 + 4 * i)
        R.kick(b, st); R.snare(b, st, 0.6 + 0.13 * i)
        R.acorde('stab', BRASS, b, st, 1 if i in (1, 2) else 2, 98 + 5 * i, 54, gate=0.6)
    R.golpe(b, R.p(1), 108); R.timp(b, R.p(1), 6, 3, 116)
    R.subida(b)


def net_banda(sg, R, v):
    for b in range(1, sg.NB + 1):
        tag, k, L = sg.tag[b - 1], sg.pos[b - 1], sg.slen[b - 1]
        if k == L and tag in ('intro', 'R'): net_final(sg, R, b); continue
        circo = v == 'B'
        pah = lambda vel, sts=None: [R.acorde('acord' if circo else 'pizz', ACCORD if circo else PIZZ, b, st, 1 if circo else 2, vel, 58, gate=0.7)
                                     for st in (sts or [R.p(q, 2) for q in range(4)])]
        if tag == 'intro':
            if k == 1:                                               # la hélice arranca: un aspa por pulso, luego el galope
                R.crash(b); R.timp(b, 0, 11, 6, 104)
                for q in range(4): R.hat(b, R.p(q), [7, 4, 2, 1], 6); R.sl(b, R.p(q), 47 - 12, 1, 92 + 4 * q)
                for q in (0, 2): R.kick(b, R.p(q), 0.9)
                helice(sg, R, b, 0.7, 'helice')
            elif k == 2:
                for q in range(4):
                    for g in R.gal: R.hat(b, R.p(q, g), [7, 4, 2, 1] if g == 0 else HAT, 6 - q); R.sl(b, R.p(q, g), 35, 1, 90 + 4 * q)
                    R.kick(b, R.p(q), 0.9)
                R.redoble(b, R.S // 2, 0.2, 0.8)
                helice(sg, R, b, 1.0, 'helice')
            else:
                net_bajo(sg, R, b, galope=k >= 5); net_bateria(sg, R, b, 1 if k < 5 else 2, k)
                pah(84); helice(sg, R, b, 0.9, 'helice')
                if k == 3: R.crash(b)
                if k >= 5: R.colchon(b, 'trem', TREM, 68)
                if k == L - 1: R.redoble(b, R.S // 2, 0.3, 0.95); R.toms(b)
        elif tag == 'R':
            net_bajo(sg, R, b, True); net_bateria(sg, R, b, 3 if k >= 5 else 2, k)
            pah(88); helice(sg, R, b, 0.9, 'helice'); R.colchon(b, 'trem', TREM, 72)
            if k in (1, 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 4, 108)
            if k == L - 1: R.redoble(b, R.S // 2, 0.3, 0.95); R.toms(b)
        elif tag in ('A', 'A2', 'A3'):
            lleno = tag != 'A'
            net_bajo(sg, R, b, lleno)
            net_bateria(sg, R, b, {'A': 1, 'A2': 2, 'A3': 3}[tag], k)
            pah(92 if not lleno else 84)
            helice(sg, R, b, 0.8, 'helice')
            if lleno:
                R.colchon(b)
                for q in (1, 3):                                     # la banda empuja: ta-ta detrás de la caja
                    for g in R.gal[1:]: R.acorde('stab', BRASS, b, R.p(q, g), 1, 90, 54, gate=0.6)
            if circo: R.gm('tuba', TUBA, b, R.p(0), raiz(sg, b, 0, NB), 2, 104, gate=0.8); R.gm('tuba', TUBA, b, R.p(2), raiz(sg, b, R.p(2), NB), 2, 98, gate=0.8)
            if tag == 'A3': R.colchon(b, 'trem', TREM, 74)
            if k == 1: R.crash(b); R.timp(b, 0, 11, 4, 112)
            if tag == 'A3' and k == 1: R.golpe(b)
            if k == L: R.toms(b, 84)
        elif tag == 'L':                                             # LA RISA: la banda da la hélice y se para
            if k % 2 == 1:
                r = raiz(sg, b, 0, NB)
                for i, st in enumerate((R.p(0), R.p(0, R.gal[1]), R.p(0, R.gal[2]), R.p(1))):
                    R.sl(b, st, r + (12 if i == 3 else 0), 1 if i in (1, 2) else 2, 110)
                    R.kick(b, st, 0.9)
                    R.acorde('stab', BRASS, b, st, 1 if i in (1, 2) else 2, 96, 54, gate=0.6)
                R.snare(b, R.p(1), 1.0)
                R.sl(b, R.p(2), r + 7, 2, 92); R.sl(b, R.p(3), r, 2, 92)
                if k in (1, 5): R.crash(b)
            else:
                r = raiz(sg, b, 0, NB)
                for q in (0, 2): R.sl(b, R.p(q), r, 2, 96); R.kick(b, R.p(q), 0.8)
                pah(82 if circo or k == L else 60)                   # (debajo del ja-ja)
                if k == L: R.redoble(b, R.S // 2, 0.3, 0.9)
            for q in range(4): R.hat(b, R.p(q, 2), HAT_F)
            helice(sg, R, b, 0.8, 'helice')
        elif tag in ('X', 'X2'):                                     # LA TRAVESÍA: tuffi asoma (acordes, célula, bajo)
            lleno = tag == 'X2'
            if k == 4: camina(sg, R, b, NB)
            elif lleno and k == L:
                r = raiz(sg, b, 0, NB); R.sl(b, 0, r, R.S // 2, 112)
            elif lleno: net_bajo(sg, R, b, True)
            else:
                R.sl(b, 0, raiz(sg, b, 0, NB), R.p(1, 2), 108); R.sl(b, R.p(1, 2), raiz(sg, b, 0, NB) + 12, R.B - 2 or 1, 96)
                R.sl(b, R.p(2), raiz(sg, b, R.p(2), NB) + 7, R.p(1), 100); R.sl(b, R.p(3), acercarse(sg, R, b, R.p(3), R.B, NB), R.B, 98)
            R.colchon(b); R.colchon(b, 'trem', TREM, 64 if not lleno else 74)
            if lleno: R.colchon(b, 'coro', CHOIR, 72, 57)
            if lleno and k == L:                                     # el globo revienta
                R.kick(b, 0, 1.1); R.snare(b, 0); R.crash(b); R.golpe(b); R.timp(b, 0, 6, 6, 116)
                for i in range(4): R.dr('toms', b, R.p(1) + i, TOM_L + 7 - 2 * i, 96 - 8 * i)
                continue
            # (solo en 1-2 y 5-6: la mitad de su frase, y se calla; entera, sonaría la melodía del usuario seguida)
            if k in (1, 2, 5, 6): responde(sg, R, b, 'cita', I_CAMPANA, 74, 2 if R.S == 16 else 1, 'travesia', 1.0)
            if lleno: net_bateria(sg, R, b, 2, k)
            else:                                                    # (planea: la caja en el 3)
                R.kick(b, 0); R.kick(b, R.p(1, 2), 0.7); R.snare(b, R.p(2), 0.9)
                for q in range(4): R.hat(b, R.p(q), HAT); R.hat(b, R.p(q, 2), HAT_F)
                if k == L: R.redoble(b, R.p(3), 0.4, 0.9)
            if k == 1: R.crash(b); R.timp(b, 0, 7, 4, 108)
        elif tag == 'D':
            r = raiz(sg, b, 0, NB)
            if k < 7:
                R.sl(b, 0, r, R.p(1, 2), 104); R.sl(b, R.p(2), r, R.p(1), 96)
                if k >= 5: R.sl(b, R.p(3), r + 12, R.B, 96)
                R.kick(b, 0, 1.0); R.kick(b, R.p(2, 2), 0.6)
                R.snare(b, R.p(2), 0.7 if k < 5 else 0.9)
                for q in range(4): R.hat(b, R.p(q), [6, 3, 1], 6)
                R.colchon(b, 'trem', TREM, 58 + 4 * k)
                if k >= 5: R.colchon(b, 'coro', CHOIR, 66 + 2 * k, 57)
                if k in (1, 5): R.timp(b, 0, sg.chord(b, 0)[0], 8, 108)
                if k == 5: R.crash(b)
                if k == 6: [R.timp(b, st, 6, 1, 60 + 5 * i) for i, st in enumerate(range(R.S // 2, R.S))]
            elif k == 7:                                             # otra vez a pedalear
                for q in range(4):
                    for g in R.gal: R.sl(b, R.p(q, g), r, 1, 92 + 5 * q); R.hat(b, R.p(q, g), HAT, 6 - q)
                    R.kick(b, R.p(q), 0.9)
                R.redoble(b, 0, 0.2, 0.9); helice(sg, R, b, 1.0, 'helice')
            else:
                for i, st in enumerate((R.p(0), R.p(0, R.gal[1]), R.p(0, R.gal[2]), R.p(1))):
                    R.sl(b, st, r, 1, 112); R.kick(b, st); R.snare(b, st, 0.6 + 0.13 * i); R.acorde('stab', BRASS, b, st, 1, 100, 54, gate=0.6)
                R.golpe(b, R.p(1), 108); R.subida(b, 96)
        elif tag == 'C':                                             # EL ESTRIBILLO
            if k == 4: camina(sg, R, b, NB)
            else: net_bajo(sg, R, b, True)
            net_bateria(sg, R, b, 3, k)
            R.colchon(b, 'coro', CHOIR, 78, 57); R.colchon(b, 'trem', TREM, 76)
            for q in range(4):
                for g in R.gal: R.quinta(b, R.p(q, g), 1 if g else R.gal[1], 100 if g == 0 else 80, 0.85 if g == 0 else 0.5)
            for q in (0, 1): R.acorde('stab', BRASS, b, R.p(q), 1, 100, 54, gate=0.7)      # (los golpes de la célula)
            helice(sg, R, b, 0.8, 'estribillo')                      # (floja: la célula la canta aquí la melodía)
            if k in (1, 5): R.crash(b); R.golpe(b); R.timp(b, 0, 7, 4, 114)
            if circo: pah(80)
            if k == L: R.toms(b, 92)


# ══ 2 · TRAGALODOS ══════════════════════════════════════════════════════════════════════════════════════════════════
SB = 28
P16 = {0: 0, 1: 2, 2: 3, 3: 4, 4: 6, 5: 7, 6: 8, 7: 10, 8: 11, 9: 12, 10: 14, 11: 15, 12: 16}     # paso de 12/8 → de 4/4 recto
RIFF = {'min': (0, 0, 3, 5, 6, 5, 3), 'maj': (0, 0, 4, 7, 9, 7, 4), 'dom': (0, 0, 7, 10, 12, 10, 7)}


def sw_voz(sg, R, v):
    for b, st, n, d in sg.mel:
        tag, k = sg.tag[b - 1], sg.pos[b - 1]
        if tag in ('intro', 'R', 'A') or (tag == 'P' and k < 7):     # abajo: la sierra ronca y el saxo barítono
            R.chip('sawlead', b, st, n - 12, d, I_RONCA, q=F.q_saw, release=3)
            if tag == 'P': R.chip('fagot', b, st, n - 12, d, I_FAGOT, q=F.q_n163, release=3)
            else: R.chip('lead', b, st, n, d, dict(I_VOZ, duty=0.5) if v == 'B' else I_VOZ, release=2)
            if v == 'B': R.gm('bari', BARI, b, st, n - 12, d, 104, gate=0.92)
            continue
        if tag == 'T':                                               # el motor intenta arrancar
            R.chip('lead', b, st, n, d, dict(I_VOZ, drop=[-1.5, -0.7, -0.2]), release=2, gate=0.85)
            R.chip('sawlead', b, st, n - 12, d, I_RONCA, q=F.q_saw, release=2, gate=0.85)
            continue
        R.chip('lead', b, st, n, d, I_VOZ, release=3)
        R.chip('sawlead', b, st, n - 12, d, I_RONCA, q=F.q_saw, release=3)
        if tag in ('C2',) or (tag == 'S2') or tag == 'P': R.chip('dbl', b, st, n, d, J.I_DBL, release=2)
        if v == 'B' and tag in ('C', 'C2'): R.gm('bari', BARI, b, st, n - 24, d, 100, gate=0.92)


def sw_riff(sg, R, b, v, fagot=True, g=None):
    """el riff pegajoso: raíz raíz 3ª 4ª 4ª# 4ª 3ª y la que lleva al siguiente (larga-corta), en slap y fagot una octava arriba"""
    g = g or (lambda x: x if R.S == 12 else P16[x])
    pasos = ((0, 2), (2, 1), (3, 2), (5, 1), (6, 2), (8, 1), (9, 2))
    for i, (st, d) in enumerate(pasos):
        c = sg.chord(b, g(st)); r = raiz(sg, b, g(st), SB)
        iv = RIFF['min' if c[1][1] == 3 else 'dom' if c[0] == 2 else 'maj'][i]
        dd = g(st + d) - g(st)
        if R.rz(b, g(st), r + iv, dd): iv = 5 if iv == 6 and not R.rz(b, g(st), r + 5, dd) else 0
        R.sl(b, g(st), r + iv, dd, 114 if st in (0, 6) else 102 if st % 3 == 0 else 92)
        if fagot: R.gm('fagotgm', FAGOT, b, g(st), r + iv + (12 if r + iv < 46 else 0), dd, 96 if st % 3 == 0 else 80, gate=0.85)
    a = acercarse(sg, R, b, g(11), g(12) - g(11), SB)
    R.sl(b, g(11), a, g(12) - g(11), 98)


def motor(sg, R, b, vs, ritmo):
    """EL MOTOR: la raíz en la sierra, a tirones (no es una nota tenida: resopla)"""
    g = (lambda x: x) if R.S == 12 else P16.get
    for st, d in ritmo:
        n = raiz(sg, b, g(st), 40)
        R.chip('motor', b, g(st), n, max(1, g(st + d) - g(st)), {'vol': [x * vs for x in (6, 11, 14, 12, 8, 5)], 'sus': 3 * vs, 'drop': [-3, -1.5, -0.5]}, q=F.q_saw, release=1, gate=0.8)


def tos(R, b, st, vs=1.0):
    """un golpe de tos: ruido hondo y corto con la caja"""
    R.NZ['tos'].hit(R.sg.t(b, st), [11, 12, 13, 13], [x * vs for x in (13, 9, 5, 2)])


def burbuja(sg, R, b, st0):
    """el acento de la zona: 5ª · raíz · 3ª que suben, donde la melodía se queda quieta (notas del acorde, flojo)"""
    r, q = sg.chord(b, st0)
    f5 = 79 + (r + 7 - 79) % 12
    for st, n in ((st0, f5), (st0 + 1, f5 + 5), (st0 + 2, f5 + 5 + q[1])):
        if not R.rz(b, st, n, 1): R.chip('burb', b, st, n, 1, I_BURB, q=F.q_n163, release=2)


def sw_bateria(sg, R, b, nivel, k, v, medio=False):
    g = (lambda x: x) if R.S == 12 else P16.get
    if medio or (v == 'B' and nivel < 3):                            # la caja, solo en el 3: pesa
        for st, a in ((0, 1.0), (5, 0.85)) + (((9, 0.6),) if k % 2 == 0 else ()): R.kick(b, g(st), a)
        R.snare(b, g(6), 1.0)
        if nivel >= 2: R.snare(b, g(11), 0.35)
    else:
        for st, a in ((0, 1.0), (5, 0.8), (6, 0.9)) + (((2, 0.55), (11, 0.7)) if nivel >= 3 else ()): R.kick(b, g(st), a)
        for st in (3, 9): R.snare(b, g(st), 0.95)
        if nivel >= 2: R.snare(b, g(8), 0.3)
    if v == 'B':                                                     # (el plato recto, en semicorcheas)
        for st in range(16):
            if st % 2 == 0 or nivel >= 2: R.hat(b, st, HAT if st % 4 == 2 else HAT_F if st % 2 == 0 else [2, 1])
    else:
        for st in range(12):
            if st % 3 != 1 or nivel >= 2: R.hat(b, st, [6, 3, 1] if st % 3 == 0 else HAT_F if st % 3 == 2 else [2, 1], 1)
    if k % 4 == 0 and not medio: R.snare(b, g(10), 0.5); R.snare(b, g(11), 0.7)


def sw_final(sg, R, b, v):
    """el último compás de la intro y de R (iguales): tres golpes de tos y silencio"""
    g = (lambda x: x) if R.S == 12 else P16.get
    for i, st in enumerate((0, 2, 3)):
        R.sl(b, g(st), 38 + (0, 0, 12)[i], 1 if i < 2 else 2, 108 + 5 * i)
        R.kick(b, g(st)); R.snare(b, g(st), 0.65 + 0.15 * i); tos(R, b, g(st), 0.8)
        R.acorde('stab', BRASS, b, g(st), 1, 98 + 6 * i, 54, gate=0.7)
    R.golpe(b, g(3), 108); R.timp(b, g(3), 2, 3, 114)
    R.subida(b)


def sw_banda(sg, R, v):
    g = (lambda x: x) if R.S == 12 else P16.get
    RESOPLA, TIRON = ((0, 2), (2, 1), (3, 2), (5, 1), (6, 2), (8, 1), (9, 2), (11, 1)), ((0, 2), (3, 2), (5, 3), (9, 2))
    for b in range(1, sg.NB + 1):
        tag, k, L = sg.tag[b - 1], sg.pos[b - 1], sg.slen[b - 1]
        if k == L and tag in ('intro', 'R'): sw_final(sg, R, b, v); continue
        def contra(vel, k_='organ' if v == 'A' else 'clav', prog=ORGAN if v == 'A' else CLAV, lo=55):
            for q in range(4): R.acorde(k_, prog, b, g(3 * q + 2), 1, vel + (6 if q % 2 else 0), lo, gate=0.7)
        guiro = lambda: [R.dr('guiro', b, g(st), GUIRO_S, vv) for st, vv in ((3, 84), (5, 66), (9, 84))]
        if tag == 'intro' and k <= 4:                                # el motor tose y arranca
            if k <= 2:
                for st in (0, 2, 3) if k == 1 else (0, 2, 3, 6, 8, 9): tos(R, b, g(st)); R.kick(b, g(st), 0.9)
                R.sl(b, g(0), 31, g(2), 106); R.sl(b, g(3), 31, g(2), 100)
                if k == 2: R.sl(b, g(6), 31, g(2), 104); R.sl(b, g(9), 34, g(2), 104)
                motor(sg, R, b, 0.9, ((0, 2), (3, 3)) if k == 1 else ((0, 2), (3, 2), (6, 2), (9, 3)))
                if k == 1: R.crash(b); R.timp(b, 0, 7, 6, 108)
            else:
                sw_riff(sg, R, b, v); motor(sg, R, b, 0.8, RESOPLA)
                sw_bateria(sg, R, b, 1, k, v); guiro()
                if k == 3: R.crash(b)
        elif tag in ('intro', 'R'):
            sw_riff(sg, R, b, v); sw_bateria(sg, R, b, 2, k, v); guiro(); contra(84)
            motor(sg, R, b, 0.7, RESOPLA)
            if tag == 'R': R.colchon(b, 'trem', TREM, 72)
            if tag == 'R' and k == 1: R.crash(b)
            if k == L - 1: R.redoble(b, R.S // 2, 0.3, 0.95); R.toms(b)
        elif tag in ('A', 'A2'):
            sw_riff(sg, R, b, v); sw_bateria(sg, R, b, 1 if tag == 'A' else 2, k, v); guiro()
            contra(92 if tag == 'A' else 88)
            if v == 'B': motor(sg, R, b, 0.8, TIRON)
            if tag == 'A2':
                R.colchon(b)
                if k % 2 == 0: R.acorde('stab', BRASS, b, g(3), 1, 88, 54, gate=0.6); R.acorde('stab', BRASS, b, g(5), 1, 94, 54, gate=0.6)
            if k in (2, 6) or (tag == 'A2' and k == 8): burbuja(sg, R, b, g(2))
            if k == 1: R.crash(b); R.timp(b, 0, 7, 4, 112)
            if k == L: R.toms(b, 86)
        elif tag in ('S', 'S2'):                                     # LA BOCA: acordes, célula y bajo de tuffi
            lleno = tag == 'S2'
            fin = lleno and k == L
            if k == 4: camina(sg, R, b, SB + 12)
            elif lleno and not fin: sw_riff(sg, R, b, v)
            else:
                r = raiz(sg, b, 0, SB)
                R.sl(b, 0, r, g(5), 110); R.sl(b, g(5), r + 12, g(6) - g(5), 98); R.sl(b, g(6), r + 7, g(3), 100)
                if not fin: R.sl(b, g(9), acercarse(sg, R, b, g(9), g(3), SB), g(3), 98)
            motor(sg, R, b, (0.6 + 0.05 * k) * (0.8 if lleno else 1.0), TIRON if k % 4 else RESOPLA)
            if not fin: responde(sg, R, b, 'cana', I_CANA, 63, 1 if R.S == 12 else 2, 'boca', 1.0, gate=0.8)
            R.colchon(b); R.colchon(b, 'trem', TREM, 62 + (12 if lleno else 0) + k)
            if lleno: R.colchon(b, 'coro', CHOIR, 72, 57); contra(84)
            sw_bateria(sg, R, b, 2 if lleno else 1, k, v, medio=not lleno)
            if k == 1: R.crash(b); R.timp(b, 0, 3, 6, 110)
            if k == L: R.redoble(b, g(9) if not lleno else R.S // 2, 0.3, 0.95)
        elif tag == 'T':                                             # LA TOS
            r = raiz(sg, b, 0, SB)
            if k == L:
                for i, st in enumerate((0, 1, 2, 3)):
                    st = g(st); R.sl(b, st, 38 + (0, 0, 0, 12)[i], 1, 104 + 4 * i); R.kick(b, st); R.snare(b, st, 0.5 + 0.15 * i); tos(R, b, st, 0.8)
                R.golpe(b, g(3), 104); R.acorde('stab', BRASS, b, g(3), 2, 104, 54, gate=0.7); R.subida(b, 92)
                continue
            for i, st in enumerate((0, 2, 3) if k % 2 else (0, 2)):
                R.sl(b, g(st), r + (12 if i == 2 else 0), g(st + 1) - g(st) if i != 1 else 1, 112)
                R.kick(b, g(st)); R.snare(b, g(st), 0.8); tos(R, b, g(st))
                R.acorde('stab', BRASS, b, g(st), 1, 102, 54, gate=0.6)
                R.acorde('organ' if v == 'A' else 'clav', ORGAN if v == 'A' else CLAV, b, g(st), 1, 100, 55, gate=0.7)
            motor(sg, R, b, 0.9, ((0, 1), (2, 1), (3, 2)) if k % 2 else ((0, 1), (2, 2)))
            for q in (2, 3) if k % 2 else (1, 2, 3):                 # (el pulso no se pierde: güiro, plato y bajo)
                R.dr('guiro', b, g(3 * q), GUIRO_S, 84); R.hat(b, g(3 * q + 2), HAT_F)
                R.sl(b, g(3 * q), r + (7 if q == 2 else 0), g(2), 92); R.kick(b, g(3 * q), 0.55)
            if k in (1, 5): R.crash(b)
        elif tag == 'P':                                             # LA BOLSA ROTA (fase 2)
            r = raiz(sg, b, 0, SB)
            if k == L:
                for q in range(2):
                    for s_ in (0, 2) if R.S == 12 else (0, 2, 3): R.kick(b, R.p(q, s_)); R.snare(b, R.p(q, s_), 0.5 + 0.2 * q); R.sl(b, R.p(q, s_), 38, 1, 106)
                R.golpe(b, 0, 104); R.subida(b, 96)
                continue
            R.sl(b, 0, r, g(5), 110); R.sl(b, g(5), r, g(6) - g(5), 92); R.sl(b, g(6), r + 7, g(3), 100); R.sl(b, g(9), r + 12, g(3), 96)
            motor(sg, R, b, 0.8, TIRON)
            sw_bateria(sg, R, b, 1 if k < 5 else 2, k, v, medio=True)
            R.colchon(b, 'trem', TREM, 56 + 4 * k)
            if k >= 3: R.colchon(b, 'coro', CHOIR, 60 + 3 * k, 57)
            if k in (1, 5): R.crash(b); R.golpe(b, 0, 100 + 2 * k); R.timp(b, 0, sg.chord(b, 0)[0], 6, 112)
            if k == L - 1: R.redoble(b, 0, 0.2, 0.95)
        elif tag in ('C', 'C2'):                                     # EL ESTRIBILLO
            sw_riff(sg, R, b, v); sw_bateria(sg, R, b, 3, k, v); guiro(); contra(90)
            R.colchon(b, 'coro', CHOIR, 74, 57); R.colchon(b, 'trem', TREM, 74)
            if tag == 'C2' or v == 'B':
                for st in (0, 2, 3, 5, 6, 8, 9, 11): R.quinta(b, g(st), g(st + 1) - g(st), 98 if st % 3 == 0 else 76, 0.8 if st % 3 == 0 else 0.5)
            for st in (0, 5): R.acorde('stab', BRASS, b, g(st), 1, 98, 54, gate=0.7)
            responde(sg, R, b, 'cana', I_CANA, 75, 1 if R.S == 12 else 2, 'estribillo', 0.8, gate=0.7, minimo=R.B + 1)
            if k in (1, 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 4, 114)
            if k == 1: R.golpe(b)
            if k == L: R.toms(b, 92)


# ══ 3 · AJUSTE DE CUENTAS ═══════════════════════════════════════════════════════════════════════════════════════════
EB = 36


def ev_voz(sg, R, v):
    for b, st, n, d in sg.mel:
        tag, k = sg.tag[b - 1], sg.pos[b - 1]
        if tag in ('intro', 'R'):
            if k <= 4 or k == 8:                                     # tuffi, a paso de gigante: trompas
                R.gm('horn', HORNS, b, st, n, d, 110, gate=0.95)
                if v == 'B': R.chip('cita', b, st, n + 12, d, I_CAMPANA, q=F.q_n163, release=4)
                else: R.chip('fan', b, st, n - 12, d, I_SIERRA, q=F.q_saw, release=3)
            if k >= 5 or tag == 'R': R.chip('sawlead', b, st, n - 12, d, I_SIERRA, q=F.q_saw, release=3)
            if k >= 5:
                R.chip('dbl', b, st, n, d, J.I_DBL, release=2)
                if k < 8: R.chip('lead', b, st, n, d, I_VOZ, release=2)      # (sigue a la altura de las trompas)
            continue
        # quién habla: tuffi (el pulso) o Persecución (la sierra)
        tuffi = (tag == 'T' and k <= 2) or (v == 'B' and tag in ('A2', 'A3') and k in (2, 4, 6))
        if tuffi:
            R.chip('lead', b, st, n, d, I_VOZ, release=2, gate=0.9)
            R.citas['literal'] += 1
            continue
        if tag == 'D':                                               # la alarma: el pulso, seca
            R.chip('lead', b, st, n, d, I_VOZ, release=2, gate=0.75 if k <= 6 else 0.9)
            continue
        fuerte = tag in ('A3', 'C', 'C2')
        if v == 'A' or tag not in ('A', 'B'):
            R.chip('sawlead', b, st, n - 12, d, I_SIERRA, q=F.q_saw, release=3)
            R.chip('dbl', b, st, n, d, J.I_DBL, release=2)
        else:                                                        # (B: canta el pulso con su eco)
            R.chip('lead', b, st, n, d, I_VOZ, release=2)
        if fuerte or tag == 'T' or (v == 'B' and tag == 'A2'): R.chip('lead', b, st, n, d, I_VOZ, release=2)      # (T, y A2 en la B: el pulso no suelta la melodía; la sierra marca a Persecución)


def ev_bajo(sg, R, b, v, modo='corcheas'):
    if modo == 'tuffi' or (v == 'B' and modo == 'corcheas'):         # el 3+3+2 de tuffi
        for st, iv, d, vel in ((0, 0, 2, 116), (2, 12, 1, 88), (3, 0, 2, 100), (6, 0, 2, 114), (8, 12, 2, 104), (10, 7, 2, 98), (12, 0, 2, 112)):
            if iv == 7 and sg.chords[b - 1][0] != sg.chords[b - 1][1]: iv = 0
            R.sl(b, st, raiz(sg, b, st, EB) + iv, d, vel)
    else:                                                            # el de Persecución: corcheas que no paran
        for st in range(0, 14, 2): R.sl(b, st, raiz(sg, b, st, EB) + (12 if st % 8 == 4 else 0), 2, 114 if st % 8 == 0 else 98)
    R.sl(b, 14, acercarse(sg, R, b, 14, 2, EB), 2, 100)


def ev_bateria(sg, R, b, nivel, k, v):
    if v == 'B' and nivel >= 2:                                      # rota: bombo 0 · 6 · 10 (3+3+2 cruzado) y cajas fantasma
        for st in (0, 6, 10) + ((3, 14) if nivel >= 3 else ()): R.kick(b, st, 1.0 if st in (0, 10) else 0.8)
        for st in (7, 9, 15): R.snare(b, st, 0.28)
    else:                                                            # la de Persecución: bombo a negras y el 14
        for st in (0, 4, 8, 12, 14) + ((2, 6, 10) if nivel >= 3 else ()): R.kick(b, st, 0.95 if st % 4 == 0 else 0.7)
    for st in (4, 12): R.snare(b, st, 0.95)
    for st in range(16):
        if st not in (4, 12): R.hat(b, st, [5, 2] if st % 2 == 0 else [4, 1], 2, 1)          # la máquina metálica
    if k % 4 == 0:
        for st in range(10, 16): R.snare(b, st, 0.3 + 0.08 * (st - 10)) if st != 12 else None


def ev_quintas(sg, R, b, vel, sts=(0, 3, 6, 8, 11, 14)):
    """los golpes de quinta en 3+3+2 de Persecución (en cuerdas)"""
    for st in sts:
        r = 55 + (sg.chord(b, st)[0] - 55) % 12
        for n in (r, r + 7):
            if not R.rz(b, st, n, 1): R.gm('stab', STRINGS, b, st, n, 1, vel, gate=0.8)


def ev_final(sg, R, b):
    """el último compás de la intro y de R (iguales): golpes en 0 4 8 y la mitad del compás vacía"""
    for i, st in enumerate((0, 4, 8)):
        R.sl(b, st, 43 + (0, 0, -12)[i], 2, 108 + 5 * i)
        R.kick(b, st); R.snare(b, st, 0.7 + 0.12 * i)
        R.acorde('stab2', BRASS, b, st, 2, 102 + 5 * i, 54, gate=0.6); R.quinta(b, st, 2, 104, 0.8); R.timp(b, st, 7, 3, 106 + 5 * i)
    R.golpe(b, 8, 110); R.subida(b)


def ev_banda(sg, R, v):
    for b in range(1, sg.NB + 1):
        tag, k, L = sg.tag[b - 1], sg.pos[b - 1], sg.slen[b - 1]
        if k == L and tag in ('intro', 'R'): ev_final(sg, R, b); continue
        chug = lambda vel: [R.quinta(b, st, 2, vel if st in (0, 6, 12) else vel - 22, 0.85 if st in (0, 6, 12) else 0.45) for st in range(0, 16, 2)]
        arp = lambda parte, vs, lo=67: responde(sg, R, b, 'arp', I_ARP, lo, 2, parte, vs, gate=0.8, q=F.q_pulse)
        if tag in ('intro', 'R'):
            lleno = tag == 'R'
            R.colchon(b, 'coro', CHOIR, 60 + 2 * k, 57); R.colchon(b, 'trem', TREM, 64 + 2 * k)
            if k <= 4 and not lleno:
                r = raiz(sg, b, 0, EB)
                R.sl(b, 0, r, 6, 108); R.sl(b, 6, r + 12, 2, 96); R.sl(b, 8, r, 6, 104); R.sl(b, 14, r + 7, 2, 92)
                R.kick(b, 0); R.kick(b, 6, 0.8); R.taiko(b, 0, 116); R.taiko(b, 6, 94); R.taiko(b, 12, 102, 45)
                if k >= 3: R.snare(b, 8, 0.9)
                for st in range(0, 16, 2 if k >= 3 else 4): R.hat(b, st, [4, 1], 2, 1)
                if k == 4: [R.timp(b, st, 7, 1, 60 + 6 * (st - 8)) for st in range(8, 16)]
            else:
                ev_bajo(sg, R, b, v); ev_bateria(sg, R, b, 2 if lleno else 1, k, v); ev_quintas(sg, R, b, 92)
                if lleno and k <= 4: arp('intro', 0.8)
            if k in (1, 5): R.crash(b); R.golpe(b, 0, 110); R.timp(b, 0, sg.chord(b, 0)[0], 6, 114)
            if k == L - 1: R.redoble(b, 8, 0.35, 0.95); R.toms(b)
        elif tag in ('A', 'A2', 'A3'):
            ev_bajo(sg, R, b, v)
            ev_bateria(sg, R, b, {'A': 1, 'A2': 2, 'A3': 3}[tag], k, v)
            ev_quintas(sg, R, b, 96 if tag != 'A3' else 90)
            if tag == 'A':                                           # el acento de Persecución: 5ª y raíz, flojo, donde calla
                f = ultima(sg, b)
                if f <= 14: [R.chip('burb', b, st, 67 + (sg.chord(b, st)[0] + (7 if i % 2 == 0 else 0) - 67) % 12, 2, W.I_SOFTACC, q=F.q_n163, gate=0.8)
                             for i, st in enumerate(range(f, 16, 2)) if not R.rz(b, st, 67 + (sg.chord(b, st)[0] + (7 if i % 2 == 0 else 0) - 67) % 12, 2)]
            else:
                R.colchon(b)
                if v == 'A' or k not in (2, 4, 6): arp('contra', 1.0 if v == 'A' else 0.7)
            if tag == 'A3':
                R.colchon(b, 'trem', TREM, 76); R.colchon(b, 'coro', CHOIR, 74, 57); chug(98)
            if k == 1: R.crash(b); R.timp(b, 0, 0, 4, 112)
            if k == 1 and tag != 'A2': R.golpe(b, 0, 106)
            if k == L: R.toms(b, 86)
        elif tag == 'B':
            ev_bajo(sg, R, b, v); ev_bateria(sg, R, b, 2, k, v); ev_quintas(sg, R, b, 88, (0, 6, 8, 14))
            R.colchon(b); R.colchon(b, 'trem', TREM, 72)
            if k == 1: R.crash(b); R.timp(b, 0, 5, 4, 110)
            if k == L: R.redoble(b, 8, 0.3, 0.9)
        elif tag == 'T':                                             # TUFFI ASOMA
            if k in (4, 8): camina(sg, R, b, EB)
            elif k <= 2:                                             # (la banda se aparta: se oye quién es)
                for st in (0, 6, 12): R.sl(b, st, raiz(sg, b, st, EB), 3 if st < 12 else 4, 110); R.kick(b, st, 0.95); R.taiko(b, st, 104)
            else: ev_bajo(sg, R, b, v, 'tuffi')
            if k >= 3: ev_bateria(sg, R, b, 2 if k < 5 else 3, k, v)
            else:
                for st in range(0, 16, 2): R.hat(b, st, [4, 1], 2, 1)
                if k == 2: R.redoble(b, 12, 0.4, 0.9)
            R.colchon(b, 'trem', TREM, 70 + 2 * k)
            for st in (0, 6, 12) if k > 2 else (): R.acorde('stab2', BRASS, b, st, 2, 94, 54, gate=0.6)
            if k >= 5: R.colchon(b, 'coro', CHOIR, 72, 57)            # (sin arpegio: la célula en 3+3+2 la canta la melodía)
            if k in (1, 5): R.crash(b); R.timp(b, 0, 8, 4, 112)
            if k == 1: R.golpe(b)
            if k == L: R.toms(b, 90)
        elif tag == 'D':                                             # LA ALARMA, con el bajo del usuario
            if k <= 4: camina(sg, R, b, EB)
            elif k <= 6: [R.sl(b, st, raiz(sg, b, 0, EB) + (12 if st == 6 else 0), 6 if st != 6 else 2, 108) for st in (0, 6, 8)]
            elif k == 7: ev_bajo(sg, R, b, v, 'persecucion')
            if k == L:
                for st in (0, 2, 4, 6, 8): R.kick(b, st); R.sl(b, st, 43 if st < 8 else 31, 2, 110)
                R.redoble(b, 0, 0.3, 0.6); R.golpe(b, 8, 110); R.subida(b, 96)
                continue
            if k <= 6:
                R.kick(b, 0, 0.95); R.kick(b, 6, 0.6)
                if k >= 3: R.snare(b, 8, 0.8)
                for st in range(0, 16, 2): R.hat(b, st, [4, 1] if st % 4 else [5, 2], 2, 1)
                R.colchon(b, 'trem', TREM, 58 + 3 * k)
                if k >= 5: R.colchon(b, 'coro', CHOIR, 60, 57)
                if k == 5: R.golpe(b); R.crash(b); R.timp(b, 0, 1, 8, 116)          # (Re♭: el giro oscuro)
                if k == 1: R.crash(b)
            else:
                ev_bateria(sg, R, b, 1, k, v); R.redoble(b, 8, 0.4, 0.9); R.colchon(b, 'trem', TREM, 80); chug(92)
        elif tag in ('C', 'C2'):                                     # LA FUSIÓN
            if k == 4: camina(sg, R, b, EB)
            else: ev_bajo(sg, R, b, v)
            ev_bateria(sg, R, b, 3, k, v)
            for st in (0, 6, 12): R.acorde('stab2', BRASS, b, st, 2, 102, 54, gate=0.6)
            arp('fusion', 1.0, 67 if tag == 'C' else 67)
            R.colchon(b, 'coro', CHOIR, 78, 57); R.colchon(b, 'trem', TREM, 76); chug(100)
            R.taiko(b, 0, 108); R.taiko(b, 6, 90); R.taiko(b, 12, 98, 45)
            if k in (1, 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 4, 114)
            if k == 1: R.golpe(b)
            if k == L: R.toms(b, 94)


ARREGLO = {'netcopter_boss': (net_voz, net_banda), 'swampsucker_boss': (sw_voz, sw_banda), 'evil_monster_boss': (ev_voz, ev_banda)}

# ══ LA MEZCLA (dB frente a la voz; lo que no es voz sube además BACKING) ════════════════════════════════════════════
LV0 = {'lead': 0, 'sawlead': -2, 'horn': -1, 'fan': -6, 'dbl': -11, 'xilo': -8, 'bari': -8, 'tuba': -8, 'fagot': -5,
       'cita': -7, 'cana': -8, 'arp': -9, 'helice': -14, 'motor': -10, 'burb': -13, 'pad': -11, 'trem': -10, 'coro': -11.5, 'gtr': -9,
       'pizz': -8, 'acord': -10, 'organ': -9, 'clav': -10, 'stab': -9, 'stab2': -9, 'hit': -6, 'fagotgm': -10,
       'bass': -2, 'kick': -1, 'snare': 0, 'hat': -10, 'metal': -10, 'tos': -6, 'crash': -7, 'timp': -4, 'taiko': -7, 'toms': -5, 'guiro': -13, 'revcym': -9}
LV = {'netcopter_boss': {'A': {'lead': -2, 'sawlead': -4}, 'B': {'lead': -2, 'sawlead': -4}},
      'swampsucker_boss': {'A': {'lead': -2.7, 'sawlead': -4.7, 'cana': -9, 'gtr': -10.5}, 'B': {'lead': -2.5, 'sawlead': -4.5, 'bari': -9, 'gtr': -11, 'cana': -9}},
      'evil_monster_boss': {'A': {'lead': -2, 'sawlead': -1.5, 'snare': -1, 'gtr': -10.5, 'dbl': -12, 'arp': -9.5}, 'B': {'lead': -1.8, 'sawlead': -2.4, 'snare': -1, 'gtr': -10.5}}}
VOZ_G = ('lead', 'sawlead', 'horn')
DOBLES = ('fagot', 'dbl', 'xilo', 'bari', 'fan')                       # (tocan la melodía)
BAT_G = ('kick', 'snare', 'hat', 'metal', 'tos', 'crash', 'timp', 'taiko', 'toms', 'guiro', 'revcym')
LADO = {'stab': 0.2, 'stab2': -0.2, 'gtr': -0.3, 'coro': 0.2, 'trem': -0.2, 'hat': 0.25, 'helice': 0.35, 'cita': -0.35, 'cana': -0.35, 'arp': 0.35,
        'dbl': -0.15, 'pizz': -0.25, 'acord': 0.25, 'organ': 0.25, 'clav': 0.25, 'guiro': -0.35, 'burb': 0.35, 'motor': -0.15, 'toms': -0.3, 'taiko': 0.1, 'xilo': 0.15}
BACKING = 3.5


def cancion(track, v):
    p = PISTAS[track]
    J.TRACKS[track] = dict(secs=p['secs'], bpm=p['bpm'][v], scale=p['scale'], tonic=p['tonic'], lufs=LUFS)
    return J.Song(track, v)


def construye(track, v):
    sg = cancion(track, v)
    paso = sg.BAR * SR / sg.steps[0]
    F.FRAME_S = paso / PISTAS[track]['fr'][v]; F.FPS = SR / F.FRAME_S          # (frames justos por paso)
    R = Rig(sg)
    voz, banda = ARREGLO[track]
    voz(sg, R, v); banda(sg, R, v)
    n, at = int(round(sg.NB * sg.BAR * SR)), int(round(sg.INTRO * sg.BAR * SR))
    L = n + 5 * SR
    with contextlib.redirect_stdout(io.StringIO()): S = M.on_time_stems(R, L, n, at / SR)      # (GM: cada capa, a tiempo)
    def cut(x):
        x = x[:L] - x[0]
        return np.concatenate([x, np.zeros(L - len(x))]) if len(x) < L else x
    y = GM.cached(R.slap, L)
    S['bass'] = np.concatenate([y[M.GM_LAT:], np.zeros(M.GM_LAT)])
    for k, tipo in CHIP.items():
        c = R.Cn[k]
        if np.abs(c.v).max() <= 0: continue
        x = {'pulso': lambda: F.pulse_dac(F.render_pulse(c)), 'sierra': lambda: F.render_saw(c) * 0.0035, 'onda': lambda: F.render_wave(c, ONDAS) * 0.0075}[tipo]()
        k2 = 'pad' if k.startswith('pad') else k
        S[k2] = S.get(k2, 0) + cut(x)
    cero = F.tnd_dac(np.full(R.NS, 64 / 22638.0))
    ruido = lambda k: cut(F.tnd_dac(R.NZ[k].render() / 22638.0 * 12))
    S.update(kick=cut(F.tnd_dac((R.dk + 64) / 22638.0) - cero), snare=cut(F.tnd_dac((R.sn + 64) / 22638.0) - cero) + ruido('snare'),
             hat=ruido('hat'), crash=ruido('crash'), tos=ruido('tos'))
    if track == 'evil_monster_boss' and v == 'B': S['lead'] = GN.delay(S['lead'], 3 * sg.BAR / 16, 0.28, 2, 4000)[:L]      # (el eco de la casa)
    from scipy.signal import butter, sosfilt
    hp = butter(2, 30, btype='high', fs=SR, output='sos')
    S = {k: sosfilt(hp, x) for k, x in S.items() if np.abs(x).max() > 1e-9}
    lv = {**LV0, **LV[track][v]}
    g = GN.level(S, {k: lv[k] + (0 if k in VOZ_G else BACKING) for k in S}, 'sawlead')
    # sin GN.fold: la intro y el bucle acaban con el MISMO compás, así que su cola ya está al principio del bucle
    x = sum(S[k] * g[k] for k in S)
    lado = sum(S[k] * g[k] * w for k, w in LADO.items() if k in S)
    cola = 10 * np.log10(np.mean(x[n:n + SR // 2] ** 2) / np.mean(x[at:n] ** 2) + 1e-12)
    st = F.master(np.stack([(x + lado)[:n], (x - lado)[:n]], 1), lufs=LUFS, ceiling=CEILING)
    return sg, R, {k: s[:n] for k, s in S.items()}, g, st, n, at, cola


# ══ LOS NÚMEROS (no oyen) ═══════════════════════════════════════════════════════════════════════════════════════════
BANDAS = ((30, 150), (150, 500), (500, 2000), (2000, 6000), (6000, 16000))


def reparto(y):
    m = y.mean(1) if y.ndim == 2 else y
    f = np.fft.rfftfreq(1 << 14, 1 / SR); w = np.hanning(1 << 14)
    P_ = sum(np.abs(np.fft.rfft(m[i:i + (1 << 14)] * w)) ** 2 for i in range(0, len(m) - (1 << 14), 1 << 14))
    e = np.array([P_[(f >= a) & (f < b)].sum() for a, b in BANDAS])
    return 100 * e / e.sum(), (P_ * f).sum() / P_.sum()


def informe(track, v, sg, R, S, g, y, n, at, cola):
    p = PISTAS[track]
    bar = sg.BAR * SR
    print(f'── {track} "{p["title"]}" {v} "{p["vname"][v]}": {sg.bpm} BPM, {"4/4" if sg.steps[0] == 16 else "12/8"}, intro {sg.INTRO} c. = {at} muestras '
          f'({at / SR:.3f} s) + bucle {sg.NB - sg.INTRO} c. = {n - at} muestras ({(n - at) / SR:.3f} s)')
    e = {k: np.mean((S[k][at:n] * g[k]) ** 2) for k in S}; tot = sum(e.values())
    grp = lambda ks: 100 * sum(e.get(k, 0) for k in ks) / tot
    voz, bat, baj = grp(VOZ_G), grp(BAT_G), grp(('bass',))
    bandas, cen = reparto(y[at:])
    print(f'  {F.loudness(y[at:]):.1f} LUFS (bucle), pico {np.abs(y).max():.2f} · energía: voz {voz:.0f} %, batería {bat:.0f} %, bajo {baj:.0f} %, resto {100 - voz - bat - baj:.0f} % · '
          f'bandas <150/500/2k/6k/> {"/".join(f"{x:.0f}" for x in bandas)}')
    print('  ' + ' '.join(f'{k} {100 * x / tot:.1f}' for k, x in sorted(e.items(), key=lambda q: -q[1])))
    lb, lo, out, _ = J.check(sg)
    mn = T.melody_numbers(sg)
    print(f'  melodía: {mn["notes"]} notas {mn["lo"]}-{mn["hi"]} · acorde {100 * mn["ct"]:.0f} % · grado {100 * mn["step"]:.0f} % · repetidas {100 * mn["rep"]:.0f} % · '
          f'largas {100 * mn["long"]:.0f} % · contratiempo {100 * mn["off"]:.0f} % · {mn["notes"] / (n / SR):.1f} notas/s')
    don = lambda q: f'{sg.tag[q[0] - 1]}{sg.pos[q[0] - 1]}.{q[1]} {q[2]}'
    print(f'  largas fuera del acorde: {[don(q) for q in lb] or "ninguna"} · sueltas: {[don(q) for q in lo] or "ninguna"} · fuera de escala: {[don(q) for q in out] or "ninguna"}')
    tot_cl = 0
    for k, notas in R.notes.items():
        if k in VOCES or k in ('xilo', 'bari', 'tuba', 'fagot', 'fan', 'cita') and track != 'netcopter_boss' or k in ('xilo', 'tuba', 'fagot'): continue
        cl = [c for c in J.clashes(sg, sg.mel, notas) if not all(T._pc(x) in {t % 12 for t in sg.tones(c[0], c[1])} for x in c[2:])]
        tot_cl += len(cl)
        if cl: print(f'  choques melodía / {k} (≥ corchea): {len(cl)} {[don(c) + "/" + c[3] for c in cl[:6]]}')
    print(f'  choques melodía / resto: {tot_cl}')
    pt = sorted({k.split('/')[0] for k in R.citas if '/' in k})
    print('  célula de tuffi (notas tocadas / pedidas): ' + ' · '.join(f'{k} {R.citas[k + "/tocadas"]}/{R.citas[k + "/pedidas"]}' for k in pt)
          + f' · bajo del usuario ×{R.citas["bajo"]} · notas literales {R.citas["literal"]}')
    from scipy.signal import butter, sosfilt
    bp = butter(2, [1000, 5000], btype='band', fs=SR, output='sos')
    rms = lambda z: np.sqrt(np.mean(sosfilt(bp, z[at:n]) ** 2))
    lv_ = rms(sum(S[k] * g[k] for k in VOZ_G if k in S))
    print('  en 1-5 kHz, frente a la voz: ' + ' '.join(f'{k} {100 * q:.0f} %' for k, q in sorted(((k, rms(S[k] * g[k]) / lv_) for k in S if k not in VOZ_G), key=lambda q: -q[1]) if q > 0.2))
    tramo = lambda b0, L_: (int((b0 - 1) * bar), int((b0 - 1 + L_) * bar))
    db = lambda a, b_: 10 * np.log10(np.mean(y[a:b_] ** 2) + 1e-12)
    ref = db(*tramo(sg.starts[1], sg.slen[sg.starts[1] - 1]))
    secs = ' '.join(f'{sg.tag[b0 - 1]} {db(*tramo(b0, sg.slen[b0 - 1])) - ref:+.1f}' for b0 in sg.starts)
    print('  sonoridad por sección vs A (dB): ' + secs)
    vz = sosfilt(bp, sum(S[k] * g[k] for k in VOZ_G + DOBLES if k in S))
    ac = sosfilt(bp, sum(S[k] * g[k] for k in S if k not in VOZ_G + BAT_G + DOBLES))
    db2 = lambda z, a, b_: 10 * np.log10(np.mean(z[a:b_] ** 2) + 1e-12)
    print('  la voz sobre el acompañamiento en 1-5 kHz (dB): ' + ' '.join(
        f'{sg.tag[b0 - 1]} {db2(vz, *tramo(b0, sg.slen[b0 - 1])) - db2(ac, *tramo(b0, sg.slen[b0 - 1])):+.1f}' for b0 in sg.starts))
    ln, bars, jr, dbs, ji, dbi = M.seam_numbers(y, at, bar, [(b0 - 1) * bar for b0 in sg.starts[2:]])
    w = int(0.025 * SR)
    env = lambda z: np.sqrt(np.convolve(z.mean(1) ** 2, np.ones(w) / w, mode='valid')[::w])
    a_, b_ = env(y[at - int(bar):at]), env(y[n - int(bar):n])
    same = np.corrcoef(a_, b_)[0, 1]
    print(f'  BUCLE: {bars:.4f} compases; costura: salto {jr:.2f}× el de un tiempo 1 de sección, {dbs:+.1f} dB; intro → bucle {ji:.2f}×, {dbi:+.1f} dB; '
          f'último compás intro / bucle: correlación {same:.3f}, {20 * np.log10(b_.mean() / a_.mean()):+.2f} dB; cola tras el final {cola:.1f} dB')
    return dict(secs=secs, voz=voz, bat=bat, baj=baj, ncl=tot_cl, jr=jr, same=same, bandas=bandas, mn=mn)


def mide_ogg(base):
    """lo que carga el juego: muestras, pico, LUFS y el volumen de catálogo (la fórmula de levels.py: jefes a −14)"""
    import soundfile as sf
    out = {}
    for p in ('intro', 'loop'):
        x, sr = sf.read(f'{base}_{p}.ogg')
        lu = F.loudness(x)
        out[p] = (len(x), np.abs(x).max(), lu)
        print(f'    {os.path.basename(base)}_{p}.ogg: {len(x)} muestras, pico {np.abs(x).max():.3f}, ≥ 1: {(np.abs(x) >= 1).sum()}, {lu:.2f} LUFS')
    vol = min(1.0, round(10 ** ((-14.0 - out['loop'][2]) / 20), 2))
    print(f'    volumen de catálogo: 10^((−14 − {out["loop"][2]:.2f})/20) = {vol:.2f} → {out["loop"][2] + 20 * np.log10(vol):.1f} LUFS en el juego')
    return out, vol


def compara():
    """¿se parecen? series de intervalos y golpes de la melodía frente a tuffi y entre ellas; y el sonido de los bucles"""
    mel = {f'{t}_{v}': cancion(t, v) for t in PISTAS for v in 'AB'}
    mel['tuffi'] = J.Song('tuffi', 'A')
    J.TRACKS['evil_ship'] = dict(secs=lambda v: [('intro', 'Cm', [''], 16, ''), ('A', K.E_CHA, K.XA + [K.XE1], 16, ''), ('A2', K.E_CHA, K.XA + [K.XE2], 16, ''), ('B', K.E_CHB, K.XB, 16, '')], bpm=160, scale=K.E_SCALE, tonic=(0, MIN))
    mel['persecucion'] = J.Song('evil_ship', 'A')
    def gram(sg, L_=5):
        ns = [m[2] for m in sg.mel if m[0] > sg.INTRO]; iv = np.diff(ns)
        return collections.Counter(tuple(iv[i:i + L_]) for i in range(len(iv) - L_ + 1))
    def golpes(sg):
        c = np.zeros(48)
        for b, st, n, d in sg.mel:
            if b > sg.INTRO: c[int(round(st * 48 / sg.steps[b - 1]))] += 1
        return c / np.linalg.norm(c)
    ks = list(mel); G_ = {k: gram(x) for k, x in mel.items()}; O_ = {k: golpes(x) for k, x in mel.items()}
    print('── PARECIDO: % de las series de 5 intervalos de la fila que están también en la columna / coseno de los golpes en el compás')
    print(' ' * 21 + ' '.join(f'{k[:9] + k[-2:]:>12s}' for k in ks))
    for a in ks:
        print(f'{a:20s} ' + ' '.join(f'{100 * sum(c for q, c in G_[a].items() if q in G_[b]) / sum(G_[a].values()):5.0f}% /{O_[a] @ O_[b]:4.2f}' for b in ks))
    # la serie de intervalos seguidos más larga en común con la MELODÍA DEL USUARIO (sus 8 compases: 64 notas)
    iv = lambda ns: [int(q) for q in np.diff(ns)]
    usu = iv([m[2] for i, x in enumerate(T.THEME) for m in W.P(i + 1, x)])
    for k, x in mel.items():
        if k == 'tuffi': continue
        mio = iv([m[2] for m in x.mel]); L_ = np.zeros((len(mio) + 1, len(usu) + 1), int)
        for i, p in enumerate(mio):
            for j, q in enumerate(usu):
                if p == q: L_[i + 1, j + 1] = L_[i, j] + 1
        print(f'  {k:20s} como mucho {L_.max() + 1:2d} notas seguidas de las 64 de tuffi')
    # las células rítmicas (tres distancias seguidas entre golpes, en semicorcheas): coseno entre pistas
    def celulas(sg):
        q = [sg.q(m[0], m[1]) for m in sg.mel if m[0] > sg.INTRO]; d = np.round(np.diff(q), 1)
        return collections.Counter(tuple(d[i:i + 3]) for i in range(len(d) - 2))
    C_ = {k: celulas(x) for k, x in mel.items()}
    cos = lambda a, b: sum(a[k] * b[k] for k in a) / np.sqrt(sum(x * x for x in a.values()) * sum(x * x for x in b.values()))
    print('  células rítmicas (coseno):')
    for a in ks: print(f'  {a:20s} ' + ' '.join(f'{cos(C_[a], C_[b]):12.2f}' for b in ks))
    import soundfile as sf
    print('── EL SONIDO (bucles, ogg): ataques/s (subidas del flujo espectral) · centroide medio (Hz) · bandas <150/500/2k/6k/> %')
    fich = {f'{t}_{v}': os.path.join(PRUEBAS, f'{t}_{v}_{PISTAS[t]["vname"][v]}_loop.ogg') for t in PISTAS for v in 'AB'}
    fich.update({k: os.path.join(F.MUSIC_DIR, 'bosses', f'{k}_loop.ogg') for k in ('tuffi', 'evil_ship_boss', 'tifon', 'resaca')})
    for k, f in fich.items():
        if not os.path.exists(f): continue
        x, sr = sf.read(f); m = x.mean(1)
        h, w = 441, 1024
        fr_ = np.lib.stride_tricks.sliding_window_view(m, w)[::h] * np.hanning(w)
        E = np.abs(np.fft.rfft(fr_, axis=1)); lg = np.log1p(50 * E)
        fl = np.maximum(0, np.diff(lg, axis=0)).mean(1)
        lim = np.convolve(fl, np.ones(31) / 31, mode='same') * 1.3
        pic = (fl[1:-1] > fl[:-2]) & (fl[1:-1] >= fl[2:]) & (fl[1:-1] > lim[1:-1])
        ba, cen = reparto(x)
        fq = np.fft.rfftfreq(w, 1 / sr)
        print(f'  {k:20s} {pic.sum() / (len(m) / sr):4.1f}/s  {np.mean((E * fq).sum(1) / (E.sum(1) + 1e-9)):5.0f} Hz  {"/".join(f"{q:.0f}" for q in ba)}  {F.loudness(x):.1f} LUFS')


mmss = lambda t: f'{int(t // 60)}:{t % 60:04.1f}'
PARTES = {
    'netcopter_boss': dict(intro='la hélice arranca; la llamada a galope', A='el tema', A2='el tema con la banda', L='la risa (paradas)',
                           X='la travesía: TUFFI (acordes, arpegio en notas largas y en la campana)', X2='la travesía, llena', D='el globo revienta (grave, lento)',
                           A3='vuelve el tema, a la octava', C='estribillo: TUFFI dentro del galope', R='vuelta a la fanfarria'),
    'swampsucker_boss': dict(intro='el motor tose y arranca', A='el tema, abajo', A2='el tema, arriba', S='la boca: TUFFI (acordes; arpegio del revés y en tresillos)',
                             S2='la boca, llena', T='la tos (paradas)', P='la bolsa rota (grave)', C='estribillo', C2='estribillo con todo', R='vuelta'),
    'evil_monster_boss': dict(intro='TUFFI a paso de gigante; contesta Persecución', A='Persecución', A2='Persecución + arpegio de TUFFI (B: duelo)', B='el puente de Persecución',
                              T='TUFFI asoma (dos compases tal cual)', D='la alarma + el bajo de TUFFI', A3='Persecución con todo + TUFFI', C='la fusión: Persecución sobre los acordes de TUFFI',
                              C2='la fusión, a la octava', R='vuelta'),
}


CAMBIOS = '''QUÉ HA CAMBIADO EN LA v2 (la de antes está en la carpeta v1/, con los mismos nombres)
Mismos temas, forma, tonos, tempos y duraciones. Tiempos de la previa (A / B cuando no coinciden).

  Cacharro Volador
   0:37 0:40 0:43  la risa: el acompañamiento, más flojo debajo del ja-ja (solo A)
   0:48 y 1:00     la travesía: la campana (tuffi) ya no toca encima de la melodía; contesta cuando se queda quieta
   1:12 - 1:21     el globo revienta: la sierra saltaba de octava de una nota a otra; ahora va siempre en la misma
   1:16            una nota más para subir a la frase siguiente sin salto
   1:24 y 1:52     vuelve el tema / fanfarria: lo mismo con la voz aguda que dobla la melodía
   1:36            estribillo: fuera la campana y la hélice más floja (peleaban con el galope)
   0:46 0:54 1:06 1:45   solo B: el ritmo de tres notas cojeaba al pasarlo a tarantela; ahora son iguales
  Tragalodos
   0:41 / 0:39     el final del tema sube hacia la boca (antes caía y había un salto enorme)
   0:43 - 1:11 / 0:41 - 1:09   la boca: la caña (tuffi) contesta en vez de sonar sin parar; la voz que dobla no salta de octava
   0:48 y 1:02 / 0:46 y 1:00   la primera mitad de la frase acaba en una nota larga, en vez de caer
   1:40 - 2:08 / 1:36 - 2:03   estribillo: la caña solo bajo las notas largas; coro más flojo
  Ajuste de Cuentas
   0:06 y 1:49     cuando contesta Persecución, la melodía ya no baja de octava; coro más flojo
   0:23 y 1:09     el arpegio de tuffi contesta a Persecución en vez de sonar encima
   0:49 - 0:57     tuffi asoma: el pulso sigue cantando cuando entra la sierra; sin arpegio cruzado
   1:01            la alarma: el cuarto compás, igual que el primero
   1:20 - 1:43     la fusión: el arpegio solo contesta; coro más flojo
   0:23 0:30 1:16  solo B: el pulso canta los dos papeles del duelo, y la tercera respuesta de tuffi va a la altura de las otras
  (Las melodías de Persecución no se han tocado.)
'''


def leeme():
    t = ['TEMAS DE LOS JEFES FLAPPY Y DEL MONSTRUO MALVADO — previas A y B', '',
         'El compositor NO LOS HA ESCUCHADO: comprobados solo con números. El oído es el tuyo.', '',
         'La idea: tuffi queda para el jefe final; cada jefe tiene su tema y cita trozos de tuffi (su arpegio de tres notas, sus',
         'acordes y tu bajo que baja). A = la recomendada (estilo de la casa, instalada en assets) · B = más atrevida.', '',
         'ARCHIVOS: <pista>_<variante>_preview.ogg / .mp3 (intro + el bucle dos veces), _costura.ogg (fin del bucle → principio),',
         '_intro.ogg y _loop.ogg (como en el juego), .mid.', '', CAMBIOS]
    dif = {'netcopter_boss': ('Redcóptero (Valle). Si menor, 160.', 'A hélice: 4/4 a galope, pulso y sierra de consola.', 'B circo: la misma melodía en tarantela (12/8), con xilófono, acordeón y tuba.'),
           'swampsucker_boss': ('Chupaciénagas (Pantano). Sol menor.', 'A resoplido: 12/8 a 135, balanceo pesado, sierra ronca, órgano y güiro.', 'B lodazal: 4/4 a 140, la caja solo en el 3, motor a tirones, saxo barítono y clavinete.'),
           'evil_monster_boss': ('El Monstruo Malvado (final de isla). Remezcla de Persecución, Do menor, 168.', 'A persecución: manda Persecución; tuffi por debajo y en la fusión final.', 'B duelo: Persecución y tuffi se turnan compás a compás; batería rota y bajo en 3+3+2.')}
    for tr, p in PISTAS.items():
        t += [f'══ {tr} «{p["title"]}» — {dif[tr][0]}', '   ' + dif[tr][1], '   ' + dif[tr][2]]
        for v in 'AB':
            sg = cancion(tr, v)
            t.append(f'   {v}: ' + ' · '.join(f'{mmss((b0 - 1) * sg.BAR)} {sg.tag[b0 - 1]}' for b0 in sg.starts) + f' · {mmss(sg.NB * sg.BAR)} vuelve el bucle')
        t += [f'      {k}: {x}' for k, x in PARTES[tr].items()] + ['']
    t += ['PARA JUZGAR DE OÍDO: si las melodías se cantan; si tuffi se reconoce sin comerse el tema; el volumen de la voz; en el',
          'Redcóptero, si la risa hace gracia; en el Chupaciénagas, si pesa pero empuja; en el Monstruo, si sigue siendo Persecución.', '',
          'Instalar otra variante: INSTALL=1 NETCOPTER=B SWAMPSUCKER=B EVIL=B ~/.venvs/fm-music/bin/python tools/music/jefes_flappy.py [pista]']
    return '\n'.join(t) + '\n'


if __name__ == '__main__':
    pistas = [a for a in sys.argv[1:] if a in PISTAS] or list(PISTAS)
    vs = [a for a in sys.argv[1:] if a in 'AB'] or ['A', 'B']
    os.makedirs(PRUEBAS, exist_ok=True)
    solo = os.environ.get('REPORT')
    for tr in pistas:
        for v in vs:
            if os.environ.get('INSTALL') and os.environ.get(PISTAS[tr]['env'], 'A') != v: continue
            res = construye(tr, v)
            informe(tr, v, *res)
            if solo: continue
            sg, R, y, n, at = res[0], res[1], res[4], res[5], res[6]
            if os.environ.get('INSTALL'):
                base = os.path.join(F.MUSIC_DIR, 'bosses', tr)
                J.export(y, at, base); J.write_mid(os.path.join(F.MID_DIR, tr + '.mid'), sg, R)
                print(f'  instalada {v}'); mide_ogg(base)
                continue
            base = os.path.join(PRUEBAS, f'{tr}_{v}_{PISTAS[tr]["vname"][v]}')
            J.export(y, at, base); J.write_mid(base + '.mid', sg, R); mide_ogg(base)
            pv = np.concatenate([y, y[at:]])
            J.enc(pv, base + '_preview.ogg'); T.enc_mp3(pv, base + '_preview.mp3')
            w = 8 * SR
            J.enc(np.concatenate([y[n - w:n], y[at:at + w]]), base + '_costura.ogg')
    if not solo and not os.environ.get('INSTALL'):
        open(os.path.join(PRUEBAS, 'LEEME.txt'), 'w').write(leeme()); print(f'  previas en {PRUEBAS}')
    if os.environ.get('COMPARA'): compara()
