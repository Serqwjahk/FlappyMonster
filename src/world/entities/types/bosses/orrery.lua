-- Jefe EL PLANETARIO (types/bosses/orrery.lua; docs/bosses/orrery.md): el guardián de El Santuario del Compás desde
-- 2026-12-19 (C2 de docs/design/boss-balance-2026-12-r2.md; el usuario sobre el Gólem Metrónomo: «cambiarlo por un jefe
-- completamente diferente, quizá manteniendo algunas cosas pero mejor balanceadas»). Un mecanismo de estrellas: un
-- NÚCLEO de latón y cristal colgado en lo alto de la arena y PLANETAS que giran a su alrededor al compás de la música
-- (el reloj de compás, src/world/systems/BeatClock.lua: todo lo que se ve sale de él, igual en un jugador, el servidor
-- y el cliente).
--   1. LOS PLANETAS: un anillo grande de planetas de PIEDRA (se montan: plataformas que giran — cuerpos que se mueven,
--      `bodyParts` —; llevan arriba, hasta la altura del núcleo) que cambia de tamaño en cada frase (la órbita nueva
--      parpadea los dos últimos pulsos de antes); desde la fase 2, un anillo pequeño al revés con planetas ASCUA (queman:
--      1). Por abajo pasan cerca del suelo: se saltan o se montan.
--   2. EL NÚCLEO, en ciclos de dos frases (16 pulsos) desde el primer cambio de frase de la pelea:
--        pulsos 0-3  campanadas: deja caer NOTAS de cristal donde pisas (1; una diana avisa; fase 3, dos);
--        pulsos 4-7  AVISO: las juntas de sus pétalos se encienden (va a abrirse);
--        pulsos 8-…  ABIERTO (`OPEN_BEATS` por dificultad: Fácil 6 … Xtra 3): la lente al descubierto — su OCASIÓN:
--                    pisotón 1, ground pound 2, un golpe por ocasión; se llega montando un planeta;
--        el resto    cerrado: arriba tiene PINCHOS (pinchan como los del suelo, según la dificultad): esperar encima
--                    no vale.
--      Desde la fase 2, uno de cada dos ciclos acaba con EL GOLPE (lo que queda del Gólem): pulsos 12-15 una diana bajo
--      el jugador; en el pulso 0 — cuando cambian los Bloques Beep — cae sobre esa superficie (aplasta: 2) y suelta dos
--      ondas (1; se saltan); vuelve a su sitio en dos pulsos.
-- Fases por vida (2/3, 1/3). Entrada: baja del techo a su sitio y se enciende. Muerte: la genérica de Boss.
-- Arte: tools/art/bosses/make_orrery.py (assets/images/bosses/orrery/); las notas y las ondas, las del Gólem; los
-- sonidos, los del Gólem (golem*).
local Entity    = require 'src/world/entities/base/Entity'
local Boss      = require 'src/world/entities/base/Boss'
local BeatClock = require 'src/world/systems/BeatClock'
local BossWaves = require 'src/world/entities/base/BossWaves'
local BossFx    = require 'src/fx/BossFx'

local T  = TILE_PX
local S  = 6                                  -- escala del arte
local CW, CH = 24, 30                         -- el núcleo (arte)
local COX, COY = 12, 18.5                     -- (el centro de la bola en el arte)
local PR = 38                                 -- radio de un planeta (px)

local O = Entity.extend(Boss, {
    ATTACKS  = { slam_wind = true, slam = true },
    OPENINGS = { open = true },
    debugColor = { 0.9, 0.75, 0.4 },
    hitbox = { outerW = 21 / CW, outerH = 21 / CH, innerW = 18 / CW, innerH = 18 / CH },
})
O.hurtSound   = 'golemHurt'
O.introLength = 3.4
O.wantsLevel  = true

