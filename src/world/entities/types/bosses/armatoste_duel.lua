-- src/world/entities/types/bosses/armatoste_duel.lua
-- PARTE de types/bosses/armatoste.lua: EL DUELO, su segunda parte (el usuario, 2026-12-23: «al igual que los bosses finales del modo aventura
-- propongo que el evil monster tenga una fase 2 "diferente"»; docs/bosses/armatoste.md § El duelo). El golpe que acabaría con la máquina no
-- acaba con él (Boss:holdsDeath → onFakeDefeat):
--   'p2_break'  la máquina revienta por todas partes      'p2_fall'  se cae a la cantera a trozos, y él detrás; la música se calla
--   'p2_rise'   VUELVE: el Monstruo Malvado en persona, con el rotor a la espalda y su paraguas viejo; se le llena otra barra (DHP)
-- y desde ahí es pequeño y rápido, y NO SE QUEDA EN NINGÚN BORDE: vuela entre puntos de toda la arena y ataca desde donde esté (AR:roam; rehecho en
-- 0.6.85: docs/design/flappy-final-boss-rework.md). Nada le hace daño: el paraguas lo para todo ('clang'), salvo MAREADO ('stalled').
--   EL PELOTEO ('d_serve')  saca una bomba luminosa; devuélvesela y te la DEVUELVE de un paraguazo, más rápida; a la 2ª (a la 3ª, con media
--                           vida) falla, le da en la cara y se marea. La bomba no le quita vida: abre la ventana, como con la máquina
--   ESTOCADAS ('d_dash_warn' → 'd_dash')   una línea de él a ti, que se queda fija un poco antes, y la recorre; de 2 en 2 (de 3 en 3)
--   PARAGUAS ('d_throw_warn' → 'd_throw')  lo lanza y vuelve: va por un lado de su camino dibujado y vuelve por el otro, soltando balas
--   MOLINETE ('d_spin')     lo hace girar: ruedas de balas, cada una por los huecos de la anterior
--   CHATARRA ('d_junk')     silba y le devuelven su máquina: trozos con marca y un hueco (traps/junklob.lua); y encima, otro ataque
--   ESPIRAL ('d_spiral_warn' → 'd_spiral'), CORTINA ('d_curtain_warn' → 'd_curtain'), CRUZ ('d_cross_warn' → 'd_cross'): dibujos de balas
--                           (systems/Barrage.lua): solo cuentan contra la caja pequeña, y las tenues no hacen nada
--   LA TORMENTA ('d_storm_warn' → 'd_storm' → 'd_pant')  al 50 % y al 25 % de su vida — ningún golpe pasa de ahí sin ella — y una vez por ronda
--                           con media vida: se va al centro (una ráfaga aparta a todos), se oscurece el cielo y 7 s de balas. Después, sin
--                           aliento, SIEMPRE saca la bomba
-- Vencido, lo de siempre: el paraguas se le da la vuelta y cae a la cantera (AR.fallStep).
-- Lo que se dibuja sale de state + deadTimer + x, y + lo que añade a netPackExtra (`duel`, el camino `path`, `swingT`, `shieldT`, `dashN`, las balas).
-- Arte: pack-Sheet, brolly-Sheet, orb-Sheet (tools/art/bosses/make_armatoste.py), ×6 (las balas, ×4). Música: 'evil_duel_boss'.
local Barrage = require 'src/world/systems/Barrage'
local Difficulty = require 'src/core/Difficulty'
local Racket  = require 'src/world/systems/Racket'
local Seen    = require 'src/world/systems/Seen'
local DamageSource = require 'src/player/DamageSource'
return function(AR, C)
local T, Entity, Boss, Machine, imgs, clamp, toward = C.T, C.Entity, C.Boss, C.Machine, C.imgs, C.clamp, C.toward
local TP, rad = TILE_PX, math.rad
local S = 6

