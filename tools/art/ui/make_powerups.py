#!/usr/bin/env python3
# tools/art/ui/make_powerups.py
# Los POWER-UPS (docs/design/powerups.md, src/world/powerups/), mapas de caracteres de 12x12 (se dibujan ×4):
#   assets/images/ui/powerups/icons-Sheet.png  un icono por power-up, en el orden del catálogo (Powerups.LIST):
#       escudo · corazón extra · fuerza · imán de puntos · imán de objetos · súper imán · pequeño · fantasma · resistencia al fuego · gafas · ancla · paraguas · jabón · señuelo · carga plena · raqueta · flotador
#   assets/images/items/powerup_<id>.png       los que se cogen en un nivel (12x12)
#   assets/images/fx/fireproof-Sheet.png       el halo de brasas de la resistencia al fuego (2 cuadros de 28x28)
#   /usr/bin/python3 tools/art/ui/make_powerups.py      (nada de esto está retocado a mano: se puede volver a generar)
import os
from PIL import Image

PAL = {
    '.': (0, 0, 0, 0), 'o': (34, 32, 52, 255), 'w': (245, 250, 255, 255),
    'b': (60, 120, 220, 255), 'c': (120, 200, 255, 255),          # azules
    'r': (220, 50, 60, 255), 'R': (255, 120, 120, 255),           # rojos
    'y': (255, 210, 70, 255), 'Y': (255, 240, 160, 255),          # dorados
    'g': (90, 200, 90, 255), 'G': (170, 240, 150, 255),           # verdes
    'm': (200, 60, 60, 255), 's': (190, 195, 210, 255),           # imán: rojo, plata
    'p': (170, 120, 230, 255), 'P': (215, 185, 255, 255),         # morados (fantasma)
    'k': (60, 60, 80, 255),
    'n': (240, 110, 30, 255), 'N': (190, 50, 30, 255),            # naranjas (fuego)
}
# (DENSIDAD: 12x12 por icono y ×4 en pantalla, unos 8 píxeles de arte de ancho como los objetos — docs/art/style-rules.md;
#  el usuario, 2026-11-08: los primeros de 16x16 tenían demasiada resolución —)
ICONS = {
    'shield': ['............', '..oooooooo..', '..owcccbbo..', '..occcccbo..', '..occcccbo..', '..occcccbo..',
               '...occcbo...', '....ocbo....', '.....oo.....', '............', '............', '............'],
    'heart': ['............', '...oo.oo....', '..oRroRro...', '..orrwrro...', '..orwwwro...', '...orwro....',
              '....oro.....', '.....o......', '............', '............', '............', '............'],
    'strength': ['............', '.......oo...', '......oyo...', '.....oyyo...', '....oyyo....', '...oyyyyoo..',
                 '...ooyyyyo..', '.....oyyo...', '....oyyo....', '....oyo.....', '....oo......', '............'],
    'magnet_points': ['............', '..ooo..ooo..', '..oso..oso..', '..omoyyomo..', '..omo..omo..', '..omoooomo..',
                      '..ommmmmmo..', '...oooooo...', '............', '............', '............', '............'],
    'magnet_items': ['............', '..ooo..ooo..', '..oso..oso..', '..omorromo..', '..omo..omo..', '..omoooomo..',
                     '..ommmmmmo..', '...oooooo...', '............', '............', '............', '............'],
    'magnet_all': ['............', '..ooo..ooo..', '..oYo..oYo..', '..oyorroyo..', '..oyo..oyo..', '..oyooooyo..',
                   '..oyyyyyyo..', '...oooooo...', '............', '............', '............', '............'],
    'small': ['oo........oo', 'o..........o', '....k..k....', '....kkkk....', '....kwkw....', '....kkkk....',
              '.....kk.....', '............', 'o..........o', 'oo........oo', '............', '............'],
    'ghost': ['............', '...P....P...', '....P..P....', '...pppppp...', '...pPwPwp...', '...pPkPkp...',
              '...pPPPPp...', '...pppppp...', '....pPPp....', '...pPppPp...', '...pp..pp...', '............'],
    'fire_resist': ['.....oo.....', '....ono.....', '....onno....', '...onnnno...', '..onnynno...', '..onyynnno..',
                    '.onnyYynno..', '.onyYYYyno..', '.onyYwYyNo..', '..onyYynNo..', '...onnNNo...', '....oooo....'],
    'sight': ['............', '............', '............', '.ooo....ooo.', 'owcco..owcco', 'occcooooccco',
              'occbo..occbo', '.ooo....ooo.', '............', '............', '............', '............'],
    'anchor': ['....oooo....', '....osso....', '..oossssoo..', '..ooossooo..', '....osso....', '.oo.osso.oo.',
               '.osoossooso.', '.ossossosso.', '..osssssso..', '...osssso...', '....oooo....', '............'],
    'umbrella': ['.....oo.....', '...oorroo...', '..orRrrrro..', '.orRrrrrrro.', 'orRrrrrrrrro', 'oooooooooooo',
                 '.....oso....', '.....oso....', '..oo.oso....', '..osooso....', '...ossso....', '....ooo.....'],
    'soap': ['........oo..', '.......owco.', '..oo...occo.', '.owco...oo..', '..oo........', '..oooooooo..',
             '.oPPPPPPPPo.', 'opPPwwwwPPpo', 'oppppppppppo', '.oooooooooo.', '............', '............'],
    'decoy': ['...o....o...', '....o..o....', '...oooooo...', '..owwwwwco..', '..owowowco..', '..owwwwcco..',
              '...oooooo...', '.oowwwwcoo..', '..owwwwwco..', '..owwwwcco..', '...oooooo...', '............'],
    'racket': ['...oooo.....', '..oyyyyo....', '.oywswsyo...', '.oyswswyo...', '.oywswsyo...', '.oyswswyo...',
               '..oyyyyo....', '...oooyo....', '......oro...', '.......oro..', '........oo..', '............'],
    'float': ['...oooooo...', '..orrwwrro..', '.orrrwwrrro.', '.orrooowwro.'[:12], '.owwo..owwo.', '.owwo..owwo.',
              '.orroooorro.', '.orrrwwrrro.', '..orrwwrro..', '...oooooo...', '............', '............'],
    'full_charge': ['....oooo....', '....osso....', '...oooooo...', '..occccwco..', '.occcccwwco.', '.occcwwwcco.',
                    '.occwwwwwco.', '.occccwwcco.', '.occcwwccco.', '..occwccco..', '...oooooo...', '............'],
}
ORDER = ['shield', 'heart', 'strength', 'magnet_points', 'magnet_items', 'magnet_all', 'small', 'ghost', 'fire_resist', 'sight', 'anchor', 'umbrella', 'soap', 'decoy', 'full_charge', 'racket', 'float']


