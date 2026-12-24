-- ROMPEHIELOS (Ice-Breaker), jefe de la Tundra: el quinto de la campaña Flappy (docs/design/flappy-zone-5-tundra.md,
-- docs/bosses/icebreaker.md). Un barco rompehielos con un FOCO y un cañón en el mástil, y el Monstruo Malvado al timón. La lección de la
-- zona, al revés: él te busca con la luz; haz que se mire a sí mismo. Solo niveles Flappy.
-- El diseño (10 líneas):
--   1. Navega por el mar helado, abajo; descansa a un lado y nunca sale del agua. El mástil llega a media pantalla.
--   2. En la arena cuelgan dos CRISTALES de hielo (mechanisms/lightcrystal.lua): paran sus tiros y se beben la luz.
--   3. FOCO ('seek'): el haz te sigue, más despacio de lo que vuelas; mientras te alumbra, dispara hielo a donde estás.
--   4. LA VENTANA ('dazzled'): con un cristal ENTRE tú y el foco, la luz se mete en él; en 1 s está lleno y se la devuelve (un RAYO del cristal a su cara): ciego, parado,
--      sin hacer daño. Solo entonces la ráfaga le quita su carga y su bomba devuelta 2; un golpe por ventana. El resto, chapa.
--      Una marca detrás de cada cristal dice dónde ponerse (azul) y que se está llenando (dorada).
--   5. El cristal usado sigue oscuro en el foco siguiente: toca el otro. Si se acaba el foco sin cegarlo, vuelven los dos.
--   6. EMBESTIDA ('ram_warn' 1,3 s, bocina y una línea → 'ram'): cruza rompiendo hielo; todo lo de debajo de la línea. En la fase 2, vuelve.
--   7. MORTERO ('mortar'; traps/snowlob.lua): bolas de nieve que caen donde dice su marca y CONGELAN: 3; en la fase 2, 5.
--   8. FASE 2 (≤ 50 %): el foco lleva una PERSIANA que se abre y se cierra: solo alumbra (y llena) abierta.
--   9. Un SEÑUELO (Decoy) detrás de un cristal le abre la ventana él solo: el foco va a por el muñeco (nearestPlayer).
--  10. Contacto: casco, puente y mástil, −1 y empujón; ciego, nada. Nunca se le pisa. `hp` 12 con un jugador (`bossHp` la escala).
-- Entrada: llega navegando, enciende el foco, le da a un cristal y se ciega solo. Derrota: revienta el foco y HUYE remando en un témpano.
-- Estados: dormant → intro → ready → sail → stand → seek | mortar | ram_warn → ram (→ ram_warn → ram) → stand …; seek → dazzled →
-- recover → sail; → dying_hold → fleeing → dead. Lo que se dibuja sale de state + deadTimer + x, y + netPackExtra (`ang`, `laneY`).
-- Arte: assets/images/bosses/icebreaker/ (tools/art/bosses/make_icebreaker.py, con sus anclas), ×6, mirando a la IZQUIERDA.

local Entity  = require 'src/world/entities/base/Entity'
local Boss    = require 'src/world/entities/base/Boss'
local Machine = require 'src/world/entities/base/EvilMachine'
local EvilMonster = require 'src/world/entities/base/EvilMonster'
local Mud     = require 'src/world/systems/FlightMud'

local IB = Entity.extend(Machine, {
    ATTACKS = { seek = true, mortar = true, ram_warn = true, ram = true },
    OPENINGS = { dazzled = true },
    debugColor = { 0.4, 0.7, 0.95 },
    hitbox = { outerW = 0.8, outerH = 0.8, innerW = 0.7, innerH = 0.7 },
})
IB.hurtSound  = 'bossHurt'
IB.wantsLevel = true

