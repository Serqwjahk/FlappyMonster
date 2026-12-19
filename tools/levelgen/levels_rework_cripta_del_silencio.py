"""Las Cuevas, BONUS: "Cripta del Silencio" (Silent Crypt) — LA CRIPTA A DOS PROFUNDIDADES (rework general, 2026-12-19).

Rey de la Colina contra el bot, A OSCURAS. Diseño: docs/design/level-rework-2026-12.md § 19 (7-B). Antes: la arena del
lote 2 reflejada. Ahora un POZO en medio de tres galerías:
  · Zona 1 (la más céntrica): la losa de la tumba, colgada a media altura del pozo.
  · Zona 2: el fondo del pozo.
  · Para bajar: tirarse por el pozo (corto) o las escaleras de las galerías (con nichos y estrellas).
  · Para volver a subir: las repisas, en silencio, o los trampolines del fondo, que SUENAN. Los lúgubres van a donde
    hay ruido: a la zona en la que se pelea.
JUSTO: todo es simétrico respecto al centro (el bot sale en la columna W − col + 1).

    python3 tools/levelgen/build.py --only cripta_del_silencio
    tools/tests/run.sh bot_nav BUILD=1 -- assets/levels/cripta_del_silencio.json
"""
from lib import *


def enc(i): return i % 16 + (i // 16) * 2 ** 17


BRICK, RUBBLE, PILLAR, BROKEN, WINDOW, LEDGE = enc(76), enc(77), enc(78), enc(79), enc(80), enc(81)     # (el paquete de las cuevas)
W, H = 72, 35
G1, G2, G3 = 12, 22, 31         # los suelos de las tres galerías (el de abajo, también el del pozo)


def M(c): return W + 1 - c      # (la columna en espejo)


def ruin(L, c0, c1, top, floor, seed=0):
    """Un muro en ruinas en el PLANO DE FONDO: borde de arriba roto, hornacinas y sillares que faltan"""
    for i, c in enumerate(range(c0, c1 + 1)):
        h = top + (0, 1, 0, 0, 2, 3, 1, 0)[(i + seed) % 8]
        for r in range(h, floor):
            L.set_bg(c, r, WINDOW if (i % 4 == 2 and r == floor - 3) else RUBBLE if (i + r) % 7 < 2 else BRICK)


def cripta_del_silencio():
    L = Level('Cripta del Silencio', W, H, (7, G1 - 1), music='cuevas_bonus', modes=['koth', 'hide'], match_time=100)
    L.rect(2, 2, W - 1, H - 1)

    def rect2(c0, r0, c1, r1, v):
        L.rect(c0, r0, c1, r1, v); L.rect(M(c1), r0, M(c0), r1, v)

    def ent2(t, c, r, **p):
        L.ent(t, c, r, **p); L.ent(t, M(c), r, **dict(p))

    # ── las galerías y el pozo ──────────────────────────────────────────────────────────────────────────────────────
    L.clear(3, 5, W - 2, G1 - 1)
    rect2(9, 16, 27, G2 - 1, EMPTY); rect2(9, 26, 27, G3 - 1, EMPTY)      # (bajo las salidas, roca: el bot sale en el suelo más BAJO de su columna)
    L.clear(28, G1, M(28), G3 - 1)
    rect2(12, G1, 15, 15, EMPTY); rect2(12, G1, 15, G1, LEDGE); rect2(16, 16, 18, 16, LEDGE); rect2(12, 19, 15, 19, LEDGE)     # la escalera de arriba
    rect2(19, G2, 22, 25, EMPTY); rect2(19, G2, 22, G2, LEDGE); rect2(15, 28, 18, 28, LEDGE); rect2(20, 25, 22, 25, LEDGE)     # la de abajo
    # ── la tumba: la losa colgada y sus repisas ─────────────────────────────────────────────────────────────────────
    L.rect(32, 20, M(32), 20, BRICK)
    rect2(35, 5, 36, 8, PILLAR)                                 # la columna rota, encima
    rect2(28, G2, 29, G2, BRICK); rect2(28, 16, 29, 16, LEDGE); rect2(28, 25, 30, 25, LEDGE); rect2(31, 28, 33, 28, LEDGE)
    L.ent('pointarea', 32, 17, corner={'col': M(32), 'row': 19}, points=4)
    L.ent('pointarea', 31, G3 - 3, corner={'col': M(31), 'row': G3 - 1}, points=4)
    ent2('trampoline', 29, G3 - 1)
    # ── los nichos: columnas, bloques que romper (ruido) y su estrella ──────────────────────────────────────────────
    rect2(20, 5, 21, 8, PILLAR); rect2(12, 29, 13, 30, BROKEN)
    rect2(9, 18, 11, 18, BREAK); ent2('star', 10, 17)
    ent2('star', 10, G3 - 1); ent2('star', 24, 14 + 4); ent2('star', 25, 9)
    L.ent('apple', 36, 26)
    # ── quien escucha ───────────────────────────────────────────────────────────────────────────────────────────────
    ent2('gloomy', 24, 5, respawn=10, points=6)
    ent2('gloomy', 20, 16, respawn=10, points=6)
    ent2('gloomy', 14, 26, respawn=10, points=6)
    ent2('hopper', 24, G3 - 1, respawn=10, points=6)
    ent2('gust', 18, 8, respawn=10, points=6)

    ruin(L, 3, 10, 7, G1); ruin(L, M(10), M(3), 7, G1, 3); ruin(L, 23, 27, 18, G2, 1); ruin(L, M(27), M(23), 18, G2, 2)
    ruin(L, 34, M(34), 27, G3, 4)
    L.extra.update(name_en='Silent Crypt', background='cave', time='night', dark=True)
    return L


BUILDERS = [cripta_del_silencio]
