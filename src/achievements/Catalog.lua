-- src/achievements/Catalog.lua
-- LA LISTA DE LOGROS (docs/gameplay/achievements.md; el diseño aprobado por el usuario, 2026-12-26:
-- docs/design/achievements.md). Solo datos: un logro = una línea aquí, sus textos (`ach.<id>.name` / `.desc` en
-- translations.csv) y su icono (assets/images/ui/achievements/<id>.png, tools/art/ui/make_achievements.py).
-- Los ids se guardan en achievements.dat (y un día en Google Play): NUNCA se renombran.
--
-- Cada fila: { id, puntos, tipo, ... } dentro de su sección:
--   tipo 'P' progreso: se mira al TERMINAR un nivel. `check` (y `arg`): su condición en src/achievements/Checks.lua
--        'D' hazaña:   se gana en el acto
--        'N' cuenta:   `goal` y `key` (un contador) o `set` (cosas distintas)
--   mode   'adventure' | 'flappy' | 'online' | 'both' (Aventura y Flappy); sin él, el de su sección
--   hidden secreto: en la pantalla sale "???" hasta ganarlo
--   step   en qué paso se construye (sin él: P = 1, Online = 3, las demás = 2). Un logro de un paso posterior a STEP no
--          existe para nadie: ni en la lista ni en los totales
--   playId su id en Google Play (cuando toque: src/achievements/Platform.lua)
-- Catalog.ALL: todos. Catalog.LIST: los construidos, en el orden de la pantalla. Catalog.build() la rehace.
local Catalog = {}

Catalog.STEP = 1
Catalog.SECTIONS = { 'story', 'bosses', 'secrets', 'flappy', 'online', 'combat', 'jokes' }

local MODE = { story = 'adventure', bosses = 'adventure', secrets = 'adventure', flappy = 'flappy', online = 'online',
               combat = 'adventure', jokes = 'both' }

