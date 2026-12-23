#!/usr/bin/env python3
# tools/music/tienda.py
# La música de la TIENDA de la campaña Flappy (id `flappy_shop`, "Trato Hecho"): la misma en todas las zonas, así que no lleva
# nada de ninguna. La La mayor (ningún nivel ni mapa la usa; solo un bonus), 112,5 BPM a pulso recto, bucle de 48 compases =
# 102,4 s, UN archivo sin intro (como los mapas).
#
# LA IDEA, "el regateo": la armonía es una rueda de dominantes (La · Fa#7 · Si7 · Mi7), que la banda sonora no tenía: cada
# acorde le pide algo al siguiente, como quien regatea. EL PREGÓN (la melodía) es una frase de 2 compases que charla
# (Mi-Do#-Mi, Fa#-Mi, Do#…) y se repite entera un tono más abajo: rebaja. Acaba en La: la 1ª vez el La sube medio tono al
# La#, la 2ª baja al Sol#.
#
# Forma (rondó; dos melodías y un diálogo, 6 frases de 8):
#   A    el pregón, ligero; acaba en pregunta (Mi7)            · A'  cierra en La; entra el colchón
#   B    EL CHISME: en voz baja («¿sabes qué…?»: entra tras el pulso y repite nota); el GIRO OSCURO (Fa, el ♭VI), una vez
#   A''  el pregón con la octava y contracanto, y un final que sube más
#   H    EL REGATEO: la cabeza del pregón partida en dos voces con la banda a golpes. El tendero pide y va bajando por
#        semitonos (Si · La# · La · Sol# · Sol · Fa#), el cliente ofrece y va subiendo (Sol# · La# · Si · Re · Mi · Fa#): en el
#        compás 6 los dos dicen Fa#. TRATO HECHO (7-8): juntos, dos golpes, un respiro y caen las monedas
#   B'   el chisme en la CAJA DE MÚSICA, casi sin batería: el guiño de la campaña, LA LLAMADA en Re tal como abre
#        "Cielo Abierto" (La-Re-Fa#-La), y la vuelta (Si7 · Mi7) al pregón
# Acento: LA MONEDA (campanita del N163 en zigzag, 3ª · raíz · 5ª, solo notas del acorde) y solo donde la melodía descansa.
#
# Dos variantes, la misma composición:
#   A "mostrador"   la casa: pulso cantarín, bajo de triángulo «um» y acordes «chac» (pizzicato + pianito del N163), caja
#                   china que tamborilea en el mostrador, escobillas suaves
#   B "trastienda"  más atrevida: HABANERA (bajo 3+1+2+2), trompeta con sordina de tendero (sobre un N163), clarinete de
#                   cliente, acordeón, castañuelas y pandereta
# Todo a tiempo: 5880 muestras por semicorchea = 8 frames justos del driver, y cada capa GM se adelanta su ataque medido
# (pantano.gm_a_tiempo). NO se ha escuchado: solo números.
#
#   ~/.venvs/fm-music/bin/python tools/music/tienda.py     previas A y B en FlappyMonster_pruebas/musica/tienda/ (+ LEEME.txt)
#   NOTAS=1 …                    solo las comprobaciones de las notas (sin sonido, rápido)
#   REPORT=1 …                   solo números
#   INSTALL=1 [TIENDA=A|B] …     además escribe assets/music/flappy/flappy_shop.ogg y tools/music/mid/flappy_shop.mid (A)
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import famicom as F
from famicom import SR, wavetable, q_n163, q_tri
import gloomy_nes as GN
import jungla_nes as J
import pantano as PT

MAJ, MIN, DOM = PT.MAJ, PT.MIN, PT.DOM
nm = J.nm
BPM, S16, FRAMES = 112.5, 5880, 8
ESCALA = {9, 11, 1, 2, 4, 6, 8}                                              # La mayor
PRUEBAS = os.path.join(os.environ.get('FM_PRUEBAS', os.path.expanduser('~/FlappyMonster_pruebas')), 'musica', 'tienda')
F.PATHS['flappy_shop'] = 'flappy/flappy_shop'

# ══ LA COMPOSICIÓN: "semicorchea:nota/duración" ══════════════════════════════════════════════════════════════════
PREGON = ["0:E5/2 2:C#5/1 3:E5/3 6:F#5/1 7:E5/3 10:C#5/2 12:A4/4",           # el pregón…
          "0:A#4/2 2:C#5/1 3:F#5/4 7:E5/1 8:C#5/4",
          "0:D#5/2 2:B4/1 3:D#5/3 6:E5/1 7:D#5/3 10:B4/2 12:A4/4",           # …y rebajado un tono
          "0:G#4/2 2:B4/1 3:E5/4 7:D5/1 8:B4/4"]
