-- LO QUE ESCUPE EL CHUPACIÉNAGAS (solo niveles Flappy; docs/bosses/swampsucker.md): súbdito de RESERVA del jefe
-- (def.summons de types/bosses/swampsucker.lua), que lo saca con Entity:appearAt en su boquilla al SOPLAR (fase 2). Dos
-- clases (`kind`, la pone `launch`):
--   'mud'  una PLASTA de barro lanzada en arco hacia donde estaba el jugador (gravedad T.G): si le da, −1 y le deja
--          PESADO T.HEAVY s (pa.heavyT: src/player/PlayerFlight.lua, más gravedad y aleteos más cortos, como un poco de lodo)
--   'log'  un TRONCO recto hacia donde mira el jefe a T.LOG_SPD px/s: −1 y empujón; la ráfaga lo parte (y se para en él)
-- Estados: 'fly' → 'splat' (se aplasta / se parte, T.SPLAT_T s, sin herir) → 'spent' (alive = false: vuelve a la reserva).
-- Toca un sólido o un pilar (enemySolid), el lodo o sale de la zona → 'splat'. Todo lo que se dibuja sale de state,
-- deadTimer, kind, facing y x, y. Arte: assets/images/bosses/swampsucker/mudblob-Sheet.png (3 cuadros 10x10: dos de
-- vuelo, el plasta) y log-Sheet.png (2 cuadros 18x8, rueda), ×6; tools/art/bosses/make_swampsucker.py.
local Entity = require 'src/world/entities/base/Entity'
local Boss   = require 'src/world/entities/base/Boss'
local Mud    = require 'src/world/systems/FlightMud'
local Racket = require 'src/world/systems/Racket'

local Spit = Entity.extend(Entity, { debugColor = { 0.55, 0.4, 0.25 },
    hitbox = { outerW = 0.8, outerH = 0.8, innerW = 0.7, innerH = 0.7 } })
local T = {
    G = 900,                         -- px/s² de la plasta
    LOG_SPD = 420,                   -- px/s del tronco
    HEAVY = 1.0,                     -- s pesado tras una plasta
    SPLAT_T = 0.3,
    HIT_MUD = { 1, 160, -80, 0.2, 0 },
    HIT_LOG = { 1, 340, -160, 0.3, 0 },
}
Spit.T = T
local S = 6
local img = {}
local function strip(name, fw)
    local im = love.graphics.newImage('assets/images/bosses/swampsucker/' .. name .. '.png')
    im:setFilter('nearest', 'nearest')
    local q = {}
    for i = 1, math.floor(im:getWidth() / fw) do q[i] = love.graphics.newQuad((i - 1) * fw, 0, fw, im:getHeight(), im:getDimensions()) end
    return { image = im, quads = q }
end
function Spit.loadAssets()
    if img.mud then return end
    img.mud = strip('mudblob-Sheet', 10)
    img.log = strip('log-Sheet', 18)
end
function Spit.sizePx() return 10 * S, 10 * S end

function Spit:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state, self.kind, self.facing = 'fly', 'mud', -1
end
function Spit:canBeStomped() return false end
function Spit:canBeKnocked() return false end
function Spit:isObstacle() return false end
function Spit:interact() return nil end
function Spit:spend() self.state, self.alive = 'spent', false end

-- La lanza el jefe (ya en la boquilla con appearAt). 'mud': en arco hasta (tx, ty) con la cima en `apex`; 'log': recto
-- hacia `dir`. `bx0, bx1` = la zona (se aplasta al salir)
function Spit:launch(kind, dir, tx, ty, apex, bx0, bx1)
    self.kind, self.facing = kind, (dir == 1) and 1 or -1
    self.state, self.deadTimer = 'fly', 0
    self.returned, self.g = nil, nil
    self.falls = false                                          -- (lo que cae de arriba: el granizo de la ventisca)
    self.bx0, self.bx1 = bx0 or -math.huge, bx1 or math.huge
    if kind == 'log' then
        self.vx, self.vy = self.facing * T.LOG_SPD, 0
    else
        -- arco balístico: sube hasta `apex` y baja a (tx, ty)
        local up = math.max(8, self.y - math.min(apex or self.y, self.y))
        self.vy = -math.sqrt(2 * T.G * up)
        local tUp = -self.vy / T.G
        local down = math.max(8, (ty or self.y) - (self.y - up))
        local tAll = tUp + math.sqrt(2 * down / T.G)
        self.vx = ((tx or self.x) - self.x) / tAll
    end
