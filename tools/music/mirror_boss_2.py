#!/usr/bin/env python3
# tools/music/mirror_boss_2.py — "AÑICOS": la música de la FASE 2 del jefe final, el Espejo (id `mirror_boss_2`).
#
# La historia: matas al Espejo, suena una falsa victoria, y de pronto se levanta, arranca todos los fragmentos del
# espejo roto (orbitan a su alrededor), el suelo se rompe y caes a una ARENA DE CRISTAL para la pelea de verdad.
# Esta pista suena durante esa pelea.
#
# El encargo del usuario (2026-12-22): "algo similar a lo que ya tenemos (el tema del Espejo) pero mucho más ÉPICO y
# ENERGÉTICO, PERO con la diferencia principal de hacer mucho más énfasis en la parte 'hero' — la antigua parte de
# 'level' — como MOTIVO PRINCIPAL".
#
# El mismo mundo sonoro que mirror_boss.py (es el mismo jefe): 12/8 al galope, Fa# menor armónico, sierra VRC6 de
# melodía con el pulso que la dobla, bajo slap, coro y campanas N163, batería DPCM. Lo que cambia:
#   · EL TEMA DEL HÉROE (T_F de mirror_boss.py: la muestra de la antigua música de nivel) es el EJE: abre el bucle,
#     vuelve con más capas, canta en el respiro, y el clímax es él, martilleado y en octavas. En la fase 1 sonaba una
#     sola vez, 8 compases, como invitado.
#   · EL ESPEJO CONTESTA: su motivo (la llamada del revés: Do#-Sol#-Mi#-Do#, el acorde de dominante bajando) responde
#     al héroe donde el héroe se para (su compás 4, rearmonizado sobre Do#), con otra voz: un pulso fino y las
#     campanas, "el cristal". Su propio tema (T_A) suena UNA vez, al galope, como sección contrastante; en el
#     desarrollo los dos se pelean compás a compás (el DUELO); en el primer clímax su reflejo (la inversión diatónica
#     del héroe) suena debajo.
#   · MÁS ENERGÍA: 166 negras con puntillo/min (158 en la fase 1), doble bombo en los clímax y la furia, timbales en
#     cada compás del clímax, una tercera octava (pulso) sobre la melodía en lo más fuerte.
#
# ARMONÍA del tema del héroe (para que las notas largas sean del acorde, music-guide §4.2): Sim7 · Do#7 · Fa#m7–Mi ·
# Fa#m | Sim · Do#m · Re · Mi. Igual que la fase 1 salvo el compás 3 (su Sol# largo cae ahora sobre Mi) y el 6 (Do#m
# en vez de Do#: la melodía canta Mi natural; sobre Do# mayor chocaba con el Mi#). El compás 8 conserva las
# APOYATURAS del original (La sobre Mi que resuelve en Sol# / sube a Si): se listan aparte, no son errores.
#
# FORMA (12/8, ♩. = 166, compás de 1,446 s):
#   INTRO 4 (suena una vez: el motivo del espejo despacio en campanas y coro sobre Do#; luego el mismo motivo del
#     revés, subiendo — el héroe —; y el compás de GOLPES con un tiempo de silencio antes de que entre el héroe)
#   H1 8  el tema del héroe, entero (sierra + pulso, coro, galope)
#   H2 8  el héroe otra vez, más capas (campanas, arpegio, pulso una octava arriba) y el ESPEJO contestando en el 4
#   M 8   el tema del ESPEJO (T_A de la fase 1) al galope, con su inversión debajo
#   B 8   el DUELO: el héroe pregunta (sierra), el espejo contesta (cristal); compases 5-7, medio compás cada uno; aquí
#         suena LA LLAMADA de verdad (Do#-Fa#-La-Do#) una vez, sobre Fa#m
#   C 8   RESPIRO: el tema del héroe en la caja de música y la voz suave, sin caja (−6 dB)
#   D 4   SUBIDA sobre la dominante: arpegios en hemiolia que trepan, redoble, el motivo del espejo del revés martilleado
#   H3 8  CLÍMAX 1: el héroe martilleado (al galope), en tres octavas, con su reflejo debajo, doble bombo, timbales
#   G 8   FURIA: el tema del héroe hecho riff de corcheas (notas repetidas y saltos), el espejo a golpes en el 4
#   H4 8  CLÍMAX 2 (el techo): el héroe con el espejo contestando, y una respuesta nueva una octava arriba que acaba
#         en Fa#6, la nota más alta de la pieza, en quintas
#   K 4   CIERRE, el camino de vuelta: la cabeza del héroe ancha sobre Re · Mi, el espejo que se levanta (Do#) y el
#         MISMO compás de golpes y silencio que cierra la intro → H1 entra igual que la primera vez
#   = intro 4 + bucle 72 compases (104,1 s).
#
#   ~/.venvs/fm-music/bin/python tools/music/mirror_boss_2.py
#       → previas en ~/FlappyMonster_pruebas/musica/espejo_fase2/ (+ LEEME.txt); no toca assets/
#   REPORT=1  → solo números
#   INSTALL=1 → además assets/music/bosses/mirror_boss_2_{intro,loop}.ogg + tools/music/mid/mirror_boss_2.mid y la
#               entrada del catálogo (assets/music/index.json; "boss": true). Después: tools/music/levels.py
# Se comprueba con NÚMEROS: NO SE HA ESCUCHADO.
import os, sys, json, re
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import famicom as F
from famicom import SR, Chan, Noise, play, q_saw, q_n163
import tentacle_nes as TN
import gloomy_nes as GN
import slap as SL
import worlds_nes as W
import mirror_boss as MB

