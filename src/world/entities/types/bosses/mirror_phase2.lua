-- src/world/entities/types/bosses/mirror_phase2.lua
-- PARTE de types/bosses/mirror.lua: LA FASE 2 DEL ESPEJO (docs/design/mirror-phase-2.md, docs/bosses/mirror.md).
-- Solo con la prop `zone2` (la zona de la arena de cristal, debajo de la suya). El golpe que lo mataría en la fase 1 NO
-- lo mata (Boss:holdsDeath → onFakeDefeat): finge su derrota y la pelea sigue así —
--   'fake_down'  FAKE_DOWN s: su derrota de siempre (quieto entre explosiones); la zona da un falso «¡jefe derrotado!»
--                (fakeClear) y llueven comida y vidas (level.helpRain, bossdrops); la música se calla
--   'fake_rest'  FAKE_REST s: tumbado con los ojos en X; su fragmento de mentira sube y flota sobre él (solo dibujo)
--   'twist'      TWIST s: la victoria se rompe (mirrorTwist), se levanta, el fragmento vuela a él y luego los de los
--                jugadores (solo dibujo: la partida no cambia) y se ríe
--   'break'      salta y cae en ground pound: el suelo de su arena se hace añicos (cambios de tile 'set'), su zona queda
--                superada SIN evento y los puntos de reaparición pasan a la zona 2
--   'fall2'      cae con todos a la arena de cristal y espera a que estén dentro: entonces la zona 2 empieza su pelea
--                (Boss.startFight → onFightStart → startPhase2) con la vida de `hp2` / `hp2PerPlayer` (fightHp)
-- LA FASE 2: EL ESCUDO DE FRAGMENTOS (el usuario, 2026-12-22: «como el jefe de Sonic con el escudo de burbujas»). Los 8
-- fragmentos le giran alrededor (`shards[i].st` = 'orbit'); tocarlos quita 1. Cada VOLLEY_EVERY s dispara 1 / 2 / 3 (por
-- tercios de vida), los que dan hacia el objetivo: parpadean AIM_T s ('aim', siguen en la órbita), vuelan ('fly',
-- quitan 1) hacia donde está el objetivo al salir y se CLAVAN donde chocan ('stuck', no hacen daño): cada uno deja su
-- HUECO en la órbita. Un pisotón / ground pound solo llega al cuerpo por un hueco (Mirror:interact: ningún fragmento
-- en órbita a menos de GAP_ANGLE del ángulo del jugador). Golpeado, los LLAMA ('back': vuelven sin hacer daño) y gira y
-- dispara más deprisa; si nadie le da en RECALL_AFTER s desde su última ráfaga, los llama solo.
-- Mientras dura todo esto no es activo (ni se le pega ni es sólido ni hace daño), la zona no saca el cristal roto
-- (holdsArena) y no suena música (holdSilence: también entre las dos zonas).
-- Todo es simulación (un jugador y servidor); lo que se dibuja sale del estado y de deadTimer (viajan por red).
return function(Mirror, D)
local Boss, BossZones = D.Boss, D.BossZones

local P2 = {
    FAKE_DOWN = 1.6,         -- s entre explosiones
    FAKE_REST = 3.0,         -- s tumbado (la falsa victoria)
    TWIST = 2.0,             -- s del giro
    TWIST_SHOW = 0.4,        -- s: su fragmento de mentira vuela a él
    TWIST_PULL = 1.2,        -- s: hasta aquí llegan los de los jugadores (desde TWIST_SHOW)
    LAUGH_AT = 1.2,          -- s: empieza a reírse
    RAIN = { food = 3, lives = 1 },
    -- EL ESCUDO DE FRAGMENTOS (fase 2)
    N = 8,                   -- fragmentos
    ORBIT_R = 96,            -- px del centro del cuerpo (1,5 casillas)
    ORBIT_SPD = 1.6,         -- rad/s al empezar; +SPD_HIT por golpe
    SPD_HIT = 0.35,
    VOLLEY_EVERY = 2.6,      -- s entre ráfagas al empezar; −VOLLEY_HIT por golpe, mínimo VOLLEY_MIN
    VOLLEY_HIT = 0.25, VOLLEY_MIN = 1.4,
    AIM_T = 0.4,             -- s parpadeando en la órbita antes de salir
    SHOT_SPD = 900,          -- px/s volando
    FLY_MAX = 3,             -- s como mucho volando (luego se clava donde esté)
    BACK_SPD = 1100,         -- px/s volviendo a la órbita (sin hacer daño)
    RECALL_AFTER = 6,        -- s tras la última ráfaga sin que nadie le dé: los llama solo
    GAP_ANGLE = 0.5,         -- rad: un golpe solo llega al cuerpo sin fragmento en órbita a menos de esto de su ángulo
    BOX = 28,                -- px: lo que toca un fragmento
    DELAY_K = 0.6,           -- su copia, más rápida
    ATTACK_K = 0.8,          -- sus ataques de arena, más a menudo
}
Mirror.P2 = P2
local HOLD = { fake_down = true, fake_rest = true, twist = true, ['break'] = true, fall2 = true }
Mirror.P2_HOLD = HOLD

