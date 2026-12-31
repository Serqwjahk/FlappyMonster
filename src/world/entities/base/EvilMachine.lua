-- src/world/entities/base/EvilMachine.lua
-- LAS MÁQUINAS DEL MONSTRUO MALVADO: los jefes de zona de la campaña Flappy (Redcóptero, Chupaciénagas, Sopladunas y los que
-- vengan). Lo que tienen en común, una sola vez: nunca se les pisa ni son sólidas, el piloto (risa, dolor, enfado), la chapa
-- que suena cuando un golpe no les hace nada, los trozos que se caen y la HUIDA (nunca muere: 'dying_hold' → 'fleeing' → 'dead').
-- Cada jefe pone, en su clase:
--   T            su tabla de números (aquí se usan LAUGH_AT, LAUGH_T, LAUGH_DEATH, HURT_T, ANGRY_T, FLEE_SPD)
--   CABIN        lo que hace daño al tocarlo: cajas { x, y, w, h } en px de ARTE de su cuadro, mirando a la izquierda
--   strikeFor(pa)  qué golpe le da a quien la toca (hurtPlayers, que llama en su updateBoss, hace el resto)
--   ART          { cx, cy, s[, h] }: el centro del cuadro (px de arte), la escala y su alto (con él, markBox es el dibujo entero)
--   PARTS        los trozos que se caen: { dx, dy, vx, vy, giro }
--   HURT_STATES  estados en los que el piloto está MAREADO (sus ventanas, la derrota): ojos en espiral; REST_POSE su postura de siempre
-- Simulación compartida: el dibujo, solo en los draw*.
local Entity = require 'src/world/entities/base/Entity'
local Boss   = require 'src/world/entities/base/Boss'
local EvilMonster = require 'src/world/entities/base/EvilMonster'
local DamageSource = require 'src/player/DamageSource'
local Seen = require 'src/world/systems/Seen'

local Machine = Entity.extend(Boss, {})
Machine.HURT_STATES = { dying_hold = true }
Machine.REST_POSE = 'hold'
Machine.PART_G = 1400
Machine.PART = 16                                        -- px de arte del cuadro de cada trozo
Machine.CLANG_T = 0.25                                   -- s entre chapa y chapa

-- Una tira de cuadros de assets/images/bosses/<dir>/<name>.png → { image, quads }
function Machine.strip(dir, name, fw, fh)
    local im = love.graphics.newImage('assets/images/bosses/' .. dir .. '/' .. name .. '.png')
    im:setFilter('nearest', 'nearest')
    local q = {}
    for i = 1, math.floor(im:getWidth() / fw) do q[i] = love.graphics.newQuad((i - 1) * fw, 0, fw, fh or im:getHeight(), im:getDimensions()) end
    return { image = im, quads = q }
end

-- ── Reglas de jefe ────────────────────────────────────────────────────────────
function Machine:isDying() return self.state == 'fleeing' or Boss.isDying(self) end
function Machine:isActive() return Boss.isActive(self) and self.state ~= 'fleeing' end
function Machine:releasesZone() return self.state == 'fleeing' or self.state == 'dead' end
function Machine:isSolidBody() return false end          -- (vuela o flota: el contacto lo resuelve él, con daño y empujón)
function Machine:isObstacle() return false end
function Machine:canBeKnocked() return false end
function Machine:canBeStomped() return false end
-- Nunca se le pisa: lo que toca su cuerpo lo hiere updateBoss (Boss.strike). Pura: el cliente predice igual
function Machine:interact(pa) return nil end
function Machine:zb() return self:zoneBounds() end
function Machine:face() return (self.facing or -1) < 0 and -1 or 1 end

-- Las cajas de CABIN en el mundo, en espejo si mira a la derecha
function Machine:contactBoxes()
    local out, f, A = self._cabin or {}, self:face(), self.ART
    self._cabin = out
    for i, c in ipairs(self.CABIN) do
        local b = out[i] or {}
        out[i] = b
        local dx, w = (c[1] - A.cx) * A.s, c[3] * A.s
        if f > 0 then dx = -dx - w end
        b.x, b.y, b.w, b.h = self.x + dx, self.y + (c[2] - A.cy) * A.s, w, c[4] * A.s
    end
    for i = #out, #self.CABIN + 1, -1 do out[i] = nil end          -- (con menos cajas que antes, la que sobra no se queda en el sitio)
    return out
end

-- La flecha, fuera del dibujo ENTERO (el rotor, el piloto y las patas sobresalen de sus cajas): Boss:markBox
function Machine:markBox()
    local A = self.ART
    if not A.h then return Boss.markBox(self) end
    local w = 0
    for _, b in ipairs(self:contactBoxes()) do w = math.max(w, math.abs(b.x - self.x), math.abs(b.x + b.w - self.x)) end
    return self.x, self.y - A.cy * A.s, self.y + (A.h - A.cy) * A.s, w
end

-- Un golpe que no le hace nada: chapa y chispas
function Machine:clang()
    if (self.clangT or 0) > 0 then return end
    self.clangT = self.CLANG_T
    Sound.play('clang')
    Entity.emitFx('sparks', self.x, self.y)
    self:blocked()
end