NAME = 'mirror_boss_2'
TITLE = 'Añicos'
REL = 'bosses/mirror_boss_2'           # (ruta dentro de assets/music; famicom.out la acepta tal cual)
PRUEBAS = os.path.expanduser('~/FlappyMonster_pruebas/musica/espejo_fase2')
BPM = 166                               # negras con puntillo por minuto
S8 = 60.0 / BPM / 3                     # una corchea
BAR = 12 * S8
INTRO = 4
LUFS = -9.5

N = {'C': 0, 'C#': 1, 'D': 2, 'D#': 3, 'E': 4, 'F': 5, 'F#': 6, 'G': 7, 'G#': 8, 'A': 9, 'A#': 10, 'B': 11}
MAJ, MIN, DOM7, MIN7 = (0, 4, 7), (0, 3, 7), (0, 4, 7, 10), (0, 3, 7, 10)
CH = {'F#m': (6, MIN), 'F#m7': (6, MIN7), 'Bm': (11, MIN), 'Bm7': (11, MIN7), 'C#': (1, MAJ), 'C#7': (1, DOM7),
      'C#m': (1, MIN), 'D': (2, MAJ), 'E': (4, MAJ), 'E7': (4, DOM7), 'G': (7, MAJ), 'A': (9, MAJ)}

# ── MELODÍAS: un texto por compás, 'corchea:nota/duración' (en corcheas); '*' al final = la voz del ESPEJO ──
MIRROR = "0:C#6/3* 3:G#5/3* 6:F5/3* 9:C#5/3*"                  # su motivo (Mi# escrito Fa)
# EL TEMA DEL HÉROE (T_F de mirror_boss.py, nota a nota)
T_HERO = ["0:A5/6 6:F#5/6",
          "0:C#6/2 2:B5/2 4:A5/2 6:G#5/2 8:A5/2 10:B5/2",
          "0:C#5/2 2:E5/2 4:A5/2 6:G#5/3 9:E5/2 11:F#5/1",
          "0:C#5/9",
          "0:D5/3 4:D5/1 5:E5/1 6:F#5/2 8:E5/2 10:D5/2",
          "0:E5/3 4:E5/1 5:F#5/1 6:G#5/2 8:F#5/2 10:E5/2",
          "0:F#5/6 6:D5/6",
          "0:A5/3 3:G#5/3 6:A5/3 9:B5/3"]
CH_HERO = ['Bm7', 'C#7', ['F#m7', 'E'], 'F#m', 'Bm', 'C#m', 'D', 'E']
# …con el espejo contestando en el compás 4 (el héroe sostiene Do#; el espejo baja y acaba en su mismo Do#)
# (el Fa# que anticipaba el Fa#m del compás 4 baja aquí a Re, que lleva por grado al Do# de la dominante)
T_HERO_ANS = T_HERO[:2] + [T_HERO[2].replace('11:F#5/1', '11:D5/1'), "0:C#5/9 " + MIRROR] + T_HERO[4:]
CH_HERO_ANS = CH_HERO[:3] + ['C#'] + CH_HERO[4:]
# el segundo clímax: la respuesta nueva, una octava arriba, hasta el techo (Fa#6) en la tónica
T_H4 = T_HERO_ANS[:4] + ["0:D6/3 4:D6/1 5:E6/1 6:F#6/2 8:E6/2 10:D6/2",
                         "0:E6/3 4:E6/1 5:F#6/1 6:G#6/2 8:F#6/2 10:E6/2",
                         "0:F#6/3 3:D6/3 6:G#6/2 8:E6/2 10:B5/2",          # 3+3+2+2+2: el "tresillo" del 12/8
                         "0:F#6/6 6:C#6/3 9:A5/3"]
CH_H4 = CH_HERO_ANS[:6] + [['D', 'E'], 'F#m']
# EL TEMA DEL ESPEJO (T_A + A_END de mirror_boss.py)
T_M = MB.T_A + MB.A_END
CH_M = ['F#m', 'D', 'E7', 'C#', 'F#m', 'Bm', ['G', 'C#'], 'F#m']
# EL DUELO: el héroe pregunta con la figura de su compás 2 (baja tres, sube dos); el espejo contesta con su motivo
T_B = ["0:D6/2 2:C#6/2 4:B5/2 6:A5/2 8:B5/2 10:C#6/2",
       MIRROR,
       "0:F#6/2 2:E6/2 4:D6/2 6:C#6/2 8:D6/2 10:E6/2",
       "0:E6/3* 3:B5/3* 6:G#5/3* 9:E5/3*",
       "0:C#5/2 2:F#5/2 4:A5/2 6:C#6/6",                               # LA LLAMADA (5-1-3-5), sobre su acorde
       MIRROR,
       "0:F#5/2 2:A5/2 4:D6/2 6:E6/2* 8:B5/2* 10:G#5/2*",               # medio compás cada uno
       "0:C#6/2* 2:C#6/1* 3:G#5/2* 5:G#5/1* 6:F5/2* 8:F5/1* 9:C#5/3*"]  # el espejo, a golpes
CH_B = ['Bm7', 'C#', 'D', 'E', 'F#m', 'C#', ['D', 'E'], 'C#']
# LA SUBIDA: arpegios de la dominante en negras (hemiolia) que trepan; el motivo del espejo DEL REVÉS, martilleado
T_D = ["0:C#5/2 2:F5/2 4:G#5/2 6:F#5/2 8:G#5/2 10:B5/2",
       "0:F5/2 2:G#5/2 4:B5/2 6:A5/2 8:B5/2 10:C#6/2",
       "0:G#5/2 2:B5/2 4:C#6/2 6:B5/2 8:C#6/2 10:F6/2",
       "0:C#6/1 1:C#6/1 2:C#6/1 3:F6/1 4:F6/1 5:F6/1 6:G#6/1 7:G#6/1 8:G#6/1"]
