-- src/world/entities/types/bosses/mirror_phase2.lua
-- PARTE de types/bosses/mirror.lua: LA FASE 2 DEL ESPEJO (docs/design/mirror-phase-2.md, docs/bosses/mirror.md).
-- Solo con la prop `zone2` (la zona de la arena de cristal, debajo de la suya). El golpe que lo mataría en la fase 1 NO
-- lo mata (Boss:holdsDeath → onFakeDefeat): finge su derrota y la pelea sigue así —
--   SU MUERTE DE SIEMPRE (el usuario, 2026-12-22: «que su animación y secuencia de muerte normal se mantenga»):
--   'fake_down'  DEATH_HOLD s: quieto entre explosiones, en rojo (Boss 'dying_hold'); la música de la pelea sigue
--   'fake_fall'  salta y cae fuera de la pantalla con los ojos en X (Boss 'dying_fall'); al irse, la zona da un falso
--                «¡jefe derrotado!» (fakeClear) y llueven comida y vidas (level.helpRain, bossdrops)
--   'fake_gone'  FAKE_GONE s: no está; suena la música del nivel, sin barras (holdMusic 'level', hidesFight) y su
--                fragmento de mentira sube y flota donde murió (solo dibujo)
--   'rise'       de la nada VUELVE A SALIR DEL SUELO (el salto de su entrada: Mirror:updateIntro) y empieza la intro de
--                la música de la fase 2 (holdMusic → la de la zona 2); riseAt = su reloj en ese momento
--   'twist'      TWIST s: de pie, el fragmento vuela a él y luego los de los jugadores (solo dibujo: la partida no
--                cambia) y se ríe
--   'break'      salta y cae en ground pound: el suelo de su arena se hace añicos (cambios de tile 'set'), su zona queda
--                superada SIN evento y los puntos de reaparición pasan a la zona 2
--   'fall2'      cae con todos a la arena de cristal y espera a que estén dentro: entonces la zona 2 empieza su pelea
--                (Boss.startFight → onFightStart → startPhase2) con la vida de `hp2` / `hp2PerPlayer` (fightHp)
-- LA FASE 2: EL ESCUDO DE FRAGMENTOS (el usuario, 2026-12-22: «como el jefe de Sonic con el escudo de burbujas»). Los 8
-- fragmentos le giran alrededor (`shards[i].st` = 'orbit'); tocarlos solo hace rebotar. Cada VOLLEY_EVERY s dispara 1 / 2 / 3 (por
-- tercios de vida), los que dan hacia el objetivo: parpadean AIM_T s ('aim', siguen en la órbita), vuelan ('fly',
-- quitan 1) hacia donde está el objetivo al salir y se CLAVAN donde chocan ('stuck', no hacen daño): cada uno deja su
-- HUECO en la órbita. Un pisotón / ground pound solo llega al cuerpo por un hueco (Mirror:interact: ningún fragmento
-- en órbita a menos de GAP_ANGLE del ángulo del jugador). Golpeado, los LLAMA ('back': vuelven sin hacer daño) y gira y
-- dispara más deprisa; si nadie le da en RECALL_AFTER s desde su última ráfaga, los llama solo.
-- Mientras dura todo esto no es activo (ni se le pega ni es sólido ni hace daño), la zona no saca el cristal roto
-- (holdsArena). La zona 2 empieza su pelea — el cartel «¡JEFE!» — justo INTRO s después de salir: cuando acaba la intro
-- de su música y empieza el bucle (holdsStart).
-- Todo es simulación (un jugador y servidor); lo que se dibuja sale del estado y de deadTimer (viajan por red).
return function(Mirror, D)
local Boss, BossZones = D.Boss, D.BossZones

