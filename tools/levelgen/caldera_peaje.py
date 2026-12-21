#!/usr/bin/env python3
"""Caldera Roja (8-2): EL PEAJE (docs/design/progression-ideas.md § 11; el diseño es del usuario, 2026-12-21). Parche de
una vez sobre el JSON (el nivel lleva sus manos: no se reconstruye); se niega a pasar dos veces.
  · La verja (71,11) pasa a ser la BOCA DE PIEDRA (puerta 3 × 3, `source = 'toll'`), en su mismo sitio de la lista (las vidas
    extra se guardan por posición). Fuera el Activador (18,30) y su enlace.
  · El POWER-UP de resistencia al fuego donde estaba el Activador, con su cartel: paga la Boca, o se usa para…
  · …la SALA ESCONDIDA, en la roca de abajo a la izquierda: se entra buceando por la lava (del fondo del lago de abajo,
    por debajo de la orilla, hasta su poza) y se sale a pie por una plataforma que solo se atraviesa subiendo. Dentro: el casco (que
    estaba en (59,33)), una vida, una manzana y estrellas.

    python3 tools/levelgen/caldera_peaje.py --apply
"""
import os, sys
ARGS = sys.argv[1:]
sys.argv = sys.argv[:1]
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import json, retheme

PATH = os.path.join(HERE, '..', '..', 'assets', 'levels', 'caldera_roja.json')
def enc(i): return i % 16 + (i // 16) * 2 ** 17
ROCK, LAVA, ONEWAY, DROP, SW_OFF = enc(38), 3, 2, 10, 14


def patch(d):
    ents, T = d['entities'], d['tiles']
    assert not any((e.get('props') or {}).get('source') == 'toll' for e in ents), 'ya está puesto'
    def rect(c0, r0, c1, r1, v, was=ROCK):
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                assert T[r - 1][c - 1] == was, (c, r, T[r - 1][c - 1])
                T[r - 1][c - 1] = v
    def one(ty, c, r):
        f = [e for e in ents if e['type'] == ty and (e['col'], e['row']) == (c, r)]
        assert len(f) == 1, (ty, c, r)
        return f[0]
    def add(ty, c, r, **props):
        e = {'col': c, 'row': r, 'type': ty}
        if props: e['props'] = props
        ents.append(e)

    # la Boca y su cartel
    gate = one('door', 71, 11); gate['col'] = 70; gate['props'] = {'source': 'toll', 'width': 3, 'height': 3}
    one('hint', 68, 11)['props']['look'] = [{'col': 19, 'row': 32}]
    rect(18, 30, 18, 30, 0, SW_OFF); d['links'] = []
    # el power-up
    add('powerup', 19, 33); add('hint', 17, 33, text='tut.caldera_fuego')

    # la sala, el pasillo bajo el suelo de la cueva y la poza donde sale el buceo (la lava pasa bajo un labio de roca;
    # sin la resistencia se muere por el camino, ni con casco; con ella sobra más de la mitad)
    rect(3, 30, 9, 36, 0); rect(10, 35, 18, 36, 0)
    rect(17, 37, 21, 38, LAVA)
    # la salida: una plataforma de un solo sentido hundida una casilla en el suelo de la cueva (dos casillas de salto; una
    # repisa en el pasillo atrapaba al jugador — mide 1,3 casillas — contra el techo)
    rect(13, 34, 14, 34, 0); rect(13, 35, 14, 35, ONEWAY, 0)
    # dentro
    rect(3, 34, 4, 34, DROP, 0); rect(6, 32, 9, 32, DROP, 0)
    h = one('helmet', 59, 33); h['col'], h['row'] = 7, 36
    add('apple', 9, 36); add('extralife', 8, 31)
    for c, r in ((3, 33), (4, 31), (6, 31), (24, 37), (20, 38), (17, 38), (4, 36), (11, 36)): add('star', c, r)


if __name__ == '__main__':
    d = json.load(open(PATH, encoding='utf-8'))
    patch(d)
    if '--apply' in ARGS: retheme.save(PATH, d); print('guardado')