CH_D = ['C#7', 'C#7', 'C#7', 'C#']
# LA FURIA: el tema del héroe hecho riff de corcheas (sus compases en el mismo orden y sus mismos acordes)
T_G = ["0:A5/1 1:A5/1 2:B5/1 3:A5/1 4:F#5/1 5:F#5/1 6:A5/1 7:A5/1 8:B5/1 9:A5/1 10:F#5/1 11:D5/1",
       "0:C#6/1 1:C#6/1 2:B5/1 3:B5/1 4:A5/1 5:A5/1 6:G#5/1 7:G#5/1 8:A5/1 9:A5/1 10:B5/1 11:B5/1",
       "0:C#6/1 1:C#6/1 2:A5/1 3:C#6/1 4:C#6/1 5:F#6/1 6:C#6/1 7:C#6/1 8:A5/1 9:G#5/1 10:A5/1 11:C#6/1",
       "0:C#6/1 1:C#6/1 2:C#6/1 3:G#5/1 4:G#5/1 5:G#5/1 6:F5/1 7:F5/1 8:F5/1 9:C#5/1 10:C#5/1 11:C#5/1",
       "0:D6/1 1:D6/1 2:F#6/1 3:D6/1 4:D6/1 5:B5/1 6:D6/1 7:D6/1 8:E6/1 9:D6/1 10:C#6/1 11:B5/1",
       "0:E6/1 1:E6/1 2:G#6/1 3:E6/1 4:E6/1 5:C#6/1 6:E6/1 7:E6/1 8:F#6/1 9:E6/1 10:D6/1 11:C#6/1",
       "0:D6/1 1:D6/1 2:F#6/1 3:D6/1 4:A5/1 5:D6/1 6:B5/1 7:B5/1 8:E6/1 9:B5/1 10:G#5/1 11:B5/1",
       "0:C#6/2 2:C#6/1 3:G#5/2 5:G#5/1 6:F5/2 8:F5/1 9:C#5/1 10:F5/1 11:G#5/1"]
CH_G = ['Bm7', 'C#7', 'F#m', 'C#', 'Bm', 'C#m', ['D', 'E'], 'C#']
# LA INTRO y el CIERRE comparten su último compás (L): golpes al galope en Do#, redoble y un tiempo de silencio
T_IN = ["0:C#6/6 6:G#5/6", "0:F5/6 6:C#5/6", "0:C#5/3 3:F5/3 6:G#5/3 9:C#6/3"]
CH_IN = ['C#'] * 3
T_L = ["0:C#6/2 2:C#6/1 3:C#6/2 5:C#6/1"]
CH_L = ['C#']
T_K = ["0:A5/6 6:F#5/6", "0:B5/6 6:G#5/6", MIRROR]
CH_K = ['D', 'E', 'C#']

SECS = [('IN', T_IN, CH_IN), ('L', T_L, CH_L),
        ('H1', T_HERO, CH_HERO), ('H2', T_HERO_ANS, CH_HERO_ANS), ('M', T_M, CH_M), ('B', T_B, CH_B),
        ('C', T_HERO, CH_HERO), ('D', T_D, CH_D), ('H3', T_HERO_ANS, CH_HERO_ANS), ('G', T_G, CH_G),
        ('H4', T_H4, CH_H4), ('K', T_K, CH_K), ('L', T_L, CH_L)]
NAMES = {'IN': 'intro', 'L': 'golpes', 'H1': 'H1 héroe', 'H2': 'H2 héroe+', 'M': 'M espejo', 'B': 'B duelo',
         'C': 'C respiro', 'D': 'D subida', 'H3': 'H3 clímax', 'G': 'G furia', 'H4': 'H4 clímax 2', 'K': 'K cierre'}
HERO_SECS = ('H1', 'H2', 'C', 'H3', 'H4')
GALLOP = ('M',)                          # la negra con puntillo se parte en larga-corta (como el tema en la fase 1)
HAMMER = ('H3', 'H4')                    # TODAS las notas largas, a golpes de galope (2+1)
LOUD = ('H1', 'H2', 'M', 'B', 'H3', 'G', 'H4', 'K')
HEAVY = ('H3', 'G', 'H4')                # doble bombo, golpes en cada tiempo, platillo en cada compás


def pm(nm):
    return 12 * (int(nm[-1]) + 1) + N[nm[:-1]]


def song():
    """mel: (compás desde 0, corchea, nota, duración, sección, voz 'h' héroe / 'm' espejo); secs: (tipo, b0, b1)"""
    mel, chords, tag, secs = [], [], [], []
    for kind, bars, chs in SECS:
        b0 = len(chords)
        for i, txt in enumerate(bars):
            for tok in txt.split():
                st, rest = tok.split(':'); nm, d = rest.split('/')
                voice = 'm' if d.endswith('*') else 'h'
                st, n, d = int(st), pm(nm), int(d.rstrip('*'))
                if (kind in HAMMER and d % 3 == 0 and st % 3 == 0) or (kind in GALLOP and d == 3 and st % 3 == 0):
                    for u in range(0, d, 3):
                        mel.append((b0 + i, st + u, n, 2, kind, voice)); mel.append((b0 + i, st + u + 2, n, 1, kind, voice))
                else:
                    mel.append((b0 + i, st, n, d, kind, voice))
        for c in chs:
            chords.append(tuple(c) if isinstance(c, list) else (c, c))
        tag += [kind] * len(chs)
        secs.append((kind, b0, len(chords)))
    mel.sort(key=lambda e: (e[0], e[1], e[5]))
    return mel, chords, tag, secs


