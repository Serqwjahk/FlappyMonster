-- EL PEZ GLOBO QUE SE MONTA (2026-12-21, el usuario; docs/gameplay/carry-and-push.md § The pump and the balloon fish):
-- un pez globo grande y bueno que está SIN AIRE, flotando en el agua. Con el INFLADOR cerca (items/pump.lua) cada ground
-- pound al inflador lo hincha un paso; al último (`pumps`) es un GLOBO: con alguien encima sube (`rise` casillas sobre el
-- agua) y va de lado hacia donde pisa quien lo monta (la media de todos; en el centro, quieto). Le dura el aire `air` s:
-- avisa (tiembla), baja soltándolo a trompicones y, al tocar el agua o el suelo — o si se queda solo en el aire —, sale
-- PITANDO: se asusta, da dos vueltas girando sobre sí mismo y se va por arriba hasta perderse de vista de verdad; luego cae
-- del cielo, desinflado, en su sitio (el usuario, 2026-12-21: más gracioso, y que no desaparezca a la vista). No hace daño a nadie y nadie lo rompe.
--   * El LOMO es una pieza de un solo sentido (`bodyParts`, como la cabina del Teleférico): se atraviesa nadando desde abajo.
--     Los jugadores van con él por `standBody`; las entidades, por systems/Riders.
--   * El globo mide 3 casillas JUSTAS y se pisa de punta a punta (el usuario: en las esquinas se caía).
--   * Crece en SU paso (`pending`), después de mirar qué lleva encima: lo que haya encima — un inflador — sube con el lomo.
--   * `y`: la caja es siempre la del globo entero, apoyada en su panza (`bottom`); el lomo depende del tamaño.
-- Estados: idle (faltan pasos) · ready (lleno, espera a alguien) · fly · leak (sin aire, baja) · zoom (sale pitando) ·
-- away (lejos: no se ve) · back (cae en su sitio). Red: x, y, estado y mirada van en la instantánea; netPack = pasos dados y aviso.
-- Arte: assets/images/mechanisms/balloonfish/fish-Sheet.png (tools/art/world/make_balloon_fish.py). Sonidos: pufferInflate,
-- pufferWarn, balloonLeak, balloonZoom.
local Entity = require 'src/world/entities/base/Entity'
local Weight = require 'src/world/systems/Weight'
local Riders = require 'src/world/systems/Riders'

local T, S = TILE_PX, GUMMY_SCALE
local FW, BASE = 64, 42                       -- cuadro de la hoja y la fila donde acaba la panza (el generador)
local SIZE = { { 40, 13 }, { 42, 20 }, { 44, 27 }, { 48, 34 }, { 34, 20 }, { 48, 34 }, { 44, 25 } }   -- (= SIZES del generador; 4 = globo, 5 = pitando, 6 y 7 = perdiendo aire)
local FULL_W, FULL_H = SIZE[4][1] * S, SIZE[4][2] * S
local DECK_H    = 14           -- px
local SINK      = 0.3          -- lo que se hunde en el agua, × su alto
local BOARD_T   = 0.4          -- s con alguien encima antes de subir
local RISE_V    = 100          -- px/s
local FALL_V    = 130
local STEER     = 2.6          -- 1/s: lo que tarda en coger la velocidad que le piden
local DEAD_ZONE = 0.14         -- pisando el centro (× medio lomo) no va a ningún lado
local HEAD_ROOM = 1.4 * T      -- hueco que deja para quien va encima, bajo un techo
local ALONE_T   = 1.2          -- s sin nadie encima, volando: se suelta
local WARN_T    = 2.5          -- s de aire que quedan cuando avisa
local LEAK_MAX  = 7
-- Sale pitando: susto, vueltas y arriba hasta perderse
local FRIGHT_T, LOOPS, LOOP_T = 0.35, 2, 0.75        -- s; vueltas; s cada una (balloon_zoom.wav va a la par)
local LOOP_V, ESC_V0, ESC_V1  = 700, 720, 1300       -- px/s
local OUT_X, OUT_Y, OUT_TOP   = 1500, 1100, -5 * TILE_PX   -- px de TODOS los jugadores (o sobre el nivel): ya no lo ve nadie
local ZOOM_MAX, AWAY_T        = 9, 0.5
local DROP_V                  = 480                  -- px/s: cae desinflado del cielo