def save(rows, path):
    h, w = len(rows), len(rows[0])
    assert all(len(r) == w for r in rows), (path, [len(r) for r in rows])
    im = Image.new('RGBA', (w, h))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            im.putpixel((x, y), PAL[ch])
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)
    print('escrito', path)


for k in ORDER:
    assert len(ICONS[k]) == 12 and all(len(r) == 12 for r in ICONS[k]), k
save([''.join(ICONS[k][y] for k in ORDER) for y in range(12)], 'assets/images/ui/powerups/icons-Sheet.png')

# La BURBUJA del escudo (assets/images/fx/shield.png): un aro de 28x28 que rodea al monstruo (×4 → 112 px, como su
# sprite de 16x16 ×6), con brillo arriba a la izquierda; solo el aro: el monstruo se ve dentro
def bubble():
    rows = []
    for y in range(28):
        r = ''
        for x in range(28):
            dx, dy = x - 13.5, y - 13.5
            d = (dx * dx + dy * dy) ** 0.5
            if 12.6 < d <= 13.6: r += 'b'
            elif 11.6 < d <= 12.6: r += 'w' if (dx < -4 and dy < -4) else 'c'
            else: r += '.'
        rows.append(r)
    return rows
save(bubble(), 'assets/images/fx/shield.png')

