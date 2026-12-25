-- LO QUE SE COLOCA CASILLA A CASILLA (el Aplastador — crusher.lua — y el Bloque esquina — corner.lua —; docs/gameplay/puzzle-rooms.md): un cubo
-- de una casilla, SIN FÍSICA (ni gravedad, ni viento, ni cintas), que el jugador mueve de una en una:
--   * un cabezazo desde abajo lo sube una casilla (`onHeadBump`, PlayerCollision);
--   * un ground pound encima lo baja una, con el jugador montado (`onPound`, Interactions);
--   * andar contra su costado PUSH_T s, con los pies en algo A SU ALTURA, lo mueve una de lado (`pushBy`, PlayerCollision):
--     una casilla más alto que el suelo del jugador es una pared (el usuario, 2026-12-24).
-- Atraviesa las plataformas que se cruzan; lo para todo lo sólido (`cellFree`). Si no puede moverse, tiembla y suena sordo.
-- `cc`, `cr` = la casilla en la que está (o a la que va): dos nunca van a la misma. Solo se mueve donde se decide la partida (`level.canBreak`):
-- los niveles de puzles son de un jugador. Estados de la base: rest → slide → rest.
-- GEMELOS (docs/design/puzzle-rooms-mountains.md): dos del mismo tipo con el mismo número en `twin`, en la misma sala, son hermanos (`brother`): cada
-- casilla que mueves uno la hace el otro con izquierda y derecha cambiadas. Si él no puede, tiembla y el tuyo se mueve solo; si no puede el tuyo, no se
-- mueve ninguno; si él está a medias de algo, ninguno (así nunca cambian de distancia sin querer). Lanzados, cada uno va por su cuenta.
-- Un tipo nuevo: `updateBlock(dt, level)` en cada paso, y `canMove(level)` si a ratos no se deja mover.
local Entity = require 'src/world/entities/base/Entity'
local Rooms = require 'src/world/systems/Rooms'

