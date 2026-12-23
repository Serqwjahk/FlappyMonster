#!/usr/bin/env python3
# tools/levelgen/levels_flappy_pantano.py
# Las TRES etapas del Pantano (zona 2 de la campaña Flappy; docs/design/flappy-zone-2-swamp.md), con las reglas de las del
# Valle (levels_flappy_valle.py: tramos que no se repiten, la ruta principal nunca necesita carga, cada jaula y muro se abre
# con las cargas de antes, 4 filas libres sobre la piedra). Los ids se guardan en las partidas: nunca se renombran. Escribe
# SOLO pantano_1/2/3.json.
#   1 «El lodo» (200 px/s): huecos de 4 a ras del lodo, troncos inclinados (el hueco es una diagonal), un tronco hueco cuyo
#     suelo es el lodo y las primeras burbujas, sueltas, con premio arriba para quien se deje llevar
#   2 «El gas» (210 px/s): huecos de 3; una galería arriba y otra abajo tras troncos podridos (hay que hacer explotar la burbuja
#     que pasa por delante), ascensores (de un hueco abajo del todo a uno arriba) y campos de burbujas
#   3 «Las lianas» (220 px/s): lianas solas, en pareja y en batería, faroles que encienden el gas, y una cornisa: arriba el
#     premio, abajo lianas cortas
# Regla de las burbujas: del respiradero al tronco siguiente, 5 columnas o más (salir machacando cuesta alrededor de 1 s, unas 3).
# Regla de los premios (el usuario, 2026-12-21): la ruta opcional de una jaula nunca es más fácil que la principal — arriba,
#   tocones alternos (flappy_lib.slalom); en la galería de abajo, faroles y lianas (flappy_campaign `premios` lo cuenta).
# Fondo: el del Pantano (`swamp`, tools/art/world/make_swamp_sky.py); música, la del Valle hasta que tenga la suya.
#   python3 tools/levelgen/levels_flappy_pantano.py
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from flappy_lib import Course, ledge, tunnel


def gallery(s, floor, inside):
    """GALERÍA de arriba tras un TRONCO PODRIDO: túnel de 4 filas (piedra en `floor`) con su respiradero dos columnas antes;
    por debajo, los huecos; dentro, tocones alternos (slalom). `inside(c0)` pone lo de dentro (filas 2-3)"""
    c0 = s.c
    under = s.at([(c0 + 4, 7, 4), (c0 + 10, 7, 4)])
    _, solids, air = tunnel(c0, c0 + 13, under, floor=floor)
    s.rotten(c0, floor - 1, floor - 1)
    s.solids += solids
    s.air += air
    s.vent(c0 - 2, every=1.8)
    s.slalom(c0 + 2, c0 + 12)
    inside(c0)
    s.c = c0 + 18


# ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# 1 «EL LODO»
s = Course(background='swamp', mud=True)
# A bienvenida: cada 8, los huecos van bajando hasta el lodo; una jaula fácil a la vista
a = s.pillars(8, [(4, 4), (6, 4), (7, 4), (7, 4), (5, 4)])
s.mid('flapcharge', a[1]); s.mid('flapcharge', a[3])
s.cage(a[2][0] + 4, 7, 1, 'none')
# B troncos INCLINADOS: tres juntos, el hueco es una diagonal que baja o sube
s.skip(1)
b = [s.corridor(t, 4, after=7) for t in ([4, 5, 6], [6, 5, 4], [3, 4, 5], [7, 6, 5, 4])]
s.mid('flapcharge', b[0][1]); s.mid('apple', b[2][1])
# C el tronco HUECO: 11 columnas a ras del lodo (el suelo es el lodo: caer atrapa, no quita vida)
s.skip(1)
c = s.corridor([7, 7, 8, 8, 8, 8, 8, 8, 8, 7, 7], 4, after=9)
s.mid('flapcharge', c[5])
# D las primeras burbujas: sitio de sobra; dejarse llevar da premio arriba del todo
s.vent(s.c - 4)
s.put('apple', s.c + 1, 2)
d = s.pillars(14, [(3, 4), (4, 4)])
s.vent(d[0][0] + 6); s.put('flapcharge', d[0][0] + 10, 2)
# E la zambullida: una jaula en la fila 10, a ras del lodo, entre dos huecos bajos (2 de carga)
s.c = d[1][0] + 8
e = s.pillars(7, [(7, 4), (7, 4)])
s.cage(e[0][0] + 3, 10, 2, 'small')
# F el campo de burbujas: un respiradero entre cada dos troncos; esquivarlas o salir a tiempo
s.skip(1)
f = s.pillars(10, [(4, 4), (6, 4), (3, 4), (5, 4)])
s.vent(f[0][0] + 4, first=0.8); s.vent(f[1][0] + 4); s.vent(f[2][0] + 4, first=1.4)
s.mid('flapcharge', f[1]); s.mid('apple', f[3])
# G la diagonal larga: baja hasta el lodo y vuelve a subir
g = s.corridor([3, 4, 5, 6, 7, 7, 6, 5, 4], 4, after=8)
s.mid('flapcharge', g[4])
# H el nido: una jaula colgada del tronco, fila 2, sobre un hueco bajo; la burbuja de antes sube hasta ella
s.vent(s.c - 5)
h = s.pillars(8, [(2, 4), (6, 4)])
s.cage(h[1][0], 2, 1, 'none')
# I el zigzag final, con dos respiraderos
i = s.pillars(7, [(3, 4), (7, 4), (3, 4), (7, 4), (4, 4)])
s.vent(i[1][0] + 2); s.vent(i[3][0] + 2, first=1)
s.put('apple', i[-1][0] + 4, 5)
# MOTAS (puntos): dos arcos que piden desviarse
s.motes(a[0], a[1], 2); s.motes(a[3], a[4], 3)
s.write('pantano_1', "El Pantano 1", "The Swamp 1", 200)


# ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# 2 «EL GAS»
s = Course(background='swamp', mud=True)
# A calentamiento, ya con una burbuja
a = s.pillars(7, [(4, 4), (6, 3), (3, 3), (5, 3)])
s.vent(a[1][0] + 2); s.mid('flapcharge', a[0]); s.mid('flapcharge', a[2])
# B la galería de arriba: el tronco podrido no lo abre la ráfaga, sino la burbuja al explotar; dentro, carga y jaula
s.skip(1)
b = s.pillars(7, [(3, 4)])
s.mid('flapcharge', b[0])
s.skip(1)
gallery(s, 5, lambda c0: (s.put('flapcharge', c0 + 3, 3), s.cage(c0 + 9, 2, 1, 'none'), s.put('flapcharge', c0 + 12, 3)))
# C los ASCENSORES: de un hueco pegado al lodo a otro arriba del todo; la burbuja hace media subida (o aletear sin parar)
c = s.at([(s.c, 8, 4), (s.c + 8, 1, 3), (s.c + 17, 8, 4), (s.c + 25, 1, 3)])
s.vent(c[0][0] + 2); s.vent(c[2][0] + 2)
s.mid('flapcharge', c[1]); s.mid('apple', c[3])
s.skip(9)
# D la galería de ABAJO: la piedra en la fila 7 parte la pantalla. Arriba, los huecos; abajo, tras el tronco podrido y a ras del
#   lodo, carga y jaula entre dos faroles y dos lianas colgados de la piedra (pasar cuando no chispean / entre vaivenes)
s.mid('flapcharge', s.pillars(8, [(6, 4)])[0])
D0 = s.c
D1 = D0 + 18
up = s.at([(D0 + 3, 2, 3), (D0 + 9, 3, 3), (D0 + 15, 2, 3)])
s.solids += [(k, 7) for k in range(D0, D1 + 1)]
s.air += [(k, r) for k, _, _ in up for r in range(8, 12)]
s.rotten(D0, 11, 4)
s.vent(D0 - 2, every=1.8)
s.lamp(D0 + 3, 9); s.put('flapcharge', D0 + 6, 10)
s.put('vine', D0 + 8, 8, rows=2, swing=40, period=2.6)
s.lamp(D0 + 11, 9, first=1.2); s.cage(D0 + 13, 9, 1, 'none')
s.put('vine', D0 + 15, 8, rows=2, swing=40, period=2.6, phase=0.5); s.put('apple', D0 + 17, 10)
s.mid('flapcharge', up[1])
s.c = D1 + 7
# E el campo espeso: tres respiraderos seguidos entre troncos (una ráfaga los encadena todos)
e = s.pillars(14, [(5, 4), (3, 4), (6, 4)])
for k in (0, 1):
    for j in range(3):
        s.vent(e[k][0] + 3 + j * 2, first=j * 0.8, every=3)
s.mid('flapcharge', e[1])
# F el cañón: 18 columnas de 3 que bajan y suben, con una burbuja a la entrada
s.vent(s.c - 8)
f = s.corridor([4, 4, 5, 5, 6, 6, 7, 7, 7, 6, 6, 5, 5, 4, 4, 3, 3, 3], 3, after=8)
s.mid('flapcharge', f[8])
# G dobles: dos troncos con dos columnas entre ellos, el segundo hueco una fila más allá; una jaula a ras del lodo
g = s.at([(s.c, 5, 3), (s.c + 3, 6, 3), (s.c + 11, 3, 3), (s.c + 14, 2, 3)])
s.vent(g[1][0] + 2)
s.cage(g[3][0] + 4, 9, 2, 'heart')
s.mid('flapcharge', g[1])
s.skip(9)
# H final: arriba y abajo, con burbujas en cada subida
h = s.pillars(7, [(6, 3), (2, 3), (7, 3), (3, 3), (5, 3)])
s.vent(h[0][0] + 2); s.vent(h[2][0] + 2)
s.put('apple', h[-1][0] + 4, 5)
# MOTAS (puntos): dos arcos que piden desviarse
s.motes(a[2], a[3], 3); s.motes(g[1], g[2], 9)
s.write('pantano_2', "El Pantano 2", "The Swamp 2", 210)


# ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# 3 «LAS LIANAS»
s = Course(background='swamp', mud=True)
# A la primera liana, sola y lenta, en un claro; luego otra más larga
a = s.pillars(12, [(4, 4), (4, 4), (5, 4)])
s.vine(a[0][0] + 6, 5, swing=35, period=3.4); s.vine(a[1][0] + 6, 6, swing=35, period=3)
s.mid('flapcharge', a[1]); s.mid('flapcharge', a[2])
# B en pareja: una corta y otra larga, a contratiempo (pasar entre los dos troncos o cortar una)
s.vine(s.c - 6, 4, swing=30); s.vine(s.c - 3, 7, swing=25, phase=0.5)
b = s.pillars(8, [(5, 4), (3, 3)])
s.mid('apple', b[0])
# C el primer FAROL: enciende las burbujas del respiradero de debajo; pasar entre dos chispas, lejos del gas
s.skip(3)
s.lamp(s.c - 5, 4); s.vent(s.c - 5)
c = s.pillars(11, [(6, 4), (4, 4)])
s.lamp(c[0][0] + 5, 6, first=1); s.vent(c[0][0] + 5, first=0.6)
s.mid('flapcharge', c[0]); s.mid('flapcharge', c[1])
s.cage(c[1][0] + 4, 2, 2, 'none')
# D el tronco inclinado con una liana a la salida
d = s.corridor([4, 5, 6, 6, 5, 4], 4, after=11)
s.vine(s.c - 5, 6, swing=30, period=3)
s.mid('flapcharge', d[3])
# E la cornisa: piedra en la fila 5. Abajo, huecos de 4 con lianas cortas que cuelgan de la piedra; arriba, tocones alternos, dos
#   cargas y una jaula
e0 = s.pillars(7, [(4, 4)])
E0 = s.c
low = s.at([(E0 + 3, 7, 4), (E0 + 13, 7, 4), (E0 + 23, 7, 4)])
ls, la = ledge(E0, E0 + 24, low, 5)
s.solids += ls; s.air += la
s.slalom(E0 + 2, E0 + 22)
s.put('vine', E0 + 8, 6, rows=3, swing=45, period=2.6); s.put('vine', E0 + 18, 6, rows=3, swing=45, period=2.6, phase=0.4)
s.put('flapcharge', E0 + 6, 2); s.put('flapcharge', E0 + 14, 2)
s.cage(E0 + 21, 2, 2, 'magnet_all')
s.mid('apple', low[1])
s.c = E0 + 32
# F la batería: tres lianas seguidas, cada una un tercio más tarde (se pasan de una corrida, al ritmo)
f = s.pillars(22, [(4, 4), (5, 4)])
for k in range(3):
    s.vine(f[0][0] + 5 + 6 * k, 6 - k % 2, swing=30, period=3, phase=round(k * 0.33, 2))
s.mid('flapcharge', f[0])
s.skip(-14)
# G el farol guardián: junto a un tronco podrido; sus chispas hacen explotar la burbuja y abren la galería ellas solas (esperar) o
#   con una ráfaga (sin esperar)
g = s.pillars(8, [(3, 4)])
s.mid('flapcharge', g[0])
s.lamp(s.c - 2, 5, every=2.4)
gallery(s, 5, lambda c0: (s.put('flapcharge', c0 + 3, 3), s.cage(c0 + 9, 2, 1, 'none'), s.put('apple', c0 + 12, 3)))
# H el final: lianas, un farol y agujas de 3
h = s.pillars(11, [(4, 3), (6, 3), (3, 3), (5, 3)])
s.vine(h[0][0] + 5, 6, swing=30); s.lamp(h[1][0] + 5, 5); s.vent(h[1][0] + 6, first=0.5); s.vine(h[2][0] + 5, 5, swing=35, phase=0.25)
s.mid('flapcharge', h[1])
s.put('apple', h[-1][0] + 4, 5)
# MOTAS (puntos): dos arcos que piden desviarse
s.motes(b[0], b[1], 9); s.motes((a[0][0] + 2, 6, 3), (a[0][0] + 9, 6, 3), 9)      # (el 2º, por debajo de la primera liana)
s.write('pantano_3', "El Pantano 3", "The Swamp 3", 220)