local P2 = {
    FAKE_GONE = 3.0,         -- s de falsa victoria (ya se cayó)
    INTRO = 304137 / 44100,  -- s (6,897) de la intro de mirror_boss_2 — 5 compases a ♩.=174, las muestras de su .ogg —:
                             -- de volver a salir a «¡JEFE!» (si cambia la música, cambia esto: prueba sincro)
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
local HOLD = { fake_down = true, fake_fall = true, fake_gone = true, rise = true, twist = true, ['break'] = true, fall2 = true }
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
-- La música: la de la pelea mientras muere (como siempre), la del nivel en la falsa victoria y, desde que vuelve a
-- salir, la de la zona 2 (su intro; el bucle entra con «¡JEFE!»)
local MUSIC_HOLD = { fake_gone = 'level', rise = 'p2', twist = 'p2', ['break'] = 'p2', fall2 = 'p2' }
function Mirror:holdMusic()
    local m = MUSIC_HOLD[self.state]
    if m ~= 'p2' then return m or false end
    local z2 = self.levelRef and zoneById(self.levelRef, self:zone2Id())
    return z2 and z2.music or 'level'
end
local HIDE = { fake_gone = true, rise = true, twist = true, ['break'] = true }
function Mirror:hidesFight() return HIDE[self.state] == true end
-- (los muros de su primera arena siguen cerrados hasta su derrota de verdad: si no, quien estaba en una plataforma
-- cuando se rompió el suelo se iba por arriba al camino de la meta sin pasar por la fase 2)
function Mirror:holdsWalls(z)
    return z == self.zone1 and self.p2State ~= nil and self.alive and not self:isDying()
end
P2.FALL_WAIT = 4                                    -- s como mucho esperándolo tras la intro (luego su teletransporte lo baja)
-- La zona 2 espera a que acabe la intro de la música (INTRO s desde que volvió a salir) y a que haya caído DENTRO y de pie
function Mirror:holdsStart()
    if self.state ~= 'fall2' then return false end
    local el = self.clock - (self.riseAt or self.clock)
    if el < P2.INTRO - 1e-6 then return true end
    if el >= P2.INTRO + P2.FALL_WAIT then return false end
    local z = self.zone
    local inside = z and self.x >= z.x0 and self.x <= z.x1 and self.y >= z.y0 and self.y <= z.y1
    return not (inside and self.body.onGround)
end

function Mirror:onFakeDefeat()
    local b = self.body
    b.vx, b.vy, b.gpPhase = 0, 0, nil
    self.chainLeft, self.huntLeft, self.laughPending = 0, 0, false
    self.markX, self.markY = nil, nil
    self.p2State, self.zone1 = 'fake', self.zone
    self.state, self.deadTimer, self.blastN, self.laughN = 'fake_down', 0, 0, 0
end

-- ── El paso de la falsa victoria a la arena de cristal ─────────────────────────────
-- true = este paso ya está hecho (updateBoss no sigue)
function Mirror:updatePhase2(dt, level)
    if not self.retryChecked then                           -- (el primer paso: ¿se reintenta desde la fase 2?)
        self.retryChecked = true
        if (tonumber(level.eventCheckpoint) or 0) >= 2 and self:zone2Id() > 0 and not self.p2State then
            self:retryPhase2(level)
        end
    end
    local st = self.state
    if not HOLD[st] then return false end
    self.deadTimer = self.deadTimer + dt
    local t, b = self.deadTimer, self.body
    if st == 'fake_down' then
        -- (la derrota de siempre — Boss 'dying_hold' —: quieto, explosiones alternando con el sonido de daño)
        local n = math.floor(t / self.DEATH_BLAST_EVERY)
        while self.blastN <= n do
            Sound.play(self.blastN % 2 == 0 and 'bossExplode' or 'bossHurt', 0.9 + math.random() * 0.2)
            D.Entity.emitFx('boss_blast', self.x + (math.random() - 0.5) * self.sprW * 0.9,
                                          self.y + (math.random() - 0.5) * self.sprH * 0.8)
            self.blastN = self.blastN + 1
        end
        if t >= self.DEATH_HOLD then
            self.state, self.deadTimer = 'fake_fall', 0
            self.vy, self.deathY = 0, self.y
            self.fakeX, self.fakeY = self.x, self.y            -- (donde sale su fragmento de mentira)
            self:onDeathFall()
        end
    elseif st == 'fake_fall' then
        -- (Boss 'dying_fall': salta y cae fuera de la pantalla; al irse, la falsa victoria)
        if t >= self.DEATH_FREEZE then
            if self.vy == 0 then self.vy = self.DEATH_JUMP_VEL end
            self.vy = self.vy + ADV_GRAVITY * dt
            self.y = self.y + self.vy * dt
            if self.y > self.deathY + WINDOW_H + 140 then
                self.state, self.deadTimer, self.vy = 'fake_gone', 0, 0
                self.fakeClear = true
                local z = self.zone1 or self.zone
                if z then level.helpRain = { zone = z.id, food = P2.RAIN.food, lives = P2.RAIN.lives } end
            end
        end
    elseif st == 'fake_gone' then
        if t >= P2.FAKE_GONE then
            self.state, self.deadTimer, self.riseAt = 'rise', 0, self.clock
            Sound.play('mirrorTwist')
            self:onIntroStart(level, level.players)
        end
    elseif st == 'rise' then
        -- De la nada vuelve a salir del suelo: el salto de su entrada (de debajo de la pantalla, revienta el suelo)
        self:updateIntro(dt, level, t)
        local _, _, _, laughAt = self:introPlan()
        if t >= laughAt - Mirror.INTRO_LAUGH_GAP + 0.1 then
            local hy = self:introLandY()
            self.y, self.puff = hy, 1
            b.x, b.y, b.vx, b.vy, b.onGround, b.facing, b.gpPhase = self.x, hy, 0, 0, true, self.facing, nil
            self.state, self.deadTimer, self.laughN = 'twist', 0, 0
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
        -- (de pie todavía por encima de su zona — en una plataforma traspasable —: se agacha y la atraviesa)
        local z = self.zone
        local above = b.onGround and z and self.y < z.y0
        self:runBody(dt, level, 0, false, above)
    end
    return true
end

-- El suelo de su arena se hace añicos: de la última fila de la zona 1 hasta justo encima de la zona 2
-- (las casillas, con sus cambios 'set' para la red; fx = los fragmentos que saltan)
local function clearFloor(level, z1, z2, fx)
    local T = TILE_PX
    local r0 = z1.row + z1.h - 1
    local r1 = z2 and (z2.row - 1) or r0
    level.brokenQueue = level.brokenQueue or {}
    for c = z1.col, z1.col + z1.w - 1 do
        for r = r0, r1 do
            if level:getRaw(c, r) ~= TILE_EMPTY then
                level:setTileRaw(c, r, TILE_EMPTY)
                table.insert(level.brokenQueue, { c, r, TILE_EMPTY, 'set' })
                if fx and r == r0 and c % 2 == 0 then D.Entity.emitFx('mirror_shards', (c - 0.5) * T, (r - 0.5) * T) end
            end
        end
    end
end

function Mirror:breakFloor(level)
    local z1, z2 = self.zone1 or self.zone, zoneById(level, self:zone2Id())
    clearFloor(level, z1, z2, true)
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

-- REINTENTAR desde la fase 2 (AdventureState pasa `eventCheckpoint` = level.eventCheckpointNow, que startPhase2 deja
-- en 2): al empezar el nivel, la zona 1 ya superada y su suelo roto, el Espejo de pie en la arena de cristal (en la
-- columna de su sitio) y los jugadores dentro; la zona 2 empieza su pelea en cuanto los ve (sin entrada ni falsa
-- victoria: p2State 'ready2'), y él abre riéndose
function Mirror:retryPhase2(level)
    local z1, z2 = self.zone, zoneById(level, self:zone2Id())
    if not (z1 and z2) then return end
    clearFloor(level, z1, z2, false)
    z1.state = 'cleared'
    self.zone1, self.zone, self.p2State = z1, z2, 'ready2'
    local T, b = TILE_PX, self.body
    local ob = b:getOuterBounds()
    local feet = ob.y + ob.h - b.y                          -- (del centro a los pies, de pie)
    local x = math.max(z2.x0 + T, math.min(z2.x1 - T, self.home.x))
    local hit, top = level:landingCross(x, z2.y0, z2.y1 + T)
    local y = hit and (top - feet) or (z2.y1 - feet)
    self.x, self.y, b.x, b.y, b.vx, b.vy, b.onGround = x, y, x, y, 0, 0, true
    self.home, self._landY = { x = x, y = y }, nil
    local sx, sy = BossZones.safeSpawn(level, z2)
    sx, sy = sx or (z2.x0 + 2 * T), sy or (z2.y1 - T)
    for _, pa in ipairs(level.players or {}) do
        pa.x, pa.y, pa.vx, pa.vy, pa.gpPhase = sx, sy, 0, 0, nil
        pa.prevX, pa.prevY, pa.spawnX, pa.spawnY = sx, sy, sx, sy
    end
    level.cameraCut = (level.cameraCut or 0) + 1          -- (la cámara salta, no se desliza)
    level.eventCheckpointNow = 2
end

-- La zona 2 empieza su pelea (Boss.startFight ya le dio la vida de la fase 2: fightHp)
function Mirror:startPhase2()
    if self.p2State == 'ready2' then self.laughPending = true end   -- (reintento: abre riéndose)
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

-- Tocar un fragmento VOLANDO: 1 y un empujón. Los del ESCUDO (en órbita o apuntando) solo hacen rebotar hacia fuera
-- (el usuario, 2026-12-22: en una arena tan pequeña, si dolían era casi imposible esquivarlos)
function Mirror:shardHits(level)
    local h = P2.BOX / 2
    local DS = require 'src/player/DamageSource'
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false then
            local o = pa:getOuterBounds()
            for _, sh in ipairs(self.shards) do
                if hurts(sh) and sh.x + h > o.x and sh.x - h < o.x + o.w and sh.y + h > o.y and sh.y - h < o.y + o.h then
                    local dir = (pa.x >= self.x) and 1 or -1
                    if sh.st == 'fly' then
                        if not pa:isInvulnerable() then
                            Boss.withPlayer(pa, function() pa:hurt(1, DS.of(self, 'shard')) end)
                            pa:knockback(dir)
                        end
                    else
                        pa:recoil(dir)
                    end
                    break
                end
            end
        end
    end
end

-- ── Dibujo (solo cliente: sale de state, deadTimer, shards y orbitA) ─────────────────
-- Los 8 fragmentos (assets/images/bosses/mirror/orbit_shard-Sheet.png: 8 cuadros de 8x12, abajo los de parpadeo) y el
-- halo (p2_aura.png, teñido), de tools/art/bosses/make_mirror_phase2.py. Sin girar: pixel art (docs/art/style-rules.md)
local SHARD_S, AURA_S = 4, 4
local GLINT = { { 1, 0.84, 0.29 }, { 1, 0.48, 0.42 }, { 0.44, 0.88, 0.48 }, { 1, 0.69, 0.23 },
                { 0.66, 0.91, 1 }, { 0.75, 0.55, 1 }, { 1, 0.35, 0.23 }, { 0.35, 0.88, 0.88 } }
local art
local function loadArt()
    if art then return art end
    local img = love.graphics.newImage('assets/images/bosses/mirror/orbit_shard-Sheet.png')
    img:setFilter('nearest', 'nearest')
    local aura = love.graphics.newImage('assets/images/bosses/mirror/p2_aura.png')
    aura:setFilter('nearest', 'nearest')
    local q = {}
    for row = 0, 1 do
        for i = 1, 8 do q[row * 8 + i] = love.graphics.newQuad((i - 1) * 8, row * 12, 8, 12, img:getDimensions()) end
    end
    art = { img = img, aura = aura, q = q }
    return art
end

local function drawShard(i, x, y, flash, a)
    local A = loadArt()
    love.graphics.setColor(1, 1, 1, a or 1)
    love.graphics.draw(A.img, A.q[(flash and 8 or 0) + ((i - 1) % 8) + 1],
        math.floor(x - 4 * SHARD_S + 0.5), math.floor(y - 6 * SHARD_S + 0.5), 0, SHARD_S, SHARD_S)
end

-- El color del brillo de ahora (el halo y el filo pasan por los ocho)
function Mirror:p2Glow(now)
    local k = (now * 1.5) % 8
    local i = math.floor(k) + 1
    local c1, c2 = GLINT[i], GLINT[i % 8 + 1]
    local f = k - math.floor(k)
    return { c1[1] + (c2[1] - c1[1]) * f, c1[2] + (c2[2] - c1[2]) * f, c1[3] + (c2[3] - c1[3]) * f }
end
-- ¿Se ve ya su poder? (desde que los fragmentos le llegan en el giro)
function Mirror:p2Look()
    local st = self.state
    if self.p2 then return true end
    return (st == 'twist' and (self.deadTimer or 0) >= P2.TWIST_PULL) or st == 'break' or st == 'fall2'
end

-- La órbita de ahora: { {i, x, y, st, flash}, … } (en la fase 2 la de verdad; en el giro y la caída, una que se forma)
function Mirror:orbitNow()
    local out = {}
    if self.shards then
        for i, sh in ipairs(self.shards) do
            out[#out + 1] = { i = i, x = sh.x, y = sh.y, st = sh.st, flash = sh.st == 'aim' and math.floor((sh.t or 0) * 16) % 2 == 0 }
        end
        return out
    end
    local st, t = self.state, self.deadTimer or 0
    local r, a0 = P2.ORBIT_R, t * P2.ORBIT_SPD
    if st == 'twist' then r = P2.ORBIT_R * math.min(1, (t - P2.TWIST_PULL) / 0.5) end
    for i = 1, P2.N do
        local a = a0 + (i - 1) * TAU / P2.N
        out[#out + 1] = { i = i, x = self.x + math.cos(a) * r, y = self.y + math.sin(a) * r, st = 'orbit' }
    end
    return out
end

-- Detrás del cuerpo: el halo y los fragmentos de la órbita que pasan por detrás (la mitad de arriba)
function Mirror:renderP2Back(camX, camY)
    if not self:p2Look() then return end
    local now = love.timer.getTime()
    local A = loadArt()
    local c = self:p2Glow(now)
    local pulse = 0.55 + 0.15 * math.sin(now * 5)
    love.graphics.setColor(c[1], c[2], c[3], pulse)
    local w = 40 * AURA_S
    love.graphics.draw(A.aura, math.floor(self.x - camX - w / 2), math.floor(self.y - camY - w / 2), 0, AURA_S, AURA_S)
    if self:isDying() then return end
    for _, o in ipairs(self:orbitNow()) do
        if (o.st == 'orbit' or o.st == 'aim') and o.y < self.y then drawShard(o.i, o.x - camX, o.y - camY, o.flash) end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- Delante: los de la mitad de abajo, los que vuelan / están clavados / vuelven, el fragmento de mentira de la falsa
-- victoria, los que le llegan en el giro y, en su derrota de verdad, el estallido
function Mirror:renderP2Front(camX, camY)
    local st, t = self.state, self.deadTimer or 0
    local bx, by = self.x - camX, self.y - camY
    if (st == 'fake_gone' or st == 'rise') and self.fakeX then
        local tg = (st == 'rise') and (P2.FAKE_GONE + t) or t
        local fx, fy = self:fakeShardAt(tg)
        drawShard(8, fx - camX, fy - camY, false, math.min(1, tg / 0.8))
    elseif st == 'twist' then
        if t < P2.TWIST_SHOW then
            local k = t / P2.TWIST_SHOW
            local fx, fy = self:fakeShardAt(P2.FAKE_GONE + 2)
            fx, fy = fx - camX, fy - camY
            drawShard(8, fx + (bx - fx) * k, fy + (by - fy) * k)
        elseif t < P2.TWIST_PULL then
            local k = (t - P2.TWIST_SHOW) / (P2.TWIST_PULL - P2.TWIST_SHOW)
            local lv = self.levelRef
            for _, pa in ipairs(lv and lv.players or {}) do
                for j = 1, 7 do
                    local kk = math.max(0, math.min(1, k * 1.4 - (j - 1) * 0.06))
                    local sx, sy = pa.x - camX, pa.y - camY - 40
                    local wob = math.sin(kk * math.pi) * 60 * ((j % 2 == 0) and 1 or -1)
                    drawShard(j, sx + (bx - sx) * kk + wob, sy + (by - sy) * kk - math.sin(kk * math.pi) * 80)
                end
            end
        end
    end
    if not self:p2Look() then love.graphics.setColor(1, 1, 1, 1); return end
    if st == 'dying_fall' then
        for _, o in ipairs(self:orbitNow()) do
            local dx, dy = o.x - self.x, o.y - self.y
            local d = math.max(1, math.sqrt(dx * dx + dy * dy))
            drawShard(o.i, o.x - camX + dx / d * 700 * t, o.y - camY + dy / d * 700 * t - 200 * t + 400 * t * t, false,
                math.max(0, 1 - t / 1.2))
        end
        love.graphics.setColor(1, 1, 1, 1)
        return
    end
    for _, o in ipairs(self:orbitNow()) do
        if not ((o.st == 'orbit' or o.st == 'aim') and o.y < self.y) then
            drawShard(o.i, o.x - camX, o.y - camY, o.flash, o.st == 'stuck' and 0.85 or 1)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- Dónde flota su fragmento de mentira `tg` s después de irse (sube en arco, como el de verdad — Shards:spawn —, y flota)
function Mirror:fakeShardAt(tg)
    local k = math.min(1, tg / 0.8)
    local x, y = self.fakeX or self.x, self.fakeY or self.y
    return x, y - 110 * (1 - (1 - k) * (1 - k)) + math.sin(tg * 3) * 6 * k
end

-- Lo que dura la risa del giro (para el dibujo: la misma animación que su risa de siempre)
function Mirror:twistLaughTime()
    if self.state == 'twist' and (self.deadTimer or 0) >= P2.LAUGH_AT then return self.deadTimer - P2.LAUGH_AT end
    return nil
end

end
