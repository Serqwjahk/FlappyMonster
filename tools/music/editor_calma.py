#!/usr/bin/env python3
# tools/music/editor_calma.py
# La música del EDITOR de niveles (id `editor`, "Mesa de Trabajo"): tranquila, simple y de acompañamiento. El autor pasa
# horas con ella puesta mientras coloca bloques: nunca pide atención.
# Si bemol mayor, 75 BPM (1 semicorchea = 8820 muestras = 12 frames exactos). Un solo archivo de 56 compases (2:59,2) que
# se repite sin intro: empieza ya en su textura más ligera, así que no hay nada que presentar.
# La idea: una frase corta y un compás de aire. Cuatro voces como mucho (melodía, punteo, colchón, bajo), SIN batería.
# Forma, 7 frases de 8 compases; cada una cambia quién canta o qué falta, nunca es la anterior «con más cosas»:
#   A    0:00  flauta del N163, punteo y bajo
#   A'   0:26  la misma cabeza con otro camino (Re menor) y cierre en casa; entra el colchón
#   B    0:51  tema propio sobre el IV, en la cajita de música (en registro medio, más kalimba que campana)
#   S    1:17  «pensar»: sin melodía; ondas del punteo cada dos compases y LA LLAMADA (Fa-Si♭-Re-Fa) en blancas, casi oculta
#   C    1:42  la flauta en Sol menor, la línea más larga; el bajo pasa a blancas
#   A''  2:08  vuelve la cabeza, sobre otros acordes y bajando al final; sin colchón
#   Z    2:34  notas sueltas de la cajita; termina en Fa, que cae en el Si♭ del principio
# LO QUE NO SIGUE DE LA GUÍA, a propósito (es para tener de fondo, no para jugar): nada de semicorcheas ni batería; la
# melodía cae casi siempre en el pulso (el 3+3+2 está en el punteo, en corcheas); no crece por capas; no hay giro oscuro.
# NO se ha escuchado: solo números.
#   REPORT=1 python3 tools/music/editor_calma.py    solo números
#   INSTALL=1 python3 tools/music/editor_calma.py   escribe menus/editor.ogg y mid/editor.mid
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import famicom as F
from famicom import SR, Chan, play, q_n163
import gloomy_nes as GN

BPM = 75
S16 = 60.0 / BPM / 4
BAR = 16 * S16
F.FRAME_S = 735.0                          # (el driver a 60 Hz justos: toda nota empieza en su muestra)
F.FPS = SR / F.FRAME_S
PC = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}
# acorde → (raíz, notas que valen, las 3 del colchón). Ninguno lleva séptima mayor: nada de semitonos sostenidos.
ACORDES = {
    'Bb6': ('Bb', 'Bb D F G', 'Bb D F'), 'Bb': ('Bb', 'Bb D F', 'Bb D F'), 'Gm7': ('G', 'G Bb D F', 'Bb D F'),
    'Gm': ('G', 'G Bb D', 'G Bb D'), 'Eb': ('Eb', 'Eb G Bb', 'Eb G Bb'), 'Eb6': ('Eb', 'Eb G Bb C', 'G Bb C'),
    'F': ('F', 'F A C', 'F A C'), 'Dm': ('D', 'D F A', 'D F A'), 'Cm7': ('C', 'C Eb G Bb', 'Eb G Bb'),
}


def pc(s): return (PC[s[0]] + (-1 if s[1:] == 'b' else 0)) % 12


def N(s): return 12 * (int(s[-1]) + 1) + PC[s[0]] - (1 if 'b' in s else 0)


