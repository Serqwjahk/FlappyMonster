-- src/world/entities/types/bosses/armatoste_duel.lua
-- PARTE de types/bosses/armatoste.lua: EL DUELO, su segunda parte (el usuario, 2026-12-23: «al igual que los bosses finales del modo aventura
-- propongo que el evil monster tenga una fase 2 "diferente"»; docs/bosses/armatoste.md § El duelo). El golpe que acabaría con la máquina no
-- acaba con él (Boss:holdsDeath → onFakeDefeat):
--   'p2_break'  la máquina revienta por todas partes      'p2_fall'  se cae a la cantera a trozos, y él detrás; la música se calla
--   'p2_rise'   VUELVE: el Monstruo Malvado en persona, con el rotor a la espalda y su paraguas viejo; se le llena otra barra (DHP)
-- y desde ahí es pequeño, rápido y cruza la arena. Nada le hace daño: el paraguas lo para todo ('clang'), salvo MAREADO ('stalled').
--   EL PELOTEO ('d_serve')  saca una bomba luminosa; devuélvesela y te la DEVUELVE de un paraguazo, más rápida; a la 2ª (a la 3ª, con media
--                           vida) falla, le da en la cara y se marea. La bomba no le quita vida: abre la ventana, como con la máquina
--   ESTOCADA ('d_dash_warn' → 'd_dash')    una línea de él a ti, que se queda fija un poco antes; la recorre y acaba en el otro lado
--   PARAGUAS ('d_throw_warn' → 'd_throw')  lo lanza y vuelve: va por un lado de su camino dibujado y vuelve por el otro
--   MOLINETE ('d_spin')     lo hace girar: ruedas de balas, cada una por los huecos de la anterior
--   CHATARRA ('d_junk')     silba y le devuelven su máquina: trozos con marca y un hueco (traps/junklob.lua); él sigue a lo suyo
-- Vencido, lo de siempre: el paraguas se le da la vuelta y cae a la cantera (AR.fallStep).
-- Lo que se dibuja sale de state + deadTimer + x, y + lo que añade a netPackExtra (`duel`, el camino `path`, `swingT`, `shieldT`).
-- Arte: pack-Sheet, brolly-Sheet (tools/art/bosses/make_armatoste.py), ×6. Música: 'evil_duel_boss'.
return function(AR, C)
local T, Entity, Boss, Machine, imgs, clamp, toward = C.T, C.Entity, C.Boss, C.Machine, C.imgs, C.clamp, C.toward
local TP, rad = TILE_PX, math.rad
local S = 6

local HOLD = { p2_break = true, p2_fall = true, p2_rise = true }
AR.P2_HOLD = HOLD
AR.DUEL_MUSIC = 'evil_duel_boss'
-- (en el cuadro de pack-Sheet, 29x27: el piloto con su esquina en (10, 10); la entidad es el centro del piloto)
local D_ART = { cx = 14.5, cy = 18, s = S, h = 27 }
local D_CABIN = { { 11, 10, 7, 15 }, { 17, 16, 6, 8 } }

local function rage(self) return self.hp <= (self.hpMax or 0) / 2 end
AR.duelRage = rage

-- ── De la máquina al duelo ────────────────────────────────────────────────────
function AR:holdsDeath() return not self.duel end
function AR:onFakeDefeat()
    self:clearMinions()
    self.duel, self.laneY, self.hp, self.plateT = true, nil, 0, nil
    self.blastN, self.landed = 0, false
    self:enter('p2_break')
end
function AR:fightHp()
    if self.duel then return T.DHP, T.DHP_PER_PLAYER end
    return self.props.hp, self.props.hpPerPlayer
end
function AR:musicOverride()
    if self.duel and self.state ~= 'p2_break' then return AR.DUEL_MUSIC end
end
function AR:holdMusic()
    if self.state == 'p2_fall' then return require('src/world/systems/BossZones').SILENCE end
    return false
end
function AR:title()
    if self.duel and self.state ~= 'p2_break' and self.state ~= 'p2_fall' then return require('src/core/Lang')('boss.miniboss1') end
    return Boss.title(self)