local Fish = Entity.extend(Entity, { debugColor = { 1, 0.8, 0.3 },
    hitbox = { outerW = 1, outerH = 1, innerW = 0.6, innerH = 0.6 } })
Fish.wantsLevel = true
Fish.navLoose = true
function Fish.sizePx() return FULL_W, FULL_H end

local function deckPart(owner)
    local part = { owner = owner, solidFull = true, oneway = true, moves = true, alive = true }
    function part:getOuterBounds(into)
        local w, top = owner:bodyW(), owner:topY()
        local b = into or {}
        b.x, b.y, b.w, b.h = owner.x - w / 2, top, w, DECK_H
        return b
    end
    return part
end

function Fish:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.state, self.deadTimer = 'idle', 0
    self.n, self.airT, self.boardT, self.aloneT, self.pending = 0, 0, 0, 0, 0
    self.netAlways = nil
    self.warned, self.placed = false, false
    self.deck = self.deck or deckPart(self)
    self.parts = self.parts or { self.deck }
end

-- Su tamaño ahora (índice de SIZE = cuadro de la hoja)
function Fish:sizeIdx()
    local st = self.state
    if st == 'zoom' then return 5 end
    if st == 'away' or st == 'back' then return 1 end
    if st == 'leak' then return self.deadTimer > 1.4 and 7 or 6 end
    if st ~= 'idle' then return 4 end
    return math.min(3, 1 + math.floor(3 * self.n / math.max(1, self.props.pumps or 3)))
end
function Fish:bodyW() return SIZE[self:sizeIdx()][1] * S end
function Fish:bodyH() return SIZE[self:sizeIdx()][2] * S end
function Fish:bottom() return self.y + FULL_H / 2 end
function Fish:topY() return self:bottom() - self:bodyH() end
function Fish:setBottom(b) self.y = b - FULL_H / 2 end
function Fish:mouth() return self.x + (self.facing or 1) * self:bodyW() * 0.46, self:bottom() - self:bodyH() * 0.4 end

function Fish:rideable() return self.alive and self.state ~= 'zoom' and self.state ~= 'away' and self.state ~= 'back' end
function Fish:bodyParts()
    self.deck.alive = self:rideable()
    return self.parts
end
function Fish:canBeStomped() return false end
function Fish:canBeKnocked() return false end
function Fish:canBeLaunched() return false end
function Fish:canBePushed() return false end
function Fish:canFreeze() return false end
function Fish:isObstacle() return false end
function Fish:isGhost() return true end
function Fish:interact() return nil end
function Fish:onLava() end

-- ── El inflador (items/pump.lua) ──────────────────────────────────────────────
function Fish:wantsAir() return self.alive and self.state == 'idle' end
function Fish:faceTo(x) if self:wantsAir() and math.abs(x - self.x) > 8 then self.facing = x > self.x and 1 or -1 end end
function Fish:pumpUp()
    if not self:wantsAir() or self.n + self.pending >= (self.props.pumps or 3) then return false end
    self.pending = self.pending + 1                  -- (crece en su paso: `grow`)
    return true
end
function Fish:grow()
    self.n, self.pending = self.n + self.pending, 0
    if self.n >= (self.props.pumps or 3) then
        self:go('ready')
        Sound.playAt('pufferInflate', self.x, self.y)
        Entity.emitFx('puffer_pop', self.x, self.y)
    end
end

function Fish:go(st) self.state, self.deadTimer = st, 0 end
function Fish:release()
    Sound.playAt('balloonZoom', self.x, self.y)
    self.vx, self.vy = 0, 0
    self.outDir = (self.home.x >= self.x) and 1 or -1
    self.netAlways = true                             -- (online: se ve irse y volver, aunque pase lejos de todos)
    self:go('zoom')
end

function Fish:surface(level)
    return level.waterSurfaceAt and level:waterSurfaceAt(self.x, self:bottom() - 2, FULL_H + 24 * T) or nil
