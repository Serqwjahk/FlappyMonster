"""Los dos niveles estelares que faltaban para que la VÍA ESTELAR sea una isla de la historia (2026-12-18; el usuario:
«la estelar como 9.ª isla, antes del Volcán, haz 2 niveles más»; docs/design/story-integration-review-2026-12.md §7).
La isla: el monstruo llega por un cañonazo que se pasa de alto; aquí sigue A PIE (sin aleteo): todo es salto, doble
salto y los objetos que van con la música (Bloques Beep, metrónomos, palmas, estrellas en órbita, trampolines de compás).

    python3 tools/levelgen/build.py --only nubes_de_cristal observatorio_estelar
    tools/tests/run.sh level_solve -- assets/levels/nubes_de_cristal.json

  nubes_de_cristal      LAS NUBES DE CRISTAL (8-1): la puerta de la isla, 184 x 34 a 120 BPM (frase de 4 s, la más
                        lenta): enseña los Bloques Beep, el metrónomo y las palmas con un MAR DE NUBES debajo (caer no
                        mata en la primera mitad: los trampolines de compás de las nubes te devuelven arriba)
  observatorio_estelar  EL OBSERVATORIO (8-3): 204 x 44 a 126 BPM: la torre del telescopio (se sube por ascensores
                        metrónomo y repisas de colores), la cúpula con estrellas en órbita y la bajada por la escalera
                        de colores; después de Púlsar y antes de la Vía Estelar
Música (reutilizada, el usuario puede pedir una propia): via_estelar (120) y estelar_bonus (126); el reloj de los
bloques va con ella (`beat.period`).
"""
from lib import *
from geo import Geo
from levels_via_estelar import CLOUD, FR, IR, BRICK, PILLAR, WINDOW, CPF, PF, met, spring, hint
from levels_estelar_2 import period, geo, clap, orbit, beeps, decorate


# ══════════════════════════════════════════════════════════════════════════════════════════════════════════════════
# LAS NUBES DE CRISTAL (8-1)
# ══════════════════════════════════════════════════════════════════════════════════════════════════════════════════
NW, NH = 184, 34
SEA = 29                                   # el mar de nubes (macizo) de la primera mitad: su cara de arriba
SEA_END = 104                              # hasta aquí; luego, el vacío con pinchos


