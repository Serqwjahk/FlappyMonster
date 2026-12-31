-- EL ARMATOSTE (The Contraption), jefe del Océano y FINAL de la campaña Flappy (docs/bosses/armatoste.md; rehecho en 0.6.84:
-- docs/design/flappy-final-boss-rework.md): lo que quedó de las cinco máquinas de antes, atornillado, colgando del rotor del Redcóptero, con el
-- Monstruo Malvado a los mandos y la cantera de la isla fortaleza debajo. Solo niveles Flappy.
-- El diseño (10 líneas):
--   1. NUNCA PARA: viaja entre puntos de su mitad de la arena mientras dispara (AR:cruise). Cada dos ataques cambia de lado ('swap'), por la
--      franja donde NO estás, dibujada antes. Debajo no hay mar: la cantera (mechanisms/quarry.lua).
--   2. PRIMERA MITAD, LAS BOMBAS ('stalled'): una ronda de cada dos lanza UNA bomba luminosa. Devuelta (subiendo contra ella) lo busca y se le mete
--      en el MOTOR: no le quita vida, lo noquea ~4 s. Solo entonces le hace daño la ráfaga, una vez.
--   3. Sus armas: cañón (SALVA, PROYECTIL que estalla), lanzarredes (REDES), sierra (CARGA, SIERRA CON CADENA), y desde el 75 %, cuando se le cae
--      una plancha, boquilla (ASPIRA) y foco (LUZ). Sin arma: TRONCOS y VENDAVAL. La RAQUETA le devuelve balas y proyectiles.
--   4. Desde el 75 %, algunos ataques van EN PAREJA (T.PAIRS: solo las que se pueden esquivar): troncos, vendaval o fuego con su propio reloj.
--   5. A MEDIA VIDA, EL GIRO y la SEGUNDA MITAD (armatoste_rage.lua): se acabaron las bombas; el arma que dispara se pone al rojo y se la puede volar.
--      Ningún golpe se salta ese momento.
--   6. Contacto: -1 y empujón; parado, nada. Nunca se le pisa. `hp` 24 con un jugador (`bossHp` la escala).
--   7. Entrada: llega, se ríe, tira una bomba hacia arriba… y le cae en el motor. La lección entera.
--   8. Sin vida, la máquina cae a la cantera y EMPIEZA EL DUELO: el Monstruo Malvado en persona, con otra barra (armatoste_duel.lua).
--   9. DERROTA, en el duelo: abre el paraguas, se le da la vuelta y CAE A LA CANTERA. No muere.
--  10. Lo que se dibuja (armatoste_draw.lua) sale de state + deadTimer + x, y + netPackExtra.
-- Estados: dormant → intro → ready → stand → <ataque | swap> → stand …; (bomba devuelta) → stalled → recover → stand; (media vida) → turn → stand…;
--          (sin armas) → last_warn → last → … → hang; (sin vida) → p2_break → p2_fall → p2_rise → d_idle → <d_…> …; → dying_hold → fleeing → dead.
-- Arte: assets/images/bosses/armatoste/ (tools/art/bosses/make_armatoste_machine.py y make_armatoste.py), ×6, mirando a la IZQUIERDA.
-- Música: 'tuffi'; en el duelo, 'evil_duel_boss'.
local Entity  = require 'src/world/entities/base/Entity'
local Boss    = require 'src/world/entities/base/Boss'
local Machine = require 'src/world/entities/base/EvilMachine'
local EvilMonster = require 'src/world/entities/base/EvilMonster'
local Barrage = require 'src/world/systems/Barrage'

local AR = Entity.extend(Machine, {
    ATTACKS = { volley_warn = true, volley = true, charge_warn = true, charge = true, suck = true, light = true,
                nets_warn = true, nets = true, logs = true, gale = true, flak_warn = true, flak = true, chain_warn = true, chain = true,
                swap_warn = true, swap = true, raid_warn = true, raid = true, last_warn = true, last = true, d_serve = true, d_dash_warn = true, d_dash = true, d_throw_warn = true, d_throw = true,
                d_spin = true, d_junk = true, d_cross_warn = true, d_cross = true, d_spiral_warn = true, d_spiral = true, d_curtain_warn = true, d_curtain = true,
                d_storm_warn = true, d_storm = true, d_pant = true },
    OPENINGS = { stalled = true, hang = true },
    debugColor = { 0.9, 0.5, 0.2 },
    hitbox = { outerW = 0.8, outerH = 0.8, innerW = 0.7, innerH = 0.7 },
})
AR.hurtSound  = 'bossHurt'
AR.wantsLevel = true