A = PREGON + ["0:E5/2 2:C#5/1 3:E5/3 6:F#5/1 7:G5/3 10:E5/2 12:C#5/4",
              "0:D5/2 2:F#5/1 3:A5/4 7:G#5/1 8:F#5/4",
              "0:E5/3 3:C#5/3 6:E5/2 8:F#5/3 11:E5/1 12:C#5/2 14:A#4/2",
              "0:B4/2 2:C#5/1 3:D#5/3 6:F#5/2 8:E5/3 11:D5/1 12:B4/4"]
A_CH = "A F#7 B7 E7 A7 D A|F#7 B7|E7"
A1 = PREGON + [A[4], A[5],
               "0:D#5/2 2:E5/1 3:F#5/3 6:D#5/2 8:E5/3 11:D5/1 12:B4/2 14:G#4/2",
               "0:C#5/2 2:B4/1 3:A4/5"]
A1_CH = "A F#7 B7 E7 A7 D B7|E7 A"
B = ["2:F#5/2 4:F#5/1 5:E5/1 6:F#5/2 8:A5/5",                                # ¿sabes qué…?
     "2:E5/2 4:E5/1 5:D5/1 6:E5/2 8:C#5/5",
     "2:D5/2 4:D5/1 5:C#5/1 6:D5/2 8:F#5/5",
     "2:C#5/2 4:C#5/1 5:B4/1 6:C#5/2 8:A4/5",
     "2:F#5/2 4:F#5/1 5:E5/1 6:F#5/2 8:A5/3 11:B5/1 12:A5/2 14:F#5/2",
     "2:F5/2 4:F5/1 5:E5/1 6:F5/2 8:C6/3 11:B5/1 12:A5/4",                   # Fa: el giro oscuro
     "0:G#5/6 6:F#5/2 8:E5/3 11:D5/5",
     "0:B4/2 2:D5/1 3:G#5/3 6:F#5/1 7:E5/4"]
B_CH = "D A Bm F#m D F E7 E7"
A2 = PREGON + ["0:E5/2 2:C#5/1 3:E5/3 6:F#5/1 7:G5/3 10:A5/2 12:C#6/4",
               "0:D6/3 3:C#6/1 4:D6/3 7:A5/1 8:F#5/4 12:A5/2",
               "0:F#5/3 3:D#5/1 4:F#5/2 6:A5/2 8:G#5/3 11:F#5/1 12:E5/2 14:D5/2",
               "0:C#5/2 2:B4/1 3:A4/5"]
H = ["0:B5/2 2:G#5/1 3:B5/3 8:G#4/2 10:B4/1 11:G#4/3",                       # pide (alto) y ofrece (bajo)
     "0:A#5/2 2:F#5/1 3:A#5/3 8:A#4/2 10:C#5/1 11:A#4/3",
     "0:A5/2 2:F#5/1 3:A5/3 8:B4/2 10:D#5/1 11:B4/3",
     "0:G#5/2 2:E5/1 3:G#5/3 8:D5/2 10:E5/1 11:D5/3",
     "0:G5/2 2:E5/1 3:G5/3 8:E5/2 10:G5/1 11:E5/3",
     "0:F#5/2 2:D5/1 3:F#5/3 8:F#5/2 10:A5/1 11:F#5/3",                      # los dos dicen Fa#
     "0:F#5/3 3:G#5/1 4:A5/3 7:F#5/1 8:E5/3 11:F#5/1 12:G#5/4",              # trato hecho
     "0:A5/2 2:E5/1 3:A5/3"]
H_CH = "C#7 F#7 B7 E7 A7 D B7|E7 A"
B1 = B[:4] + ["0:A4/4 4:D5/2 6:F#5/2 8:A5/6",                                # LA LLAMADA, como abre el mapa de la campaña
              "0:F#5/4 4:D#5/2 6:F#5/2 8:B4/6",
              "2:D5/2 4:D5/1 5:C#5/1 6:D5/2 8:G#5/3 11:F#5/1 12:E5/4",
              "0:D5/3 3:C#5/1 4:B4/4"]
B1_CH = "D A Bm F#m D B7 E7 E7"
SECS = [('A', A_CH, A, ''), ('A', A1_CH, A1, 'pad'), ('B', B_CH, B, 'pad'), ('A', A1_CH, A2, 'pad cm dbl'), ('H', H_CH, H, 'pad'),
        ('C', B1_CH, B1, 'pad')]
VAR = {'A': 'mostrador', 'B': 'trastienda'}
ROTULO = ['A', "A'", 'B (el chisme)', "A''", 'H (el regateo)', "B' (caja de música)"]