end

function Spit:splat()
    self.state, self.deadTimer = 'splat', 0
    if self.kind == 'mud' then Entity.emitFx('mud_splash', self.x, self.y) else Entity.emitFx('sparks', self.x, self.y) end
end

-- La ráfaga: el tronco se parte y la para; la plasta se deshace y la deja pasar
function Spit:onSpecialHit()
    if self.state ~= 'fly' then return false end
    self:splat()
    if self.kind == 'log' then Sound.play('vineCut'); return true end
    return false
end

local overlap = Boss.overlap
local function touches(self, pa) return self.state == 'fly' and overlap(self:getOuterBounds(), pa:getOuterBounds()) end

function Spit:updateCustom(dt, level)
    if not level or not self.alive then return true end
    self.deadTimer = self.deadTimer + dt
    if self.state == 'splat' then
        if self.deadTimer >= T.SPLAT_T then self:spend() end
        return true
    end
    if self.state ~= 'fly' then return true end
    if self.returned then return Racket.step(self, dt, level) end              -- (devuelto con la RAQUETA)
    if self.kind == 'mud' or self.g then self.vy = self.vy + (self.g or T.G) * dt end
    self.x, self.y = self.x + self.vx * dt, self.y + self.vy * dt
    local hw = self.outerW / 2
    if self.x < self.bx0 or self.x > self.bx1 or self.y > Mud.surfaceY(level, self.x) or self.y < -TILE_PX
       or not (self.falls and self.y < 0) and level:isEnemySolidAt(self.x + (self.vx >= 0 and hw or -hw), self.y) then      -- (encima del nivel cuenta como sólido)
        self:splat()
        return true
    end
    if self:touching(level, touches, function(_, pa)
        if Racket.takes(self, pa, level) then return true end
        if (self.kind == 'mud' or self.falls) and pa.umbrellaSheds and pa:umbrellaSheds(self.y) then       -- (el PARAGUAS: resbala)
            Sound.play('umbrellaTap')
            self:splat()
            return true
        end
        local dir = (self.vx >= 0) and 1 or -1
        if Boss.strike(pa, self.kind == 'log' and T.HIT_LOG or T.HIT_MUD, dir, require('src/player/DamageSource').of(self, 'projectile')) then
            if self.kind == 'mud' then pa.heavyT = T.HEAVY; Sound.play('mudSplat') end
            self:splat()
            return true
        end
    end) then return true end
    local b = self:getOuterBounds()
    if require('src/world/systems/Decoy').struck(level, b) then self:splat() end          -- (el SEÑUELO)
    return true
end

-- Red: qué es (barro o tronco)
function Spit:netPack() return { self.kind == 'log' and 1 or 0 } end
function Spit:netApply(a, b) if type(b) == 'table' then self.kind = b[1] == 1 and 'log' or 'mud' end end

function Spit:render(camX, camY)
    if not self.alive then return end
    local x, y = math.floor(self.x - camX), math.floor(self.y - camY)
    love.graphics.setColor(1, 1, 1, 1)
    if self.kind == 'log' then
        if self.state == 'splat' then return end                            -- (partido: solo las chispas)
        local f = math.floor(self.deadTimer * 10) % 2 + 1
        love.graphics.draw(img.log.image, img.log.quads[f], x, y, 0, S * -self.facing, S, 9, 4)
    else
        local f = (self.state == 'splat') and 3 or (math.floor(self.deadTimer * 8) % 2 + 1)
        love.graphics.draw(img.mud.image, img.mud.quads[f], x, y, 0, S, S, 5, 5)
    end
end

return {
    name = 'swampspit', label = 'Escupitajo del Chupaciénagas', category = 'Flappy', flappyOnly = true, pace = 'bossPace',
    description = 'Solo niveles Flappy: lo escupe el Chupaciénagas al soplar. La plasta de barro te quita 1 y te deja pesado un momento; '
               .. 'el tronco te quita 1 y la ráfaga lo parte.',
    class = Spit,
    defaults = { movement = 'static' }, hide = 'all',
    props = {},
    editor = { sprite = 'assets/images/bosses/swampsucker/mudblob-Sheet.png', frameW = 10 },
}
