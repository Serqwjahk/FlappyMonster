#!/usr/bin/env python3
# tools/music/tema_him.py — tema RELAJADO hecho con la pieza que tocó el usuario (~/Descargas/him.m4a), sobre su
# transcripción APROBADA (v5, tools/music/transcribir.py: "ya suena bien", 2026-12-17). PREVIAS: no toca assets/ ni el
# index.json. Se comprueba con números: NO SE HA ESCUCHADO.
#
# LA REGLA: la pieza del usuario va TAL CUAL la tocó (sus dos manos, nota a nota, con sus velocidades); solo cambian
# los instrumentos y se le da forma de pista. Lo que se añade sale de SU armonía y se comprueba contra SUS notas.
#   · su mano DERECHA (melodía, su octava y las díadas Si♭3-Re4 / Si♭3-Re♭4) → VIBRÁFONO (la variante B que eligió);
#   · su mano IZQUIERDA (Fa2 + acordes en corcheas) → piano;
#   · sus CUERDAS (entran en su c7, crecen al final) → cuerdas GM (48: las lentas, 49, llegaban 0,3 s tarde);
#   · la MELODÍA sola (la voz de arriba de su mano derecha, de Mi4 hacia arriba) → la FLAUTA en la repetición.
#
# v2 → v3 (el usuario: "suena algo raro y descoordinado"; ahora con la transcripción v5): ya no hay una melodía
# re-escrita a mano ni acordes adivinados encima — sus manos van tal cual; sin eco (emborronaba el ritmo); las voces
# añadidas sostenidas quitan en cada medio compás el tono que choque (2.ª menor / 7.ª mayor / tritono) con CUALQUIER
# nota suya de ese momento; la sección nueva usa SU textura (bajo + corcheas de acorde) y sus dos motivos.
#
# FORMA (70 BPM; compás 3,43 s = 151 200 muestras):
#   INTRO 4   Fa | Si♭ | Si♭m | Fa (su cadencia plagal): cuerdas, piano en su textura, la llamada (Do-Fa-La-Do) en el
#             vibráfono y su respuesta.
#   A 14      SU PIEZA: compases 1-14 de la v5 (vibráfono + piano + sus cuerdas desde el c7).
#   B 8       DESARROLLO (nuevo): Rem | Si♭ | Fa | Do | Rem | Si♭ | Solm7 | Do7 — melodía de flauta hecha con sus dos
#             motivos (la bordadura Mi-Fa-Mi-Fa y la bajada por el acorde Fa5-Mi5-Do5-La4), piano en su textura,
#             cuerdas, entra una batería de escobillas muy suave. Do7 lleva de vuelta a Fa.
#   A' 14     SU PIEZA otra vez, más llena: la flauta canta su melodía, el vibráfono toca su mano derecha más suave,
#             cuerdas todo el rato, batería.
#   = 4 + 36 compases: 13,7 s de intro + bucle de 123,4 s (el final de A' — su acorde de Fa que se apaga — vuelve a A).
#
#   ~/.venvs/fm-music/bin/python tools/music/tema_him.py          → FlappyMonster_pruebas/musica/him/tema_B3_*.ogg
#   ... tema_him.py check                                           → solo los números de la melodía de B
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import famicom as F
from famicom import SR
import gm as GM

PRUEBAS = os.path.expanduser('~/FlappyMonster_pruebas/musica/him')
V5 = os.path.join(PRUEBAS, 'v5', 'him_transcripcion_v5.mid')
BPM, LUFS, CEILING = 70, -12.0, 0.70
S16 = 60 / BPM / 4
BAR = 16 * S16
NAME = 'tema_B3_vibrafono'

NN = {'C': 0, 'C#': 1, 'Db': 1, 'D': 2, 'Eb': 3, 'E': 4, 'F': 5, 'F#': 6, 'G': 7, 'Ab': 8, 'A': 9, 'Bb': 10, 'B': 11}
TONES = {'F': [5, 9, 0], 'Bb': [10, 2, 5], 'Bbm': [10, 1, 5], 'Gm7': [7, 10, 2, 5], 'Bbm6': [10, 1, 5, 7],
         'Dm': [2, 5, 9], 'C': [0, 4, 7], 'C7': [0, 4, 7, 10], 'Bbmaj7': [10, 2, 5, 9]}
ROOT = {'F': 5, 'Bb': 10, 'Bbm': 10, 'Gm7': 7, 'Bbm6': 10, 'Dm': 2, 'C': 0, 'C7': 0, 'Bbmaj7': 10}