local HOLD = { turn = true, p2_break = true, p2_fall = true, p2_rise = true }      -- (turn: el giro de media vida, armatoste_rage.lua)
AR.P2_HOLD = HOLD
AR.DUEL_MUSIC = 'evil_duel_boss'
-- (en el cuadro de pack-Sheet, 29x27: el piloto con su esquina en (10, 10); la entidad es el centro del piloto)
local D_ART = { cx = 14.5, cy = 18, s = S, h = 27 }
local D_CABIN = { { 11, 10, 7, 15 }, { 17, 16, 6, 8 } }

local function rage(self) return self.hp <= (self.hpMax or 0) / 2 end
AR.duelRage = rage
-- (qué mitad manda se fija AL EMPEZAR cada ataque: `hard`. Si no, un golpe a mitad de uno le cambiaba la duración y el paraguas daba un salto)
local function pick(self, pair) return pair[self.hard and 2 or 1] end

-- ── De la máquina al duelo ────────────────────────────────────────────────────
function AR:holdsDeath() return not self.duel end
function AR:onFakeDefeat()
    self:clearOver()
    self:clearMinions()
    self.duel, self.laneY, self.hp, self.plateT = true, nil, 0, nil
    self.blastN, self.landed = 0, false
    self:enter('p2_break')
end
-- VUELVE: desde debajo de la pantalla, con su otra barra
function AR:toRise()
    local zx0, zx1, _, zy1 = self:zb()
    self.x, self.y, self.vy = (zx0 + zx1) / 2, zy1 + 150, 0
    self.side, self.facing, self.swayT, self.path = 1, -1, 0, nil
    self:scaleHp(self.nFight or 1)
    self.hp = 0
    self:enter('p2_rise')
    Sound.play('engineStart', 1.3)
end
-- EMPEZAR YA EN EL DUELO (Boss:askPhase; la tarjeta «FASE 2» del Juego Libre): sin entrada ni máquina, al empezar la pelea sube él
function AR:startInPhase(n, level)
    self.skipTo = n
    level.eventCheckpointNow = n                    -- (y reintentar, otra vez aquí)
    return true
end
function AR:hasIntro() return not self.skipTo and Boss.hasIntro(self) end
function AR:openWithDuel()
    self.duel, self.laneY, self.blastN, self.landed = true, nil, 0, true
    self:becomeDuelist()
    self:toRise()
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
-- Lo más cerca que pasa alguien del tramo de (x0, y0) a (x1, y1)
local function clearance(level, x0, y0, x1, y1)
    local best, dx, dy = math.huge, x1 - x0, y1 - y0
    local L2 = math.max(1, dx * dx + dy * dy)
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false then
            local k = clamp(((pa.x - x0) * dx + (pa.y - y0) * dy) / L2, 0, 1)
            best = math.min(best, math.sqrt((pa.x - x0 - dx * k) ^ 2 + (pa.y - y0 - dy * k) ^ 2))
        end
    end
    return best
end
-- Un punto de la arena — `x0, x1, y0, y1`: qué parte de ella, 0..1 — lejos de donde está y sin pasar por encima de nadie
function AR:duelWay(level, x0, x1, y0, y1)
    local zx0, zx1, zy0, zy1 = self:zb()
    local best
    for _ = 1, 10 do
        local x = zx0 + (zx1 - zx0) * (x0 + math.random() * (x1 - x0))
        local y = zy0 + (zy1 - zy0) * (y0 + math.random() * (y1 - y0))
        local v = math.min(clearance(level, self.x, self.y, x, y), T.D_CLEAR) * 2 + math.min(math.abs(x - self.x) + math.abs(y - self.y), 420)
        if not best or v > best then best, self.wayX, self.wayY = v, x, y end
    end
    self.wayT = T.D_WAY_T
end
-- VUELA entre esos puntos (`k` = a qué parte de su velocidad), siempre de cara a quien toca
function AR:roam(dt, level, pa, k)
    self.wayT = (self.wayT or 0) - dt
    local dx, dy = (self.wayX or self.x) - self.x, (self.wayY or self.y) - self.y
    local d = math.sqrt(dx * dx + dy * dy)
    if not self.wayX or self.wayT <= 0 or d < 30 then
        local a = T.D_AREA
        self:duelWay(level, a[1], a[2], a[3], a[4])
        dx, dy = self.wayX - self.x, self.wayY - self.y
        d = math.max(1, math.sqrt(dx * dx + dy * dy))
    end
    local v, s = pick(self, T.D_FLY) * k, math.min(1, T.D_STEER * dt)
    self.cvx, self.cvy = self.cvx + (dx / d * v - self.cvx) * s, self.cvy + (dy / d * v - self.cvy) * s
    self.x, self.y = self.x + self.cvx * dt, self.y + self.cvy * dt
    if self.state ~= 'd_throw' then self:lookAt(pa) end
