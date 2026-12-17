#!/usr/bin/env python3
# tools/music/tema_him.py — "DENTRO DE LA MENTE DEL ESPEJO": el tema del nivel especial donde el jugador entra en el
# espejo y ve la "realidad" como la ve el Espejo (un mundo oscuro, casi tétrico y retorcido; el Espejo, que siempre
# quiso ser como el monstruo). Hecho con la pieza que tocó el usuario (~/Descargas/him.m4a) sobre su transcripción
# APROBADA (v5, tools/music/transcribir.py). PREVIAS: no toca assets/ ni el index.json. NO SE HA ESCUCHADO.
#
# EL ENCARGO (2026-12-17): tranquila, pero no "tranquilamente incómoda"; mejor intro (la v3 empezaba de golpe); otros
# instrumentos; los acordes de acompañamiento más bajos; y una forma de canción de verdad que se repita bien — la v3
# era "la pieza original entera, un puentecito y otra vez la pieza", con el FINAL de la pieza (las cuerdas solas
# apagándose) en mitad del tema.
#
# LA IDEA: la pieza del usuario vista DEL REVÉS, como en un espejo — calma, pero con algo que no está del todo bien:
#   · LA INTRO: la estática del tocadiscos sola, y la música CRECE desde el silencio por debajo (sin golpe; hasta el
#     retoque 2 era el acorde final de su grabación al revés); luego el arpa entra con su textura y la caja de música canta EL MOTIVO DEL
#     ESPEJO (la llamada del juego reflejada, como en mirror_boss.py: Do5-Sol4-Mi4-Do4, que en Fa es la dominante y
#     cae en su Fa).
#   · ESTÁTICA DE TOCADISCOS constante y sutil (siseo, crujidos, algún pop): un recuerdo grabado, visto desde
#     el otro lado; en la intro empieza más fuerte y baja a su nivel según sube la música (sustituye a los
#     acordes al revés, que el usuario quitó).
#   · INSTRUMENTOS (todos nuevos): caja de música (SU MANO DERECHA ENTERA: su melodía va en octavas), arpa (los
#     acordes de su mano izquierda, BAJOS), bajo sin trastes (sus notas
#     graves), Choir Pad y coro "oohs" (colchones, ligados), celesta (la octava de su melodía, como la tocaba él), y un
#     LATIDO muy suave de timbal grave (lub-dub) en lugar de batería. Sin eco.
#   · SU MELODÍA NO SE TOCA: la v5 YA es el tema "invertido" (el usuario, 2026-12-17) — no se invierte ni se
#     reescribe nada suyo; el "espejo" está solo alrededor (la estática del recuerdo, el motivo del Espejo).
#   · SIN DISONANCIAS: lo inquietante es el timbre y la estática, no choques: todo lo añadido sale de su armonía y quita
#     el tono que forme 2.ª menor / 7.ª mayor / tritono con cualquier nota que suene.
#
# FORMA (70 BPM; compás 3,43 s = 151 200 muestras; bucle sin la "salida" de su pieza):
#   INTRO 4   la estática sola, fuerte, y la música crece por debajo (2 compases) mientras ella baja a su nivel ·
#             Fa con el arpa · Si♭m · Do: el motivo del espejo → Fa.
#   A 12      SU PIEZA, compases 1-12 (sus cuatro frases de tres compases; sin el cierre 13-14): caja de música + arpa
#             suave + bajo; el vidrio entra donde entraban sus cuerdas (c7).
#   B 8       EL OTRO LADO (puente nuevo, Re menor, el relativo): Rem | Si♭ | Solm | La | Rem | Si♭ | Solm7 | Do7 —
#             el coro canta notas largas que bajan por grados (La-Si♭-Sol-La · Fa-Fa-Fa-Mi) y la caja de música
#             contesta con el motivo del espejo sobre cada acorde; el latido. Do7 vuelve a su Fa.
#   A' 12     SU PIEZA otra vez, del otro lado: la melodía en caja de música + celesta una octava arriba, coro y vidrio
#             debajo, el latido. Su compás 12 (Si♭ → Si♭m) cae en su compás 1 (Fa): la costura es SU cadencia plagal.
#   = 4 + 32 compases: 13,7 s de intro + bucle de 109,7 s.
#
#   ~/.venvs/fm-music/bin/python tools/music/tema_him.py          → FlappyMonster_pruebas/musica/him/mente_espejo_*.ogg
#   ... tema_him.py check                                           → solo los números de las líneas nuevas
#   INSTALL=1 ... tema_him.py                                       → assets/music/worlds/mente_espejo/mente_espejo_intro|_loop.ogg
#                                                                     + tools/music/mid/mente_espejo.mid (instalado 2026-12-17)
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import famicom as F
from famicom import SR
import gm as GM

