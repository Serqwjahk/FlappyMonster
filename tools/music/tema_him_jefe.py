#!/usr/bin/env python3
# tools/music/tema_him_jefe.py — "LA MENTE DEL ESPEJO", versión TENSA para la pelea con El Reflejo (el usuario,
# 2026-12-17: "haz una versión de la música más tensa para la pelea"; el jefe: src/world/entities/types/bosses/
# mirror_mind.lua, que hoy suena con `mente_espejo`). PREVIAS: no toca assets/ ni el index.json. NO SE HA ESCUCHADO.
#
# LA MISMA MÚSICA, MÁS TENSA: la mano derecha del usuario en la caja de música (su melodía, su octava y sus díadas, tal
# cual — la v5 ya es el tema invertido: no se toca —), sus acordes, el puente en Re menor con el motivo del Espejo y la
# estática de tocadiscos. Lo que sube la tensión SIN DISONANCIAS (todo lo sostenido o repetido que se añade sale de su
# armonía y quita el tono que choque con lo que suena, como en tema_him.py):
#   · un PULSO que no para: pizzicato en corcheas sobre la raíz (y la quinta en el puente), el latido doble en cada
#     tiempo, un charles que hace tic-tac en semicorcheas;
#   · CUERDAS EN TRÉMOLO (GM 44) en lugar del colchón quieto, más graves; TIMBALES que redoblan al final de cada frase
#     de tres compases y crecen antes de volver a empezar;
#   · el MOTIVO DEL ESPEJO (la llamada al revés) en los chelos, bajando, en el puente; metales graves sostenidos.
# FORMA (intro corta, como las de los jefes): INTRO 2 (estática que crece, timbal y el motivo del Espejo) · A 12 (su
# pieza con el pulso) · B 8 (EL TEMA DEL HÉROE de la pelea del Espejo original, en Re menor) · A' 12 (todo) → vuelve a A.
#
# VARIANTES (misma forma y notas):
#   A "latido"   70 BPM, como el tema: la tensión es el pulso y el trémolo
#   B "cristal"  84 BPM, más deprisa: además, la CELESTA en semicorcheas por las notas del acorde (cristal que va a
#                romperse) y GOLPES de metal cortos en cada cambio de acorde en A'
#   C "espejo"   la A (70 BPM, SIN subir el tempo) con la instrumentación de la pelea del Espejo original
#                (tools/music/mirror_boss.py; el usuario, 2026-12-17): su BAJO SLAP, su BATERÍA DPCM (caja en 2 y 4,
#                charles de ruido, timbales al cerrar cada frase, platillos al entrar las secciones, la subida de ruido
#                antes de volver), su ARPEGIO de pulso fino y su SIERRA VRC6. Fuera el bajo y la batería GM de la A.
#                En el TEMA DEL HÉROE, como allí: galope (corchea con puntillo + semicorchea), golpes de quinta y la
#                sierra una octava abajo. En SU PIEZA, al paso de sus corcheas rectas (2.ª ronda: el galope "no combinaba
#                para nada" con ella): bajo en corcheas, bombo recto, sin golpes de quinta, la sierra al unísono.
#
#   ~/.venvs/fm-music/bin/python tools/music/tema_him_jefe.py [A B]   → FlappyMonster_pruebas/musica/him/jefe_<v>_*.ogg
#   INSTALL=1 … tema_him_jefe.py → assets/music/bosses/mente_espejo_jefe_intro|_loop.ogg + tools/music/mid/mente_espejo_jefe.mid
#                                   (la A "latido" con el tema del héroe: la eligió el usuario, 2026-12-17)
#   (los stems chip de la C no van al MIDI: el MIDI es el del arreglo GM)
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import famicom as F
from famicom import SR
import gm as GM
import tema_him as TH
import tentacle_nes as TN
import slap as SL
import worlds_nes as W
import mirror_boss as MB

PRUEBAS = TH.PRUEBAS
VNAME = {'A': 'latido', 'B': 'cristal', 'C': 'espejo'}
BPM_OF = {'A': 70, 'B': 84, 'C': 70}
LUFS, CEILING = -11.5, 0.72

P_BOX, P_CEL, P_PIZZ, P_TREM, P_CELLO, P_BRASS, P_LOWBR, P_BASS = 10, 8, 45, 44, 42, 61, 58, 35
SECTIONS = [('IN', 2), ('A', TH.PIECE), ('B', 8), ('A2', TH.PIECE)]

