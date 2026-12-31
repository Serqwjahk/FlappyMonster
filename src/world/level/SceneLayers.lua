-- src/world/level/SceneLayers.lua
-- EL ORDEN DE LAS CAPAS de la escena de un nivel, en UN sitio: lo usan el juego de un jugador (AdventureState) y el
-- cliente online (OnlineAdventureRender). Antes cada uno llevaba su copia de la lista y una capa nueva (las gotas del
-- hielo, la lava, la nieve...) había que acordarse de ponerla en los dos (regla de oro 1: lo que se ve, igual en los
-- dos sitios).
--
--   SceneLayers.draw(level, camX, camY, canvas, ents, actors[, noSky]) → el lienzo con la escena terminada
--     canvas  el lienzo de la escena (src/fx/SceneCanvas.lua): todo se dibuja en él y luego va a donde se estaba
--             dibujando con el efecto del agua por encima (en modo shader del borde — src/fx/Edge.lua — la escena
--             acaba en su lienzo PAREJA: lo devuelve; la luz se calcula antes, Darkness.build)
--     ents    las entidades (lista o tabla por índice: se recorre con pairs, el orden de una lista se respeta)
--     actors  function(camX, camY): lo que va entre las entidades de atrás y las de delante — los jugadores, el
--             fantasma, los bots, el progreso de las zonas de puntos — (el borde: src/fx/Edge.lua, Edge.level)
--     noSky   sin cielo: fondo transparente (los créditos, que dibujan su escena detrás); una función = un fondo
--             propio dibujado en la escena (en pantalla), que el borde de contraste tiene en cuenta
--     reuse   no redibuja el lienzo: vuelve a poner la escena del fotograma anterior (el hit-stop online: solo en esta
--             pantalla, la partida sigue — src/ui/HitStop.lua —)
-- La oscuridad, los fragmentos, las ayudas y el HUD van DESPUÉS, fuera del lienzo: los pone cada estado.
local IceDrips        = require 'src/fx/IceDrips'
local LavaFx          = require 'src/fx/LavaFx'
local LavaView        = require 'src/fx/LavaView'
local HeatHaze        = require 'src/fx/HeatHaze'
local Sky             = require 'src/fx/Sky'
local Snowfall        = require 'src/fx/Snowfall'
local Darkness        = require 'src/fx/Darkness'
local Particles       = require 'src/fx/Particles'
local Ambience        = require 'src/fx/Ambience'
local Edge            = require 'src/fx/Edge'
local MirrorMind      = require 'src/fx/MirrorMind'
local Atlas           = require 'src/fx/Atlas'
local Prof            = require 'src/core/Prof'      -- (el desglose del medidor de rendimiento)

local SceneLayers = {}

require('src/world/entities/base/Entity').PREFILL = true      -- (quien dibuja: ver Entity, LO OPCIONAL)
local PlayerAdventure, Entities           -- (perezosos: los dos requieren cosas que requieren el nivel)

-- `edge`: nil = todas; true = solo las que llevan el borde (modo shader: al lienzo de los personajes); false = las otras
local MirrorMarks = require 'src/fx/MirrorMarks'
local OddMinds = require 'src/world/systems/OddMinds'
-- UNA entidad: su dibujo (en vivo, si lo tiene: las reservas no), y si es del TAMAÑO equivocado (la mente del espejo,
-- `drawScale`), escalado alrededor de su centro (también lo usa el arnés level_shots)
-- (mientras dibuja, ve su caja de golpes de SIEMPRE: muchos dibujos se colocan con ella — los pies en y + outerH/2 — y,
-- escalada, el escalado se aplicaba dos veces: la bomba se hundía en el suelo — el usuario, 2026-12-17 —)
-- (y las RAREZAS que solo se ven — src/world/systems/OddMinds.lua —: ANDA HACIA ATRÁS se dibuja dado la vuelta alrededor de
--  su centro; el RECUERDO EQUIVOCADO, a ratos, como otro enemigo del nivel — MirrorMarks.wrong —)
local curLevel
function SceneLayers.drawEntity(g, camX, camY)
    local odd = g.odd
    if (odd == 'wrongmem' or (curLevel and curLevel.mirror and odd ~= 'backwards' and OddMinds.ambient(g, curLevel, 'wrongmem')))
       and MirrorMarks.wrong(g, camX, camY, curLevel) then return end
    if odd == 'backwards' and g.state ~= 'dead' then
        local sx = g.x - camX
        love.graphics.push()
        love.graphics.translate(sx, 0); love.graphics.scale(-1, 1); love.graphics.translate(-sx, 0)
        g.odd = nil
        local ok, err = pcall(SceneLayers.drawEntity, g, camX, camY)
        g.odd = odd
        love.graphics.pop()
        if not ok then error(err, 0) end
        return
    end
    local s = g.drawScale
    if not s then return (g.renderLive or g.render)(g, camX, camY) end
    local ow, oh, iw, ih = g.outerW, g.outerH, g.innerW, g.innerH
    g.outerW, g.outerH, g.innerW, g.innerH = ow / s, oh / s, iw / s, ih / s
    love.graphics.push()
    love.graphics.translate(g.x - camX, g.y - camY); love.graphics.scale(s, s)
    love.graphics.translate(camX - g.x, camY - g.y)
    local ok, err = pcall(g.renderLive or g.render, g, camX, camY)
    love.graphics.pop()
    g.outerW, g.outerH, g.innerW, g.innerH = ow, oh, iw, ih
    if not ok then error(err, 0) end