local TP, rad = TILE_PX, math.rad
-- ── Tuning: todos los números del diseño (pares { fase 1, fase 2 }; s y px) ──
local T = {
    HP = 12, HP_PER_PLAYER = 4,
    PHASE2_AT = 0.5,
    EDGE = 200,                             -- de su centro al lado de la zona, en su sitio
    HOLD = { 1.7, 1.1 }, HOLD_FIRST = { 1.0, 1.8 },
    BOMB_IN = { 0.3, 0.8 }, BOMB_G = 900, BOMB_APEX = 2.5,
    -- el foco
    LIGHT_ON = 0.5, SEEK = { 8, 9.5 },
    TRACK = { rad(42), rad(52) }, HALF = rad(8), SEE = rad(2.5),
    ANG = { rad(-72), rad(35) },            -- hasta dónde gira (− = hacia arriba)
    AIM = 0.6, SHOT_EVERY = { 1.3, 1.1 }, SHOT_SPD = 430,
    FILL = { 1.0, 1.5 },                    -- s de luz que llenan un cristal (en la fase 2, casi siempre en dos aperturas de la persiana)
    COVER = 26,                             -- px de más, arriba y abajo, que tapa el cristal
    MARK_D = 150,                           -- del cristal a su marca
    OPEN = 1.7, SHUT = 0.6,                 -- la persiana (fase 2)
    BEAM_T = 0.9, BEAM_GROW = 0.14,         -- el rayo que devuelve el cristal: lo que dura y lo que tarda en llegarle a la cara
    DAZ = { 4.5, 4.0 }, COUGH = 1.0, AFTER_HIT = 0.9, RECOVER = 0.6,
    -- la embestida
    WARN = 1.3, RAM_SPD = 390, CRACK = 130, SAIL_SPD = 240,
    HIT_RAM = { 1, 420, -420, 0.35, 0 },
    HIT_BODY = { 1, 380, -300, 0.3, 0 },
    -- el mortero
    MORTAR_AT = 0.45, MORTAR_T = 1.2, BALLS = { 3, 5 }, BALL_GAP = 190, BALL_DELAY = { 0.35, 0.25 },
    INTRO = 5.8, SAIL_IN = 1.9, LAMP_AT = 2.0, FLASH_T = 1.0, SHAKE_AT = 4.7, FIST_AT = 4.8,
    LAUGH_AT = math.huge, LAUGH_T = 0,      -- (en su entrada no se ríe: le sale mal)
    LAUGH_DEATH = 1.2,
    HURT_T = 0.2, ANGRY_T = 0.6,
    PUTT_EVERY = 0.5,
    FLEE_SPD = 190,
    SHOT_POOL = 4, BALL_POOL = 6, BOMB_POOL = 3,
}
IB.T = T
IB.introLength = T.INTRO

-- Medidas del arte (×6)
local S = 6
local FW, FH, CX, CY = 60, 52, 30, 26
local WATER = 47                                          -- la línea del agua
local LAMP_X, LAMP_Y, LAMP_W = 24, 8, 25
local PILOT_X, PILOT_Y = 41, 6
local STACK_X, STACK_Y = 54, 13
local FLEE_W, FLEE_H = 36, 26
IB.ART = { cx = CX, cy = CY, s = S, h = FH }
IB.CABIN = { { 2, 35, 55, 14 }, { 28, 22, 29, 14 }, { 15, 2, 18, 13 }, { 21, 14, 6, 20 } }     -- casco, puente, foco, mástil
IB.PARTS = { { -36, -110, -120, -420, 4 }, { 150, -40, 90, -380, -3 }, { -150, 90, -190, -260, 2 }, { 40, 20, 60, -460, 5 } }
IB.HURT_STATES = { dying_hold = true, dazzled = true }

local function rand(a, b) return a + math.random() * (b - a) end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function toward(v, to, d) return v < to and math.min(to, v + d) or math.max(to, v - d) end

local imgs = {}
function IB.loadAssets()
    if imgs.ship then return end
    local D = 'icebreaker'
    imgs.ship  = Machine.strip(D, 'ship-Sheet', FW)
    imgs.lamp  = { on = Machine.strip(D, 'lamp-Sheet', LAMP_W), off = Machine.strip(D, 'lamp_off-Sheet', LAMP_W),
                   shut = Machine.strip(D, 'lamp_shut-Sheet', LAMP_W), burn = Machine.strip(D, 'lamp_burn-Sheet', LAMP_W) }
    imgs.parts = Machine.strip(D, 'parts', IB.PART)
    imgs.flee  = Machine.strip(D, 'pilot_flee-Sheet', FLEE_W)
    imgs.pilot = Machine.strip('netcopter', 'pilot-Sheet', 9)
    imgs.spark = Machine.strip('netcopter', 'spark-Sheet', 7)
    EvilMonster.loadAssets()
end
function IB.sizePx() return FW * S, FH * S end

function IB:initBoss()
    self.vx, self.vy, self.onGround, self.flying = 0, 0, false, true
    self.facing, self.side = -1, 1
    self.summonKey = 'ib' .. self.col .. ',' .. self.row
    self.holdT, self.bombT, self.next, self.other = T.HOLD[1], math.huge, 'seek', 'ram'
    self.ang, self.litT, self.shotT, self.used = 0, 0, 0, nil
    self.puttT, self.laughT, self.crackX = 0.2, 0, self.x
    self.back, self.coughed, self.thrown = false, false, false
    self.laneY, self.ramX1, self.dazEnd = nil, nil, nil
    self.fleeX0, self.fleeY0 = nil, nil
