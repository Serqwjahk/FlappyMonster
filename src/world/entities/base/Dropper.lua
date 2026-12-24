-- src/world/entities/base/Dropper.lua
-- LO QUE SUELTA ALGO DESDE ARRIBA (niveles Flappy, la Taiga: docs/design/flappy-zone-4-taiga.md): la rama nevada (traps/snowbranch.lua)
-- y la rampa de troncos (traps/logchute.lua). La entidad es el SITIO de donde cae, quieta; la carga cae a plomo dentro de ella:
--   'ready'  cargada, hasta que `wantsDrop(level)` diga que sí        'warn'  tiembla WARN_T s
--   'fall'   cae: `loadPos()` sale solo de `deadTimer` (igual en todas partes)
--   'hit'    ha dado con algo en `hitY` (HIT_T s, sin tocar a nadie)  'empty' vacía `REST` s, y otra vez 'ready'
-- El tipo pone: sus medidas (WARN_T, REST, HW, HH, DY), `wantsDrop`, `onPlayer(pa)` → true si le dio (entonces la carga acaba ahí),
-- `land(level, what)` (sonido y partículas; what = 'ground' | 'player' | 'umbrella' | 'burst' | 'body') y su dibujo.
-- CAE ENCIMA DE UN CUERPO que lo pida: una entidad con `onDropped(dropper, caja)` → true se queda la carga (el Talapinos, con la nieve).
-- El PARAGUAS lo para todo aquí (PlayerPowerups: umbrellaSheds), y la ráfaga deshace lo que cae.
local Entity = require 'src/world/entities/base/Entity'
local Boss   = require 'src/world/entities/base/Boss'
local Mud    = require 'src/world/systems/FlightMud'
local Seen   = require 'src/world/systems/Seen'

