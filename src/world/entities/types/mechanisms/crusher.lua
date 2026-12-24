-- EL APLASTADOR (el usuario, 2026-12-24; docs/design/puzzle-rooms.md § 5): un cubo de cara feliz, SIN FÍSICA (ni gravedad,
-- ni viento, ni cintas), que el jugador coloca CASILLA A CASILLA:
--   * un cabezazo desde abajo lo sube una casilla (`onHeadBump`, PlayerCollision);
--   * un ground pound encima lo baja una, con el jugador montado (`onPound`, Interactions);
--   * andar contra su costado PUSH_T s, con los pies en algo, lo mueve una de lado (`pushBy`, PlayerCollision).
-- Atraviesa las plataformas que se cruzan; lo para todo lo sólido (`cellFree`). Si no puede moverse, tiembla y suena sordo.
-- `cc`, `cr` = la casilla en la que está (o a la que va): dos Aplastadores nunca van a la misma. Solo se mueve donde se
-- decide la partida (`level.canBreak`): los niveles de puzles son de un jugador.
-- Arte: assets/images/mechanisms/crusher/ (tools/art/world/make_crusher.py). Sonidos: tools/sounds/crusher.py.
local Entity = require 'src/world/entities/base/Entity'
local SpriteStrip = require 'src/fx/SpriteStrip'

