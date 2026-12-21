-- EL PEZ GLOBO QUE SE MONTA (2026-12-21, el usuario; docs/gameplay/carry-and-push.md § The pump and the balloon fish):
-- un pez globo grande y bueno que está SIN AIRE, flotando en el agua. Con el INFLADOR cerca (items/pump.lua) cada ground
-- pound al inflador lo hincha un paso; al último (`pumps`) es un GLOBO: con alguien encima sube (`rise` casillas sobre el
-- agua) y va de lado hacia donde pisa quien lo monta (la media de todos; en el centro, quieto). Le dura el aire `air` s:
-- avisa (tiembla), baja soltándolo y, al tocar el agua o el suelo — o si se queda solo en el aire —, sale pitando y vuelve
-- desinflado a su sitio. No hace daño a nadie y nadie lo rompe.
--   * El LOMO es una pieza de un solo sentido (`bodyParts`, como la cabina del Teleférico): se atraviesa nadando desde abajo.
--     Los jugadores van con él por `standBody`; las entidades, por systems/Riders.
--   * `y`: la caja es siempre la del globo entero, apoyada en su panza (`bottom`); el lomo depende del tamaño.
-- Estados: idle (faltan pasos) · ready (lleno, espera a alguien) · fly · leak (sin aire, baja) · zoom (sale pitando) ·
-- away (volviendo: no se ve). Red: x, y, estado y mirada van en la instantánea; netPack = pasos dados y aviso.
-- Arte: assets/images/mechanisms/balloonfish/fish-Sheet.png (tools/art/world/make_balloon_fish.py). Sonidos: pufferInflate,
-- pufferWarn, pufferDeflate, balloonZoom.
local Entity = require 'src/world/entities/base/Entity'
local Weight = require 'src/world/systems/Weight'
local Riders = require 'src/world/systems/Riders'

local T, S = TILE_PX, GUMMY_SCALE
local FW, BASE = 56, 42                       -- cuadro de la hoja y la fila donde acaba la panza (el generador)
local SIZE = { { 34, 13 }, { 36, 20 }, { 38, 27 }, { 42, 34 }, { 34, 17 } }   -- (= SIZES del generador; 4 = globo, 5 = pitando)
local FULL_W, FULL_H = SIZE[4][1] * S, SIZE[4][2] * S
local DECK_K    = 0.8          -- el lomo que se pisa, × el ancho del cuerpo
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
local ZOOM_T, AWAY_T = 1.0, 0.6

local Fish = Entity.extend(Entity, { debugColor = { 1, 0.8, 0.3 },
    hitbox = { outerW = 1, outerH = 1, innerW = 0.6, innerH = 0.6 } })
Fish.wantsLevel = true
Fish.navLoose = true
function Fish.sizePx() return FULL_W, FULL_H end

local function deckPart(owner)
    local part = { owner = owner, solidFull = true, oneway = true, moves = true, alive = true }
    function part:getOuterBounds(into)
        local w, top = owner:bodyW() * DECK_K, owner:topY()
        local b = into or {}
        b.x, b.y, b.w, b.h = owner.x - w / 2, top, w, DECK_H
        return b
    end
    return part
end

function Fish:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.state, self.deadTimer = 'idle', 0
    self.n, self.airT, self.boardT, self.aloneT = 0, 0, 0, 0
    self.warned, self.placed = false, false
    self.deck = self.deck or deckPart(self)
    self.parts = self.parts or { self.deck }
end

-- Su tamaño ahora (índice de SIZE = cuadro de la hoja)
function Fish:sizeIdx()
    local st = self.state
    if st == 'zoom' or st == 'away' then return 5 end
    if st == 'leak' then return self.deadTimer > 1.6 and 3 or 4 end
    if st ~= 'idle' then return 4 end
    return math.min(3, 1 + math.floor(3 * self.n / math.max(1, self.props.pumps or 3)))
