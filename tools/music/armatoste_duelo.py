#!/usr/bin/env python3
# tools/music/armatoste_duelo.py
# evil_duel_boss "Cara a Cara": el DUELO, segunda parte del jefe final de la campaña Flappy (El Armatoste). La máquina cae a la
# cantera en silencio y el Monstruo Malvado sube en persona, con un rotor y un paraguas: la pista empieza justo ahí.
# Usa el motor, el reparto y la mezcla de jefes_flappy.py tal cual, importados. NO SE HA ESCUCHADO: solo números.
#
#   Re menor (el último estribillo, en Mi menor), 4/4 a 175 BPM, 8 + 80 compases (10,97 + 109,71 s; semicorchea = 3780 muestras)
#
# LA IDEA (del usuario): un remix de Persecución (evil_ship_boss) y de tuffi "más remixeado" que Ajuste de Cuentas. Aquí ninguno de
#   los dos suena entero: los dos se funden en frases nuevas, y los dos cantan.
#   LA BISAGRA: los dos temas pasan por la misma nota vecina, Si♭-La (tuffi acaba sus compases 2 y 3 en ella; Persecución empieza el
#   suyo 2 con ella). Por ahí se entra de uno a otro.
#   EL GANCHO de la A: RE RE FA RE DO—— Si♭ La | Si♭ La Sol La FA———  = el RITMO de Persecución (cuatro corcheas, una larga, dos
#   corcheas) con las NOTAS de tuffi (1ª-3ª-7ª y la caída Si♭-La); en los compases 3-4 contesta el 3+3+2 de tuffi con notas de Persecución.
#   EL GANCHO de la B, al revés: el RITMO de tuffi (corcheas de tres en tres) con las NOTAS de Persecución (Re-Fa-La, Si♭-La).
#
# Forma (compases):
#   intro 8  sube de la cantera: el rotor arranca; LA LLAMADA en negras; la bisagra, lenta; el gancho
#   A 8 A2 8 el gancho (acaba en pregunta / se cierra)
#   B 8      EL PELOTEO: círculo de quintas; un compás tuffi, uno Persecución; en el 5 el mismo círculo va AL DOBLE y se turnan a
#            medio compás: la bomba va y viene cada vez más deprisa
#   C 8      EL ESTRIBILLO: una línea larga que sube un grado por compás (Re Mi Fa Sol), con el dibujo largo-paso-caída del puente de
#            Persecución, sobre los acordes de tuffi; debajo, a la vez, la melodía de tuffi (contrapunto, una octava abajo)
#   S 8      LA RISITA: parada de la banda; la célula de tuffi en tres golpes, y el villano de puntillas
#   H 8      EN PERSONA: a medio tiempo, el gancho al doble de lento; el giro oscuro (Mi♭, el ♭II)
#   E 8      LA ESCALERA: la alarma de Persecución en grupos de tres; sube Re Sol La Si♭ Si: la llave del cambio de tono
#   C2 8     en Mi menor, un tono más arriba. A: se dicen el nombre, compás a compás (tuffi / Persecución), y cierran juntos · B: su estribillo
#   C3 8     lo más alto: la línea larga sobre la melodía de tuffi (en la B, el contrapunto dado la vuelta)
#   R 8      Mi menor es el ii de Re: Mim7 La7, y vuelve; acaba como la intro
#
# A "a_cara"  (la de la casa, recomendada) canta el pulso con la sierra; máquina y bajo de Persecución.
# B "del_reves" el gancho y los dos primeros estribillos los lleva tuffi (Persecución, debajo); canta la trompeta; batería rota y bajo en 3+3+2.
#
#   ~/.venvs/fm-music/bin/python tools/music/armatoste_duelo.py [A B]   previas en FlappyMonster_pruebas/musica/evil_duel_boss/
#   PARTITURA=1 → solo la melodía y su parecido · REPORT=1 → solo números · INSTALL=1 DUELO=A → además, assets/ + mid/
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import famicom as F
from famicom import SR
import tuffi as T
import worlds_nes as W
import jefes_flappy as JF
import tundra as TU
import pantano as PT

J, K = JF.J, JF.K
TRACK = 'evil_duel_boss'
PRUEBAS = os.path.expanduser('~/FlappyMonster_pruebas/musica/evil_duel_boss')
T.QUAL['m7b5'] = (0, 3, 6, 10)                                       # (el ii de Re menor; solo en este proceso)

# ══ LA COMPOSICIÓN ═══════════════════════════════════════════════════════════════════════════════════════════════
RE_M, MI_M = {2, 4, 5, 7, 9, 10, 0, 1}, {4, 6, 7, 9, 11, 0, 2, 3}     # (Do# solo con La7; Re# solo con Si7)


def sube(txt, k):
    """la frase, k semitonos más arriba"""
    return ' '.join(f'{s}:{K.nota(n + k)}/{d}' for s, n, d in ((q[1], q[2], q[3]) for q in W.P(1, txt))) if txt else ''