local ROWS = {
    story = {
        { 'tutorial',          5, 'P', check = 'tutorial' },
        { 'isla_pradera',     10, 'P', check = 'world', arg = 'pradera' },
        { 'isla_costa',       10, 'P', check = 'world', arg = 'costa' },
        { 'isla_jungla',      10, 'P', check = 'world', arg = 'jungla' },
        { 'isla_fortaleza',   10, 'P', check = 'world', arg = 'fortaleza' },
        { 'isla_nieve',       10, 'P', check = 'world', arg = 'nieve' },
        { 'isla_costa_helada', 10, 'P', check = 'world', arg = 'costa_helada' },
        { 'isla_cuevas',      10, 'P', check = 'world', arg = 'cuevas' },
        { 'isla_estelar',     10, 'P', check = 'world', arg = 'estelar' },
        { 'isla_final',       10, 'P', check = 'world', arg = 'final' },
        { 'fin_easy',         10, 'P', check = 'story', arg = 'easy' },
        { 'fin_normal',       10, 'P', check = 'story', arg = 'normal' },
        { 'fin_hard',         20, 'P', check = 'story', arg = 'hard' },
        { 'fin_extreme',      30, 'P', check = 'story', arg = 'extreme' },
        { 'fin_xtra',         50, 'P', check = 'story', arg = 'xtra' },
        { 'diez_s',           15, 'P', check = 'grades', arg = 10 },
        { 'isla_nota',        15, 'P', check = 'average' },
        { 'sin_rasguno',      10, 'P', check = 'clean', arg = 'plain' },
        { 'todas_estrellas',  10, 'P', check = 'all', arg = 'stars' },
        { 'por_los_pelos',    10, 'P', check = 'thread' },
        { 'a_ciegas',         15, 'P', check = 'blind' },
        { 'sin_rival',        10, 'P', check = 'rival', arg = 2 },
    },
    bosses = {
        { 'jefe_megagummy',       10, 'P', check = 'level', arg = 'reino_gummy' },
        { 'jefe_giantpuffer',     10, 'P', check = 'level', arg = 'cala_resaca' },
        { 'jefe_giantbeetle',     10, 'P', check = 'level', arg = 'templo_escarabajo' },
        { 'jefe_miniboss1',       10, 'P', check = 'level', arg = 'fortaleza_malvada' },
        { 'jefe_snowboss',        10, 'P', check = 'level', arg = 'lago_helado' },
        { 'jefe_megacrabby_ice',  10, 'P', check = 'level', arg = 'glaciar_cangrejo' },
        { 'jefe_gianthopper',     10, 'P', check = 'level', arg = 'gruta_del_farol' },
        { 'jefe_orrery',          10, 'P', check = 'level', arg = 'santuario_del_compas' },
        { 'jefe_mirror',          15, 'P', check = 'level', arg = 'ruta_del_espejo' },
        { 'jefe_megacrabby',      10, 'P', check = 'level', arg = 'guarida_cangrejo_rey', hidden = true },
        { 'jefe_carnqueen',       10, 'P', check = 'level', arg = 'jardin_de_la_reina', hidden = true },
        { 'jefe_tifon',           10, 'P', check = 'level', arg = 'tejados_del_tifon', hidden = true },
        { 'jefe_megagloomy',      10, 'P', check = 'level', arg = 'gruta_lugubre', hidden = true },
        { 'jefe_giantscorpion',   10, 'P', check = 'level', arg = 'nido_del_escorpion', hidden = true },
        { 'jefe_groovecrab',      15, 'P', check = 'level', arg = 'isla_del_groove', hidden = true },
        { 'jefe_crabmashup',      20, 'P', check = 'level', arg = 'mashup_cangrejos', hidden = true },
        { 'jefe_mirror_hero',     15, 'P', check = 'level', arg = 'mente_espejo', hidden = true },
        { 'jefe_netcopter',       10, 'P', mode = 'flappy', check = 'level', arg = 'valle_redcoptero' },
        { 'jefe_swampsucker',     10, 'P', mode = 'flappy', check = 'level', arg = 'pantano_chupacienagas' },
        { 'jefe_sandblaster',     10, 'P', mode = 'flappy', check = 'level', arg = 'desierto_sopladunas' },
        { 'jefe_pinechopper',     10, 'P', mode = 'flappy', check = 'level', arg = 'taiga_talapinos' },
        { 'jefe_icebreaker',      10, 'P', mode = 'flappy', check = 'level', arg = 'tundra_rompehielos' },
        { 'jefe_armatoste',       15, 'P', mode = 'flappy', check = 'level', arg = 'oceano_armatoste' },
        { 'jefe_intocable',       20, 'P', mode = 'both', check = 'clean', arg = 'boss' },
        { 'jefe_furia',           20, 'P', check = 'bossOn', arg = 'xtra' },
        { 'duelo_ritmo',          15, 'D', hidden = true },
    },
    secrets = {
        { 'salida_1',           10, 'P', check = 'exits', arg = 1 },
        { 'salida_todas',       30, 'P', check = 'exits', arg = 13 },
        { 'puzle_pradera',      10, 'P', check = 'picture', arg = 'pradera' },
        { 'puzle_costa',        10, 'P', check = 'picture', arg = 'costa' },
        { 'puzle_jungla',       10, 'P', check = 'picture', arg = 'jungla' },
        { 'puzle_fortaleza',    10, 'P', check = 'picture', arg = 'fortaleza' },
        { 'puzle_nieve',        10, 'P', check = 'picture', arg = 'nieve' },
        { 'puzle_costa_helada', 10, 'P', check = 'picture', arg = 'costa_helada' },
        { 'puzle_cuevas',       10, 'P', check = 'picture', arg = 'cuevas' },
        { 'puzle_estelar',      10, 'P', check = 'picture', arg = 'estelar' },
        { 'puzle_a_la_primera', 15, 'P', check = 'firstTry' },
        { 'coleccion',          30, 'P', check = 'museum' },
    },
    flappy = {
        { 'vuelo_easy',        10, 'P', check = 'flight', arg = 'easy' },
        { 'vuelo_normal',      15, 'P', check = 'flight', arg = 'normal' },
        { 'vuelo_hard',        30, 'P', check = 'flight', arg = 'hard' },
        { 'zona_valle',        10, 'P', check = 'zone', arg = 'valle' },
        { 'zona_pantano',      10, 'P', check = 'zone', arg = 'pantano' },
        { 'zona_desierto',     10, 'P', check = 'zone', arg = 'desierto' },
        { 'zona_taiga',        10, 'P', check = 'zone', arg = 'taiga' },
        { 'zona_tundra',       10, 'P', check = 'zone', arg = 'tundra' },
        { 'zona_oceano',       10, 'P', check = 'zone', arg = 'oceano' },
        { 'primera_jaula',      5, 'P', check = 'cage' },
        { 'vuelo_limpio',      10, 'P', check = 'clean' },
        { 'todas_motas',       10, 'P', check = 'all', arg = 'motes' },
        { 'zona_nota',         15, 'P', check = 'average' },
        { 'carga_plena',        5, 'D' },
        { 'raqueta',           10, 'D' },
        { 'catalogo',          20, 'N', goal = 16, set = 'powerups' },
        { 'segundo_cliente',    5, 'D' },
        { 'solo_aqui',         15, 'N', goal = 6, set = 'specials' },
        { 'historia_mercader', 10, 'N', goal = 10, set = 'chapters' },
    },
    online = {
        { 'online_1',      5, 'D' },
        { 'gana_hunt',    10, 'D' },
        { 'gana_race',    10, 'D' },
        { 'gana_koth',    10, 'D' },
        { 'gana_flight',  10, 'D' },
        { 'gana_last',    10, 'D' },
        { 'gana_crown',   10, 'D' },
        { 'todos_modos',  20, 'N', goal = 6, set = 'modes' },
        { 'coop_jefe',    10, 'D' },
        { 'diario_1',      5, 'D' },
        { 'diario_7',     15, 'N', goal = 7, set = 'daily' },
        { 'roba_corona',  10, 'N', goal = 10, key = 'crowns' },
        { 'empujon',       5, 'D' },
    },
    combat = {
        { 'pisotones_100',      10, 'N', goal = 100, key = 'stomps' },
        { 'vencidos_1000',      20, 'N', goal = 1000, key = 'kills' },
        { 'bomba',               5, 'D' },
        { 'bomba_doble',        10, 'D' },
        { 'caja_trueno',        10, 'D' },
        { 'planta_come',        10, 'D' },
        { 'planta_bomba',       10, 'D' },
        { 'planta_escape',       5, 'D' },
        { 'rodillo_strike',     10, 'D' },
        { 'escarabajo_lanzado', 10, 'D' },
        { 'bola_nieve',          5, 'D' },
        { 'racha',              10, 'D' },
        { 'a_la_lava',          10, 'D' },
        { 'a_los_pinchos',      10, 'D' },
        { 'sin_suelo',          10, 'D' },
        { 'ladron',             10, 'D' },
        { 'traca',              10, 'D' },
        { 'todos_gummies',      10, 'N', goal = 7, set = 'gummies' },
        { 'todos_crabbies',     10, 'N', goal = 8, set = 'crabbies' },
    },
    jokes = {
        { 'causas',           10, 'N', goal = 6, set = 'causes' },
        { 'muertes_100',      10, 'N', goal = 100, key = 'deaths' },
        { 'techo',             5, 'D', mode = 'adventure' },
        { 'pinguino',         10, 'D', mode = 'adventure' },
        { 'aire',             10, 'D', mode = 'adventure' },
        { 'sombrero',         10, 'D', mode = 'adventure' },
        { 'terco',            10, 'P', check = 'stubborn', arg = 10 },
        { 'perdon_gummy',      5, 'N', mode = 'adventure', goal = 25, key = 'gummies_lost' },
        { 'creditos',         10, 'D', mode = 'adventure' },
        { 'claudio',           5, 'D', mode = 'adventure', hidden = true },
        { 'checkpoint',        5, 'D', mode = 'adventure', hidden = true },
        { 'tan_cerca',         5, 'D', mode = 'adventure', hidden = true },
        { 'drama',             5, 'P', check = 'drama', arg = 25, hidden = true },
        { 'fuego_amigo',       5, 'D', mode = 'adventure', hidden = true },
        { 'boing',             5, 'D', mode = 'adventure', hidden = true },
        { 'quieto',            5, 'D', mode = 'adventure', hidden = true },
        { 'director_tecnico',  5, 'D', hidden = true },
        { 'tostadora',         5, 'D', mode = 'adventure', hidden = true },
        { 'madrugada',         5, 'D', hidden = true },
        { 'no_cuenta',         5, 'N', goal = 10, key = 'opened', hidden = true },
        { 'platino',          50, 'P', step = 3 },
    },
}

Catalog.ALL = {}
for _, section in ipairs(Catalog.SECTIONS) do
    for _, r in ipairs(ROWS[section]) do
        r.id, r.points, r.kind, r.section = r[1], r[2], r[3], section
        r.mode = r.mode or MODE[section]
        r.step = r.step or (r.kind == 'P' and 1) or (section == 'online' and 3) or 2
        Catalog.ALL[#Catalog.ALL + 1] = r
    end
end

local byId = {}
function Catalog.build()
    Catalog.LIST, byId = {}, {}
    for _, r in ipairs(Catalog.ALL) do
        if r.step <= Catalog.STEP then Catalog.LIST[#Catalog.LIST + 1] = r; byId[r.id] = r end
    end
end
Catalog.build()

function Catalog.get(id) return byId[id] end

-- cuántos hay y cuántos puntos suman
function Catalog.total()
    local pts = 0
    for _, r in ipairs(Catalog.LIST) do pts = pts + r.points end
    return #Catalog.LIST, pts
end

function Catalog.icon(row) return 'assets/images/ui/achievements/' .. row.id .. '.png' end

return Catalog
