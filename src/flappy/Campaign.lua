-- src/flappy/Campaign.lua
-- LA CAMPAÑA FLAPPY (la precuela: docs/design/flappy-prequel.md) y EL CANDADO DE AVENTURA.
--   · READY: la campaña ya se puede jugar y terminar. true desde 0.6.49 (el usuario: «Si, bloquea Aventura hasta terminar
--     la campaña Flappy»); con false, el candado se apaga y FLAPPY vuelve a ofrecer el modo infinito.
--   · Aventura (historia, juego libre, en línea) queda bloqueada hasta terminar la campaña en CUALQUIER ranura
--     Flappy: el desbloqueo es global (story.sav, `adventure = true`), como las dificultades.
--   · AL ABRIRSE de verdad (`finished`) queda por ANUNCIAR (`adventureNews`: la pantalla `adventure_unlocked`, una vez;
--     si el juego se cierra antes de verla, sale al abrir el menú principal) y AVENTURA lleva la marca NUEVO en el menú
--     hasta que se entra (`adventureNew`). A quien ya la tenía abierta, nada de esto.
--   · El MENÚ DE DEPURACIÓN puede abrir Aventura sin el candado: solo durante esta sesión (`debugOpen`).
local Save = require 'src/story/Save'

local Campaign = { READY = true, debugOpen = false }

-- ¿Hay alguna partida Flappy con la última etapa de la última zona superada?
local function finishedInSlot()
    local FlappySave, Zones = require 'src/flappy/FlappySave', require 'src/flappy/Zones'
    local nodes = Zones.nodes(Zones.count())
    for i = 1, FlappySave.SLOTS do
        local d = FlappySave.load(i)
        if d and d.done[nodes[#nodes].id] then return true end
    end
    return false
end

-- ¿Está Aventura bloqueada ahora mismo?
function Campaign.adventureLocked()
    if not Campaign.READY or Campaign.debugOpen then return false end
    if Save.global().adventure == true then return false end
    -- (quien la terminó ANTES de que hubiera candado, hasta 0.6.48: lo dice su partida, y queda abierta desde ahora)
    if finishedInSlot() then Campaign.unlockAdventure(); return false end
    return true
end

-- La campaña se terminó (en cualquier ranura): Aventura queda abierta para siempre en esta instalación
-- (`news`: y queda por anunciar, todo en la misma escritura)
local seen = false                       -- (el aviso, visto en esta sesión: aunque el archivo no se pudiera escribir, no se repite)
function Campaign.unlockAdventure(news)
    local g = Save.global()
    if g.adventure == true then return end
    g.adventure = true
    if news then g.adventureNews, g.adventureNew, seen = true, true, false end
    Save.writeGlobal(g)
end

-- La ÚLTIMA etapa de la última zona superada (src/flappy/FlappyRun.lua): la campaña está terminada. Solo cuenta con la
-- campaña LISTA (READY)
function Campaign.finished()
    -- (sin preguntar a adventureLocked: con otra partida terminada de antes, la abriría sin anunciarlo)
    if Campaign.READY then Campaign.unlockAdventure(true) end
end

local function drop(key)
    local g = Save.global()
    if g[key] == nil then return end
    g[key] = nil
    Save.writeGlobal(g)
end
function Campaign.newsPending() return not seen and Save.global().adventureNews == true end     -- ¿falta anunciar que se ha abierto?
function Campaign.newsSeen() seen = true; drop('adventureNews') end
function Campaign.isNew() return Save.global().adventureNew == true end            -- ¿lleva la marca NUEVO?
function Campaign.entered() drop('adventureNew') end

return Campaign
