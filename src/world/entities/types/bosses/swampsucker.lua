-- CHUPACIÉNAGAS (Swamp-Sucker), jefe del Pantano: el segundo de la campaña Flappy (docs/design/flappy-plan-6-swamp-sucker.md,
-- docs/bosses/swampsucker.md). Una aspiradora de chatarra sobre una balsa de troncos que flota en el lodo; el Monstruo
-- Malvado, de pie en la balsa, mueve la manguera y su BOQUILLA de embudo. Solo niveles Flappy (el jugador vuela).
-- El diseño (10 líneas):
--   1. Se mueve: la balsa flota en el lodo y guarda un LADO (un tercio de la zona) `HOLD` s; luego CRUZA al otro a la deriva
--      ('cross', sin atacar) y se gira a la mitad. La BOQUILLA sigue la altura del jugador que tiene DELANTE con
--      retraso (LAG), del lodo al techo; si le queda detrás, o mientras cruza, descansa baja junto al lodo: se le rodea por
--      encima. Quien se esconde detrás BEHIND_T s lo hace cruzar antes.
--   2. ASPIRAR (fase 1+): aviso 0,8 s ('suck_warn': el motor se revoluciona, la boquilla tiembla), luego 3 s ('suck') de
--      TIRÓN hacia la boquilla (src/world/systems/Pull.lua: fuerte cerca, nada lejos; siempre menos que volar en contra). Las
--      burbujas de gas también van; la que llega a la boca se la TRAGA: la bolsa se hincha verde (`gas`). Tocar la boquilla: −1
--      y te escupe; si llegas dentro de una burbuja, también.
--   3. AHOGARSE (la ventana): con gas dentro, cualquier FUEGO — la ráfaga en la máquina o en la boquilla, una bomba devuelta,
--      una explosión a su lado (targetBoxes) — lo enciende: estampido (−IGNITE de vida) y se AHOGA CHOKE_T s ('choke': quieto,
--      tose humo negro, la boquilla cae). Ahogado, la ráfaga le quita su carga y la bomba devuelta 2. Sin ahogarse NO le hace
--      nada (chapa: 'clang'): la pelea es el gas (la regla del usuario: nada que se salte la mecánica).
--   4. BOMBA LUMINOSA (la del Redcóptero, traps/glowbomb.lua; con su propio reloj, nunca cruzando): sube a devolvérsela; con gas
--      dentro lo ahoga, sin gas suena a chapa.
--   5. SOPLAR (fase 2, ≤ 50 %, alterna con aspirar): aviso 0,8 s ('blow_warn'), luego 2,5 s ('blow') de viento LEJOS de la
--      boquilla mientras escupe PLASTAS de barro en arco y TRONCOS rectos (traps/swampspit.lua). Soplando echa el gas que
--      tuviera: solo se ahoga tras aspirar (aspirar → [ventana] → soplar → aspirar …).
--   6. Contacto: la BOQUILLA (−1, te escupe hacia delante; ahogado, no) y la CABINA — el depósito y el piloto — (−1 y empujón).
--      Nunca se le pisa (`interact` → nil).
--   7. Vida: `hp` 12 con un jugador (la dificultad la escala: `bossHp`), unas 3-4 veces ahogado. Fase 2 con ≤ 50 %: la bolsa
--      se rasga y empieza a soplar.
--   8. Entrada (~3,5 s): la balsa llega a la deriva por la derecha, el motor tose y arranca, el Monstruo Malvado se ríe.
--   9. Derrota: explosiones ('dying_hold'), la bolsa revienta, el depósito y la boquilla se caen al lodo y el Monstruo Malvado
--      HUYE por la derecha remando medio tronco con la boquilla ('fleeing'): no muere (vuelve en cada zona).
--  10. Daño a los jugadores: boquilla 1, cabina 1, bomba 1, plasta 1, tronco 1. rollStart: el primer ataque, la primera bomba,
--      el primer lado y la altura con la que empieza la boquilla.
-- Estados: dormant → intro → ready → idle ↔ suck_warn → suck (… blow_warn → blow en la fase 2) ↔ cross; choke; → dying_hold →
-- fleeing → dead. Todo lo que se dibuja sale de state + deadTimer + x, y + facing + netPackExtra (la boquilla, el gas, la risa).
-- Arte: assets/images/bosses/swampsucker/ (tools/art/bosses/make_swampsucker.py), todo a ×6, mirando a la IZQUIERDA; el piloto
-- riéndose, enfadado o dolido, los del Redcóptero (assets/images/bosses/netcopter/). Anclas en el cuadro de la máquina (56x40,
-- centro (28, 20) = la entidad): la balsa en y 32..39 (la fila 36 en la superficie del lodo), el depósito en (24, 12) 20x20, la
-- bolsa (18x24) en (38, 8), el collar de la manguera en (22, 24), el piloto (9x16) en (12, 16).

local Entity = require 'src/world/entities/base/Entity'
local Boss   = require 'src/world/entities/base/Boss'
local Pull   = require 'src/world/systems/Pull'
local Mud    = require 'src/world/systems/FlightMud'
local EvilMonster = require 'src/world/entities/base/EvilMonster'   -- (la risa)

local SS = Entity.extend(Boss, {
    ATTACKS = { suck_warn = true, suck = true, blow_warn = true, blow = true },
    OPENINGS = { choke = true },
    debugColor = { 0.45, 0.6, 0.3 },
    hitbox = { outerW = 0.62, outerH = 0.8, innerW = 0.55, innerH = 0.7 },
})
SS.hurtSound  = 'bossHurt'
SS.wantsLevel = true