end
-- A POR QUIÉN VA: con un jugador, él (como siempre: el más cercano). Con varios en línea, cada ataque va a por otro — `nextOne`: el que
-- lleva más tiempo sin que le toque; a igualdad, el más cercano — y lo mantiene hasta que acaba, también al devolver la bomba: nadie
-- se esconde detrás de los demás (docs/design/flappy-online.md)
function AR:duelTarget(level, nextOne)
    local near = self:nearestPlayer(level)
    local n, here = 0, false
    local function up(pa) return not pa.dying and pa.alive ~= false end
    for _, pa in ipairs(level and level.players or {}) do
        if up(pa) then n = n + 1; here = here or pa == self.foe end
    end
    if n < 2 then self.foe = nil; return near end
    if nextOne or not here then
        self.turns = self.turns or setmetatable({}, { __mode = 'k' })
        local best, bt, bd
        for _, pa in ipairs(level.players) do
            if up(pa) then
                local t, d = self.turns[pa] or 0, math.abs(pa.x - self.x) + math.abs(pa.y - self.y) * 0.3
                if not best or t < bt or (t == bt and d < bd) then best, bt, bd = pa, t, d end
            end
        end
        self.turnN = (self.turnN or 0) + 1
        self.foe, self.turns[best] = best, self.turnN
    end
    return self.foe.decoy or self.foe
end

-- Pasa a ser él: su cuerpo, no el de la máquina
function AR:becomeDuelist()
    self.CABIN, self.ART, self._cabin = D_CABIN, D_ART, nil
    self.outerW, self.outerH, self.innerW, self.innerH = 13 * S, 17 * S, 9 * S, 14 * S
end
function AR:duelRestX(side)
    local zx0, zx1 = self:zb()
    return side > 0 and zx1 - T.D_EDGE or zx0 + T.D_EDGE
end
function AR:duelHover()
    return self:midY() + math.sin(self.swayT * 2 * math.pi / T.D_SWAY_T) * T.D_SWAY
end
function AR:toIdle()
    self:enter('d_idle')
    self.facing, self.path = -self.side, nil
    self.holdT = T.D_HOLD[rage(self) and 2 or 1]
end
function AR:startDuel()
    self.hp, self.inv, self.step = self.hpMax, 0, 0
    self:toIdle()
end

-- ── Golpes ────────────────────────────────────────────────────────────────────
-- (lo que no es su ventana, al paraguas; una bala de su molinete devuelta con la RAQUETA sí le quita 1)
function AR:duelDamage(n, kind)
    if self.state == 'stalled' then
        if not Boss.damage(self, n, kind) then return false end
        if self.state == 'stalled' and kind == 'special' then self.stallEnd = math.min(self.stallEnd or math.huge, self.deadTimer + T.AFTER_HIT) end
        return true
    end
    if kind == 'reflect' then self:stall(); return true end
    if kind == 'racket' then return Boss.damage(self, 1, kind) end
    self.shieldT = 0.35
    self:clang()
    return false
end
-- La bomba devuelta le llega (traps/glowbomb.lua): true = se la devuelve de un paraguazo
function AR:batBack(b)
    if not self.duel or self.state ~= 'd_serve' or (self.rally or 0) + 1 >= T.RALLY[rage(self) and 2 or 1] then return false end
    self.rally, self.swingT = (self.rally or 0) + 1, 0.3
    local pa = self:duelTarget(self.levelRef)
    b.state, b.fuseT, b.deadTimer, b.offT, b.reflectedBy = 'falling', 0, 0, 0.12, nil
    self:lobAt(b, pa, self.rally + 1)
    Sound.play('racketHit')
    Entity.emitFx('sparks', b.x, b.y)
    return true
end
function AR:lobAt(b, pa, k)
    local zx0, zx1, zy0, zy1 = self:zb()
    local tx, ty = pa and pa.x or (zx0 + zx1) / 2, pa and pa.y or (zy0 + zy1) / 2
    b:lob(clamp(tx, zx0 + TP, zx1 - TP), math.min(ty, zy1 - TP), math.max(zy0 + TP * 0.7, math.min(b.y, ty) - T.RALLY_APEX[k] * TP), T.RALLY_G[k])
