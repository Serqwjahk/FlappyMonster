-- EL IMÁN (el usuario, 2026-12-25; docs/design/puzzle-rooms-frozen-coast.md): una herradura atornillada, maciza, con la boca hacia `dir`. ENCENDIDO tira de
-- todo Aplastador que tenga en línea delante, por lejos que esté, hasta el primer muro; APAGADO lo suelta donde vaya (0.6.76, docs/design/magnets-rework.md); su Activador lo enciende y lo apaga (`on` = cómo empieza), y uno
-- mismo puede llevar varios, unos encendidos y otros apagados: una palanca.
-- Aquí solo se dice hacia dónde mira y si está encendido (`pulls`). Ir hacia él, apartar a quien estorbe, quedarse sujeto: es de lo que se mueve casilla a
-- casilla (base/CellBlock.lua: `seenBy`, `magnetNow`, `stepMagnet`), que le avisa cuando lo está llamando (`calling`).
-- Estados: off ⇄ on ⇄ call (llamando a alguien). La línea de puntas que se ve delante (`reachNow`) es lo que llama: solo dibujo.
-- Arte: assets/images/mechanisms/magnet/ (tools/art/world/make_magnet.py). Sonidos: magnetOn, magnetOff, magnetClank, magnetLoop (tools/sounds/crusher.py).
local Entity = require 'src/world/entities/base/Entity'
local Rooms  = require 'src/world/systems/Rooms'