local CYCLE      = 16                         -- pulsos por ciclo del núcleo (dos frases)
local OPEN_AT    = 8
local OPEN_BEATS = { easy = 6, normal = 5, hard = 4, extreme = 4, xtra = 3 }
local NOTE_FLY   = 1.5                        -- pulsos que tarda en caer una nota
local NOTE_N     = { 1, 1, 2 }
local NOTE_BOX   = 40
local REV        = 48                         -- pulsos por vuelta del anillo grande (~175 px/s: se monta); el pequeño, 24 al revés
local REV_B      = 24
local SLIDE      = 2                          -- pulsos que tarda el anillo grande en cambiar de tamaño
local ROCKS      = 3
local EMBERS     = { 0, 1, 2 }                -- planetas ascua en el anillo pequeño, por fase
local SLAM_G     = 5200
local RISE_BEATS = 2
local SPIKE_H    = 34                         -- px de los pinchos de arriba (cerrado)
local WAVES = { spd = 430, life = 1.7, w = 40, h = 34, hit = { 1, 300, -440, 0.15, 0 } }
local HIT_SLAM = { 2, 520, -480, 0.3, 0 }
local HIT_NOTE = { 1, 260, -360, 0.15, 0 }
local HIT_EMBER = { 1, 420, -420, 0.2, 0 }
O.CYCLE, O.OPEN_AT, O.OPEN_BEATS, O.NOTE_FLY = CYCLE, OPEN_AT, OPEN_BEATS, NOTE_FLY

local imgs = {}
local function img(n)
    if not imgs[n] then
        imgs[n] = love.graphics.newImage('assets/images/bosses/orrery/' .. n .. '.png')
        imgs[n]:setFilter('nearest', 'nearest')
    end
    return imgs[n]
end
local golemImgs = {}
local function gimg(n)                        -- (la nota y la onda, las del Gólem)
    if not golemImgs[n] then
        golemImgs[n] = love.graphics.newImage('assets/images/bosses/metrogolem/' .. n .. '.png')
        golemImgs[n]:setFilter('nearest', 'nearest')
    end
    return golemImgs[n]
end
function O.loadAssets() end
function O.sizePx() return CW * S, CH * S end
-- La carga acaba al abrirse (src/audio/Voices.lua): del pulso 4 al OPEN_AT
O.voices = { open_wind = { 'golemWind', pitch = 0.8, fit = function(self)
    return (OPEN_AT - 4) * ((self.levelRef and self.levelRef.beat and self.levelRef.beat.period) or 4) / BeatClock.BEATS
end } }
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function overlap(a, b) return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h end

-- ── El sitio: el núcleo sobre lo primero sólido bajo el centro de la zona; las órbitas, entre él y el suelo ─────────
local function solidAt(level, x, y) return level and level:collisionAt(x, y, true) ~= nil end
-- (se pisa: sólido, traspasable o un Bloque Beep / ON-OFF esté como esté — en el Santuario el suelo son Bloques Beep sobre
--  un foso de pinchos: el suelo es el de los bloques, no el del foso; como el Gólem)
local function landable(level, c, r)
    local d = level:getDef(c, r)
    return d.collision == 'solid' or d.collision == 'oneway' or d.switchBlock ~= nil
end
-- (para medir el hueco: cualquier cosa que no sea aire — los pinchos del foso también —)
local function filled(level, c, r)
    return landable(level, c, r) or (level.getRaw and (level:getRaw(c, r) or 0) ~= 0)    -- (los pinchos son subtiles)