# ── Frases: acordes por compás y melodía ("semicorchea:nota:duración") ───────────────────────────────────────────
FRASES = {
    'A': ('Bb6 Gm7 Eb F Bb6 Gm7 Cm7|F Bb',
          ['4:D4:4 8:F4:6 14:G4:2', '0:Bb4:8', '4:Bb4:4 8:G4:8', '4:A4:2 6:G4:2 8:F4:8',
           '4:D4:4 8:F4:6 14:G4:2', '0:Bb4:4 4:D5:8', '0:C5:4 4:Bb4:4 8:A4:8', '0:F4:10']),
    'A1': ('Bb6 Gm7 Eb6 F Dm Gm7 Cm7|F Bb',
           ['4:D4:4 8:F4:6 14:G4:2', '0:Bb4:8', '4:G4:4 8:C5:6 14:Bb4:2', '0:A4:4 4:F4:8',
            '4:F4:4 8:A4:8', '4:Bb4:4 8:G4:8', '4:Eb4:4 8:F4:4 12:A4:4', '0:Bb4:12']),
    'B': ('Eb Bb Cm7 Gm Eb Dm Cm7 F',
          ['0:G4:6 6:F4:2 8:G4:8', '4:F4:4 8:D4:8', '0:Eb4:6 6:F4:2 8:G4:8', '4:Bb4:4 8:G4:8',
           '0:Bb4:6 6:C5:2 8:Bb4:8', '4:A4:4 8:F4:8', '0:G4:4 4:Eb4:4 8:C4:8', '']),
    'S': ('Eb Eb Bb Bb Cm7 Cm7 F F',
          ['', '8:Bb4:8', '0:F4:8 8:Bb4:8', '0:D5:8 8:F5:8', '', '8:Eb5:8', '0:C5:12', '']),
    'C': ('Gm Dm Eb6 Bb Cm7 Gm Eb F',
          ['0:D5:6 6:C5:2 8:Bb4:8', '4:A4:4 8:F4:8', '0:G4:4 4:Bb4:4 8:C5:8', '4:Bb4:2 6:C5:2 8:D5:8',
           '4:C5:4 8:G4:8', '4:Bb4:4 8:G4:8', '0:G4:4 4:Eb4:4 8:G4:8', '0:F4:12']),
    'A2': ('Bb6 Gm7 Cm7 F Eb6 Dm Cm7|F Bb',
           ['4:D4:4 8:F4:6 14:G4:2', '0:Bb4:8', '4:G4:4 8:Bb4:6 14:C5:2', '0:A4:12',
            '4:G4:4 8:C5:4 12:Bb4:4', '0:A4:4 4:F4:8', '0:G4:4 4:Eb4:4 8:F4:8', '0:D4:12']),
    'Z': ('Gm7 Eb Bb F Gm7 Eb Cm7 F',
          ['8:D5:8', '0:Bb4:12', '', '8:C5:4 12:A4:4', '4:Bb4:4 8:D5:8', '8:G4:8', '0:Eb4:12', '']),
}
ORDEN = ['A', 'A1', 'B', 'S', 'C', 'A2', 'Z']
NB = 8 * len(ORDEN)
CANTA = {'B': 'caja', 'S': 'caja', 'Z': 'caja'}           # (las demás, la flauta)
# Punteo de cada frase: (compases impares, compases pares) = (semicorchea, nº de nota del acorde de abajo arriba)
T332 = ((0, 0), (6, 1), (12, 2))
PUNTEO = {
    'A':  (T332, ((0, 0), (8, 2))),
    'A1': (T332, ((0, 0), (6, 2), (12, 1))),
    'B':  (((4, 1), (12, 2)), ((0, 0), (8, 1))),
    'S':  (((0, 0), (2, 1), (4, 2), (6, 3)), ()),
    'C':  (((0, 0), (4, 1), (8, 2), (12, 1)), ((0, 0), (8, 2))),
    'A2': (T332, ((0, 0), (8, 2))),
    'Z':  (T332, ((0, 0), (8, 1))),
}
COLCHON = {'A1', 'B', 'S', 'C'}


