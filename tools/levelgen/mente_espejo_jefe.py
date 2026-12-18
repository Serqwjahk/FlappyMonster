#!/usr/bin/env python3
"""EL OTRO LADO — la última pelea con el Espejo, dentro de su mente (docs/design/mente-del-espejo-jefe.md, opción A;
el jefe: src/world/entities/types/bosses/mirror_mind.lua). Se llega al acabar la Mente del Espejo (`nextLevel`).

  · Un pasillo de entrada, la ARENA y la meta detrás. El suelo es un CRISTAL (fila GLASS, cristal estelar): arriba el
    mundo del jugador, con tres plataformas (dos a media altura, una alta); abajo el del Reflejo, boca abajo, con su
    suelo hondo y RECUERDOS (enemigos quietos con la cara tapada: al romperse el cristal se destapan).
  · Los PINCHOS del Reflejo, por fase (props spots1..3 del jefe): colgando bajo el cristal (se le lleva andando por
    encima), a media profundidad (se le lleva saltando ahí) y hondos (subiendo a una plataforma justo encima). Los que
    salen del suelo llevan un pedestal debajo.
  · Roturas de estática en los tres planos. Sin música del nivel (silencio): la pelea trae la suya.

  python3 tools/levelgen/mente_espejo_jefe.py            → enseña lo que haría
  python3 tools/levelgen/mente_espejo_jefe.py --write    → assets/levels/mente_espejo_jefe.json (no lo sobrescribe si
                                                            existe: puede llevar retoques del usuario; --force)
"""
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import Level  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
OUT = os.path.join(ROOT, 'assets', 'levels', 'mente_espejo_jefe.json')

W, H = 46, 15
GLASS = 8                      # la fila del cristal: 6 filas de su mundo arriba (2-7) y 6 del otro lado abajo (9-14)
CRYSTAL, STONE, DROP, FINISH = 61, 1, 10, 11
Z0, Z1 = 7, W - 6              # la zona de la pelea (columnas)
ZR0, ZR1 = GLASS - 5, GLASS + 5   # sus filas: 11, una pantalla con el cristal en medio (la cámara de la zona la centra:
                                  # se ven las dos mitades enteras — el jugador tiene que ver adónde lleva al Reflejo —)
# las plataformas de su mundo (desde, hasta, ALTURA k sobre el cristal): estar en una a k casillas pone al Reflejo k
# casillas por debajo, sobre los pinchos de la fila GLASS + k + 1
PLATS = [(18, 22, 2), (27, 30, 4), (33, 36, 2)]
# los pinchos del Reflejo por fase: (col, fila). Fila GLASS+1 = cuelga del cristal (basta pasar por encima); GLASS+2..+3
# = saltando ahí; GLASS+3 / +5 = desde la plataforma de encima (k = 2 / 4)
SPOTS = {
    1: [(12, GLASS + 1), (20, GLASS + 3), (25, GLASS + 2)],
    2: [(15, GLASS + 2), (29, GLASS + 5), (35, GLASS + 3)],
    3: [(10, GLASS + 1), (23, GLASS + 3), (28, GLASS + 5), (38, GLASS + 1)],
}
MEMORIES = [('gummy', 14, H - 1), ('crabby', 24, H - 1), ('hopper', 32, H - 1), ('gummy_cave', 39, H - 1),
            ('gummy', 3, GLASS - 1), ('crabby', 5, GLASS - 1)]          # recuerdos, a los dos lados (quietos, no dañan)


def enc(tid):
    """el número de la casilla (src/world/tiles/TileCodec.lua: los ids altos van en los bits 17+)"""
    return tid % 16 + (tid // 16) * (1 << 17)


def build():
    L = Level('El otro lado', W, H, [3, GLASS - 1])
    for c in range(2, W):
        L.set(c, GLASS, enc(CRYSTAL))
    for c0, c1, k in PLATS: L.plat(c0, c1, GLASS - k, DROP)
    for ph in SPOTS.values():                                     # pedestales bajo los pinchos que salen del suelo
        for c, r in ph:
            if r > GLASS + 1:
                for rr in range(r + 1, H): L.set(c, rr, STONE)
    for c in (W - 3, W - 2):                                      # la meta, detrás de la arena
        for r in range(GLASS - 3, GLASS): L.set(c, r, FINISH)
    # (la zona: una pantalla con el cristal en medio; dentro, el jefe dos filas bajo el cristal — justo debajo, su cuerpo
    #  tocaría el cristal y quedaría ENTERRADO, Sim.buryPlaced —)
    L.boss_zones = [{'id': 1, 'col': Z0, 'row': ZR0, 'w': Z1 - Z0 + 1, 'h': ZR1 - ZR0 + 1, 'music': 'level'}]
    L.entities = [
        {'type': 'bosswall', 'col': Z0 - 1, 'row': 2, 'props': {'corner': {'col': Z0 - 1, 'row': GLASS - 1}, 'zone': 1}},
        {'type': 'bosswall', 'col': Z1 + 1, 'row': 2, 'props': {'corner': {'col': Z1 + 1, 'row': GLASS - 1}, 'zone': 1}},
        {'type': 'mirror_mind', 'col': (Z0 + Z1) // 2, 'row': GLASS + 2,
         'props': {'glassRow': GLASS, **{f'spots{n}': [{'col': c, 'row': r} for c, r in SPOTS[n]] for n in SPOTS}}},
    ]
    for t, c, r in MEMORIES:
        L.entities.append({'type': t, 'col': c, 'row': r, 'props': {'movement': 'static', 'onTouch': 'none', 'pauses': False}})
    L.foliage = [
        {'type': 'mirror_tear_tall', 'col': 9, 'row': 6, 'plane': 'bg'},
        {'type': 'mirror_tear_wide', 'col': 24, 'row': 3, 'layer': 'back'},
        {'type': 'mirror_tear_tall', 'col': 31, 'row': 13, 'plane': 'bg'},
        {'type': 'mirror_tear_wide', 'col': 17, 'row': 13, 'layer': 'back'},
        {'type': 'mirror_tear_small', 'col': 40, 'row': 3, 'sub': 2},
        {'type': 'mirror_tear_small', 'col': 13, 'row': 12, 'sub': 3},
    ]
    L.extra.update({'name_en': 'The Other Side', 'mirror': True, 'echo': True, 'background': 'volcano', 'time': 'night',
                    'light': 'dusk', 'timeLimit': 600})
    return L


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--write', action='store_true')
    ap.add_argument('--force', action='store_true')
    a = ap.parse_args()
    L = build()
    print(f'el otro lado: {L.w} x {L.h}, cristal en la fila {GLASS}, zona {Z0}-{Z1} x {ZR0}-{ZR1}, '
          f'pinchos {sum(len(v) for v in SPOTS.values())}, {len(L.entities)} entidades')
    if not a.write:
        print('(sin --write: no se escribe nada)'); return
    if os.path.exists(OUT) and not a.force:
        sys.exit(f'{OUT} ya existe (puede llevar retoques del usuario): --force para rehacerlo')
    open(OUT, 'w', encoding='utf-8').write(L.to_json())
    print('escrito', os.path.relpath(OUT, ROOT))


if __name__ == '__main__':
    main()
