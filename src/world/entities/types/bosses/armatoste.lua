-- EL ARMATOSTE (The Contraption), jefe del Océano y FINAL de la campaña Flappy (docs/design/flappy-zone-6-ocean.md,
-- docs/bosses/armatoste.md): lo que quedó de las cinco máquinas de antes, atornillado, colgando del rotor del Redcóptero, con el Monstruo
-- Malvado a los mandos y la cantera de la isla fortaleza debajo. Solo niveles Flappy.
-- El diseño (10 líneas):
--   1. Vuela a un lado de la arena, subiendo y bajando; solo cruza al CARGAR. Debajo no hay mar: la cantera (mechanisms/quarry.lua).
--   2. LA VENTANA ('stalled'): una ronda de cada dos lanza UNA bomba luminosa. Devuelta (subiendo contra ella) se mete en el MOTOR, que brilla
--      del mismo color, y se le para el rotor: NO le quita vida (el usuario, 0.6.45: «que la bomba no haga daño, lo noquea»); cuelga, humea y
--      no hace nada unos 4 s. Solo entonces le hace daño la ráfaga, una vez.
--      Marcas: azul en el motor, dorada en la bomba cuando la tienes a mano.
--   3. Cada tercio de su vida es una FASE; al pasar, se le cae una plancha y enseña lo que había debajo.
--   4. SALVA ('volley_warn' → 'volley'): balas en abanico con un hueco (traps/cannonball.lua). La RAQUETA las devuelve: -1 cada una, cuando sea.
--   5. CARGA ('charge_warn' → 'charge'), con la sierra del Talapinos: su franja se ve antes; por arriba o por abajo, donde estés.
--   6. Fase 2, ASPIRA ('suck') con la boquilla del Chupaciénagas: tira de ti y, de detrás, vienen tablones.
--   7. Fase 3, LUZ ('light') del foco del Rompehielos: te sigue; si te tiene, dispara a donde estás. Y todo, algo más deprisa.
--      Y de sus otras máquinas (0.6.45): REDES del Redcóptero ('nets'), TRONCOS del Talapinos con marca y un hueco ('logs'; él sigue a lo
--      suyo mientras caen) y, desde la fase 2, el VENDAVAL del rotor ('gale'): empuja hacia abajo y lejos de él, con balas que trae el aire.
--   8. Contacto: -1 y empujón; parado, nada. Nunca se le pisa. `hp` 14 con un jugador (`bossHp` la escala).
--   9. Entrada: llega, se ríe, tira una bomba hacia arriba… y le cae en el motor. La lección entera.
--  10. Sin vida, la máquina cae a la cantera y EMPIEZA EL DUELO: el Monstruo Malvado en persona, con otra barra (armatoste_duel.lua).
--  11. DERROTA, en el duelo: abre el paraguas, se le da la vuelta y CAE A LA CANTERA. No muere.
-- Estados: dormant → intro → ready → stand → <ataque> → stand …; (bomba devuelta) → stalled → recover → stand;
--          (sin vida) → p2_break → p2_fall → p2_rise → d_idle → <d_…> → d_idle …; → dying_hold → fleeing → dead.
-- Lo que se dibuja sale de state + deadTimer + x, y + netPackExtra (`ang`, `laneY`, `gap`).
-- Arte: assets/images/bosses/armatoste/ (tools/art/bosses/make_armatoste.py, con sus anclas), ×6, mirando a la IZQUIERDA. Música: 'tuffi'; en el duelo, 'evil_duel_boss'.
local Entity  = require 'src/world/entities/base/Entity'
local Boss    = require 'src/world/entities/base/Boss'
local Machine = require 'src/world/entities/base/EvilMachine'
local EvilMonster = require 'src/world/entities/base/EvilMonster'

local AR = Entity.extend(Machine, {
    ATTACKS = { volley_warn = true, volley = true, charge_warn = true, charge = true, suck = true, light = true,
                nets_warn = true, nets = true, logs = true, gale = true, d_serve = true, d_dash_warn = true, d_dash = true, d_throw_warn = true, d_throw = true,
                d_spin = true, d_junk = true },
    OPENINGS = { stalled = true },
    debugColor = { 0.9, 0.5, 0.2 },
    hitbox = { outerW = 0.8, outerH = 0.8, innerW = 0.7, innerH = 0.7 },
})
AR.hurtSound  = 'bossHurt'
AR.wantsLevel = true