def sube_ac(ch, k):
    def uno(t):
        r = t[:2] if t[1:2] in ('#', 'b') else t[:1]
        return K.nota((W._PC[r[0]] + {'#': 1, 'b': -1}.get(r[1:], 0)) % 12 + k)[:-1].rstrip('-') + t[len(r):]
    return ' '.join('|'.join(uno(t) for t in c.split('|')) for c in ch.split())


# tuffi en Re menor (la melodía del usuario, transportada): solo suena entera DEBAJO, en el contrapunto
TF = [sube(x, -4) for x in T.THEME[:4]]
G1 = "0:D5/2 2:D5/2 4:F5/2 6:D5/2 8:C6/4 12:Bb5/2 14:A5/2"            # EL GANCHO: ritmo de Persecución, notas de tuffi
G2 = "0:Bb5/2 2:A5/2 4:G5/2 6:A5/2 8:F5/6"
PC = "0:D5/2 2:D5/2 4:F5/2 6:D5/2 8:A5/4 12:F5/2 14:A5/2"            # (la cabeza de Persecución con SUS notas: en la A2, para que se vea quién es)
V1 = "0:D5/2 2:F5/2 4:A5/2 6:D5/2 8:F5/2 10:A5/2 12:Bb5/2 14:A5/2"    # … y al revés: ritmo de tuffi, notas de Persecución
V2 = "0:Bb5/3 3:A5/3 6:Bb5/2 8:F5/8"

FIN = "0:E6/2 4:C#6/2 8:A5/2"
def intro(v):
    return ("Dm Dm Bbmaj7 A7 Dm7 Bbmaj7 Gm7 A7", [
        "", "0:A4/4 4:D5/4 8:F5/4 12:A5/4",                          # LA LLAMADA
        "0:Bb5/6 6:A5/2 8:F5/8", "0:A5/6 6:G5/2 8:E5/8",             # la bisagra, y un escalón abajo
        G1 if v == 'A' else V1, G2 if v == 'A' else V2,
        "0:G5/2 2:Bb5/2 4:D6/2 6:G5/2 8:Bb5/2 10:D6/2 12:F6/4", FIN])


A3_4 = ["0:E5/2 2:G5/2 4:C6/2 6:E5/2 8:G5/2 10:C6/2 12:Bb5/2 14:A5/2", "0:G5/3 3:A5/3 6:G5/2 8:E5/6"]      # contesta el 3+3+2 de tuffi
A_1 = ("Dm7 Bbmaj7 C7 A7 Dm7 Bbmaj7 Gm7 A7", [G1, G2] + A3_4 + [
    G1, "0:Bb5/2 2:A5/2 4:Bb5/2 6:C6/2 8:D6/6 14:C6/2", "0:Bb5/3 3:D6/3 6:Bb5/2 8:G5/4 12:Bb5/4", "0:A5/3 3:G5/3 6:E5/2 8:A5/6"])
A_2 = ("Dm7 Bbmaj7 C7 A7 Dm7 Bbmaj7 Gm7|A7 Dm", A_1[1][:4] + [PC, A_1[1][5]] + [
    "0:D6/2 2:Bb5/2 4:G5/2 6:Bb5/2 8:A5/2 10:G5/2 12:E5/2 14:C#5/2", "0:D5/3 3:F5/3 6:E5/2 8:D5/8"])
VB = [V1, V2, "0:E5/2 2:G5/2 4:C6/2 6:E5/2 8:G5/2 10:C6/2 12:D6/2 14:C6/2", "0:A5/3 3:G5/3 6:E5/2 8:C#5/6",
      V1, "0:Bb5/3 3:A5/3 6:Bb5/2 8:D6/8"]
B_1 = ("Dm Bbmaj7 C A7 Dm Bbmaj7 Gm7 A7", VB + ["0:D6/3 3:Bb5/3 6:G5/2 8:Bb5/4 12:G5/4", "0:E5/2 2:E5/2 4:G5/2 6:E5/2 8:A5/6"])
B_2 = ("Dm Bbmaj7 C A7 Dm Bbmaj7 Gm7|A7 Dm", VB + ["0:D6/3 3:Bb5/3 6:G5/2 8:E5/3 11:G5/3 14:C#5/2", "0:D5/2 2:D5/2 4:F5/2 6:E5/2 8:D5/8"])