PRUEBAS = os.path.expanduser('~/FlappyMonster_pruebas/musica/him')
V5 = os.path.join(PRUEBAS, 'v5', 'him_transcripcion_v5.mid')
BPM, LUFS, CEILING = 70, -13.0, 0.70
S16 = 60 / BPM / 4
BAR = 16 * S16
NAME = 'mente_espejo'

NN = {'C': 0, 'C#': 1, 'Db': 1, 'D': 2, 'Eb': 3, 'E': 4, 'F': 5, 'F#': 6, 'G': 7, 'Ab': 8, 'A': 9, 'Bb': 10, 'B': 11}
TONES = {'F': [5, 9, 0], 'Bb': [10, 2, 5], 'Bbm': [10, 1, 5], 'Gm7': [7, 10, 2, 5], 'Bbm6': [10, 1, 5, 7],
         'Dm': [2, 5, 9], 'C': [0, 4, 7], 'C7': [0, 4, 7, 10], 'Bbmaj7': [10, 2, 5, 9], 'Gm': [7, 10, 2],
         'A': [9, 1, 4]}
ROOT = {'F': 5, 'Bb': 10, 'Bbm': 10, 'Gm7': 7, 'Bbm6': 10, 'Dm': 2, 'C': 0, 'C7': 0, 'Bbmaj7': 10, 'Gm': 7, 'A': 9}

P_BOX, P_CEL, P_HARP, P_BASS, P_OOH, P_GLASS = 10, 8, 46, 35, 53, 91
# (P_GLASS: el colchón; era el vidrio frotado, 92, que tarda 0,4 s en sonar y se re-atacaba en cada acorde: cada cambio
# CRECÍA como un sonido al revés — el usuario lo oyó como "acordes al revés que quedan". Ahora Choir Pad, 91: 46 ms)


def pm(s):
    return 12 * (int(s[-1]) + 1) + NN[s[:-1]]


def phrase(line):
    out = []
    for tok in line.split():
        k, r = tok.split(':'); n, d = r.split('/')
        out.append((int(k), int(d), pm(n)))
    return out


