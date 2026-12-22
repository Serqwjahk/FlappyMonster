-- src/world/entities/types/bosses/mirror_phase2.lua
-- PARTE de types/bosses/mirror.lua: LA FASE 2 DEL ESPEJO (docs/design/mirror-phase-2.md, docs/bosses/mirror.md).
-- Solo con la prop `zone2` (la zona de la arena de cristal, debajo de la suya). El golpe que lo mataría en la fase 1 NO
-- lo mata (Boss:holdsDeath → onFakeDefeat): finge su derrota y la pelea sigue así —
--   SU MUERTE DE SIEMPRE (el usuario, 2026-12-22: «que su animación y secuencia de muerte normal se mantenga»):
--   'fake_down'  DEATH_HOLD s: quieto entre explosiones, en rojo (Boss 'dying_hold'); la música de la pelea sigue
--   'fake_fall'  salta y cae fuera de la pantalla con los ojos en X (Boss 'dying_fall'); al irse, la zona da un falso
--                «¡jefe derrotado!» (fakeClear) y llueven comida y vidas (level.helpRain, bossdrops)
--   'fake_gone'  no está; suena la música del nivel, sin barras (holdMusic 'level', hidesFight); vuelve cuando han
--                pasado FAKE_GONE s Y se han recogido todas las recompensas (level.helpRainItems)
--   'rise'       de la nada VUELVE A SALIR DEL SUELO (el salto de su entrada: Mirror:updateIntro) y empieza la intro de
--                la música de la fase 2 (holdMusic → la de la zona 2); riseAt = su reloj en ese momento
--   'twist'      TWIST s: de pie, los fragmentos de los jugadores vuelan a él (solo dibujo: la partida no cambia) y
--                se ríe (el usuario: sin el fragmento de mentira donde murió)
--   'break'      salta y cae en ground pound: el suelo de su arena se hace añicos (cambios de tile 'set'), su zona queda
--                superada SIN evento y los puntos de reaparición pasan a la zona 2
--   'fall2'      cae con todos a la arena de cristal y espera a que estén dentro: entonces la zona 2 empieza su pelea
--                (Boss.startFight → onFightStart → startPhase2) con la vida de `hp2` / `hp2PerPlayer` (fightHp)
-- LA FASE 2: EL ESCUDO DE FRAGMENTOS (el usuario, 2026-12-22: «como el jefe de Sonic con el escudo de burbujas»). Los 8
-- fragmentos le giran alrededor (`shards[i].st` = 'orbit'); tocarlos solo hace rebotar. Cada VOLLEY_EVERY s dispara 1 / 2 / 3 (por
-- tercios de vida), los que dan hacia el objetivo: salen un poco de la órbita y se quedan quietos AIM_T s apuntando a un
-- punto fijo, con una línea de aviso ('aim'), vuelan ('fly',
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
    AIM_T = 0.9,             -- s quieto fuera de la órbita apuntando (con su línea de aviso) antes de salir
    AIM_OUT = 22,            -- px que sale de la órbita al apuntar
    SHOT_SPD = 560,          -- px/s volando (el usuario: a 900 y sin aviso eran casi imposibles de esquivar)
    FLY_MAX = 3,             -- s como mucho volando (luego se clava donde esté)
    BACK_SPD = 1100,         -- px/s volviendo a la órbita (sin hacer daño)
    RECALL_AFTER = 6,        -- s tras la última ráfaga sin que nadie le dé: los llama solo
    GAP_ANGLE = 0.5,         -- rad: un golpe solo llega al cuerpo sin fragmento en órbita a menos de esto de su ángulo
    BOX = 28,                -- px: lo que toca un fragmento
    -- LA SALA DE LOS ESPEJOS (el ataque B): se encienden los 3 espejos de la pared y de cada uno sale un reflejo que copia
    -- al jugador con su propio retraso (su retraso × HALL_K). Mientras dura, NADIE lleva escudo y el de verdad NO ataca
    -- (el usuario: con todos girando "marea muchísimo", y si solo ataca uno se sabe cuál es): solo copia, como ellos;
    -- lo delatan que los reflejos se ven un poco transparentes (HALL_REFL_A) y la luz en el suelo debajo de él
    HALL_FIRST = 6,          -- s de fase 2 hasta la primera
    HALL_EVERY = 14,         -- s desde que acaba una hasta la siguiente
    HALL_LIGHT = 0.8,        -- s con los espejos encendidos antes de que salgan
    HALL_DUR = 8,            -- s que duran los reflejos (o hasta que se golpea al de verdad)
    HALL_K = { 0.5, 1.5, 2.0 },
    HALL_KMAX = 2.0,
    HALL_REFL_A = 0.72,      -- opacidad de los reflejos (lo que delata al de verdad, que no lleva escudo en la sala)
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
-- s de la intro de la música de SU zona 2 (cada jefe con la suya la cambia: El Monstruo, mirror_hero.lua)
function Mirror:p2Intro() return P2.INTRO end
-- La zona 2 espera a que acabe la intro de la música (p2Intro() s desde que volvió a salir) y a que haya caído DENTRO y de pie
function Mirror:holdsStart()
    if self.state ~= 'fall2' then return false end
    local el = self.clock - (self.riseAt or self.clock)
    local intro = self:p2Intro()
    if el < intro - 1e-6 then return true end
    if el >= intro + P2.FALL_WAIT then return false end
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
        -- (vuelve cuando se han recogido TODAS las recompensas — el usuario, 2026-12-22 —: level.helpRainItems, bossdrops)
        local left = 0
        for _, e in ipairs(level.helpRainItems or {}) do if e.alive then left = left + 1 end end
        if t >= P2.FAKE_GONE and left == 0 and not level.helpRain then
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
-- TODA la arena de arriba, no solo su suelo: sus plataformas también (el usuario, 2026-12-22: quien se quedaba en una
-- se quedaba arriba, y se reaparecía en ellas)
local function clearFloor(level, z1, z2, fx)
    local T = TILE_PX
    local floor = z1.row + z1.h - 1
    local r1 = z2 and (z2.row - 1) or floor
    level.brokenQueue = level.brokenQueue or {}
    for c = z1.col, z1.col + z1.w - 1 do
        for r = z1.row, r1 do
            if level:getRaw(c, r) ~= TILE_EMPTY then
                level:setTileRaw(c, r, TILE_EMPTY)
                table.insert(level.brokenQueue, { c, r, TILE_EMPTY, 'set' })
                if fx and (r < floor or (r == floor and c % 2 == 0)) and r <= floor then
                    D.Entity.emitFx('mirror_shards', (c - 0.5) * T, (r - 0.5) * T)
                end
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
    self._plats, self._glass = nil, nil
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
    self._plats, self._glass = nil, nil           -- (sus plataformas y su cristal: los de la arena de cristal, no los de arriba)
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

function Mirror:slotPos(i) return self:slotPosAt(i, self.x, self.y) end
function Mirror:slotPosAt(i, cx, cy)
    local a = (self.orbitA or 0) + (i - 1) * TAU / P2.N
    return cx + math.cos(a) * P2.ORBIT_R, cy + math.sin(a) * P2.ORBIT_R
end

local function shielding(sh) return sh.st == 'orbit' or sh.st == 'aim' end
local function hurts(sh) return sh.st == 'orbit' or sh.st == 'aim' or sh.st == 'fly' end

-- ¿Tapa el escudo el camino del jugador `pa` al cuerpo? (algún fragmento en órbita cerca de su ángulo)
function Mirror:shieldCovers(pa)
    if not self.shards or self.hall then return false end           -- (durante la sala de los espejos no lleva escudo)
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
        if sh.st ~= 'orbit' then sh.st, sh.t = 'back', 0 end
    end
    self.lastVolleyT = nil
end

-- Golpeado en la fase 2: los llama y todo va más deprisa
function Mirror:onHitP2()
    if self.hall then self:endHall() end              -- (golpeado el de verdad, los reflejos se rompen)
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
        local i = list[k].i
        local sh = self.shards[i]
        -- (sale un poco de la órbita y se queda ahí; el punto al que va queda fijado: el de su objetivo AHORA)
        local dx, dy = sh.x - self.x, sh.y - self.y
        local d = math.max(1, math.sqrt(dx * dx + dy * dy))
        sh.st, sh.t = 'aim', 0
        sh.x, sh.y = sh.x + dx / d * P2.AIM_OUT, sh.y + dy / d * P2.AIM_OUT
        sh.tx, sh.ty = t.x, t.y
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
        if st == 'orbit' then
            sh.x, sh.y = self:slotPos(i)
        elseif st == 'aim' then
            if sh.t >= P2.AIM_T then
                local tx, ty = sh.tx or self.x, sh.ty or (self.y + 200)
                local dx, dy = tx - sh.x, ty - sh.y
                local d = math.max(1, math.sqrt(dx * dx + dy * dy))
                sh.st, sh.t, sh.vx, sh.vy, sh.inZ = 'fly', 0, dx / d * P2.SHOT_SPD, dy / d * P2.SHOT_SPD, false
                Sound.play('mirrorWarp', 1.5, 0.5)
            end
        elseif st == 'fly' then
            sh.x, sh.y = sh.x + sh.vx * dt, sh.y + sh.vy * dt
            local inside = z and sh.x >= z.x0 and sh.x <= z.x1 and sh.y >= z.y0 and sh.y <= z.y1
            if inside then sh.inZ = true end
            -- (fuera de la zona solo cuenta si ya había entrado: uno que sale de fuera no se clava en el borde)
            local out = z and sh.inZ and not inside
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
    if not self.hall and VOLLEY_STATES[self.state] and self.target and self.volleyT >= (self.volleyEvery or P2.VOLLEY_EVERY) then
        self:volley(level)
    end
    -- Nadie le da: los llama solo
    if not self.hall and self.lastVolleyT and self.clock - self.lastVolleyT >= P2.RECALL_AFTER then
        local out = false
        for _, sh in ipairs(self.shards) do if sh.st == 'stuck' or sh.st == 'fly' then out = true end end
        if out then self:recallShards() end
    end
    self:updateHall(dt, level)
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
                if hurts(sh) and not (self.hall and shielding(sh)) and sh.x + h > o.x and sh.x - h < o.x + o.w and sh.y + h > o.y and sh.y - h < o.y + o.h then
                    local dir = (pa.x >= self.x) and 1 or -1
                    if sh.st == 'fly' then
                        if not pa:isInvulnerable() then
                            Boss.withPlayer(pa, function() pa:hurt(1, DS.of(self, 'shard')) end)
                            pa:knockback(dir)
                        end
                    else
                        if pa:recoil(dir) and pa.mm then pa.mmDeflect = true end   -- (la caída de El Monstruo: rebota, no falla)
                    end
                    break
                end
            end
        end
    end
end

-- ── La sala de los espejos ─────────────────────────────────────────────────────────
-- Los 3 espejos de la pared de la arena de cristal: a los lados (a 1,5 casillas de cada pared) y arriba en el centro
function Mirror:panelPos(i)
    local z, T = self.zone, TILE_PX
    if i == 1 then return z.x0 + 1.5 * T, z.y0 + 4.5 * T end
    if i == 2 then return z.x1 - 1.5 * T, z.y0 + 4.5 * T end
    return (z.x0 + z.x1) / 2, z.y0 + 2.5 * T
end

function Mirror:startHall()
    self.hall = { t = 0, refl = {} }
    for _, sh in ipairs(self.shards or {}) do              -- (lo que apuntaba no sale: durante la sala no ataca)
        if sh.st == 'aim' then sh.st, sh.t = 'orbit', 0 end
    end
    self.chainLeft, self.huntLeft = 0, 0
    Sound.play('mirrorAppear')
    Sound.play('glassWarn', 0.8)
end

function Mirror:spawnReflections()
    for i = 1, 3 do
        local x, y = self:panelPos(i)
        local b = self:newBody(x, y, false)
        b.facing = self.facing or 1
        local d = self:delay() * P2.HALL_K[i]
        self.hall.refl[i] = { b = b, k = P2.HALL_K[i], panel = i, st = 'live', x = x, y = y, frame = 3, facing = b.facing,
                              puff = 1, crouching = false,
                              replayT = self.clock - d, memoryFrom = 0, lastMx = 0, lastCr = false }
        D.Entity.emitFx('mirror_glint', x, y)
    end
    Sound.play('mirrorWarp', 0.8)
end

function Mirror:burstReflection(r)
    if r.st ~= 'live' then return end
    r.st = 'burst'
    D.Entity.emitFx('mirror_shards', r.x, r.y)
    Sound.play('glassHit', 1.1)
end

function Mirror:endHall()
    for _, r in ipairs(self.hall and self.hall.refl or {}) do self:burstReflection(r) end
    self.hall, self.hallT, self.hallDone = nil, 0, true
end

function Mirror:updateHall(dt, level)
    local h = self.hall
    if not h then
        self.hallT = (self.hallT or 0) + dt
        local b = self.body
        if self.hallT >= (self.hallDone and P2.HALL_EVERY or P2.HALL_FIRST) and self.state == 'fight'
           and b and b.onGround and not b.gpPhase then self:startHall() end
        return
    end
    h.t = h.t + dt
    if h.t >= P2.HALL_LIGHT and #h.refl == 0 then self:spawnReflections() end
    local DS = require 'src/player/DamageSource'
    for _, r in ipairs(h.refl) do
        if r.st == 'live' then
            local mx, jp, cr, cp = self:replayFrom(r, self:delay() * r.k)
            local b = r.b
            self:stepBody(b, dt, level, mx, jp, cr, cp)
            r.x, r.y, r.frame, r.facing, r.puff, r.crouching = b.x, b.y, b.frame, b.facing, b.puff, b.crouching
            if b.dying or b.y > level.heightPx then self:burstReflection(r) end
        end
        -- Pisarlo (o caerle en ground pound): se rompe y quien lo pisó pierde 1
        if r.st == 'live' then
            local ob = r.b:getOuterBounds()
            for _, pa in ipairs(level.players or {}) do
                if r.st == 'live' and not pa.dying and pa.alive ~= false and (pa.vy or 0) > 0 then
                    local o = pa:getOuterBounds()
                    if Boss.overlap(o, ob) and o.y + o.h <= ob.y + ob.h * 0.55 then
                        self:burstReflection(r)
                        if not pa:isInvulnerable() then Boss.withPlayer(pa, function() pa:hurt(1, DS.of(self, 'shard')) end) end
                        pa.vy, pa.onGround, pa.gpPhase = ADV_JUMP_VEL * 0.7, false, nil
                    end
                end
            end
        end
    end
    if #h.refl > 0 and h.t >= P2.HALL_LIGHT + P2.HALL_DUR then self:endHall() end
end

local function reflAlpha() return P2.HALL_REFL_A end   -- (un reflejo: un poco transparente, como en el cristal)

-- Un reflejo, para dibujarlo con su mismo dibujo: un Espejo de mentira en su sitio, en pelea (Mirror.render)
function Mirror:reflProxy(r)
    local px = r.proxy
    if not px then px = setmetatable({}, { __index = self }); r.proxy = px end
    px.x, px.y, px.frame, px.facing, px.puff, px.crouching = r.x, r.y, r.frame, r.facing, r.puff, r.crouching
    px.state, px.deadTimer, px.inv, px.ghost, px.markX, px.markY = 'fight', 0, 0, false, false, false
    px.reflOf, px.hall, px.body = self, false, r.b
    px.ghostAlpha = reflAlpha
    return px
end

-- ── Red ─────────────────────────────────────────────────────────────────────────────
-- Lo que el cliente online necesita para dibujar la fase 2 (después de los 4 campos de siempre del Espejo):
--   p2 (0/1); con 1: orbitA ×1000 · n, n × { i, estado, x, y, t ×1000, tx, ty } de los fragmentos que NO están en
--   órbita (los de la órbita salen del ángulo) · t de la sala ×100 (−1 sin sala) · m, m × { espejo, x, y, cuadro,
--   facing, puff ×100, agachado } de sus reflejos vivos
local SH_CODE = { orbit = 1, aim = 2, fly = 3, stuck = 4, back = 5 }
local SH_NAME = { 'orbit', 'aim', 'fly', 'stuck', 'back' }
local function r0(v) return math.floor((v or 0) + 0.5) end

function Mirror:netPackP2(out)
    if not (self.p2 and self.shards) then out[#out + 1] = 0; return end
    out[#out + 1] = 1
    out[#out + 1] = r0((self.orbitA or 0) * 1000)
    local nAt = #out + 1
    out[nAt] = 0
    for i, sh in ipairs(self.shards) do
        if sh.st ~= 'orbit' then
            out[nAt] = out[nAt] + 1
            local o = #out
            out[o + 1], out[o + 2], out[o + 3], out[o + 4] = i, SH_CODE[sh.st] or 1, r0(sh.x), r0(sh.y)
            out[o + 5], out[o + 6], out[o + 7] = math.floor((sh.t or 0) * 1000), r0(sh.tx), r0(sh.ty)
        end
    end
    local h = self.hall
    out[#out + 1] = h and r0(h.t * 100) or -1
    local mAt = #out + 1
    out[mAt] = 0
    for _, r in ipairs(h and h.refl or {}) do
        if r.st == 'live' then
            out[mAt] = out[mAt] + 1
            local o = #out
            out[o + 1], out[o + 2], out[o + 3], out[o + 4] = r.panel, r0(r.x), r0(r.y), r.frame or 3
            out[o + 5], out[o + 6], out[o + 7] = r.facing or 1, r0((r.puff or 1) * 100), r.crouching and 1 or 0
        end
    end
end

-- (lee lo de netPackP2 desde `k`: → p2, orbitA, { [i] = fragmento }, t de la sala o nil, { reflejos en orden }).
-- La instantánea de ANTES llega recortada al largo de la nueva (OnlineAdventureNet): lo que falta, se deja de leer
local function full(v, j, n) for q = j, j + n - 1 do if type(v[q]) ~= 'number' then return false end end; return true end
local function readP2(v, k)
    if v[k] ~= 1 then return nil end
    local orbitA = (tonumber(v[k + 1]) or 0) / 1000
    local n, j = tonumber(v[k + 2]) or 0, k + 3
    local sh, refl = {}, {}
    for _ = 1, n do
        if not full(v, j, 7) then return true, orbitA, sh, nil, refl end
        sh[v[j]] = { st = SH_NAME[v[j + 1]] or 'orbit', x = v[j + 2], y = v[j + 3], t = v[j + 4] / 1000, tx = v[j + 5], ty = v[j + 6] }
        j = j + 7
    end
    local ht = tonumber(v[j])
    local m = tonumber(v[j + 1]) or 0
    j = j + 2
    for _ = 1, m do
        if not full(v, j, 7) then break end
        refl[#refl + 1] = { panel = v[j], x = v[j + 1], y = v[j + 2], frame = v[j + 3], facing = v[j + 4],
                            puff = v[j + 5] / 100, crouching = v[j + 6] == 1 }
        j = j + 7
    end
    return true, orbitA, sh, (ht and ht >= 0) and ht / 100 or nil, refl
end
local function lerpA(a, b, f)                       -- (ángulo: por el camino corto)
    local d = (b - a + math.pi) % TAU - math.pi
    return (a + d * f) % TAU
end
local function lerp(a, b, f) return a + (b - a) * f end

function Mirror:netApplyP2(a, b, f, k)
    local on, oa, shB, ht, reflB = readP2(b, k)
    if not on then self.p2, self.hall = false, nil; return end
    local onA, oaA, shA, _, reflA = readP2(a or b, k)
    if not onA then oaA, shA, reflA = oa, shB, reflB end
    f = f or 1
    if not self.p2 then
        self.p2 = true
        self.zone1 = self.zone1 or self.zone
        local z2 = self.levelRef and zoneById(self.levelRef, self:zone2Id())
        if z2 then self.zone = z2 end
    end
    self.orbitA = lerpA(oaA, oa, f)
    self.shards = self.shards or {}
    for i = 1, P2.N do
        local sh = self.shards[i] or {}
        self.shards[i] = sh
        local nb, na = shB[i], shA[i]
        if nb then
            local x, y = nb.x, nb.y
            if na and na.st == nb.st then x, y = lerp(na.x, nb.x, f), lerp(na.y, nb.y, f) end
            sh.st, sh.x, sh.y, sh.t, sh.tx, sh.ty = nb.st, x, y, nb.t, nb.tx, nb.ty
        else
            sh.st, sh.t, sh.tx, sh.ty = 'orbit', 0, nil, nil
            sh.x, sh.y = self:slotPos(i)
        end
    end
    if not ht then self.hall = nil; return end
    local h = self.hall or { refl = {} }
    self.hall = h
    h.t = ht
    self._reflOf = self._reflOf or {}
    local byA = {}
    for _, r in ipairs(reflA) do byA[r.panel] = r end
    for i = #h.refl, 1, -1 do h.refl[i] = nil end
    for _, rb in ipairs(reflB) do
        local r = self._reflOf[rb.panel] or { st = 'live' }
        self._reflOf[rb.panel] = r
        local ra = byA[rb.panel]
        r.panel, r.st, r.frame, r.facing, r.puff, r.crouching = rb.panel, 'live', rb.frame, rb.facing, rb.puff, rb.crouching
        r.x, r.y = rb.x, rb.y
        if ra then r.x, r.y = lerp(ra.x, rb.x, f), lerp(ra.y, rb.y, f) end
        h.refl[#h.refl + 1] = r
    end
end

-- ── Dibujo (solo cliente: sale de state, deadTimer, shards y orbitA) ─────────────────
-- Los 8 fragmentos (assets/images/bosses/mirror/orbit_shard-Sheet.png: 8 cuadros de 8x12, abajo los de parpadeo) y el
-- halo (p2_aura.png, teñido), de tools/art/bosses/make_mirror_phase2.py. Sin girar: pixel art (docs/art/style-rules.md)
local SHARD_S, AURA_S, GLOW_S = 4, 4, 6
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
    local function im(n) local i2 = love.graphics.newImage('assets/images/bosses/mirror/' .. n); i2:setFilter('nearest', 'nearest'); return i2 end
    local panel = im('hall_panel-Sheet.png')
    art = { img = img, aura = aura, q = q, glow = im('shard_glow.png'), floor = im('floor_light.png'), panel = panel,
            pq = { love.graphics.newQuad(0, 0, 16, 24, panel:getDimensions()), love.graphics.newQuad(16, 0, 16, 24, panel:getDimensions()) } }
    return art
end

local function drawShard(i, x, y, flash, a, lit)
    local A = loadArt()
    if lit then
        -- (la luz: solo los del de verdad — la sala de los espejos —; sumada, del color de su brillo)
        local c = GLINT[((i - 1) % 8) + 1]
        love.graphics.setBlendMode('add')
        love.graphics.setColor(c[1], c[2], c[3], 0.9 * (a or 1))
        love.graphics.draw(A.glow, math.floor(x - 6 * GLOW_S + 0.5), math.floor(y - 6 * GLOW_S + 0.5), 0, GLOW_S, GLOW_S)
        love.graphics.setBlendMode('alpha')
    end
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
    if self.reflOf then return out end                     -- (los reflejos: sin escudo)
    if self.shards then
        local hide = self.hall ~= nil                      -- (durante la sala de los espejos: sin escudo — marea —)
        for i, sh in ipairs(self.shards) do
            -- (los de la órbita, en su sitio de AHORA: sh.x/sh.y son del paso de antes de moverse — se quedaban atrás —)
            local x, y = sh.x, sh.y
            if sh.st == 'orbit' then x, y = self:slotPos(i) end
            if not (hide and shielding(sh)) then out[#out + 1] = { i = i, x = x, y = y, st = sh.st, flash = sh.st == 'aim' and math.floor((sh.t or 0) * 16) % 2 == 0,
                              tx = sh.tx, ty = sh.ty, t = sh.t, lit = true } end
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
        if (o.st == 'orbit' or o.st == 'aim') and o.y < self.y then drawShard(o.i, o.x - camX, o.y - camY, o.flash, 1, o.lit) end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- Los espejos de la pared (fase 2; encendidos mientras sale la sala) y la luz del de verdad en el suelo, debajo de él
function Mirror:renderP2Wall(camX, camY)
    if not self.p2 or self.reflOf or not self.zone then return end
    local A = loadArt()
    local h = self.hall
    local lit = h ~= nil and (h.t < P2.HALL_LIGHT + 0.6 or math.floor(h.t * 4) % 2 == 0 and h.t < P2.HALL_LIGHT + 1.2)
    love.graphics.setColor(1, 1, 1, 1)
    for i = 1, 3 do
        local x, y = self:panelPos(i)
        love.graphics.draw(A.panel, A.pq[lit and 2 or 1], math.floor(x - 32 - camX), math.floor(y - 48 - camY), 0, 4, 4)
    end
    if self:isDying() then return end
    local lv = self.levelRef
    local fy = lv and self:groundBelow(lv, self.x, self.y) or self.y + 48
    local c = self:p2Glow(love.timer.getTime())
    love.graphics.setBlendMode('add')
    love.graphics.setColor(c[1], c[2], c[3], 1)
    love.graphics.draw(A.floor, math.floor(self.x - 80 - camX), math.floor(fy - 12 - camY), 0, 4, 4)
    love.graphics.setBlendMode('alpha')
    love.graphics.setColor(1, 1, 1, 1)
end

-- Delante: los de la mitad de abajo, los que vuelan / están clavados / vuelven, el fragmento de mentira de la falsa
-- victoria, los que le llegan en el giro y, en su derrota de verdad, el estallido
function Mirror:renderP2Front(camX, camY)
    local st, t = self.state, self.deadTimer or 0
    local bx, by = self.x - camX, self.y - camY
    if st == 'twist' then
        if t >= P2.TWIST_SHOW and t < P2.TWIST_PULL then
            local k = (t - P2.TWIST_SHOW) / (P2.TWIST_PULL - P2.TWIST_SHOW)
            local lv = self.levelRef
            for _, pa in ipairs(lv and (lv.players or lv.shownPlayers) or {}) do      -- (online: shownPlayers)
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
    -- (la línea de aviso de los que apuntan: puntos de 4 px del fragmento al punto fijado, parpadeando, cada vez más)
    for _, o in ipairs(self:orbitNow()) do
        if o.st == 'aim' and o.tx then
            local dx, dy = o.tx - o.x, o.ty - o.y
            local d = math.sqrt(dx * dx + dy * dy)
            local n = math.floor(d / 12)
            local k = math.min(1, (o.t or 0) / P2.AIM_T)
            local on = math.floor((o.t or 0) * (8 + 10 * k)) % 2 == 0
            love.graphics.setColor(1, on and 0.25 or 0.9, on and 0.2 or 0.9, 0.6 + 0.4 * k)
            for j = 1, n do
                local px, py = o.x + dx * j / n - camX, o.y + dy * j / n - camY
                love.graphics.rectangle('fill', math.floor(px / 4) * 4, math.floor(py / 4) * 4, 4, 4)
            end
            -- (y el punto: cuatro esquinas de 4 px)
            love.graphics.setColor(1, 0.3, 0.25, 0.5 + 0.5 * k)
            local mx, my = math.floor((o.tx - camX) / 4) * 4, math.floor((o.ty - camY) / 4) * 4
            for _, cxy in ipairs({ { -12, -12 }, { 8, -12 }, { -12, 8 }, { 8, 8 } }) do
                love.graphics.rectangle('fill', mx + cxy[1], my + cxy[2], 4, 4)
            end
        end
    end
    for _, o in ipairs(self:orbitNow()) do
        if not ((o.st == 'orbit' or o.st == 'aim') and o.y < self.y) then
            drawShard(o.i, o.x - camX, o.y - camY, o.flash, o.st == 'stuck' and 0.85 or 1, o.lit and (o.st == 'orbit' or o.st == 'aim' or o.st == 'fly'))
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
    -- (los reflejos de la sala de los espejos, con el mismo dibujo que él)
    if self.hall and not self.reflOf then
        for _, r in ipairs(self.hall.refl) do
            if r.st == 'live' then Mirror.render(self:reflProxy(r), camX, camY) end
        end
    end
end

-- Lo que dura la risa del giro (para el dibujo: la misma animación que su risa de siempre)
function Mirror:twistLaughTime()
    if self.state == 'twist' and (self.deadTimer or 0) >= P2.LAUGH_AT then return self.deadTimer - P2.LAUGH_AT end
    return nil
end

end