local TP, rad = TILE_PX, math.rad
-- ── Tuning: todos los números del diseño (ternas { fase 1, fase 2 (75 %), fase 3 (50 %: segunda mitad) }; s y px) ──
local T = {
    HP = 24, HP_PER_PLAYER = 9,
    PHASE2_AT = 3 / 4, BURST = 2, RACKET = 2,                        -- (lo que quita cada carga, y una bala devuelta, en la primera mitad)
    DECK = { { 'volley', 'logs', 'charge', 'flak', 'nets', 'chain' }, { 'suck', 'flak', 'light', 'charge', 'nets', 'gale', 'chain', 'volley' },
             { 'volley', 'nets', 'charge', 'light', 'suck', 'flak', 'chain', 'nets', 'volley', 'light', 'charge', 'suck' } },
    -- qué puede ir ENCIMA de cada ataque, por turnos (los que faltan, nada; 'vents' desde la 2ª arma volada)
    PAIRS = { volley = { 'logs', 'vents', 'gale' }, nets = { 'logs', 'vents' }, light = { 'gale', 'vents', 'logs' }, flak = { 'vents', 'gale' },
              chain = { 'vents', 'logs' }, suck = { 'vents' } },
    -- moverse: por su mitad (EDGE, FAR = del borde de la arena), más despacio con según qué ataque; la bajada y la subida, siempre dibujadas
    EDGE = 220, FAR = 430, TOP = 0.3, BOTTOM = 0.62, MID = 0.44, CRUISE = { 200, 230, 250 }, STEER = 4, WAY_T = 1.7, GLIDE = 330,
    PACE = { stand = 1, volley_warn = 0.8, volley = 0.7, nets_warn = 0.8, nets = 0.8, flak_warn = 0.6, flak = 0.6, logs = 1, light = 1, gale = 0.5, suck = 0.35 },
    HOLD = { 0.9, 0.75, 0.6 }, HOLD_FIRST = { 1.4, 2.0 },
    SWAP_EVERY = 2, SWAP_WARN = 0.85, SWAP_SPD = { 400, 440, 470 },
    -- la bomba: una ronda de cada dos, al poco de pararse; en arco, a donde estás
    BOMB_AT = 0.4, BOMB_G = 760, BOMB_APEX = 2.2, NEAR = 170,
    STALL = { 4.2, 4.0, 4.0 }, STALL_INV = 0.35, AFTER_HIT = 0.9, DROP = 56, RECOVER = 0.7,
    -- el cañón: la salva y el proyectil que estalla (`FLAK_AT` = dónde, desde ti: el primero, encima)
    GUN_TURN = rad(130), GUN_MAX = rad(60),
    VOLLEY_WARN = 0.7, VOLLEYS = { 2, 2, 3 }, VOLLEY_GAP = 0.95, BALLS = 5, FAN = rad(15), BALL_SPD = { 340, 360, 380 },
    FLAK_WARN = 0.55, FLAK = { 2, 3, 3 }, FLAK_GAP = 0.5, FLAK_FUSE = 1.05, FLAK_AT = { { 0, 0 }, { 210, -150 }, { -190, 150 } },
    -- la sierra: la carga y la cadena
    CHARGE_WARN = 1.15, CHARGE_SPD = { 540, 580, 620 }, LANE_UP = 178, LANE_DOWN = 156, HIGH_Y = 190, LOW_Y = 500,
    CHAIN_WARN = 0.95, CHAIN_TRACK = 0.45, CHAIN_T = { 1.5, 1.4, 1.3 }, CHAIN_LEN = 760, SAW_R = 62,
    -- aspirar
    SUCK_IN = 0.6, SUCK_T = { 0, 3.0, 2.8 }, PULL = 235, PULL_R = 1150, PLANKS = { 0, 3, 4 }, PLANK_SPD = 360,
    -- el foco
    LIGHT_ON = 0.5, LIGHT_T = 4.6, TRACK = rad(46), HALF = rad(8), SEE = rad(2.5), AIM = 0.55, SHOT_EVERY = 0.95, SHOT_SPD = 430,
    -- las redes, los troncos, el vendaval
    NETS_WARN = 0.6, NETS = { 2, 3, 3 }, NETS_GAP = 0.55, NET_SPD = 480, NET_SPREAD = 150,
    LOGS_AT = 0.35, LOGS_T = 0.8, LOGS = { 4, 5, 5 }, LANES = 7, LOG_DELAY = 0.3,
    GALE_IN = 0.7, GALE_T = 3.0, GALE_X = 120, GALE_Y = 135, GALE_BALLS = { 0, 3, 4 }, GALE_SPD = 430,
    -- EL GIRO y LA SEGUNDA MITAD (armatoste_rage.lua; `lost` = armas voladas: 0, 1, 2, 3, 4)
    TURN = 2.6, TURN_BANG = 0.55, TURN_GLOW = 1.6,
    HEAT = 2.5, GRACE = 0.35, REACH = 48, HOT_PACE = 0.6,
    RAGE_HOLD = { 0.6, 0.6, 0.5, 0.45, 1.4 }, RAGE_SPD = 0.06,        -- (más deprisa por cada arma volada; con UNA, la chatarra espera a que se le pueda dar)
    VENT_WARN = 0.8, VENT_T = 1.6, VENT_X = 51.5, VENT_W = 10, VENT_H = 44,
    RAID_WARN = 1.0, RAID_SPD = 440, RAID_N = 6,
    LAST_WARN = { 1.05, 0.9, 0.9 }, LAST_SPD = 620, BOUNCES = 3, HANG = 3.0, SPIRAL_EVERY = 0.17, SPIRAL_STEP = rad(37), SPIRAL_SPD = 215, SPIRAL_LIFE = 2.3,
    LAST_BOX = { 200, 200, 470 }, LAST_MIN = 330,
    -- EL DUELO (pares { con más de media vida, con media o menos })
    DHP = 9, DHP_PER_PLAYER = 3, P2_BREAK = 1.7, P2_FALL = 2.6, RISE_T = 1.3, P2_RISE = 3.2,
    D_EDGE = 180, D_GLIDE = 460, D_HOLD = { 0.5, 0.3 }, D_STALL = 3.6,
    -- volar: por qué parte de la arena (x0, x1, y0, y1; 0..1), a qué velocidad (× según lo que esté haciendo), y a cuánto pasa de los demás
    D_AREA = { 0.12, 0.88, 0.2, 0.68 }, D_FLY = { 300, 350 }, D_STEER = 5, D_WAY_T = 1.4, D_CLEAR = 240,
    D_PACE = { d_idle = 1, d_junk = 1, d_spin = 0.6, d_throw = 0.8, d_serve = 0.3, recover = 0.4 },
    -- (después de cada dibujo de balas, siempre la bomba: nada más se cruza con las que quedan)
    D_DECK = { { 'serve', 'dash', 'spiral', 'serve', 'throw', 'cross', 'serve', 'spin', 'curtain', 'serve', 'junk', 'dash' },
               { 'serve', 'dash', 'cross', 'serve', 'throw', 'spiral', 'serve', 'spin', 'curtain', 'serve', 'junk', 'dash', 'storm' } },
    SERVE_AT = 0.5, RALLY = { 2, 3 }, RALLY_G = { 760, 1000, 1250 }, RALLY_APEX = { 2.1, 1.8, 1.6 },
    DASH_TRACK = 0.5, DASH_WARN = { 0.95, 0.8 }, DASH_SPD = { 820, 940 }, DASH_N = { 2, 3 }, DASH_TRACK2 = 0.25, DASH_WARN2 = { 0.65, 0.55 },
    THROW_WARN = 0.8, THROW_T = { 2.5, 2.1 }, THROW_BOW = 150, BROLLY_R = 74, THROW_AT = { 0.18, 0.36, 0.54, 0.72 }, THROW_SPD = 230,
    SPIN_WARN = 0.7, RINGS = { 2, 3 }, RING_GAP = 0.85, RING = 9, RING_STEP = rad(17), RING_SPD = { 250, 280 },
    JUNK = { 5, 5 }, JUNK_DELAY = 0.22, JUNK_OVER = { 'spin', 'dash', 'throw' },
    -- los dibujos de balas (sus números: systems/Barrage.lua) y la tormenta
    ORB_WARN = 0.8, ORB_REST = 0.9, ORB_BEAT = 0.5, CROSS_WARN = 0.9, CROSS_N = { 1, 2 }, CURTAIN_N = { 4, 5 },
    STORM_WARN = 1.6, STORM_Y = 0.46, STORM_GAP = 5, GUST = 420, GUST_R = 430, WIND = 560, WIND_R = 165, PANT = 0.9, HIT_ORB = { 1, 200, -220, 0.2, 0 }, HIT_SHOVE = { 0, 420, -260, 0.2, 0 },
    HIT_CHARGE = { 1, 420, -420, 0.35, 0 }, HIT_BODY = { 1, 380, -300, 0.3, 0 },
    INTRO = 6.6, FLY_IN = 1.6, LAUGH_AT = 1.7, LAUGH_T = 1.0, TOSS_AT = 2.7, LAND_AT = 3.9, SHAKE_AT = 5.3, FIST_AT = 5.5,
    LAUGH_DEATH = 1.2, HURT_T = 0.2, ANGRY_T = 0.6,
    PUTT_EVERY = 0.42,
    FLEE_SPD = 0, GLIDE_DOWN = 70, FLIP_AT = 1.7, FALL_G = 1500,
    BALL_POOL = 40, FLAK_POOL = 4, BOMB_POOL = 3, NET_POOL = 6, LOG_POOL = 10, JUNK_POOL = 10, CHARGE_POOL = 5,
}
AR.T = T
AR.introLength = T.INTRO

-- Medidas del arte (×6; px del cuadro del casco, 64x60)
local S = 6
local FW, FH, CX, CY = 64, 60, 32, 30
local PILOT_X, PILOT_Y = 35, 6
local A = {
    engine = { 46, 33 }, gun = { 25, 14 }, gunLen = 13, net = { 57, 13 }, nozzle = { -4, 46 }, mouth = { -10, 46 }, lamp = { 46, 59 }, shoulder = { 31, 46 },
    saw = { folded = { 28, 56 }, lead = { -3, 46 } }, elbow = { folded = { 40, 53 }, lead = { 15, 58 } },
}
AR.ANCHORS = A
AR.ART = { cx = CX, cy = CY, s = S, h = FH }
-- lo que hiere al tocarlo: casco, puesto del piloto y, si la lleva puesta, la sierra (plegada, o por delante al cargar)
local HULL, SEAT = { 4, 21, 55, 24 }, { 28, 7, 18, 15 }
local CABINS = { folded = { HULL, SEAT, { 20, 48, 16, 16 } }, lead = { HULL, SEAT, { -11, 38, 16, 16 } }, none = { HULL, SEAT } }
AR.CABIN = CABINS.folded
AR.PARTS = { { -90, 60, -170, -380, 5 }, { 10, -110, 120, -460, -4 }, { 90, 40, 190, -300, 3 }, { -20, 90, -60, -240, -5 } }
AR.HURT_STATES = { dying_hold = true, stalled = true, p2_break = true }

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function toward(v, to, d) return v < to and math.min(to, v + d) or math.max(to, v - d) end

