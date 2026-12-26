-- LA CAMPANA DEL ECO (`echobell`; el Templo del Eco, docs/design/progression-ideas.md § 7; el usuario, 2026-12-20: «que
-- vuelva a la campana»). SOLO EN UN JUGADOR (AdventureState llama a `onSoloStart`; online no sale ni hace nada).
--   * Tocarla: empieza a ESCUCHAR (`time` s, prop). Todo lo que el jugador hace se graba: dónde está, su cuadro, hacia
--     dónde mira, sobre qué está de pie, y los bloques que golpea (cabezazo / ground pound: Activadores, rompibles).
--     Mientras escucha, un Activador que él golpea SOLO se apunta el golpe (salta, no cambia: Level:playerHitTile): lo
--     pulsa el eco. Pulsado de verdad, la puerta seguía abierta al volver y se pasaba sin el eco (el usuario, 0.5.325).
--   * Al acabarse el tiempo, o si vuelve a tocarla, SUENA: el jugador VUELVE a donde la tocó (la cámara salta) y su ECO
--     (el monstruo transparente) empieza a hacer exactamente lo mismo desde allí, mientras él sigue jugando.
--   * El eco: pesa 1 (systems/Weight: `level.echoes`), golpea los bloques que él golpeó en el mismo momento (si aún se
--     pueden golpear: un Activador cambia otra vez) y hace el mismo ruido (los Lúgubres van a él). No hace daño ni se lo
--     hacen, no coge nada, no toca checkpoints ni la meta (regla 7: nada que guardar).
--   * Un eco cada vez: volver a tocarla graba otro (el de antes se va). Morir mientras escucha anula la grabación.
--   * Reproduce POSICIONES (cada 1/20 s, como el fantasma del contrarreloj, src/story/Ghost.lua), no física: nunca se
--     separa de lo que hizo él. De pie sobre algo que se mueve (un platillo de la Balanza), va con ello (la altura se
--     guarda relativa a su cara de arriba).
-- EN UNA SALA DE PUZLES (systems/Rooms; docs/design/puzzle-rooms-caves.md; el usuario lo aprobó el 2026-12-25) es un ENSAYO:
--   * Al sonar, además, LA SALA VUELVE a como estaba al tocarla (Rooms.photo / rewind), con todo a medias: el Gummy que andaba, también.
--   * Las placas y las rejas funcionan como siempre mientras escucha; solo los Activadores se apuntan. El eco pisa las placas (plate.lua) y le hace
--     a un Aplastador lo que tú (`level.echoHear`: subirlo, bajarlo, empujarlo), si hay uno en ESA casilla en ESE momento.
--   * El eco repite el sitio, no la cosa: si el Aplastador que le sirvió de peldaño ya no está, sube igual.
--   * Escucha una cada vez, y tocarla se lleva el eco que hubiera. Para tocarla otra vez hay que apartarse antes: se cuelga dos casillas por
--     encima del suelo, y saltar debajo no cuenta.
--   * Morir o salir de la sala mientras escucha lo anula, y la sala vuelve. Un marco azul dice que nada cuenta aún.
-- Arte: assets/images/mechanisms/echobell/bell-Sheet.png (3 cuadros 16x20: quieta, a la izquierda, a la derecha;
-- tools/art/world/make_echo_bell.py); colgada, hung-Sheet.png y rope.png (tools/art/world/make_belfry.py). Sonidos echoListen y echoRing (tools/sounds/props.py).
local Entity = require 'src/world/entities/base/Entity'
local Rooms = require 'src/world/systems/Rooms'

local Bell = Entity.extend(Entity, { debugColor = { 0.9, 0.7, 0.3 },
    hitbox = { outerW = 1, outerH = 1, innerW = 0.01, innerH = 0.01 } })

