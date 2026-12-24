-- SOPLADUNAS (Sand-Blaster), jefe del Desierto: el tercero de la campaña Flappy (docs/design/flappy-plan-7-sand-blaster.md,
-- docs/bosses/sandblaster.md). Un aerodeslizador de chatarra con un VENTILADOR enorme, una TOLVA de arena y el Monstruo Malvado al
-- volante. La lección de la zona hecha jefe: no te fíes de lo que ves ni del aire. Solo niveles Flappy (el jugador vuela).
-- El diseño (10 líneas):
--   1. Se mueve entre cuatro PUESTOS (izquierda / derecha × abajo / arriba), siempre mirando al centro, meciéndose. Nunca se posa a
--      menos de MIN_DIST casillas de un jugador.
--   2. En su puesto ('hover') lanza una BOMBA LUMINOSA (traps/glowbomb.lua).
--   3. SOPLAR: aviso ('blow_warn', 1,2 s: flechas y la primera arena) y 'blow', 3 s de viento por TODA la sala hacia donde mira
--      (Pull: siempre menos que volar) y BOLAS DE ARENA (traps/sandshot.lua; un pilar las para). El velo tapa la vista (el de las
--      tormentas: mechanisms/sandstorm.lua, Storm.look). En la fase 2, a media racha para, avisa y ASPIRA.
--   4. ESPEJISMOS: al acabar se deshace en la arena ('hide') y aparece en otro puesto con 1 copia (2 en la fase 2). La primera
--      tormenta no deja ninguna. Las copias tiemblan y no tienen sombra (src/fx/Shimmer.lua) y no hacen daño: tocarlas las deshace.
--   5. LA VENTANA ('cool'): el ventilador, al rojo, se enfría COOL s. Solo entonces, y solo al de verdad, le hacen daño la ráfaga
--      y su bomba devuelta (2). Un golpe por ventana. El resto del tiempo, chapa.
--   6. Fallar no quita vida: la ráfaga atraviesa la copia y la deshace. Y cada máquina lanza una bomba, solo la suya de verdad.
--   7. CORTINA (fase 2, 'pour'): cruza la sala por arriba soltando arena por la tolva rajada: empuja hacia abajo, sin daño. Cada
--      altura cubre lo que se soltó hace el tiempo que tarda en caer: entra y se vacía cayendo, nada de golpe.
--   8. Contacto: ventilador y cabina, −1 y empujón. Nunca se le pisa. `hp` 12 con un jugador (`bossHp` la escala). Fase 2 con ≤ 50 %.
--   9. Entrada: una tormenta cruza la sala y, al posarse, ahí está; se ríe. Derrota: explosiones y el Monstruo Malvado HUYE colgado
--      del ventilador, puesto de hélice: no muere (EvilMachine).
--  10. Daño: ventilador 1, cabina 1, bomba 1, bola 1. rollStart: el primer puesto, la primera bomba, la primera tormenta.
-- Estados: dormant → intro → ready → hover → blow_warn → blow → hide → cool → hover … (fase 2: hover → pour → hover); → dying_hold →
-- fleeing → dead. Lo que se dibuja sale de state + deadTimer + x, y + netPackExtra (puesto, copias).
-- Arte: assets/images/bosses/sandblaster/ (tools/art/bosses/make_sandblaster.py), ×6, mirando a la IZQUIERDA. En el cuadro de la
-- máquina (50x40, centro (25, 20) = la entidad): el ventilador (22x30) en (0, 5), el piloto (9x16) en (36, 4), detrás del borde.

local Entity  = require 'src/world/entities/base/Entity'
local Boss    = require 'src/world/entities/base/Boss'
local Machine = require 'src/world/entities/base/EvilMachine'
local EvilMonster = require 'src/world/entities/base/EvilMonster'
local Mud     = require 'src/world/systems/FlightMud'
local Storm   = require('src/world/entities/types/mechanisms/sandstorm').class
local Fall    = require('src/world/entities/types/traps/sandfall').class
local Shimmer = require 'src/fx/Shimmer'
local Sight   = require 'src/fx/Sight'

local SB = Entity.extend(Machine, {
    ATTACKS = { blow_warn = true, blow = true, pour = true },
    OPENINGS = { cool = true },
    debugColor = { 0.85, 0.35, 0.25 },
    hitbox = { outerW = 0.8, outerH = 0.8, innerW = 0.7, innerH = 0.7 },
})
SB.hurtSound  = 'bossHurt'
SB.wantsLevel = true