end
function Fish:bodyW() return SIZE[self:sizeIdx()][1] * S end
function Fish:bodyH() return SIZE[self:sizeIdx()][2] * S end
function Fish:bottom() return self.y + FULL_H / 2 end
function Fish:topY() return self:bottom() - self:bodyH() end
function Fish:setBottom(b) self.y = b - FULL_H / 2 end
function Fish:mouth() return self.x + (self.facing or 1) * self:bodyW() * 0.46, self:bottom() - self:bodyH() * 0.4 end

function Fish:rideable() return self.alive and self.state ~= 'zoom' and self.state ~= 'away' end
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
    if not self:wantsAir() then return false end
    self.n = self.n + 1
    if self.n >= (self.props.pumps or 3) then
        self:go('ready')
        Sound.playAt('pufferInflate', self.x, self.y)
        Entity.emitFx('puffer_pop', self.x, self.y)
    end
    return true
end

function Fish:go(st) self.state, self.deadTimer = st, 0 end
function Fish:release()
    Sound.playAt('balloonZoom', self.x, self.y)
    self.vx, self.vy = 0, 0
    self:go('zoom')
end

function Fish:surface(level)
    return level.waterSurfaceAt and level:waterSurfaceAt(self.x, self:bottom() - 2, FULL_H + 24 * T) or nil
end
-- ¿Hay un bloque a ese lado del cuerpo?
function Fish:wallAt(level, x, dir)
    local ex, top, b = x + dir * self:bodyW() / 2, self:topY(), self:bottom()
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

function Fish:updateCustom(dt, level)
    self.levelRef = level
    local st = self.state
    if st == 'gone' or st == 'spawning' then return false end
    self.deadTimer = self.deadTimer + dt
    if st == 'away' then
        if self.deadTimer >= AWAY_T then
            self:init()
            self:rest(dt, level)
            Entity.emitFx('water_splash', self.x, self:bottom())
        end
        return true
    elseif st == 'zoom' then
        local t = self.deadTimer
        local dir = (self.home.x >= self.x) and 1 or -1
        self.facing = -dir                                        -- (sopla hacia delante: sale de culo)
        self.x = self.x + dir * (240 + 160 * math.sin(t * 17)) * dt
        self.y = self.y + (-150 + 420 * math.cos(t * 13)) * dt
        if t >= ZOOM_T then
            self.x, self.y, self.facing = self.home.x, self.home.y, self.home.facing
            self:go('away')
        end
        return true
    end

    local players, ents = Weight.stack(self.deck, level, self)
    local x0, top0 = self.x, self:topY()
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
            local sum, half = 0, self:bodyW() * DECK_K / 2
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
            elseif self.airT <= 0 then self:go('leak'); Sound.playAt('pufferDeflate', self.x, self.y) end
        else
            local nb = b + FALL_V * math.min(1, self.deadTimer * 2) * dt
            local hw = self:bodyW() / 2 - 6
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
function Fish:netPack() return { self.n or 0, self.warned and 1 or 0 } end
function Fish:netApply(a, b, f) self.n, self.warned = b[1] or 0, b[2] == 1 end

function Fish:debugBoxes()
    local b = self.deck:getOuterBounds({})
    return { { x = b.x, y = b.y, w = b.w, h = b.h, kind = 'area' } }
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
local sheet
function Fish:render(camX, camY)
    local st = self.state
    if st == 'away' or st == 'gone' then return end
    sheet = sheet or require('src/fx/SpriteStrip').load('assets/images/mechanisms/balloonfish/fish-Sheet.png', FW)
    local x, y = self.x - camX, self:bottom() - camY
    local t = love.timer.getTime()
    if st == 'leak' or (st == 'fly' and self.warned) then x = x + (math.floor(t * 20) % 2 == 0 and -S or S) / 2 end   -- (tiembla: poco aire)
    -- (el cuadro se centra por su panza: la fila BASE)
    love.graphics.setColor(1, 1, 1, 1)
    sheet:draw(self:sizeIdx(), math.floor(x + 0.5), math.floor(y - BASE * S + sheet.h * S / 2 + 0.5), 0, S * (self.facing or 1), S)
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