# EL PELOTEO: círculo de quintas; del 5 en adelante, el mismo, al doble
PEL = ("Gm7 C7 Fmaj7 Bbmaj7 Em7b5|A7 Dm7|Gm7 C7|Fmaj7 Bbmaj7|A7", [
    "0:G4/2 2:Bb4/2 4:F5/2 6:G4/2 8:Bb4/2 10:F5/2 12:G5/2 14:F5/2", "0:E5/2 2:E5/2 4:G5/2 6:E5/2 8:C6/4 12:Bb5/2 14:G5/2",
    "0:F4/2 2:A4/2 4:E5/2 6:F4/2 8:A4/2 10:E5/2 12:F5/2 14:E5/2", "0:D5/2 2:D5/2 4:F5/2 6:D5/2 8:Bb5/4 12:A5/2 14:F5/2",
    "0:G5/2 2:G5/2 4:Bb5/2 6:G5/2 8:A5/3 11:C#6/3 14:G6/2", "0:F5/2 2:F5/2 4:A5/2 6:F5/2 8:G5/3 11:Bb5/3 14:F6/2",
    "0:E5/2 2:E5/2 4:G5/2 6:E5/2 8:F5/3 11:A5/3 14:E6/2", "0:D5/2 2:D5/2 4:F5/2 6:D5/2 8:E5/3 11:A5/3 14:C#6/2"])

# EL ESTRIBILLO: Re Mi Fa Sol | Fa Mi Re, con el dibujo largo-paso-caída del puente de Persecución, sobre VI V i VII
ALTO = ["0:D6/6 6:C6/2 8:Bb5/2 10:C6/2 12:D6/4", "0:E6/6 6:D6/2 8:C#6/8", "0:F6/6 6:E6/2 8:D6/4 12:F6/4", "0:G6/6 6:F6/2 8:E6/8"]
CIERRE = ["0:F6/4 4:D6/2 6:Bb5/2 8:F6/4 12:D6/4", "0:E6/4 4:C#6/2 6:A5/2 8:E6/8",
          "0:D6/3 3:Bb5/3 6:D6/2 8:C#6/3 11:E6/3 14:C#6/2", "0:D6/8"]
H_C = "Bbmaj7 A7 Dm7 C7 Bbmaj7 A7 Gm|A7 Dm"
# (debajo, sin el Si♭ que tuffi pasa sobre La7 y Rem7: es la nota de la melodía, no del acorde, y ahí roza con el coro y el bajo)
abajo = [sube(x, -12) for x in TF]
abajo[1] = abajo[1].replace('12:Bb4/2', '12:G4/2'); abajo[2] = abajo[2].replace('12:Bb4/2 14:A4/2', '12:A4/2 14:F4/2')
CONTRA = abajo + [abajo[0], "0:A3/2 2:C#4/2 4:G4/2 6:A3/2 8:C#4/2 10:G4/2 12:A4/4",
                  "0:Bb4/3 3:G4/3 6:Bb4/2 8:A4/3 11:C#5/3 14:A4/2", "8:D4/2 10:F4/2 12:A4/4"]
CONTRA_B = [sube(x, -24) for x in ALTO[:2]] + ["0:F4/8 8:D4/4 12:F4/4", sube(ALTO[3], -24)] + CONTRA[4:]
C_A, C_B = (H_C, ALTO + CIERRE), (H_C, TF + CIERRE)
# C2 de la A: se dicen el nombre (tuffi, un compás; Persecución contesta sobre el V y el VII de tuffi)
NOMBRES = (H_C, [TF[0][:-len("14:D5/2")] + "14:F5/2", "0:C#5/2 2:C#5/2 4:E5/2 6:C#5/2 8:A5/4 12:G5/2 14:E5/2",
                 TF[2], "0:G5/2 2:G5/2 4:Bb5/2 6:G5/2 8:C6/4 12:E6/4"] + CIERRE)

# LA RISITA: tres golpes con la célula de tuffi (1ª-3ª-7ª en 3+3+2), y se va de puntillas
RISA = ("Dm7 Dm7 Gm7 Gm7 C7 C7 A7 A7", [
    "0:D5/2 3:F5/2 6:C6/4", "0:Bb5/2 2:A5/2 4:G5/2 6:A5/2 8:F5/2 10:E5/2 12:D5/3",
    "0:G5/2 3:Bb5/2 6:F6/4", "0:Eb6/2 2:D6/2 4:C6/2 6:D6/2 8:Bb5/2 10:A5/2 12:G5/3",
    "0:C5/2 3:E5/2 6:Bb5/4", "0:A5/2 2:G5/2 4:F5/2 6:G5/2 8:E5/2 10:D5/2 12:C5/3",
    "0:A4/2 3:C#5/2 6:G5/4", "0:F5/2 2:E5/2 4:D5/2 6:E5/2 8:C#5/4"])
# EN PERSONA: el gancho al doble de lento
PERS = ("Dm7 Dm7|Bbmaj7 Gm7 Gm7 Bbmaj7 Dm Eb A7", [
    "0:D5/4 4:D5/4 8:F5/4 12:D5/4", "0:C6/8 8:Bb5/4 12:A5/4", "0:G5/4 4:G5/4 8:Bb5/4 12:G5/4", "0:F6/8 8:D6/4 12:Bb5/4",
    "0:D6/6 6:C6/2 8:Bb5/4 12:D6/4", "0:A5/4 4:D6/4 8:F6/8", "0:Eb6/6 6:D6/2 8:Eb6/4 12:Bb5/4", "0:C#6/4 4:E6/4 8:A5/6"])
