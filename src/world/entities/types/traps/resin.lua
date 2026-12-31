-- RESINA (solo niveles Flappy; docs/design/flappy-zone-4-taiga.md): una mancha de `rows` casillas pegada a un tronco (a su lado `side`).
-- Tocarla PEGA al jugador (`pa.resin` = ella): no avanza (la ventana sí) y resbala despacio; se sale MACHACANDO HOLD pulsaciones
-- (PlayerAdventure:mashPresses, con la ayuda encima, como la burbuja de gas). Si llega el borde izquierdo de la ventana, lo despega
-- y le quita 1; al final de la mancha se suelta solo. El JABÓN: a la primera. Lo llama PlayerFlight.lua.
-- GOTERÓN (`side` 'up' / 'down'): en vez de la cara, cuelga `rows` casillas de la boca de un tronco de ARRIBA (o sube de la de ABAJO) y
-- ESTRECHA el hueco: sin él, volando por el centro no se tocaba ninguna (y la mancha de la cara tapa madera que hace daño).
-- Arte: resindrip-Sheet.png (3 cuadros 16x16: raíz, medio, punta; 'down', del revés) y assets/images/world/flappy/resin-Sheet.png (4 cuadros 16x16: arriba, medio, abajo, hebras), ×4; make_flappy_taiga.py.
local Entity = require 'src/world/entities/base/Entity'
local Seen   = require 'src/world/systems/Seen'
local Boss   = require 'src/world/entities/base/Boss'

