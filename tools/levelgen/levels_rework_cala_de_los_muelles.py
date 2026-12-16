"""La costa, BONUS: "Cala de los Muelles" (Spring Cove) — EL PUERTO (rework general, 2026-12-16).

Rey de la Colina contra el bot (src/story/BonusMatch.lua). Antes: la arena del lote 2 reflejada a izquierda y derecha
(la misma que la de otros cuatro bonus). Ahora un PUERTO, sin simetría: el PUEBLO a la izquierda (casas de corteza con
tejados por donde subir) y la DÁRSENA a la derecha (agua), con MUELLES a cuatro alturas, Crabby trampolín para subir de
uno a otro, un BARCO amarrado y corrientes de burbujas: hacia arriba para salir del agua, hacia abajo junto a la
bocana (arrastra al fondo a quien cae cerca). Dos zonas de puntos: el MUELLE ALTO y la CUBIERTA DEL BARCO.

    python3 tools/levelgen/build.py --only cala_de_los_muelles
    python3 tools/levelgen/retheme.py --tiles cala_de_los_muelles
    python3 tools/levelgen/retheme.py --bg --force cala_de_los_muelles
    python3 tools/levelgen/retheme.py --dense=2 cala_de_los_muelles
    tools/tests/run.sh bot_nav BUILD=1 -- assets/levels/cala_de_los_muelles.json     (el grafo del bot)
"""
from lib import *

ID_HIGH = 2 ** 17


def enc(i): return i % 16 + (i // 16) * ID_HIGH


BARK = enc(72)
W, H = 92, 24
S = 17                          # la arena del pueblo y la superficie del agua de la dársena
SEA0 = 30                       # de aquí a la derecha, agua


class C(Level):
    def __init__(self):
        Level.__init__(self, 'Cala de los Muelles', W, H, (5, S - 1), music='costa_bonus', modes=['koth', 'hide'],
                       match_time=100)
        self.extra.update(name_en='Spring Cove', background='coast')
        self.ground(2, W - 1, S)
        self.clear(SEA0, S, W - 1, H - 3)
        self.rect(SEA0, S, W - 1, H - 3, WATER)              # la dársena (6 de hondo; el fondo, H-2)

    def zone(self, c0, r0, c1, r1, points=4):
        self.ent('pointarea', c0, r0, corner={'col': c1, 'row': r1}, points=points)

    def area(self, c0, r0, c1, r1):
        return [{'col': c0, 'row': r0}, {'col': c1, 'row': r0}, {'col': c1, 'row': r1}, {'col': c0, 'row': r1}]


def cala_de_los_muelles():
    L = C()
    # ── el pueblo (2-29): dos casas de corteza con tejado, y un tablón entre ellas ──────────────────────────────────
    L.rect(8, S - 5, 13, S - 1, BARK); L.clear(10, S - 3, 11, S - 1)         # la casa baja (puerta abajo)
    L.rect(18, S - 8, 25, S - 1, BARK); L.clear(21, S - 3, 22, S - 1)        # la casa alta
    L.plat(14, 17, S - 7)                                                    # de un tejado al otro
    L.plat(4, 6, S - 3)                                                      # para subir al tejado bajo
    L.ent('trampoline', 28, S - 1)                                           # al lado del agua: al muelle alto
    # ── los muelles (cuatro alturas) ──────────────────────────────────────────────────────────────────────────────
    L.plat(SEA0, 42, S - 1)                                   # el muelle bajo, a ras del agua
    # (los pilotes llegan solo hasta el agua: hasta el fondo, el bot — y el jugador — se atascaban buceando contra ellos)
    L.plat(45, 57, S - 5)                                     # el muelle medio
    for c in (46, 56): L.rect(c, S - 4, c, S - 1, BARK)
    L.plat(31, 41, S - 8)                                     # el MUELLE ALTO (zona): desde el tejado alto, el trampolín
    L.rect(30, S - 7, 30, S - 2, BARK)                        # su poste, pegado al pueblo
    L.plat(70, 84, S - 4)                                     # el muelle de la bocana
    for c in (72, 82): L.rect(c, S - 3, c, S - 1, BARK)
    L.ent('trampoline', 49, S - 6)                            # del muelle medio al alto
    L.plat(43, 45, S - 3)                                     # del muelle bajo al medio
    L.ent('crabbytramp', 78, S - 5, respawn=6, points=6)
    # ── el barco amarrado (60-68): casco de corteza a flote, cubierta (zona) ──────────────────────────────────────
    L.rect(60, S - 2, 68, S, BARK)                            # el casco (sobresale 2 del agua)
    L.rect(60, S - 4, 60, S - 3, BARK); L.rect(68, S - 4, 68, S - 3, BARK)   # (las bordas)
    # ── corrientes y peces ───────────────────────────────────────────────────────────────────────────────────────
    for c in (34, 52, 74): L.ent('bubbles_up', c, H - 3, width=1)            # salir del agua a los muelles
    L.ent('bubbles_down', 87, H - 3, width=2)                # la bocana: arrastra al fondo
    L.ent('pufferfish', 64, H - 4, area=L.area(58, S + 2, 70, H - 3), respawn=8, points=6)
    L.ent('gust', 47, S - 13, respawn=8, points=6)
    L.ent('hopper', 16, S - 1, patrol={'left': 14, 'right': 17}, respawn=8, points=6)
    L.ent('star', 23, S - 10); L.ent('star', 76, S - 7)
    # ── las zonas ────────────────────────────────────────────────────────────────────────────────────────────────
    L.zone(32, S - 11, 40, S - 9, points=4)                   # el muelle alto
    L.zone(61, S - 6, 67, S - 3, points=3)                    # la cubierta del barco
    return L


BUILDERS = [cala_de_los_muelles]

if __name__ == '__main__':
    print(__doc__)