def tones(name):
    r, q = CH[name]
    return {(r + i) % 12 for i in q}


def chord_at(chords, b, st):
    return chords[b][0 if st < 6 else 1]


def is_sus(e, chords):
    """Las apoyaturas del compás 8 del tema del héroe (La sobre Mi), como en el original"""
    b, st, n, d, kind, v = e
    return kind in HERO_SECS and chord_at(chords, b, st) == 'E' and n % 12 == 9


def check(mel, chords):
    """music-guide §4.2, por voz: una nota fuera del acorde dura menos de un tiempo (3 corcheas) y llega y sale por
    grado (o repitiéndose); la que acaba el compás y es del acorde siguiente es una ANTICIPACIÓN (vale)."""
    bad, sus = [], []
    for v in ('h', 'm'):
        line = [e for e in mel if e[5] == v]
        for i, e in enumerate(line):
            b, st, n, d, kind, _ = e
            if n % 12 in tones(chord_at(chords, b, st)): continue
            if st + d == 12 and b + 1 < len(chords) and n % 12 in tones(chords[b + 1][0]): continue
            if is_sus(e, chords): sus.append((kind, b, st)); continue
            prev = line[i - 1][2] if i > 0 else n
            nxt = line[i + 1][2] if i + 1 < len(line) else n
            if d >= 3 or abs(n - prev) > 2 or abs(nxt - n) > 2: bad.append((kind, b, st, n, d, v))
    return bad, sus


def stats(mel, chords, kinds=None):
    """Los cuatro números de music-guide §8 (notas del acorde, por grado, repetidas, largas), voz del héroe"""
    line = [e for e in mel if e[5] == 'h' and (kinds is None or e[4] in kinds)]
    ct = sum(1 for b, st, n, d, k, v in line if n % 12 in tones(chord_at(chords, b, st))) / len(line)
    iv = [abs(line[i + 1][2] - line[i][2]) for i in range(len(line) - 1)]
    step = sum(1 for x in iv if 1 <= x <= 2) / len(iv)
    rep = sum(1 for x in iv if x == 0) / len(iv)
    long_ = sum(1 for e in line if e[3] >= 3) / len(line)
    off = sum(1 for e in line if e[1] % 3 != 0) / len(line)
    return ct, step, rep, long_, off


WAVES = MB.WAVES
I_SAW, I_PUL, I_CTR, I_SOFT, I_BELL, I_CHOIR = MB.I_SAW, MB.I_PUL, MB.I_CTR, MB.I_SOFT, MB.I_BELL, MB.I_CHOIR
I_STAB, I_ARP = MB.I_STAB, MB.I_ARP
I_ANS = {'vol': [13, 12, 11, 10, 10, 9], 'sus': 9, 'duty': [0.125, 0.125, 0.25]}   # el espejo que contesta: cristal fino
I_OCT = {'vol': [9, 8, 7, 7, 6, 6], 'sus': 6, 'duty': 0.5}                          # la tercera octava de los clímax
SNARE_N, CRASH = MB.SNARE_N, MB.CRASH


