#!/usr/bin/env python3
# tools/music/tema_him_epico.py — "AL OTRO LADO", la pelea con El Reflejo / El Monstruo como tema ÉPICO al estilo de la
# pelea del Espejo original (tools/music/mirror_boss.py). PREVIAS: no toca assets/ ni el index.json salvo con INSTALL=1.
# NO SE HA ESCUCHADO.
#
# El encargo (el usuario, 2026-12-17): "en lugar de adaptar la instrumentación a la música tranquila, hagámoslo al
# revés: la música algo diferente para que encaje; más ÉPICO al estilo del Mirror original; más motivos de la batalla
# real". 2.ª VERSIÓN (el usuario: "las partes de la batalla original bien, pero las ORIGINALES suenan raro, sin sentido,
# sin estructura, no progresan de una manera entendible; desordenado, confuso"). Qué fallaba: su pieza pasada tal cual
# a 12/8, con la sierra tocando la nota de ARRIBA de toda su mano derecha — que mezcla la melodía con el acompañamiento
# (sus compases 5-7 eran Do4 repetido) — sobre una armonía casi quieta (Fa, Fa, Fa, Si♭...). Ahora sus partes están
# COMPUESTAS con sus motivos, en frases de 8 compases (4 + 4, pregunta y respuesta) sobre progresiones que van a algún
# sitio, con el mismo lenguaje rítmico que la original (negras con puntillo, el galope larga-corta); las notas de un
# tiempo o más, del acorde (las de paso, cortas):
#   · EL TEMA (Fa menor, el reflejo de su Fa mayor): su llamada "La-Si♭ → La arriba, Sol-Fa-Mi bajando" y su respuesta
#     "Do-La / Fa-Mi-Do" y "Do-Si♭-La", en menor: La♭4-Si♭4 → La♭5, Sol-Fa-Mi♭-Re♭; Fa-Re♭-Si♭; Do-Si♭-La♭-Sol (semi-
#     cadencia en la dominante); la 2.ª mitad salta más alto (Do6) y cierra en la tónica.
#     i – VI – iv – V | i – VI – iv V – i   (Fam · Re♭ · Si♭m · Do | Fam · Re♭ · Si♭m Do · Fam)
#   · EL PUENTE (La♭ MAYOR, el relativo; tranquilo, como el puente de la original): el MISMO motivo en mayor, como suena
#     en su pieza (Do-Re♭ → Do arriba...): el recuerdo de la Mente. I – vi – IV – V | I – vi – IV V – I.
# FORMA (♩. = 140, compás de 1,71 s): INTRO 4 (estática de tocadiscos que se va — la de la Mente — y la intro de la
# original) · A 8 (EL TEMA) · A' 8 (el tema con campanas, coro y arpegio) · M 8 (EL TEMA DEL ESPEJO de la original) ·
# C 8 (EL PUENTE: su motivo en mayor, voz suave y caja de música, sin caja) · D 4 (LA SUBIDA de la original, sobre la
# dominante) · F 8 (EL TEMA DEL HÉROE) · E 8 (EL CLÍMAX de la original: la llamada martilleada) · A'' 8 (EL TEMA con
# todo y su ESPEJO — la inversión, abajo —) · H 4 (el cierre de la original, que entra en A) = bucle de 64 compases (1:50).
#
#   ~/.venvs/fm-music/bin/python tools/music/tema_him_epico.py   → FlappyMonster_pruebas/musica/him/epico_*.ogg
#   INSTALL=1 … → assets/music/bosses/mente_espejo_jefe_intro|_loop.ogg + tools/music/mid/mente_espejo_jefe.mid
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import famicom as F
from famicom import SR, Chan, Noise, play, q_saw, q_n163
import tentacle_nes as TN
import gloomy_nes as GN
import slap as SL
import worlds_nes as W
import mirror_boss as MB
import tema_him as TH

BPM = 140                                   # (negras con puntillo por minuto; la original, 158)
S8 = 60.0 / BPM / 3
BAR = 12 * S8
NAME = 'mente_espejo_jefe'
LUFS = -9.5
INTRO = 4
SCALE = [5, 7, 8, 10, 0, 1, 3]              # Fa menor natural (para su espejo)
MAJ, MIN = (0, 4, 7), (0, 3, 7)
CH = {'Fm': (5, MIN), 'Db': (1, MAJ), 'Bbm': (10, MIN), 'C': (0, MAJ), 'Ab': (8, MAJ), 'Eb': (3, MAJ)}

