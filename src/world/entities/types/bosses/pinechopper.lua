-- TALAPINOS (Pine-Chopper), jefe de la Taiga: el cuarto de la campaña Flappy (docs/design/flappy-plan-8-pine-chopper.md,
-- docs/bosses/pinechopper.md). Un aserradero que anda sobre dos ZANCOS, con una SIERRA delante, la CALDERA abierta arriba y el Monstruo
-- Malvado al mando. La lección de la zona, al revés: tú aprendiste a mirar arriba; haz que a él se le olvide. Solo niveles Flappy.
-- El diseño (10 líneas):
--   1. El cuerpo sube y baja sobre los zancos (que nunca hacen daño: se vuela entre ellos). Descansa a los lados, nunca bajo una rama.
--   2. En la arena cuelgan dos pinos con una rama nevada cada uno (traps/snowbranch.lua, las reglas de siempre).
--   3. TRONCOS ('throw'; traps/loglob.lua): 3 hacia arriba; marcas en la nieve y caen uno tras otro. Fase 2: 5 en fila y un hueco.
--   4. SIERRA ('saw_warn' 1,3 s, una línea a la altura del jugador, que ya no cambia → 'saw'): cruza la sala entera.
--   5. LA VENTANA ('jam'): una carga de nieve que le cae encima (onDropped) le apaga la caldera: parado, sin hacer daño, JAM s. Solo
--      entonces la ráfaga le quita su carga y su bomba devuelta 2; un golpe por ventana. El resto del tiempo, chapa.
--      Al rugir la sierra las ramas se LLENAN, y una marca bajo cada una dice dónde (azul) y cuándo (dorada: pasar ahora le da).
--   6. Al segundo de atascarse tose una BOMBA LUMINOSA hacia el jugador; en su sitio también lanza una.
--   7. FASE 2 (≤ 50 %): un PARAGUAS sobre la caldera (`umb`): la primera carga — o una bomba devuelta, o la ráfaga — se lo vuelve del
--      revés; la siguiente lo atasca. Lo abre otra vez al soltarse. Y la sierra VUELVE a otra altura, avisando otra vez.
--   8. Contacto: sierra y cabina, −1 y empujón; atascado, nada. Nunca se le pisa. `hp` 12 con un jugador (`bossHp` la escala).
--   9. Entrada: llega andando, se para bajo una rama y le cae la nieve: tose y le sacude el puño. Derrota: la caldera revienta y HUYE
--      flotando con el paraguas: no muere (EvilMachine).
--  10. Daño: sierra 1, cabina 1, tronco 1, bomba 1; la nieve, nada. rollStart: el primer ataque, la primera bomba.
-- Estados: dormant → intro → ready → walk → stand → throw | saw_warn → saw (→ saw_warn → saw) → stand …; jam → shake → walk → stand; →
-- dying_hold → fleeing → dead. Lo que se dibuja sale de state + deadTimer + x, y + netPackExtra.
-- Arte: assets/images/bosses/pinechopper/ (tools/art/bosses/make_pinechopper.py, con sus anclas), ×6, mirando a la IZQUIERDA.

local Entity  = require 'src/world/entities/base/Entity'
local Boss    = require 'src/world/entities/base/Boss'
local Machine = require 'src/world/entities/base/EvilMachine'
local EvilMonster = require 'src/world/entities/base/EvilMonster'
local Mud     = require 'src/world/systems/FlightMud'
local Difficulty = require 'src/core/Difficulty'

local PC = Entity.extend(Machine, {
    ATTACKS = { throw = true, saw_warn = true, saw = true },
    OPENINGS = { jam = true },
    debugColor = { 0.85, 0.35, 0.25 },
    hitbox = { outerW = 0.8, outerH = 0.8, innerW = 0.7, innerH = 0.7 },
})
PC.hurtSound  = 'bossHurt'
PC.wantsLevel = true