local Crusher = Entity.extend(Entity, { debugColor = { 1, 0.8, 0.3 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
Crusher.solidFull  = true
Crusher.moves      = true            -- (quien va encima se mueve con él: Entities.solidBodies)
Crusher.wantsLevel = true

local T, S     = TILE_PX, GUMMY_SCALE
local PUSH_T   = 0.2                 -- s empujando de lado para que se mueva
local SLIDE_T  = 0.15                -- s que tarda una casilla
local STUCK_T  = 0.25                -- s de temblor cuando no puede
local INSET    = 4                   -- px: las muestras de una casilla no tocan las de al lado
local DIRS = { right = { 1, 0 }, left = { -1, 0 }, up = { 0, -1 }, down = { 0, 1 } }
local ARROW = { right = 1, left = 2, up = 3, down = 4 }
Crusher.PUSH_T, Crusher.SLIDE_T = PUSH_T, SLIDE_T

function Crusher.sizePx() return T, T end

function Crusher:init()
    self.moving, self.flying, self.vx, self.vy = false, false, 0, 0
    self.outerW, self.outerH, self.innerW, self.innerH = T, T, T, T
    self.dir = DIRS[self.props.dir] and self.props.dir or 'right'
    self.cc, self.cr = self.col, self.row
    self.x, self.y = (self.cc - 0.5) * T, (self.cr - 0.5) * T
    self.state, self.deadTimer = 'rest', 0
    self.pushT, self.stuckT = 0, 0
end

function Crusher:getOuterBounds(into) return Entity.box(into, self.x - T / 2, self.y - T / 2, T, T) end
function Crusher:getInnerBounds(into) return self:getOuterBounds(into) end
function Crusher:isSolidBody() return self.alive end
function Crusher:canBeStomped() return false end
function Crusher:canBeKnocked() return false end
function Crusher:canBeLaunched() return false end
function Crusher:canFreeze() return false end
function Crusher:canBeEaten() return false end
function Crusher:isBodyDisabled() return true end
function Crusher:collect() return false end
function Crusher:interact() return nil end

-- ── Dónde cabe ──────────────────────────────────────────────────────────────────
-- ¿Hay algo sólido en la casilla? Tiles (los de un solo sentido no), cuerpos sólidos, otro Aplastador que esté o vaya
-- a ella y, colocándolo (no embistiendo), jugadores y enemigos: no se mete encima de nadie
function Crusher:cellFree(level, c, r, charging)
    if c < 1 or r < 1 or c > level.tileW or r > level.tileH then return false end
    local x0, y0 = (c - 1) * T, (r - 1) * T
    for i = 0, 2 do
        for j = 0, 2 do
            local x, y = x0 + INSET + i * (T / 2 - INSET), y0 + INSET + j * (T / 2 - INSET)
            if level:collisionAt(x, y) then return false end
            local o = level:bodyAt(x, y, self)
            if o and not o.oneway then return false end
        end
    end
    for _, e in ipairs(level.liveEntities or {}) do
        if e ~= self and e.alive and e.cc == c and e.cr == r then return false end
    end
    return charging or not level:boxTaken(x0 + INSET, y0 + INSET, T - 2 * INSET, T - 2 * INSET, self)
end

-- Una casilla hacia (dc, dr). false = no cabe (tiembla)
function Crusher:tryMove(level, dc, dr)
    if self.state ~= 'rest' or not level or level.canBreak == false then return false end
    if not self:cellFree(level, self.cc + dc, self.cr + dr) then
        self.stuckT = STUCK_T
        Sound.play('crusherStuck')
        return false
    end
    self.fromX, self.fromY = self.x, self.y
    self.cc, self.cr = self.cc + dc, self.cr + dr
    self.state, self.deadTimer, self.stuckT = 'slide', 0, 0
    Sound.play('crusherPush')
    return true
end

-- ── Lo que le hace el jugador ───────────────────────────────────────────────────
function Crusher:onHeadBump(pa, level) self:tryMove(level, 0, -1) end

-- Dos juntos: solo el que está bajo el centro del jugador; con el centro en el aire, el que lo sostiene
function Crusher:onPound(pa)
    local level = self.levelRef
    local b, ob = self:getOuterBounds(), pa:getOuterBounds()
    if math.abs(ob.y + ob.h - b.y) > 4 or ob.x + ob.w <= b.x or ob.x >= b.x + b.w then return false end
    if not (pa.x >= b.x and pa.x < b.x + b.w) then
        if pa.standBody ~= self then return true end
        local under = level and level:bodyAt(pa.x, b.y + 8, self)
        if under and under.onPound then return true end
    end
    self:tryMove(level, 0, 1)
    return true
end

-- Andando contra su costado (cada paso): apunta hacia dónde; se decide en updateCustom. 0 = el jugador se queda en su cara
function Crusher:pushBy(pa, dx)
    self.pushDir = dx > 0 and 1 or -1
    if self.state == 'rest' then pa.pushPoseT = 0.15 end
    return 0
end

function Crusher:stepPush(dt, level)
    local dir = self.pushDir
    self.pushDir = nil
    if not dir or dir ~= self.lastPush then self.pushT, self.pushDone = 0, false end
    self.lastPush = dir
    if not dir or self.state ~= 'rest' or self.pushDone then return end
    self.pushT = self.pushT + dt
    if self.pushT >= PUSH_T - 1e-6 then
        self.pushT = 0
        if not self:tryMove(level, dir, 0) then self.pushDone = true end      -- (un golpe sordo por empujón)
    end
end

function Crusher:updateCustom(dt, level)
    self.levelRef = level
    self.deadTimer = self.deadTimer + dt
    self.stuckT = math.max(0, self.stuckT - dt)
    self:stepPush(dt, level)
    if self.state == 'slide' then
        local tx, ty = (self.cc - 0.5) * T, (self.cr - 0.5) * T
        local k = math.min(1, self.deadTimer / SLIDE_T)
        self.x = self.fromX + (tx - self.fromX) * k
        self.y = self.fromY + (ty - self.fromY) * k
        if k >= 1 then self.x, self.y, self.state, self.deadTimer = tx, ty, 'rest', 0 end
    end
    return true
end

-- ── Red ─────────────────────────────────────────────────────────────────────────
function Crusher:netAtRest() return self.state == 'rest' and self.cc == self.col and self.cr == self.row end
function Crusher:netRest() self:init() end

-- ── Dibujo ──────────────────────────────────────────────────────────────────────
local body, arrows
function Crusher.loadAssets()
    if body then return end
    body = SpriteStrip.load('assets/images/mechanisms/crusher/crusher-Sheet.png', 16)
    arrows = SpriteStrip.load('assets/images/mechanisms/crusher/arrow-Sheet.png', 8)
end

-- (cuadros: 1 feliz, 2 empujado, 3 y 4 furioso, 5 atascado)
function Crusher:frameNow()
    if self.stuckT > 0 then return 5 end
    return self.state == 'slide' and 2 or 1
end

local function drawAt(frame, dir, x, y, k)
    Crusher.loadAssets()
    love.graphics.setColor(1, 1, 1, 1)
    body:draw(frame, x, y, 0, k, k)
    arrows:draw(ARROW[dir] or 1, x, y + 3 * k, 0, k, k)              -- (hacia dónde sale lanzado, en la barriga)
end

function Crusher:render(camX, camY)
    local dx = 0
    if self.stuckT > 0 then dx = (math.floor(self.stuckT * 30) % 2 == 0) and -2 or 2 end
    drawAt(self:frameNow(), self.dir, math.floor(self.x - camX) + dx, math.floor(self.y - camY), S)
end

return {
    name = 'crusher', label = 'Aplastador', category = 'Mecanismos', class = Crusher,
    description = 'Cubo sin gravedad que el jugador empuja casilla a casilla (cabezazo: sube; ground pound: baja; andando: de '
               .. 'lado). Su Activador conectado lo LANZA hacia su flecha: rompe muros agrietados y bloques rompibles. '
               .. 'Ponlo dentro de una Sala de puzle para que se pueda recolocar.',
    defaults = { movement = 'static' }, hide = 'all',
    activatable = true, needsLink = true,
    props = {
        { key = 'dir', kind = 'enum', label = 'Sale hacia', group = 'Aplastador', default = 'right',
          options = { { value = 'right', label = 'Derecha' }, { value = 'left', label = 'Izquierda' },
                      { value = 'up', label = 'Arriba' }, { value = 'down', label = 'Abajo' } },
          help = 'Al lanzarlo su Activador. La flecha de su barriga lo enseña' },
    },
    editor = { draw = function(x, y, s)
        drawAt(1, 'right', x + s / 2, y + s / 2, s / 16)
    end },
}
