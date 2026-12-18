#!/usr/bin/env python3
# tools/music/monstruo_boss.py — "EL MONSTRUO": el tema del monstruo COMO JEFE, para la pelea al revés (El otro lado:
# el jugador es el Espejo y el jefe es el monstruo). COMPUESTO desde LA LLAMADA (el usuario, 2026-12-17: "lo que antes,
# en la batalla real, era la inversa del monstruo, ahora sea el tema del monstruo como jefe"; la 1.ª prueba — la pelea
# original con sus melodías invertidas a máquina — sonaba "increíblemente desafinada": ver music-history.md).
# PREVIAS: no toca assets/ ni el index.json salvo con INSTALL=1. NO SE HA ESCUCHADO.
#
# LO OPUESTO DEL ESPEJO, en cada decisión:
#   · el Espejo es la llamada DEL REVÉS (5-1-3-5 bajando) en 12/8 y Fa# menor; el monstruo es LA LLAMADA DE PIE
#     (5-1-3-5 subiendo: La-Re-Fa-La) en el 4/4 del resto del juego, en RE MENOR, con el tresillo 3+3+2 de la casa;
#   · la voz: PULSO 25 % (el 2A03, el sonido del monstruo) en lugar de la sierra VRC6 del Espejo; el bajo slap y la
#     batería DPCM de los jefes;
#   · el motivo del Espejo (la llamada bajando) solo como CONTRACANTO en A'' — el Espejo, que somos nosotros, contesta
#     debajo —, siempre con los tonos del acorde.
# FORMA (♩ = 156, compás de 1,54 s): INTRO 4 (la llamada despacio en campanas sobre Rem, luego la dominante; timbales) · A 8 (el
# tema: la llamada y su respuesta, i–i–VI–VII | i–iv–V–V) · A' 8 (con capas; cierra en i) · B 8 (DESARROLLO: la llamada
# en secuencia sobre VI y VII, subiendo) · C 8 (RESPIRO: la llamada en mayor, en el relativo Fa, caja de música y voz
# suave, sin caja) · D 4 (SUBIDA sobre la dominante: la llamada trepando, redoble) · A'' 8 (el tema con todo y el Espejo
# debajo) · E 8 (CLÍMAX: la llamada martilleada) · H 4 (cierre que baja y entra en A) = bucle de 56 compases (1:26).
# Las reglas de music-guide.md §4: notas largas (≥ 3 semicorcheas) del acorde; las de fuera, cortas, llegando y saliendo
# por grado (las mira `check`); un tresillo 3+3+2 en la cabeza del tema.
#
#   ~/.venvs/fm-music/bin/python tools/music/monstruo_boss.py   → FlappyMonster_pruebas/musica/him/monstruo_*.ogg
#   INSTALL=1 … → assets/music/bosses/mente_espejo_jefe_intro|_loop.ogg + tools/music/mid/mente_espejo_jefe.mid
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import famicom as F
from famicom import SR, Chan, Noise, play, q_n163
import tentacle_nes as TN
import gloomy_nes as GN
import slap as SL
import worlds_nes as W
import mirror_boss as MB
import tema_him as TH

BPM = 156
S16 = 60.0 / BPM / 4
BAR = 16 * S16
NAME = 'mente_espejo_jefe'
LUFS = -9.5
INTRO = 4
MAJ, MIN = (0, 4, 7), (0, 3, 7)
CH = {'Dm': (2, MIN), 'Bb': (10, MAJ), 'C': (0, MAJ), 'Gm': (7, MIN), 'A': (9, MAJ), 'F': (5, MAJ)}
DOM7 = {'A': 7}                              # (la séptima de la dominante cuenta como del acorde: Sol sobre La)
I_LEAD = {'vol': [15, 14, 13, 12, 12, 11], 'sus': 11, 'vib': (14, 0.2, 6), 'duty': 0.25}   # la voz del monstruo

