#!/usr/bin/env python3
# tools/music/tema_him_epico.py — "AL OTRO LADO", la pelea con El Reflejo como tema ÉPICO al estilo de la pelea del
# Espejo original (tools/music/mirror_boss.py). PREVIAS: no toca assets/ ni el index.json salvo con INSTALL=1.
# NO SE HA ESCUCHADO.
#
# El encargo (el usuario, 2026-12-17, tras la variante C de tema_him_jefe.py): "en lugar de adaptar la instrumentación
# a la música tranquila, hagámoslo al revés: la música algo diferente para que encaje bien y no suene raro; que no sea
# solo un refrito del tema anterior y sea más ÉPICO al estilo del Mirror original; podría incluir más motivos de la
# música de la batalla real" (la parte tranquila remixada tras el puente — la A' de la C — sí le gustó).
#
# AL REVÉS: su pieza entra en el lenguaje de la pelea original, no al contrario.
#   · COMPÁS de 12/8, como la original, a ♩. = 140 (la original va a 158). SU MELODÍA NO VA MÁS DEPRISA: cada tiempo
#     suyo (negra a 70) son DOS tiempos de 12/8; sus corcheas caen en los tiempos y sus semicorcheas sueltas en la corta
#     del galope (semicorchea 0·1·2·3 del tiempo → corchea 0·2·3·5). Lo que corre al paso de la original es el galope
#     del bajo y de la batería.
#   · FA MENOR: su pieza en Fa mayor, REFLEJADA en el menor del mismo nombre (La→La♭, Re→Re♭, Mi→Mi♭: sus Si♭m ya eran
#     de ahí); y los motivos de la original, medio tono abajo (de Fa# menor a Fa menor), en su mismo idioma.
#   · LOS INSTRUMENTOS DE LA ORIGINAL, con sus papeles: la SIERRA VRC6 lleva el tema, el pulso lo dobla (y trémola en
#     las notas largas), campanas N163 una octava arriba, el coro, el arpegio, el bajo slap al galope y la batería DPCM;
#     las díadas de su mano derecha, en los golpes de pulso (sus acordes, a su ritmo).
# FORMA (♩. = 140, compás de 1,71 s): INTRO 4 (estática de tocadiscos que se va — la de la Mente — y la intro de la
# original: el motivo del espejo despacio sobre la dominante, timbales, redoble) · A 24 (SU PIEZA, sus 12 compases) ·
# M 8 (EL TEMA DEL ESPEJO de la original) · F 8 (EL TEMA DEL HÉROE, que sí encajaba) · E 8 (EL CLÍMAX de la original:
# la llamada martilleada) · A' 24 (SU PIEZA con todo, y en su segunda mitad su ESPEJO: la inversión, abajo, como la
# A'' de la original) · H 4 (el cierre de la original, que entra en A) = bucle de 76 compases.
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

BPM = 140                                   # (negras con puntillo por minuto)
S8 = 60.0 / BPM / 3
BAR = 12 * S8
NAME = 'mente_espejo_jefe'
LUFS = -9.5
INTRO = 4
SUB = (0, 2, 3, 5)                          # semicorchea del tiempo (4/4) → corchea del tiempo doble (12/8)
FLAT = {9, 2, 4}                            # La, Re, Mi → La♭, Re♭, Mi♭ (Fa mayor → Fa menor)
SCALE = [5, 7, 8, 10, 0, 1, 3]              # Fa menor natural (para su espejo)
MAJ, MIN, HDIM = (0, 4, 7), (0, 3, 7), (0, 3, 6, 10)
# su armonía (TH.H_PIECE, medida en la v5) en Fa menor: I→i, IV→iv, ii7→iiø7; su Si♭m6 ya lo era
PIECE_CH = {'F': (5, MIN), 'Bb': (10, MIN), 'Bbmaj7': (10, MIN), 'Bbm': (10, MIN), 'Gm7': (7, HDIM),
            'Bbm6': (10, (0, 3, 7, 9))}


def minor(m):
    return m - 1 if m % 12 in FLAT else m


