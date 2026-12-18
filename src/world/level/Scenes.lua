-- src/world/level/Scenes.lua
-- ESCENAS: partes de un nivel con su propio cielo y su propia luz. Un nivel normal tiene UN fondo, una hora, una luz,
-- oscuridad, nieve, eco y pinchos para todo él; un nivel con `scenes` (JSON) los cambia según la escena activa — el
-- Mega Mashup de los Cangrejos (docs/bosses/crab-mashup.md) cose las arenas de cuatro jefes (costa, glaciar, cueva a
-- oscuras, playa de noche) y un escenario en un solo nivel y pasa de una a otra.
--   "scenes": [ { "col": 1, "w": 30, "background": "coast", "time": "night", "light": "...", "dark": true,
--                 "snow": true, "echo": false, "spikeSkin": "ice", "clouds": ..., "depth": ..., "surfaceRow": 12 }, … ]
-- Lo que una escena no dice, lo toma del nivel. Quién cambia de escena: `followScenes` (Scenes.follow, abajo) o el juego
-- (Level:applyScene(i), lo llama el director del evento en un jugador y en el servidor; el cliente online la aplica al llegarle en la instantánea).
-- Todo lo que lo dibuja (Sky, Darkness, Snowfall, pinchos…) lee los campos del nivel en cada fotograma: basta con
-- cambiarlos. El ECO lo pone el estado (Sound no se toca desde la simulación).
local Scenes = {}

Scenes.FIELDS = { 'background', 'timeOfDay', 'clouds', 'light', 'dark', 'snow', 'echo', 'spikeSkin', 'depth', 'surfaceRow' }
local JSON_KEY = { timeOfDay = 'time' }

-- Lo que el nivel cargó (lvl = su JSON) + sus escenas normalizadas
function Scenes.build(level, lvl)
    level.scenes = nil
    if type(lvl.scenes) ~= 'table' or #lvl.scenes == 0 then return end
    local Level = require 'src/world/level/Level'
    local base = {}
    for _, f in ipairs(Scenes.FIELDS) do base[f] = level[f] end
    level.baseScene = base
    level.scenes = {}
    for i, s in ipairs(lvl.scenes) do
        if type(s) == 'table' then
            local sc = { col = tonumber(s.col) or 1, w = tonumber(s.w) or level.tileW }
            for _, f in ipairs(Scenes.FIELDS) do
                local v = s[JSON_KEY[f] or f]
                if v == nil then v = base[f] end
                sc[f] = v
            end
            -- (la luz ambiente sale como la del nivel: de "light", si no de la hora y el fondo — Level.lightMood)
            sc.light = Level.lightMood({ light = s.light or lvl.light, time = s.time or lvl.time,
                                         background = s.background or lvl.background, dark = sc.dark })
            if s.echo == nil then sc.echo = sc.dark == true or sc.light == 'cave' end
            level.scenes[i] = sc
        end
    end
    level.sceneIdx = nil
end

-- Pone la escena i (nil = la del nivel)
function Scenes.apply(level, i)
    local sc = (i and level.scenes and level.scenes[i]) or level.baseScene
    if not sc or level.sceneIdx == i then return end
    for _, f in ipairs(Scenes.FIELDS) do level[f] = sc[f] end
    level.sceneIdx = i
    level.darkness = sc.dark and 1 or 0
end

-- `followScenes` (JSON): la escena la decide la columna del jugador, con un fundido al entrar y al salir de la oscuridad. Solo en UN
-- JUGADOR (lo llama AdventureState; la oscuridad es de todo el nivel y online hay varios jugadores: esos niveles no se
-- listan en línea, LevelCatalog). El tutorial la usa para su cueva.
local DARK_FADE = 1.2                         -- s que tarda en oscurecerse al entrar y en aclararse al salir
-- El cielo y lo demás de la escena cambian cuando está del todo oscuro, para que nunca se vea el cambio
-- LA MENTE DEL ESPEJO (`mirror`): entre escenas el fondo se funde a ESTÁTICA PURA y de ella al fondo nuevo (el usuario,
-- 2026-12-17: "el fondo cambia de golpe"): `level.staticFade` sube a 1 en STATIC_IN s, la escena cambia ahí (sin verse)
-- y baja en STATIC_OUT s; lo dibuja SceneLayers encima del cielo (src/fx/MirrorMind.lua, MirrorMind.skyStatic)
local STATIC_IN, STATIC_OUT = 0.45, 0.7
function Scenes.follow(level, pa, dt)
    if not level.followScenes then return end
    local want = Scenes.at(level, math.floor(pa.x / TILE_PX) + 1)
    if level.mirror and not (want and level.scenes[want].dark) and not level.dark then
        -- (las COSTURAS entre trozos no son de ninguna escena: se queda la de antes — antes pasaba al cielo del nivel y, al
        --  salir de la costura, entraba la del trozo DE GOLPE: "sceneIdx nil" se tomaba por la primera escena —)
        if want == nil then want = level.sceneIdx end
        local f = level.staticFade or 0
        if not level.mmSceneSet then                                        -- (la primera, al empezar: sin fundido)
            Scenes.apply(level, want)
            level.mmSceneSet, f = true, 0
        elseif want ~= level.sceneIdx then
            f = math.min(1, f + dt / STATIC_IN)
            if f >= 1 then Scenes.apply(level, want) end
        else
            f = math.max(0, f - dt / STATIC_OUT)
        end
        level.staticFade = f
        return
    end
    local wantDark = want and level.scenes[want].dark
    if wantDark then
        if not level.dark then level.dark, level.darkness = true, 0 end
        level.darkness = math.min(1, level.darkness + dt / DARK_FADE)
        if level.darkness >= 1 then Scenes.apply(level, want) end
    elseif level.dark then
        if level.darkness >= 1 then
            Scenes.apply(level, want)
            level.dark, level.darkness = true, 1                 -- (la luz vuelve poco a poco)
        end
        level.darkness = math.max(0, level.darkness - dt / DARK_FADE)
        if level.darkness <= 0 then level.dark = false end
    else
        Scenes.apply(level, want)
    end
end

-- Escena que contiene la columna `col` (o nil)
function Scenes.at(level, col)
    for i, sc in ipairs(level.scenes or {}) do
        if col >= sc.col and col < sc.col + sc.w then return i end
    end
    return nil
end

return Scenes