local S, T = GUMMY_SCALE, TILE_PX
local ART_W, ART_H = 16, 20
local STEP = 1 / 20                  -- s entre muestras
local FADE = 0.45                    -- s del fundido al volver a la campana
local GONE = 0.5                     -- s que tarda el eco en desvanecerse al terminar
local ECHO_COLOR = { 0.55, 0.85, 1 }
local GLOW_A = 0.22                  -- alfa de cada una de las 8 copias de su silueta
local AWAY_X, AWAY_Y = 1.5 * T, 2.5 * T   -- px que hay que apartarse para poder tocarla otra vez (en una sala)
local FRAME = 4                      -- px del marco del ensayo
Bell.STEP = STEP

function Bell.sizePx() return ART_W * S, ART_H * S end

function Bell:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.footY = self.row * T
    self.x, self.y = (self.col - 0.5) * T, self.footY - ART_H * S / 2
    self.state, self.t, self.flash = 'off', 0, 0
end

function Bell:onSoloStart(level)
    self.state, self.level = 'idle', level
    level.echoes = level.echoes or {}
end

function Bell:isObstacle() return false end
function Bell:canBeStomped() return false end
function Bell:canBeKnocked() return false end
function Bell:canBePushed() return false end
function Bell:canFreeze() return false end
function Bell:canBeEaten() return false end
function Bell:canBeLaunched() return false end
function Bell:isGhost() return true end
function Bell:interact() return nil end
function Bell:collect() return false end
function Bell:onBlastHit() end
function Bell:onSpecialHit() end
function Bell:netAtRest() return true end           -- (online no hace nada: nunca se envía)
function Bell:netRest() end

-- ¿El jugador la toca? (el arco entero: una casilla de ancho, desde el suelo hasta su viga)
function Bell:touching(pa)
    if not pa or pa.dying or pa.alive == false or not pa.getOuterBounds then return false end
    local b = pa:getOuterBounds()
    return b.x < self.x + T * 0.45 and b.x + b.w > self.x - T * 0.45 and b.y < self.footY and b.y + b.h > self.footY - ART_H * S
end

