#!/usr/bin/env python3
# tools/levelgen/levels_flappy_desierto.py
# Las TRES etapas del Desierto (zona 3 de la campaña Flappy; docs/design/flappy-zone-3-desert.md), con las reglas de las del Valle y el
# Pantano (tramos que no se repiten; la ruta principal nunca necesita carga; cada jaula y cada muro se abre con las cargas de antes;
# la ruta del premio, nunca más fácil que la principal; un solo regalo, en la jaula que más carga pide; dos arcos de motas al final
# de la lista). Los ids van en las partidas: nunca se renombran. Escribe SOLO desierto_1/2/3.json.
#   1 «Columnas en ruinas» (205 px/s): huecos de 4 y CORTINAS de arena: esperar el descanso, aletear más dentro o dejarse caer con ellas
#   2 «Espejismos» (210 px/s): huecos de 3-4; huecos de verdad TAPADOS por piedra falsa, bosques de columnas falsas y cargas falsas
#   3 «La tormenta» (215 px/s): rachas en las cuatro direcciones; al final, sin saber cuál toca (siempre avisa)
# Regla de los espejismos: lo falso nunca hace daño ni toca algo que lo haga (flappy_campaign `desierto`); el primero, solo y en claro.
# Regla de la tormenta: espera a quien llega y su ciclo es aviso 1,2 s + racha 2 s + calma 2 s (unas 17 columnas).
# Fondo `desert`, música `flappy_desierto` (flappy_lib.ZONE_MUSIC) y comida, el higo chumbo (Zones `food`).
#   python3 tools/levelgen/levels_flappy_desierto.py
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


# ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# 1 «COLUMNAS EN RUINAS»
s = Course(background='desert', mud='sand')
# A bienvenida: la primera cortina, sola y en un claro ancho; una jaula fácil a la vista
a = s.pillars(9, [(4, 4), (5, 4), (3, 4), (5, 4)])
s.mid('flapcharge', a[0]); s.cage(a[0][0] + 5, 8, 1, 'none')
s.curtain(a[1][0] + 4); s.mid('flapcharge', a[2])
# B las NAVES: pasillos con techo y suelo de piedra y una cortina dentro (aletear más seguido para no tocar el suelo)
s.skip(1)
b1 = s.corridor([5, 5, 5, 5, 5, 5, 5, 5, 5], 4, after=8)
s.curtain(b1[4][0], cols=1)
b2 = s.corridor([4, 4, 5, 5, 6, 6, 6, 5, 5, 4, 4], 4, after=9)
s.curtain(b2[2][0], cols=1); s.curtain(b2[8][0], cols=1, first=1.8)
s.mid('flapcharge', b2[5]); s.mid('apple', b1[6])
# C los TOBOGANES: de un hueco de arriba a uno de abajo la cortina ayuda a caer; de abajo a arriba, hay que esperar a que descanse
c = s.pillars(10, [(2, 4), (7, 4), (2, 4), (7, 4), (3, 4)])
for k, g in enumerate(c[:-1]):
    s.curtain(g[0] + 4, cols=3, first=k * 0.9)
s.mid('flapcharge', c[1]); s.mid('flapcharge', c[3])
# D la CORNISA: arriba, tocones y dos cortinas cortas, con carga y jaula; abajo, huecos amplios y una cortina
s.skip(1)
D0, low = upper(s, 24, [(4, 7, 4), (12, 7, 4), (20, 7, 4)])
s.put('flapcharge', D0 + 5, 2); s.curtain(D0 + 8, cols=1, rows=4); s.curtain(D0 + 16, cols=1, rows=4, first=1.5)
s.cage(D0 + 20, 2, 2, 'none'); s.put('flapcharge', D0 + 12, 3)
s.curtain(D0 + 8, cols=1, row=6, rows=6, first=0.8); s.mid('apple', low[1])
# E la zambullida: una jaula a ras de las arenas, entre dos huecos bajos, con una cortina encima
e = s.pillars(8, [(7, 4), (6, 4), (4, 4)])
s.mid('flapcharge', e[0]); s.cage(e[0][0] + 4, 10, 1, 'none'); s.curtain(e[0][0] + 4, cols=1, first=1)
# F la COLUMNATA: nueve columnas a paso corto que ondulan, con hilos de arena entre ellas
f = s.pillars(5, [(4, 4), (5, 4), (6, 4), (5, 4), (4, 4), (3, 4), (3, 4), (4, 4), (5, 4)])
for k in (1, 4, 7):
    s.curtain(f[k][0] + 2, cols=1, first=k * 0.6)