end
function O:layout(level)
    if self.lay then return self.lay end
    level = level or self.levelRef
    if not level then                                     -- (sin nivel — una prueba que solo mira su vida —: su sitio)
        return { cx = self.x, cy = self.y, floor = self.y + 6 * T, ceil = self.y - 4 * T, ox = self.x, oy = self.y,
                 ry = 3 * T, rxA = { 10 * T, 8 * T }, rxB = 5 * T, ryB = 2 * T }
    end
    local x0, x1, y0, y1 = self:zoneBounds()
    local cx = (x0 + x1) / 2
    local cc = math.floor(cx / T) + 1
    local rTop, rBot = math.floor(y0 / T) + 1, math.floor(y1 / T) + 1
    -- el SUELO: lo más bajo que se pisa en el centro (Bloques Beep incluidos; el foso de pinchos de debajo, no)
    local floor, fr = y1, rBot
    for r = rBot, rTop + 1, -1 do
        if filled(level, cc, r) and not filled(level, cc, r - 1) then floor, fr = (r - 1) * T, r; break end
    end
    -- el TECHO del hueco: lo primero sólido por encima del suelo en el centro (la repisa alta, el techo)
    local ceil = y0
    for r = fr - 1, rTop, -1 do
        if filled(level, cc, r) then ceil = r * T; break end
    end
    -- el NÚCLEO en medio del hueco (arriba queda sitio para estar de pie en él); las órbitas, alrededor del núcleo:
    -- un planeta pasa justo por encima de él (de ahí se baja a su ocasión) y por abajo cerca del suelo
    local cy = (ceil + floor) / 2
    local ry = math.max(2 * T, (floor - ceil) / 2 - PR - 90)
    local W = x1 - x0
    self.lay = { cx = cx, cy = cy, floor = floor, ceil = ceil, ox = cx, oy = cy, ry = ry,
                 rxA = { W * 0.30, W * 0.24 }, rxB = W * 0.15, ryB = ry * 0.78 }
    return self.lay
end

-- ── El reloj ───────────────────────────────────────────────────────────────────
function O:beats() return BeatClock.beats(self.levelRef) end
function O:ph() return math.max(1, math.min(3, self.phase or 1)) end
-- Pulsos desde el arranque del primer ciclo (nil antes de él)
function O:rel(beats)
    if not self.b0 then return nil end
    return (beats or self:beats()) - self.b0
end
function O:openBeats()
    return OPEN_BEATS[require('src/core/Difficulty').id() or ''] or OPEN_BEATS.normal
end
-- ¿Ciclo con golpe? (fase 2 y 3, uno de cada dos)
function O:slamCycle(c) return self:ph() >= 2 and (c % 2 == 1) end

-- El tamaño del anillo grande en el pulso r (cambia en cada frase, deslizándose en el primer pulso)
function O:rxA(r)
    local L = self:layout()
    local f = math.floor(r / BeatClock.BEATS)
    local cur, prev = L.rxA[f % 2 + 1], L.rxA[(f + 1) % 2 + 1]
    local u = (r - f * BeatClock.BEATS) / SLIDE
    if u < 1 then u = u * u * (3 - 2 * u); return prev + (cur - prev) * u end
    return cur