# LA ESCALERA: la alarma de Persecución (La Re La Re') de tres en tres; Re Sol La Si♭ Si
ESC = ("Dm7 Dm7 Gm7 Gm7 A7 Bb B7 B7", [
    "0:A5/2 2:D5/2 4:F5/2 6:A5/2 8:D5/2 10:F5/2 12:D6/4", "0:D5/2 2:D5/2 4:F5/2 6:D5/2 8:A5/8",
    "0:Bb5/2 2:D5/2 4:G5/2 6:Bb5/2 8:D5/2 10:G5/2 12:D6/4", "0:G5/2 2:G5/2 4:Bb5/2 6:G5/2 8:D6/8",
    "0:C#6/3 3:A5/3 6:C#6/2 8:E6/8", "0:D6/3 3:Bb5/3 6:D6/2 8:F6/8", "0:D#6/3 3:B5/3 6:D#6/2 8:F#6/8", "0:F#6/2 4:D#6/2 8:B5/2"])


def vuelta(v):
    ch, mel = intro(v)
    return ("Em7 A7 " + ' '.join(ch.split()[2:]), ["0:E5/2 2:E5/2 4:G5/2 6:E5/2 8:D6/4 12:B5/4", "0:C#6/4 4:A5/2 6:C#6/2 8:E6/4 12:C#6/4"] + mel[2:])


def partes(v):
    mi = lambda s: (sube_ac(s[0], 2), [sube(x, 2) for x in s[1]])
    a, a2, c = (A_1, A_2, C_A) if v == 'A' else (B_1, B_2, C_B)
    c2 = NOMBRES if v == 'A' else C_B                                # (y el C3, en las dos, la línea larga sobre tuffi: lo más alto, al final)
    return [(t, ch, mel, 16, '') for t, (ch, mel) in (
        ('intro', intro(v)), ('A', a), ('A2', a2), ('B', PEL), ('C', c), ('S', RISA), ('H', PERS), ('E', ESC), ('C2', mi(c2)), ('C3', mi(C_A)), ('R', vuelta(v)))]


def contrapunto(sg, v):
    """la segunda voz de los estribillos: [(compás, paso, nota, dur)]"""
    out = []
    for b0 in sg.starts:
        tag = sg.tag[b0 - 1]
        if tag not in ('C', 'C2', 'C3'): continue
        x = CONTRA if v == 'A' or tag == 'C3' else CONTRA_B
        for i, txt in enumerate(x):
            if v == 'A' and tag == 'C2' and i < 4: continue
            out += W.P(b0 + i, sube(txt, 0 if tag == 'C' else 2))
    return out


# ══ EL PARECIDO (nota por nota) ══════════════════════════════════════════════════════════════════════════════════
def en_linea(mel):
    """[(semicorchea, nota)]"""
    return [((b - 1) * 16 + st, n) for b, st, n, d in mel]


def fuentes():
    per = [m for i, x in enumerate(K.XA + [K.XE1] + K.XA + [K.XE2] + K.XB) for m in W.P(i + 1, x)]
    tuf = [m for i, x in enumerate(T.THEME + T.HYMN) for m in W.P(i + 1, x)]
    return {'Persecución': en_linea(per), 'tuffi': en_linea(tuf), 'Ajuste': en_linea(JF.cancion('evil_monster_boss', 'A').mel)}


def compartido(mia, suya, minimo=6):
    """% de notas de `mia` que están en una serie de ≥ `minimo` notas seguidas iguales (mismos intervalos Y mismos tiempos,
    en cualquier tono) a una de `suya`; y la serie más larga"""
    s = lambda q: [(b[0] - a[0], b[1] - a[1]) for a, b in zip(q, q[1:])]
    a, c = s(mia), s(suya)
    dentro, mejor, fila = set(), 0, [0] * (len(c) + 1)
    for i, p in enumerate(a):
        fila = [0] + [fila[j] + 1 if p == q else 0 for j, q in enumerate(c)]
        m = max(fila)
        if m + 1 >= minimo: dentro |= set(range(i - m + 1, i + 2))
        if m: mejor = max(mejor, m + 1)
    return 100 * len(dentro) / len(mia), mejor


