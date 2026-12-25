-- EL BLOQUE LANZADOR (idea del usuario, 2026-12-25; docs/design/puzzle-rooms-jungle.md): «como un trampolín, pero un bloque, y bastante más
-- fuerte», que solo dispara con un Activador lejano: no se puede estar en los dos sitios a la vez. Una casilla sólida, a ras de suelo: cada vez que
-- CAMBIA su señal lanza hacia arriba a los jugadores que estén de pie en ella (unas 10 casillas, sin daño y con sus dos saltos por gastar).
-- Sin nadie encima dispara al aire. No lanza cajas ni enemigos: se quedan donde están.
-- El golpe es del estado `fire` (FIRE_T s: lo ve el cliente, que predice su lanzamiento — `interact` → 'launch' —); `spent` es solo la losa que baja.
-- Arte: assets/images/mechanisms/launcher/ (tools/art/world/make_jungle_puzzle.py). Sonido: launcherFire (tools/sounds/crusher.py).
local Entity = require 'src/world/entities/base/Entity'

local Launcher = Entity.extend(Entity, { debugColor = { 1, 0.65, 0.2 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
Launcher.solidFull = true

local T, S = TILE_PX, GUMMY_SCALE
local FIRE_T  = 0.1                  -- s en los que lanza a quien tiene encima
local SPENT_T = 0.3                  -- s que tarda la losa en volver
local POWER   = 2.55                 -- × la velocidad del salto

function Launcher.sizePx() return T, T end
function Launcher:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.state, self.deadTimer, self.lastSig = 'rest', 0, nil
end
function Launcher:isSolidBody() return self.alive end
function Launcher:canBeStomped() return false end
function Launcher:canBeKnocked() return false end
function Launcher:canBeLaunched() return false end
function Launcher:canFreeze() return false end
function Launcher:canBeEaten() return false end
function Launcher:isBodyDisabled() return true end

-- (el primer paso solo apunta cómo estaba su señal: el nivel no empieza con un disparo)
function Launcher:updateCustom(dt, level)
    self.deadTimer = self.deadTimer + dt
    local sig, was = level:signal(self.props.id or 1), self.lastSig
    self.lastSig = sig
    if was ~= nil and sig ~= was and level.canBreak ~= false then
        self.state, self.deadTimer = 'fire', 0
        Sound.play('launcherFire')
        Entity.emitFx('gp_start', self.x, self.y - T / 2)
    elseif self.state == 'fire' and self.deadTimer >= FIRE_T - 1e-6 then self.state, self.deadTimer = 'spent', 0
    elseif self.state == 'spent' and self.deadTimer >= SPENT_T - 1e-6 then self.state, self.deadTimer = 'rest', 0 end
    return true
end

-- (una consulta sin efectos: el cliente la usa para predecir. Ya lanzado deja de estar de pie en él)
function Launcher:interact(pa)
    if self.state == 'fire' and pa.standBody == self and pa.onGround then
        return 'launch', 0, -math.abs(ADV_JUMP_VEL) * (tonumber(self.props.power) or POWER), 2
    end
end
function Launcher:onLaunch() Sound.play('trampoline') end

function Launcher:netAtRest() return self.state == 'rest' end
function Launcher:netRest() self.state, self.deadTimer = 'rest', 0 end

-- ── Dibujo ──────────────────────────────────────────────────────────────────────
local LOOK = { rest = 1, fire = 2, spent = 3 }
local sheet
local function drawAt(frame, x, y, k)
    sheet = sheet or require('src/fx/SpriteStrip').load('assets/images/mechanisms/launcher/launcher-Sheet.png', 16)
    love.graphics.setColor(1, 1, 1, 1)
    sheet:draw(frame, x, y - 4 * k, 0, k, k)                                 -- (cuadros de 16x24: la casilla son los 16 px de abajo)
end
function Launcher:render(camX, camY) drawAt(LOOK[self.state] or 1, math.floor(self.x - camX), math.floor(self.y - camY), S) end

return {
    name = 'launcher', label = 'Bloque lanzador', category = 'Mecanismos', class = Launcher,
    description = 'Bloque sólido que, cada vez que cambia su Activador, lanza muy alto a los jugadores que tenga encima. Ponlo a ras de suelo y '
               .. 'su Activador lejos: que lo golpee un Aplastador.',
    defaults = { movement = 'static' }, hide = 'all',
    activatable = true, needsLink = true,
    props = {
        { key = 'power', kind = 'number', label = 'Potencia', group = 'Bloque lanzador', default = POWER, min = 1, max = 4, step = 0.05,
          help = 'Por la velocidad del salto. A 2.55, unas 10 casillas' },
    },
    editor = { draw = function(x, y, s) drawAt(1, x + s / 2, y + s / 2, s / 16) end },
}