local TP = TILE_PX
-- ── Tuning: todos los números del diseño (pares { fase 1, fase 2 }; tiempos en s, distancias en casillas salvo px) ──
local T = {
    HP = 12, HP_PER_PLAYER = 4,
    PHASE2_AT = 0.5,
    X_FRAC = 1 / 6,                 -- su x: el centro de su tercio (fracción del ancho de la zona, desde su borde)
    HOLD = { 10, 8 },               -- s que guarda un lado antes de cruzar
    HOLD_FIRST = { 8, 11 },         -- rollStart: el primer lado
    CROSS_T = 2.6,                  -- s que tarda en cruzar a la deriva
    LAG = { 0.8, 0.5 },             -- retraso de la boquilla siguiendo la altura del jugador
    AHEAD = 1.5,                    -- casillas por delante de la boca a las que vuelve a ver a quien quedó detrás
    REST_UP = 0.9,                  -- casillas sobre el lodo a las que descansa la boquilla (no ve a nadie, cruza, ahogado)
    REST_LAG = 0.25,                -- s: baja deprisa (que se pueda pasar por encima)
    BEHIND_T = 4.0,                 -- s con alguien escondido detrás tras los que cruza antes de tiempo
    MOUTH_DX = 40,                  -- px de ARTE de x a la boca de la boquilla, por delante
    FIRST = { 1.5, 3.0 },           -- rollStart: el primer ataque
    GAP = { { 2.2, 3.2 }, { 1.6, 2.4 } },   -- s entre ataques
    SUCK_WARN = 0.8, SUCK_T = 3.0,
    BLOW_WARN = 0.8, BLOW_T = 2.5,
    PULL_SPD = 230, PULL_RANGE = 9,         -- px/s pegado a la boca, casillas de alcance (jugadores; volar es 330)
    BUBBLE_K = 1.6, BUBBLE_RANGE = 14,      -- las burbujas: más tirón y más alcance (que siempre haya gas que tragar)
    BLOW_SPD = 200, BLOW_RANGE = 8,
    SWALLOW_R = 0.8,                -- casillas de la boca a las que se traga una burbuja
    CHOKE_T = 3.5, IGNITE = 2,
    COUGH_AT = { 0.5, 2.0 },        -- s del ahogo en que tose
    MUD_EVERY = 0.55, LOG_EVERY = 1.25, LOG_FIRST = 0.5,
    MUD_APEX = 2.0,                 -- la cima de la plasta: casillas por encima del jugador
    BOMB_FIRST = { 3.0, 5.5 }, BOMB_EVERY = { 6.0, 5.0 }, BOMB_JITTER = 1.0,
    BOMB_G = 900, BOMB_APEX = 2.5,
    HIT_NOZZLE = { 1, 420, -200, 0.35, 0 },
    HIT_BODY = { 1, 380, -260, 0.3, 0 },
    INTRO = 4.0, ENTER_T = 2.2, MOTOR_AT = 2.3, LAUGH_AT = 2.6, LAUGH_T = 4 / 3,
    LAUGH_DEATH = 1.2,
    HURT_T = 0.2, ANGRY_T = 0.6,
    PUTT_EVERY = 0.45, AIR_EVERY = 0.5,     -- ruidos de ambiente (limitados)
    FLEE_SPD = 220,
    SPIT_POOL = 8, BOMB_POOL = 3,
}
SS.T = T
SS.introLength = T.INTRO

-- Medidas del arte (×6)
local S = 6
local FW, FH, CX, CY = 56, 40, 28, 20
local SURF_ROW = 36                                        -- la fila del arte en la superficie del lodo
local BAG_X, BAG_Y, BAG_W, BAG_H = 38, 8, 18, 24
local COLLAR_X, COLLAR_Y = 22, 24
local NZ_W, NZ_H, NZ_MOUTH, NZ_NECK = 18, 14, 1, 17         -- la boquilla: la boca en x 1, el cuello en x 17 (y 7)
local PILOT_X, PILOT_Y, PILOT_W, PILOT_H = 12, 16, 9, 16
local ANGRY_DX, ANGRY_W = 2, 11
local FLEE_W, FLEE_H = 40, 26
local PART, PUFF, SPARK, SOOT = 16, 8, 7, 8
-- Lo que hace daño al tocarlo (px de arte en el cuadro de la máquina, mirando a la izquierda): el depósito y el piloto
local CABIN = { { 24, 12, 20, 20 }, { 12, 16, 9, 16 } }
-- Trozos que se caen al huir: { dx, dy (px desde x, y), vx, vy, giro } — depósito, boquilla, jirón de bolsa, manómetro
local PARTS = { { 30, -40, 80, -300, 2 }, { -150, -20, -120, -260, -3 }, { 110, -60, 150, -340, 5 }, { -20, -80, -60, -380, -4 } }
local PART_G = 1400

local function rand(a, b) return a + math.random() * (b - a) end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

local imgs = {}
local function strip(dir, name, fw, fh)
    local im = love.graphics.newImage('assets/images/bosses/' .. dir .. '/' .. name .. '.png')
    im:setFilter('nearest', 'nearest')
    local q = {}
    for i = 1, math.floor(im:getWidth() / fw) do q[i] = love.graphics.newQuad((i - 1) * fw, 0, fw, fh or im:getHeight(), im:getDimensions()) end
    return { image = im, quads = q }
