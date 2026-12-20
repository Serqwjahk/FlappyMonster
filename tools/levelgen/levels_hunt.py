"""Niveles de caza (sin meta): solo Cazamonstruos. Hay que pisar a todos los enemigos."""
from lib import *
from levels_run import pit


def mina_inundada():
    """Mina en dos niveles: galerías secas arriba, aguas con respiraderos abajo, muros rompibles."""
    L = Level('Mina Inundada', 100, 26, (12, 11), music='labyrinth', modes=['hunt'])
    L.rect(2, 2, 99, 25, SOLID)

    def carve(c0, c1, r0, r1):
        L.clear(c0, r0, c1, r1)

    # galería superior (filas 8..11), suelo fila 12
    carve(2, 97, 8, 11)
    for c in (20, 44, 68):
        L.rect(c, 8, c + 1, 10, SOLID)              # columnas: pasar por debajo (gateo)
        L.ent('checkpoint', c - 3, 11) if c == 44 else None
    L.walker('gummy', 16, 11, 12, 18)
    L.walker('crabby', 30, 11, 24, 40)
    L.walker('gummy', 55, 11, 47, 65)
    L.walker('crabby', 80, 11, 72, 92)
    L.ent('star', 32, 9)
    # pozos de acceso a la parte baja (romper con ground pound)
    for c in (16, 38, 60, 84):
        L.rect(c, 12, c + 2, 12, BREAK)
        carve(c, c + 2, 13, 14)
    # nivel medio (filas 15..17): túneles de un solo alto = salto agachado
    carve(2, 97, 15, 17)
    L.rect(2, 18, 97, 18, SOLID)
    for c in (28, 52, 76):
        L.rect(c, 15, c + 5, 16, SOLID)              # túnel de 1 de alto
    L.walker('gummy', 10, 17, 4, 24)
    L.walker('crabby', 42, 17, 33, 50)
    L.walker('gummy', 66, 17, 58, 72)
    L.walker('crabby', 90, 17, 80, 95)
    L.ent('extralife', 30, 17)
    L.ent('star', 54, 17)
    # nivel bajo: agua profunda con respiraderos y cangrejos en islas
    carve(2, 97, 19, 24)
    L.water(2, 21, 97, 24)
    for i, c in enumerate((14, 34, 54, 74, 92)):
        L.rect(c, 21, c + 4, 24, SOLID)
        L.rect(c - 2, 23, c - 1, 24, SOLID)                # peldaños para salir del agua
        L.rect(c + 5, 23, c + 6, 24, SOLID)
        L.walker('crabby' if i % 2 else 'gummy', c + 2, 20, c, c + 4)
        L.vent(c + 8 if c < 90 else c - 6, 24, 3)
    L.ent('checkpoint', 6, 20)
    # acceso desde el nivel medio al agua (aberturas)
    for c in (22, 46, 70):
        L.clear(c, 18, c + 2, 18)
    L.ent('star', 31, 21)
    # piedras entre islas (la cabeza asoma sobre el agua): evitan largos tramos a nado
    for c in (28, 41, 62, 65):
        L.rect(c, 22, c + 1, 24, SOLID)
    # islas bajo las aberturas + peldaños para volver a subir
    for c in (21, 45, 69):
        L.rect(c, 21, c + 3, 24, SOLID)
    # pozos de escalera (izquierda y derecha) que unen los tres niveles
    for c0 in (3, 89):
        c1 = c0 + 6
        carve(c0, c1, 8, 20)
        for i, r in enumerate(range(20, 9, -2)):
            a = c0 if i % 2 == 0 else c1 - 3
            L.plat(a, a + 3, r, DROP)
    # más habitantes
    L.walker('gummy', 24, 11, 22, 28)
    L.walker('crabby', 50, 17, 44, 56)
    L.walker('gummy', 74, 11, 70, 78)
    L.walker('gummy', 40, 17, 36, 44)
    return L


BUILDERS = [mina_inundada]