local CellBlock = Entity.extend(Entity, { debugColor = { 1, 0.8, 0.3 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
CellBlock.solidFull  = true
CellBlock.takesCell  = true          -- (`flying` — no cae — pero ocupa su sitio: nada reaparece dentro — Level:boxTaken)
CellBlock.moves      = true          -- (quien va encima se mueve con él: Entities.solidBodies)
CellBlock.wantsLevel = true

local T        = TILE_PX
local PUSH_T   = 0.2                 -- s empujando de lado para que se mueva
local SLIDE_T  = 0.15                -- s que tarda una casilla
local STUCK_T  = 0.25                -- s de temblor cuando no puede
local FLOOR    = 4                   -- px: su base y los pies de quien lo empuja, a la misma altura
local INSET    = 4                   -- px: las muestras de una casilla no tocan las de al lado
CellBlock.PUSH_T, CellBlock.SLIDE_T, CellBlock.INSET = PUSH_T, SLIDE_T, INSET

function CellBlock.sizePx() return T, T end

function CellBlock:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.outerW, self.outerH, self.innerW, self.innerH = T, T, T, T
    self.cc, self.cr = self.col, self.row
    self.x, self.y = (self.cc - 0.5) * T, (self.cr - 0.5) * T
    self.state, self.deadTimer = 'rest', 0
    self.pushT, self.stuckT = 0, 0
end

function CellBlock:getOuterBounds(into) return Entity.box(into, self.x - T / 2, self.y - T / 2, T, T) end
function CellBlock:getInnerBounds(into) return self:getOuterBounds(into) end
function CellBlock:isSolidBody() return self.alive end
function CellBlock:canBeStomped() return false end
function CellBlock:canBeKnocked() return false end
function CellBlock:canBeLaunched() return false end
function CellBlock:canFreeze() return false end
function CellBlock:canBeEaten() return false end
function CellBlock:isBodyDisabled() return true end
function CellBlock:collect() return false end
function CellBlock:interact() return nil end
function CellBlock:canMove() return true end

local EB, PB = {}, {}

-- ── Dónde cabe ──────────────────────────────────────────────────────────────────
-- ¿Hay algo sólido en la casilla? Tiles (los de un solo sentido no), cuerpos sólidos, otro Aplastador que esté o vaya
-- a ella, el borde de su sala y, colocándolo (no embistiendo), jugadores y enemigos: no se mete encima de nadie
-- (`swept` = embistiendo: lo que ya ha despedido no lo para; `gone` = quien se está yendo de ella). Si lo tapa una entidad, la 2.ª respuesta es cuál
function CellBlock:cellFree(level, c, r, swept, gone)
    if c < 1 or r < 1 or c > level.tileW or r > level.tileH then return false end
    local rm = Rooms.of(level, self)                          -- (nunca sale de su sala)
    if rm and not Rooms.containsCell(rm, c, r) then return false end
    local x0, y0 = (c - 1) * T, (r - 1) * T
    for i = 0, 2 do
        for j = 0, 2 do
            local x, y = x0 + INSET + i * (T / 2 - INSET), y0 + INSET + j * (T / 2 - INSET)
            if level:collisionAt(x, y) then return false end
            local o = level:bodyAt(x, y, self)
            -- (la lista de cuerpos es del principio del paso: lo que acaba de romper aún está en ella)
            if o and o ~= gone and not o.oneway and not (swept and swept[o]) and not (o.isSolidBody and not o:isSolidBody()) then return false, o end
        end
    end
    for _, e in ipairs(level.liveEntities or {}) do
        if e ~= self and e.alive and e.cc == c and e.cr == r then return false, e end
    end
    return swept ~= nil or not level:boxTaken(x0 + INSET, y0 + INSET, T - 2 * INSET, T - 2 * INSET, self, gone)
end

-- Su hermano: el ÚNICO otro de su tipo con su número en su sala. Con uno explotado, o con tres iguales, no hay hermanos: es uno cualquiera
function CellBlock:brother(level)
    local n = self.props.twin or 0
    if n == 0 then return nil end
    local rm, found = Rooms.of(level, self), nil
    for _, e in ipairs(level.liveEntities or {}) do
        if e ~= self and e.alive and e.def == self.def and e.props.twin == n and Rooms.of(level, e) == rm then
            if found then return nil end
            found = e
        end
    end
    return found
end

function CellBlock:shiver(sound)
    self.stuckT = STUCK_T
    Sound.play(sound)
end

function CellBlock:slideBy(dc, dr)
    self.fromX, self.fromY = self.x, self.y
    self.cc, self.cr = self.cc + dc, self.cr + dr
    self.state, self.deadTimer, self.stuckT = 'slide', 0, 0
end

-- Una casilla hacia (dc, dr), y su hermano la suya en espejo. false = no cabe (tiembla); nil = su hermano está a medias: aún no
function CellBlock:tryMove(level, dc, dr)
    if self.state ~= 'rest' or not level or level.canBreak == false then return false end
    local bro = self:brother(level)
    if bro and bro.state ~= 'rest' then return nil end
    if not self:canMove(level) or not self:cellFree(level, self.cc + dc, self.cr + dr) then
        self:shiver('crusherStuck')
        return false
    end
    self:slideBy(dc, dr)
    Sound.play('crusherPush')
    if bro then
        if bro:canMove(level) and bro:cellFree(level, bro.cc - dc, bro.cr + dr, nil, self) then bro:slideBy(-dc, dr)
        else bro:shiver('twinStuck') end
    end
    return true
end

-- ── Lo que le hace el jugador ───────────────────────────────────────────────────
function CellBlock:onHeadBump(pa, level) self:tryMove(level, 0, -1) end

-- Dos juntos: solo el que está bajo el centro del jugador; con el centro en el aire, el que lo sostiene
function CellBlock:onPound(pa)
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
function CellBlock:pushBy(pa, dx)
    local b, ob = self:getOuterBounds(EB), pa:getOuterBounds(PB)
    if math.abs(ob.y + ob.h - (b.y + b.h)) > FLOOR then return 0 end
    self.pushDir = dx > 0 and 1 or -1
    if self.state == 'rest' then pa.pushPoseT = 0.15 end
    return 0
end

function CellBlock:stepPush(dt, level)
    local dir = self.pushDir
    self.pushDir = nil
    if not dir or dir ~= self.lastPush then self.pushT, self.pushDone = 0, false end
    self.lastPush = dir
    if not dir or self.state ~= 'rest' or self.pushDone then return end
    self.pushT = self.pushT + dt
    if self.pushT >= PUSH_T - 1e-6 then
        self.pushT = 0
        if self:tryMove(level, dir, 0) == false then self.pushDone = true end      -- (un golpe sordo por empujón)
    end
end

-- Cada paso: lo que empujan de lado y, moviéndose, el deslizarse hasta su casilla
function CellBlock:updateBlock(dt, level)
    self.levelRef = level
    self.deadTimer = self.deadTimer + dt
    self.stuckT = math.max(0, self.stuckT - dt)
    self:stepPush(dt, level)
    if self.state ~= 'slide' then return end
    local tx, ty = (self.cc - 0.5) * T, (self.cr - 0.5) * T
    local k = math.min(1, self.deadTimer / SLIDE_T)
    self.x = self.fromX + (tx - self.fromX) * k
    self.y = self.fromY + (ty - self.fromY) * k
    if k >= 1 then self.x, self.y, self.state, self.deadTimer = tx, ty, 'rest', 0 end
end
function CellBlock:updateCustom(dt, level) self:updateBlock(dt, level); return true end

-- (lo que tiembla al dibujarse, en px)
function CellBlock:shakeX() return self.stuckT > 0 and ((math.floor(self.deadTimer * 30) % 2 == 0) and -2 or 2) or 0 end

-- ── Red ─────────────────────────────────────────────────────────────────────────
function CellBlock:netAtRest() return self.state == 'rest' and self.cc == self.col and self.cr == self.row end
function CellBlock:netRest() self:init() end

return CellBlock