end
function SS.loadAssets()
    if imgs.machine then return end
    local D = 'swampsucker'
    imgs.machine = strip(D, 'machine-Sheet', FW, FH)
    imgs.bag     = strip(D, 'bag-Sheet', BAG_W, BAG_H)
    imgs.hose    = strip(D, 'hose-Sheet', 6, 6)
    imgs.nozzle  = strip(D, 'nozzle-Sheet', NZ_W, NZ_H)
    imgs.hold    = strip(D, 'pilot_hold-Sheet', PILOT_W, PILOT_H)
    imgs.air     = strip(D, 'air-Sheet', 10, 3)
    imgs.soot    = strip(D, 'soot-Sheet', SOOT, SOOT)
    imgs.parts   = strip(D, 'parts', PART, PART)
    imgs.flee    = strip(D, 'pilot_flee-Sheet', FLEE_W, FLEE_H)
    local N = 'netcopter'                                  -- (el Monstruo Malvado: el piloto del Redcóptero)
    imgs.pilot = strip(N, 'pilot-Sheet', PILOT_W, PILOT_H)
    EvilMonster.loadAssets()
    imgs.angry = strip(N, 'pilot_angry', ANGRY_W, PILOT_H)
    imgs.puff  = strip(N, 'puff-Sheet', PUFF, PUFF)
    imgs.spark = strip(N, 'spark-Sheet', SPARK, SPARK)
end
function SS.sizePx() return FW * S, FH * S end

function SS:initBoss()
    self.vx, self.vy, self.onGround, self.flying = 0, 0, false, true
    self.facing, self.side = -1, 1
    self.holdT = T.HOLD[1]
    self.summonKey = 'ss' .. self.col .. ',' .. self.row
    self.attackT, self.bombT, self.attackN = T.FIRST[2], T.BOMB_FIRST[2], 0
    self.gas, self.laughT, self.yOff = 0, 0, 0
    self.puttT, self.airT, self.mudT, self.logT = 0.2, 0, 0, 0
    self.nx, self.ny = self.x - T.MOUTH_DX * S, self.y
    self.fleeX0, self.fleeY0 = nil, nil
end

-- ── Fase, reglas de jefe ──────────────────────────────────────────────────────
function SS:phase()
    local m = self.hpMax or 0
    if m > 0 and self.hp <= m * T.PHASE2_AT then return 2 end
    return 1
end
function SS:bossPhase() return self:phase() end
function SS:angryPhase() return self:phase() == 2 end
local FLEE = { fleeing = true }
function SS:isDying() return FLEE[self.state] == true or Boss.isDying(self) end
function SS:isActive() return Boss.isActive(self) and not FLEE[self.state] end
function SS:releasesZone() return self.state == 'fleeing' or self.state == 'dead' end
function SS:isSolidBody() return false end
function SS:isObstacle() return false end
function SS:canBeKnocked() return false end
function SS:canBeStomped() return false end
function SS:interact(pa) return nil end
function SS:zb() return self:zoneBounds() end

-- La y de la entidad con la balsa flotando en el lodo (la fila SURF_ROW del arte en la superficie)
function SS:floatY(level)
    local lv = level or self.levelRef
    local surf = lv and Mud.surfaceY(lv) or select(4, self:zb())
    return surf - (SURF_ROW - CY) * S
end
-- La x de su lado (el centro del tercio derecho o del izquierdo)
function SS:sideX(side)
    local zx0, zx1 = self:zb()
    local w = zx1 - zx0
    return (side or self.side or 1) > 0 and (zx1 - w * T.X_FRAC) or (zx0 + w * T.X_FRAC)
end
function SS:respawnAvoidX()
    if self.state == 'cross' and self.crossX1 then return self.crossX1 end
    return self:sideX()
end

-- ── La boquilla: dónde está la boca (nx, ny) y dónde quiere estar ─────────────
function SS:face() return (self.facing or -1) < 0 and -1 or 1 end
function SS:mouthTarget(level, pa)
    local _, _, zy0 = self:zb()
    local surf = level and Mud.surfaceY(level) or (self.y + (SURF_ROW - CY) * S)
    local tx = self.x + self:face() * T.MOUTH_DX * S
    local ty = (pa and pa.y or (zy0 + surf) / 2) + (self.yOff or 0)
    if self:resting() then ty = surf - T.REST_UP * TP end
    return tx, clamp(ty, zy0 + 1.2 * TP, surf - T.REST_UP * TP)
end
-- La boquilla DESCANSA junto al lodo, sin seguir a nadie: ahogado (se cae), cruzando y cuando el jugador le ha quedado
-- detrás. El usuario (2026-12-22): siempre a su altura, era un muro y no dejaba rodear la máquina
function SS:resting() return self.state == 'choke' or self.state == 'cross' or self.behind == true end
-- ¿Tiene al jugador detrás? Desde que pasa de la boca hasta que vuelve a estar AHEAD casillas por delante de ella
function SS:lookBehind(pa, dt)
    if not pa then self.behind, self.behindT = false, 0; return end
    local ahead = (pa.x - self.nx) * self:face()
    if ahead < 0 then self.behind = true
    elseif ahead > T.AHEAD * TP then self.behind = false end
    self.behindT = self.behind and (self.behindT or 0) + dt or 0
end
-- La caja de la boquilla (en el mundo): la boca hacia donde mira
function SS:nozzleBox()
    local f = self:face()
    local w, h = NZ_W * S, NZ_H * S
    local x0 = (f < 0) and (self.nx - NZ_MOUTH * S) or (self.nx + NZ_MOUTH * S - w)
    return { x = x0, y = self.ny - h / 2, w = w, h = h }
end
-- La cabina (depósito y piloto), en espejo si mira a la derecha
function SS:contactBoxes()
    local out, f = self._cabin or {}, self:face()
    self._cabin = out
    for i, c in ipairs(CABIN) do
        local b = out[i] or {}
        out[i] = b
        local dx, w = (c[1] - CX) * S, c[3] * S
        if f > 0 then dx = -dx - w end
        b.x, b.y, b.w, b.h = self.x + dx, self.y + (c[2] - CY) * S, w, c[4] * S
    end
    return out
