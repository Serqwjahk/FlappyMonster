#!/usr/bin/env python3
# tools/music/mirror_boss_2.py — "AÑICOS": la música de la FASE 2 del jefe final, el Espejo (id `mirror_boss_2`).
#
# La historia: matas al Espejo, cae como siempre, suena una falsa victoria… y de la nada VUELVE A SALIR DEL SUELO,
# se ríe, rompe el suelo y todos caen a una ARENA DE CRISTAL para la pelea de verdad. La INTRO de esta pista empieza
# en el instante en que sale del suelo; el juego espera exactamente lo que dura la intro y arranca la pelea: el aviso
# "¡JEFE!" aparece justo cuando empieza el BUCLE (su compás 1, tiempo 1 es un golpe con todo).
#
# 2ª VERSIÓN (2026-12-22). El usuario, sobre la 1ª (construida sobre el tema del héroe como motivo principal):
#   "preferiría algo como el tema actual de la primera fase del boss pero más épica en general y haciendo que la parte
#    hero suene especialmente AÚN más épica y en lugar de solo una repetición, 2."
# Cómo se ha leído:
#   · Es la pieza de la FASE 1 (mirror_boss.py), reconocible: sus melodías, sus acordes y su forma (IN · A · A' · B ·
#     C · D · A'' · F · G · G2 · E · H), con el mismo reparto (sierra VRC6 + pulso, bajo slap, coro y campanas N163,
#     batería DPCM), pero MÁS ÉPICA en todo: 174 negras con puntillo/min (158 en la fase 1), coro y campanas desde el
#     primer tema, golpes de quinta en cada tiempo en lo fuerte, doble bombo, timbal en cada compás, una tercera
#     octava en la melodía, redobles y timbales al cerrar cada sección.
#   · LA PARTE "HERO" (F de la fase 1: la muestra de la antigua música de nivel) suena DOS VECES SEGUIDAS en vez de una
#     ("en lugar de solo una repetición, 2" = dos pasadas, INTERPRETACIÓN nuestra), y es lo más épico de la pieza:
#       F1 — el héroe con todo lo de la fase 1 y más: el coro canta la melodía en la octava del medio (sierra abajo,
#            coro en medio, pulso y campanas arriba), golpes en cada tiempo, doble bombo, timbal en cada compás.
#       F2 — la segunda pasada, MÁS: todas las notas largas MARTILLEADAS al galope, una tercera octava, el motivo del
#            espejo CONTESTANDO donde el héroe se para (compás 4, sobre Do#), coro en quintas y octavas, platillo en
#            cada compás, y la segunda mitad UNA OCTAVA ARRIBA hasta Si6, la nota más alta de la pieza.
#     Del tema del héroe se conserva la rearmonización de la 1ª versión de esta pista (para que sus notas largas sean
#     del acorde): Sim7 · Do#7 · Fa#m7–Mi · Fa#m | Sim · Do#m · Re · Mi; el compás 8 mantiene las APOYATURAS del
#     original (La sobre Mi), listadas aparte.
#
# LA INTRO (requisito del juego): 5 compases EXACTOS a ♩. = 174 = 6,897 s (304137 muestras), sin anacrusa ni cola:
#   1 SALE DEL SUELO: golpe (bombo profundo, timbal, platillo) y el motivo del espejo despacio en campanas y coro
#   2 el motivo sigue bajando; timbales en cada tiempo
#   3 SE RÍE: el motivo martilleado en corcheas, en el pulso de cristal (Do#×3 Sol#×3 Mi#×3 Do#×3), bajando
#   4 …y su REFLEJO subiendo (Do# Mi# Sol# Do#, martilleado), redoble que crece, subida de ruido
#   L GOLPES al galope sobre Do#, redoble con timbales y la sensible Mi# que resuelve en el Fa# del bucle; la última
#     corchea en silencio (el respiro antes del golpe) → compás 1 del bucle = "¡JEFE!"
# El bucle acaba con el MISMO compás L (tras el cierre H), así que el tema A entra igual las dos veces; por eso no se
# pliega la cola (music-guide §5: la intro y el bucle terminan con el mismo compás).
#
# FORMA (12/8, ♩. = 174, compás de 1,379 s): intro 5 · A 8 · A' 8 · B 8 · C 8 (puente tranquilo) · D 4 (subida) ·
#   A'' 8 (tema + su espejo) · F1 8 (héroe) · F2 8 (héroe otra vez, más) · G 8 · G2 8 (furia) · E 8 (clímax: la
#   llamada martilleada) · H 4 (cierre: 3 + L) = bucle de 88 compases (121,4 s).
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
BPM = 174                               # negras con puntillo por minuto (fase 1: 158)
S8 = 60.0 / BPM / 3                     # una corchea
BAR = 12 * S8                           # 1,379 s
INTRO = 5                               # 5 compases = 6,897 s: el juego espera esto antes del "¡JEFE!"
LUFS = -9.5

