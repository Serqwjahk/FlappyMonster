-- src/player/PlayerMirror.lua
-- PARTE de src/player/PlayerAdventure.lua: LOS ATAQUES DEL ESPEJO en manos del jugador (la pelea al revés, «Eres el
-- Espejo»: docs/bosses/mirror_hero.md). Solo en un nivel con `mirrorPlayer` (src/world/level/Level.lua) y mientras pelea
-- su rival (una entidad con `mirrorFoe`: El Monstruo, types/bosses/mirror_hero.lua). Son los del Espejo
-- (types/bosses/mirror.lua), con sus tiempos, pero los decide el jugador:
--   ESPECIAL              → se rompe en cristales ('warp', invulnerable) y aparece en el ESPEJO FLOTANTE sobre el rival
--                           ('portal'): ← → lo mueven (la marca del suelo dice dónde caerá); ESPECIAL o ↓ cae en ground
--                           pound; solo, a los PORTAL_MAX s
--   ↑ + ESPECIAL           → aparece agachado en la plataforma de la arena más cercana al rival ('perch'): ← → mueven la
--                           marca; SALTO o ESPECIAL salta hacia ella y en lo alto cae en ground pound ('leap'); solo, a
--                           los PERCH_MAX s
--   la caída ('dive')      → es su ground pound de siempre. Si le da al rival (Hero:pound pone `mmHit`), bien; si no,
--                           queda ATURDIDO DAZE_T s y el rival salta sobre él (Hero:punish)
--   entre ataques          → RECHARGE s; con el rival en fase 2 / 3 encadena 2 / 3 seguidos sin esperar
-- Además el cuerpo es el del Espejo: un poco más rápido y saltarín, y se dibuja con los colores invertidos.
-- Simulación de un jugador solo (el nivel es de Juego libre, sin online): no viaja en el estado propio.
return function(PlayerAdventure, P)
local fx = P.fx
local Entity = require 'src/world/entities/base/Entity'

local WARP_T, PORTAL_IN = 0.3, 0.25            -- (los del Espejo: WARP_OUT_T, PORTAL_IN_T)
local PORTAL_MAX, PORTAL_SPD, PORTAL_UP = 1.2, 420, 4.5
local PERCH_MAX, MARK_SPD, LEAP_VY = 1.0, 320, -760
local DAZE_T, RECHARGE = 0.8, 2.0
local SPEED_MULT, JUMP_MULT = 1.12, 1.08       -- (el cuerpo del Espejo)
PlayerAdventure.MIRROR = { WARP_T = WARP_T, PORTAL_MAX = PORTAL_MAX, PERCH_MAX = PERCH_MAX, DAZE_T = DAZE_T,
                           RECHARGE = RECHARGE, PORTAL_UP = PORTAL_UP, PORTAL_IN = PORTAL_IN }

-- El rival (vivo y peleando) de este nivel
function PlayerAdventure:mirrorFoe(level)
    -- (la lista por capacidad: lo preguntan el jugador y cada Reflejo, cada paso, con 90 entidades en el nivel)
    for _, e in ipairs(level.liveEntities and Entity.liveWith(level, 'mirrorFoe') or level.entities or {}) do
        if e.mirrorFoe and e.alive and e.zone and e.inFight and e:inFight() then return e end
    end
    return nil
end

local function groundBelow(level, zone, x, y)
    local hit, top = level:landingCross(x, y, zone.y1 + TILE_PX)
    return hit and top or zone.y1
end

-- ¿Puede atacar? (sin recarga pendiente: en una ristra no la hay hasta el último)
function PlayerAdventure:mirrorReady() return (self.mmCd or 0) <= 0 end

-- Empieza un ataque: 'portal' o 'perch'
function PlayerAdventure:mirrorStart(level, foe, kind)
    -- (la ristra: en fase 2 / 3 del rival, 2 / 3 ataques seguidos; la recarga, al acabar el último)
    if (self.mmChain or 0) > 0 then self.mmChain = self.mmChain - 1 else self.mmChain = foe:phase().chain - 1 end
    self.mm = { st = 'warp', t = 0, kind = kind, foe = foe }
    self.vx, self.vy, self.gpPhase, self.crouching = 0, 0, nil, false
    self.mmHit, self.mmDeflect = false, false
    Sound.play('mirrorWarp')
    fx(self, 'mirror_shards', self.x, self.y)