end
-- Lo que puede tocar el FUEGO (la ráfaga, una explosión): la cabina y la boquilla (PlayerFlight, Explosions)
function SS:targetBoxes()
    local c = self:contactBoxes()
    local out = self._targets or {}
    self._targets = out
    out[1], out[2], out[3] = c[1], c[2], self:nozzleBox()
    return out
end
-- Adónde apunta la bomba devuelta: el depósito
function SS:aimPoint() return self.x + self:face() * ((34 - CX) * S) * -1, self.y + (22 - CY) * S end

-- ── El TIRÓN (src/world/systems/Pull.lua): aspirando, hacia la boca; soplando, lejos ──
function SS:pullAt(x, y, who)
    local st = self.state
    if st ~= 'suck' and st ~= 'blow' then return nil end
    if not self:isActive() then return nil end
    local f = self:face()
    if st == 'blow' then return Pull.mouth(x, y, self.nx, self.ny, f, T.BLOW_SPD, T.BLOW_RANGE * TP, -1) end
    local bubble = who and who.def and who.def.name == 'gasbubble'
    return Pull.mouth(x, y, self.nx, self.ny, f, T.PULL_SPD * (bubble and T.BUBBLE_K or 1),
        (bubble and T.BUBBLE_RANGE or T.PULL_RANGE) * TP, 1)
end

-- ── EL FUEGO: sin gas, chapa; con gas, se enciende y se ahoga; ahogado, el daño de siempre ──
local FIRE = { special = true, reflect = true, blast = true }
function SS:clang()
    if (self.clangT or 0) > 0 then return end
    self.clangT = 0.25
    Sound.play('clang')
    Entity.emitFx('sparks', self.x, self.y)
end
-- (el estampido va ANTES de ahogarse: es un golpe normal, INV_TIME; así el ahogo aún admite su golpe — la regla de la base
--  de UN GOLPE POR NOQUEO, Boss:isOpening — y cada ahogo da IGNITE + una ráfaga o una bomba devuelta)
function SS:ignite()
    self.gas = 0
    Sound.play('chokeBang')
    Entity.emitFx('boss_blast', self.x, self.y - 40)
    Entity.emitFx('shake_small', self.x, self.y)
    Boss.damage(self, T.IGNITE, 'ignite')
    if not self:isActive() then return true end              -- (el estampido lo ha vencido)
    self:enter('choke')
    self.coughN = 0
    return true
end
function SS:damage(n, kind)
    if not self:isActive() then return false end
    if self.state == 'choke' then return Boss.damage(self, n, kind) end
    if FIRE[kind] and (self.gas or 0) > 0 then return self:ignite() end
    self:clang()
    return false
end
-- La ráfaga: siempre se para en él (con o sin daño)
function SS:onSpecialHit(power, pa)
    if not self:isActive() then return false end
    self:damage(power * ((pa and pa.damageMult) and pa:damageMult() or 1), 'special')
    return true
end
-- Una explosión a su lado (una burbuja en la boquilla): fuego
function SS:onBlastHit() self:damage(1, 'blast') end

-- ── Súbditos de reserva: lo que escupe y las bombas (def.summons) ─────────────
function SS:throwBomb(level, pa)
    if not pa then return false end
    local b = self:freeMinion(level, 'glowbomb')
    if not b then return false end
    local _, _, zy0 = self:zb()
    local x0, y0 = self.x + self:face() * 4 * S, self.y + (12 - CY) * S        -- (sale de encima del depósito)
    b:appearAt(x0, y0)
    b.owner = self
    local head = pa:getOuterBounds().h / 2
    local apex = math.max(zy0 + TP, pa.y - head - T.BOMB_APEX * TP)
    b:lob(pa.x, pa.y, math.min(apex, y0 - TP / 2), T.BOMB_G)
    Sound.play('bombLob')
    return true
end
function SS:spit(level, kind, pa)
    local e = self:freeMinion(level, 'swampspit')
    if not e then return end
    local zx0, zx1, zy0 = self:zb()
    e:appearAt(self.nx, self.ny)
    local tx, ty = pa and pa.x or (self.nx + self:face() * 4 * TP), pa and pa.y or self.ny
    e:launch(kind, self:face(), tx, ty, math.max(zy0 + TP, math.min(self.ny, ty) - T.MUD_APEX * TP), zx0, zx1)
    Sound.play(kind == 'log' and 'spitLog' or 'spitMud')
end

-- Aspirando: se traga las burbujas que llegan a la boca (y escupe a quien venía dentro)
function SS:swallowBubbles(level)
    local r2 = (T.SWALLOW_R * TP) ^ 2
    for _, e in ipairs(level.liveEntities or {}) do
        if e.alive and e.def and e.def.name == 'gasbubble' and (e.state == 'rise' or e.state == 'grow' or e.state == 'carry')
           and (e.x - self.nx) ^ 2 + (e.y - self.ny) ^ 2 <= r2 then
            local rider = e.state == 'carry' and e.rider
            e:swallow()
            if rider then Boss.strike(rider, T.HIT_NOZZLE, self:face(), require('src/player/DamageSource').of(self, 'body')) end
            self.gas = 1
            Sound.play('gasGulp')
            Entity.emitFx('gas_puff', self.nx, self.ny)
        end
    end
end

-- ── Pelea ─────────────────────────────────────────────────────────────────────
function SS:startCross()
    self.crossX0 = self.x
    self.side = -(self.side or 1)
    self.crossX1 = self:sideX()
    self.behind, self.behindT = false, 0
    self:enter('cross')