# semicorchea de entrada : nota / semicorcheas
T_IN = ["0:A4/8 8:D5/8", "0:F5/8 8:A5/8", "0:A5/4 4:E5/4 8:C#5/4 12:E5/4", "0:A4/16"]
CH_IN = ['Dm', 'Dm', 'A', 'A']
T_A = ["0:A4/3 3:D5/3 6:F5/2 8:A5/6 14:G5/1 15:F5/1",       # LA LLAMADA, de pie, en 3+3+2
       "0:E5/2 2:F5/2 4:D5/4 8:A4/4 12:D5/2 14:E5/2",
       "0:F5/3 3:D5/3 6:Bb4/2 8:D5/4 12:F5/4",
       "0:E5/3 3:G5/3 6:C6/2 8:G5/4 12:E5/4",
       "0:A4/3 3:D5/3 6:F5/2 8:A5/4 12:D6/4",               # otra vez, más alta
       "0:D6/3 3:Bb5/3 6:G5/2 8:A5/2 10:Bb5/2 12:G5/4",
       "0:A5/3 3:E5/3 6:C#5/2 8:E5/4 12:A5/4",
       "0:G5/2 2:F5/2 4:E5/8 12:C#5/2 14:E5/2"]             # semicadencia
CH_A = ['Dm', 'Dm', 'Bb', 'C', 'Dm', 'Gm', 'A', 'A']
T_A2 = T_A[:6] + ["0:G5/3 3:Bb5/3 6:D6/2 8:C#6/4 12:E6/4", "0:D6/12 12:A5/2 14:F5/2"]
CH_A2 = CH_A[:6] + [['Gm', 'A'], 'Dm']
T_B = ["0:F4/3 3:Bb4/3 6:D5/2 8:F5/8",                     # la llamada de Si♭…
       "0:G4/3 3:C5/3 6:E5/2 8:G5/8",                      # …de Do…
       "0:A4/3 3:D5/3 6:F5/2 8:A5/4 12:G5/2 14:F5/2",      # …de Re
       "0:E5/2 2:F5/2 4:A5/4 8:D6/8",
       "0:D6/2 2:C6/2 4:Bb5/4 8:F5/4 12:Bb5/4",
       "0:C6/2 2:D6/2 4:E6/4 8:G5/4 12:C6/4",
       "0:C#6/4 4:E6/4 8:A5/4 12:E5/4",
       "0:A5/8"]                                           # (medio compás de silencio antes del respiro)
CH_B = ['Bb', 'C', 'Dm', 'Dm', 'Bb', 'C', 'A', 'A']
T_C = ["0:C5/4 4:F5/4 8:A5/4 12:C6/4",                     # la llamada en MAYOR (Fa), despacio
       "0:C6/4 4:G5/4 8:E5/8",
       "0:F5/4 4:A5/4 8:D5/8",
       "0:D5/4 4:F5/4 8:Bb4/4 12:D5/4",
       "0:C5/4 4:F5/4 8:A5/4 12:C6/4",
       "0:E6/4 4:C6/4 8:G5/8",
       "0:F5/4 4:D5/4 8:E5/4 12:G5/4",
       "0:F5/16"]
CH_C = ['F', 'C', 'Dm', 'Bb', 'F', 'C', ['Bb', 'C'], 'F']
T_D = ["0:E5/4 4:A5/4 8:C#6/8", "0:A5/4 4:C#6/4 8:E6/8", "0:C#6/4 4:E6/4 8:A6/8",
       "0:A5/2 2:A5/2 4:A5/2 6:A5/2 8:A5/1 9:A5/1 10:A5/1 11:A5/1 12:A5/1 13:A5/1 14:A5/1 15:A5/1"]
CH_D = ['A', 'A', 'A', 'A']
T_E = ["0:A5/1 1:A5/1 2:A5/1 3:D6/1 4:D6/1 5:D6/1 6:F6/2 8:A6/8",   # LA LLAMADA, martilleada (3+3+2)
       "0:F6/2 2:F6/1 3:D6/2 5:D6/1 6:Bb5/2 8:D6/8",
       "0:G6/2 2:G6/1 3:E6/2 5:E6/1 6:C6/2 8:E6/8",
       "0:F6/3 3:D6/1 4:D6/1 5:D6/1 6:A5/2 8:D6/8",
       "0:A5/1 1:A5/1 2:A5/1 3:D6/1 4:D6/1 5:D6/1 6:F6/2 8:A6/8",
       "0:D6/2 2:D6/1 3:F6/2 5:F6/1 6:Bb6/2 8:F6/8",
       "0:E6/2 2:E6/1 3:G6/2 5:G6/1 6:C6/2 8:E6/8",
       "0:C#6/2 2:C#6/1 3:E6/2 5:E6/1 6:A5/2 8:C#6/4 12:E6/4"]
CH_E = ['Dm', 'Bb', 'C', 'Dm', 'Dm', 'Bb', 'C', 'A']
T_H = ["0:D6/8 8:A5/8", "0:F5/8 8:D5/8", "0:Bb5/8 8:G5/8", "0:A5/4 4:E5/4 8:C#5/4 12:E5/4"]
CH_H = ['Dm', 'Bb', 'Gm', 'A']