function Mirror:zone2Id() return tonumber(self.props.zone2) or 0 end
local function zoneById(level, id)
    for _, z in ipairs(level.bossZones or {}) do if z.id == id then return z end end
end

-- ── Ganchos del jefe base (Boss.lua § fase 2) ───────────────────────────────────
function Mirror:holdsDeath() return self:zone2Id() > 0 and not self.p2State end
function Mirror:fightHp()
    local p = self.props
    if self.p2State then return p.hp2 or 10, p.hp2PerPlayer or 0 end
    return p.hp, p.hpPerPlayer
end
function Mirror:hasIntro()
    if self.p2State then return false end           -- (la zona 2 no repite su entrada)
    return Boss.hasIntro(self)
end
function Mirror:holdsArena() return HOLD[self.state] == true end
function Mirror:holdSilence() return HOLD[self.state] == true end

function Mirror:onFakeDefeat()
    local b = self.body
    b.vx, b.gpPhase = 0, nil
    self.chainLeft, self.huntLeft, self.laughPending = 0, 0, false
    self.markX, self.markY = nil, nil
    self.p2State, self.zone1 = 'fake', self.zone
    self.state, self.deadTimer, self.blastN, self.laughN = 'fake_down', 0, 0, 0
    self.fakeClear = true
    local lv = self.levelRef
    if lv and self.zone then lv.helpRain = { zone = self.zone.id, food = P2.RAIN.food, lives = P2.RAIN.lives } end
end

-- ── El paso de la falsa victoria a la arena de cristal ─────────────────────────────
-- true = este paso ya está hecho (updateBoss no sigue)
function Mirror:updatePhase2(dt, level)
    local st = self.state
    if not HOLD[st] then return false end
    self.deadTimer = self.deadTimer + dt
    local t, b = self.deadTimer, self.body
    if st == 'fake_down' then
        -- (como la derrota de siempre — Boss 'dying_hold' —: explosiones alternando con el sonido de daño)
        local n = math.floor(t / self.DEATH_BLAST_EVERY)
        while self.blastN <= n do
            Sound.play(self.blastN % 2 == 0 and 'bossExplode' or 'bossHurt', 0.9 + math.random() * 0.2)
            D.Entity.emitFx('boss_blast', self.x + (math.random() - 0.5) * self.sprW * 0.9,
                                          self.y + (math.random() - 0.5) * self.sprH * 0.8)
            self.blastN = self.blastN + 1
        end
        self:runBody(dt, level, 0)
        if t >= P2.FAKE_DOWN then
            self.state, self.deadTimer = 'fake_rest', 0
            Sound.play('dies2', 0.84)
        end
    elseif st == 'fake_rest' then
        self:runBody(dt, level, 0)
        if t >= P2.FAKE_REST then
            self.state, self.deadTimer, self.laughN = 'twist', 0, 0
            Sound.play('mirrorTwist')
        end
    elseif st == 'twist' then
        local near
        for _, pa in ipairs(level.players or {}) do
            if not near or math.abs(pa.x - self.x) < math.abs(near.x - self.x) then near = pa end
        end
        if near then b.facing = near.x < self.x and -1 or 1 end
        while self.laughN < 5 and t >= P2.LAUGH_AT + (1 / 6) * (1 + self.laughN * 2) do
            Sound.play('mirrorLaugh', 0.92 + math.random() * 0.16)
            self.laughN = self.laughN + 1
        end
        self:runBody(dt, level, 0)
        if t >= P2.TWIST then self.state, self.deadTimer, self.breakJumped = 'break', 0, false end
    elseif st == 'break' then
        -- Salta y, en lo alto, ground pound (su cuerpo de jugador: SALTO y luego AGACHARSE en el aire)
        local jp = not self.breakJumped
        self.breakJumped = true
        local cp = t > 0.1 and b.vy >= 0 and not b.onGround and not b.gpPhase
        self:runBody(dt, level, 0, jp, false, cp)
        if b.gpLanded or (t > 0.4 and b.onGround) then self:breakFloor(level) end
    elseif st == 'fall2' then
        self:runBody(dt, level, 0)
    end
    return true
end