end
local marks = false                                               -- (la mente del espejo: cuadros negros en las caras)
SceneLayers.FAR = 480                                              -- (px fuera de la pantalla; `cullDraw`: EntityTypes)
if os.getenv('FM_CULL') == '0' then SceneLayers.FAR = math.huge end   -- (para comparar)
local function isFar(g, camX, camY)
    if not g.cullDraw or g.renderShots then return false end
    local x, y, far = g.x - camX, g.y - camY, SceneLayers.FAR
    return x < -far or x > WINDOW_W + far or y < -far or y > WINDOW_H + far
end
SceneLayers.isFar = isFar
local function drawEntities(ents, front, camX, camY, edge)
    for _, g in pairs(ents) do
        if g.alive and not isFar(g, camX, camY) and (not g:drawsInFront()) ~= front and (edge == nil or Edge.wants(g) == edge) then
            SceneLayers.drawEntity(g, camX, camY)
            if marks and g.state ~= 'reserve' then MirrorMarks.face(g, camX, camY); MirrorMarks.odd(g, camX, camY) end
        end
    end
end

-- Las marcas de los jefes, encima de todo (la flecha de «¡ahora!» y lo que hay que usar: Boss:renderMarks)
function SceneLayers.drawMarks(ents, camX, camY)
    for _, g in pairs(ents) do if g.renderMarks and g.alive then g:renderMarks(camX, camY) end end
end

local lastOut = setmetatable({}, { __mode = 'k' })   -- lienzo de la escena → el que tenía la escena YA juntada