def parecido(v):
    fs = fuentes()
    sg = JF.cancion(TRACK, v)
    filas = {f'Cara a Cara {v}': en_linea(sg.mel), f'  + el contrapunto {v}': None, 'Ajuste de Cuentas': fs['Ajuste']}
    print('  PARECIDO nota por nota (% de notas en series de ≥ 6 iguales en intervalo y ritmo / la serie más larga):')
    for k, q in filas.items():
        if q is None:
            c = en_linea(contrapunto(sg, v))
            print(f'   {k:22s} ' + ' · '.join('%s %.0f %% / %d' % ((f,) + compartido(c, fs[f])) for f in fs)); continue
        print(f'   {k:22s} ' + ' · '.join('%s %.0f %% / %d' % ((f,) + compartido(q, fs[f])) for f in fs if not (f == 'Ajuste' and k.startswith('Ajuste'))))
    print('  series de 7 intervalos con otras pistas:', {k: x for k, x in PT.parecidos(sg, TRACK).items() if k != TRACK} or 'ninguna')


def partitura(v):
    sg = JF.cancion(TRACK, v)
    for b0 in sg.starts:
        L = sg.slen[b0 - 1]; tag = sg.tag[b0 - 1]
        mel = [m for m in sg.mel if b0 <= m[0] < b0 + L]
        sub = T.melody_numbers(sg, (tag,))
        print(f'── {tag}: {sub["lo"]}-{sub["hi"]} acorde {100 * sub["ct"]:.0f} grado {100 * sub["step"]:.0f} repetidas {100 * sub["rep"]:.0f} largas {100 * sub["long"]:.0f}')
        esc = lambda b: MI_M if en_mi(sg, b) else RE_M
        print('   fuera del tono:', [(sg.pos[b - 1], st, J.nm(n)) for b, st, n, d in mel if n % 12 not in esc(b) | sg.tones(b, st)] or 'nada',
              '· salto a la siguiente:', (lambda x: x[0][2] - mel[-1][2] if x else '-')([m for m in sg.mel if m[0] >= b0 + L]))
    lb, lo, out, off = J.check(sg)
    d = lambda q: f'{sg.tag[q[0] - 1]}{sg.pos[q[0] - 1]}.{q[1]} {q[2]}'
    print('largas', [d(q) for q in lb], 'sueltas', [d(q) for q in lo])
    con = contrapunto(sg, v)
    mal = []
    for b, st, n, dd in sg.mel:
        for c, s2, m, d2 in con:
            if b == c and min(st + dd, s2 + d2) - max(st, s2) >= 2 and (n - m) % 12 in (1, 6, 11): mal.append(f'{sg.tag[b - 1]}{sg.pos[b - 1]}.{max(st, s2)} {J.nm(n)}/{J.nm(m)}')
    print('melodía / contrapunto (2ª menor, 7ª mayor, tritono):', mal or 'nada')
    parecido(v)


# ══ EL ARREGLO ═══════════════════════════════════════════════════════════════════════════════════════════════════
EB = JF.EB
FAGOT_K = 'fagotgm'
I_PUNTILLAS = {'vol': [13, 9, 6, 3], 'sus': 2, 'duty': 0.25}
I_CONTRA = {'vol': [12, 15, 14, 13, 12, 11], 'sus': 10, 'duty': 2}
JF.CHIP['contra'] = 'onda'                                           # (el contrapunto: caña del N163)
JF.DOBLES = JF.DOBLES + ('contra',)                                  # (cuenta como melodía en los números de la mezcla)


def en_mi(sg, b):
    return sg.tag[b - 1] in ('C2', 'C3') or (sg.tag[b - 1] == 'E' and sg.pos[b - 1] >= 7) or (sg.tag[b - 1] == 'R' and sg.pos[b - 1] == 1)


def es_tuffi(tag, k, v):
    """¿de quién es el compás? (los dos que se turnan)"""
    return (tag == 'B' and k in (1, 3)) or (tag == 'C2' and v == 'A' and k in (1, 3))


def voz(sg, R, v):
    for b, st, n, d in sg.mel:
        tag, k = sg.tag[b - 1], sg.pos[b - 1]
        corto = 0.86 if d <= 2 else 0.94
        if tag == 'S':                                               # de puntillas: seco, con xilófono
            R.chip('lead', b, st, n, d, JF.I_VOZ if k % 2 else I_PUNTILLAS, release=2, gate=0.8)
            R.gm('xilo', JF.XYLO, b, st, n, min(d, 2), 98, gate=0.8)
            if k % 2: R.chip('sawlead', b, st, n - 12, d, JF.I_SIERRA, q=F.q_saw, release=2, gate=0.8)
            continue
        lento = tag == 'H' or (tag in ('intro', 'R') and k <= 4 and not (tag == 'R' and k <= 2))
        if lento: R.gm('horn', JF.HORNS if v == 'A' else JF.TRUMPET, b, st, n, d, 108, gate=0.95)
        if v == 'A' or tag == 'B':
            if not lento or tag == 'H': R.chip('lead', b, st, n, d, JF.I_VOZ, release=2, gate=corto)
        elif not lento: R.gm('horn', JF.TRUMPET, b, st, n, d, 106, gate=corto)
        R.chip('sawlead', b, st, n - 12, d, JF.I_SIERRA, q=F.q_saw, release=2, gate=corto)
        if tag in ('A2', 'C2', 'C3', 'R') or (v == 'B' and not lento and tag != 'B'): R.chip('dbl', b, st, n, d, J.I_DBL, release=2)
        if es_tuffi(tag, k, v): R.chip('cita', b, st, n, d, JF.I_CAMPANA, q=F.q_n163, release=3)       # (tuffi, con su campana)
    for b, st, n, d in contrapunto(sg, v): R.chip('contra', b, st, n, d, I_CONTRA, q=F.q_n163, release=2, gate=0.9)


