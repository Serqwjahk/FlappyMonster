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
    local lv = self.levelRef
    if lv then
        local z2 = zoneById(lv, self:zone2Id())
        if z2 then self.zone = z2 end
        if self.zone1 and self.zone1.state ~= 'cleared' then self.zone1.state = 'cleared' end
        lv.eventCheckpointNow = 2                     -- (reintentar empieza en la fase 2)
    end
end

-- Lo que dura la risa del giro (para el dibujo: la misma animación que su risa de siempre)
function Mirror:twistLaughTime()
    if self.state == 'twist' and (self.deadTimer or 0) >= P2.LAUGH_AT then return self.deadTimer - P2.LAUGH_AT end
    return nil
end

end
