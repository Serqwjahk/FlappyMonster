-- src/world/entities/base/Spurt.lua
-- LO QUE SALE DE UN PILAR A RATOS (niveles Flappy, la Tundra: docs/design/flappy-zone-5-tundra.md): el pincho de hielo
-- (traps/icespike.lua) y el chorro de frío (traps/frostjet.lua). La casilla de la entidad es la PRIMERA que ocupa al salir; su raíz está
-- en el lado contrario a `side`, pegada al pilar. Con su propio reloj, siempre igual:
--   'rest'  dentro, `rest` s: se le ve la punta (no hace nada)      'warn'  asoma y tiembla, WARN_T s
--   'out'   fuera OUT_T s: crece en GROW_T, se recoge en BACK_T     'broken' roto por la ráfaga, BROKEN s (solo si `breaks`)
-- El tipo pone sus tiempos, su media anchura (HW), `onTouch(pa)` y su tira de dibujo: cuadros de 16x16 hacia ABAJO: raíz, medio, punta;
-- y su COSTRA (drawBase), que lo agarra al pilar: siempre puesta, quieta y por encima (el usuario, 2026-12-23: «se ven flotando o
-- desconectados del pilar»).
local Entity = require 'src/world/entities/base/Entity'
local Boss   = require 'src/world/entities/base/Boss'

