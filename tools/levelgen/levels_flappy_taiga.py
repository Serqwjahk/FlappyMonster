#!/usr/bin/env python3
# tools/levelgen/levels_flappy_taiga.py
# Las TRES etapas de la Taiga (zona 4 de la campaña Flappy; docs/design/flappy-zone-4-taiga.md), con las reglas de las demás zonas
# (tramos que no se repiten; la ruta principal nunca necesita carga; cada jaula y cada muro se abre con las cargas de antes; la ruta
# del premio, nunca más fácil que la principal; un solo regalo, en la jaula que más carga pide; dos arcos de motas al final de la
# lista). Los ids van en las partidas: nunca se renombran. Escribe SOLO taiga_1/2/3.json.
#   1 «Ramas nevadas» (205 px/s): huecos de 4; pasar deprisa por debajo, o hacer que suelten la nieve y esperar
#   2 «Resina» (210 px/s): la cara de los troncos pega y los huecos gotean por dentro: el centro ya no es el sitio
#   3 «La serrería» (215 px/s): sierras en su raíl y troncos que caen: ritmo; al final, todo junto
# Todo toca algo: ramas y resina su tronco, las rampas el techo o la piedra (flappy_campaign `taiga`).
# Fondo `taiga`, música `flappy_taiga` (flappy_lib.ZONE_MUSIC) y comida, unos piñones (Zones `food`).
#   python3 tools/levelgen/levels_flappy_taiga.py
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
    """el tocón de una ruta de arriba (slalom), como un hueco para branch() y resin(): `low`, el que sale de la piedra (fila 4)"""
    return (col, 1, 3) if low else (col, 2, 10)


def hanging(s, step, tops):
    """troncos que solo CUELGAN (de la fila 1 a la top - 1; por debajo, libre) → huecos"""
    return s.pillars(step, [(t, 12 - t) for t in tops])


# ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# 1 «RAMAS NEVADAS»
s = Course(background='taiga', mud='snow')
# A bienvenida: la primera rama, sola; una jaula fácil a la vista
a = s.pillars(9, [(4, 4), (5, 4), (3, 4), (6, 4)])
s.mid('flapcharge', a[0]); s.branch(a[1], 3); s.cage(a[1][0] + 5, 9, 1, 'none')
s.mid('flapcharge', a[2]); s.branch(a[3], 3)
# B la AVENIDA: ramas a los dos lados de cada tronco: correr por una es llegar justo a la siguiente
s.skip(1)
b = s.pillars(9, [(4, 4), (6, 4), (3, 4), (6, 4)])
for g, r in zip(b, (2, 4, 2, 4)):
    s.branch(g, r); s.branch(g, max(1, r - 1), 'left')