end
function SS:onFightStart(n)
    self:enter('idle')
    local zx0, zx1 = self:zb()
    self.side = (self.x < (zx0 + zx1) / 2) and -1 or 1
    self.facing, self.holdT = -self.side, T.HOLD[1]
    self.attackT, self.bombT, self.attackN = T.FIRST[2], T.BOMB_FIRST[2], 0
end
function SS:rollStart(r)
    self.attackT = r(T.FIRST[1], T.FIRST[2])
    self.bombT = r(T.BOMB_FIRST[1], T.BOMB_FIRST[2])
    self.holdT = r(T.HOLD_FIRST[1], T.HOLD_FIRST[2])
    self.yOff = r(-1.5, 1.5) * TP
end
function SS:onDamaged(n, kind)
    if self:phase() == 2 and not self.torn then
        self.torn = true                                  -- (la bolsa se rasga: fase 2)
        Sound.play('bagRip')
        Entity.emitFx('shake_small', self.x, self.y)
    else
        Entity.emitFx('shake_tick', self.x, self.y)
    end
end
function SS:onPlayerDeath(pa)
    if self:isDying() or Boss.INTRO[self.state] or self.state == 'dormant' then return end
    self.laughT = T.LAUGH_DEATH
end

local overlap = Boss.overlap
function SS:hurtPlayers(level)
    local cabin = self:contactBoxes()
    local nz = (self.state ~= 'choke') and self:nozzleBox() or nil
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false and not pa:isInvulnerable() then
            local ob = pa:getOuterBounds()
            if nz and overlap(ob, nz) then
                Boss.strike(pa, T.HIT_NOZZLE, self:face(), require('src/player/DamageSource').of(self, 'body'))
            elseif overlap(ob, cabin[1]) or overlap(ob, cabin[2]) then
                Boss.strike(pa, T.HIT_BODY, pa.x < self.x and -1 or 1, require('src/player/DamageSource').of(self, 'body'))
            end
        end
    end
end

-- El siguiente ataque: fase 1 siempre aspirar; fase 2, aspirar y soplar alternos (soplar solo tras aspirar)
function SS:nextAttack()
    self.attackN = (self.attackN or 0) + 1
    if self:phase() == 2 and self.lastAttack == 'suck' then
        self.lastAttack = 'blow'
        self:enter('blow_warn')
        Sound.play('blowRev')
    else
        self.lastAttack = 'suck'
        self:enter('suck_warn')
        Sound.play('suckRev')
    end
end

function SS:updateBoss(dt, level)
    self.levelRef = self.levelRef or level
    local st = self.state
    if st == 'dormant' then return end
    self.deadTimer = self.deadTimer + dt
    local t = self.deadTimer
    if self.laughT > 0 then
        local lt = T.LAUGH_DEATH - self.laughT
        self.laughT = math.max(0, self.laughT - dt)
        EvilMonster.laughSounds(lt, T.LAUGH_DEATH - self.laughT)
    end
    if (self.clangT or 0) > 0 then self.clangT = self.clangT - dt end
    if st == 'fleeing' then return self:updateFlee(dt, level, t) end
    if not self:isActive() then return end
    local ph = self:phase()
    local pa = self:nearestPlayer(level)
    self.y = self:floatY(level)
    if self.yOff ~= 0 then
        local d = TP * 1.5 * dt / 2
        self.yOff = (math.abs(self.yOff) <= d) and 0 or (self.yOff - d * (self.yOff > 0 and 1 or -1))
    end
    -- el motor al ralentí
    self.puttT = self.puttT - dt
    if self.puttT <= 0 then self.puttT = T.PUTT_EVERY; Sound.play('motorPutt') end
    -- la bomba, con su reloj (nunca cruzando ni ahogado)
    if st ~= 'cross' and st ~= 'choke' then
        self.bombT = self.bombT - dt
        if self.bombT <= 0 then
            self:throwBomb(level, pa)
            self.bombT = T.BOMB_EVERY[ph] + rand(-T.BOMB_JITTER, T.BOMB_JITTER)
        end
        self.holdT = (self.holdT or 0) - dt
    end
    -- la boquilla sigue al jugador que tiene DELANTE (en el aviso, tiembla); si no, baja junto al lodo
    if st ~= 'cross' and st ~= 'choke' then self:lookBehind(pa, dt) end
    local tx, ty = self:mouthTarget(level, pa)
    self.nx = self.nx + (tx - self.nx) * math.min(1, dt * 3)
    self.ny = self.ny + (ty - self.ny) * math.min(1, dt / (self:resting() and T.REST_LAG or T.LAG[ph]))

    if st == 'idle' then
        if self.holdT <= 0 or (self.behindT or 0) >= T.BEHIND_T then
            self:startCross()
        else
            self.attackT = self.attackT - dt
            if self.attackT <= 0 and self:mayAttack(level) then self:nextAttack() end
        end
    elseif st == 'suck_warn' then
        if t >= T.SUCK_WARN then self:enter('suck'); self.airT = 0 end
    elseif st == 'suck' then
        self.airT = self.airT - dt
        if self.airT <= 0 then self.airT = T.AIR_EVERY; Sound.play('suckAir') end
        self:swallowBubbles(level)
        if t >= T.SUCK_T then
            self.attackT = rand(T.GAP[ph][1], T.GAP[ph][2])
            self:enter('idle')
        end
    elseif st == 'blow_warn' then
        if t >= T.BLOW_WARN then
            self:enter('blow')
            self.mudT, self.logT = 0, T.LOG_FIRST
            if (self.gas or 0) > 0 then                  -- (soplando echa el gas que tuviera)
                self.gas = 0
                for _ = 1, 4 do Entity.emitFx('gas_puff', self.nx, self.ny) end
            end
        end
    elseif st == 'blow' then
        self.mudT, self.logT = self.mudT - dt, self.logT - dt
        if self.mudT <= 0 then self.mudT = T.MUD_EVERY; self:spit(level, 'mud', pa) end
        if self.logT <= 0 then self.logT = T.LOG_EVERY; self:spit(level, 'log', pa) end
        if t >= T.BLOW_T then
            self.attackT = rand(T.GAP[ph][1], T.GAP[ph][2])
            self:enter('idle')
        end
    elseif st == 'choke' then
        for i, at in ipairs(T.COUGH_AT) do
            if t >= at and (self.coughN or 0) < i then
                self.coughN = i
                Sound.play('cough')
                Entity.emitFx('smoke', self.x, self.y - 60)
            end
        end
        if t >= T.CHOKE_T then
            self.attackT = rand(T.GAP[ph][1], T.GAP[ph][2])
            self:enter('idle')
        end
    elseif st == 'cross' then
        local k = math.min(1, t / T.CROSS_T)
        self.x = self.crossX0 + (self.crossX1 - self.crossX0) * k * k * (3 - 2 * k)
        if t >= T.CROSS_T / 2 and self.facing ~= -self.side then self.facing = -self.side end   -- (se gira a mitad)
        if t >= T.CROSS_T then
            self.holdT = T.HOLD[ph]
            self.attackT = math.max(self.attackT, 1.0)
            self:enter('idle')
        end
    end
    self:hurtPlayers(level)