def load_v5():
    """{'Mano derecha': [(paso16, dur, nota, vel)], 'Mano izquierda': …, 'Cuerdas': …} (120 ticks = semicorchea)"""
    import mido
    out = {}
    for t in mido.MidiFile(V5).tracks[1:]:
        name = [x.name for x in t if x.type == 'track_name'][0]
        now, on, L = 0, {}, []
        for x in t:
            now += x.time
            if x.type == 'note_on' and x.velocity > 0:
                on[x.note] = (now, x.velocity)
            elif x.type in ('note_off', 'note_on') and x.note in on:
                s, v = on.pop(x.note)
                L.append((s // 120, max(1, round((now + 1 - s) / 120)), x.note, v))
        out[name] = sorted(L)
    return out


PIECE = 12                                                            # sus compases 1-12 (sin el cierre 13-14)
H_PIECE = ["F F", "F Bb", "Bbmaj7 Bbm", "F F", "F Gm7", "Gm7 Bbm6", "F F", "F Bbm6", "Bb Bbm", "F F", "F Bb",
           "Bb Bbm"]                                                  # su armonía (medida en la v5)

# ══ B: EL OTRO LADO ═════════════════════════════════════════════════════════════════════════════════════════════
H_B = ["Dm", "Bb", "Gm", "A", "Dm", "Bb", "Gm7", "C7"]
OOH_B = ["0:A4/16", "0:Bb4/16", "0:G4/16", "0:A4/16", "0:F4/16", "0:F4/16", "0:F4/16", "0:E4/16"]
# el motivo del espejo (la llamada reflejada: raíz, quinta abajo, tercera, raíz) sobre cada acorde, en la 2.ª mitad
BOX_B = ["8:D5/2 10:A4/2 12:F4/2 14:D4/2", "8:D5/2 10:Bb4/2 12:F4/2 14:D4/2", "8:G5/2 10:D5/2 12:Bb4/2 14:G4/2",
         "8:A5/2 10:E5/2 12:C#5/2 14:A4/2", "8:D5/2 10:A4/2 12:F4/2 14:D4/2", "8:D5/2 10:Bb4/2 12:F4/2 14:D4/2",
         "8:G5/2 10:D5/2 12:Bb4/2 14:G4/2", "8:C5/2 10:G4/2 12:E4/2 14:C4/2"]
H_IN = ["F", "F", "Bbm", "C"]
BOX_IN = ["", "", "8:Db5/2 10:Bb4/2 12:F4/4", "0:C5/4 4:G4/4 8:E4/4 12:C4/4"]   # c4: el motivo del espejo, despacio

SECTIONS = [('IN', 4), ('A', PIECE), ('B', 8), ('A2', PIECE)]
NBARS = sum(n for _, n in SECTIONS)
INTRO_BARS = 4


def start(sec):
    b = 0
    for s, n in SECTIONS:
        if s == sec:
            return b
        b += n


def voice(pcs, lo, hi):
    out = []
    for pc in pcs:
        m = lo + (pc - lo) % 12
        while m > hi:
            m -= 12
        out.append(m)
    return sorted(set(out))


def safe(chord, sounding):
    """los tonos del acorde que no forman 2.ª menor / 7.ª mayor / tritono con nada de lo que suena (vacío: calla)"""
    return [pc for pc in TONES[chord] if not any((m - pc) % 12 in (1, 11, 6) for m in sounding)]


def melody_of(rh):
    """la voz de arriba de su mano derecha EN TODO SU REGISTRO, una nota cada vez; el resto de la mano derecha aparte
    (v4 cortaba en Mi4 y lo que su melodía bajaba de ahí — c4-c6 — iba al arpa casi sin oírse: el usuario lo notó)"""
    by = {}
    for n in rh:
        by.setdefault(n[0], []).append(n)
    ks = sorted(by)
    mel = []
    for i, k in enumerate(ks):
        top = max(by[k], key=lambda n: n[2])
        nxt = ks[i + 1] if i + 1 < len(ks) else k + top[1]
        mel.append((k, max(1, min(top[1], nxt - k)), top[2], top[3]))
    tops = {(k, p) for k, d, p, v in mel}
    rest = [n for n in rh if (n[0], n[2]) not in tops]
    return mel, rest


def check(verbose=True):
    """las líneas nuevas (B, intro) contra su acorde: notas fuera del acorde"""
    bad = []
    for name, H, lines in (('B coro', H_B, OOH_B), ('B caja', H_B, BOX_B), ('intro caja', H_IN, BOX_IN)):
        for i, line in enumerate(lines):
            for k, d, m in phrase(line):
                if m % 12 not in TONES[H[i]]:
                    bad.append((name, i + 1, k, m, H[i]))
    if verbose:
        print(f'  notas nuevas fuera de su acorde: {bad or "ninguna"}')
    return bad


STATIC_DB, STATIC_IN = -27.0, 12.0                                   # nivel de la estática (dB bajo la música) · extra en la intro


def vinyl(n, seed=7):
    """ruido de TOCADISCOS: siseo suave (banda 400 Hz-7 kHz, más grave que blanco), crujidos cortos al azar (~9 por
    segundo, amplitudes muy dispares) y algún "pop" más grave de vez en cuando. Determinista (semilla fija)."""
    from scipy.signal import butter, lfilter
    rng = np.random.default_rng(seed)
    b, a = butter(2, [400 / (SR / 2), 7000 / (SR / 2)], 'band')
    hiss = lfilter(b, a, rng.normal(0, 1, n))
    hiss = lfilter([1], [1, -0.6], hiss)                                      # un poco más oscuro
    hiss /= np.sqrt(np.mean(hiss ** 2))
    crack = np.zeros(n)
    k = int(0.0025 * SR); dec = np.exp(-np.arange(k) / (0.0004 * SR))
    for pos in rng.integers(0, n - k, int(n / SR * 9)):
        crack[pos:pos + k] += rng.choice([-1, 1]) * rng.pareto(2.5) * 0.9 * dec * rng.normal(0, 1, k)
    bc, ac = butter(1, 1500 / (SR / 2), 'high')
    crack = lfilter(bc, ac, crack)
    pops = np.zeros(n)
    kp = int(0.012 * SR); decp = np.exp(-np.arange(kp) / (0.003 * SR))
    for pos in rng.integers(0, n - kp, max(1, int(n / SR * 0.35))):
        pops[pos:pos + kp] += rng.choice([-1, 1]) * rng.uniform(1.5, 3.0) * decp * np.sin(np.arange(kp) * 2 * np.pi * 180 / SR)
    return hiss * 0.55 + crack * 1.6 + pops * 0.8


_ATT = {}


def attack(prog, note=64):
    """lo que tarda ese instrumento GM en llegar al 50 % (para adelantarlo y que todo caiga a tiempo)"""
    if prog not in _ATT:
        r = GM.Rec(prog); r.add(0.1, 2.0, note, 80)
        y = np.abs(r.render(int(3 * SR)))
        env = np.convolve(y, np.ones(64) / 64, 'same')
        _ATT[prog] = max(0.0, np.argmax(env > 0.5 * env.max()) / SR - 0.1)
    return _ATT[prog]


def build():
    P = load_v5()
    rh, lh = P['Mano derecha'], P['Mano izquierda']
    mel, rh_rest = melody_of(rh)
    n = int((NBARS * BAR + 10) * SR)
    R = {k: GM.Rec(p) for k, p in (('box', P_BOX), ('cel', P_CEL), ('harp', P_HARP), ('bass', P_BASS),
                                    ('ooh', P_OOH), ('glass', P_GLASS))}
    R['beat'] = GM.Rec(drums=True)
    t = lambda bar, step: (bar * 16 + step) * S16
    sustained = []

    def pad(key, bar, chord, s0, ln, vel, sounding, lo, hi):
        ns = voice(safe(chord, sounding), lo, hi)
        for m in ns:
            R[key].add(t(bar, s0), t(bar, s0 + ln) - 0.02, m, vel)
        sustained.append((ns, sounding))

    def harp_texture(bar, chord, s0, ln, vel, sounding):
        """su textura de mano izquierda en el arpa (raíz al bajo, acorde en corcheas), suave y sin chocar"""
        R['bass'].add(t(bar, s0), t(bar, s0 + ln) - 0.02, 29 + (ROOT[chord] - 29) % 12 + 12, 70)
        for e in range(0, ln, 2):
            for m in voice(safe(chord, sounding), 45, 57):
                R['harp'].add(t(bar, s0 + e), t(bar, s0 + e + 2), m, vel if e % 4 == 0 else vel - 8)

    def heartbeat(bar):
        for s_ in (0, 8):                                                   # lub-dub en el 1 y en el 3
            R['beat'].add(t(bar, s_), t(bar, s_ + 1), 41, 46)
            R['beat'].add(t(bar, s_ + 1), t(bar, s_ + 2), 41, 30)

    # ── INTRO ─────────────────────────────────────────────────────────────────────────────────────────────────
    b0 = start('IN')
    for i, c in enumerate(H_IN):
        line = phrase(BOX_IN[i])
        snd = [m for k, d, m in line]
        if i >= 2:                                                       # el arpa, cuando la música ya ha crecido
            harp_texture(b0 + i, c, 0, 16, 40 if i == 2 else 46, snd)
        pad('glass', b0 + i, c, 0, 16, 50 + 4 * i, snd, 53, 65)
        for k, d, m in line:
            R['box'].add(t(b0 + i, k), t(b0 + i, k + d), m, 72)

    # ── A y A': SU PIEZA (compases 1-12) ──────────────────────────────────────────────────────────────────────
    for sec in ('A', 'A2'):
        b0 = start(sec)
        inside = lambda k: k < PIECE * 16
        # la caja de música = SU MANO DERECHA ENTERA, como la tocó (su melodía va en octavas y a veces la nota de
        # la melodía se sostiene bajo otra más aguda: separar "la de arriba" dejaba la melodía principal en el arpa)
        for k, d, p, v in rh:
            if inside(k):
                R['box'].add(t(b0, k), t(b0, k + d), p, min(112, v + 14))
        if sec == 'A2':
            for k, d, p, v in mel:                                           # la celesta: un brillo encima, flojo
                if inside(k):
                    R['cel'].add(t(b0, k), t(b0, k + d), p + 12, int(v * 0.5))
        for k, d, p, v in lh:
            if not inside(k):
                continue
            if p < 45:                                                       # sus notas graves → bajo
                R['bass'].add(t(b0, k), t(b0, k + max(d, 4)), p + (12 if p < 33 else 0), int(v * 0.8))
            else:                                                            # sus acordes en corcheas → arpa, BAJOS
                R['harp'].add(t(b0, k), t(b0, k + d), p, int(v * 0.42))
        for i in range(PIECE):
            for h, c in enumerate(H_PIECE[i].split()):
                w0, w1 = i * 16 + h * 8, i * 16 + h * 8 + 8
                snd = [p for k, d, p, v in rh + lh if k < w1 and k + d > w0]
                if sec == 'A2' or i >= 6:                                     # el vidrio: donde entraban sus cuerdas
                    pad('glass', b0 + i, c, h * 8, 8, 44 if sec == 'A' else 50, snd, 53, 64)
                if sec == 'A2':
                    pad('ooh', b0 + i, c, h * 8, 8, 40, snd, 50, 60)
            if sec == 'A2':
                heartbeat(b0 + i)

    # ── B: EL OTRO LADO ───────────────────────────────────────────────────────────────────────────────────────
    b0 = start('B')
    for i, c in enumerate(H_B):
        ooh, box = phrase(OOH_B[i]), phrase(BOX_B[i])
        snd = [m for k, d, m in ooh + box]
        harp_texture(b0 + i, c, 0, 16, 40, snd)
        pad('glass', b0 + i, c, 0, 16, 46, snd, 53, 64)
        for k, d, m in ooh:
            R['ooh'].add(t(b0 + i, k), t(b0 + i, k + d) - 0.02, m, 66)
        for k, d, m in box:
            R['box'].add(t(b0 + i, k), t(b0 + i, k + d), m, 70)
        heartbeat(b0 + i)

    clash = sum(1 for ns, snd in sustained for x in ns for m in snd if (m - x) % 12 in (1, 11, 6))
    print(f'  choques de lo sostenido añadido con lo que suena: {clash}')

    # los colchones LIGADOS: una nota que sigue en el acorde siguiente no se vuelve a atacar (cada re-ataque es un
    # "crecer" que suena a revés)
    for key in ('glass', 'ooh'):
        ev = sorted(R[key].ev, key=lambda e: (e[2], e[0]))
        tied = []
        for a, b, m, v in ev:
            if tied and tied[-1][2] == m and a - tied[-1][1] < 0.05:
                tied[-1] = (tied[-1][0], b, m, tied[-1][3])
            else:
                tied.append((a, b, m, v))
        R[key].ev = tied
    # a tiempo: cada capa adelantada lo que tarda su instrumento en sonar
    for k, prog in (('box', P_BOX), ('cel', P_CEL), ('harp', P_HARP), ('bass', P_BASS), ('ooh', P_OOH),
                    ('glass', P_GLASS)):
        adv = attack(prog)
        R[k].ev = [(max(0.0, a - adv), max(0.001, b - adv), m, v) for a, b, m, v in R[k].ev]
    print('  adelantos (ms): ' + ' '.join(f'{k} {1000 * _ATT[p]:.0f}' for k, p in (('caja', P_BOX), ('arpa', P_HARP),
                                                                                  ('coro', P_OOH), ('vidrio', P_GLASS))))
    global EVENTS
    EVENTS = R
    S = {k: GM.cached(r, n) for k, r in R.items()}

    for k in S:
        S[k] = S[k] - np.mean(S[k])

    def rms_on(x):
        x = x[np.abs(x) > 1e-4]
        return np.sqrt(np.mean(x ** 2)) if len(x) else 0
    # mezcla (dB respecto a la caja de música, RMS mientras suena): acompañamiento BAJO
    DB = {'box': -2, 'cel': -10, 'harp': -8, 'bass': -5, 'ooh': -6, 'glass': -6, 'beat': -12}
    r0 = rms_on(S['box'])
    g = {k: (r0 * 10 ** (DB[k] / 20) / rms_on(S[k]) if rms_on(S[k]) > 0 else 0) for k in S}
    L = int(round(NBARS * BAR * SR))
    y = sum(S[k] * g[k] for k in S)
    loop0 = int(round(INTRO_BARS * BAR * SR))
    fi = int(2 * BAR * SR)                                                  # la intro CRECE desde el silencio:
    y[:fi] *= 10 ** (np.linspace(-36, 0, fi) / 20)                          # −36 → 0 dB en dos compases, sin golpe
    # LA ESTÁTICA DE TOCADISCOS (en lugar de los acordes al revés, el usuario): constante y sutil, STATIC_DB por
    # debajo de la música; en la intro empieza STATIC_IN dB más fuerte y baja a su nivel según sube la música
    music_rms = np.sqrt(np.mean(y[loop0:L] ** 2))
    st_ = vinyl(len(y))
    st_ *= music_rms * 10 ** (STATIC_DB / 20) / np.sqrt(np.mean(st_ ** 2))
    env = np.ones(len(y)); ie = int(INTRO_BARS * BAR * SR)
    env[:ie] = 10 ** (np.linspace(STATIC_IN, 0, ie) / 20)
    y = y + st_ * env
    S['static'] = st_ * env; g['static'] = 1.0
    out = y[:L].copy(); tail = y[L:]
    out[loop0:loop0 + len(tail)] += tail                                    # bucle sin costura
    out = F.master(out, LUFS, CEILING)
    tot = sum(np.mean((S[k][:L] * g[k]) ** 2) for k in S)
    print(f'  {L / SR:.1f} s (intro {loop0 / SR:.1f} + bucle {(L - loop0) / SR:.1f}), {F.loudness(out):.1f} LUFS, '
          f'pico {np.abs(out).max():.2f}')
    print('  energía: ' + ' '.join(f'{k} {100 * np.mean((S[k][:L] * g[k]) ** 2) / tot:.0f}%' for k in S))
    db = lambda a: 20 * np.log10(np.sqrt(np.mean(a ** 2)) + 1e-9)
    print('  intro por medio compás (dB): ' + ' '.join(f'{db(out[int(i * BAR / 2 * SR):int((i + 1) * BAR / 2 * SR)]):.0f}'
                                                       for i in range(8)))
    secs, b = [], 0
    for s, nb in SECTIONS:
        secs.append((s, db(out[int(b * BAR * SR):int((b + nb) * BAR * SR)]))); b += nb
    print('  nivel por sección: ' + ' '.join(f'{s} {v:.1f} dB' for s, v in secs))
    print(f'  costura: último compás {db(out[L - int(BAR * SR):L]):.1f} dB · primero del bucle '
          f'{db(out[loop0:loop0 + int(BAR * SR)]):.1f} dB')
    return out, loop0


def enc(x, path):
    wav = path[:-4] + '.wav'
    F.write_wav(wav, np.stack([x, x], 1))
    os.system(f'ffmpeg -v quiet -y -i "{wav}" -c:a libvorbis -q:a 6 "{path}"')
    os.remove(wav)
    print('  ' + path)


EVENTS = {}


def write_mid(path):
    """el arreglo como MIDI (una pista por instrumento, a 70 BPM; los tiempos ya llevan su adelanto de ataque)"""
    import mido
    progs = {'box': P_BOX, 'cel': P_CEL, 'harp': P_HARP, 'bass': P_BASS, 'ooh': P_OOH, 'glass': P_GLASS}
    mf = mido.MidiFile(type=1, ticks_per_beat=480)
    t0 = mido.MidiTrack(); mf.tracks.append(t0)
    t0 += [mido.MetaMessage('set_tempo', tempo=mido.bpm2tempo(BPM)), mido.MetaMessage('key_signature', key='F')]
    tick = lambda s_: int(round(s_ * BPM / 60 * 480))
    for ch, (k, rec) in enumerate(EVENTS.items()):
        c = 9 if k == 'beat' else min(ch, 8)
        tr = mido.MidiTrack(); mf.tracks.append(tr)
        tr.append(mido.MetaMessage('track_name', name=k))
        if k != 'beat':
            tr.append(mido.Message('program_change', channel=c, program=progs[k]))
        ev = []
        for a, b, m, v in rec.ev:
            ev += [(tick(b), 0, m, 0), (tick(a), 1, m, v)]
        t = 0
        for tt, on, m, v in sorted(ev):
            tr.append(mido.Message('note_on' if on else 'note_off', channel=c, note=m, velocity=v if on else 0,
                                   time=max(0, tt - t))); t = max(t, tt)
    mf.save(path)
    print('  ' + path)


if __name__ == '__main__':
    check()
    if len(sys.argv) > 1 and sys.argv[1] == 'check':
        sys.exit()
    y, loop0 = build()
    if os.environ.get('INSTALL'):                                            # INSTALL=1 → assets/music + tools/music/mid
        base = F.out(NAME, 'ogg')[:-4]
        k = int(0.006 * SR)
        a = y[:loop0].copy(); a[-k:] *= np.linspace(1, 0, k)
        enc(a, base + '_intro.ogg')
        enc(y[loop0:], base + '_loop.ogg')
        write_mid(F.out(NAME, 'mid'))
        sys.exit()
    base = os.path.join(PRUEBAS, NAME)
    k = int(0.006 * SR)
    a = y[:loop0].copy(); a[-k:] *= np.linspace(1, 0, k)
    enc(a, base + '_intro.ogg')
    enc(y[loop0:], base + '_loop.ogg')
    enc(np.concatenate([y[:loop0], y[loop0:], y[loop0:loop0 + int(40 * SR)]]), base + '_previa.ogg')