local TP = TILE_PX
-- ── Tuning: todos los números del diseño (pares { fase 1, fase 2 }; s y px) ──
local T = {
    HP = 12, HP_PER_PLAYER = 4,
    PHASE2_AT = 0.5,
    EDGE = 170,                             -- de su centro al lado de la zona, en su sitio
    REST_LIFT = 226,                        -- de la nieve a su centro, en su sitio
    TOP = { 190, 240 },                     -- lo más arriba que sube su centro desde lo alto de la zona (por debajo de los pinos; con paraguas)
    LOW_LIFT = 124,                         -- de la nieve a su centro, lo más abajo
    LIFT_SPD = 300,                         -- px/s a los que vuelve a su altura
    HOLD = { 2.4, 1.6 }, HOLD_FIRST = { 1.0, 1.8 },
    BOMB_IN = { 0.3, 0.9 },                 -- s en su sitio hasta lanzar la bomba (una vez de cada dos)
    BOMB_G = 900, BOMB_APEX = 2.5,          -- (la cima del arco, en casillas por encima del jugador)
    THROW_AT = 0.5, THROW_T = 1.3,          -- coge los troncos / acaba el gesto
    LOG_GAP = 200, LOG_DELAY = { 0.35, 0.12 },
    LANES = 6, LANE_NEAR = 2,               -- fase 2: calles, y a cuántas queda el hueco del jugador como mucho
    LOG_CLEAR = 230,                        -- los troncos no caen a menos de esto de su centro
    WARN = 1.3, WARN_MOVE = 0.6, SAW_SPD = 360,
    CATCH = 24,                             -- px de más, a cada lado, para que la nieve le dé
    JAM = { 4.5, 4.0 }, COUGH = 1.0, AFTER_HIT = 0.9,
    SHAKE = 0.6, WALK_SPD = 240,
    HIT_SAW = { 1, 420, -160, 0.35, 0 },
    HIT_BODY = { 1, 380, -260, 0.3, 0 },
    INTRO = 4.6, WALK_IN = 1.9, SNOW_AT = 2.6, SHAKE_AT = 3.3, FIST_AT = 3.5,
    LAUGH_AT = math.huge, LAUGH_T = 0,      -- (en su entrada no se ríe: le sale mal)
    LAUGH_DEATH = 1.2,
    HURT_T = 0.2, ANGRY_T = 0.6,
    PUTT_EVERY = 0.45, STEP = 96,           -- el motor; px entre paso y paso
    FLEE_SPD = 200,
    LOG_POOL = 10, BOMB_POOL = 4,
}
PC.T = T
PC.introLength = T.INTRO

-- Medidas del arte (×6)
local S = 6
local FW, FH, CX, CY = 52, 40, 26, 20
local SAW_X, SAW_Y, SAW_W = 0, 12, 23
local PILOT_X, PILOT_Y = 36, 1
local UMB_X, UMB_Y, UMB_W, UMB_H = 13, -8, 28, 15
local STILTS, STILT_Y = { 22, 40 }, 38
local FLEE_W, FLEE_H = 36, 30
local SAW_DY = (SAW_Y + SAW_W / 2 - CY) * S               -- de su centro al eje de la sierra (21 px más abajo)
PC.ART = { cx = CX, cy = CY, s = S, h = FH }
PC.CABIN = { { 2, 14, 19, 19 }, { 18, 16, 32, 22 }, { 20, 4, 25, 12 } }      -- sierra, cabaña, caldera y piloto
PC.PARTS = { { 110, 30, 150, -300, 3 }, { 0, -70, -40, -380, -2 }, { 40, 40, 90, -200, 4 }, { -110, 20, -170, -260, -5 } }
PC.HURT_STATES = { dying_hold = true, jam = true }

local function rand(a, b) return a + math.random() * (b - a) end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function smooth(k) k = clamp(k, 0, 1); return k * k * (3 - 2 * k) end
local function toward(v, to, d) return v < to and math.min(to, v + d) or math.max(to, v - d) end
local function shuffle(l) for i = #l, 2, -1 do local j = math.random(i); l[i], l[j] = l[j], l[i] end return l end

local imgs = {}
function PC.loadAssets()
    if imgs.machine then return end
    local D = 'pinechopper'
    imgs.machine = Machine.strip(D, 'machine-Sheet', FW)
    imgs.saw     = Machine.strip(D, 'saw-Sheet', SAW_W)
    imgs.umb     = Machine.strip(D, 'umbrella-Sheet', UMB_W)
    imgs.stilt   = Machine.strip(D, 'stilt', 5)
    imgs.foot    = Machine.strip(D, 'foot', 13)
    imgs.parts   = Machine.strip(D, 'parts', PC.PART)
    imgs.flee    = Machine.strip(D, 'pilot_flee-Sheet', FLEE_W)
    imgs.pilot   = Machine.strip('netcopter', 'pilot-Sheet', 9)
    imgs.spark   = Machine.strip('netcopter', 'spark-Sheet', 7)
    imgs.stiltCut = love.graphics.newQuad(0, 0, 5, 9, 5, 9)
    EvilMonster.loadAssets()
end
function PC.sizePx() return FW * S, FH * S end