s.mid('flapcharge', f[2]); s.mid('flapcharge', f[6])
s.skip(4)
# G la CATARATA: ocho columnas de arena seguidas que caen y descansan a la vez: entrar al parar, o atravesarla a aletazos
s.curtain(s.c, cols=8, pour=2.2, rest=2); s.skip(13)
g = s.pillars(8, [(4, 4)])
s.mid('flapcharge', g[0])
# H el túnel del tesoro: un muro de 2; dentro, tocones, cortina, tres cargas y la jaula que más pide
s.skip(1)
H0, low = upper(s, 28, [(5, 7, 4), (14, 7, 4), (23, 7, 4)], wall=2)
for k in (4, 12, 16):
    s.put('flapcharge', H0 + k, 2 if k % 8 else 3)
s.curtain(H0 + 9, cols=1, rows=4); s.curtain(H0 + 19, cols=1, rows=4, first=1.7); s.cage(H0 + 24, 2, 3, 'sight')
s.curtain(H0 + 9, cols=2, row=6, rows=6, first=1); s.mid('apple', low[2])
# I el final: zigzag con dos cortinas a contratiempo
i = s.pillars(8, [(3, 4), (6, 4), (3, 4), (6, 4), (4, 4)])
s.curtain(i[0][0] + 3); s.curtain(i[2][0] + 3, first=2); s.put('apple', i[-1][0] + 4, 5)
s.motes(a[2], a[3], 9); s.motes(e[1], e[2], 2)
s.write('desierto_1', "El Desierto 1", "The Desert 1", 205)


# ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# 2 «ESPEJISMOS»
s = Course(background='desert', mud='sand')
# A la primera columna FALSA, sola y en un claro (se atraviesa sin querer y se deshace); luego, un hueco de verdad tapado
a = s.pillars(8, [(4, 4)])
s.fake(s.c); s.skip(8)
a += s.pillars(8, [(5, 4), (3, 4), (5, 4)])
s.plug(a[1]); s.mid('flapcharge', a[1]); s.mid('flapcharge', a[2]); s.cage(a[2][0] + 4, 8, 1, 'none')
# B parecen MUROS: cuatro columnas enteras; tiembla solo el trozo que no está
s.skip(1)
b = s.pillars(9, [(2, 4), (6, 4), (3, 3), (7, 4)])
for x in b: s.plug(x)
s.mid('flapcharge', b[2])
# C el BOSQUE: columnas cada 3, y solo una de cada cuatro es de verdad
c0 = s.c
c = s.at([(c0 + 3, 4, 4), (c0 + 15, 6, 4), (c0 + 27, 3, 4)])
for k in range(0, 33, 3):
    if k not in (3, 15, 27): s.fake(c0 + k)
s.lie(c0 + 7, 9); s.mid('flapcharge', c[1]); s.lie(c0 + 19, 2); s.mid('apple', c[2])
s.c = c0 + 38
# D las cargas FALSAS: cada una tienta desde el sitio malo; la buena gira y está en la ruta
d = s.pillars(8, [(6, 3), (3, 3), (6, 3)])
s.lie(d[0][0] + 4, 10); s.lie(d[1][0] + 4, 1)
s.mid('flapcharge', d[1]); s.mid('flapcharge', d[2])
# E las MITADES: huecos de 7 con media columna falsa dentro, a la vista más estrechos de lo que son; en el segundo, la mitad es de verdad
e = s.pillars(9, [(3, 7), (3, 3), (2, 7), (6, 3)])
s.fake(e[0][0], 3, 4); s.fake(e[2][0], 5, 4)
s.mid('flapcharge', e[1])
# F la cornisa SECRETA: la entrada parece una columna entera; dentro, tocones de verdad y tocones falsos mezclados
s.fake(s.c - 1, 1, 4)
F0, low = upper(s, 26, [(4, 7, 4), (13, 7, 4), (22, 7, 4)])
for k in (4, 12, 20): s.fake(F0 + k, 3, 2)
s.put('flapcharge', F0 + 8, 2); s.put('flapcharge', F0 + 16, 2); s.cage(F0 + 23, 2, 2, 'none')
s.plug(low[1]); s.mid('apple', low[2])
# G el CAÑÓN cegado: doce columnas de 3; dentro, cuatro tapones que no están
g = s.corridor([4, 4, 5, 5, 6, 6, 6, 5, 5, 4, 4, 4], 3, after=9)
for k in (2, 5, 8, 11): s.plug(g[k])
s.mid('flapcharge', g[6])
# H arena y espejismos: una cortina delante de un muro que parece entero
h = s.pillars(10, [(5, 4), (3, 4)])
s.curtain(h[0][0] + 4); s.plug(h[1]); s.mid('flapcharge', h[0])
# I la jaula de tres: abajo del todo, detrás de una columna falsa y entre dos cargas que no están
i = s.pillars(10, [(7, 3), (7, 3)])
s.mid('flapcharge', i[0]); s.fake(i[0][0] + 3, 5, 7); s.lie(i[0][0] + 5, 7); s.cage(i[0][0] + 6, 10, 3, 'anchor')
# J el final: todo tiembla menos dos
j0 = s.c
j = s.at([(j0, 4, 3), (j0 + 12, 6, 3), (j0 + 20, 3, 3)])
for k in (4, 8, 16): s.fake(j0 + k)
s.plug(j[1]); s.mid('flapcharge', j[1]); s.put('apple', j[-1][0] + 4, 5)
s.motes(a[2], a[3], 2); s.motes(d[1], d[2], 8)
s.write('desierto_2', "El Desierto 2", "The Desert 2", 210)


# ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# 3 «LA TORMENTA»
s = Course(background='desert', mud='sand')
# A la primera racha, a favor y en claro: solo dos columnas, separadas
a = s.pillars(9, [(4, 4), (5, 4)])
s.mid('flapcharge', a[0]); s.mid('flapcharge', a[1])
s.storm(s.c - 5, s.c + 18, 'right')
s.skip(3)
b = s.pillars(9, [(3, 4), (6, 4), (4, 4)])
s.mid('apple', b[1]); s.cage(b[2][0] + 4, 2, 1, 'none')
# B VIENTO EN CONTRA: apenas se avanza, y la ventana sigue; columnas a paso medio
s.skip(6)
B0 = s.c
c = s.pillars(8, [(5, 4), (3, 4), (6, 4), (4, 4)])
s.storm(B0 - 4, s.c - 4, 'left')
s.mid('flapcharge', c[1]); s.mid('flapcharge', c[2])
# C hacia ARRIBA: huecos bajos; con la racha casi se flota: menos aleteos
s.skip(7)
C0 = s.c
d = s.pillars(9, [(6, 4), (7, 4), (5, 4), (7, 4)])
s.storm(C0 - 5, s.c - 4, 'up', power=0.6)
s.mid('flapcharge', d[1]); s.mid('apple', d[3]); s.cage(d[2][0] + 4, 10, 2, 'none')
# D la cornisa en la tormenta: arriba, tocones con el viento a favor (frenar) y una cortina; abajo, el mismo viento con sitio
s.skip(6)
D0, low = upper(s, 24, [(4, 7, 4), (12, 7, 4), (20, 7, 4)])
s.storm(D0 - 3, D0 + 26, 'right', power=0.8)
s.put('flapcharge', D0 + 4, 2); s.put('flapcharge', D0 + 12, 2); s.curtain(D0 + 14, cols=1, rows=4); s.cage(D0 + 20, 2, 2, 'none')
s.mid('flapcharge', low[1])
# E hacia ABAJO: aplasta contra las arenas; huecos altos, con una cortina que lo empeora
s.skip(6)
E0 = s.c
e = s.pillars(9, [(4, 4), (2, 4), (5, 4), (3, 4)])
s.storm(E0 - 5, s.c - 4, 'down')
s.curtain(e[1][0] + 4, first=1); s.mid('flapcharge', e[0]); s.mid('flapcharge', e[2])
# F el CAÑÓN con viento: pasillos de 4 con curva suave y rachas a favor: frenar en las curvas
s.skip(7)
F0 = s.c
f = s.corridor([4, 4, 4, 5, 5, 5, 6, 6, 6, 6], 4, after=9)
f2 = s.corridor([5, 5, 5, 4, 4, 4, 3, 3, 3, 3], 4, after=8)
s.storm(F0 - 4, f2[-1][0] + 2, 'right', power=0.7)
s.mid('flapcharge', f[5]); s.mid('apple', f2[4])
# G el túnel del ojo: tras un muro de 2, sin viento, tocones y cortinas; la jaula que más pide
s.skip(4)
G0, low = upper(s, 28, [(5, 7, 4), (14, 7, 4), (23, 7, 4)], wall=2)
for k, r in ((4, 2), (12, 2), (17, 3)):
    s.put('flapcharge', G0 + k, r)
s.curtain(G0 + 8, cols=1, rows=4); s.curtain(G0 + 20, cols=1, rows=4, first=1.7); s.cage(G0 + 24, 2, 3, 'shield')
s.curtain(G0 + 9, cols=1, row=6, rows=6); s.mid('flapcharge', low[2])
# H el corazón: rachas a un lado, al otro o hacia abajo, sin saber cuál (la flecha lo dice siempre)
M0 = s.c - 3                                              # (sitio en calma para el segundo arco de motas)
s.skip(13)
H0 = s.c
h = s.pillars(9, [(5, 4), (3, 4), (6, 4), (4, 4), (5, 4)])
s.storm(H0 - 6, s.c - 4, ('right', 'left', 'down'), power=0.9)
s.mid('flapcharge', h[1]); s.fake(h[3][0] + 4); s.put('apple', h[-1][0] + 5, 5)
s.motes(a[0], a[1], 9); s.motes((M0, 5, 4), (M0 + 9, 5, 4), 2)      # (fuera de las rachas, y lejos de la meta: allí la cámara ya se para)
s.write('desierto_3', "El Desierto 3", "The Desert 3", 215)
