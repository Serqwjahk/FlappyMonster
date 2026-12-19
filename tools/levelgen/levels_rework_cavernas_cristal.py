"""Las Cuevas 7-1: "Cavernas Cristalinas" (Crystal Caverns) — LA GEODA Y EL POZO PESADO (rework general, 2026-12-19).

Retoque LIGERO: se conserva lo que había (el vestíbulo, el lago, la subida y el pozo de agua), copiado casilla a casilla
8 filas más abajo, y se le añaden dos salas. Presenta las ZONAS DE GRAVEDAD. Diseño:
docs/design/level-rework-2026-12.md § 19.
  1 2-92      LO DE SIEMPRE: vestíbulo, lago y la sala de los pinchos (columnas viejas 2-90)
  2 91-126    LA GEODA (gravedad BAJA): se entra por el medio de la pared izquierda y la salida está enfrente, cerrada
              con DOS puertas. Un Activador en la corona (arriba a la izquierda) y otro en el fondo (abajo a la derecha)
  3 127-172   LO DE SIEMPRE: la subida, el corredor de los pinchos que caen y el pozo de agua (columnas viejas 91-136)
  4 173-205   EL POZO PESADO (gravedad ALTA): dos bajadas a elegir — la corta, de repisas con pinchos; la larga, de
              escalones bajo pinchos que caen — y, al fondo, la meta

LO QUE OBLIGA A EXPLORAR: las dos puertas de la geoda; hay que recorrerla hacia arriba Y hacia abajo.

RETOCADO A MANO por el usuario (2026-12-19: repisas en la geoda, el ascensor de burbujas del pozo): NO reconstruir desde
aquí, editar el JSON.
"""
import json, os
from lib import *

ID_HIGH = 2 ** 17


def enc(i): return i % 16 + (i // 16) * ID_HIGH


CRYSTAL, CLEDGE = enc(61), enc(68)
SW_OFF = 14
W, H = 206, 46
DY = 8                          # lo viejo, tantas filas más abajo
CUT, GEO = 90, 36               # tras la columna vieja 90 se abre la geoda, de 36 columnas
OLD_END = 136                   # lo viejo acaba aquí (la meta estaba en la 137)
PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'levels', 'cavernas_cristal.json')


def newcol(c): return c if c <= CUT else c + GEO