local Dropper = Entity.extend(Entity, { debugColor = { 0.85, 0.95, 1 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
Dropper.G, Dropper.V0 = 1400, 60         -- px/s² y px/s de salida
Dropper.WARN_T, Dropper.HIT_T, Dropper.REST = 0.5, 0.3, 4
Dropper.HW, Dropper.HH = 44, 20          -- media caja de la carga (px)
Dropper.DY = 0                           -- de dónde sale: px por debajo del centro de su casilla
Dropper.COLS = 2                         -- casillas de ancho del sitio (desde la suya, a la derecha)

function Dropper.sizePx() return TILE_PX, TILE_PX end

function Dropper:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state, self.deadTimer = 'ready', self.props.first or 0
    self.gave = setmetatable({}, { __mode = 'k' })
    self.x0, self.y0 = (self.col - 1 + self.COLS / 2) * TILE_PX, (self.row - 0.5) * TILE_PX + self.DY
end
function Dropper:canBeStomped() return false end
function Dropper:canBeKnocked() return false end
function Dropper:canFreeze() return false end
function Dropper:isObstacle() return false end
function Dropper:interact() return nil end
function Dropper:isGhost() return self.state ~= 'fall' end

-- El centro de la carga (px del nivel)
function Dropper:loadPos()
    if self.state == 'fall' then
        local t = self.deadTimer
        return self.x0, self.y0 + self.V0 * t + self.G * t * t / 2
    end
    return self.x0, self.state == 'hit' and self.hitY or self.y0
end
function Dropper:loadBox()
    local x, y = self:loadPos()
    return { x = x - self.HW, y = y - self.HH, w = self.HW * 2, h = self.HH * 2 }
end
Dropper.burstBounds = Dropper.loadBox        -- (lo que toca la ráfaga: PlayerFlight.updateBursts)

-- ¿Hay algún jugador a menos de `cols` casillas a los lados (y por debajo)?
function Dropper:playerNear(level, cols)
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false and math.abs(pa.x - self.x0) < cols * TILE_PX and pa.y > self.y0 then return true end
    end
    return false
end

function Dropper:wantsDrop() return false end
function Dropper:onPlayer() return true end
function Dropper:land() end

function Dropper:finish(level, what)
    local _, y = self:loadPos()
    self.hitY = y
    self.state, self.deadTimer = 'hit', 0
    self:land(level, what)
end

-- Se vuelve a llenar ya, sin esperar a REST (el jefe que la necesita). → true si estaba vacía
function Dropper:reload()
    if self.state ~= 'empty' then return false end
    self.state, self.deadTimer = 'ready', 0
    return true
end
-- s desde que avisa hasta que la carga ha bajado `d` px
function Dropper:timeTo(d)
    local V, G = self.V0, self.G
    return self.WARN_T + (math.sqrt(V * V + 2 * G * math.max(0, d)) - V) / G
end

function Dropper:onSpecialHit()
    if self.state ~= 'fall' then return false end
    self:finish(self.levelRef, 'burst')
    return true
end

function Dropper:touchesGround(level)
    local x, y = self:loadPos()
    local b = y + self.HH
    if b >= (level.mud and Mud.surfaceY(level) + self.HH or level.heightPx + self.HH * 2) then return true end
    for _, k in ipairs({ -0.7, 0, 0.7 }) do
        if level:isEnemySolidAt(x + k * self.HW, b) then return true end
    end
    return false
end

-- LA CARGA QUE SE QUEDA ENCIMA (la nieve): un tipo la enciende con `grab = Dropper.catch` y entonces no se mira en el paso de la entidad sino
-- en el del jugador (PlayerFlight: lo predice el cliente). A cada uno, una vez por carga (`gave`)
local falling
function Dropper:forget() for pa in pairs(self.gave) do self.gave[pa] = nil end end
function Dropper:catch(pa, level, again)
    if again then return (pa.snowLoad or 0) <= 0 and self:onPlayer(pa) end       -- (si ya la tiene, no otra vez)
    if self.gave[pa] or not Seen.now(level, self, falling, pa) then return false end
    self.gave[pa] = true
    local shed = pa.umbrellaSheds and pa:umbrellaSheds(self:loadBox().y) and 'umbrella'
    if not shed and require('src/world/systems/Racket').ready(pa) then pa.racketT = 0.25; shed = 'burst' end
    local got = not shed and self:onPlayer(pa) or false
    if (shed or got) and self.state == 'fall' then self:finish(level, shed or 'player') end
    if level.predicted then self.tookY = self.hitY end
    return got
end
-- Cliente en línea: la que ya le ha caído a él no sigue cayendo mientras llega la foto que lo dice
function Dropper:afterNet()
    if self.state ~= 'fall' then self.tookY = nil; self:forget()
    elseif self.tookY then self.state, self.deadTimer, self.hitY = 'hit', self.HIT_T, self.tookY end
end

falling = function(self, pa) return self.state == 'fall' and Boss.overlap(self:loadBox(), pa:getOuterBounds()) end

function Dropper:updateCustom(dt, level)
    if not level then return true end
    self.levelRef = level
    self.deadTimer = self.deadTimer + dt
    local st, t = self.state, self.deadTimer
    if st == 'ready' then
        if self:wantsDrop(level) then
            self.state, self.deadTimer = 'warn', 0
            self:forget()
            self:onWarn(level)
        end
    elseif st == 'warn' then
        if t >= self.WARN_T then self.state, self.deadTimer = 'fall', 0 end
    elseif st == 'fall' then
        local b = self:loadBox()
        if not self.grab and self:touching(level, falling, function(_, pa)
            if pa.umbrellaSheds and pa:umbrellaSheds(self:loadBox().y) then self:finish(level, 'umbrella'); return true end
            if require('src/world/systems/Racket').ready(pa) then pa.racketT = 0.25; self:finish(level, 'burst'); return true end      -- (la RAQUETA lo deshace)
            if self:onPlayer(pa) then self:finish(level, 'player'); return true end
        end) then return true end
        if require('src/world/systems/Decoy').struck(level, b) then self:finish(level, 'player'); return true end      -- (el SEÑUELO)
        for _, e in ipairs(level.liveEntities or {}) do
            if e.onDropped and e.alive and e:onDropped(self, b) then self:finish(level, 'body'); return true end
        end
        if self:touchesGround(level) then self:finish(level, 'ground') end
    elseif st == 'hit' then
        if t >= self.HIT_T then self.state, self.deadTimer = 'empty', 0 end
    elseif st == 'empty' then
        if t >= self.REST then self.state, self.deadTimer = 'ready', 0 end
    end
    return true
end
function Dropper:onWarn() end

-- Red: dónde ha dado (lo demás sale de su estado, su reloj y su sitio)
function Dropper:netPack() return { math.floor(self.hitY or self.y0) } end
function Dropper:netApply(a, b) if b and type(b[1]) == 'number' then self.hitY = b[1] end end

function Dropper:debugBoxes()
    local b = self:loadBox()
    b.kind = self.state == 'fall' and 'hurt' or 'area'
    return { b }
end

-- (dibujo) el temblor del aviso, en píxeles de pantalla
function Dropper:shakeX()
    return self.state == 'warn' and ((math.floor(self.deadTimer * 24) % 2 == 0) and 4 or -4) or 0
end

return Dropper