SECS = [('IN', T_IN, CH_IN), ('A', T_A, CH_A), ('A2', T_A2, CH_A2), ('B', T_B, CH_B), ('C', T_C, CH_C),
        ('D', T_D, CH_D), ('A3', T_A2, CH_A2), ('E', T_E, CH_E), ('H', T_H, CH_H)]
LOUD = ('A', 'A2', 'A3', 'B', 'E')
HEAVY = ('A3', 'E')


def song():
    mel, chords, tag, starts = [], [], [], {}
    for kind, bars, chs in SECS:
        b0 = len(chords)
        starts[kind] = b0
        for i, txt in enumerate(bars):
            for tok in txt.split():
                st, rest = tok.split(':'); nm, d = rest.split('/')
                mel.append((b0 + i, int(st), TH.pm(nm), int(d), kind))
        for c in chs:
            pair = c if isinstance(c, list) else [c, c]
            chords.append(tuple(pair))
        tag += [kind] * len(chs)
    return mel, chords, tag, starts


def tones(name):
    r, q = CH[name]
    return {(r + i) % 12 for i in q} | ({(r + DOM7[name]) % 12} if name in DOM7 else set())


def check(mel, chords):
    """music-guide §4.2: notas de ≥ 3 semicorcheas, del acorde; las de fuera, cortas y llegando y saliendo por grado"""
    bad = []
    for i, (b, st, n, d, k) in enumerate(mel):
        name = chords[b][0 if st < 8 else 1]
        if n % 12 in tones(name): continue
        prev = mel[i - 1][2] if i > 0 else n
        nxt = mel[i + 1][2] if i + 1 < len(mel) else n
        if d >= 3 or abs(n - prev) > 2 or abs(nxt - n) > 2: bad.append((k, b, st, n, d))
    return bad