local imgs = {}
function AR.sizePx() return FW * S, FH * S end
-- Lo que suena mientras dura (src/audio/Voices.lua)
AR.voices = {
    charge_warn = { 'sawRev', fit = function() return T.CHARGE_WARN end },
    charge      = { 'sawLoop', loop = true, volume = 0.7 },
    nets_warn   = { 'cannonFuse', fit = function() return T.NETS_WARN end },
    all         = { 'windLoop', loop = true, when = function(self) return self.galeT ~= nil end, level = function(self) return math.min(1, (self.galeT or 0) / T.GALE_IN) end },
    suck        = { { 'gustInhale', fit = function() return T.SUCK_IN end, when = function(_, t) return t < T.SUCK_IN end },
                    { 'suckLoop', loop = true, when = function(_, t) return t >= T.SUCK_IN end } },
}

function AR:initBoss()
    self.vx, self.vy, self.onGround, self.flying = 0, 0, false, true
    self.facing, self.side = -1, 1
    self.summonKey = 'ar' .. self.col .. ',' .. self.row
    self.holdT, self.step, self.ph = T.HOLD[1], 0, 1
    self.thrown, self.fired, self.gap = false, 0, 0
    self.ang, self.litT, self.shotT, self.gunA = 0, 0, 0, 0
    self.puttT, self.laughT, self.swayT, self.smokeT = 0.2, 0, 0, 0
    self.laneY, self.stallEnd, self.stallY, self.plateT, self.plateK = nil, nil, nil, nil, 0
    self.wayX, self.wayY, self.wayT, self.cvx, self.cvy = nil, nil, 0, 0, 0
    self.since, self.pairN = 0, 0
    self.logsT, self.galeT, self.ventT = nil, nil, nil              -- los relojes de lo que va encima de otro ataque
    self.fleeX0, self.fleeY0 = nil, nil
    self.round = 0
    self.duel, self.path, self.rally, self.ball, self.shook = false, nil, 0, nil, nil
    self.swingT, self.shieldT, self.dashN, self.stormDue, self.sinceStorm, self.overN = 0, 0, 0, false, 0, 0
    self.hard, self.rows = false, 0
    Barrage.reset(self)
    self.CABIN, self.ART, self._cabin = nil, nil, nil
    self:initRage()
end

-- ── Fase ──────────────────────────────────────────────────────────────────────
-- La mitad de su vida: ahí cambia la pelea, y ningún golpe la pasa de largo
function AR:halfHp() return math.max(1, math.floor((self.hpMax or 0) / 2)) end
function AR:phase()
    local m = self.hpMax or 0
    if m <= 1 then return 1 end
    return self.hp <= self:halfHp() and 3 or self.hp <= m * T.PHASE2_AT and 2 or 1
end
function AR:bossPhase() return self.duel and 4 or self:phase() end
function AR:angryPhase() if self.duel then return self:duelRage() end return self:phase() == 3 end
function AR:isActive() return Machine.isActive(self) and not self.P2_HOLD[self.state] end

-- ── Su sitio ──────────────────────────────────────────────────────────────────
function AR:restX(side)
    local zx0, zx1 = self:zb()
    return side > 0 and zx1 - T.EDGE or zx0 + T.EDGE
end
function AR:midY() local _, _, zy0, zy1 = self:zb(); return zy0 + (zy1 - zy0) * T.MID end
function AR:setRest(side)
    self.side, self.facing = side, -side
    self.x, self.y = self:restX(side), self:midY()
    self.wayX, self.cvx, self.cvy = nil, 0, 0
end
function AR:crossing() local st = self.state; return st == 'charge' or st == 'charge_warn' or st == 'swap' or st == 'swap_warn' or st == 'raid' or st == 'raid_warn' end
-- (de dónde se aleja quien reaparece: de adonde va)
function AR:respawnAvoidX()
    if self.path and (self.state == 'last' or self.state == 'last_warn' or self.state == 'd_dash' or self.state == 'd_cross') then return self.path[3] end
    if self.duel then return self.x end
    return self:restX(self:crossing() and -self.side or self.side)
end
-- El siguiente punto de su mitad: a otra altura que la de ahora, y una de cada dos veces, la tuya
function AR:newWay(pa)
    local zx0, zx1, zy0, zy1 = self:zb()
    local h = zy1 - zy0
    local lo, hi = zy0 + h * T.TOP, zy0 + h * T.BOTTOM
    local d = T.EDGE + math.random() * (T.FAR - T.EDGE)
    self.wayX = self.side > 0 and zx1 - d or zx0 + d
    self.wayY = lo + math.random() * (hi - lo)
    if pa and math.random(2) == 1 then self.wayY = clamp(pa.y, lo, hi) end
    if math.abs(self.wayY - self.y) < 90 then self.wayY = self.y > (lo + hi) / 2 and lo or hi end
    self.wayT = T.WAY_T
end
-- VIAJA entre los puntos de su mitad (`k` = a qué parte de su velocidad), con la inercia de algo que pesa
function AR:cruise(dt, pa, k)
    self.wayT = self.wayT - dt
    local dx, dy = (self.wayX or self.x) - self.x, (self.wayY or self.y) - self.y
    local d = math.sqrt(dx * dx + dy * dy)
    if not self.wayX or self.wayT <= 0 or d < 26 then
        self:newWay(pa)
        dx, dy = self.wayX - self.x, self.wayY - self.y
        d = math.max(1, math.sqrt(dx * dx + dy * dy))
    end
    local v = T.CRUISE[self:phase()] * (k or 1) * self:fury()
    local s = math.min(1, T.STEER * dt)
    self.cvx, self.cvy = self.cvx + (dx / d * v - self.cvx) * s, self.cvy + (dy / d * v - self.cvy) * s
    self.x, self.y = self.x + self.cvx * dt, self.y + self.cvy * dt
end

-- ── Sus piezas ────────────────────────────────────────────────────────────────
-- Un punto de su dibujo (px de arte) en el mundo
function AR:at(ax, ay) return self.x + self:face() * (CX - ax) * S, self.y + (ay - CY) * S end
function AR:sawPose()
    local st = self.state
    if self.duel or st == 'chain' or not self:has(3) then return 'none' end
    return (st == 'charge' or st == 'charge_warn') and 'lead' or 'folded'
end
function AR:contactBoxes()
    if not self.duel or self.state == 'p2_break' then self.CABIN = CABINS[self:sawPose()] end
    return Machine.contactBoxes(self)
end
function AR:gunMouth() return self:at(A.gun[1] - A.gunLen * math.cos(self.gunA), A.gun[2] + A.gunLen * math.sin(self.gunA)) end
-- El ángulo con que ve (x, y) desde un punto suyo: 0 = hacia delante, + = hacia abajo
function AR:angleFrom(p, x, y)
    local lx, ly = self:at(p[1], p[2])
    return math.atan2(y - ly, (x - lx) * self:face())
end
function AR:angleTo(x, y) return self:angleFrom(A.lamp, x, y) end
-- La torreta te sigue; para el proyectil que estalla, mira hacia arriba
function AR:aimGun(dt, pa)
    local st = self.state
    local to = (st == 'flak_warn' or st == 'flak') and rad(-45) or pa and clamp(self:angleFrom(A.gun, pa.x, pa.y), -T.GUN_MAX, T.GUN_MAX) or 0
    self.gunA = toward(self.gunA, to, T.GUN_TURN * dt)