local TP = TILE_PX
-- ── Tuning: todos los números del diseño (pares { fase 1, fase 2 }; s y casillas salvo px) ──
local T = {
    HP = 12, HP_PER_PLAYER = 4,
    PHASE2_AT = 0.5,
    X_FRAC = 1 / 6,                         -- la x de un puesto: el centro de su tercio
    LOW_GAP = 14, HIGH_GAP = 14,            -- px entre la máquina y la arena / el techo de la zona
    MIN_DIST = 3,                           -- casillas a las que se posa, como poco, de un jugador (él y las copias)
    SWAY = 0.2, SWAY_W = 1.7,               -- se mece: casillas y rad/s
    HOLD = { 3.6, 2.0 },                    -- s en su puesto antes de soplar (o de la cortina)
    HOLD_FIRST = { 2.5, 4.0 }, BOMB_FIRST = { 0.8, 2.0 },     -- rollStart
    BOMB_IN = { 0.6, 1.6 },                 -- s hasta la bomba de cada vez que está en su puesto
    BOMB_G = 900, BOMB_APEX = 2.5,
    BLOW_WARN = 1.2, BLOW_T = { 3.0, 3.6 },
    WIND = 220, WIND_RAMP = 0.25,           -- px/s del viento (volar es 330); lo que tarda en llegar a tope
    FLIP = { 1.3, 2.0 },                    -- fase 2: la pausa entre soplar y aspirar
    SHOT_FIRST = 0.4, SHOT_EVERY = { 0.8, 0.6 },
    HIDE = 0.6, FADE = 0.5,                 -- se deshace en la arena / se vuelve a ver
    COOL = { 4.5, 4.0 },                    -- la ventana, ya del todo a la vista
    COOL_BOMB = 1.1,                        -- s de 'cool' a los que cada máquina lanza la suya
    BOMB_SPREAD = 2.6,                      -- casillas entre lo que apuntan unas y otras
    AFTER_HIT = 0.9,                        -- tras el golpe, lo que le queda de ventana (como mucho)
    CRUMBLE = 0.35,                         -- una copia que se deshace
    POUR_PRE = 0.9, POUR_T = 3.2, POUR_END = 0.8, POUR_HALF = 1,      -- subir, cruzar, vaciarse; media anchura de la cortina
    HIT_FAN = { 1, 420, -160, 0.35, 0 },
    HIT_BODY = { 1, 380, -260, 0.3, 0 },
    INTRO = 4.2, GUST_AT = 0.6, GUST_END = 1.9, SHOW_AT = 1.7, SHOW_T = 0.8, MOTOR_AT = 2.5, LAUGH_AT = 2.8, LAUGH_T = 4 / 3,
    LAUGH_DEATH = 1.2,
    HURT_T = 0.2, ANGRY_T = 0.6,
    PUTT_EVERY = 0.45, GUST_EVERY = 0.9,    -- ruidos de ambiente (limitados)
    FLEE_SPD = 230,
    SHOT_POOL = 8, BOMB_POOL = 6,
}
SB.T = T
SB.introLength = T.INTRO

-- Medidas del arte (×6)
local S = 6
local FW, FH, CX, CY = 50, 40, 25, 20
local FAN_X, FAN_Y, FAN_W, FAN_H = 0, 5, 22, 30
local PILOT_X, PILOT_Y = 36, 4
local FLEE_W, FLEE_H = 36, 30
local HALF_H = (39 - CY) * S                               -- de su centro al borde del faldón
SB.ART = { cx = CX, cy = CY, s = S, h = FH }
SB.CABIN = { { 2, 7, 18, 26 }, { 20, 14, 26, 23 }, { 36, 5, 9, 15 } }      -- ventilador, cuerpo y faldón, piloto
SB.PARTS = { { 10, -90, 60, -320, 2 }, { 60, 0, 130, -240, -3 }, { 0, 90, -90, -160, 3 }, { -110, 0, -160, -280, -5 } }
SB.HURT_STATES = { dying_hold = true }

local function rand(a, b) return a + math.random() * (b - a) end
local function smooth(k) k = math.max(0, math.min(1, k)); return k * k * (3 - 2 * k) end
local function shuffle(l) for i = #l, 2, -1 do local j = math.random(i); l[i], l[j] = l[j], l[i] end return l end

local imgs = {}
function SB.loadAssets()
    if imgs.machine then return end
    local D = 'sandblaster'
    imgs.machine = Machine.strip(D, 'machine-Sheet', FW)
    imgs.fan     = Machine.strip(D, 'fan-Sheet', FAN_W)
    imgs.copy    = Machine.strip(D, 'copy-Sheet', FW)
    imgs.parts   = Machine.strip(D, 'parts', SB.PART)
    imgs.flee    = Machine.strip(D, 'pilot_flee-Sheet', FLEE_W)
    imgs.pilot   = Machine.strip('netcopter', 'pilot-Sheet', 9)
    imgs.spark   = Machine.strip('netcopter', 'spark-Sheet', 7)
    imgs.copyRows = {}
    for i = 1, 3 do imgs.copyRows[i] = Shimmer.rows(imgs.copy.image, (i - 1) * FW, FW, FH) end
    EvilMonster.loadAssets()
