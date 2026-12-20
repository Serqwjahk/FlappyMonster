"""Online (caza): "Jardín de Gummies" (Gummy Garden) — EL JARDÍN (rework general, 2026-12-19).

Antes: las 55 primeras columnas pegadas dos veces. Diseño: docs/design/level-rework-2026-12.md § 22. Se sale del CENTRO
y se caza hacia donde se quiera: todo está unido en círculo, arriba y abajo.
  1 46-71    LA PLAZA: la fuente y las pérgolas
  2 4-45     LOS SETOS (a la izquierda): pasillos por dentro o por encima
  3 72-117   EL HUERTO (a la derecha): tres árboles de copas a distinta altura y un estanque
  4 4-112    EL SÓTANO de las raíces, debajo de todo: se entra por el pozo de la izquierda, el de la plaza o el tocón hueco

    bash: build.py --only jardin_gummies · retheme.py --tiles / --bg --force / --dense=2 jardin_gummies
"""
from lib import *


def enc(i): return i % 16 + (i // 16) * 2 ** 17


BARK, HEDGE, LEAF = enc(72), enc(73), enc(74)
W, H, S, F = 120, 32, 20, 29    # S = el suelo del jardín; F = el del sótano


def jardin_gummies():
    L = Level('Jardín de Gummies', W, H, (52, S - 1), music='pradera_1', modes=['hunt'])
    L.rect(2, S, W - 1, H - 1)

    def leaf(c0, c1, r): L.plat(c0, c1, r, LEAF)

    # ── 1 · la plaza ────────────────────────────────────────────────────────────────────────────────────────────────
    L.rect(57, S - 1, 63, S - 1); L.rect(58, S - 1, 62, S - 1, WATER); L.rect(60, S - 3, 60, S - 1)
    leaf(50, 54, 16); leaf(66, 70, 16); leaf(57, 63, 13)
    L.ent('gummy', 67, S - 1); L.ent('gummy', 52, 15, helmet=True); L.ent('star', 60, 11); L.ent('checkpoint', 55, S - 1)
    L.ent('gummy', 60, 9, movement='fly', speed=70, patrol={'left': 52, 'right': 68})

    # ── 2 · los setos ───────────────────────────────────────────────────────────────────────────────────────────────
    L.rect(42, S - 2, 43, S - 1, HEDGE); L.rect(40, S - 4, 41, S - 1, HEDGE)
    L.rect(30, 15, 38, 15, HEDGE); L.rect(30, 16, 31, 17, HEDGE); L.rect(38, 16, 38, S - 1, HEDGE)
    L.rect(20, 12, 27, 12, HEDGE); L.rect(20, 13, 20, S - 1, HEDGE); L.rect(27, 13, 27, 16, HEDGE)
    L.rect(10, 15, 16, 15, HEDGE); L.rect(16, 16, 16, 17, HEDGE); L.rect(10, 16, 10, S - 1, HEDGE)
    leaf(22, 25, 16); leaf(17, 19, 14); leaf(28, 29, 17); leaf(4, 8, 17)
    for c, r, p in ((34, S - 1, {}), (34, 14, {'helmet': True}), (24, S - 1, {'helmet': True}), (23, 11, {}), (13, S - 1, {}), (12, 14, {'helmet': True})):
        L.ent('gummy', c, r, **p)
    L.ent('hopper', 18, S - 1); L.ent('crabby_river', 24, 15); L.ent('gust', 33, 10)
    L.ent('gummy', 15, 10, movement='fly', speed=70, patrol={'left': 8, 'right': 22})
    L.ent('star', 36, S - 1); L.ent('star', 12, S - 1); L.ent('star', 23, 14)

    # ── 3 · el huerto ───────────────────────────────────────────────────────────────────────────────────────────────
    for c, top in ((79, 13), (91, 11), (104, 13)):              # los troncos, en el plano de fondo
        for r in range(top, S): L.set_bg(c, r, BARK); L.set_bg(c + 1, r, BARK)
    for c0, c1, r in ((76, 83, 16), (77, 82, 13), (88, 95, 17), (89, 94, 14), (90, 93, 11), (101, 108, 16), (102, 107, 13),
                      (85, 86, 15), (97, 99, 15)): leaf(c0, c1, r)
    L.rect(84, S - 1, 90, S - 1); L.rect(109, S - 2, 117, S - 1); L.rect(96, S, 100, S, WATER)
    for c, r, p in ((75, S - 1, {}), (80, 15, {'helmet': True}), (79, 12, {}), (92, S - 1, {}), (92, 16, {}), (92, 10, {'helmet': True}),
                    (105, S - 1, {}), (104, 12, {}), (115, S - 3, {'helmet': True})): L.ent('gummy', c, r, **p)
    L.ent('crabby_river', 87, S - 2); L.ent('crabby_river', 104, 15); L.ent('hopper', 102, S - 1)
    L.ent('gust', 97, 9); L.ent('gummy', 98, 12, movement='fly', helmet=True, speed=70, patrol={'left': 86, 'right': 110})
    L.ent('star', 92, 9); L.ent('star', 80, 11); L.ent('extralife', 105, 11)

    # ── 4 · el sótano de las raíces ─────────────────────────────────────────────────────────────────────────────────
    L.clear(4, 24, 112, F - 1)
    for c0, c1, top in ((5, 7, S), (46, 48, S), (110, 112, S - 2)):
        L.clear(c0, top, c1, 23)
        L.plat(c0, c0 + 1, 26); L.plat(c1 - 1, c1, 23)
    L.plat(110, 111, 20)                                        # (el del tocón es dos más alto)
    L.rect(16, 24, 18, 26); L.rect(26, 24, 30, 25); L.rect(34, F - 2, 41, F - 1); L.rect(58, 24, 59, 26)
    L.rect(62, F, 67, F, WATER); L.rect(72, F - 1, 80, F - 1); L.rect(75, 24, 77, 25); L.rect(98, F - 2, 101, F - 1)
    L.plat(52, 55, 26); L.plat(84, 90, 26)
    for c, r in ((12, F - 1), (36, F - 3), (54, F - 1), (76, F - 2), (87, 25), (106, F - 1)): L.ent('gummy', c, r)
    L.ent('crabby_river', 24, F - 1); L.ent('crabby_river', 92, F - 1); L.ent('hopper', 70, F - 1)
    L.ent('star', 28, F - 1); L.ent('star', 64, F - 1); L.ent('star', 100, F - 4); L.ent('checkpoint', 49, F - 1)
    L.extra.update(name_en='Gummy Garden', background='forest', depth='underground', surfaceRow=S + 2)
    return L


BUILDERS = [jardin_gummies]

if __name__ == '__main__':
    print(__doc__)
