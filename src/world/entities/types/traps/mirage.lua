-- ESPEJISMO (solo niveles Flappy; docs/design/flappy-zone-3-desert.md): algo que no está. `look`:
--   'pillar'  un trozo de columna falsa de `rows` casillas hacia abajo desde la suya: no hace daño, se pasa a través;
--   'charge'  una carga de aleteo falsa: no da nada (el imán tampoco la atrae).
-- Al tocarlo se deshace en arena. La ráfaga lo atraviesa. Se le NOTA sin nada: tiembla como el aire caliente, su piedra es más
-- clara y sin lado en sombra, y la carga falsa no gira. Con las GAFAS (src/fx/Sight.lua) queda solo el contorno.
-- No cambia nada de la partida: solo su propio estado 'idle' → 'fade' → fuera.
-- Arte: assets/images/world/flappy/mirage-Sheet.png (3 cuadros de 16x16, ×4: cuerpo, boca y contorno);
-- tools/art/world/make_flappy_desert.py. La carga, la suya de siempre (items/flapcharge.png).
local Entity = require 'src/world/entities/base/Entity'
local Boss   = require 'src/world/entities/base/Boss'
local Sight  = require 'src/fx/Sight'

local Mirage = Entity.extend(Entity, { debugColor = { 0.6, 0.9, 1 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })

local S, FW = 4, 16
local FADE = 0.35
local PILLAR = 59

local img, quads, rows, charge
function Mirage.loadAssets()
    if img then return end
    img = love.graphics.newImage('assets/images/world/flappy/mirage-Sheet.png')
    img:setFilter('nearest', 'nearest')
    quads, rows = {}, {}
    for i = 1, 3 do
        quads[i] = love.graphics.newQuad((i - 1) * FW, 0, FW, FW, img:getDimensions())
        rows[i] = {}
        for r = 0, 7 do rows[i][r] = love.graphics.newQuad((i - 1) * FW, r * 2, FW, 2, img:getDimensions()) end   -- (el temblor: de 2 en 2 px)
    end
    charge = love.graphics.newImage('assets/images/items/flapcharge.png')
    charge:setFilter('nearest', 'nearest')
end
function Mirage.sizePx() return TILE_PX, TILE_PX end

function Mirage:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state, self.deadTimer = 'idle', 0
end

function Mirage:isPillar() return self.props.look ~= 'charge' end
-- La caja de lo que se ve: la misma que tendría de verdad (la columna, 12 de 16 px de ancho como el pilar)
function Mirage:box()
    local x, y = (self.col - 1) * TILE_PX, (self.row - 1) * TILE_PX
    if self:isPillar() then return { x = x + 8, y = y, w = TILE_PX - 16, h = (self.props.rows or 4) * TILE_PX } end
    return { x = x + 12, y = y + 12, w = TILE_PX - 24, h = TILE_PX - 24 }
end

function Mirage:canBeStomped() return false end
function Mirage:canBeKnocked() return false end
function Mirage:canFreeze() return false end
function Mirage:isObstacle() return false end
function Mirage:isGhost() return true end
function Mirage:interact() return nil end
function Mirage:onSpecialHit() return false end

function Mirage:updateCustom(dt, level)
    if not self.alive then return true end
    self.levelRef = level
    if self.state == 'fade' then
        self.deadTimer = self.deadTimer + dt
        if self.deadTimer >= FADE then self.alive = false end
        return true
    end
    for _, pa in ipairs(level and level.players or {}) do
        if not pa.dying and Boss.overlap(self:box(), pa:getInnerBounds()) then
            self.state, self.deadTimer = 'fade', 0
            Sound.play('mirageGone')
            Entity.emitFx('sand_splash', self:isPillar() and self.x or pa.x, pa.y)
            break
        end
    end
    return true
end

function Mirage:debugBoxes()
    local b = self:box()
    b.kind = 'area'
    return { b }
end

-- Una casilla que tiembla: cada tira de 2 px de arte se corre un píxel de arte a un lado u otro
local function wavy(f, x, y, t, flip)
    for r = 0, 7 do
        local dx = S * math.floor(math.sin(t * 5 + (y + r * 8) * 0.035) * 0.9 + 0.5)
        if flip then love.graphics.draw(img, rows[f][r], x + dx, y + (8 - r) * 8, 0, S, -S)
        else love.graphics.draw(img, rows[f][r], x + dx, y + r * 8, 0, S, S) end
    end
end

function Mirage:render(camX, camY)
    if not self.alive then return end
    local T, t = TILE_PX, love.timer.getTime()
    local x, y0 = math.floor((self.col - 1) * T - camX), math.floor((self.row - 1) * T - camY)
    if x > WINDOW_W or x < -T then return end
    local a = self.state == 'fade' and math.max(0, 1 - self.deadTimer / FADE) or 1
    local sight = Sight.on(self.levelRef)
    if not self:isPillar() then
        if sight then
            love.graphics.setColor(1, 1, 1, a)
            love.graphics.draw(img, quads[3], x, y0, 0, S, S)
        else
            love.graphics.setColor(1, 1, 1, a * 0.85)
            local dx = S * math.floor(math.sin(t * 5 + self.col) * 0.9 + 0.5)
            love.graphics.draw(charge, x + T / 2 + dx, y0 + T / 2, 0, S, S, 8, 8)
        end
        love.graphics.setColor(1, 1, 1, 1)
        return
    end
    local lv, n = self.levelRef, self.props.rows or 4
    -- ¿sigue la columna por ahí? (otra casilla de pilar de verdad o el borde del nivel)
    local function goesOn(r) return lv == nil or r < 1 or r > lv.tileH or lv:getTile(self.col, r) == PILLAR end
    local up, down = goesOn(self.row - 1), goesOn(self.row + n)
    love.graphics.setColor(1, 1, 1, a)
    -- (tapa también las bocas de los trozos de verdad que toca, con su piedra lisa: si no, delatarían el hueco)
    local r0 = (not sight and up and self.row > 1) and -1 or 0
    local r1 = (not sight and down and lv and self.row + n <= lv.tileH) and n or n - 1
    for i = r0, r1 do
        local y = y0 + i * T
        if sight then love.graphics.draw(img, quads[3], x, y, 0, S, S)
        elseif i < 0 or i >= n then
            -- (la boca del trozo de VERDAD: piedra lisa y QUIETA — hace daño: lo que tiembla no está, lo que está no tiembla)
            local im = require('src/world/tiles/types/pillar').bodyImage(lv)
            if im then love.graphics.draw(im, x, y, 0, T / im:getWidth(), T / im:getHeight()) end
        elseif i == 0 and not up then wavy(2, x, y, t)
        elseif i == n - 1 and not down then wavy(2, x, y, t, true)
        else wavy(1, x, y, t) end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

return {
    name = 'mirage', label = 'Espejismo', category = 'Flappy', flappyOnly = true,
    description = 'Solo niveles Flappy: una columna o una carga que no está de verdad. No hace daño ni da nada; se deshace al tocarla. '
               .. 'Tiembla y no tiene sombra; con las gafas queda en contorno.',
    class = Mirage,
    defaults = { movement = 'static' }, hide = 'all', inBlockOk = true,
    props = {
        { key = 'look', kind = 'enum', label = 'Parece', group = 'Espejismo', default = 'pillar',
          options = { { value = 'pillar', label = 'Columna' }, { value = 'charge', label = 'Carga de aleteo' } } },
        { key = 'rows', kind = 'int', label = 'Alto (casillas)', group = 'Espejismo', default = 4, min = 1, max = 30, step = 1,
          help = 'Solo la columna: hacia abajo desde su casilla' },
    },
    editor = { draw = function(x, y, s)
        Mirage.loadAssets()
        love.graphics.setColor(1, 1, 1, 0.8)
        love.graphics.draw(img, quads[2], x, y, 0, s / FW, s / FW)
        love.graphics.setColor(1, 1, 1, 1)
    end },
}