def acorde(t):
    m, s = t.endswith('m'), t.endswith('7')
    r = t.rstrip('m7')
    return (({'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}[r[0]] + r.count('#')) % 12, MIN if m else DOM if s else MAJ)


def cancion(v):
    J.TRACKS['flappy_shop'] = dict(bpm=BPM, scale=ESCALA, tonic=(9, MAJ),
                                   secs=lambda _: [(t, c.replace('7', ''), m, 16, x) for t, c, m, x in SECS])
    sg = J.Song('flappy_shop', v)
    sg.INTRO = 0
    sg.chords = [(tuple(acorde(x) for x in w.split('|')) * 2)[:2] for _, c, _, _ in SECS for w in c.split()]
    return sg


# ══ INSTRUMENTOS ═════════════════════════════════════════════════════════════════════════════════════════════════
P_PIZZ, P_CAJA, P_SORDINA, P_CLAR, P_ACORD = 45, 10, 59, 71, 21
WOOD_H, WOOD_L, SHAKER, TRI_AB, CASTA, PANDERO = 76, 77, 82, 81, 85, 54
ONDAS = PT.ONDAS + [wavetable([1.0, 0.1, 0.35, 0.05, 0.12]),                  # 5 pianito de juguete
                    wavetable([1.0, 0.0, 0.25, 0.45, 0.0, 0.12]),             # 6 moneda
                    wavetable([1.0, 0.6, 0.35, 0.25, 0.12, 0.06])]            # 7 el cliente (clara)
I_VOZ = PT.I_VOZ
I_SUSURRO = dict(PT.I_NIEBLA)                                                # el chisme: flauta redonda
I_CLIENTE = {'vol': [13, 14, 13, 12, 11, 11], 'sus': 10, 'vib': (14, 0.2, 6.0), 'duty': 7}
I_CAJA = {'vol': [12, 11, 9, 8, 7, 6, 5, 5, 4, 4, 3], 'sus': 3, 'duty': 5}
I_PIANITO = {'vol': [12, 10, 8, 6, 5, 4, 3, 2], 'sus': 1, 'duty': 5}
I_MONEDA = {'vol': [14, 11, 9, 7, 6, 5, 4, 3, 3, 2, 2], 'sus': 1, 'duty': 6}
ESCOBILLA, CASCARA, PLATO = [4, 3, 2, 1], [3, 1], [8, 7, 6, 5, 5, 4, 4, 3, 3, 2, 2, 1, 1]
MELODICAS = ('lead', 'susurro', 'cliente', 'caja')


class Rig(PT.Rig):
    def __init__(self, sg):
        super().__init__(sg)
        for k in ('susurro', 'cliente', 'caja', 'moneda', 'pn1', 'pn2'): self.Cn[k] = F.Chan(len(self.Cn['lead'].f))


def canta(sg, R, v, b):
    """La melodía: quién la toca en cada parte"""
    tag, var, k = sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1]
    for _, st, n, d in [m for m in sg.mel if m[0] == b]:
        if tag == 'H' and k <= 6 and st >= 8:                                # el cliente
            if v == 'B': R.gm('cliente_gm', P_CLAR, b, st, n, d, 100, gate=0.9)
            R.chip('cliente', b, st, n, d, I_CLIENTE, q=q_n163, gate=0.9, release=2)
        elif tag == 'C':                                                     # la caja de música
            R.gm('caja_gm', P_CAJA, b, st, n + 12, d, 96, gate=0.98)
            R.chip('caja', b, st, n, d, I_CAJA, q=q_n163, gate=0.98, release=5)
        elif tag == 'B':
            if v == 'B': R.gm('susurro_gm', P_CLAR, b, st, n, d, 90, gate=0.94)
            R.chip('susurro', b, st, n, d, I_SUSURRO, q=q_n163, release=3)
        else:
            if v == 'B': R.gm('lead_gm', P_SORDINA, b, st, n, d, 100, gate=0.92)
            R.chip('lead', b, st, n, d, I_VOZ if v == 'A' else PT.I_CANA, q=F.q_pulse if v == 'A' else q_n163, release=2)
        if 'dbl' in var or (tag == 'H' and k >= 7): R.chip('dbl', b, st, n + 12 if n < 84 else n, d, PT.I_OCT, release=2)


def moneda(sg, R, b, st0=12):
    """EL ACENTO: la moneda baila en zigzag (3ª · raíz · 5ª); calla si la melodía ataca o suena"""
    if any(bb == b and st + d > st0 for bb, st, n, d in sg.mel): return
    r, q = sg.chord(b, st0)
    raiz = 77 + (r - 77) % 12
    for st, n, d in ((st0, raiz + q[1], 1), (st0 + 1, raiz, 1), (st0 + 2, raiz + q[2], 2)):
        R.chip('moneda', b, st, n, d, I_MONEDA, q=q_n163, release=4)


def aproxima(sg, R, b, sig):
    """la nota del bajo que lleva a la raíz siguiente: por grado, del acorde o de la escala, sin chocar"""
    g, ac = PT.grave(sig), sg.tones(b, 14)
    c = [p for p in (g - 1, g + 1, g - 2, g + 2, g - 3, g + 3) if (p % 12 in ac or p % 12 in ESCALA and
         not {(p + 1) % 12, (p - 1) % 12} & ac) and not R.rub(b, 14, p, 2, MELODICAS)]
    return c[0] if c else PT.grave(sg.chord(b, 14)[0])


def arregla(sg, R, v):
    for b in range(1, sg.NB + 1): canta(sg, R, v, b)
    prev = 55
    atril = P_PIZZ if v == 'A' else P_ACORD

    def chac(b, st, d, vel, lo=57, cuantas=3):
        for n in PT.voces(sg.chord(b, st), lo, cuantas):
            if not R.rub(b, st, n, d, MELODICAS): R.gm('chac', atril, b, st, n, d, vel, gate=0.8)

    def pianito(b, st, d=1, vs=1.0):
        for ch, n in zip(('pn1', 'pn2'), PT.voces(sg.chord(b, st), 64, 2)):
            if not R.rub(b, st, n, d, MELODICAS):
                R.chip(ch, b, st, n, d, dict(I_PIANITO, vol=[x * vs for x in I_PIANITO['vol']]), q=q_n163, release=2)

    for b in range(1, sg.NB + 1):
        tag, var, k = sg.tag[b - 1], sg.var[b - 1], sg.pos[b - 1]
        ult, seg = k == sg.slen[b - 1], sg.sidx[b - 1]
        r, r2 = sg.chord(b, 0)[0], sg.chord(b, 8)[0]
        sig = sg.chords[b % sg.NB][0][0]
        t = lambda st: sg.t(b, st)
        bajo = lambda st, n, d, gate=0.88: PT.bajo(R, b, st, n, d, gate)
        golpes = tag == 'H' and k <= 6
        trato = tag == 'H' and ult
        # ── EL BAJO ──
        if trato:
            for st, d in ((0, 2), (3, 3)): bajo(st, PT.grave(r), d)
        elif golpes:
            for st in (0, 3, 8, 11): bajo(st, PT.grave(r), 2)
        elif tag == 'C':
            bajo(0, PT.grave(r), 8, 0.97); bajo(8, PT.grave(r + 7), 6 if ult else 8, 0.97)
        elif v == 'B':                                                       # la habanera
            for st, n, d in ((0, r, 3), (3, r, 1), (4, r + 7, 2), (6, r, 2), (8, r2, 3), (11, r2, 1), (12, r2 + 7, 2)): bajo(st, PT.grave(n), d)
            bajo(14, aproxima(sg, R, b, sig), 2)
        elif tag == 'B':
            bajo(0, PT.grave(r), 6, 0.97); bajo(6, PT.grave(r + 7), 2); bajo(8, PT.grave(r2), 6, 0.97); bajo(14, aproxima(sg, R, b, sig), 2)
        else:                                                                # «um» (y la 5ª, que se asoma)
            for st, n, d in ((0, r, 3), (6, r + 7, 2), (8, r2, 3)): bajo(st, PT.grave(n), d)
            bajo(14, aproxima(sg, R, b, sig), 2)
        # ── LOS ACORDES ──
        if golpes or trato:
            for st in (0, 3) if trato else (0, 3, 8, 11): chac(b, st, 2, 104)
        elif tag == 'A' or tag == 'H':
            if v == 'A':                                                     # «chac»: en 2 y 4, y un pianito que rebota
                for st in (4, 12): chac(b, st, 2, 88)
                for st in (6, 14): pianito(b, st, 1)
                if 'cm' in var:
                    for st in (2, 10): pianito(b, st, 1, 0.7)
            else:
                for st in (4, 6, 12, 14) if seg else (4, 12): chac(b, st, 2, 88 if st % 8 == 4 else 72)
        elif tag == 'B':
            vs = PT.voces(sg.chord(b, 0), 62, 4)
            for i, st in enumerate(range(0, 16, 2)):                         # el pianito, de puntillas
                n = vs[(0, 1, 2, 1, 3 % len(vs), 2, 1, 2)[i]]
                if not R.rub(b, st, n, 2, MELODICAS): R.chip('pn1', b, st, n, 2, dict(I_PIANITO, vol=[x * 0.75 for x in I_PIANITO['vol']]), q=q_n163, release=2)
            if v == 'B':
                for st in (4, 12): chac(b, st, 2, 70)
        elif tag == 'C' and not ult:
            for st in (4, 12): pianito(b, st, 2, 0.7)
        if 'pad' in var and not trato:                                       # (en el regateo, el colchón evita huecos mudos entre golpes)
            for h in (0, 1):
                for ch, n in zip(('pad1', 'pad2', 'pad3'), PT.voces(sg.chords[b - 1][h], 55)):
                    if not (ult and tag == 'C' and h) and not R.rub(b, h * 8, n, 8, MELODICAS):
                        R.chip(ch, b, h * 8, n, 8, PT.I_PAD, q=q_n163, gate=0.97, release=5)
        if 'cm' in var: prev = PT.contracanto(sg, R, b, prev)
        # ── LA MONEDA ──
        if trato:                                                            # …y caen todas en el cajón
            for i, st in enumerate((8, 9, 10, 11, 12, 13, 14)):
                R.chip('moneda', b, st, (88, 85, 81, 85, 81, 76, 81)[i], 1 if st < 14 else 2, I_MONEDA, q=q_n163, release=4)
            R.dr('metal', b, 8, TRI_AB, 90, 6)
        elif not golpes: moneda(sg, R, b)
        # ── LA BATERÍA: la caja china tamborilea en el mostrador; escobillas; nada que canse ──
        for st in range(16):
            if trato:
                if st in (0, 3): R.kick(b, st, 0.9); R.snare(b, st, 0.55)
                if st == 0: R.NZ['crash'].hit(t(0), 5, PLATO)
                continue
            if golpes:
                if st in (0, 8): R.kick(b, st, 0.8)
                if st in (3, 11): R.snare(b, st, 0.4)
                if st in (6, 7, 14, 15): R.dr('madera', b, st, WOOD_H if st < 8 else WOOD_L, 84 if st % 2 else 70)
                if k >= 4 and st % 2 == 0: R.NZ['hat'].hit(t(st), 2, CASCARA)
                continue
            if tag == 'C':
                if st in (4, 12) and not ult: R.NZ['hat'].hit(t(st), 3, ESCOBILLA)
                if st == 0 and k in (1, 5): R.dr('metal', b, 0, TRI_AB, 66, 6)
                if ult and st >= 12: R.dr('madera', b, st, WOOD_L if st % 2 else WOOD_H, 60 + 8 * (st - 12))
                continue
            suave = tag == 'B'
            if st in ((0, 8) if v == 'A' or suave else (0, 3, 8, 11)): R.kick(b, st, 0.55 if suave else 0.8 if st % 8 == 0 else 0.6)
            if st in (4, 12) and not suave: R.snare(b, st, 0.5 if seg != 3 else 0.62)
            if st in (4, 12) and suave: R.dr('madera', b, st, WOOD_L, 62)
            if v == 'A':
                if not suave and (st in (7, 10) and k % 2 == 0): R.dr('madera', b, st, WOOD_H if st == 7 else WOOD_L, 80)
                if st % 2 == 0 or (seg in (1, 3) and st % 4 == 3): R.NZ['hat'].hit(t(st), 2, ESCOBILLA if st % 4 == 2 else CASCARA)
            else:
                if not suave and st in (0, 3, 4, 6) or (st in (12, 13, 14) and k % 2 == 0 and not suave): R.dr('casta', b, st, CASTA, 84 if st % 4 == 0 else 66)
                if st % 4 == 2: R.dr('pandero', b, st, PANDERO, 66 if st % 8 == 2 else 80)
                if st % 4 == 0: R.NZ['hat'].hit(t(st), 2, CASCARA)
            if st == 0 and k == 1 and seg in (1, 3): R.NZ['crash'].hit(t(0), 5, PLATO)
            if ult and st >= 13: R.snare(b, st, 0.25 + 0.1 * (st - 13))


# ══ LA MEZCLA ════════════════════════════════════════════════════════════════════════════════════════════════════
LV = {'A': {'lead': 0, 'susurro': -1.5, 'cliente': 0, 'caja': -2, 'dbl': -11, 'cm': -5, 'bass': -3, 'chac': -1, 'piano': -5, 'pad': -6, 'moneda': -5,
            'kick': -1.5, 'snare': 0, 'hat': -13, 'crash': -13, 'madera': -4, 'metal': -9},
      'B': {'lead': 0, 'susurro': -1.5, 'cliente': 0, 'caja': -2, 'dbl': -12, 'cm': -5, 'bass': -3, 'chac': -3, 'piano': -6, 'pad': -7, 'moneda': -5,
            'kick': -2, 'snare': -2, 'hat': -16, 'crash': -13, 'madera': -4, 'metal': -9, 'casta': -5, 'pandero': -15}}
VOZ = ('lead', 'susurro', 'cliente', 'caja')
BATERIA = ('kick', 'snare', 'hat', 'crash', 'madera', 'metal', 'casta', 'pandero')
SIN_COLA = ('lead_gm', 'cliente_gm', 'susurro_gm', 'chac')


def construye(v):
    F.FRAME_S = S16 // FRAMES; F.FPS = SR / F.FRAME_S
    sg = cancion(v); R = Rig(sg)
    arregla(sg, R, v)
    n = sg.NB * 16 * S16
    if os.environ.get('NOTAS'): return sg, R, None, None, None, n, None
    L = n + 3 * SR
    from scipy.signal import butter, sosfilt
    cut = lambda x: x[:L] - x[0]
    onda = lambda *ks: sum(cut(F.render_wave(R.Cn[k], ONDAS) * 0.0075) for k in ks)
    pulso = lambda k: cut(F.pulse_dac(F.render_pulse(R.Cn[k])))
    ruido = lambda k: cut(F.tnd_dac(R.NZ[k].render() / 22638.0 * 12))
    cero = F.tnd_dac(np.full(R.NS, 64 / 22638.0))
    G, adv = {}, {}
    for d in (R.G, R.D):
        for k, r in d.items(): G[k], adv[k] = PT.gm_a_tiempo(r, L, 0.0, n, k in SIN_COLA)
    junta = lambda gm, chip, w: gm / GN.rms_on(gm) + w * chip / GN.rms_on(chip)
    S = {k: G[k] for k in G if not k.endswith('_gm')}
    for k in ('lead', 'susurro', 'cliente', 'caja'):
        chip = pulso(k) if k == 'lead' and v == 'A' else onda(k)
        S[k] = junta(G[k + '_gm'], chip, 0.55) if k + '_gm' in G else chip
    if v == 'B': S['chac'] = sosfilt(butter(1, 2200, btype='low', fs=SR, output='sos'), S['chac'])     # (el acordeón, sin filo)
    S.update(moneda=GN.delay(onda('moneda'), 3 * S16 / SR, 0.3, 2, 4000), piano=onda('pn1', 'pn2'), dbl=pulso('dbl'), cm=onda('cm'),
             pad=onda('pad1', 'pad2', 'pad3'), bass=cut(F.tnd_dac(F.render_tri(R.Cn['bass']) / 8227.0)),
             kick=cut(F.tnd_dac((R.dk + 64) / 22638.0) - cero), snare=cut(F.tnd_dac((R.sn + 64) / 22638.0) - cero) + ruido('snare'),
             hat=ruido('hat'), crash=ruido('crash'))
    hp = butter(2, 30, btype='high', fs=SR, output='sos')
    S = {k: GN.fold(sosfilt(hp, x), n) for k, x in S.items() if np.abs(x).max() > 1e-9}
    g = GN.level(S, {k: LV[v][k] for k in S}, 'lead')
    x = sum(S[k] * g[k] for k in S)
    lado = sum(w * S[k] * g[k] for k, w in (('chac', -0.3), ('piano', 0.35), ('moneda', 0.35), ('madera', -0.3), ('casta', 0.3), ('pandero', -0.3),
                                           ('hat', 0.2), ('cm', -0.2), ('cliente', 0.2)) if k in S)
    y = F.master(np.stack([x + lado, x - lado], 1), lufs=-11.5, ceiling=0.75)
    return sg, R, S, g, y, n, adv


# ══ LAS COMPROBACIONES (números: no oyen) ════════════════════════════════════════════════════════════════════════
def informe(v, sg, R, S, g, y, n, adv):
    from scipy.signal import butter, find_peaks, sosfilt, stft
    print(f'── flappy_shop "Trato Hecho" variante {v} "{VAR[v]}": {BPM} BPM, bucle {sg.NB} compases = {n / SR:.3f} s ({n} muestras)')
    largas, sueltas, fuera, _ = J.check(sg)
    c = PT.cuentas(sg, sg.mel)
    print(f'  melodía: {len(sg.mel)} notas, {nm(min(m[2] for m in sg.mel))}-{nm(max(m[2] for m in sg.mel))} · acorde {c["acorde"]:.0f} % (79-90) · por grado '
          f'{c["grado"]:.0f} % (20-44) · repetidas {c["repetidas"]:.0f} % (1-23) · largas {c["largas"]:.0f} % (11-46) · a contratiempo {c["contratiempo"]:.0f} %')
    print(f'  largas fuera del acorde {largas or "ninguna"} · sueltas {sueltas or "ninguna"} · fuera de la escala {fuera or "ninguna"}')
    for a, b0 in enumerate(sg.starts):
        m = [x for x in sg.mel if sg.sidx[x[0] - 1] == a]
        print(f'    {ROTULO[a]:20s} c{b0:<3d} {(b0 - 1) * 16 * S16 / SR:6.2f} s · ' + ' '.join(f'{k} {x:.0f}' for k, x in PT.cuentas(sg, m).items()))
    otras = [k for k in R.notes if k not in MELODICAS and not k.endswith('_gm') and k != 'dbl']
    for k in otras:
        cl = J.clashes(sg, sg.mel, R.notes[k])
        if cl: print(f'  choques melodía / {k}: {cl[:8]}')
    malas = [(k, int(a // 16) + 1, a % 16, nm(m)) for k in otras if k != 'bass' for a, b, m in R.notes[k] if m % 12 not in sg.tones(int(a // 16) + 1, a % 16)]
    print('  acompañamiento fuera del acorde:', malas or 'ninguno')
    print('  bajo, notas de 3 o más fuera de raíz / 5ª:', [(int(a // 16) + 1, a % 16, nm(m)) for a, b, m in R.notes['bass'] if b - a >= 3 and
          (m - sg.chord(int(a // 16) + 1, a % 16)[0]) % 12 not in (0, 7)] or 'ninguna')
    cn = lambda c: J.NAMES[c[0]] + {MIN: 'm', DOM: '7'}.get(c[1], '')
    bj = sorted(R.notes['bass'])
    for b in sg.starts[1:] + [sg.NB + 1]:
        d = b if b <= sg.NB else 1
        u = [m for m in sg.mel if m[0] <= b - 1][-1]; p = [m for m in sg.mel if m[0] >= d][0]
        b1 = [x for x in bj if x[0] < (b - 1) * 16][-1][2]; b2 = [x for x in bj if x[0] >= (d - 1) * 16][0][2]
        print(f'    {"COSTURA" if b > sg.NB else "cambio "} c{b - 1}→c{d}: {cn(sg.chords[b - 2][1])} → {cn(sg.chords[d - 1][0])} · melodía {nm(u[2])} → {nm(p[2])} '
              f'({p[2] - u[2]:+d}) · bajo {nm(b1)} → {nm(b2)} ({b2 - b1:+d})')
    print(f'  monedas: {len({int(q[0] // 16) for q in R.notes["moneda"]})} compases · series de 7 intervalos en común con otras pistas:',
          {k: x for k, x in PT.parecidos(sg, 'flappy_shop').items() if k != 'flappy_shop'} or 'ninguna')
    if y is None: return
    e = {k: np.mean((S[k] * g[k]) ** 2) for k in S}; tot = sum(e.values())
    grp = lambda ks: 100 * sum(e.get(k, 0) for k in ks) / tot
    print(f'  {F.loudness(y):.1f} LUFS, pico {np.abs(y).max():.2f}; energía: voz {grp(VOZ):.0f} %, batería {grp(BATERIA):.0f} %, bajo {grp(["bass"]):.0f} %')
    print('  ' + ' '.join(f'{k} {100 * x / tot:.1f}' for k, x in sorted(e.items(), key=lambda q: -q[1])))
    print('  capas GM adelantadas (ms): ' + ', '.join(f'{k} {1000 * a / SR:.0f}' for k, a in adv.items()))
    db = lambda x: 10 * np.log10(np.mean(x ** 2) + 1e-12)
    bp = butter(2, (1000, 5000), btype='band', fs=SR, output='sos')
    vz = sosfilt(bp, sum(S[k] * g[k] for k in VOZ))
    ac = sosfilt(bp, sum(S[k] * g[k] for k in S if k not in VOZ + BATERIA + ('dbl',)))
    bar = 16 * S16
    tr = [(ROTULO[i].split(' ')[0], (b - 1) * bar, (b + 7) * bar) for i, b in enumerate(sg.starts)]
    ref = db(y[tr[0][1]:tr[0][2]])
    print('  sonoridad vs la 1ª A (dB): ' + ' · '.join(f'{t} {db(y[a:b]) - ref:+.1f}' for t, a, b in tr))
    print('  acompañamiento con notas menos voz, 1-5 kHz (dB): ' + ' · '.join(f'{t} {db(ac[a:b]) - db(vz[a:b]):+.1f}' for t, a, b in tr))
    P = F.band_power(y.mean(1), 0, n / SR)
    print('  espectro (% por octava): ' + ' · '.join(f'{lo}-{hi} {100 * p / P.sum():.0f}' for (lo, hi), p in zip(F.OCT, P)))
    m = y.mean(1)                                                             # (ataques: picos del flujo espectral)
    f, _, Z = stft(m, SR, nperseg=1024, noverlap=1024 - 441)
    fl = np.maximum(np.diff(np.log1p(200 * np.abs(Z)), axis=1), 0).mean(0)
    pk = find_peaks(fl, height=np.median(fl) + 0.6 * fl.std(), distance=5)[0]
    print(f'  ataques {len(pk) / (n / SR):.1f} por segundo · centroide {(np.abs(Z) * f[:, None]).sum() / np.abs(Z).sum():.0f} Hz')


def mide_ogg(ruta):
    """lo que carga el juego: muestras exactas, pico, LUFS, silencios, el salto de la costura y el volumen del catálogo"""
    import soundfile as sf
    x, sr = sf.read(ruta)
    esp = 48 * 16 * S16
    m = x.mean(1); w = int(0.05 * sr)
    r = np.sqrt(np.mean(m[:len(m) // w * w].reshape(-1, w) ** 2, 1))
    d = np.abs(np.diff(x, axis=0)).max(1)
    lu = F.loudness(x)
    vol = min(1.0, round(10 ** ((-14.5 - lu) / 20), 2))
    print(f'  {ruta}: {len(x)} muestras ({"EXACTO" if len(x) == esp else "¡NO COINCIDE!"}), {sr} Hz, pico {np.abs(x).max():.3f}, muestras ≥ 1: {(np.abs(x) >= 1).sum()}, '
          f'{lu:.2f} LUFS → "volume": {vol:.2f} (−14,5 en el juego), 50 ms más flojos (s {r.argmin() * 0.05:.2f}) {20 * np.log10(r.min() / np.sqrt(np.mean(m ** 2)) + 1e-9):.1f} dB, '
          f'salto fin→principio {np.abs(x[0] - x[-1]).max():.3f} (dentro: percentil 99,9 {np.percentile(d, 99.9):.3f}, máx. {d.max():.3f})')


LEEME = '''MUSICA DE LA TIENDA (campana Flappy, la misma en todas las zonas): flappy_shop "Trato Hecho".
NO se ha escuchado: solo numeros.

Las dos son la misma composicion (La mayor, 112,5 BPM, 48 compases = 102,4 s, bucle sin intro):
  A "mostrador"   estilo de la casa: pulso cantarin, um-chac, caja china en el mostrador. INSTALADA.
  B "trastienda"  mas atrevida: habanera, trompeta con sordina (el tendero), clarinete (el cliente), acordeon, castanuelas.

  flappy_shop_<variante>.ogg          el bucle dos veces
  flappy_shop_<variante>_costura.ogg  los ultimos 8 s del bucle y los primeros 8 s, dos veces (con 1 s de silencio en medio)

Partes (minuto de la previa):
  0:00.0 A   el pregon (la melodia principal)
  0:17.1 A'  el pregon, cierra
  0:34.1 B   el chisme, en voz baja (el giro oscuro en 0:44.8)
  0:51.2 A'' el pregon con octava y contracanto
  1:08.3 H   el regateo: uno pide y baja, el otro ofrece y sube; se encuentran en 1:20.0; trato hecho en 1:21.1 y monedas en 1:24.3
  1:25.3 B'  el chisme en caja de musica, casi sin bateria (la llamada del mapa en 1:33.9)
  1:42.4 vuelve a empezar

Si algo suena raro, basta con decir el minuto. Para instalar la otra variante:
  INSTALL=1 TIENDA=B ~/.venvs/fm-music/bin/python tools/music/tienda.py
'''

if __name__ == '__main__':
    solo = os.environ.get('NOTAS') or os.environ.get('REPORT')
    for v in 'AB':
        res = construye(v)
        informe(v, *res)
        if solo: continue
        sg, R, y = res[0], res[1], res[4]
        os.makedirs(PRUEBAS, exist_ok=True)
        base = os.path.join(PRUEBAS, f'flappy_shop_{v}')
        J.enc(np.concatenate([y, y]), base + '.ogg')
        J.enc(np.concatenate([y[-8 * SR:], y[:8 * SR], np.zeros((SR, 2))] * 2), base + '_costura.ogg')
        if os.environ.get('INSTALL') and os.environ.get('TIENDA', 'A') == v:
            GN.export('flappy_shop', y)
            J.write_mid(F.out('flappy_shop', 'mid'), sg, R)
            mide_ogg(F.out('flappy_shop', 'ogg'))
            print(f'  instalada la variante {v}')
    if not solo:
        open(os.path.join(PRUEBAS, 'LEEME.txt'), 'w').write(LEEME)
        print(f'  previas en {PRUEBAS}')
