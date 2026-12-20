"""«Ida y vuelta» (2026-12-20, docs/design/progression-ideas.md, idea 2): retoque de La Bahía de las Mareas (6-3).

El nivel tiene retoques A MANO del usuario: NO se reconstruye (levels_costa_helada_2.py es historia); este guion parcha el
JSON una sola vez (se niega si ya está hecho). La ida es la de siempre sin sus dos puertas; la meta pasa a estar sobre la
SALIDA, fuera de alcance; el faro abre el mar (inundación 10, hasta lo alto de la fila 16) y se vuelve por arriba, sobre
el hielo varado que ahora flota. El monstruo NO nada: todo el camino es en seco.

Por qué en la ida no se llega arriba: los tablones altos están en la fila 13, a 4 filas del hielo varado en los muelles
(fila 17; el salto doble sube 3); flotando (cara ≈ 0,8 sobre la 16) están a 2,2.

    python3 tools/levelgen/bahia_ida_y_vuelta.py --apply
    python3 tools/levelgen/bahia_ida_y_vuelta.py --variant <ida|baja|vuelta> <salida.json>   (para level_solve, que no
        mueve ni el agua ni los icebergs: agua fija y hielo hecho bloques donde queda)
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(__file__))
sys.argv, ARGS = sys.argv[:1], sys.argv[1:]
import retheme

PATH = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'levels', 'bahia_de_las_mareas.json')
enc = lambda i: i % 16 + (i // 16) * 2 ** 17
FBRICK, IROCK, IBRICK, GLACIER, SBRICK, IPILLAR, FWINDOW, FPLAT, ILEDGE = (enc(i) for i in range(50, 59))
FINISH, SW_OFF, SW_ON = 11, 14, 13
SEA_ID = 10
BERGS = [(27, 17), (33, 17), (74, 17), (79, 17), (94, 17), (101, 17), (117, 17), (121, 17), (134, 17), (139, 17), (144, 25)]
PLANKS = [(15, 17), (21, 23), (53, 54), (59, 61), (66, 68), (128, 130)]      # fila 13
BUBBLES = [(13, 17), (19, 25), (25, 25), (35, 25), (52, 25), (57, 25), (64, 25), (69, 25), (81, 25), (93, 24), (106, 24),
           (115, 25), (125, 25), (131, 25), (143, 25), (147, 25)]


def patch(d):
    T, B = d['tiles'], d['bgTiles']
    assert not any(e['type'] == 'flood' and e['props'].get('id') == SEA_ID for e in d['entities']), 'ya está hecho'
    def put(c0, r0, c1, r1, v, g=T):
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1): g[r - 1][c - 1] = v
    ents = d['entities']
    def ent(t, c, r, **p):
        e = {'type': t, 'col': c, 'row': r}
        if p: e['props'] = p
        ents.append(e)
    # fuera las puertas y sus Activadores: el barco se cruza por arriba (pleamar) o por la bodega (bajamar)
    ents[:] = [e for e in ents if e['type'] != 'door']
    for l in d['links']: put(l['col'], l['row'], l['col'], l['row'], 0)
    # la meta, sobre la salida (a 4 filas: en la ida no se llega)
    for r in range(len(T)):
        for c in range(len(T[0])):
            if T[r][c] == FINISH: T[r][c] = 0
    put(2, 14, 11, 14, IBRICK); put(5, 11, 6, 13, FINISH)
    for c in (3, 10): put(c, 15, c, 17, IPILLAR, B)
    # los tablones altos con sus pilotes
    for a, b in PLANKS:
        put(a, 13, b, 13, FPLAT)
        for r in range(14, 26):
            m = (a + b) // 2
            if B[r - 1][m - 1] == 0 and T[r - 1][m - 1] == 0: B[r - 1][m - 1] = IPILLAR
    put(73, 13, 77, 13, FPLAT)                   # el toldo de la lonja: punto de control de la vuelta
    ent('checkpoint', 75, 12)
    # al tejado del almacén por su fachada
    put(51, 11, 52, 11, ILEDGE); put(53, 9, 54, 9, ILEDGE)
    # la ventana del faro y la sala de la compuerta
    put(148, 9, 149, 10, 0)
    put(159, 8, 159, 8, SW_OFF)
    d['links'] = [{'col': 159, 'row': 8, 'to': SEA_ID}]
    for c, r in BERGS:
        ent('iceberg', c, r, width=3 if r == 25 else 2, anchored=True, float=0.8, capacity=6)
    for c, r in BUBBLES: ent('bubbles_up', c, r)
    for e in ents:                               # (los pingüinos, entre el hielo varado)
        if e['type'] == 'penguin' and e['col'] == 30: e['props']['patrol'] = {'left': 29, 'right': 32}
        if e['type'] == 'penguin' and e['col'] == 96: e['props']['patrol'] = {'left': 96, 'right': 100}
        if e['type'] == 'penguin' and e['col'] == 137: e['props']['patrol'] = {'left': 136, 'right': 138}
    # la vuelta: estrellas que guían y alguien en el tejado
    for c, r in ((129, 11), (60, 11), (44, 3), (22, 11)): ent('star', c, r)
    ent('crabby_ice', 43, 4, patrol={'left': 41, 'right': 46})
    ent('checkpoint', 157, 10)
    ent('hint', 12, 17, important=True, look=[{'col': 6, 'row': 12}], lookTime=2.0, text='tut.bay_goal')
    ent('hint', 163, 10, text='tut.bay_sluice', radius=5)
    # el mar entero (primero en la lista: donde se solapa con la marea, manda su tinte)
    ents.insert(0, {'type': 'flood', 'col': 2, 'row': 12, 'props': {
        'id': SEA_ID, 'control': 'switch', 'corner': {'col': 155, 'row': 27}, 'cold': 4, 'startLevel': 0, 'maxLevel': 12,
        'riseSpeed': 1.5, 'fallSpeed': 1.5, 'reveal': True, 'look': [{'col': 14, 'row': 15}]}})
    d['modes'] = []                              # (en una carrera bastaba con esperar junto a la meta)
    busy = {(e['col'] + k, e['row']) for e in ents for k in range(int(e.get('props', {}).get('width', 1)))
            if e['type'] in ('iceberg', 'hint', 'checkpoint', 'bubbles_up')}
    d['foliage'] = [f for f in d['foliage'] if (f['col'], f['row']) not in busy
                    and not (T[f['row'] - 1][f['col'] - 1] not in (0, 9))]


def variant(d, kind):
    T = d['tiles']
    ents = d['entities']
    lv = {'ida': 9, 'baja': 0, 'vuelta': 12}[kind]
    for e in ents:
        if e['type'] != 'iceberg': continue
        p = e.get('props', {}); w = int(p.get('width', 3))
        row = {'ida': 19, 'baja': 25, 'vuelta': 15}[kind]
        if e['row'] == 17 and kind != 'vuelta': row = 17
        if not p.get('anchored') and kind == 'vuelta': continue      # (los sueltos, donde los dejen: no se cuenta con ellos)
        for c in range(e['col'], e['col'] + w):
            if T[row - 1][c - 1] == 0: T[row - 1][c - 1] = IBRICK
    ents[:] = [e for e in ents if e['type'] not in ('iceberg', 'flood')]
    ents.append({'type': 'flood', 'col': 2, 'row': 12, 'props': {'id': 1, 'corner': {'col': 155, 'row': 27}, 'cold': 4,
                                                                  'startLevel': lv, 'maxLevel': lv}})


if __name__ == '__main__':
    d = json.load(open(PATH))
    if '--apply' in ARGS:
        patch(d); retheme.save(PATH, d); print('hecho:', PATH)
    elif ARGS and ARGS[0] == '--variant':
        variant(d, ARGS[1]); retheme.save(ARGS[2], d)
    else: print(__doc__)
