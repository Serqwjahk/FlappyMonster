-- src/player/PlayerFlight.lua
-- PARTE de src/player/PlayerAdventure.lua: el VUELO de los niveles Flappy (nivel con `"flappy": true`; la campaña
-- precuela, docs/design/flappy-prequel.md). La carga PlayerAdventure.lua con require(...)(PlayerAdventure, P).
--   · Se aletea con SALTAR (sin límite) y se mueve a los lados a voluntad DENTRO de la ventana de la cámara
--     automática: sin tocar nada, el monstruo va con la ventana (como en un juego de naves), no se queda atrás.
--   · Gravedad y aleteo PROPIOS, más flotantes que los del Flappy de siempre (GRAVITY 1800 / FLAP_VELOCITY -480): el
--     usuario, 0.5.164, "la gravedad es más fuerte de lo que debería".
--   · Hacia ATRÁS (contra la cámara) va más rápido en pantalla: FLY_SPD + lo que avanza la ventana, lo mismo que
--     recorre hacia delante en el mundo (el usuario: hacia la izquierda "todo se siente más pesado y lento").
--   · Sin agacharse, ground pound, cargar ni saltos de plataformas.
--   · Los PILARES (tile `pillar`) no son sólidos: tocarlos quita 1 de vida y la invulnerabilidad deja atravesarlos.
--   · Los niveles Flappy NO TIENEN SUELO (Level.openBottom; Plan 5d: los pilares suben desde el borde de abajo): caer
--     por el BORDE DE ABAJO del nivel (se hunde hasta que solo se ve lo de arriba de la cabeza en pantalla y ahí se queda)
--     quita 1 de vida por la vía de siempre (hurt: luego invulnerable, nunca una cadena) y lo devuelve al nivel de un
--     bote (EDGE_HOP).
--   · Posarse en algo SÓLIDO (el soporte de un lanzarredes, el suelo de un túnel) también quita 1 y bota; el techo y
--     las paredes solo paran.
--   · Con LODO (nivel con `"mud": true`), el fondo atrapa, y hundirse del todo quita 1 (src/world/systems/FlightMud.lua).
--     El MAR del Océano (`"sea"`) se mueve con las olas; con el FLOTADOR, cualquier fondo rebota.
--   · Dentro de una BURBUJA DE GAS (`gasBubble`, traps/gasbubble.lua) sube solo, sin control; se sale MACHACANDO.
--   · RESINA (`resin`, traps/resin.lua): pegado, se sale MACHACANDO. NIEVE ENCIMA (`snowLoad` = aleteos para sacudírsela,
--     traps/snowbranch.lua): pesa y casi no deja subir. El power-up JABÓN: todo lo que agarra suelta al primer aleteo.
--   · CONGELADO (`iceBlock`, systems/FlightIce.lua: la Tundra): en un bloque de hielo, cae o flota; se sale MACHACANDO.
-- Es simulación compartida (golden rule 1): lee el Input del paso como el resto del jugador y nada de dibujo.
local Mud = require 'src/world/systems/FlightMud'
local Ice = require 'src/world/systems/FlightIce'
local Seen = require 'src/world/systems/Seen'
return function(PlayerAdventure, P)
local PUFF_SCALE, PUFF_SPD, OUTER_W = P.PUFF_SCALE, P.PUFF_SPD, P.OUTER_W

local FLY_SPD    = 330      -- px/s a los lados respecto a la ventana (hacia atrás, más lo que avanza la ventana)
local FLY_GRAVITY = 1350    -- px/s² (el Flappy de siempre: 1800)
local FLY_FLAP    = -450    -- px/s del aleteo (el Flappy de siempre: -480)
local FLY_ACC    = 12       -- lo rápido que llega a esa velocidad (1/s)
local MAX_FALL   = 900      -- px/s cayendo como mucho
local HEAVY_G, HEAVY_FLAP = 1.35, 0.8   -- pesado (pa.heavyT, una plasta de barro): ×gravedad, ×aleteo
local LOAD_G, LOAD_FLAP = 1.5, 0.5      -- con la nieve de una rama encima (pa.snowLoad)
local ANCHOR_PULL = 0.5     -- × el tirón de un jefe con el power-up ANCLA
local EDGE_HOP   = -560     -- px/s del bote al caer por el borde de abajo o posarse en algo sólido
local GLIDE_FPS  = 6
local HOVER_FLAP = -170     -- px/s del aleteo pequeño con que se queda en su sitio sin control (entrada de un jefe)
-- Borde de abajo: se hunde hasta que de la cabeza solo se ve lo de arriba (antenas y coronilla): la parte de arriba del
-- sprite queda EDGE_SHOW_PX píxeles de arte por encima del borde visible de la pantalla (la pantalla ve más allá del
-- nivel: 720 de alto contra 704). Devuelve la y del CENTRO a la que se queda y rebota.
local EDGE_SHOW_PX = 3
local function edgeDepth(level)
    local visibleBottom = math.max(level.heightPx, WINDOW_H)
    return visibleBottom - EDGE_SHOW_PX * PLAYER_SCALE + 8 * PLAYER_SCALE     -- (medio sprite = 8 px de arte)
