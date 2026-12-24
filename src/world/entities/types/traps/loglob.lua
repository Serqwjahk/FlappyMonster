-- TRONCO LANZADO (solo niveles Flappy; docs/bosses/pinechopper.md): súbdito de RESERVA del Talapinos. Sale de la máquina hacia arriba,
-- fuera de la pantalla ('up'), asoma por arriba y una marca en la nieve dice dónde va a caer ('warn', 0,8 s), y cae a plomo como los de la
-- rampa (base/Dropper; el golpe y el arte, los de traps/logchute.lua): −1; el paraguas lo para y la ráfaga lo parte. Una sola vez.
-- Su dibujo (`look`) y el color de su marca (`MARK`: borde, claro, vivo) los cambia quien lo extiende (traps/snowlob.lua).
local Entity  = require 'src/world/entities/base/Entity'
local Dropper = require 'src/world/entities/base/Dropper'
local Mud     = require 'src/world/systems/FlightMud'
local Chute   = require('src/world/entities/types/traps/logchute').class

local Log = Entity.extend(Dropper, { debugColor = { 0.7, 0.5, 0.3 } })
Log.WARN_T = 0.8
Log.wantsLevel = true                            -- (su marca va sobre la superficie: también en el cliente en línea)
Log.HW, Log.HH = Chute.HW, Chute.HH
Log.UP = 0.55                                    -- s hasta perderse por arriba
Log.TOP = 18                                     -- px: la altura a la que asoma
Log.MARK = { { 0.17, 0.09, 0.07 }, { 1, 0.88, 0.54 }, { 1, 0.48, 0.16 } }

local S = 4
local img, quads
function Log.loadAssets()
    if img then return end
    img = love.graphics.newImage('assets/images/world/flappy/falllog-Sheet.png')
    img:setFilter('nearest', 'nearest')
    quads = {}
    for i = 1, 2 do quads[i] = love.graphics.newQuad((i - 1) * 28, 0, 28, 10, img:getDimensions()) end
end

-- → imagen, cuadros y el centro del cuadro
function Log:look() Log.loadAssets(); return img, quads, 14, 5 end

function Log:init()
    Dropper.init(self)
    self.sx, self.sy, self.upT = self.x0, self.y0, Log.UP
end
-- Lo lanza el jefe desde (sx, sy): caerá en la columna `tx`, `delay` s más tarde que el primero
function Log:toss(sx, sy, tx, delay)
    self:appearAt(tx, sy)
    self.sx, self.sy, self.upT = math.floor(sx), math.floor(sy), Log.UP + (delay or 0)
    self.x0, self.y0, self.hitY = math.floor(tx), Log.TOP, nil
    self.state, self.deadTimer = 'up', 0
end
function Log:spend() self.state, self.alive = 'spent', false end

function Log:onWarn() Sound.play('logKnock') end
function Log:onPlayer(pa) return Chute.onPlayer(self, pa) end
function Log:near() return true end
function Log:land(level, what) Chute.land(self, level, what) end
-- (los pinos que cuelgan no lo paran: cae por delante de ellos)
function Log:touchesGround(level)
    local _, y = self:loadPos()
    return y + self.HH >= (level.mud and Mud.surfaceY(level) + self.HH or level.heightPx + self.HH * 2)
end

function Log:updateCustom(dt, level)
    if not level or not self.alive then return true end
    if self.state == 'up' then
        self.levelRef = level
        self.deadTimer = self.deadTimer + dt
        if self.deadTimer >= self.upT then self.state, self.deadTimer = 'warn', 0; self:onWarn(level) end
        return true
    end
    Dropper.updateCustom(self, dt, level)
    if self.state == 'empty' then self:spend() end
    return true
end

function Log:netPack()
    return { math.floor(self.hitY or self.y0), self.x0, self.sx, self.sy, math.floor(self.upT * 100 + 0.5) }
end
function Log:netApply(a, b)
    if not b or type(b[5]) ~= 'number' then return end
    self.hitY, self.x0, self.y0, self.sx, self.sy, self.upT = b[1], b[2], Log.TOP, b[3], b[4], b[5] / 100
end

function Log:render(camX, camY)
    if not self.alive then return end
    local st, t = self.state, self.deadTimer or 0
    love.graphics.setColor(1, 1, 1, 1)
    local f = math.floor(t * 12) % 2 + 1
    local im, qs, cx, cy = self:look()
    if st == 'up' then
        -- (sale cuando le toca, girando, y se pierde por arriba)
        local k = (t - (self.upT - Log.UP)) / Log.UP
        if k < 0 then return end
        local x, y = self.sx + (self.x0 - self.sx) * k * 0.5, self.sy + (-60 - self.sy) * k
        love.graphics.draw(im, qs[f], math.floor(x - camX), math.floor(y - camY), math.floor(t * 10) % 4 * math.pi / 2, S, S, cx, cy)
        return
    end
    if st == 'warn' or st == 'fall' then
        -- la marca: dónde cae
        local gy = (self.levelRef and Mud.surfaceY(self.levelRef) or WINDOW_H - 48) - 8
        local on = math.floor(love.timer.getTime() * 8) % 2
        for i = 0, 6 do
            local M = self.MARK
            love.graphics.setColor(M[1])
            love.graphics.rectangle('fill', math.floor(self.x0 - 56 + i * 16 - camX) - 2, math.floor(gy - camY) - 2, 12, 12)
            love.graphics.setColor(M[(i + on) % 2 == 0 and 2 or 3])
            love.graphics.rectangle('fill', math.floor(self.x0 - 56 + i * 16 - camX), math.floor(gy - camY), 8, 8)
        end
        local lx, ly = self:loadPos()
        local out = st == 'warn' and -math.floor((1 - math.min(1, t / 0.3)) * 8) * S or 0
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(im, qs[st == 'fall' and f or 1], math.floor(lx - camX) + self:shakeX(), math.floor(ly - camY) + out, 0, S, S, cx, cy)
    end
end

return {
    name = 'loglob', label = 'Tronco lanzado', category = 'Flappy', flappyOnly = true, pace = 'bossPace',
    description = 'Solo niveles Flappy: lo lanza el Talapinos hacia arriba y cae donde dice su marca. Te quita 1; el paraguas lo para y la '
               .. 'ráfaga lo parte.',
    class = Log,
    defaults = { movement = 'static' }, hide = 'all',
    props = {},
    editor = { sprite = 'assets/images/world/flappy/falllog-Sheet.png', frameW = 28 },
}