end
function AR:lookAt(pa)
    if pa and math.abs(pa.x - self.x) > 40 then self.facing = pa.x < self.x and -1 or 1; self.side = -self.facing end
end
-- Va derecho a (wayX, wayY); true = ya está
function AR:flyTo(dt)
    local dx, dy = self.wayX - self.x, self.wayY - self.y
    local d = math.sqrt(dx * dx + dy * dy)
    local s = T.D_GLIDE * dt
    if d <= s then self.x, self.y = self.wayX, self.wayY return true end
    self.x, self.y = self.x + dx / d * s, self.y + dy / d * s
    return false
end
function AR:toIdle(rest)
    self:enter('d_idle')
    self.path, self.wayX, self.cvx, self.cvy = nil, nil, 0, 0
    self.holdT = rest or pick(self, T.D_HOLD)
end
function AR:startDuel()
    self.hp, self.inv, self.step, self.dashN = self.hpMax, 0, 0, 0
    self.stormDue, self.sinceStorm, self.overN = false, 0, 0
    self:toIdle()
end

-- ── Golpes ────────────────────────────────────────────────────────────────────
-- Los dos momentos que ningún golpe se salta: la mitad y la cuarta parte de su vida. Ahí espera una tormenta
function AR:stormAt()
    local half, quarter = math.floor(self.hpMax / 2), math.max(1, math.floor(self.hpMax / 4))
    return self.hp > half and half or self.hp > quarter and quarter or 0
end
function AR:duelHurt(n, kind)
    if self.stormDue then self:clang() return false end                 -- (hasta que la tormenta pase, ni uno más)
    local stop = self:stormAt()
    if not Boss.damage(self, math.min(n or 1, self.hp - stop), kind) then return false end
    if stop > 0 and self.hp <= stop then self.stormDue = true end
    return true
end
-- (lo que no es su ventana, al paraguas; una bala de su molinete devuelta con la RAQUETA sí le quita 1)
function AR:duelDamage(n, kind)
    if self.state == 'stalled' then
        if not self:duelHurt(n, kind) then return false end
        if self.state == 'stalled' and kind == 'special' then self.stallEnd = math.min(self.stallEnd or math.huge, self.deadTimer + T.AFTER_HIT) end
        return true
    end
    if kind == 'reflect' and not self.stormDue then self:stall(); return true end
    if kind == 'racket' then return self:duelHurt(1, kind) end
    self.shieldT = 0.35
    self:clang()
    return false
end
-- La bomba devuelta le llega (traps/glowbomb.lua): true = se la devuelve de un paraguazo
function AR:batBack(b)
    if not self.duel or self.state ~= 'd_serve' or (self.rally or 0) + 1 >= pick(self, T.RALLY) then return false end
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
-- De él a ti, y sigue hasta el borde de la arena (a 28 px: arrimado a la pared también te alcanza)
function AR:aimDash(pa)
    local zx0, zx1, zy0, zy1 = self:zb()
    local dx, dy = self:face(), 0
    if pa then
        dx, dy = pa.x - self.x, pa.y - self.y
        local d = math.sqrt(dx * dx + dy * dy)
        if d < 1 then dx, dy, d = self:face(), 0, 1 end
        dx, dy = dx / d, dy / d
    end
    local function upTo(v, dir, lo, hi) return dir > 0 and (hi - v) / dir or dir < 0 and (lo - v) / dir or math.huge end
    local L = math.max(0, math.min(upTo(self.x, dx, zx0 + 28, zx1 - 28), upTo(self.y, dy, zy0 + 50, zy1 - 110)))
    self.path = { math.floor(self.x), math.floor(self.y), math.floor(self.x + dx * L), math.floor(self.y + dy * L), 1 }
    if math.abs(dx) > 0.1 then self.facing = dx < 0 and -1 or 1; self.side = -self.facing end