# Los que se cogen sueltos en un nivel (src/world/entities/types/items/powerup.lua)
save(ICONS['fire_resist'], 'assets/images/items/powerup_fire_resist.png')

# El HALO de la resistencia al fuego: lenguas de fuego alrededor del monstruo, 2 cuadros (las pares y las impares, altas)
def embers(f):
    import math
    g = [['.'] * 28 for _ in range(28)]
    N = 14
    for i in range(N):
        a = 2 * math.pi * i / N
        tall = (i + f) % 2 == 0
        for k, ch in enumerate('NnyY' if tall else 'Nn'):
            r = 10.5 + k * 0.9
            x, y = 13.5 + math.cos(a) * r, 13.5 + math.sin(a) * r - k * 0.5      # (las puntas, hacia arriba)
            for dx in ((0, 1) if k < 2 else (0,)):
                xi, yi = int(round(x)) + dx, int(round(y))
                if 0 <= xi < 28 and 0 <= yi < 28: g[yi][xi] = ch
    return [''.join(r) for r in g]
F0, F1 = embers(0), embers(1)
save([a + b for a, b in zip(F0, F1)], 'assets/images/fx/fireproof-Sheet.png')

# El PARAGUAS abierto sobre quien vuela (assets/images/fx/umbrella-Sheet.png, 28x16) y la ESPUMA del jabón (soap-Sheet.png, 2 cuadros
# de 28x28: pompas alrededor), ×4: src/player/PlayerRender.lua (drawTaiga)
def umbrella():
    g = [['.'] * 28 for _ in range(16)]
    for x in range(28):
        dx = (x - 13.5) / 13.5
        top = int(round(9 - 8 * max(0, 1 - dx * dx) ** 0.5))
        rib = 10 - (1 if (x + 1) % 7 in (3, 4) else 0)            # (el borde, en ondas)
        for y in range(top, rib):
            seg = (x + 1) // 7
            g[y][x] = 'o' if (y == top or y == rib - 1 or x in (0, 27)) else ('R' if y == top + 1 and x < 14 else ('w' if seg % 2 else 'r'))
    for y in range(9, 16): g[y][13] = 'o'; g[y][14] = 's'
    g[0][13] = g[0][14] = 'o'
    return [''.join(r) for r in g]
save(umbrella(), 'assets/images/fx/umbrella-Sheet.png')

def foam(f):
    g = [['.'] * 28 for _ in range(28)]
    for i, (x, y, big) in enumerate(((3, 9, 1), (23, 6, 0), (1, 17, 0), (24, 15, 1), (6, 23, 0), (20, 23, 1), (8, 3, 0))):
        y -= (i + f) % 2
        for dy, r in enumerate(['.cc.', 'cw.c', 'c..c', '.cc.'] if big else ['.c.', 'cwc', '.c.']):
            for dx, ch in enumerate(r):
                if ch != '.' and 0 <= y + dy < 28 and x + dx < 28: g[y + dy][x + dx] = ch
    return [''.join(r) for r in g]
save([a + b for a, b in zip(foam(0), foam(1))], 'assets/images/fx/soap-Sheet.png')