local TP, rad = TILE_PX, math.rad
-- ── Tuning: todos los números del diseño (ternas { fase 1, fase 2, fase 3 }; s y px) ──
local T = {
    HP = 14, HP_PER_PLAYER = 5,
    PHASE2_AT = 2 / 3, PHASE3_AT = 1 / 3,
    DECK = { { 'volley', 'logs', 'charge', 'nets' }, { 'suck', 'nets', 'gale', 'charge', 'logs', 'volley' },
             { 'light', 'logs', 'charge', 'gale', 'volley', 'suck', 'nets', 'charge' } },
    EDGE = 220, MID = 0.44, SWAY = 46, SWAY_T = 3.4, GLIDE = 260,
    HOLD = { 1.7, 1.4, 1.2 }, HOLD_FIRST = { 1.6, 2.2 },
    -- la bomba: una ronda de cada dos, al poco de pararse; en arco, a donde estás
    BOMB_AT = 0.45, BOMB_G = 760, BOMB_APEX = 2.2, NEAR = 170,
    STALL = { 4.4, 4.1, 3.9 }, STALL_INV = 0.35, AFTER_HIT = 0.9, DROP = 56, RECOVER = 0.7,
    -- la salva
    VOLLEY_WARN = 0.7, VOLLEYS = { 2, 2, 3 }, VOLLEY_GAP = 0.95, BALLS = 5, FAN = rad(15), BALL_SPD = { 330, 350, 370 },
    -- la carga
    CHARGE_WARN = 1.25, CHARGE_SPD = { 520, 560, 600 }, LANE_UP = 178, LANE_DOWN = 156, HIGH_Y = 190, LOW_Y = 500,
    -- aspirar
    SUCK_IN = 0.6, SUCK_T = { 0, 3.0, 3.2 }, PULL = 235, PULL_R = 1150, PLANKS = { 0, 3, 4 }, PLANK_SPD = 400,
    -- el foco
    LIGHT_ON = 0.5, LIGHT_T = 5.0, TRACK = rad(46), HALF = rad(8), SEE = rad(2.5), AIM = 0.55, SHOT_EVERY = 0.95, SHOT_SPD = 430,
    -- las redes, los troncos, el vendaval
    NETS_WARN = 0.6, NETS = { 2, 3, 3 }, NETS_GAP = 0.55, NET_SPD = 480, NET_SPREAD = 150,
    LOGS_AT = 0.35, LOGS_T = 0.8, LOGS = { 4, 5, 5 }, LANES = 7, LOG_DELAY = 0.3,
    GALE_IN = 0.7, GALE_T = 3.2, GALE_X = 120, GALE_Y = 135, GALE_BALLS = { 0, 3, 4 }, GALE_SPD = 430,
    -- EL DUELO (pares { con más de media vida, con media o menos })
    DHP = 9, DHP_PER_PLAYER = 3, P2_BREAK = 1.7, P2_FALL = 2.6, RISE_T = 1.3, P2_RISE = 3.2,
    D_EDGE = 180, D_SWAY = 95, D_SWAY_T = 2.6, D_GLIDE = 420, D_HOLD = { 0.9, 0.6 }, D_STALL = 3.6,
    D_DECK = { { 'serve', 'dash', 'spin', 'serve', 'throw', 'junk' }, { 'serve', 'throw', 'dash', 'dash', 'serve', 'junk', 'spin', 'dash' } },
    SERVE_AT = 0.5, RALLY = { 2, 3 }, RALLY_G = { 760, 1000, 1250 }, RALLY_APEX = { 2.1, 1.8, 1.6 },
    DASH_TRACK = 0.5, DASH_WARN = { 0.95, 0.8 }, DASH_SPD = { 820, 940 },
    THROW_WARN = 0.8, THROW_T = { 2.5, 2.1 }, THROW_BOW = 150, BROLLY_R = 74,
    SPIN_WARN = 0.7, RINGS = { 2, 3 }, RING_GAP = 0.85, RING = 9, RING_STEP = rad(17), RING_SPD = { 250, 280 },
    JUNK = { 5, 5 }, JUNK_DELAY = 0.22,
    HIT_CHARGE = { 1, 420, -420, 0.35, 0 }, HIT_BODY = { 1, 380, -300, 0.3, 0 },
    INTRO = 6.6, FLY_IN = 1.6, LAUGH_AT = 1.7, LAUGH_T = 1.0, TOSS_AT = 2.7, LAND_AT = 3.9, SHAKE_AT = 5.3, FIST_AT = 5.5,
    LAUGH_DEATH = 1.2, HURT_T = 0.2, ANGRY_T = 0.6,
    PUTT_EVERY = 0.42,
    FLEE_SPD = 0, GLIDE_DOWN = 70, FLIP_AT = 1.7, FALL_G = 1500,
    BALL_POOL = 27, BOMB_POOL = 3, NET_POOL = 6, LOG_POOL = 10, JUNK_POOL = 10,
}
AR.T = T
AR.introLength = T.INTRO

-- Medidas del arte (×6)
local S = 6
local FW, FH, CX, CY = 64, 56, 32, 30
local PILOT_X, PILOT_Y = 35, 8
local ENG_X, ENG_Y = 46, 33                               -- el motor (el centro de su ventana)
local GUN_X, GUN_Y = 1, 26                                -- la boca del cañón
local NOZ_X, NOZ_Y = 2, 37                                -- la de la boquilla
local LAMP_X, LAMP_Y = 33, 49
local SAW_X, SAW_Y = 17, 47
AR.ART = { cx = CX, cy = CY, s = S, h = FH }
AR.CABIN = { { 11, 23, 48, 21 }, { 28, 8, 18, 15 }, { 10, 40, 15, 14 } }        -- casco, puesto del piloto, sierra
AR.PARTS = { { -90, 60, -170, -380, 5 }, { 10, -110, 120, -460, -4 }, { 90, 40, 190, -300, 3 }, { -20, 90, -60, -240, -5 } }
AR.HURT_STATES = { dying_hold = true, stalled = true, p2_break = true }

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function toward(v, to, d) return v < to and math.min(to, v + d) or math.max(to, v - d) end

