-- LA PLACA DE PRESIÓN (docs/design/puzzle-rooms.md § 6): una FUENTE (campo `source` del tipo: Level:setSource / sourceOn): su
-- casilla está encendida o apagada, como un Activador ON/OFF, y enciende lo mismo que él (herramienta Conectar: puertas,
-- Aplastadores, congeladores, Bloques ON/OFF…). Se coloca en la casilla VACÍA de encima del suelo y no es sólida.
--   * La pisa lo que tenga los pies en ella (FOOT px de abajo, MID px del centro): un jugador, un enemigo que ande, una caja,
--     una bomba, el Gummy del camino (`presses`), un Aplastador PARADO en su casilla y el ECO de la Campana. No lo que vuela, ni los
--     jefes, ni lo que se lleva en las manos.
--   * `hold` (por defecto): encendida mientras la pisen; se suelta HOLD_OFF s después de irse el último (un saltito no
--     parpadea). `latch`: pisada una vez, se queda hasta que se reinicie su sala.
-- Solo decide donde se decide la partida (`level.canBreak`).
-- Arte: assets/images/mechanisms/plate/ (tools/art/world/make_trailgummy.py). Sonidos: tools/sounds/trailgummy.py.
local Entity = require 'src/world/entities/base/Entity'

local Plate = Entity.extend(Entity, { debugColor = { 1, 0.5, 0.4 },
    hitbox = { outerW = 0.75, outerH = 0.2, innerW = 0.01, innerH = 0.01 } })

local T, S     = TILE_PX, GUMMY_SCALE
local FOOT     = 12                  -- px de abajo de la casilla en los que cuentan unos pies
local MID      = 48                  -- px del centro que hay que pisar
local HOLD_OFF = 0.1                 -- s sin nadie para soltarse

function Plate.sizePx() return T, T end
function Plate:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.state, self.offT = 'up', 0
end
function Plate:isGhost() return true end
function Plate:interact() return nil end
function Plate:canBePushed() return false end
function Plate:netAtRest() return true end
function Plate:netRest() end

local B = {}
local function feetIn(self, b)
    local feet, floor = b.y + b.h, self.row * T
    return feet >= floor - FOOT and feet <= floor + 4 and b.x < self.x + MID / 2 and b.x + b.w > self.x - MID / 2
end
local function feetOn(self, o) return feetIn(self, o:getOuterBounds(B)) end

-- ¿Quién la pisa? → un jugador (el primero), true (otra cosa) o nil
function Plate:presser(level)
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false and feetOn(self, pa) then return pa end
    end
    for _, ec in ipairs(level.echoes or {}) do
        if ec.x and not ec.gone and feetIn(self, require('src/player/PlayerAdventure').outerBoxAt(ec.x, ec.y)) then return true end
    end
    local x0, x1 = self.x - MID / 2, self.x + MID / 2
    for _, e in ipairs(level.liveEntities or {}) do
        -- (`plainBox`: su caja, la normal, centrada en su x: de lado, lejos — casi todas —, fuera sin mirar más)
        local hw = e.plainBox and not e.takesCell and e.outerW / 2
        if not (hw and (e.x - hw >= x1 or e.x + hw <= x0)) and e ~= self and e.alive and e.def then
            if e.takesCell and e.cc then                                     -- (el Aplastador: parado y en esta casilla)
                if e.state == 'rest' and e.cc == self.col and e.cr == self.row then return true end
            elseif (e.def.category == 'Enemigos' or e.carryable or e.moves or e.presses) and not e.def.boss and not e.flying
                   and e.state ~= 'carried' and e.state ~= 'reserve' and not tostring(e.state):find('^dead')
                   and not (e.isGhost and e:isGhost()) and feetOn(self, e) then
                return true
            end
        end
    end
end

function Plate:press(level, on, byPlayer)
    self.state = on and 'down' or 'up'
    Sound.play(on and 'platePress' or 'plateRelease')
    if on then self:footFx('jump_dust') end
    Entity.emitFx('signal', (self.col - 1) * T, (self.row - 1) * T)
    level:setSource(self.col, self.row, on, byPlayer)
end

function Plate:updateCustom(dt, level)
    if level.canBreak == false then return true end
    local who = self:presser(level)
    if who then
        self.offT = 0
        if self.state == 'up' then self:press(level, true, who ~= true) end
    elseif self.state == 'down' and self.props.mode ~= 'latch' then
        self.offT = self.offT + dt
        if self.offT >= HOLD_OFF - 1e-6 then self:press(level, false) end
    end
    return true
end

function Plate:onRoomReset(level) level:setSource(self.col, self.row, false) end

local sheet
function Plate:render(camX, camY)
    sheet = sheet or require('src/fx/SpriteStrip').load('assets/images/mechanisms/plate/plate-Sheet.png', 16)
    love.graphics.setColor(1, 1, 1, 1)
    sheet:draw(self.state == 'down' and 2 or 1, math.floor(self.x - camX + 0.5), math.floor((self.row - 0.5) * T - camY + 0.5), 0, S, S)
end

return {
    name = 'plate', near = true, label = 'Placa de presión', category = 'Mecanismos', class = Plate,
    description = 'Se enciende al pisarla (jugador, enemigo, caja, bomba, Aplastador parado). Conéctala como un Activador '
               .. '(herramienta Conectar, K) a puertas, Aplastadores, Bloques ON/OFF… Colócala en la casilla vacía de encima del suelo.',
    defaults = { movement = 'static' }, hide = 'all',
    source = true,
    props = {
        { key = 'mode', kind = 'enum', label = 'Encendida', group = 'Placa', default = 'hold',
          options = { { value = 'hold', label = 'Mientras la pisen' }, { value = 'latch', label = 'Se queda pulsada' } },
          help = 'La que se queda pulsada solo se suelta al reiniciar su sala' },
    },
    editor = { sprite = 'assets/images/mechanisms/plate/plate-Sheet.png', frameW = 16 },
}
