#!/usr/bin/env python3
# tools/art/bosses/make_swampsucker.py — el Chupaciénagas (jefe del Pantano, campaña Flappy;
# docs/design/flappy-plan-6-swamp-sucker.md). Una aspiradora de chatarra sobre una balsa de troncos que flota en el lodo:
# un depósito de hierro oxidado con su motor y su tubo de escape, una bolsa de arpillera remendada detrás (se hincha
# verde cuando se traga el gas) y una manguera que acaba en una BOQUILLA de embudo que el Monstruo Malvado (el piloto
# del Redcóptero: el cuerpo del jugador con su cabeza; make_netcopter.py) mueve de pie en la balsa. Sin alas en nada.
# Arte a ×6 (el píxel del jugador): formas planas, 2-3 tonos por pieza.
#   python3 tools/art/bosses/make_swampsucker.py           → ~/FlappyMonster_pruebas/chupacienagas/vista_previa.png
#   python3 tools/art/bosses/make_swampsucker.py --apply   → assets/images/bosses/swampsucker/
# Anclas (arte, en el cuadro de la máquina 56x40; su centro (28, 20) = la entidad): la balsa en y 32..39 (lo de abajo
# queda en el lodo); el depósito en x 24..43, y 12..31; el motor encima (y 6..11) y el escape (x 39..41) hasta y 0; la
# bolsa (bag-Sheet, 18x24) con su esquina en (38, 8), detrás del depósito; la salida de la manguera (el collar) en
# (22, 24): de ahí sale la manguera (hose-Sheet, trozos de 6x6 que el juego pone en curva) hasta la boquilla
# (nozzle-Sheet, 18x14, la boca a la IZQUIERDA, el cuello en (17, 7)); el piloto (9x16) con su esquina en (12, 16): los
# pies en y 31, sobre la balsa, las manos en la manguera (y 25). Todo mira a la IZQUIERDA; el juego lo pone en espejo.
import os, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, HERE)
import make_netcopter as N                         # el piloto, la cabeza del Monstruo Malvado, utilidades
hx, new, rect, px, ellipse, sheet, line = N.hx, N.new, N.rect, N.px, N.ellipse, N.sheet, N.line
BLACK, WHITE = N.BLACK, N.WHITE

OUT = os.path.join(os.environ.get('FM_PRUEBAS', os.path.expanduser('~/FlappyMonster_pruebas')), 'chupacienagas')
DEST = os.path.join(ROOT, 'assets', 'images', 'bosses', 'swampsucker')

# contorno, sombra, medio, luz
RUST = [hx(c) for c in ('241a16', '5a3a2a', '8a5a3c', 'b47c50')]       # las manchas de óxido
TANK = [hx(c) for c in ('1a2220', '3a524a', '5a7a6a', '8aaa94')]       # el depósito: hierro verdoso
BRASS = [hx(c) for c in ('3a2408', '8a5c18', 'c08c2c', 'ecc860')]      # la boquilla
HOSE = [hx(c) for c in ('141c14', '2c4428', '466a3a', '6a9454')]       # la manguera, goma verde
BURLAP = [hx(c) for c in ('3a2a10', '7a5c2c', 'a07c3c', 'cca868')]     # la bolsa
GAS = [hx(c) for c in ('1e3a14', '4e8a2c', '7ec046', 'c4f07a')]        # la bolsa llena de gas
WOOD = [hx(c) for c in ('2a1c10', '5a3e26', '8a6440', 'b08a5c')]       # la balsa
MUD = [hx('2c241e'), hx('42342a'), hx('68523a'), hx('8e744e')]
ROPE = hx('c8b078')
DENIM = N.DENIM
THREAD = N.THREAD
SOOT = [hx('101012'), hx('2a2a30'), hx('4a4a52')]
AIR = [hx('e8f4f0'), hx('b8d8cc')]
GAUGE = [hx('f4f0e0'), hx('c83228')]

FW, FH = 56, 40
PILOT_AT = (12, 16)
BAG_AT = (38, 8)
COLLAR = (22, 24)


