#!/usr/bin/env python3
# tools/music/monstruo_boss_2.py — "ESQUIRLAS": la música de la FASE 2 de El Monstruo (id `mente_espejo_jefe_2`), la
# pelea al revés dentro de la mente del Espejo (el jugador es el Espejo; el jefe es el monstruo).
#
# La historia: matas al monstruo, falsa victoria… y VUELVE con un escudo de 8 esquirlas de cristal en órbita; el suelo
# se rompe y todos caen a la arena de cristal de abajo (gris, estática, agrietada). La INTRO de esta pista empieza en
# el instante en que vuelve a salir; el juego espera exactamente lo que dura la intro y el aviso "¡JEFE!" aparece justo
# cuando empieza el BUCLE (su compás 1, tiempo 1 es un golpe con todo).
#
# EL ENCARGO (aprobado por el usuario): una versión ÉPICA de «El Monstruo» (monstruo_boss.py) cuyo MOTIVO PRINCIPAL es
# el MOTIVO DEL ESPEJO (mirror_boss.py) — "tu lado" en esa pelea, igual que la parte del héroe es el lado del monstruo
# en «Añicos» (mirror_boss_2.py) —; más épica y enérgica que «El Monstruo», con su identidad (Re menor, 4/4, el 3+3+2
# de la casa, pulso 25 %, bajo slap, batería DPCM) y el motivo del Espejo delante. La sección donde el tema del Espejo
# vuela suena DOS VECES seguidas, como el héroe en «Añicos».
# Cómo se ha leído:
#   · EL MOTIVO DEL ESPEJO es la llamada del revés: el acorde BAJANDO desde su raíz (1-5-3-1: Do#-Sol#-Mi#-Do# sobre
#     la dominante en Fa# menor). En Re menor, sobre la dominante, es La-Mi-Do#-La; y con la misma forma sobre cada
#     acorde de «El Monstruo» (Re-La-Fa-Re, Si♭-Fa-Re-Si♭, Do-Sol-Mi-Do). La llamada del monstruo sube (5-1-3-5); la
#     del Espejo baja (1-5-3-1), con el mismo ritmo 3+3+2: es su reflejo exacto.
#   · EL TEMA (A) es el de «El Monstruo» con las CABEZAS dadas la vuelta: cada frase empieza con el motivo del Espejo
#     en 3+3+2 donde «El Monstruo» subía con la llamada; mismos acordes (i–i–VI–VII | i–iv–V–V), mismo final.
#   · LA VOZ DEL ESPEJO es la SIERRA del VRC6 (su instrumento en mirror_boss.py; «El Monstruo» la cambió por el pulso
#     25 % del monstruo). Aquí aparece poco a poco: contesta al monstruo en el desarrollo y en el clímax, sube en la
#     subida, dobla el tema en A'' y LLEVA LA MELODÍA en la sección M.
#   · M — "EL TEMA DEL ESPEJO": la melodía del tema A de la fase 1 del Espejo (mirror_boss.T_A, cuyo compás 4 ES el
#     motivo) pasada a Re menor y a 4/4: sus acordes caen justo en los de «El Monstruo» (Rem · Si♭ · Do · La | Rem ·
#     Solm · Mi♭–La · Rem; el Mi♭, la napolitana, es el giro oscuro de la pieza). Cada tiempo de 12/8 se vuelve una
#     negra (3 corcheas → 4 semicorcheas, larga-corta 2+1 → 3+1, con puntillo) y el compás 7 (hemiolia en la fase 1)
#     pasa al 3+3+2. El compás 3 es Do7 (el Si♭ de la melodía es su séptima).
#       M1 — la sierra canta el tema (una octava por encima de la voz del monstruo), el coro canta sus notas largas,
#            el pulso del monstruo una octava abajo, el pulso doble y las campanas arriba; doble bombo al galope,
#            timbal en cada compás, golpes de quinta en 3+3+2.
#       M2 — la segunda pasada, MÁS: las notas largas MARTILLEADAS al galope (2+1+1), el monstruo CONTESTANDO con su
#            llamada (subiendo) donde el Espejo sostiene (compases 2, 6 y 8: al revés que en B y E), coro en quintas
#            y octavas, platillo en cada compás, y los compases 5-7 UNA OCTAVA ARRIBA (Re7 en el pulso, la nota más
#            alta de la pieza; la sierra no pasa de Do7).
#   · B y E (el desarrollo y el clímax) son los de «El Monstruo» (la llamada del monstruo en secuencia; la llamada
#     martilleada) con el ESPEJO CONTESTANDO en la sierra, con su motivo bajando, en cada nota larga del monstruo: el
#     duelo. En A'' la llamada del monstruo suena DEBAJO del tema (en «El Monstruo» era el Espejo el que iba debajo).
#
# LA INTRO (requisito del juego): 5 compases EXACTOS a ♩ = 168 = 7,142857 s (315000 muestras; un compás = 63000
# muestras justas), sin anacrusa ni cola:
#   1 VUELVE A SALIR: golpe (bombo profundo, timbal, platillo largo) y la llamada del monstruo despacio en campanas y coro
#   2 la llamada sigue subiendo; timbales en cada tiempo
#   3 la llamada MARTILLEADA en semicorcheas en el pulso del monstruo, subiendo (La×4 Re×4 Fa×4 La×4); la caja crece
#   4 …y el ESPEJO contesta: su motivo martilleado en la sierra, BAJANDO (La×4 Mi×4 Do#×4 La×4) sobre la dominante;
#     redoble que crece, subida de ruido
#   L GOLPES en 3+3+2 sobre La (todos a la vez), redoble con timbales y la sensible Do# que resuelve en el Re del tema;
#     la última semicorchea en silencio (el respiro antes del golpe) → compás 1 del bucle = "¡JEFE!"
# El bucle acaba con el MISMO compás L (tras el cierre H), así que el tema A entra igual las dos veces; por eso no se
# pliega la cola (music-guide §5: la intro y el bucle terminan con el mismo compás).
#
# FORMA (4/4, ♩ = 168 — «El Monstruo» va a 156 —, compás de 1,4286 s): intro 5 · A 8 · A' 8 · B 8 (desarrollo: el
#   duelo) · C 8 (respiro en Fa mayor) · D 4 (subida: el motivo trepando) · A'' 8 (tema + la llamada debajo) · M1 8
#   (el tema del Espejo) · M2 8 (otra vez, más) · E 8 (clímax: la llamada martilleada y el Espejo contestando) · H 4
#   (cierre: 3 + L) = bucle de 72 compases (102,86 s).
#
#   ~/.venvs/fm-music/bin/python tools/music/monstruo_boss_2.py
#       → previas en ~/FlappyMonster_pruebas/musica/monstruo_fase2/ (+ LEEME.txt); no toca assets/
#   REPORT=1  → solo números
#   INSTALL=1 → además assets/music/bosses/mente_espejo_jefe_2_{intro,loop}.ogg + tools/music/mid/mente_espejo_jefe_2.mid
#               y la entrada del catálogo (assets/music/index.json; "boss": true). Después: tools/music/levels.py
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