end
function AR:pathLen() local p = self.path; return math.max(1, math.sqrt((p[3] - p[1]) ^ 2 + (p[4] - p[2]) ^ 2)) end
function AR:aimThrow(pa)
    local zx0, zx1, zy0, zy1 = self:zb()
    self:lookAt(pa)
    local far = self:face() < 0 and zx0 + 90 or zx1 - 90
    self.path = { math.floor(self.x + self:face() * 40), math.floor(self.y), math.floor(far), math.floor(clamp(pa and pa.y or self.y, zy0 + 200, zy1 - 220)),
                  math.random(2) == 1 and 1 or -1 }
end
-- Dónde está el paraguas con k de su vuelta (0..1)
function AR:brollyAt(k)
    local p = self.path
    if not p then return self.x, self.y end
    local out = (1 - math.cos(2 * math.pi * k)) / 2
    local x0, y0 = p[1] + (self.x + self:face() * 40 - p[1]) * k, p[2] + (self.y - p[2]) * k       -- (él no para: vuelve a su mano)
    local x = x0 + (p[3] - x0) * out
    return x, y0 + (p[4] - y0) * math.sin(math.pi * k) ^ 0.5 + p[5] * T.THROW_BOW * math.sin(2 * math.pi * k)
end
-- Lo que suelta por el camino: dos balas, arriba y abajo
function AR:shedBalls(level, k)
    local zx0, zx1 = self:zb()
    local x, y = self:brollyAt(k)
    for d = -1, 1, 2 do
        local b = self:freeMinion(level, 'cannonball')
        if b then b:appearAt(x, y); b:shoot(x + self:face() * 60, y + d * 400, zx0 - TP, zx1 + TP, T.THROW_SPD) end
    end
    Sound.play('cannonFire', 1.6)
end
function AR:throwK() return clamp((self.deadTimer or 0) / pick(self, T.THROW_T), 0, 1) end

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
            b:shoot(mx + math.cos(a) * f * 400, my + math.sin(a) * 400, zx0 - TP, zx1 + TP, pick(self, T.RING_SPD))
        end
    end
    Sound.play('cannonFire', 1.4)
end
function AR:callJunk(level, pa)
    local zx0, zx1, _, zy1 = self:zb()
    for i, x in ipairs(self:dropColumns(pa, pick(self, T.JUNK))) do
        local e = self:freeMinion(level, 'junklob')
        if e then e:toss((zx0 + zx1) / 2 + (x - (zx0 + zx1) / 2) * 0.4, zy1 + 40, x, (i - 1) * T.JUNK_DELAY) end
    end
    Sound.play('logToss')
end

-- Un ataque. `over` = va encima de la chatarra
function AR:duelAttack(a, level, pa)
    self.hard = rage(self)
    if a ~= 'serve' then Barrage.cut(self) end                           -- (lo que queda de un dibujo de balas solo se cruza con la bomba)
    if a == 'serve' then self.rally, self.thrown, self.ball = 0, false, nil; self:enter('d_serve')
    elseif a == 'dash' then self.dashN = 1; self:enter('d_dash_warn'); self:aimDash(pa); Sound.play('sawRev', 1.4)
    elseif a == 'cross' then self:enter('d_cross_warn'); self:aimDash(pa); Sound.play('orbCharge', 1.3)
    elseif a == 'throw' then self.fired = 0; self:enter('d_throw_warn'); self:aimThrow(pa); Sound.play('umbrellaOpen')
    elseif a == 'spin' then self.fired = 0; self:enter('d_spin'); Sound.play('umbrellaOpen')
    elseif a == 'spiral' then self:enter('d_spiral_warn'); self:duelWay(level, 0.36, 0.64, 0.4, 0.52); Sound.play('orbCharge')
    elseif a == 'curtain' then self:enter('d_curtain_warn'); self:duelWay(level, 0.3, 0.7, 0.16, 0.16); Sound.play('orbCharge', 0.85)
    elseif a == 'storm' then
        local zx0, zx1, zy0, zy1 = self:zb()
        self.stormDue, self.sinceStorm = false, 0
        self:enter('d_storm_warn')
        self.wayX, self.wayY = (zx0 + zx1) / 2, zy0 + (zy1 - zy0) * T.STORM_Y
        self:clearMinions()
        Sound.play('stormRise')
    else self.thrown = false; self:enter('d_junk'); Sound.play('clawServo') end