# ══ LA BALSA (troncos vistos de lado: el de delante entero, con las puntas y las cuerdas) ═══════════════════════════
def raft(im, y0=32):
    rect(im, 2, y0, 53, y0 + 7, WOOD[0])
    rect(im, 3, y0 + 1, 52, y0 + 6, WOOD[2])
    rect(im, 3, y0 + 1, 52, y0 + 1, WOOD[3])
    rect(im, 3, y0 + 5, 52, y0 + 6, WOOD[1])
    for x in (9, 21, 33, 45):                            # vetas
        rect(im, x, y0 + 3, x + 4, y0 + 3, WOOD[1])
    for x in (6, 28, 49):                                 # cuerdas que atan los troncos
        rect(im, x, y0, x + 1, y0 + 7, ROPE); px(im, x, y0 + 7, WOOD[0])
    for ex in (2, 53):                                    # las puntas: anillos
        rect(im, ex - 1, y0 + 1, ex + 1, y0 + 6, WOOD[0])
        rect(im, ex, y0 + 2, ex, y0 + 5, WOOD[3]); px(im, ex, y0 + 3, WOOD[1])
    # el tronco de detrás asoma por encima (una franja más oscura)
    rect(im, 5, y0 - 2, 50, y0 - 1, WOOD[0]); rect(im, 6, y0 - 2, 49, y0 - 2, WOOD[1])


# ══ EL DEPÓSITO (bidón de hierro con óxido, abolladura, remaches y un manómetro) + motor + escape ═══════════════════
def tank(im, worn=False):
    x0, y0, x1, y1 = 24, 12, 43, 31
    rect(im, x0, y0 + 1, x1, y1, TANK[0])
    rect(im, x0 + 1, y0 + 2, x1 - 1, y1 - 1, TANK[2])
    rect(im, x0 + 1, y0 + 2, x0 + 3, y1 - 1, TANK[3])     # luz a la izquierda
    rect(im, x1 - 4, y0 + 2, x1 - 1, y1 - 1, TANK[1])     # sombra a la derecha
    for y in (y0 + 6, y1 - 5):                            # aros con remaches
        rect(im, x0 + 1, y, x1 - 1, y, TANK[0])
        for x in range(x0 + 3, x1 - 1, 4):
            px(im, x, y, TANK[3])
    # óxido
    for (x, y, w, h) in ((27, 21, 3, 2), (36, 14, 2, 3), (31, 27, 4, 2)) + (((39, 22, 2, 3), (26, 15, 2, 2)) if worn else ()):
        rect(im, x, y, x + w - 1, y + h - 1, RUST[2]); px(im, x, y, RUST[3]); px(im, x + w - 1, y + h - 1, RUST[1])
    # abolladura
    rect(im, 33, 18, 35, 19, TANK[1]); px(im, 33, 18, TANK[0])
    # manómetro (blanco con aguja roja)
    rect(im, 28, 15, 31, 18, TANK[0]); rect(im, 29, 16, 30, 17, GAUGE[0]); px(im, 30, 16, GAUGE[1])
    # el collar de la manguera, a la izquierda
    cx, cy = COLLAR
    rect(im, cx, cy - 2, cx + 2, cy + 2, N.IRON[0]); rect(im, cx + 1, cy - 1, cx + 2, cy + 1, N.IRON[2])
    # motor encima y escape doblado
    rect(im, 28, 6, 40, 11, N.IRON[0]); rect(im, 29, 7, 39, 10, N.IRON[2]); rect(im, 29, 7, 39, 7, N.IRON[3])
    for x in (31, 34, 37):                                # aletas del motor
        rect(im, x, 8, x, 10, N.IRON[1])
    rect(im, 39, 0, 41, 6, N.IRON[0]); rect(im, 40, 1, 40, 6, N.IRON[2])
    rect(im, 38, 0, 42, 1, N.IRON[0]); rect(im, 39, 0, 41, 0, N.IRON[1])  # boca del escape
    if worn:                                              # fase 2: una placa suelta
        rect(im, 40, 25, 44, 28, TANK[0]); rect(im, 41, 26, 43, 27, TANK[2]); px(im, 44, 29, TANK[0])