NAME = 'mente_espejo_jefe_2'
TITLE = 'Esquirlas'
REL = 'bosses/mente_espejo_jefe_2'     # (ruta dentro de assets/music; famicom.out la acepta tal cual)
PRUEBAS = os.path.expanduser('~/FlappyMonster_pruebas/musica/monstruo_fase2')
BPM = 168                               # («El Monstruo»: 156); a 168 un compás son 63000 muestras justas
S16 = 60.0 / BPM / 4                    # una semicorchea
BAR = 16 * S16                          # 1,428571 s
INTRO = 5                               # 5 compases = 7,142857 s: el juego espera esto antes del "¡JEFE!"
LUFS = -9.5
CEIL = 0.74                             # techo del masterizado (ver build)

N = {'C': 0, 'C#': 1, 'D': 2, 'Eb': 3, 'E': 4, 'F': 5, 'F#': 6, 'G': 7, 'G#': 8, 'A': 9, 'Bb': 10, 'B': 11}
MAJ, MIN, DOM7 = (0, 4, 7), (0, 3, 7), (0, 4, 7, 10)
CH = {'Dm': (2, MIN), 'Gm': (7, MIN), 'Bb': (10, MAJ), 'C': (0, MAJ), 'C7': (0, DOM7), 'A': (9, MAJ),
      'F': (5, MAJ), 'Eb': (3, MAJ)}
SEV = {'A': 7}                          # (la séptima de la dominante cuenta como del acorde: Sol sobre La)


def pm(nm):
    return 12 * (int(nm[-1]) + 1) + N[nm[:-1]]