N = {'C': 0, 'C#': 1, 'D': 2, 'D#': 3, 'E': 4, 'F': 5, 'F#': 6, 'G': 7, 'G#': 8, 'A': 9, 'A#': 10, 'B': 11}
MAJ, MIN, DOM7, MIN7 = (0, 4, 7), (0, 3, 7), (0, 4, 7, 10), (0, 3, 7, 10)
CH = {'F#m': (6, MIN), 'F#m7': (6, MIN7), 'Bm': (11, MIN), 'Bm7': (11, MIN7), 'C#': (1, MAJ), 'C#7': (1, DOM7),
      'C#m': (1, MIN), 'D': (2, MAJ), 'E': (4, MAJ), 'E7': (4, DOM7), 'G': (7, MAJ), 'A': (9, MAJ), 'C': (0, MAJ)}

# ── MELODÍAS: un texto por compás, 'corchea:nota/duración' (en corcheas); '*' al final = la voz del ESPEJO ──
MIRROR = "0:C#6/3* 3:G#5/3* 6:F5/3* 9:C#5/3*"                  # su motivo (Mi# escrito Fa)
# LA INTRO: el motivo despacio · su risa (martilleado, bajando) · su reflejo (martilleado, subiendo)
T_IN = ["0:C#6/6 6:G#5/6", "0:F5/6 6:C#5/6",
        "0:C#6/1 1:C#6/1 2:C#6/1 3:G#5/1 4:G#5/1 5:G#5/1 6:F5/1 7:F5/1 8:F5/1 9:C#5/1 10:C#5/1 11:C#5/1",
        "0:C#5/1 1:C#5/1 2:C#5/1 3:F5/1 4:F5/1 5:F5/1 6:G#5/1 7:G#5/1 8:G#5/1 9:C#6/1 10:C#6/1 11:C#6/1"]
