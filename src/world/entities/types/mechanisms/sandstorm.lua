-- La TORMENTA DE ARENA (solo niveles Flappy; docs/design/flappy-zone-3-desert.md): una VENTISCA (mechanisms/blizzard.lua: el área,
-- el aviso con flechas, las rachas y el empujón, todo suyo) que
--   · ESPERA a que entre un jugador: el primer aviso es siempre al llegar, no a mitad de una racha que empezó sin él;
--   · sopla solo hacia donde dice el nivel (por defecto, la derecha): se puede aprender;
--   · TAPA la vista con un velo de arena mientras sopla (las GAFAS lo aclaran: src/fx/Sight.lua).
-- Es viento: el ANCLA lo para y un bloque sólido cubre. Arte: assets/images/world/flappy/sandgust-Sheet.png (3 cuadros de 32x8) y
-- sandveil.png (32x32, se repite); tools/art/world/make_flappy_desert.py.
local Entity  = require 'src/world/entities/base/Entity'
local blizzard = require 'src/world/entities/types/mechanisms/blizzard'
local Sight   = require 'src/fx/Sight'
local Bliz    = blizzard.class

local Storm = Entity.extend(Bliz, { debugColor = { 0.95, 0.8, 0.5 } })
Storm.GUST = 'assets/images/world/flappy/sandgust-Sheet.png'

function Storm:updateCustom(dt, level)
    if self.state == 'calm' then
        local inside = false
        for _, pa in ipairs(level.players or {}) do if not pa.dying and self:inside(pa.x, pa.y) then inside = true end end
        if not inside then self.levelRef, self.deadTimer = level, 0; return true end
    end
    return Bliz.updateCustom(self, dt, level)
end

local veil
function Storm:renderVeil(camX, camY)
    if self.state ~= 'blow' then return end
    if not veil then
        veil = love.graphics.newImage('assets/images/world/flappy/sandveil.png')
        veil:setFilter('nearest', 'nearest')
    end
    local x0, y0 = math.max(self.x0 - camX, 0), math.max(self.y0 - camY, 0)
    local x1, y1 = math.min(self.x1 - camX, WINDOW_W), math.min(self.y1 - camY, WINDOW_H)
    local t = self.deadTimer or 0
    local k = math.max(0, math.min(1, t / 0.5, ((self.blowT or 2) - t) / 0.5)) * Sight.veil(self.levelRef)
    if x1 <= x0 or y1 <= y0 or k <= 0 then return end
    local vx = self:pushDir()
    local W = veil:getWidth() * 4
    -- (pegado al mundo y corriendo con el viento; casillas enteras: el borde de la tormenta es recto)
    local off = math.floor(((vx < 0 and -1 or 1) * t * 700 - camX) / 4) * 4
    love.graphics.setColor(1, 1, 1, k)
    local C = require 'src/ui/Clip'
    C.push(x0, y0, x1 - x0, y1 - y0)
    for y = y0 - (y0 + math.floor(camY)) % W, y1, W do
        for x = x0 + (off - x0) % W - W, x1, W do love.graphics.draw(veil, math.floor(x), math.floor(y), 0, 4, 4) end
    end
    C.pop()
    love.graphics.setColor(1, 1, 1, 1)
end

function Storm:render(camX, camY)
    self:renderVeil(camX, camY)
    Bliz.render(self, camX, camY)
end

-- Las props de la Ventisca con otros valores de fábrica
local DEFAULTS = { dir_left = false, dir_up = false, dir_down = false, warn = 1.2, blowMin = 2, blowMax = 2, gapMin = 2, gapMax = 2, firstDelay = 0.2 }
local props = {}
for i, p in ipairs(blizzard.props) do
    local c = {}
    for k, v in pairs(p) do c[k] = v end
    if DEFAULTS[p.key] ~= nil then c.default = DEFAULTS[p.key] end
    if c.group == 'Ventisca' then c.group = 'Tormenta' end
    if p.key == 'firstDelay' then c.label = 'Primer aviso, al entrar (s)' end
    props[i] = c
end

return {
    name = 'sandstorm', label = 'Tormenta de arena', category = 'Flappy', flappyOnly = true, class = Storm, awake = true,
    description = 'Solo niveles Flappy: un área donde, al llegar, avisa y sopla el viento con arena (empuja y tapa la vista). Por '
               .. 'defecto, hacia la derecha. Arrastra la esquina para el tamaño.',
    hide = 'all', defaults = { movement = 'static' }, inBlockOk = true,
    props = props,
    editor = blizzard.editor,
}
