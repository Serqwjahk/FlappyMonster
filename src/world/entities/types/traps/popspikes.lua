-- LOS PINCHOS RETRÁCTILES (docs/design/puzzle-rooms.md § 7): dos pinchos del juego (con el aspecto del nivel: SpikeSkins) que un
-- Activador mete y saca. Se ponen en la casilla vacía de encima del suelo (`dir` 'up') o de debajo del techo ('down').
--   * Siguen a la señal, no a sus cambios: `out` (por defecto) = fuera mientras esté en OFF; sin él, al revés.
--   * Salir avisa RISE_T s (`rise`: asoman las puntas y no hacen nada); esconderse es al momento.
--   * Fuera dañan al jugador como los pinchos de casilla (la misma caja: Level._spikeHitbox) y para las entidades son una pared
--     de pinchos (`spikeWall`). No son sólidos.
-- Arte: la placa, assets/images/traps/popspikes/ (tools/art/world/make_trailgummy.py). Sonidos: tools/sounds/trailgummy.py.
local Entity     = require 'src/world/entities/base/Entity'
local SpikeSkins = require 'src/world/level/SpikeSkins'

local P = Entity.extend(Entity, { debugColor = { 1, 0.4, 0.4 },
    hitbox = { outerW = 1, outerH = 0.5, innerW = 1, innerH = 0.5 } })
P.wantsLevel = true                  -- (solo dibujo: el aspecto de los pinchos del nivel)

local T, H, S = TILE_PX, TILE_PX / 2, GUMMY_SCALE
local RISE_T  = 0.25                 -- s de aviso
local TIPS    = 12                   -- px de punta que asoman avisando
P.RISE_T = RISE_T

function P.sizePx() return T, T end
function P:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.down = self.props.dir == 'down'
    self.y = (self.row - 1) * T + (self.down and H / 2 or T - H / 2)
    self.state, self.deadTimer, self.started = 'in', 0, false
end
function P:isBodyDisabled() return true end
function P:isObstacle() return false end
function P:canBeStomped() return false end
function P:canBeKnocked() return false end
function P:canBeLaunched() return false end
function P:canBePushed() return false end
function P:canFreeze() return false end
function P:canBeEaten() return false end
function P:spikeWall() return self.alive and self.state == 'out' end

local LevelMod
function P:getHazardBoxes()
    if self.state ~= 'out' then return nil end
    LevelMod = LevelMod or package.loaded['src/world/level/Level'] or require('src/world/level/Level')
    local hb = self._hb
    if not hb then hb = { { part = 'spike' }, { part = 'spike' } }; self._hb = hb end
    for i = 1, 2 do
        local b = hb[i]
        b.x, b.y, b.w, b.h = LevelMod._spikeHitbox((self.col - 1) * T + (i - 1) * H, self.y - H / 2, H, self.down and 1 or 0)
    end
    return hb
end

function P:updateCustom(dt, level)
    self.levelRef = level
    self.deadTimer = self.deadTimer + dt
    local want = (self.props.out ~= false) ~= level:signal(self.props.id or 1)
    if not want then
        if self.state ~= 'in' then
            self.state, self.deadTimer = 'in', 0
            Sound.play('popSpikesIn')
        end
    elseif self.state == 'in' then
        self.state, self.deadTimer = self.started and 'rise' or 'out', 0      -- (los que empiezan fuera ya lo están)
    elseif self.state == 'rise' and self.deadTimer >= RISE_T - 1e-6 then
        self.state, self.deadTimer = 'out', 0
        Sound.play('popSpikesOut')
        Entity.emitFx('jump_dust', self.x, self.y)
    end
    self.started = true
    return true
end

-- ── Dibujo ──────────────────────────────────────────────────────────────────────
local plate
local function drawPlate(frame, x, y, k, flip)
    plate = plate or require('src/fx/SpriteStrip').load('assets/images/traps/popspikes/popspikes-Sheet.png', 16)
    love.graphics.setColor(1, 1, 1, 1)
    plate:draw(frame, x, y, 0, k, flip and -k or k)
end
local function drawSpikes(skin, x, y, h, down)
    local k = h / SpikeSkins.width(skin)
    love.graphics.setColor(1, 1, 1, 1)
    for i = 0, 1 do SpikeSkins.draw(skin, x + i * h, down and y + h or y, 0, k, down and -k or k) end
end

-- (los pinchos, detrás de los bloques: lo que aún no ha salido lo tapa el suelo)
function P:renderBack(camX, camY)
    local rise = self.state == 'out' and H or self.state == 'rise' and TIPS or 0
    if EDITOR_VIEW then rise = self.props.out ~= false and H or TIPS end
    if rise == 0 then return end
    local y = self.down and (self.row - 1) * T - H + rise or self.row * T - rise
    drawSpikes(SpikeSkins.of(self.levelRef), math.floor((self.col - 1) * T - camX), math.floor(y - camY), H, self.down)
end
function P:render(camX, camY)
    if EDITOR_VIEW then self:renderBack(camX, camY) end                      -- (el editor solo dibuja `render`)
    drawPlate(self.state == 'in' and 1 or 2, math.floor((self.col - 0.5) * T - camX), math.floor((self.row - 0.5) * T - camY), S, self.down)
end

return {
    name = 'popspikes', near = true, label = 'Pinchos retráctiles', category = 'Trampas', class = P,
    description = 'Pinchos que un Activador mete y saca (herramienta Conectar). Al salir avisan un cuarto de segundo. Colócalos en la casilla '
               .. 'vacía de encima del suelo (o de debajo del techo).',
    defaults = { movement = 'static' }, hide = 'all',
    activatable = true, needsLink = true,
    props = {
        { key = 'out', kind = 'bool', label = 'Fuera mientras esté en OFF', group = 'Pinchos retráctiles', default = true,
          help = 'Desmarcado: empiezan escondidos y salen cuando su Activador se enciende' },
        { key = 'dir', kind = 'enum', label = 'Salen hacia', group = 'Pinchos retráctiles', default = 'up',
          options = { { value = 'up', label = 'Arriba (del suelo)' }, { value = 'down', label = 'Abajo (del techo)' } } },
    },
    editor = { draw = function(x, y, s)
        drawSpikes(nil, x, y + s / 2, s / 2, false)
        drawPlate(2, x + s / 2, y + s / 2, s / 16)
    end },
}