# EL TEMA (sus motivos, en Fa menor): corchea de entrada : nota / corcheas
T_HIM = ["0:Ab4/3 3:Bb4/2 5:C5/1 6:Ab5/6",                 # su llamada: La-Si♭ → La arriba
         "0:Ab5/2 2:G5/1 3:F5/3 6:Eb5/2 8:Db5/1 9:F5/3",   # …y bajando, Sol-Fa-Mi (al galope)
         "0:F5/2 2:Db5/1 3:Bb4/3 6:Db5/2 8:C5/1 9:Bb4/3",  # su respuesta: Fa-Mi-Do
         "0:C5/3 3:Bb4/2 5:Ab4/1 6:G4/6",                  # Do-Si♭-La → la dominante (semicadencia)
         "0:Ab4/3 3:Bb4/2 5:C5/1 6:C6/6",                 # la llamada otra vez, más alta
         "0:Bb5/2 2:Ab5/1 3:F5/3 6:Ab5/2 8:F5/1 9:Db5/3",
         "0:Db5/2 2:F5/1 3:Bb5/3 6:G5/2 8:E5/1 9:C5/3",    # (Si♭m → Do: la sensible Mi natural)
         "0:F5/9 9:C5/3"]                                  # tónica (y Do de anacrusa)
CH_HIM = ['Fm', 'Db', 'Bbm', 'C', 'Fm', 'Db', ['Bbm', 'C'], 'Fm']
# EL PUENTE (La♭ mayor): el motivo como en su pieza, en mayor
T_BR = ["0:C5/3 3:Db5/2 5:Eb5/1 6:C6/6",                  # su llamada, en mayor (Do-Re♭ → Do arriba)
        "0:C6/2 2:Bb5/1 3:Ab5/3 6:G5/2 8:Ab5/1 9:F5/3",   # …bajando
        "0:Db5/3 3:Ab4/3 6:F4/6",                         # su respuesta, el acorde hacia abajo
        "0:Eb5/3 3:Db5/2 5:C5/1 6:Bb4/6",                 # → la dominante
        "0:C5/3 3:Db5/2 5:Eb5/1 6:Eb5/6",                 # otra vez, ahora sube a la quinta
        "0:Ab5/3 3:G5/2 5:F5/1 6:C5/6",
        "0:Ab4/3 3:F4/3 6:G4/3 9:Bb4/3",
        "0:Ab4/12"]
CH_BR = ['Ab', 'Fm', 'Db', 'Eb', 'Ab', 'Fm', ['Db', 'Eb'], 'Ab']      # I – vi – IV – V | I – vi – IV V – I


def ph(bars, chords, shift=0, gallop=False, mb=False):
    """una sección: notas (compás, corchea, nota, duración) y un acorde por mitad. `mb`: datos de la original (sus
    nombres con sostenidos, su tonalidad: `shift` medio tono abajo); `gallop`: la negra con puntillo, larga-corta"""
    mel = []
    rows = MB.PH(*bars) if mb else [(i + 1, float(t.split(':')[0]), TH.pm(t.split(':')[1].split('/')[0]),
                                     float(t.split('/')[1])) for i, txt in enumerate(bars) for t in txt.split()]
    for b, st, n, d in rows:
        if gallop and d == 3 and st % 3 == 0:
            mel += [(b - 1, st, n + shift, 2), (b - 1, st + 2, n + shift, 1)]
        else:
            mel.append((b - 1, st, n + shift, d))
    out = []
    for c in chords:
        pair = c if isinstance(c, list) else [c, c]
        if mb:
            out.append(tuple(((r + shift) % 12, q) for r, q in (MB.ch(x) for x in pair)))
        else:
            out.append(tuple(CH[x] for x in pair))
    return mel, out