local imgs = {}
function AR.loadAssets()
    if imgs.hull then return end
    local D = 'armatoste'
    imgs.hull   = Machine.strip(D, 'hull-Sheet', FW)
    imgs.engine = Machine.strip(D, 'engine-Sheet', 15)
    imgs.rotor  = Machine.strip(D, 'rotor-Sheet', FW)
    imgs.saw    = Machine.strip(D, 'saw-Sheet', 17)
    imgs.lamp   = Machine.strip(D, 'lamp-Sheet', 11)
    imgs.parts  = Machine.strip(D, 'parts', AR.PART)
    imgs.pack   = Machine.strip(D, 'pack-Sheet', 29)
    imgs.brolly = Machine.strip(D, 'brolly-Sheet', 33)
    imgs.fall   = Machine.strip(D, 'pilot_fall-Sheet', 28)
    imgs.pilot  = Machine.strip('netcopter', 'pilot-Sheet', 9)
    imgs.spark  = Machine.strip('netcopter', 'spark-Sheet', 7)
    EvilMonster.loadAssets()
end
function AR.sizePx() return FW * S, FH * S end
-- Lo que suena mientras dura (src/audio/Voices.lua)
AR.voices = {
    charge_warn = { 'sawRev', fit = function() return T.CHARGE_WARN end },
    charge      = { 'sawLoop', loop = true, volume = 0.7 },
    nets_warn   = { 'cannonFuse', fit = function() return T.NETS_WARN end },
    gale        = { { 'windWarn', fit = function() return T.GALE_IN end, when = function(_, t) return t < T.GALE_IN end },
                    { 'windLoop', loop = true, when = function(_, t) return t >= T.GALE_IN end } },
    suck        = { { 'gustInhale', fit = function() return T.SUCK_IN end, when = function(_, t) return t < T.SUCK_IN end },
                    { 'suckLoop', loop = true, when = function(_, t) return t >= T.SUCK_IN end } },
}

function AR:initBoss()
    self.vx, self.vy, self.onGround, self.flying = 0, 0, false, true
    self.facing, self.side = -1, 1
    self.summonKey = 'ar' .. self.col .. ',' .. self.row
    self.holdT, self.step, self.ph = T.HOLD[1], 0, 1
    self.thrown, self.fired, self.gap = false, 0, 0
    self.ang, self.litT, self.shotT = 0, 0, 0
    self.puttT, self.laughT, self.swayT, self.smokeT = 0.2, 0, 0, 0
    self.laneY, self.stallEnd, self.stallY, self.plateT = nil, nil, nil, nil
    self.fleeX0, self.fleeY0 = nil, nil
    self.round = 0
    self.duel, self.path, self.rally, self.ball, self.shook = false, nil, 0, nil, nil
    self.swingT, self.shieldT = 0, 0
    self.CABIN, self.ART, self._cabin = nil, nil, nil
end

-- ── Fase ──────────────────────────────────────────────────────────────────────
function AR:phase()
    local m = self.hpMax or 0
    if m <= 0 then return 1 end
    return self.hp <= m * T.PHASE3_AT and 3 or self.hp <= m * T.PHASE2_AT and 2 or 1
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
function AR:hoverY() return self:midY() + math.sin(self.swayT * 2 * math.pi / T.SWAY_T) * T.SWAY end
function AR:setRest(side)
    self.side, self.facing = side, -side
    self.x, self.y = self:restX(side), self:midY()
end
function AR:respawnAvoidX()
    if self.state == 'charge' or self.state == 'charge_warn' then return self:restX(-self.side) end
    return self:restX(self.side)
end
function AR:targetBoxes() return self:contactBoxes() end
-- Un punto de su dibujo (px de arte) en el mundo
function AR:at(ax, ay) return self.x + self:face() * (CX - ax) * S, self.y + (ay - CY) * S end
function AR:aimPoint()
    if self.duel and self.state ~= 'p2_break' then return self.x, self.y end
    return self:at(ENG_X, ENG_Y)
end
function AR:weakPoint()
    if self.duel then return self.x, self.y - 14 * S end
    return self:at(ENG_X + 5, ENG_Y - 5)          -- (a un lado: la flecha no tapa la cara del piloto)
end

-- ── Golpes ────────────────────────────────────────────────────────────────────
function AR:hasWindow() return true end
function AR:canHurt() return Boss.canHurt(self) and self.state == 'stalled' end
function AR:stall()
    self:enter('stalled')
    self.stallEnd, self.stallY, self.laneY, self.path = self.duel and T.D_STALL or T.STALL[self:phase()], self.y, nil, nil
    self.inv = math.min(self.inv, T.STALL_INV)
    local x, y = self:aimPoint()
    Sound.play('engineHit')
    Entity.emitFx('boss_blast', x, y)
    Entity.emitFx('shake_small', self.x, self.y)
end
-- 'reflect' (su bomba) lo para, esté haciendo lo que esté haciendo, sin quitarle vida; 'racket' (una bala devuelta), 1 siempre; lo demás, solo parado
function AR:damage(n, kind)
    if not self:isActive() then return false end
    if self.duel then return self:duelDamage(n, kind) end
    if self.state ~= 'stalled' then
        if kind == 'reflect' then self:stall() return true end
        if kind == 'racket' then return Boss.damage(self, 1, kind) end
        self:clang()
        return false
    end
    if not Boss.damage(self, n, kind) then return false end
    if self.state == 'stalled' and kind == 'special' then self.stallEnd = math.min(self.stallEnd or math.huge, self.deadTimer + T.AFTER_HIT) end
    return true