def bajo(sg, R, b, v, modo='corcheas'): JF.ev_bajo(sg, R, b, v, modo)


def golpes(sg, R, b, sts, vel=96, d=1, key='stab2'):
    for st in sts: R.acorde(key, JF.BRASS, b, st, d, vel, 54, gate=0.7)


def rotor(sg, R, b, vs):
    """EL ROTOR de su espalda: la célula de tuffi en semicorcheas flojas"""
    JF.helice(sg, R, b, vs, 'rotor')


def final(sg, R, b):
    """el último compás de la intro, de E y de R: 0 4 8 y medio compás vacío"""
    r = JF.raiz(sg, b, 0, EB)
    for i, st in enumerate((0, 4, 8)):
        R.sl(b, st, r - (0, 0, 12)[i], 2, 108 + 5 * i)
        R.kick(b, st); R.snare(b, st, 0.7 + 0.12 * i)
        golpes(sg, R, b, (st,), 100 + 5 * i, 2); R.quinta(b, st, 2, 104, 0.8); R.timp(b, st, sg.chord(b, 0)[0], 3, 106 + 5 * i)
    R.golpe(b, 8, 108); R.subida(b)


def banda(sg, R, v):
    todo, casa = sg.scale, sg.tonic
    for b in range(1, sg.NB + 1):
        sg.scale, sg.tonic = (MI_M, (4, JF.MIN)) if en_mi(sg, b) else (RE_M, casa)          # (el bajo busca la nota del tono en que está)
        compas(sg, R, v, b)
    sg.scale, sg.tonic = todo, casa


