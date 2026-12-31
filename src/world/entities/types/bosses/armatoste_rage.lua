-- src/world/entities/types/bosses/armatoste_rage.lua
-- PARTE de types/bosses/armatoste.lua: EL GIRO y LA SEGUNDA MITAD de la máquina (el usuario, 2026-12-30: «a partir de la mitad de vida, se cambie
-- completamente el modo en como se ataca al boss, que ya no lance bombas»; docs/bosses/armatoste.md § The second half).
--   'turn'      la bomba le estalla en las manos, el portabombas revienta, el motor arde, la mandíbula se abre y todas las armas salen al rojo.
--               Nadie sale herido. Dice sin palabras «se acabaron las bombas» y «dale a lo que brilla»
--   LAS ARMAS   1 cañón · 2 lanzarredes · 3 sierra · 4 boquilla · 5 foco · 6 el motor (solo en el último cartucho). Tras disparar, el arma se
--               RECALIENTA (T.HEAT s: `h1`…`h6`); solo entonces se le puede dar, y la máquina no se para. Cada una aguanta `wmax` unidades
--               (`u1`…`u6`; una carga = una): tocada queda rajada, a 0 salta en pedazos y su ataque se acaba. La vida sale de las unidades que quedan
--   LA FURIA    por armas voladas (`lost`): descansos más cortos y más deprisa; desde 2, siempre en pareja y las columnas de fuego de los escapes
--               ('vents'); con 4, LLUVIA DE CHATARRA ('raid_warn' → 'raid': cruza por arriba soltando trozos en columnas marcadas, con un hueco)
--   EL ÚLTIMO CARTUCHO   sin armas: rebota por la arena ('last_warn' → 'last', cada línea dibujada antes) soltando espirales de chatarra, y tras
--               BOUNCES rebotes se queda colgado, al rojo ('hang'): el último golpe
-- Los números de cada arma son campos simples (Seen los rebobina); por la red van en dos: packRage.
return function(AR, C)
local T, A, S, Entity, Boss, clamp, toward = C.T, C.A, C.S, C.Entity, C.Boss, C.clamp, C.toward
local TP = TILE_PX
local Seen = require 'src/world/systems/Seen'

AR.WEAPONS = { 'cannon', 'net', 'saw', 'nozzle', 'lamp', 'engine' }
local ENGINE = 6
local U, H = { 'u1', 'u2', 'u3', 'u4', 'u5', 'u6' }, { 'h1', 'h2', 'h3', 'h4', 'h5', 'h6' }
local USES = { volley_warn = 1, volley = 1, flak_warn = 1, flak = 1, nets_warn = 2, nets = 2, charge_warn = 3, charge = 3, chain_warn = 3, chain = 3, suck = 4, light = 5 }
local NEEDS = { volley = 1, flak = 1, nets = 2, charge = 3, chain = 3, suck = 4, light = 5 }
-- dónde se le da a cada una (px de arte: x, y, ancho, alto); la sierra, donde la lleve
local BOX = { { 12, 1, 27, 24 }, { 45, 2, 24, 21 }, nil, { -14, 35, 28, 24 }, { 35, 48, 22, 23 }, { 4, 7, 55, 40 } }

function AR:initRage()
    self.raging, self.wmax = false, 2
    for i = 1, 6 do self[U[i]], self[H[i]] = 2, -T.GRACE end          -- (frías del todo)
    self.bounces, self.spinA, self.spitT, self.boomN = 0, 0, 0, 0
end
function AR:has(i) return self[U[i]] > 0 end
-- 0 volada · 1 rajada · 2 entera
function AR:weaponState(i) return self[U[i]] <= 0 and 0 or self[U[i]] < self.wmax and 1 or 2 end
function AR:hot(i) return self[H[i]] > 0 and self[U[i]] > 0 end
function AR:lost() local n = 0; for i = 1, 5 do if self[U[i]] <= 0 then n = n + 1 end end return n end
function AR:fury() return self.raging and 1 + T.RAGE_SPD * self:lost() or 1 end
function AR:nextWeapon() for i = 1, ENGINE do if self[U[i]] > 0 then return i end end end

function AR:weaponBox(i)
    local b, x, y, w, h = BOX[i]
    if b then x, y, w, h = b[1], b[2], b[3], b[4]
    else
        local p = A.saw[self:sawPose()] or A.saw.folded
        x, y, w, h = p[1] - 12, p[2] - 12, 24, 24
    end
    local x0, y0 = self:at(self:face() < 0 and x or x + w, y)
    return { x = x0, y = y0, w = w * S, h = h * S }