# ══ LA BOLSA (18x24 ×4: 0 floja, 1 llena de gas, verde, 2 se ahoga: desinflada y humeando, 3 rota: fase 2) ═══════════
def bag(k):
    im = new(18, 24)
    pal = GAS if k == 1 else BURLAP
    if k == 1:
        ellipse(im, 9, 12, 8.6, 11.4, pal)
    elif k == 2:
        ellipse(im, 8, 15, 7.2, 8.6, pal)
    else:
        ellipse(im, 8, 13, 7.6, 10.4, pal)
    # la boca de la bolsa, atada al depósito (a la izquierda)
    rect(im, 0, 10, 2, 16, N.IRON[0]); rect(im, 1, 11, 1, 15, N.IRON[2])
    if k == 1:                                            # burbujas de gas que se ven dentro
        for (x, y) in ((6, 7), (11, 12), (8, 17), (13, 6)):
            rect(im, x, y, x + 1, y + 1, GAS[3])
    if k in (0, 2):                                       # un remiendo vaquero con puntadas
        rect(im, 9, 9, 13, 13, DENIM[0]); rect(im, 10, 10, 12, 12, DENIM[1])
        for (x, y) in ((10, 9), (12, 9), (13, 11), (9, 12)):
            px(im, x, y, THREAD)
    if k == 3:                                            # rota: un desgarrón oscuro y un jirón colgando
        rect(im, 9, 9, 13, 14, BURLAP[0]); rect(im, 10, 10, 12, 13, hx('1a120a'))
        rect(im, 13, 15, 14, 20, BURLAP[1]); px(im, 14, 21, BURLAP[0])
    return im


# ══ LA MANGUERA (trozos de 6x6 ×2: anillas alternas, para que se vea que corre al aspirar) ══════════════════════════
def hose(k):
    im = new(6, 6)
    ellipse(im, 2.5, 2.5, 3.2, 3.2, HOSE)
    if k == 1:
        rect(im, 1, 2, 4, 3, HOSE[1])
    else:
        rect(im, 2, 1, 3, 4, HOSE[1])
    return im


# ══ LA BOQUILLA (embudo 18x14 ×4; la boca a la izquierda, el cuello en (17, 7)) ════════════════════════════════════
# 0 quieta · 1 aspira (remolino claro dentro) · 2 sopla (la boca abierta, aire saliendo) · 3 se ahoga (hollín)
def nozzle(k):
    im = new(18, 14)
    for x in range(0, 18):                                # embudo: alto en la boca, estrecho en el cuello
        t = x / 17.0
        half = round(6.5 - 4.5 * t) if x < 12 else 2
        top, bot = 7 - half, 6 + half
        rect(im, x, top, x, bot, BRASS[2])
        px(im, x, top, BRASS[0]); px(im, x, bot, BRASS[0])
        if bot - top > 3:
            px(im, x, top + 1, BRASS[3]); px(im, x, bot - 1, BRASS[1])
    rect(im, 12, 4, 13, 9, BRASS[0]); rect(im, 12, 5, 12, 8, BRASS[3])       # anillo del cuello
    # la boca: un óvalo oscuro de frente (el borde del embudo)
    rect(im, 0, 0, 2, 13, BRASS[0]); rect(im, 1, 1, 1, 12, hx('120c06'))
    rect(im, 2, 1, 2, 12, BRASS[3])
    if k == 1:                                            # remolino: rayas claras hacia dentro
        for (x, y) in ((4, 3), (6, 5), (5, 9), (8, 7)):
            rect(im, x, y, x + 1, y, AIR[0])
    elif k == 2:                                          # sopla: la boca más abierta (un píxel fuera) y aire saliendo
        rect(im, 0, 0, 0, 13, BRASS[3])
    elif k == 3:                                          # se ahoga: hollín en la boca
        for (x, y) in ((1, 3), (3, 6), (1, 9), (4, 10), (2, 5)):
            rect(im, x, y, x + 1, y + 1, SOOT[0])
    return im


