-- BARCO CAÑONERO de la flota del Monstruo Malvado (solo niveles Flappy con mar; docs/design/flappy-zone-6-ocean.md): flota en su columna, sube
-- y baja con la ola, y dispara balas (traps/cannonball.lua, sus súbditos) a quien tenga a tiro, siempre hacia él. `gun`:
--   'aim'  una, a donde está        'fan'  tres en abanico (SPREAD): se pasa entre ellas        'lob'  una en arco, a donde estará
-- 'idle' → (hay alguien a tiro y ya toca) → 'aim' AIM_T s: el cañón se enciende (avisa) → dispara → 'idle' `every` s.
-- El casco, -1 y empujón. La ráfaga (o una bala devuelta con la RAQUETA) lo hunde. Va a por el SEÑUELO (Entity:nearestPlayer).
-- Arte: assets/images/world/flappy/gunboat-Sheet.png (4 cuadros de 32x28, mirando a la izquierda: apuntar, abanico, arco y el fogonazo), ×4;
-- la línea del agua en y 22; make_flappy_ocean.py.
local Entity = require 'src/world/entities/base/Entity'
local Boss   = require 'src/world/entities/base/Boss'
local Mud    = require 'src/world/systems/FlightMud'

local Boat = Entity.extend(Entity, { debugColor = { 0.8, 0.3, 0.3 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
Boat.AIM_T, Boat.SPREAD, Boat.SPD = 0.7, math.rad(17), 400
Boat.AHEAD, Boat.BEHIND = 9, 2                          -- casillas a las que ve: por delante (la izquierda) y por detrás
Boat.POOL = 6
Boat.HULL = { -48, -36, 96, 44 }                          -- desde su x y la línea del agua (px)
Boat.HIT = { 1, 320, -300, 0.3, 0 }
Boat.wantsLevel = true
local S, FW, FH, WATER = 4, 32, 28, 22
local MUZZLE = { aim = { -52, -60 }, fan = { -52, -60 }, lob = { -28, -84 } }
local KIND = { aim = 1, fan = 2, lob = 3 }

local strip
function Boat.loadAssets() strip = strip or require('src/fx/SpriteStrip').load('assets/images/world/flappy/gunboat-Sheet.png', FW) end
function Boat.sizePx() return FW * S, FH * S end

function Boat:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state, self.deadTimer = 'idle', 0
    self.waitT = self.props.first or 0.3
    self.summonKey = 'gb' .. self.col .. ',' .. self.row
    self.facing = -1
end
function Boat:canBeStomped() return false end
function Boat:canBeKnocked() return false end
function Boat:canFreeze() return false end
function Boat:isObstacle() return false end
function Boat:interact() return nil end

function Boat:float(level)
    self.y = Mud.surfaceY(level, self.x) - (WATER - FH / 2) * S
end
function Boat:hull()
    local w = self.y + (WATER - FH / 2) * S
    local h = Boat.HULL
    return { x = self.x + h[1], y = w + h[2], w = h[3], h = h[4] }
end
function Boat:targetBoxes() return { self:hull(), { x = self.x - 30, y = self.y - 40, w = 60, h = 60 } } end
function Boat:muzzle()
    local m, w = MUZZLE[self.props.gun or 'aim'] or MUZZLE.aim, self.y + (WATER - FH / 2) * S
    return self.x - m[1] * self.facing, w + m[2]
end
function Boat:target(level)
    local o = self:nearestPlayer(level)
    if not o or o.dying then return nil end
    local d = self.x - o.x
    return d < Boat.AHEAD * TILE_PX and d > -Boat.BEHIND * TILE_PX and o or nil
end
function Boat:fire(level, o)
    local gun = self.props.gun or 'aim'
    local mx, my = self:muzzle()
    if gun == 'lob' then
        local n = self:freeMinion(level, 'cannonball')
        if not n then return end
        local a = level.autoScroll
        local ws = a and a.state == 'run' and a.speed or 0
        n:appearAt(mx, my)
        n:lobTo(o.x + ws * 1.1, o.y, math.min(my, o.y) - 90)
    else
        local a0 = math.atan2(o.y - my, o.x - mx)
        for i = gun == 'fan' and -1 or 0, gun == 'fan' and 1 or 0 do
            local n = self:freeMinion(level, 'cannonball')
            if n then
                n:appearAt(mx, my)
                local a = a0 + i * Boat.SPREAD
                n:shoot(mx + math.cos(a) * 400, my + math.sin(a) * 400, nil, nil, Boat.SPD)
            end
        end
    end
    Sound.play('cannonFire')
    Entity.emitFx('smoke', mx, my)
end

local function touches(self, pa) return Boss.overlap(self:hull(), pa:getInnerBounds()) end
local function strike(self, pa) Boss.strike(pa, Boat.HIT, pa.x < self.x and -1 or 1, require('src/player/DamageSource').of(self, 'body')) end
function Boat:updateCustom(dt, level)
    if not level then return true end
    self.deadTimer = self.deadTimer + dt
    self:float(level)
    local o = self:target(level)
    if self.state == 'idle' then
        self.waitT = self.waitT - dt
        if o then
            self.facing = o.x < self.x and -1 or 1
            if self.waitT <= 0 then self.state, self.deadTimer = 'aim', 0; Sound.play('cannonAim') end
        end
    elseif self.state == 'aim' and self.deadTimer >= Boat.AIM_T then
        if o then self:fire(level, o) end
        self.shot = o ~= nil                               -- (el fogonazo: solo si disparó)
        self.state, self.deadTimer, self.waitT = 'idle', 0, self.props.every or 1.6
    end
    self:touching(level, touches, strike)
    return true
end
function Boat:netPack() return { self.shot and 1 or 0 } end
function Boat:netApply(a, b) self.shot = b and b[1] == 1 end
function Boat:onSpecialHit(power, pa, dir)
    if not self.alive or Entity.SPECIAL_DEATH[self.state] or self.state == 'dead' then return false end
    Sound.play('boatSink')
    Entity.emitFx('water_splash', self.x, self.y + 30)
    self:dieBurst()
    return true
end

function Boat:render(camX, camY)
    if not self.alive or Entity.SPECIAL_DEATH[self.state] or self.state == 'dead' then return end
    Boat.loadAssets()
    local x, y = math.floor(self.x - camX), math.floor(self.y - camY)
    local sx = self.facing > 0 and -S or S
    love.graphics.setColor(1, 1, 1, 1)
    strip:draw(KIND[self.props.gun or 'aim'] or 1, x, y, 0, sx, S)
    if self.state == 'aim' then                          -- la mecha: el cañón al rojo, parpadeando
        local mx, my = self:muzzle()
        local on = math.floor(self.deadTimer * 14) % 2 == 0
        love.graphics.setColor(1, on and 0.9 or 0.45, on and 0.5 or 0.15, 1)
        love.graphics.rectangle('fill', math.floor(mx - camX) - 8, math.floor(my - camY) - 8, 16, 16)
        love.graphics.setColor(1, 1, 1, 1)
    elseif self.shot and self.deadTimer < 0.12 then
        local mx, my = self:muzzle()
        strip:draw(4, math.floor(mx - camX), math.floor(my - camY), 0, sx, S)
    end
end

return {
    name = 'gunboat', label = 'Barco cañonero', category = 'Flappy', flappyOnly = true, pace = 'trapPace',
    diesToSpecial = true,
    description = 'Solo niveles Flappy con mar: flota y dispara balas de cañón a quien tenga delante: una, tres en abanico o en arco. La ráfaga lo hunde.',
    class = Boat, debris = { material = 'wood' },
    defaults = { movement = 'static' }, hide = 'all', inBlockOk = true,
    props = {
        { key = 'gun', kind = 'enum', label = 'Cañón', group = 'Barco', default = 'aim',
          options = { { value = 'aim', label = 'Una bala, a donde estás' }, { value = 'fan', label = 'Tres en abanico' }, { value = 'lob', label = 'En arco' } } },
        { key = 'every', kind = 'number', label = 'Cada (s)', group = 'Barco', default = 1.6, min = 0.5, max = 10, step = 0.1 },
        { key = 'first', kind = 'number', label = 'El primero, a los (s)', group = 'Barco', default = 0.3, min = 0, max = 10, step = 0.1 },
    },
    summons = function(pl)
        local key, out = 'gb' .. pl.col .. ',' .. pl.row, {}
        for _ = 1, Boat.POOL do out[#out + 1] = { type = 'cannonball', col = pl.col, row = pl.row, summonKey = key } end
        return out
    end,
    editor = { sprite = 'assets/images/world/flappy/gunboat-Sheet.png', frameW = FW },
}
