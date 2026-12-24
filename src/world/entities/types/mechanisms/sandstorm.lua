-- La TORMENTA DE ARENA (solo niveles Flappy; docs/design/flappy-zone-3-desert.md): una VENTISCA (mechanisms/blizzard.lua: el área,
-- el aviso con flechas, las rachas y el empujón, todo suyo) que
--   · ESPERA a que entre un jugador: el primer aviso es siempre al llegar, no a mitad de una racha que empezó sin él;
--   · sopla solo hacia donde dice el nivel (por defecto, la derecha): se puede aprender;
--   · puede MÁS QUE VOLAR EN CONTRA (FORCE; el usuario, 2026-12-23: «que representen realmente una amenaza»);
--   · TAPA la vista con un velo de arena (las GAFAS lo aclaran: src/fx/Sight.lua). Nada de golpe (el usuario, 2026-12-23): `amount`
--     (0-1, solo dibujo) asoma con el aviso, crece al soplar y se va posando después; y por los lados del área se desvanece
--     a lo largo de EDGE px (`edgeK`), en vez de cortarse.
-- Es viento: el ANCLA lo para y un bloque sólido cubre. Arte: assets/images/world/flappy/sandgust-Sheet.png (3 cuadros de 32x8) y
-- sandveil.png (32x32, se repite); tools/art/world/make_flappy_desert.py.
local Entity  = require 'src/world/entities/base/Entity'
local blizzard = require 'src/world/entities/types/mechanisms/blizzard'
local Sight   = require 'src/fx/Sight'
local Bliz    = blizzard.class

local Storm = Entity.extend(Bliz, { debugColor = { 0.95, 0.8, 0.5 } })
Storm.GUST = 'assets/images/world/flappy/sandgust-Sheet.png'

Storm.seenFar = true                                      -- (un área: systems/Seen)
Storm.FORCE = 1.4                                         -- × la Ventisca: a los lados 462 px/s (volar: 330)
Storm.EDGE = 6 * TILE_PX                                  -- px de desvanecido a cada lado del área
local HAZE, UP, DOWN = 0.3, 1 / 0.8, 1 / 1.2              -- velo durante el aviso; lo que sube y lo que baja por segundo

function Storm:init()
    Bliz.init(self)
    self.amount, self.windT = 0, 0
end

-- SOLO SU ASPECTO, para quien la levanta sin ser un área del nivel (el Sopladunas): quien la tiene le pone `state` ('calm', 'warn',
-- 'blow'), `deadTimer` y `dir` (1 derecha, 2 izquierda), llama a tickLook(dt) y la dibuja con render. No empuja ni suena
function Storm.look(x0, y0, x1, y1)
    return setmetatable({ x0 = x0, y0 = y0, x1 = x1, y1 = y1, props = {}, state = 'calm', deadTimer = 0, dir = 1, amount = 0, windT = 0 }, { __index = Storm })
end

-- 1 dentro del área; fuera, baja hasta 0 a EDGE px (suave en los dos extremos)
function Storm:edgeK(x)
    local d = math.max(self.x0 - x, x - self.x1, 0)
    local k = math.max(0, 1 - d / Storm.EDGE)
    return k * k * (3 - 2 * k)
end

function Storm:tickLook(dt)
    -- (acaba de posarse un poco después de la racha, no a la vez)
    local want = (self.state == 'blow' and 1) or (self.state == 'warn' and HAZE) or 0
    if self.amount < want then self.amount = math.min(want, self.amount + UP * dt)
    else self.amount = math.max(want, self.amount - DOWN * dt) end
    self.windT = self.amount > 0 and self.windT + dt or 0
end

-- Cliente en línea: el velo solo se dibuja; sale del estado que llega
function Storm:clientStep(level, pa, dt) self.levelRef = level; self:tickLook(dt or 0) end

function Storm:updateCustom(dt, level)
    self:tickLook(dt)
    if self.state == 'calm' then
        local inside = false
        for _, pa in ipairs(level.players or {}) do if not pa.dying and self:inside(pa.x, pa.y) then inside = true end end
        if not inside then self.levelRef, self.deadTimer = level, 0; return true end
    end
    return Bliz.updateCustom(self, dt, level)
end

local veil, quad
local STEP = 16                                           -- px de cada escalón del desvanecido
function Storm:renderVeil(vx0, vy0, vx1, vy1, camX, camY, k)
    if not veil then
        veil = love.graphics.newImage('assets/images/world/flappy/sandveil.png')
        veil:setFilter('nearest', 'nearest')
        veil:setWrap('repeat', 'repeat')
        quad = love.graphics.newQuad(0, 0, 1, 1, veil:getDimensions())
    end
    local dx, dy = self:pushDir()
    -- (pegado al nivel y corriendo con el viento, a píxeles de arte enteros)
    local run = math.floor(self.windT * 700 / 4)
    local function piece(x0, x1, a)
        if x1 <= x0 or a <= 0 then return end
        quad:setViewport(x0 / 4 - dx * run, vy0 / 4 - dy * run, (x1 - x0) / 4, (vy1 - vy0) / 4)
        love.graphics.setColor(1, 1, 1, k * a)
        love.graphics.draw(veil, quad, x0 - camX, vy0 - camY, 0, 4, 4)
    end
    piece(math.max(vx0, self.x0), math.min(vx1, self.x1), 1)
    -- los lados: escalones de STEP px, cada uno más claro
    for i = 0, Storm.EDGE / STEP - 1 do
        local a = self:edgeK(self.x1 + (i + 0.5) * STEP)
        piece(math.max(vx0, self.x1 + i * STEP), math.min(vx1, self.x1 + (i + 1) * STEP), a)
        piece(math.max(vx0, self.x0 - (i + 1) * STEP), math.min(vx1, self.x0 - i * STEP), a)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

function Storm:render(camX, camY)
    camX, camY = math.floor(camX), math.floor(camY)
    local vx0, vy0 = math.max(self.x0 - Storm.EDGE, camX), math.max(self.y0, camY)
    local vx1, vy1 = math.min(self.x1 + Storm.EDGE, camX + WINDOW_W), math.min(self.y1, camY + WINDOW_H)
    if self.amount > 0 and vx1 > vx0 and vy1 > vy0 then
        self:renderVeil(vx0, vy0, vx1, vy1, camX, camY, self.amount * Sight.veil(self.levelRef))
        self:drawGusts(vx0, vy0, vx1, vy1, camX, camY, self.windT, self.amount, function(x) return self:edgeK(x) end)
    end
    if self.state == 'warn' then Bliz.render(self, camX, camY) end      -- (las flechas del aviso)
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
