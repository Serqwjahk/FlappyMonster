-- src/story/Save.lua
-- PARTIDAS del modo historia: 3 huecos, cada uno una aventura con su dificultad, sus vidas y lo
-- que lleva superado. En la carpeta de guardado de LÖVE: story1.sav, story2.sav, story3.sav y
-- story.sav (lo GLOBAL: dificultades desbloqueadas). OJO: nunca nombres .lua del juego (ver
-- src/core/Settings.lua: la carpeta de guardado tapa los módulos).
-- El archivo es una tabla de Lua (`return { ... }`) que se carga sin entorno: no puede ejecutar nada.
local Save = { SLOTS = 3, VERSION = 5 }

-- Los MUNDOS de cada versión de las partidas (Worlds.LIST por sus ids, en orden). La partida guarda el mundo por su
-- POSICIÓN: al cargar una de una versión anterior se traduce a la lista de hoy, y lo que la partida YA TENÍA ABIERTO
-- sigue abierto aunque delante haya un mundo nuevo o un jefe que antes no estaba (el usuario, 0.5.99: "mantener su
-- progreso, la jungla abierta"). Cada mundo, con el JEFE que lo cerraba en esa versión (`{ id, jefe }`): el de después
-- estaba abierto si ese jefe estaba vencido. Para añadir o partir mundos: VERSION + 1 y su lista aquí.
Save.WORLDS = {
    [1] = { { 'pradera', 'reino_gummy' }, { 'costa', 'cala_resaca' }, { 'fortaleza', 'fortaleza_malvada' },
            { 'nieve', 'glaciar_cangrejo' }, { 'cuevas', 'gruta_del_farol' }, { 'final', 'ruta_del_espejo' } },
    [2] = { { 'pradera', 'reino_gummy' }, { 'costa', 'cala_resaca' }, { 'jungla', 'templo_escarabajo' },        -- (0.5.99: la jungla)
            { 'fortaleza', 'fortaleza_malvada' }, { 'nieve', 'glaciar_cangrejo' }, { 'cuevas', 'gruta_del_farol' },
            { 'final', 'ruta_del_espejo' } },
    [3] = { { 'pradera', 'reino_gummy' }, { 'costa', 'cala_resaca' }, { 'jungla', 'templo_escarabajo' },        -- (0.5.100: la isla
            { 'fortaleza', 'fortaleza_malvada' }, { 'nieve', 'lago_helado' }, { 'costa_helada', 'glaciar_cangrejo' }, --  helada, partida
            { 'cuevas', 'gruta_del_farol' }, { 'final', 'ruta_del_espejo' } },                                         --  en dos)
    [4] = { { 'pradera', 'reino_gummy' }, { 'costa', 'cala_resaca' }, { 'jungla', 'templo_escarabajo' },        -- (los secretos:
            { 'fortaleza', 'fortaleza_malvada' }, { 'nieve', 'lago_helado' }, { 'costa_helada', 'glaciar_cangrejo' }, --  los mismos
            { 'cuevas', 'gruta_del_farol' }, { 'final', 'ruta_del_espejo' } },                                         --  mundos)
    [5] = { { 'pradera', 'reino_gummy' }, { 'costa', 'cala_resaca' }, { 'jungla', 'templo_escarabajo' },        -- (2026-12-18: la
            { 'fortaleza', 'fortaleza_malvada' }, { 'nieve', 'lago_helado' }, { 'costa_helada', 'glaciar_cangrejo' }, --  Isla Estelar,
            { 'cuevas', 'gruta_del_farol' }, { 'estelar', 'santuario_del_compas' }, { 'final', 'ruta_del_espejo' } }, --  antes del Volcán)
}

-- Lo que cambia AL LLEGAR a una versión, aparte de los mundos (Save.migrate lo aplica en orden):
--   4 (los secretos: salidas secretas, coleccionables): `collect` y `found` empiezan vacíos y los niveles a los que
--     lleva una salida secreta (Worlds `secrets` con `exit`) dejan de estar superados — una partida que ya los jugó
--     fuera de la historia (o cuando el Mega Crabby era el jefe de la Costa) no se lleva nada: hay que encontrar la
--     salida y vencer al jefe en su guarida para ganar su astilla
Save.UPGRADE = {
    [4] = function(d)
        d.collect, d.found = {}, {}
        for _, e in ipairs(require('src/story/Worlds').allSecrets()) do
            if e.exit then d.done[e.level] = nil end
        end
    end,
}

-- Los niveles REHECHOS (rework general, docs/design/level-rework-2026-12.md): [id] = su revisión. Las vidas extra
-- cogidas se guardan por su POSICIÓN en la lista de entidades del nivel (`taken`); en un nivel rehecho esas posiciones
-- son otras cosas, así que una partida que tenga apuntada una revisión anterior las olvida UNA vez (`rebuilt`). Rehacer
-- un nivel = una línea aquí (o subir su número si se rehace otra vez). Mejor tiempo y nota se quedan (salvo Save.RETIMED).
Save.REBUILT = {
    pradera_explosiva = 2,          -- (2026-12-16: la pradera bombardeada)
    bosque_interruptores = 2,       -- (2026-12-16: el bosque en tres pisos)
    reino_gummy = 2,                -- (2026-12-16: el muro del castillo antes de la arena; la vida extra, en la garita)
    playa_rebotes = 3,              -- (2026-12-16: la marea baja y la laguna de la compuerta; 3: la caseta con llave)
    jungla_colgante = 2,            -- (2026-12-16: la jungla de los acantilados y el túnel bajo el cabo)
    arrecife_globo = 2,             -- (2026-12-16: las cuatro inmersiones y la puerta del arrecife)
    fabrica_morteros = 2,           -- (2026-12-16: la cadena de montaje)
    cantera_dinamita = 2,           -- (2026-12-16: la cantera bajo el fuego)
    fabrica_criogenica = 2,         -- (2026-12-18: la fábrica que congela el mar)
    glaciar_cangrejo = 2,           -- (2026-12-19: la grieta del glaciar antes de la arena)
    cavernas_cristal = 2,           -- (2026-12-19: la geoda y el pozo pesado: dos vidas extra más)
    templo_del_eco = 2,             -- (2026-12-19: el templo que escucha)
    gruta_del_farol = 2,            -- (2026-12-19: la gruta de las polillas antes de la arena)
    carrera01 = 2,                  -- (2026-12-19: la ladera y el borde del cráter)
    caldera_roja = 2,               -- (2026-12-19: dentro del cráter, tres lagos)
    tren_fugaz = 2,                 -- (2026-12-16: la segunda mitad nueva: túnel, barranco, vagones de carga)
    cumbres_escarcha = 2,           -- (2026-12-16: la travesía de la cresta; la vida extra, en un montón de nieve de la cueva)
    guarida_cangrejo_rey = 2,       -- (2026-12-19: la cala de los cangrejos antes de la arena)
    gruta_lugubre = 2,              -- (2026-12-19: el puente roto antes de la arena)
}
-- Los niveles ALARGADOS: [id] = su revisión. El mejor TIEMPO de cuando eran más cortos no se podría batir nunca, así que
-- se olvida UNA vez (`retimed`), y su fantasma no vale (src/story/Ghost.lua). La nota, los puntos y lo abierto se quedan.
Save.RETIMED = {
    prensa_abandonada = 2,          -- (2026-12-25: de cinco salas a siete)
    linea_de_montaje = 2,           -- (2026-12-25: de cinco salas a siete)
    astillero_helado = 2,           -- (2026-12-26: los imanes de verdad; cuatro salas nuevas o retocadas)
    gummy_polizon = 2,              -- (2026-12-26: los imanes de verdad; dos salas nuevas)
}
function Save.forgetRebuilt(d)
    d.rebuilt = type(d.rebuilt) == 'table' and d.rebuilt or {}
    for id, rev in pairs(Save.REBUILT) do
        if d.rebuilt[id] ~= rev then d.taken[id] = nil; d.rebuilt[id] = rev end
    end
    d.retimed = type(d.retimed) == 'table' and d.retimed or {}
    for id, rev in pairs(Save.RETIMED) do
        if d.retimed[id] ~= rev then
            if d.best[id] then d.best[id].time = nil end
            d.retimed[id] = rev
        end
    end
end

local function file(i) return 'story' .. i .. '.sav' end
local GLOBAL = 'story.sav'

local SaveFile = require 'src/core/SaveFile'
local read, write = SaveFile.read, SaveFile.write

-- Una partida nueva (sin guardar todavía)
function Save.new(difficulty)
    difficulty = difficulty or 'normal'
    local d = { version = Save.VERSION, difficulty = difficulty, world = 1, node = 1,
             lives = require('src/core/Difficulty').of(difficulty, 'livesStart', 3),     -- (3; Extremo 4; Xtra extremo 6)
             done = {}, best = {}, playTime = 0, gameOvers = 0, points = 0, worldReward = {}, bonus = {},
             open = {},                                        -- (mundos abiertos sin su jefe anterior: Save.migrate)
             shards = {},                                      -- (fragmentos del espejo: src/story/Shards.lua)
             films = {},                                       -- (cinemáticas de antes de un nivel ya vistas: Worlds films)
             collect = {},                                     -- (COLECCIONABLES: [id] = true | otro estado — src/story/Collect.lua)
             found = {},                                       -- (salidas SECRETAS usadas: [nivel al que llevan] = true)
             taken = {},                                       -- (vidas extra ya cogidas, por nivel: no se repiten)
             rebuilt = {}, retimed = {} }                      -- (revisión de cada nivel rehecho / alargado que ya vio)
    Save.forgetRebuilt(d)                                     -- (nace al día: si no, al recargarla olvidaría lo de su primera sesión)
    return d
end

function Save.load(i)
    local d = read(file(i))
    if not d or type(d.done) ~= 'table' then return nil end
    d.best = type(d.best) == 'table' and d.best or {}
    d.difficulty = type(d.difficulty) == 'string' and d.difficulty or 'normal'
    d.lives = tonumber(d.lives) or 3
    d.world, d.node = tonumber(d.world) or 1, tonumber(d.node) or 1
    d.playTime = tonumber(d.playTime) or 0
    d.gameOvers = tonumber(d.gameOvers) or 0
    d.points = tonumber(d.points) or 0
    d.worldReward = type(d.worldReward) == 'table' and d.worldReward or {}
    d.bonus = type(d.bonus) == 'table' and d.bonus or {}
    d.films = type(d.films) == 'table' and d.films or {}
    d.taken = type(d.taken) == 'table' and d.taken or {}         -- (vidas extra cogidas por nivel: [id] = { [colocación] = true })
    d.open = type(d.open) == 'table' and d.open or {}
    d.collect = type(d.collect) == 'table' and d.collect or {}
    d.found = type(d.found) == 'table' and d.found or {}
    Save.migrate(d)
    Save.forgetRebuilt(d)                                     -- (niveles rehechos: sus vidas cogidas, olvidadas)
    require('src/story/Shards').migrate(d)                    -- (partidas de antes de los fragmentos)
    return d
end

-- Una partida de una versión anterior, a la de hoy (ver Save.WORLDS): el mundo actual y las notas de mundo pasan de su
-- posición de entonces a la de hoy; cada mundo que estaba ABIERTO entonces (el primero, o el jefe del de antes
-- vencido) queda abierto (`open`: Run.worldOpen) aunque hoy tenga delante otro mundo u otro jefe
function Save.migrate(d)
    local v = tonumber(d.version) or 1
    while v < Save.VERSION do
        local old, new = Save.WORLDS[v], Save.WORLDS[v + 1]
        if not (old and new) then break end
        local pos = {}
        for i, w in ipairs(new) do pos[w[1]] = i end
        local wasOpen = {}
        for i, w in ipairs(old) do
            wasOpen[w[1]] = i == 1 or d.done[old[i - 1][2]] == true or d.open[w[1]] == true
        end
        d.world = pos[(old[d.world] or {})[1] or ''] or d.world
        local rw = {}
        for k, g in pairs(d.worldReward) do
            local i = type(k) == 'number' and old[k] and pos[old[k][1]] or nil
            if i then rw[i] = g end
        end
        d.worldReward = rw
        for i, w in ipairs(new) do
            if wasOpen[w[1]] and i > 1 and not d.done[new[i - 1][2]] then d.open[w[1]] = true end
        end
        if Save.UPGRADE[v + 1] then Save.UPGRADE[v + 1](d) end
        v = v + 1
    end
    d.version = Save.VERSION
end

function Save.write(i, data) return write(file(i), data) end
function Save.delete(i)
    local d = Save.load(i)
    if d then require('src/story/OnlineUnlocks').note({ d }) end          -- (lo que abrió sigue abierto en línea)
    SaveFile.remove(file(i))
end
function Save.modtime(i) return SaveFile.modtime(file(i)) end

-- Lo global (desbloqueos): { unlocked = { extreme = true, ... }, online = { [nivel] = true } (src/story/OnlineUnlocks.lua) }
function Save.global()
    local g = read(GLOBAL) or {}
    g.unlocked = type(g.unlocked) == 'table' and g.unlocked or {}
    return g
end
function Save.writeGlobal(g) return write(GLOBAL, g) end

return Save