local Magnet = Entity.extend(Entity, { debugColor = { 1, 0.35, 0.35 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
Magnet.solidFull  = true
Magnet.wantsLevel = true
Magnet.voices = { call = { 'magnetLoop', loop = true, volume = 0.5 } }           -- (zumba solo mientras llama a alguien: src/audio/Voices.lua)

local T, S   = TILE_PX, GUMMY_SCALE
local CALL_T = 0.1                   -- s que sigue zumbando desde el último aviso
local LOOK_T = 6                     -- cada cuántos dibujos se vuelve a mirar hasta dónde llega
local FAR    = 200                   -- casillas
local DIRS = { right = { 1, 0 }, left = { -1, 0 }, up = { 0, -1 }, down = { 0, 1 } }
local ROW  = { right = 0, left = 3, up = 6, down = 9 }                            -- (sus tres cuadros: dormido, despierto, llamando)
local TURN = { right = 0, left = math.pi, up = -math.pi / 2, down = math.pi / 2 }

function Magnet.sizePx() return T, T end
function Magnet:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.outerW, self.outerH, self.innerW, self.innerH = T, T, T, T
    self.x, self.y = (self.col - 0.5) * T, (self.row - 0.5) * T
    self.dir = DIRS[self.props.dir] and self.props.dir or 'right'
    self.dx, self.dy = DIRS[self.dir][1], DIRS[self.dir][2]
    self.state, self.deadTimer, self.callT, self.lit = 'off', 0, 0, nil
    self.reach, self.lookIn = 0, 0
end
function Magnet:getOuterBounds(into) return Entity.box(into, self.x - T / 2, self.y - T / 2, T, T) end
function Magnet:getInnerBounds(into) return self:getOuterBounds(into) end
function Magnet:isSolidBody() return self.alive end
function Magnet:isGhost() return true end             -- (no se toca como un enemigo: solo choca)
function Magnet:interact() return nil end
function Magnet:canBeStomped() return false end
function Magnet:canBeKnocked() return false end
function Magnet:canBeLaunched() return false end
function Magnet:canFreeze() return false end
function Magnet:canBeEaten() return false end
function Magnet:isBodyDisabled() return true end

-- ¿Está encendido?
function Magnet:pulls(level) return (self.props.on ~= false) ~= level:signal(self.props.id or 1) end
-- (lo dice, en cada paso, el Aplastador al que está llamando)
function Magnet:calling() self.callT = CALL_T end

function Magnet:updateCustom(dt, level)
    self.levelRef = level
    self.deadTimer = self.deadTimer + dt
    self.callT = math.max(0, self.callT - dt)
    local on, was = self:pulls(level), self.lit
    self.lit = on
    if was ~= nil and on ~= was then                    -- (el primer paso solo apunta cómo estaba: el nivel no empieza con un chasquido)
        Sound.play(on and 'magnetOn' or 'magnetOff')
        self.lookIn = 0
    end
    local st = not on and 'off' or self.callT > 0 and 'call' or 'on'
    if st ~= self.state then self.state, self.deadTimer = st, 0 end
    return true
end

function Magnet:netAtRest() return self.state == (self.props.on ~= false and 'on' or 'off') end
function Magnet:netRest() self.state, self.deadTimer = self.props.on ~= false and 'on' or 'off', 0 end

-- ── Dibujo ──────────────────────────────────────────────────────────────────────
-- Las casillas a las que llega: hasta el primer muro, lo sólido que no se deja llamar o el borde de su sala
function Magnet:reachNow()
    local level = self.levelRef
    self.lookIn = self.lookIn - 1
    if self.lookIn > 0 or not level then return self.reach end
    self.lookIn = LOOK_T
    local rm, n = Rooms.of(level, self), 0
    while n < FAR do
        local c, r = self.col + self.dx * (n + 1), self.row + self.dy * (n + 1)
        if c < 1 or r < 1 or c > level.tileW or r > level.tileH or (rm and not Rooms.containsCell(rm, c, r)) then break end
        local x, y = (c - 0.5) * T, (r - 0.5) * T
        if level:collisionAt(x, y) then break end
        local o = level:bodyAt(x, y, self)
        if o and not o.oneway and not o.magnetic then break end
        n = n + 1
    end
    self.reach = n
    return n
end

local sheet, points
local function drawAt(frame, x, y, k)
    sheet = sheet or require('src/fx/SpriteStrip').load('assets/images/mechanisms/magnet/magnet-Sheet.png', 16)
    love.graphics.setColor(1, 1, 1, 1)
    sheet:draw(frame, x, y, 0, k, k)
end
-- (la línea, detrás de todo; llamando a alguien, más viva y más rápida)
function Magnet:renderBack(camX, camY)
    if self.state == 'off' or EDITOR_VIEW then return end
    points = points or require('src/fx/SpriteStrip').load('assets/images/mechanisms/magnet/pull-Sheet.png', 16)
    local call = self.state == 'call'
    local frame = math.floor(self.deadTimer * (call and 16 or 5)) % 4 + 1
    love.graphics.setColor(1, 1, 1, call and 0.95 or 0.6)
    for i = 1, self:reachNow() do
        points:draw(frame, math.floor(self.x + self.dx * i * T - camX), math.floor(self.y + self.dy * i * T - camY), TURN[self.dir], S, S)
    end
    love.graphics.setColor(1, 1, 1, 1)
end
function Magnet:render(camX, camY)
    local look = self.state == 'call' and 3 or self.state == 'on' and 2 or 1
    if EDITOR_VIEW then look = self.props.on ~= false and 2 or 1 end
    drawAt(ROW[self.dir] + look, math.floor(self.x - camX), math.floor(self.y - camY), S)
end

return {
    name = 'magnet', label = 'Imán', category = 'Mecanismos', class = Magnet,
    description = 'Sólido y fijo. Encendido, atrae a todo Aplastador que tenga en línea delante de su boca, por lejos que esté, hasta el primer muro, y lo '
               .. 'sujeta; apagado, lo suelta en la casilla en la que esté entrando. Si dos lo ven, gana el más cercano. A un jugador lo aparta sin hacerle daño. Su Activador lo enciende y lo apaga; el mismo puede llevar varios.',
    defaults = { movement = 'static' }, hide = 'all',
    activatable = true,
    props = {
        { key = 'dir', kind = 'enum', label = 'Mira hacia', group = 'Imán', default = 'right',
          options = { { value = 'right', label = 'Derecha' }, { value = 'left', label = 'Izquierda' },
                      { value = 'up', label = 'Arriba' }, { value = 'down', label = 'Abajo' } },
          help = 'Hacia dónde tiene la boca: por ahí llama' },
        { key = 'on', kind = 'bool', label = 'Empieza encendido', group = 'Imán', default = true,
          help = 'Desmarcado: apagado hasta que su Activador cambie' },
    },
    editor = { draw = function(x, y, s) drawAt(2, x + s / 2, y + s / 2, s / 16) end },
}