def cavernas_cristal():
    old = json.load(open(PATH, encoding='utf-8'))
    done = old['width'] == W                                    # (ya rehecho: se lee de sus casillas nuevas)
    L = Level('Cavernas Cristalinas', W, H, (4, 20 + DY), music=old['music'], modes=old.get('modes'))
    L.rect(2, 2, W - 1, H - 1)

    # ── lo viejo, copiado ───────────────────────────────────────────────────────────────────────────────────────────
    for c in range(2, OLD_END + 1):
        for r in range(2, 22):
            v = old['tiles'][r + DY - 1][newcol(c) - 1] if done else old['tiles'][r - 1][c - 1]
            L.set(newcol(c), r + DY, v)
    L.rect(newcol(125), 22 + DY, newcol(130), 22 + DY)
    if not done:
        for e in old['entities']:
            if e['type'] == 'checkpoint' and e['col'] == 84: continue          # (pasa a la entrada de la geoda)
            if e['type'] == 'crabby_cave' and e['col'] == 90: continue         # (su pasillo lo corta la geoda)
            e = json.loads(json.dumps(e)); p = e.get('props') or {}
            e['row'] += DY; e['col'] = newcol(e['col'])
            pat = p.get('patrol')
            if pat: p['patrol'] = {k: newcol(v) for k, v in pat.items()}
            L.entities.append(e)
        L.vents = [dict(v, col=newcol(v['col']), row=v['row'] + DY) for v in old['vents']]
    else:
        L.entities += [e for e in old['entities'] if not (91 <= e['col'] <= 126 or e['col'] > newcol(OLD_END))]
        L.vents = old['vents']

    # ── 2 · la geoda: un hueco redondo con la cáscara de cristal ────────────────────────────────────────────────────
    cx, cy, rx, ry = 108.5, 22.5, 18, 19.5
    for c in range(91, 127):
        for r in range(3, 43):
            d = ((c - cx) / rx) ** 2 + ((r - cy) / ry) ** 2
            if d < 0.80: L.set(c, r, EMPTY)
            elif d < 1.02: L.set(c, r, CRYSTAL)
    F = 29                                                      # el suelo de los pasillos (de pie en F - 1)
    L.clear(91, F - 2, 96, F - 1); L.clear(121, F - 3, 126, F - 1)
    L.rect(91, F, 96, F, CRYSTAL); L.rect(119, F, 126, F, CRYSTAL)
    L.clear(94, F - 5, 96, F - 1); L.clear(119, F - 6, 121, F - 1)
    L.ent('checkpoint', 92, F - 1)
    L.ent('hint', 95, F - 1, text='tut.geode', important=True, look=[{'col': 123, 'row': F - 1}], lookTime=1.6)
    L.ent('door', 123, F - 1, id=1, reveal=True); L.ent('door', 125, F - 1, id=2, reveal=True)
    L.ent('gravityzone', 94, 4, corner={'col': 121, 'row': 41}, kind='low')

    # los cristales que flotan (los hay para subir y para bajar)
    for c0, r0, c1, r1 in ((100, 27, 102, 28), (107, 24, 110, 26), (114, 22, 115, 23), (106, 34, 108, 35)):
        L.rect(c0, r0, c1, r1, CRYSTAL)
    for c0, c1, r in ((99, 101, 20), (112, 114, 16), (104, 106, 13), (95, 97, 31), (113, 115, 31), (99, 101, 35)):
        L.plat(c0, c1, r, CLEDGE)
    L.spikes(107, 110, 23); L.spikes(107, 110, 27, DOWN)        # el cristal del centro pincha: hay que rodearlo
    # arriba: la corona y su Activador
    L.rect(96, 13, 99, 13, CRYSTAL)
    L.set(98, 9, SW_OFF)
    # abajo: el fondo y el suyo, tras un bosque de cristales
    L.spikes(105, 107, 38)
    L.rect(112, 34, 119, 34, CRYSTAL); L.set(113, 35, SW_OFF)
    L.extra['links'] = [{'col': 98, 'row': 9, 'to': 1}, {'col': 113, 'row': 35, 'to': 2}]
    for c, r in ((104, 24), (105, 21), (116, 19), (110, 13), (101, 11), (98, 25), (111, 29), (109, 32), (103, 32)):
        L.ent('star', c, r)
    L.ent('gust', 111, 19); L.ent('gust', 103, 30)
    L.ent('hopper', 100, 19); L.ent('crabby_cave', 115, 21, wallWalk=True, patrol=False)
    L.ent('hopper', 110, 38)
    L.ent('extralife', 117, 11)
    L.plat(116, 117, 12, CLEDGE)

    for c, r, t in ((101, 26, 'cave_crystals'), (115, 21, 'cave_crystals'), (97, 12, 'cave_crystals'), (107, 33, 'cave_crystals'),
                    (103, 38, 'cave_crystals'), (112, 38, 'cave_crystals'), (115, 33, 'cave_crystals'), (119, 28, 'glow_mushroom'),
                    (94, 28, 'glow_mushroom'), (118, 33, 'glow_mushroom'), (104, 39, 'glow_mushroom')):
        L.deco(t, c, r)

    # ── 4 · el pozo pesado ──────────────────────────────────────────────────────────────────────────────────────────
    x = newcol(OLD_END) + 1                                     # 173
    L.clear(x - 2, 12 + DY, 203, 14 + DY)                       # el balcón, de lado a lado
    L.clear(180, 23, 186, 43)                                   # la bajada corta
    L.clear(191, 23, 203, 43)                                   # la larga
    L.clear(187, 41, 190, 43)                                   # abajo se juntan
    L.rect(187, 20, 190, 21, EMPTY)
    L.ent('checkpoint', 175, 22)
    L.ent('hint', 177, 22, text='tut.heavy')
    L.ent('gravityzone', 180, 20, corner={'col': 203, 'row': 43}, kind='high')
    # la corta: cuatro repisas, cada una con su pincho donde caería quien no mira
    for c0, c1, r, s0, s1 in ((180, 183, 27, 180, 181), (184, 186, 31, 186, 186), (180, 182, 35, 180, 180), (184, 186, 38, 185, 186)):
        L.rect(c0, r, c1, r); L.spikes(s0, s1, r - 1)
    L.ent('star', 183, 30); L.ent('star', 183, 34); L.ent('star', 183, 39)
    L.ent('crabby_cave', 182, 34, patrol=False)
    # la larga: de balcón en balcón, escalones de uno, con pinchos que caen del techo de cada uno
    L.rect(191, 26, 200, 27); L.rect(194, 31, 203, 32); L.rect(191, 36, 200, 37)
    L.set(195, 25, SOLID); L.set(199, 30, SOLID); L.set(195, 35, SOLID)
    L.ent('spikefall', 197, 20 + 0); L.ent('spikefall', 197, 28); L.ent('spikefall', 201, 28); L.ent('spikefall', 193, 33)
    L.ent('spikefall', 198, 33)
    L.ent('gummy_cave', 198, 25); L.ent('hopper', 196, 30); L.ent('crabby_cave', 197, 35)
    for c, r in ((194, 24), (201, 29), (194, 34)): L.ent('star', c, r)
    L.ent('extralife', 192, 30)                                 # el rincón: de espaldas a la bajada, por el hueco de 191-193
    L.rect(191, 31, 192, 32)
    L.ent('hopper', 188, 43)
    L.finish(201, 43)

    for k in ('name_en', 'background', 'time', 'light', 'echo'):
        if k in old: L.extra[k] = old[k]
    return L


BUILDERS = [cavernas_cristal]