function PC:initBoss()
    self.vx, self.vy, self.onGround, self.flying = 0, 0, false, true
    self.facing, self.side = -1, 1
    self.summonKey = 'pc' .. self.col .. ',' .. self.row
    self.holdT, self.bombT, self.next = T.HOLD[1], math.huge, 'saw'
    self.puttT, self.laughT, self.stepX = 0.2, 0, self.x
    self.umb, self.back, self.coughed, self.thrown = false, false, false, false
    self.laneY, self.sawX1, self.jamEnd = nil, nil, nil
    self.filled = {}
    self.fleeX0, self.fleeY0 = nil, nil
end

-- ── Fase ──────────────────────────────────────────────────────────────────────
function PC:phase()
    local m = self.hpMax or 0
    return (m > 0 and self.hp <= m * T.PHASE2_AT) and 2 or 1
end
function PC:bossPhase() return self:phase() end
function PC:angryPhase() return self:phase() == 2 end

-- ── Su sitio: a los lados de la zona ─────────────────────────────────────────
function PC:floorY()
    local lv = self.levelRef
    return lv and lv.mud and Mud.surfaceY(lv) or select(4, self:zb())
end
function PC:restX(side)
    local zx0, zx1 = self:zb()
    return side > 0 and zx1 - T.EDGE or zx0 + T.EDGE
end
function PC:restY() return self:floorY() - T.REST_LIFT end
function PC:setRest(side)
    self.side, self.facing = side, -side
    self.x, self.y = self:restX(side), self:restY()
    self.stepX, self.back = self.x, false
end
function PC:respawnAvoidX()
    if self.state == 'saw' or self.state == 'saw_warn' then return self:restX(-self.side) end
    return self:restX(self.side)
end
function PC:targetBoxes() return self:contactBoxes() end

-- ── LA NIEVE (base/Dropper: onDropped) ───────────────────────────────────────
function PC:umbrellaBox()
    local dx = self:face() < 0 and (UMB_X - CX) or (CX - UMB_X - UMB_W)
    return { x = self.x + dx * S, y = self.y + (UMB_Y - CY) * S, w = UMB_W * S, h = 9 * S }
end
function PC:onDropped(load, box)
    if load.def.name ~= 'snowbranch' then return false end                         -- (sus troncos no: pasan por delante)
    if not self:isActive() and self.state ~= 'intro' then return false end
    if not self:caught(box, 0, 0) then return false end
    if self.umb then self:shutUmbrella()
    elseif self:isActive() and self.state ~= 'jam' and self.state ~= 'shake' then self:jam() end
    return true
end
-- ¿Le da una carga en `box`, con la máquina corrida (dx, dy) de donde está?
function PC:caught(box, dx, dy)
    local function on(b)
        return box.x < b.x + b.w + dx + T.CATCH and b.x + dx - T.CATCH < box.x + box.w
           and box.y < b.y + b.h + dy and b.y + dy < box.y + box.h
    end
    if self.umb and on(self:umbrellaBox()) then return true end
    for _, b in ipairs(self:contactBoxes()) do if on(b) then return true end end
    return false
