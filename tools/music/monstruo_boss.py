#!/usr/bin/env python3
# tools/music/monstruo_boss.py — "EL MONSTRUO": la música de la pelea del Espejo original VUELTA DEL REVÉS, para la
# pelea al revés (El otro lado: el jugador es el Espejo y el jefe es el monstruo). PREVIAS: no toca assets/ ni el
# index.json salvo con INSTALL=1. NO SE HA ESCUCHADO.
#
# La idea (el usuario, 2026-12-17): "como ahora el enemigo es el monstruo y nosotros somos el Espejo, lo que antes, en
# la batalla real, era la inversa del monstruo, ahora sea el tema del monstruo como jefe". En mirror_boss.py el motivo
# del Espejo es LA LLAMADA del monstruo REFLEJADA (5-1-3-5 subiendo → bajando: Do#-Sol#-Mi#-Do#), y todo su tema sale
# de ahí. Aquí se refleja otra vez: cada melodía de la original pasa por la INVERSIÓN DIATÓNICA (los intervalos del
# revés, en su Fa# menor, alrededor de Do#6 y una octava abajo — así el motivo del Espejo da la llamada exacta y todo
# queda en su registro —): lo que bajaba sube,
# el motivo del Espejo vuelve a ser la llamada, y el monstruo es el jefe.
#   · las notas de un tiempo o más (≥ 3 corcheas) caen en un tono del acorde que suena (mirror_boss.invert: la
#     inversión y luego la nota del acorde más cercana); las cortas, la inversión tal cual (notas de paso);
#   · lo demás es la original: sus acordes, su forma, sus instrumentos, su batería, sus dinámicas, su tempo (158);
#   · y en su A'' — donde la original tocaba, a la vez, su tema y su inversión — ahora suena el tema del monstruo y,
#     debajo, su inversión: EL TEMA DEL ESPEJO de siempre (somos el Espejo).
#
#   ~/.venvs/fm-music/bin/python tools/music/monstruo_boss.py   → FlappyMonster_pruebas/musica/him/monstruo_*.ogg
#   INSTALL=1 … → assets/music/bosses/mente_espejo_jefe_intro|_loop.ogg + tools/music/mid/mente_espejo_jefe.mid
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import famicom as F
from famicom import SR
import mirror_boss as MB
import tema_him as TH

PIVOT = 85                                  # Do#6, y luego una octava abajo: el motivo del Espejo vuelve a ser la
                                            # llamada TAL CUAL (Do#5-Fa#5-La5-Do#6) y sus melodías quedan en su registro
_song = MB.song


def flip(n, pivot=PIVOT):
    """inversión diatónica en Fa# menor alrededor de `pivot` (fuera de la escala: a su grado más cercano)"""
    S = MB.SCALE
    def deg(m):
        pc = m % 12
        i = S.index(pc) if pc in S else S.index(min(S, key=lambda p: min((pc - p) % 12, (p - pc) % 12)))
        return (m - ((S[i] - 6) % 12) - 6) // 12 * 7 + i      # grados desde Fa#-1
    def note(k):
        return 6 + (k // 7) * 12 + (S[k % 7] - 6) % 12
    off = n - note(deg(n))                                    # (la alteración de una nota fuera de la escala: Mi#)
    return note(2 * deg(pivot) - deg(n)) - off


def song():
    mel, chords, tag, starts = _song()
    out = []
    for b, st, n, d in mel:
        chord = chords[b - 1][0 if st < 6 else 1]
        m = flip(int(n)) - 12
        if m > 93: m -= 12                                    # (los graves de la intro saldrían por arriba de Do#7)
        if d >= 3:                                            # (notas largas: al tono del acorde más cercano)
            r, q = chord
            m = min((m + dd for dd in range(-4, 5) if (m + dd - r) % 12 in q), key=lambda t: abs(t - m))
        out.append((b, st, m, d))
    return out, chords, tag, starts


MB.song = song                                                # (mirror_boss.build lo usa: el mismo motor, del revés)


def enc(x, path):
    wav = path[:-4] + '.wav'
    F.write_wav(wav, x)
    os.system(f'ffmpeg -v quiet -y -i "{wav}" -c:a libvorbis -q:a 6 "{path}"')
    os.remove(wav)
    print('  ' + path)


if __name__ == '__main__':
    mel0, chords, _, _ = _song()
    print('  el motivo del Espejo (85 80 77 73), del revés: ' + ' '.join(str(flip(n) - 12) for n in (85, 80, 77, 73))
          + ' (la llamada: Do#-Fa#-La-Do#, en notas 73 78 81 85 + octavas)')
    y, mel, n_i = MB.build()
    k = int(0.006 * SR)
    a = y[:n_i].copy(); a[-k:] *= np.linspace(1, 0, k)[:, None]
    if os.environ.get('INSTALL'):
        base = F.out('mente_espejo_jefe', 'ogg')[:-4]
        enc(a, base + '_intro.ogg'); enc(y[n_i:], base + '_loop.ogg')
        MB.write_mid(F.out('mente_espejo_jefe', 'mid'), mel)
        sys.exit()
    base = os.path.join(TH.PRUEBAS, 'monstruo')
    enc(a, base + '_intro.ogg'); enc(y[n_i:], base + '_loop.ogg')
    enc(np.concatenate([y[:n_i], y[n_i:], y[n_i:n_i + int(30 * SR)]]), base + '_previa.ogg')