end

-- ── Entrada: llega a la deriva por la derecha, el motor tose y arranca, se ríe ──
function SS:introFocus()
    local zx0, zx1, zy0, zy1 = self:zb()
    return (zx0 + zx1) / 2, (zy0 + zy1) / 2
end
function SS:onIntroStart(level, players)
    self.levelRef = self.levelRef or level
    self.introStep = 0
    self.side, self.facing = 1, -1
    local _, zx1 = self:zb()
    self.introTo = self:sideX(1)
    self.x, self.y = zx1 + self.sprW / 2 + TP, self:floatY(level)
    self.introX0 = self.x
    self.nx, self.ny = self.x - T.MOUTH_DX * S, Mud.surfaceY(level) - TP
end
function SS:updateIntro(dt, level, t)
    local k = math.min(1, t / T.ENTER_T)
    self.x = self.introX0 + (self.introTo - self.introX0) * (1 - (1 - k) ^ 3)
    self.y = self:floatY(level)
    -- la boquilla, delante de la balsa; al arrancar el motor se levanta
    local up = clamp((t - T.MOTOR_AT) / 0.6, 0, 1)
    self.nx = self.x - T.MOUTH_DX * S
    self.ny = Mud.surfaceY(level) - TP - up * 2 * TP
    if self.introStep < 1 then self.introStep = 1; Sound.play('miniAppear') end
    if t >= T.MOTOR_AT and self.introStep < 2 then self.introStep = 2; Sound.play('cough'); Sound.play('suckRev') end
    if t >= T.LAUGH_AT and t < T.LAUGH_AT + T.LAUGH_T then EvilMonster.laughSounds(math.max(0, t - dt - T.LAUGH_AT), t - T.LAUGH_AT) end
end

-- ── La risa, el dolor, el enfado (como el Redcóptero) ────────────────────────
function SS:laughTime()
    if self.state == 'intro' then
        local lt = self.deadTimer - T.LAUGH_AT
        if lt >= 0 and lt < T.LAUGH_T then return lt end
        return nil
    end
    if (self.laughT or 0) > 0 then return math.max(0, T.LAUGH_DEATH - self.laughT) end
    return nil
end
-- (s desde el último golpe normal; el golpe del ahogo deja más inv — un golpe por noqueo — y no cuenta: ahogado ya
--  está dolido y parpadea rojo)
function SS:hitAge()
    if self.inv > 0 and self.inv <= Boss.INV_TIME and not self.ghost then return Boss.INV_TIME - self.inv end
    return nil
end
function SS:pilotPose()
    if self.state == 'dying_hold' or self.state == 'choke' then return 'hurt' end
    local a = self:hitAge()
    if a and a < T.HURT_T then return 'hurt' end
    if a and a < T.HURT_T + T.ANGRY_T then return 'angry' end
    if self:laughTime() then return 'laugh' end
    return 'hold'
end

-- ── Derrota: explosiones, se rompe y huye remando ─────────────────────────────
function SS:onDefeat()
    self.gas = 0
    local level = self.levelRef
    if level then
        for _, e in ipairs(self:minions(level)) do
            if e.alive and e.def.name == 'swampspit' then e:spend()
            elseif e.alive and e.def.name == 'glowbomb' and e.state == 'falling' then e:spend() end
        end
    end
end
function SS:onDeathFall()
    self.fleeX0, self.fleeY0 = math.floor(self.x), math.floor(self.y)
    self:enter('fleeing')
    Sound.play('bossExplode')
    Sound.play('megaFlee')
    Entity.emitFx('boss_big_blast', self.x, self.y)
end
function SS:updateFlee(dt, level, t)
    self.x = self.x + T.FLEE_SPD * dt
    local _, zx1 = self:zb()
    if self.x - FLEE_W * S / 2 > zx1 and self:fleeOver(level, dt, t) then
        self.state, self.alive = 'dead', false
    end
end

-- ── Red ───────────────────────────────────────────────────────────────────────
function SS:netPackExtra()
    return { math.floor((self.laughT or 0) * 100 + 0.5), math.floor(self.nx or self.x), math.floor(self.ny or self.y),
             self.gas or 0, self:face(), self.fleeX0 or 0, self.fleeY0 or 0 }