def compas(b):
    """Compás 0..NB-1 → (frase, nº dentro de la frase 0..7)"""
    return ORDEN[b // 8], b % 8


def acordes(b):
    """[(semicorchea inicial, final, acorde)] del compás b"""
    s, m = compas(b)
    c = FRASES[s][0].split()[m].split('|')
    return [(0, 16, c[0])] if len(c) == 1 else [(0, 8, c[0]), (8, 16, c[1])]


def en(b, st): return next(c for a, z, c in acordes(b) if a <= st < z)


def notas(c, k=1): return [pc(x) for x in ACORDES[c][k].split()]


def tocadas():
    """TODO lo que suena: {voz: [(semicorchea desde el principio, nota, duración, fuerza)]}"""
    V = {k: [] for k in ('flauta', 'caja', 'punteo', 'bajo', 'p1', 'p2', 'p3')}
    ant = [53, 58, 62]
    for b in range(NB):
        s, m = compas(b)
        for x in FRASES[s][1][m].split():
            a, n, d = x.split(':')
            V[CANTA.get(s, 'flauta')].append((16 * b + int(a), N(n), int(d), 1.07 if s in 'SZ' else 0.88 if s == 'C' else 1.0))
        for st, i in PUNTEO[s][m % 2]:
            c = notas(en(b, st), 2)
            esc = sorted(n for n in range(53, 80) if n % 12 in c)          # (del Fa3 hacia arriba)
            fin = next(z for a, z, _ in acordes(b) if a <= st < z)         # (se apaga con su acorde: no pisa el siguiente)
            V['punteo'].append((16 * b + st, esc[i], min(6, fin - st), 1.0 if st == 0 else 0.85))
        for a, z, c in acordes(b):
            r = 39 + (pc(ACORDES[c][0]) - 39) % 12                         # (Mi♭2 .. Re3)
            if s == 'C' and z - a == 16:
                q = r + 7 if r + 7 <= 53 else r - 5
                V['bajo'] += [(16 * b, r, 8, 1.0), (16 * b + 8, q, 8, 0.85)]
            elif s == 'S' and m % 2 == 1: pass                             # (la nota de antes llega hasta aquí)
            else: V['bajo'].append((16 * b + a, r, 28 if s == 'S' else z - a, 1.0))
            if s in COLCHON:
                op = [sorted((x, y, w)) for x in range(53, 66) for y in range(53, 66) for w in range(53, 66)
                      if [x % 12, y % 12, w % 12] == notas(c, 2)]
                ant = min(op, key=lambda o: (sum(abs(p - q) for p, q in zip(o, ant)), o))
                for k, n in zip(('p1', 'p2', 'p3'), ant): V[k].append((16 * b + a, n, z - a, 1.6 if s == 'S' else 1.0))
    return V


# ── Instrumentos: ataques blandos, caídas largas, vibrato casi nada ──────────────────────────────────────────────
I_FLAUTA = {'vol': [3, 5, 7, 9, 11, 12, 13, 13, 13, 12], 'sus': 11, 'vib': (30, 0.10, 4.6), 'duty': 0}
CAE = lambda v, seg: [int(round(1 + (v - 1) * np.exp(-i / (seg * 60)))) for i in range(int(seg * 60 * 4))]
I_CAJA = {'vol': [8, 13] + CAE(14, 0.55), 'sus': 1, 'duty': 1}
I_PUNTEO = {'vol': [6, 11] + CAE(12, 0.32), 'sus': 1, 'duty': 2}
I_BAJO = {'vol': [4, 8, 11, 13, 14] + CAE(14, 2.4), 'sus': 4, 'duty': 3}
I_COLCHON = {'vol': [1 + i // 7 for i in range(56)], 'sus': 8, 'vib': (50, 0.05, 3.8), 'duty': 0}
WAVES = [F.wavetable([1.0, 0.5, 0.3, 0.16, 0.08]),        # flauta y colchón: suave, con algo de cuerpo
         F.wavetable([1.0, 0.1, 0.45, 0.05, 0.08, 0.2]),   # cajita
         F.wavetable([1.0, 0.45, 0.3, 0.15, 0.1]),         # punteo
         F.wavetable([1.0, 0.35, 0.18, 0.08])]             # bajo (con armónicos, para que exista en altavoces pequeños)
VOZ = {'flauta': (I_FLAUTA, 6), 'caja': (I_CAJA, 14), 'punteo': (I_PUNTEO, 8), 'bajo': (I_BAJO, 6),
       'p1': (I_COLCHON, 16), 'p2': (I_COLCHON, 16), 'p3': (I_COLCHON, 16)}      # (instrumento, frames al soltar)
LV = {'flauta': 0, 'caja': -1.5, 'punteo': -3.5, 'bajo': -1, 'colchon': -5}      # (la melodía apenas por delante: acompaña)
LUFS = -15.0
PRE = 0.5                                  # (medio segundo de margen antes del compás 1; no llega al archivo)


def onda(ch):
    """El canal del N163 con el volumen de 4 bits LIMADO: cada escalón se reparte en un frame. A escalones, cada ataque
    empieza con un chasquido y las caídas largas se oyen a peldaños: aquí, con tan pocas notas, nada los taparía."""
    from scipy.ndimage import uniform_filter1d
    v = uniform_filter1d(F.per_sample(ch.v), int(F.FRAME_S))
    ph = np.cumsum(F.per_sample(ch.f) / SR) % 1.0
    tab = np.array(WAVES)[F.per_sample(ch.d).astype(int), (ph * 32).astype(int) % 32]
    return (tab - 7.5) / 7.5 * v


def build():
    from scipy.signal import butter, sosfiltfilt
    NF = int((PRE + NB * BAR + 6) * F.FPS)
    n = NB * int(round(BAR * SR))
    crudo = {}
    for k, ev in tocadas().items():
        ch = Chan(NF)
        ins, suelta = VOZ[k]
        for st, nn, d, v in ev:
            play(ch, PRE + st * S16, PRE + (st + d) * S16 - suelta / F.FPS * 0.5, nn, ins, q=q_n163, vs=v, release=suelta)
        # (sin limar, las tablas de 4 bits y el volumen de 15 pasos dejan un siseo fino por encima de 6 kHz)
        lim = butter(2, 3000 if k in ('bajo', 'p1', 'p2', 'p3') else 6500, fs=SR, output='sos')
        crudo[k] = sosfiltfilt(lim, onda(ch) * 0.0075)
    S = {'flauta': GN.delay(crudo['flauta'], 6 * S16, 0.14, 2, 1800), 'caja': GN.delay(crudo['caja'], 6 * S16, 0.24, 3, 2200),
         'punteo': GN.delay(crudo['punteo'], 4 * S16, 0.16, 2, 1800), 'bajo': crudo['bajo'],
         'colchon': crudo['p1'] + crudo['p2'] + crudo['p3']}
    # (las colas y los ecos se suman al principio del bucle, y lo poco que el suavizado adelanta al compás 1, al final)
    pre = int(round(PRE * SR))
    def cierra(v):
        w = GN.fold(v[pre:], n)
        w[-pre:] += v[:pre]
        return w
    S = {k: cierra(v) for k, v in S.items()}
    g = GN.level(S, LV, 'flauta')
    hp = butter(2, 35, btype='high', fs=SR, output='sos')
    x = sum(S[k] * g[k] for k in S)
    lado = 0.22 * S['punteo'] * g['punteo'] - 0.18 * S['caja'] * g['caja']
    y = np.stack([x + lado, x - lado], 1)
    y = sosfiltfilt(hp, np.concatenate([y[-SR:], y, y[:SR]]), axis=0)[SR:-SR]      # (filtro en círculo: no marca la costura)
    y *= 10 ** ((LUFS - F.loudness(y)) / 20)                # (solo ganancia: aquí no hace falta limitador)
    assert np.abs(y).max() < 0.85, np.abs(y).max()
    GN.report('editor', y, S, g, n)
    fr8 = n // len(ORDEN)
    print('  nivel por frase (LUFS):', ' '.join(f'{s} {F.loudness(y[i * fr8:(i + 1) * fr8]):.1f}' for i, s in enumerate(ORDEN)))
    return y


# ── Comprobaciones (números: no oyen) ────────────────────────────────────────────────────────────────────────────
def comprueba():
    V = tocadas()
    M = sorted(V['flauta'] + V['caja'])
    malas, tono = [], 0
    for i, (t, n, d, _) in enumerate(M):
        ok = n % 12 in notas(en(t // 16, t % 16))
        tono += ok
        if not ok and not (d < 3 and abs(n - M[i - 1][1]) in (1, 2) and abs(n - M[(i + 1) % len(M)][1]) in (1, 2)): malas.append((t // 16 + 1, t % 16, n, d))
        for a, z, c in acordes(t // 16):                    # (una nota larga no puede quedarse colgada en el acorde siguiente)
            if d >= 4 and t % 16 < z and t % 16 + d > a and n % 12 not in notas(c): malas.append((t // 16 + 1, a, n, d))
    iv = [abs(b[1] - a[1]) for a, b in zip(M, M[1:])]
    p = lambda x: f'{100 * np.mean(x):.0f}%'
    print(f'  melodía: {len(M)} notas, {min(m[1] for m in M)}-{max(m[1] for m in M)} · del acorde {100 * tono / len(M):.0f}% · por grado {p([1 <= i <= 2 for i in iv])} · '
          f'repetidas {p([i == 0 for i in iv])} · largas {p([m[2] >= 4 for m in M])} · fuera del pulso {p([m[0] % 4 != 0 for m in M])}')
    print('  notas sueltas fuera del acorde:', malas or 'ninguna')
    T = [(k, *e) for k, ev in V.items() for e in ev]
    ch = set()
    for i, (k, t, n, d, _) in enumerate(T):
        for (q, u, m, e, _) in T[i + 1:]:
            sol = min(t + d, u + e) - max(t, u)
            if k != q and sol >= 2 and abs(n - m) % 12 in (1, 11, 6): ch.add((max(t, u) // 16 + 1, max(t, u) % 16, k, n, q, m, sol))
    print('  choques entre voces (2.ª menor, 7.ª mayor, tritono; una corchea o más):', sorted(ch) or 'ninguno')
    seg = NB * BAR
    juntas = {t for _, t, *_ in T}
    print(f'  notas por segundo: melodía {len(M) / seg:.2f} · todas las voces {len(T) / seg:.2f} · ataques distintos {len(juntas) / seg:.2f}')
    son = np.zeros(NB * 16)
    for t, n, d, _ in M: son[t:t + d] = 1
    print(f'  la melodía calla el {100 * (1 - son.mean()):.0f}% del tiempo')
    assert not malas


def escribe_mid():
    import mido
    mid = mido.MidiFile(ticks_per_beat=480)
    tr = mido.MidiTrack()
    mid.tracks.append(tr)
    tr.append(mido.MetaMessage('set_tempo', tempo=int(60e6 / BPM), time=0))
    V, ev, t = tocadas(), [], 0
    for a, n, d, _ in V['flauta'] + V['caja']: ev += [(a * 120, 1, 'note_on', n), ((a + d) * 120, 0, 'note_off', n)]
    for tt, _, kind, n in sorted(ev):
        tr.append(mido.Message(kind, note=n, velocity=96, time=tt - t))
        t = tt
    mid.save(F.out('editor', 'mid'))


if __name__ == '__main__':
    print(f'Mesa de Trabajo: {BPM} BPM, bucle de {NB} compases ({NB * BAR:.1f} s)')
    comprueba()
    y = build()
    if os.environ.get('INSTALL'):
        GN.export('editor', y)
        escribe_mid()
    elif os.environ.get('PREVIA'): F.write_wav(os.environ['PREVIA'], y)