def build():
    mel, chords, tag, starts = song()
    NB = len(chords)
    NF = F.frames_for(NB * BAR + 3)
    Cn = {k: Chan(NF) for k in ('lead', 'dbl', 'ctr', 'soft', 'bell', 'p1', 'p2', 'c1', 'c2', 'arp')}
    NZ = {k: Noise(NF) for k in ('hat', 'snare', 'crash', 'fx')}
    for z in NZ.values(): z.exact = True
    NS = int(NF * F.FRAME_S) + SR
    kick, sn, tom = np.zeros(NS), np.zeros(NS), np.zeros(NS)
    slap = SL.Rec()
    tv = lambda b, st: b * BAR + st * S16
    order = sorted(starts.items(), key=lambda kv: kv[1])
    sec_end = {k: (order[i + 1][1] if i + 1 < len(order) else NB) for i, (k, _) in enumerate(order)}

    def hit(buf, smp, t, g=1.0):
        i = int(t * SR); m = max(0, min(len(smp), NS - i))
        buf[i:i + m] += smp[:m] * g

    def snare(t, g=1.0, vols=MB.SNARE_N):
        NZ['snare'].hit(t, 4, vols); hit(sn, TN.SNARE_BODY, t, g)

    # ── MELODÍA ──
    for b, st, n, d, kind in mel:
        t0, t1 = tv(b, st), tv(b, st) + d * S16 * 0.93
        if kind == 'IN':                                       # la intro: la llamada despacio, campanas y coro
            play(Cn['bell'], t0, t0 + d * S16, n, MB.I_BELL, q=q_n163, release=8)
            play(Cn['p1'], t0, t1, n - 12, MB.I_CHOIR, q=q_n163, release=6)
        elif kind == 'C':                                      # el respiro: voz suave + caja de música arriba
            play(Cn['soft'], t0, t1, n, MB.I_SOFT, q=q_n163, release=4)
            play(Cn['bell'], t0, t0 + max(d, 4) * S16, n + 12, MB.I_BELL, q=q_n163, release=6)
        elif kind == 'D':                                      # la subida: solo el pulso, cada vez más fuerte
            play(Cn['dbl'], t0, t1, n, MB.I_PUL, vs=0.8 + 0.12 * (b - starts['D']), release=2)
        else:
            if d <= 2: t1 = tv(b, st) + d * S16 * 0.75         # picado
            play(Cn['lead'], t0, t1, n - 12, I_LEAD, release=2 if d <= 2 else 3)
            up = n + (12 if kind in HEAVY else 0)
            if d >= 6:                                         # el doble TREMOLA en corcheas sobre las notas largas
                for i_ in range(0, d, 2):
                    play(Cn['dbl'], tv(b, st + i_), tv(b, st + i_ + 1.2), up, MB.I_PUL, release=1)
            else:
                play(Cn['dbl'], t0, t1, up, MB.I_PUL, release=2)
            if kind in ('A2', 'A3', 'E'):
                play(Cn['bell'], t0, t0 + max(d, 4) * S16, n + 12, MB.I_BELL, q=q_n163, release=6)

    lo = lambda r: 28 + (r - 28) % 12                          # (el bajo, de Mi1 hacia arriba)
    for b in range(NB):
        kind = tag[b]
        k = b - starts[kind] + 1
        last = b + 1 == sec_end[kind]
        heavy = kind in HEAVY
        for half, name in enumerate(chords[b]):
            r, q = CH[name]
            s0 = half * 8
            notes = [62 + (r - 62) % 12 + iv for iv in q]       # (el acorde en Re4-Do#5…)
            # ── BAJO: pedal en la intro; notas largas en el respiro; corcheas en octavas (raíz, octava) en lo demás ──
            if kind == 'IN':
                if half == 0: slap.add(tv(b, 0), tv(b, 15.6), lo(r))
            elif kind == 'C':
                slap.add(tv(b, s0), tv(b, s0 + 7.6), lo(r) + 12)
            else:
                for e in range(0, 8, 2):
                    up = 12 if (e // 2) % 2 == 1 and kind != 'D' else 0
                    slap.add(tv(b, s0 + e), tv(b, s0 + e + 1.8), lo(r) + up)
            # ── CORO: tercera y quinta (en el clímax, quintas) ──
            vs = {'A': 0.6, 'A2': 0.8, 'B': 0.9, 'C': 0.9, 'D': 0.6 + 0.2 * k, 'A3': 1.1, 'E': 1.5, 'H': 0.8}.get(kind)
            if vs:
                pair = [notes[0], notes[0] + 12] if kind == 'E' else notes[1:3]
                for ch_, m in zip(('p1', 'p2'), pair):
                    play(Cn[ch_], tv(b, s0), tv(b, s0) + 7.6 * S16, m + 12, MB.I_CHOIR, q=q_n163, vs=vs, release=5)
            # ── GOLPES de quinta: en cada tiempo fuerte (en lo más fuerte, en los dos de la mitad) ──
            if kind in LOUD:
                root = 50 + (r - 50) % 12
                for bt in ((0, 4) if heavy else (0,)):
                    play(Cn['c1'], tv(b, s0 + bt), tv(b, s0 + bt) + 2.5 * S16, root, MB.I_STAB, release=2)
                    play(Cn['c2'], tv(b, s0 + bt), tv(b, s0 + bt) + 2.5 * S16, root + 7, MB.I_STAB, release=2)
            # ── ARPEGIO en semicorcheas (en el respiro, en corcheas tranquilas) ──
            if kind in ('C', 'A2', 'A3', 'B', 'E'):
                step = 2 if kind == 'C' else 1
                for s_ in range(0, 8, step):
                    nn = notes[(s_ // step) % len(notes)] + 12 + (12 if (s_ >= 4 and kind != 'C') else 0)
                    play(Cn['arp'], tv(b, s0 + s_), tv(b, s0 + s_) + S16 * (2.6 if kind == 'C' else 0.7), nn, MB.I_ARP,
                         vs=1.4 if kind == 'C' else 1.0, release=2 if kind == 'C' else 0)
            # ── EL ESPEJO debajo (A''): su motivo, la llamada BAJANDO, con los tonos del acorde (5-3-1-5) ──
            if kind == 'A3':
                arp_dn = [notes[2], notes[1], notes[0], notes[2] - 12]
                for i_, m in enumerate(arp_dn):
                    play(Cn['ctr'], tv(b, s0 + 2 * i_), tv(b, s0 + 2 * i_ + 1.7), m - 12, MB.I_CTR, release=2)
        # ── BATERÍA (4/4) ──
        for st in range(16):
            t = tv(b, st)
            if kind == 'IN':                                   # timbales, bombo profundo y el redoble final
                if st in (0, 8): hit(tom, W.TOMS[2], t, 1.0); hit(kick, TN.KICK_DEEP, t, 0.9)
                if k >= 3 and st % 4 == 0: hit(tom, W.TOMS[1], t, 0.7)
                if k == 4: snare(t, 0.3 + st * 0.04, [5 + st // 3, 3, 1])
            elif kind == 'C':                                  # casi nada: bombo en el 1 y el 3, charles en negras
                if st in (0, 8): hit(kick, TN.KICK, t, 0.6)
                if st % 4 == 0: NZ['hat'].hit(t, 0, [4, 2, 1])
                elif st % 4 == 2: NZ['hat'].hit(t, 0, [2, 1])
            elif kind == 'D':                                  # redoble que crece: corcheas → semicorcheas
                if st % 2 == 0 or k >= 3: snare(t, 0.3 + 0.15 * k + st * 0.015, [5 + 2 * k, 4, 2])
                if st % 4 == 0: hit(kick, TN.KICK, t, 0.8)
                if k == 4 and st >= 8: hit(tom, W.TOMS[min(2, (st - 8) // 3)], t, 1.0)
            else:
                # bombo: 1, el "y" del 2 y el 3 (el 3+3+2 de la casa: 0·6·8), y en lo más fuerte también el 4 y su "y"
                if st in (0, 6, 8) or (heavy and st in (11, 14)) or (kind == 'E' and st % 2 == 0):
                    hit(kick, TN.KICK, t, 1.0 if st in (0, 8) else 0.8)
                if st in (4, 12): snare(t, 1.0)
                elif heavy and st in (7, 15): snare(t, 0.35, [6, 3, 1])
                if st not in (4, 12) and (heavy or st % 2 == 0):
                    NZ['hat'].hit(t, 1, [5, 2, 1] if st % 4 == 0 else [3, 1])
                if last and st >= 8:                           # fin de sección: redoble y timbales
                    snare(t, 0.5 + (st - 8) * 0.06, [8 + (st - 8) // 2, 5, 2]); hit(tom, W.TOMS[min(2, (st - 8) // 3)], t, 0.7)
        if kind not in ('IN', 'C', 'D') and (k == 1 or (kind in LOUD and k % 2 == 1) or kind == 'E'):
            NZ['crash'].hit(tv(b, 0), 3, MB.CRASH)
        if (kind == 'IN' and k == 4) or (kind == 'D' and k == 4):            # subida de ruido antes de lo fuerte
            n_ = int(BAR * 60)
            for i_ in range(n_):
                x_ = i_ / (n_ - 1)
                NZ['fx'].hit(tv(b, 0) + i_ / 60.0, int(round(9 - 7 * x_)), [max(1, int(round(10 * x_ ** 1.5)))])

    n = int(NB * BAR * SR)
    n_i = int(INTRO * BAR * SR)
    tail = 3 * SR
    cut = lambda x: np.pad(x, (0, max(0, n + tail - len(x))))[:n + tail] - np.mean(x[:n])
    pulse = lambda k_: cut(F.pulse_dac(F.render_pulse(Cn[k_])))
    wave = lambda k_: cut(F.render_wave(Cn[k_], MB.WAVES) * 0.0075)
    base = F.tnd_dac(np.full(NS, 64 / 22638.0))
    S = {
        'lead': pulse('lead'), 'dbl': pulse('dbl'), 'mirror': pulse('ctr'),
        'soft': wave('soft'), 'bell': wave('bell'), 'choir': wave('p1') + wave('p2'),
        'stabs': pulse('c1') + pulse('c2'), 'arp': pulse('arp'), 'bass': slap.render(n + tail),
        'kick': cut(F.tnd_dac((kick + 64) / 22638.0) - base), 'toms': cut(F.tnd_dac((tom + 64) / 22638.0) - base),
        'snare': cut(F.tnd_dac((sn + 64) / 22638.0) - base) + cut(F.tnd_dac(NZ['snare'].render() / 22638.0 * 12)),
        'hat': cut(F.tnd_dac(NZ['hat'].render() / 22638.0 * 12)),
        'crash': cut(F.tnd_dac(NZ['crash'].render() / 22638.0 * 12)) + cut(F.tnd_dac(NZ['fx'].render() / 22638.0 * 12)),
    }
    S = {k_: GN.fold(v, n, n_i) for k_, v in S.items()}
    S['bell'] = GN.delay(S['bell'], 3 * S16, 0.3, 2, 3000)[:len(S['bell'])]
    LV = {'lead': 0, 'dbl': -7, 'mirror': -6, 'soft': -3, 'bell': -5, 'choir': -6, 'stabs': -9, 'arp': -12,
          'bass': 0, 'kick': 0, 'toms': -2, 'snare': -2, 'hat': -12, 'crash': -9}
    for k_ in ('choir', 'stabs', 'arp', 'bass', 'kick', 'toms', 'snare', 'hat', 'crash'): LV[k_] += 3.0
    g = GN.level(S, LV, 'lead')
    from scipy.signal import butter, sosfilt
    x = sum(S[k_] * g[k_] for k_ in S)
    x = sosfilt(butter(1, 30, btype='high', fs=SR, output='sos'), x)
    side = S['arp'] * g['arp'] * 0.6 + S['choir'] * g['choir'] * 0.4 - S['mirror'] * g['mirror'] * 0.5 + \
        S['bell'] * g['bell'] * 0.3 + S['hat'] * g['hat'] * 0.3
    DYN = {'IN': (-3.5, -2.0), 'A': (0, 0), 'A2': (0.5, 0.5), 'B': (0.5, 1.5), 'C': (-6.0, -5.0), 'D': (-6.0, -0.5),
           'A3': (1.5, 2.0), 'E': (3.0, 3.5), 'H': (2.0, 0.3)}
    env = np.ones(len(x))
    for kind, b0 in order:
        a_, e_ = DYN[kind]
        i0, i1 = int(b0 * BAR * SR), min(len(x), int(sec_end[kind] * BAR * SR))
        env[i0:i1] = 10 ** ((a_ + (e_ - a_) * np.arange(i1 - i0) / max(1, i1 - i0)) / 20)
    k_ = int(0.03 * SR); env = np.convolve(np.pad(env, k_, mode='edge'), np.ones(2 * k_ + 1) / (2 * k_ + 1), mode='valid')[:len(x)]
    x, side = x * env, side * env
    y = F.master(np.stack([x + side, x - side], 1), lufs=LUFS)
    GN.report('monstruo_boss', y, S, g, n)
    mono = y.mean(1)
    rms = lambda a, e: 20 * np.log10(np.sqrt(np.mean(mono[int(a * BAR * SR):int(e * BAR * SR)] ** 2)) + 1e-9)
    ref = rms(starts['A'], sec_end['A'])
    print('  secciones (dB respecto a A): ' + ' · '.join('%s %+.1f' % (kd, rms(b0, sec_end[kd]) - ref) for kd, b0 in order))
    print(f'  {BPM} BPM, 4/4; intro {INTRO} + bucle {NB - INTRO} compases ({(NB - INTRO) * BAR:.1f} s)')
    print(f'  notas fuera del acorde largas o con salto: {check(mel, chords) or "ninguna"}')
    print(f'  costura: {rms(NB - 1, NB):.1f} / {rms(INTRO, INTRO + 1):.1f} dB')
    return y, mel, n_i


def write_mid(path, mel):
    import mido
    mid = mido.MidiFile(ticks_per_beat=480)
    tr = mido.MidiTrack(); mid.tracks.append(tr)
    tr.append(mido.MetaMessage('set_tempo', tempo=mido.bpm2tempo(BPM), time=0))
    tr.append(mido.MetaMessage('key_signature', key='Dm', time=0))
    ev = []
    for b, st, n, d, kind in mel:
        t0 = (b * 16 + st) * 120
        ev += [(t0, 'note_on', n), (t0 + d * 120 - 10, 'note_off', n)]
    t = 0
    for tt, kind, n in sorted(ev):
        tr.append(mido.Message(kind, note=int(n), velocity=96, time=tt - t)); t = tt
    mid.save(path)
    print('  ' + path)


def enc(x, path):
    wav = path[:-4] + '.wav'
    F.write_wav(wav, x)
    os.system(f'ffmpeg -v quiet -y -i "{wav}" -c:a libvorbis -q:a 6 "{path}"')
    os.remove(wav)
    print('  ' + path)


if __name__ == '__main__':
    y, mel, n_i = build()
    k = int(0.006 * SR)
    a = y[:n_i].copy(); a[-k:] *= np.linspace(1, 0, k)[:, None]
    if os.environ.get('INSTALL'):
        base = F.out(NAME, 'ogg')[:-4]
        enc(a, base + '_intro.ogg'); enc(y[n_i:], base + '_loop.ogg')
        write_mid(F.out(NAME, 'mid'), mel)
        sys.exit()
    base = os.path.join(TH.PRUEBAS, 'monstruo')
    enc(a, base + '_intro.ogg'); enc(y[n_i:], base + '_loop.ogg')
    enc(np.concatenate([y[:n_i], y[n_i:], y[n_i:n_i + int(30 * SR)]]), base + '_previa.ogg')