end
function AR:nextDuel(level, pa)
    self.sinceStorm = self.sinceStorm + 1
    if self.stormDue then self.step = 0; return self:duelAttack('storm', level, pa) end
    self.hard = rage(self)
    local deck = pick(self, T.D_DECK)
    self.step = self.step % #deck + 1
    local a = deck[self.step]
    if a == 'storm' and self.sinceStorm < T.STORM_GAP then self.step = 1; a = deck[1] end       -- (acaba de haber una)
    self:duelAttack(a, level, pa)
end
-- Lo que toca a alguien: la bala se rompe en él. Con la RAQUETA (subiendo), sin daño — pero a estas no se las devuelve —
function AR:hurtWithOrbs(level)
    if #self.orbs == 0 then return end
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false and not pa:isInvulnerable() then
            local b, id, x, y = Seen.by(level, pa, self, Barrage.hit, pa:getInnerBounds())
            if b then
                b.gone[id] = true
                Entity.emitFx('sparks', x, y)
                if Racket.ready(pa) then pa.racketT = 0.25; Sound.play('racketHit')
                else Boss.strike(pa, T.HIT_ORB, pa.x < x and -1 or 1, DamageSource.of(self, 'body')) end
            end
        end
    end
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
            self:toRise()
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
    Barrage.step(self, Difficulty.even(self, dt))
    if self.stormDue and st == 'd_serve' then                             -- (una bala devuelta lo ha dejado en el 50 % o el 25 %: la tormenta, ya)
        self.ball = nil
        self:toIdle(0)
        return true
    end
    if st == 'stalled' then
        self.y = toward(self.y, math.min((self.stallY or self.y) + T.DROP, zy1 - 120), 160 * dt)
        self:puffSmoke(dt)
    elseif T.D_PACE[st] then self:roam(dt, level, pa, T.D_PACE[st]) end

    if st == 'd_idle' then
        if t >= self.holdT and self:mayAttack(level) then self:nextDuel(level, self:duelTarget(level, true)) end
    elseif st == 'd_serve' then
        if not self.thrown and t >= T.SERVE_AT then self.thrown = true; self:serve(level, pa) end
        local b = self.ball
        if self.thrown and (not b or not b.alive or b.state == 'exploding' or b.state == 'spent') then
            self.ball, self.laughT = nil, T.LAUGH_DEATH * 0.6
            self:toIdle()
        end
    elseif st == 'd_dash_warn' then
        local again = self.dashN > 1
        if t < (again and T.DASH_TRACK2 or T.DASH_TRACK) then self:aimDash(pa) end
        if t >= pick(self, again and T.DASH_WARN2 or T.DASH_WARN) then self:enter('d_dash'); Sound.play('gustBlow') end
    elseif st == 'd_cross_warn' then
        if t < T.DASH_TRACK then self:aimDash(pa) end
        if t >= T.CROSS_WARN then
            local p = self.path
            self:enter('d_cross')
            Barrage.start(self, 'cross', p[1], p[2], p[3], p[4], pick(self, T.CROSS_N))
            self.opened = false
            Sound.play('gustBlow')
        end
    elseif st == 'd_dash' or st == 'd_cross' then
        local p = self.path
        local k = clamp(t * (st == 'd_cross' and Barrage.T.cross.SPD or pick(self, T.DASH_SPD)) / self:pathLen(), 0, 1)
        self.x, self.y = p[1] + (p[3] - p[1]) * k, p[2] + (p[4] - p[2]) * k
        if st == 'd_dash' and k >= 1 then
            if self.dashN < pick(self, T.DASH_N) then self.dashN = self.dashN + 1; self:enter('d_dash_warn'); self:aimDash(pa); Sound.play('sawRev', 1.6)
            else self:toIdle() end
        elseif st == 'd_cross' and t >= self:pathLen() / Barrage.T.cross.SPD + Barrage.T.cross.WAIT then
            Sound.play('orbShot', 0.8)
            self:toIdle(T.ORB_REST)
        end
    elseif st == 'd_throw_warn' then
        if t >= T.THROW_WARN then self:enter('d_throw'); Sound.play('gustBlow', 1.2) end
    elseif st == 'd_throw' then
        local k = self:throwK()
        if self.fired < #T.THROW_AT and k >= T.THROW_AT[self.fired + 1] then self.fired = self.fired + 1; self:shedBalls(level, k) end
        if k >= 1 then Sound.play('umbrellaClose'); self:toIdle() end
    elseif st == 'd_spin' then
        local n = pick(self, T.RINGS)
        if self.fired < n and t >= T.SPIN_WARN + self.fired * T.RING_GAP then self.fired = self.fired + 1; self:ring(level, self.fired % 2 == 0) end
        if t >= T.SPIN_WARN + n * T.RING_GAP then self:toIdle() end
    elseif st == 'd_junk' then
        if not self.thrown and t >= 0.5 then self.thrown = true; self:callJunk(level, pa) end
        if t >= 0.9 then                                                  -- (y con la chatarra en el aire, otro)
            self.overN = self.overN % #T.JUNK_OVER + 1
            self:duelAttack(T.JUNK_OVER[self.overN], level, pa)
        end
    elseif st == 'd_spiral_warn' or st == 'd_curtain_warn' or st == 'd_storm_warn' then
        local there = self:flyTo(dt)
        self:lookAt(pa)
        if there and t >= (st == 'd_storm_warn' and T.STORM_WARN or T.ORB_WARN) then self:openFire(st) end
    elseif st == 'd_spiral' or st == 'd_storm' then
        if t >= self.fired * T.ORB_BEAT then self.fired = self.fired + 1; Sound.play('orbShot', 0.95 + (self.fired % 3) * 0.05) end
        if t >= Barrage.T[st:sub(3)].T then
            if st == 'd_storm' then Barrage.cut(self); self:enter('d_pant'); Sound.play('umbrellaClose')
            else self:toIdle(T.ORB_REST) end
        end
    elseif st == 'd_curtain' then
        local gap, n = Barrage.T.curtain.GAP_T, self.rows
        if self.fired < n and t >= self.fired * gap then self.fired = self.fired + 1; Sound.play('orbShot', 0.8) end
        if t >= n * gap then self:toIdle(T.ORB_REST) end
    elseif st == 'd_pant' then
        self.y = self.y + math.sin(t * 9) * 22 * dt
        if t >= T.PANT then self.step = 1; self:duelAttack('serve', level, self:duelTarget(level, true)) end
    elseif st == 'stalled' then
        if t >= (self.stallEnd or 0) then self:enter('recover'); Sound.play('engineStart', 1.3) end
    elseif st == 'recover' then
        if t >= T.RECOVER then self:toIdle() end
    end
    self:hurtPlayers(level)
    self:hurtWithOrbs(level)
    return true
