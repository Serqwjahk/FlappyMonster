-- src/story/OnlineUnlocks.lua
-- QUÉ NIVELES PUEDE ELEGIR EL ANFITRIÓN en el modo online (docs/design/flappy-prequel.md, proyecto 2; el usuario: en una
-- sala, el anfitrión solo puede elegir niveles que ya desbloqueó; los invitados juegan lo que elija; el desafío del día,
-- para todos).
--   · Abierto = se puede jugar (o está superado) en ALGUNA de las partidas de Aventura: niveles, jefes, bonus y secretos;
--     los niveles de fuera de la historia (Worlds.MEMBERS), con su isla.
--   · Las etapas FLAPPY, igual: las que se pueden jugar en ALGUNA de las partidas Flappy (src/flappy/FlappySave.lua).
--   · Lo que no pertenece a ninguna isla ni zona (pruebas, un nivel recién añadido) no lleva candado.
--   · Lo que se abrió una vez no se cierra: se recuerda en lo GLOBAL (story.sav, `online`), aunque se borre la partida o
--     un game over devuelva al principio del mundo.
-- El cliente manda su lista al conectar (`hello`, campo `unlocked`: src/network/NetworkClient.lua) y el servidor la aplica
-- (server/srv/catalog.lua). Este módulo lo cargan los dos: sin gráficos ni archivos al cargarlo.
local Worlds = require 'src/story/Worlds'
local Zones = require 'src/flappy/Zones'

local OnlineUnlocks = { MAX = 400 }          -- (MAX: lo más larga que puede ser la lista que acepta el servidor)

-- Lo que tiene abierto UNA partida `d`, añadido a `set`
local function addSave(set, d)
    local Run = require 'src/story/Run'
    local R = {}
    require('src/story/RunCore').install(R, nil, Worlds)
    R.data = d
    local isleOpen = {}
    for w = 1, Worlds.count() do
        isleOpen[Worlds.get(w).id] = R.worldOpen(w)
        for k, n in ipairs(Worlds.nodes(w)) do if R.state(w, k) ~= 'locked' then set[n.id] = true end end
        local b = Worlds.bonus(w)
        if b and Run.bonusState(w, R) ~= 'locked' then set[b.id] = true end
        for _, s in ipairs(Worlds.secrets(w)) do
            if Run.secretState(s.def, nil, R) ~= 'locked' then set[s.id] = true end
        end
    end
    for id, isle in pairs(Worlds.MEMBERS) do if isle and isleOpen[isle] then set[id] = true end end
end

-- Lo mismo de una partida FLAPPY: sus etapas (y los jefes) que se pueden jugar
local function addFlappy(set, d)
    local R = {}
    require('src/story/RunCore').install(R, nil, Zones)
    R.data = d
    for z = 1, Zones.count() do
        for k, n in ipairs(Zones.nodes(z)) do if R.state(z, k) ~= 'locked' then set[n.id] = true end end
    end
end

-- Lo abierto en una lista de partidas (de Aventura, y las Flappy) → { [id de nivel] = true }. Sin ninguna, lo de una nueva
function OnlineUnlocks.compute(saves, flappy)
    local set = {}
    addSave(set, require('src/story/Save').new('normal'))
    for _, d in ipairs(saves) do addSave(set, d) end
    addFlappy(set, require('src/flappy/FlappySave').new('normal'))
    for _, d in ipairs(flappy or {}) do addFlappy(set, d) end
    return set
end

-- Recuerda para siempre lo abierto en esas partidas (story.sav; solo escribe si hay algo nuevo) → todo lo abierto
function OnlineUnlocks.note(saves, flappy)
    local Save = require 'src/story/Save'
    local g = Save.global()
    local seen, new = type(g.online) == 'table' and g.online or {}, false
    for id in pairs(OnlineUnlocks.compute(saves, flappy)) do
        if not seen[id] then seen[id] = true; new = true end
    end
    if new then g.online = seen; Save.writeGlobal(g) end
    return seen
end

-- Todo lo abierto en esta instalación. nil = todo (Aventura abierta desde el menú de depuración)
function OnlineUnlocks.current()
    if require('src/flappy/Campaign').debugOpen then return nil end
    local Save, saves = require 'src/story/Save', {}
    for i = 1, Save.SLOTS do saves[#saves + 1] = Save.load(i) end
    local FS, flappy = require 'src/flappy/FlappySave', {}
    for i = 1, FS.SLOTS do flappy[#flappy + 1] = FS.load(i) end
    return OnlineUnlocks.note(saves, flappy)
end

-- ¿Se puede elegir el nivel `id` con lo abierto `set`? (set = nil: todo)
function OnlineUnlocks.isOpen(id, set)
    return set == nil or set[id] == true or (Worlds.worldOf(id) == nil and Zones.find(id) == nil)
end

-- El id de un nivel por su ruta (assets/levels/<id>.json)
function OnlineUnlocks.idOf(path) return (tostring(path):match('([^/]+)%.json$')) end

-- El conjunto como lista, para el mensaje; y al revés, con lo que llega de la red (nil si no es una lista: todo abierto)
function OnlineUnlocks.toList(set)
    if not set then return nil end
    local out = {}
    for id in pairs(set) do out[#out + 1] = id end
    table.sort(out)
    return out
end
function OnlineUnlocks.fromList(list)
    if type(list) ~= 'table' then return nil end
    local set = {}
    for i = 1, OnlineUnlocks.MAX do
        local id = list[i]
        if id == nil then break end
        if type(id) == 'string' and #id <= 64 then set[id] = true end
    end
    return set
end

return OnlineUnlocks
