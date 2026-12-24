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
-- Arte: assets/images/mechanisms/echobell/bell-Sheet.png (3 cuadros 16x20: quieta, a la izquierda, a la derecha;
-- tools/art/world/make_echo_bell.py). Sonidos echoListen y echoRing (tools/sounds/props.py).
local Entity = require 'src/world/entities/base/Entity'

local Bell = Entity.extend(Entity, { debugColor = { 0.9, 0.7, 0.3 },
    hitbox = { outerW = 1, outerH = 1, innerW = 0.01, innerH = 0.01 } })

local S, T = GUMMY_SCALE, TILE_PX
local ART_W, ART_H = 16, 20
local STEP = 1 / 20                  -- s entre muestras
local FADE = 0.45                    -- s del fundido al volver a la campana
local GONE = 0.5                     -- s que tarda el eco en desvanecerse al terminar
local ECHO_COLOR = { 0.55, 0.85, 1 }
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
    Sound.play('echoListen')
    Entity.emitFx('collect', self.x, self.footY - ART_H * S + 24)
end

local function sample(rec, pa)
    local body, dy = pa.onGround and pa.standBody or nil, nil
    if body and body.getOuterBounds then dy = pa.y - body:getOuterBounds().y else body = nil end
    local d = rec.d
    d[#d + 1] = { x = pa.x, y = pa.y, frame = pa.frame or 3, facing = pa.facing or 1, body = body, dy = dy }
end

function Bell:stopListening(level)
    level.echoEar = nil
    self.state, self.t = 'idle', 0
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
    self.echo = { d = rec.d, ev = rec.ev, t = 0, i = 1, len = (#rec.d - 1) * STEP, standBody = nil, gone = nil,
                  op = nil }
    level.echoes[#level.echoes + 1] = self.echo
    -- (de vuelta a la campana: donde la tocó, quieto)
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
        local how = level:hitTile(e[2], e[3], e[4])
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
    self.inside = touch
    if self.state == 'idle' then
        if fresh then self:startListening(pa, level) end
    elseif self.state == 'listen' then
        if not pa or pa.dying or pa.alive == false then
            self:stopListening(level); self.rec = nil                   -- (morir mientras escucha la anula)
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
local strip
local function art()
    strip = strip or require('src/fx/SpriteStrip').load('assets/images/mechanisms/echobell/bell-Sheet.png', ART_W)
    return strip
end

function Bell:render(camX, camY)
    if self.state == 'off' and not EDITOR_VIEW then return end
    local x, fy = math.floor(self.x - camX + 0.5), math.floor(self.footY - camY + 0.5)
    local fr = 1
    if self.state == 'listen' or (self.swing or 0) > 0 then
        fr = math.floor(love.timer.getTime() * (self.state == 'listen' and 3 or 8)) % 2 == 0 and 2 or 3
    end
    love.graphics.setColor(1, 1, 1, 1)
    art():draw(fr, x, fy - ART_H * S / 2, 0, S, S)
    local e = self.echo
    if e and e.x then
        e.op = e.op or require('src/player/OnlinePlayer'):new('echo', '', ECHO_COLOR)
        e.op.ghost = true
        local fade = e.gone and (1 - e.gone / GONE) or math.min(1, e.t / 0.25)
        e.op:applyData({ x = e.x, y = e.y, frame = e.frame, facing = e.facing, isSpectator = true })
        if fade > 0.05 then e.op:render(camX, camY) end
    end
end

-- Por encima de todo: el fundido al volver y la cuenta atrás sobre el jugador (rectángulos duros)
function Bell:renderOverlay(camX, camY, viewer)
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
               .. 'Volver a tocarla mientras escucha la hace sonar antes. Online no sale.',
    defaults = { movement = 'static' }, hide = 'all',
    props = {
        { key = 'time', kind = 'number', label = 'Escucha (s)', group = 'Campana', default = 20, min = 3, max = 60, step = 0.5,
          help = 'Lo más que graba; volver a tocarla la hace sonar antes' },
    },
    editor = { draw = drawIcon },
}