end
-- Las ramas de su zona
function PC:myBranches()
    local out, zx0, zx1 = {}, self:zb()
    for _, e in ipairs(self.levelRef and self.levelRef.liveEntities or {}) do
        if e.def.name == 'snowbranch' and e.x0 > zx0 and e.x0 < zx1 then out[#out + 1] = e end
    end
    return out
end
-- A qué ritmo va él en el estado `st` (la dificultad estira los avisos y los ataques; la nieve cae siempre igual)
function PC:paceOf(st)
    local was = self.state
    self.state = st
    local k = Difficulty.dt(self, 1)
    self.state = was
    return k
end
-- s que le quedan de aviso antes de arrancar
function PC:sawWait()
    return self.state == 'saw_warn' and math.max(0, T.WARN - self.deadTimer) / self:paceOf('saw_warn') or 0
end
-- Si la rama `b` empezara a avisar AHORA, ¿le daría su nieve? Se mira dónde estará él en cada momento de la caída
function PC:snowWouldHit(b)
    local st = self.state
    if (st ~= 'saw_warn' and st ~= 'saw') or not self.laneY then return false end
    local wait = self:sawWait()
    local spd, x1 = T.SAW_SPD * self:paceOf('saw'), self:restX(-self.side)
    local dy = st == 'saw_warn' and self.laneY - SAW_DY - self.y or 0
    local floor = self:floorY()
    for d = 0, floor - b.y0, 16 do
        local t = b:timeTo(d)
        local x = toward(self.x, x1, spd * math.max(0, t - wait))
        if x == x1 then return false end                     -- (ya habrá llegado al otro lado)
        local y = b.y0 + d
        if self:caught({ x = b.x0 - b.HW, y = y - b.HH, w = b.HW * 2, h = b.HH * 2 }, x - self.x, dy) then return true end
    end
    return false
end
-- Al rugir la sierra, las ramas vacías se llenan (una vez por pasada). Con un jugador ya debajo soltaría la nieve antes de tiempo:
-- esa espera a que sirva
function PC:fillBranches(level)
    for _, b in ipairs(self:myBranches()) do
        if b.state == 'empty' and not self.filled[b] and (not b:wantsDrop(level) or self:snowWouldHit(b)) then
            self.filled[b] = true
            b:reload()
        end
    end
end
function PC:useMarks()
    local st, out = self.state, {}
    if st == 'intro' then
        -- (la lección: la rama que le va a caer encima)
        local b = self:introBranch()
        if b and self.deadTimer < T.SNOW_AT and (b.state == 'ready' or b.state == 'warn') then
            out[1] = { x = b.x0, y = b.y0 + 40, now = b.state == 'warn' }
        end
    elseif st == 'saw_warn' or st == 'saw' then
        for _, b in ipairs(self:myBranches()) do
            -- (solo las que aún tiene por delante)
            if b.state == 'ready' and (b.x0 - self.x) * -self.side > 0 then
                local now = self:snowWouldHit(b)
                if now or self:snowAhead(b) then out[#out + 1] = { x = b.x0, y = b.y0 + 40, now = now } end
            end
        end
    end
    return out
end
-- ¿Todavía no toca, pero tocará? (a la nieve le da tiempo de sobra a caer antes de que llegue)
function PC:snowAhead(b)
    return self:sawWait() + math.abs(b.x0 - self.x) / (T.SAW_SPD * self:paceOf('saw')) > b:timeTo(self.y - b.y0)
end
function PC:shutUmbrella()
    self.umb = false
    Sound.play('umbrellaClose')
    Entity.emitFx('sparks', self.x, self.y + UMB_Y * S - 60)
end
function PC:jam()
    self:enter('jam')
    self.umb, self.back, self.coughed = false, false, false
    self.jamEnd = T.JAM[self:phase()]
    Sound.play('boilerJam')
    Entity.emitFx('smoke', self.x, self.y - 80)
    Entity.emitFx('shake_small', self.x, self.y)
end
-- ¿Cubierto de nieve? (atascado, o en su entrada)
function PC:snowed()
    if self.state == 'intro' then return self.deadTimer >= T.SNOW_AT and self.deadTimer < T.SHAKE_AT end
    return self.state == 'jam'
end

-- ── Golpes: solo atascado; el resto, chapa ──
function PC:hasWindow() return true end
function PC:canHurt() return Boss.canHurt(self) and self.state == 'jam' end
function PC:weakPoint() return self.x, self.y + (0 - CY) * S end
function PC:damage(n, kind)
    if not self:isActive() then return false end
    if self.umb and (kind == 'special' or kind == 'reflect') then self:shutUmbrella(); return false end
    if self.state ~= 'jam' then self:clang(); return false end
    if not Boss.damage(self, n, kind) then return false end
    if self.state == 'jam' then self.jamEnd = math.min(self.jamEnd or math.huge, self.deadTimer + T.AFTER_HIT) end
    return true
end
-- La ráfaga: siempre se para en él (con o sin daño)
function PC:onSpecialHit(power, pa)
    if not self:isActive() then return false end
    self:damage(self:specialDamage(power, pa), 'special')
    return true
end
function PC:onBlastHit() end                                -- (una explosión suelta no le hace nada)
function PC:onDamaged() Entity.emitFx('shake_tick', self.x, self.y) end
function PC:aimPoint() return self.x, self.y end

-- ── Súbditos de reserva (def.summons) ─────────────────────────────────────────
function PC:throwBomb(level, pa)
    if not pa then return end
    local b = self:freeMinion(level, 'glowbomb')
    if not b then return end
    local zx0, zx1, zy0 = self:zb()
    b:appearAt(self.x, self.y - 15 * S)                      -- (sale de la caldera)
    b.owner, b.fake = self, nil
    b:lob(clamp(pa.x, zx0 + TP, zx1 - TP), pa.y, math.min(math.max(zy0 + TP, pa.y - T.BOMB_APEX * TP), b.y - TP / 2), T.BOMB_G)
    Sound.play('bombLob')
end
-- Dónde caen: en la fase 1, donde está el jugador y a sus lados; en la 2, en todas las calles libres menos una, cerca de él
function PC:logColumns(pa)
    local zx0, zx1 = self:zb()
    local lo, hi = zx0 + 60, self.x - T.LOG_CLEAR
    if self.side < 0 then lo, hi = self.x + T.LOG_CLEAR, zx1 - 60 end
    local px = clamp(pa and pa.x or (lo + hi) / 2, lo, hi)
    local out = {}
    if self:phase() == 1 then
        out[1] = px
        for _, d in ipairs({ -1, 1 }) do
            local x = px + d * T.LOG_GAP
            out[#out + 1] = (x >= lo and x <= hi) and x or px - d * T.LOG_GAP * 2
        end
        return shuffle(out)
    end
    local w = (hi - lo) / (T.LANES - 1)
    local mine = math.floor((px - lo) / w + 0.5) + 1
    local gaps = {}
    for i = 1, T.LANES do if i ~= mine and math.abs(i - mine) <= T.LANE_NEAR then gaps[#gaps + 1] = i end end
    local gap = gaps[math.random(#gaps)]
    for i = 1, T.LANES do if i ~= gap then out[#out + 1] = lo + (i - 1) * w end end
    if self.side > 0 then for i = 1, math.floor(#out / 2) do out[i], out[#out + 1 - i] = out[#out + 1 - i], out[i] end end
    return out
end
function PC:tossLogs(level, pa)
    local ph = self:phase()
    for i, x in ipairs(self:logColumns(pa)) do
        local e = self:freeMinion(level, 'loglob')
        if e then e:toss(self.x + self.side * 21 * S, self.y, x, (i - 1) * T.LOG_DELAY[ph]) end
    end
    Sound.play('logToss')
end

-- ── Pelea ─────────────────────────────────────────────────────────────────────
function PC:toStand()
    self:enter('stand')
    self.facing, self.back = -self.side, false
    self.holdT = T.HOLD[self:phase()]
    self.bombT = self.next == 'saw' and rand(T.BOMB_IN[1], T.BOMB_IN[2]) or math.huge
end
-- El aviso de la sierra: a la altura a la que está el jugador AHORA; ya no cambia
function PC:warnSaw(pa)
    self:enter('saw_warn')
    local _, _, zy0 = self:zb()
    self.warnY0 = self.y
    local cy = clamp((pa and pa.y or self.y) - SAW_DY, zy0 + T.TOP[self:phase()], self:floorY() - T.LOW_LIFT)
    self.laneY = math.floor(cy + SAW_DY)
    self.sawX1 = self:restX(-self.side)
    self.sparkT, self.filled = 0, {}
    Sound.play('sawRev')
end
function PC:onFightStart(n)
    self.side, self.facing, self.umb, self.back = 1, -1, false, false
    self.holdT, self.next = T.HOLD_FIRST[2], 'saw'
    self.stepX = self.x
    self:enter('walk')
end
function PC:rollStart(r)
    self.next = r(0, 1) < 0.5 and 'saw' or 'throw'
    self.firstHold = r(T.HOLD_FIRST[1], T.HOLD_FIRST[2])
end

function PC:harmful() return self:isActive() and self.state ~= 'jam' and self.state ~= 'shake' end
function PC:hurtPlayers(level)
    if not self:harmful() then return end
    local boxes = self:contactBoxes()
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false and not pa:isInvulnerable() then
            local ob = pa:getOuterBounds()
            for i, b in ipairs(boxes) do
                if Boss.overlap(ob, b) then
                    local src = require('src/player/DamageSource').of(self, 'body')
                    if i == 1 then
                        Boss.strike(pa, T.HIT_SAW, self:face(), src)
                        Sound.play('sawCut')
                    else Boss.strike(pa, T.HIT_BODY, pa.x < self.x and -1 or 1, src) end
                    break
                end
            end
        end
    end
end
function PC:footsteps()
    if math.abs(self.x - self.stepX) >= T.STEP then self.stepX = self.x; Sound.play('stiltStep') end
end

function PC:updateBoss(dt, level)
    self.levelRef = self.levelRef or level
    local st = self.state
    if st == 'dormant' then return end
    self.deadTimer = self.deadTimer + dt
    local t = self.deadTimer
    self:tickPilot(dt)
    if st == 'fleeing' then
        self.y = self.fleeY0 - smooth(t / 2) * 150 + math.floor(math.sin(t * 2.4) * 14)
        return self:fleeStep(level, dt, t, FLEE_W * S / 2)
    end
    if not self:isActive() then return end
    local ph, pa = self:phase(), self:nearestPlayer(level)
    if st ~= 'jam' and st ~= 'shake' then
        self.puttT = self.puttT - dt
        if self.puttT <= 0 then self.puttT = T.PUTT_EVERY; Sound.play('motorPutt') end
    end
    if st == 'stand' or st == 'throw' or st == 'walk' then self.y = toward(self.y, self:restY(), T.LIFT_SPD * dt) end

    if st == 'walk' then
        self.x = toward(self.x, self:restX(self.side), T.WALK_SPD * dt)
        self:footsteps()
        if self.x == self:restX(self.side) then
            self:toStand()
            if self.firstHold then self.holdT, self.firstHold = self.firstHold, nil end
        end
    elseif st == 'stand' then
        self.holdT, self.bombT = self.holdT - dt, self.bombT - dt
        if self.bombT <= 0 then self.bombT = math.huge; self:throwBomb(level, pa) end
        if self.holdT <= 0 and self:mayAttack(level) then
            if self.next == 'throw' then
                self.next, self.thrown = 'saw', false
                self:enter('throw')
            else
                self.next = 'throw'
                self:warnSaw(pa)
            end
        end
    elseif st == 'throw' then
        if not self.thrown and t >= T.THROW_AT then self.thrown = true; self:tossLogs(level, pa) end
        if t >= T.THROW_T then self:toStand() end
    elseif st == 'saw_warn' then
        self:fillBranches(level)
        self.y = self.warnY0 and self.laneY and self.warnY0 + (self.laneY - SAW_DY - self.warnY0) * smooth(t / T.WARN_MOVE) or self.y
        self.sparkT = (self.sparkT or 0) - dt
        if self.sparkT <= 0 then
            self.sparkT = 0.25
            Entity.emitFx('sparks', self.x + self:face() * (CX - 4) * S, self.y + SAW_DY)
        end
        if t >= T.WARN then self:enter('saw'); Sound.play('sawBuzz') end
    elseif st == 'saw' then
        self:fillBranches(level)
        self.x = toward(self.x, self.sawX1 or self.x, T.SAW_SPD * dt)
        self:footsteps()
        if self.x == self.sawX1 then
            self.side = -self.side
            if ph == 2 and not self.back then
                self.back, self.facing = true, -self.side
                self:warnSaw(pa)
            else self:toStand() end
        end
    elseif st == 'jam' then
        if not self.coughed and t >= T.COUGH then
            self.coughed = true
            Sound.play('cough')
            self:throwBomb(level, pa)
        end
        if t >= (self.jamEnd or 0) then
            self:enter('shake')
            Sound.play('boilerLit')
            Entity.emitFx('snow_puff', self.x, self.y - 80)
        end
    elseif st == 'shake' then
        if t >= T.SHAKE then
            if ph == 2 then self.umb = true; Sound.play('umbrellaOpen') end
            local zx0, zx1 = self:zb()
            self.side = self.x > (zx0 + zx1) / 2 and 1 or -1
            self.stepX = self.x
            self:enter('walk')
        end
    end
    self:hurtPlayers(level)
end

-- ── Entrada: llega andando y se para donde no debía ───────────────────────────
function PC:introFocus()
    local zx0, zx1, zy0, zy1 = self:zb()
    return (zx0 + zx1) / 2, (zy0 + zy1) / 2
end
-- La rama bajo la que se para (la de más a la derecha de su zona) y cuándo ha de temblar para que la nieve le dé en SNOW_AT
function PC:introBranch()
    local best
    for _, e in ipairs(self:myBranches()) do if not best or e.x0 > best.x0 then best = e end end
    if not best then return nil, math.huge end
    local top = self:restY() + (PC.CABIN[3][2] - CY) * S
    return best, T.SNOW_AT - best:timeTo(top - (best.y0 + best.HH))
end
function PC:onIntroStart(level, players)
    self.levelRef = self.levelRef or level
    self.introStep = 0
    self.side, self.facing = 1, -1
    local _, zx1 = self:zb()
    self.x, self.y = zx1 + FW * S * 0.7, self:restY()
    self.introX0, self.stepX = self.x, self.x
    self.branch, self.branchAt = self:introBranch()
end
function PC:updateIntro(dt, level, t)
    if self.state ~= 'intro' then return end
    local step = self.introStep or 0
    local stop = self.branch and self.branch.x0 or self:restX(1)
    self.x = self.introX0 + (stop - self.introX0) * clamp(t / T.WALK_IN, 0, 1)
    self:footsteps()
    if step < 1 and t >= self.branchAt then
        self.introStep = 1
        self.branch.state, self.branch.deadTimer = 'warn', 0
        self.branch:onWarn(level)
    elseif step < 2 and t >= T.SNOW_AT then self.introStep = 2; Sound.play('boilerJam')
    elseif step < 3 and t >= T.SNOW_AT + 0.35 then self.introStep = 3; Sound.play('cough')
    elseif step < 4 and t >= T.SHAKE_AT then
        self.introStep = 4
        Sound.play('boilerLit')
        Entity.emitFx('snow_puff', self.x, self.y - 80)
    end
end
function PC:pilotPose()
    if self.state == 'intro' or self.state == 'ready' then
        if self:snowed() then return 'hurt' end
        if self.state == 'ready' or self.deadTimer >= T.FIST_AT then return 'angry' end
        return self.REST_POSE
    end
    return Machine.pilotPose(self)
end

-- ── Derrota ───────────────────────────────────────────────────────────────────
function PC:onDefeat()
    self.umb = false
    for _, e in ipairs(self.levelRef and self:minions(self.levelRef) or {}) do
        if e.alive and (e.def.name == 'loglob' or e.state == 'falling') then e:spend() end
    end
end

-- ── Red ───────────────────────────────────────────────────────────────────────
function PC:netPackExtra()
    return { math.floor((self.laughT or 0) * 100 + 0.5), self:face(), self.side, self.laneY or 0, self.umb and 1 or 0,
             self.fleeX0 or 0, self.fleeY0 or 0 }
end
function PC:netApplyExtra(a, b, f)
    if type(b[1]) ~= 'number' then return end
    self.laughT, self.facing, self.side = b[1] / 100, (b[2] == 1) and 1 or -1, (b[3] == 1) and 1 or -1
    self.laneY, self.umb, self.fleeX0, self.fleeY0 = b[4], b[5] == 1, b[6], b[7]
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
-- Los zancos: del bastidor a la nieve; andando, levanta uno y luego el otro
function PC:drawStilts(ox, oy, camY)
    local st = self.state
    local walking = st == 'walk' or st == 'saw' or (st == 'intro' and self.deadTimer < T.WALK_IN)
    local foot = walking and math.floor(self.x / (T.STEP / 2)) % 4 or -1
    local bottom = math.floor(self:floorY() + 12 - camY)
    for i, sx in ipairs(STILTS) do
        local y, y1 = oy + STILT_Y * S, bottom - 3 * S - ((foot == (i - 1) * 2) and 5 * S or 0)
        local x = ox + (sx - 2) * S
        while y < y1 do
            local h = math.min(9, math.ceil((y1 - y) / S))
            imgs.stiltCut:setViewport(0, 0, 5, h)
            love.graphics.draw(imgs.stilt.image, imgs.stiltCut, x, y, 0, S, S)
            y = y + 9 * S
        end
        love.graphics.draw(imgs.foot.image, imgs.foot.quads[1], x - 5 * S, y1, 0, S, S)
    end
end
-- La línea de puntos: por dónde va a pasar la sierra
function PC:drawLane(camX, camY)
    if self.state ~= 'saw_warn' or not self.laneY then return end
    local zx0, zx1 = self:zb()
    local f = self:face()
    local a, b = self.x + f * CX * S, f > 0 and zx1 or zx0
    local run = math.floor(love.timer.getTime() * 160) % 32
    local y = math.floor(self.laneY - camY)
    for d = run, math.abs(b - a), 32 do
        local x = math.floor(a + f * d - camX)
        love.graphics.setColor(0.17, 0.09, 0.07, 1)
        love.graphics.rectangle('fill', x - 2, y - 4, 20, 8)
        love.graphics.setColor(1, 0.48, 0.16, 1)
        love.graphics.rectangle('fill', x, y - 2, 16, 4)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

function PC:drawMachine(x, y, now, camY)
    local st, t, ph = self.state, self.deadTimer or 0, self:phase()
    local snow = self:snowed()
    local shaking = st == 'shake' or (st == 'intro' and t >= T.SHAKE_AT and t < T.FIST_AT)
    if st == 'dying_hold' then x = x + math.floor((math.random() * 2 - 1) * 3)
    elseif shaking then x = x + ((math.floor(now * 24) % 2 == 0) and 6 or -6)
    elseif st == 'saw_warn' then x = x + ((math.floor(now * 30) % 2 == 0) and 2 or -2) end
    if st == 'throw' and t < T.THROW_AT then y = y + math.floor(smooth(t / T.THROW_AT) * 3) * S end          -- (se agacha y los lanza)
    local ox, oy = x - CX * S, y - CY * S
    local a = self:ghostAlpha()
    if self:face() > 0 then love.graphics.push(); love.graphics.translate(x, 0); love.graphics.scale(-1, 1); love.graphics.translate(-x, 0) end
    love.graphics.setColor(1, 1, 1, a)
    self:drawStilts(ox, oy, camY)
    self:drawPilotAt(ox + PILOT_X * S, oy + PILOT_Y * S, S, function(px, py)
        love.graphics.draw(imgs.pilot.image, imgs.pilot.quads[1], px, py, 0, S, S)
    end)
    if self:flashRed() then love.graphics.setColor(1, 0.3, 0.3, a) end
    -- (el paraguas: abierto, o del revés mientras no lo vuelve a abrir)
    if self.umb or (ph == 2 and (st == 'stand' or st == 'saw' or st == 'saw_warn' or st == 'throw')) then
        love.graphics.draw(imgs.umb.image, imgs.umb.quads[self.umb and 1 or 2], ox + UMB_X * S, oy + UMB_Y * S, 0, S, S)
    end
    love.graphics.draw(imgs.machine.image, imgs.machine.quads[ph + (snow and 2 or 0)], ox, oy, 0, S, S)
    local v = (st == 'saw' and 24) or (st == 'saw_warn' and 18) or ((shaking or st == 'dying_hold') and 0) or 6
    love.graphics.draw(imgs.saw.image, imgs.saw.quads[snow and 4 or math.floor(now * v) % 3 + 1], ox + SAW_X * S, oy + SAW_Y * S, 0, S, S)
    if self:face() > 0 then love.graphics.pop() end
    love.graphics.setColor(1, 1, 1, 1)
end

function PC:render(camX, camY)
    local st = self.state
    if st == 'dormant' and not EDITOR_VIEW then return end
    local now = love.timer.getTime()
    local x, y = math.floor(self.x - camX), math.floor(self.y - camY)
    love.graphics.setColor(1, 1, 1, 1)
    if st == 'fleeing' or st == 'dead' then
        self:drawFallingParts(imgs.parts, camX, camY)
        love.graphics.draw(imgs.flee.image, imgs.flee.quads[math.floor(now * 4) % 2 + 1], x - FLEE_W / 2 * S, y - FLEE_H / 2 * S, 0, S, S)
        return
    end
    self:drawLane(camX, camY)
    self:drawMachine(x, y, now, camY)
    local a = self:hitAge()
    if a and a < 0.24 then
        love.graphics.draw(imgs.spark.image, imgs.spark.quads[math.min(3, math.floor(a / 0.08) + 1)], x, y - 30, 0, S, S, 3.5, 3.5)
    end
end

function PC:debugBoxes()
    local out = {}
    if self:isActive() then
        local kind = self:harmful() and 'hurt' or 'area'
        for _, b in ipairs(self:contactBoxes()) do out[#out + 1] = { x = b.x, y = b.y, w = b.w, h = b.h, kind = kind } end
    end
    return out
end

Boss.profile(PC, { saw_warn = true })

return {
    name = 'pinechopper', label = 'Talapinos', category = 'Flappy', flappyOnly = true, pace = 'bossPace',
    description = 'Jefe de la Taiga (solo niveles Flappy): el Monstruo Malvado en un aserradero con zancos. Lanza troncos y cruza la sala con '
               .. 'la sierra a tu altura. Que le caiga encima la nieve de una rama: se atasca, y solo entonces le hacen daño la ráfaga y su '
               .. 'bomba devuelta. A media vida se tapa con un paraguas. Necesita ramas nevadas en su zona.',
    class = PC,
    boss = { title = 'TALAPINOS' },
    hide = Boss.HIDE,
    defaults = { points = 50 },
    props = Boss.props({ hp = T.HP, hpPerPlayer = T.HP_PER_PLAYER }, {}),
    summons = function(pl)
        local key, out = 'pc' .. pl.col .. ',' .. pl.row, {}
        for _ = 1, T.LOG_POOL do out[#out + 1] = { type = 'loglob', col = pl.col, row = pl.row, summonKey = key } end
        for _ = 1, T.BOMB_POOL do out[#out + 1] = { type = 'glowbomb', col = pl.col, row = pl.row, summonKey = key } end
        return out
    end,
    editor = { sprite = 'assets/images/bosses/pinechopper/machine-Sheet.png', frameW = FW },
}