def n_sea(L):
    """el MAR DE NUBES de la primera mitad, con trampolines de compás que te devuelven a las islas"""
    for c in range(2, SEA_END + 1):
        top = SEA + (1 if (c // 6) % 2 else 0)
        for r in range(top, NH): L.set(c, r, CLOUD)
    for c in (20, 37, 53, 70, 86, 100):
        top = SEA + (1 if (c // 6) % 2 else 0)
        spring(L, c, top - 1)


def nubes_de_cristal():
    L = Level('Las Nubes de Cristal', NW, NH, (5, 20), music='via_estelar', modes=['race'])
    L.extra.update(name_en='The Crystal Clouds', background='starway', time='night', light='none', timeLimit=420,
                   beat={'period': period(120), 'start': 'pink'})
    L.spikes(SEA_END + 1, NW - 1, NH - 1)
    g = geo(L, 41)
    n_sea(L)
    # 0 · EL ATERRIZAJE: la isla grande donde cae el monstruo (el cañonazo que se pasó de alto)
    g.island(2, 19, 21, depth=6, tips=2)
    hint(L, 8, 20, 'nubes.landing')
    L.walker('gummy_star', 15, 20, 12, 18)
    # 1 · EL PRIMER CAMBIO: una pista rosa y luego una cian, a la misma altura: con un color solo, el hueco es de 12
    #     (no se salta): se anda por la rosa y se espera al cambio para pasar a la cian
    hint(L, 18, 20, 'via.switch')
    beeps(L, [(20, 30, 21, 'P'), (31, 41, 21, 'C')])
    g.island(42, 52, 20, depth=5, tips=1)
    L.ent('checkpoint', 44, 19)
    L.walker('gummy_star', 50, 19, 47, 52)
    # la estrella 1: arriba, en una repisa de cristal; se llega con el trampolín de compás de la isla
    spring(L, 48, 19)
    L.plat(46, 50, 13, PF)
    L.ent('star', 48, 12)
    # 2 · EL METRÓNOMO: dos plataformas que se juntan en el pulso 5 (cada una va 4 y vuelve)
    hint(L, 52, 19, 'nubes.metronome')
    met(L, 54, 20, 4, 'right')
    met(L, 66, 20, 4, 'left')
    g.island(68, 78, 20, depth=5, tips=1)
    L.ent('apple', 74, 19)
    # 3 · LAS PALMAS: una isla larga con pinchos que dan palmas en el suelo (se pasa cuando se esconden)
    g.island(80, 104, 19, depth=6, tips=2)
    hint(L, 81, 18, 'via.clap')
    for c in (86, 87): clap(L, c, 19, 0)
    for c in (93, 94): clap(L, c, 19, 1)
    L.ent('checkpoint', 98, 18)
    L.walker('crabby_star', 102, 18, 100, 104)
    # 4 · LAS NUBES QUE SUBEN (sin mar debajo): nubes traspasables escalonadas y una nube maciza grande
    for c0, r in ((106, 18), (110, 16), (114, 14)):
        L.plat(c0, c0 + 2, r, CPF)
    for c in range(118, 127):
        for r in (13, 14): L.set(c, r, CLOUD)
    L.walker('hopper', 124, 12, 119, 126)
    # la estrella 2: bajo la nube grande, en una repisa (se baja por un lado y se vuelve con el trampolín)
    L.plat(120, 124, 19, PF)
    spring(L, 119, 18)
    L.ent('star', 122, 18)
    g.island(128, 136, 15, depth=5, tips=1)
    L.ent('checkpoint', 130, 14)
    # 5 · LA ESCALERA DE COLORES: escalones de dos, alternos (el mismo color queda a 4 filas: hay que subir con el
    #     cambio), y una órbita de una estrella sobre el rellano
    beeps(L, [(138, 139, 15, 'C'), (141, 142, 13, 'P'), (144, 145, 11, 'C'), (147, 148, 9, 'P')])
    g.island(150, 158, 9, depth=5, tips=1)
    orbit(L, 154, 5, count=1, radius=2)
    L.ent('apple', 157, 8)
    # 6 · LA LLEGADA: metrónomos sobre el vacío, la estrella 3 entre ellos (arriba) y la meta
    met(L, 160, 10, 4, 'right')
    met(L, 172, 10, 4, 'left')
    L.plat(165, 167, 5, PF)
    L.ent('star', 166, 4)
    g.island(174, 182, 10, depth=6, tips=2)
    L.finish(179, 9)
    # el plano de fondo
    rng = g.rng
    for c in range(6, NW - 4, 12):
        g.bg_spire(c + rng.randrange(-2, 3), 30, rng.randrange(12, 22), w=rng.choice((5, 7)))
    for c0 in (24, 88, 140):
        g.bg_island(c0, c0 + rng.randrange(6, 10), rng.randrange(4, 8), depth=4)
    g.bg_tower(6, 21, 5); g.bg_portico(70, 20, 4); g.bg_tower(178, 10, 5)
    g.bg_cloud_sea(31, SEA_END + 1, NW - 2)
    decorate(L, 43, skip=((2, SEA_END),), sky=(3, 12))
    decorate(L, 44, density=0.18, sky=(3, 4))
    return L


# ══════════════════════════════════════════════════════════════════════════════════════════════════════════════════
# EL OBSERVATORIO (8-3)
# ══════════════════════════════════════════════════════════════════════════════════════════════════════════════════
OW, OH = 204, 44
TX0, TX1 = 70, 81                          # la TORRE del telescopio (columnas de dentro)
TB, TT = 36, 8                             # su suelo y su azotea


def o_approach(L, g):
    # 0 · LA PASARELA: una isla, palmas en el suelo y una pista de colores bajo un techo con palmas que caen
    g.island(2, 16, 30, depth=7, tips=2)
    hint(L, 8, 29, 'obs.intro')
    beeps(L, [(18, 21, 30, 'P'), (23, 26, 29, 'C'), (28, 31, 30, 'P')])
    g.island(33, 44, 29, depth=6, tips=1)
    for c in (37, 38): clap(L, c, 29, 0)
    L.ent('checkpoint', 41, 28)
    L.walker('gummy_star', 43, 28, 40, 44)
    # metrónomos entre órbitas, sobre el vacío
    met(L, 46, 29, 4, 'right')
    orbit(L, 52, 25, count=2, radius=2)
    met(L, 58, 29, 4, 'left')
    g.island(60, TX0 - 3, 30, depth=6, tips=1)
    L.ent('apple', 64, 29)
    L.ent('gust', 66, 22, points=6)


def o_tower(L, g):
    """1 · LA TORRE DEL TELESCOPIO: ladrillo estelar, hueca; se SUBE por dentro con un ascensor metrónomo, repisas de
    los dos colores y repisas de cristal; palmas en las paredes; arriba, la azotea con el telescopio"""
    g.massif(TX0 - 2, TX1 + 2, TT - 1, TB + 3, amp=0.4, shoulder=0, taper=1, tips=0, veins=0.0)
    for c in range(TX0 - 2, TX1 + 3):
        for r in range(TT - 1, TB + 3):
            if L.get(c, r) != EMPTY: L.set(c, r, BRICK)
    g.carve(TX0, TT, TX1, TB - 1)
    for c in range(TX0, TX1 + 1):                          # (detrás: la pared con ventanas)
        for r in range(TT, TB):
            L.set_bg(c, r, WINDOW if (c % 4 == 1 and r % 5 == 2) else BRICK)
    # la puerta (abajo a la izquierda, a ras de la isla de antes) y el suelo de dentro
    g.carve(TX0 - 2, 27, TX0 - 1, 29)
    for c in range(TX0 - 2, TX0): L.set(c, 30, BRICK)
    for c in range(TX0, TX1 + 1): L.set(c, 30, BRICK)
    for c in range(TX0, TX1 + 1):
        for r in range(31, TB): L.set(c, r, BRICK)
    L.ent('checkpoint', TX0 + 1, 29)
    hint(L, TX0 + 3, 29, 'obs.tower')
    # el ascensor: un metrónomo que sube 4 y baja 4 (de la 29 a la 25)
    met(L, TX0 + 9, 29, 4, 'up')
    # repisas de cristal y de colores, en zigzag hasta la azotea
    L.plat(TX0, TX0 + 3, 24, PF)
    beeps(L, [(TX0 + 5, TX0 + 7, 21, 'C'), (TX0 + 1, TX0 + 3, 18, 'P')])
    L.plat(TX0 + 6, TX0 + 10, 16, PF)
    met(L, TX0 + 9, 15, 4, 'up')                           # (segundo ascensor: de la 15 a la 11)
    beeps(L, [(TX0 + 4, TX0 + 6, 11, 'C'), (TX0, TX0 + 2, 9, 'P')])
    clap(L, TX1 + 1, 20, 0, 'left'); clap(L, TX0 - 1, 14, 1, 'right')
    L.walker('crabby_star', TX0 + 8, 15, TX0 + 6, TX0 + 10)
    # la estrella 1: en un nicho de la pared derecha, a media torre
    g.carve(TX1 + 1, 17, TX1 + 1, 18)
    L.ent('star', TX1 + 1, 18)
    # la salida: un hueco en la azotea por la izquierda (se sale arriba) y la azotea con el telescopio
    g.carve(TX0, TT - 1, TX0 + 2, TT - 1)
    for c in range(TX0 - 2, TX1 + 3):
        if L.get(c, TT - 2) == EMPTY: L.set(c, TT - 2, FR)
    for c in range(TX0, TX0 + 3): L.set(c, TT - 2, EMPTY)
    L.ent('checkpoint', TX0 + 6, TT - 3)
    L.deco('telescope', TX1 - 1, TT - 3)


def o_dome(L, g):
    """2 · LA CÚPULA: de la azotea, un puente de colores a la cúpula (estrellas en órbita alrededor) y la bajada por
    nubes y repisas hasta el patio"""
    beeps(L, [(TX1 + 3, TX1 + 8, TT - 2, 'P'), (TX1 + 9, TX1 + 14, TT - 2, 'C')])
    g.island(TX1 + 15, TX1 + 26, TT - 2, depth=5, tips=1)
    orbit(L, TX1 + 20, TT - 6, count=3, radius=2.5)
    L.ent('star', TX1 + 20, TT - 6)
    L.ent('apple', TX1 + 24, TT - 3)
    # la bajada: repisas de nube y un trampolín de compás que no hace falta (es para la estrella 2, arriba a la derecha)
    for c0, r in ((TX1 + 28, 10), (TX1 + 32, 13), (TX1 + 28, 16), (TX1 + 32, 19)):
        L.plat(c0, c0 + 2, r, CPF)
    g.island(TX1 + 34, TX1 + 46, 22, depth=6, tips=2)
    L.ent('checkpoint', TX1 + 36, 21)
    L.walker('hopper', TX1 + 43, 21, TX1 + 39, TX1 + 46)
    spring(L, TX1 + 45, 21)
    L.plat(TX1 + 47, TX1 + 50, 13, PF)
    L.ent('star', TX1 + 49, 12)


def o_finale(L, g):
    """3 · EL PATIO DE LAS PALMAS y la meta: un suelo largo con palmas alternas, un foso de Bloques Beep, metrónomos
    y la escalera final"""
    c0 = TX1 + 48
    g.island(c0, c0 + 22, 24, depth=6, tips=2)
    for c, off in ((c0 + 4, 0), (c0 + 5, 0), (c0 + 10, 1), (c0 + 11, 1), (c0 + 16, 0), (c0 + 17, 0)):
        clap(L, c, 24, off)
    L.walker('gummy_star', c0 + 20, 23, c0 + 18, c0 + 22)
    L.ent('checkpoint', c0 + 1, 23)
    # el foso: pistas de un color sobre pinchos
    c1 = c0 + 23
    beeps(L, [(c1, c1 + 5, 24, 'C'), (c1 + 6, c1 + 11, 24, 'P')])
    g.island(c1 + 12, c1 + 20, 24, depth=5, tips=1)
    L.ent('apple', c1 + 18, 23)
    met(L, c1 + 21, 24, 4, 'right')
    met(L, c1 + 33, 24, 4, 'left')
    g.island(c1 + 35, OW - 3, 22, depth=7, tips=2)
    L.finish(OW - 6, 21)


def observatorio_estelar():
    L = Level('El Observatorio', OW, OH, (5, 29), music='estelar_bonus', modes=['race'])
    L.extra.update(name_en='The Observatory', background='starway', time='night', light='none', timeLimit=480,
                   beat={'period': period(126), 'start': 'pink'})
    L.spikes(2, OW - 1, OH - 1)
    g = geo(L, 53)
    o_approach(L, g)
    o_tower(L, g)
    o_dome(L, g)
    o_finale(L, g)
    rng = g.rng
    for c in range(6, OW - 4, 11):
        if TX0 - 6 <= c <= TX1 + 6: continue
        g.bg_spire(c + rng.randrange(-2, 3), 40, rng.randrange(18, 30), w=rng.choice((5, 7, 9)))
    for c0 in (20, 110, 170):
        g.bg_island(c0, c0 + rng.randrange(6, 10), rng.randrange(5, 10), depth=4)
    g.bg_tower(8, 30, 5); g.bg_portico(36, 29, 4); g.bg_tower(OW - 8, 22, 5)
    g.bg_cloud_sea(38)
    decorate(L, 57, skip=((TX0 - 2, TX1 + 2),), sky=(3, 26))
    return L


BUILDERS = [nubes_de_cristal, observatorio_estelar]