end
function SS:netApplyExtra(a, b, f)
    if type(b[1]) ~= 'number' then return end
    self.laughT = b[1] / 100
    local pa_ = (type(a) == 'table' and type(a[2]) == 'number') and a or b
    f = f or 1
    self.nx = pa_[2] + (b[2] - pa_[2]) * f
    self.ny = pa_[3] + (b[3] - pa_[3]) * f
    self.gas = b[4] or 0
    if b[5] == 1 or b[5] == -1 then self.facing = b[5] end
    self.fleeX0, self.fleeY0 = b[6], b[7]
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
-- La bolsa: 1 floja, 2 llena de gas, 3 ahogada, 4 rota (fase 2)
function SS:bagFrame()
    if (self.gas or 0) > 0 then return 2 end
    if self.state == 'choke' then return 3 end
    return self:phase() == 2 and 4 or 1
end
-- La boquilla: 1 quieta, 2 aspira (alterna con 1), 3 sopla, 4 ahogada
function SS:nozzleFrame(now)
    local st = self.state
    if st == 'choke' or st == 'dying_hold' then return 4 end
    if st == 'blow' then return 3 end
    if st == 'suck' then return math.floor(now * 12) % 2 + 1 end
    return 1
end

function SS:drawPilot(ox, oy, now)
    local pose = self:pilotPose()
    local px, py = ox + PILOT_X * S, oy + PILOT_Y * S
    if pose == 'laugh' then
        EvilMonster.drawLaugh(px, py, S, self:laughTime() or 0)
    elseif pose == 'angry' then
        love.graphics.draw(imgs.angry.image, imgs.angry.quads[1], px - ANGRY_DX * S, py, 0, S, S)
    elseif pose == 'hurt' then
        love.graphics.draw(imgs.pilot.image, imgs.pilot.quads[4], px, py, 0, S, S)
    else
        local busy = self.state == 'suck' or self.state == 'blow'
        local fr = busy and (math.floor(now * 10) % 2 + 1) or 1
        love.graphics.draw(imgs.hold.image, imgs.hold.quads[fr], px, py, 0, S, S)
    end
end

-- La manguera: del collar al cuello de la boquilla, en curva (sale hacia delante y sube), trozos cada 3 px de arte
function SS:drawHose(camX, camY, now)
    local f = self:face()
    local cx, cy = self.x + f * (CX - COLLAR_X) * S, self.y + (COLLAR_Y - CY) * S
    local ex, ey = self.nx - f * (NZ_NECK - NZ_MOUTH) * S, self.ny
    local d = math.sqrt((ex - cx) ^ 2 + (ey - cy) ^ 2)
    local n = math.max(3, math.floor(d / (3 * S)))
    local run = (self.state == 'suck') and math.floor(now * 12) or 0
    for i = 0, n do
        local t = i / n
        local x = cx + (ex - cx) * t + f * 10 * S * t * (1 - t)
        local y = cy + (ey - cy) * t + 10 * S * t * (1 - t)
        love.graphics.draw(imgs.hose.image, imgs.hose.quads[(i + run) % 2 + 1], math.floor(x - camX - 3 * S), math.floor(y - camY - 3 * S), 0, S, S)
    end
end

function SS:drawNozzle(camX, camY, now)
    local f = self:face()
    local b = self:nozzleBox()
    local x, y = math.floor(b.x - camX), math.floor(b.y - camY)
    if self.state == 'suck_warn' or self.state == 'blow_warn' then x = x + ((math.floor(now * 30) % 2 == 0) and S or -S) end
    local q = imgs.nozzle.quads[self:nozzleFrame(now)]
    if f < 0 then love.graphics.draw(imgs.nozzle.image, q, x, y, 0, S, S)
    else love.graphics.draw(imgs.nozzle.image, q, x + NZ_W * S, y, 0, -S, S) end
end

-- Rayas de aire: aspirando, entran en la boca; soplando, salen. Del reloj del estado (deadTimer): el cliente igual
function SS:drawAir(camX, camY)
    local st = self.state
    if st ~= 'suck' and st ~= 'blow' then return end
    local f, t = self:face(), self.deadTimer or 0
    for i = 0, 5 do
        local u = (t * 1.6 + i / 6) % 1
        local dist = (st == 'suck') and (1 - u) or u
        local x = self.nx + f * (1 + dist * 6) * TP
        local y = self.ny + ((i % 3) - 1) * 0.7 * TP * (0.4 + dist)
        local k = math.min(3, math.floor(u * 3) + 1)
        love.graphics.draw(imgs.air.image, imgs.air.quads[k], math.floor(x - camX), math.floor(y - camY), 0, S * -f, S, 5, 1)
    end
end

function SS:drawParts(camX, camY)
    local t = self.deadTimer
    if not self.fleeX0 or t > 2.5 then return end
    for i, p in ipairs(PARTS) do
        local x = self.fleeX0 + p[1] + p[3] * t
        local y = self.fleeY0 + p[2] + p[4] * t + PART_G * t * t / 2
        love.graphics.draw(imgs.parts.image, imgs.parts.quads[i], math.floor(x - camX), math.floor(y - camY),
            math.floor(p[5] * t * 2) * math.pi / 2, S, S, PART / 2, PART / 2)
    end
end

