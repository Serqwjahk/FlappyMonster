-- TROMBA de agua (solo niveles Flappy con mar; docs/design/flappy-zone-6-ocean.md): una columna que gira entre el mar y las nubes. Con su
-- reloj (base/Spurt): el agua se arremolina (WARN_T), sube y se pasea `range` casillas (− = hacia la izquierda) mientras está fuera, y se
-- deshace. Arrastra hacia ella (pullAt: el ancla, la mitad); tocarla: -1 y te lanza hacia arriba. `len` = lo alta que es: por encima se pasa.
-- La ráfaga la corta un rato. Tirón y golpe salen de su reloj y su sitio: igual en todas partes.
-- Arte: assets/images/world/flappy/waterspout-Sheet.png (3 cuadros de 28x16 que encajan en vertical) y spoutfoot-Sheet.png (3 de 40x12, el
-- pie), ×4; make_flappy_ocean.py.
local Entity = require 'src/world/entities/base/Entity'
local Boss   = require 'src/world/entities/base/Boss'
local Spurt  = require 'src/world/entities/base/Spurt'
local Mud    = require 'src/world/systems/FlightMud'

local Spout = Entity.extend(Spurt, { debugColor = { 0.4, 0.8, 1 } })
Spout.WARN_T, Spout.OUT_T, Spout.GROW_T, Spout.BACK_T, Spout.BROKEN = 1.0, 2.6, 0.35, 0.4, 3.5
Spout.HW = 30
Spout.PULL, Spout.REACH = 150, 4.5 * TILE_PX              -- px/s pegado a ella; hasta dónde
Spout.warnSound, Spout.outSound = 'spoutWarn', 'spoutUp'
Spout.voices = { out = Spurt.outVoice('spoutLoop') }          -- (sube con `spoutUp` y se oye lo que está fuera: src/audio/Voices.lua)
Spout.breaks, Spout.wantsLevel = true, true
Spout.HIT = { 1, 260, -420, 0.35, 0 }
local S, FW = 4, 28
local strip, foot
function Spout.loadAssets()
    local L = require 'src/fx/SpriteStrip'
    strip = strip or L.load('assets/images/world/flappy/waterspout-Sheet.png', FW)
    foot = foot or L.load('assets/images/world/flappy/spoutfoot-Sheet.png', 40)
end
function Spout:footX()
    local x0 = (self.col - 0.5) * TILE_PX
    if self.state ~= 'out' then return x0 end
    return x0 + (self.props.range or 0) * TILE_PX * math.min(1, self.deadTimer / self.OUT_T)
end
function Spout:footY(x)
    local lv = self.levelRef
    return lv and lv.mud and Mud.surfaceY(lv, x) or self.row * TILE_PX
end
function Spout:box()
    local x = self:footX()
    local L, y = self:reach(), self:footY(x)
    return { x = x - self.HW, y = y - L, w = self.HW * 2, h = L }
end
Spout.burstBounds = Spout.box
function Spout:pullAt(x, y)
    if self.state ~= 'out' then return nil end
    local dx, L = self:footX() - x, self:reach()
    local d = math.abs(dx)
    if d >= Spout.REACH or d < 4 or y < self:footY(x) - L - TILE_PX then return nil end
    return (dx < 0 and -1 or 1) * Spout.PULL * (1 - d / Spout.REACH), 0
end
function Spout:onTouch(pa)
    Boss.strike(pa, Spout.HIT, pa.x < self:footX() and -1 or 1, require('src/player/DamageSource').of(self, 'body'))
end
function Spout:onSpecialHit()
    if self.state ~= 'out' then return false end
    local x = self:footX()
    self.state, self.deadTimer = 'broken', 0
    Sound.play('seaOut')
    for i = 0, 3 do Entity.emitFx('water_splash', x, self:footY(x) - i * 90) end
    return true
end
function Spout:render(camX, camY)
    local st, t = self.state, self.deadTimer
    if st ~= 'warn' and st ~= 'out' then return end
    Spout.loadAssets()
    local x = self:footX()
    local fy, f = self:footY(x), math.floor(love.timer.getTime() * 12)
    love.graphics.setColor(1, 1, 1, st == 'warn' and math.min(1, t * 3) or 1)
    local L = self:reach()
    if L > 0 then
        local wave = love.timer.getTime() * 5
        for i = 0, math.ceil(L / 64) - 1 do
            -- (se cimbrea; más ancha cuanto más arriba)
            local k = 1 + math.min(3, math.floor(i / 2)) * 0.25
            love.graphics.setColor(1, 1, 1, 0.92)
            strip:draw((f + i) % 3 + 1, math.floor((x + math.sin(wave + i * 0.7) * 8 - camX) / 4) * 4, math.floor(fy - 32 - i * 64 - camY), 0, S * k, S)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
    foot:draw(f % 3 + 1, math.floor(x - camX), math.floor(fy - 12 - camY), 0, S, S)
end

return {
    name = 'waterspout', label = 'Tromba de agua', category = 'Flappy', flappyOnly = true, class = Spout, awake = true, pace = 'trapPace',
    description = 'Solo niveles Flappy con mar: una columna de agua que sale a ratos, se pasea y arrastra hacia ella. Tocarla quita 1 y te lanza; '
               .. 'la ráfaga la corta un rato.',
    hide = 'all', defaults = { movement = 'static' }, inBlockOk = true,
    props = {
        { key = 'len', kind = 'number', label = 'Alta (casillas)', group = 'Tromba', default = 11, min = 2, max = 12, step = 0.5 },
        { key = 'range', kind = 'number', label = 'Se pasea (casillas; − = izquierda)', group = 'Tromba', default = -3, min = -12, max = 12, step = 0.5 },
        { key = 'rest', kind = 'number', label = 'Espera (s)', group = 'Tromba', default = 1.6, min = 0.3, max = 10, step = 0.1 },
        { key = 'first', kind = 'number', label = 'Adelantado (s)', group = 'Tromba', default = 0, min = 0, max = 10, step = 0.1 },
    },
    editor = { sprite = 'assets/images/world/flappy/waterspout-Sheet.png', frameW = FW },
}