end
function AR:aimPoint()
    if self.duel and self.state ~= 'p2_break' then return self.x, self.y end
    local i = self.raging and self:nextWeapon()
    if i then return self:weaponAt(i) end
    return self:at(A.engine[1], A.engine[2])
end
function AR:weakPoint()
    if self.duel then return self.x, self.y - 14 * S end
    return self:at(A.engine[1] + 5, A.engine[2] - 5)          -- (a un lado: la flecha no tapa la cara del piloto)
end
-- Lo que toca la ráfaga: todo él; con algún arma al rojo, solo eso (lo demás lo atraviesa). La raqueta, siempre todo él
function AR:targetBoxes() return self:hotBoxes() or self:contactBoxes() end
function AR:racketBoxes() return self:contactBoxes() end
function AR:bombHomes() return true end

-- ── Golpes ────────────────────────────────────────────────────────────────────
function AR:hasWindow() return true end
function AR:canHurt()
    if self.raging and not self.duel then return self:isActive() and self:hotBoxes() ~= nil end
    return Boss.canHurt(self) and self.state == 'stalled' and not self.stormDue
end
function AR:stall()
    self:clearOver()
    Barrage.cut(self)                                              -- (sin aliento, sus balas se deshacen: la ocasión, limpia)
    self:enter('stalled')
    self.stallEnd, self.stallY, self.laneY, self.path = self.duel and T.D_STALL or T.STALL[self:phase()], self.y, nil, nil
    self.inv = math.min(self.inv, T.STALL_INV)
    local x, y = self:aimPoint()
    Sound.play('engineHit')
    Entity.emitFx('boss_blast', x, y)
    Entity.emitFx('shake_small', self.x, self.y)
end
-- PRIMERA MITAD: 'reflect' (su bomba) lo para, esté haciendo lo que esté haciendo, sin quitarle vida; 'racket' (una bala devuelta), RACKET siempre;
-- lo demás, solo parado. Nada baja de la mitad: al llegar, el giro
function AR:damage(n, kind)
    if not self:isActive() then return false end
    if self.duel then return self:duelDamage(n, kind) end
    if self.raging then return self:rageDamage(n, kind) end
    local stalled = self.state == 'stalled'
    if not stalled then
        if kind == 'reflect' then self:stall() return true end
        if kind ~= 'racket' then self:clang() return false end
    end
    if self.hp <= self:halfHp() then self:toTurn() return true end
    if kind == 'racket' then n = T.RACKET end
    if not Boss.damage(self, math.min(n or 1, self.hp - self:halfHp()), kind) then return false end
    if self.hp <= self:halfHp() then self:toTurn()
    elseif stalled and kind == 'special' then self.stallEnd = math.min(self.stallEnd or math.huge, self.deadTimer + T.AFTER_HIT) end
    return true
end
-- La ráfaga: BURST por carga (como mucho un tercio de su vida); siempre se para en él (con o sin daño). `b` = la ráfaga: qué arma toca
function AR:specialDamage(power, pa)
    if self.duel then return Boss.specialDamage(self, power, pa) end
    local k = power * ((pa and pa.damageMult) and pa:damageMult() or 1)
    if self.raging then return k end
    return math.min(k * T.BURST, math.ceil(self.hpMax / 3))
end
function AR:onSpecialHit(power, pa, _, b)
    if not self:isActive() then return false end
    self.burstAt = b
    self:damage(self:specialDamage(power, pa), 'special')
    self.burstAt = nil
    return true
end
function AR:onBlastHit() end
function AR:onDamaged()
    Entity.emitFx('shake_tick', self.x, self.y)
    self:checkPlate()
end
-- Algo que se le cae: `k` = 0 la plancha, 1-5 un arma (el cuadro k + 1 de pieces-Sheet)
function AR:shed(k, x, y) self.plateT, self.plateK, self.plateX, self.plateY = 0, k, x, y end
-- Al 75 % se le cae la plancha de debajo: salen la boquilla y el foco
function AR:checkPlate()
    if self.duel then return end
    local ph = self:phase()
    if ph <= self.ph then return end
    self.ph, self.step = ph, 0
    if ph ~= 2 then return end
    self:shed(0, self:at(45, 44))
    Sound.play('plateOff')
    Entity.emitFx('sparks', self.x, self.y + 40)
end

-- ── Marcas: la bomba (dorada, cuando está a mano) y el motor (azul, mientras hay una en el aire) ──
function AR:flyingBomb()
    for _, b in ipairs(self.levelRef and self:minions(self.levelRef) or {}) do
        if b.def.name == 'glowbomb' and b.alive and b.state == 'falling' then return b end
    end