end
function AR:serve(level, pa)
    local b = self:freeMinion(level, 'glowbomb')
    if not b then return end
    b:appearAt(self.x + self:face() * 40, self.y - 40)
    b.owner, b.fake = self, nil
    self:lobAt(b, pa, 1)
    self.ball = b
    Sound.play('bombLob')
end

-- ── Caminos: la línea de la estocada y la vuelta del paraguas ─────────────────
function AR:aimDash(pa)
    local _, _, zy0, zy1 = self:zb()
    local x1 = self:duelRestX(-self.side)
    local y1 = self.y
    if pa and math.abs(pa.x - self.x) > 120 and (pa.x - self.x) * self:face() > 0 then
        y1 = self.y + (pa.y - self.y) * (x1 - self.x) / (pa.x - self.x)
    elseif pa then y1 = pa.y end
    self.path = { math.floor(self.x), math.floor(self.y), math.floor(x1), math.floor(clamp(y1, zy0 + 90, zy1 - 110)), 1 }
end
function AR:aimThrow(pa)
    local zx0, zx1, zy0, zy1 = self:zb()
    local far = self:face() < 0 and zx0 + 90 or zx1 - 90
    self.path = { math.floor(self.x + self:face() * 40), math.floor(self.y), math.floor(far), math.floor(clamp(pa and pa.y or self.y, zy0 + 200, zy1 - 220)),
                  math.random(2) == 1 and 1 or -1 }
end
-- Dónde está el paraguas con k de su vuelta (0..1)
function AR:brollyAt(k)
    local p = self.path
    if not p then return self.x, self.y end
    local out = (1 - math.cos(2 * math.pi * k)) / 2
    local x = p[1] + (p[3] - p[1]) * out
    local y0 = p[2] + (self.y - p[2]) * k                              -- (él se mece: vuelve a su mano)
    return x, y0 + (p[4] - y0) * math.sin(math.pi * k) ^ 0.5 + p[5] * T.THROW_BOW * math.sin(2 * math.pi * k)
end
function AR:throwK() return clamp((self.deadTimer or 0) / T.THROW_T[rage(self) and 2 or 1], 0, 1) end

-- Una rueda de balas hacia su mitad de la arena; `odd`: por los huecos de la anterior
function AR:ring(level, odd)
    local zx0, zx1 = self:zb()
    local f, n = self:face(), T.RING
    local mx, my = self.x + f * 50, self.y
    for i = 1, n do
        local a = (i - (n + 1) / 2 + (odd and 0.5 or 0)) * T.RING_STEP
        local b = self:freeMinion(level, 'cannonball')
        if b then
            b:appearAt(mx, my)
            b:shoot(mx + math.cos(a) * f * 400, my + math.sin(a) * 400, zx0 - TP, zx1 + TP, T.RING_SPD[rage(self) and 2 or 1])
        end
    end
    Sound.play('cannonFire', 1.4)
end
function AR:callJunk(level, pa)
    local zx0, zx1, _, zy1 = self:zb()
    for i, x in ipairs(self:dropColumns(pa, T.JUNK[rage(self) and 2 or 1])) do
        local e = self:freeMinion(level, 'junklob')
        if e then e:toss((zx0 + zx1) / 2 + (x - (zx0 + zx1) / 2) * 0.4, zy1 + 40, x, (i - 1) * T.JUNK_DELAY) end
    end
    Sound.play('logToss')
end

function AR:nextDuel(pa)
    local deck = T.D_DECK[rage(self) and 2 or 1]
    self.step = self.step % #deck + 1
    local a = deck[self.step]
    if a == 'serve' then self.rally, self.thrown, self.ball = 0, false, nil; self:enter('d_serve')
    elseif a == 'dash' then self:enter('d_dash_warn'); self:aimDash(pa); Sound.play('sawRev', 1.4)
    elseif a == 'throw' then self:enter('d_throw_warn'); self:aimThrow(pa); Sound.play('umbrellaOpen')
    elseif a == 'spin' then self.fired = 0; self:enter('d_spin'); Sound.play('umbrellaOpen')
    else self.thrown = false; self:enter('d_junk'); Sound.play('clawServo') end