end
-- ¿Hay un bloque a ese lado del cuerpo?
function Fish:wallAt(level, x, dir)
    local ex, top, b = x + dir * (self:bodyW() / 2 - 4), self:topY(), self:bottom()
    return level:collisionAt(ex, top + 10) or level:collisionAt(ex, (top + b) / 2) or level:collisionAt(ex, b - 8)
end

-- En su sitio: flota en la superficie del agua de su columna (sube y baja con ella); sin agua, cae al suelo
function Fish:rest(dt, level)
    local s = self:surface(level)
    local want
    if s then want = s + self:bodyH() * SINK
    else
        want = self:bottom()
        local v = self.placed and 300 * dt or 12 * T
        while v > 0 and not level:collisionAt(self.x, want + 2) do want = want + 2; v = v - 2 end
    end
    local b = self:bottom()
    if not self.placed then self.placed, b = true, want end       -- (la primera vez, directo)
    self:setBottom(b + math.max(-160 * dt, math.min(300 * dt, want - b)))
end

-- Lo que solo asoma sobre una punta del lomo (su centro, fuera: el inflador en el borde de la orilla) resbala hacia fuera:
-- si no, el pez lo levantaba al crecer
function Fish:slideOff(level)
    local b = self.deck:getOuterBounds({})
    local _, ents = Weight.stack(self.deck, level, self)
    for _, e in ipairs(ents) do
        local eb = e:getOuterBounds()
        if math.abs(eb.y + eb.h - b.y) < 24 and (e.x < b.x or e.x > b.x + b.w) then
            local vx, f = e.vx, e.facing
            e:moveAndCollide(level, e.x < b.x and b.x - (eb.x + eb.w) - 1 or b.x + b.w - eb.x + 1, 0)
            e.vx, e.facing = vx, f
        end
    end
end

-- Sale pitando: susto (quieto, temblando), LOOPS vueltas y hacia arriba dando bandazos, más y más deprisa, hasta que no lo
-- ve nadie; entonces espera arriba, sobre su sitio
function Fish:flyOff(dt, level)
    local t, d = self.deadTimer - FRIGHT_T, self.outDir or 1
    if t < 0 then return end
    local a, v = -math.pi / 2, LOOP_V
    if t < LOOPS * LOOP_T then a = a + d * t / LOOP_T * 2 * math.pi
    else
        local u = t - LOOPS * LOOP_T
        a = a + d * 0.35 + math.sin(u * 13) * 0.55
        v = math.min(ESC_V1, ESC_V0 + 700 * u)
    end
    self.x, self.y = self.x + math.cos(a) * v * dt, self.y + math.sin(a) * v * dt
    if t < LOOPS * LOOP_T then return end
    local out = true
    for _, pa in ipairs(level.players or {}) do
        if math.abs(pa.x - self.x) < OUT_X and math.abs(pa.y - self.y) < OUT_Y then out = false end
    end
    if out or self:bottom() < OUT_TOP or self.deadTimer > ZOOM_MAX then
        self.x, self.facing = self.home.x, self.home.facing
        self.y = math.max(self.home.y - OUT_Y, OUT_TOP - FULL_H / 2)
        self:go('away')
    end
end

