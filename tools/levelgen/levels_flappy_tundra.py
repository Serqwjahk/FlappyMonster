#!/usr/bin/env python3
# tools/levelgen/levels_flappy_tundra.py
# Las TRES etapas de la Tundra (zona 5 de la campaña Flappy; docs/design/flappy-zone-5-tundra.md), con las reglas de las demás zonas
# (tramos que no se repiten; la ruta principal nunca necesita carga; cada jaula y cada muro se abre con las cargas de antes; la ruta
# del premio, nunca más fácil que la principal; un solo regalo, en la jaula que más carga pide; dos arcos de motas al final de la
# lista). Los ids van en las partidas: nunca se renombran. Escribe SOLO tundra_1/2/3.json.
# El usuario, 2026-12-23: «le falta más dificultad, ya está bastante avanzado»: más rápido que la Taiga, bocas de 3 filas, algo que evitar en
# casi cada pilar y, en la ventisca, granizo (flappy_campaign `escala` lo compara con la zona anterior).
#   1 «Púas de hielo» (225 px/s): huecos que se cierran y se abren con su ritmo; y chorros que congelan
#   2 «La ventisca» (212 px/s): se ve poco: mirar entre racha y racha, y volar de memoria
#   3 «Los focos» (230 px/s): esquivar la luz, o ponerse tras un pilar; al final, todo junto
# Todo toca algo: pinchos y chorros su pilar, los focos el techo o la piedra (flappy_campaign `tundra`).
# Fondo `tundra`, música `flappy_tundra` (flappy_lib.ZONE_MUSIC) y comida, un pescado helado (Zones `food`).
#   python3 tools/levelgen/levels_flappy_tundra.py
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from flappy_lib import Course, ledge, tunnel


def upper(s, length, under, wall=None, **slalom):
    """Una ruta de ARRIBA de 4 filas sobre piedra en la fila 5, de `length` columnas: cornisa abierta o, con `wall`, un túnel tras un
    muro agrietado que pide esa carga. `under` = huecos de debajo [(columna relativa, fila, alto)]. → la primera columna"""
    c0 = s.c
    low = s.at([(c0 + c, top, h) for c, top, h in under])
    if wall:
        ents, solids, air = tunnel(c0, c0 + length, low, min_charge=wall, floor=5)
        s.ents += ents
    else:
        solids, air = ledge(c0, c0 + length, low, 5)
    s.solids += solids
    s.air += air
    s.slalom(c0 + 2, c0 + length - 2, **slalom)
    s.c = c0 + length + 6
    return c0, low


def stub(col, low=False):
    """el tocón de una ruta de arriba (slalom), como un hueco para spike() y jet(): `low`, el que sale de la piedra (fila 4)"""
    return (col, 1, 3) if low else (col, 2, 10)


# ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# 1 «PÚAS DE HIELO»
s = Course(background='tundra', mud='ice')
# A bienvenida: el primer pincho, solo; una jaula fácil a la vista
a = s.pillars(10, [(4, 4), (5, 4), (3, 4), (5, 4)])
s.mid('flapcharge', a[0]); s.spike(a[1], 'up'); s.cage(a[1][0] + 5, 9, 1, 'none')
s.mid('flapcharge', a[2]); s.spike(a[2], 'up', first=1); s.spike(a[3], 'down')
# B las FAUCES: arriba y abajo a la vez: el hueco se cierra del todo y se abre: pasar entre mordisco y mordisco
s.skip(1)
b = s.pillars(10, [(4, 4), (5, 4), (3, 4), (6, 4), (4, 4)])
for k, g in enumerate(b): s.spike(g, 'up', first=k * 0.9, rest=1.9); s.spike(g, 'down', first=k * 0.9, rest=1.9)
s.spike(b[0], 'up'); s.spike(b[2], 'down', first=1); s.spike(b[4], 'up', first=2)
s.mid('flapcharge', b[1]); s.mid('apple', b[3])
# C las LANZAS: salen de la cara del pilar, a lo largo: subir y bajar entre ellas antes de llegar al hueco
s.skip(3)
c = s.pillars(11, [(7, 3), (2, 3), (7, 3), (3, 4)])
s.spike(c[0], 4, 5); s.spike(c[1], 8, 5, first=1); s.spike(c[2], 3, 4, back=True); s.spike(c[2], 5, 5, first=1.7); s.spike(c[3], 8, 5)
s.spike(c[1], 6, 4, first=2.6); s.spike(c[3], 'up', first=0.8)
s.mid('flapcharge', c[1])
# D la CORNISA: arriba, tocones, y en cada uno del techo un pincho; abajo, el primer chorro
s.skip(1)
D0, low = upper(s, 24, [(4, 7, 4), (13, 7, 4), (21, 7, 4)])
for k in (6, 14, 22): s.spike(stub(D0 + k), 'up', first=k * 0.1)
s.put('flapcharge', D0 + 8, 2); s.put('flapcharge', D0 + 16, 2); s.cage(D0 + 23, 3, 2, 'none')
s.jet(low[0], 'down', 2, first=1.2, rest=2.2); s.jet(low[1], 'up', 2, rest=2.2); s.jet(low[2], 'down', 2, first=2, rest=2.2); s.mid('apple', low[1])
# E los CHORROS: congelan: el hueco entero se llena; esperar su soplo y entrar detrás
s.skip(1)
e = s.pillars(11, [(5, 4), (3, 4), (6, 4), (4, 4)])
s.jet(e[0], 'up', 3); s.jet(e[1], 'down', 3, first=1); s.jet(e[2], 'up', 3, first=0.5); s.jet(e[3], 'down', 3, first=1.5)
s.spike(e[1], 9, 4, first=0.7); s.spike(e[2], 3, 4, first=1.4); s.spike(e[3], 10, 4)      # (y una lanza en la cara de cada uno)
s.mid('flapcharge', e[0]); s.mid('flapcharge', e[2])
# F el PASILLO que muerde: columnas seguidas con pinchos a contratiempo, arriba y abajo: ir de claro en claro
s.skip(2)
f1 = s.corridor([4, 4, 4, 5, 5, 5, 5], 5, after=9)
f2 = s.corridor([5, 5, 4, 4, 3, 3, 3], 5, after=9)
s.spike(f1[1], 'up'); s.spike(f1[5], 'down', first=1.7); s.spike(f2[1], 'down', first=0.6); s.spike(f2[5], 'up', first=2.3)
s.spike(f1[3], 'down', first=0.9); s.spike(f2[3], 'up', first=1.5)
s.mid('flapcharge', f1[3]); s.mid('flapcharge', f2[3])
# G la COLUMNATA: a paso corto; pincho, chorro, pincho, chorro
s.skip(1)
g_ = s.pillars(7, [(4, 4), (5, 4), (6, 4), (5, 4), (4, 4), (3, 4)])
s.spike(g_[1], 'up'); s.jet(g_[2], 'down', 2, first=0.8); s.spike(g_[3], 'up', first=1.6); s.jet(g_[4], 'down', 2, first=2.4)
s.spike(g_[0], 'down', first=2); s.spike(g_[5], 'up', first=1)
s.mid('flapcharge', g_[3])
# H el túnel del tesoro: un muro de 2; en los tocones, pinchos y un chorro; la jaula que más pide
s.skip(3)
H0, low = upper(s, 28, [(5, 7, 4), (14, 7, 4), (23, 7, 4)], wall=2)
s.spike(stub(H0 + 6), 'up'); s.jet(stub(H0 + 14), 'up', 2, first=1); s.spike(stub(H0 + 22), 'up', first=0.5)
for k, r in ((4, 2), (12, 2), (20, 2)): s.put('flapcharge', H0 + k, r)
s.cage(H0 + 25, 2, 3, 'anchor')
s.spike(low[0], 'up', 1); s.jet(low[1], 'down', 2, first=0.6); s.spike(low[2], 'down', first=1); s.mid('apple', low[1])
# I el final: zigzag; lanza, fauces, chorro
i = s.pillars(10, [(3, 3), (7, 3), (3, 4), (5, 4)])
s.spike(i[1], 4, 4); s.spike(i[2], 'up'); s.spike(i[2], 'down'); s.jet(i[3], 'up', 3)
s.spike(i[0], 8, 4, first=1.2); s.spike(i[3], 10, 4, first=0.5); s.put('apple', i[-1][0] + 5, 5)
s.motes(a[1], a[2], 1); s.motes(e[1], e[2], 10)
s.write('tundra_1', "La Tundra 1", "The Tundra 1", 225)


# ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# 2 «LA VENTISCA»
s = Course(background='tundra', mud='ice')
# A en claro, y a ella: dos pilares para mirar; luego, la primera ventisca, corta
a = s.pillars(10, [(4, 4), (5, 4), (3, 4), (5, 4), (4, 4)])
s.mid('flapcharge', a[0]); s.mid('flapcharge', a[2]); s.cage(a[3][0] + 5, 9, 1, 'none')
s.spike(a[3], 'up'); s.spike(a[4], 'down', first=1.2)
s.blizzard(a[1][0] + 2, a[4][0] + 4)
# B la ESCALERA a ciegas: cada hueco, dos filas más allá del anterior: la estela de cargas y manzanas la dice
s.skip(5)
b = s.pillars(9, [(2, 4), (4, 3), (6, 4), (7, 3), (5, 4), (3, 3)])
s.blizzard(b[0][0] - 6, b[5][0] + 3)
s.mid('flapcharge', b[1]); s.mid('apple', b[3]); s.mid('flapcharge', b[4])
# C el viento de CARA y el de COLA, con pinchos en los huecos
s.skip(5)
c = s.pillars(11, [(4, 4), (6, 4), (3, 4), (5, 4)])
s.blizzard(c[0][0] - 6, c[1][0] + 5, hail=1.2); s.blizzard(c[2][0] - 5, c[3][0] + 4, 'right', hail=1.2)
s.spike(c[0], 'down', first=0.4); s.spike(c[2], 'up', first=0.3)
s.spike(c[1], 'up', first=0.8); s.spike(c[2], 'down'); s.spike(c[3], 'up', first=1.6)
s.mid('flapcharge', c[2])
# D la CORNISA: con la nieve encima, elegir ruta; arriba, tocones y un pincho; abajo, huecos con chorro
s.skip(4)
D0, low = upper(s, 26, [(4, 7, 4), (13, 7, 4), (22, 7, 4)])
s.blizzard(D0 - 2, D0 + 27)
s.spike(stub(D0 + 14), 'up'); s.spike(stub(D0 + 22), 'up', first=1.5)
s.put('flapcharge', D0 + 8, 2); s.put('flapcharge', D0 + 16, 2); s.cage(D0 + 25, 2, 2, 'none')
s.spike(stub(D0 + 6), 'up', first=0.8)
s.spike(low[0], 'up', first=0.6); s.jet(low[1], 'up', 2); s.spike(low[2], 'down', first=1.4); s.mid('apple', low[1])
# E el PASADIZO: un pasillo que se curva, a ciegas: seguir la pared
s.skip(4)
e1 = s.corridor([4, 4, 5, 5, 6, 6, 6, 5, 5], 4, after=8)
e2 = s.corridor([5, 5, 4, 4, 3, 3, 3, 4, 4], 4, after=9)
s.blizzard(e1[0][0] - 6, e2[-1][0] + 4)
s.spike(e1[2], 'up', 1); s.spike(e1[6], 'down', 1, first=1.6); s.spike(e2[2], 'down', 1, first=0.8); s.spike(e2[6], 'up', 1, first=2.2)
s.mid('flapcharge', e1[4]); s.mid('flapcharge', e2[4])
# F el viento que SUBE y el que BAJA: huecos cerca del mar, y cerca del techo
s.skip(5)
f = s.pillars(10, [(6, 4), (7, 4), (2, 4), (2, 4)])
s.blizzard(f[0][0] - 5, f[1][0] + 3, 'up', hail=1.3); s.blizzard(f[2][0] - 4, f[3][0] + 4, 'down', hail=1.3)
s.spike(f[0], 'down', first=0.5); s.spike(f[2], 'down', first=1); s.spike(f[3], 8, 4)
s.jet(f[1], 5, 4); s.mid('flapcharge', f[1]); s.mid('apple', f[3])
# G las LANZAS en la niebla: solo se ven de cerca; suenan antes
s.skip(5)
g_ = s.pillars(12, [(7, 4), (3, 4), (6, 4), (4, 4)])
s.blizzard(g_[0][0] - 6, g_[3][0] + 4, hail=1.1)
s.spike(g_[1], 'up', first=0.4); s.spike(g_[2], 3, 4, first=1.8); s.spike(g_[3], 'up', first=2)
s.spike(g_[0], 4, 4); s.spike(g_[1], 8, 4, first=1.2); s.jet(g_[2], 'up', 3); s.spike(g_[3], 9, 4, first=0.6)
s.mid('flapcharge', g_[1])
# H la jaula de tres, en lo más blanco: baja, entre dos huecos que muerden
s.skip(6)
h = s.pillars(12, [(6, 4), (7, 4), (4, 4)])
s.blizzard(h[0][0] - 6, h[2][0] + 3, hail=1.1)
s.spike(h[2], 'up', first=1); s.spike(h[2], 'down', first=1)
s.spike(h[0], 'up', first=0.5); s.spike(h[1], 'up'); s.mid('flapcharge', h[0]); s.cage(h[0][0] + 7, 10, 3, 'decoy')
# I el final: se abre el cielo; zigzag
s.skip(4)
i = s.pillars(9, [(3, 4), (6, 3), (3, 4), (5, 4)])
s.spike(i[0], 'down', first=0.7); s.spike(i[3], 'up', first=1.5); s.spike(i[3], 'down', first=1.5); s.spike(i[1], 3, 4); s.jet(i[2], 'down', 3); s.put('apple', i[-1][0] + 5, 5)
s.motes(a[0], a[1], 1); s.motes(i[0], i[1], 10)
s.write('tundra_2', "La Tundra 2", "The Tundra 2", 212)


# ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# 3 «LOS FOCOS»
s = Course(background='tundra', mud='ice')
# A el primer foco, solo y en claro; un pilar cerca para el tiro
a = s.pillars(12, [(4, 4), (5, 4), (4, 4)])
s.light(a[0][0] + 6); s.mid('flapcharge', a[1]); s.light(a[1][0] + 6, first=2.5); s.mid('flapcharge', a[2])
s.cage(a[2][0] + 5, 9, 1, 'none')
s.skip(1)
# B el CRUCE: dos focos a la vez, uno a cada lado, que se cruzan
b = s.pillars(15, [(5, 4), (3, 4), (5, 4)])
for k in (0, 1): s.light(b[k][0] + 4, swing=25, tilt=12, period=4); s.light(b[k][0] + 11, swing=25, tilt=-12, period=4, first=2)
s.spike(b[0], 'up'); s.spike(b[1], 'down', first=2.4, rest=2.2); s.spike(b[2], 'up', first=2)
s.mid('flapcharge', b[1]); s.mid('apple', b[2])
# C la COLUMNATA vigilada: pilares a paso corto bajo la luz: cada uno, un escondite
s.skip(1)
c = s.pillars(8, [(4, 4), (6, 4), (3, 4), (6, 4), (4, 4)])
s.light(c[0][0] + 4, swing=35); s.light(c[2][0] + 4, swing=35, first=1.2); s.light(c[3][0] + 4, swing=35, first=3)
s.spike(c[1], 'up', first=0.5, rest=2.2); s.spike(c[2], 'down', first=0.6, rest=2.2); s.spike(c[4], 'down')
s.mid('flapcharge', c[2])
# D la CORNISA: arriba, tocones, pinchos y un foco de pie que alumbra el techo; abajo, uno que cuelga de la piedra
s.skip(2)
D0, low = upper(s, 26, [(4, 7, 4), (13, 7, 4), (22, 7, 4)])
s.put('searchlight', D0 + 12, 4, mount='down', swing=45); s.spike(stub(D0 + 6), 'up'); s.spike(stub(D0 + 22), 'up', first=1)
s.put('flapcharge', D0 + 5, 2); s.put('flapcharge', D0 + 17, 2); s.cage(D0 + 25, 2, 2, 'none')
s.spike(stub(D0 + 14), 'up', first=2)
s.light(D0 + 8, 6, first=1); s.spike(low[1], 'down'); s.jet(low[2], 'up', 2, first=1); s.mid('apple', low[2])
# E luz y HIELO: el chorro cierra el hueco y el foco no deja esperar delante
s.skip(4)
e = s.pillars(12, [(5, 4), (3, 4), (6, 4), (4, 4)])
s.jet(e[0], 'up', 3); s.light(e[0][0] + 6, first=1); s.spike(e[1], 'up'); s.spike(e[1], 'down'); s.light(e[1][0] + 6, first=3)
s.jet(e[2], 'down', 3, first=1); s.light(e[2][0] + 6, tilt=-8); s.spike(e[3], 'up', first=0.6); s.spike(e[3], 'down', first=0.6)
s.mid('flapcharge', e[1]); s.mid('flapcharge', e[2])
# F el ALMACÉN: un pasillo con claros, y en cada claro un foco: salir cuando la luz se va
s.skip(1)
f1 = s.corridor([4, 4, 5, 5, 5], 4, after=9)
f2 = s.corridor([5, 5, 6, 6, 6], 4, after=9)
f3 = s.corridor([5, 5, 4, 4, 4], 4, after=9)
s.light(f1[-1][0] + 4, swing=40, period=4); s.light(f2[-1][0] + 4, swing=40, period=4, first=2)
s.spike(f1[2], 'up', 1); s.spike(f2[2], 'down', 1, first=1.2); s.spike(f3[2], 'up', 1, first=2.2)
s.mid('flapcharge', f2[2]); s.mid('apple', f3[2])
# G el túnel del tesoro: un muro de 2; tocones, dos focos de pie y un pincho; la jaula que más pide
s.skip(1)
G0, low = upper(s, 32, [(5, 7, 4), (16, 7, 4), (27, 7, 4)], wall=2)
s.put('searchlight', G0 + 8, 4, mount='down', swing=45); s.spike(stub(G0 + 14), 'up'); s.put('searchlight', G0 + 20, 4, mount='down', swing=45, first=2)
s.jet(stub(G0 + 22), 'up', 2, first=1)
for k, r in ((4, 2), (12, 2), (24, 2)): s.put('flapcharge', G0 + k, r)
s.cage(G0 + 31, 2, 3, 'full_charge')
s.light(G0 + 10, 6); s.light(G0 + 21, 6, first=2); s.spike(low[0], 'down', first=0.8); s.jet(low[1], 'down', 2); s.spike(low[2], 'up', first=1.6); s.mid('flapcharge', low[2])
# H el corazón de la Tundra: ventisca, púas, chorros y focos
s.skip(4)
h = s.pillars(13, [(5, 4), (3, 4), (6, 4), (4, 4), (5, 4)])
s.light(h[0][0] + 6); s.spike(h[1], 'up', first=1); s.blizzard(h[1][0] + 5, h[3][0] - 1, hail=1.2); s.jet(h[2], 'up', 3)
s.spike(h[3], 'down'); s.light(h[3][0] + 6, first=2, tilt=8); s.spike(h[4], 'up', first=0.8)
s.spike(h[0], 'up', first=1.4); s.spike(h[1], 'down', first=1); s.spike(h[2], 3, 4, first=0.9); s.spike(h[3], 'up')
s.mid('flapcharge', h[2]); s.put('apple', h[-1][0] + 5, 5)
s.motes(a[2], b[0], 2); s.motes(b[2], c[0], 1)
s.write('tundra_3', "La Tundra 3", "The Tundra 3", 230)