# ══ EL PILOTO: las manos en la manguera (como en el Redcóptero, al manillar), de pie en la balsa ═══════════════════
def pilot_hold(k):
    im = new(9, 16)
    im.alpha_composite(N.head('Idle1'), (0, 0))
    N.draw_rows(im, 8, N.BODY['pedal'])
    N.draw_rows(im, 13, N.LEGS['stand'] if k == 0 else ['...A.A...', '...A.A...', '..AA.AA..'])
    if k == 1:                                            # los brazos un píxel más abajo: tira de la manguera
        im2 = new(9, 16); im2.alpha_composite(im.crop((0, 0, 9, 10)), (0, 0)); im2.alpha_composite(im.crop((0, 10, 9, 13)), (0, 11))
        im2.alpha_composite(im.crop((0, 13, 9, 16)), (0, 13))
        im = im2
    return im


def machine(worn=False):
    im = new(FW, FH)
    tank(im, worn)
    raft(im)
    return im


# ══ BARRO, TRONCO, AIRE, HOLLÍN, PIEZAS, HUIDA ═════════════════════════════════════════════════════════════════════
def mudblob(k):
    im = new(10, 10)
    if k < 2:
        ellipse(im, 4.5, 4.5 + (0.5 if k else 0), 4.6, 4.2 - (0.6 if k else 0), MUD)
        px(im, 3, 3, MUD[3])
    else:                                                 # el plasta al dar (cuadro 3)
        rect(im, 0, 6, 9, 8, MUD[0]); rect(im, 1, 6, 8, 7, MUD[2]); rect(im, 2, 4, 3, 5, MUD[1]); rect(im, 6, 3, 7, 5, MUD[1])
        px(im, 0, 3, MUD[2]); px(im, 9, 4, MUD[2])
    return im


def log(k):
    im = new(18, 8)
    rect(im, 0, 0, 17, 7, WOOD[0]); rect(im, 1, 1, 16, 6, WOOD[2]); rect(im, 1, 1, 16, 1, WOOD[3]); rect(im, 1, 6, 16, 6, WOOD[1])
    off = 2 if k else 0
    for x in (3 + off, 9 + off):
        rect(im, x, 3, x + 3, 3, WOOD[1])
    rect(im, 0, 1, 1, 6, WOOD[0]); rect(im, 1, 2, 1, 5, WOOD[3])        # la punta con anillo, delante
    px(im, 13, 0, hx('5c8a2c')); rect(im, 14, 0, 15, 0, hx('3e6a24'))   # musgo
    return im


def air(k):
    im = new(10, 3)
    n = (10, 7, 4)[k]
    rect(im, 10 - n, 1, 9, 1, AIR[1]); rect(im, 10 - n, 1, 10 - n + 1, 1, AIR[0])
    return im


def soot(k):
    im = new(8, 8)
    r = (2.2, 3.2, 3.8)[k]
    ellipse(im, 3.5, 3.5, r, r, [SOOT[0], SOOT[1], SOOT[1], SOOT[2]])
    return im


def parts():
    im = new(64, 16)
    p = new(16, 16)                                       # 0 trozo de depósito
    rect(p, 2, 3, 13, 12, TANK[0]); rect(p, 3, 4, 12, 11, TANK[2]); rect(p, 5, 6, 7, 7, RUST[2]); rect(p, 10, 4, 12, 11, TANK[1])
    im.alpha_composite(p, (0, 0))
    p = new(16, 16)                                       # 1 la boquilla suelta
    p.alpha_composite(nozzle(0).crop((0, 0, 14, 14)), (1, 1))
    im.alpha_composite(p, (16, 0))
    p = new(16, 16)                                       # 2 un jirón de la bolsa
    rect(p, 3, 2, 12, 10, BURLAP[0]); rect(p, 4, 3, 11, 9, BURLAP[2]); rect(p, 9, 10, 10, 14, BURLAP[1]); rect(p, 5, 5, 7, 7, DENIM[1])
    im.alpha_composite(p, (32, 0))
    p = new(16, 16)                                       # 3 el manómetro
    rect(p, 4, 4, 11, 11, TANK[0]); rect(p, 5, 5, 10, 10, GAUGE[0]); line(p, 7, 8, 9, 5, GAUGE[1])
    im.alpha_composite(p, (48, 0))
    return im