local Spurt = Entity.extend(Entity, { debugColor = { 0.6, 0.9, 1 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
Spurt.WARN_T, Spurt.OUT_T, Spurt.GROW_T, Spurt.BACK_T, Spurt.BROKEN = 0.7, 1.2, 0.12, 0.25, 4
Spurt.HW = 20
Spurt.TIP = 8                        -- px que asoma avisando
Spurt.HEAR = 9                       -- casillas a las que se oye
-- La voz de lo que sale (src/audio/Voices.lua): dura lo que está fuera, con la fuerza que lleva
function Spurt.outVoice(id) return { id, loop = true, level = function(self) return self:reach() / self:full() end } end
Spurt.DIRS = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }

local S = 4
local ROOT = 4                       -- px de arte que la raíz de lo que sale se mete en el pilar, bajo la costra
Spurt.BASE_IN = 10                   -- y los de la costra (cuadro de 16x16): el resto sobresale
function Spurt.sizePx() return TILE_PX, TILE_PX end

function Spurt:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state, self.deadTimer = 'rest', self.props.first or 0
end
function Spurt:canBeStomped() return false end
function Spurt:canBeKnocked() return false end
function Spurt:canFreeze() return false end
function Spurt:isObstacle() return false end
function Spurt:isGhost() return true end
function Spurt:interact() return nil end

function Spurt:dir() local d = Spurt.DIRS[self.props.side] or Spurt.DIRS.up; return d[1], d[2] end
function Spurt:full() return (self.props.len or 3) * TILE_PX end
-- px que sobresale ahora
function Spurt:reach()
    if self.state ~= 'out' then return 0 end
    local t = self.deadTimer
    return self:full() * math.max(0, math.min(1, t / self.GROW_T, (self.OUT_T - t) / self.BACK_T))
end
-- Lo que ocupa, desde la raíz (la punta, un poco más corta que lo que se ve)
function Spurt:box()
    local T, ux, uy = TILE_PX, self:dir()
    local cx, cy = (self.col - 0.5) * T, (self.row - 0.5) * T
    local L = math.max(0, self:reach() - 10)
    if uy ~= 0 then
        local y0 = cy - uy * T / 2
        return { x = cx - self.HW, y = uy > 0 and y0 or y0 - L, w = self.HW * 2, h = L }
    end
    local x0 = cx - ux * T / 2
    return { x = ux > 0 and x0 or x0 - L, y = cy - self.HW, w = L, h = self.HW * 2 }
end
Spurt.burstBounds = Spurt.box

function Spurt:heard(level)
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and math.abs(pa.x - (self.col - 0.5) * TILE_PX) < Spurt.HEAR * TILE_PX then return true end
    end
    return false
end
-- El reloj, `t` s más adelante: ¿estará fuera? → por qué parte de su salida va (0-1) o false (lo leen los pilotos de las pruebas)
function Spurt:outIn(t)
    local rest = self.props.rest or 1.6
    local at = self.state == 'rest' and self.deadTimer - rest - self.WARN_T or self.state == 'warn' and self.deadTimer - self.WARN_T
               or self.state == 'out' and self.deadTimer or -math.huge
    at = at + t
    if at < 0 then return false end
    local k = at % (self.OUT_T + rest + self.WARN_T) / self.OUT_T
    return k < 1 and k
end

function Spurt:onTouch() end
local function touches(self, pa) return self.state == 'out' and Boss.overlap(self:box(), pa:getInnerBounds()) end
Spurt.touches = touches
function Spurt:onSpecialHit()
    if not self.breaks or (self.state ~= 'out' and self.state ~= 'warn') then return false end
    local b = self:box()
    self.state, self.deadTimer = 'broken', 0
    Sound.play('iceBreak')
    Entity.emitFx('ice_shatter', b.x + b.w / 2, b.y + b.h / 2)
    return true
end

function Spurt:updateCustom(dt, level)
    if not level then return true end
    self.deadTimer = self.deadTimer + dt
    local st, t = self.state, self.deadTimer
    -- (recogido ya aquí, puede seguir fuera en la pantalla de alguien: lo dice `touches`; roto, para nadie)
    if st ~= 'broken' and not self.grab then self:touching(level, touches, self.onTouch) end
    if st == 'rest' then
        if t >= (self.props.rest or 1.6) then
            self.state, self.deadTimer = 'warn', 0
            if self:heard(level) then Sound.play(self.warnSound) end
        end
    elseif st == 'warn' then
        if t >= self.WARN_T then
            self.state, self.deadTimer = 'out', 0
            if self.outSound and self:heard(level) then Sound.play(self.outSound) end
        end
    elseif st == 'out' then
        if t >= self.OUT_T then self.state, self.deadTimer = 'rest', 0 end
    elseif st == 'broken' then
        if t >= self.BROKEN then self.state, self.deadTimer = 'rest', 0 end
    end
    return true
end

function Spurt:debugBoxes()
    local b = self:box()
    b.kind = 'hurt'
    return { b }
end

-- Dibuja `px` px de la tira saliendo de la raíz: la punta en el extremo; lo que falta queda dentro del pilar
local cut
-- La raíz en pantalla (el borde de su casilla que toca el pilar) y el giro de un dibujo que mira hacia abajo
function Spurt:rootAt(camX, camY)
    local ux, uy = self:dir()
    return math.floor((self.col - 0.5) * TILE_PX - ux * TILE_PX / 2 - camX), math.floor((self.row - 0.5) * TILE_PX - uy * TILE_PX / 2 - camY),
           uy > 0 and 0 or uy < 0 and math.pi or ux > 0 and -math.pi / 2 or math.pi / 2
end
function Spurt:drawBase(image, camX, camY)
    local x, y, a = self:rootAt(camX, camY)
    love.graphics.draw(image, x, y, a, S, S, 8, Spurt.BASE_IN)
end
function Spurt:drawOut(strip, first, px, camX, camY, shake)
    local L = math.floor(px / S)
    if L <= 0 then return end
    local x, y, a = self:rootAt(camX, camY)
    L = L + ROOT
    cut = cut or love.graphics.newQuad(0, 0, 16, 16, 16, 16)
    local iw, ih = strip.image:getDimensions()
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.rotate(a)
    local n = math.ceil(L / 16)
    for i = 0, n - 1 do                                    -- (i = 0: la punta)
        local h = math.min(16, L - i * 16)
        local f = first + ((i == 0 and 2) or (i == n - 1 and n > 1 and 0) or 1)
        cut:setViewport(f * 16, 16 - h, 16, h, iw, ih)
        love.graphics.draw(strip.image, cut, -8 * S + (shake or 0), (L - ROOT - i * 16 - h) * S, 0, S, S)
    end
    love.graphics.pop()
end
function Spurt:onScreen(camX)
    local x = (self.col - 0.5) * TILE_PX - camX
    return x > -self:full() - TILE_PX and x < WINDOW_W + self:full() + TILE_PX
end

function Spurt.props(group)
    return {
        { key = 'side', kind = 'enum', label = 'Sale hacia', group = group, default = 'up',
          options = { { value = 'up', label = 'Arriba' }, { value = 'down', label = 'Abajo' }, { value = 'left', label = 'La izquierda' }, { value = 'right', label = 'La derecha' } },
          help = 'Su pilar, en la casilla de al lado, en sentido contrario' },
        { key = 'len', kind = 'int', label = 'Largo (casillas)', group = group, default = 3, min = 1, max = 10, step = 1 },
        { key = 'rest', kind = 'number', label = 'Dentro (s)', group = group, default = 1.6, min = 0.3, max = 10, step = 0.1 },
        { key = 'first', kind = 'number', label = 'Adelantado (s)', group = group, default = 0, min = 0, max = 10, step = 0.1,
          help = 'Para que varios no vayan a la vez' },
    }
end

return Spurt