end

function PlayerAdventure:mirrorPortal(level, foe)
    local z, T = foe.zone, TILE_PX
    self.x = math.max(z.x0 + T, math.min(z.x1 - T, foe.x))
    self.y = math.max(z.y0 + T * 1.2, foe.y - PORTAL_UP * T)
    self.vx, self.vy, self.onGround = 0, 0, false
    self.mm.st, self.mm.t = 'portal', 0
    Sound.play('mirrorAppear'); Sound.play('mirrorPortal')
    fx(self, 'mirror_glint', self.x, self.y)
end

-- La plataforma de la arena más cercana al rival (a ≥ 1,5 casillas de él en horizontal); nil si no hay
function PlayerAdventure:mirrorPerch(level, foe)
    local plats, T = foe:arenaPlatforms(level), TILE_PX
    local best, bd
    for _, p in ipairs(plats) do
        local d = math.abs(p.x - foe.x)
        if d >= 1.5 * T and (not bd or d < bd) then best, bd = p, d end
    end
    if not best then return false end
    local ob = self:getOuterBounds()
    local feet = ob.y + ob.h - self.y
    self.x = math.max(best.x0 + self.w, math.min(best.x1 - self.w, best.x))
    self.y = best.top - feet
    self.vx, self.vy, self.onGround = 0, 0, true
    self.facing = (foe.x < self.x) and -1 or 1
    self.mm.st, self.mm.t, self.mm.off = 'perch', 0, 0
    Sound.play('mirrorAppear')
    fx(self, 'mirror_glint', self.x, self.y)
    return true
end