end

-- ── Cada paso. true = ya está hecho (updateBoss no sigue) ─────────────────────
function AR:updateDuel(dt, level, t, pa)
    if not self.duel then return false end
    local st = self.state
    local zx0, zx1, zy0, zy1 = self:zb()
    if (self.swingT or 0) > 0 then self.swingT = self.swingT - dt end
    if (self.shieldT or 0) > 0 then self.shieldT = self.shieldT - dt end
    if st == 'p2_break' then
        self.y = self.y + 26 * dt
        local n = math.floor(t / 0.17)
        while self.blastN <= n do
            Sound.play(self.blastN % 2 == 0 and 'bossExplode' or 'bossHurt', 0.9 + math.random() * 0.2)
            Entity.emitFx('boss_blast', self.x + (math.random() - 0.5) * 300, self.y + (math.random() - 0.5) * 200)
            self.blastN = self.blastN + 1
        end
        if t >= T.P2_BREAK then
            self.fleeX0, self.fleeY0 = math.floor(self.x), math.floor(self.y)
            self.x, self.y = self:at(C.PILOT_X + 4.5, C.PILOT_Y + 8)
            self.vy = -620
            self:becomeDuelist()
            self:enter('p2_fall')
            Sound.play('megaFlee')
            Entity.emitFx('boss_big_blast', self.fleeX0, self.fleeY0)
            Entity.emitFx('shake_small', self.x, self.y)
        end
        return true
    elseif st == 'p2_fall' then
        self.vy = self.vy + 1100 * dt
        self.y = self.y + self.vy * dt
        self.x = toward(self.x, (zx0 + zx1) / 2, 120 * dt)
        if self.y > zy1 + 150 and not self.landed then
            self.landed = true
            Sound.play('quarryThud')
            Entity.emitFx('shake_small', self.x, zy1)
            for i = -3, 3 do Entity.emitFx('smoke', self.x + i * 50, zy1 - 10) end
        end
        if t >= T.P2_FALL then
            self.x, self.y, self.vy = (zx0 + zx1) / 2, zy1 + 150, 0
            self.side, self.facing, self.swayT, self.path = 1, -1, 0, nil
            self:scaleHp(self.nFight or 1)
            self.hp = 0
            self:enter('p2_rise')
            Sound.play('engineStart', 1.3)
        end
        return true
    elseif st == 'p2_rise' then
        local k = clamp(t / T.RISE_T, 0, 1)
        k = k * k * (3 - 2 * k)
        self.y = zy1 + 150 + (self:midY() - zy1 - 150) * k
        if t > T.RISE_T then self.x = toward(self.x, self:duelRestX(1), 420 * dt) end
        self.hp = math.floor(self.hpMax * clamp((t - 0.8) / 1.4, 0, 1))
        if t >= T.RISE_T + 0.3 and not self.shook then self.shook = true; Sound.play('umbrellaOpen') end
        self:whirr(dt)
        if t >= T.P2_RISE then self:startDuel() end
        return true
    end

    if st ~= 'stalled' and st ~= 'recover' then self:whirr(dt) end
    -- su sitio
    if st == 'stalled' then
        self.y = toward(self.y, (self.stallY or self.y) + T.DROP, 160 * dt)
        self:puffSmoke(dt)
    elseif st == 'd_idle' or st == 'd_junk' or st == 'd_spin' or st == 'd_throw' or st == 'recover' then
        self.swayT = self.swayT + dt
        self.y = toward(self.y, self:duelHover(), T.D_GLIDE * dt)
        self.x = toward(self.x, self:duelRestX(self.side), T.D_GLIDE * dt)
    end

    if st == 'd_idle' then
        if t >= self.holdT and self:mayAttack(level) then self:nextDuel(self:duelTarget(level, true)) end
    elseif st == 'd_serve' then
        -- (quieto: la bomba devuelta le da si va bien)
        if not self.thrown and t >= T.SERVE_AT then self.thrown = true; self:serve(level, pa) end
        local b = self.ball
        if self.thrown and (not b or not b.alive or b.state == 'exploding' or b.state == 'spent') then
            self.ball, self.laughT = nil, T.LAUGH_DEATH * 0.6
            self:toIdle()
        end
    elseif st == 'd_dash_warn' then
        if t < T.DASH_TRACK then self:aimDash(pa) end
        if t >= T.DASH_WARN[rage(self) and 2 or 1] then self:enter('d_dash'); Sound.play('gustBlow') end
    elseif st == 'd_dash' then
        local p = self.path
        local L = math.max(1, math.sqrt((p[3] - p[1]) ^ 2 + (p[4] - p[2]) ^ 2))
        local k = clamp(t * T.DASH_SPD[rage(self) and 2 or 1] / L, 0, 1)
        self.x, self.y = p[1] + (p[3] - p[1]) * k, p[2] + (p[4] - p[2]) * k
        if k >= 1 then self.side = -self.side; self:toIdle() end
    elseif st == 'd_throw_warn' then
        if t >= T.THROW_WARN then self:enter('d_throw'); Sound.play('gustBlow', 1.2) end
    elseif st == 'd_throw' then
        if self:throwK() >= 1 then Sound.play('umbrellaClose'); self:toIdle() end
    elseif st == 'd_spin' then
        local n = T.RINGS[rage(self) and 2 or 1]
        if self.fired < n and t >= T.SPIN_WARN + self.fired * T.RING_GAP then self.fired = self.fired + 1; self:ring(level, self.fired % 2 == 0) end
        if t >= T.SPIN_WARN + n * T.RING_GAP then self:toIdle() end
    elseif st == 'd_junk' then
        if not self.thrown and t >= 0.5 then self.thrown = true; self:callJunk(level, pa) end
        if t >= 0.9 then self:toIdle() end
    elseif st == 'stalled' then
        if t >= (self.stallEnd or 0) then self:enter('recover'); Sound.play('engineStart', 1.3) end
    elseif st == 'recover' then
        if t >= T.RECOVER then self:toIdle() end
    end
    self:hurtPlayers(level)
    return true