def song():
    SECS = [('IN', ph(MB.T_IN, MB.CH_IN, -1, mb=True)), ('A', ph(T_HIM, CH_HIM)), ('A2', ph(T_HIM, CH_HIM)),
            ('M', ph(MB.T_A + MB.A_END, MB.CH_A, -1, gallop=True, mb=True)), ('C', ph(T_BR, CH_BR)),
            ('D', ph(MB.T_D, MB.CH_D, -1, mb=True)), ('F', ph(MB.T_F, MB.CH_F, -1, mb=True)),
            ('E', ph(MB.T_E, MB.CH_E, -1, mb=True)), ('A3', ph(T_HIM, CH_HIM)), ('H', ph(MB.T_H, MB.CH_H, -1, mb=True))]
    mel, chords, tag, starts = [], [], [], {}
    for kind, (m, ch) in SECS:
        b0 = len(chords)
        starts[kind] = b0
        mel += [(b0 + b, st, n, d, kind) for b, st, n, d in m]
        chords += ch
        tag += [kind] * len(ch)
    return mel, chords, tag, starts


def check(mel, chords):
    """las notas suyas de un tiempo o más (≥ 3 corcheas) que no son del acorde que suena cuando empiezan"""
    out = []
    for b, st, n, d, k in mel:
        if k in ('A', 'C') and d >= 3:
            r, q = chords[b][0 if st < 6 else 1]
            if (n - r) % 12 not in q: out.append((k, b, st, n))
    return out