def compas(sg, R, v, b):
    tag, k, L = sg.tag[b - 1], sg.pos[b - 1], sg.slen[b - 1]
    if k == L and tag in ('intro', 'E', 'R'): return final(sg, R, b)
    r = JF.raiz(sg, b, 0, EB)
    chug = lambda vel, ac=(0, 6, 12): [R.quinta(b, st, 2, vel if st in ac else vel - 22, 0.85 if st in ac else 0.45) for st in range(0, 16, 2)]
    pah = lambda vel, sts=(2, 6, 10, 14): [R.acorde('pizz', JF.PIZZ, b, st, 2, vel, 58, gate=0.7) for st in sts]
    if tag == 'intro' and k <= 2:                                    # sube de la cantera: el rotor arranca
        for st in ((0, 8) if k == 1 else (0, 4, 8, 12)): R.sl(b, st, 38, 4 if k == 1 else 2, 100 + 4 * k); R.kick(b, st, 0.9)
        for st in range(0, 16, 4 if k == 1 else 2): R.hat(b, st, [6, 3, 1], 5)
        rotor(sg, R, b, 0.7 + 0.25 * k); R.colchon(b, 'trem', JF.TREM, 60 + 8 * k)
        if k == 1: R.golpe(b, 0, 112); R.crash(b); R.timp(b, 0, 2, 12, 112); R.taiko(b, 0, 112)
        else: R.colchon(b, 'coro', JF.CHOIR, 66, 57); R.redoble(b, 8, 0.2, 0.95); R.subida(b)
    elif tag in ('intro', 'R'):
        lleno = tag == 'R' or k >= 5
        bajo(sg, R, b, v, 'corcheas' if lleno or v == 'B' else 'tuffi'); JF.ev_bateria(sg, R, b, 2 if lleno else 1, k, v); rotor(sg, R, b, 0.9)
        R.colchon(b, 'trem', JF.TREM, 72)
        if not lleno or k in (3, 4): R.colchon(b, 'coro', JF.CHOIR, 70, 57); golpes(sg, R, b, (0, 6, 12), 94)
        if lleno: JF.ev_quintas(sg, R, b, 88)
        if k in (3, 5) or (tag == 'R' and k == 1): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 5, 112)
        if k == 3: R.golpe(b, 0, 108)
        if k == L - 1: R.redoble(b, 8, 0.35, 0.95); R.toms(b)
    elif tag in ('A', 'A2'):
        lleno = tag == 'A2'
        bajo(sg, R, b, v); JF.ev_bateria(sg, R, b, 2 if lleno else 1, k, v); JF.ev_quintas(sg, R, b, 92 if not lleno else 88)
        pah(84); rotor(sg, R, b, 0.7)
        if lleno: R.colchon(b); R.colchon(b, 'trem', JF.TREM, 72)
        if k in (4, 8) or (lleno and k in (2, 6)): golpes(sg, R, b, (8, 11, 14), 88)               # (la banda empuja donde la melodía se queda)
        if k == 1: R.crash(b); R.timp(b, 0, 2, 4, 112); R.golpe(b, 0, 104)
        if k == L: R.toms(b, 86)
    elif tag == 'B':                                                 # EL PELOTEO
        if k <= 4:
            if es_tuffi(tag, k, v):                                  # tuffi: la banda en su 3+3+2
                for st, d in ((0, 3), (6, 3), (12, 2)): R.sl(b, st, JF.raiz(sg, b, st, EB), d, 112); R.kick(b, st, 0.95)
                R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, EB), 2, 98)
                golpes(sg, R, b, (0, 6, 12), 92); R.snare(b, 4, 0.7); R.snare(b, 12, 0.9)
                for st in range(0, 16, 2): R.hat(b, st, JF.HAT)
            else:                                                    # Persecución: su máquina
                bajo(sg, R, b, 'A'); JF.ev_bateria(sg, R, b, 2, k, 'A'); JF.ev_quintas(sg, R, b, 90, (0, 6, 8, 14))
            R.colchon(b)
        else:                                                        # al doble: medio compás cada uno
            for st in range(0, 14, 2): R.sl(b, st, JF.raiz(sg, b, st, EB) + (12 if st % 4 == 2 and st < 8 else 0), 2, 112 if st in (0, 8) else 98)
            R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, EB), 2, 100)
            JF.ev_bateria(sg, R, b, 3 if k > 6 else 2, k, 'A'); golpes(sg, R, b, (8, 11, 14), 92 + k)
            if k > 5: R.quinta(b, 0, 4, 92, 0.8)                     # (en el 5 no: Mim7♭5 no tiene la 5ª justa)
            R.colchon(b); R.colchon(b, 'trem', JF.TREM, 58 + 3 * k)
            if k == L: R.redoble(b, 8, 0.3, 0.95); R.subida(b)
        if k in (1, 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 4, 110)
    elif tag == 'S':                                                 # LA RISITA
        if k % 2:                                                    # tres golpes, y nada
            for i, st in enumerate((0, 3, 6)):
                R.sl(b, st, r + (0, 0, 12)[i], 2, 106 + 4 * i); R.kick(b, st); R.snare(b, st, 0.55 + 0.15 * i); golpes(sg, R, b, (st,), 94 + 4 * i)
            for st in (10, 12, 14): R.hat(b, st, JF.HAT_F)
            R.sl(b, 8, r, 4, 86)                                     # (que no quede un hueco mudo)
            R.sl(b, 12, r + 7 if sg.chord(b, 0)[1][2] == 7 else r, 2, 88); R.sl(b, 14, r, 2, 92)
            if k in (1, 5): R.crash(b)
        else:                                                        # de puntillas
            for st in (0, 4, 8, 12) if k < L else (0, 4): R.sl(b, st, r + (7 if st in (4, 12) else 0), 2, 92); R.kick(b, st, 0.6)
            pah(80, (2, 6, 10, 14) if k < L else (2, 6))
            for st in range(0, 16, 2): R.hat(b, st, JF.HAT_F)
            for st in (4, 12): R.snare(b, st, 0.4)
            if k == L: R.redoble(b, 8, 0.2, 0.95); R.sl(b, 12, JF.acercarse(sg, R, b, 12, 4, EB), 4, 100); R.subida(b)
        rotor(sg, R, b, 0.6)
    elif tag == 'H':                                                 # EN PERSONA: a medio tiempo
        R.sl(b, 0, r, 6, 114); R.sl(b, 6, r, 2, 96); R.sl(b, 8, JF.raiz(sg, b, 8, EB) + (12 if r < 44 else 0), 4, 104); R.sl(b, 12, JF.raiz(sg, b, 12, EB), 2, 98)
        R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, EB), 2, 98)
        R.kick(b, 0, 1.1); R.kick(b, 6, 0.8); R.kick(b, 14, 0.6); R.snare(b, 8, 1.0); R.taiko(b, 0, 112); R.taiko(b, 6, 92); R.taiko(b, 12, 98, 45)
        for st in range(0, 16, 2 if k < 5 else 1): R.hat(b, st, [5, 2] if st % 4 == 0 else JF.HAT_F, 2, 1)
        R.colchon(b, 'coro', JF.CHOIR, 74, 57); R.colchon(b, 'trem', JF.TREM, 68 + k); rotor(sg, R, b, 0.7)
        R.quinta(b, 0, 6, 96); R.quinta(b, 8, 6, 90)
        if k in (1, 5, 7): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 6, 114)
        if k in (1, 7): R.golpe(b, 0, 110)
        if k == L: R.redoble(b, 8, 0.25, 0.9)
    elif tag == 'E':                                                 # LA ESCALERA
        for st in range(0, 14, 2): R.sl(b, st, r + (12 if k >= 5 and st % 4 == 2 and r < 46 else 0), 2, 110 if st in (0, 6, 12) else 92)
        R.sl(b, 14, JF.acercarse(sg, R, b, 14, 2, EB), 2, 100)
        if k <= 4:
            for st in (0, 6, 12): R.kick(b, st, 0.95)
            R.snare(b, 4, 0.7); R.snare(b, 12, 0.8)
            for st in range(16): R.hat(b, st, JF.HAT if st % 2 == 0 else [2, 1])
        else:
            for st in (0, 4, 8, 12): R.kick(b, st)
            for st in range(0, 16, 2) if k < 7 else range(16): R.snare(b, st, 0.3 + 0.045 * st if k < 7 else 0.35 + 0.04 * st)
        R.colchon(b, 'trem', JF.TREM, 60 + 3 * k); rotor(sg, R, b, 0.8)
        if k >= 5: R.colchon(b, 'coro', JF.CHOIR, 66 + 2 * k, 57); golpes(sg, R, b, (0, 3, 6), 92 + k); R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 6, 104 + k)
        if k == 1: R.crash(b)
    else:                                                            # EL ESTRIBILLO
        alto = tag != 'C'
        if k == 4 and not (tag == 'C2' and v == 'A'): JF.camina(sg, R, b, EB)      # el bajo del usuario
        else: bajo(sg, R, b, v)
        JF.ev_bateria(sg, R, b, 3 if alto else 2, k, v)
        golpes(sg, R, b, (0, 6, 12), 98); chug(98 if alto else 90); rotor(sg, R, b, 0.6)
        if k != 4: R.colchon(b, 'coro', JF.CHOIR, 74 if alto else 68, 57); R.colchon(b, 'trem', JF.TREM, 76 if alto else 70)
        if alto: R.taiko(b, 0, 108); R.taiko(b, 6, 90); R.taiko(b, 12, 98, 45)
        if k in (1, 5): R.crash(b); R.timp(b, 0, sg.chord(b, 0)[0], 4, 114)
        if k == 1: R.golpe(b)
        if k == L: R.toms(b, 92)