end

-- ── Fase ──────────────────────────────────────────────────────────────────────
function IB:phase()
    local m = self.hpMax or 0
    return (m > 0 and self.hp <= m * T.PHASE2_AT) and 2 or 1
end
function IB:bossPhase() return self:phase() end
function IB:angryPhase() return self:phase() == 2 end

-- ── Su sitio: en el agua, a los lados de la zona ─────────────────────────────
function IB:floorY()
    local lv = self.levelRef
    return lv and lv.mud and Mud.surfaceY(lv) or select(4, self:zb())
end
function IB:restX(side)
    local zx0, zx1 = self:zb()
    return side > 0 and zx1 - T.EDGE or zx0 + T.EDGE
end
function IB:restY() return self:floorY() - (WATER - CY) * S end
function IB:setRest(side)
    self.side, self.facing = side, -side
    self.x, self.y = self:restX(side), self:restY()
    self.back, self.ang = false, 0
end
function IB:respawnAvoidX()
    if self.state == 'ram' or self.state == 'ram_warn' then return self:restX(-self.side) end
    return self:restX(self.side)
end
function IB:targetBoxes() return self:contactBoxes() end

-- ── EL FOCO ───────────────────────────────────────────────────────────────────
function IB:lampPos() return self.x + self:face() * (CX - LAMP_X) * S, self.y + (LAMP_Y - CY) * S end
-- El ángulo con que el foco vería (x, y): 0 = hacia delante, − = hacia arriba
function IB:angleTo(x, y)
    local lx, ly = self:lampPos()
    return math.atan2(y - ly, (x - lx) * self:face())
end
-- ¿Sale luz ahora? (encendido y, en la fase 2, con la persiana abierta)
function IB:shining()
    local t = self.deadTimer
    if self.state == 'intro' then return t >= T.LAMP_AT and t < T.LAMP_AT + T.FLASH_T end
    if self.state ~= 'seek' or t < T.LIGHT_ON then return false end
    return self:phase() == 1 or (t - T.LIGHT_ON) % (T.OPEN + T.SHUT) < T.OPEN