end
-- Vencido, sus balas acaban de deshacerse (Boss:update no llega a updateBoss en 'dying_hold')
function AR:update(dt, level)
    if self.duel and (self.state == 'dying_hold' or self.state == 'fleeing') then Barrage.step(self, dt) end
    return Machine.update(self, dt, level)
end
-- En su sitio: empieza el dibujo
function AR:openFire(st)
    local zx0, zx1 = self:zb()
    self.fired = 0
    if st == 'd_spiral_warn' then self:enter('d_spiral'); Barrage.start(self, 'spiral', self.x, self.y)
    elseif st == 'd_curtain_warn' then self:enter('d_curtain'); self.rows = Barrage.start(self, 'curtain', self.x, self.y, zx0, zx1, pick(self, T.CURTAIN_N)).n
    else self:enter('d_storm'); Barrage.start(self, 'storm', self.x, self.y) end
end
-- La ráfaga que aparta a todos del centro antes de la tormenta; y mientras gira el paraguas (tormenta y espiral), un viento pegado a él más
-- fuerte de lo que se vuela: sus balas nacen tenues y, sin él, arrimado a su lado no te daba ninguna
local WIND = { d_storm = true, d_spiral = true }
function AR:duelPull(x, y)
    local wind = WIND[self.state]
    if not wind and self.state ~= 'd_storm_warn' then return nil end
    local dx, dy = x - self.x, y - self.y
    local d = math.sqrt(dx * dx + dy * dy)
    if d >= (wind and T.WIND_R or T.GUST_R) then return nil end
    if d < 1 then dx, dy, d = 1, 0, 1 end
    local v = wind and T.WIND * math.min(1, (T.WIND_R - d) / 25) or T.GUST * math.min(1, self.deadTimer / 0.4) * math.sqrt(1 - d / T.GUST_R)
    return dx / d * v, dy / d * v