def nm_of(m):
    return '%s%d' % ([k for k, v in N.items() if v == m % 12][0], m // 12 - 1)


# ── MELODÍAS: un texto por compás, 'semicorchea:nota/duración' (en semicorcheas). Sufijo de la voz:
#    (nada) = la melodía · '*' = el ESPEJO contesta (sierra) · '^' = el MONSTRUO contesta (su pulso) ──
# LA INTRO: la llamada despacio · martilleada subiendo (el monstruo) · el motivo del Espejo martilleado bajando
def _ham(notes, each=4, mark=''):
    return ' '.join('%d:%s/1%s' % (i * each + j, nm, mark) for i, nm in enumerate(notes) for j in range(each))
T_IN = ["0:A4/8 8:D5/8", "0:F5/8 8:A5/8", _ham(['A4', 'D5', 'F5', 'A5']), _ham(['A5', 'E5', 'C#5', 'A4'], mark='*')]
CH_IN = ['Dm', 'Dm', 'Dm', 'A']
# L: el compás que cierra la intro Y el bucle — golpes en 3+3+2 y la sensible (Do#) que resuelve en el Re del tema A;
# la última semicorchea, vacía
T_L = ["0:A5/3 3:A5/3 6:A5/2 8:E5/2 10:A5/2 12:C#6/3"]
CH_L = ['A']
# A — EL TEMA: el de «El Monstruo» con el motivo del Espejo (1-5-3-1 bajando, 3+3+2) en las cabezas
T_A = ["0:D6/3 3:A5/3 6:F5/2 8:D5/6 14:E5/1 15:F5/1",           # el motivo, sobre Rem (en «El Monstruo», la llamada subiendo)
       "0:E5/2 2:F5/2 4:A5/4 8:F5/2 10:A5/2 12:D6/2 14:C6/2",
       "0:Bb5/3 3:F5/3 6:D5/2 8:F5/4 12:Bb5/2 14:C6/2",          # …sobre Si♭…
       "0:C6/3 3:G5/3 6:E5/2 8:G5/4 12:C6/2 14:E6/2",            # …sobre Do
       "0:D6/3 3:A5/3 6:F5/2 8:A5/4 12:D6/4",                    # otra vez, y sube
       "0:D6/3 3:Bb5/3 6:G5/2 8:A5/2 10:Bb5/2 12:G5/4",
       "0:A5/3 3:E5/3 6:C#5/2 8:E5/4 12:A5/4",                   # EL MOTIVO de verdad, sobre la dominante
       "0:G5/2 2:F5/2 4:E5/8 12:C#5/2 14:E5/2"]                  # semicadencia (la de «El Monstruo»)
CH_A = ['Dm', 'Dm', 'Bb', 'C', 'Dm', 'Gm', 'A', 'A']
T_A2 = T_A[:6] + ["0:D6/3 3:Bb5/3 6:G5/2 8:A5/2 10:C#6/2 12:E6/4", "0:D6/12 12:A5/2 14:F5/2"]
CH_A2 = CH_A[:6] + [['Gm', 'A'], 'Dm']
# B — EL DUELO: el desarrollo de «El Monstruo» (su llamada en secuencia sobre VI, VII, i) y el Espejo contestando con su
# motivo en cada nota larga
def _ans(root_nm, at=8, mark='*'):
    """El motivo del Espejo (1-5-3-1 bajando, en corcheas) sobre el acorde de raíz `root_nm` (nota con octava)"""
    r = pm(root_nm)
    return ' '.join('%d:%s/2%s' % (at + 2 * i, nm_of(m), mark) for i, m in enumerate((r, r - 5, r - 8 if CH_THIRD.get(root_nm[:-1], 4) == 4 else r - 9, r - 12)))
CH_THIRD = {'D': 3, 'G': 3}             # (Re y Sol: acordes menores aquí → tercera menor, 1-5-♭3-1)
T_B = ["0:F4/3 3:Bb4/3 6:D5/2 8:F5/8 " + _ans('Bb5'),          # la llamada de Si♭… (y el Espejo contesta)
       "0:G4/3 3:C5/3 6:E5/2 8:G5/8 " + _ans('C6'),            # …de Do…
       "0:A4/3 3:D5/3 6:F5/2 8:A5/4 12:G5/2 14:F5/2",           # …de Re
       "0:E5/2 2:F5/2 4:A5/4 8:D6/8 " + _ans('D6'),
       "0:D6/2 2:C6/2 4:Bb5/4 8:F5/4 12:Bb5/4",
       "0:C6/2 2:D6/2 4:E6/4 8:G5/4 12:C6/4",
       "0:C#6/4 4:E6/4 8:A5/4 12:E5/4",
       "0:A5/8"]                                                # (medio compás de silencio antes del respiro)
CH_B = ['Bb', 'C', 'Dm', 'Dm', 'Bb', 'C', 'A', 'A']
# C — EL RESPIRO: el de «El Monstruo» en Fa mayor, con el motivo bajando en la cabeza
T_C = ["0:C6/4 4:A5/4 8:F5/4 12:A5/4",
       "0:G5/4 4:E5/4 8:C5/8",
       "0:D5/4 4:F5/4 8:A5/8",
       "0:Bb5/4 4:F5/4 8:D5/8",
       "0:C6/4 4:A5/4 8:F5/4 12:C6/4",
       "0:E6/4 4:C6/4 8:G5/8",
       "0:F5/4 4:D5/4 8:E5/4 12:G5/4",
       "0:F5/16"]
CH_C = ['F', 'C', 'Dm', 'Bb', 'F', 'C', ['Bb', 'C'], 'F']
# D — LA SUBIDA sobre la dominante: el motivo del Espejo (sierra), cada vez desde más arriba, y el La martilleado
T_D = ["0:A5/4* 4:E5/4* 8:C#5/4* 12:A4/4*", "0:C#6/4* 4:A5/4* 8:E5/4* 12:C#5/4*", "0:E6/4* 4:C#6/4* 8:A5/4* 12:E5/4*",
       "0:A5/2* 2:A5/2* 4:A5/2* 6:A5/2* " + ' '.join('%d:A5/1*' % s for s in range(8, 16))]
CH_D = ['A'] * 4
# M — EL TEMA DEL ESPEJO (mirror_boss.T_A en Re menor y 4/4; ver la cabecera)
T_M = ["0:D5/4 4:A4/3 7:D5/1 8:F5/4 12:E5/2 14:D5/2",
       "0:F5/4 4:D5/3 7:F5/1 8:Bb5/8",
       "0:G5/4 4:E5/3 7:G5/1 8:C6/4 12:Bb5/2 14:G5/2",
       "0:A5/4 4:E5/4 8:C#5/4 12:A4/4",                         # EL MOTIVO
       "0:D5/4 4:A4/3 7:D5/1 8:F5/4 12:G5/2 14:A5/2",
       "0:Bb5/4 4:G5/3 7:Bb5/1 8:D6/8",
       "0:Bb5/3 3:G5/3 6:Eb5/2 8:C#5/3 11:E5/3 14:A5/2",          # napolitana y dominante, en 3+3+2
       "0:D5/8 8:F5/4 12:A5/4"]
CH_M = ['Dm', 'Bb', 'C7', 'A', 'Dm', 'Gm', ['Eb', 'A'], 'Dm']
# M2: los compases 5-7 una octava arriba; el monstruo contesta con SU llamada (5-1-3-5 subiendo) donde el Espejo
# sostiene (compases 2, 6 y 8); el compás 8 baja y lleva por grado al La del clímax
def _up(bars, semis):
    out = []
    for txt in bars:
        toks = []
        for tok in txt.split():
            st, rest = tok.split(':'); nm, d = rest.split('/')
            toks.append('%s:%s/%s' % (st, nm_of(pm(nm) + semis), d))
        out.append(' '.join(toks))
    return out
def _call(root5_nm, at=8, mark='^'):
    """La llamada del monstruo (5-1-3-5 subiendo, en corcheas) desde la quinta `root5_nm` (acorde menor)"""
    f = pm(root5_nm)
    return ' '.join('%d:%s/2%s' % (at + 2 * i, nm_of(m), mark) for i, m in enumerate((f, f + 5, f + 8, f + 12)))
T_M2 = T_M[:1] + [T_M[1] + ' ' + "8:F4/2^ 10:Bb4/2^ 12:D5/2^ 14:F5/2^"] + T_M[2:4] + _up(T_M[4:5], 12) + \
    [_up(T_M[5:6], 12)[0] + ' ' + _call('D5')] + _up(T_M[6:7], 12) + ["0:D6/8 8:A5/4 12:F5/2 14:G5/2 " + _call('A4')]
CH_M2 = CH_M
# E — EL CLÍMAX de «El Monstruo» (la llamada martilleada) con el Espejo contestando en cada nota larga
T_E = ["0:A5/1 1:A5/1 2:A5/1 3:D6/1 4:D6/1 5:D6/1 6:F6/2 8:A6/8 " + _ans('D6'),
       "0:F6/2 2:F6/1 3:D6/2 5:D6/1 6:Bb5/2 8:D6/8 " + _ans('Bb5'),
       "0:G6/2 2:G6/1 3:E6/2 5:E6/1 6:C6/2 8:E6/8 " + _ans('C6'),
       "0:F6/3 3:D6/1 4:D6/1 5:D6/1 6:A5/2 8:D6/8 " + _ans('D6'),
       "0:A5/1 1:A5/1 2:A5/1 3:D6/1 4:D6/1 5:D6/1 6:F6/2 8:A6/8 " + _ans('D6'),
       "0:D6/2 2:D6/1 3:F6/2 5:F6/1 6:Bb6/2 8:F6/8 " + _ans('Bb5'),
       "0:E6/2 2:E6/1 3:G6/2 5:G6/1 6:C6/2 8:E6/8 " + _ans('C6'),
       "0:C#6/2 2:C#6/1 3:E6/2 5:E6/1 6:A5/2 8:C#6/4 12:E6/4 " + _ans('A5')]   # (y al final, el motivo de verdad)
CH_E = ['Dm', 'Bb', 'C', 'Dm', 'Dm', 'Bb', 'C', 'A']
# H — EL CIERRE de «El Monstruo» (Re-La-Fa-Re: el motivo del Espejo en notas largas), que baja a L
T_H = ["0:D6/8 8:A5/8", "0:F5/8 8:D5/8", "0:Bb5/8 8:G5/8"]
CH_H = ['Dm', 'Bb', 'Gm']

SECS = [('IN', T_IN, CH_IN), ('L', T_L, CH_L),
        ('A', T_A, CH_A), ('A2', T_A2, CH_A2), ('B', T_B, CH_B), ('C', T_C, CH_C), ('D', T_D, CH_D),
        ('A3', T_A2, CH_A2), ('M1', T_M, CH_M), ('M2', T_M2, CH_M2), ('E', T_E, CH_E), ('H', T_H, CH_H),
        ('L', T_L, CH_L)]
NAMES = {'IN': 'intro', 'L': 'L golpes', 'A': 'A tema', 'A2': "A' tema+", 'B': 'B duelo', 'C': 'C respiro',
         'D': 'D subida', 'A3': "A'' tema+llamada", 'M1': 'M1 tema del Espejo', 'M2': 'M2 tema del Espejo otra vez',
         'E': 'E clímax', 'H': 'H cierre'}
MIRROR_SECS = ('M1', 'M2')
HAMMER = ('M2',)                         # las notas largas, a golpes de galope (2+1+1)
LOUD = ('A', 'A2', 'B', 'A3', 'M1', 'M2', 'E', 'H')
HEAVY = ('A3', 'M1', 'M2', 'E')          # golpes en 3+3+2, caja fantasma, bajo al galope
DOUBLE = ('M1', 'M2', 'E')               # doble bombo al galope y timbal en cada compás


def song():
    """mel: (compás desde 0, semicorchea, nota, duración, sección, voz 'h' / 'm' (Espejo) / 'x' (monstruo));
    raw: las mismas SIN partir (para el coro); secs: (tipo, b0, b1)"""
    mel, raw, chords, secs = [], [], [], []
    for kind, bars, chs in SECS:
        b0 = len(chords)
        for i, txt in enumerate(bars):
            for tok in txt.split():
                st, rest = tok.split(':'); nm, d = rest.split('/')
                voice = 'm' if d.endswith('*') else ('x' if d.endswith('^') else 'h')
                st, n, d = int(st), pm(nm), int(d.rstrip('*^'))
                raw.append((b0 + i, st, n, d, kind, voice))
                if kind in HAMMER and voice == 'h' and d in (4, 8) and st % 4 == 0:
                    for u in range(0, d, 4):
                        for o, ln in ((0, 2), (2, 1), (3, 1)):
                            mel.append((b0 + i, st + u + o, n, ln, kind, voice))
                else:
                    mel.append((b0 + i, st, n, d, kind, voice))
        for c in chs:
            chords.append(tuple(c) if isinstance(c, list) else (c, c))
        secs.append((kind, b0, len(chords)))
    mel.sort(key=lambda e: (e[0], e[1], e[5]))
    return mel, raw, chords, secs


def tones(name):
    r, q = CH[name]
    return {(r + i) % 12 for i in q} | ({(r + SEV[name]) % 12} if name in SEV else set())


def chord_at(chords, b, st):
    return chords[b][0 if st < 8 else 1]


def check(mel, chords):
    """music-guide §4.2, por voz: una nota fuera del acorde dura menos de 3 semicorcheas y llega y sale por grado
    (o repitiéndose); la que acaba el compás y es del acorde siguiente es una ANTICIPACIÓN (vale)."""
    bad = []
    for v in ('h', 'm', 'x'):
        line = [e for e in mel if e[5] == v]
        for i, e in enumerate(line):
            b, st, n, d, kind, _ = e
            if n % 12 in tones(chord_at(chords, b, st)): continue
            if st + d == 16 and b + 1 < len(chords) and n % 12 in tones(chords[b + 1][0]): continue
            prev = line[i - 1][2] if i > 0 else n
            nxt = line[i + 1][2] if i + 1 < len(line) else n
            if d >= 3 or abs(n - prev) > 2 or abs(nxt - n) > 2: bad.append((kind, b, st, nm_of(n), d, v))
    return bad


def clashes(mel, chords):
    """m2 / M7 / tritón entre la melodía y una contestación que suenan a la vez una corchea o más"""
    out = []
    by_bar = {}
    for e in mel: by_bar.setdefault(e[0], []).append(e)
    for b, es in by_bar.items():
        for a in es:
            for c in es:
                if a[5] != 'h' or c[5] == 'h': continue
                ov = min(a[1] + a[3], c[1] + c[3]) - max(a[1], c[1])
                if ov >= 2 and abs(a[2] - c[2]) % 12 in (1, 6, 11):
                    out.append((a[4], b, a[1], nm_of(a[2]), nm_of(c[2])))
    return out


def stats(mel, chords, kinds=None):
    """Los números de music-guide §8 (notas del acorde, por grado, repetidas, largas) + fuera del tiempo fuerte"""
    line = [e for e in mel if e[5] == 'h' and e[4] not in ('IN', 'L') and (kinds is None or e[4] in kinds)]
    ct = sum(1 for b, st, n, d, k, v in line if n % 12 in tones(chord_at(chords, b, st))) / len(line)
    iv = [abs(line[i + 1][2] - line[i][2]) for i in range(len(line) - 1)]
    step = sum(1 for x in iv if 1 <= x <= 2) / len(iv)
    rep = sum(1 for x in iv if x == 0) / len(iv)
    long_ = sum(1 for e in line if e[3] >= 3) / len(line)
    off = sum(1 for e in line if e[1] % 4 != 0) / len(line)
    return ct, step, rep, long_, off


WAVES = MB.WAVES
I_LEAD = {'vol': [15, 14, 13, 12, 12, 11], 'sus': 11, 'vib': (14, 0.2, 6), 'duty': 0.25}   # la voz del monstruo
I_MANS = {'vol': [14, 13, 12, 11, 10, 10], 'sus': 10, 'duty': 0.25}                       # el monstruo contesta
I_SAW, I_PUL, I_CTR, I_SOFT, I_BELL, I_CHOIR = MB.I_SAW, MB.I_PUL, MB.I_CTR, MB.I_SOFT, MB.I_BELL, MB.I_CHOIR
I_STAB, I_ARP = MB.I_STAB, MB.I_ARP
I_SANS = {'vol': [13, 13, 12, 12, 11, 11], 'sus': 11}                                     # la sierra, contestando
I_OCT = {'vol': [9, 8, 7, 7, 6, 6], 'sus': 6, 'duty': 0.5}                                # la tercera octava
I_HCH = {'vol': [5, 7, 9, 10, 10, 10, 11], 'sus': 11, 'vib': (18, 0.14, 4.8), 'duty': 2.0}   # el coro que canta al Espejo
SNARE_N, CRASH = MB.SNARE_N, MB.CRASH
GONG = [15, 14, 14, 13, 13, 12, 12, 11, 11, 10, 10, 9, 9, 8, 8, 7, 7, 6, 6, 5, 5, 4, 4, 3, 3, 2, 2, 1, 1]


def smp(bars):
    return int(round(bars * BAR * SR))


def build():
    mel, raw, chords, secs = song()
    NB = len(chords)
    sec_of = []
    for kind, b0, b1 in secs: sec_of += [(kind, b0, b1)] * (b1 - b0)
    NF = F.frames_for(NB * BAR + 3)
    Cn = {k: Chan(NF) for k in ('lead', 'saw', 'dbl', 'oct', 'ctr', 'mans', 'soft', 'bell', 'bell2', 'hch',
                                'p1', 'p2', 'c1', 'c2', 'arp')}
    NZ = {k: Noise(NF) for k in ('hat', 'snare', 'crash', 'fx')}
    for z in NZ.values(): z.exact = True
    NS = int(NF * F.FRAME_S) + SR
    kick, sn, tom = np.zeros(NS), np.zeros(NS), np.zeros(NS)
    slap = SL.Rec()
    tv = lambda b, st: b * BAR + st * S16

    def hit(buf, smp_, t, g=1.0):
        i = int(round(t * SR)); m = max(0, min(len(smp_), NS - i))
        buf[i:i + m] += smp_[:m] * g

    def snare(t, g=1.0, vols=SNARE_N):
        NZ['snare'].hit(t, 4, vols); hit(sn, TN.SNARE_BODY, t, g)

    def riser(b, upto=16):
        n_ = int(upto * S16 * 60)
        for i_ in range(n_):
            x_ = i_ / (n_ - 1)
            NZ['fx'].hit(tv(b, 0) + i_ / 60.0, int(round(9 - 7 * x_)), [max(1, int(round(10 * x_ ** 1.5)))])

    def boom(t, crash=True):                                   # el golpe gordo: bombo profundo, timbal y platillo largo
        hit(kick, TN.KICK_DEEP, t, 1.0); hit(tom, W.TOMS[2], t, 1.0)
        if crash: NZ['crash'].hit(t, 3, GONG)

    # ── MELODÍA y sus capas ──
    for b, st, n, d, kind, voice in mel:
        k = b - sec_of[b][1]
        t0, t1 = tv(b, st), tv(b, st) + d * S16 * 0.93
        if kind == 'IN' and k < 2:                             # vuelve a salir: la llamada en campanas y coro
            play(Cn['bell'], t0, t0 + d * S16, n, I_BELL, q=q_n163, release=8)
            play(Cn['hch'], t0, t1, n - 12, I_CHOIR, q=q_n163, release=6)
        elif kind == 'IN' and k == 2:                          # la llamada martilleada: el pulso del monstruo, que crece
            t1 = t0 + S16 * 0.7
            play(Cn['lead'], t0, t1, n - 12, I_LEAD, vs=0.7 + 0.3 * st / 15, release=1)
            play(Cn['dbl'], t0, t1, n, I_PUL, vs=0.6 + 0.4 * st / 15, release=1)
        elif kind == 'IN':                                     # el Espejo contesta: su motivo martilleado en la sierra
            t1 = t0 + S16 * 0.7
            play(Cn['saw'], t0, t1, n, I_SANS, q=q_saw, vs=0.8 + 0.2 * st / 15, release=1)
            play(Cn['bell2'], t0, t0 + 2 * S16, n + 12, I_BELL, q=q_n163, vs=0.7, release=3)
        elif kind == 'C':                                      # el respiro: voz suave + caja de música arriba
            play(Cn['soft'], t0, t1, n, I_SOFT, q=q_n163, release=4)
            play(Cn['bell'], t0, t0 + max(d, 4) * S16, n + 12, I_BELL, q=q_n163, release=6)
        elif kind == 'D':                                      # la subida: la sierra y el cristal, cada vez más fuerte
            if d <= 2: t1 = t0 + d * S16 * 0.75
            play(Cn['saw'], t0, t1, n, I_SANS, q=q_saw, vs=0.75 + 0.08 * k, release=2)
            play(Cn['dbl'], t0, t1, n + 12, I_PUL, vs=0.5 + 0.15 * k, release=2)
            play(Cn['bell2'], t0, t0 + 2 * S16, n + 12, I_BELL, q=q_n163, vs=0.6 + 0.15 * k, release=3)
        elif voice == 'm':                                     # EL ESPEJO contesta: la sierra + campanas
            play(Cn['saw'], t0, t0 + d * S16 * 0.8, n, I_SANS, q=q_saw, release=2)
            play(Cn['bell2'], t0, t0 + max(d, 3) * S16, n + 12, I_BELL, q=q_n163, vs=0.6, release=5)
        elif voice == 'x':                                     # EL MONSTRUO contesta (M2): su pulso
            play(Cn['mans'], t0, t0 + d * S16 * 0.8, n, I_MANS, release=2)
        elif kind in MIRROR_SECS:                              # EL TEMA DEL ESPEJO: la sierra delante
            if d <= 2: t1 = t0 + d * S16 * 0.75                # picado
            high = n > 96                                      # (Re7: la sierra canta una octava abajo)
            play(Cn['saw'], t0, t1, n - 12 if high else n, I_SAW, q=q_saw, release=2 if d <= 2 else 3)
            play(Cn['lead'], t0, t1, n - 12 if not high else n - 24, I_LEAD, vs=0.7, release=2)
            up = 0 if n + 12 > 98 else 12
            if d >= 4 and kind not in HAMMER:                  # sobre las notas largas el pulso TREMOLA
                for i_ in range(0, d, 2):
                    play(Cn['dbl'], tv(b, st + i_), tv(b, st + i_ + 1.2), n + up, I_PUL, release=1)
            else:
                play(Cn['dbl'], t0, t1, n + up, I_PUL, release=2)
            if kind == 'M2':                                   # la tercera octava (debajo de la sierra)
                play(Cn['oct'], t0, t1, n - 12, I_OCT, release=2)
            play(Cn['bell'], t0, t0 + max(d, 4) * S16, n + (0 if n + 12 > 98 else 12), I_BELL, q=q_n163, release=6)
        else:
            if d <= 2: t1 = t0 + d * S16 * 0.75                # picado
            play(Cn['lead'], t0, t1, n - 12, I_LEAD, release=2 if d <= 2 else 3)
            up = n + (12 if kind in HEAVY or kind == 'L' else 0)
            if d >= 6:                                         # el doble TREMOLA en corcheas sobre las notas largas
                for i_ in range(0, d, 2):
                    play(Cn['dbl'], tv(b, st + i_), tv(b, st + i_ + 1.2), up, I_PUL, release=1)
            else:
                play(Cn['dbl'], t0, t1, up, I_PUL, release=2)
            if kind in ('A3', 'L'):                            # el Espejo dobla el tema (y los golpes)
                play(Cn['saw'], t0, t1, n, I_SAW, q=q_saw, vs=0.8, release=2)
            if kind == 'E':                                    # la tercera octava
                play(Cn['oct'], t0, t1, n, I_OCT, release=2)
            if kind in ('A2', 'A3', 'E', 'H'):
                play(Cn['bell'], t0, t0 + max(d, 4) * S16, n + 12, I_BELL, q=q_n163, release=6)
    # EL CORO CANTA EL TEMA DEL ESPEJO (sus notas largas, sin partir)
    for b, st, n, d, kind, voice in raw:
        if kind in MIRROR_SECS and voice == 'h' and d >= 3:
            m = n - 12 if n > 96 else n
            play(Cn['hch'], tv(b, st), tv(b, st) + d * S16 * 0.95, m, I_HCH, q=q_n163,
                 vs=1.0 if kind == 'M1' else 1.25, release=5)

    # ── ACOMPAÑAMIENTO y BATERÍA, compás a compás ──
    lo = lambda r: 28 + (r - 28) % 12                          # (el bajo, de Mi1 hacia arriba)
    for b in range(NB):
        kind, b0, b1 = sec_of[b]
        k = b - b0
        last = b + 1 == b1
        nxt = sec_of[b1][0] if b1 < NB else 'A'
        heavy = kind in HEAVY
        for half, name in enumerate(chords[b]):
            r, q = CH[name]
            s0 = half * 8
            notes = [62 + (r - 62) % 12 + iv for iv in q[:3]]   # (el acorde en Re4-Do#5…)
            # ── BAJO (slap) ──
            if kind == 'IN':
                if k < 2:
                    if half == 0: slap.add(tv(b, 0), tv(b, 15.6), lo(r))           # pedal
                elif k == 2:
                    for e in range(0, 8, 2): slap.add(tv(b, s0 + e), tv(b, s0 + e + 1.8), lo(r))
                else:
                    for e in range(8): slap.add(tv(b, s0 + e), tv(b, s0 + e + 0.9), lo(r) + (12 if e % 4 == 3 else 0))
            elif kind == 'L':
                if half == 0:                                                      # 3+3+2, con todos
                    for st_, ln in ((0, 2.6), (3, 2.6), (6, 1.8)): slap.add(tv(b, st_), tv(b, st_ + ln), lo(r))
                else:
                    for e in (0, 2, 4): slap.add(tv(b, 8 + e), tv(b, 8 + e + 1.8), lo(r) + (12 if e == 2 else 0))
            elif kind == 'C':
                slap.add(tv(b, s0), tv(b, s0 + 7.6), lo(r) + 12)                   # notas largas, una octava arriba
            elif kind == 'D':
                for e in range(0, 8, 2) if k < 2 else range(8):                    # corcheas → semicorcheas
                    slap.add(tv(b, s0 + e), tv(b, s0 + e + (1.8 if k < 2 else 0.9)), lo(r))
            elif heavy:                                                            # GALOPE: 2+1+1, la última en la octava
                for bt in (0, 4):
                    slap.add(tv(b, s0 + bt), tv(b, s0 + bt + 1.8), lo(r))
                    slap.add(tv(b, s0 + bt + 2), tv(b, s0 + bt + 2.9), lo(r))
                    slap.add(tv(b, s0 + bt + 3), tv(b, s0 + bt + 3.9), lo(r) + 12)
            else:                                                                  # corcheas en octavas (la de «El Monstruo»)
                for e in range(0, 8, 2):
                    slap.add(tv(b, s0 + e), tv(b, s0 + e + 1.8), lo(r) + (12 if (e // 2) % 2 == 1 else 0))
            # ── CORO (colchón): tercera y quinta; en el clímax y en la 2ª pasada del Espejo, octava y quinta ──
            vs = {'A': 0.8, 'A2': 0.9, 'B': 0.95, 'C': 0.9, 'D': 0.6 + 0.2 * k, 'A3': 1.1, 'M1': 1.25, 'M2': 1.6,
                  'E': 1.5, 'H': 1.0, 'L': 1.1}.get(kind)
            if kind == 'IN' and k >= 2: vs = 0.6 + 0.3 * (k - 2)
            if vs:
                pair = [notes[0] + 12, notes[2]] if kind in ('E', 'M2') else notes[1:3]
                ln = 6.6 if kind == 'L' and half == 1 else 7.6
                for ch_, m in zip(('p1', 'p2'), pair):
                    play(Cn[ch_], tv(b, s0), tv(b, s0) + ln * S16, m + 12, I_CHOIR, q=q_n163, vs=vs, release=5)
            # ── GOLPES de quinta: en cada tiempo en lo fuerte; en 3+3+2 en lo más fuerte ──
            root = 50 + (r - 50) % 12
            if kind == 'L':
                bts = (0, 3, 6) if half == 0 else (0, 2, 4)
            elif kind == 'IN':
                bts = (0, 4) if k == 3 else ()
            elif kind in LOUD:
                bts = (0, 3, 6) if heavy else (0, 4)
            else:
                bts = ()
            for bt in bts:
                ln = 1.5 if bt in (6,) or kind == 'L' else 2.4
                play(Cn['c1'], tv(b, s0 + bt), tv(b, s0 + bt) + ln * S16, root, I_STAB, release=2)
                play(Cn['c2'], tv(b, s0 + bt), tv(b, s0 + bt) + ln * S16, root + 7, I_STAB, release=2)
            # ── ARPEGIO en semicorcheas (en el respiro, en corcheas tranquilas) ──
            if kind == 'C' or kind in LOUD:
                step = 2 if kind == 'C' else 1
                for s_ in range(0, 8, step):
                    nn = notes[(s_ // step) % 3] + 12 + (12 if (s_ >= 4 and kind != 'C') else 0)
                    play(Cn['arp'], tv(b, s0 + s_), tv(b, s0 + s_) + S16 * (2.6 if kind == 'C' else 0.7), nn, I_ARP,
                         vs=1.4 if kind == 'C' else (1.15 if heavy else 1.0), release=2 if kind == 'C' else 0)
            # ── LA LLAMADA DEL MONSTRUO debajo del tema (A''): 5-1-3-5 subiendo, con los tonos del acorde ──
            if kind == 'A3':
                call = [notes[2] - 12, notes[0], notes[1], notes[2]]
                for i_, m in enumerate(call):
                    play(Cn['ctr'], tv(b, s0 + 2 * i_), tv(b, s0 + 2 * i_ + 1.7), m - 12, I_CTR, release=2)
        # ── BATERÍA (4/4: tiempos en las semicorcheas 0, 4, 8, 12) ──
        for st in range(16):
            t = tv(b, st)
            if kind == 'IN':
                if k == 0:                                     # VUELVE A SALIR: el golpe, y timbal en el 3
                    if st == 0: boom(t)
                    if st == 8: hit(tom, W.TOMS[2], t, 0.9); hit(kick, TN.KICK_DEEP, t, 0.8)
                elif k == 1:                                   # timbales en cada tiempo
                    if st % 4 == 0:
                        hit(tom, W.TOMS[2 if st in (0, 8) else 1], t, 0.75 + 0.05 * st / 4)
                        hit(kick, TN.KICK_DEEP, t, 0.6 if st in (0, 8) else 0.4)
                elif k == 2:                                   # la llamada martilleada: bombo en los tiempos, caja que crece
                    if st % 4 == 0: hit(kick, TN.KICK, t, 0.8); hit(tom, W.TOMS[1], t, 0.6)
                    if st % 2 == 0: snare(t, 0.25 + st * 0.02, [4 + st // 4, 2, 1])
                    NZ['hat'].hit(t, 1, [3, 1])
                else:                                          # el Espejo contesta: redoble en semicorcheas que crece
                    if st % 4 == 0: hit(kick, TN.KICK, t, 0.9)
                    snare(t, 0.3 + st * 0.03, [4 + st // 3, 3, 1])
                    if st >= 12: hit(tom, W.TOMS[st - 12 if st < 15 else 2], t, 1.0)
            elif kind == 'L':                                  # golpes en 3+3+2 · redoble con timbales · la última, nada
                if st in (0, 3, 6): hit(kick, TN.KICK, t, 1.0); hit(tom, W.TOMS[2], t, 0.8)
                if st == 6: snare(t, 1.0)
                if st == 0: NZ['crash'].hit(t, 3, CRASH)
                if 8 <= st <= 14:
                    for h_ in range(2):
                        snare(t + h_ * S16 / 2, 0.4 + (st - 8) * 0.07 + h_ * 0.03, [6 + (st - 8) + h_, 4, 2])
                    if st % 2 == 0:
                        hit(tom, W.TOMS[min(2, (st - 8) // 2)], t, 0.8); hit(kick, TN.KICK, t, 0.7)
            elif kind == 'C':                                  # casi nada: bombo en el 1 y el 3, charles en negras
                if st in (0, 8): hit(kick, TN.KICK, t, 0.6)
                if st % 4 == 0: NZ['hat'].hit(t, 0, [4, 2, 1])
                elif st % 4 == 2: NZ['hat'].hit(t, 0, [2, 1])
            elif kind == 'D':                                  # redoble que crece: corcheas → semicorcheas, timbales al final
                if st % 2 == 0 or k >= 2: snare(t, 0.3 + 0.15 * (k + 1) + st * 0.015, [5 + 2 * k, 4, 2])
                if st % 4 == 0: hit(kick, TN.KICK, t, 0.8)
                if k == 3 and st >= 8: hit(tom, W.TOMS[min(2, (st - 8) // 3)], t, 1.0)
            else:
                # bombo: el 3+3+2 de «El Monstruo» (0·6·8, y 11·14 en lo fuerte); doble bombo AL GALOPE (2+1+1)
                if kind in DOUBLE:
                    if st % 4 in (0, 2, 3): hit(kick, TN.KICK, t, 1.0 if st in (0, 8) else (0.85 if st % 4 == 0 else 0.7))
                elif st in (0, 6, 8) or (heavy and st in (11, 14)):
                    hit(kick, TN.KICK, t, 1.0 if st in (0, 8) else 0.8)
                if st in (4, 12): snare(t, 1.0)
                elif heavy and st in (7, 15): snare(t, 0.35, [6, 3, 1])
                if st not in (4, 12) and (heavy or st % 2 == 0):
                    NZ['hat'].hit(t, 1, [5, 2, 1] if st % 4 == 0 else [3, 1])
                if kind in DOUBLE and st == 0: hit(tom, W.TOMS[2], t, 0.9)          # timbal en cada compás
                if kind == 'B' and k % 2 == 1 and st >= 13: hit(tom, W.TOMS[st - 13], t, 0.8)
                if last and nxt != 'L' and st >= 8:                                 # redoble y timbales al cerrar la sección
                    snare(t, 0.5 + (st - 8) * 0.06, [8 + (st - 8) // 2, 5, 2]); hit(tom, W.TOMS[min(2, (st - 8) // 3)], t, 0.7)
                    if kind in DOUBLE: snare(t + S16 / 2, 0.4 + (st - 8) * 0.06, [7 + (st - 8) // 2, 4, 1])
                if st == 0 and k == 0 and kind in ('A', 'M1', 'M2', 'E'): boom(t, crash=False)   # el golpe gordo
            # platillos: al entrar cada sección fuerte; cada 2 compases en las fuertes; cada compás en las más fuertes
            if st == 0 and kind in LOUD and (k % 2 == 0 or kind in ('M2', 'E')):
                NZ['crash'].hit(t, 3, GONG if k == 0 and kind in ('A', 'M1', 'M2', 'E') else CRASH)
        if (kind == 'IN' and k == 3) or (kind == 'D' and k == 3) or (kind == 'M2' and last):
            riser(b)
        if kind == 'L':
            riser(b, 15)                                       # (se corta en seco: la última semicorchea, vacía)

    n = smp(NB)
    n_i = smp(INTRO)
    tail = 3 * SR
    cut = lambda x: np.pad(x, (0, max(0, n + tail - len(x))))[:n + tail] - np.mean(x[:n])
    pulse = lambda k_: cut(F.pulse_dac(F.render_pulse(Cn[k_])))
    wave = lambda k_: cut(F.render_wave(Cn[k_], WAVES) * 0.0075)
    base = F.tnd_dac(np.full(NS, 64 / 22638.0))
    S = {
        'lead': pulse('lead'), 'saw': cut(F.pulse_dac(F.render_saw(Cn['saw']))), 'dbl': pulse('dbl'),
        'oct': pulse('oct'), 'call': pulse('ctr'), 'monster': pulse('mans'), 'soft': wave('soft'),
        'bell': wave('bell') + wave('bell2'), 'mirrorchoir': wave('hch'), 'choir': wave('p1') + wave('p2'),
        'stabs': pulse('c1') + pulse('c2'), 'arp': pulse('arp'), 'bass': slap.render(n + tail),
        'kick': cut(F.tnd_dac((kick + 64) / 22638.0) - base), 'toms': cut(F.tnd_dac((tom + 64) / 22638.0) - base),
        'snare': cut(F.tnd_dac((sn + 64) / 22638.0) - base) + cut(F.tnd_dac(NZ['snare'].render() / 22638.0 * 12)),
        'hat': cut(F.tnd_dac(NZ['hat'].render() / 22638.0 * 12)),
        'crash': cut(F.tnd_dac(NZ['crash'].render() / 22638.0 * 12)) + cut(F.tnd_dac(NZ['fx'].render() / 22638.0 * 12)),
    }
    S['bell'] = GN.delay(S['bell'], 3 * S16, 0.3, 2, 3000)[:len(S['bell'])]
    LV = {'lead': 0, 'saw': -1, 'dbl': -7, 'oct': -11, 'call': -6, 'monster': -3, 'soft': -3, 'bell': -5,
          'mirrorchoir': -6, 'choir': -6, 'stabs': -9, 'arp': -12, 'bass': 0, 'kick': 0, 'toms': -2, 'snare': -2,
          'hat': -12, 'crash': -9}
    # (el acompañamiento, +3 dB respecto a la melodía, como en «El Monstruo» y «Añicos»)
    for k_ in ('choir', 'stabs', 'arp', 'bass', 'kick', 'toms', 'snare', 'hat', 'crash'): LV[k_] += 3.0
    g = GN.level(S, LV, 'lead')
    from scipy.signal import butter, sosfilt
    x = sum(S[k_] * g[k_] for k_ in S)
    x = sosfilt(butter(1, 30, btype='high', fs=SR, output='sos'), x)
    side = S['arp'] * g['arp'] * 0.6 + S['choir'] * g['choir'] * 0.4 - S['call'] * g['call'] * 0.5 + \
        S['bell'] * g['bell'] * 0.3 + S['hat'] * g['hat'] * 0.3 - S['monster'] * g['monster'] * 0.3
    # DINÁMICA por secciones (dB): la escalada de «El Monstruo», un escalón más arriba en el tema del Espejo (M2 y el
    # clímax son el techo); los dos compases L (fin de la intro y fin del bucle) al mismo nivel
    DYN = {'IN': (-6.0, -3.0), 'L': (-1.0, -0.5), 'A': (0.0, 0.3), 'A2': (0.5, 1.0), 'B': (0.8, 1.5),
           'C': (-6.0, -5.0), 'D': (-6.0, -0.5), 'A3': (1.5, 2.0), 'M1': (2.2, 2.8), 'M2': (3.2, 3.8),
           'E': (3.6, 4.0), 'H': (2.5, 1.2)}
    env = np.ones(len(x))
    for kind, b0, b1 in secs:
        a_, e_ = DYN[kind]
        i0, i1 = smp(b0), min(len(x), smp(b1))
        env[i0:i1] = 10 ** ((a_ + (e_ - a_) * np.arange(i1 - i0) / max(1, i1 - i0)) / 20)
    env[n:] = env[n - 1]
    # ACENTOS: el golpe con que vuelve a salir (1er tiempo de la intro) y el "¡JEFE!" (1er compás del bucle)
    for b_, db_, ln_ in ((0, 6.0, 6 * S16), (INTRO, 3.0, BAR)):
        i0 = smp(b_); m_ = int(ln_ * SR)
        env[i0:i0 + m_] *= 10 ** (db_ * (1 - np.arange(m_) / m_) / 20)
    k_ = int(0.03 * SR); env = np.convolve(np.pad(env, k_, mode='edge'), np.ones(2 * k_ + 1) / (2 * k_ + 1), mode='valid')[:len(x)]
    x, side = x * env, side * env
    # (techo 0.74 en vez de 0.8: con 0.8 el OGG subía tres muestras del bucle por encima de 1.0 — pico 1.047 —; con 0.76, 0.999)
    y = F.master(np.stack([x + side, x - side], 1), lufs=LUFS, ceiling=CEIL)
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
    rms = lambda a, e: 20 * np.log10(np.sqrt(np.mean(mono[smp(a):smp(e)] ** 2)) + 1e-9)
    ref = rms(secs[2][1], secs[2][2])
    print('  secciones (dB respecto a A): ' + ' · '.join('%s %+.1f' % (NAMES[kd], rms(b0, b1) - ref) for kd, b0, b1 in secs))
    print(f'  {BPM} BPM, 4/4, Re menor; compás {BAR:.6f} s = {BAR * SR:.3f} muestras')
    print(f'  INTRO {INTRO} compases = {INTRO * BAR:.6f} s = {n_i} muestras ({n_i / SR:.6f} s)')
    print(f'  bucle {NB - INTRO} compases = {(NB - INTRO) * BAR:.3f} s ({n - n_i} muestras); melodía {len(mel)} notas')
    print(f'  notas fuera del acorde largas o con salto: {check(mel, chords) or "ninguna"}')
    print(f'  choques melodía/contestación (m2, M7, tritón ≥ corchea): {clashes(mel, chords) or "ninguno"}')
    for lbl, ks in (('todo', None), ('A', ('A', 'A2', 'A3')), ('el tema del Espejo M1+M2', MIRROR_SECS)):
        ct, st, rp, lg, off = stats(mel, chords, ks)
        print(f'  melodía ({lbl}): del acorde {100 * ct:.0f} % · por grado {100 * st:.0f} % · repetidas {100 * rp:.0f} % · '
              f'largas {100 * lg:.0f} % · fuera del tiempo {100 * off:.0f} %')
    print(f'  costura: compás L de la intro {rms(INTRO - 1, INTRO):.1f} dB · compás L del bucle {rms(NB - 1, NB):.1f} dB · '
          f'última semicorchea (respiro) {rms(INTRO - 1 / 16, INTRO):.1f} / {rms(NB - 1 / 16, NB):.1f} dB · '
          f'primer compás del bucle {rms(INTRO, INTRO + 1):.1f} dB · cola descartada tras el bucle {tail_db:.1f} dB')
    mx = np.abs(y).max()
    print(f'  pico {mx:.3f} (techo {CEIL}); muestras no finitas: {int((~np.isfinite(y)).sum())}')


def write_mid(path, mel):
    import mido
    mid = mido.MidiFile(ticks_per_beat=480)
    tr = mido.MidiTrack(); mid.tracks.append(tr)
    tr.append(mido.MetaMessage('time_signature', numerator=4, denominator=4, time=0))
    tr.append(mido.MetaMessage('key_signature', key='Dm', time=0))
    tr.append(mido.MetaMessage('set_tempo', tempo=mido.bpm2tempo(BPM), time=0))
    ev = []
    for b, st, n, d, kind, v in mel:
        if v != 'h': continue
        t0 = (b * 16 + st) * 120
        ev += [(t0, 'note_on', n), (t0 + d * 120 - 10, 'note_off', n)]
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
    """La entrada del catálogo (una línea, tras la de mente_espejo_jefe; si ya hay una, se sustituye). levels.py
    pone luego el volumen."""
    p = os.path.join(F.MUSIC_DIR, 'index.json')
    raw = open(p, encoding='utf-8').read()
    lines = raw.split('\n')
    mine = [i for i, l in enumerate(lines) if re.search(r'"id": "%s"' % NAME, l)]
    vol = re.search(r'"volume": ([0-9.]+)', lines[mine[0]]).group(1) if mine else '0.59'
    line = ('    { "id": "%s", "name": "%s", "intro": "%s_intro.ogg", "loop": "%s_loop.ogg", '
            '"level": false, "boss": true, "volume": %s },') % (NAME, TITLE, REL, REL, vol)
    if mine:
        old = lines[mine[0]]
        lines[mine[0]] = line if old.rstrip().endswith(',') else line.rstrip(',')
    else:
        at = next(i for i, l in enumerate(lines) if re.search(r'"id": "mente_espejo_jefe"', l))
        lines.insert(at + 1, line)
    s = '\n'.join(lines)
    json.loads(s)
    if s != raw:
        open(p, 'w', encoding='utf-8').write(s)
    print('  ' + p + ' (entrada %s)' % NAME)


LEEME = """ESQUIRLAS — la música de la FASE 2 de El Monstruo (id mente_espejo_jefe_2). NO SE HA ESCUCHADO: comprobada
solo con números.

Generador: tools/music/monstruo_boss_2.py. Es «El Monstruo» (monstruo_boss) más épico — 4/4 a 168 (iba a 156), Re
menor, pulso del monstruo, bajo slap, el 3+3+2 — con el MOTIVO DEL ESPEJO delante: las cabezas del tema bajan con el
motivo (1-5-3-1) donde «El Monstruo» subía con la llamada; la SIERRA (la voz del Espejo) contesta al monstruo en el
desarrollo y el clímax; y la sección M es EL TEMA DEL ESPEJO (el de la fase 1 del Espejo, en Re menor y 4/4) cantado
por la sierra, DOS VECES seguidas (la segunda, más: martilleada, el monstruo contestando, una octava arriba).

La INTRO dura exactamente {intro:.6f} s ({n_i} muestras, 5 compases): empieza cuando el monstruo vuelve a salir; el
bucle empieza con un golpe = el aviso "¡JEFE!".

Archivos:
  monstruo_fase2_intro.ogg     la intro (suena una vez): {intro:.3f} s
  monstruo_fase2_loop.ogg      el bucle (se repite sin volver a la intro): {loop:.2f} s
  monstruo_fase2_previa.ogg    intro + bucle + los primeros 30 s del bucle otra vez (para oír la costura)
  monstruo_fase2_costura.ogg   los últimos 12 s del bucle seguidos de sus primeros 12 s
  monstruo_fase2.mid           la melodía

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
    base = os.path.join(PRUEBAS, 'monstruo_fase2')
    enc(a, base + '_intro.ogg'); enc(loop, base + '_loop.ogg')
    enc(np.concatenate([y[:n_i], loop, loop[:int(30 * SR)]]), base + '_previa.ogg')
    enc(np.concatenate([loop[-int(12 * SR):], loop[:int(12 * SR)]]), base + '_costura.ogg')
    write_mid(base + '.mid', mel)
    marks = '\n'.join('  %d:%04.1f  %s' % (int(b0 * BAR) // 60, b0 * BAR % 60, NAMES[kd]) for kd, b0, b1 in secs)
    open(os.path.join(PRUEBAS, 'LEEME.txt'), 'w', encoding='utf-8').write(
        LEEME.format(intro=n_i / SR, n_i=n_i, loop=len(loop) / SR, marks=marks))
    print('  ' + os.path.join(PRUEBAS, 'LEEME.txt'))
    if os.environ.get('INSTALL'):
        dst = F.out(REL, 'ogg')[:-4]
        enc(a, dst + '_intro.ogg'); enc(loop, dst + '_loop.ogg')
        write_mid(F.out(REL, 'mid'), mel)
        install_index()