# B = "EL TEMA DEL HÉROE" (el usuario: en lugar del puente propio, el motivo de "level" que lleva la pelea del Espejo
# original — tools/music/mirror_boss.py, T_F / CH_F: la muestra de la antigua música de nivel —). Allí va en Fa# menor y
# 12/8 (Sim · Do# · Fa#m · Fa#m | Sim · Do# · Re · Mi); aquí, en RE MENOR (el relativo de su Fa mayor: una cuarta mayor
# abajo) y en 4/4 con su 3+3+2 de vuelta (el de la música de nivel): Solm · La · Rem · Rem | Solm · La · Si♭ · Do — el
# Do final lleva a su Fa (la vuelta a A es V → I). Una nota tocada: el compás 6 sube Do → Do# (sobre su La, la sensible
# de Re menor armónico, como allí), para no chocar con el acorde.
HERO = ["0:F5/8 8:D5/8",
        "0:A5/3 3:G5/3 6:F5/2 8:E5/3 11:F5/3 14:G5/2",
        "0:A4/3 3:C5/3 6:F5/2 8:E5/4 12:C5/2 14:D5/2",
        "0:A4/12",
        "0:Bb4/5 5:Bb4/1 6:C5/2 8:D5/3 11:C5/3 14:Bb4/2",
        "0:C#5/5 5:C#5/1 6:D5/2 8:E5/3 11:D5/3 14:C#5/2",
        "0:D5/8 8:Bb4/8",
        "0:F5/4 4:E5/4 8:F5/4 12:G5/4"]
H_HERO = ['Gm7', 'A7', 'Dm7', 'Dm', 'Gm', 'A7', 'Bb', 'C']        # (las séptimas que la melodía dibuja: su Fa sobre Solm…)
TH.TONES.setdefault('A7', [9, 1, 4, 7]); TH.ROOT.setdefault('A7', 9)
TH.TONES.setdefault('Dm7', [2, 5, 9, 0]); TH.ROOT.setdefault('Dm7', 2)
HERO_PULSE = (0, 3, 6, 8, 11, 14)                     # el pizzicato del puente, en el 3+3+2 del tema
INTRO_BARS = 2