# El FLOTADOR alrededor de quien vuela (assets/images/fx/float-Sheet.png, 2 mitades de 28x28: la de detrás y la de delante) y la RAQUETA que
# lleva (racket-Sheet.png, 2 cuadros de 20x20: en alto y golpeando), ×4: src/player/PlayerRender.lua
def ring(front):
    g = [['.'] * 28 for _ in range(28)]
    for y in range(28):
        for x in range(28):
            dx, dy = (x - 13.5) / 13.4, (y - 18.5) / 5.6
            r = (dx * dx + dy * dy) ** .5
            if .62 <= r <= 1 and (y >= 18) == front:
                seg = int((x + 2) // 5) % 2
                edge = r > .93 or r < .68
                g[y][x] = 'o' if edge else ('w' if seg else ('R' if dy < 0.1 or y == 19 else 'r'))
    return [''.join(r) for r in g]
save([a + b for a, b in zip(ring(False), ring(True))], 'assets/images/fx/float-Sheet.png')

RACKET = ['......oooo..........', '.....oyyyyo.........', '....oywswsyo........', '....oyswswyo........', '....oywswsyo........', '....oyswswyo........',
          '.....oyyyyo.........', '......oyyo..........', '.......oro..........', '.......oro..........', '.......oro..........', '........o...........'] + ['.' * 20] * 8
SWING = ['.' * 20] * 4 + ['........ooooooo.....', '......ooyyyyyyoo....', '.....oyywswswsyyo...', '..oooyyswswswsyyo...', '.orrryywswswswyyo...', '..oooyyswswswsyyo...',
         '.....ooyyyyyyyoo....', '.......ooooooo......'] + ['.' * 20] * 8
save([a + b for a, b in zip(RACKET, SWING)], 'assets/images/fx/racket-Sheet.png')

# El SEÑUELO (assets/images/fx/decoy-Sheet.png, 2 cuadros de 16x16, ×6 como el monstruo): un muñeco de nieve con su cara y dos ramitas
# de antenas; src/world/systems/Decoy.lua
SNOW = {'.': (0, 0, 0, 0), 'o': (38, 44, 74, 255), 'W': (255, 255, 255, 255), 'l': (222, 234, 250, 255), 's': (176, 198, 230, 255),
        'b': (110, 72, 48, 255), 'k': (22, 22, 34, 255), 'r': (214, 70, 60, 255), 'n': (250, 146, 50, 255)}
MAN = ['...b......b.....', '....b....b......', '....ooooooo.....', '...oWWWWWlso....', '...oWkWWkWlo....', '...oWkWnnnlo....', '...oWWWWWlso....',
       '....orrrrrro....', '.b.oWWWWrlso.b..', '..boWWWWrllsb...', '..oWWWkWWWlso...', '..oWWWWWWWlso...', '..oWWWkWWllso...', '..osWWWWllsso...',
       '...ossssssso....', '....ooooooo.....']
MAN2 = ['..b........b....', '...bb....bb.....'] + MAN[2:8] + ['...oWWWWrlso....', '.bboWWWWrllsbb..'] + MAN[10:]
def snowman(path):
    im = Image.new('RGBA', (32, 16))
    for f, rows in enumerate((MAN, MAN2)):
        for y, r in enumerate(rows):
            assert len(r) == 16, (f, y, len(r))
            for x, ch in enumerate(r): im.putpixel((f * 16 + x, y), SNOW[ch])
    im.save(path); print('escrito', path)
snowman('assets/images/fx/decoy-Sheet.png')

# La BOLSA de los power-ups (assets/images/ui/powerups/bag.png): el botón táctil del HUD de Flappy que abre la rueda
# (16x16 ×4, unos 10 px de arte como los objetos)
BAG = [
    '................', '................', '......kkkk......', '.....k.oo.k.....', '......kook.......'[:16],
    '....kkkkkkkk....', '...kyyyyyyyyk...', '...kyYyyyyyyk...', '...kyyyyyyyyk...', '...kyyyrryyyk...',
    '...kyyyrryyyk...', '...kyyyyyyyyk...', '....kkkkkkkk....', '................', '................', '................',
]
PAL['k'] = (110, 70, 30, 255)
PAL['y'] = (215, 160, 80, 255)
PAL['Y'] = (245, 205, 130, 255)
BAG[4] = '.....kkook......'
save(BAG, 'assets/images/ui/powerups/bag.png')
