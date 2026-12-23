#!/usr/bin/env python3
# tools/levelgen/levels_flappy_oceano.py
# Las TRES etapas del Océano (zona 6 y ÚLTIMA de la campaña Flappy; docs/design/flappy-zone-6-ocean.md), con las reglas de las demás zonas
# (tramos que no se repiten; la ruta principal nunca necesita carga; cada jaula y cada muro se abre con las cargas de antes; la ruta
# del premio, nunca más fácil que la principal; un solo regalo, en la jaula que más carga pide; dos arcos de motas al final de la
# lista). Los ids van en las partidas: nunca se renombran. Escribe SOLO oceano_1/2/3.json.
# «Todo lo que has aprendido»: más rápidas que las de la Tundra y con más que evitar (flappy_campaign `escala`); en las rutas de arriba, donde
# no hay mar, vuelven las sierras y los focos de sus otras máquinas.
#   1 «La marea» (235 px/s): huecos bajos que se ahogan y se secan; y peces
#   2 «Las trombas» (222 px/s): columnas que se pasean y la espuma ciega
#   3 «La flota» (240 px/s): barcos con tres cañones distintos; al final, todo junto
# Nada flota: peces y trombas salen del agua y no cruzan la piedra; los barcos van en ella (flappy_campaign `oceano`).
# Fondo `ocean`, música `flappy_oceano` (flappy_lib.ZONE_MUSIC) y comida, un coco (Zones `food`).
#   python3 tools/levelgen/levels_flappy_oceano.py
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from flappy_lib import Course, ledge, tunnel


def upper(s, length, under, wall=None, **slalom):
    """Una ruta de ARRIBA de 4 filas sobre piedra en la fila 5, de `length` columnas: cornisa abierta o, con `wall`, un túnel tras un
    muro agrietado que pide esa carga. `under` = huecos de debajo [(columna relativa, fila, alto)]. → la primera columna y esos huecos"""
    c0 = s.c
    low = s.at([(c0 + c, top, h) for c, top, h in under])
    if wall:
        ents, solids, air = tunnel(c0, c0 + length, low, min_charge=wall, floor=5)
        s.ents += ents
    else:
        solids, air = ledge(c0, c0 + length, low, 5)
    s.solids += solids
    s.air += air
    slalom.setdefault('step', 6)                 # (el usuario, 2026-12-23, de estas rutas: «increíblemente difícil de pasar sin perder vidas»: un tocón cada
    s.slalom(c0 + 2, c0 + length - 2, **slalom)  #  6 columnas, no 4, y las sierras —menos, más lentas y de raíl corto—, a mitad de camino entre dos)
    s.c = c0 + length + 6
    return c0, low


# ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# 1 «LA MAREA»
s = Course(background='ocean', mud='sea')
# A bienvenida: un pez solo; la primera marea, corta, en un hueco con sitio
a = s.pillars(10, [(4, 4), (5, 4), (6, 4), (4, 4)])
s.mid('flapcharge', a[0]); s.fish(a[0][0] + 5); s.tide(a[1][0] + 2, a[2][0] + 4, 2); s.fish(a[1][0] + 6, 6, first=1)
s.mid('flapcharge', a[2]); s.cage(a[2][0] + 5, 9, 1, 'none'); s.fish(a[2][0] + 7, 4, -1, first=2); s.fish(a[3][0] + 5, 7, first=0.8)
# B la RESPIRACIÓN: cuatro huecos pegados al agua: la marea los ahoga enteros; pasar cuando el mar suelta el aire
s.skip(2)
b = s.pillars(10, [(7, 3), (7, 3), (6, 4), (7, 3)])
s.tide(b[0][0] - 5, b[1][0] + 4, 3, period=5); s.tide(b[2][0] - 4, b[3][0] + 4, 3, period=4.5, first=1)
for k, g in enumerate(b): s.fish(g[0] - 4, 7, 1, first=k * 0.8, rest=2)
s.mid('flapcharge', b[1]); s.mid('apple', b[3])
# C el BANCO de peces: huecos altos y, entre pilar y pilar, dos peces que saltan a contratiempo
s.skip(3)
c = s.pillars(11, [(2, 3), (4, 4), (2, 4), (5, 3)])
for k, g in enumerate(c[:3]): s.fish(g[0] + 4, 8, 1, first=k * 0.7); s.fish(g[0] + 8, 6, -2, first=1.6 + k * 0.7)
s.fish(c[3][0] + 4, 8, 2, first=1); s.mid('flapcharge', c[1])
# D la CORNISA: arriba, tocones y sierras; abajo, huecos junto al agua, que sube
s.skip(2)
D0, low = upper(s, 25, [(4, 7, 4), (13, 7, 4), (22, 7, 4)])
s.saw(D0 + 11, 1, 2, speed=90)
s.put('flapcharge', D0 + 4, 2); s.put('flapcharge', D0 + 12, 2); s.cage(D0 + 24, 2, 2, 'none')
s.tide(D0 - 2, D0 + 26, 1.5, period=4.5); s.fish(low[0][0] + 5, 4, 1); s.fish(low[1][0] + 5, 4, 1, first=1.5); s.mid('apple', low[1])
# E las OLAS: lomas que vienen de frente: por encima de la cresta, o por el valle; y peces que salen de ellas
s.skip(2)
e = s.pillars(11, [(5, 4), (7, 3), (5, 4), (7, 3), (4, 4)])
s.rollers(e[0][0] - 6, e[-1][0] + 5, 2.5, period=4)
for k, g in enumerate(e): s.fish(g[0] + 6, 5, -2, first=k * 0.9)
s.fish(e[1][0] + 3, 7, 1, first=2); s.fish(e[3][0] + 3, 7, 1, first=0.4)
s.mid('flapcharge', e[1]); s.mid('flapcharge', e[3])
# F la CUEVA que se inunda: un pasillo que baja hasta el agua y vuelve a subir: entrar justo cuando se vacía
s.skip(2)
f1 = s.corridor([5, 6, 6, 7, 7, 6, 6], 4, after=9)
f2 = s.corridor([5, 5, 6, 6, 5, 4, 4], 4, after=9)
s.tide(f1[0][0] - 5, f1[-1][0] + 4, 2.5, period=5); s.tide(f2[0][0] - 3, f2[-1][0] + 4, 2.5, period=5, first=2)
s.fish(f1[0][0] - 5, 6, 1); s.fish(f1[-1][0] + 3, 7, 2, first=1); s.fish(f1[-1][0] + 7, 5, -1, first=2.3); s.fish(f2[-1][0] + 4, 8, 1, first=0.4)
s.mid('flapcharge', f1[3]); s.mid('flapcharge', f2[3])
# G la COLUMNATA: a paso corto; un pez en cada claro y la marea debajo
s.skip(1)
g_ = s.pillars(8, [(4, 4), (5, 4), (6, 4), (5, 4), (4, 4), (3, 4)])
s.tide(g_[1][0] - 3, g_[4][0] + 3, 2.5, period=4)
for k, g in enumerate(g_[:5]): s.fish(g[0] + 3 + k % 2, 6 + k % 3, 1, first=k * 1.1)
s.mid('flapcharge', g_[3])
# H el túnel del tesoro: un muro de 2; tocones y sierras; la jaula que más pide
s.skip(3)
H0, low = upper(s, 30, [(5, 7, 4), (15, 7, 4), (25, 7, 4)], wall=2)
s.saw(H0 + 11, 1, 2, speed=80); s.saw(H0 + 23, 1, 2, speed=90)
for k, r in ((4, 2), (14, 3), (20, 2)): s.put('flapcharge', H0 + k, r)
s.cage(H0 + 28, 2, 3, 'float')
s.rollers(H0 - 2, H0 + 31, 1.5, period=4); s.fish(low[0][0] + 5, 4, 1); s.fish(low[1][0] + 5, 4, 1, first=1.5); s.mid('apple', low[1])
# I el final: zigzag del cielo al agua, con la última marea
i = s.pillars(11, [(2, 4), (7, 3), (2, 3), (6, 4)])
s.tide(i[0][0] + 2, i[1][0] + 5, 3, period=4.5); s.fish(i[0][0] + 4, 7, 1); s.fish(i[1][0] + 5, 8, 2, first=1); s.fish(i[2][0] + 4, 7, 1, first=2); s.fish(i[2][0] + 8, 6, -1, first=0.5)
s.put('apple', i[-1][0] + 5, 5)
s.motes(c[0], c[1], 1); s.motes(a[3], b[0], 2)
s.write('oceano_1', "El Océano 1", "The Ocean 1", 235)


# ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# 2 «LAS TROMBAS»
s = Course(background='ocean', mud='sea')
# A la primera, sola y con sitio; luego otra, que viene
a = s.pillars(14, [(4, 4), (5, 4), (4, 4)])
s.mid('flapcharge', a[0]); s.spout(a[0][0] + 9, -3, rest=2.2); s.spout(a[1][0] + 10, -5, first=1.5, rest=2.2); s.mid('flapcharge', a[1])
s.cage(a[2][0] + 4, 9, 1, 'none'); s.fish(a[2][0] + 6, 6, 1)
# B las BAJAS: trombas de media altura: por encima, con peces que saltan más
s.skip(3)
b = s.pillars(13, [(2, 4), (5, 4), (2, 3), (4, 4)])
for k, g in enumerate(b[:3]): s.spout(g[0] + 8, -4, 5, first=k * 1.3, rest=2.0); s.fish(g[0] + 10, 7, -2, first=k * 0.9)
s.fish(b[0][0] + 3, 6, 1, first=1.5); s.fish(b[2][0] + 3, 6, 1); s.mid('flapcharge', b[1]); s.mid('apple', b[3])
# C la ESPUMA: a ciegas, con tablones; en cada hueco, la estela de cargas
s.skip(5)
c = s.pillars(10, [(4, 4), (6, 4), (3, 4), (5, 3), (3, 4)])
s.spray(c[0][0] - 6, c[-1][0] + 4, hail=0.9)
s.fish(c[0][0] + 5, 6, 1); s.fish(c[2][0] + 5, 7, 1, first=1.3); s.fish(c[3][0] + 5, 6, 1, first=0.5)
s.mid('flapcharge', c[1]); s.mid('flapcharge', c[3]); s.mid('apple', c[4])
# D el PAR: dos trombas en cada claro que se acercan y se alejan
s.skip(4)
d = s.pillars(16, [(5, 4), (3, 4), (6, 4), (4, 4)])
for k, g in enumerate(d[:3]): s.spout(g[0] + 4, 2, first=k * 1.2, rest=2.4); s.spout(g[0] + 12, -2, first=3 + k * 1.2, rest=2.4)
s.fish(c[1][0] + 5, 6, 1, first=2); s.fish(a[0][0] + 4, 5, 1, first=0.5); s.fish(a[1][0] + 4, 6, 1, first=1); s.fish(d[1][0] + 8, 7, 0.5); s.fish(d[0][0] + 8, 7, 0.5, first=1); s.fish(d[2][0] + 8, 7, 0.5, first=2); s.mid('flapcharge', d[1]); s.mid('apple', d[2])
# E la CORNISA: arriba, tocones y sierras; abajo, trombas que tocan la piedra (sin espuma: a ciegas, la ruta de la jaula era demasiado)
s.skip(2)
E0, low = upper(s, 30, [(4, 7, 4), (15, 7, 4), (26, 7, 4)])
s.saw(E0 + 11, 1, 1); s.saw(E0 + 23, 1, 2, speed=90)
s.put('flapcharge', E0 + 4, 2); s.put('flapcharge', E0 + 12, 2); s.cage(E0 + 29, 2, 2, 'none')
s.fish(low[0][0] + 3, 4, 1); s.fish(low[1][0] + 3, 4, 1, first=1.2); s.spout(low[0][0] + 8, -3, 5, first=0.5, rest=2.2); s.spout(low[1][0] + 8, -3, 5, first=2, rest=2.2); s.mid('apple', low[1])
# F la espuma de COLA, con marea debajo: huecos junto al agua
s.skip(5)
f = s.pillars(11, [(6, 4), (7, 3), (5, 4), (3, 4)])
s.spray(f[0][0] - 6, f[2][0] + 4, 'right', hail=1.0); s.tide(f[0][0] - 3, f[1][0] + 4, 2, period=4.5)
s.fish(f[0][0] + 5, 6, 1); s.fish(f[1][0] + 5, 7, 1, first=1.2); s.fish(f[2][0] + 5, 8, 1, first=2); s.mid('flapcharge', f[1])
# G la que PERSIGUE: una tromba larga que se pasea contigo de pilar a pilar
s.skip(4)
g_ = s.pillars(15, [(4, 4), (6, 3), (3, 4)])
s.spout(g_[0][0] + 4, 5, first=1, rest=2.2); s.spout(g_[1][0] + 11, -6, first=0.4, rest=2.2); s.fish(g_[0][0] + 6, 7, 1, first=1); s.fish(g_[1][0] + 5, 7, 1)
s.fish(g_[2][0] + 5, 8, 1, first=1); s.mid('flapcharge', g_[1]); s.mid('apple', g_[2])
# H la jaula de tres, pegada al agua, detrás de una tromba, y a ciegas
s.skip(4)
h = s.pillars(14, [(5, 4), (6, 4), (4, 4)])
s.spray(h[0][0] - 5, h[2][0] + 3)
s.spout(h[0][0] + 9, -3, first=1.5, rest=2.2); s.cage(h[1][0] + 6, 9, 3, 'heart'); s.fish(h[1][0] + 9, 6, -1, first=1.9)
s.fish(h[0][0] + 5, 6, 1); s.mid('flapcharge', h[0]); s.fish(h[2][0] + 5, 7, 1, first=1)
# I el final: se abre el cielo; una tromba en cada claro
s.skip(4)
i = s.pillars(13, [(3, 3), (6, 3), (3, 4), (5, 4)])
for k, g in enumerate(i[:3]): s.spout(g[0] + 9, -4, first=k * 1.6, rest=2.2)
s.fish(i[0][0] + 3, 6, 1); s.fish(i[1][0] + 3, 7, 1, first=0.6); s.fish(i[2][0] + 3, 6, 1, first=1.4); s.fish(i[3][0] + 5, 7, 1, first=1)
s.mid('flapcharge', i[1]); s.put('apple', i[-1][0] + 5, 5)
s.motes(f[3], g_[0], 1); s.motes(b[3], c[0], 1)
s.write('oceano_2', "El Océano 2", "The Ocean 2", 222)


# ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# 3 «LA FLOTA»
s = Course(background='ocean', mud='sea')
# A el primer barco, solo; un pilar delante para el tiro
a = s.pillars(12, [(4, 4), (5, 4), (4, 4)])
s.mid('flapcharge', a[0]); s.boat(a[0][0] + 6, every=2.1); s.mid('flapcharge', a[1]); s.boat(a[1][0] + 6, first=1, every=2.1); s.fish(a[2][0] + 6, 7, 1, first=1.7); s.cage(a[2][0] + 4, 9, 1, 'none')
# B el ABANICO: tres balas, y entre ellas, sitio
s.skip(3)
b = s.pillars(13, [(3, 4), (5, 4), (3, 4), (6, 4)])
s.boat(b[0][0] + 6, 'fan', first=1.2, every=2.3); s.boat(b[1][0] + 6, 'fan', first=0.8, every=2.3); s.boat(b[2][0] + 6, 'fan', first=1.5, every=2.3)
s.fish(b[0][0] + 9, 6, -1, first=1.8); s.fish(b[1][0] + 10, 8, -1, first=1); s.fish(b[2][0] + 10, 7, -1, first=2); s.fish(b[1][0] + 3, 6, 1, first=2.4)
s.mid('flapcharge', b[1]); s.mid('apple', b[3])
# C los MORTEROS en marejada: suben con las olas y tiran por encima de los pilares
s.skip(2)
c = s.pillars(12, [(5, 4), (4, 4), (6, 3), (3, 4)])
s.rollers(c[0][0] - 5, c[3][0] + 4, 2, period=4)
s.boat(c[0][0] + 6, 'lob', every=1.8); s.boat(c[1][0] + 6, 'lob', every=1.8, first=0.9); s.boat(c[2][0] + 6, every=2.1)
s.fish(c[0][0] + 9, 6, -1, first=1); s.fish(c[1][0] + 9, 7, -1); s.fish(c[2][0] + 3, 7, 1, first=2); s.mid('flapcharge', c[2])
# D la CORNISA: arriba, tocones y sierras; abajo, dos barcos bajo la piedra
s.skip(2)
D0, low = upper(s, 30, [(4, 7, 4), (15, 7, 4), (26, 7, 4)])
s.saw(D0 + 11, 1, 1); s.saw(D0 + 23, 1, 2, speed=100)
s.put('flapcharge', D0 + 4, 2); s.put('flapcharge', D0 + 21, 2); s.cage(D0 + 29, 2, 2, 'none')
s.boat(low[0][0] + 6, every=2.1); s.boat(low[1][0] + 6, every=2.1, first=1); s.mid('apple', low[2])
# E el PUERTO: a paso corto, la columnata; en cada claro, algo distinto
s.skip(2)
e = s.pillars(9, [(4, 4), (6, 4), (4, 4), (2, 4), (4, 4), (6, 3)])
s.boat(e[0][0] + 4, every=2.1); s.fish(e[1][0] + 4, 8, 1); s.saw(e[2][0] + 4, 3, 6); s.fish(e[2][0] + 6, 5, -1, first=1); s.boat(e[3][0] + 4, 'fan', first=1, every=2.3); s.fish(e[4][0] + 4, 7, 1, first=1.6)
s.fish(e[1][0] + 6, 5, -1, first=1.8); s.mid('flapcharge', e[2]); s.mid('flapcharge', e[4])
# F la niebla de BATALLA: espuma con tablones y barcos que no se ven: solo el fogonazo
s.skip(4)
f = s.pillars(13, [(5, 4), (3, 4), (6, 4), (4, 4)])
s.spray(f[0][0] - 6, f[3][0] + 4, hail=1.7)
s.boat(f[0][0] + 7, every=2.1); s.boat(f[2][0] + 7, 'lob', first=1, every=2.2); s.fish(f[1][0] + 5, 7, 1); s.fish(f[0][0] + 3, 6, 1, first=1.5); s.fish(f[3][0] + 5, 7, 1)
s.mid('flapcharge', f[1]); s.mid('apple', f[2])
# G el túnel del tesoro: un muro de 2; tocones, dos sierras y un foco; la jaula que más pide
s.skip(3)
G0, low = upper(s, 34, [(5, 7, 4), (17, 7, 4), (29, 7, 4)], wall=2)
s.put('searchlight', G0 + 17, 4, mount='down', swing=45, first=1)
s.saw(G0 + 11, 1, 2, speed=100); s.saw(G0 + 23, 1, 2, speed=100, first=1)
for k, r in ((4, 2), (16, 2), (26, 2)): s.put('flapcharge', G0 + k, r)
s.cage(G0 + 32, 2, 3, 'racket')
s.boat(low[0][0] + 6, every=2.1); s.boat(low[1][0] + 6, every=2.1, first=1); s.fish(low[1][0] + 9, 4, -1, first=1); s.mid('flapcharge', low[2])
# H la ÚLTIMA MAREA: huecos que se ahogan, con un barco encima de la ola
s.skip(1)
h = s.pillars(13, [(6, 4), (7, 3), (5, 4)])
s.tide(h[0][0] - 4, h[1][0] + 5, 2.5, period=5); s.boat(h[0][0] + 6, first=1, every=2.1); s.fish(h[1][0] + 3, 7, 1); s.fish(h[0][0] + 10, 6, -1, first=1); s.boat(h[1][0] + 7, 'lob', first=1.3, every=2.2); s.mid('flapcharge', h[1])
# I el corazón de la flota: tromba, barcos, peces
s.skip(3)
i = s.pillars(14, [(4, 4), (6, 4), (3, 4), (5, 4), (4, 4)])
s.spout(i[0][0] + 9, -4, first=1, rest=2.2); s.fish(i[0][0] + 3, 6, 1); s.boat(i[1][0] + 7, 'fan', every=2.3); s.fish(i[1][0] + 10, 7, -1); s.spout(i[2][0] + 4, 5, first=2, rest=2.2); s.boat(i[2][0] + 11, every=2.1)
s.boat(i[3][0] + 5, 'lob', every=1.8); s.fish(i[3][0] + 9, 6, -1, first=2); s.fish(i[3][0] + 3, 8, 1, first=1)
s.mid('flapcharge', i[2]); s.put('apple', i[-1][0] + 5, 5)
s.motes(a[2], b[0], 1); s.motes(b[3], c[0], 2)
s.write('oceano_3', "El Océano 3", "The Ocean 3", 240)