end
function AR:whirr(dt)
    self.puttT = self.puttT - dt
    if self.puttT <= 0 then self.puttT = 0.34; Sound.play('propWhir', 1.15, 0.7) end
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
function AR:drawDash(camX, camY)
    if (self.state == 'd_dash_warn' or self.state == 'd_cross_warn') and self.path then
        self:dots(self.path, self.deadTimer >= ((self.dashN or 1) > 1 and self.state == 'd_dash_warn' and T.DASH_TRACK2 or T.DASH_TRACK), camX, camY)
    end
end
-- La estela: él mismo, tres veces, cada vez más tenue
function AR:drawTrail(camX, camY, now)
    if (self.state ~= 'd_dash' and self.state ~= 'd_cross') or not self.path then return end
    local p, L = self.path, self:pathLen()
    local spd = self.state == 'd_cross' and Barrage.T.cross.SPD or pick(self, T.DASH_SPD)
    for i = 3, 1, -1 do
        local d = self.deadTimer * spd - i * 46
        if d > 0 and d < L then
            self:drawDuelist(math.floor(p[1] + (p[3] - p[1]) * d / L - camX), math.floor(p[2] + (p[4] - p[2]) * d / L - camY), now, 0.42 - i * 0.1)
        end
    end
end
-- La ráfaga: rachas que salen de él hacia fuera
function AR:drawGust(camX, camY, now)
    local wind = WIND[self.state]
    if not wind and self.state ~= 'd_storm_warn' then return end
    local a, far = wind and 0.7 or math.min(1, self.deadTimer / 0.4), wind and T.WIND_R or T.GUST_R - 20
    for i = 0, wind and 13 or 27 do
        local k = (now * 1.6 + i * 0.618) % 1
        local ang, d = i * 2.399, 50 + k * (far - 90)
        love.graphics.setColor(1, 1, 1, 0.8 * a * math.sin(k * math.pi))
        for j = 0, 3 do
            local r = d + j * 12
            love.graphics.rectangle('fill', math.floor((self.x + math.cos(ang) * r - camX) / 4) * 4, math.floor((self.y + math.sin(ang) * r - camY) / 4) * 4, 12, 8)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end
-- EL CIELO DE LA TORMENTA: se oscurece todo lo de detrás (Entities.renderBack), y relampaguea
function AR:stormDark()
    local st, t = self.state, self.deadTimer or 0
    if st == 'd_storm_warn' then return clamp(t / T.STORM_WARN, 0, 1) end
    if st == 'd_storm' then return 1 end
    if st == 'd_pant' then return clamp(1 - t / T.PANT, 0, 1) end
    return 0
end
function AR:renderBack()
    local a = self.duel and self:stormDark() or 0
    if a <= 0 then return end
    love.graphics.setColor(0.07, 0.03, 0.16, 0.72 * a)
    love.graphics.rectangle('fill', 0, 0, WINDOW_W, WINDOW_H)
    local f = (self.deadTimer * 0.55) % 1
    if self.state == 'd_storm' and f < 0.05 then
        love.graphics.setColor(0.75, 0.6, 1, 0.16)
        love.graphics.rectangle('fill', 0, 0, WINDOW_W, WINDOW_H)
    end
    love.graphics.setColor(1, 1, 1, 1)