function SceneLayers.draw(level, camX, camY, canvas, ents, actors, noSky, reuse)
    if reuse then
        local out = lastOut[canvas] or canvas
        love.graphics.setColor(1, 1, 1, 1)
        level:renderWaterEffect(camX, camY, out)
        return out
    end
    PlayerAdventure = PlayerAdventure or require 'src/player/PlayerAdventure'
    Entities = Entities or require 'src/world/entities/Entities'
    ents = ents or {}
    Edge.peekRead()                                       -- (modo simple del borde: lo que se copió hace unos fotogramas)

    -- ── Aislar transformaciones para el lienzo (evita zoom doble y cortes) ──
    love.graphics.push()
    love.graphics.origin()
    -- El recorte de lovesize (bandas negras) está en píxeles de la PANTALLA: dentro del lienzo de la escena (tamaño
    -- lógico) recortaba otra zona y, con la ventana a otro tamaño que 1280x720, el juego salía cortado/descuadrado
    local scX, scY, scW, scH = love.graphics.getScissor()
    love.graphics.setScissor()
    local outCanvas = love.graphics.getCanvas()          -- (a dónde va luego: la pantalla, o el lienzo de quien la dibuja)
    love.graphics.setCanvas(canvas)
    Atlas.begin(level)                                    -- (todo lo de la escena, en lotes grandes: src/fx/Atlas.lua)
    if noSky then
        love.graphics.clear(0, 0, 0, 0)                    -- (sin cielo: se ve lo que haya detrás; los créditos)
        -- (o un fondo propio — noSky es una función —: los créditos ponen el suyo, y el borde lo compara con él)
        if type(noSky) == 'function' then noSky(); love.graphics.setColor(1, 1, 1, 1) end
    else
        love.graphics.clear(0, 0, 0, 1)
        Sky.punch = Darkness.active(level) and not level.dark      -- (lo incandescente del fondo: ver Sky.lua)
        Prof.start('cielo')
        Sky.render(level, camX, camY)                      -- (cielo y fondo con paralaje)
        Prof.stop('cielo')
        Sky.punch = false
        if level.mirror then MirrorMind.skyStatic(level) end  -- (la mente del espejo: el cielo, en estática al cambiar)
    end

    Prof.start('fondo')
    level:renderBackPlane(camX, camY)                     -- (el plano de fondo: detrás de todo menos del cielo)
    Prof.stop('fondo')
    Entities.renderBack(ents, camX, camY)                 -- (lo que las entidades dibujan detrás de los bloques)
    Prof.start('bloques')
    level:render(camX, camY, true)
    Prof.stop('bloques')
    IceDrips.render(level, camX, camY)                    -- (gotas del hielo: solo dibujo)
    Ambience.tick(level)                                  -- (ambiente de la isla: cuevas, jungla... solo sonido)
    LavaFx.render(level, camX, camY)                      -- (burbujas de la lava: solo dibujo)
    level:renderVents(camX, camY)
    Prof.start('decor')
    level:renderFoliageBack(camX, camY)
    Prof.stop('decor')

    curLevel = level
    marks = MirrorMind.active(level) and not level.mmUncovered     -- (vencido el Reflejo, las caras se destapan)
    Edge.level = level                                    -- (el borde de contraste: src/fx/Edge.lua)
    local force = Edge.pauseForce()                       -- (un nivel dentro de una cinemática: sin el filo forzado)
    local pcx, pcy = Edge.camX, Edge.camY
    Edge.camX, Edge.camY = camX, camY                     -- (las entidades se dibujan en mundo − cámara: sus zonas)
    local out = canvas
    Prof.start('personajes')
    if Edge.mode() == 'shader' then
        -- MODO SHADER: lo que no lleva borde, en la escena; los personajes (entidades con `edge`, jugadores, fantasma,
        -- bots) en su lienzo; una pasada los junta con el filo donde se pierden (con la luz ya calculada: Darkness.build)
        -- y se sigue dibujando en el lienzo juntado. Las partículas quedan encima de todos los personajes.
        drawEntities(ents, false, camX, camY, false)
        Edge.begin(canvas)
        drawEntities(ents, false, camX, camY, true)
        if actors then actors(camX, camY) end
        drawEntities(ents, true, camX, camY, true)
        out = Edge.finish(Darkness.lightCanvas(level))
        Particles.render(camX, camY)
        drawEntities(ents, true, camX, camY, false)
    else
        Edge.peekScene(canvas, level, camX, camY, Darkness.lightCanvas(level))      -- (qué hay detrás de cada uno)
        drawEntities(ents, false, camX, camY)             -- (entre los bloques y los jugadores)
        if actors then actors(camX, camY) end
        Particles.render(camX, camY)
        drawEntities(ents, true, camX, camY)              -- (por delante de los jugadores: pez globo, la red…)
    end
    Prof.stop('personajes')
    LavaFx.cover(level, camX, camY)                       -- (la lava, por encima de los jugadores que están dentro)
    Prof.start('decor')
    level:renderFoliage(camX, camY)                       -- (decoraciones: por encima de entidades y jugadores)
    Prof.stop('decor')
    level:renderBubbles(camX, camY)                       -- (burbujas de agua y respiraderos: encima de todo menos el agua)
    Snowfall.render(level, camX, camY)                    -- (nieve cayendo: solo dibujo)
    SceneLayers.drawMarks(ents, camX, camY)

    Edge.resumeForce(force)
    Edge.camX, Edge.camY = pcx, pcy
    Atlas.finish()
    love.graphics.setCanvas(outCanvas)
    if scX then love.graphics.setScissor(scX, scY, scW, scH) end
    love.graphics.pop()
    -- (la MENTE DEL ESPEJO — nivel con `mirror` —: la escena pasa por su efecto: gris pálido, onda, aberración, viñeta)
    if MirrorMind.active(level) then out = MirrorMind.apply(out, level, camX, camY) end
    out = HeatHaze.apply(out, level, camX, camY, ents)    -- (el aire ondula alrededor de lo caliente)
    out = LavaView.apply(out, level)                      -- (el jugador local, bajo la lava: calor y viñeta)
    lastOut[canvas] = out

    -- ── Volver a donde se dibujaba y aplicar el efecto del agua ──
    love.graphics.setColor(1, 1, 1, 1)
    Prof.start('agua')
    level:renderWaterEffect(camX, camY, out)
    Prof.stop('agua')
    return out
end

return SceneLayers