end
function AR:whirr(dt)
    self.puttT = self.puttT - dt
    if self.puttT <= 0 then self.puttT = 0.34; Sound.play('propWhir', 1.15, 0.7) end
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
function AR:drawDash(camX, camY)
    local p = self.path
    if self.state ~= 'd_dash_warn' or not p then return end
    local dx, dy = p[3] - p[1], p[4] - p[2]
    local L = math.max(1, math.sqrt(dx * dx + dy * dy))
    local locked = self.deadTimer >= T.DASH_TRACK
    local run = math.floor(love.timer.getTime() * (locked and 260 or 120)) % 32
    for d = 50 + run, L, 32 do
        local x, y = math.floor((p[1] + dx * d / L - camX) / 4) * 4, math.floor((p[2] + dy * d / L - camY) / 4) * 4
        love.graphics.setColor(0.17, 0.09, 0.07, 1)
        love.graphics.rectangle('fill', x - 10, y - 10, 20, 20)
        love.graphics.setColor(1, locked and 0.36 or 0.78, locked and 0.2 or 0.36, 1)
        love.graphics.rectangle('fill', x - 6, y - 6, 12, 12)
    end
    love.graphics.setColor(1, 1, 1, 1)
end
function AR:drawThrow(camX, camY, now)
    local st = self.state
    if (st ~= 'd_throw_warn' and st ~= 'd_throw') or not self.path then return end
    local k0 = st == 'd_throw' and self:throwK() or 0
    for i = 1, 27 do
        local k = i / 28
        if k > k0 then
            local x, y = self:brollyAt(k)
            x, y = math.floor((x - camX) / 4) * 4, math.floor((y - camY) / 4) * 4
            love.graphics.setColor(0.17, 0.09, 0.07, 1)
            love.graphics.rectangle('fill', x - 6, y - 6, 12, 12)
            love.graphics.setColor(1, 0.88, 0.54, 1)
            love.graphics.rectangle('fill', x - 4, y - 4, 8, 8)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
    if st == 'd_throw' then
        local x, y = self:brollyAt(k0)
        love.graphics.draw(imgs.brolly.image, imgs.brolly.quads[math.floor(now * 14) % 2 + 6], math.floor(x - camX), math.floor(y - camY),
            math.floor(now * 9) % 4 * math.pi / 2, S, S, 16.5, 16.5)
    end