local Resin = Entity.extend(Entity, { debugColor = { 1, 0.7, 0.2 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
Resin.HOLD  = 5                     -- pulsaciones para salir
Resin.SLIDE = 22                    -- px/s que resbala
Resin.AGAIN = 0.8                   -- s que no vuelve a pegarse al salir
Resin.THICK = 34                    -- px que sobresale del tronco

local S = 4
local img, quads, drip, dq
function Resin.loadAssets()
    if img then return end
    img = love.graphics.newImage('assets/images/world/flappy/resin-Sheet.png')
    img:setFilter('nearest', 'nearest')
    quads = {}
    drip = love.graphics.newImage('assets/images/world/flappy/resindrip-Sheet.png')
    drip:setFilter('nearest', 'nearest')
    dq = {}
    for i = 1, 3 do dq[i] = love.graphics.newQuad((i - 1) * 16, 0, 16, 16, drip:getDimensions()) end
    for i = 1, 4 do quads[i] = love.graphics.newQuad((i - 1) * 16, 0, 16, 16, img:getDimensions()) end
end
function Resin.sizePx() return TILE_PX, TILE_PX end

function Resin:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state = 'idle'
end
function Resin:canBeStomped() return false end
function Resin:canBeKnocked() return false end
function Resin:canFreeze() return false end
function Resin:isObstacle() return false end
function Resin:isGhost() return true end
function Resin:interact() return nil end
function Resin:onSpecialHit() return false end

function Resin:drips() return self.props.side == 'up' or self.props.side == 'down' end

function Resin:box()
    local T = TILE_PX
    if self:drips() then                                       -- (la punta, un poco más corta que lo que se ve)
        local h = (self.props.rows or 3) * T
        return { x = (self.col - 1) * T + 14, y = (self.row - 1) * T + (self.props.side == 'down' and 12 or 0), w = T - 28, h = h - 12 }
    end
    local x = (self.col - 1) * T
    if self.props.side ~= 'left' then x = x + T - Resin.THICK end
    return { x = x, y = (self.row - 1) * T, w = Resin.THICK, h = (self.props.rows or 3) * T }
end

function Resin:release(pa)
    pa.resin, pa.resinT = nil, Resin.AGAIN
end

-- Un paso de quien está pegado: `n` = pulsaciones de este paso, `minX` = el borde de la ventana. true = sigue pegado
function Resin:hold(pa, dt, n, minX)
    pa.vx, pa.vy = 0, 0
    if (pa.hurtT or 0) > (pa.resinHurt or 0) then self:release(pa); return false end        -- (un golpe lo despega)
    pa.resinHurt = pa.hurtT or 0
    if n > 0 then
        pa.resinMash = pa:lathered() and Resin.HOLD or (pa.resinMash or 0) + n
        if pa.resinMash >= Resin.HOLD then
            self:release(pa)
            Sound.play('resinFree')
            Entity.emitFx('resin_drops', pa.x, pa.y)
            return false
        end
        Sound.play('resinPull')
    end
    -- (en un goterón de abajo no resbala: debajo está la madera)
    if self.props.side ~= 'down' then pa.y = pa.y + Resin.SLIDE * dt end
    if minX and pa.x <= minX then
        pa.x = minX
        self:release(pa)
        if not pa:isInvulnerable() then pa:hurt(1, require('src/player/DamageSource').of(self, 'body')) end
        return false
    end
    local b = self:box()
    if pa:getInnerBounds().y > b.y + b.h then self:release(pa); return false end
    return true
end

-- Pega a quien la toca: en el paso del JUGADOR (PlayerFlight), para que el cliente en línea también lo prediga. No se mueve: igual para todos
local function touches(self, pa) return Boss.overlap(self:box(), pa:getInnerBounds()) end
function Resin:grab(pa, level, again)
    if pa.resin or pa.inMud or pa.gasBubble or (pa.resinT or 0) > 0 then return end
    if not again and not Seen.now(level, self, touches, pa) then return end
    pa.resin, pa.resinMash, pa.resinHurt = self, 0, pa.hurtT or 0
    pa:mashPresses(false)                                      -- (lo que ya estaba pulsado no cuenta)
    pa.vx, pa.vy = 0, 0
    Sound.play('resinStick')
    return true
end
function Resin:updateCustom() return true end

function Resin:debugBoxes()
    local b = self:box()
    b.kind = 'area'
    return { b }
end

function Resin:render(camX, camY)
    local T, n = TILE_PX, self.props.rows or 3
    local x, y = math.floor((self.col - 0.5) * T - camX), math.floor((self.row - 0.5) * T - camY)
    if x > WINDOW_W + T or x < -T then return end
    local flip = self.props.side == 'left' and -1 or 1
    love.graphics.setColor(1, 1, 1, 1)
    if self:drips() then
        local down = self.props.side == 'down'
        for i = 0, n - 1 do                                    -- (i = 0: la raíz, pegada al tronco)
            love.graphics.draw(drip, dq[(i == n - 1 and 3) or (i == 0 and 1) or 2], x, y + (down and n - 1 - i or i) * T, 0, S, down and -S or S, 8, 8)
        end
        return
    end
    for i = 0, n - 1 do
        love.graphics.draw(img, quads[(i == 0 and 1) or (i == n - 1 and 3) or 2], x, y + i * T, 0, S * flip, S, 8, 8)
    end
end
-- (las hebras, sobre el monstruo pegado: PlayerRender)
function Resin.drawStrands(sx, sy, flip)
    Resin.loadAssets()
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, quads[4], math.floor(sx), math.floor(sy), 0, S * (flip or 1), S, 8, 8)
end

return {
    name = 'resin', near = true, label = 'Resina', category = 'Flappy', flappyOnly = true,
    description = 'Solo niveles Flappy: una mancha en un tronco que te pega. Se sale machacando; si te alcanza el borde de la pantalla, -1.',
    class = Resin,
    defaults = { movement = 'static' }, hide = 'all', inBlockOk = true,
    props = {
        { key = 'side', kind = 'enum', label = 'El tronco, a la', group = 'Resina', default = 'right',
          options = { { value = 'right', label = 'Derecha' }, { value = 'left', label = 'Izquierda' },
                      { value = 'up', label = 'Arriba (goterón)' }, { value = 'down', label = 'Abajo (goterón)' } } },
        { key = 'rows', kind = 'int', label = 'Alto (casillas)', group = 'Resina', default = 3, min = 1, max = 20, step = 1 },
    },
    editor = { draw = function(x, y, s)
        Resin.loadAssets()
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, quads[1], x, y, 0, s / 16, s / 16)
    end },
}
