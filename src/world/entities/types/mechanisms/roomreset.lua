-- EL BOTÓN DE REINICIO DE SALA (docs/design/puzzle-rooms.md § 4): un poste con la flecha en redondo. Con el jugador a su
-- lado enseña el botón de ARRIBA (la etiqueta de los carteles importantes: HintBubble.drawTag); al pulsarlo, la sala en la que
-- ESTÁ el poste vuelve a estar como al principio (AdventureState:resetRoom → src/world/systems/Rooms.lua). Con ARRIBA y no
-- al tocarlo, para que nadie la reinicie sin querer de un salto. No choca ni hace nada más; online no hay salas.
-- Arte: assets/images/mechanisms/roomreset/ (tools/art/world/make_crusher.py).
local Entity = require 'src/world/entities/base/Entity'
local Bubble = require 'src/ui/HintBubble'
local Rooms = require 'src/world/systems/Rooms'

local RoomReset = Entity.extend(Entity, { debugColor = { 0.3, 0.9, 0.8 },
    hitbox = { outerW = 0.8, outerH = 1, innerW = 0.01, innerH = 0.01 } })

RoomReset.wantsLevel = true

local T, S = TILE_PX, GUMMY_SCALE

function RoomReset.sizePx() return T, T end
function RoomReset:init() self.moving, self.flying, self.vx, self.vy, self.state, self.show = false, true, 0, 0, 'idle', 0 end
function RoomReset:isGhost() return true end                 -- (no se toca, no se pisa, no se empuja)
function RoomReset:canBePushed() return false end
function RoomReset:updateCustom() return true end
function RoomReset:netAtRest() return true end
function RoomReset:netRest() end

-- ¿Lo puede usar `pa`? A una casilla de lado, a su altura y dentro de la misma sala (y sin una pelea de jefe en marcha)
function RoomReset:near(pa)
    return pa ~= nil and not pa.dying and pa.alive ~= false and self.room ~= nil and pa.room == self.room
           and math.abs(pa.x - self.x) <= T and math.abs(pa.y - self.y) <= T * 1.2
           and not (self.levelRef and Rooms.locked(self.levelRef))
end

-- El que `pa` puede usar ahora (el más cercano), de una lista de entidades, o nil
function RoomReset.usable(list, pa)
    local best, bd
    for _, e in ipairs(list or {}) do
        if e.def and e.def.name == 'roomreset' and e:near(pa) then
            local d = math.abs(e.x - pa.x)
            if not bd or d < bd then best, bd = e, d end
        end
    end
    return best
end

local sheet, mark
local function art()
    if not sheet then
        sheet = require('src/fx/SpriteStrip').load('assets/images/mechanisms/roomreset/roomreset-Sheet.png', 16)
        mark = love.graphics.newImage('assets/images/mechanisms/roomreset/mark.png')
        mark:setFilter('nearest', 'nearest')
    end
    return sheet
end

function RoomReset:render(camX, camY)
    love.graphics.setColor(1, 1, 1, 1)
    art():draw((self.show or 0) > 0 and 2 or 1, math.floor(self.x - camX + 0.5), math.floor(self.y - camY + 0.5), 0, S, S)
end

function RoomReset:renderOverlay(camX, camY, viewer, dt)
    self.show = Bubble.fade(self.show, self:near(viewer) and not (viewer.carrying ~= nil), dt)
    art()
    Bubble.drawTag(self.x - camX, self.y - T / 2 - camY, self.show, mark)
end

return {
    name = 'roomreset', label = 'Botón de reinicio de sala', category = 'Mecanismos', class = RoomReset,
    description = 'A su lado, con ARRIBA, la SALA DE PUZLE en la que está vuelve a estar como al principio (bloques y objetos); '
               .. 'las demás salas no cambian. Colócalo dentro de la sala, cerca de su entrada.',
    defaults = { movement = 'static' }, hide = 'all',
    editor = { sprite = 'assets/images/mechanisms/roomreset/roomreset-Sheet.png', frameW = 16 },
}