end
-- Los planetas en el pulso `beats`: { {x, y, kind ('rock' | 'ember'), ring, i}, ... } (pura)
function O:planets(beats, out)
    out = out or {}
    for i = #out, 1, -1 do out[i] = nil end
    local L = self:layout()
    local r = self:rel(beats) or 0
    local rx = self:rxA(r)
    for i = 1, ROCKS do
        local a = 2 * math.pi * (r / REV + (i - 1) / ROCKS)
        out[#out + 1] = { x = L.ox + math.cos(a) * rx, y = L.oy - math.sin(a) * L.ry, kind = 'rock', ring = 1, i = i }
    end
    local ne = EMBERS[self:ph()]
    for i = 1, ne do
        local a = -2 * math.pi * (r / REV_B + (i - 1) / ne) + math.pi / 2
        out[#out + 1] = { x = L.ox + math.cos(a) * L.rxB, y = L.oy - math.sin(a) * L.ryB, kind = 'ember', ring = 2, i = i }
    end
    return out
end

-- Los planetas de PIEDRA son plataformas que giran (cuerpos que se mueven: Entities.solidBodies mide cuánto, y quien
-- va encima se mueve con ellos — y al bajarse conserva su impulso —)
local PB = {}
function O:bodyParts()
    if not self:isActive() or not self.b0 then return {} end
    self._parts = self._parts or {}
    self._list = self._list or {}
    local ps = self:planets(nil, PB)
    local list = self._list
    for i = #list, 1, -1 do list[i] = nil end
    for _, p in ipairs(ps) do
        if p.kind == 'rock' then
            local part = self._parts[p.i]
            if not part then
                -- (`dropThrough`: agachado se deja caer — encima del núcleo, a su ocasión —)
                part = { owner = self, solidFull = true, oneway = true, moves = true, alive = true, dropThrough = true }
                function part.getOuterBounds(pt, into)
                    into = into or {}
                    into.x, into.y, into.w, into.h = pt.px - PR, pt.py - PR + 6, PR * 2, PR * 2 - 6
                    return into
                end
                self._parts[p.i] = part
            end
            part.px, part.py = p.x, p.y
            list[#list + 1] = part
        end
    end
    return list
end

-- ── Vida, fases ───────────────────────────────────────────────────────────────
function O:initBoss()
    self.phase = 1
    self.vx, self.vy = 0, 0
    self.notes, self.noteId, self.waves, self.nextId = {}, 0, {}, 0
    self.flying = true
end
function O:bossPhase() return self.phase or 1 end
function O:phaseFor(hp)
    local f = hp / math.max(1, self.hpMax)
    if f > 2 / 3 then return 1 elseif f > 1 / 3 then return 2 end
    return 3
end
function O:onFightStart(n)
    self.phase = 1
    local L = self:layout(self.levelRef)
    self.x, self.y = L.cx, L.cy
    local b = self:beats()
    self.b0 = math.ceil(b / BeatClock.BEATS) * BeatClock.BEATS      -- (el ciclo empieza en el próximo cambio de frase)
    self.lastBeats = b
    self:enter('shut')
end
function O:isVulnerable() return self:isActive() and self.state == 'open' and not self.hitThis end
function O:canBeKnocked() return false end
function O:isSolidBody() return self:isActive() end
function O:onDamaged(n, kind)
    self.hitThis = true
    local p = self:phaseFor(self.hp)
    if p ~= self.phase then
        self.phase = p
        Entity.emitFx('shake_big', self.x, self.y)
        Sound.play('golemWake', 0.9)
    end
end

-- ── Peligros ──────────────────────────────────────────────────────────────────
function O:notePos(n, beats)
    local u = ((beats or self:beats()) - n.t0) / NOTE_FLY
    if u < 0 or u > 1 then return nil end
    return n.x0 + (n.tx - n.x0) * u, n.y0 + (n.ty - 18 - n.y0) * u * u, u
end
local HB = {}
function O:getHazardBoxes()
    for i = #HB, 1, -1 do HB[i] = nil end
    if not self:isActive() then return nil end
    -- los pinchos de arriba (cerrado)
    if self.state ~= 'open' and self.state ~= 'slam' and self.state ~= 'rise' then
        local w = 16 * S
        HB[#HB + 1] = { x = self.x - w / 2, y = self.y - (21 * S) / 2 - SPIKE_H + 6, w = w, h = SPIKE_H, effect = 'kill', part = 'spike' }
    end
    -- los planetas ascua
    self._pz = self._pz or {}
    for _, p in ipairs(self:planets(nil, self._pz)) do
        if p.kind == 'ember' then
            HB[#HB + 1] = { x = p.x - PR + 6, y = p.y - PR + 6, w = PR * 2 - 12, h = PR * 2 - 12, effect = 'hurt', dmg = 1, part = 'fire' }
        end
    end
    -- las notas
    local beats = self:beats()
    for _, n in ipairs(self.notes or {}) do
        local x, y = self:notePos(n, beats)
        if x then HB[#HB + 1] = { x = x - NOTE_BOX / 2, y = y - NOTE_BOX / 2, w = NOTE_BOX, h = NOTE_BOX, effect = 'hurt', dmg = 1, part = 'note' } end
    end
    -- las ondas
    for _, w in ipairs(self.waves or {}) do
        local b = BossWaves.box(w, WAVES)
        b.effect, b.dmg, b.part = 'hurt', 1, 'wave'
        HB[#HB + 1] = b
    end
    return #HB > 0 and HB or nil
end
-- Los planetas ascua calientan el aire (solo dibujo: src/fx/HeatHaze.lua)
function O:heats()
    local out = self._heats or {}
    self._heats = out
    for i = #out, 1, -1 do out[i] = nil end
    if not self:isActive() then return out end
    self._pzH = self._pzH or {}
    for _, p in ipairs(self:planets(nil, self._pzH)) do
        if p.kind == 'ember' then out[#out + 1] = { x = p.x, y = p.y, r = 80, heat = 0.8 } end
    end
    return out
end
-- (los peligros primero — `'kill'` con 'hazard': según la dificultad, como los pinchos del suelo —; luego lo de jefe)
function O:interact(pa)
    local pob = pa:getOuterBounds()
    for _, hb in ipairs(self:getHazardBoxes() or {}) do
        if overlap(pob, hb) then
            if hb.effect == 'kill' then return 'kill', nil, 'hazard', hb end
            return 'hurt', hb.dmg or 1, 'hazard', hb
        end
    end
    return Boss.interact(self, pa)
end

-- La superficie bajo (x, y) dentro de la zona
function O:surfaceBelow(level, x, y)
    local _, _, _, y1 = self:zoneBounds()
    local c = math.floor(x / T) + 1
    for r = math.max(1, math.floor((y - 8) / T) + 1), math.floor(y1 / T) + 1 do
        if (r - 1) * T >= y - 8 and landable(level, c, r) and not landable(level, c, r - 1) then return (r - 1) * T end
    end
    return self:layout(level).floor
end
function O:dropNotes(level, n)
    local pa = self:nearestPlayer(level)
    if not pa then return end
    local x0, x1 = self:zoneBounds()
    local ob = pa:getOuterBounds()
    local offs = { 0, (pa.x > (x0 + x1) / 2) and -2.5 * T or 2.5 * T }
    for i = 1, NOTE_N[self:ph()] do
        local tx = clamp(pa.x + offs[i], x0 + T, x1 - T)
        local ty = self:surfaceBelow(level, tx, ob.y + ob.h - 16)
        self.noteId = (self.noteId or 0) + 1
        self.notes[#self.notes + 1] = { id = self.noteId, x0 = self.x, y0 = self.y + 40, tx = tx, ty = ty, t0 = n }
    end
    Sound.play('golemChime')
end

-- ── La pelea ───────────────────────────────────────────────────────────────────
function O:updateBoss(dt, level)
    self.levelRef = self.levelRef or level
    if self.state == 'fight' then self:onFightStart(1) end
    if not self:isActive() then return end
    self.deadTimer = (self.deadTimer or 0) + dt
    local L = self:layout(level)
    local beats = self:beats()
    local prev = self.lastBeats or beats
    self.lastBeats = beats
    -- (el reloj vuelve a 0 cuando empieza la música de la pelea — o tras ahogarse —: el ciclo, desde su próxima frase)
    if beats < prev - 1 then
        self.b0 = math.ceil(beats / BeatClock.BEATS) * BeatClock.BEATS
        prev = beats
    end
    local r, r0 = self:rel(beats), self:rel(prev)
    -- notas y ondas que acaban
    local keep = {}
    for _, n in ipairs(self.notes) do
        if beats - n.t0 < NOTE_FLY then keep[#keep + 1] = n
        else Sound.play('golemShatter'); Entity.emitFx('ice_shatter', n.tx, n.ty - 10) end
    end
    self.notes = keep
    BossWaves.update(self, level, dt, WAVES)
    if not r or r < 0 then self:setState('shut'); return end
    local c = math.floor(r / CYCLE)
    local p = r - c * CYCLE
    local st = self.state
    -- EL GOLPE (cae al empezar el ciclo, desde lo alto donde estaba)
    if st == 'slam' then
        self.vy = (self.vy or 0) + SLAM_G * dt
        self.y = self.y + self.vy * dt
        local land = (self.landSurf or L.floor) - (21 * S) / 2
        if self.y >= land then
            self.y, self.vy = land, 0
            Sound.play('golemSlam')
            Entity.emitFx('shake_big', self.x, self.y)
            self:crushUnder(level)
            BossWaves.spawn(self, self.landSurf or L.floor, (16 * S) / 2)
            Sound.play('golemWave')
            self:setState('rise')
            self.riseFrom = r
        end
        return
    elseif st == 'rise' then
        local u = math.min(1, (r - (self.riseFrom or r)) / RISE_BEATS)
        self.x = (self.landX or L.cx) + (L.cx - (self.landX or L.cx)) * u
        self.y = ((self.landSurf or L.floor) - (21 * S) / 2) + (L.cy - ((self.landSurf or L.floor) - (21 * S) / 2)) * u * u
        if u >= 1 then self.x, self.y = L.cx, L.cy; self:setState('shut') end
        return
    end
    -- el ciclo
    local want
    if p < 4 then want = 'chime'
    elseif p < OPEN_AT then want = 'open_wind'
    elseif p < OPEN_AT + self:openBeats() then want = 'open'
    elseif self:slamCycle(c) and p >= CYCLE - 4 then want = 'slam_wind'
    else want = 'shut' end
    -- (la diana acabó — cambió el ciclo, el pulso 0, cuando cambian los Bloques Beep —: CAE)
    if st == 'slam_wind' and want ~= 'slam_wind' then
        self.x = self.landX or self.x
        self.vy = 0
        self:setState('slam')
        return
    end
    if want ~= st then
        if want == 'open' then self.hitThis = false; Sound.play('golemRise') end
        self:setState(want)
    end
    if want == 'chime' then
        for _, k in ipairs({ 0, 2 }) do
            if r0 < c * CYCLE + k and r >= c * CYCLE + k then self:dropNotes(level, beats) end
        end
    elseif want == 'slam_wind' then
        -- la diana sigue al jugador por debajo; en el último pulso queda fija
        local pa = self:nearestPlayer(level)
        if pa and p < CYCLE - 1 then
            local x0, x1 = self:zoneBounds()
            self.landX = clamp(pa.x, x0 + 2 * T, x1 - 2 * T)
            local ob = pa:getOuterBounds()
            self.landSurf = self:surfaceBelow(level, self.landX, math.max(self.y + 90, ob.y + ob.h - 16))
        end
        self.x = self.x + clamp((self.landX or self.x) - self.x, -600 * dt, 600 * dt)
    end
end
-- (a mano: el estado es función del reloj, no del tiempo en él)
function O:setState(s)
    if self.state ~= s then self.state, self.deadTimer = s, 0 end
end
function O:crushUnder(level)
    local b = self:getOuterBounds()
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false and not pa:isInvulnerable() and overlap(b, pa:getOuterBounds()) then
            Boss.strike(pa, HIT_SLAM, (pa.x >= self.x) and 1 or -1, require('src/player/DamageSource').of(self, 'slam'))
        end
    end
end

-- ── Entrada ───────────────────────────────────────────────────────────────────
function O:introFocus() local L = self:layout(self.levelRef); return L.cx, L.cy + 2 * T end
function O:onIntroStart(level, players)
    self.levelRef = self.levelRef or level
    self.introStep = 0
end
function O:updateIntro(dt, level, t)
    self.levelRef = self.levelRef or level
    local L = self:layout(level)
    local _, _, zy0 = self:zoneBounds()
    local y0 = zy0 - 3 * T
    local u = math.min(1, t / 2.2)
    self.x = L.cx
    self.y = y0 + (L.cy - y0) * (1 - (1 - u) * (1 - u))
    if self.introStep < 1 then self.introStep = 1; Sound.play('golemWake') end
    if t >= 2.3 and self.introStep < 2 then
        self.introStep = 2
        Entity.emitFx('shake_small', self.x, self.y)
    end
end

-- ── Red ───────────────────────────────────────────────────────────────────────
-- { fase, b0·100, x de la caída, superficie de la caída, abierto ya golpeado, nNotas, {id,x0,y0,tx,ty,t0·100}… } + ondas
local NB = 5
function O:netPackExtra()
    local out = { self.phase or 1, math.floor((self.b0 or -1) * 100), math.floor(self.landX or self.x), math.floor(self.landSurf or 0),
                  self.hitThis and 1 or 0, #(self.notes or {}) }
    for _, n in ipairs(self.notes or {}) do
        out[#out + 1] = n.id; out[#out + 1] = math.floor(n.x0); out[#out + 1] = math.floor(n.y0)
        out[#out + 1] = math.floor(n.tx); out[#out + 1] = math.floor(n.ty); out[#out + 1] = math.floor(n.t0 * 100 + 0.5)
    end
    return BossWaves.pack(self.waves or {}, out)
end
local readList
function O:netApplyExtra(a, b, f)
    if type(b[1]) ~= 'number' then return end
    self.phase = b[1]
    self.b0 = (b[2] >= 0) and b[2] / 100 or nil
    self.landX, self.landSurf, self.hitThis = b[3], (b[4] ~= 0) and b[4] or nil, b[5] == 1
    readList = readList or require('src/world/entities/base/NetList').read
    self.notes = {}
    local n = b[NB + 1] or 0
    if type(n) == 'number' then
        for _, e in ipairs(readList(b, NB + 1, 6)) do
            self.notes[#self.notes + 1] = { id = e[1], x0 = e[2], y0 = e[3], tx = e[4], ty = e[5], t0 = e[6] / 100 }
        end
    end
    self.waves = BossWaves.unpack(a, b, NB + 2 + n * 6, f)
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
function O:debugBoxes()
    local out = {}
    for _, hb in ipairs(self:getHazardBoxes() or {}) do out[#out + 1] = { x = hb.x, y = hb.y, w = hb.w, h = hb.h } end
    for _, p in ipairs(self:bodyParts()) do local b = p:getOuterBounds(); out[#out + 1] = { x = b.x, y = b.y, w = b.w, h = b.h, kind = 'area' } end
    return out
end

local PZ = {}
function O:drawOrbit(camX, camY, rx, ry, a)
    local L = self:layout()
    local dot = img('orbit_dot')
    love.graphics.setColor(1, 1, 1, a)
    local n = math.floor(2 * math.pi * math.max(rx, ry) / 26)
    for k = 0, n - 1 do
        local t = 2 * math.pi * k / n
        love.graphics.draw(dot, math.floor(L.ox + math.cos(t) * rx - camX), math.floor(L.oy - math.sin(t) * ry - camY), 0, 3, 3, 1, 1)
    end
end

function O:render(camX, camY)
    if self.state == 'dormant' and not EDITOR_VIEW then return end
    if self.state == 'dead' then return end
    local alpha = self:ghostAlpha()
    local beats = self:beats()
    local active = self:isActive() and self.b0
    if active then
        local L = self:layout()
        local r = self:rel(beats) or 0
        -- las órbitas (punteadas); la que viene parpadea los dos últimos pulsos de la frase
        self:drawOrbit(camX, camY, self:rxA(r), L.ry, 0.35 * alpha)
        local inPhrase = r - math.floor(r / BeatClock.BEATS) * BeatClock.BEATS
        if inPhrase >= BeatClock.BEATS - 2 and math.floor(beats * 4) % 2 == 0 then
            local nextRx = L.rxA[(math.floor(r / BeatClock.BEATS) + 1) % 2 + 1]
            self:drawOrbit(camX, camY, nextRx, L.ry, 0.7 * alpha)
        end
        if EMBERS[self:ph()] > 0 then self:drawOrbit(camX, camY, L.rxB, L.ryB, 0.25 * alpha) end
        -- los planetas
        for _, p in ipairs(self:planets(beats, PZ)) do
            love.graphics.setColor(1, 1, 1, alpha)
            if p.kind == 'rock' then
                local im = img('planet_rock')
                love.graphics.draw(im, math.floor(p.x - camX), math.floor(p.y - camY), 0, S, S, 7, 7)
            else
                local sh = img('planet_ember-Sheet')
                self._emberQ = self._emberQ or { love.graphics.newQuad(0, 0, 14, 14, 28, 14), love.graphics.newQuad(14, 0, 14, 14, 28, 14) }
                love.graphics.draw(sh, self._emberQ[(math.floor(beats * 2) % 2) + 1], math.floor(p.x - camX), math.floor(p.y - camY), 0, S, S, 7, 7)
            end
        end
    end
    -- las notas y sus dianas
    for _, n in ipairs(self.notes or {}) do
        local x, y, u = self:notePos(n, beats)
        if x then
            local note = gimg('note')
            love.graphics.setColor(1, 1, 1, alpha)
            love.graphics.draw(note, math.floor(x - camX), math.floor(y - camY), 0, 5, 5, note:getWidth() / 2, note:getHeight() / 2)
            love.graphics.setColor(1, 0.5, 0.8, 0.5 + 0.5 * u)
            love.graphics.rectangle('fill', math.floor(n.tx - 24 - camX), math.floor(n.ty - 4 - camY), 48, 4)
        end
    end
    -- la diana del golpe
    if self.state == 'slam_wind' and self.landX then
        love.graphics.setColor(1, 0.3, 0.3, (math.floor(beats * 4) % 2 == 0) and 0.9 or 0.5)
        love.graphics.rectangle('fill', math.floor(self.landX - 60 - camX), math.floor((self.landSurf or 0) - 6 - camY), 120, 6)
    end
    -- las ondas
    if #(self.waves or {}) > 0 then
        local wv = gimg('wave')
        love.graphics.setColor(1, 1, 1, alpha)
        for _, w in ipairs(self.waves) do love.graphics.draw(wv, math.floor(w.x - camX), math.floor(w.y - camY), 0, 5, 5, wv:getWidth() / 2, wv:getHeight()) end
    end
    -- el núcleo
    local pose = 'core_closed'
    if self.state == 'open' and not self.hitThis then pose = 'core_open'
    elseif self.state == 'open_wind' and math.floor(beats * 4) % 2 == 0 then pose = 'core_lit' end
    local rr, gg, bb = 1, 1, 1
    if self:flashRed() then rr, gg, bb = 1, 0.35, 0.35 end
    love.graphics.setColor(rr, gg, bb, alpha)
    local sx = (self.state == 'slam_wind') and ((math.floor(love.timer.getTime() * 30) % 2 == 0) and 2 or -2) or 0
    love.graphics.draw(img(pose), math.floor(self.x - camX) + sx, math.floor(self.y - camY), 0, S, S, COX, COY)
    if self.state == 'open' and not self.hitThis then
        BossFx.stars(self.x - camX, self.y - camY - (21 * S) / 2 - 30, 60, 12, 3)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- (todo va al reloj de compás: la dificultad cambia lo que dura abierto — OPEN_BEATS —, no su ritmo)
return {
    name = 'orrery', label = 'El Planetario', category = 'Jefes',
    description = 'Un mecanismo de estrellas: el NÚCLEO cuelga en lo alto y los PLANETAS giran al compás (los de piedra '
               .. 'se montan, los ascua queman). Cada dos frases: notas que caen, aviso y el núcleo se ABRE unos pulsos '
               .. '(su ocasión: se llega montando un planeta); cerrado pincha. Desde la fase 2, cae de golpe en el cambio '
               .. 'de los Bloques Beep. Va con el reloj de compás del nivel.',
    class = O,
    boss = { title = 'EL PLANETARIO' },
    hide = Boss.HIDE,
    pace = false,
    defaults = { points = 30 },
    props = Boss.props({ hp = 9, hpPerPlayer = 3 }, {}),
    editor = { sprite = 'assets/images/bosses/orrery/core_closed.png' },
}