CH_IN = ['C#'] * 4
# L: el compás que cierra la intro Y el bucle — golpes al galope y la sensible (Mi#) que resuelve en el tema A;
# la última corchea, vacía
T_L = ["0:C#6/2 2:C#6/1 3:C#6/2 5:C#6/1 6:G#5/2 8:G#5/1 9:F5/2"]
CH_L = ['C#']
# EL TEMA DEL ESPEJO y su desarrollo, el puente, la subida, la furia, el clímax y el cierre: los de la fase 1
CH_A = ['F#m', 'D', 'E7', 'C#', 'F#m', 'Bm', ['G', 'C#'], 'F#m']
CH_B = ['Bm', 'E', 'A', 'D', 'G', 'G', 'C#', 'C#']
CH_C = ['A', 'E', 'F#m', 'D', 'A', 'E', 'D', 'C#']
CH_D = ['C#'] * 4
CH_G = ['F#m', 'F#m', 'G', 'F#m', 'F#m', 'G', 'C#', 'C#']
CH_G2 = ['Bm', 'Bm', 'C', 'Bm', 'F#m', 'G', 'C#', 'C#']
CH_E = ['F#m', 'D', 'E', 'F#m', 'F#m', 'D', 'E', 'C#']
CH_H = ['F#m', 'D', 'E']
# EL TEMA DEL HÉROE (T_F de mirror_boss.py, nota a nota), rearmonizado (ver la cabecera)
T_F = MB.T_F
CH_F = ['Bm7', 'C#7', ['F#m7', 'E'], 'F#m', 'Bm', 'C#m', 'D', 'E']
# F2: el espejo contesta en el compás 4 (el héroe sostiene Do#; el motivo baja y acaba en su mismo Do#: ese compás
# pasa a Do#, y el Fa# que anticipaba el Fa#m baja a Re, que lleva por grado al Do#); la segunda mitad, una octava
# arriba, hasta Si6
def _up(bars, semis):
    out = []
    for txt in bars:
        toks = []
        for tok in txt.split():
            st, rest = tok.split(':'); nm, d = rest.split('/')
            m = 12 * (int(nm[-1]) + 1) + N[nm[:-1]] + semis
            toks.append('%s:%s%d/%s' % (st, [k for k, v in N.items() if v == m % 12][0], m // 12 - 1, d))
        out.append(' '.join(toks))
    return out
T_F2 = T_F[:2] + [T_F[2].replace('11:F#5/1', '11:D5/1'), "0:C#5/9 " + MIRROR] + _up(T_F[4:], 12)
CH_F2 = CH_F[:3] + ['C#'] + CH_F[4:]

SECS = [('IN', T_IN, CH_IN), ('L', T_L, CH_L),
        ('A', MB.T_A + MB.A_END, CH_A), ('A2', MB.T_A + MB.A_END2, CH_A), ('B', MB.T_B, CH_B), ('C', MB.T_C, CH_C),
        ('D', MB.T_D, CH_D), ('A3', MB.T_A + MB.A_END, CH_A), ('F1', T_F, CH_F), ('F2', T_F2, CH_F2),
        ('G', MB.T_G, CH_G), ('G2', MB.T_G2, CH_G2), ('E', MB.T_E, CH_E), ('H', MB.T_H[:3], CH_H), ('L', T_L, CH_L)]
NAMES = {'IN': 'intro', 'L': 'L golpes', 'A': 'A tema', 'A2': "A' tema+", 'B': 'B desarrollo', 'C': 'C puente',
         'D': 'D subida', 'A3': "A'' tema+espejo", 'F1': 'F1 héroe', 'F2': 'F2 héroe otra vez', 'G': 'G furia',
         'G2': 'G2 furia 2', 'E': 'E clímax', 'H': 'H cierre'}
HERO_SECS = ('F1', 'F2')
GALLOP = ('A', 'A2', 'A3', 'B')          # la negra con puntillo se parte en larga-corta (como en la fase 1)
HAMMER = ('F2',)                         # las notas largas, a golpes de galope (2+1); no el Do# que sostiene mientras contesta el espejo
LOUD = ('A', 'A2', 'B', 'A3', 'F1', 'F2', 'G', 'G2', 'E', 'H')
HEAVY = ('A3', 'F1', 'F2', 'G', 'G2', 'E')      # golpes en cada tiempo, caja fantasma, pulso una octava arriba
DOUBLE = ('F1', 'F2', 'E')               # doble bombo (corcheas seguidas) y timbal en cada compás
EXEMPT = ('G', 'G2')                     # la furia: riff de notas de paso de la fase 1 (aprobado), no se comprueba


def pm(nm):
    return 12 * (int(nm[-1]) + 1) + N[nm[:-1]]


def song():
    """mel: (compás desde 0, corchea, nota, duración, sección, voz 'h' / 'm'); raw: las mismas notas SIN partir
    (para el coro que canta el héroe); secs: (tipo, b0, b1)"""
    mel, raw, chords, tag, secs = [], [], [], [], []
    for kind, bars, chs in SECS:
        b0 = len(chords)
        for i, txt in enumerate(bars):
            for tok in txt.split():
                st, rest = tok.split(':'); nm, d = rest.split('/')
                voice = 'm' if d.endswith('*') else 'h'
                st, n, d = int(st), pm(nm), int(d.rstrip('*'))
                raw.append((b0 + i, st, n, d, kind, voice))
                if (kind in HAMMER and d % 3 == 0 and st % 3 == 0 and d < 9) or (kind in GALLOP and d == 3 and st % 3 == 0):
                    for u in range(0, d, 3):
                        mel.append((b0 + i, st + u, n, 2, kind, voice)); mel.append((b0 + i, st + u + 2, n, 1, kind, voice))
                else:
                    mel.append((b0 + i, st, n, d, kind, voice))
        for c in chs:
            chords.append(tuple(c) if isinstance(c, list) else (c, c))
        tag += [kind] * len(chs)
        secs.append((kind, b0, len(chords)))
    mel.sort(key=lambda e: (e[0], e[1], e[5]))
    return mel, raw, chords, tag, secs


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
            if kind in EXEMPT or n % 12 in tones(chord_at(chords, b, st)): continue
            if st + d == 12 and b + 1 < len(chords) and n % 12 in tones(chords[b + 1][0]): continue
            if is_sus(e, chords): sus.append((kind, b, st)); continue
            prev = line[i - 1][2] if i > 0 else n
            nxt = line[i + 1][2] if i + 1 < len(line) else n
            if d >= 3 or abs(n - prev) > 2 or abs(nxt - n) > 2: bad.append((kind, b, st, n, d, v))
    return bad, sus


def stats(mel, chords, kinds=None):
    """Los números de music-guide §8 (notas del acorde, por grado, repetidas, largas) + fuera del tiempo fuerte"""
    line = [e for e in mel if e[5] == 'h' and e[4] not in ('IN', 'L') and (kinds is None or e[4] in kinds)]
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
I_ANS = {'vol': [13, 12, 11, 10, 10, 9], 'sus': 9, 'duty': [0.125, 0.125, 0.25]}   # el espejo: cristal fino
I_OCT = {'vol': [9, 8, 7, 7, 6, 6], 'sus': 6, 'duty': 0.5}                          # la tercera octava
I_HCH = {'vol': [5, 7, 9, 10, 10, 10, 11], 'sus': 11, 'vib': (18, 0.14, 4.8), 'duty': 2.0}   # el coro que canta al héroe
SNARE_N, CRASH = MB.SNARE_N, MB.CRASH
GONG = [15, 14, 14, 13, 13, 12, 12, 11, 11, 10, 10, 9, 9, 8, 8, 7, 7, 6, 6, 5, 5, 4, 4, 3, 3, 2, 2, 1, 1]


def build():
    mel, raw, chords, tag, secs = song()
    NB = len(chords)
    sec_of = []
    for kind, b0, b1 in secs: sec_of += [(kind, b0, b1)] * (b1 - b0)
    NF = F.frames_for(NB * BAR + 3)
    Cn = {k: Chan(NF) for k in ('lead', 'dbl', 'oct', 'ctr', 'ans', 'soft', 'bell', 'bell2', 'hch', 'p1', 'p2',
                                'c1', 'c2', 'arp')}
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

    def boom(t, crash=True):                                   # el golpe gordo: bombo profundo, timbal y platillo largo
        hit(kick, TN.KICK_DEEP, t, 1.0); hit(tom, W.TOMS[2], t, 1.0)
        if crash: NZ['crash'].hit(t, 3, GONG)

    # ── MELODÍA y sus capas ──
    for b, st, n, d, kind, voice in mel:
        k = b - sec_of[b][1]
        t0, t1 = tv(b, st), tv(b, st) + d * S8 * 0.93
        if kind == 'IN' and k < 2:                             # sale del suelo: el motivo en campanas y coro
            play(Cn['bell'], t0, t0 + d * S8, n, I_BELL, q=q_n163, release=8)
            play(Cn['hch'], t0, t1, n - 12, I_CHOIR, q=q_n163, release=6)
        elif kind == 'IN':                                     # se ríe (y su reflejo): cristal, campanas; en el 4, el pulso crece
            t1 = t0 + S8 * 0.7
            play(Cn['ans'], t0, t1, n, I_ANS, vs=0.85 + 0.1 * (st / 12) + 0.1 * (k - 2), release=1)
            play(Cn['bell2'], t0, t0 + 2 * S8, n + 12, I_BELL, q=q_n163, vs=0.7, release=3)
            if k == 3: play(Cn['dbl'], t0, t1, n - 12, I_PUL, vs=0.6 + 0.4 * st / 12, release=1)
        elif kind == 'C':                                      # el puente: voz suave + caja de música arriba
            play(Cn['soft'], t0, t1, n, I_SOFT, q=q_n163, release=4)
            play(Cn['bell'], t0, t0 + max(d, 3) * S8, n + 12, I_BELL, q=q_n163, release=6)
        elif kind == 'D':                                      # la subida: el pulso, cada vez más fuerte, y el cristal
            play(Cn['dbl'], t0, t1, n, I_PUL, vs=0.8 + 0.12 * k, release=2)
            play(Cn['bell2'], t0, t0 + 2 * S8, n + 12, I_BELL, q=q_n163, vs=0.6 + 0.15 * k, release=3)
        elif voice == 'm':                                     # EL ESPEJO contesta al héroe: pulso fino + campanas
            play(Cn['ans'], t0, tv(b, st) + d * S8 * (0.8 if d <= 2 else 0.93), n, I_ANS, release=2)
            play(Cn['bell2'], t0, t0 + max(d, 3) * S8, n + 12, I_BELL, q=q_n163, release=6)
        else:
            if d <= 2: t1 = tv(b, st) + d * S8 * (0.85 if kind in ('G', 'G2') else 0.72)     # picado
            play(Cn['lead'], t0, t1, n - 12, I_SAW, q=q_saw, release=2 if d <= 2 else 3)
            high = n + 12 > 96                                 # (la mitad alta de F2: el pulso no sube otra octava)
            up = 12 if (kind in HEAVY or kind in ('L', 'B')) and not high else 0
            if d >= 4:                                         # sobre las notas largas el pulso TREMOLA en corcheas
                for i_ in range(d):
                    play(Cn['dbl'], t0 + i_ * S8, t0 + (i_ + 0.6) * S8, n + up, I_PUL, release=1)
            else:
                play(Cn['dbl'], t0, t1, n + up, I_PUL, release=2)
            if kind in ('F2', 'E', 'G2', 'L'):                 # la tercera octava
                play(Cn['oct'], t0, t1, n - 12 if high else n, I_OCT, release=2)
            if kind not in ('L',):
                play(Cn['bell'], t0, t0 + max(d, 3) * S8, n + (0 if high else 12), I_BELL, q=q_n163, release=6)
            if kind == 'A3':                                   # el ESPEJO: la inversión diatónica, a la vez, debajo
                r, q = CH[chord_at(chords, b, st)]
                play(Cn['ctr'], t0, t1, MB.invert(int(n), (r, q[:3])) - 12, I_CTR, release=2)
    # EL CORO CANTA AL HÉROE (sus notas largas, sin partir): en la octava del medio
    for b, st, n, d, kind, voice in raw:
        if kind in HERO_SECS and voice == 'h' and d >= 3:
            k = b - sec_of[b][1]
            m = n - 12 if n + 12 > 96 else n
            play(Cn['hch'], tv(b, st), tv(b, st) + d * S8 * 0.95, m, I_HCH, q=q_n163,
                 vs=1.0 if kind == 'F1' else 1.25, release=5)

    # ── ACOMPAÑAMIENTO y BATERÍA, compás a compás ──
    lo = lambda r: 30 + (r - 30) % 12                          # (el bajo, de Fa#1 hacia arriba)
    for b in range(NB):
        kind, b0, b1 = sec_of[b]
        k = b - b0
        last = b + 1 == b1
        nxt = sec_of[b1][0] if b1 < NB else 'A'
        heavy = kind in HEAVY
        fin = kind == 'G2' and k >= 4                          # el remate de la furia: todo a corcheas
        for half, name in enumerate(chords[b]):
            r, q = CH[name]
            s0 = half * 6
            notes = [66 + (r - 66) % 12 + iv for iv in q[:3]]
            # ── BAJO (slap) ──
            if kind == 'IN':
                if k < 2:
                    if half == 0: slap.add(tv(b, 0), tv(b, 11.5), lo(r))            # pedal
                else:
                    for e in range(6): slap.add(tv(b, s0 + e), tv(b, s0 + e + 0.9), lo(r) + (12 if k == 3 and e % 3 == 2 else 0))
            elif kind == 'L':
                if half == 0:                                                       # galope
                    for bt in (0, 3):
                        slap.add(tv(b, bt), tv(b, bt + 1.8), lo(r)); slap.add(tv(b, bt + 2), tv(b, bt + 2.9), lo(r) + 12)
                else:
                    for e in range(5): slap.add(tv(b, 6 + e), tv(b, 6 + e + 0.9), lo(r) + (12 if e % 2 else 0))
            elif kind == 'C':
                slap.add(tv(b, s0), tv(b, s0 + 5.6), lo(r) + 12)                    # notas largas, una octava arriba
            elif kind == 'D' or fin:
                for e in range(6):                                                  # corcheas (el remate, al unísono)
                    slap.add(tv(b, s0 + e), tv(b, s0 + e + 0.9), lo(r) + (12 if fin and e in (2, 5) else 0))
            else:                                                                   # GALOPE: larga-corta, la corta en la octava
                for bt in (0, 3):
                    slap.add(tv(b, s0 + bt), tv(b, s0 + bt + 1.8), lo(r))
                    slap.add(tv(b, s0 + bt + 2), tv(b, s0 + bt + 2.9), lo(r) + (7 if kind == 'B' else 12))
            # ── CORO (colchón): tercera y quinta; en el clímax y en la 2ª pasada del héroe, octava y quinta ──
            vs = {'A': 0.8, 'A2': 0.9, 'B': 0.95, 'C': 0.9, 'D': 0.6 + 0.2 * k, 'A3': 1.0, 'F1': 1.25, 'F2': 1.6,
                  'G': 1.1, 'G2': 1.2, 'E': 1.5, 'H': 1.0, 'L': 1.1}.get(kind)
            if kind == 'IN' and k >= 2: vs = 0.6 + 0.3 * (k - 2)
            if vs:
                # (en el compás 8 del héroe, octava y quinta: su La apoyatura no choca con el Sol# del coro)
                sus8 = kind in HERO_SECS and k == 7
                pair = [notes[0] + 12, notes[2]] if kind in ('E', 'F2') or sus8 else notes[1:3]
                ln = 4.8 if kind == 'L' and half == 1 else 5.7
                for ch_, m in zip(('p1', 'p2'), pair):
                    play(Cn[ch_], tv(b, s0), tv(b, s0) + ln * S8, m, I_CHOIR, q=q_n163, vs=vs, release=5)
            # ── GOLPES de quinta ──
            root = 54 + (r - 54) % 12
            if kind == 'L':
                bts = (0, 2, 3, 5) if half == 0 else (0, 3)
            elif kind == 'IN':
                bts = (0, 3) if k == 3 else ()
            elif kind in LOUD:
                bts = (0, 2, 3, 5) if heavy else (0, 3)                          # (en lo más fuerte, al galope)
            else:
                bts = ()
            for bt in bts:
                ln = 0.9 if bt % 3 == 2 else (1.6 if kind in ('L', 'IN') else 2.2)    # (la corta del galope no pisa el acorde siguiente)
                play(Cn['c1'], tv(b, s0 + bt), tv(b, s0 + bt) + ln * S8, root, I_STAB, release=2)
                play(Cn['c2'], tv(b, s0 + bt), tv(b, s0 + bt) + ln * S8, root + 7, I_STAB, release=2)
            # ── ARPEGIO en corcheas: el acompañamiento del puente, y brillo en todo lo fuerte ──
            if kind == 'C' or kind in LOUD:
                for e in range(6):
                    nn = notes[(0, 1, 2, 1, 2, 1)[e] if kind == 'C' else e % 3] + (0 if kind == 'C' else 12) + \
                        (12 if e >= 3 and kind != 'C' else 0)
                    play(Cn['arp'], tv(b, s0 + e), tv(b, s0 + e) + S8 * (1.6 if kind == 'C' else 0.7), nn, I_ARP,
                         vs=1.4 if kind == 'C' else (1.15 if heavy else 1.0), release=2 if kind == 'C' else 0)
        # ── BATERÍA (12/8: tiempos en las corcheas 0, 3, 6, 9) ──
        for st in range(12):
            t = tv(b, st)
            if kind == 'IN':
                if k == 0:                                     # SALE DEL SUELO: el golpe, y timbal en el 3
                    if st == 0: boom(t)
                    if st == 6: hit(tom, W.TOMS[2], t, 0.9); hit(kick, TN.KICK_DEEP, t, 0.8)
                elif k == 1:                                   # timbales en cada tiempo
                    if st % 3 == 0: hit(tom, W.TOMS[2 if st in (0, 6) else 1], t, 0.75 + 0.05 * st / 3); hit(kick, TN.KICK_DEEP, t, 0.6 if st in (0, 6) else 0.4)
                elif k == 2:                                   # la risa: bombo en los tiempos, caja en corcheas que crece
                    if st % 3 == 0: hit(kick, TN.KICK, t, 0.8); hit(tom, W.TOMS[1], t, 0.6)
                    snare(t, 0.25 + st * 0.02, [4 + st // 3, 2, 1])
                    NZ['hat'].hit(t, 1, [3, 1])
                else:                                          # el reflejo: redoble en semicorcheas que crece, timbales al final
                    if st % 3 == 0: hit(kick, TN.KICK, t, 0.9)
                    v = 0.3 + st * 0.03
                    snare(t, v, [4 + st // 2, 3, 1]); snare(t + S8 / 2, v * 0.85, [3 + st // 2, 2, 1])
                    if st >= 9: hit(tom, W.TOMS[st - 9], t, 1.0)
            elif kind == 'L':                                  # golpes al galope · redoble con timbales · la última corchea, nada
                if st in (0, 2, 3, 5): hit(kick, TN.KICK, t, 1.0); hit(tom, W.TOMS[2], t, 0.8)
                if st == 3: snare(t, 1.0)
                if st == 0: NZ['crash'].hit(t, 3, CRASH)
                if 6 <= st <= 10:
                    for h_ in range(2):
                        snare(t + h_ * S8 / 2, 0.4 + (st - 6) * 0.08 + h_ * 0.04, [6 + (st - 6) + h_, 4, 2])
                    hit(tom, W.TOMS[min(2, (st - 6) * 3 // 5)], t, 0.75)
                    hit(kick, TN.KICK, t, 0.6)
            elif kind == 'C':                                  # casi nada: bombo en el 1 y el 3, platos en los tiempos
                if st in (0, 6): hit(kick, TN.KICK, t, 0.6)
                if st % 3 == 0: NZ['hat'].hit(t, 0, [4, 2, 1])
                elif st % 3 == 2: NZ['hat'].hit(t, 0, [2, 1])
            elif kind == 'D':                                  # redoble que crece: corcheas → semicorcheas, timbales al final
                v = 0.3 + 0.15 * (k + 1) + st * 0.02
                snare(t, v, [7 + 2 * k, 4, 2])
                if k >= 2: snare(t + S8 / 2, v * 0.8, [6 + 2 * k, 3, 1])
                if st % 3 == 0: hit(kick, TN.KICK, t, 0.8)
                if k == 3 and st >= 6: hit(tom, W.TOMS[min(2, (st - 6) // 2)], t, 1.0)
            else:
                # bombo al GALOPE (0·2·3·5·6·8·9·11); doble bombo (corcheas seguidas) en el héroe, el clímax y el remate
                if st % 3 != 1 or kind in DOUBLE or fin:
                    hit(kick, TN.KICK, t, 1.0 if st in (0, 6) else (0.85 if st % 3 == 0 else 0.7))
                if st in (3, 9): snare(t, 1.0)
                elif heavy and st in (7, 10): snare(t, 0.35, [6, 3, 1])
                elif kind == 'F2' and st == 11: snare(t, 0.3, [5, 2, 1])
                if st not in (3, 9): NZ['hat'].hit(t, 1, [5, 2, 1] if st % 3 == 0 else [3, 1])
                if kind == 'B' and st in (10, 11) and k % 2 == 1: hit(tom, W.TOMS[st - 9], t, 0.9)
                if kind in DOUBLE and st == 0: hit(tom, W.TOMS[2], t, 0.9)          # timbal en cada compás
                if kind in HERO_SECS and k == 3 and st >= 9: hit(tom, W.TOMS[st - 9], t, 0.85)   # donde el héroe respira
                if last and nxt != 'L' and st >= 6:                                 # redoble y timbales al cerrar la sección
                    snare(t, 0.5 + (st - 6) * 0.08, [8 + (st - 6), 5, 2]); hit(tom, W.TOMS[min(2, (st - 6) // 2)], t, 0.7)
                    if kind in DOUBLE or kind in ('F1', 'G2'): snare(t + S8 / 2, 0.4 + (st - 6) * 0.08, [7 + (st - 6), 4, 1])
                if st == 0 and k == 0 and kind in ('A', 'F1', 'F2', 'E'): boom(t, crash=False)   # el golpe gordo
            # platillos: al entrar cada sección fuerte; cada 2 compases en las fuertes; cada compás en las más fuertes
            if st == 0 and kind in LOUD and (k % 2 == 0 or kind in ('F2', 'E', 'G', 'G2')):
                NZ['crash'].hit(t, 3, GONG if k == 0 and kind in ('A', 'F1', 'F2', 'E') else CRASH)
        if (kind == 'IN' and k == 3) or (kind == 'D' and k == 3) or (kind in ('F2', 'G2') and last):
            riser(b)
        if kind == 'L':
            riser(b, 11)                                       # (se corta en seco: la última corchea, vacía)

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
        'herochoir': wave('hch'), 'choir': wave('p1') + wave('p2'), 'stabs': pulse('c1') + pulse('c2'),
        'arp': pulse('arp'), 'bass': slap.render(n + tail),
        'kick': cut(F.tnd_dac((kick + 64) / 22638.0) - base), 'toms': cut(F.tnd_dac((tom + 64) / 22638.0) - base),
        'snare': cut(F.tnd_dac((sn + 64) / 22638.0) - base) + cut(F.tnd_dac(NZ['snare'].render() / 22638.0 * 12)),
        'hat': cut(F.tnd_dac(NZ['hat'].render() / 22638.0 * 12)),
        'crash': cut(F.tnd_dac(NZ['crash'].render() / 22638.0 * 12)) + cut(F.tnd_dac(NZ['fx'].render() / 22638.0 * 12)),
    }
    S['bell'] = GN.delay(S['bell'], 2 * S8, 0.3, 2, 3000)[:len(S['bell'])]
    LV = {'lead': 0, 'dbl': -7, 'oct': -11, 'mirror': -5, 'answer': -3, 'soft': -3, 'bell': -5, 'herochoir': -6,
          'choir': -6, 'stabs': -9, 'arp': -12, 'bass': 0, 'kick': 0, 'toms': -2, 'snare': -2, 'hat': -12, 'crash': -9}
    # (el acompañamiento, +3 dB respecto a la melodía, como en mirror_boss.py: en el juego la melodía tapa lo demás)
    for k_ in ('choir', 'stabs', 'arp', 'bass', 'kick', 'toms', 'snare', 'hat', 'crash'): LV[k_] += 3.0
    g = GN.level(S, LV, 'lead')
    from scipy.signal import butter, sosfilt
    x = sum(S[k_] * g[k_] for k_ in S)
    x = sosfilt(butter(1, 30, btype='high', fs=SR, output='sos'), x)
    side = S['arp'] * g['arp'] * 0.6 + S['choir'] * g['choir'] * 0.4 - S['mirror'] * g['mirror'] * 0.5 + \
        S['bell'] * g['bell'] * 0.3 + S['hat'] * g['hat'] * 0.3 - S['answer'] * g['answer'] * 0.3
    # DINÁMICA por secciones (dB): la escalada de la fase 1, un escalón más arriba en el héroe (F2 es el techo con E);
    # los dos compases L (fin de la intro y fin del bucle) al mismo nivel
    DYN = {'IN': (-7.0, -4.0), 'L': (-1.0, -0.5), 'A': (0.3, -0.3), 'A2': (0.6, 1.2), 'B': (1.0, 1.5), 'C': (-6.0, -5.0),
           'D': (-6.0, -0.5), 'A3': (1.2, 1.7), 'F1': (2.0, 2.6), 'F2': (3.0, 3.6), 'G': (3.2, 3.6), 'G2': (3.6, 4.0),
           'E': (4.2, 4.4), 'H': (2.5, 1.2)}
    env = np.ones(len(x))
    for kind, b0, b1 in secs:
        a_, e_ = DYN[kind]
        i0, i1 = int(b0 * BAR * SR), min(len(x), int(b1 * BAR * SR))
        env[i0:i1] = 10 ** ((a_ + (e_ - a_) * np.arange(i1 - i0) / max(1, i1 - i0)) / 20)
    env[int(NB * BAR * SR):] = env[int(NB * BAR * SR) - 1]
    # ACENTOS: el golpe con que sale del suelo (1er tiempo de la intro) y el "¡JEFE!" (1er compás del bucle)
    for b_, db_, ln_ in ((0, 6.0, 1.5 * 3 * S8), (INTRO, 3.0, BAR)):
        i0 = int(b_ * BAR * SR); m_ = int(ln_ * SR)
        env[i0:i0 + m_] *= 10 ** (db_ * (1 - np.arange(m_) / m_) / 20)
    k_ = int(0.03 * SR); env = np.convolve(np.pad(env, k_, mode='edge'), np.ones(2 * k_ + 1) / (2 * k_ + 1), mode='valid')[:len(x)]
    x, side = x * env, side * env
    y = F.master(np.stack([x + side, x - side], 1), lufs=LUFS)
    # la cola que suena DESPUÉS del final del bucle no se pliega: la intro acaba con el mismo compás L, así que el
    # principio del bucle ya lleva esa misma cola (la de la intro). Se mide lo que se descarta y se corta.
    tail_db = 20 * np.log10(np.sqrt(np.mean(y[n:n + int(0.5 * SR)] ** 2)) + 1e-9) - \
        20 * np.log10(np.sqrt(np.mean(y[n_i:n] ** 2)) + 1e-9)
    y = y[:n]
    return y, mel, chords, secs, n_i, (S, g, n, tail_db)


def report(y, mel, chords, secs, n_i, mix):
    S, g, n, tail_db = mix
    NB = len(chords)
    GN.report(NAME, y, S, g, n)
    mono = y.mean(1)
    rms = lambda a, e: 20 * np.log10(np.sqrt(np.mean(mono[int(a * BAR * SR):int(e * BAR * SR)] ** 2)) + 1e-9)
    ref = rms(secs[2][1], secs[2][2])
    print('  secciones (dB respecto a A): ' + ' · '.join('%s %+.1f' % (NAMES[kd], rms(b0, b1) - ref) for kd, b0, b1 in secs))
    print(f'  {BPM} negras con puntillo/min, 12/8, Fa# menor; compás {BAR:.6f} s')
    print(f'  INTRO {INTRO} compases = {INTRO * BAR:.6f} s exactos = {n_i} muestras ({n_i / SR:.6f} s)')
    print(f'  bucle {NB - INTRO} compases = {(NB - INTRO) * BAR:.3f} s ({n - n_i} muestras); melodía {len(mel)} notas')
    bad, sus = check(mel, chords)
    print(f'  notas fuera del acorde largas o con salto: {bad or "ninguna"}')
    print(f'  apoyaturas del compás 8 del héroe (La sobre Mi, como el original): {len(sus)}')
    for lbl, ks in (('todo', None), ('el héroe F1+F2', HERO_SECS)):
        ct, st, rp, lg, off = stats(mel, chords, ks)
        print(f'  melodía ({lbl}): del acorde {100 * ct:.0f} % · por grado {100 * st:.0f} % · repetidas {100 * rp:.0f} % · '
              f'largas {100 * lg:.0f} % · fuera del tiempo fuerte {100 * off:.0f} %')
    print(f'  costura: compás L de la intro {rms(INTRO - 1, INTRO):.1f} dB · compás L del bucle {rms(NB - 1, NB):.1f} dB · '
          f'última corchea (respiro) {rms(INTRO - 1 / 12, INTRO):.1f} / {rms(NB - 1 / 12, NB):.1f} dB · '
          f'primer compás del bucle {rms(INTRO, INTRO + 1):.1f} dB · cola descartada tras el bucle {tail_db:.1f} dB')
    mx = np.abs(y).max()
    print(f'  pico {mx:.3f} (techo 0.8); muestras no finitas: {int((~np.isfinite(y)).sum())}')


def write_mid(path, mel):
    import mido
    mid = mido.MidiFile(ticks_per_beat=480)
    tr = mido.MidiTrack(); mid.tracks.append(tr)
    tr.append(mido.MetaMessage('time_signature', numerator=12, denominator=8, time=0))
    tr.append(mido.MetaMessage('key_signature', key='F#m', time=0))
    tr.append(mido.MetaMessage('set_tempo', tempo=int(round(60e6 / (BPM * 1.5))), time=0))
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
    """La entrada del catálogo (una línea, tras la de mirror_boss; si ya hay una, se sustituye). levels.py pone
    luego el volumen."""
    p = os.path.join(F.MUSIC_DIR, 'index.json')
    raw = open(p, encoding='utf-8').read()
    lines = raw.split('\n')
    mine = [i for i, l in enumerate(lines) if re.search(r'"id": "%s"' % NAME, l)]
    vol = re.search(r'"volume": ([0-9.]+)', lines[mine[0]]).group(1) if mine else '0.63'
    line = ('    { "id": "%s",    "name": "%s",        "intro": "%s_intro.ogg", "loop": "%s_loop.ogg", '
            '"level": false, "boss": true, "volume": %s },') % (NAME, TITLE, REL, REL, vol)
    if mine:
        old = lines[mine[0]]
        lines[mine[0]] = line if old.rstrip().endswith(',') else line.rstrip(',')
    else:
        at = next(i for i, l in enumerate(lines) if re.search(r'"id": "mirror_boss"', l))
        lines.insert(at + 1, line)
    s = '\n'.join(lines)
    json.loads(s)
    if s != raw:
        open(p, 'w', encoding='utf-8').write(s)
    print('  ' + p + ' (entrada %s)' % NAME)


LEEME = """AÑICOS — la música de la FASE 2 del Espejo (id mirror_boss_2), 2ª versión. NO SE HA ESCUCHADO: comprobada solo
con números.

Generador: tools/music/mirror_boss_2.py. Es el tema de la FASE 1 (mirror_boss) más épico: 12/8 a 174 negras con
puntillo/min (la fase 1 va a 158), Fa# menor, los mismos instrumentos con más capas y más batería, y la parte "hero"
DOS VECES seguidas (la segunda, más: martilleada, tercera octava, el espejo contestando, una octava arriba al final).

La INTRO dura exactamente {intro:.3f} s (5 compases): empieza cuando el Espejo sale del suelo; el bucle empieza con un
golpe = el aviso "¡JEFE!".

Archivos:
  espejo_fase2_intro.ogg     la intro (suena una vez): {intro:.3f} s
  espejo_fase2_loop.ogg      el bucle (se repite sin volver a la intro): {loop:.1f} s
  espejo_fase2_previa.ogg    intro + bucle + los primeros 30 s del bucle otra vez (para oír la costura)
  espejo_fase2_costura.ogg   los últimos 12 s del bucle seguidos de sus primeros 12 s
  espejo_fase2.mid           la melodía

Qué buscar (minuto:segundo en la previa, contando la intro):
{marks}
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
