-- src/flappy/Campaign.lua
-- LA CAMPAÑA FLAPPY (la precuela: docs/design/flappy-prequel.md) y EL CANDADO DE AVENTURA.
--   · READY: la campaña ya se puede jugar y terminar. true desde 0.6.49 (el usuario: «Si, bloquea Aventura hasta terminar
--     la campaña Flappy»); con false, el candado se apaga y FLAPPY vuelve a ofrecer el modo infinito.
--   · Aventura (historia, juego libre, en línea) queda bloqueada hasta terminar la campaña en CUALQUIER ranura
--     Flappy: el desbloqueo es global (story.sav, `adventure = true`), como las dificultades.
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
function Campaign.unlockAdventure()
    local g = Save.global()
    if g.adventure == true then return end
    g.adventure = true
    Save.writeGlobal(g)
end

-- La ÚLTIMA etapa de la última zona superada (src/flappy/FlappyRun.lua): la campaña está terminada. Solo cuenta con la
-- campaña LISTA (READY)
function Campaign.finished()
    if Campaign.READY then Campaign.unlockAdventure() end
end

return Campaign