end
function IB:myCrystals()
    local out, zx0, zx1 = {}, self:zb()
    for _, e in ipairs(self.levelRef and self.levelRef.liveEntities or {}) do
        if e.def.name == 'lightcrystal' and e.x > zx0 and e.x < zx1 then out[#out + 1] = e end
    end
    return out
end
-- El cristal encendido que queda entre el foco y (x, y) (con COVER px de más arriba y abajo), o nil
function IB:crystalBetween(x, y)
    local lx, ly = self:lampPos()
    for _, c in ipairs(self:myCrystals()) do
        local k = (c.x - lx) / (x - lx)
        if c:usable() and k > 0 and k < 1 then
            local at = ly + (y - ly) * k
            if math.abs(at - c.y) < c.HH + T.COVER then return c end
        end
    end
end
-- Dónde ponerse para que `c` quede en medio: detrás de él, en la línea del foco
function IB:hidePoint(c)
    local lx, ly = self:lampPos()
    local zx0, zx1, zy0 = self:zb()
    local dx, dy = c.x - lx, c.y - ly
    local d = math.max(1, math.sqrt(dx * dx + dy * dy))
    return clamp(c.x + dx / d * T.MARK_D, zx0 + 50, zx1 - 50), math.max(zy0 + 90, c.y + dy / d * T.MARK_D)
end
function IB:useMarks()
    local out = {}
    if self.state == 'seek' then
        for _, c in ipairs(self:myCrystals()) do
            if c:usable() then
                local x, y = self:hidePoint(c)
                out[#out + 1] = { x = math.floor(x), y = math.floor(y), now = c.fill > 0.01 }
            end
        end
    elseif self.state == 'intro' and self:shining() then
        -- (la lección: el cristal que se va a llenar)
        local c = self:introCrystal()
        if c and c:usable() then
            local x, y = self:hidePoint(c)
            out[1] = { x = math.floor(x), y = math.floor(y), now = true }
        end
    end
    return out
end
function IB:startSeek()
    self:enter('seek')
    self.ang, self.litT, self.shotT = 0, 0, 0
    for _, c in ipairs(self:myCrystals()) do if c ~= self.used then c:relight() end end
    self.used = nil
    Sound.play('lampOn')
end
function IB:dazzle(c)
    self:enter('dazzled')
    self.used, self.coughed, self.back = c, false, false
    self.dazEnd = T.DAZ[self:phase()]
    local lx, ly = self:lampPos()
    Entity.emitFx('sparks', lx, ly)
    Entity.emitFx('shake_small', self.x, self.y)
end
function IB:shoot(level, o)
    local n = self:freeMinion(level, 'iceshot')
    if not n then return end
    local lx, ly = self:lampPos()
    local zx0, zx1 = self:zb()
    n:appearAt(lx + math.cos(self.ang) * self:face() * 60, ly + math.sin(self.ang) * 60 + 20)
    n:shoot(o.x, o.y, zx0, zx1, T.SHOT_SPD)
    Sound.play('iceShotFire')
end
function IB:updateSeek(dt, level, o)
    local ph, t = self:phase(), self.deadTimer
    if o then self.ang = toward(self.ang, clamp(self:angleTo(o.x, o.y), T.ANG[1], T.ANG[2]), T.TRACK[ph] * dt) end
    self.shotT = self.shotT - dt
    local on = o and self:shining() and math.abs(self:angleTo(o.x, o.y) - self.ang) < T.HALF + T.SEE
    local c = on and self:crystalBetween(o.x, o.y)
    if c then
        self.litT = 0
        if c:feed(dt / T.FILL[ph]) then return self:dazzle(c) end
    elseif on then
        self.litT = self.litT + dt
        if self.litT >= T.AIM and self.shotT <= 0 then self.shotT = T.SHOT_EVERY[ph]; self:shoot(level, o) end
    else self.litT = 0 end
    if t >= T.SEEK[ph] then self:toStand() end
end

-- ── Golpes: solo ciego; el resto, chapa ──
function IB:hasWindow() return true end
function IB:canHurt() return Boss.canHurt(self) and self.state == 'dazzled' end
function IB:weakPoint() return self:lampPos() end
function IB:damage(n, kind)
    if not self:isActive() then return false end
    if self.state ~= 'dazzled' then self:clang(); return false end
    if not Boss.damage(self, n, kind) then return false end
    if self.state == 'dazzled' then self.dazEnd = math.min(self.dazEnd or math.huge, self.deadTimer + T.AFTER_HIT) end
    return true
end
-- La ráfaga: siempre se para en él (con o sin daño)
function IB:onSpecialHit(power, pa)
    if not self:isActive() then return false end
    self:damage(self:specialDamage(power, pa), 'special')
    return true
end
function IB:onBlastHit() end                                -- (una explosión suelta no le hace nada)
function IB:onDamaged() Entity.emitFx('shake_tick', self.x, self.y) end
function IB:aimPoint() return self.x, self.y end

-- ── Súbditos de reserva (def.summons) ─────────────────────────────────────────
function IB:throwBomb(level, pa)
    if not pa then return end
    local b = self:freeMinion(level, 'glowbomb')
    if not b then return end
    local zx0, zx1, zy0 = self:zb()
    b:appearAt(self.x - self:face() * (STACK_X - CX) * S, self.y + (STACK_Y - CY) * S - 20)          -- (sale de la chimenea)
    b.owner, b.fake = self, nil
    b:lob(clamp(pa.x, zx0 + TP, zx1 - TP), pa.y, math.min(math.max(zy0 + TP, pa.y - T.BOMB_APEX * TP), b.y - TP / 2), T.BOMB_G)
    Sound.play('bombLob')
end
-- El mortero: en fila, de un lado a otro, con una donde está el jugador
function IB:lobSnow(level, pa)
    local ph = self:phase()
    local zx0, zx1 = self:zb()
    local n = T.BALLS[ph]
    local span = (n - 1) * T.BALL_GAP
    local x0 = clamp((pa and pa.x or (zx0 + zx1) / 2) - math.random(0, n - 1) * T.BALL_GAP, zx0 + 50, zx1 - 50 - span)
    local dir = math.random() < 0.5
    for i = 1, n do
        local e = self:freeMinion(level, 'snowlob')
        if e then e:toss(self.x + self:face() * 100, self.y + 40, x0 + (dir and i - 1 or n - i) * T.BALL_GAP, (i - 1) * T.BALL_DELAY[ph]) end
    end
    Sound.play('mortarFire')
end

-- ── Pelea ─────────────────────────────────────────────────────────────────────
function IB:toStand()
    self:enter('stand')
    self.facing, self.back, self.ang = -self.side, false, 0
    self.holdT = T.HOLD[self:phase()]
    self.bombT = self.next == 'seek' and rand(T.BOMB_IN[1], T.BOMB_IN[2]) or math.huge
end
function IB:warnRam()
    self:enter('ram_warn')
    self.laneY = math.floor(self.y - CY * S)
    self.ramX1, self.crackX = self:restX(-self.side), self.x
    Sound.play('shipHorn')
end
function IB:onFightStart(n)
    self.side, self.facing, self.back, self.used = 1, -1, false, nil
    self.next, self.other = 'seek', 'ram'
    for _, c in ipairs(self:myCrystals()) do c:relight() end
    self:enter('sail')
end
function IB:rollStart(r)
    self.other = r(0, 1) < 0.5 and 'ram' or 'mortar'
    self.firstHold = r(T.HOLD_FIRST[1], T.HOLD_FIRST[2])
end

function IB:harmful() return self:isActive() and self.state ~= 'dazzled' and self.state ~= 'recover' end
function IB:hurtPlayers(level)
    if not self:harmful() then return end
    local boxes = self:contactBoxes()
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false and not pa:isInvulnerable() then
            local ob = pa:getOuterBounds()
            for _, b in ipairs(boxes) do
                if Boss.overlap(ob, b) then
                    local src = require('src/player/DamageSource').of(self, 'body')
                    if self.state == 'ram' then Boss.strike(pa, T.HIT_RAM, self:face(), src)
                    else Boss.strike(pa, T.HIT_BODY, pa.x < self.x and -1 or 1, src) end
                    break
                end
            end
        end
    end
end
-- Navegando deprisa rompe el hielo por delante
function IB:crackIce()
    if math.abs(self.x - self.crackX) < T.CRACK then return end
    self.crackX = self.x
    Sound.play('iceCrack')
    Entity.emitFx('ice_shatter', self.x + self:face() * CX * S, self:floorY() - 12)
end

function IB:updateBoss(dt, level)
    self.levelRef = self.levelRef or level
    local st = self.state
    if st == 'dormant' then return end
    self.deadTimer = self.deadTimer + dt
    local t = self.deadTimer
    self:tickPilot(dt)
    if st == 'fleeing' then
        self.y = self:floorY() - 46 + math.floor(math.sin(t * 3) * 6)
        return self:fleeStep(level, dt, t, FLEE_W * S / 2)
    end
    if not self:isActive() then return end
    local ph, pa = self:phase(), self:nearestPlayer(level)
    if st ~= 'dazzled' and st ~= 'recover' then
        self.puttT = self.puttT - dt
        if self.puttT <= 0 then self.puttT = T.PUTT_EVERY; Sound.play('motorPutt') end
    end
    self.y = self:restY()

    if st == 'sail' then
        self.x = toward(self.x, self:restX(self.side), T.SAIL_SPD * dt)
        if self.x == self:restX(self.side) then
            self:toStand()
            if self.firstHold then self.holdT, self.firstHold = self.firstHold, nil end
        end
    elseif st == 'stand' then
        self.holdT, self.bombT = self.holdT - dt, self.bombT - dt
        if self.bombT <= 0 then self.bombT = math.huge; self:throwBomb(level, pa) end
        if self.holdT <= 0 and self:mayAttack(level) then
            if self.next == 'seek' then
                self.next = self.other
                self:startSeek()
            else
                self.other = self.next == 'ram' and 'mortar' or 'ram'
                local go = self.next
                self.next = 'seek'
                if go == 'ram' then self:warnRam() else self.thrown = false; self:enter('mortar') end
            end
        end
    elseif st == 'seek' then
        self:updateSeek(dt, level, pa)
    elseif st == 'mortar' then
        if not self.thrown and t >= T.MORTAR_AT then self.thrown = true; self:lobSnow(level, pa) end
        if t >= T.MORTAR_T then self:toStand() end
    elseif st == 'ram_warn' then
        if t >= T.WARN then self:enter('ram') end
    elseif st == 'ram' then
        self.x = toward(self.x, self.ramX1 or self.x, T.RAM_SPD * dt)
        self:crackIce()
        if self.x == self.ramX1 then
            self.side = -self.side
            if ph == 2 and not self.back then
                self.back, self.facing = true, -self.side
                self:warnRam()
            else self:toStand() end
        end
    elseif st == 'dazzled' then
        if not self.coughed and t >= T.COUGH then
            self.coughed = true
            Sound.play('cough')
            self:throwBomb(level, pa)
        end
        if t >= (self.dazEnd or 0) then self:enter('recover'); Sound.play('lampOn') end
    elseif st == 'recover' then
        if t >= T.RECOVER then self:enter('sail') end
    end
    self:hurtPlayers(level)
end

-- ── Entrada: llega navegando, enciende el foco… y se ciega él solo ────────────
function IB:introFocus()
    local zx0, zx1, zy0, zy1 = self:zb()
    return (zx0 + zx1) / 2, (zy0 + zy1) / 2
end
-- El cristal al que le da (el de más a la derecha de su zona)
function IB:introCrystal()
    local best
    for _, c in ipairs(self:myCrystals()) do if not best or c.x > best.x then best = c end end
    return best
end
function IB:onIntroStart(level, players)
    self.levelRef = self.levelRef or level
    self.introStep = 0
    self.side, self.facing = 1, -1
    local _, zx1 = self:zb()
    self.x, self.y, self.ang = zx1 + FW * S * 0.6, self:restY(), 0
    self.introX0, self.crackX = self.x, self.x
end
function IB:updateIntro(dt, level, t)
    if self.state ~= 'intro' then return end
    local step, c = self.introStep or 0, self:introCrystal()
    self.x = self.introX0 + (self:restX(1) - self.introX0) * clamp(t / T.SAIL_IN, 0, 1)
    self:crackIce()
    if step < 1 and t >= T.LAMP_AT then self.introStep = 1; Sound.play('lampOn')
    elseif step == 1 and self:shining() and c then
        self.ang = toward(self.ang, self:angleTo(c.x, c.y), rad(60) * dt)
        c:feed(dt / (T.FLASH_T - 0.05))
    elseif step == 1 and not self:shining() then
        self.introStep = 2
        if c and c:usable() then c:feed(1) end
        Sound.play('cough')
        Entity.emitFx('sparks', self:lampPos())
    elseif step == 2 and t >= T.SHAKE_AT then self.introStep = 3; Sound.play('lampOn') end
end
function IB:blind()
    if self.state == 'intro' then return self.deadTimer >= T.LAMP_AT + T.FLASH_T and self.deadTimer < T.SHAKE_AT end
    return self.state == 'dazzled'
end
-- s desde que el cristal le devolvió la luz (solo mientras está ciego), o nil
function IB:blindTime()
    if not self:blind() then return nil end
    return self.state == 'intro' and self.deadTimer - T.LAMP_AT - T.FLASH_T or self.deadTimer
end
-- Dónde tiene los ojos
function IB:eyesAt() return self.x + self:face() * (CX - PILOT_X - 4.5) * S, self.y + (PILOT_Y + 5.5 - CY) * S end
-- EL RAYO DE VUELTA (el usuario, 2026-12-23: «agrega el rayo al boss… que quede más claro»): del cristal que se acaba de descargar a sus
-- ojos → x0, y0, x1, y1, cuánto ha recorrido (0-1), cuánto brilla (0-1); nil si no hay. Sale de lo que viaja (los estados y sus tiempos)
function IB:reflection()
    local t = self:blindTime()
    if not t or t >= T.BEAM_T then return nil end
    local c
    for _, e in ipairs(self:myCrystals()) do
        if not e:usable() and e.deadTimer < T.BEAM_T + 0.5 and (not c or e.deadTimer < c.deadTimer) then c = e end
    end
    if not c then return nil end
    local x, y = self:eyesAt()
    return c.x, c.y, x, y, clamp(t / T.BEAM_GROW, 0, 1), clamp((T.BEAM_T - t) / 0.25, 0, 1)
end
function IB:pilotPose()
    local bt = self:blindTime()
    if bt then return bt < T.BEAM_T and 'blind' or 'dizzy' end
    if self.state == 'intro' or self.state == 'ready' then
        if self.state == 'ready' or self.deadTimer >= T.FIST_AT then return 'angry' end
        return self.REST_POSE
    end
    return Machine.pilotPose(self)
end

-- ── Derrota ───────────────────────────────────────────────────────────────────
function IB:onDefeat()
    for _, e in ipairs(self.levelRef and self:minions(self.levelRef) or {}) do
        if e.alive and e.def.name == 'snowlob' then e:spend()
        elseif e.alive and e.def.name == 'iceshot' and e.state == 'fly' then e:splat() end
    end
end

-- ── Red ───────────────────────────────────────────────────────────────────────
function IB:netPackExtra()
    return { math.floor((self.laughT or 0) * 100 + 0.5), self:face(), self.side, self.laneY or 0, math.floor(math.deg(self.ang) * 10 + 0.5),
             self.fleeX0 or 0, self.fleeY0 or 0 }
end
function IB:netApplyExtra(a, b, f)
    if type(b[1]) ~= 'number' then return end
    self.laughT, self.facing, self.side = b[1] / 100, (b[2] == 1) and 1 or -1, (b[3] == 1) and 1 or -1
    self.laneY, self.ang, self.fleeX0, self.fleeY0 = b[4], rad(b[5] / 10), b[6], b[7]
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
-- El haz: columnas de 8 px desde el foco; detrás de un cristal encendido, casi nada (ahí está la sombra)
function IB:drawBeam(camX, camY)
    if not self:shining() then return end
    local lx, ly = self:lampPos()
    local f, zx0, zx1 = self:face(), self:zb()
    local reach = f < 0 and lx - zx0 or zx1 - lx
    local t0, t1 = math.tan(math.max(rad(-85), self.ang - T.HALF)), math.tan(math.min(rad(85), self.ang + T.HALF))
    local stop = math.huge
    for _, c in ipairs(self:myCrystals()) do
        local d = (c.x - lx) * f
        if c:usable() and d > 0 and math.abs(ly + d * math.tan(self.ang) - c.y) < c.HH + T.COVER then stop = math.min(stop, d) end
    end
    local sea = self:floorY() - camY
    for d = math.max(8, math.floor(56 * math.cos(self.ang) / 8) * 8), reach, 8 do          -- (sale de la lente, mire a donde mire)
        local y0 = math.max(0, math.floor((ly + d * t0 - camY) / 4) * 4)
        local y1 = math.min(sea, math.floor((ly + d * t1 - camY) / 4) * 4)
        if y1 > y0 then
            local a = d > stop and 0.07 or 0.24
            love.graphics.setColor(1, 0.9, 0.6, a)
            love.graphics.rectangle('fill', math.floor(lx + f * d - camX) - (f < 0 and 8 or 0), y0, 8, y1 - y0)
            local m = math.floor((y1 - y0) / 4 / 4) * 4
            love.graphics.rectangle('fill', math.floor(lx + f * d - camX) - (f < 0 and 8 or 0), y0 + m, 8, y1 - y0 - m * 2)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end
-- El rayo de vuelta: tiras de 8 px, ancho en el cristal y cerrándose sobre su cara; allí, el destello
function IB:drawReflection(camX, camY)
    local x0, y0, x1, y1, k, a = self:reflection()
    if not x0 then return end
    local n = math.max(1, math.floor(math.abs(x1 - x0) / 8))
    local dir = x1 > x0 and 1 or -1
    local flick = math.floor(love.timer.getTime() * 20) % 2
    for i = 0, math.floor(n * k) do
        local x, y = x0 + dir * i * 8, y0 + (y1 - y0) * i / n
        local h = 44 - 24 * i / n
        for j, c in ipairs({ { 1, 0.85, 0.35, 0.35, 1 }, { 1, 0.95, 0.6, 0.55, 0.62 }, { 1, 1, 0.94, 0.9, 0.28 } }) do
            local hh = math.max(4, math.floor((h * c[5] + (j == 1 and flick * 4 or 0)) / 4) * 4)
            love.graphics.setColor(c[1], c[2], c[3], c[4] * a)
            love.graphics.rectangle('fill', math.floor((x - camX) / 4) * 4 - (dir < 0 and 8 or 0), math.floor((y - camY) / 4) * 4 - hh, 8, hh * 2)
        end
    end
    if k >= 1 then
        local x, y = math.floor((x1 - camX) / 4) * 4, math.floor((y1 - camY) / 4) * 4
        for i = 1, 3 do
            local r = 28 + i * 20 + flick * 8
            love.graphics.setColor(1, 0.95, 0.6, 0.28 * a)
            love.graphics.rectangle('fill', x - r, y - 28 + i * 8, r * 2, 56 - i * 16)
            love.graphics.rectangle('fill', x - 28 + i * 8, y - r, 56 - i * 16, r * 2)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end
-- La línea de puntos: hasta dónde llega el mástil al embestir (por encima se está a salvo)
function IB:drawLane(camX, camY)
    if self.state ~= 'ram_warn' or not self.laneY then return end
    local zx0, zx1 = self:zb()
    local f = self:face()
    local a, b = self.x + f * CX * S, f > 0 and zx1 or zx0
    local run = math.floor(love.timer.getTime() * 160) % 32
    local y, y1 = math.floor(self.laneY - camY), math.floor(self:floorY() - camY)
    local ax, bx = math.floor(math.min(a, b) - camX), math.floor(math.max(a, b) - camX)
    love.graphics.setColor(1, 0.35, 0.2, 0.1 + 0.06 * (math.floor(love.timer.getTime() * 6) % 2))
    love.graphics.rectangle('fill', ax, y, bx - ax, y1 - y)
    for d = run, math.abs(b - a), 32 do
        local x = math.floor(a + f * d - camX)
        love.graphics.setColor(0.17, 0.09, 0.07, 1)
        love.graphics.rectangle('fill', x - 2, y - 4, 20, 8)
        love.graphics.setColor(1, 0.48, 0.16, 1)
        love.graphics.rectangle('fill', x, y - 2, 16, 4)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

function IB:drawShip(x, y, now)
    local st, t, ph = self.state, self.deadTimer or 0, self:phase()
    local blind = self:blind()
    local shaking = st == 'recover' or (st == 'intro' and t >= T.SHAKE_AT and t < T.FIST_AT + 0.4)
    if st == 'dying_hold' then x = x + math.floor((math.random() * 2 - 1) * 3)
    elseif shaking then x = x + ((math.floor(now * 24) % 2 == 0) and 6 or -6)
    elseif st == 'ram_warn' then x = x + ((math.floor(now * 30) % 2 == 0) and 2 or -2) end
    -- (se mece; a la carga, no)
    if st ~= 'ram' and st ~= 'ram_warn' then y = y + math.floor(math.sin(now * 1.8) * 1.5) * 3 end
    local ox, oy = x - CX * S, y - CY * S
    local a = self:ghostAlpha()
    if self:face() > 0 then love.graphics.push(); love.graphics.translate(x, 0); love.graphics.scale(-1, 1); love.graphics.translate(-x, 0) end
    love.graphics.setColor(1, 1, 1, a)
    self:drawPilotAt(ox + PILOT_X * S, oy + PILOT_Y * S, S, function(px, py)
        love.graphics.draw(imgs.pilot.image, imgs.pilot.quads[1], px, py, 0, S, S)
    end)
    if self:flashRed() then love.graphics.setColor(1, 0.3, 0.3, a) end
    love.graphics.draw(imgs.ship.image, imgs.ship.quads[ph], ox, oy, 0, S, S)
    local mode = blind and 'burn' or self:shining() and 'on' or (st == 'seek' and ph == 2) and 'shut' or 'off'
    local L = imgs.lamp[mode]
    local i = clamp(math.floor(math.deg(self.ang) / 22.5 + 4.5), 1, 7)
    local jx = blind and math.floor(now * 16) % 2 * 3 or 0
    love.graphics.draw(L.image, L.quads[i], ox + (LAMP_X - 12) * S + jx, oy + (LAMP_Y - 12) * S, 0, S, S)
    if self:face() > 0 then love.graphics.pop() end
    love.graphics.setColor(1, 1, 1, 1)
end

function IB:render(camX, camY)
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
    self:drawBeam(camX, camY)
    self:drawReflection(camX, camY)
    self:drawShip(x, y, now)
    local a = self:hitAge()
    if a and a < 0.24 then
        love.graphics.draw(imgs.spark.image, imgs.spark.quads[math.min(3, math.floor(a / 0.08) + 1)], x, y - 30, 0, S, S, 3.5, 3.5)
    end
end

function IB:debugBoxes()
    local out = {}
    if self:isActive() then
        local kind = self:harmful() and 'hurt' or 'area'
        for _, b in ipairs(self:contactBoxes()) do out[#out + 1] = { x = b.x, y = b.y, w = b.w, h = b.h, kind = kind } end
    end
    return out
end

Boss.profile(IB, { ram_warn = true })

return {
    name = 'icebreaker', label = 'Rompehielos', category = 'Flappy', flappyOnly = true, pace = 'bossPace',
    description = 'Jefe de la Tundra (solo niveles Flappy): el Monstruo Malvado en un barco rompehielos. Te busca con su foco y te dispara; '
               .. 'embiste por el mar y lanza bolas de nieve que congelan. Ponte detrás de un cristal: se llena de luz y lo ciega, y solo '
               .. 'entonces le hacen daño la ráfaga y su bomba devuelta. Necesita cristales de luz en su zona.',
    class = IB,
    boss = { title = 'ROMPEHIELOS' },
    hide = Boss.HIDE,
    defaults = { points = 50 },
    props = Boss.props({ hp = T.HP, hpPerPlayer = T.HP_PER_PLAYER }, {}),
    summons = function(pl)
        local key, out = 'ib' .. pl.col .. ',' .. pl.row, {}
        for _ = 1, T.SHOT_POOL do out[#out + 1] = { type = 'iceshot', col = pl.col, row = pl.row, summonKey = key } end
        for _ = 1, T.BALL_POOL do out[#out + 1] = { type = 'snowlob', col = pl.col, row = pl.row, summonKey = key } end
        for _ = 1, T.BOMB_POOL do out[#out + 1] = { type = 'glowbomb', col = pl.col, row = pl.row, summonKey = key } end
        return out
    end,
    editor = { sprite = 'assets/images/bosses/icebreaker/ship-Sheet.png', frameW = FW },
}