end
-- La ráfaga: siempre se para en él (con o sin daño)
function AR:onSpecialHit(power, pa)
    if not self:isActive() then return false end
    self:damage(self:specialDamage(power, pa), 'special')
    return true
end
function AR:onBlastHit() end
function AR:onDamaged()
    Entity.emitFx('shake_tick', self.x, self.y)
    self:checkPlate()
end
-- Al cambiar de fase se le cae una plancha
function AR:checkPlate()
    if self.duel then return end
    local ph = self:phase()
    if ph <= self.ph then return end
    self.ph, self.step, self.plateT = ph, 0, 0
    self.plateX, self.plateY = self.x, self.y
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
    local b = self:flyingBomb()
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
    local mx, my = self:at(GUN_X, GUN_Y)
    local tx, ty = zx0, my
    if pa then tx, ty = pa.x, pa.y end
    local f = self:face()
    local a0 = clamp(math.atan2(ty - my, math.max(80, (tx - mx) * f)), rad(-32), rad(38))
    self.gap = math.random(2, T.BALLS - 1)
    for i = 1, T.BALLS do
        local n = i ~= self.gap and self:freeMinion(level, 'cannonball')
        if n then
            local a = a0 + (i - self.gap - (self.gap <= 3 and 1 or -1)) * T.FAN      -- (la de al lado del hueco va a donde estás: hay que moverse, poco)
            n:appearAt(mx, my)
            n:shoot(mx + math.cos(a) * f * 400, my + math.sin(a) * 400, zx0 - TP, zx1 + TP, T.BALL_SPD[self:phase()])
        end
    end
    Sound.play('cannonFire')
    Entity.emitFx('smoke', mx, my)
end
-- Un tablón, desde el otro lado, hacia la boquilla
function AR:throwPlank(level, pa)
    local n = self:freeMinion(level, 'cannonball')
    if not n then return end
    local zx0, zx1, zy0, zy1 = self:zb()
    local nx, ny = self:at(NOZ_X, NOZ_Y)
    local y = clamp((pa and pa.y or ny) + (math.random() - 0.5) * 160, zy0 + 60, zy1 - 90)
    n:appearAt(self:face() < 0 and zx0 + 20 or zx1 - 20, y)
    n:shoot(nx, ny, zx0 - TP, zx1 + TP, T.PLANK_SPD)
    n.plank = true
end
function AR:shootAt(level, o)
    local n = self:freeMinion(level, 'cannonball')
    if not n then return end
    local zx0, zx1 = self:zb()
    n:appearAt(self:at(LAMP_X, LAMP_Y))
    n:shoot(o.x, o.y, zx0 - TP, zx1 + TP, T.SHOT_SPD)
    Sound.play('cannonFire', 1.3)
end