-- Humo: el escape suelta bocanadas al ralentí; ahogado, hollín negro por la boquilla y el escape
function SS:drawSmoke(ox, oy, camX, camY, now)
    local choke = self.state == 'choke'
    for i = 0, 2 do
        local u = (now * (choke and 1.2 or 0.7) + i / 3) % 1
        local k = math.min(2, math.floor(u * 3))
        local x, y = ox + (40 + u * 6) * S, oy + (0 - u * 14) * S
        if choke then love.graphics.draw(imgs.soot.image, imgs.soot.quads[k + 1], math.floor(x), math.floor(y), 0, S, S, SOOT / 2, SOOT / 2)
        else love.graphics.draw(imgs.puff.image, imgs.puff.quads[k + 1], math.floor(x), math.floor(y), 0, S, S, PUFF / 2, PUFF / 2) end
    end
    return choke
end

function SS:render(camX, camY)
    local st = self.state
    if st == 'dormant' and not EDITOR_VIEW then return end
    local now = love.timer.getTime()
    local x, y = math.floor(self.x - camX), math.floor(self.y - camY)
    love.graphics.setColor(1, 1, 1, 1)
    if st == 'fleeing' or st == 'dead' then
        self:drawParts(camX, camY)
        local f = math.floor(now * 4) % 2 + 1
        love.graphics.draw(imgs.flee.image, imgs.flee.quads[f], x - FLEE_W / 2 * S, y + (SURF_ROW - CY) * S - 22 * S, 0, S, S)
        return
    end
    if st == 'dying_hold' or (st == 'choke' and (self.deadTimer or 0) < 0.4) then
        x = x + math.floor((math.random() * 2 - 1) * 3)
    end
    local bob = (math.sin((self.deadTimer or 0) * 2.2) > 0) and S or 0           -- (la balsa sube y baja 1 px de arte)
    y = y + bob
    local ox, oy = x - CX * S, y - CY * S
    local red = self:flashRed()
    local function tint()
        if red then love.graphics.setColor(1, 0.3, 0.3, 1) else love.graphics.setColor(1, 1, 1, self:ghostAlpha()) end
    end
    -- la máquina (en espejo alrededor de x si mira a la derecha): bolsa, depósito y balsa, piloto, humo
    local xf = self:face() > 0
    if xf then love.graphics.push(); love.graphics.translate(x, 0); love.graphics.scale(-1, 1); love.graphics.translate(-x, 0) end
    tint()
    love.graphics.draw(imgs.bag.image, imgs.bag.quads[self:bagFrame()], ox + BAG_X * S, oy + BAG_Y * S, 0, S, S)
    love.graphics.draw(imgs.machine.image, imgs.machine.quads[self:phase() == 2 and 2 or 1], ox, oy, 0, S, S)
    love.graphics.setColor(1, 1, 1, 1)
    self:drawSmoke(ox, oy, camX, camY, now)
    if xf then love.graphics.pop() end
    -- la manguera y la boquilla (en el mundo), el piloto encima de la manguera
    tint()
    self:drawHose(camX, camY + bob, now)
    self:drawNozzle(camX, camY, now)
    if xf then love.graphics.push(); love.graphics.translate(x, 0); love.graphics.scale(-1, 1); love.graphics.translate(-x, 0) end
    love.graphics.setColor(1, 1, 1, self:ghostAlpha())
    self:drawPilot(ox, oy, now)
    if xf then love.graphics.pop() end
    love.graphics.setColor(1, 1, 1, 1)
    self:drawAir(camX, camY)
    -- chispas tras un golpe (de inv)
    local a = self:hitAge()
    if a and a < 0.24 then
        local k = math.floor(a / 0.08) + 1
        love.graphics.draw(imgs.spark.image, imgs.spark.quads[math.min(3, k)], x, y - 30, 0, S, S, SPARK / 2, SPARK / 2)
    end
end

function SS:debugBoxes()
    local out = {}
    if self:isActive() then
        for _, b in ipairs(self:contactBoxes()) do out[#out + 1] = { x = b.x, y = b.y, w = b.w, h = b.h, kind = 'hurt' } end
        if self.state ~= 'choke' then
            local n = self:nozzleBox()
            out[#out + 1] = { x = n.x, y = n.y, w = n.w, h = n.h, kind = 'hurt' }
        end
        if self.state == 'suck' then
            local r = T.SWALLOW_R * TP
            out[#out + 1] = { x = self.nx - r, y = self.ny - r, w = 2 * r, h = 2 * r, kind = 'area' }
        end
    end
    return out
end

Boss.profile(SS, { suck_warn = true, blow_warn = true })

return {
    name = 'swampsucker', label = 'Chupaciénagas', category = 'Flappy', flappyOnly = true, pace = 'bossPace',
    description = 'Jefe del Pantano (solo niveles Flappy): el Monstruo Malvado en su aspiradora sobre una balsa. Te aspira hacia su '
               .. 'boquilla y se traga las burbujas de gas; con gas dentro, la ráfaga o una bomba devuelta lo encienden y se ahoga: solo '
               .. 'entonces le haces daño. Sin bolsa, también sopla barro y troncos.',
    class = SS,
    boss = { title = 'CHUPACIÉNAGAS' },
    hide = Boss.HIDE,
    defaults = { points = 50 },
    props = Boss.props({ hp = T.HP, hpPerPlayer = T.HP_PER_PLAYER }, {}),
    summons = function(pl)
        local key, out = 'ss' .. pl.col .. ',' .. pl.row, {}
        for _ = 1, T.SPIT_POOL do out[#out + 1] = { type = 'swampspit', col = pl.col, row = pl.row, summonKey = key } end
        for _ = 1, T.BOMB_POOL do out[#out + 1] = { type = 'glowbomb', col = pl.col, row = pl.row, summonKey = key } end
        return out
    end,
    editor = { sprite = 'assets/images/bosses/swampsucker/machine-Sheet.png', frameW = FW },
}
