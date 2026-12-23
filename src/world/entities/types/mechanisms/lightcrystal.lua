-- CRISTAL DE HIELO que cuelga de un pilar con su cadena (solo niveles Flappy; docs/bosses/icebreaker.md): el que abre al Rompehielos. No es
-- sólido (se pasa por delante) ni hace daño, pero PARA los tiros de hielo y se BEBE la luz: con alguien detrás de él, el jefe le va
-- metiendo la luz de su foco (`feed`); lleno, se la devuelve de golpe. El recién usado se queda OSCURO ('dark') hasta que el jefe lo
-- vuelve a encender. Si dejan de alumbrarlo, se vacía poco a poco.
-- Estados: 'clear' (con `fill` 0-1) · 'dark'. Lo que se dibuja sale de state y `fill` (netPack).
-- Arte: assets/images/world/flappy/icecrystal-Sheet.png (3 cuadros 24x32: claro, lleno, oscuro) e icechain.png (6x8), ×4;
-- tools/art/bosses/make_icebreaker.py.
local Entity = require 'src/world/entities/base/Entity'
local Boss   = require 'src/world/entities/base/Boss'

local C = Entity.extend(Entity, { debugColor = { 0.6, 0.95, 1 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
C.HW, C.HH = 46, 62
C.DRAIN = 0.35                         -- por segundo, sin luz
local S = 4

local strip, chain
function C.loadAssets()
    if strip then return end
    strip = require('src/fx/SpriteStrip').load('assets/images/world/flappy/icecrystal-Sheet.png', 24)
    chain = love.graphics.newImage('assets/images/world/flappy/icechain.png')
    chain:setFilter('nearest', 'nearest')
end
function C.sizePx() return 24 * S, 32 * S end

function C:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state, self.deadTimer = 'clear', 0
    self.fill, self.fedT, self.ringT = 0, 0, 0
    self.x, self.y = math.floor((self.col - 0.5) * TILE_PX), math.floor((self.row - 0.5) * TILE_PX)
end
function C:canBeStomped() return false end
function C:canBeKnocked() return false end
function C:canFreeze() return false end
function C:isObstacle() return false end
function C:isGhost() return true end
function C:interact() return nil end
function C:onSpecialHit() return false end

function C:box() return { x = self.x - C.HW, y = self.y - C.HH, w = C.HW * 2, h = C.HH * 2 } end
function C:usable() return self.state == 'clear' end

-- El foco le mete luz: `k` = la parte que llena → true si con esto se ha llenado (y ya se ha descargado: oscuro)
function C:feed(k)
    if not self:usable() then return false end
    self.fill, self.fedT = math.min(1, self.fill + k), 0.1
    if self.ringT <= 0 then self.ringT = 0.22; Sound.play('crystalFill', 0.85 + self.fill * 0.5) end
    if self.fill < 1 then return false end
    self.state, self.deadTimer, self.fill = 'dark', 0, 0
    Sound.play('crystalFlash')
    Entity.emitFx('ice_shatter', self.x, self.y)
    return true
end
function C:relight() self.state, self.deadTimer, self.fill = 'clear', 0, 0 end

function C:updateCustom(dt, level)
    self.deadTimer, self.fedT, self.ringT = self.deadTimer + dt, self.fedT - dt, self.ringT - dt
    if self.fedT <= 0 then self.fill = math.max(0, self.fill - C.DRAIN * dt) end
    local b
    for _, e in ipairs(level and level.liveEntities or {}) do
        if e.def.name == 'iceshot' and e.alive and e.state == 'fly' then
            b = b or self:box()
            if Boss.overlap(b, e:getInnerBounds()) then e:splat() end
        end
    end
    return true
end

function C:netPack() return { math.floor(self.fill * 100 + 0.5) } end
function C:netApply(a, b) if b and type(b[1]) == 'number' then self.fill = b[1] / 100 end end

function C:render(camX, camY)
    local x, y = math.floor(self.x - camX), math.floor(self.y - camY)
    if x < -100 or x > WINDOW_W + 100 then return end
    C.loadAssets()
    love.graphics.setColor(1, 1, 1, 1)
    local top = y - 16 * S
    for i = 1, math.ceil((self.props.chain or 96) / 32) do love.graphics.draw(chain, x - 12, top - i * 32, 0, S, S) end
    strip:draw(self.state == 'dark' and 3 or 1, x, y, 0, S, S)
    if self.fill > 0 then
        love.graphics.setColor(1, 1, 1, math.min(1, self.fill * 1.1))
        strip:draw(2, x, y, 0, S, S)
    end
    -- (el destello, al descargarse)
    if self.state == 'dark' and self.deadTimer < 0.35 then
        local k = 1 - self.deadTimer / 0.35
        for i = 1, 3 do
            local r = math.floor((40 + i * 50 + self.deadTimer * 500) / 4) * 4
            love.graphics.setColor(1, 0.97, 0.8, 0.3 * k)
            love.graphics.rectangle('fill', x - r, y - 8 * i, r * 2, 16 * i)
            love.graphics.rectangle('fill', x - 8 * i, y - r, 16 * i, r * 2)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

return {
    name = 'lightcrystal', label = 'Cristal de luz', category = 'Flappy', flappyOnly = true,
    description = 'Solo niveles Flappy, para la arena del Rompehielos: cuelga de su cadena, para los tiros de hielo y, contigo detrás, se llena '
               .. 'con la luz de su foco y lo ciega. Ocupa 2 casillas de alto; por encima, un pilar que cuelgue.',
    class = C,
    defaults = { movement = 'static' }, hide = 'all', inBlockOk = true,
    props = { { key = 'chain', kind = 'int', label = 'Cadena (px)', group = 'Cristal', default = 96, min = 0, max = 640, step = 32 } },
    editor = { sprite = 'assets/images/world/flappy/icecrystal-Sheet.png', frameW = 24 },
}