function Fish:updateCustom(dt, level)
    self.levelRef = level
    local st = self.state
    if st == 'gone' or st == 'spawning' then return false end
    self.deadTimer = self.deadTimer + dt
    if st == 'zoom' then self:flyOff(dt, level); return true
    elseif st == 'away' then
        if self.deadTimer >= AWAY_T then self:go('back') end
        return true
    elseif st == 'back' then
        self.x = self.home.x + math.sin(self.deadTimer * 5) * 26          -- (cae como una hoja)
        self.y = self.y + DROP_V * dt
        local s = level.waterSurfaceAt and level:waterSurfaceAt(self.x, self:bottom(), T)
        if s or self.y >= self.home.y then
            self.x, self.y = self.home.x, self.home.y
            self:init()
            self:rest(dt, level)
            Sound.playAt('waterSplash', self.x, self.y)
            Entity.emitFx('water_splash', self.x, self:bottom())
        end
        return true
    end

    if st == 'idle' or st == 'ready' then self:slideOff(level) end
    local players, ents = Weight.stack(self.deck, level, self)
    local x0, top0 = self.x, self:topY()
    if self.pending > 0 then self:grow(); st = self.state end
    if st == 'idle' or st == 'ready' then
        self:rest(dt, level)
        if st == 'ready' then
            self.boardT = players[1] and self.boardT + dt or 0
            if self.boardT >= BOARD_T then
                self:go('fly')
                self.airT, self.aloneT, self.warned = self.props.air or 10, 0, false
                self.goalY = (self:surface(level) or self:bottom()) - (self.props.rise or 6) * T
                Sound.playAt('bubblesUp', self.x, self.y)
            end
        end
    else
        self.aloneT = players[1] and 0 or self.aloneT + dt
        -- de lado: hacia donde pisan los que van encima
        local want = 0
        if players[1] then
            local sum, half = 0, self:bodyW() / 2
            for _, pa in ipairs(players) do sum = sum + math.max(-1, math.min(1, (pa.x - self.x) / half)) end
            local k = sum / #players
            if math.abs(k) > DEAD_ZONE then want = (k > 0 and 1 or -1) * math.min(1, math.abs(k) * 1.8) * (self.props.speed or 2) * T end
        end
        self.vx = self.vx + (want - self.vx) * math.min(1, STEER * dt)
        local dir = self.vx > 0 and 1 or -1
        if math.abs(self.vx) > 2 then
            if self:wallAt(level, self.x + self.vx * dt, dir) then self.vx = 0 else self.x = self.x + self.vx * dt end
        end
        if math.abs(self.vx) > 12 then self.facing = dir end
        -- arriba y abajo
        local b = self:bottom()
        if st == 'fly' then
            self.airT = self.airT - dt
            local v = math.max(-RISE_V, math.min(RISE_V, (self.goalY - b) * 3))
            local room = players[1] and HEAD_ROOM or 4
            if v < 0 and (level:collisionAt(self.x, top0 - room + v * dt) or level:collisionAt(self.x - FULL_W / 3, top0 - room + v * dt)
                          or level:collisionAt(self.x + FULL_W / 3, top0 - room + v * dt)) then v = 0 end
            self:setBottom(b + v * dt)
            if self.airT <= WARN_T and not self.warned then self.warned = true; Sound.playAt('pufferWarn', self.x, self.y) end
            if self.aloneT >= ALONE_T then self:release()
            elseif self.airT <= 0 then self:go('leak'); Sound.playAt('balloonLeak', self.x, self.y) end
        else
            local nb = b + FALL_V * math.min(1, self.deadTimer * 2) * (1 + 0.8 * math.sin(self.deadTimer * 16)) * dt   -- (a trompicones)
            local hw = self:bodyW() / 2 - 20
            local s = level.waterSurfaceAt and level:waterSurfaceAt(self.x, nb, FULL_H)
            if level:collisionAt(self.x, nb) or level:collisionAt(self.x - hw, nb) or level:collisionAt(self.x + hw, nb)
               or (s and nb > s + FULL_H * SINK) or self.deadTimer > LEAK_MAX or self.aloneT >= ALONE_T then
                if s then Entity.emitFx('water_splash', self.x, s) end
                self:release()
            else self:setBottom(nb) end
        end
    end
    if ents[1] and self:rideable() then Riders.carry(level, ents, self.x - x0, self:topY() - top0) end
    return true
end

-- ── Red ───────────────────────────────────────────────────────────────────────
function Fish:netPack() return { self.n or 0, self.warned and 1 or 0, self.outDir or 1 } end
function Fish:netApply(a, b, f) self.n, self.warned, self.outDir = b[1] or 0, b[2] == 1, b[3] or 1 end

function Fish:debugBoxes()
    local b = self.deck:getOuterBounds({})
    return { { x = b.x, y = b.y, w = b.w, h = b.h, kind = 'area' } }
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
-- Todo lo gracioso sale del estado y su tiempo (igual online): crece de un respingo, pierde aire dando tumbos, sale girando
-- como lo que sale despedido y cae del cielo como una hoja. El aire que suelta son partículas (solo dibujo).
local sheet
local POP_T = 0.35
function Fish:puff(x, y, every)
    local now = love.timer.getTime()
    if now < (self.puffAt or 0) then return end
    self.puffAt = now + every
    require('src/fx/Particles').emit('air_puff', x, y)