def build():
    mel, chords, tag, secs = song()
    NB = len(chords)
    sec_of = []
    for kind, b0, b1 in secs: sec_of += [(kind, b0, b1)] * (b1 - b0)
    NF = F.frames_for(NB * BAR + 3)
    Cn = {k: Chan(NF) for k in ('lead', 'dbl', 'oct', 'ctr', 'ans', 'soft', 'bell', 'bell2', 'p1', 'p2', 'c1', 'c2', 'arp')}
    NZ = {k: Noise(NF) for k in ('hat', 'snare', 'crash', 'fx')}
    for z in NZ.values(): z.exact = True
    NS = int(NF * F.FRAME_S) + SR
    kick, sn, tom = np.zeros(NS), np.zeros(NS), np.zeros(NS)
    slap = SL.Rec()
    tv = lambda b, st: b * BAR + st * S8

    def hit(buf, smp, t, g=1.0):
        i = int(t * SR); m = max(0, min(len(smp), NS - i))
        buf[i:i + m] += smp[:m] * g

    def snare(t, g=1.0, vols=SNARE_N):
        NZ['snare'].hit(t, 4, vols); hit(sn, TN.SNARE_BODY, t, g)

    def riser(b, upto=12):
        n_ = int(upto * S8 * 60)
        for i_ in range(n_):
            x_ = i_ / (n_ - 1)
            NZ['fx'].hit(tv(b, 0) + i_ / 60.0, int(round(9 - 7 * x_)), [max(1, int(round(10 * x_ ** 1.5)))])

    # ── MELODÍA y sus capas ──
    for b, st, n, d, kind, voice in mel:
        k = b - sec_of[b][1]
        t0, t1 = tv(b, st), tv(b, st) + d * S8 * 0.93
        if kind == 'IN':                                       # la intro: el motivo en campanas y coro
            play(Cn['bell'], t0, t0 + d * S8, n, I_BELL, q=q_n163, release=8)
            play(Cn['p1'], t0, t1, n - 12, I_CHOIR, q=q_n163, release=6)
        elif kind == 'C':                                      # el respiro: voz suave + caja de música arriba
            play(Cn['soft'], t0, t1, n, I_SOFT, q=q_n163, release=4)
            play(Cn['bell'], t0, t0 + max(d, 3) * S8, n + 12, I_BELL, q=q_n163, release=6)
        elif kind == 'D' and k < 3:                            # la subida: el pulso, cada vez más fuerte, y el cristal
            play(Cn['dbl'], t0, t1, n, I_PUL, vs=0.75 + 0.15 * k, release=2)
            play(Cn['bell'], t0, t0 + 2 * S8, n + 12, I_BELL, q=q_n163, vs=0.6 + 0.2 * k, release=3)
        elif voice == 'm':                                     # EL ESPEJO contesta: pulso fino + campanas
            play(Cn['ans'], t0, tv(b, st) + d * S8 * (0.8 if d <= 2 else 0.93), n, I_ANS, release=2)
            play(Cn['bell2'], t0, t0 + max(d, 3) * S8, n + 12, I_BELL, q=q_n163, release=6)
        else:                                                  # EL HÉROE: sierra + pulso (+ octava, + campanas)
            if d <= 2: t1 = tv(b, st) + d * S8 * (0.85 if kind == 'G' else 0.72)     # picado
            play(Cn['lead'], t0, t1, n - 12, I_SAW, q=q_saw, release=2 if d <= 2 else 3)
            up = 0 if kind in ('H1', 'M') else 12
            if d >= 4:                                         # sobre las notas largas el pulso TREMOLA en corcheas
                for i_ in range(d):
                    play(Cn['dbl'], t0 + i_ * S8, t0 + (i_ + 0.6) * S8, n + up, I_PUL, release=1)
            else:
                play(Cn['dbl'], t0, t1, n + up, I_PUL, release=2)
            if kind in HEAVY or kind in ('L', 'D'):
                play(Cn['oct'], t0, t1, n, I_OCT, release=2)
            if kind in ('H2', 'M', 'B', 'H3', 'G', 'H4', 'K'):
                play(Cn['bell'], t0, t0 + max(d, 3) * S8, n + 12, I_BELL, q=q_n163, release=6)
            if kind in ('M', 'H3'):                            # el REFLEJO: la inversión diatónica, debajo
                r, q = CH[chord_at(chords, b, st)]
                play(Cn['ctr'], t0, t1, MB.invert(int(n), (r, q[:3])) - 12, I_CTR, release=2)

    # ── ACOMPAÑAMIENTO y BATERÍA, compás a compás ──
    lo = lambda r: 30 + (r - 30) % 12                          # (el bajo, de Fa#1 hacia arriba)
    for b in range(NB):
        kind, b0, b1 = sec_of[b]
        k = b - b0
        last = b + 1 == b1
        nxt = sec_of[b1][0] if b1 < NB else 'H1'
        heavy = kind in HEAVY
        for half, name in enumerate(chords[b]):
            r, q = CH[name]
            s0 = half * 6
            notes = [66 + (r - 66) % 12 + iv for iv in q[:3]]
            if kind == 'L' and half == 1: continue             # (el último medio compás de L: solo el redoble)
            # ── BAJO (slap) ──
            if kind == 'IN':
                if half == 0: slap.add(tv(b, 0), tv(b, 11.5), lo(r))                 # pedal
            elif kind == 'C':
                slap.add(tv(b, s0), tv(b, s0 + 5.6), lo(r) + 12)                    # notas largas, una octava arriba
            elif kind == 'K' and k < 2:
                slap.add(tv(b, s0), tv(b, s0 + 5.6), lo(r))
            elif kind == 'D' or (kind == 'K' and k == 2) or (kind == 'G' and k >= 6):
                for e in range(6):                                                  # corcheas (al final de la furia, al unísono)
                    slap.add(tv(b, s0 + e), tv(b, s0 + e + 0.9), lo(r) + (12 if kind == 'G' and e in (2, 5) else 0))
            else:                                                                   # GALOPE: larga-corta, la corta en la octava
                for bt in (0, 3):
                    slap.add(tv(b, s0 + bt), tv(b, s0 + bt + 1.8), lo(r))
                    slap.add(tv(b, s0 + bt + 2), tv(b, s0 + bt + 2.9), lo(r) + (7 if kind == 'B' else 12))
            # ── CORO (colchón): tercera y quinta; en el clímax 2, quinta y octava ──
            vs = {'H1': 0.8, 'H2': 0.9, 'M': 0.9, 'B': 1.0, 'C': 0.9, 'D': 0.6 + 0.2 * k, 'H3': 1.3, 'G': 1.1,
                  'H4': 1.5, 'K': 1.1, 'L': 1.0}.get(kind)
            if vs:
                pair = [notes[0] + 12, notes[2]] if kind == 'H4' else notes[1:3]
                ln = 5.7 if kind != 'L' else 5.4
                for ch_, m in zip(('p1', 'p2'), pair):
                    play(Cn[ch_], tv(b, s0), tv(b, s0) + ln * S8, m, I_CHOIR, q=q_n163, vs=vs, release=5)
            # ── GOLPES de quinta ──
            if kind in LOUD or kind == 'L':
                root = 54 + (r - 54) % 12
                bts = (0, 2, 3, 5) if kind == 'L' else ((0, 3) if heavy or kind in ('H2', 'B') else (0,))
                for bt in bts:
                    play(Cn['c1'], tv(b, s0 + bt), tv(b, s0 + bt) + (1.6 if kind == 'L' else 2.2) * S8, root, I_STAB, release=2)
                    play(Cn['c2'], tv(b, s0 + bt), tv(b, s0 + bt) + (1.6 if kind == 'L' else 2.2) * S8, root + 7, I_STAB, release=2)
            # ── ARPEGIO en corcheas: brillo (en el respiro, el acompañamiento) ──
            if kind in ('C', 'H2', 'M', 'B', 'H3', 'G', 'H4'):
                for e in range(6):
                    nn = notes[(0, 1, 2, 1, 2, 1)[e] if kind == 'C' else e % 3] + (0 if kind == 'C' else 12) + \
                        (12 if e >= 3 and kind != 'C' else 0)
                    play(Cn['arp'], tv(b, s0 + e), tv(b, s0 + e) + S8 * (1.6 if kind == 'C' else 0.7), nn, I_ARP,
                         vs=1.4 if kind == 'C' else 1.0, release=2 if kind == 'C' else 0)
        # ── BATERÍA (12/8: tiempos en las corcheas 0, 3, 6, 9) ──
        for st in range(12):
            t = tv(b, st)
            if kind == 'IN':                                   # timbales y bombo profundo; en el 3, timbales en cada tiempo
                if st in (0, 6): hit(tom, W.TOMS[2], t, 1.0); hit(kick, TN.KICK_DEEP, t, 0.9)
                if k >= 1 and st % 3 == 0: hit(tom, W.TOMS[1], t, 0.5 + 0.2 * k)
                if k == 2 and st >= 6: snare(t, 0.3 + (st - 6) * 0.06, [5 + st // 3, 3, 1])
            elif kind == 'L':                                  # golpes al galope · redoble · UN TIEMPO DE SILENCIO
                if st in (0, 2, 3, 5): hit(kick, TN.KICK, t, 1.0); hit(tom, W.TOMS[2], t, 0.8)
                if st == 3: snare(t, 1.0)
                if 6 <= st <= 8:
                    for h_ in range(2):
                        snare(t + h_ * S8 / 2, 0.55 + (st - 6) * 0.15 + h_ * 0.07, [9 + (st - 6) * 2 + h_, 5, 2])
                    hit(tom, W.TOMS[st - 6], t, 0.9)
            elif kind == 'C':                                  # casi nada: bombo en el 1 y el 3, platos en los tiempos
                if st in (0, 6): hit(kick, TN.KICK, t, 0.6)
                if st % 3 == 0: NZ['hat'].hit(t, 0, [4, 2, 1])
                elif st % 3 == 2: NZ['hat'].hit(t, 0, [2, 1])
            elif kind == 'D':                                  # redoble que crece: corcheas → semicorcheas; timbales al final
                v = 0.35 + 0.15 * k + st * 0.02
                if k < 3 or st < 9:
                    snare(t, v, [5 + 2 * k, 4, 2])
                    if k >= 2: snare(t + S8 / 2, v * 0.8, [4 + 2 * k, 3, 1])
                if st % 3 == 0: hit(kick, TN.KICK, t, 0.8)
                if k == 3 and st >= 9: hit(tom, W.TOMS[st - 9], t, 1.0); hit(kick, TN.KICK, t, 0.9)
            elif kind == 'K' and k < 3:                        # el camino de vuelta: más aire, el timbal marca
                if st in (0, 6): hit(kick, TN.KICK, t, 0.9); hit(tom, W.TOMS[2], t, 0.7)
                if st == 9 or (k == 2 and st == 3): snare(t, 0.9)
                if k == 2 and st >= 6: snare(t + S8 / 2, 0.3 + (st - 6) * 0.06, [5 + (st - 6), 3, 1])
                NZ['hat'].hit(t, 1, [4, 2, 1] if st % 3 == 0 else [2, 1])
            else:
                # bombo al GALOPE (0·2·3·5·6·8·9·11); en lo más fuerte, corcheas seguidas
                if st % 3 != 1 or heavy:
                    hit(kick, TN.KICK, t, 1.0 if st in (0, 6) else (0.85 if st % 3 == 0 else 0.7))
                if st in (3, 9): snare(t, 1.0)
                elif heavy and st in (7, 10): snare(t, 0.35, [6, 3, 1])
                if st not in (3, 9): NZ['hat'].hit(t, 1, [5, 2, 1] if st % 3 == 0 else [3, 1])
                if kind in HERO_SECS and k == 3 and st >= 9: hit(tom, W.TOMS[st - 9], t, 0.85)   # donde el héroe respira
                if kind == 'B' and st in (10, 11) and k % 2 == 1: hit(tom, W.TOMS[st - 9], t, 0.9)
                if kind in ('H3', 'H4') and st == 0: hit(tom, W.TOMS[2], t, 0.9)                   # timbal en cada compás
                if last and nxt != 'L' and st >= 6:
                    snare(t, 0.5 + (st - 6) * 0.08, [8 + (st - 6), 5, 2]); hit(tom, W.TOMS[min(2, (st - 6) // 2)], t, 0.7)
            # platillos: al entrar cada sección fuerte; cada 2 compases en las fuertes; cada compás en las más fuertes
            if st == 0 and (kind in LOUD and (k == 0 or k % 2 == 0 or heavy) or kind == 'L'):
                NZ['crash'].hit(t, 3, CRASH)
        if (kind == 'D' and k == 3) or (kind == 'G' and last):
            riser(b)
        if kind == 'L':
            riser(b, 9)                                        # (se corta en seco: el tiempo de silencio)

    n = int(NB * BAR * SR)
    n_i = int(INTRO * BAR * SR)
    tail = 3 * SR
    cut = lambda x: np.pad(x, (0, max(0, n + tail - len(x))))[:n + tail] - np.mean(x[:n])
    pulse = lambda k_: cut(F.pulse_dac(F.render_pulse(Cn[k_])))
    wave = lambda k_: cut(F.render_wave(Cn[k_], WAVES) * 0.0075)
    base = F.tnd_dac(np.full(NS, 64 / 22638.0))
    S = {
        'lead': cut(F.pulse_dac(F.render_saw(Cn['lead']))), 'dbl': pulse('dbl'), 'oct': pulse('oct'),
        'mirror': pulse('ctr'), 'answer': pulse('ans'), 'soft': wave('soft'), 'bell': wave('bell') + wave('bell2'),
        'choir': wave('p1') + wave('p2'), 'stabs': pulse('c1') + pulse('c2'), 'arp': pulse('arp'),
        'bass': slap.render(n + tail),
        'kick': cut(F.tnd_dac((kick + 64) / 22638.0) - base), 'toms': cut(F.tnd_dac((tom + 64) / 22638.0) - base),
        'snare': cut(F.tnd_dac((sn + 64) / 22638.0) - base) + cut(F.tnd_dac(NZ['snare'].render() / 22638.0 * 12)),
        'hat': cut(F.tnd_dac(NZ['hat'].render() / 22638.0 * 12)),
        'crash': cut(F.tnd_dac(NZ['crash'].render() / 22638.0 * 12)) + cut(F.tnd_dac(NZ['fx'].render() / 22638.0 * 12)),
    }
    S = {k_: GN.fold(v, n, n_i) for k_, v in S.items()}
    S['bell'] = GN.delay(S['bell'], 2 * S8, 0.3, 2, 3000)[:len(S['bell'])]
    LV = {'lead': 0, 'dbl': -7, 'oct': -11, 'mirror': -5, 'answer': -3, 'soft': -3, 'bell': -5, 'choir': -6,
          'stabs': -9, 'arp': -12, 'bass': 0, 'kick': 0, 'toms': -2, 'snare': -2, 'hat': -12, 'crash': -9}
    # (el acompañamiento, +3 dB respecto a la melodía, como en mirror_boss.py: en el juego la melodía tapa lo demás)
    for k_ in ('choir', 'stabs', 'arp', 'bass', 'kick', 'toms', 'snare', 'hat', 'crash'): LV[k_] += 3.0
    g = GN.level(S, LV, 'lead')
    from scipy.signal import butter, sosfilt
    x = sum(S[k_] * g[k_] for k_ in S)
    x = sosfilt(butter(1, 30, btype='high', fs=SR, output='sos'), x)
    side = S['arp'] * g['arp'] * 0.6 + S['choir'] * g['choir'] * 0.4 - S['mirror'] * g['mirror'] * 0.5 + \
        S['bell'] * g['bell'] * 0.3 + S['hat'] * g['hat'] * 0.3 - S['answer'] * g['answer'] * 0.3
    # DINÁMICA por secciones (dB): la escalada — el héroe, más capas, el duelo, el respiro, la subida y dos clímax;
    # los dos compases L (fin de la intro y fin del bucle) al mismo nivel
    DYN = {'IN': (-4.0, -1.5), 'L': (0.5, 0.5), 'H1': (0.0, 0.3), 'H2': (0.8, 1.2), 'M': (1.2, 1.5), 'B': (1.5, 2.5),
           'C': (-6.0, -5.0), 'D': (-6.0, -0.5), 'H3': (2.5, 3.0), 'G': (3.4, 4.2), 'H4': (4.0, 4.5), 'K': (2.5, 0.8)}
    env = np.ones(len(x))
    for kind, b0, b1 in secs:
        a_, e_ = DYN[kind]
        i0, i1 = int(b0 * BAR * SR), min(len(x), int(b1 * BAR * SR))
        env[i0:i1] = 10 ** ((a_ + (e_ - a_) * np.arange(i1 - i0) / max(1, i1 - i0)) / 20)
    k_ = int(0.03 * SR); env = np.convolve(np.pad(env, k_, mode='edge'), np.ones(2 * k_ + 1) / (2 * k_ + 1), mode='valid')[:len(x)]
    x, side = x * env, side * env
    y = F.master(np.stack([x + side, x - side], 1), lufs=LUFS)
    return y, mel, chords, secs, n_i, (S, g, n)


def report(y, mel, chords, secs, n_i, mix):
    S, g, n = mix
    NB = len(chords)
    GN.report(NAME, y, S, g, n)
    mono = y.mean(1)
    rms = lambda a, e: 20 * np.log10(np.sqrt(np.mean(mono[int(a * BAR * SR):int(e * BAR * SR)] ** 2)) + 1e-9)
    ref = rms(secs[2][1], secs[2][2])
    print('  secciones (dB respecto a H1): ' + ' · '.join('%s %+.1f' % (NAMES[kd], rms(b0, b1) - ref) for kd, b0, b1 in secs))
    print(f'  {BPM} negras con puntillo/min, 12/8, Fa# menor; intro {INTRO} compases ({n_i / SR:.2f} s) + bucle '
          f'{NB - INTRO} compases ({(n - n_i) / SR:.2f} s = {n - n_i} muestras); melodía {len(mel)} notas')
    bad, sus = check(mel, chords)
    print(f'  notas fuera del acorde largas o con salto: {bad or "ninguna"}')
    print(f'  apoyaturas del compás 8 del héroe (La sobre Mi, como el original): {len(sus)}')
    for lbl, ks in (('todo', None), ('secciones del héroe', HERO_SECS)):
        ct, st, rp, lg, off = stats(mel, chords, ks)
        print(f'  melodía ({lbl}): del acorde {100 * ct:.0f} % · por grado {100 * st:.0f} % · repetidas {100 * rp:.0f} % · '
              f'largas {100 * lg:.0f} % · fuera del tiempo fuerte {100 * off:.0f} %')
    hero_bars = sum(b1 - b0 for kd, b0, b1 in secs if kd in HERO_SECS)
    print(f'  el tema del héroe suena {hero_bars} de {NB - INTRO} compases del bucle (+ la furia, hecha de él: 8)')
    # la costura: el final del bucle (compás L) frente al final de la intro (el mismo compás L), y lo que sigue
    print(f'  costura: compás L de la intro {rms(INTRO - 1, INTRO):.1f} dB · compás L del bucle {rms(NB - 1, NB):.1f} dB · '
          f'último tiempo (silencio) {rms(NB - 0.25, NB):.1f} / {rms(INTRO - 0.25, INTRO):.1f} dB · '
          f'primer compás del bucle {rms(INTRO, INTRO + 1):.1f} dB')
    mx = np.abs(y).max()
    print(f'  pico {mx:.3f} (techo 0.8); muestras no finitas: {int((~np.isfinite(y)).sum())}')


def write_mid(path, mel):
    import mido
    mid = mido.MidiFile(ticks_per_beat=480)
    tr = mido.MidiTrack(); mid.tracks.append(tr)
    tr.append(mido.MetaMessage('time_signature', numerator=12, denominator=8, time=0))
    tr.append(mido.MetaMessage('key_signature', key='F#m', time=0))
    tr.append(mido.MetaMessage('set_tempo', tempo=int(60e6 / (BPM * 1.5)), time=0))
    ev = []
    for b, st, n, d, kind, v in mel:
        if v != 'h': continue
        t0 = (b * 12 + st) * 240
        ev += [(t0, 'note_on', n), (t0 + d * 240 - 10, 'note_off', n)]
    t = 0
    for tt, kind, n in sorted(ev, key=lambda e: (e[0], e[1] == 'note_on')):
        tr.append(mido.Message(kind, note=int(n), velocity=96, time=tt - t)); t = tt
    mid.save(path)
    print('  ' + path)


def enc(x, path):
    wav = path[:-4] + '.wav'
    F.write_wav(wav, x)
    os.system(f'ffmpeg -v quiet -y -i "{wav}" -c:a libvorbis -q:a 6 "{path}"')
    os.remove(wav)
    print('  ' + path)


def install_index():
    """La entrada del catálogo (una línea, tras la de mirror_boss; si ya hay una — p. ej. un hueco "pending" —, se
    sustituye). levels.py pone luego el volumen."""
    p = os.path.join(F.MUSIC_DIR, 'index.json')
    raw = open(p, encoding='utf-8').read()
    line = ('    { "id": "%s",    "name": "%s",        "intro": "%s_intro.ogg", "loop": "%s_loop.ogg", '
            '"level": false, "boss": true, "volume": 0.63 },') % (NAME, TITLE, REL, REL)
    lines = raw.split('\n')
    mine = [i for i, l in enumerate(lines) if re.search(r'"id": "%s"' % NAME, l)]
    if mine:
        old = lines[mine[0]]
        lines[mine[0]] = line if old.rstrip().endswith(',') else line.rstrip(',')
    else:
        at = next(i for i, l in enumerate(lines) if re.search(r'"id": "mirror_boss"', l))
        lines.insert(at + 1, line)
    s = '\n'.join(lines)
    json.loads(s)
    open(p, 'w', encoding='utf-8').write(s)
    print('  ' + p + ' (entrada %s)' % NAME)


LEEME = """AÑICOS — la música de la FASE 2 del Espejo (id mirror_boss_2). NO SE HA ESCUCHADO: comprobada solo con números.

Generador: tools/music/mirror_boss_2.py. 12/8 a 166 negras con puntillo/min (la fase 1 va a 158), Fa# menor,
los instrumentos de la fase 1 (sierra, pulsos, bajo slap, coro, campanas, batería DPCM).

Archivos:
  espejo_fase2_intro.ogg     la intro (suena una vez, al caer a la arena): {intro:.1f} s
  espejo_fase2_loop.ogg      el bucle (se repite sin volver a la intro): {loop:.1f} s
  espejo_fase2_previa.ogg    intro + bucle + los primeros 30 s del bucle otra vez (para oír la costura)
  espejo_fase2_costura.ogg   los últimos 12 s del bucle seguidos de sus primeros 12 s
  espejo_fase2.mid           la melodía

Qué buscar (minuto:segundo en la previa, contando la intro):
{marks}
El tema del héroe es el eje: H1, H2, el respiro C, y los dos clímax H3 y H4 son él; la furia G es él hecho riff.
El espejo contesta donde el héroe se para (compás 4 de cada vuelta), tiene su sección M y se pelea con él en B.
Antes de H1 (al final de la intro y al final del bucle) hay un tiempo de silencio a propósito.
"""


if __name__ == '__main__':
    y, mel, chords, secs, n_i, mix = build()
    report(y, mel, chords, secs, n_i, mix)
    if os.environ.get('REPORT'):
        sys.exit()
    k = int(0.006 * SR)
    a = y[:n_i].copy(); a[-k:] *= np.linspace(1, 0, k)[:, None]
    loop = y[n_i:]
    os.makedirs(PRUEBAS, exist_ok=True)
    base = os.path.join(PRUEBAS, 'espejo_fase2')
    enc(a, base + '_intro.ogg'); enc(loop, base + '_loop.ogg')
    enc(np.concatenate([y[:n_i], loop, loop[:int(30 * SR)]]), base + '_previa.ogg')
    enc(np.concatenate([loop[-int(12 * SR):], loop[:int(12 * SR)]]), base + '_costura.ogg')
    write_mid(base + '.mid', mel)
    marks = '\n'.join('  %d:%04.1f  %s' % (int(b0 * BAR) // 60, b0 * BAR % 60, NAMES[kd]) for kd, b0, b1 in secs)
    open(os.path.join(PRUEBAS, 'LEEME.txt'), 'w', encoding='utf-8').write(
        LEEME.format(intro=n_i / SR, loop=len(loop) / SR, marks=marks))
    print('  ' + os.path.join(PRUEBAS, 'LEEME.txt'))
    if os.environ.get('INSTALL'):
        dst = F.out(REL, 'ogg')[:-4]
        enc(a, dst + '_intro.ogg'); enc(loop, dst + '_loop.ogg')
        write_mid(F.out(REL, 'mid'), mel)
        install_index()