def e8(k16):
    return (k16 // 4) * 6 + SUB[k16 % 4]


def og(bars, chords, gallop):
    """una sección de la original, medio tono abajo: notas (compás, corchea, nota, duración) y un acorde por mitad"""
    mel = []
    for b, st, n, d in MB.PH(*bars):
        if gallop and d == 3 and st % 3 == 0:              # al GALOPE (como allí): la negra con puntillo, larga-corta
            mel += [(b - 1, st, n - 1, 2), (b - 1, st + 2, n - 1, 1)]
        else:
            mel.append((b - 1, st, n - 1, d))
    ch = []
    for c in chords:
        h = [MB.ch(x) for x in (c if isinstance(c, list) else [c, c])]
        ch.append(tuple(((r - 1) % 12, q) for r, q in h))
    return mel, ch


def piece():
    """SU PIEZA en 12/8 y en Fa menor: la melodía (la voz de arriba), las díadas de su mano derecha y sus acordes"""
    P = TH.load_v5()
    top, rest = TH.melody_of(P['Mano derecha'])
    conv = lambda L: [(e8(k) // 12, e8(k) % 12, minor(p), max(1, e8(k + d) - e8(k))) for k, d, p, v in L
                      if k < TH.PIECE * 16]
    ch = []
    for i in range(TH.PIECE):
        for c in TH.H_PIECE[i].split():
            ch.append((PIECE_CH[c], PIECE_CH[c]))
    return conv(top), conv(rest), ch


def song():
    mel_u, acc_u, ch_u = piece()
    SECS = [('IN', og(MB.T_IN, MB.CH_IN, False)), ('A', (mel_u, ch_u)), ('M', og(MB.T_A + MB.A_END, MB.CH_A, True)),
            ('F', og(MB.T_F, MB.CH_F, False)), ('E', og(MB.T_E, MB.CH_E, False)), ('A2', (mel_u, ch_u)),
            ('H', og(MB.T_H, MB.CH_H, False))]
    mel, acc, chords, tag, starts = [], [], [], [], {}
    for kind, (m, ch) in SECS:
        b0 = len(chords)
        starts[kind] = b0
        mel += [(b0 + b, st, n, d, kind) for b, st, n, d in m]
        if kind in ('A', 'A2'):
            acc += [(b0 + b, st, n, d, kind) for b, st, n, d in acc_u]
        chords += ch
        tag += [kind] * len(ch)
    return mel, acc, chords, tag, starts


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


def build():
    mel, acc, chords, tag, starts = song()
    NB = len(chords)
    NF = F.frames_for(NB * BAR + 3)
    Cn = {k: Chan(NF) for k in ('lead', 'dbl', 'ctr', 'bell', 'p1', 'p2', 'c1', 'c2', 'arp')}
    NZ = {k: Noise(NF) for k in ('hat', 'snare', 'crash', 'fx')}
    for z in NZ.values(): z.exact = True
    NS = int(NF * F.FRAME_S) + SR
    kick, sn, tom = np.zeros(NS), np.zeros(NS), np.zeros(NS)
    slap = SL.Rec()
    tv = lambda b, st: b * BAR + st * S8
    clashes = []

    def hit(buf, smp, t, g=1.0):
        i = int(t * SR); m = max(0, min(len(smp), NS - i))
        buf[i:i + m] += smp[:m] * g

    def snare(t, g=1.0, vols=MB.SNARE_N):
        NZ['snare'].hit(t, 4, vols); hit(sn, TN.SNARE_BODY, t, g)

    def chord_at(b, st):
        return chords[b][0 if st < 6 else 1]

    def sounding(b, s0, s1):
        return [n for bb, st, n, d, k in mel + acc if bb == b and st < s1 and st + d > s0]

    # ── MELODÍA y sus capas ──
    half2 = starts['A2'] + 12                                  # (la 2.ª mitad de A': con su espejo)
    for b, st, n, d, kind in mel:
        t0, t1 = tv(b, st), tv(b, st) + d * S8 * 0.93
        if kind == 'IN':                                       # la intro de la original: campanas y coro
            play(Cn['bell'], t0, t0 + d * S8, n, MB.I_BELL, q=q_n163, release=8)
            play(Cn['p1'], t0, t1, n - 12, MB.I_CHOIR, q=q_n163, release=6)
            continue
        user = kind in ('A', 'A2')
        ln = n if user else n - 12                             # (la sierra: su melodía donde está; los temas de allí, como allí)
        if d <= 2: t1 = tv(b, st) + d * S8 * 0.75              # picado
        play(Cn['lead'], t0, t1, ln, MB.I_SAW, q=q_saw, release=2 if d <= 2 else 3)
        up = ln + 12 + (12 if kind in ('E', 'F') else 0)
        if d >= 4:                                             # el pulso TREMOLA en corcheas sobre las notas largas
            for i_ in range(int(d)):
                play(Cn['dbl'], t0 + i_ * S8, t0 + (i_ + 0.6) * S8, up, MB.I_PUL, release=1)
        else:
            play(Cn['dbl'], t0, t1, up, MB.I_PUL, release=2)
        if kind in ('A2', 'M', 'E', 'F'):
            play(Cn['bell'], t0, t0 + max(d, 3) * S8, ln + 12, MB.I_BELL, q=q_n163, release=6)
        if kind == 'A2' and b >= half2:                         # SU ESPEJO, a la vez, una octava abajo
            play(Cn['ctr'], t0, t1, invert(ln, chord_at(b, st)) - 12, MB.I_CTR, release=2)
    for b, st, n, d, kind in acc:                              # sus díadas, en los golpes de pulso
        ch = 'c1' if n % 2 == 0 else 'c2'
        play(Cn[ch], tv(b, st), tv(b, st) + min(d, 2) * S8 * 0.8, n, MB.I_STAB, vs=0.9 if kind == 'A' else 1.0, release=2)

    lo = lambda r: 29 + (r - 29) % 12                          # (el bajo, de Fa1 hacia arriba)
    for b in range(NB):
        kind = tag[b]
        k = b - starts[kind] + 1
        last = (b + 1) in starts.values() or b == NB - 1
        heavy = kind in ('A2', 'E', 'F')
        for half, (r, q) in enumerate(chords[b]):
            s0 = half * 6
            notes = [65 + (r - 65) % 12 + iv for iv in q]
            # ── BAJO: pedal en la intro; galope (larga-corta, la corta una octava arriba) en todo lo demás ──
            if kind == 'IN':
                if half == 0: slap.add(tv(b, 0), tv(b, 11.5), lo(r))
            else:
                for bt in (0, 3):
                    slap.add(tv(b, s0 + bt), tv(b, s0 + bt + 1.8), lo(r))
                    slap.add(tv(b, s0 + bt + 2), tv(b, s0 + bt + 2.9), lo(r) + 12)
            # ── CORO: tercera y quinta (en el clímax, quintas); fuera lo que chocaría con su melodía ──
            vs = {'M': 0.8, 'F': 1.2, 'E': 1.5, 'A2': 1.0, 'H': 0.8, 'A': 0.6}.get(kind)
            if vs:
                pair = [notes[0], notes[0] + 12] if kind == 'E' else notes[1:3]
                snd = sounding(b, s0, s0 + 6)
                for ch_, m in zip(('p1', 'p2'), pair):
                    if any((m - x) % 12 in (1, 11, 6) for x in snd):
                        clashes.append((b, m)); continue
                    play(Cn[ch_], tv(b, s0), tv(b, s0) + 5.7 * S8, m, MB.I_CHOIR, q=q_n163, vs=vs, release=5)
            # ── GOLPES de quinta en los temas de la original (en su pieza los golpes son sus díadas) ──
            if kind in ('M', 'F', 'E'):
                root = 53 + (r - 53) % 12
                for bt in ((0, 3) if heavy else (0,)):
                    play(Cn['c1'], tv(b, s0 + bt), tv(b, s0 + bt) + 2.2 * S8, root, MB.I_STAB, release=2)
                    play(Cn['c2'], tv(b, s0 + bt), tv(b, s0 + bt) + 2.2 * S8, root + 7, MB.I_STAB, release=2)
            # ── ARPEGIO en corcheas ──
            if kind in ('M', 'F', 'E', 'A2'):
                snd = sounding(b, s0, s0 + 6)
                tones = [m for m in notes if not any((m - x) % 12 in (1, 11, 6) for x in snd)] or notes[:1]
                for st in range(6):
                    nn = tones[st % len(tones)] + 12 + (12 if st >= 3 else 0)
                    play(Cn['arp'], tv(b, s0 + st), tv(b, s0 + st) + S8 * 0.7, nn, MB.I_ARP, release=0)
        # ── BATERÍA (12/8: tiempos en 0, 3, 6, 9) ──
        for st in range(12):
            t = tv(b, st)
            if kind == 'IN':                                   # timbales, bombo profundo y, al final, el redoble
                if st in (0, 6): hit(tom, W.TOMS[2], t, 1.0); hit(kick, TN.KICK_DEEP, t, 0.9)
                if k >= 3 and st % 3 == 0: hit(tom, W.TOMS[1], t, 0.7)
                if k == 4:
                    snare(t, 0.3 + st * 0.05, [5 + st // 2, 3, 1]); snare(t + S8 / 2, 0.25 + st * 0.05, [4 + st // 2, 2, 1])
                continue
            if st % 3 != 1 or kind == 'E':                     # bombo al GALOPE (en el clímax, corcheas seguidas)
                hit(kick, TN.KICK, t, 1.0 if st in (0, 6) else (0.85 if st % 3 == 0 else 0.7))
            if st in (3, 9): snare(t, 1.0)
            elif heavy and st in (7, 10): snare(t, 0.35, [6, 3, 1])
            if st not in (3, 9): NZ['hat'].hit(t, 1, [5, 2, 1] if st % 3 == 0 else [3, 1])
            if kind == 'E' and st == 0: hit(tom, W.TOMS[2], t, 0.9)
            if last and st >= 6:
                snare(t, 0.5 + (st - 6) * 0.08, [8 + (st - 6), 5, 2]); hit(tom, W.TOMS[min(2, (st - 6) // 2)], t, 0.7)
        if kind != 'IN' and (k == 1 or (heavy and k % 2 == 1) or (kind == 'A' and k % 4 == 1)):
            NZ['crash'].hit(tv(b, 0), 3, MB.CRASH)
        # subida de ruido: al final de la intro y antes de volver a su pieza tras el clímax
        if (kind == 'IN' and k == 4) or (kind == 'E' and k == 8):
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
        'bell': wave('bell'), 'choir': wave('p1') + wave('p2'), 'stabs': pulse('c1') + pulse('c2'), 'arp': pulse('arp'),
        'bass': slap.render(n + tail),
        'kick': cut(F.tnd_dac((kick + 64) / 22638.0) - base), 'toms': cut(F.tnd_dac((tom + 64) / 22638.0) - base),
        'snare': cut(F.tnd_dac((sn + 64) / 22638.0) - base) + cut(F.tnd_dac(NZ['snare'].render() / 22638.0 * 12)),
        'hat': cut(F.tnd_dac(NZ['hat'].render() / 22638.0 * 12)),
        'crash': cut(F.tnd_dac(NZ['crash'].render() / 22638.0 * 12)) + cut(F.tnd_dac(NZ['fx'].render() / 22638.0 * 12)),
    }
    S = {k_: GN.fold(v, n, n_i) for k_, v in S.items()}
    S['bell'] = GN.delay(S['bell'], 2 * S8, 0.3, 2, 3000)[:len(S['bell'])]
    LV = {'lead': 0, 'dbl': -7, 'mirror': -5, 'bell': -5, 'choir': -6, 'stabs': -9, 'arp': -12,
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
    DYN = {'IN': (-3.5, -2.0), 'A': (0, 0.5), 'M': (0.5, 1.0), 'F': (1.0, 1.5), 'E': (2.5, 3.0), 'A2': (1.5, 2.0),
           'H': (1.5, 0.3)}
    order = sorted(starts.items(), key=lambda kv: kv[1])
    env = np.ones(len(x))
    for i, (kind, b0) in enumerate(order):
        b1 = order[i + 1][1] if i + 1 < len(order) else NB
        a_, e_ = DYN[kind]
        i0, i1 = int(b0 * BAR * SR), min(len(x), int(b1 * BAR * SR))
        env[i0:i1] = 10 ** ((a_ + (e_ - a_) * np.arange(i1 - i0) / max(1, i1 - i0)) / 20)
    k_ = int(0.03 * SR); env = np.convolve(np.pad(env, k_, mode='edge'), np.ones(2 * k_ + 1) / (2 * k_ + 1), mode='valid')[:len(x)]
    x, side = x * env, side * env
    y = F.master(np.stack([x + side, x - side], 1), lufs=LUFS)
    GN.report('tema_him_epico', y, S, g, n)
    mono = y.mean(1)
    rms = lambda a, e: 20 * np.log10(np.sqrt(np.mean(mono[int(a * BAR * SR):int(e * BAR * SR)] ** 2)) + 1e-9)
    ref = rms(starts['A'], starts['M'])
    print('  secciones (dB respecto a A): ' + ' · '.join(
        '%s %+.1f' % (kd, rms(b0, order[i + 1][1] if i + 1 < len(order) else NB) - ref) for i, (kd, b0) in enumerate(order)))
    print(f'  {BPM} negras con puntillo/min, 12/8; intro {INTRO} + bucle {NB - INTRO} compases ({(NB - INTRO) * BAR:.1f} s)')
    print(f'  coro callado donde chocaba con la melodía: {len(clashes)} veces')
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