end
function AR:weaponAt(i) local b = self:weaponBox(i); return b.x + b.w / 2, b.y + b.h / 2 end
-- Las cajas de las que están al rojo (nil = ninguna, o aún no es la segunda mitad)
function AR:hotBoxes()
    if not self.raging or self.duel or self.P2_HOLD[self.state] then return nil end
    local out
    for i = 1, ENGINE do if self:hot(i) then out = out or {}; out[#out + 1] = self:weaponBox(i) end end
    return out
end
-- (la flecha dorada, en cada una de ellas)
function AR:weakMarks()
    if self.duel or not self.raging then return Boss.weakMarks(self) end
    if not self:canHurt() then return {} end
    local out = {}
    for i = 1, ENGINE do
        if self:hot(i) then
            local b = self:weaponBox(i)
            if i == ENGINE then local x, y = self:at(A.engine[1], A.engine[2]); b = { x = x - 45, y = y - 45, w = 90, h = 90 } end
            out[#out + 1] = { b.x + b.w / 2, b.y, b.y + b.h, b.w / 2 }
        end
    end
    return out
end

-- ── El giro ───────────────────────────────────────────────────────────────────
function AR:toTurn()
    self:clearOver()
    self:clearMinions()
    self.laneY, self.path, self.inv, self.ghost, self.boomN, self.fired = nil, nil, 0, false, 0, 0
    self:enter('turn')
end
function AR:turnPose()
    local t = self.deadTimer
    return t < T.TURN_BANG and self.REST_POSE or t < T.TURN_BANG + 0.7 and 'dizzy' or 'angry'
end
function AR:updateTurn(dt, level, t)
    self.y = toward(self.y, self:midY(), 120 * dt)
    -- la bomba, en sus manos; después, las del portabombas y el motor
    local n = t < T.TURN_BANG and 0 or 1 + math.floor((t - T.TURN_BANG) / 0.16)
    while self.boomN < math.min(n, 6) do
        self.boomN = self.boomN + 1
        local k = self.boomN
        if k == 1 then
            Sound.play('bombBlast')
            Entity.emitFx('bomb_blast', self:at(C.PILOT_X - 2, C.PILOT_Y + 4))
            Entity.emitFx('shake_big', self.x, self.y)
        else
            Sound.play(k % 2 == 0 and 'bossExplode' or 'engineHit', 0.9 + k * 0.04)
            Entity.emitFx('boss_blast', self:at(k < 5 and 47 + k * 3 or A.engine[1], k < 5 and 53 or A.engine[2]))
        end
    end
    if t >= T.TURN_GLOW and self.fired == 0 then
        self.fired = 1
        Sound.play('weaponHot')
        Sound.play('sawRev', 0.8)
        Entity.emitFx('shake_small', self.x, self.y)
    end
    if t < T.TURN then return end
    -- cada arma, las mismas unidades: dos, y una más por cada dos jugadores de más
    self.raging, self.wmax = true, 2 + math.floor(math.max(0, (self.nFight or 1) - 1) / 2)
    for i = 1, 6 do self[U[i]], self[H[i]] = self.wmax, i < ENGINE and T.HEAT or -T.GRACE end
    self.hp, self.step, self.since, self.ph = self:rageHp(), 0, 0, 3
    self:toStand()
end

-- ── Las armas ─────────────────────────────────────────────────────────────────
function AR:rageHp()
    local n = 0
    for i = 1, 6 do n = n + self[U[i]] end
    return math.ceil(self:halfHp() * n / (6 * self.wmax))
end
function AR:heat(i, s)
    if not self:has(i) then return end
    self[H[i]] = s or T.HEAT
    Sound.play('weaponHot')
end
function AR:overheat(st) if USES[st] then self:heat(USES[st]) end end
function AR:stepRage(dt)
    for i = 1, ENGINE do if self[H[i]] > -T.GRACE then self[H[i]] = self[H[i]] - dt end end
    if self:lost() >= 2 then self:puffSmoke(dt * 0.6) end
end
-- El arma al rojo que toca la ráfaga (`burstAt`; sin ella, la primera). En línea, la que se acaba de enfriar aún cuenta un instante (GRACE): quien
-- disparó la veía al rojo
function AR:hotHit()
    local b, best, bd = self.burstAt, nil, T.REACH
    for i = 1, ENGINE do
        if self:has(i) and self[H[i]] > -T.GRACE and (self[H[i]] > 0 or b) then
            if not b then return i end
            local d = require('src/world/systems/Explosions').boxDist(b.x, b.y, self:weaponBox(i))
            if d <= bd then best, bd = i, d - 0.01 end
        end
    end
    return best
end
function AR:rageDamage(n, kind)
    if kind == 'racket' then                                       -- (una bala devuelta raja el cañón, o el arma que quede, cuando sea; el motor, sin rematarlo)
        local i = self:nextWeapon()
        if i == ENGINE and self[U[i]] <= 1 then self:clang() return false end
        return self:hitWeapon(i, 1)
    end
    -- (en línea, el arma que VEÍA al rojo quien disparó: cruzando a 480 px/s ya no está ahí)
    local i = kind == 'special' and (self.levelRef and Seen.now(self.levelRef, self, self.hotHit) or not self.levelRef and self:hotHit())
    if not i or not self:has(i) then self:clang() return false end
    return self:hitWeapon(i, n or 1)
end
function AR:hitWeapon(i, n)
    self[U[i]] = math.max(0, self[U[i]] - n)
    self.hp, self.inv, self.ghost = self:rageHp(), 0.5, false
    local x, y = self:weaponAt(i)
    if i == ENGINE then x, y = self:at(A.engine[1], A.engine[2]) end
    Entity.emitFx('boss_hit', x, y)
    require('src/world/systems/Noise').emit(self.x, self.y, require('src/world/systems/Noise').R.hit)
    if self:has(i) then
        Sound.play('bossHurt')
        Entity.emitFx('sparks', x, y)
        Entity.emitFx('shake_tick', self.x, self.y)
        return true
    end
    if i == ENGINE then
        Sound.play('bossHurt')
        self.hp, self.inv = 0, 0
        self:onFakeDefeat()
        return true
    end
    self:blowOff(i, x, y)
    return true
end
-- VOLADA: salta en pedazos, su ataque se corta y deja una carga
function AR:blowOff(i, x, y)
    self[H[i]] = -T.GRACE
    self:shed(i, x, y)
    Sound.play('weaponBlast')
    Sound.play('bossHurt')
    Entity.emitFx('boss_big_blast', x, y)
    Entity.emitFx('shake_big', self.x, self.y)
    self.laughT = 0
    local e = self.levelRef and self:freeMinion(self.levelRef, 'flapcharge')
    if e then
        local zx0, zx1, zy0, zy1 = self:zb()
        e:appearAt(clamp(x + self:face() * 150, zx0 + TP * 1.5, zx1 - TP * 1.5), clamp(y, zy0 + TP * 1.5, zy1 - TP * 3))
    end
    if USES[self.state] == i then
        -- (cruzando: acaba de cruzar sin ella)
        if self.state == 'charge' then self.state = 'swap' elseif self.state == 'charge_warn' then self.state = 'swap_warn'
        else self:toStand() end
    end
end

-- ── La baraja ─────────────────────────────────────────────────────────────────
-- (primera mitad: la de su fase; segunda: lo que aún puede hacer. Con 4 voladas, una lluvia de chatarra entre ataque y ataque)
function AR:deck()
    if not self.raging then return T.DECK[self:phase()] end
    local out, last = {}, nil
    for _, a in ipairs(T.DECK[3]) do
        if a ~= last and (not NEEDS[a] or self:has(NEEDS[a])) then
            out[#out + 1], last = a, a
            if self:lost() >= 4 then out[#out + 1], last = 'raid', nil end
        end
    end
    return out
end
-- La lluvia de chatarra: un trozo por columna, cuando pasa por encima; una columna, libre
function AR:startRaid(level, pa)
    local cols = self:dropColumns(pa, T.RAID_N)
    for _, x in ipairs(cols) do
        local e = self:freeMinion(level, 'junklob')
        if e then e:toss(x, self.y + 60, x, math.max(0, (x - self.x) * self:face()) / (T.RAID_SPD * self:fury())) end
    end
    Sound.play('logToss')
end

-- ── El último cartucho ────────────────────────────────────────────────────────
-- La línea de un rebote: de donde está, por donde estás tú, hasta el borde de su sitio (nunca demasiado corta)
function AR:aimLast(pa)
    local zx0, zx1, zy0 = self:zb()
    local B = T.LAST_BOX
    local x0, x1, y0, y1 = zx0 + B[1], zx1 - B[1], zy0 + B[2], zy0 + B[3]
    local dx, dy = (pa and pa.x or (x0 + x1) / 2) - self.x, (pa and pa.y or y0) - self.y
    local d = math.max(1, math.sqrt(dx * dx + dy * dy))
    dx, dy = dx / d, dy / d
    local k = 2000
    if dx > 0.01 then k = math.min(k, (x1 - self.x) / dx) elseif dx < -0.01 then k = math.min(k, (x0 - self.x) / dx) end
    if dy > 0.01 then k = math.min(k, (y1 - self.y) / dy) elseif dy < -0.01 then k = math.min(k, (y0 - self.y) / dy) end
    local tx, ty = self.x + dx * k, self.y + dy * k
    if k < T.LAST_MIN then                                             -- (pegado a ese borde: a la esquina de enfrente)
        tx = self.x > (x0 + x1) / 2 and x0 or x1
        ty = (pa and pa.y or 0) > (y0 + y1) / 2 and y1 or y0
    end
    self.path = { math.floor(self.x), math.floor(self.y), math.floor(tx), math.floor(ty), 1 }
    self.side = tx > self.x and -1 or 1                                -- (mira hacia donde va)
    self.facing = -self.side
end
function AR:toLast(pa)
    self:clearOver()
    self:enter('last_warn')
    self:aimLast(pa)
    Sound.play('sawRev', 0.7 + 0.1 * self.bounces)
end
-- Dos trozos opuestos, cada vez un poco más girados: una espiral
function AR:spit(level)
    self.spinA = self.spinA + T.SPIRAL_STEP
    for k = 0, 1 do
        local n = self:freeMinion(level, 'cannonball')
        if n then
            local a = self.spinA + k * math.pi
            n:appearAt(self.x, self.y)
            n:shoot(self.x + math.cos(a) * 100, self.y + math.sin(a) * 100, nil, nil, T.SPIRAL_SPD, T.SPIRAL_LIFE)
        end
    end
end

-- Los estados que solo existen aquí
function AR:updateRage(dt, level, t, pa)
    local st = self.state
    if st == 'raid_warn' then
        if t >= T.RAID_WARN then self:enter('raid'); self:startRaid(level, pa); Sound.play('gustBlow') end
    elseif st == 'raid' then
        local to = self:restX(-self.side)
        self.x = toward(self.x, to, T.RAID_SPD * self:fury() * dt)
        if self.x == to then self.side = -self.side; self:done(true) end
    elseif st == 'last_warn' then
        if t >= T.LAST_WARN[math.min(#T.LAST_WARN, self.bounces + 1)] then self:enter('last'); self.spitT = 0; Sound.play('gustBlow', 0.8) end
    elseif st == 'last' then
        local p = self.path
        local L = math.max(1, math.sqrt((p[3] - p[1]) ^ 2 + (p[4] - p[2]) ^ 2))
        local k = clamp(t * T.LAST_SPD / L, 0, 1)
        self.x, self.y = p[1] + (p[3] - p[1]) * k, p[2] + (p[4] - p[2]) * k
        self.spitT = self.spitT - dt
        if self.spitT <= 0 then self.spitT = T.SPIRAL_EVERY; self:spit(level) end
        if k >= 1 then
            self.bounces = self.bounces + 1
            Sound.play('quarryThud', 1.3)
            Entity.emitFx('sparks', self.x, self.y)
            Entity.emitFx('shake_small', self.x, self.y)
            if self.bounces < T.BOUNCES then self:toLast(pa)
            else
                self.bounces, self.path = 0, nil
                self:enter('hang')
                self:heat(ENGINE, T.HANG)
                Sound.play('engineHit')
            end
        end
    elseif st == 'hang' then
        self.y = toward(self.y, self:midY(), 60 * dt)
        self:puffSmoke(dt)
        if t >= T.HANG then Sound.play('engineStart'); self:toLast(pa) end
    end
end

-- ── Red: en qué estado está cada arma (base 3; -1 = aún no es la segunda mitad) y cuánto le queda al rojo (décimas, base 32) ──
function AR:packRage()
    if not self.raging then return -1, 0 end
    local a, b = 0, 0
    for i = 6, 1, -1 do
        a = a * 3 + self:weaponState(i)
        b = b * 32 + clamp(math.ceil(self[H[i]] * 10), 0, 31)
    end
    return a, b
end
function AR:applyRage(a, b)
    self.raging, self.wmax = (a or -1) >= 0, 2
    a, b = math.max(0, a or 0), b or 0
    for i = 1, 6 do
        self[U[i]], self[H[i]] = self.raging and a % 3 or 2, (b % 32) / 10
        a, b = math.floor(a / 3), math.floor(b / 32)
    end
end
end