-- ── Grabar ──────────────────────────────────────────────────────────────────────
function Bell:startListening(pa, level)
    self.state, self.t, self.acc = 'listen', 0, STEP
    self.rec = { d = {}, ev = {}, ex = pa.x, ey = pa.y, efacing = pa.facing }
    local rec = self.rec
    -- (los golpes del jugador a los bloques: Level:playerHitTile avisa a `level.echoEar`)
    level.echoEar = function(c, r, from) rec.ev[#rec.ev + 1] = { self.t, c, r, from } end
    local rm = self:puzzleRoom(level)
    if rm then
        rec.room, level.listening = rm, self
        for _, e in ipairs(level.liveEntities or {}) do if e.dropEcho then e:dropEcho(level) end end
        Rooms.later(level, function(entities) if self.rec == rec then rec.photo = Rooms.photo(level, rm, entities, self) end end)
        level.echoHear = function(how, e) rec.ev[#rec.ev + 1] = { self.t, e.cc or e.col, e.cr or e.row, how, body = true } end
    end
    Sound.play('echoListen')
    Entity.emitFx('collect', self.x, self.footY - ART_H * S + 24)
end

-- Su sala de puzles (con una pelea de jefe en marcha no se vuelve atrás: suena como fuera de una sala)
function Bell:puzzleRoom(level)
    local rm = Rooms.of(level, self)
    return rm and rm.tiles and not Rooms.locked(level) and rm or nil
end

local function sample(rec, pa)
    local body, dy = pa.onGround and pa.standBody or nil, nil
    if rec.room and body and body.takesCell then body = nil end
    if body and body.getOuterBounds then dy = pa.y - body:getOuterBounds().y else body = nil end
    local d = rec.d
    d[#d + 1] = { x = pa.x, y = pa.y, frame = pa.frame or 3, facing = pa.facing or 1, body = body, dy = dy }
end

function Bell:stopListening(level)
    level.echoEar, level.echoHear = nil, nil
    if level.listening == self then level.listening = nil end
    self.state, self.t = 'idle', 0
end

-- Se anula (ha muerto o ha salido de la sala): la sala vuelve, salvo que ya se haya cerrado para siempre
function Bell:cancel(level)
    local rec = self.rec
    self:stopListening(level)
    self.rec = nil
    if rec and rec.photo and not rec.room.closed then
        Rooms.later(level, function(entities) if not rec.room.closed then Rooms.rewind(level, rec.room, entities, rec.photo) end end)
    end
end

-- ¿Ha salido del todo de la sala del ensayo? (asomado a la puerta, aún no: se le cerraría encima). Con 1 px de margen, el mismo con el que Rooms.lua
-- lo da por dentro de la siguiente (`wholeIn`): si no, justo en ese borde volvía a la campana con las dos salas cerradas
local function leftRoom(rec, pa)
    if not rec.room or pa.room == rec.room then return false end
    local b, rm = pa:getOuterBounds(), rec.room
    return b.x >= (rm.col - 1 + rm.w) * T - 1 or b.x + b.w <= (rm.col - 1) * T + 1 or b.y >= (rm.row - 1 + rm.h) * T - 1 or b.y + b.h <= (rm.row - 1) * T + 1
end

-- La sala de puzle en la que está se reinicia (systems/Rooms): ni escucha ni suena
function Bell:onRoomReset(level)
    if self.state == 'listen' then self:stopListening(level); self.rec = nil end
    self:dropEcho(level)
end

-- Suena: el jugador vuelve y empieza el eco
function Bell:ring(pa, level)
    local rec = self.rec
    self:stopListening(level)
    self.rec = nil
    if not rec or #rec.d < 2 then return end
    self:dropEcho(level)
    self.echo = { d = rec.d, ev = rec.ev, inRoom = rec.room ~= nil, t = 0, i = 1, len = (#rec.d - 1) * STEP, standBody = nil, gone = nil,
                  op = nil }
    level.echoes[#level.echoes + 1] = self.echo
    -- (de vuelta a la campana: donde la tocó, quieto)
    if rec.photo then
        Rooms.later(level, function(entities)
            Rooms.still(pa, rec.ex, rec.ey)
            Rooms.rewind(level, rec.room, entities, rec.photo)
        end)
    end
    pa.x, pa.y, pa.vx, pa.vy = rec.ex, rec.ey, 0, 0
    pa.facing = rec.efacing or pa.facing
    pa.standBody, pa.rideBody = nil, nil
    level.cameraCut = (level.cameraCut or 0) + 1                    -- (la cámara salta, no se desliza)
    self.flash, self.swing = FADE, 1.2
    self.inside = true                                              -- (hay que salir y volver a entrar para otra)
    Sound.play('echoRing')
end

function Bell:dropEcho(level)
    if not self.echo then return end
    for i = #(level.echoes or {}), 1, -1 do if level.echoes[i] == self.echo then table.remove(level.echoes, i) end end
    self.echo = nil
end

-- ── El eco ──────────────────────────────────────────────────────────────────────
-- Dónde va a los `t` s (interpolado entre muestras; de pie en algo que se mueve, encima de ello)
local function posAt(echo, t)
    local d = echo.d
    local k = math.max(0, math.min(#d - 1, t / STEP))
    local i = math.floor(k)
    local a, b = d[i + 1], d[math.min(#d, i + 2)]
    local f = k - i
    local x, y = a.x + (b.x - a.x) * f, a.y + (b.y - a.y) * f
    if a.body and a.body.alive ~= false then y = a.body:getOuterBounds().y + a.dy end
    return x, y, a
end
Bell.posAt = posAt

-- Lo que él le hizo a un cuerpo (un Aplastador, un Bloque sorpresa), a lo que haya ahora en esa casilla
local PUSH = { left = -1, right = 1 }
local function hitBody(level, c, r, how)
    for _, b in ipairs(level.liveEntities or {}) do
        if b.alive and b.onHeadBump and (b.cc or b.col) == c and (b.cr or b.row) == r then
            if how == 'bump' then b:onHeadBump(nil, level)
            elseif b.tryMove then b:tryMove(level, PUSH[how] or 0, how == 'pound' and 1 or 0) end
            return
        end
    end
end

function Bell:stepEcho(dt, level)
    local echo = self.echo
    if echo.gone then
        echo.gone = echo.gone + dt
        if echo.gone >= GONE then self:dropEcho(level) end
        return
    end
    echo.t = echo.t + dt
    local x, y, smp = posAt(echo, echo.t)
    echo.x, echo.y, echo.frame, echo.facing = x, y, smp.frame, smp.facing
    echo.standBody = smp.body and smp.body.alive ~= false and smp.body or nil
    -- (los golpes, en su momento: lo que aún se puede golpear cambia o se rompe, con su ruido — Level:hitTile —)
    while echo.ev[echo.i] and echo.ev[echo.i][1] <= echo.t do
        local e = echo.ev[echo.i]
        echo.i = echo.i + 1
        local how
        if e.body then hitBody(level, e[2], e[3], e[4]) else how = level:hitTile(e[2], e[3], e[4]) end
        if how == 'toggle' then
            Entity.emitFx('switch_hit', (e[2] - 1) * T, (e[3] - 1) * T)
            Sound.playAt(level:getDef(e[2], e[3]).name == 'switch_on' and 'switchOn' or 'switchOff', (e[2] - 0.5) * T, (e[3] - 0.5) * T)
        elseif how == 'break' then
            Entity.emitFx('block_break', (e[2] - 1) * T, (e[3] - 1) * T)
        end
    end
    if echo.t >= echo.len then echo.gone, echo.standBody = 0, nil end
end

-- ── Cada paso ─────────────────────────────────────────────────────────────────
function Bell:update(dt, level)
    if self.state == 'off' then return end
    self.flash = math.max(0, self.flash - dt)
    self.swing = math.max(0, (self.swing or 0) - dt)
    local pa = level.players and level.players[1]
    local touch = self:touching(pa)
    local fresh = touch and not self.inside
    if touch or not self:puzzleRoom(level) then self.inside = touch
    elseif pa and (math.abs(pa.x - self.x) > AWAY_X or math.abs(pa.y - (self.footY - ART_H * S / 2)) > AWAY_Y) then self.inside = false end
    if self.state == 'idle' then
        if fresh and not level.listening then self:startListening(pa, level) end
    elseif self.state == 'listen' then
        if not pa or pa.dying or pa.alive == false or leftRoom(self.rec, pa) then
            self:cancel(level)                                          -- (morir mientras escucha la anula)
        else
            self.t = self.t + dt
            self.acc = self.acc + dt
            if self.acc >= STEP then self.acc = self.acc - STEP; sample(self.rec, pa) end
            if self.t >= (self.props.time or 20) or (fresh and self.t > 0.3) then
                sample(self.rec, pa)
                self:ring(pa, level)
            end
        end
    end
    if self.echo then self:stepEcho(dt, level) end
end

-- Lo que le queda (0..1) mientras escucha, para la cuenta atrás sobre el jugador
function Bell:left()
    if self.state ~= 'listen' then return nil end
    return math.max(0, 1 - self.t / (self.props.time or 20))
end

-- ── Luz (el nivel es oscuro): la campana brilla un poco y el eco, más ──────────
local L1, L2 = {}, {}
local ONE, TWO = { L1 }, { L1, L2 }
function Bell:lights()
    if self.state == 'off' then return nil end
    L1.x, L1.y, L1.r, L1.color, L1.a, L1.pulse = self.x, self.footY - ART_H * S + 40, 110, { 1, 0.75, 0.35 },
        self.state == 'listen' and 0.55 or 0.3, 2
    local e = self.echo
    if not (e and e.x) then return ONE end
    local a = e.gone and (1 - e.gone / GONE) or 1
    L2.x, L2.y, L2.r, L2.color, L2.a, L2.pulse = e.x, e.y, 150, ECHO_COLOR, 0.5 * a, 3
    return TWO
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
local strip, yoke, rope
local function art(hung)
    local load = require('src/fx/SpriteStrip').load
    strip = strip or load('assets/images/mechanisms/echobell/bell-Sheet.png', ART_W)
    yoke = yoke or load('assets/images/mechanisms/echobell/hung-Sheet.png', ART_W)
    return hung and yoke or strip
end

-- COLGADA (sin suelo debajo): un yugo de madera en vez del arco de piedra, y dos sogas hasta el techo. → la y del techo, o nil = en el suelo
function Bell:hungFrom()
    if self.ceilY == nil then
        self.ceilY = false
        local level = self.level
        if level and not level:collisionAt(self.x, self.footY + T / 2) and level:getDef(self.col, self.row + 1).collision ~= 'oneway' then
            local r = self.row - 1
            while r > 0 and level:getDef(self.col, r).collision ~= 'solid' do r = r - 1 end
            self.ceilY = r * T
        end
    end
    return self.ceilY or nil
end

function Bell:renderBack(camX, camY)
    local top = self.state ~= 'off' and self:hungFrom()
    if not top then return end
    if not rope then
        rope = { img = love.graphics.newImage('assets/images/mechanisms/echobell/rope.png') }
        rope.img:setFilter('nearest', 'nearest')
        rope.quad = love.graphics.newQuad(0, 0, ART_W, ART_W, ART_W, ART_W)
    end
    love.graphics.setColor(1, 1, 1, 1)
    local x, y = math.floor(self.x - camX + 0.5) - ART_W * S / 2, self.footY - ART_H * S
    while y > top do                                                       -- (de abajo arriba; el último trozo, lo que falte)
        local h = math.min(ART_W * S, y - top)
        rope.quad:setViewport(0, ART_W - h / S, ART_W, h / S, ART_W, ART_W)
        love.graphics.draw(rope.img, rope.quad, x, math.floor(y - h - camY + 0.5), 0, S, S)
        y = y - h
    end
end

-- En una sala, el eco ES luz azul: detrás de él, su silueta (casi negro y medio transparente, en una cueva no se le veía más que la cara, y en una sala hay que
-- seguirlo con la vista)
local Edge, Silhouette, PS
local function glow(op, camX, camY, a)
    local img = op.frame == 5 and PS.rec('crouch') or PS.recOf(op, op.frame)
    Silhouette.draw(img, op.renderX - camX, op.renderY - camY, 0, PLAYER_SCALE * op.facing, PLAYER_SCALE, a, ECHO_COLOR)
end

function Bell:render(camX, camY)
    if self.state == 'off' and not EDITOR_VIEW then return end
    local x, fy = math.floor(self.x - camX + 0.5), math.floor(self.footY - camY + 0.5)
    local fr = 1
    if self.state == 'listen' or (self.swing or 0) > 0 then
        fr = math.floor(love.timer.getTime() * (self.state == 'listen' and 3 or 8)) % 2 == 0 and 2 or 3
    end
    love.graphics.setColor(1, 1, 1, 1)
    art(self:hungFrom() ~= nil):draw(fr, x, fy - ART_H * S / 2, 0, S, S)
    local e = self.echo
    if e and e.x then
        e.op = e.op or require('src/player/OnlinePlayer'):new('echo', '', ECHO_COLOR)
        e.op.ghost = true
        local fade = e.gone and (1 - e.gone / GONE) or math.min(1, e.t / 0.25)
        e.op:applyData({ x = e.x, y = e.y, frame = e.frame, facing = e.facing, isSpectator = true })
        if not Edge then Edge, Silhouette, PS = require 'src/fx/Edge', require 'src/fx/Silhouette', require 'src/player/PlayerSprite' end
        if fade > 0.05 then
            if e.inRoom then Edge.direct(glow, e.op, camX, camY, fade * GLOW_A) end
            e.op:render(camX, camY)
        end
    end
end

-- El marco del ensayo: el borde de la sala o, si no cabe entera, el de la pantalla
local function renderFrame(rm, camX, camY)
    local x0, y0 = math.max(0, math.floor((rm.col - 1) * T - camX)), math.max(0, math.floor((rm.row - 1) * T - camY))
    local x1, y1 = math.min(WINDOW_W, math.floor((rm.col - 1 + rm.w) * T - camX)), math.min(WINDOW_H, math.floor((rm.row - 1 + rm.h) * T - camY))
    for i, a in ipairs({ 0.85, 0.35 }) do                                  -- (una línea clara y, por dentro, otra más suave)
        local d = (i - 1) * FRAME
        local w, h = x1 - x0 - 2 * d, y1 - y0 - 2 * d
        if w <= 2 * FRAME or h <= 2 * FRAME then return end
        love.graphics.setColor(ECHO_COLOR[1], ECHO_COLOR[2], ECHO_COLOR[3], a)
        love.graphics.rectangle('fill', x0 + d, y0 + d, w, FRAME)
        love.graphics.rectangle('fill', x0 + d, y1 - d - FRAME, w, FRAME)
        love.graphics.rectangle('fill', x0 + d, y0 + d + FRAME, FRAME, h - 2 * FRAME)
        love.graphics.rectangle('fill', x1 - d - FRAME, y0 + d + FRAME, FRAME, h - 2 * FRAME)
    end
end

-- Por encima de todo: el fundido al volver y la cuenta atrás sobre el jugador (rectángulos duros)
function Bell:renderOverlay(camX, camY, viewer)
    if self.state == 'listen' and self.rec and self.rec.room then renderFrame(self.rec.room, camX, camY) end
    local left = self:left()
    if left and viewer and not viewer.dying then
        local w = 56
        local bx, by = math.floor(viewer.x - camX - w / 2), math.floor(viewer.y - camY - 92)
        love.graphics.setColor(0.05, 0.05, 0.1, 0.8); love.graphics.rectangle('fill', bx - 2, by - 2, w + 4, 10)
        love.graphics.setColor(ECHO_COLOR[1], ECHO_COLOR[2], ECHO_COLOR[3], 1)
        love.graphics.rectangle('fill', bx, by, math.floor(w * left + 0.5), 6)
    end
    if self.flash > 0 then
        love.graphics.setColor(0.8, 0.95, 1, self.flash / FADE * 0.8)
        love.graphics.rectangle('fill', 0, 0, WINDOW_W, WINDOW_H)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

local function drawIcon(x, y, s) art():draw(1, x + s / 2, y + s / 2, 0, s / 20, s / 20) end

return {
    name = 'echobell', label = 'Campana del Eco', category = 'Mecanismos', class = Bell, awake = true,
    description = 'Solo en un jugador. Al tocarla escucha unos segundos; al sonar, el jugador vuelve a ella y su ECO repite '
               .. 'lo que hizo: pesa en las balanzas, golpea los Activadores y bloques que él golpeó y hace su ruido. '
               .. 'Volver a tocarla mientras escucha la hace sonar antes. En una sala de puzles es un ensayo: al sonar, la sala '
               .. 'vuelve a como estaba al tocarla, y el eco también pisa placas y mueve Aplastadores (cuélgala dos casillas por '
               .. 'encima del suelo). Online no sale.',
    defaults = { movement = 'static' }, hide = 'all',
    props = {
        { key = 'time', kind = 'number', label = 'Escucha (s)', group = 'Campana', default = 20, min = 3, max = 60, step = 0.5,
          help = 'Lo más que graba; volver a tocarla la hace sonar antes' },
    },
    editor = { draw = drawIcon },
}