def build(v):
    BPM = BPM_OF[v]
    S16 = 60 / BPM / 4
    BAR = 16 * S16
    NB = sum(n for _, n in SECTIONS)
    starts, b = {}, 0
    for s, nn in SECTIONS:
        starts[s] = b; b += nn
    t = lambda bar, step: (bar * 16 + step) * S16
    P = TH.load_v5()
    rh, lh = P['Mano derecha'], P['Mano izquierda']
    mel, _ = TH.melody_of(rh)
    n = int((NB * BAR + 8) * SR)
    R = {k: GM.Rec(p) for k, p in (('box', P_BOX), ('cel', P_CEL), ('pizz', P_PIZZ), ('trem', P_TREM),
                                    ('cello', P_CELLO), ('brass', P_BRASS), ('lowbr', P_LOWBR), ('bass', P_BASS))}
    R['kit'] = GM.Rec(drums=True)
    clashes = []
    chip = v == 'C'                       # (la C: el bajo y la batería son los chip de la pelea original, ver chip_layers)

    def sustain(key, bar, chord, s0, ln, vel, sounding, lo, hi):
        ns = TH.voice(TH.safe(chord, sounding), lo, hi)
        for m in ns:
            R[key].add(t(bar, s0), t(bar, s0 + ln) - 0.02, m, vel)
        clashes.extend(1 for x in ns for m in sounding if (m - x) % 12 in (1, 11, 6))

    def pulse(bar, chord, s0, ln, vel, fifth=False):
        """el pulso: pizzicato en corcheas (la raíz; en el puente, raíz y quinta) y el bajo largo debajo"""
        r = 40 + (TH.ROOT[chord] - 40) % 12                                   # Mi2..Re#3
        if not chip: R['bass'].add(t(bar, s0), t(bar, s0 + ln) - 0.02, r - 12, 74)
        for e in range(0, ln, 2):
            m = r + 7 if (fifth and (e // 2) % 2 == 1) else r
            R['pizz'].add(t(bar, s0 + e), t(bar, s0 + e + 1), m, vel if e % 4 == 0 else vel - 10)

    def drums(bar, last_of_phrase, strong):
        if chip: return
        K = R['kit']
        for beat in range(4):
            s = beat * 4
            K.add(t(bar, s), t(bar, s + 1), 36, 70 if beat % 2 == 0 else 52)            # el latido…
            K.add(t(bar, s + 1), t(bar, s + 2), 36, 40 if beat % 2 == 0 else 30)        # …doble (lub-dub)
        for s in range(16):
            K.add(t(bar, s), t(bar, s + 1), 42, (34 if s % 4 == 0 else 22) + (6 if strong else 0))   # tic-tac
        if strong:
            K.add(t(bar, 12), t(bar, 13), 37, 46)                                       # aro en el 4
        if last_of_phrase:                                                              # timbales que redoblan
            for s in range(8, 16):
                K.add(t(bar, s), t(bar, s + 1), 41 if s < 12 else 43, 40 + (s - 8) * 6)

    # ── INTRO: estática que crece (la pone el final), timbal grave y el motivo del Espejo en los chelos ──
    b0 = starts['IN']
    for i in range(2):
        if chip: continue
        R['bass'].add(t(b0 + i, 0), t(b0 + i, 16) - 0.02, 36, 70)                        # Do2 (pedal: la dominante, con el motivo encima)
        for s in range(0, 16, 1 if i == 1 else 2):
            R['kit'].add(t(b0 + i, s), t(b0 + i, s + 1), 41, 30 + s * 3 + i * 20)        # redoble que crece
    for k, d, m in TH.phrase("0:C4/4 4:G3/4 8:E3/4 12:C3/4"):                          # el motivo, despacio (Do7)
        R['cello'].add(t(b0 + 1, k), t(b0 + 1, k + d) - 0.02, m, 84)
    R['trem'].add(t(b0 + 1, 0), t(b0 + 1, 16) - 0.02, 52, 50)                            # (Mi3: la sensible de Fa)
    R['trem'].add(t(b0 + 1, 0), t(b0 + 1, 16) - 0.02, 55, 50)                            # (Sol3)

    # ── A y A': SU PIEZA con el pulso ──
    for sec in ('A', 'A2'):
        b0 = starts[sec]
        full = sec == 'A2'
        for k, d, p, vel in rh:
            if k < TH.PIECE * 16:
                R['box'].add(t(b0, k), t(b0, k + d), p, min(112, vel + 16))
        if full:
            for k, d, p, vel in mel:
                if k < TH.PIECE * 16: R['cel'].add(t(b0, k), t(b0, k + d), p + 12, int(vel * 0.5))
        for i in range(TH.PIECE):
            halves = TH.H_PIECE[i].split()
            for h, c in enumerate(halves):
                w0, w1 = i * 16 + h * 8, i * 16 + h * 8 + 8
                snd = [p for k, d, p, vv in rh + lh if k < w1 and k + d > w0]
                pulse(b0 + i, c, h * 8, 8, 70 if full else 62)
                sustain('trem', b0 + i, c, h * 8, 8, 52 if full else 44, snd, 45, 57)
                if v == 'B':                                                  # la celesta: cristal que va a romperse
                    tones = TH.voice(TH.safe(c, snd), 76, 88)
                    for s in range(8):
                        if tones: R['cel'].add(t(b0 + i, h * 8 + s), t(b0 + i, h * 8 + s + 1), tones[s % len(tones)], 30 if full else 24)
                    if full and (h == 0 or halves[0] != halves[1]):           # golpe de metal en cada cambio
                        for m in TH.voice(TH.safe(c, snd), 50, 62):
                            R['brass'].add(t(b0 + i, h * 8), t(b0 + i, h * 8 + 2), m, 72)
            drums(b0 + i, i % 3 == 2, full)

    # ── B: EL TEMA DEL HÉROE — caja de música con los chelos una octava abajo, metales graves, el pulso en 3+3+2 ──
    b0 = starts['B']
    for i, c in enumerate(H_HERO):
        notes = TH.phrase(HERO[i])
        snd = [m for k, d, m in notes]
        r = 40 + (TH.ROOT[c] - 40) % 12
        if not chip: R['bass'].add(t(b0 + i, 0), t(b0 + i, 16) - 0.02, r - 12, 76)
        for k2, e in enumerate(HERO_PULSE):
            R['pizz'].add(t(b0 + i, e), t(b0 + i, e + 1), r + (7 if k2 % 3 == 1 else 0), 72 if k2 in (0, 3) else 60)
        sustain('lowbr', b0 + i, c, 0, 16, 58, snd, 41, 53)
        sustain('trem', b0 + i, c, 0, 16, 50, snd, 50, 62)
        for k, d, m in notes:
            R['box'].add(t(b0 + i, k), t(b0 + i, k + d), m, 90)
            if not chip: R['cello'].add(t(b0 + i, k), t(b0 + i, k + d) - 0.02, m - 12, 70)   # (en la C, la sierra)
        drums(b0 + i, i in (3, 7), True)
        if i >= 6 and not chip:                                                            # redoble hacia la vuelta (Do → su Fa)
            for st in range(0, 16):
                R['kit'].add(t(b0 + i, st), t(b0 + i, st + 1), 41, 30 + (i - 6) * 16 + st * 2)

    for k, prog in (('box', P_BOX), ('cel', P_CEL), ('pizz', P_PIZZ), ('trem', P_TREM), ('cello', P_CELLO),
                    ('brass', P_BRASS), ('lowbr', P_LOWBR), ('bass', P_BASS)):
        adv = TH.attack(prog)
        R[k].ev = [(max(0.0, a - adv), max(0.001, b - adv), m, vv) for a, b, m, vv in R[k].ev]
    global EVENTS
    EVENTS = (R, BPM)
    S = {k: GM.cached(r, n) for k, r in R.items() if r.ev}
    for k in S: S[k] = S[k] - np.mean(S[k])
    if chip:
        S.update(chip_layers(t, starts, BAR, S16, n, mel, rh, lh, clashes))

    print(f'  {v}: choques de lo añadido con lo que suena: {len(clashes)}')

    def rms_on(x):
        x = x[np.abs(x) > 1e-4]
        return np.sqrt(np.mean(x ** 2)) if len(x) else 0
    DB = {'box': -1, 'cel': -9, 'pizz': -6, 'trem': -7, 'cello': -5, 'brass': -6, 'lowbr': -8, 'bass': -6, 'kit': -8}
    if chip:                                                   # (la C: el pizzicato y el trémolo ceden sitio al galope)
        DB.update({'pizz': -10, 'trem': -9, 'lead': -6, 'dbl': -13, 'stabs': -11, 'arp': -15, 'slap': -3,
                   'kick': -3, 'snare': -6, 'hat': -17, 'toms': -10, 'crash': -15})
    r0 = rms_on(S['box'])
    g = {k: (r0 * 10 ** (DB[k] / 20) / rms_on(S[k]) if rms_on(S[k]) > 0 else 0) for k in S}
    L = int(round(NB * BAR * SR))
    y = sum(S[k] * g[k] for k in S)
    loop0 = int(round(INTRO_BARS * BAR * SR))
    # la intro CRECE desde la estática: la música entra en un compás y medio; la estática, fuerte al principio
    fi = int(1.5 * BAR * SR)
    y[:fi] *= 10 ** (np.linspace(-30, 0, fi) / 20)
    st_ = TH.vinyl(len(y))
    st_ *= np.sqrt(np.mean(y[loop0:L] ** 2)) * 10 ** (-24 / 20) / np.sqrt(np.mean(st_ ** 2))
    env = np.ones(len(y)); env[:loop0] = 10 ** (np.linspace(14, 0, loop0) / 20)
    y = y + st_ * env
    out = y[:L].copy(); tail = y[L:]
    out[loop0:loop0 + len(tail)] += tail
    out = F.master(out, LUFS, CEILING)
    tot = sum(np.mean((S[k][:L] * g[k]) ** 2) for k in S)
    db = lambda a: 20 * np.log10(np.sqrt(np.mean(a ** 2)) + 1e-9)
    print(f'  {v}: {BPM} BPM, {L / SR:.1f} s (intro {loop0 / SR:.1f} + bucle {(L - loop0) / SR:.1f}), {F.loudness(out):.1f} LUFS, pico {np.abs(out).max():.2f}')
    print('  energía: ' + ' '.join(f'{k} {100 * np.mean((S[k][:L] * g[k]) ** 2) / tot:.0f}%' for k in S))
    secs, b = [], 0
    for s, nn in SECTIONS:
        secs.append((s, db(out[int(b * BAR * SR):int((b + nn) * BAR * SR)]))); b += nn
    print('  nivel por sección: ' + ' '.join(f'{s} {vv:.1f} dB' for s, vv in secs) +
          f' · costura: {db(out[L - int(BAR * SR):L]):.1f} / {db(out[loop0:loop0 + int(BAR * SR)]):.1f} dB')
    return out, loop0


def chip_layers(t, starts, BAR, S16, n, mel, rh, lh, clashes):
    """La C: las capas chip de la pelea del Espejo original (mirror_boss.py: sus mismos instrumentos, I_SAW, I_PUL,
    I_STAB, I_ARP, su bajo slap, sus muestras DPCM y su ruido), llevadas a este 4/4 a 70 BPM. Devuelve los stems."""
    NB = sum(nn for _, nn in SECTIONS)
    NF = F.frames_for(NB * BAR + 8)
    Cn = {k: F.Chan(NF) for k in ('lead', 'dbl', 'c1', 'c2', 'arp')}
    NZ = {k: F.Noise(NF) for k in ('hat', 'snare', 'crash', 'fx')}
    for z in NZ.values(): z.exact = True                       # (semicorcheas a su muestra, no al frame)
    NS = int(NF * F.FRAME_S) + SR
    kick, sn, tom = np.zeros(NS), np.zeros(NS), np.zeros(NS)
    slap = SL.Rec()

    def hit(buf, smp, tt, gn=1.0):
        i = int(tt * SR); m = max(0, min(len(smp), NS - i))
        buf[i:i + m] += smp[:m] * gn

    def snare(tt, gn=1.0, vols=MB.SNARE_N):
        NZ['snare'].hit(tt, 4, vols); hit(sn, TN.SNARE_BODY, tt, gn)

    lo = lambda r: 28 + (r - 28) % 12                          # (el slap, de Mi1 a Re#2)

    def sounding(notes, w0, w1):
        return [p for k, d, p, vv in notes if k < w1 and k + d > w0]

    def harmony(bar, c, s0, ln, snd, heavy, gallop):
        """bajo, golpes de quinta (solo al galope) y (fuerte) arpegio sobre el acorde `c` en los pasos s0..s0+ln.
        AL GALOPE (el tema del héroe, que trae el 3+3+2): corchea con puntillo + semicorchea arriba, como allí.
        EN SU PIEZA, CORCHEAS RECTAS (el usuario, 2026-12-17: la C "no combina para nada" con la parte normal; su mano
        derecha lleva díadas en corcheas rectas — 0·2·4… — y el galope las pisaba en la semicorchea 3; los golpes de
        quinta, en su registro — Fa#3-Fa4 —, sobre sus díadas): el bajo en corcheas, raíz y octava, y sin golpes."""
        r = TH.ROOT[c]
        if gallop:
            for st in range(s0, s0 + ln, 4):
                slap.add(t(bar, st), t(bar, st + 2.8), lo(r), 104)
                slap.add(t(bar, st + 3), t(bar, st + 3.9), lo(r) + 12, 92)
        else:
            for st in range(s0, s0 + ln, 2):
                slap.add(t(bar, st), t(bar, st + 1.8), lo(r) + (12 if st % 4 == 2 else 0), 104 if st % 8 == 0 else 90)
        ok = TH.safe(c, snd)
        root = 54 + (r - 54) % 12
        pair = [m for m in (root, root + 7) if m % 12 in ok] if gallop else []
        for st in ((s0, s0 + 4) if heavy else (s0,)):         # golpes de quinta (en lo fuerte, en cada tiempo)
            for ch, m in zip(('c1', 'c2'), pair):
                F.play(Cn[ch], t(bar, st), t(bar, st + 1.6), m, MB.I_STAB, release=2)
        clashes.extend(1 for x in pair for m in snd if (m - x) % 12 in (1, 11, 6))
        if heavy:                                             # arpegio en semicorcheas por los tonos que no chocan
            tones = TH.voice(ok, 66, 77)
            for k in range(ln):
                if tones:
                    m = tones[k % len(tones)] + (12 if k >= ln // 2 else 0)
                    F.play(Cn['arp'], t(bar, s0 + k), t(bar, s0 + k + 0.7), m, MB.I_ARP, release=0)

    def kit(bar, heavy, phrase_end, first, last_bar, gallop):
        for st in range(16):
            tt = t(bar, st)
            if gallop:                                                      # bombo al galope (el héroe)
                if st % 4 in (0, 3): hit(kick, TN.KICK, tt, 1.0 if st in (0, 8) else (0.85 if st % 4 == 0 else 0.7))
            elif st in ((0, 6, 8) if heavy else (0, 8)):                    # en su pieza: recto, en corcheas
                hit(kick, TN.KICK, tt, 1.0 if st in (0, 8) else 0.75)
            if st in (4, 12): snare(tt, 1.0)
            elif heavy and st in ((10, 14) if gallop else (14,)): snare(tt, 0.35, [6, 3, 1])
            if st not in (4, 12) and (gallop or st % 2 == 0):               # charles: semicorcheas / corcheas
                NZ['hat'].hit(tt, 1, [5, 2, 1] if st % 4 == 0 else ([3, 1] if st % 2 == 0 else [2, 1]))
            if phrase_end and st >= 10:                                     # timbales que cierran la frase
                hit(tom, W.TOMS[min(2, (st - 10) // 2)], tt, 0.9)
            if last_bar and st >= 8:                                        # redoble hacia la vuelta
                snare(tt, 0.4 + (st - 8) * 0.07, [8 + (st - 8) // 2, 5, 2])
        if first: NZ['crash'].hit(t(bar, 0), 3, MB.CRASH)

    def riser(bar):
        nn = int(BAR * 60)
        for i in range(nn):
            x = i / (nn - 1)
            NZ['fx'].hit(t(bar, 0) + i / 60.0, int(round(9 - 7 * x)), [max(1, int(round(10 * x ** 1.5)))])

    def lead(bar, k, d, m, heavy, down=12):
        t0, t1 = t(bar, k), t(bar, k + d * 0.93)
        F.play(Cn['lead'], t0, t1, m - down, MB.I_SAW, q=F.q_saw, release=2 if d <= 2 else 3)
        up = 12 if down == 0 else 0                           # (con la sierra al unísono, el pulso una octava arriba)
        if d >= 4:                                            # sobre las notas largas el pulso TREMOLA (como allí)
            for i_ in range(int(d) // 2):
                F.play(Cn['dbl'], t(bar, k + 2 * i_), t(bar, k + 2 * i_ + 1.2), m + up, MB.I_PUL, release=1)
        elif heavy:
            F.play(Cn['dbl'], t0, t1, m + up, MB.I_PUL, release=2)

    # ── INTRO: timbales y bombo profundo en 1 y 3; el 2.º compás, en cada tiempo, con el redoble y la subida ──
    b0 = starts['IN']
    for i in range(2):
        slap.add(t(b0 + i, 0), t(b0 + i, 15.6), 36, 96)                 # (Do2: pedal en la dominante)
        for st in range(0, 16, 4):
            if st in (0, 8): hit(tom, W.TOMS[2], t(b0 + i, st), 1.0); hit(kick, TN.KICK_DEEP, t(b0 + i, st), 0.9)
            elif i == 1: hit(tom, W.TOMS[1], t(b0 + i, st), 0.7)
        if i == 1:
            for st in range(16): snare(t(b0 + i, st), 0.3 + st * 0.04, [5 + st // 3, 3, 1])
    riser(b0 + 1)

    # ── A y A': el galope bajo su pieza; en A' (lo fuerte) la sierra con su melodía, golpes en cada tiempo, arpegio ──
    for sec in ('A', 'A2'):
        b0 = starts[sec]
        heavy = sec == 'A2'
        for i in range(TH.PIECE):
            for h, c in enumerate(TH.H_PIECE[i].split()):
                w0 = i * 16 + h * 8
                harmony(b0 + i, c, h * 8, 8, sounding(rh + lh, w0, w0 + 8), heavy, False)
            kit(b0 + i, heavy, i % 3 == 2 and i < TH.PIECE - 1, i == 0 or (heavy and i % 3 == 0), False, False)
        if heavy:                     # (la sierra, AL UNÍSONO con su melodía: una octava abajo caía sobre sus díadas)
            for k, d, p, vv in mel:
                if k < TH.PIECE * 16: lead(b0 + k // 16, k % 16, d, p, True, down=0)

    # ── B: EL TEMA DEL HÉROE en la sierra (su voz en la original), todo fuerte; subida de ruido antes de volver ──
    b0 = starts['B']
    for i, c in enumerate(H_HERO):
        notes = TH.phrase(HERO[i])
        snd = [m for k, d, m in notes]
        harmony(b0 + i, c, 0, 8, snd, True, True); harmony(b0 + i, c, 8, 8, snd, True, True)
        for k, d, m in notes: lead(b0 + i, k, d, m, True)
        kit(b0 + i, True, i == 3, i in (0, 4), i == 7, True)
    riser(b0 + 7)

    tail = n
    fit = lambda x: (np.pad(x, (0, max(0, tail - len(x))))[:tail]) - np.mean(x[:tail])
    base = F.tnd_dac(np.full(NS, 64 / 22638.0))
    dac = lambda x: fit(F.tnd_dac((x + 64) / 22638.0) - base)
    nz = lambda k: fit(F.tnd_dac(NZ[k].render() / 22638.0 * 12))
    return {'lead': fit(F.pulse_dac(F.render_saw(Cn['lead']))), 'dbl': fit(F.pulse_dac(F.render_pulse(Cn['dbl']))),
            'stabs': fit(F.pulse_dac(F.render_pulse(Cn['c1']))) + fit(F.pulse_dac(F.render_pulse(Cn['c2']))),
            'arp': fit(F.pulse_dac(F.render_pulse(Cn['arp']))), 'slap': slap.render(n),
            'kick': dac(kick), 'snare': dac(sn) + nz('snare'), 'toms': dac(tom), 'hat': nz('hat'),
            'crash': nz('crash') + nz('fx')}


EVENTS = None
PROGS = {'box': P_BOX, 'cel': P_CEL, 'pizz': P_PIZZ, 'trem': P_TREM, 'cello': P_CELLO, 'brass': P_BRASS,
         'lowbr': P_LOWBR, 'bass': P_BASS}


def write_mid(path):
    """el arreglo como MIDI (una pista por instrumento; los tiempos llevan su adelanto de ataque)"""
    import mido
    R, BPM = EVENTS
    mf = mido.MidiFile(type=1, ticks_per_beat=480)
    t0 = mido.MidiTrack(); mf.tracks.append(t0)
    t0 += [mido.MetaMessage('set_tempo', tempo=mido.bpm2tempo(BPM)), mido.MetaMessage('key_signature', key='F')]
    tick = lambda s_: int(round(s_ * BPM / 60 * 480))
    for ch, (k, rec) in enumerate(R.items()):
        c = 9 if k == 'kit' else min(ch, 8)
        tr = mido.MidiTrack(); mf.tracks.append(tr)
        tr.append(mido.MetaMessage('track_name', name=k))
        if k != 'kit': tr.append(mido.Message('program_change', channel=c, program=PROGS[k]))
        ev = []
        for a, b, m, vv in rec.ev: ev += [(tick(b), 0, m, 0), (tick(a), 1, m, vv)]
        t = 0
        for tt, on, m, vv in sorted(ev):
            tr.append(mido.Message('note_on' if on else 'note_off', channel=c, note=m, velocity=vv if on else 0, time=max(0, tt - t)))
            t = max(t, tt)
    mf.save(path)
    print('  ' + path)


if __name__ == '__main__':
    if os.environ.get('INSTALL'):
        y, loop0 = build('A')
        base = F.out('mente_espejo_jefe', 'ogg')[:-4]
        k = int(0.006 * SR)
        a = y[:loop0].copy(); a[-k:] *= np.linspace(1, 0, k)
        TH.enc(a, base + '_intro.ogg')
        TH.enc(y[loop0:], base + '_loop.ogg')
        write_mid(F.out('mente_espejo_jefe', 'mid'))
        sys.exit()
    for v in [a for a in sys.argv[1:] if a in VNAME] or list(VNAME):
        y, loop0 = build(v)
        base = os.path.join(PRUEBAS, f'jefe_{v}_{VNAME[v]}')
        k = int(0.006 * SR)
        a = y[:loop0].copy(); a[-k:] *= np.linspace(1, 0, k)
        TH.enc(a, base + '_intro.ogg')
        TH.enc(y[loop0:], base + '_loop.ogg')
        TH.enc(np.concatenate([y[:loop0], y[loop0:], y[loop0:loop0 + int(30 * SR)]]), base + '_previa.ogg')
