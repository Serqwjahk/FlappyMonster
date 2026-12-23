# tools/music/jefes_flappy_temas.py
# LA COMPOSICIÓN de los tres jefes de jefes_flappy.py: melodías (texto 'paso:Nota/duración'), acordes por compás y forma.
# Aquí no hay arreglo ni sonido (eso, en jefes_flappy.py). Idea, citas de tuffi y variantes: la cabecera de jefes_flappy.py.
#
#   4/4  = 16 semicorcheas por compás · 12/8 = 12 tresillos de corchea por compás
#   Cada sección: (etiqueta, acordes, [un texto por compás])
import tuffi as T                                                   # (deja J.CH con acordes de séptima: maj7 m7 7)
import worlds_nes as W

QUAL = T.QUAL


def nota(m):
    return ('C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B')[m % 12] + str(m // 12 - 1)


def texto(tuplas):
    """[(compás, paso, nota, dur)] de worlds_nes → un texto por compás (Persecución, tal cual está escrita allí)"""
    out = {}
    for b, st, n, d in sorted(tuplas): out.setdefault(b, []).append(f'{st}:{nota(n)}/{d}')
    return [' '.join(out[b]) for b in sorted(out)]


# ══ CAMBIO DE COMPÁS (las variantes B de los dos jefes de zona: la misma melodía con otra subdivisión) ═══════════════
def _ev(txt):
    return [(b_[1], b_[2], b_[3]) for b_ in W.P(1, txt)] if txt else []


def a_12(txt):
    """4/4 → 12/8: el galope (0 2 3) se vuelve tresillo (0 1 2) y las dos corcheas, larga-corta: una tarantela.
    El 3+3+2 (0 3 6) de medio compás, en tres notas iguales (0 2 4): nota a nota salía 2+3+1, que cojea"""
    ev = _ev(txt)
    out = []
    pulso = {}
    for st, n, d in ev: pulso.setdefault(st // 4, set()).add(st % 4)
    ini = {st for st, n, d in ev}
    tres = [h for h in (0, 8) if {st - h for st in ini if h <= st < h + 8} == {0, 3, 6}]
    def m(st):
        q, r = divmod(st, 4)
        s = pulso.get(q, set())
        if st // 8 * 8 in tres and st % 8 in (3, 6): return 6 * (st // 8) + (2 if st % 8 == 3 else 4)
        if r == 0: return 3 * q
        if r == 2: return 3 * q + (1 if 3 in s else 2)
        return 3 * q + (1 if r == 1 else 2)
    for i, (st, n, d) in enumerate(ev):
        a, e = m(st), m(st + d)
        if i + 1 < len(ev) and ev[i + 1][0] <= st + d: e = m(ev[i + 1][0])
        out.append(f'{a}:{nota(n)}/{max(1, e - a)}')
    return ' '.join(out)


def a_16(txt, acorde):
    """12/8 → 4/4 recto: larga-corta (0 2) → 3+1, que en el 5 y el 11 cae en el 7 y el 15 (el ritmo 4+3+4+3+2 de la zona).
    Si la larga no es del acorde, dos corcheas iguales (0 2): de paso, nunca apoyada. acorde(paso) → clases de altura"""
    ev = _ev(txt)
    pulso = {}
    for st, n, d in ev: pulso.setdefault(st // 3, {})[st % 3] = n
    def m(st):
        q, r = divmod(st, 3)
        s = pulso.get(q, {})
        if r == 0: return 4 * q
        if r == 1: return 4 * q + (1 if 2 in s and 0 not in s else 2)
        if 0 in s and 1 not in s and s[0] % 12 not in acorde(3 * q): return 4 * q + 2
        return 4 * q + 3
    out = []
    for i, (st, n, d) in enumerate(ev):
        a, e = m(st), m(st + d)
        if i + 1 < len(ev) and ev[i + 1][0] <= st + d: e = m(ev[i + 1][0])
        out.append(f'{a}:{nota(n)}/{max(1, e - a)}')
    return ' '.join(out)


# ══ 1 · NETCOPTER_BOSS "Cacharro Volador" (Si menor, 160; 4/4, la B en 12/8) ═════════════════════════════════════════
# LA HÉLICE: el galope 2+1+1 (larga, corta-corta) con la nota vecina en medio; la melodía cae y rebota por el acorde.
N_SCALE = {11, 1, 2, 4, 6, 7, 9, 10}                                # Si menor (La natural en Re/La7; La# solo con Fa#7)
N_IN = ("Bm Bm Bm Bm G Em F#7 F#7", [
    "", "",
    "0:F#4/2 2:F#4/1 3:F#4/1 4:B4/2 6:D5/2 8:F#5/8",                 # LA LLAMADA (Fa#-Si-Re-Fa#) a galope: la fanfarria de tuffi
    "0:F#5/2 2:F#5/1 3:G5/1 4:F#5/2 6:D5/2 8:B4/8",
    "0:B4/2 2:B4/1 3:B4/1 4:D5/2 6:G5/2 8:B5/8",
    "0:G5/2 2:G5/1 3:F#5/1 4:G5/2 6:B5/2 8:E6/8",
    "0:C#6/2 2:C#6/1 3:C#6/1 4:A#5/2 6:C#6/2 8:E6/4 12:C#6/2 14:A#5/2",
    "0:F#5/2 2:F#5/1 3:F#5/1 4:F#5/3"])                              # los golpes; el resto, en el aire
N_A8 = ["0:F#5/2 2:F#5/1 3:G5/1 4:F#5/2 6:D5/2 8:B4/2 10:C#5/1 11:D5/1 12:F#5/4",
        "0:B5/2 2:B5/1 3:A#5/1 4:B5/2 6:F#5/2 8:D5/6 14:F#5/2",
        "0:G5/2 2:G5/1 3:F#5/1 4:G5/2 6:E5/2 8:B4/2 10:E5/1 11:F#5/1 12:G5/4",
        "0:A#5/2 2:C#6/2 4:E6/3 7:D6/1 8:C#6/6 14:A#5/2",
        "0:F#5/2 2:F#5/1 3:G5/1 4:F#5/2 6:D5/2 8:B4/2 10:C#5/1 11:D5/1 12:F#5/2 14:B5/2",
        "0:D6/2 2:D6/1 3:C#6/1 4:D6/2 6:B5/2 8:G5/2 10:A5/1 11:B5/1 12:D6/4",
        "0:E6/3 3:F#6/1 4:E6/2 6:B5/2 8:A#5/2 10:C#6/2 12:E6/2 14:C#6/2"]
N_E1 = "0:D6/3 3:C#6/1 4:B5/4 8:F#5/2 10:E5/2 12:C#5/2 14:A#4/2"
N_E2 = "0:D6/3 3:C#6/1 4:B5/2 6:F#5/2 8:B5/8"
N_CH1 = "Bm Bm Em F#7 Bm G Em|F#7 Bm|F#7"
N_CH2 = "Bm Bm Em F#7 Bm G Em|F#7 Bm"
# LA RISA: el jefe pedalea (tres golpes de la hélice) y se ríe (parejas que caen por el acorde)
N_L = ("Bm Bm G G Em Em F#7 F#7", [
    "0:B4/2 2:B4/1 3:C#5/1 4:D5/2 6:F#5/4", "2:B5/1 4:B5/1 6:F#5/1 8:F#5/1 10:D5/1 12:D5/1 14:B4/2",
    "0:B4/2 2:B4/1 3:C#5/1 4:D5/2 6:G5/4", "2:D6/1 4:D6/1 6:B5/1 8:B5/1 10:G5/1 12:G5/1 14:D5/2",
    "0:E5/2 2:E5/1 3:F#5/1 4:G5/2 6:B5/4", "2:E6/1 4:E6/1 6:B5/1 8:B5/1 10:G5/1 12:G5/1 14:E5/2",
    "0:F#5/2 2:F#5/1 3:F#5/1 4:A#5/2 6:C#6/4", "0:E6/3 3:C#6/3 6:A#5/2 8:F#5/6"])
# LA TRAVESÍA: cruza por arriba. Los acordes de tuffi (VI V i VII) y la cabeza de su arpegio (1ª-3ª-7ª) en notas LARGAS
N_X = ("Gmaj7 F#7 Bm7 A7 G A D F#7", [
    "0:G5/4 4:B5/4 8:F#6/6 14:D6/2", "0:C#6/6 6:A#5/2 8:F#5/8",      # (Sol-Si-Fa#: Re-Fa#-Do# de tuffi)
    "0:B5/4 4:D6/4 8:A6/6 14:F#6/2", "0:G6/4 4:F#6/2 6:E6/2 8:C#6/8",
    "0:D6/3 3:B5/3 6:G5/2 8:B5/4 12:D6/4", "0:E6/3 3:C#6/3 6:A5/2 8:C#6/4 12:E6/4",
    "0:F#6/6 6:E6/2 8:D6/4 12:A5/4", "0:C#6/4 4:A#5/2 6:C#6/2 8:F#5/8"])
N_X2 = ("Gmaj7 F#7 Bm7 A7 G Em F#7 F#7", N_X[1][:5] + [
    "0:E6/3 3:B5/3 6:G5/2 8:B5/4 12:E6/4", "0:C#6/3 3:A#5/3 6:C#6/2 8:E6/6 14:D6/2", "0:C#6/8"])
# EL GLOBO REVIENTA: el tema, grave y al doble de lento; el GIRO OSCURO (Do mayor, el ♭II) y otra vez a pedalear
N_D = ("Em Em Bm Bm C C F#7 F#7", [
    "0:G4/4 4:G4/2 6:F#4/2 8:G4/4 12:E4/4", "0:B4/8 8:G4/4 12:E4/4",
    "0:F#4/4 4:F#4/2 6:G4/2 8:F#4/4 12:D4/2 14:F#4/2", "0:B4/8 8:D5/8",
    "0:C5/4 4:C5/2 6:B4/2 8:C5/4 12:G4/4", "0:E5/8 8:C5/4 12:E5/4",
    "0:F#4/2 2:F#4/1 3:F#4/1 4:A#4/2 6:C#5/2 8:E5/2 10:E5/1 11:E5/1 12:F#5/2 14:A#5/2",
    "0:C#6/2 2:C#6/1 3:C#6/1 4:E6/4"])
# EL ESTRIBILLO: los acordes de tuffi y su cabeza (1ª-3ª-7ª) METIDA EN LA HÉLICE (Sol Sol-Si Fa#); el bajo del usuario en el 4 y el 8
N_C = ("Gmaj7 F#7 Bm7 A7 G Em F#7 Bm", [
    "0:G5/2 2:G5/1 3:B5/1 4:F#6/4 8:D6/2 10:B5/2 12:D6/4", "0:F#5/2 2:F#5/1 3:A#5/1 4:E6/4 8:C#6/2 10:A#5/2 12:C#6/4",
    "0:B5/2 2:B5/1 3:D6/1 4:A6/4 8:F#6/2 10:D6/2 12:F#6/4", "0:G6/3 3:F#6/1 4:E6/4 8:C#6/2 10:A5/2 12:E6/4",
    "0:D6/2 2:D6/1 3:C#6/1 4:D6/2 6:B5/2 8:G5/2 10:B5/2 12:D6/4", "0:E6/2 2:E6/1 3:F#6/1 4:G6/2 6:E6/2 8:B5/2 10:E6/2 12:G6/4",
    "0:F#6/3 3:E6/3 6:C#6/2 8:A#5/2 10:C#6/2 12:E6/4", "0:D6/3 3:C#6/1 4:B5/2 6:F#5/2 8:B5/8"])


def netcopter(v):
    A1, A2 = (N_CH1, N_A8 + [N_E1]), (N_CH2, N_A8 + [N_E2])
    secs = [('intro',) + N_IN, ('A',) + A1, ('A2',) + A2, ('L',) + N_L, ('X',) + N_X, ('X2',) + N_X2, ('D',) + N_D,
            ('A3',) + A2, ('C',) + N_C, ('R',) + N_IN]
    if v == 'A': return [(t, ch, mel, 16, '') for t, ch, mel in secs]
    return [(t, ch, [a_12(x) for x in mel], 12, '') for t, ch, mel in secs]


# ══ 2 · SWAMPSUCKER_BOSS "Tragalodos" (Sol menor; 12/8 a 135, la B en 4/4 a 140) ═════════════════════════════════════
# EL TIRÓN: larga-corta, larga-corta… y la nota de arriba entra ANTES de tiempo y se queda pegada (2+1+2+4+2+1).
# El dibujo es la burbuja de la zona (la nota y su vecina, se suelta y sube) con el Mi natural de su Do mayor.
S_SCALE = {7, 9, 10, 0, 2, 3, 4, 5, 6}
S_BURB = "0:Bb4/2 2:A4/1 3:Bb4/2 5:D5/4 9:G4/3"
S_IN = ("Gm Gm Gm Gm Gm Cm D7 D7", [
    "", "", "", "", S_BURB, "0:Eb5/2 2:D5/1 3:Eb5/2 5:G5/4 9:C5/3", "0:C5/2 2:Bb4/1 3:C5/2 5:F#5/4 9:A5/3",
    "0:D5/2 2:D5/1 3:D5/2"])
S_A8 = ["0:G4/2 2:G4/1 3:Bb4/2 5:D5/4 9:C5/2 11:Bb4/1", "0:G4/5 6:D4/2 8:D4/1 9:G4/3",
        "0:C5/2 2:C5/1 3:E5/2 5:G5/4 9:F5/2 11:E5/1", "0:D5/5 6:Bb4/2 8:C5/1 9:D5/3",
        "0:Eb5/2 2:F5/1 3:G5/2 5:Bb5/4 9:A5/2 11:G5/1", "0:Eb5/5 6:G5/2 8:Eb5/1 9:C5/3",
        "0:D5/2 2:E5/1 3:F#5/2 5:A5/4 9:G5/2 11:F#5/1", "0:D5/5 6:C5/2 8:Bb4/1 9:A4/3"]
S_A2 = S_A8[:6] + ["0:C5/2 2:D5/1 3:F#5/2 5:A5/4 9:C6/2 11:A5/1", "0:G5/5 6:D5/2 8:G5/1 9:Bb5/3"]
S_CH1 = "Gm Gm C Gm Eb Cm D7 D7"
S_CH2 = "Gm Gm C Gm Eb Cm D7 Gm"
# LA BOCA: los acordes de tuffi (VI V i VII) y su arpegio TRAGADO: del revés, de la 7ª a la raíz (Re-Si♭-Sol-Mi♭)
S_S1 = ("Ebmaj7 D7 Gm7 F7 Ebmaj7 Cm7 D7 D7", [
    "0:D6/5 5:Bb5/1 6:G5/3 9:Eb5/3", "0:C6/5 5:A5/1 6:F#5/3 9:D5/3",
    "0:Bb5/5 5:G5/1 6:D5/3 9:G5/3", "0:F5/5 5:A5/1 6:C6/6",
    "0:G5/3 3:Bb5/3 6:D6/5 11:C6/1", "0:Bb5/3 3:G5/3 6:Eb5/3 9:G5/3",
    "0:F#5/3 3:A5/3 6:C6/5 11:Bb5/1", "0:A5/9"])
S_S2 = ("Ebmaj7 D7 Gm7 F7 Ebmaj7 Cm7 D7 D7", S_S1[1][:4] + [
    "0:G5/3 3:Bb5/3 6:D6/5 11:Eb6/1", "0:D6/2 2:C6/1 3:G5/3 6:C6/3 9:Eb6/3",
    "0:F#6/5 5:E6/1 6:D6/3 9:A5/3", "0:C6/3 3:A5/3 6:F#5/3"])
# LA TOS: la banda tose y se para; el motor intenta arrancar, cada vez más arriba
S_T = ("Gm Gm Cm Cm Eb Eb D7 D7", [
    "6:G4/1 7:A4/1 8:Bb4/1 9:D5/3", "5:Bb4/1 6:G4/2 8:D4/1 9:G4/2", "6:C5/1 7:D5/1 8:Eb5/1 9:G5/3", "5:Eb5/1 6:C5/2 8:G4/1 9:C5/2",
    "6:Eb5/1 7:F5/1 8:G5/1 9:Bb5/3", "5:G5/1 6:Eb5/2 8:Bb4/1 9:Eb5/2", "6:F#5/1 7:G5/1 8:A5/1 9:C6/3", "0:A5/1 1:Bb5/1 2:C6/1 3:D6/3"])
# LA BOLSA ROTA (fase 2): el tema abajo del todo; el GIRO OSCURO (La♭, el ♭II)
S_P = ("Gm Gm Cm Cm Ab Ab D7 D7", [
    S_A8[0], S_A8[1], "0:C5/2 2:D5/1 3:Eb5/2 5:G5/4 9:F5/2 11:Eb5/1", "0:C5/5 6:G4/2 8:G4/1 9:C5/3",
    "0:Ab4/2 2:Bb4/1 3:C5/2 5:Eb5/4 9:Db5/2 11:C5/1", "0:Ab4/5 6:Eb5/2 8:C5/1 9:Ab4/3",
    "0:A4/2 2:Bb4/1 3:C5/2 5:D5/4 9:E5/2 11:F#5/1", "0:A5/2 2:Bb5/1 3:C6/2 5:D6/3"])
# EL ESTRIBILLO: rueda hacia arriba y se queda; la burbuja, gorda
S_C1 = ("Ebmaj7 F7 Gm Gm Ebmaj7 F7 D7 D7", [
    "0:G5/3 3:Bb5/2 5:G5/1 6:Eb6/3 9:D6/2 11:C6/1", "0:C6/3 3:A5/2 5:C6/1 6:F6/3 9:Eb6/2 11:D6/1",
    "0:D6/5 5:Bb5/4 9:G5/2 11:A5/1", "0:Bb5/2 2:A5/1 3:Bb5/2 5:D6/4 9:G5/3",
    "0:G5/3 3:Bb5/2 5:G5/1 6:Eb6/3 9:D6/2 11:C6/1", "0:C6/3 3:A5/2 5:C6/1 6:F6/3 9:Eb6/2 11:D6/1",
    "0:D6/3 3:F#6/2 5:D6/1 6:C6/3 9:A5/2 11:Bb5/1", "0:C6/5 5:A5/1 6:F#5/3 9:D5/3"])
S_C2 = ("Ebmaj7 F7 Gm C7 Cm D7 Gm Gm", S_C1[1][:2] + ["0:D6/5 5:Bb5/4 9:D6/3",
    "0:E6/2 2:D6/1 3:E6/2 5:G6/4 9:C6/3", "0:Eb6/3 3:C6/2 5:Eb6/1 6:G6/3 9:F6/2 11:Eb6/1",
    "0:D6/3 3:A5/2 5:C6/1 6:F#6/3 9:E6/2 11:D6/1", "0:G6/5 5:D6/1 6:Bb5/3 9:D6/3", "0:G5/2 2:F#5/1 3:G5/2 5:Bb5/1 6:G5/5"])
S_R = ("Gm Cm D7 D7", S_IN[1][4:])


def swampsucker(v):
    secs = [('intro',) + S_IN, ('A', S_CH1, S_A8), ('A2', S_CH2, S_A2), ('S',) + S_S1, ('S2',) + S_S2, ('T',) + S_T, ('P',) + S_P,
            ('C',) + S_C1, ('C2',) + S_C2, ('R',) + S_R]
    if v == 'A': return [(t, ch, mel, 12, '') for t, ch, mel in secs]
    out = []
    for t, ch, mel in secs:
        cc = T.CH4(ch)
        pcs = lambda c: {(c[0] + i) % 12 for i in c[1]}
        out.append((t, ch, [a_16(x, lambda st, c=c: pcs(c)) for x, c in zip(mel, cc)], 16, ''))
    return out


# ══ 3 · EVIL_MONSTER_BOSS "Ajuste de Cuentas" (Do menor, 168) ════════════════════════════════════════════════════════
# PERSECUCIÓN (worlds_nes X_A, X_B: su melodía NOTA POR NOTA) y el material de tuffi en Do menor (La♭-Do-Sol · Sol-Si-Fa…)
E_SCALE = {0, 2, 3, 5, 7, 8, 10, 11}
XA, XB = texto(W.X_A), texto(W.X_B)
XE1, XE2 = texto(W.X_END)[0], texto(W.X_END2)[0]
E_CHA = "Cm Ab Bb G Cm Ab Fm|G Cm"
E_CHA7 = "Cm Abmaj7 Bb G7 Cm Abmaj7 Fm|G7 Cm"                         # (los mismos, con las séptimas de tuffi)
E_CHB = "Fm Cm Ab G Fm Cm Ab|G Cm"
# la ALARMA (dos notas que se alternan): la de Persecución, sobre un Do que no se mueve para que el bajo pueda bajar debajo
ALM = ["0:G5/2 4:C5/2 8:G5/2 12:C6/4", "0:Ab5/2 4:C5/2 8:Ab5/2 12:C6/4", "0:F5/2 4:C5/2 8:F5/2 12:C6/4", "0:G5/2 4:C5/2 8:G5/2 12:C6/4"]
# los dos primeros compases de tuffi, tal cual (transportados)
TF1 = "0:Ab4/2 2:C5/2 4:G5/2 6:Ab4/2 8:C5/2 10:G5/2 12:Ab4/2 14:C5/2"
TF2 = "0:G4/2 2:B4/2 4:F5/2 6:G4/2 8:B4/2 10:F5/2 12:Ab5/2 14:G5/2"
E_IN = ("Abmaj7 Abmaj7 G7 G7 Cm7 Cm7 Fm G7", [
    "0:Ab4/4 4:C5/4 8:G5/8", "0:Eb5/4 4:C5/2 6:Eb5/2 8:Ab4/8",       # el arpegio de tuffi, a paso de gigante
    "0:G4/4 4:B4/4 8:F5/8", "0:D5/4 4:B4/2 6:D5/2 8:G4/8",
    "0:C5/2 2:C5/2 4:Eb5/2 6:C5/2 8:G5/8", "0:Eb5/2 2:Eb5/2 4:G5/2 6:Eb5/2 8:C6/8",   # … contesta Persecución
    "0:C6/2 2:Ab5/2 4:F5/2 6:Ab5/2 8:C6/4 12:Ab5/2 14:C6/2", "0:B5/2 4:G5/2 8:D5/2"])
# TUFFI ASOMA: sus dos primeros compases, y Persecución se los quita; luego, la cabeza (1ª-3ª-7ª) en 3+3+2 de semicorcheas
E_T = ("Abmaj7 G7 Cm7 Bb7 Abmaj7 G7 Cm7 Bb7", [
    TF1, TF2, "0:Eb5/2 2:Eb5/2 4:G5/2 6:Eb5/2 8:C6/4 12:G5/2 14:Eb5/2", "0:F5/2 2:F5/2 4:Ab5/2 6:F5/2 8:Bb5/4 12:Ab5/2 14:F5/2",
    "0:Ab5/3 3:C6/3 6:G6/6 12:Eb6/2 14:C6/2", "0:G5/3 3:B5/3 6:F6/6 12:D6/2 14:B5/2",
    "0:C6/3 3:Eb6/3 6:Bb6/6 12:G6/2 14:Eb6/2", "0:Ab6/3 3:F6/3 6:D6/2 8:Bb5/8"])
# LA ALARMA, con el bajo del usuario debajo (3ª-2ª-1ª-7ª-6ª-5ª en 3+3+3+3+2+2) y el GIRO OSCURO (Re♭, el ♭II)
E_D = ("Cm Ab Fm Cm Db Db G7 G7", ALM + [
    "0:Ab5/2 4:F5/2 8:Ab5/2 12:Db6/4", "0:F5/2 4:Db5/2 8:F5/2 12:Ab5/4",
    "0:G4/2 2:B4/2 4:D5/2 6:B4/2 8:D5/2 10:F5/2 12:D5/2 14:F5/2", "0:G5/2 2:F5/2 4:G5/2 6:B5/2 8:D6/4"])
# LA FUSIÓN: la melodía de Persecución (sus corcheas que empujan) sobre los acordes de tuffi (VI V i VII)
E_C1 = ("Abmaj7 G7 Cm7 Bb7 Abmaj7 G7 Fm G7", [
    "0:C5/2 2:C5/2 4:Eb5/2 6:C5/2 8:G5/4 12:Eb5/2 14:C5/2", "0:G5/2 2:F5/2 4:G5/2 6:F5/2 8:D5/6 14:B4/2",
    "0:Eb5/2 2:Eb5/2 4:G5/2 6:Eb5/2 8:C6/4 12:G5/2 14:Eb5/2", "0:F5/2 2:F5/2 4:Ab5/2 6:F5/2 8:Bb5/4 12:Ab5/2 14:F5/2",
    "0:C5/2 2:C5/2 4:Eb5/2 6:C5/2 8:G5/4 12:Eb5/2 14:G5/2", "0:F5/2 2:G5/2 4:B5/2 6:G5/2 8:D6/6 14:B5/2",
    "0:C6/2 2:Ab5/2 4:F5/2 6:Ab5/2 8:C6/4 12:F6/2 14:Eb6/2", "0:D6/3 3:B5/3 6:G5/2 8:B5/4 12:G5/4"])
E_C2 = ("Abmaj7 G7 Cm7 Bb7 Abmaj7 G7 Fm|G7 Cm", [
    "0:C6/2 2:C6/2 4:Eb6/2 6:C6/2 8:G6/4 12:Eb6/2 14:C6/2", "0:G6/2 2:F6/2 4:G6/2 6:F6/2 8:D6/6 14:B5/2",
    "0:C6/2 2:C6/2 4:Eb6/2 6:C6/2 8:G6/4 12:Eb6/2 14:C6/2", "0:F6/2 2:F6/2 4:Ab6/2 6:F6/2 8:Bb6/4 12:Ab6/2 14:F6/2",
    "0:Eb6/4 4:C6/2 6:Ab5/2 8:C6/4 12:Eb6/2 14:G6/2", "0:F6/2 2:D6/2 4:B5/2 6:D6/2 8:G5/4 12:B5/2 14:D6/2",
    "0:C6/2 2:Ab5/2 4:F5/2 6:Ab5/2 8:G5/2 10:D5/2 12:B4/2 14:D5/2", XE2])
# B "duelo": Persecución ataca (compases 1 3 5 7) y tuffi contesta (2 4 6), con los acordes de Persecución: su La♭ y su
# Sol son los dos primeros acordes de tuffi
E_DU = [XA[0], TF1[:-len("14:C5/2")] + "14:Eb5/2", XA[2], TF2, XA[4],
        "0:Ab4/2 2:C5/2 4:G5/2 6:Ab4/2 8:C5/2 10:Eb5/4 14:Ab5/2", XA[6]]


def evil(v):
    a, cha = (XA, E_CHA) if v == 'A' else (E_DU, E_CHA7)
    return [(t, ch, mel, 16, '') for t, ch, mel in [
        ('intro',) + E_IN, ('A', E_CHA, XA + [XE1]), ('A2', cha, a + [XE2]), ('B', E_CHB, XB), ('T',) + E_T, ('D',) + E_D,
        ('A3', cha, a + [XE2]), ('C',) + E_C1, ('C2',) + E_C2, ('R',) + E_IN]]