end
function SB.sizePx() return FW * S, FH * S end

function SB:initBoss()
    self.vx, self.vy, self.onGround, self.flying = 0, 0, false, true
    self.facing, self.side, self.post = -1, 1, 3
    self.summonKey = 'sb' .. self.col .. ',' .. self.row
    self.holdT, self.bombT, self.shotT = T.HOLD[1], T.BOMB_IN[2], T.SHOT_FIRST
    self.puttT, self.gustT, self.laughT, self.swayT = 0.2, 0, 0, 0
    self.copies, self.storms, self.poured, self.bombed = {}, 0, false, false
    self.coolEnd = nil
    self.fleeX0, self.fleeY0 = nil, nil
end

-- ── Fase ──────────────────────────────────────────────────────────────────────
function SB:phase()
    local m = self.hpMax or 0
    return (m > 0 and self.hp <= m * T.PHASE2_AT) and 2 or 1
end
function SB:bossPhase() return self:phase() end
function SB:angryPhase() return self:phase() == 2 end

-- ── Los puestos: 1 izquierda abajo, 2 izquierda arriba, 3 derecha abajo, 4 derecha arriba ──
local function sideOf(post) return post <= 2 and -1 or 1 end
function SB:lowY()
    local lv = self.levelRef
    return (lv and Mud.surfaceY(lv) or select(4, self:zb())) - T.LOW_GAP - HALF_H
end
function SB:highY() local _, _, zy0 = self:zb(); return zy0 + T.HIGH_GAP + CY * S end
function SB:sideX(side)
    local zx0, zx1 = self:zb()
    local w = zx1 - zx0
    return side > 0 and (zx1 - w * T.X_FRAC) or (zx0 + w * T.X_FRAC)
end
function SB:postPos(p) return self:sideX(sideOf(p)), (p % 2 == 1) and self:lowY() or self:highY() end
function SB:setPost(p)
    self.post, self.side = p, sideOf(p)
    self.facing = -self.side
    self.x, self.y = self:postPos(p)
    self.y = self.y + self:sway()
end
function SB:sway(i) return math.sin((self.swayT or 0) * T.SWAY_W + (i or 0) * 1.9) * T.SWAY * TP end
function SB:respawnAvoidX() return self:sideX(self.side or 1) end