end
PlayerAdventure.FLY_SPD, PlayerAdventure.EDGE_HOP = FLY_SPD, EDGE_HOP
PlayerAdventure.flightEdgeDepth = edgeDepth
PlayerAdventure.FLY_GRAVITY, PlayerAdventure.FLY_FLAP = FLY_GRAVITY, FLY_FLAP

-- CARGA del ataque especial (docs/design/flappy-plan-4-attack-and-cages.md): 0..CHARGE_MAX, +1 por cada carga de
-- aleteo (types/items/flapcharge.lua); morir no la quita; cada etapa empieza en 0 (jugador nuevo)
PlayerAdventure.CHARGE_MAX = 5
-- `bottled` = la parte que no es de la etapa (el power-up CARGA PLENA): pega igual, pero las jaulas y los muros solo cuentan la
-- recogida (ownCharge). Lo que se recoge después ocupa el sitio de lo embotellado
function PlayerAdventure:addCharge(n)
    local MAX = PlayerAdventure.CHARGE_MAX
    local own = math.min(MAX, self:ownCharge() + (n or 1))
    self.charge = math.min(MAX, (self.charge or 0) + (n or 1))
    self.bottled = self.charge - own
end
function PlayerAdventure:ownCharge() return (self.charge or 0) - (self.bottled or 0) end

-- Lo que avanza la ventana de la cámara automática ahora (px/s; 0 si está parada o no hay)
local function windowSpeed(level)
    local a = level and level.autoScroll
    return (a and a.state == 'run') and a.speed or 0
end

-- ── ATAQUE ESPECIAL ────────────────────────────────────────────────────────────
-- ESPECIAL con carga: una RÁFAGA de magia de aleteo sale por delante con potencia = la carga (que se gasta entera) y
-- avanza BURST_SPD px/s hasta BURST_RANGE casillas. "Por delante" = `facing`, la misma regla que al lanzar lo que se
-- carga (systems/Carry): en vuelo, la última dirección que pidió el jugador a los lados (empieza a la derecha; el
-- usuario, 2026-11-08: "solo va hacia la derecha; que salga hacia donde está yendo o estaba por última vez"). La para un bloque SÓLIDO (los pilares no lo son) o una entidad que
-- la absorba (`onSpecialHit(potencia, jugador)` → true: base/Entity.lua — los enemigos mueren —, base/Boss.lua — daño
-- = potencia —, la jaula, el muro agrietado); recibe también la ráfaga (4.º dato: dónde ha dado). A cada entidad le da una vez. Estado del jugador (`bursts`), simulado
-- igual en todas partes; se dibuja en renderBursts.
local BURST_SPD, BURST_RANGE, BURST_R = 900, 8, 22
PlayerAdventure.BURST_SPD, PlayerAdventure.BURST_RANGE = BURST_SPD, BURST_RANGE