-- El suelo de su arena se hace añicos: de la última fila de la zona 1 hasta justo encima de la zona 2
function Mirror:breakFloor(level)
    local z1, z2 = self.zone1 or self.zone, zoneById(level, self:zone2Id())
    local T = TILE_PX
    local r0 = z1.row + z1.h - 1
    local r1 = z2 and (z2.row - 1) or r0
    level.brokenQueue = level.brokenQueue or {}
    for c = z1.col, z1.col + z1.w - 1 do
        for r = r0, r1 do
            if level:getRaw(c, r) ~= TILE_EMPTY then
                level:setTileRaw(c, r, TILE_EMPTY)
                table.insert(level.brokenQueue, { c, r, TILE_EMPTY, 'set' })
                if r == r0 and c % 2 == 0 then D.Entity.emitFx('mirror_shards', (c - 0.5) * T, (r - 0.5) * T) end
            end
        end
    end
    Sound.play('mirrorFloorBreak')
    -- (su arena queda superada sin «jefe derrotado»: las paredes se van y la cámara sigue a los que caen)
    z1.state = 'cleared'
    if z2 then
        self.zone = z2
        local sx, sy = BossZones.safeSpawn(level, z2)
        sx, sy = sx or (z2.x0 + z2.x1) / 2, sy or (z2.y1 - TILE_PX)
        for _, pa in ipairs(level.players or {}) do pa.spawnX, pa.spawnY = sx, sy end
    end
    self.state, self.deadTimer, self.p2State = 'fall2', 0, 'fall'
end

-- La zona 2 empieza su pelea (Boss.startFight ya le dio la vida de la fase 2: fightHp)
function Mirror:startPhase2()
    self.p2, self.p2State = true, 'fight'
    self:initShards()
    local lv = self.levelRef
    if lv then
        local z2 = zoneById(lv, self:zone2Id())
        if z2 then self.zone = z2 end
        if self.zone1 and self.zone1.state ~= 'cleared' then self.zone1.state = 'cleared' end
        lv.eventCheckpointNow = 2                     -- (reintentar empieza en la fase 2)
    end
end

-- ── El escudo de fragmentos ──────────────────────────────────────────────────────
local TAU = 2 * math.pi
local VOLLEY_STATES = { fight = true, recover = true, perch = true }
local function wrap(a)
    a = a % TAU
    if a > math.pi then a = a - TAU end
    return a
end

function Mirror:initShards()
    self.shards = {}
    for i = 1, P2.N do self.shards[i] = { st = 'orbit', x = self.x, y = self.y, vx = 0, vy = 0, t = 0 } end
    self.orbitA, self.orbitSpd = 0, P2.ORBIT_SPD
    self.volleyT, self.volleyEvery, self.lastVolleyT = 0, P2.VOLLEY_EVERY, nil
    self:updateShards(0, self.levelRef)
end

function Mirror:slotPos(i)
    local a = (self.orbitA or 0) + (i - 1) * TAU / P2.N
    return self.x + math.cos(a) * P2.ORBIT_R, self.y + math.sin(a) * P2.ORBIT_R
end

local function shielding(sh) return sh.st == 'orbit' or sh.st == 'aim' end
local function hurts(sh) return sh.st == 'orbit' or sh.st == 'aim' or sh.st == 'fly' end

-- ¿Tapa el escudo el camino del jugador `pa` al cuerpo? (algún fragmento en órbita cerca de su ángulo)
function Mirror:shieldCovers(pa)
    if not self.shards then return false end
    local a = math.atan2(pa.y - self.y, pa.x - self.x)
    for _, sh in ipairs(self.shards) do
        if shielding(sh) and math.abs(wrap(math.atan2(sh.y - self.y, sh.x - self.x) - a)) < P2.GAP_ANGLE then return true end
    end
    return false
end

-- (en la fase 2 el escudo para los pisotones; lo demás, como siempre)
function Mirror:interact(pa)
    if self.p2 and self:shieldCovers(pa) then return nil end
    return Boss.interact(self, pa)
end

function Mirror:recallShards()
    for _, sh in ipairs(self.shards or {}) do
        if sh.st == 'aim' then sh.st = 'orbit'
        elseif sh.st ~= 'orbit' then sh.st, sh.t = 'back', 0 end
    end
    self.lastVolleyT = nil
end

-- Golpeado en la fase 2: los llama y todo va más deprisa
function Mirror:onHitP2()
    self.orbitSpd = (self.orbitSpd or P2.ORBIT_SPD) + P2.SPD_HIT
    self.volleyEvery = math.max(P2.VOLLEY_MIN, (self.volleyEvery or P2.VOLLEY_EVERY) - P2.VOLLEY_HIT)
    self.volleyT = 0
    self:recallShards()
end

