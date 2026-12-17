"""La fortaleza, BONUS: "Ciudadela Alterna" (Flip Citadel) — LA CIUDADELA QUE SE DA LA VUELTA (rework general, 2026-12-16).

Rey de la Colina contra el bot. Antes: la arena del lote 2 reflejada (la misma que otros cuatro bonus). Ahora una TORRE
en medio con DOS PISOS de Bloques ON/OFF: con el Activador en ON está el piso de ARRIBA (zona A) y el de abajo se
abre; en OFF, al revés (zona B). El Activador cuelga en la planta baja de la torre (de cabeza desde el suelo, en los
dos estados): quien defiende su zona tiene que bajar a defender también el Activador. Fuera, a la izquierda la CASA DE LA GUARDIA (tejado con tablones) y a la derecha el CAMPANARIO (su
balcón). Lo que está en el camino a las zonas es SIMÉTRICO (el bot sale en espejo: un bonus tiene que ser justo).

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
W, H, S = 93, 24, 21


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
    # JUSTO (el usuario, 2026-12-16: «el jugador y el oponente aparecen en lugares opuestos; si uno lo tiene más fácil
    # es injusto»): el bot sale en la columna en espejo (W − col + 1 = 94 − col), así que todo lo que está en el
    # camino a las zonas (la torre, sus escaleras y ventanas, los trampolines, los balcones) es simétrico respecto a
    # la columna 47. Lo de los extremos (la casa de la guardia, el campanario con la estrella) sigue distinto.
    L = C()
    M = lambda c: W + 1 - c                                   # (la columna en espejo)
    SW = (47, S - 4)                                          # (en la planta baja de la torre: de cabeza desde el suelo)
    # ── la casa de la guardia (6-16) ──────────────────────────────────────────────────────────────────────────────
    L.rect(6, S - 6, 16, S - 6, STRUCT)                       # el tejado (se anda por encima)
    L.rect(6, S - 5, 6, S - 1, STRUCT); L.rect(16, S - 5, 16, S - 4, STRUCT)   # paredes (la de la derecha, con puerta)
    L.plat(3, 5, S - 3); L.plat(3, 5, S - 6 + 1)              # tablones para subir al tejado
    L.plat(18, 22, S - 9)                                     # del tejado al balcón de la izquierda
    # ── la torre (36-58), simétrica ───────────────────────────────────────────────────────────────────────────────
    for c in (36, M(36)):
        L.rect(c, 3, c, S - 4, STRUCT)                        # muros (abajo, puertas de 3)
        L.clear(c, 11, c, 13)                                 # ventanas a media altura (se entra también por ahí)
    L.rect(36, 3, M(36), 3, STRUCT)                           # el tejado
    for r in (S - 3, S - 6, S - 9):                           # las dos escaleras de dentro
        L.plat(37, 38, r); L.plat(M(38), M(37), r)
    L.set(SW[0], SW[1], SW_OFF)                               # EL ACTIVADOR, colgado en el centro de la planta baja
    # piso de arriba (Bloques ON: con un hueco junto a cada escalera, por donde se sube de un salto) y piso de abajo
    # (Bloques OFF, de escalera a escalera)
    for c in range(39, M(39) + 1):
        if 40 <= c <= M(40): L.set(c, 9, ONB_X); L.blinks.append({'col': c, 'row': 9, 'from': list(SW)})
        L.set(c, 15, OFFB); L.blinks.append({'col': c, 'row': 15, 'from': list(SW)})
    L.zone(39, 6, M(39), 8, points=4)                         # zona A: todo el piso de arriba
    L.zone(39, 12, M(39), 14, points=4)                       # zona B: todo el de abajo
    L.ent('gummy_fortress', 47, 14, respawn=8, points=4)          # (en el piso de abajo: no bajo el Activador)
    # ── fuera de la torre: lo mismo a los dos lados ───────────────────────────────────────────────────────────────
    for c in (33, M(33)): L.ent('trampoline', c, S - 1)       # (junto a la torre: lanzan hasta sus ventanas)
    L.plat(25, 35, 10); L.plat(M(35), M(25), 10)              # los balcones (de las ventanas hacia fuera)
    L.ent('gust', 31, 7, respawn=8, points=6); L.ent('gust', M(31), 7, respawn=8, points=6)
    L.ent('crabby_fortress', 18, S - 1, respawn=8, points=6); L.ent('crabby_fortress', M(18), S - 1, respawn=8, points=6)
    # ── el campanario (70-74) ─────────────────────────────────────────────────────────────────────────────────────
    L.rect(70, 5, 74, S - 1, STRUCT)                          # la torre del campanario
    L.clear(70, 7, 73, 9)                                     # el hueco de la campana (estrella), abierto al balcón
    L.plat(75, 82, S - 6)
    for r in (S - 3, S - 6, S - 9): L.plat(84, 86, r)         # tablones para subir por la derecha
    L.ent('star', 72, 9)
    return L


BUILDERS = [ciudadela_alterna]

if __name__ == '__main__':
    print(__doc__)
