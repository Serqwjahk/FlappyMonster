"""Online (caza): "Ciudadela de Cangrejos" (Crab Citadel) — EL CASTILLO DE ARENA (rework general, 2026-12-19).

Antes: una rejilla de `=======` iguales. Diseño: docs/design/level-rework-2026-12.md § 22. Un castillo de arena en la
playa, con la caza por dentro y por fuera; se sale del patio.
  1 18-29    LA TORRE ENTERA: tres pisos y la azotea
  2 30-41    EL PATIO y, encima, la muralla
  3 42-55    EL TORREÓN: la sala del trono, la azotea y la cámara de arriba
  4 56-87    LA TORRE ROTA: la muralla caída y los escombros, por los que se sube
  5 22-77    LAS MAZMORRAS, debajo: se entra por el suelo de las tres torres
  6          la playa a cada lado, con su foso

    bash: build.py --only ciudadela_cangrejos · retheme.py --tiles / --bg --force / --dense=2 ciudadela_cangrejos
"""
from lib import *


def enc(i): return i % 16 + (i // 16) * 2 ** 17


SAND = enc(35)
W, H, G, D = 96, 34, 26, 32     # G = el suelo; D = el de las mazmorras


def ciudadela_cangrejos():
    L = Level('Ciudadela de Cangrejos', W, H, (35, G - 1), music='costa_1', modes=['hunt'])
    L.rect(2, G, W - 1, H - 1, SAND)

    def climber(c, r): L.ent('crabby', c, r, patrol=False, speed=55, wallWalk=True)

    def back(c0, c1, r0, r1):                                   # la pared del fondo de una sala, con sus ventanas
        for c in range(c0, c1 + 1):
            for r in range(r0, r1 + 1):
                if not ((c - c0) % 4 == 2 and (r - r0) % 6 in (1, 2)): L.set_bg(c, r, SAND)

    # ── 1 · la torre entera ─────────────────────────────────────────────────────────────────────────────────────────
    L.rect(18, 8, 29, G - 1, SAND); L.clear(20, 9, 27, 13); L.clear(20, 15, 27, 19); L.clear(20, 21, 27, G - 1)
    L.clear(18, G - 3, 19, G - 1); L.clear(28, G - 3, 29, G - 1); L.clear(28, 17, 29, 19); L.clear(18, 11, 19, 13)
    for c0, c1, r in ((25, 27, 20), (20, 22, 14), (24, 26, 8)): L.clear(c0, r, c1, r); L.plat(c0, c1, r)
    L.plat(20, 21, 23); L.plat(26, 27, 17); L.plat(20, 21, 11); L.plat(15, 17, 14)
    for c in (18, 21, 28): L.rect(c, 7, c + 1, 7, SAND)
    back(20, 27, 9, G - 1)
    L.ent('gummy', 23, G - 1); L.ent('crabby', 23, 19); L.ent('gummy', 25, 13); L.ent('crabby', 26, 7); climber(22, 15)
    L.ent('star', 27, 12); L.ent('star', 24, 18)

    # ── 2 · el patio y la muralla ───────────────────────────────────────────────────────────────────────────────────
    L.rect(30, 20, 41, 20, SAND); L.clear(34, 20, 36, 20); L.plat(34, 36, 20); L.plat(31, 33, 23)
    L.ent('gummy', 32, 19); L.ent('crabby', 39, 19); L.ent('hopper', 39, G - 1); L.ent('checkpoint', 33, G - 1)

    # ── 3 · el torreón ──────────────────────────────────────────────────────────────────────────────────────────────
    L.rect(42, 10, 55, G - 1, SAND); L.clear(44, 11, 53, 19); L.clear(44, 21, 53, G - 1)
    for r0, r1 in ((G - 3, G - 1), (17, 19)): L.clear(42, r0, 43, r1); L.clear(54, r0, 55, r1)
    L.clear(47, 20, 50, 20); L.plat(47, 50, 20); L.plat(44, 45, 23); L.plat(52, 53, 23)
    L.plat(44, 46, 16); L.plat(51, 53, 16); L.plat(47, 50, 13); L.rect(48, 10, 49, 10, BREAK)
    back(44, 53, 11, G - 1)
    L.rect(46, 4, 51, 9, SAND); L.clear(47, 5, 50, 9); L.clear(51, 7, 51, 9)     # la cámara de arriba
    L.plat(38, 40, 16); L.plat(40, 41, 12); L.plat(56, 57, 16); L.plat(56, 57, 12)                      # …y por fuera
    L.ent('crabby', 46, 19); L.ent('gummy', 51, 19, helmet=True); L.ent('gummy', 45, 15); L.ent('crabby', 52, 15)
    climber(50, 11); L.ent('crabby', 44, 9); L.ent('gummy', 53, 9); L.ent('extralife', 49, 8); L.ent('star', 48, 11)

    # ── 4 · la torre rota ───────────────────────────────────────────────────────────────────────────────────────────
    L.rect(56, 20, 60, 20, SAND); L.rect(64, 22, 67, 22, SAND); L.rect(62, G - 1, 66, G - 1, SAND)
    L.rect(71, 13, 72, G - 4, SAND); L.rect(81, 18, 82, G - 4, SAND); L.rect(73, 20, 77, 20, SAND); L.plat(78, 80, 20)
    L.rect(71, 12, 71, 12, SAND); L.plat(74, 77, 16); L.plat(79, 80, 23); L.plat(68, 70, 18)
    L.rect(84, G - 2, 85, G - 1, SAND); L.rect(86, G - 1, 87, G - 1, SAND); L.plat(83, 85, 21)
    back(73, 80, 17, G - 1)
    L.ent('gummy', 58, 19); L.ent('crabby', 58, G - 1); L.ent('hopper', 69, G - 1); L.ent('gummy', 75, 19, helmet=True)
    L.ent('crabby', 75, 15); L.ent('gummy', 78, G - 1); climber(73, 21); L.ent('star', 72, 10); L.ent('star', 65, 20)
    L.ent('gust', 64, 13)

    # ── 5 · las mazmorras ───────────────────────────────────────────────────────────────────────────────────────────
    L.clear(22, 28, 77, D - 1)
    for c0, c1 in ((22, 24), (48, 50), (75, 77)): L.clear(c0, G, c1, 27); L.plat(c0, c1, G); L.plat(c0, c0 + 1, 29)
    for c in (30, 42, 57, 68): L.rect(c, 28, c + 1, 29, SAND)
    L.rect(34, D - 1, 38, D - 1, SAND); L.rect(62, D, 66, D, WATER)
    back(26, 73, 28, D - 1)
    L.ent('crabby', 27, D - 1); L.ent('gummy', 36, D - 2); climber(43, 30); L.ent('gummy', 53, D - 1); L.ent('crabby', 60, D - 1)
    climber(69, 30); L.ent('hopper', 72, D - 1); L.ent('star', 36, 29); L.ent('star', 64, D - 1); L.ent('checkpoint', 46, D - 1)

    # ── 6 · la playa ────────────────────────────────────────────────────────────────────────────────────────────────
    for c0 in (8, 88):
        L.rect(c0, G, c0 + 5, G, WATER); L.rect(c0 + 1, G + 1, c0 + 4, G + 1, WATER)
        L.ent('pufferfish', c0 + 2, G + 1, area=[{'col': c0 + 1, 'row': G}, {'col': c0 + 4, 'row': G}, {'col': c0 + 4, 'row': G + 1}, {'col': c0 + 1, 'row': G + 1}])
    L.rect(2, G - 2, 4, G - 1, SAND); L.plat(5, 8, 21); L.plat(10, 13, 18); L.plat(13, 16, 22)
    L.ent('crabby', 5, G - 1); L.ent('gummy', 16, G - 1); L.ent('gummy', 11, 17, helmet=True); L.ent('gust', 8, 14)
    L.plat(88, 91, 20); L.ent('crabby', 94, G - 1); L.ent('gummy', 89, 19); L.ent('star', 11, 15); L.ent('star', 90, 18)
    L.extra.update(name_en='Crab Citadel', background='coast', depth='cave', surfaceRow=G)
    return L


BUILDERS = [ciudadela_cangrejos]

if __name__ == '__main__':
    print(__doc__)