def pilot_flee(k):
    """Huye remando en medio tronco con la boquilla de remo (40x26)."""
    im = new(40, 26)
    im.alpha_composite(N.pilot('pedal1' if k == 0 else 'pedal2'), (15, 2))
    rect(im, 8, 18, 31, 24, WOOD[0]); rect(im, 9, 19, 30, 23, WOOD[2]); rect(im, 9, 19, 30, 19, WOOD[3]); rect(im, 9, 23, 30, 23, WOOD[1])
    rect(im, 8, 19, 9, 23, WOOD[0]); px(im, 9, 21, WOOD[3])
    # el remo: un trozo de manguera con la boquilla en la punta, hacia atrás y abajo
    if k == 0:
        line(im, 18, 12, 4, 22, HOSE[1]); line(im, 18, 13, 4, 23, HOSE[2])
        nz = nozzle(0).resize((9, 7), Image.NEAREST); im.alpha_composite(nz, (0, 19))
    else:
        line(im, 18, 12, 8, 24, HOSE[1]); line(im, 18, 13, 8, 25, HOSE[2])
        nz = nozzle(0).resize((9, 7), Image.NEAREST); im.alpha_composite(nz, (3, 19))
    for (x, y) in ((34, 14 + k), (36, 18 - k)):
        rect(im, x, y, x + 1, y + 1, SOOT[2])
    return im


def build():
    f = {}
    f['machine-Sheet.png'] = sheet([machine(False), machine(True)])
    f['bag-Sheet.png'] = sheet([bag(k) for k in range(4)])
    f['hose-Sheet.png'] = sheet([hose(k) for k in range(2)])
    f['nozzle-Sheet.png'] = sheet([nozzle(k) for k in range(4)])
    f['pilot_hold-Sheet.png'] = sheet([pilot_hold(k) for k in range(2)])
    f['mudblob-Sheet.png'] = sheet([mudblob(k) for k in range(3)])
    f['log-Sheet.png'] = sheet([log(k) for k in range(2)])
    f['air-Sheet.png'] = sheet([air(k) for k in range(3)])
    f['soot-Sheet.png'] = sheet([soot(k) for k in range(3)])
    f['parts.png'] = parts()
    f['pilot_flee-Sheet.png'] = sheet([pilot_flee(k) for k in range(2)])
    return f


# ══ VISTA PREVIA: el Pantano detrás, el lodo y la máquina entera montada como la montará el juego ═══════════════════
def crop(sh, i, w, h):
    return sh.crop((i * w, 0, (i + 1) * w, h))


def assemble(f, bagk=0, nozk=0, worn=False, pilot=None, noz_at=(-22, 6), hosek=0, eyes=None):
    """La máquina montada (arte a 1x) en un lienzo de 96x56 con la máquina en (34, 14); la boquilla relativa al collar"""
    cv = new(120, 80)
    ox, oy = 58, 38
    cv.alpha_composite(crop(f['bag-Sheet.png'], bagk, 18, 24), (ox + BAG_AT[0], oy + BAG_AT[1]))
    cv.alpha_composite(crop(f['machine-Sheet.png'], 1 if worn else 0, FW, FH), (ox, oy))
    # la manguera: del collar a la boquilla, en curva (una parábola que cuelga), trozos cada 3 px
    cx, cy = ox + COLLAR[0], oy + COLLAR[1]
    nx, ny = cx + noz_at[0], cy + noz_at[1]
    segs = []
    ex, ey = nx + 17, ny + 7
    n = max(3, int(((ex - cx) ** 2 + (ey - cy) ** 2) ** 0.5 / 3))
    for i in range(n + 1):
        t = i / n
        x = cx + (ex - cx) * t - 10 * t * (1 - t)          # sale hacia delante y sube en curva
        y = cy + (ey - cy) * t + 10 * t * (1 - t)
        segs.append((round(x) - 3, round(y) - 3))
    for i, (x, y) in enumerate(segs):
        cv.alpha_composite(crop(f['hose-Sheet.png'], (i + hosek) % 2, 6, 6), (x, y))
    cv.alpha_composite(crop(f['nozzle-Sheet.png'], nozk, 18, 14), (nx, ny))
    p = pilot or crop(f['pilot_hold-Sheet.png'], 0, 9, 16)
    cv.alpha_composite(p, (ox + PILOT_AT[0], oy + PILOT_AT[1]))
    if eyes is not None:
        cv.alpha_composite(eyes, (ox + PILOT_AT[0] + 2, oy + PILOT_AT[1] + 4))
    return cv


