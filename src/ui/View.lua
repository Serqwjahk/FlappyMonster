-- src/ui/View.lua
-- Resolución lógica. En menús se ADAPTA a la pantalla (alto 720, ancho según
-- el aspecto, 4:3..21:9). FIJA a 1280x720 (16:9: se escala y, si el aspecto no
-- coincide, bandas negras — lovesize —) en lo que debe verse igual en todas las
-- pantallas: EN LÍNEA (todos ven la misma zona: justo), las películas y los
-- niveles con cámara automática (ver más adelante los haría más fáciles).
-- Un jugador en un nivel normal: PANORÁMICA (0.5.352, el usuario), adaptable
-- como los menús; en una arena de jefe estrecha, src/ui/ArenaBands.lua tapa lo
-- que sobra.
--   View.lockGameplay()  fija 1280x720 (OnlineAdventure, películas)
--   View.gameplayFor(level)  un jugador: fija si el nivel tiene cámara automática, si no, panorámica
--   View.unlock()        al salir
--   View.apply()         tras cambiar el tamaño de la ventana (love.resize)
local View = {}

View.GAMEPLAY_W = 1280
local locked = false

function View.adaptiveWidth()
    local sw, sh = love.graphics.getDimensions()
    local aspect = math.max(4 / 3, math.min(21 / 9, sw / sh))
    return math.floor(720 * aspect)
end

function View.apply()
    WINDOW_W = locked and View.GAMEPLAY_W or View.adaptiveWidth()
    if lovesize and lovesize.set then lovesize.set(WINDOW_W, WINDOW_H) end
end

function View.lockGameplay()
    if locked then return end
    locked = true
    View.apply()
end

function View.gameplayFor(level)
    if level and level.autoScroll then View.lockGameplay() else View.unlock() end
end

function View.unlock()
    if not locked then return end
    locked = false
    View.apply()
    -- (las miniaturas de niveles están en canvases del tamaño anterior)
    local ok, M = pcall(require, 'src/ui/ModeSelectMenu')
    if ok and M.clearPreviews then M.clearPreviews() end
end

return View