end
-- Qué hace con el paraguas (cuadro de brolly-Sheet; nil = no lo tiene en la mano)
function AR:brollyFrame(now)
    local st = self.state
    if st == 'd_throw' then return nil end
    if (self.shieldT or 0) > 0 then return 5 end
    if (self.swingT or 0) > 0 then return 3 end
    if st == 'd_spin' or st == 'd_throw_warn' then return math.floor(now * 14) % 2 + 6 end
    if st == 'd_dash' then return 4 end
    if st == 'd_dash_warn' or st == 'd_junk' or (st == 'd_serve' and self.deadTimer < T.SERVE_AT) then return 2 end
    return 1
end
function AR:drawDuelist(x, y, now)
    local broken = self:broken()
    if self.state == 'dying_hold' then x = x + math.floor((math.random() * 2 - 1) * 4)
    elseif self.state == 'recover' then x = x + ((math.floor(now * 24) % 2 == 0) and 6 or -6)
    elseif self.state == 'd_dash_warn' then x = x + ((math.floor(now * 30) % 2 == 0) and 2 or -2) end
    local a = self:ghostAlpha()
    if self:face() > 0 then love.graphics.push(); love.graphics.translate(x, 0); love.graphics.scale(-1, 1); love.graphics.translate(-x, 0) end
    local px, py = x - 27, y - 8 * S
    love.graphics.setColor(1, 1, 1, a)
    love.graphics.draw(imgs.pack.image, imgs.pack.quads[broken and 1 or math.floor(now * 18) % 3 + 2], px - 10 * S, py - 10 * S, 0, S, S)
    if self:flashRed() then love.graphics.setColor(1, 0.3, 0.3, a) end
    self:drawPilotAt(px, py, S, function(qx, qy)
        love.graphics.draw(imgs.pilot.image, imgs.pilot.quads[math.floor(now * 6) % 2 + 1], qx, qy, 0, S, S)
    end)
    local f = self:brollyFrame(now)
    if f then love.graphics.draw(imgs.brolly.image, imgs.brolly.quads[f], px - 16 * S, py - 6 * S, 0, S, S) end
    if self:face() > 0 then love.graphics.pop() end
    love.graphics.setColor(1, 1, 1, 1)
end
-- true = ya está dibujado
function AR:renderDuel(camX, camY, x, y, now)
    if not self.duel or self.state == 'p2_break' then return false end
    if self.state == 'p2_fall' then
        local t = self.deadTimer
        local wy = (self.fleeY0 or 0) - 120 * t + self.PART_G * t * t / 2
        love.graphics.draw(imgs.hull.image, imgs.hull.quads[3], math.floor((self.fleeX0 or 0) - camX), math.floor(wy - camY),
            math.floor(math.min(t * 2, 1)) * math.pi / 2, S, S, C.CX, C.CY)
        self:drawFallingParts(imgs.parts, camX, camY)
        love.graphics.draw(imgs.pilot.image, imgs.pilot.quads[4], x - 27, y - 48, 0, S, S)
        require('src/world/entities/base/EvilMonster').drawEyes('hurt', x - 27, y - 48, S, t)
        return true
    end
    self:drawDash(camX, camY)
    self:drawThrow(camX, camY, now)
    self:drawDuelist(x, y, now)
    return true
end
end