end
function Fish:render(camX, camY)
    local st, t = self.state, self.deadTimer or 0
    if st == 'away' or st == 'gone' then return end
    sheet = sheet or require('src/fx/SpriteStrip').load('assets/images/mechanisms/balloonfish/fish-Sheet.png', FW)
    local i, now = self:sizeIdx(), love.timer.getTime()
    local h = SIZE[i][2] * S
    local face = self.facing or 1
    -- (creció: estirón y rebote)
    if self.seenIdx ~= i then
        if self.seenIdx and i <= 4 and i > self.seenIdx then self.popAt = now end
        self.seenIdx = i
    end
    local rot, kx, ky, dx = 0, 1, 1, 0
    local p = self.popAt and (now - self.popAt) / POP_T or 1
    if p < 1 then local w = math.sin(p * math.pi * 3) * (1 - p) * 0.16; kx, ky = 1 - w, 1 + w end
    if st == 'fly' and self.warned then dx = (math.floor(now * 20) % 2 == 0 and -S or S) / 2          -- (tiembla: poco aire)
    elseif st == 'leak' then
        local w = math.sin(t * 16)
        rot, kx, ky = math.sin(t * 9) * 0.07, 1 + w * 0.05, 1 - w * 0.05
        self:puff(self.x + face * self:bodyW() * 0.5, self:bottom() - h * 0.35, 0.05)
    elseif st == 'zoom' then
        if t < FRIGHT_T then                                      -- (el susto: se encoge y se estira)
            local q = t / FRIGHT_T
            dx, kx, ky = math.sin(t * 90) * S, 1.35 - 0.6 * q, 0.75 + 0.6 * q
        else
            rot = (self.outDir or 1) * (t - FRIGHT_T) * 15
            kx, ky = 1 + 0.12 * math.sin(t * 40), 1 - 0.12 * math.sin(t * 40)
            self:puff(self.x, self:bottom() - h / 2, 0.025)
        end
    elseif st == 'back' then rot, ky = math.sin(t * 5 + 0.8) * 0.5, 1 + 0.15 * math.sin(t * 22) end
    -- (gira y se estira alrededor del centro del cuerpo; quieto, de la panza)
    local pivot = (st == 'zoom' or st == 'back') and h / 2 or 0
    love.graphics.push()
    love.graphics.translate(math.floor(self.x - camX + dx + 0.5), math.floor(self:bottom() - camY - pivot + 0.5))
    if rot ~= 0 then love.graphics.rotate(rot) end
    if kx ~= 1 or ky ~= 1 then love.graphics.scale(kx, ky) end
    love.graphics.setColor(1, 1, 1, 1)
    sheet:draw(i, 0, pivot - BASE * S + sheet.h * S / 2, 0, S * face, S)
    love.graphics.pop()
end

return {
    name = 'balloonfish', label = 'Pez globo que se monta', category = 'Mecanismos', class = Fish,
    description = 'Un pez globo bueno, sin aire: con un INFLADOR cerca, a ground pounds, se hincha y flota con quien se suba. '
               .. 'Va hacia el lado que se pisa; cuando se queda sin aire baja y vuelve a su sitio. Ponlo en el agua.',
    defaults = { movement = 'static' }, hide = 'all',
    props = {
        { key = 'pumps', kind = 'int', label = 'Golpes de inflador', group = 'Pez globo', default = 3, min = 1, max = 9, step = 1 },
        { key = 'rise', kind = 'number', label = 'Sube (casillas)', group = 'Pez globo', default = 6, min = 1, max = 30, step = 0.25,
          help = 'De la superficie del agua a su panza' },
        { key = 'air', kind = 'number', label = 'Aire (s)', group = 'Pez globo', default = 10, min = 2, max = 60, step = 0.5,
          help = 'Lo que vuela desde que se despega; avisa al final' },
        { key = 'speed', kind = 'number', label = 'Velocidad (casillas/s)', group = 'Pez globo', default = 2, min = 0.5, max = 6, step = 0.25 },
    },
    editor = { sprite = 'assets/images/mechanisms/balloonfish/fish-Sheet.png', frameW = FW },
}
