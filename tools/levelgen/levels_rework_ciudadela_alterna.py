"""La fortaleza, BONUS: "Ciudadela Alterna" (Flip Citadel) — LA CIUDADELA QUE SE DA LA VUELTA (rework general, 2026-12-16).

Rey de la Colina contra el bot. Antes: la arena del lote 2 reflejada (la misma que otros cuatro bonus). Ahora una TORRE
en medio con DOS PISOS de Bloques ON/OFF: con el Activador en ON está el piso de ARRIBA (zona A) y el de abajo se
abre; en OFF, al revés (zona B). El Activador cuelga en la planta baja de la torre (de cabeza desde el suelo, en los
dos estados): quien defiende su zona tiene que bajar a defender también el Activador. Fuera, a la izquierda la CASA DE LA GUARDIA (tejado con tablones) y a la derecha el CAMPANARIO (su
balcón). Sin simetría.

    python3 tools/levelgen/build.py --only ciudadela_alterna
    python3 tools/levelgen/retheme.py --tiles ciudadela_alterna
    python3 tools/levelgen/retheme.py --bg --force ciudadela_alterna
    python3 tools/levelgen/retheme.py --dense=2 ciudadela_alterna
    tools/tests/run.sh bot_nav BUILD=1 -- assets/levels/ciudadela_alterna.json
"""
from lib import *

ID_HIGH = 2 ** 17


def enc(i): return i % 16 + (i // 16) * ID_HIGH


SW_OFF = 14
ONB_X, OFFB = enc(19), enc(27)          # al empezar (OFF): los Bloques ON se atraviesan, los OFF son sólidos
STRUCT = BORDER
W, H, S = 92, 24, 21


class C(Level):
    def __init__(self):
        Level.__init__(self, 'Ciudadela Alterna', W, H, (30, S - 1), music='fortaleza_bonus', modes=['koth', 'hide'],
                       match_time=100)
        self.extra.update(name_en='Flip Citadel', background='fortress', time='dusk')
        self.ground(2, W - 1, S)
        self.blinks = []

    def zone(self, c0, r0, c1, r1, points=4):
        self.ent('pointarea', c0, r0, corner={'col': c1, 'row': r1}, points=points)

    def to_json(self):
        self.extra['blockLinks'] = self.blinks
        return Level.to_json(self)


def ciudadela_alterna():
    L = C()
    SW = (46, S - 4)                                          # (en la planta baja de la torre: de cabeza desde el suelo)
    # ── la casa de la guardia (6-16) ──────────────────────────────────────────────────────────────────────────────
    L.rect(6, S - 6, 16, S - 6, STRUCT)                       # el tejado (se anda por encima)
    L.rect(6, S - 5, 6, S - 1, STRUCT); L.rect(16, S - 5, 16, S - 4, STRUCT)   # paredes (la de la derecha, con puerta)
    L.plat(3, 5, S - 3); L.plat(3, 5, S - 6 + 1)              # tablones para subir al tejado
    L.plat(18, 22, S - 9)                                     # del tejado a la torre (un salto)
    L.ent('trampoline', 33, S - 1)                           # (junto a la torre: lanza hasta su ventana)
    # ── la torre (36-56) ──────────────────────────────────────────────────────────────────────────────────────────
    L.rect(36, 3, 36, S - 4, STRUCT); L.rect(56, 3, 56, S - 4, STRUCT)        # muros (abajo, puertas de 3)
    L.rect(36, 3, 56, 3, STRUCT)                              # el tejado
    L.clear(36, 11, 36, 13); L.clear(56, 11, 56, 13)          # ventanas a media altura (se entra también por ahí)
    for r in (S - 3, S - 6, S - 9): L.plat(37, 38, r)         # la escalera de dentro
    L.set(SW[0], SW[1], SW_OFF)                               # EL ACTIVADOR, colgado en la planta baja
    # piso de arriba (Bloques ON) y piso de abajo (Bloques OFF)
    for c in range(40, 56):                                   # (pegados a la escalera: sin hueco)
        L.set(c, 9, ONB_X); L.blinks.append({'col': c, 'row': 9, 'from': list(SW)})
    for c in range(39, 56):
        L.set(c, 15, OFFB); L.blinks.append({'col': c, 'row': 15, 'from': list(SW)})
    L.zone(40, 6, 55, 8, points=4)                            # zona A: todo el piso de arriba
    L.zone(40, 12, 55, 14, points=4)                          # zona B: todo el de abajo
    L.ent('gummy_fortress', 48, S - 1, respawn=8, points=4)
    # ── el campanario (64-76) ─────────────────────────────────────────────────────────────────────────────────────
    L.rect(68, 5, 72, S - 1, STRUCT)                          # la torre del campanario
    L.clear(68, 7, 71, 9)                                     # el hueco de la campana (estrella), abierto al balcón
    L.plat(58, 67, 10)                                        # el balcón (de la ventana de la torre al campanario)
    L.plat(73, 80, S - 6)
    for r in (S - 3, S - 6, S - 9): L.plat(82, 84, r)         # tablones para subir por la derecha
    L.ent('star', 70, 9)
    L.ent('crabby_fortress', 78, S - 1, respawn=8, points=6)
    L.ent('gust', 62, 7, respawn=8, points=6)
    L.ent('trampoline', 65, S - 1)
    return L


BUILDERS = [ciudadela_alterna]

if __name__ == '__main__':
    print(__doc__)
