# tools/levelgen/flappy_lib.py
# Lo común de los generadores de etapas FLAPPY (levels_flappy_test.py, levels_flappy_valle.py,
# levels_flappy_valle_boss.py): un nivel "flappy": true de 11 filas SIN SUELO (Plan 5d, el usuario tras jugar 0.5.179:
# mejor sin suelo, que los pilares salgan también desde abajo de la pantalla, como salen de arriba), PILARES (tile 59) de
# arriba abajo con su hueco (los de abajo llegan al borde de abajo del nivel), la meta al final y la cámara automática. Caer por
# el borde de abajo quita 1 y bota (src/player/PlayerFlight.lua). Lo que antes se apoyaba en el suelo va en un SOPORTE
# (tile 60 `mount`, hasta el borde: launcher()). Solo escribe el archivo que se le pide.
import json, math, os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
H = 11


def raw(tile_id):
    # el número que guarda la celda (src/world/tiles/TileCodec.lua): bits 0-3 = id % 16, bits 17-20 = id // 16
    return tile_id % 16 + (tile_id // 16) * 2 ** 17


AIR, FINISH, PILLAR, MOUNT = raw(0), raw(11), raw(59), raw(60)


SOLID = raw(1)


def build(width, gaps, solids=None, air=None, mounts=None, stubs=None):
    """gaps = [(columna, fila de arriba del hueco, alto del hueco), ...] (el pilar ocupa el resto de la columna, de la
    fila 1 a la H); solids = [(columna, fila), ...] bloques sólidos sueltos (el escondite de detrás de un muro agrietado,
    el suelo de un túnel); air = [(columna, fila), ...] casillas que quedan VACÍAS aunque sean de un pilar (un túnel);
    mounts = [(columna, fila de arriba), ...] SOPORTES (de esa fila al borde de abajo); stubs = [(columna, fila), ...]
    casillas de PILAR sueltas (los tocones de slalom()) → filas de tiles"""
    tiles = [[AIR] * width for _ in range(H)]
    for c, top, h in gaps:
        assert 1 <= c <= width - 6, c
        for r in range(1, H + 1):
            if not (top <= r < top + h):
                tiles[r - 1][c - 1] = PILLAR
    for c, r in air or []:
        tiles[r - 1][c - 1] = AIR
    for c, r in stubs or []:
        tiles[r - 1][c - 1] = PILLAR
    for r in range(1, H + 1):
        tiles[r - 1][width - 3] = FINISH
    for c, r in solids or []:
        tiles[r - 1][c - 1] = SOLID
    for c, top in mounts or []:
        for r in range(top, H + 1):
            assert tiles[r - 1][c - 1] == AIR, ('soporte encima de algo', c, r)
            tiles[r - 1][c - 1] = MOUNT
    return tiles


ZONE_MUSIC = {'swamp': 'flappy_pantano', 'desert': 'flappy_desierto', 'taiga': 'flappy_taiga', 'tundra': 'flappy_tundra', 'ocean': 'flappy_oceano'}           # fondo -> música de la zona (la del Valle, 'flappy')

ZONE_TIME = {'tundra': 'night'}                             # fondo -> hora de la zona (sin ella, de día)

def write(out, name, name_en, width, gaps, speed=200, music=None, entities=None, solids=None, arena=None,
          air=None, mounts=None, background=None, mud=False, stubs=None):
    """arena = lo que devuelve boss_arena(): la cámara automática se para en ella y el nivel lleva su zona de jefe;
    solids, air, mounts = los de build(); background = el fondo del nivel (un bioma de src/fx/Sky.lua, p. ej. 'valley');
    mud = LODO en el borde de abajo (src/world/systems/FlightMud.lua), 'sand', las arenas movedizas, 'snow', la nieve honda, 'ice', el mar helado (que congela), o 'sea', el mar con olas; music = su pista (sin ella, la de la zona de ese fondo)"""
    music = music or ZONE_MUSIC.get(background, 'flappy')
    lvl = {
        "name": name,
        "name_en": name_en,
        "width": width, "height": H,
        "playerStart": [4, 5],
        "tiles": build(width, gaps, solids, air, mounts, stubs),
        "entities": entities or [],
        "autoScroll": {"startCol": 1, "endCol": 0, "speed": speed, "width": 20, "margin": 0.6, "countdown": 0},
        "music": music,
        "flappy": True,
    }
    if arena:
        lvl["autoScroll"]["endCol"] = arena["endCol"]
        lvl["bossZones"] = [arena["zone"]]
        lvl["entities"] = lvl["entities"] + arena["entities"]
        gaps = gaps + arena["gaps"]
        lvl["tiles"] = build(width, gaps, solids, air, mounts, stubs)
    if mud:
        lvl["mud"] = mud                 # (True = lodo; 'sand' = arenas movedizas)
    if background:
        lvl["background"] = background
        if background in ZONE_TIME: lvl["time"], lvl["light"] = ZONE_TIME[background], 'none'      # (de noche, pero sin la luz ambiente: el monstruo es negro)
    with open(out, 'w') as f:
        f.write('{\n')
        keys = list(lvl.keys())
        for i, k in enumerate(keys):
            v = lvl[k]
            last = i == len(keys) - 1
            if k == 'entities' and v:
                f.write('  "entities": [\n')
                for j, e in enumerate(v):
                    f.write('    ' + json.dumps(e, ensure_ascii=False, separators=(',', ':')) + (',' if j < len(v) - 1 else '') + '\n')
                f.write('  ]' + ('' if last else ',') + '\n')
            elif k == 'tiles':
                f.write('  "tiles": [\n')
                for j, row in enumerate(v):
                    f.write('    [' + ','.join(map(str, row)) + ']' + (',' if j < len(v) - 1 else '') + '\n')
                f.write('  ]' + ('' if last else ',') + '\n')
            else:
                f.write('  ' + json.dumps(k) + ': ' + json.dumps(v, ensure_ascii=False, separators=(',', ':')) + ('' if last else ',') + '\n')
        f.write('}\n')
    print('escrito', out, len(gaps), 'pilares', len(lvl["entities"]), 'entidades')


def ent(kind, col, row, **props):
    return {"type": kind, "col": col, "row": row, "props": props}


def at_gaps(kind, gaps, idx, **props):
    """Una entidad `kind` en el CENTRO del hueco de cada pilar de `idx` (índices de gaps): cargas y comida en la ruta"""
    out = []
    for i in idx:
        c, top, h = gaps[i]
        out.append(ent(kind, c, top + (h - 1) // 2, **props))
    return out


def launcher(col, row, **props):
    """Un LANZARREDES en (col, row) sobre su SOPORTE (de la fila row + 1 al borde de abajo: las etapas no tienen suelo)
    → entidad, soporte para build(mounts=...)"""
    return ent('netlauncher', col, row, **props), (col, row + 1)


def cubby(wc, inside, min_charge=2, **props):
    """Un ESCONDITE arriba del todo: un muro agrietado en (wc, filas 1-2) que pide `min_charge` y, detrás, la casilla
    (wc + 1, 1) con `inside` (una entidad: 'flapcharge', 'cage'... con sus props) encerrada por bloques sólidos debajo y a
    su derecha (solo se llega rompiendo el muro; flappy_campaign `zonas` lo comprueba) → entidades, bloques sólidos"""
    ents = [ent('crackwall', wc, 2, minCharge=min_charge, rows=2), ent(inside, wc + 1, 1, **props)]
    return ents, [(wc + 1, 2), (wc + 2, 1), (wc + 2, 2)]


def corridor(c0, tops, h):
    """Un PASILLO: columnas de pilar SEGUIDAS desde c0, una por cada fila de arriba de `tops`, todas con un hueco de `h`
    filas (la ruta tiene que seguir la curva sin salirse; cambiar como mucho 1 fila por columna) → gaps de build()"""
    for a, b in zip(tops, tops[1:]):
        assert abs(a - b) <= 1, ('pasillo con un escalón de más de 1 fila', c0, tops)
    return [(c0 + i, top, h) for i, top in enumerate(tops)]


def ledge(c0, c1, gaps, row):
    """Una CORNISA: un suelo de bloques sólidos en la fila `row` de c0 a c1 que parte la pantalla en dos rutas. La de
    ABAJO es la de los huecos (han de empezar en row + 2 o más abajo: el pilar que queda debajo de la cornisa cuelga de
    ella); la de ARRIBA, filas 1 a row - 1, es una ruta opcional. VOLABLE solo con row >= 5 (4 filas libres, 256 px): el
    monstruo (caja de fuera 75 px, de su centro 27 arriba y 48 abajo) no puede tocar la piedra (posarse quita 1) y un
    aleteo sube 75 px (FLY_FLAP 450, FLY_GRAVITY 1350) → su centro tiene 181 px (con estalactitas de una fila, 130); con
    row = 4 y estalactitas quedaban 66 px, menos que un aleteo: imposible (el usuario, 2026-11-11) (sin muro: se entra por arriba antes de c0; los pilares
    de dentro pierden esas filas, salvo los huecos que empiecen en la fila 2 —una estalactita de una fila—). El piloto de
    flappy_flight no toma la de arriba (sus huecos tocan un bloque). → bloques sólidos, casillas vacías"""
    for c, top, h in gaps:
        assert not (c0 <= c <= c1) or top >= row + 2 or top == 2, ('hueco bajo la cornisa demasiado alto', c, top)
    solids = [(c, row) for c in range(c0, c1 + 1)]
    air = [(c, r) for c, top, _ in gaps if c0 <= c <= c1 and top != 2 for r in range(1, row)]
    return solids, air


def tunnel(c0, c1, gaps, min_charge=2, floor=3):
    """Un ATAJO arriba: un túnel de las filas 1 a floor - 1 de la columna c0 + 1 a la c1, con un muro agrietado en c0 (pide
    `min_charge`, tan alto como el túnel) y un suelo de bloques sólidos en la fila `floor` de c0 a c1; los pilares de
    dentro pierden esas filas. Por debajo sigue la ruta de los huecos (que han de empezar en la fila floor + 2 o más
    abajo: el pilar de debajo cuelga del suelo); el suelo para las redes de los lanzarredes de debajo. Para que se pueda
    VOLAR dentro hacen falta 4 filas (floor = 5): ver `ledge`. → entidades, bloques sólidos, casillas vacías"""
    for c, top, h in gaps:
        assert not (c0 <= c <= c1) or top >= floor + 2, ('hueco bajo el túnel demasiado alto', c, top)
    ents = [ent('crackwall', c0, floor - 1, minCharge=min_charge, rows=floor - 1)]
    solids = [(c, floor) for c in range(c0, c1 + 1)]
    air = [(c, r) for c, _, _ in gaps if c0 < c <= c1 for r in range(1, floor)]
    return ents, solids, air


def slalom(c0, c1, floor, step=4, first='floor'):
    """Los OBSTÁCULOS de una ruta opcional de 4 filas sobre la piedra (una cornisa o un túnel con la piedra en `floor`):
    TOCONES de pilar de UNA fila, cada `step` columnas de c0 a c1, alternos: uno de abajo (fila floor - 1, sobre la
    piedra) y uno de arriba (fila 1, colgado del techo). Con uno de abajo, el centro del monstruo tiene de 27 a 157 px; con
    uno de arriba, de 78 a 208: lo común (79 px) es justo un aleteo (75), así que hay que subir y bajar en cada tocón.
    Regla (el usuario, 2026-12-21: en el Pantano 2 la galería de la jaula era mucho más fácil que la ruta de abajo): la
    ruta del PREMIO nunca es más fácil que la principal — flappy_campaign `premios` cuenta los obstáculos de las dos.
    Lo que se ponga dentro, en las filas 2 y 3 (siempre libres). → casillas de pilar para build(stubs=...)"""
    out, low = [], first == 'floor'
    for c in range(c0, c1 + 1, step):
        out.append((c, floor - 1 if low else 1))
        low = not low
    return out


def mote_arc(ga, gb, peak):
    """Un ARCO de MOTAS (25 puntos cada una) entre dos pilares seguidos `ga` y `gb` (huecos de build()): sale del centro del
    primero, se va hasta la fila `peak` (arriba del todo o junto al borde de abajo) y vuelve al centro del segundo: hay que
    DESVIARSE a por ellas y llegar a tiempo al hueco siguiente. Como mucho 6 (en el centro). → entidades"""
    ra, rb = (g[1] + (g[2] - 1) / 2 for g in (ga, gb))
    cols = list(range(ga[0] + 1, gb[0]))
    while len(cols) > 6:
        cols.pop() if len(cols) % 2 else cols.pop(0)
    span, out = gb[0] - ga[0], []
    for c in cols:
        t = (c - ga[0]) / span
        base = ra + (rb - ra) * t
        k = math.sin(math.pi * t) ** 2         # (suave a la salida y a la llegada: da tiempo a caer y a volver)
        out.append(ent('mote', c, max(1, min(H, int(base + (peak - base) * k + 0.5)))))
    for a, b in zip(out, out[1:]):
        assert abs(a['row'] - b['row']) <= 3, ('arco de motas demasiado empinado', a, b)
    return out


def boss_arena(col, boss, w=20, music=None, boss_at=(15, 5), stubs=()):
    """La ARENA del jefe de una etapa Flappy: una zona de jefe de `w` columnas (una pantalla, toda la altura) que empieza en
    la columna `col`, con el jefe `boss` en (col + boss_at[0], boss_at[1]); la cámara automática se PARA justo en ella
    (endCol = su última columna: la ventana queda encima de la zona, AutoScroll 'stop' y la zona se queda la cámara).
    `stubs` = pilares cortos de dentro (paran la red y la bomba del Redcóptero, enemySolid: sirven para cubrirse), como huecos de build() [(columna relativa, fila de arriba, alto)].
    La música, si no se dice otra: la SUYA, `<jefe>_boss` ('tuffi' es solo del jefe FINAL de la campaña).
    Vencido el jefe, la zona se abre y se sigue volando a la meta (la de build(), al final del nivel). → dict para write()"""
    music = music or boss + '_boss'
    return {
        "zone": {"id": 1, "col": col, "row": 1, "w": w, "h": H, "music": music},
        "endCol": col + w - 1,
        "entities": [ent(boss, col + boss_at[0], boss_at[1])],
        "gaps": [(col + c, top, h) for c, top, h in stubs],
    }


class Course:
    """Una etapa por TRAMOS: un cursor de columna que avanza; cada tramo añade sus huecos, entidades y bloques"""

    def __init__(self, start=22, background='valley', mud=False):
        self.c = start
        self.background, self.mud = background, mud
        self.gaps, self.ents, self.solids, self.air, self.mounts, self.stubs = [], [], [], [], [], []
        self.cages = []                       # (entidad, índice heredado o None)
        self.arcs = []                        # motas: SIEMPRE al final de la lista (las partidas guardan el índice de cada jaula)

    def skip(self, n):
        self.c += n

    def pillars(self, step, spec):
        """spec = [(fila de arriba del hueco, alto), ...]: un pilar cada `step` columnas desde el cursor → los huecos"""
        g = []
        for top, h in spec:
            g.append((self.c, top, h))
            self.c += step
        self.gaps += g
        return g

    def at(self, cols_spec):
        """pilares sueltos en columnas dadas: [(columna, fila de arriba, alto), ...] (el cursor queda en la última)"""
        self.gaps += cols_spec
        self.c = max(self.c, cols_spec[-1][0])
        return cols_spec

    def corridor(self, tops, h, after=6):
        g = corridor(self.c, tops, h)
        self.gaps += g
        self.c += len(tops) - 1 + after
        return g

    def put(self, kind, col, row, **props):
        self.ents.append(ent(kind, col, row, **props))

    def mid(self, kind, gap, dy=0, **props):
        """una entidad en el centro del hueco `gap` (dy filas más abajo)"""
        c, top, h = gap
        self.put(kind, c, top + (h - 1) // 2 + dy, **props)

    def cage(self, col, row, min_charge, gift, legacy=None):     # (gift: 'none' salvo UNA por etapa, la que más carga pide)
        self.cages.append((ent('cage', col, row, minCharge=min_charge, gift=gift), legacy))

    def motes(self, ga, gb, peak):
        self.arcs += mote_arc(ga, gb, peak)

    def launcher(self, col, row=9):
        e, m = launcher(col, row)
        self.ents.append(e)
        self.mounts.append(m)

    def slalom(self, c0, c1, floor=5, **kw):
        self.stubs += slalom(c0, c1, floor, **kw)

    # ── El Pantano (docs/design/flappy-zone-2-swamp.md) ──
    def vent(self, col, **props):
        self.put('gasvent', col, H, **props)

    def vine(self, col, rows, **props):
        self.put('vine', col, 1, rows=rows, **props)

    def lamp(self, col, row, **props):
        self.put('sparklamp', col, row, **props)

    def rotten(self, col, row, rows):
        """un TRONCO PODRIDO (solo lo abre una explosión), de `rows` filas hacia arriba desde `row`"""
        self.put('crackwall', col, row, breakBy='blast', rows=rows)

    # ── El Desierto (docs/design/flappy-zone-3-desert.md) ──
    def curtain(self, col, cols=2, row=1, rows=H, **props):
        """una CORTINA de arena de `cols` columnas desde (col, row)"""
        self.put('sandfall', col, row, cols=cols, rows=rows, **props)

    def fake(self, col, row=1, rows=H):
        """un trozo de columna FALSA (espejismo) de `rows` filas; entera por defecto"""
        self.put('mirage', col, row, look='pillar', rows=rows)

    def plug(self, gap):
        """tapa con un espejismo el hueco de verdad `gap`: la columna parece entera"""
        self.fake(*gap)

    def lie(self, col, row):
        """una carga FALSA"""
        self.put('mirage', col, row, look='charge')

    def storm(self, c0, c1, to='right', **props):
        """una TORMENTA de c0 a c1, toda la altura, que sopla hacia `to` (una dirección o varias: al azar entre ellas)"""
        dirs = [to] if isinstance(to, str) else to
        self.put('sandstorm', c0, 1, corner={'col': c1, 'row': H}, **{'dir_' + d: d in dirs for d in ('right', 'left', 'up', 'down')}, **props)

    # ── La Tundra (docs/design/flappy-zone-5-tundra.md; que todo toque su pilar lo mira flappy_campaign `tundra`) ──
    def spurt(self, kind, gap, where, n=2, **props):
        """un PINCHO ('icespike') o un CHORRO de frío ('frostjet') de `n` casillas en el pilar de `gap`: 'up' cuelga de la boca de arriba,
        'down' sale de la de abajo, y un número = la fila de la cara de delante por la que sale (con `back=True`, de la de detrás)"""
        c, top, h = gap
        back = props.pop('back', False)
        if where == 'up':
            self.put(kind, c, top, side='down', len=n, **props)
        elif where == 'down':
            self.put(kind, c, top + h - 1, side='up', len=n, **props)
        else:
            assert where < top or where >= top + h, ('la cara no tiene pilar en esa fila', gap, where)
            self.put(kind, c + 1 if back else c - 1, where, side='right' if back else 'left', len=n, **props)

    def spike(self, gap, where, n=2, **props):
        self.spurt('icespike', gap, where, n, **props)

    def jet(self, gap, where, n=3, **props):
        self.spurt('frostjet', gap, where, n, **props)

    def blizzard(self, c0, c1, to='left', **props):
        """una VENTISCA CIEGA de c0 a c1, toda la altura (`hail` = con granizo, uno cada tantos s)"""
        dirs = [to] if isinstance(to, str) else to
        self.put('whiteout', c0, 1, corner={'col': c1, 'row': H}, **{'dir_' + d: d in dirs for d in ('right', 'left', 'up', 'down')}, **props)

    def light(self, col, row=1, **props):
        """un FOCO colgado del techo (fila 1) o de la piedra que hay encima"""
        self.put('searchlight', col, row, mount='up', **props)

    # ── El Océano (docs/design/flappy-zone-6-ocean.md) ──
    def tide(self, c0, c1, rows=2, **props):
        """una MAREA de c0 a c1: el mar sube `rows` casillas y baja, a la vez en todo el tramo"""
        self._swell('tide', c0, c1, rows, props)

    def _swell(self, how, c0, c1, rows, props):
        self.put('swell', c0, H, corner={'col': c1, 'row': H}, rows=rows, **props)
        self.ents[-1]['props']['kind'] = how

    def rollers(self, c0, c1, rows=2, **props):
        """OLAS de c0 a c1: lomas de `rows` casillas que vienen de frente"""
        self._swell('roll', c0, c1, rows, props)

    def fish(self, col, up=5, span=-2, **props):
        """un PEZ SALTARÍN que sale en `col`"""
        self.put('leapfish', col, H, len=up, span=span, **props)

    def spout(self, col, to=-3, up=11, **props):
        """una TROMBA que sale en `col` y se pasea `to` casillas"""
        self.put('waterspout', col, H, range=to, len=up, **props)

    def boat(self, col, gun='aim', **props):
        """un BARCO CAÑONERO en `col` ('aim' | 'fan' | 'lob')"""
        self.put('gunboat', col, H, gun=gun, **props)

    def spray(self, c0, c1, to='left', **props):
        """la ESPUMA ciega de c0 a c1: la ventisca de la Tundra con agua (`hail` = con tablones)"""
        self.blizzard(c0, c1, to, look='spray', **props)

    # ── La Taiga (docs/design/flappy-zone-4-taiga.md; que todo toque su tronco lo mira flappy_campaign `taiga`) ──
    def branch(self, gap, row, side='right', **props):
        """una RAMA nevada en la fila `row` del tronco de `gap`: delante de él, o detrás con side='left'"""
        assert row < gap[1] or row >= gap[1] + gap[2], ('la rama no toca el tronco', gap, row)
        self.put('snowbranch', gap[0] - 2 if side == 'right' else gap[0] + 1, row, side=side, **props)

    def resin(self, gap, up=0, down=0):
        """RESINA en la cara de delante del tronco de `gap`: `up` casillas justo encima del hueco y `down` justo debajo"""
        c, top, h = gap
        if up:
            self.put('resin', c - 1, top - up, rows=up, side='right')
        if down:
            self.put('resin', c - 1, top + h, rows=down, side='right')

    def drip(self, gap, up=0, down=0):
        """GOTERONES dentro del hueco de `gap`: `up` casillas que cuelgan de su boca de arriba, `down` que suben de la de abajo"""
        c, top, h = gap
        assert h - up - down >= 3, ('el goterón deja menos de 3 filas', gap, up, down)
        if up:
            self.put('resin', c, top, rows=up, side='up')
        if down:
            self.put('resin', c, top + h - down, rows=down, side='down')

    def log(self, col, row=1, **props):
        """una RAMPA de troncos (2 columnas) colgada del techo o, con `row`, de la piedra de encima"""
        self.put('logchute', col, row, **props)

    def saw(self, col, row, tiles, axis='v', **props):
        """una SIERRA en un raíl de `tiles` casillas desde (col, row)"""
        self.put('sawblade', col, row, axis=axis, tiles=tiles, **props)

    def gates(self, width):
        """una REJA DE SALIDA al final de cada ruta partida que lleva una jaula (el usuario, 2026-12-23: por el camino fácil se
        llegaba detrás de la jaula y se abría desde fuera): en la última columna de la piedra, de ella al borde"""
        solid, out = set(self.solids), {}
        tiles = build(width, self.gaps, self.solids, self.air, self.mounts, self.stubs)
        for e, _ in self.cages:
            for r in range(3, H):
                if (e['col'], r) not in solid or not (r <= 5 and e['row'] < r or r >= 7 and e['row'] > r):
                    continue
                c0 = c1 = e['col']
                while (c0 - 1, r) in solid: c0 -= 1
                while (c1 + 1, r) in solid: c1 += 1
                if c1 - c0 < 8:                              # (un escondite de cubby(): ya está cerrado)
                    continue
                rows = range(1, r) if e['row'] < r else range(r + 1, H + 1)
                assert e['col'] < c1 and all(tiles[k - 1][c1 - 1] == AIR for k in rows), ('no cabe la reja', c1, r)
                out[c1, rows[-1]] = ent('exitgate', c1, rows[-1], rows=len(rows))
        return [out[k] for k in sorted(out)]

    def entities(self):
        """la lista final: las jaulas heredadas en su índice de siempre (1 = el primero), lo demás en orden"""
        rest = list(self.ents)
        fixed = {idx: e for e, idx in self.cages if idx}
        new = [e for e, idx in self.cages if not idx]
        out = []
        n = len(rest) + len(fixed)
        for i in range(1, n + 1):
            if i in fixed:
                out.append(fixed[i])
            else:
                assert rest, ('no hay entidades bastantes para poner la jaula heredada en su índice', i)
                out.append(rest.pop(0))
        return out + new

    def write(self, name, title, title_en, speed):
        cols = [g[0] for g in self.gaps]
        assert len(cols) == len(set(cols)), ('dos huecos en la misma columna', sorted(c for c in cols if cols.count(c) > 1))
        width = max(cols) + 14
        ents = self.entities() + self.gates(width) + self.arcs       # (las rejas, detrás de las jaulas: sus índices no cambian)
        write(os.path.join(ROOT, 'assets', 'levels', name + '.json'), title, title_en, width, self.gaps, speed=speed, entities=ents,
                         solids=self.solids, air=self.air, mounts=self.mounts, background=self.background, mud=self.mud, stubs=self.stubs)
        kinds = {}
        for e in ents:
            kinds[e['type']] = kinds.get(e['type'], 0) + 1
        hs = [h for _, top, h in self.gaps if top != 2 or h < 10]
        print('  %s: %d columnas, ~%.0f s a %d px/s, huecos de %d-%d, %s' % (
            name, width, (width - 20) * 64 / speed, speed, min(hs), max(hs),
            ', '.join('%s %d' % kv for kv in sorted(kinds.items()))))