def invert(n, chord):
    """su ESPEJO: inversión diatónica en Fa menor alrededor de Fa5; fuera del acorde, a su nota más cercana"""
    pc = n % 12
    i = SCALE.index(pc) if pc in SCALE else SCALE.index(min(SCALE, key=lambda p: min((pc - p) % 12, (p - pc) % 12)))
    deg = (n - 77 - ((SCALE[i] - 5) % 12)) // 12 * 7 + i
    k = -deg
    m = 77 + (k // 7) * 12 + (SCALE[k % 7] - 5) % 12
    r, q = chord
    tones = [m + dd for dd in range(-4, 5) if (m + dd - r) % 12 in q]
    return min(tones, key=lambda t: abs(t - m))


LOUD = ('A', 'A2', 'A3', 'M', 'F', 'E')
HEAVY = ('A3', 'E', 'F')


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
    tv = lambda b, st: b * BAR + st * S8
    order = sorted(starts.items(), key=lambda kv: kv[1])
    sec_end = {k: (order[i + 1][1] if i + 1 < len(order) else NB) for i, (k, _) in enumerate(order)}

    def hit(buf, smp, t, g=1.0):
        i = int(t * SR); m = max(0, min(len(smp), NS - i))
        buf[i:i + m] += smp[:m] * g

    def snare(t, g=1.0, vols=MB.SNARE_N):
        NZ['snare'].hit(t, 4, vols); hit(sn, TN.SNARE_BODY, t, g)

    # ── MELODÍA y sus capas (los papeles de la original) ──
    for b, st, n, d, kind in mel:
        t0, t1 = tv(b, st), tv(b, st) + d * S8 * 0.93
        r, q = chords[b][0 if st < 6 else 1]
        if kind == 'IN':                                       # la intro: campanas y coro
            play(Cn['bell'], t0, t0 + d * S8, n, MB.I_BELL, q=q_n163, release=8)
            play(Cn['p1'], t0, t1, n - 12, MB.I_CHOIR, q=q_n163, release=6)
        elif kind == 'C':                                      # el puente: voz suave + caja de música una octava arriba
            play(Cn['soft'], t0, t1, n, MB.I_SOFT, q=q_n163, release=4)
            play(Cn['bell'], t0, t0 + max(d, 3) * S8, n + 12, MB.I_BELL, q=q_n163, release=6)
        elif kind == 'D':                                      # la subida: solo el pulso, cada vez más fuerte
            play(Cn['dbl'], t0, t1, n, MB.I_PUL, vs=0.8 + 0.12 * (b - starts['D']), release=2)
        else:
            if d <= 2: t1 = tv(b, st) + d * S8 * (0.7 if kind != 'E' else 0.85)       # picado
            # (la sierra: los temas de la original una octava abajo, como allí; EL SUYO donde está — una octava abajo
            #  caía en el registro de los golpes de quinta, Fa3-Fa4 —); el pulso, una octava por encima de la sierra
            ln = n if kind in ('A', 'A2', 'A3') else n - 12
            play(Cn['lead'], t0, t1, ln, MB.I_SAW, q=q_saw, release=2 if d <= 2 else 3)
            up = ln + 12 + (12 if kind in ('E', 'F') else 0)
            if d >= 4:                                         # el pulso TREMOLA en corcheas sobre las notas largas
                for i_ in range(int(d)):
                    play(Cn['dbl'], t0 + i_ * S8, t0 + (i_ + 0.6) * S8, up, MB.I_PUL, release=1)
            else:
                play(Cn['dbl'], t0, t1, up, MB.I_PUL, release=2)
            if kind in ('A2', 'A3', 'M', 'E', 'F'):
                play(Cn['bell'], t0, t0 + max(d, 3) * S8, n + 12, MB.I_BELL, q=q_n163, release=6)
            if kind == 'A3':                                   # SU ESPEJO: la inversión, a la vez, una octava abajo
                play(Cn['ctr'], t0, t1, invert(n, (r, q)) - 12, MB.I_CTR, release=2)

    lo = lambda r: 29 + (r - 29) % 12                          # (el bajo, de Fa1 hacia arriba)
    for b in range(NB):
        kind = tag[b]
        k = b - starts[kind] + 1
        last = b + 1 == sec_end[kind]
        heavy = kind in HEAVY
        for half, (r, q) in enumerate(chords[b]):
            s0 = half * 6
            notes = [65 + (r - 65) % 12 + iv for iv in q]
            # ── BAJO ──
            if kind == 'IN':
                if half == 0: slap.add(tv(b, 0), tv(b, 11.5), lo(r))
            elif kind == 'C':
                slap.add(tv(b, s0), tv(b, s0 + 5.6), lo(r) + 12)                 # notas largas, una octava arriba
            elif kind == 'D':
                for st in range(6): slap.add(tv(b, s0 + st), tv(b, s0 + st + 0.9), lo(r))
            else:                                                                # GALOPE: larga-corta, la corta arriba
                for bt in (0, 3):
                    slap.add(tv(b, s0 + bt), tv(b, s0 + bt + 1.8), lo(r))
                    slap.add(tv(b, s0 + bt + 2), tv(b, s0 + bt + 2.9), lo(r) + 12)
            # ── CORO: tercera y quinta (en el clímax, quintas) ──
            vs = {'A': 0.6, 'A2': 0.8, 'M': 0.8, 'C': 0.9, 'D': 0.6 + 0.2 * k, 'F': 1.2, 'E': 1.5, 'A3': 1.1, 'H': 0.8}.get(kind)
            if vs:
                pair = [notes[0], notes[0] + 12] if kind == 'E' else notes[1:3]
                for ch_, m in zip(('p1', 'p2'), pair):
                    play(Cn[ch_], tv(b, s0), tv(b, s0) + 5.7 * S8, m, MB.I_CHOIR, q=q_n163, vs=vs, release=5)
            # ── GOLPES de quinta en los tiempos fuertes ──
            if kind in LOUD:
                root = 53 + (r - 53) % 12
                for bt in ((0, 3) if heavy else (0,)):
                    play(Cn['c1'], tv(b, s0 + bt), tv(b, s0 + bt) + 2.2 * S8, root, MB.I_STAB, release=2)
                    play(Cn['c2'], tv(b, s0 + bt), tv(b, s0 + bt) + 2.2 * S8, root + 7, MB.I_STAB, release=2)
            # ── ARPEGIO en corcheas (el puente, y brillo en lo fuerte) ──
            if kind in ('C', 'A2', 'A3', 'M', 'F', 'E'):
                for st in range(6):
                    if kind == 'C':
                        nn = notes[(0, 1, 2, 1, 2, 1)[st]]
                    else:
                        nn = notes[st % 3] + 12 + (12 if st >= 3 else 0)
                    play(Cn['arp'], tv(b, s0 + st), tv(b, s0 + st) + S8 * (1.6 if kind == 'C' else 0.7), nn, MB.I_ARP,
                         vs=1.4 if kind == 'C' else 1.0, release=2 if kind == 'C' else 0)
        # ── BATERÍA (12/8: tiempos en 0, 3, 6, 9) ──
        for st in range(12):
            t = tv(b, st)
            if kind == 'IN':
                if st in (0, 6): hit(tom, W.TOMS[2], t, 1.0); hit(kick, TN.KICK_DEEP, t, 0.9)
                if k >= 3 and st % 3 == 0: hit(tom, W.TOMS[1], t, 0.7)
                if k == 4:
                    snare(t, 0.3 + st * 0.05, [5 + st // 2, 3, 1]); snare(t + S8 / 2, 0.25 + st * 0.05, [4 + st // 2, 2, 1])
            elif kind == 'C':                                  # casi nada: bombo en el 1 y el 3, platos en los tiempos
                if st in (0, 6): hit(kick, TN.KICK, t, 0.6)
                if st % 3 == 0: NZ['hat'].hit(t, 0, [4, 2, 1])
                elif st % 3 == 2: NZ['hat'].hit(t, 0, [2, 1])
            elif kind == 'D':                                  # redoble que crece y timbales al final
                v = 0.3 + 0.15 * k + st * 0.02
                snare(t, v, [5 + 2 * k, 4, 2])
                if k >= 3: snare(t + S8 / 2, v * 0.8, [4 + 2 * k, 3, 1])
                if st % 3 == 0: hit(kick, TN.KICK, t, 0.8)
                if k == 4 and st >= 6: hit(tom, W.TOMS[min(2, (st - 6) // 2)], t, 1.0)
            else:
                if st % 3 != 1 or kind == 'E':                 # bombo al GALOPE (en el clímax, corcheas seguidas)
                    hit(kick, TN.KICK, t, 1.0 if st in (0, 6) else (0.85 if st % 3 == 0 else 0.7))
                if st in (3, 9): snare(t, 1.0)
                elif heavy and st in (7, 10): snare(t, 0.35, [6, 3, 1])
                if st not in (3, 9): NZ['hat'].hit(t, 1, [5, 2, 1] if st % 3 == 0 else [3, 1])
                if kind == 'E' and st == 0: hit(tom, W.TOMS[2], t, 0.9)
                if last and st >= 6:
                    snare(t, 0.5 + (st - 6) * 0.08, [8 + (st - 6), 5, 2]); hit(tom, W.TOMS[min(2, (st - 6) // 2)], t, 0.7)
        if kind not in ('IN', 'C', 'D') and (k == 1 or (kind in LOUD and k % 2 == 1) or kind == 'E'):
            NZ['crash'].hit(tv(b, 0), 3, MB.CRASH)
        # subida de ruido: al final de la intro, de la subida y del clímax
        if (kind == 'IN' and k == 4) or (kind == 'D' and k == 4) or (kind == 'E' and k == 8):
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
        'lead': cut(F.pulse_dac(F.render_saw(Cn['lead']))), 'dbl': pulse('dbl'), 'mirror': pulse('ctr'),
        'soft': wave('soft'), 'bell': wave('bell'), 'choir': wave('p1') + wave('p2'),
        'stabs': pulse('c1') + pulse('c2'), 'arp': pulse('arp'), 'bass': slap.render(n + tail),
        'kick': cut(F.tnd_dac((kick + 64) / 22638.0) - base), 'toms': cut(F.tnd_dac((tom + 64) / 22638.0) - base),
        'snare': cut(F.tnd_dac((sn + 64) / 22638.0) - base) + cut(F.tnd_dac(NZ['snare'].render() / 22638.0 * 12)),
        'hat': cut(F.tnd_dac(NZ['hat'].render() / 22638.0 * 12)),
        'crash': cut(F.tnd_dac(NZ['crash'].render() / 22638.0 * 12)) + cut(F.tnd_dac(NZ['fx'].render() / 22638.0 * 12)),
    }
    S = {k_: GN.fold(v, n, n_i) for k_, v in S.items()}
    S['bell'] = GN.delay(S['bell'], 2 * S8, 0.3, 2, 3000)[:len(S['bell'])]
    LV = {'lead': 0, 'dbl': -7, 'mirror': -5, 'soft': -3, 'bell': -5, 'choir': -6, 'stabs': -9, 'arp': -12,
          'bass': 0, 'kick': 0, 'toms': -2, 'snare': -2, 'hat': -12, 'crash': -9}
    for k_ in ('choir', 'stabs', 'arp', 'bass', 'kick', 'toms', 'snare', 'hat', 'crash'): LV[k_] += 3.0
    g = GN.level(S, LV, 'lead')
    from scipy.signal import butter, sosfilt
    x = sum(S[k_] * g[k_] for k_ in S)
    x = sosfilt(butter(1, 30, btype='high', fs=SR, output='sos'), x)
    side = S['arp'] * g['arp'] * 0.6 + S['choir'] * g['choir'] * 0.4 - S['mirror'] * g['mirror'] * 0.5 + \
        S['bell'] * g['bell'] * 0.3 + S['hat'] * g['hat'] * 0.3
    # la ESTÁTICA de la Mente al empezar: fuerte y se va durante la intro
    st_ = TH.vinyl(n_i)
    st_ *= np.sqrt(np.mean(x[n_i:] ** 2)) * 10 ** (-12 / 20) / np.sqrt(np.mean(st_ ** 2))
    x[:n_i] += st_ * np.linspace(1, 0, n_i) ** 2
    # DINÁMICA por secciones (dB): la escalada de la original (intro contenida, respiro en el puente, la subida crece,
    # el clímax es el techo) con el tema en medio
    DYN = {'IN': (-3.5, -2.0), 'A': (0, 0), 'A2': (0.5, 0.5), 'M': (0.5, 1.0), 'C': (-6.0, -5.0), 'D': (-6.0, -0.5),
           'F': (1.5, 2.0), 'E': (3.0, 3.5), 'A3': (2.0, 2.5), 'H': (2.0, 0.5)}
    env = np.ones(len(x))
    for kind, b0 in order:
        b1 = sec_end[kind]
        a_, e_ = DYN[kind]
        i0, i1 = int(b0 * BAR * SR), min(len(x), int(b1 * BAR * SR))
        env[i0:i1] = 10 ** ((a_ + (e_ - a_) * np.arange(i1 - i0) / max(1, i1 - i0)) / 20)
    k_ = int(0.03 * SR); env = np.convolve(np.pad(env, k_, mode='edge'), np.ones(2 * k_ + 1) / (2 * k_ + 1), mode='valid')[:len(x)]
    x, side = x * env, side * env
    y = F.master(np.stack([x + side, x - side], 1), lufs=LUFS)
    GN.report('tema_him_epico', y, S, g, n)
    mono = y.mean(1)
    rms = lambda a, e: 20 * np.log10(np.sqrt(np.mean(mono[int(a * BAR * SR):int(e * BAR * SR)] ** 2)) + 1e-9)
    ref = rms(starts['A'], sec_end['A'])
    print('  secciones (dB respecto a A): ' + ' · '.join('%s %+.1f' % (kd, rms(b0, sec_end[kd]) - ref) for kd, b0 in order))
    print(f'  {BPM} negras con puntillo/min, 12/8; intro {INTRO} + bucle {NB - INTRO} compases ({(NB - INTRO) * BAR:.1f} s)')
    print(f'  notas suyas de un tiempo o más fuera del acorde: {check(mel, chords) or "ninguna"}')
    print(f'  costura: {rms(NB - 1, NB):.1f} / {rms(INTRO, INTRO + 1):.1f} dB')
    return y, mel, n_i


def write_mid(path, mel):
    import mido
    mid = mido.MidiFile(ticks_per_beat=480)
    tr = mido.MidiTrack(); mid.tracks.append(tr)
    tr.append(mido.MetaMessage('time_signature', numerator=12, denominator=8, time=0))
    tr.append(mido.MetaMessage('set_tempo', tempo=int(60e6 / (BPM * 1.5)), time=0))
    ev = []
    for b, st, n, d, kind in mel:
        t0 = int((b * 12 + st) * 240)
        ev += [(t0, 'note_on', n), (t0 + int(d * 240) - 10, 'note_off', n)]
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
    base = os.path.join(TH.PRUEBAS, 'epico')
    enc(a, base + '_intro.ogg'); enc(y[n_i:], base + '_loop.ogg')
    enc(np.concatenate([y[:n_i], y[n_i:], y[n_i:n_i + int(30 * SR)]]), base + '_previa.ogg')