def pm(s):
    return 12 * (int(s[-1]) + 1) + NN[s[:-1]]


def phrase(line):
    out = []
    for tok in line.split():
        k, r = tok.split(':'); n, d = r.split('/')
        out.append((int(k), int(d), pm(n)))
    return out


# ══ SU PIEZA (v5) ════════════════════════════════════════════════════════════════════════════════════════════════
def load_v5():
    """{'Mano derecha': [(paso16, dur, nota, vel)], 'Mano izquierda': …, 'Cuerdas': …} (120 ticks = semicorchea)"""
    import mido
    m = mido.MidiFile(V5)
    out = {}
    for t in m.tracks[1:]:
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


PIECE_BARS = 14
H_PIECE = ["F F", "F Bb", "Bbmaj7 Bbm", "F F", "F Gm7", "Gm7 Bbm6", "F F", "F Bbm6", "Bb Bbm", "F F", "F Bb",
           "Bb Bbm", "F F", "F F"]                                   # su armonía (medida en la v5, para lo añadido)

# ══ B: EL DESARROLLO ════════════════════════════════════════════════════════════════════════════════════════════
# 1-2 su bajada por el acorde, más lenta; 3 su bordadura Mi-Fa-Mi-Fa (sobre su Fa); 4 se posa en la dominante;
# 5-6 lo mismo una tercera arriba con su bajada Fa5-Mi5-Re5; 7-8 baja por Solm7 y Do7 hasta Sol (lleva al Fa de A').
MEL_B = ["0:A4/3 3:G4/1 4:A4/2 6:D5/4 10:C5/2 12:Bb4/1 13:A4/3",
         "0:Bb4/4 4:D5/2 6:C5/2 8:Bb4/4 12:F4/4",
         "0:E4/1 1:F4/1 2:E4/1 3:F4/1 4:A4/4 8:C5/4 12:A4/4",
         "0:G4/4 4:E4/2 6:F4/2 8:G4/8",
         "0:D5/3 3:C5/1 4:D5/2 6:F5/4 10:E5/2 12:D5/4",
         "0:D5/4 4:C5/2 6:Bb4/2 8:D5/4 12:F5/4",
         "0:F5/2 2:E5/2 4:D5/4 8:Bb4/4 12:G4/4",
         "0:C5/4 4:Bb4/2 6:A4/2 8:G4/8"]
H_B = ["Dm Dm", "Bb Bb", "F F", "C C", "Dm Dm", "Bb Bb", "Gm7 Gm7", "C7 C7"]
H_IN = ["F F", "Bb Bb", "Bbm Bbm", "F F"]
VIB_IN = ["0:C5/2 2:F5/2 4:A5/2 6:C6/10", "0:D5/4 4:F5/4 8:Bb5/8", "0:Db5/4 4:F5/4 8:Bb4/8", "0:A4/4 4:C5/4 8:F5/8"]

SECTIONS = [('IN', 4), ('A', PIECE_BARS), ('B', 8), ('A2', PIECE_BARS)]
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
    """los tonos del acorde que no forman 2.ª menor / 7.ª mayor / tritono con ninguna nota que suene"""
    return [pc for pc in TONES[chord] if not any((m - pc) % 12 in (1, 11, 6) for m in sounding)]   # (vacío: calla)


def lh_texture(bar, chord, s0, ln, add, vel=1.0):
    """la textura de SU mano izquierda: la raíz grave en el tiempo y el acorde en corcheas (La2-Fa3)"""
    r = 29 + (ROOT[chord] - 29) % 12                                      # Fa1..Mi2
    if r < 33: r += 12
    add(bar, s0, ln, r, int(62 * vel))
    tri = voice(TONES[chord][:3], 45, 55)
    for e in range(0, ln, 2):
        for m in tri:
            add(bar, s0 + e, 1, m, int((50 if e % 4 == 0 else 42) * vel))


def melody_of(rh):
    """la voz de arriba de su mano derecha (desde Mi4), una nota cada vez"""
    by = {}
    for k, d, p, v in rh:
        if p >= 64:
            by.setdefault(k, []).append((p, d, v))
    ks = sorted(by)
    out = []
    for i, k in enumerate(ks):
        p, d, v = max(by[k])
        nxt = ks[i + 1] if i + 1 < len(ks) else k + d
        out.append((k, max(1, min(d, nxt - k)), p, v))
    return out