end
function AR:useMarks()
    local b = not (self.raging and not self.duel) and self:flyingBomb()
    if not b or self.state == 'stalled' or self:isDying() or self.P2_HOLD[self.state] then return {} end
    local out, ex, ey = {}, self:aimPoint()
    if self.state ~= 'intro' then
        local pa = self:nearestPlayer(self.levelRef)
        local near = pa and (pa.x - b.x) ^ 2 + (pa.y - b.y) ^ 2 < T.NEAR * T.NEAR
        out[1] = { x = math.floor(b.x), y = math.floor(b.y), now = near and true or false, box = { b.x, b.y - b.outerH / 2, b.y + b.outerH / 2, b.outerW / 2 }, key = 'bomba' }
    end
    out[#out + 1] = { x = math.floor(ex), y = math.floor(ey), now = self.state == 'intro', box = { self:markBox() }, key = 'motor' }
    return out
end

-- ── Súbditos de reserva (def.summons) ─────────────────────────────────────────
function AR:throwBomb(level, pa)
    local b = pa and self:freeMinion(level, 'glowbomb')
    if not b then return end
    local zx0, zx1, zy0 = self:zb()
    b:appearAt(self:at(PILOT_X - 6, PILOT_Y + 4))
    b.owner, b.fake = self, nil
    b:lob(clamp(pa.x, zx0 + TP, zx1 - TP), pa.y, math.max(zy0 + TP * 0.7, math.min(b.y, pa.y) - T.BOMB_APEX * TP), T.BOMB_G)
    Sound.play('bombLob')
end
-- Un abanico con un hueco (`gap` = la bala que falta, nunca una de los extremos)
function AR:fireVolley(level, pa)
    local zx0, zx1 = self:zb()
    local f = self:face()
    if pa then self.gunA = clamp(self:angleFrom(A.gun, pa.x, pa.y), rad(-40), rad(45)) end
    local mx, my = self:gunMouth()
    self.gap = math.random(2, T.BALLS - 1)
    for i = 1, T.BALLS do
        local n = i ~= self.gap and self:freeMinion(level, 'cannonball')
        if n then
            local a = self.gunA + (i - self.gap - (self.gap <= 3 and 1 or -1)) * T.FAN      -- (la de al lado del hueco va a donde estás: hay que moverse, poco)
            n:appearAt(mx, my)
            n:shoot(mx + math.cos(a) * f * 400, my + math.sin(a) * 400, zx0 - TP, zx1 + TP, T.BALL_SPD[self:phase()])
        end
    end
    Sound.play('cannonFire')
    Entity.emitFx('smoke', mx, my)
end
-- Un proyectil que estalla en un sitio marcado: el primero, donde estás; los otros, a los lados (traps/flakshell.lua)
function AR:fireFlak(level, pa, i)
    local n = pa and self:freeMinion(level, 'flakshell')
    if not n then return end
    local zx0, zx1, zy0, zy1 = self:zb()
    local o = T.FLAK_AT[(i - 1) % #T.FLAK_AT + 1]
    n:appearAt(self:gunMouth())
    n:fuse(clamp(pa.x + o[1], zx0 + 70, zx1 - 70), clamp(pa.y + o[2], zy0 + 70, zy1 - 120), T.FLAK_FUSE, math.random() * math.pi)
    Sound.play('cannonFire', 0.8)
    Entity.emitFx('smoke', self:gunMouth())
end
-- Un tablón, desde el otro lado, hacia la boquilla
function AR:throwPlank(level, pa)
    local n = self:freeMinion(level, 'cannonball')
    if not n then return end
    local zx0, zx1, zy0, zy1 = self:zb()
    local nx, ny = self:at(A.mouth[1], A.mouth[2])
    local y = clamp((pa and pa.y or ny) + (math.random() - 0.5) * 160, zy0 + 60, zy1 - 90)
    n:appearAt(self:face() < 0 and zx0 + 20 or zx1 - 20, y)
    n:shoot(nx, ny, zx0 - TP, zx1 + TP, T.PLANK_SPD)
    n.plank = true
end
function AR:shootAt(level, o)
    local n = self:freeMinion(level, 'cannonball')
    if not n then return end
    local zx0, zx1 = self:zb()
    n:appearAt(self:at(A.lamp[1], A.lamp[2]))
    n:shoot(o.x, o.y, zx0 - TP, zx1 + TP, T.SHOT_SPD)
    Sound.play('cannonFire', 1.3)
end
-- Una red a la altura del jugador; en la segunda mitad, la última en abanico de tres
function AR:fireNet(level, pa, drifts)
    local zx0, zx1, zy0, zy1 = self:zb()
    local mx, my = self:at(A.net[1] - 8, A.net[2] - 6)
    local f = self:face()
    for _, d in ipairs(drifts) do
        local n = self:freeMinion(level, 'netshot')
        if n then
            n:appearAt(mx, my)
            n.props.speed = T.NET_SPD
            n:launch(clamp(pa and pa.y or my, zy0 + 60, zy1 - 60), d, f < 0 and zx0 or zx1, f)
        end
    end
    Sound.play('netFire')
    Entity.emitFx('sparks', mx, my)
end
-- Dónde cae lo que cae del cielo: `n` columnas de la arena, de pared a pared; una, justo encima del jugador; al lado de él, siempre un hueco
function AR:dropColumns(pa, n)
    local zx0, zx1 = self:zb()
    local lo, hi = zx0 + TP * 0.7, zx1 - TP * 0.7
    local w, x = (hi - lo) / T.LANES, clamp(pa and pa.x or (zx0 + zx1) / 2, lo, hi)
    local left, right = math.floor((x - lo) / w), math.floor((hi - x) / w)                       -- (cuántas caben a cada lado: LANES o una menos)
    local gap = left == 0 and 1 or right == 0 and -1 or (math.random(2) == 1 and 1 or -1)
    local rest, out = {}, { x }
    for k = -left, right do if k ~= 0 and k ~= gap then table.insert(rest, math.random(#rest + 1), x + k * w) end end
    for i = 1, math.min(n - 1, #rest) do out[#out + 1] = rest[i] end
    return out
end
function AR:tossLogs(level, pa)
    for i, x in ipairs(self:dropColumns(pa, T.LOGS[self:phase()])) do
        local e = self:freeMinion(level, 'loglob')
        if e then e:toss(self.x - self:face() * 21 * S, self.y - 60, x, (i - 1) * T.LOG_DELAY) end
    end
    Sound.play('logToss')
end
-- Una bala que trae el vendaval: de su lado, a la altura del jugador, cayendo un poco
function AR:galeBall(level, pa)
    local n = self:freeMinion(level, 'cannonball')
    if not n then return end
    local zx0, zx1, zy0, zy1 = self:zb()
    local f = self:face()
    local x, y = f < 0 and zx1 - 10 or zx0 + 10, clamp((pa and pa.y or 300) - 150 + (math.random() - 0.5) * 140, zy0 + 30, zy1 - 260)
    n:appearAt(x, y)
    n:shoot(x + f * 400, y + 90, zx0 - TP, zx1 + TP, T.GALE_SPD)
    n.plank = true
end

-- El TIRÓN (systems/Pull): aspirando, hacia la boquilla; con el vendaval, hacia abajo y lejos de él
function AR:pullAt(x, y)
    if self.duel then return self:duelPull(x, y) end
    if self.galeT and self.galeT >= T.GALE_IN then return self:face() * T.GALE_X, T.GALE_Y end
    if self.state ~= 'suck' or self.deadTimer < T.SUCK_IN then return nil end
    local mx, my = self:at(A.mouth[1], A.mouth[2])
    return require('src/world/systems/Pull').mouth(x, y, mx, my, self:face(), T.PULL, T.PULL_R, 1)
end
function AR:shining() return self.state == 'light' and self.deadTimer >= T.LIGHT_ON end

-- ── LA SIERRA CON CADENA: una línea desde su hombro que pasa por ti; sale y vuelve por ella ──
function AR:aimChain(pa)
    local x0, y0 = self:at(A.shoulder[1], A.shoulder[2])
    local a = pa and math.atan2(pa.y - y0, pa.x - x0) or (self:face() < 0 and math.pi or 0)
    self.path = { math.floor(x0), math.floor(y0), math.floor(x0 + math.cos(a) * T.CHAIN_LEN), math.floor(y0 + math.sin(a) * T.CHAIN_LEN), 1 }
end
function AR:chainAt()
    local p = self.path
    if not p then return self.x, self.y end
    local k = math.sin(math.pi * clamp(self.deadTimer / T.CHAIN_T[self:phase()], 0, 1)) ^ 0.8
    return p[1] + (p[3] - p[1]) * k, p[2] + (p[4] - p[2]) * k
end

-- ── Pelea ─────────────────────────────────────────────────────────────────────
function AR:restTime() return self.raging and T.RAGE_HOLD[math.min(#T.RAGE_HOLD, self:lost() + 1)] or T.HOLD[self:phase()] end
function AR:toStand()
    self:enter('stand')
    self.round = (self.round or 0) + 1
    self.facing, self.laneY, self.path = -self.side, nil, nil
    self.thrown = self.raging or self.round % 2 == 0
    self.holdT = self:restTime()
    self.wayX = nil
end
-- Un ataque acabado: el arma que lo ha hecho se calienta (segunda mitad) y cuenta para cambiar de lado
function AR:done(crossed)
    self.since = crossed and 0 or (self.since or 0) + 1
    if self.raging then self:overheat(self.state) end
    self:toStand()
end
-- Cruzar por una franja: `up` = por arriba. Lo que iba encima de otro ataque se apaga (el fuego y el viento cruzarían con él)
function AR:cross(st, up)
    local _, _, zy0 = self:zb()
    self.laneY = zy0 + (up and T.HIGH_Y or T.LOW_Y)
    self.galeT, self.ventT = nil, nil
    self:enter(st)
end
local function under(self, pa) local _, _, zy0, zy1 = self:zb(); return (pa and pa.y or 0) > (zy0 + zy1) / 2 end
function AR:nextAttack(pa)
    if self.raging and self:lost() >= 5 then return self:toLast(pa) end
    local deck = self:deck()
    local a = deck[self.step % #deck + 1]
    if self.since >= T.SWAP_EVERY and a ~= 'charge' and a ~= 'raid' then
        Sound.play('propWhir')
        return self:cross('swap_warn', under(self, pa))              -- (por donde no estás)
    end
    self.step = self.step % #deck + 1
    self.fired = 0
    if a == 'volley' then self:enter('volley_warn'); Sound.play('cannonAim')
    elseif a == 'flak' then self:enter('flak_warn'); Sound.play('cannonAim', 0.75)
    elseif a == 'charge' then self:cross('charge_warn', not under(self, pa))
    elseif a == 'chain' then self:enter('chain_warn'); self:aimChain(pa); Sound.play('sawRev', 1.2)
    elseif a == 'nets' then self:enter('nets_warn')
    elseif a == 'logs' then self:enter('logs'); self.logsT = 0
    elseif a == 'gale' then self:enter('gale'); self.galeT = 0
    elseif a == 'suck' then self:enter('suck')
    elseif a == 'raid' then self:cross('raid_warn', true); Sound.play('clawServo')
    else self.ang, self.litT, self.shotT = rad(30), 0, 0.3; self:enter('light'); Sound.play('lampOn') end
    self:pairUp(a)
end
-- EN PAREJA (desde el 75 %): una de cada dos veces, y siempre desde la 2ª arma volada; lo que toca encima va por turnos (T.PAIRS)
function AR:pairUp(a)
    local list = T.PAIRS[a]
    if not list or self:phase() < 2 then return end
    self.pairN = self.pairN + 1
    local lost = self.raging and self:lost() or 0
    if lost < 2 and self.pairN % 2 == 1 then return end
    local n = math.floor(self.pairN / (lost < 2 and 2 or 1))
    for i = 0, #list - 1 do
        local o = list[(n + i) % #list + 1]
        if o == 'logs' then self.logsT = 0 return
        elseif o == 'gale' then self.galeT = 0 return
        elseif lost >= 2 then self.ventT = 0; Sound.play('cannonFuse', 0.8) return end
    end
end
function AR:clearOver() self.logsT, self.galeT, self.ventT = nil, nil, nil end
function AR:ventOn() return self.ventT ~= nil and self.ventT >= T.VENT_WARN end
function AR:stepOver(dt, level, pa)
    if self.logsT then
        self.logsT = self.logsT + dt
        if self.logsT >= T.LOGS_AT then self.logsT = nil; self:tossLogs(level, pa) end
    end
    if self.galeT then self.galeT = self.galeT + dt; if self.galeT >= T.GALE_IN + T.GALE_T then self.galeT = nil end end
    if self.ventT then
        local was = self:ventOn()
        self.ventT = self.ventT + dt
        if self:ventOn() and not was then Sound.play('fireVent') end
        if self.ventT >= T.VENT_WARN + T.VENT_T then self.ventT = nil end
    end
end
function AR:onFightStart(n)
    self.side, self.facing, self.step, self.ph, self.nFight, self.round = 1, -1, 0, 1, n, 0
    self.since, self.pairN = 0, 0
    self:initRage()
    if self.skipTo then return self:openWithDuel() end                  -- (se empieza ya en el duelo: armatoste_duel.lua)
    self:toStand()
end
function AR:rollStart(r)
    self.step = r(0, 1) < 0.5 and 1 or 0
    self.holdT = r(T.HOLD_FIRST[1], T.HOLD_FIRST[2])
end

local TAME = { stalled = true, recover = true, hang = true, d_storm_warn = true, d_pant = true }
function AR:harmful() return self:isActive() and (self.inv <= 0 or not self.duel) and not TAME[self.state] end
-- Las dos columnas de fuego de los escapes, arriba y abajo de él
function AR:ventBoxes()
    local w, h = T.VENT_W * S, T.VENT_H * S
    local x, y0 = self:at(T.VENT_X, 12)
    local _, y1 = self:at(T.VENT_X, 46)
    return { x = x - w / 2, y = y0 - h, w = w, h = h }, { x = x - w / 2, y = y1, w = w, h = h }
end
function AR:strikeFor(pa)
    local st = self.state
    if st == 'd_throw' then                                            -- (el paraguas lanzado: también con él intocable)
        local bx, by = self:brollyAt(self:throwK())
        if (pa.x - bx) ^ 2 + (pa.y + 10 - by) ^ 2 < T.BROLLY_R ^ 2 then return T.HIT_BODY, pa.x < bx and -1 or 1, 'body' end
    end
    if not self:harmful() then return nil end
    local ib = pa:getInnerBounds()
    if st == 'chain' then
        local bx, by = self:chainAt()
        if (pa.x - bx) ^ 2 + (pa.y + 10 - by) ^ 2 < T.SAW_R ^ 2 then return T.HIT_CHARGE, self:face(), 'body' end
    end
    if self:ventOn() then
        local up, down = self:ventBoxes()
        if Boss.overlap(ib, up) or Boss.overlap(ib, down) then return T.HIT_BODY, pa.x < up.x + up.w / 2 and -1 or 1, 'fire' end
    end
    if not self:boxTouched(ib) then return nil end
    -- (el duelista vuela por toda la arena sin avisar por dónde: solo hace daño en su línea dibujada; si no, aparta de un empujón)
    if self.duel and st ~= 'd_dash' and st ~= 'd_cross' then return T.HIT_SHOVE, pa.x < self.x and -1 or 1, 'body' end
    if st == 'charge' or st == 'd_dash' or st == 'd_cross' then return T.HIT_CHARGE, self:face(), 'body' end
    return T.HIT_BODY, pa.x < self.x and -1 or 1, 'body'
end
function AR:puffSmoke(dt)
    self.smokeT = self.smokeT - dt
    if self.smokeT <= 0 then
        self.smokeT = 0.28
        local x, y = self:at(A.engine[1], A.engine[2])
        if self.duel then x, y = self.x, self.y end
        Entity.emitFx('smoke', x, y - 10)
    end
end

function AR:updateBoss(dt, level)
    self.levelRef = self.levelRef or level
    local st = self.state
    if st == 'dormant' then return end
    self.deadTimer = self.deadTimer + dt
    if self.plateT then self.plateT = self.plateT + dt end
    local t = self.deadTimer
    self:tickPilot(dt)
    if st == 'fleeing' then return self:fallStep(level, dt, t) end
    if self.duel and self.state ~= 'dying_hold' and self.alive then self:updateDuel(dt, level, t, self:duelTarget(level)); return end
    if st == 'turn' then return self:updateTurn(dt, level, t) end
    if not self:isActive() then return end
    if not self.raging and self.hp <= self:halfHp() then return self:toTurn() end          -- (llegue como llegue a la mitad)
    local ph, pa = self:phase(), self:nearestPlayer(level)
    if st ~= 'stalled' and st ~= 'recover' then
        self.puttT = self.puttT - dt
        if self.puttT <= 0 then self.puttT = T.PUTT_EVERY / self:fury(); Sound.play('motorPutt') end
    end
    if self.raging then self:stepRage(dt) end
    if st ~= 'stalled' then self:stepOver(dt, level, pa); self:aimGun(dt, pa) end
    -- por dónde va
    if st == 'stalled' then
        self.y = toward(self.y, (self.stallY or self.y) + T.DROP, 160 * dt)
        self:puffSmoke(dt)
    elseif st == 'charge_warn' or st == 'swap_warn' or st == 'raid_warn' then self.y = toward(self.y, self.laneY or self.y, T.GLIDE * dt)
    elseif T.PACE[st] then self:cruise(dt, pa, T.PACE[st] * (self.raging and st == 'stand' and self:hotBoxes() and T.HOT_PACE or 1)) end

    if st == 'stand' then
        if not self.thrown and t >= T.BOMB_AT then self.thrown = true; self:throwBomb(level, pa) end
        if t >= self.holdT and self:mayAttack(level) then self:nextAttack(pa) end
    elseif st == 'volley_warn' then
        if t >= T.VOLLEY_WARN then self:enter('volley') end
    elseif st == 'volley' then
        if self.fired < T.VOLLEYS[ph] and t >= self.fired * T.VOLLEY_GAP then self.fired = self.fired + 1; self:fireVolley(level, pa) end
        if t >= T.VOLLEYS[ph] * T.VOLLEY_GAP then self:done() end
    elseif st == 'flak_warn' then
        if t >= T.FLAK_WARN then self:enter('flak') end
    elseif st == 'flak' then
        if self.fired < T.FLAK[ph] and t >= self.fired * T.FLAK_GAP then self.fired = self.fired + 1; self:fireFlak(level, pa, self.fired) end
        if t >= T.FLAK[ph] * T.FLAK_GAP then self:done() end
    elseif st == 'charge_warn' then
        if t >= T.CHARGE_WARN then self:enter('charge') end
    elseif st == 'swap_warn' then
        if t >= T.SWAP_WARN then self:enter('swap') end
    elseif st == 'charge' or st == 'swap' then
        local to = self:restX(-self.side)
        self.x = toward(self.x, to, (st == 'charge' and T.CHARGE_SPD or T.SWAP_SPD)[ph] * self:fury() * dt)
        if self.x == to then self.side = -self.side; self:done(true) end
    elseif st == 'chain_warn' then
        if t < T.CHAIN_TRACK then self:aimChain(pa) end
        if t >= T.CHAIN_WARN then self:enter('chain'); Sound.play('chainShot') end
    elseif st == 'chain' then
        if t >= T.CHAIN_T[ph] then self:done() end
    elseif st == 'nets_warn' then
        if t >= T.NETS_WARN then self:enter('nets') end
    elseif st == 'nets' then
        local n = T.NETS[ph]
        if self.fired < n and t >= self.fired * T.NETS_GAP then
            self.fired = self.fired + 1
            self:fireNet(level, pa, (ph == 3 and self.fired == n) and { -T.NET_SPREAD, 0, T.NET_SPREAD } or { 0 })
        end
        if t >= n * T.NETS_GAP + 0.2 then self:done() end
    elseif st == 'logs' then
        if t >= T.LOGS_T then self:done() end
    elseif st == 'gale' then
        local n = T.GALE_BALLS[ph]
        if self.fired < n and t >= T.GALE_IN + 0.3 + self.fired * (T.GALE_T - 0.9) / n then self.fired = self.fired + 1; self:galeBall(level, pa) end
        if t >= T.GALE_IN + T.GALE_T then self:done() end
    elseif st == 'suck' then
        local n = T.PLANKS[ph]
        if self.fired < n and t >= T.SUCK_IN + 0.35 + self.fired * (T.SUCK_T[ph] - 1.0) / n then self.fired = self.fired + 1; self:throwPlank(level, pa) end
        if t >= T.SUCK_IN + T.SUCK_T[ph] then self:done() end
    elseif st == 'light' then
        if pa then self.ang = toward(self.ang, clamp(self:angleTo(pa.x, pa.y), rad(-70), rad(75)), T.TRACK * dt) end
        self.shotT = self.shotT - dt
        if pa and self:shining() and math.abs(self:angleTo(pa.x, pa.y) - self.ang) < T.HALF + T.SEE then
            self.litT = self.litT + dt
            if self.litT >= T.AIM and self.shotT <= 0 then self.shotT = T.SHOT_EVERY; self:shootAt(level, pa) end
        else self.litT = 0 end
        if t >= T.LIGHT_T then self:done() end
    elseif st == 'stalled' then
        if t >= (self.stallEnd or 0) then self:enter('recover'); Sound.play('engineStart') end
    elseif st == 'recover' then
        if t >= T.RECOVER then self:toStand() end
    else self:updateRage(dt, level, t, pa) end
    self:hurtPlayers(level)
end

-- ── Entrada: llega, se ríe, tira una bomba hacia arriba… y le cae en el motor ──
function AR:introFocus()
    local zx0, zx1, zy0, zy1 = self:zb()
    return (zx0 + zx1) / 2, (zy0 + zy1) / 2
end
function AR:onIntroStart(level)
    self.levelRef = self.levelRef or level
    self.introStep, self.side, self.facing = 0, 1, -1
    local _, zx1 = self:zb()
    self.x, self.y = zx1 + FW * S * 0.6, self:midY()
    self.introX0 = self.x
end
function AR:updateIntro(dt, level, t)
    if self.state ~= 'intro' then return end
    local step = self.introStep or 0
    EvilMonster.laughSounds(t - dt - T.LAUGH_AT, t - T.LAUGH_AT)
    self.x = self.introX0 + (self:restX(1) - self.introX0) * clamp(t / T.FLY_IN, 0, 1)
    if step == 0 and t >= T.TOSS_AT then
        self.introStep = 1
        local b = self:freeMinion(level, 'glowbomb')
        if b then
            local ex, ey = self:aimPoint()
            local tf = T.LAND_AT - T.TOSS_AT
            b:appearAt(self:at(PILOT_X - 6, PILOT_Y + 4))
            b.owner, b.fake, b.g, b.vx, b.vy = self, nil, T.BOMB_G, (ex - b.x) / tf, (ey - b.y) / tf - T.BOMB_G * tf / 2
            self.introBomb = b
            Sound.play('bombLob')
        end
    elseif step == 1 and t >= T.LAND_AT then
        self.introStep = 2
        if self.introBomb and self.introBomb.alive then self.introBomb:explode(level, true) end
        self.introBomb = nil
        Sound.play('engineHit')
        Entity.emitFx('sparks', self:aimPoint())
    elseif step == 2 then
        self:puffSmoke(dt)
        if t >= T.SHAKE_AT then self.introStep = 3; Sound.play('engineStart') end
    end
    self.y = self:midY() + (self:broken() and math.min(1, (t - T.LAND_AT) / 0.35) * T.DROP
                            or t >= T.SHAKE_AT and math.max(0, 1 - (t - T.SHAKE_AT) / 0.6) * T.DROP or 0)
end
-- ¿Con el motor parado?
function AR:broken()
    if self.state == 'intro' then return self.deadTimer >= T.LAND_AT and self.deadTimer < T.SHAKE_AT end
    return self.state == 'stalled' or self.state == 'dying_hold' or self.state == 'p2_break'
end
function AR:pilotPose()
    if self.state == 'intro' or self.state == 'ready' then
        if self:broken() then return 'dizzy' end
        if self.state == 'ready' or self.deadTimer >= T.FIST_AT then return 'angry' end
        return self:laughTime() and 'laugh' or self.REST_POSE
    end
    if self.state == 'turn' then return self:turnPose() end
    if self.state == 'd_pant' then return 'dizzy' end
    if self.state == 'd_storm' or self.state == 'd_storm_warn' then return 'laugh' end
    if self.state == 'p2_rise' then return self.deadTimer >= T.RISE_T and 'angry' or self.REST_POSE end
    return Machine.pilotPose(self)
end

-- ── Derrota: se desarma y él cae a la cantera ─────────────────────────────────
function AR:clearMinions()
    for _, e in ipairs(self.levelRef and self:minions(self.levelRef) or {}) do
        if e.alive and (e.def.name == 'cannonball' or e.def.name == 'flakshell') and e.state == 'fly' then e:splat()
        elseif e.alive and e.def.name == 'netshot' and e.state == 'fly' then e:snag()
        elseif e.alive and e.spend and (e.state == 'falling' or e.state == 'returning' or e.state == 'up' or e.state == 'warn' or e.state == 'fall') then e:spend() end
    end
end
function AR:onDefeat()
    Barrage.cut(self)
    self.laneY, self.path = nil, nil
    self:clearOver()
    self:clearMinions()
end
function AR:onDeathFall()
    Machine.onDeathFall(self)
    self.vy, self.flipped = T.GLIDE_DOWN, false
    self.landed = false
    if self.duel then self.fleeX0 = nil else self.x, self.y = self:at(PILOT_X + 4.5, PILOT_Y + 8) end
    Sound.play('umbrellaOpen')
end
-- Con él en el fondo de la cantera se acaba LA ETAPA (un jugador: AdventureState:_stageEnding; en línea sigue siendo en la meta)
function AR:stageOver() return self.landed == true and (self.state == 'fleeing' or self.state == 'dead') end
function AR:fallStep(level, dt, t)
    local zx0, zx1, _, zy1 = self:zb()
    -- (bajo el paraguas, derivando hacia el centro de la cantera; se le da la vuelta y cae)
    if t < T.FLIP_AT then
        self.vy = T.GLIDE_DOWN
        self.x = toward(self.x, (zx0 + zx1) / 2, 170 * dt)
    else
        if not self.flipped then self.flipped, self.vy = true, -160; Sound.play('umbrellaClose') end
        self.vy = self.vy + T.FALL_G * dt
    end
    self.y = self.y + self.vy * dt
    if self.y > zy1 + 160 and not self.landed then
        self.landed, self.landT = true, t
        Sound.play('quarryThud')
        Entity.emitFx('shake_small', self.x, zy1)
        for i = -2, 2 do Entity.emitFx('smoke', self.x + i * 34, zy1 - 10) end
    end
    if self.landed and t >= self.landT + 0.7 then self.state, self.alive = 'dead', false end
end

-- ── Red ───────────────────────────────────────────────────────────────────────
function AR:clock(t) return t and math.floor(t * 100 + 0.5) or -1 end
function AR:netPackExtra()
    local p = self.path or {}
    local out = { math.floor((self.laughT or 0) * 100 + 0.5), self:face(), self.side, self.laneY or 0, math.floor(math.deg(self.ang) * 10 + 0.5),
             self.fleeX0 or 0, self.fleeY0 or 0, self.plateT and math.floor(self.plateT * 100 + 0.5) or -1, math.floor(self.plateX or 0), math.floor(self.plateY or 0),
             self.duel and 1 or 0, math.floor(math.max(0, self.swingT or 0) * 100), math.floor(math.max(0, self.shieldT or 0) * 100),
             p[1] or 0, p[2] or 0, p[3] or 0, p[4] or 0, p[5] or 0, self.litT > 0 and 1 or 0,
             math.floor(math.deg(self.gunA) + 0.5), self.plateK or 0, self:clock(self.galeT), self:clock(self.ventT), self:packRage() }
    if self.duel then
        out[26] = (self.dashN or 0) + (self.stormDue and 10 or 0) + (self.hard and 20 or 0)
        Barrage.pack(self, out)                                    -- (27 en adelante)
    end
    return out
end
function AR:netApplyExtra(a, b, f)
    if type(b[1]) ~= 'number' then return end
    self.laughT, self.facing, self.side = b[1] / 100, (b[2] == 1) and 1 or -1, (b[3] == 1) and 1 or -1
    self.laneY, self.ang, self.fleeX0, self.fleeY0 = b[4] ~= 0 and b[4] or nil, rad(b[5] / 10), b[6], b[7]
    self.plateT, self.plateX, self.plateY = b[8] >= 0 and b[8] / 100 or nil, b[9], b[10]
    self.duel, self.swingT, self.shieldT = b[11] == 1, (b[12] or 0) / 100, (b[13] or 0) / 100
    self.path = (b[18] or 0) ~= 0 and { b[14], b[15], b[16], b[17], b[18] } or nil
    self.litT = b[19] or 0                                        -- (el foco te tiene: la luz cambia de color)
    self.gunA, self.plateK = rad(b[20] or 0), b[21] or 0
    self.galeT, self.ventT = (b[22] or -1) >= 0 and b[22] / 100 or nil, (b[23] or -1) >= 0 and b[23] / 100 or nil
    self:applyRage(b[24], b[25])
    self.dashN, self.stormDue, self.hard = (b[26] or 0) % 10, (b[26] or 0) % 20 >= 10, (b[26] or 0) >= 20
    Barrage.apply(self, a, b, 27, f)
    if self.duel and self.state ~= 'p2_break' and self.ART == AR.ART then self:becomeDuelist() end
end

function AR:debugBoxes()
    local out = {}
    if self:isActive() then
        local kind = self:harmful() and 'hurt' or 'area'
        for _, b in ipairs(self:contactBoxes()) do out[#out + 1] = { x = b.x, y = b.y, w = b.w, h = b.h, kind = kind } end
        for _, o in ipairs(self.orbs or {}) do
            local n, X, Y, LIVE = Barrage.fill(o, self.orbT - o.t0)
            for i = 1, n do if LIVE[i] then out[#out + 1] = { x = X[i] - Barrage.R, y = Y[i] - Barrage.R, w = Barrage.R * 2, h = Barrage.R * 2, kind = 'hurt' } end end
        end
    end
    return out
end

local C = { T = T, A = A, S = S, Entity = Entity, Boss = Boss, Machine = Machine, imgs = imgs, clamp = clamp, toward = toward,
    PILOT_X = PILOT_X, PILOT_Y = PILOT_Y, CX = CX, CY = CY, FW = FW, FH = FH }
require('src/world/entities/types/bosses/armatoste_rage')(AR, C)
require('src/world/entities/types/bosses/armatoste_draw')(AR, C)
require('src/world/entities/types/bosses/armatoste_duel')(AR, C)

Boss.profile(AR, { volley_warn = true, charge_warn = true, nets_warn = true, flak_warn = true, chain_warn = true, swap_warn = true, raid_warn = true, last_warn = true, d_dash_warn = true, d_throw_warn = true, d_cross_warn = true,
                    d_spiral_warn = true, d_curtain_warn = true, d_storm_warn = true })

return {
    name = 'armatoste', label = 'Armatoste', category = 'Flappy', flappyOnly = true, pace = 'bossPace',
    description = 'Jefe FINAL de la campaña Flappy (solo niveles Flappy): el Monstruo Malvado en un montón de piezas de sus otras máquinas. '
               .. 'No para de moverse. Devuélvele su bomba: se le para el motor, y solo entonces le hace daño la ráfaga. A media vida se acaban las bombas: '
               .. 'cada arma que dispara se pone al rojo, y se la puede volar. Sin máquina, sigue él: un duelo con su paraguas y otra barra de vida.',
    class = AR,
    boss = { title = 'ARMATOSTE', phases = 2 },
    hide = Boss.HIDE,
    defaults = { points = 100 },
    props = Boss.props({ hp = T.HP, hpPerPlayer = T.HP_PER_PLAYER }, {}),
    summons = function(pl)
        local key, out = 'ar' .. pl.col .. ',' .. pl.row, {}
        for _ = 1, T.BALL_POOL do out[#out + 1] = { type = 'cannonball', col = pl.col, row = pl.row, summonKey = key } end
        for _ = 1, T.FLAK_POOL do out[#out + 1] = { type = 'flakshell', col = pl.col, row = pl.row, summonKey = key } end
        for _ = 1, T.CHARGE_POOL do out[#out + 1] = { type = 'flapcharge', col = pl.col, row = pl.row, summonKey = key } end
        for _ = 1, T.BOMB_POOL do out[#out + 1] = { type = 'glowbomb', col = pl.col, row = pl.row, summonKey = key } end
        for _ = 1, T.NET_POOL do out[#out + 1] = { type = 'netshot', col = pl.col, row = pl.row, summonKey = key } end
        for _ = 1, T.LOG_POOL do out[#out + 1] = { type = 'loglob', col = pl.col, row = pl.row, summonKey = key } end
        for _ = 1, T.JUNK_POOL do out[#out + 1] = { type = 'junklob', col = pl.col, row = pl.row, summonKey = key } end
        return out
    end,
    editor = { sprite = 'assets/images/bosses/armatoste/hull-Sheet.png', frameW = FW },
}