s.mid('flapcharge', b[1]); s.mid('apple', b[3])
# C los PASOS: pinos juntos, con la rama en la boca: si te cae, entras hundido
s.skip(2)
c2 = s.corridor([6, 6, 5, 5, 4, 4, 4], 4, after=11)
c3 = s.corridor([4, 5, 5, 6, 6, 6, 5], 4, after=9)
for g, r in ((c2[0], 4), (c3[0], 2)): s.branch(g, r)
s.mid('flapcharge', c2[3]); s.mid('flapcharge', c3[4])
# D la CORNISA: arriba, tocones, y en cada uno del techo su rama; abajo, ramas bajo la piedra y más sitio
s.skip(1)
D0, low = upper(s, 24, [(4, 7, 4), (13, 7, 4), (21, 7, 4)])
for k in (6, 22): s.branch(stub(D0 + k), 1)
s.put('flapcharge', D0 + 8, 2); s.put('flapcharge', D0 + 16, 2); s.cage(D0 + 23, 3, 2, 'none')
s.branch(low[1], 6); s.mid('apple', low[1])
# E a RAS de la nieve honda: huecos bajos; una carga de nieve te mete en ella
s.skip(1)
e = s.pillars(9, [(7, 4), (6, 4), (7, 4), (4, 4)])
for g, r in ((e[0], 5), (e[1], 4), (e[2], 5)): s.branch(g, r)
s.mid('flapcharge', e[0]); s.cage(e[1][0] + 4, 10, 1, 'none'); s.mid('flapcharge', e[2])
# F el BOSQUE colgado: troncos que no llegan abajo, cada 6, cargados: por debajo, muy abajo, o deprisa
s.skip(1)
f = hanging(s, 6, [5, 4, 6, 3, 6])
for g in f: s.branch(g, g[1] - 1)
s.put('flapcharge', f[2][0] + 3, 8); s.put('flapcharge', f[3][0] + 3, 4)
# G la COLUMNATA: a paso corto, una rama sí y otra no
s.skip(3)
g_ = s.pillars(6, [(4, 4), (5, 4), (6, 4), (5, 4), (4, 4), (3, 4), (4, 4)])
for k in (1, 3, 5): s.branch(g_[k], g_[k][1] - 1)
s.mid('flapcharge', g_[3])
# H el túnel del tesoro: un muro de 2; dentro, una rama en el primer tocón del techo y otra en el último; la jaula que más pide
s.skip(3)
H0, low = upper(s, 28, [(5, 7, 4), (14, 7, 4), (23, 7, 4)], wall=2)
for k in (6, 22): s.branch(stub(H0 + k), 1)
for k, r in ((4, 2), (12, 2), (20, 2)): s.put('flapcharge', H0 + k, r)
s.cage(H0 + 25, 2, 3, 'soap')
s.branch(low[0], 6); s.branch(low[2], 6); s.mid('apple', low[1])
# I el final: zigzag con ramas en los de abajo
i = s.pillars(9, [(3, 4), (7, 4), (3, 4), (6, 4)])
s.branch(i[1], 4); s.branch(i[1], 2, 'left'); s.branch(i[3], 4); s.put('apple', i[-1][0] + 4, 5)
s.motes(a[2], a[3], 1); s.motes(e[2], e[3], 10)
s.write('taiga_1', "La Taiga 1", "The Taiga 1", 205)


# ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# 2 «RESINA»
s = Course(background='taiga', mud='snow')
# A la primera mancha, en la cara de un tronco; luego, el primer goterón, solo: el centro del hueco ya no es el sitio
a = s.pillars(9, [(4, 4), (5, 4), (3, 5), (5, 4)])
s.mid('flapcharge', a[0]); s.resin(a[1], down=3); s.drip(a[2], up=2); s.mid('flapcharge', a[2], 1)
s.cage(a[2][0] + 5, 9, 1, 'none')
# B la ESCALERA: de un hueco de abajo a uno de arriba y vuelta; la cara por la que se sube o se baja, pegajosa, y la boca también
s.skip(1)
b = s.pillars(8, [(3, 4), (6, 5), (2, 5), (6, 5), (3, 4)])
s.resin(b[1], up=4); s.drip(b[1], up=1); s.resin(b[2], down=4); s.drip(b[2], down=1); s.resin(b[3], up=4); s.drip(b[3], up=2); s.resin(b[4], down=4)
s.mid('flapcharge', b[1], 1); s.mid('flapcharge', b[3], 1)
# C las RENDIJAS: goterones arriba, abajo o en los dos lados
s.skip(2)
c = s.pillars(9, [(4, 5), (2, 5), (5, 5), (3, 5)])
s.drip(c[0], up=1, down=1); s.drip(c[1], up=2); s.drip(c[2], down=2); s.drip(c[3], up=2)
for g in c: s.resin(g, up=1, down=2)
s.mid('flapcharge', c[1], 1); s.put('apple', c[2][0], 6)
# D el PINAR: pasillos de 4 que gotean por dentro: subir y bajar entre goterones
s.skip(1)
d1 = s.corridor([4, 4, 4, 5, 5, 5, 5], 4, after=9)
d2 = s.corridor([5, 5, 5, 4, 4, 4, 4, 4], 4, after=9)
s.resin(d1[0], up=3, down=3); s.drip(d1[2], up=1); s.drip(d1[6], down=1)
s.resin(d2[0], up=3, down=2); s.drip(d2[1], down=1); s.drip(d2[6], up=1)
s.mid('flapcharge', d1[4]); s.mid('flapcharge', d2[4])
# E la CORNISA: arriba, todos los tocones con resina; abajo, un goterón y una mancha
s.skip(1)
E0, low = upper(s, 26, [(4, 7, 4), (13, 7, 4), (22, 7, 4)])
for k in range(2, 25, 8): s.resin(stub(E0 + k, True), down=1)
for k in range(6, 25, 8): s.resin(stub(E0 + k), up=1)
s.put('flapcharge', E0 + 8, 2); s.put('flapcharge', E0 + 16, 3); s.cage(E0 + 25, 2, 2, 'none')
s.drip(low[1], up=1); s.mid('apple', low[1], 1)
# F NIEVE Y RESINA: la rama te hunde justo delante de lo pegajoso
s.skip(1)
f = s.pillars(10, [(4, 5), (5, 4), (3, 5)])
s.branch(f[0], 2); s.drip(f[0], down=1); s.resin(f[0], down=2); s.branch(f[1], 3); s.resin(f[1], down=2); s.branch(f[2], 1); s.drip(f[2], down=2); s.resin(f[2], down=2)
s.mid('flapcharge', f[1])
# G troncos COLGADOS embadurnados, con goterones: pasar por debajo sin subir demasiado, y uno que sale del suelo
s.skip(1)
G0 = s.c
g_ = s.at([(G0, 5, 7), (G0 + 7, 1, 6), (G0 + 14, 6, 6), (G0 + 21, 1, 6)])
s.resin(g_[0], up=4); s.drip(g_[0], up=2); s.resin(g_[1], down=4); s.drip(g_[1], down=2)
s.resin(g_[2], up=5); s.drip(g_[2], up=2); s.resin(g_[3], down=4); s.drip(g_[3], down=2)
s.put('flapcharge', G0 + 7, 3); s.put('flapcharge', G0 + 14, 9); s.put('apple', G0 + 21, 2)
s.c = G0 + 30
# H la jaula de tres: a ras de la nieve, entre dos rendijas bajas que gotean
h = s.pillars(11, [(6, 5), (6, 5)])
s.resin(h[0], up=3); s.drip(h[0], up=2); s.resin(h[1], up=4); s.drip(h[1], up=2); s.mid('flapcharge', h[0], 1); s.cage(h[0][0] + 6, 10, 3, 'umbrella')
# I el final: zigzag, y cada hueco gotea por un lado
s.skip(1)
i = s.pillars(8, [(4, 4), (6, 5), (3, 4), (2, 4), (5, 4)])
s.drip(i[0], up=1); s.drip(i[1], up=2); s.drip(i[2], down=1); s.drip(i[3], down=1); s.resin(i[2], down=3); s.mid('flapcharge', i[2]); s.put('apple', i[-1][0] + 4, 5)
s.motes(a[2], a[3], 1); s.motes(f[0], f[1], 9)
s.write('taiga_2', "La Taiga 2", "The Taiga 2", 210)


# ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# 3 «LA SERRERÍA»
s = Course(background='taiga', mud='snow')
# A la primera rampa y la primera sierra, cada una sola y en claro
a = s.pillars(11, [(4, 4), (5, 4), (4, 4)])
s.log(a[0][0] + 5); s.mid('flapcharge', a[1]); s.saw(a[1][0] + 5, 2, 9); s.mid('flapcharge', a[2])
s.cage(a[2][0] + 4, 9, 1, 'none')
s.skip(1)
# B la CADENA: tres rampas seguidas, una detrás de otra: seguir el ritmo o cruzar en el hueco
b = s.pillars(17, [(5, 4), (4, 4)])
for k in range(3): s.log(b[0][0] + 4 + k * 4, first=k * 0.8)
s.mid('flapcharge', b[1])
# C las SIERRAS a contratiempo: una entre cada dos troncos
c = s.pillars(10, [(6, 4), (3, 4), (6, 4), (4, 4)])
for k, g in enumerate(c[:-1]): s.saw(g[0] + 5, 2, 9, first=k * 1.7)
s.mid('flapcharge', c[1]); s.mid('apple', c[2])
# D la CORNISA: arriba, tocones, una sierra y un tronco; abajo, un tronco que sale de la piedra
s.skip(1)
D0, low = upper(s, 26, [(4, 7, 4), (13, 7, 4), (22, 7, 4)])
s.saw(D0 + 8, 1, 4, speed=140); s.log(D0 + 16, rest=1.8)
s.put('flapcharge', D0 + 5, 2); s.put('flapcharge', D0 + 13, 2); s.cage(D0 + 25, 2, 2, 'none')
s.log(D0 + 8, 6, first=1); s.mid('apple', low[2])
# E las sierras TUMBADAS: el raíl va a lo largo, a la altura del hueco: por encima o por debajo, según dónde esté
s.skip(1)
e = s.pillars(12, [(5, 4), (3, 4), (6, 4), (4, 4)])
s.saw(e[0][0] + 3, 5, 7, 'h'); s.saw(e[1][0] + 3, 6, 7, 'h', first=1); s.saw(e[2][0] + 3, 6, 7, 'h', first=2)
s.mid('flapcharge', e[1]); s.mid('flapcharge', e[2])
# F el ALMACÉN: un pasillo de 4 con claros: en uno, una rampa; en otro, una sierra
s.skip(1)
f1 = s.corridor([4, 4, 5, 5, 5], 4, after=8)
f2 = s.corridor([5, 5, 6, 6, 6], 4, after=8)
f3 = s.corridor([5, 5, 4, 4, 4], 4, after=9)
s.log(f1[-1][0] + 3); s.saw(f2[-1][0] + 4, 3, 8, first=0.8)
s.mid('flapcharge', f2[2]); s.mid('apple', f3[2])
# G el túnel del tesoro: un muro de 2; tocones, dos sierras y un tronco; la jaula que más pide
s.skip(1)
G0, low = upper(s, 32, [(5, 7, 4), (16, 7, 4), (27, 7, 4)], wall=2)
s.saw(G0 + 8, 1, 4, speed=140); s.log(G0 + 16, rest=1.8, first=0.5); s.saw(G0 + 24, 1, 4, speed=140, first=1)
for k, r in ((4, 2), (12, 2), (20, 2)): s.put('flapcharge', G0 + k, r)
s.cage(G0 + 31, 2, 3, 'strength')
s.log(G0 + 10, 6); s.saw(G0 + 21, 6, 5, speed=160); s.mid('flapcharge', low[2])
# H el corazón de la Taiga: ramas, resina, troncos y sierras
s.skip(1)
h = s.pillars(12, [(5, 4), (3, 4), (6, 4), (4, 4), (5, 4)])
s.branch(h[0], 3); s.log(h[0][0] + 5); s.resin(h[1], down=4); s.saw(h[1][0] + 5, 2, 9, first=1.2)
s.branch(h[2], 4); s.resin(h[2], up=1); s.log(h[2][0] + 4, first=0.6); s.log(h[2][0] + 7, first=1.6); s.resin(h[3], down=3)
s.saw(h[3][0] + 5, 2, 9); s.mid('flapcharge', h[2]); s.put('apple', h[-1][0] + 5, 5)
M = (a[2][0], b[0][0])
s.motes(a[2], b[0], 2); s.motes(b[1], c[0], 1)
s.write('taiga_3', "La Taiga 3", "The Taiga 3", 215)