-- Una red a la altura del jugador; en la fase 3, la última en abanico de tres
function AR:fireNet(level, pa, drifts)
    local zx0, zx1, zy0, zy1 = self:zb()
    local mx, my = self:at(GUN_X, GUN_Y)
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
-- Dónde cae lo que cae del cielo: `n` de las LANES columnas de la arena; una, encima del jugador; al lado de él, siempre un hueco
function AR:dropColumns(pa, n)
    local zx0, zx1 = self:zb()
    local lo, w = zx0 + TP * 1.6, (zx1 - zx0 - TP * 3.2) / (T.LANES - 1)
    local mine = clamp(math.floor(((pa and pa.x or (zx0 + zx1) / 2) - lo) / w + 0.5) + 1, 1, T.LANES)
    local gap = mine == 1 and 2 or mine == T.LANES and T.LANES - 1 or mine + (math.random(2) == 1 and 1 or -1)
    local rest, out = {}, { mine }
    for i = 1, T.LANES do if i ~= mine and i ~= gap then table.insert(rest, math.random(#rest + 1), i) end end
    for i = 1, math.min(n - 1, #rest) do out[#out + 1] = rest[i] end
    for i, c in ipairs(out) do out[i] = lo + (c - 1) * w end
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
    if self.state == 'gale' and self.deadTimer >= T.GALE_IN then return self:face() * T.GALE_X, T.GALE_Y end
    if self.state ~= 'suck' or self.deadTimer < T.SUCK_IN then return nil end
    local mx, my = self:at(NOZ_X, NOZ_Y)
    return require('src/world/systems/Pull').mouth(x, y, mx, my, self:face(), T.PULL, T.PULL_R, 1)
end

-- ── EL FOCO ───────────────────────────────────────────────────────────────────
-- El ángulo con que vería (x, y): 0 = hacia delante, + = hacia abajo
function AR:angleTo(x, y)
    local lx, ly = self:at(LAMP_X, LAMP_Y)
    return math.atan2(y - ly, (x - lx) * self:face())
end
function AR:shining() return self.state == 'light' and self.deadTimer >= T.LIGHT_ON end

-- ── Pelea ─────────────────────────────────────────────────────────────────────
function AR:toStand()
    self:enter('stand')
    self.round = (self.round or 0) + 1
    self.facing, self.laneY, self.thrown = -self.side, nil, self.round % 2 == 0
    self.holdT = T.HOLD[self:phase()]
end
function AR:nextAttack(pa)
    local deck = T.DECK[self:phase()]
    self.step = self.step % #deck + 1
    local a = deck[self.step]
    if a == 'volley' then self.fired = 0; self:enter('volley_warn'); Sound.play('cannonAim')
    elseif a == 'charge' then
        local _, _, zy0, zy1 = self:zb()
        self.laneY = zy0 + ((pa and pa.y or 0) > (zy0 + zy1) / 2 and T.LOW_Y or T.HIGH_Y)
        self:enter('charge_warn')
    elseif a == 'nets' then self.fired = 0; self:enter('nets_warn')
    elseif a == 'logs' then self.fired = 0; self:enter('logs')
    elseif a == 'gale' then self.fired = 0; self:enter('gale')
    elseif a == 'suck' then self.fired = 0; self:enter('suck')
    else self.ang, self.litT, self.shotT = rad(30), 0, 0.3; self:enter('light'); Sound.play('lampOn') end
end
function AR:onFightStart(n)
    self.side, self.facing, self.step, self.ph, self.nFight, self.round = 1, -1, 0, 1, n, 0
    self:toStand()
end
function AR:rollStart(r)
    self.step = r(0, 1) < 0.5 and 1 or 0
    self.holdT = r(T.HOLD_FIRST[1], T.HOLD_FIRST[2])
end

function AR:harmful() return self:isActive() and (self.inv <= 0 or not self.duel) and self.state ~= 'stalled' and self.state ~= 'recover' end
function AR:strikeFor(pa)
    if self.state == 'd_throw' then                                    -- (el paraguas lanzado: también con él intocable)
        local bx, by = self:brollyAt(self:throwK())
        if (pa.x - bx) ^ 2 + (pa.y + 10 - by) ^ 2 < T.BROLLY_R ^ 2 then return T.HIT_BODY, pa.x < bx and -1 or 1, 'body' end
    end
    if not self:harmful() or not self:boxTouched(pa:getInnerBounds()) then return nil end
    if self.state == 'charge' or self.state == 'd_dash' then return T.HIT_CHARGE, self:face(), 'body' end
    return T.HIT_BODY, pa.x < self.x and -1 or 1, 'body'
end
function AR:puffSmoke(dt)
    self.smokeT = self.smokeT - dt
    if self.smokeT <= 0 then
        self.smokeT = 0.28
        local x, y = self:aimPoint()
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
    if not self:isActive() then return end
    local ph, pa = self:phase(), self:nearestPlayer(level)
    if st ~= 'stalled' and st ~= 'recover' then
        self.puttT = self.puttT - dt
        if self.puttT <= 0 then self.puttT = T.PUTT_EVERY; Sound.play('motorPutt') end
    end
    -- su altura: se mece (menos en la carga y parado); vuelve a ella sin saltos
    if st == 'stalled' then
        self.y = toward(self.y, (self.stallY or self.y) + T.DROP, 160 * dt)
        self:puffSmoke(dt)
    elseif st == 'charge_warn' then self.y = toward(self.y, self.laneY or self.y, 330 * dt)
    elseif st ~= 'charge' then
        self.swayT = self.swayT + dt
        self.y = toward(self.y, self:hoverY(), T.GLIDE * dt)
    end

    if st == 'stand' then
        self.x = toward(self.x, self:restX(self.side), T.GLIDE * dt)
        if not self.thrown and t >= T.BOMB_AT then self.thrown = true; self:throwBomb(level, pa) end
        if t >= self.holdT and self:mayAttack(level) then self:nextAttack(pa) end
    elseif st == 'volley_warn' then
        if t >= T.VOLLEY_WARN then self:enter('volley') end
    elseif st == 'volley' then
        if self.fired < T.VOLLEYS[ph] and t >= self.fired * T.VOLLEY_GAP then self.fired = self.fired + 1; self:fireVolley(level, pa) end
        if t >= T.VOLLEYS[ph] * T.VOLLEY_GAP then self:toStand() end
    elseif st == 'charge_warn' then
        if t >= T.CHARGE_WARN then self:enter('charge') end
    elseif st == 'charge' then
        self.x = toward(self.x, self:restX(-self.side), T.CHARGE_SPD[ph] * dt)
        if self.x == self:restX(-self.side) then self.side = -self.side; self:toStand() end
    elseif st == 'nets_warn' then
        if t >= T.NETS_WARN then self:enter('nets') end
    elseif st == 'nets' then
        local n = T.NETS[ph]
        if self.fired < n and t >= self.fired * T.NETS_GAP then
            self.fired = self.fired + 1
            self:fireNet(level, pa, (ph == 3 and self.fired == n) and { -T.NET_SPREAD, 0, T.NET_SPREAD } or { 0 })
        end
        if t >= n * T.NETS_GAP + 0.2 then self:toStand() end
    elseif st == 'logs' then
        if self.fired == 0 and t >= T.LOGS_AT then self.fired = 1; self:tossLogs(level, pa) end
        if t >= T.LOGS_T then self:toStand() end
    elseif st == 'gale' then
        local n = T.GALE_BALLS[ph]
        if self.fired < n and t >= T.GALE_IN + 0.3 + self.fired * (T.GALE_T - 0.9) / n then self.fired = self.fired + 1; self:galeBall(level, pa) end
        if t >= T.GALE_IN + T.GALE_T then self:toStand() end
    elseif st == 'suck' then
        local n = T.PLANKS[ph]
        if self.fired < n and t >= T.SUCK_IN + 0.35 + self.fired * (T.SUCK_T[ph] - 1.0) / n then self.fired = self.fired + 1; self:throwPlank(level, pa) end
        if t >= T.SUCK_IN + T.SUCK_T[ph] then self:toStand() end
    elseif st == 'light' then
        if pa then self.ang = toward(self.ang, clamp(self:angleTo(pa.x, pa.y), rad(-70), rad(75)), T.TRACK * dt) end
        self.shotT = self.shotT - dt
        if pa and self:shining() and math.abs(self:angleTo(pa.x, pa.y) - self.ang) < T.HALF + T.SEE then
            self.litT = self.litT + dt
            if self.litT >= T.AIM and self.shotT <= 0 then self.shotT = T.SHOT_EVERY; self:shootAt(level, pa) end
        else self.litT = 0 end
        if t >= T.LIGHT_T then self:toStand() end
    elseif st == 'stalled' then
        if t >= (self.stallEnd or 0) then self:enter('recover'); Sound.play('engineStart') end
    elseif st == 'recover' then
        if t >= T.RECOVER then self:toStand() end
    end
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
    if self.state == 'p2_rise' then return self.deadTimer >= T.RISE_T and 'angry' or self.REST_POSE end
    return Machine.pilotPose(self)
end

-- ── Derrota: se desarma y él cae a la cantera ─────────────────────────────────
function AR:clearMinions()
    for _, e in ipairs(self.levelRef and self:minions(self.levelRef) or {}) do
        if e.alive and e.def.name == 'cannonball' and e.state == 'fly' then e:splat()
        elseif e.alive and e.def.name == 'netshot' and e.state == 'fly' then e:snag()
        elseif e.alive and e.spend and (e.state == 'falling' or e.state == 'returning' or e.state == 'up' or e.state == 'warn' or e.state == 'fall') then e:spend() end
    end
end
function AR:onDefeat()
    self.laneY, self.path = nil, nil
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
function AR:netPackExtra()
    local p = self.path or {}
    return { math.floor((self.laughT or 0) * 100 + 0.5), self:face(), self.side, self.laneY or 0, math.floor(math.deg(self.ang) * 10 + 0.5),
             self.fleeX0 or 0, self.fleeY0 or 0, self.plateT and math.floor(self.plateT * 100 + 0.5) or -1, math.floor(self.plateX or 0), math.floor(self.plateY or 0),
             self.duel and 1 or 0, math.floor(math.max(0, self.swingT or 0) * 100), math.floor(math.max(0, self.shieldT or 0) * 100),
             p[1] or 0, p[2] or 0, p[3] or 0, p[4] or 0, p[5] or 0, self.litT > 0 and 1 or 0 }
end
function AR:netApplyExtra(a, b, f)
    if type(b[1]) ~= 'number' then return end
    self.laughT, self.facing, self.side = b[1] / 100, (b[2] == 1) and 1 or -1, (b[3] == 1) and 1 or -1
    self.laneY, self.ang, self.fleeX0, self.fleeY0 = b[4] ~= 0 and b[4] or nil, rad(b[5] / 10), b[6], b[7]
    self.plateT, self.plateX, self.plateY = b[8] >= 0 and b[8] / 100 or nil, b[9], b[10]
    self.duel, self.swingT, self.shieldT = b[11] == 1, (b[12] or 0) / 100, (b[13] or 0) / 100
    self.path = (b[18] or 0) ~= 0 and { b[14], b[15], b[16], b[17], b[18] } or nil
    self.litT = b[19] or 0                                        -- (el foco te tiene: la luz cambia de color)
    if self.duel and self.state ~= 'p2_break' and self.CABIN == AR.CABIN then self:becomeDuelist() end
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
-- La franja de la carga: de su altura (rotor y sierra incluidos) de lado a lado
function AR:drawLane(camX, camY)
    if self.state ~= 'charge_warn' or not self.laneY then return end
    local zx0, zx1 = self:zb()
    local f, now = self:face(), love.timer.getTime()
    local ax, bx = math.floor((f < 0 and zx0 or self.x) - camX), math.floor((f < 0 and self.x or zx1) - camX)
    local y0, y1 = math.floor(self.laneY - T.LANE_UP - camY), math.floor(self.laneY + T.LANE_DOWN - camY)
    love.graphics.setColor(1, 0.35, 0.2, 0.12 + 0.07 * (math.floor(now * 6) % 2))
    love.graphics.rectangle('fill', ax, y0, bx - ax, y1 - y0)
    local run = math.floor(now * 160) % 32
    for _, y in ipairs({ y0, y1 }) do
        for d = run, bx - ax, 32 do
            local x = f < 0 and bx - d or ax + d
            love.graphics.setColor(0.17, 0.09, 0.07, 1)
            love.graphics.rectangle('fill', x - 2, y - 4, 20, 8)
            love.graphics.setColor(1, 0.48, 0.16, 1)
            love.graphics.rectangle('fill', x, y - 2, 16, 4)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end
-- El haz: columnas de 8 px desde la lente
function AR:drawBeam(camX, camY)
    if not self:shining() then return end
    local lx, ly = self:at(LAMP_X, LAMP_Y)
    local f, zx0, zx1 = self:face(), self:zb()
    local reach = f < 0 and lx - zx0 or zx1 - lx
    local t0, t1 = math.tan(math.max(rad(-85), self.ang - T.HALF)), math.tan(math.min(rad(85), self.ang + T.HALF))
    local hot = self.litT > 0
    for d = 40, reach, 8 do
        local y0, y1 = math.max(0, math.floor((ly + d * t0 - camY) / 4) * 4), math.min(WINDOW_H, math.floor((ly + d * t1 - camY) / 4) * 4)
        if y1 > y0 then
            local x, m = math.floor(lx + f * d - camX) - (f < 0 and 8 or 0), math.floor((y1 - y0) / 16) * 4
            love.graphics.setColor(1, hot and 0.62 or 0.9, hot and 0.4 or 0.6, 0.22)
            love.graphics.rectangle('fill', x, y0, 8, y1 - y0)
            love.graphics.rectangle('fill', x, y0 + m, 8, y1 - y0 - m * 2)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end
-- El aire que entra en la boquilla
function AR:drawSuck(camX, camY)
    if self.state ~= 'suck' then return end
    local nx, ny = self:at(NOZ_X, NOZ_Y)
    local f, now = self:face(), love.timer.getTime()
    local a = math.min(1, self.deadTimer / T.SUCK_IN)
    for i = 0, 17 do
        local k = 1 - (now * 1.3 + i * 0.618) % 1
        local d, o = 40 + k * 700, ((i * 37) % 17 - 8) / 8
        local w = 16 + math.floor(k * 8) * 8
        love.graphics.setColor(1, 1, 1, 0.65 * a * (1 - k * 0.6))
        love.graphics.rectangle('fill', math.floor((nx + f * d - camX) / 4) * 4, math.floor((ny + o * (24 + k * 260) - camY) / 4) * 4, w, 4)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- El vendaval: rachas en diagonal, desde el rotor hacia abajo y lejos de él
function AR:drawGale(camX, camY)
    if self.state ~= 'gale' then return end
    local zx0, zx1, zy0, zy1 = self:zb()
    local f, now = self:face(), love.timer.getTime()
    local a = math.min(1, self.deadTimer / T.GALE_IN)
    local w, h = zx1 - zx0, zy1 - zy0
    for i = 0, 33 do
        local k = (now * (0.75 + (i % 5) * 0.07) + i * 0.618) % 1
        local u = ((i * 53) % 97) / 97
        local x, y = (f < 0 and zx1 or zx0) + f * (u * 1.2 - 0.2 + k * 0.35) * w, zy0 + k * h * 1.05
        local n = 3 + i % 3
        local big = i % 3 == 0
        love.graphics.setColor(1, 1, 1, (big and 0.9 or 0.65) * a * math.sin(k * math.pi))
        for j = 0, n + (big and 3 or 0) do love.graphics.rectangle('fill', math.floor((x + f * j * 8 - camX) / 4) * 4, math.floor((y + j * 12 - camY) / 4) * 4, 8, 12) end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

function AR:drawMachine(x, y, now)
    local st, t, ph = self.state, self.deadTimer or 0, self:phase()
    local broken = self:broken()
    if st == 'dying_hold' or st == 'p2_break' then x = x + math.floor((math.random() * 2 - 1) * 4)
    elseif st == 'recover' or (st == 'intro' and t >= T.SHAKE_AT and t < T.FIST_AT + 0.3) then x = x + ((math.floor(now * 24) % 2 == 0) and 6 or -6)
    elseif st == 'charge_warn' or st == 'volley_warn' or st == 'nets_warn' then x = x + ((math.floor(now * 30) % 2 == 0) and 2 or -2) end
    local ox, oy = x - CX * S, y - CY * S
    local a = self:ghostAlpha()
    if self:face() > 0 then love.graphics.push(); love.graphics.translate(x, 0); love.graphics.scale(-1, 1); love.graphics.translate(-x, 0) end
    love.graphics.setColor(1, 1, 1, a)
    -- la sierra, detrás del casco; gira deprisa al ir a cargar
    local fast = st == 'charge_warn' or st == 'charge'
    local sf = broken and 1 or math.floor(now * (fast and 24 or 8)) % 2 + 1
    love.graphics.draw(imgs.saw.image, imgs.saw.quads[sf], ox + (SAW_X - 8) * S, oy + (SAW_Y - 8) * S, 0, S, S)
    self:drawPilotAt(ox + PILOT_X * S, oy + PILOT_Y * S, S, function(px, py)
        love.graphics.draw(imgs.pilot.image, imgs.pilot.quads[broken and 1 or math.floor(now * 6) % 2 + 1], px, py, 0, S, S)
    end)
    if self:flashRed() then love.graphics.setColor(1, 0.3, 0.3, a) end
    love.graphics.draw(imgs.hull.image, imgs.hull.quads[ph], ox, oy, 0, S, S)
    love.graphics.draw(imgs.rotor.image, imgs.rotor.quads[broken and 1 or math.floor(now * (st == 'gale' and 30 or 18)) % 3 + 2], ox, oy, 0, S, S)
    love.graphics.setColor(1, 1, 1, a)
    local ef = broken and 3 or math.floor(now * 5) % 2 + 1
    love.graphics.draw(imgs.engine.image, imgs.engine.quads[ef], ox + (ENG_X - 7) * S, oy + (ENG_Y - 7) * S, 0, S, S)
    if ph == 3 then love.graphics.draw(imgs.lamp.image, imgs.lamp.quads[self:shining() and 2 or 1], ox + (LAMP_X - 5) * S, oy + (LAMP_Y - 5) * S, 0, S, S) end
    if st == 'volley_warn' or st == 'nets_warn' then   -- la mecha (para las redes, clara)
        local on = math.floor(now * 14) % 2 == 0
        love.graphics.setColor(1, on and 0.9 or 0.45, on and 0.5 or 0.15, 1)
        if st == 'nets_warn' then love.graphics.setColor(on and 1 or 0.7, on and 1 or 0.66, on and 0.92 or 0.5, 1) end
        love.graphics.rectangle('fill', ox + (GUN_X - 1) * S, oy + (GUN_Y - 2) * S, 2 * S, 4 * S)
        love.graphics.setColor(1, 1, 1, 1)
    end
    if self:face() > 0 then love.graphics.pop() end
    love.graphics.setColor(1, 1, 1, 1)
end

function AR:render(camX, camY)
    local st = self.state
    if st == 'dormant' and not EDITOR_VIEW then return end
    local now = love.timer.getTime()
    local x, y = math.floor(self.x - camX), math.floor(self.y - camY)
    love.graphics.setColor(1, 1, 1, 1)
    if st == 'fleeing' or st == 'dead' then
        self:drawFallingParts(imgs.parts, camX, camY)
        local f = self.deadTimer < T.FLIP_AT and 1 or math.floor(now * 8) % 2 + 2
        love.graphics.draw(imgs.fall.image, imgs.fall.quads[f], x - 14 * S, y - 22 * S, 0, S, S)
        return
    end
    if self:renderDuel(camX, camY, x, y, now) then return end
    self:drawLane(camX, camY)
    self:drawGale(camX, camY)
    self:drawBeam(camX, camY)
    self:drawSuck(camX, camY)
    self:drawMachine(x, y, now)
    -- la plancha que se le acaba de caer
    if self.plateT and self.plateT < 2 and self.plateX then
        local pt = self.plateT
        love.graphics.draw(imgs.parts.image, imgs.parts.quads[self:phase() == 3 and 4 or 1], math.floor(self.plateX - 60 * pt * -self:face() - camX),
            math.floor(self.plateY + 40 - 260 * pt + self.PART_G * pt * pt / 2 - camY), math.floor(pt * 8) * math.pi / 2, S, S, 8, 8)
    end
    local a = self:hitAge()
    if a and a < 0.24 then
        love.graphics.draw(imgs.spark.image, imgs.spark.quads[math.min(3, math.floor(a / 0.08) + 1)], x, y - 30, 0, S, S, 3.5, 3.5)
    end
end

function AR:debugBoxes()
    local out = {}
    if self:isActive() then
        local kind = self:harmful() and 'hurt' or 'area'
        for _, b in ipairs(self:contactBoxes()) do out[#out + 1] = { x = b.x, y = b.y, w = b.w, h = b.h, kind = kind } end
    end
    return out
end

require('src/world/entities/types/bosses/armatoste_duel')(AR, { T = T, Entity = Entity, Boss = Boss, Machine = Machine, imgs = imgs, clamp = clamp, toward = toward,
    PILOT_X = PILOT_X, PILOT_Y = PILOT_Y, CX = CX, CY = CY })

Boss.profile(AR, { volley_warn = true, charge_warn = true, nets_warn = true, d_dash_warn = true, d_throw_warn = true })

return {
    name = 'armatoste', label = 'Armatoste', category = 'Flappy', flappyOnly = true, pace = 'bossPace',
    description = 'Jefe FINAL de la campaña Flappy (solo niveles Flappy): el Monstruo Malvado en un montón de piezas de sus otras máquinas. '
               .. 'Dispara en abanico y redes, lanza troncos, carga con una sierra, aspira, sopla y te busca con un foco. Devuélvele su bomba: se le para '
               .. 'el motor, y solo entonces le hace daño la ráfaga. Sin máquina, sigue él: un duelo con su paraguas y otra barra de vida.',
    class = AR,
    boss = { title = 'ARMATOSTE' },
    hide = Boss.HIDE,
    defaults = { points = 100 },
    props = Boss.props({ hp = T.HP, hpPerPlayer = T.HP_PER_PLAYER }, {}),
    summons = function(pl)
        local key, out = 'ar' .. pl.col .. ',' .. pl.row, {}
        for _ = 1, T.BALL_POOL do out[#out + 1] = { type = 'cannonball', col = pl.col, row = pl.row, summonKey = key } end
        for _ = 1, T.BOMB_POOL do out[#out + 1] = { type = 'glowbomb', col = pl.col, row = pl.row, summonKey = key } end
        for _ = 1, T.NET_POOL do out[#out + 1] = { type = 'netshot', col = pl.col, row = pl.row, summonKey = key } end
        for _ = 1, T.LOG_POOL do out[#out + 1] = { type = 'loglob', col = pl.col, row = pl.row, summonKey = key } end
        for _ = 1, T.JUNK_POOL do out[#out + 1] = { type = 'junklob', col = pl.col, row = pl.row, summonKey = key } end
        return out
    end,
    editor = { sprite = 'assets/images/bosses/armatoste/hull-Sheet.png', frameW = FW },
}