JF.PISTAS[TRACK] = dict(secs=partes, scale=RE_M | MI_M, tonic=(2, JF.MIN), title='Cara a Cara', env='DUELO',
                        bpm={'A': 175, 'B': 175}, fr={'A': 5, 'B': 5}, vname={'A': 'a_cara', 'B': 'del_reves'})
JF.ARREGLO[TRACK] = (voz, banda)
COMUN = {'contra': -7.8, 'stab': -10.5, 'stab2': -11, 'coro': -13, 'trem': -11, 'cita': -10, 'gtr': -11.5, 'snare': -1, 'pizz': -10}
JF.LV[TRACK] = {'A': {**COMUN, 'lead': -2, 'sawlead': -3.5}, 'B': {**COMUN, 'lead': -2, 'sawlead': -4, 'horn': -1, 'dbl': -9}}


if __name__ == '__main__':
    import soundfile as sf
    vs = [a for a in sys.argv[1:] if a in 'AB'] or ['A', 'B']
    for v in vs:
        if os.environ.get('PARTITURA'): print(f'════ {v}'); partitura(v); continue
        res = JF.construye(TRACK, v)
        JF.informe(TRACK, v, *res)
        sg, R, y, n, at = res[0], res[1], res[4], res[5], res[6]
        print('  choques entre voces del acompañamiento:', TU.entre_voces(sg, R, JF.VOCES + ('xilo', 'cita', 'hit', 'timp', 'taiko', 'revcym')) or 'ninguno')
        parecido(v)
        if os.environ.get('REPORT'): continue
        os.makedirs(PRUEBAS, exist_ok=True)
        base = os.path.join(PRUEBAS, f'{TRACK}_{v}_{JF.PISTAS[TRACK]["vname"][v]}')
        J.enc(np.concatenate([y, y[at:]]), base + '_preview.ogg')
        J.enc(np.concatenate([y[-8 * SR:], y[at:at + 8 * SR], np.zeros((SR, 2))] * 2), base + '_costura.ogg')
        print(f'  previas en {PRUEBAS}')
        if os.environ.get('INSTALL') and os.environ.get('DUELO', 'A') == v:
            sal = os.path.join(F.MUSIC_DIR, 'bosses', TRACK)
            J.export(y, at, sal); J.write_mid(os.path.join(F.MID_DIR, TRACK + '.mid'), sg, R)
            JF.mide_ogg(sal)
            i, l = (sf.read(f'{sal}_{p}.ogg')[0] for p in ('intro', 'loop'))
            J.enc(np.concatenate([i, l, l, l[:20 * SR]]), os.path.join(PRUEBAS, f'{TRACK}_INSTALADA_en_bucle.ogg'))      # (los .ogg del juego, en bucle)