def check_b(verbose=True):
    """la melodía de B: notas fuera del acorde que no llegan y salen por grado, o largas"""
    seq = []
    for i, line in enumerate(MEL_B):
        h = H_B[i].split()
        for k, d, m in phrase(line):
            seq.append((i * 16 + k, d, m, h[k // 8]))
    bad = []
    for j, (k, d, m, c) in enumerate(seq):
        if m % 12 in TONES[c]:
            continue
        prev = seq[j - 1][2] if j else None
        nxt = seq[j + 1][2] if j + 1 < len(seq) else None
        if not (prev is not None and abs(m - prev) <= 2 and nxt is not None and abs(m - nxt) <= 2) or d >= 3:
            bad.append((k // 16 + 1, k % 16, m, c))
    if verbose:
        ct = sum(1 for k, d, m, c in seq if m % 12 in TONES[c])
        print(f'  B: {len(seq)} notas, del acorde {100 * ct // len(seq)} %, sueltas fuera del acorde: {bad or "ninguna"}')
    return bad


def build():
    P = load_v5()
    rh, lh, st = P['Mano derecha'], P['Mano izquierda'], P['Cuerdas']
    mel = melody_of(rh)
    n = int((NBARS * BAR + 8) * SR)
    vib, flute, piano, strings, kit = GM.Rec(11), GM.Rec(73), GM.Rec(0), GM.Rec(48), GM.Rec(drums=True)
    t = lambda bar, step: (bar * 16 + step) * S16
    sustained = []                                                          # (bar, s0, ln, notas, lo que suena)
    add_p = lambda bar, s0, ln, m, v: piano.add(t(bar, s0), t(bar, s0 + ln) - 0.004, m, v)

    def pad(bar, chord, s0, ln, vel, sounding, lo=53, hi=65):
        ns = voice(safe(chord, sounding), lo, hi)
        for m in ns:
            strings.add(t(bar, s0), t(bar, s0 + ln) - 0.01, m, vel)
        sustained.append((bar, s0, ln, ns, sounding))

    # INTRO
    b0 = start('IN')
    for i in range(4):
        for h, c in enumerate(H_IN[i].split()):
            lh_texture(b0 + i, c, h * 8, 8, add_p, 0.9 if i else 0.75)
            vn = [m for k, d, m in phrase(VIB_IN[i]) if k < h * 8 + 8 and k + d > h * 8]
            pad(b0 + i, c, h * 8, 8, 46, vn)
        for k, d, m in phrase(VIB_IN[i]):
            vib.add(t(b0 + i, k), t(b0 + i, k + d), m, 70)

    # A y A': SU PIEZA
    for sec in ('A', 'A2'):
        b0 = start(sec)
        for k, d, p, v in rh:
            if k < PIECE_BARS * 16:
                vib.add(t(b0, k), t(b0, k + d), p, v if sec == 'A' else int(v * 0.72))
        for k, d, p, v in lh:
            if k < PIECE_BARS * 16:
                piano.add(t(b0, k), t(b0, k + d), p, int(v * 0.85))
        # cuerdas: en A donde las tocó él (desde su c7, con su dinámica), en A' todo el rato; siempre DEBAJO de la
        # melodía y sin el tono que choque con lo que suena
        vel_st = {k // 8: v for k, d, p, v in st}
        for i in range(PIECE_BARS):
            for h, c in enumerate(H_PIECE[i].split()):
                w0, w1 = i * 16 + h * 8, i * 16 + h * 8 + 8
                if sec == 'A' and w0 // 8 not in vel_st:
                    continue
                sounding = [p for k, d, p, v in rh + lh if k < w1 and k + d > w0]
                pad(b0 + i, c, h * 8, 8, vel_st.get(w0 // 8, 52) if sec == 'A' else 52, sounding)
        if sec == 'A2':
            for k, d, p, v in mel:
                if k < PIECE_BARS * 16:
                    flute.add(t(b0, k), t(b0, k + d), p, min(110, v + 10))

    # B: EL DESARROLLO
    b0 = start('B')
    for i in range(8):
        notes = phrase(MEL_B[i])
        for h, c in enumerate(H_B[i].split()):
            lh_texture(b0 + i, c, h * 8, 8, add_p, 0.95)
            pad(b0 + i, c, h * 8, 8, 50, [m for k, d, m in notes if k < h * 8 + 8 and k + d > h * 8], lo=55, hi=67)
        for k, d, m in notes:
            flute.add(t(b0 + i, k), t(b0 + i, k + d), m, 92)

    # batería de escobillas (B y A'): bombo suave en 1 y 3, aro en 2 y 4, charles y maracas muy flojos
    for sec in ('B', 'A2'):
        for i in range(8 if sec == 'B' else PIECE_BARS - 1):
            bar = start(sec) + i
            for s_ in (0, 8):
                kit.add(t(bar, s_), t(bar, s_ + 1), 36, 52)
            for s_ in (4, 12):
                kit.add(t(bar, s_), t(bar, s_ + 1), 37, 42)
            for s_ in range(0, 16, 2):
                kit.add(t(bar, s_), t(bar, s_ + 1), 42, 24 if s_ % 4 else 30)
                kit.add(t(bar, s_), t(bar, s_ + 1), 70, 22)
    kit.add(t(start('B'), 0), t(start('B'), 6), 81, 40)                     # la campanita al entrar en B

    clash = sum(1 for bar, s0, ln, ns, snd in sustained for x in ns for m in snd if (m - x) % 12 in (1, 11, 6))
    print(f'  choques de las cuerdas añadidas con las notas que suenan: {clash}')

    # A TIEMPO: cada capa se adelanta lo que tarda su instrumento en llegar al 50 % (medido: piano 6 ms, vibráfono
    # 13, flauta 41, cuerdas 92; las cuerdas LENTAS de la v2 tardaban 289 ms: los acordes llegaban tarde)
    for rec, adv in ((vib, 0.007), (flute, 0.035), (strings, 0.085)):
        rec.ev = [(max(0.0, a - adv), max(0.001, b - adv), m, v) for a, b, m, v in rec.ev]
    S = {k: GM.cached(r, n) for k, r in (('vib', vib), ('flute', flute), ('piano', piano), ('strings', strings),
                                         ('kit', kit))}
    for k in S:
        S[k] = S[k] - np.mean(S[k])

    def rms_on(x):
        x = x[np.abs(x) > 1e-4]
        return np.sqrt(np.mean(x ** 2)) if len(x) else 0
    DB = {'vib': -1, 'piano': 0, 'strings': -5, 'flute': -6, 'kit': -11}
    r0 = rms_on(S['vib'])
    g = {k: (r0 * 10 ** (DB[k] / 20) / rms_on(S[k]) if rms_on(S[k]) > 0 else 0) for k in S}
    L = int(round(NBARS * BAR * SR))
    y = sum(S[k] * g[k] for k in S)
    loop0 = int(round(INTRO_BARS * BAR * SR))
    out = y[:L].copy(); tail = y[L:]
    out[loop0:loop0 + len(tail)] += tail                                    # bucle sin costura
    out = F.master(out, LUFS, CEILING)
    tot = sum(np.mean((S[k][:L] * g[k]) ** 2) for k in S)
    print(f'  {L / SR:.1f} s (intro {loop0 / SR:.1f} + bucle {(L - loop0) / SR:.1f}), {F.loudness(out):.1f} LUFS, '
          f'pico {np.abs(out).max():.2f}')
    print('  energía: ' + ' '.join(f'{k} {100 * np.mean((S[k][:L] * g[k]) ** 2) / tot:.0f}%' for k in S))
    secs, b = [], 0
    for s, nb in SECTIONS:
        a_, z_ = int(b * BAR * SR), int((b + nb) * BAR * SR)
        secs.append((s, 20 * np.log10(np.sqrt(np.mean(out[a_:z_] ** 2)) + 1e-9))); b += nb
    m_ = np.mean([v for _, v in secs])
    print('  nivel por sección: ' + ' '.join(f'{s} {v - m_:+.1f} dB' for s, v in secs))
    return out, loop0


def enc(x, path):
    wav = path[:-4] + '.wav'
    F.write_wav(wav, np.stack([x, x], 1))
    os.system(f'ffmpeg -v quiet -y -i "{wav}" -c:a libvorbis -q:a 6 "{path}"')
    os.remove(wav)
    print('  ' + path)


if __name__ == '__main__':
    check_b()
    if len(sys.argv) > 1 and sys.argv[1] == 'check':
        sys.exit()
    y, loop0 = build()
    base = os.path.join(PRUEBAS, NAME)
    k = int(0.006 * SR)
    a = y[:loop0].copy(); a[-k:] *= np.linspace(1, 0, k)
    enc(a, base + '_intro.ogg')
    enc(y[loop0:], base + '_loop.ogg')
    enc(np.concatenate([y[:loop0], y[loop0:], y[loop0:loop0 + int(30 * SR)]]), base + '_previa.ogg')