-- Al posarse la arena: un puesto para él (otro que el de antes si puede) y para las copias, lejos de los jugadores
function SB:choosePosts(level)
    local free, best, bestD = {}, 1, -1
    for p = 1, 4 do
        local x, y = self:postPos(p)
        local d = math.huge
        for _, pa in ipairs(level.players or {}) do
            if not pa.dying then d = math.min(d, math.sqrt((pa.x - x) ^ 2 + (pa.y - y) ^ 2)) end
        end
        if d >= T.MIN_DIST * TP then free[#free + 1] = p end
        if d > bestD then best, bestD = p, d end
    end
    if #free == 0 then free[1] = best end
    shuffle(free)
    if free[1] == self.post and #free > 1 then free[1], free[2] = free[2], free[1] end
    self.storms = self.storms + 1
    local n = (self.storms == 1) and 0 or self:phase()
    self.copies = {}
    for i = 2, math.min(#free, n + 1) do self.copies[#self.copies + 1] = { post = free[i] } end
    self:setPost(free[1])
end

-- ── Lo que se ve de él (0-1) y de cada copia: nada aparece ni se va de golpe ──
function SB:showAlpha()
    local st, t = self.state, self.deadTimer or 0
    if st == 'intro' then return smooth((t - T.SHOW_AT) / T.SHOW_T) end
    if st == 'hide' then return 1 - smooth(t / T.HIDE) end
    if st == 'cool' then return smooth(t / T.FADE) end
    return 1
end
function SB:copyAlpha(c)
    local a = (self.state == 'cool') and smooth((self.deadTimer or 0) / T.FADE) or 1
    return a * (c.fadeT and math.max(0, 1 - c.fadeT / T.CRUMBLE) or 1)
end
-- ¿Está del todo ahí? (escondido no toca ni lo tocan)
function SB:isSolidNow() return self.state ~= 'hide' and not (self.state == 'cool' and (self.deadTimer or 0) < T.FADE) end
-- LA VENTANA: enfriándose y ya a la vista
function SB:isOpen() return self.state == 'cool' and (self.deadTimer or 0) >= T.FADE end

function SB:targetBoxes() return self:isSolidNow() and self:contactBoxes() or {} end
-- La máquina de una copia: la caja que tendría de verdad
function SB:copyBox(c, i)
    local x, y = self:postPos(c.post)
    y = y + self:sway(i)
    return { x = x - (CX - 3) * S, y = y - 15 * S, w = 43 * S, h = 33 * S }
end
function SB:crumble(c)
    if c.fadeT then return end
    c.fadeT = 0
    local x, y = self:postPos(c.post)
    Sound.play('mirageGone')
    Entity.emitFx('sand_splash', x, y)
end
function SB:updateCopies(dt, level)
    for i = #self.copies, 1, -1 do
        local c = self.copies[i]
        if c.fadeT then
            c.fadeT = c.fadeT + dt
            if c.fadeT >= T.CRUMBLE then table.remove(self.copies, i) end
        elseif self.state ~= 'cool' then self:crumble(c)
        else
            local box = self:copyBox(c, i)
            for _, pa in ipairs(level.players or {}) do
                if not pa.dying then
                    if Boss.overlap(box, pa:getInnerBounds()) then self:crumble(c) end
                    for _, b in ipairs(pa.bursts or {}) do       -- (la ráfaga la atraviesa: no es un cuerpo)
                        if b.x > box.x and b.x < box.x + box.w and b.y > box.y and b.y < box.y + box.h then self:crumble(c) end
                    end
                end
            end
        end
    end
end

-- ── EL VIENTO (Pull): por toda la sala, hacia donde mira; en la fase 2, tras una pausa, al revés ──
-- → fuerza con signo (1 sopla, −1 aspira, 0 nada) y si está en la pausa
function SB:windK()
    if self.state ~= 'blow' then return 0, false end
    local t, ph, R = self.deadTimer or 0, self:phase(), T.WIND_RAMP
    local function gust(a, b) return math.max(0, math.min(1, (t - a) / R, (b - t) / R)) end
    if ph == 1 then return gust(0, T.BLOW_T[1]), false end
    if t < T.FLIP[1] then return gust(0, T.FLIP[1]), false end
    if t < T.FLIP[2] then return 0, true end
    return -gust(T.FLIP[2], T.BLOW_T[2]), false
end
function SB:pullAt(x, y)
    if not self:isActive() then return nil end
    local k = self:windK()
    if k == 0 then return nil end
    local zx0, zx1, zy0, zy1 = self:zb()
    if x < zx0 or x > zx1 or y < zy0 or y > zy1 then return nil end
    return self:face() * T.WIND * k, 0
end

-- ── LA CORTINA (Push): a cada altura, la arena que soltó hace lo que tarda en caer hasta ella ──
function SB:pourX(t) return self.pourX0 + (self.pourX1 - self.pourX0) * smooth((t - T.POUR_PRE) / T.POUR_T) end
function SB:pourTop() return self:highY() + HALF_H - 2 * S end
-- El centro de la cortina a la altura y (nil = ahí no hay arena ahora)
function SB:curtainAt(y)
    if self.state ~= 'pour' or not self.pourX0 then return nil end
    local y0 = self:pourTop()
    if y < y0 then return nil end
    local t = (self.deadTimer or 0) - (y - y0) / Fall.RUN
    if t < T.POUR_PRE or t > T.POUR_PRE + T.POUR_T then return nil end
    return self:pourX(t)
end
SB.fallsFromAbove = true             -- (su cortina: el PARAGUAS la para, systems/Push)
function SB:pushAt(x, y)
    local cx = self:curtainAt(y)
    if not cx or math.abs(x - cx) > T.POUR_HALF * TP then return nil end
    return 0, Fall.PUSH
end
function SB:canBePushed() return false end

-- ── Golpes: solo en la ventana; el resto, chapa ──
function SB:hasWindow() return true end
function SB:canHurt() return Boss.canHurt(self) and self:isOpen() end
-- (la flecha, también sobre las copias que siguen enteras: solo sobre él lo delataría)
function SB:weakMarks()
    local out = Boss.weakMarks(self)
    if #out > 0 then
        for i, c in ipairs(self.copies) do
            if not c.fadeT then
                local x, y = self:postPos(c.post)
                local dy = y + self:sway(i) - self.y
                out[#out + 1] = { x, out[1][2] + dy, out[1][3] + dy, out[1][4] }
            end
        end
    end
    return out
end
function SB:damage(n, kind)
    if not self:isActive() or not self:isSolidNow() then return false end
    if not self:isOpen() then self:clang(); return false end
    if not Boss.damage(self, n, kind) then return false end
    if self.state == 'cool' then self.coolEnd = math.min(self.coolEnd or math.huge, self.deadTimer + T.AFTER_HIT) end
    return true
end
-- La ráfaga: siempre se para en él (con o sin daño)
function SB:onSpecialHit(power, pa)
    if not self:isActive() or not self:isSolidNow() then return false end
    self:damage(self:specialDamage(power, pa), 'special')
    return true
end
function SB:onBlastHit() end                                -- (una explosión suelta no le hace nada)
function SB:onDamaged(n, kind)
    if self:phase() == 2 and not self.cracked then
        self.cracked = true                                 -- (la tolva se raja: fase 2)
        Sound.play('hopperCrack')
        Entity.emitFx('shake_small', self.x, self.y)
    else Entity.emitFx('shake_tick', self.x, self.y) end
end
function SB:aimPoint() return self.x, self.y end

-- ── Súbditos de reserva (def.summons) ─────────────────────────────────────────
function SB:throwBomb(level, pa, x, y, face, off, fake)
    if not pa then return end
    local b = self:freeMinion(level, 'glowbomb')
    if not b then return end
    local zx0, zx1, zy0 = self:zb()
    b:appearAt(x + face * S, y - 18 * S)                     -- (sale de la tolva)
    b.owner, b.fake = self, fake or nil
    local tx = math.max(zx0 + TP, math.min(zx1 - TP, pa.x + (off or 0) * TP))
    b:lob(tx, pa.y, math.min(math.max(zy0 + TP, pa.y - T.BOMB_APEX * TP), b.y - TP / 2), T.BOMB_G)
    Sound.play('bombLob')
end
-- Enfriándose: una por máquina, cada una a un sitio (al azar cuál); solo la suya es de verdad
function SB:throwAll(level, pa)
    local list = { { x = self.x, y = self.y, face = self:face() } }
    for i, c in ipairs(self.copies) do
        if not c.fadeT then
            local x, y = self:postPos(c.post)
            list[#list + 1] = { x = x, y = y + self:sway(i), face = -sideOf(c.post), fake = true }
        end
    end
    local offs = {}
    for i = 1, #list do offs[i] = (i - (#list + 1) / 2) * T.BOMB_SPREAD end
    -- (cerca de un lado de la sala, el abanico entero se corre hacia dentro: no caen dos en el mismo sitio)
    if pa then
        local zx0, zx1 = self:zb()
        local lo, hi = (zx0 + TP - pa.x) / TP - offs[1], (zx1 - TP - pa.x) / TP - offs[#offs]
        local d = math.max(lo, math.min(0, hi))
        for i = 1, #offs do offs[i] = offs[i] + d end
    end
    shuffle(offs)
    for i, m in ipairs(list) do self:throwBomb(level, pa, m.x, m.y, m.face, offs[i], m.fake) end
end
function SB:shoot(level, pa)
    local e = self:freeMinion(level, 'sandshot')
    if not e then return end
    local zx0, zx1 = self:zb()
    e:appearAt(self.x + self:face() * (CX - FAN_W / 2) * S, self.y)
    e:fire(self:face(), pa and pa.x, pa and pa.y, zx0, zx1)
    Sound.play('sandShot')
end

-- ── Pelea ─────────────────────────────────────────────────────────────────────
function SB:toHover()
    local ph = self:phase()
    self:enter('hover')
    self.holdT, self.bombT = T.HOLD[ph], rand(T.BOMB_IN[1], T.BOMB_IN[2])
end
function SB:onFightStart(n)
    self:setPost(self.x < (select(1, self:zb()) + select(2, self:zb())) / 2 and 1 or 3)
    self:enter('hover')
    self.holdT, self.bombT = T.HOLD_FIRST[2], T.BOMB_FIRST[2]
    self.storms, self.poured, self.copies = 0, false, {}
end
function SB:rollStart(r)
    self.holdT, self.bombT = r(T.HOLD_FIRST[1], T.HOLD_FIRST[2]), r(T.BOMB_FIRST[1], T.BOMB_FIRST[2])
    self.swayT = r(0, 3)
end

function SB:hurtPlayers(level)
    if not self:isSolidNow() then return end
    local boxes = self:contactBoxes()
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false and not pa:isInvulnerable() then
            local ob, src = pa:getOuterBounds(), nil
            for i, b in ipairs(boxes) do
                if Boss.overlap(ob, b) then
                    src = require('src/player/DamageSource').of(self, 'body')
                    if i == 1 then Boss.strike(pa, T.HIT_FAN, self:face(), src)
                    else Boss.strike(pa, T.HIT_BODY, pa.x < self.x and -1 or 1, src) end
                    break
                end
            end
        end
    end
end

function SB:updateBoss(dt, level)
    self.levelRef = self.levelRef or level
    local st = self.state
    if st == 'dormant' then return end
    self.deadTimer = self.deadTimer + dt
    self.swayT = self.swayT + dt
    local t = self.deadTimer
    self:tickPilot(dt)
    if st == 'fleeing' then
        self.y = self.fleeY0 - math.min(1, t) * 40 + math.floor(math.sin(t * 7) * 6)
        return self:fleeStep(level, dt, t, FLEE_W * S / 2)
    end
    if not self:isActive() then return end
    local ph, pa = self:phase(), self:nearestPlayer(level)
    self.puttT = self.puttT - dt
    if self.puttT <= 0 then self.puttT = T.PUTT_EVERY; Sound.play('motorPutt') end
    self:updateCopies(dt, level)
    if st ~= 'pour' then
        local x, y = self:postPos(self.post)
        self.x, self.y = x, y + self:sway()
    end

    if st == 'hover' then
        self.holdT, self.bombT = self.holdT - dt, self.bombT - dt
        if self.bombT <= 0 then
            self.bombT = math.huge
            self:throwBomb(level, pa, self.x, self.y, self:face())
        end
        if self.holdT <= 0 and self:mayAttack(level) then
            if ph == 2 and not self.poured then
                self.poured = true
                self.pourX0, self.pourX1, self.pourY0 = self.x, self:sideX(-self.side), self.y
                self:enter('pour')
                Sound.play('sandRev')
            else
                self.poured = false
                self:enter('blow_warn')
                Sound.play('sandRev'); Sound.play('windWarn')
            end
        end
    elseif st == 'blow_warn' then
        if t >= T.BLOW_WARN then
            self:enter('blow')
            self.shotT, self.gustT = T.SHOT_FIRST, 0
        end
    elseif st == 'blow' then
        local k, lull = self:windK()
        self.gustT, self.shotT = self.gustT - dt, self.shotT - dt
        if lull and not self.lullSnd then self.lullSnd = true; self.gustT = 0; Sound.play('sandRev') end
        if self.gustT <= 0 and k ~= 0 then self.gustT = T.GUST_EVERY; Sound.play('sandBlow') end
        if self.shotT <= 0 and k > 0 then self.shotT = T.SHOT_EVERY[ph]; self:shoot(level, pa) end
        if t >= T.BLOW_T[ph] then self.lullSnd = false; self:enter('hide') end
    elseif st == 'hide' then
        if t >= T.HIDE then
            self:choosePosts(level)
            self:enter('cool')
            self.coolEnd, self.bombed = T.FADE + T.COOL[ph], false
            Sound.play('fanCool')
        end
    elseif st == 'cool' then
        if not self.bombed and t >= T.COOL_BOMB then self.bombed = true; self:throwAll(level, pa) end
        if t >= (self.coolEnd or 0) then self:toHover() end
    elseif st == 'pour' then
        self.x = self:pourX(t)
        self.y = self.pourY0 + (self:highY() - self.pourY0) * smooth(t / T.POUR_PRE)
        if t >= T.POUR_PRE and not self.pourSnd then self.pourSnd = true; Sound.play('sandPour') end
        local to = (self.pourX1 > self.pourX0) and 1 or -1                        -- (el lado al que va)
        if t >= T.POUR_PRE + T.POUR_T / 2 and self.side ~= to then                -- (se gira a mitad, UNA vez)
            self.side, self.facing = to, -to
        end
        if t >= T.POUR_PRE + T.POUR_T + T.POUR_END then
            self.pourSnd = false
            self.post = self.side > 0 and 4 or 2
            self.swayT = 0                                 -- (sigue desde donde está)
            self:toHover()
        end
    end
    self:hurtPlayers(level)
end

-- ── Entrada: una tormenta cruza la sala vacía y, al posarse, ahí está ─────────
function SB:introFocus()
    local zx0, zx1, zy0, zy1 = self:zb()
    return (zx0 + zx1) / 2, (zy0 + zy1) / 2
end
function SB:onIntroStart(level, players)
    self.levelRef = self.levelRef or level
    self.introStep = 0
    self:setPost(3)
end
function SB:updateIntro(dt, level, t)
    self.swayT = self.swayT + dt
    self:setPost(3)
    local step = self.introStep
    if step < 1 then self.introStep = 1; Sound.play('windWarn')
    elseif step < 2 and t >= T.GUST_AT then self.introStep = 2; Sound.play('sandBlow')
    elseif step < 3 and t >= T.MOTOR_AT then self.introStep = 3; Sound.play('cough'); Sound.play('sandRev') end
    if t >= T.LAUGH_AT and t < T.LAUGH_AT + T.LAUGH_T then EvilMonster.laughSounds(math.max(0, t - dt - T.LAUGH_AT), t - T.LAUGH_AT) end
end

-- ── Derrota ───────────────────────────────────────────────────────────────────
function SB:onDefeat()
    self.copies = {}
    for _, e in ipairs(self.levelRef and self:minions(self.levelRef) or {}) do
        if e.alive and (e.def.name == 'sandshot' or e.state == 'falling') then e:spend() end
    end
end

-- ── Red ───────────────────────────────────────────────────────────────────────
function SB:netPackExtra()
    local out = { math.floor((self.laughT or 0) * 100 + 0.5), self.post, self:face(), math.floor((self.swayT or 0) * 100),
                  math.floor(self.pourX0 or 0), math.floor(self.pourX1 or 0), self.fleeX0 or 0, self.fleeY0 or 0, #self.copies }
    for _, c in ipairs(self.copies) do
        out[#out + 1] = c.post
        out[#out + 1] = c.fadeT and math.floor(c.fadeT * 100 + 0.5) or -1
    end
    return out
end
function SB:netApplyExtra(a, b, f)
    if type(b[1]) ~= 'number' then return end
    self.laughT, self.post, self.facing, self.swayT = b[1] / 100, b[2] or 3, (b[3] == 1) and 1 or -1, (b[4] or 0) / 100
    self.side = -self.facing
    self.pourX0, self.pourX1, self.fleeX0, self.fleeY0 = b[5], b[6], b[7], b[8]
    self.copies = {}
    for i = 1, b[9] or 0 do
        local p, ft = b[8 + i * 2], b[9 + i * 2]
        if p then self.copies[i] = { post = p, fadeT = (ft or -1) >= 0 and ft / 100 or nil } end
    end
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
-- El velo: el de una tormenta (Storm.look), con lo que el jefe hace ahora
function SB:stormLook(dt)
    if not self.storm then
        local x0, x1, y0, y1 = self:zb()
        self.storm = Storm.look(x0, y0, x1, y1)
    end
    local s, st, t = self.storm, self.state, self.deadTimer or 0
    s.levelRef = self.levelRef
    local fwd = self:face() > 0 and 1 or 2
    if st == 'intro' then
        s.state, s.deadTimer, s.dir = (t < T.GUST_AT and 'warn') or (t < T.GUST_END and 'blow') or 'calm', t, 2
    elseif st == 'blow_warn' then s.state, s.deadTimer, s.dir = 'warn', t, fwd
    elseif st == 'blow' then
        local flipped = self:phase() == 2 and t >= T.FLIP[1]
        s.state = (flipped and t < T.FLIP[2]) and 'warn' or 'blow'
        s.deadTimer, s.dir = t, flipped and (3 - fwd) or fwd
    else s.state = 'calm' end
    s:tickLook(dt)
    return s
end

local fallImg, fallRows
function SB:drawCurtain(camX, camY)
    if self.state ~= 'pour' or not self.pourX0 then return end
    if not fallImg then
        fallImg = love.graphics.newImage('assets/images/world/flappy/sandfall-Sheet.png')
        fallImg:setFilter('nearest', 'nearest')
        fallRows = {}
        for f = 1, 3 do
            fallRows[f] = {}
            for r = 0, 3 do fallRows[f][r] = love.graphics.newQuad((f - 1) * 16, r * 4, 16, 4, fallImg:getDimensions()) end
        end
    end
    local y0, y1 = self:pourTop(), self.levelRef and Mud.surfaceY(self.levelRef) or select(4, self:zb())
    local run = math.floor(love.timer.getTime() * 460 / 16)
    local veil, t = Sight.veil(self.levelRef), self.deadTimer or 0
    -- (el hilillo que avisa, debajo de él mientras sube)
    if t < T.POUR_PRE then
        love.graphics.setColor(1, 1, 1, veil)
        local bottom = math.min(y1, y0 + t * Fall.RUN)
        for y = self.y + HALF_H - 2 * S, bottom, 16 do
            love.graphics.draw(fallImg, fallRows[3][(math.floor(y / 16) - run) % 4], math.floor(self.x - 32 - camX), math.floor(y - camY), 0, 4, 4)
        end
    end
    love.graphics.setColor(1, 1, 1, 0.94 * veil)
    for y = y0, y1, 16 do
        local cx = self:curtainAt(y)
        if cx then
            cx = math.floor(cx / 4) * 4
            local r = (math.floor((y - y0) / 16) - run) % 4
            for i = 0, T.POUR_HALF * 2 - 1 do
                love.graphics.draw(fallImg, fallRows[i % 2 + 1][r], math.floor(cx - T.POUR_HALF * TP + i * TP - camX), math.floor(y - camY), 0, 4, math.min(4, (y1 - y) / 4))
            end
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

function SB:drawCopies(camX, camY, now)
    local sight = Sight.on(self.levelRef)
    for i, c in ipairs(self.copies) do
        local x, y = self:postPos(c.post)
        y = y + self:sway(i)
        x, y = math.floor(x - CX * S - camX), math.floor(y - CY * S - camY)
        local mirror = sideOf(c.post) < 0
        love.graphics.setColor(1, 1, 1, self:copyAlpha(c))
        if sight then love.graphics.draw(imgs.copy.image, imgs.copy.quads[3], mirror and x + FW * S or x, y, 0, mirror and -S or S, S)
        else Shimmer.draw(imgs.copy.image, imgs.copyRows[self:phase()], x, y, now, S, false, mirror) end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- El ventilador: 1-4 gira (deprisa al soplar; al revés si aspira), 5 al rojo
function SB:fanFrame(now)
    local st = self.state
    if st == 'cool' or st == 'dying_hold' then return 5 end
    local v = (st == 'blow' and 24) or (st == 'blow_warn' and 16) or 7
    if self:windK() < 0 then v = -v end
    return math.floor(now * v) % 4 + 1
end

function SB:drawMachine(x, y, now)
    local st = self.state
    if st == 'dying_hold' then x = x + math.floor((math.random() * 2 - 1) * 3) end
    if st == 'blow_warn' then x = x + ((math.floor(now * 30) % 2 == 0) and 2 or -2) end
    local ox, oy = x - CX * S, y - CY * S
    local xf = self:face() > 0
    local a = self:showAlpha() * self:ghostAlpha()
    if xf then love.graphics.push(); love.graphics.translate(x, 0); love.graphics.scale(-1, 1); love.graphics.translate(-x, 0) end
    love.graphics.setColor(1, 1, 1, a)
    self:drawPilotAt(ox + PILOT_X * S, oy + PILOT_Y * S, S, function(px, py)
        love.graphics.draw(imgs.pilot.image, imgs.pilot.quads[1], px, py, 0, S, S)
    end)
    if self:flashRed() then love.graphics.setColor(1, 0.3, 0.3, a) end
    love.graphics.draw(imgs.machine.image, imgs.machine.quads[self:phase()], ox, oy, 0, S, S)
    love.graphics.draw(imgs.fan.image, imgs.fan.quads[self:fanFrame(now)], ox + FAN_X * S, oy + FAN_Y * S, 0, S, S)
    if xf then love.graphics.pop() end
    love.graphics.setColor(1, 1, 1, 1)
end

function SB:render(camX, camY)
    local st = self.state
    if st == 'dormant' and not EDITOR_VIEW then return end
    local now = love.timer.getTime()
    local dt = math.min(0.1, now - (self.lookT or now))
    self.lookT = now
    local x, y = math.floor(self.x - camX), math.floor(self.y - camY)
    love.graphics.setColor(1, 1, 1, 1)
    if st == 'fleeing' or st == 'dead' then
        self:drawFallingParts(imgs.parts, camX, camY)
        love.graphics.draw(imgs.flee.image, imgs.flee.quads[math.floor(now * 14) % 2 + 1], x - FLEE_W / 2 * S, y - FLEE_H / 2 * S, 0, S, S)
    else
        self:drawCurtain(camX, camY)
        self:drawCopies(camX, camY, now)
        self:drawMachine(x, y, now)
        local a = self:hitAge()
        if a and a < 0.24 then
            love.graphics.draw(imgs.spark.image, imgs.spark.quads[math.min(3, math.floor(a / 0.08) + 1)], x, y - 30, 0, S, S, 3.5, 3.5)
        end
    end
    if self.zone then self:stormLook(dt):render(camX, camY) end
end

function SB:debugBoxes()
    local out = {}
    if self:isActive() and self:isSolidNow() then
        for _, b in ipairs(self:contactBoxes()) do out[#out + 1] = { x = b.x, y = b.y, w = b.w, h = b.h, kind = 'hurt' } end
    end
    for i, c in ipairs(self.copies) do
        local b = self:copyBox(c, i)
        b.kind = 'area'
        out[#out + 1] = b
    end
    return out
end

Boss.profile(SB, { blow_warn = true })

return {
    name = 'sandblaster', label = 'Sopladunas', category = 'Flappy', flappyOnly = true, pace = 'bossPace',
    description = 'Jefe del Desierto (solo niveles Flappy): el Monstruo Malvado en su aerodeslizador de arena. Sopla una tormenta para '
               .. 'esconderse y, al posarse la arena, hay varios: solo al de verdad, y mientras se le enfría el ventilador, le haces daño '
               .. 'con la ráfaga o devolviéndole su bomba. A media vida también aspira y cruza soltando una cortina de arena.',
    class = SB,
    boss = { title = 'SOPLADUNAS' },
    hide = Boss.HIDE,
    defaults = { points = 50 },
    props = Boss.props({ hp = T.HP, hpPerPlayer = T.HP_PER_PLAYER }, {}),
    summons = function(pl)
        local key, out = 'sb' .. pl.col .. ',' .. pl.row, {}
        for _ = 1, T.SHOT_POOL do out[#out + 1] = { type = 'sandshot', col = pl.col, row = pl.row, summonKey = key } end
        for _ = 1, T.BOMB_POOL do out[#out + 1] = { type = 'glowbomb', col = pl.col, row = pl.row, summonKey = key } end
        return out
    end,
    editor = { sprite = 'assets/images/bosses/sandblaster/machine-Sheet.png', frameW = FW },
}
