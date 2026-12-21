-- src/world/entities/base/HandItem.lua
-- BASE de los OBJETOS DE MANO QUE SE USAN (el Casco y los Power-ups; el usuario, 2026-12-21: «tendríamos que hacer a los
-- powerups cargables y usables similar al casco»). Se cargan y se lanzan como la Caja pequeña (hereda su física), no se
-- rompen de un golpe, y con uno en las manos MANTENER AGACHADO lo usa (rasgo `wearable`: systems/Carry).
--   · VALIOSOS (`valuable`): la Boca de piedra (door.lua, `source = 'toll'`) los acepta como pago → `eaten()`.
--   · UNO SOLO A LA VEZ (el usuario: que nadie se quede atascado, pero que no se pueda usar uno y pagar con otro igual):
--     el objeto vuelve a su sitio, `respawn` s después, SOLO cuando el que había ya no existe: destruido (pinchos, lava,
--     fuera del nivel), comido por la Boca, o USADO y ya gastado (se acabó el efecto, se rompió el casco, murió o se fue
--     quien lo llevaba). Mientras alguien lo tiene puesto, el objeto espera en 'gone' con el reloj parado.
-- Un tipo pone: applyTo(pa) (lo que hace al usarlo), activeOn(pa) (¿le dura todavía?) y, si quiere, canUse(pa).
local Entity   = require 'src/world/entities/base/Entity'
local SmallBox = require('src/world/entities/types/items/box')[2].class

local HandItem = Entity.extend(SmallBox, { debugColor = { 0.95, 0.75, 0.2 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })

HandItem.solidFull = false               -- (la Caja lo es; esto no ocupa sitio: Level:boxTaken, pushOutOfCell)
HandItem.wearable  = true
HandItem.valuable  = true
HandItem.BREAK_LAND, HandItem.BREAK_WALL = math.huge, math.huge
HandItem.weight, HandItem.PUSH_K = 0.5, 0
function HandItem:isSolidBody() return false end
function HandItem:pushable() return false end
function HandItem:isObstacle() return false end
function HandItem:onPound() return false end
function HandItem:onBlastHit() end
-- (la Caja espera a que su sitio quede libre porque es SÓLIDA; esto no: con una cinta o alguien al lado no volvía nunca)
function HandItem:homeBlocked() return false end

function HandItem:canUse(pa) return not pa.dying end
function HandItem:applyTo(pa) end
function HandItem:activeOn(pa) return false end

-- Fuera de juego hasta que toque volver (la cuenta de `respawn`: Entity:updateCommonStates)
local function away(self, user)
    if self.carriedBy then self.carriedBy.carrying = nil end
    self.carriedBy, self.carrierIdx, self.carryPrevState = nil, 0, nil
    self.user = user
    self.state, self.deadTimer, self.vx, self.vy = 'gone', 0, 0, 0
end

function HandItem:onWear(pa)
    self:applyTo(pa)
    away(self, pa)
end

function HandItem:eaten()
    Entity.emitFx('block_break', self.x - self.outerW / 2, self.y - self.outerH / 2)
    away(self, nil)
end

local function inUse(self, level)
    if not self:activeOn(self.user) then return false end
    for _, pa in ipairs(level.players or {}) do if pa == self.user then return true end end
    return false                                              -- (se fue de la partida)
end

function HandItem:updateCommonStates(dt, level)
    if self.state == 'gone' and self.user then
        if inUse(self, level) then self.deadTimer = 0; return true end
        self.user = nil
    end
    return SmallBox.updateCommonStates(self, dt, level)
end

function HandItem:shown() return self.state == 'rest' or self.state == 'carried' or self.state == 'spawning' end

return HandItem