-- ── El piloto: la risa, el dolor, el enfado ───────────────────────────────────
function Machine:onPlayerDeath(pa)
    if self:isDying() or Boss.INTRO[self.state] or self.state == 'dormant' then return end
    self.laughT = self.T.LAUGH_DEATH
end
-- Los relojes de la risa y de la chapa (updateBoss los llama cada paso)
function Machine:tickPilot(dt)
    if (self.laughT or 0) > 0 then
        local lt = self.T.LAUGH_DEATH - self.laughT
        self.laughT = math.max(0, self.laughT - dt)
        EvilMonster.laughSounds(lt, self.T.LAUGH_DEATH - self.laughT)
    end
    if (self.clangT or 0) > 0 then self.clangT = self.clangT - dt end
end
function Machine:laughTime()
    local T = self.T
    if self.state == 'intro' then
        local lt = self.deadTimer - T.LAUGH_AT
        if lt >= 0 and lt < T.LAUGH_T then return lt end
        return nil
    end
    if (self.laughT or 0) > 0 then return math.max(0, T.LAUGH_DEATH - self.laughT) end
    return nil
end
-- (s desde el último golpe normal; el golpe de una ventana deja más `inv` — un golpe por noqueo — y no cuenta)
function Machine:hitAge()
    if self.inv > 0 and self.inv <= Boss.INV_TIME and not self.ghost then return Boss.INV_TIME - self.inv end
    return nil
end
function Machine:pilotPose()
    if self.HURT_STATES[self.state] then return 'dizzy' end
    local a = self:hitAge()
    if a and a < self.T.HURT_T then return 'hurt' end
    if a and a < self.T.HURT_T + self.T.ANGRY_T then return 'angry' end
    if self:laughTime() then return 'laugh' end
    return self.REST_POSE
end
-- Lo dibuja con la esquina de su cuadro (9x16) en px, py; `rest(px, py)` = su postura de siempre
local pilot, angry
function Machine:drawPilotAt(px, py, s, rest)
    if not pilot then
        pilot = Machine.strip('netcopter', 'pilot-Sheet', 9, 16)
        angry = Machine.strip('netcopter', 'pilot_angry', 11, 16)
    end
    local pose = self:pilotPose()
    if pose == 'laugh' then EvilMonster.drawLaugh(px, py, s, self:laughTime() or 0)
    elseif pose == 'angry' then love.graphics.draw(angry.image, angry.quads[1], px - 2 * s, py, 0, s, s)     -- (el puño, 2 columnas a la izquierda)
    elseif EvilMonster.EYES[pose] then
        love.graphics.draw(pilot.image, pilot.quads[4], px, py, 0, s, s)                                     -- (la cara en blanco: los ojos, aparte)
        EvilMonster.drawEyes(pose, px, py, s, self.deadTimer)
    else rest(px, py) end
end

-- ── Tocarla ───────────────────────────────────────────────────────────────────
-- Cada máquina dice SOLO qué golpe le da a quien la toca: strikeFor(pa) → golpe, sentido, parte[, sonido], o nil. Se le pregunta tal como
-- la veía cada jugador (systems/Seen: en línea va por detrás de lo que hay en el servidor)
function Machine:strikeFor() return nil end
function Machine:boxTouched(ob)                      -- qué caja de contactBoxes toca `ob` (su número), o nil
    for i, b in ipairs(self:contactBoxes()) do if Boss.overlap(ob, b) then return i end end
end
function Machine:hurtPlayers(level)
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false and not pa:isInvulnerable() then
            local hit, dir, part, sound = Seen.by(level, pa, self, self.strikeFor, pa)
            if hit then
                Boss.strike(pa, hit, dir, DamageSource.of(self, part))
                if sound then Sound.play(sound) end
            end
        end
    end
end

-- ── La huida ──────────────────────────────────────────────────────────────────
function Machine:onDeathFall()
    self.fleeX0, self.fleeY0 = math.floor(self.x), math.floor(self.y)
    self:enter('fleeing')
    Sound.play('bossExplode')
    Sound.play('megaFlee')
    Entity.emitFx('boss_big_blast', self.x, self.y)
end
-- Sale por la derecha; fuera de la zona (`halfW` = media anchura de su dibujo), se acaba
function Machine:fleeStep(level, dt, t, halfW)
    self.x = self.x + self.T.FLEE_SPD * dt
    local _, zx1 = self:zb()
    if self.x - halfW > zx1 and self:fleeOver(level, dt, t) then self.state, self.alive = 'dead', false end
end
-- Los trozos que se caen al huir (strip con un cuadro por trozo; giran a cuartos de vuelta)
function Machine:drawFallingParts(parts, camX, camY)
    local t, s, P = self.deadTimer, self.ART.s, self.PART
    if (self.fleeX0 or 0) == 0 or t > 2.5 then return end             -- (0: en línea, «todavía no huye»)
    for i, p in ipairs(self.PARTS) do
        local x = self.fleeX0 + p[1] + p[3] * t
        local y = self.fleeY0 + p[2] + p[4] * t + self.PART_G * t * t / 2
        love.graphics.draw(parts.image, parts.quads[i], math.floor(x - camX), math.floor(y - camY),
            math.floor(p[5] * t * 2) * math.pi / 2, s, s, P / 2, P / 2)
    end
end

return Machine