function PlayerAdventure:fireSpecial()
    if (self.charge or 0) <= 0 then return false end
    -- (`resim`: el cliente en línea repite pasos ya dados — Predictor —: la carga se gasta otra vez, la ráfaga ya salió)
    if not self.resim then
        self.bursts = self.bursts or {}
        local dir = (self.facing or 1) < 0 and -1 or 1
        local b = { x = self.x + dir * OUTER_W / 2, y = self.y, dir = dir, power = self.charge, own = self:ownCharge(), dist = 0,
                    hit = {}, seq = self.stepSeq }            -- (seq: el input que la lanzó, en línea)
        self.bursts[#self.bursts + 1] = b
        require('src/core/Facts').tell('special', self, { power = self.charge })
        if PlayerAdventure.onBurst then PlayerAdventure.onBurst(self, b) end        -- (el servidor: se lo cuenta a los clientes)
    end
    self.charge, self.bottled = 0, 0
    self.puff = PUFF_SCALE
    Sound.play('gpStart', 1.3)
    return true
end

-- Lo que avanza una ráfaga en un paso → true si se acaba (de lejos que va, o contra un bloque). Lo usa también el cliente
-- en línea con las de los demás (OnlineFlight.lua)
function PlayerAdventure.moveBurst(b, dt, level)
    local dir, dx = b.dir or 1, BURST_SPD * dt
    b.x, b.dist = b.x + dir * dx, b.dist + dx
    return b.dist >= BURST_RANGE * TILE_PX or (level ~= nil and level:collisionAt(b.x + dir * BURST_R / 2, b.y) ~= nil)
end

local function burstTouches(e, b)
    local function inside(o) return b.x + BURST_R > o.x and b.x - BURST_R < o.x + o.w and b.y + BURST_R > o.y and b.y - BURST_R < o.y + o.h end
    if not e.targetBoxes then return inside((e.burstBounds or e.getOuterBounds)(e)) end
    for _, o in ipairs(e:targetBoxes()) do if inside(o) then return true end end
    return false
end
function PlayerAdventure:updateBursts(dt, level)
    local list = self.bursts
    if not list or #list == 0 or self.resim then return end
    for i = #list, 1, -1 do
        local b = list[i]
        local dir = b.dir or 1
        local done = PlayerAdventure.moveBurst(b, dt, level)
        -- (en el cliente en línea, a qué le da lo decide el servidor: `burst_end`)
        if not done and level and not level.predicted then
            for _, e in ipairs(level.liveEntities or {}) do
                if e.alive and not b.hit[e] and e.onSpecialHit then
                    -- (burstBounds: lo que toca la ráfaga, si es más que su cuerpo; targetBoxes: varias cajas — el Chupaciénagas: la
                    --  máquina y la boquilla —, lo mismo que mira Explosions)
                    if Seen.now(level, e, burstTouches, b) then             -- (en línea, donde lo veía quien la lanzó)
                        b.hit[e] = true
                        if e:onSpecialHit(e.ownChargeOnly and b.own or b.power, self, dir, b) then
                            done = true
                            if PlayerAdventure.onBurstEnd then PlayerAdventure.onBurstEnd(self, b) end
                            break
                        end
                    end
                end
            end
            -- (el servidor: ¿le da a otro jugador? Lo dice el modo — La corona —)
            if not done and PlayerAdventure.onBurstFly and PlayerAdventure.onBurstFly(self, b) then
                done = true
                if PlayerAdventure.onBurstEnd then PlayerAdventure.onBurstEnd(self, b) end
            end
        end
        if done then table.remove(list, i) end
    end
end

-- (solo dibujo) assets/images/fx/flapburst-Sheet.png: 4 cuadros de 12x12, siempre ×4 (la densidad de los objetos;
-- tools/art/items/make_flappy_items.py)
local burstImg, burstQuads
function PlayerAdventure:renderBursts(camX, camY) PlayerAdventure.drawBursts(self.bursts, camX, camY) end
function PlayerAdventure.drawBursts(list, camX, camY)
    if not list or #list == 0 then return end
    if not burstImg then
        burstImg = love.graphics.newImage('assets/images/fx/flapburst-Sheet.png')
        burstImg:setFilter('nearest', 'nearest')
        burstQuads = {}
        for i = 1, 4 do burstQuads[i] = love.graphics.newQuad((i - 1) * 12, 0, 12, 12, burstImg:getDimensions()) end
    end
    for _, b in ipairs(list) do
        local f = math.floor(b.dist / 40) % 4 + 1
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(burstImg, burstQuads[f], math.floor(b.x - camX), math.floor(b.y - camY), 0, 4 * (b.dir or 1), 4, 6, 6)
    end
end

local function flightStep(self, dt, level, pJump, inX)
    self.crouching, self.gpPhase, self.dropping, self.jumpBufT = false, nil, false, 0
    if self.hurtT > 0 then self.hurtT = math.max(0, self.hurtT - dt) end
    -- PESADO (una plasta de barro del Chupaciénagas, traps/swampspit.lua): más gravedad y aleteos más cortos un momento
    local heavy = (self.heavyT or 0) > 0
    if heavy then self.heavyT = self.heavyT - dt end
    local stunned = (self.stunT or 0) > 0 or (self.ctrlLockT or 0) > 0
    if stunned then inX = 0 end

    -- Sin control (entrada de un jefe, partida terminada): se queda flotando a la altura a la que estaba, con aleteos
    -- pequeños automáticos (el dibujo sigue aleteando), sin caer al borde de abajo ni hacerse daño
    -- La META (self.victory) es lo mismo, y además celebra: la pose de victoria de Aventura (el usuario: «simplemente se cae y ya»)
    local held = self.frozen or self.victory
    if held then
        if not self.hoverY then self.hoverY = math.min(self.y, level and level.heightPx and (level.heightPx - TILE_PX) or self.y) end
        if self.y >= self.hoverY and self.vy >= 0 and not stunned then
            self.vy = HOVER_FLAP
            self.puff = PUFF_SCALE
        end
    else
        self.hoverY = nil
    end

    -- LODO: atrapado, solo los aleteos lo sacan (el ataque especial también se puede usar)
    local a = level and level.autoScroll
    local minX = a and a.state == 'run' and a.x + OUTER_W / 2 or nil
    if (self.gasT or 0) > 0 then self.gasT = self.gasT - dt end
    if self.inMud then
        if held then self.inMud, self.mudK = nil, nil else
            local flap = pJump and not stunned
            if flap then self.puff = PUFF_SCALE end
            if Input.pressed('special') and not stunned then self:fireSpecial() end
            self:updateBursts(dt, level)
            Mud.step(self, level, dt, flap, minX)
            if inX ~= 0 then self.facing = inX end
            self.frame = flap and 2 or 1
            self.puff = self.puff + (1 - self.puff) * PUFF_SPD * dt
            return
        end
    end

    -- RESINA: pegado hasta machacar bastante (la última pulsación es un aleteo)
    if (self.resinT or 0) > 0 then self.resinT = self.resinT - dt end
    if self.resin then
        if held then self.resin:release(self) else
            local n = self:mashPresses(pJump and true or false)
            if stunned then n = 0 end
            if n > 0 then self.puff = PUFF_SCALE end
            if self.resin:hold(self, dt, n, minX) then
                if Input.pressed('special') and not stunned then self:fireSpecial() end
                self:updateBursts(dt, level)
                if inX ~= 0 then self.facing = inX end
                self.frame = n > 0 and 2 or 1
                self.puff = self.puff + (1 - self.puff) * PUFF_SPD * dt
                return
            end
            pJump = n > 0
        end
    end

    -- HIELO: en un bloque, sin control, hasta machacar bastante
    if (self.iceSafeT or 0) > 0 then self.iceSafeT = self.iceSafeT - dt end
    if self.iceBlock then
        if held then Ice.release(self) else
            local n = self:mashPresses(pJump and true or false)
            if stunned then n = 0 end
            if n > 0 then self.puff = 1 + (PUFF_SCALE - 1) * 0.4 end
            local still = Ice.step(self, level, dt, n, minX)
            if self.dying then return end
            self:updateBursts(dt, level)
            self.puff = self.puff + (1 - self.puff) * PUFF_SPD * dt
            if still then return end
            pJump = false
        end
    end

    if self.victory and self.gasBubble then self.gasBubble:pop() end
    -- BURBUJA DE GAS: machacar para salir (la última pulsación la revienta y es un aleteo)
    if self.gasBubble and not stunned and not held then
        local b, n = self.gasBubble, self:mashPresses(pJump and true or false)
        if n > 0 then
            self.gasMash, b.shakeT = (self.gasMash or 0) + n, 0.12
            self.puff = PUFF_SCALE
        end
        pJump = self.gasMash >= b.T.HOLD
        if pJump then b:pop() elseif n > 0 then Sound.play('mudPull', 1.5, 0.6) end
    end

    -- NIEVE ENCIMA: cada aleteo sacude un poco; con JABÓN, al primero (y una plasta de barro también se va)
    local loaded = (self.snowLoad or 0) > 0
    if pJump and not stunned then
        if self:lathered() then
            if loaded or heavy then Sound.play('soapSlip') end
            self.snowLoad, self.heavyT, heavy = loaded and 1 or nil, 0, false
        end
        if loaded then
            self.snowLoad = self.snowLoad - 1
            loaded = self.snowLoad > 0
            Sound.play(loaded and 'deepSnowPull' or 'deepSnowOut')
            require('src/world/entities/base/Entity').emitFx('snow_puff', self.x, self.y - 30)
        end
    end

    -- Aleteo: siempre se puede (no gasta saltos)
    if pJump and not stunned then
        self.vy = FLY_FLAP * (loaded and LOAD_FLAP or heavy and HEAVY_FLAP or 1)
        self.puff = PUFF_SCALE
        Sound.play('jump')
        if self.fx then self.fx('flap_puff', self.x, self.y, self) end
    end
    if Input.pressed('special') and not stunned then self:fireSpecial() end
    self:updateBursts(dt, level)
    -- A los lados: con la ventana, más lo que pida el jugador (hacia atrás, además, lo que avanza la ventana)
    local ws = windowSpeed(level)
    if self.gasBubble then inX = 0 end
    local want = ws + (inX > 0 and FLY_SPD or (inX < 0 and -(FLY_SPD + ws) or 0))
    self.vx = self.vx + (want - self.vx) * math.min(1, FLY_ACC * dt)
    self.vy = math.min(MAX_FALL, self.vy + FLY_GRAVITY * (loaded and LOAD_G or heavy and HEAVY_G or 1) * dt)
    if self.gasBubble then self.vy = -self.gasBubble.T.LIFT end

    -- TIRÓN de lo que aspira o sopla (src/world/systems/Pull.lua): se suma a lo que se mueve este paso, sin quedarse en vx/vy
    -- y los EMPUJONES de aire y de arena (src/world/systems/Push.lua, los mismos que en Aventura). Con el ANCLA, el viento
    -- no lo mueve y el tirón de un jefe es la mitad
    local pvx, pvy = 0, 0
    if level and not held and not self.gasBubble then
        local Push = require 'src/world/systems/Push'
        pvx, pvy = require('src/world/systems/Pull').at(level, self.x, self.y, self)
        if Push.anchored(self) then pvx, pvy = pvx * ANCHOR_PULL, pvy * ANCHOR_PULL end
        pvx = pvx + Push.player(self, level, dt)
    else self.windVx = 0 end
    self:moveSteps(level, (self.vx + pvx) * dt, (self.vy + pvy) * dt)
    if self.dying then return end

    -- No se queda atrás: el borde izquierdo de la ventana lo lleva (si no hay un bloque ni un CUERPO sólido en medio
    -- — un muro agrietado intacto —: entonces, la regla de siempre de AutoScroll — quedarse atrás mata —; antes el borde
    -- lo metía dentro del muro y salía por el otro lado sin romperlo: revisión del Plan 4)
    if minX then
        local px = minX + OUTER_W / 2
        if self.x < minX and not level:collisionAt(px, self.y) and not level:bodyAt(px, self.y, self) then self.x = minX end
    end

    -- Algo sólido debajo o el borde de abajo del nivel (sin suelo: se cae fuera): daño y bote hacia arriba, de vuelta
    -- al nivel (invulnerable, solo el bote)
    -- (se hunde hasta que solo se ve la coronilla — ver edgeDepth —; ahí se queda hasta que el bote lo sube)
    local wet = level and Mud.wet(level, self.x)                       -- (el mar no llega a la cantera: allí, el borde de siempre)
    if wet and not held and not self.gasBubble then Mud.catch(self, level) end
    local depth = level and level.openBottom and not wet and edgeDepth(level)
    local out = depth and self.y >= depth
    if out then self.y = depth end
    if self.onGround or out then
        self.onGround = false
        self.vy = EDGE_HOP
        if not self:isInvulnerable() and self:hurt(1, require('src/player/DamageSource').make('fall')) then return end
    end

    -- Mira hacia la última dirección que pidió a los lados (la del ataque especial; el dibujo se gira con ella)
    if inX ~= 0 then self.facing = inX end
    if self.vy < 0 then
        self.frame, self.animT = 2, 0
    else
        self.animT = (self.animT or 0) + dt
        if self.animT >= 1 / GLIDE_FPS then
            self.animT = self.animT - 1 / GLIDE_FPS
            self.frame = (self.frame == 1) and 3 or 1
        end
    end
    if self.victory then self.frame = require('src/player/PlayerSprite').VICTORY end
    self.puff = self.puff + (1 - self.puff) * PUFF_SPD * dt
end

-- Lo que lo AGARRA o se le echa ENCIMA al tocarlo (`e:grab(pa, level, again)` → true si lo ha hecho): la resina, la burbuja de gas, el chorro
-- de frío, la nieve de una rama. Al final de SU paso y no en el de la entidad: así el cliente en línea también lo predice (0.6.53; con
-- 250 ms de ping, que te cogiera una burbuja eran hasta 86 px de salto). Al repetir un paso (`resim`), lo mismo que la primera vez: la
-- entidad ya no está donde estaba, así que se apunta en el paso (`stepH`, network/Predictor) y se le pide `again`.
local function grabbed(pa, level)
    local h = pa.stepH
    if pa.resim then
        if h and h.grab then h.grab:grab(pa, level, true) end
        return
    end
    for _, e in ipairs(Seen.having(level, 'grab')) do
        if e.alive and e:grab(pa, level) and h then h.grab = e end
    end
end
function PlayerAdventure:updateFlight(dt, level, pJump, inX)
    flightStep(self, dt, level, pJump, inX)
    if level and not (self.dying or self.frozen or self.victory) then grabbed(self, level) end
end

end