-- Un paso. true = el paso ya está hecho (no sigue el resto de _update)
function PlayerAdventure:updateMirror(dt, level, inX, pJump, pCrouch, locked)
    self.speedMult, self.jumpMult, self.mirrorSkin = SPEED_MULT, JUMP_MULT, true
    if (self.mmCd or 0) > 0 then self.mmCd = math.max(0, self.mmCd - dt) end
    local mm = self.mm
    local foe = (mm and mm.foe and mm.foe.alive and mm.foe:inFight() and mm.foe) or self:mirrorFoe(level)
    if not foe then self.mm = nil end
    if not self.mm and self.mmPass then self.passAbove, self.mmPass = nil, nil end
    if not foe then return false end
    local pSpecial = Input.pressed('special')
    if not mm then
        if pSpecial and not locked and not self.gpPhase and self:mirrorReady() then
            self:mirrorStart(level, foe, Input.down('grab') and 'perch' or 'portal')
            return true
        end
        return false
    end
    mm.t = mm.t + dt
    local z, T = foe.zone, TILE_PX
    -- (el salto atraviesa plataformas solo mientras dura: salto y su caída)
    if self.mmPass and mm.st ~= 'leap' and mm.st ~= 'dive' then self.passAbove, self.mmPass = nil, nil end
    if mm.st == 'warp' then
        self.vx, self.vy = 0, 0
        if mm.t >= WARP_T then
            if not (mm.kind == 'perch' and self:mirrorPerch(level, foe)) then self:mirrorPortal(level, foe) end
        end
        return true
    elseif mm.st == 'portal' then
        self.x = math.max(z.x0 + T, math.min(z.x1 - T, self.x + inX * PORTAL_SPD * dt))
        if inX ~= 0 then self.facing = inX end
        mm.markX, mm.markY = self.x, groundBelow(level, z, self.x, self.y)
        self.frame = 2
        if (mm.t > PORTAL_IN and (pSpecial or pCrouch)) or mm.t >= PORTAL_MAX then
            mm.st, mm.t = 'dive', 0
            self.gpPhase, self.gpT, self.vx, self.vy, self.onGround = 'fall', 0, 0, 0, false
        end
        return true
    elseif mm.st == 'perch' then
        mm.off = math.max(-4 * T, math.min(4 * T, mm.off + inX * MARK_SPD * dt))
        local tx = math.max(z.x0 + T, math.min(z.x1 - T, foe.x + mm.off))
        self.facing = (tx < self.x) and -1 or 1
        mm.markX, mm.markY = tx, groundBelow(level, z, tx, foe.y - T)
        self.crouching, self.frame, self.vx, self.vy = true, 5, 0, 0
        if (mm.t > 0.15 and (pJump or pSpecial)) or mm.t >= PERCH_MAX then
            -- el salto del Espejo: en lo alto, justo sobre la marca (sin chocar con el techo de la zona)
            local ob = self:getOuterBounds()
            local room = ob.y - (z.y0 + 8)
            local rise = math.max(40, math.min(LEAP_VY * LEAP_VY / (2 * ADV_GRAVITY), room))
            local vy = -math.sqrt(2 * ADV_GRAVITY * rise)
            mm.leapVX = (tx - self.x) / (-vy / ADV_GRAVITY)
            self.vy, self.onGround, self.crouching = vy, false, false
            -- (cae en la MARCA, en el suelo del rival, ATRAVESANDO las plataformas que haya por encima, como el salto
            --  del Espejo — `passAbove`, PlayerCollision —: es para lo que existe este ataque; el usuario, 2026-12-19)
            self.passAbove, self.mmPass = mm.markY, true
            self.puff = 1.15
            Sound.play('jump', 0.8)
            mm.st, mm.t = 'leap', 0
        end
        return true
    elseif mm.st == 'leap' then
        self.vy = self.vy + ADV_GRAVITY * dt
        self:moveAndCollide(level, mm.leapVX * dt, self.vy * dt)
        self.facing = mm.leapVX < 0 and -1 or 1
        self.frame = 2
        if self.vy >= 0 or self.onGround or mm.t > 1.5 then
            self.gpPhase, self.gpT, self.vx, self.vy = 'windup', 0, 0, 0
            self.puff = 1.15
            Sound.play('gpStart')
            fx(self, 'gp_start', self.x, self.y)
            mm.st, mm.t = 'dive', 0
        end
        return true
    elseif mm.st == 'dive' then
        -- (la caída es su ground pound: lo lleva _update; aquí solo se mira cómo acabó)
        if self.gpPhase and mm.t < 3 then return false end
        mm.markX = nil
        self.mm = nil
        if self.mmPass then self.passAbove, self.mmPass = nil, nil end
        if self.mmHit then
            Sound.play('mirrorLaugh', 1.1)               -- (el que ríe ahora es él)
        elseif self.mmDeflect then
            -- (el escudo de fragmentos la desvió — la fase 2 de El Monstruo —: rebota, sin aturdirse ni castigo)
        else
            self.stunT = math.max(self.stunT or 0, DAZE_T)
            Sound.play('stunned')
            if foe.punish then foe:punish(level, self) end
        end
        if (self.mmChain or 0) <= 0 then self.mmCd = RECHARGE end
        return false
    end
    return false
end

-- Mientras se rompe / está en el espejo / posado: no le pasa nada (el Espejo tampoco era tocable ahí)
function PlayerAdventure:mirrorSafe()
    local st = self.mm and self.mm.st
    return st == 'warp' or st == 'portal' or st == 'perch'
end

-- ── Dibujo ──
-- Antes del cuerpo: la marca del suelo y el espejo flotante
function PlayerAdventure:drawMirrorUnder(camX, camY)
    local mm = self.mm
    if not mm then return end
    local M = require('src/world/entities/types/bosses/mirror').class
    local now = love.timer.getTime()
    if mm.markX then M.drawMark(math.floor(mm.markX - camX), math.floor(mm.markY - camY), now) end
    if mm.st == 'portal' then
        M.drawPortal(math.floor(self.x - camX), math.floor(self.y - camY), math.min(1, mm.t / PORTAL_IN), now)
    end
    love.graphics.setColor(1, 1, 1, 1)
end
-- Cuánto se estrecha el cuerpo (x, y): rompiéndose, hasta desaparecer; en el espejo, creciendo
function PlayerAdventure:mirrorScale()
    local mm = self.mm
    if not mm then return 1, 1 end
    if mm.st == 'warp' then return 1 - math.min(1, mm.t / WARP_T), 1 end
    if mm.st == 'portal' then local k = math.min(1, mm.t / PORTAL_IN); return k, k end
    return 1, 1
end

end