end
-- Las balas, por encima de todo: nada las tapa
function AR:renderOverlay(camX, camY)
    if not self.duel or not self.orbs or #self.orbs == 0 then return end
    AR.loadAssets()
    Barrage.draw(self, camX, camY, imgs.orb, 9, 4)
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
    if st == 'd_spiral' or st == 'd_storm' or st == 'd_storm_warn' or st == 'd_spiral_warn' then return math.floor(now * 18) % 2 + 6 end
    if st == 'd_curtain' then return math.floor(now * 10) % 2 + 1 end
    if st == 'd_dash' or st == 'd_cross' then return 4 end
    if st == 'd_dash_warn' or st == 'd_cross_warn' or st == 'd_curtain_warn' or st == 'd_junk' or (st == 'd_serve' and self.deadTimer < T.SERVE_AT) then return 2 end
    return 1
end
local OVER = { d_spiral_warn = true, d_spiral = true, d_storm_warn = true, d_storm = true }
function AR:drawDuelist(x, y, now, ghost)
    local broken = self:broken()
    if self.state == 'dying_hold' then x = x + math.floor((math.random() * 2 - 1) * 4)
    elseif self.state == 'recover' then x = x + ((math.floor(now * 24) % 2 == 0) and 6 or -6)
    elseif self.state == 'd_dash_warn' or self.state == 'd_cross_warn' then x = x + ((math.floor(now * 30) % 2 == 0) and 2 or -2) end
    local a = ghost or self:ghostAlpha()
    if self:face() > 0 then love.graphics.push(); love.graphics.translate(x, 0); love.graphics.scale(-1, 1); love.graphics.translate(-x, 0) end
    local px, py = x - 27, y - 8 * S
    love.graphics.setColor(1, 1, 1, a)
    love.graphics.draw(imgs.pack.image, imgs.pack.quads[broken and 1 or math.floor(now * 18) % 3 + 2], px - 10 * S, py - 10 * S, 0, S, S)
    if self:flashRed() then love.graphics.setColor(1, 0.3, 0.3, a) end
    self:drawPilotAt(px, py, S, function(qx, qy)
        love.graphics.draw(imgs.pilot.image, imgs.pilot.quads[math.floor(now * 6) % 2 + 1], qx, qy, 0, S, S)
    end)
    local f = self:brollyFrame(now)
    if f then
        local up = OVER[self.state] and 21 * S or 0                                  -- (dándole vueltas por encima de la cabeza)
        love.graphics.draw(imgs.brolly.image, imgs.brolly.quads[f], px - 16 * S + (up > 0 and 4 * S or 0), py - 6 * S - up, 0, S, S)
    end
    if self:face() > 0 then love.graphics.pop() end
    love.graphics.setColor(1, 1, 1, 1)
end
-- true = ya está dibujado
function AR:renderDuel(camX, camY, x, y, now)
    if not self.duel or self.state == 'p2_break' then return false end
    if self.state == 'p2_fall' then
        local t = self.deadTimer
        local wy = (self.fleeY0 or 0) - 120 * t + self.PART_G * t * t / 2
        love.graphics.draw(imgs.hull.image, imgs.hull.quads[15], math.floor((self.fleeX0 or 0) - camX), math.floor(wy - camY),
            math.floor(math.min(t * 2, 1)) * math.pi / 2, S, S, C.CX, C.CY)
        self:drawFallingParts(imgs.parts, camX, camY)
        love.graphics.draw(imgs.pilot.image, imgs.pilot.quads[4], x - 27, y - 48, 0, S, S)
        require('src/world/entities/base/EvilMonster').drawEyes('hurt', x - 27, y - 48, S, t)
        return true
    end
    self:drawDash(camX, camY)
    self:drawThrow(camX, camY, now)
    self:drawGust(camX, camY, now)
    self:drawTrail(camX, camY, now)
    self:drawDuelist(x, y, now)
    return true
end
end