-- La ráfaga: los `n` fragmentos de la órbita que dan hacia el objetivo
function Mirror:volley(level)
    local t = self.target
    if not t then return end
    local r = (self.hpMax or 1) > 0 and self.hp / self.hpMax or 1
    local n = (r > 2 / 3) and 1 or (r > 1 / 3) and 2 or 3
    local a = math.atan2(t.y - self.y, t.x - self.x)
    local list = {}
    for i, sh in ipairs(self.shards) do
        if sh.st == 'orbit' then list[#list + 1] = { i = i, d = math.abs(wrap(math.atan2(sh.y - self.y, sh.x - self.x) - a)) } end
    end
    table.sort(list, function(p, q) return p.d < q.d end)
    for k = 1, math.min(n, #list) do
        local sh = self.shards[list[k].i]
        sh.st, sh.t = 'aim', 0
    end
    if #list > 0 then Sound.play('glassWarn', 1.4) end
    self.volleyT, self.lastVolleyT = 0, self.clock
end

function Mirror:updateShards(dt, level)
    if not self.shards then return end
    self.orbitA = ((self.orbitA or 0) + (self.orbitSpd or 0) * dt) % TAU
    local z = self.zone
    for i, sh in ipairs(self.shards) do
        local st = sh.st
        sh.t = (sh.t or 0) + dt
        if st == 'orbit' or st == 'aim' then
            sh.x, sh.y = self:slotPos(i)
            if st == 'aim' and sh.t >= P2.AIM_T then
                local t = self.target
                local tx, ty = t and t.x or self.x, t and t.y or (self.y + 200)
                local dx, dy = tx - sh.x, ty - sh.y
                local d = math.max(1, math.sqrt(dx * dx + dy * dy))
                sh.st, sh.t, sh.vx, sh.vy = 'fly', 0, dx / d * P2.SHOT_SPD, dy / d * P2.SHOT_SPD
                Sound.play('mirrorWarp', 1.5, 0.5)
            end
        elseif st == 'fly' then
            sh.x, sh.y = sh.x + sh.vx * dt, sh.y + sh.vy * dt
            local out = z and (sh.x < z.x0 or sh.x > z.x1 or sh.y < z.y0 or sh.y > z.y1)
            local solid = level and level:getDefAt(sh.x, sh.y).collision == 'solid'
            if out or solid or sh.t >= P2.FLY_MAX then
                if z then
                    sh.x = math.max(z.x0 + 6, math.min(z.x1 - 6, sh.x))
                    sh.y = math.max(z.y0 + 6, math.min(z.y1 - 6, sh.y))
                end
                sh.st, sh.t = 'stuck', 0
                Sound.play('glassHit', 1.3, 0.6)
            end
        elseif st == 'back' then
            local tx, ty = self:slotPos(i)
            local dx, dy = tx - sh.x, ty - sh.y
            local d = math.sqrt(dx * dx + dy * dy)
            local step = P2.BACK_SPD * dt
            if d <= math.max(step, 12) then sh.st, sh.x, sh.y = 'orbit', tx, ty
            else sh.x, sh.y = sh.x + dx / d * step, sh.y + dy / d * step end
        end
    end
    if dt <= 0 or not level then return end
    -- La ráfaga
    self.volleyT = (self.volleyT or 0) + dt
    if VOLLEY_STATES[self.state] and self.target and self.volleyT >= (self.volleyEvery or P2.VOLLEY_EVERY) then
        self:volley(level)
    end
    -- Nadie le da: los llama solo
    if self.lastVolleyT and self.clock - self.lastVolleyT >= P2.RECALL_AFTER then
        local out = false
        for _, sh in ipairs(self.shards) do if sh.st == 'stuck' or sh.st == 'fly' then out = true end end
        if out then self:recallShards() end
    end
    self:shardHits(level)
end

-- Tocar un fragmento en órbita, apuntando o volando: 1 y un empujón hacia fuera
function Mirror:shardHits(level)
    local h = P2.BOX / 2
    local DS = require 'src/player/DamageSource'
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false and not pa:isInvulnerable() then
            local o = pa:getOuterBounds()
            for _, sh in ipairs(self.shards) do
                if hurts(sh) and sh.x + h > o.x and sh.x - h < o.x + o.w and sh.y + h > o.y and sh.y - h < o.y + o.h then
                    Boss.withPlayer(pa, function() pa:hurt(1, DS.of(self, 'shard')) end)
                    pa:knockback((pa.x >= self.x) and 1 or -1)
                    break
                end
            end
        end
    end
end

-- Lo que dura la risa del giro (para el dibujo: la misma animación que su risa de siempre)
function Mirror:twistLaughTime()
    if self.state == 'twist' and (self.deadTimer or 0) >= P2.LAUGH_AT then return self.deadTimer - P2.LAUGH_AT end
    return nil
end

end