def swamp_bg(w, h):
    """el fondo del Pantano de día (make_swamp_sky) recortado"""
    sys.path.insert(0, os.path.join(ROOT, 'tools', 'art', 'world'))
    _argv, sys.argv = sys.argv, sys.argv[:1]
    import make_swamp_sky as SW
    sys.argv = _argv
    g, lays = SW.build()
    return SW.background('day', g, lays).crop((0, 0, w, h))


def preview(f):
    W, H = 1600, 1180
    pv = Image.new('RGBA', (W, H), (32, 36, 42, 255))
    bg = swamp_bg(1280, 720)
    pv.alpha_composite(bg, (0, 0))
    mud = Image.open(os.path.join(ROOT, 'assets', 'images', 'world', 'flappy', 'mud.png')).convert('RGBA')

    def put(im, x, y, k=6):
        pv.alpha_composite(im.resize((im.width * k, im.height * k), Image.NEAREST), (x, y))
    nc = os.path.join(ROOT, 'assets', 'images', 'bosses', 'netcopter')
    laugh = Image.open(os.path.join(nc, 'pilot_laugh-Sheet.png')).convert('RGBA')
    joy = Image.open(os.path.join(nc, 'joy_eyes.png')).convert('RGBA')
    angry = Image.open(os.path.join(nc, 'pilot_angry.png')).convert('RGBA')
    psheet = Image.open(os.path.join(nc, 'pilot-Sheet.png')).convert('RGBA')
    # la escena: la máquina aspirando a la izquierda, arriba (boquilla a la altura del jugador), sobre el lodo
    put(assemble(f, bagk=0, nozk=1, noz_at=(-50, -32)), 330, 220)
    mon = Image.open(os.path.join(ROOT, 'assets', 'images', 'player', 'monstrito1.png')).convert('RGBA')
    put(mon, 120, 330)
    for i in range(5):                                    # rayas de aire hacia la boquilla
        put(crop(f['air-Sheet.png'], i % 3, 10, 3), 190 + i * 40, 360 + (i % 2) * 30)
    for x in range(0, 1280, 32 * 4):                      # el lodo del fondo (a ×4, como el juego)
        pv.alpha_composite(mud.resize((128, 64), Image.NEAREST), (x, 720 - 64))
    # fila de abajo: llena de gas · se ahoga · sopla (fase 2) · se ríe · enfadado / daño
    y2 = 700
    put(assemble(f, bagk=1, nozk=1, noz_at=(-26, -6)), -150, y2, 3)
    put(assemble(f, bagk=2, nozk=3, noz_at=(-18, 4), pilot=crop(psheet, 3, 9, 16)), 140, y2, 3)
    put(assemble(f, bagk=3, nozk=2, worn=True, noz_at=(-26, -2)), 430, y2, 3)
    put(assemble(f, pilot=crop(laugh, 0, 9, 16), eyes=joy), 720, y2, 3)
    put(assemble(f, pilot=angry), 1010, y2, 3)
    # piezas sueltas (a ×6)
    put(f['mudblob-Sheet.png'], 1300, 20); put(f['log-Sheet.png'], 1300, 100); put(f['soot-Sheet.png'], 1300, 170)
    put(f['air-Sheet.png'], 1300, 230); put(f['parts.png'], 1300, 260, 4); put(f['hose-Sheet.png'], 1300, 340)
    put(f['nozzle-Sheet.png'], 1300, 390, 4); put(f['pilot_flee-Sheet.png'], 1300, 460, 3)
    put(f['bag-Sheet.png'], 1300, 560, 4)
    put(f['pilot_hold-Sheet.png'], 1300, 670, 4)
    return pv


def main():
    files = build()
    os.makedirs(OUT, exist_ok=True)
    preview(files).convert('RGB').save(os.path.join(OUT, 'vista_previa.png'))
    print('vista previa:', os.path.join(OUT, 'vista_previa.png'))
    if '--apply' in sys.argv:
        os.makedirs(DEST, exist_ok=True)
        for n, im in files.items():
            im.save(os.path.join(DEST, n))
            print('escrito', n, im.size)


if __name__ == '__main__':
    main()
