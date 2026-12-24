-- La VENTISCA CIEGA de la Tundra (solo niveles Flappy; docs/design/flappy-zone-5-tundra.md): la tormenta de arena (mechanisms/
-- sandstorm.lua: espera a que entre un jugador, avisa y sopla; el ancla la para, un bloque cubre) con otro oficio: empuja POCO, pero no
-- deja VER: solo queda claro un círculo alrededor del monstruo. Entre racha y racha se abre un poco (CALM): se adivina lo que viene, se recuerda y se vuela.
-- Las GAFAS la aclaran (fx/Sight). Nada de golpe: lo que tapa (`amount`, 0-1) sube y baja poco a poco y se desvanece por los lados
-- según dónde está el jugador (`cover`). Tapa el nivel entero, así que se dibuja por encima de todo (renderOverlay), alrededor de él.
-- GRANIZO (`hail` > 0: uno cada tantos segundos de racha): trozos de hielo (traps/iceshot, sus súbditos de reserva) que caen de lado con el
-- viento, desde encima de la pantalla hacia donde estará el jugador si no hace nada; se ven A TRAVÉS de la nieve. Un pilar o una piedra los
-- para, el paraguas también, la ráfaga los rompe (el usuario, 2026-12-23: «quizá poner más objetos que te dañen»).
-- Arte: assets/images/world/flappy/whiteout.png (320x320: el círculo; lo de fuera, su color) y snowgust-Sheet.png, ×4; make_flappy_tundra.py.
local Entity = require 'src/world/entities/base/Entity'
local storm  = require 'src/world/entities/types/mechanisms/sandstorm'
local Sight  = require 'src/fx/Sight'
local Storm  = storm.class

local Out = Entity.extend(Storm, { debugColor = { 0.85, 0.93, 1 } })
Out.GUST = 'assets/images/world/flappy/snowgust-Sheet.png'
Out.FORCE = 0.45                                          -- × la Ventisca: a los lados ~150 px/s (volar: 330)
Out.CALM, Out.WARN_A = 0.66, 0.78                         -- lo que tapa entre rachas y avisando
Out.MAX = 0.97
Out.HAIL_POOL, Out.HAIL_SPD, Out.HAIL_X = 4, 330, 260     -- cuántos a la vez, px/s, y px de lado de los que caen
local UP, DOWN = 1 / 1.1, 1 / 1.4                         -- por segundo
-- Los dos aspectos (`look`): la nieve de la Tundra y la ESPUMA del Océano, que en vez de granizo arrastra tablones (traps/cannonball.lua)
local D = 'assets/images/world/flappy/'
Out.LOOKS = {
    snow  = { hole = D .. 'whiteout.png', gust = D .. 'snowgust-Sheet.png', col = { 206 / 255, 222 / 255, 242 / 255 }, thing = 'iceshot' },
    spray = { hole = D .. 'spray.png', gust = D .. 'spraygust-Sheet.png', col = { 176 / 255, 214 / 255, 222 / 255 }, thing = 'cannonball' },
}

function Out:init()
    Storm.init(self)
    self.L = Out.LOOKS[self.props.look] or Out.LOOKS.snow
    self.GUST = self.L.gust
    self.summonKey, self.hailT = 'wo' .. self.col .. ',' .. self.row, 0
end

function Out:throwHail(level)
    local a = level.autoScroll
    local ws = a and a.state == 'run' and a.speed or 0
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false and not pa.frozen and self:inside(pa.x, pa.y) then
            local n = self:freeMinion(level, self.L.thing)
            if not n then return end
            local wx = self:pushDir()
            local side = (wx ~= 0 and wx or -1) * Out.HAIL_X
            local y0 = -30
            -- (donde estará al llegar el granizo, dejándose llevar por la pantalla)
            local tx = pa.x + ws * math.sqrt(side * side + (pa.y - y0) ^ 2) / Out.HAIL_SPD
            n:appearAt(tx - side, y0)
            n:shoot(tx, pa.y, nil, nil, Out.HAIL_SPD)
            n.falls, n.plank = true, true
            Sound.play(self.L.thing == 'iceshot' and 'iceShotFire' or 'windGust')
        end
    end
end

function Out:tickLook(dt)
    local want = (self.state == 'blow' and 1) or (self.state == 'warn' and Out.WARN_A) or (self.awakeT and Out.CALM) or 0
    if self.amount < want then self.amount = math.min(want, self.amount + UP * dt)
    else self.amount = math.max(want, self.amount - DOWN * dt) end
    self.windT = self.amount > 0 and self.windT + dt or 0
end

function Out:clientStep(level, pa, dt)
    self.awakeT = pa and self:edgeK(pa.x) > 0 or nil
    Storm.clientStep(self, level, pa, dt)
end

function Out:updateCustom(dt, level)
    self.awakeT = nil
    for _, pa in ipairs(level.players or {}) do if not pa.dying and self:edgeK(pa.x) > 0 then self.awakeT = true end end
    local hail = self.props.hail or 0
    if hail > 0 and self.state == 'blow' and self.deadTimer < (self.blowT or 2.5) - 0.3 then
        self.hailT = self.hailT - dt
        if self.hailT <= 0 then self.hailT = hail; self:throwHail(level) end
    elseif self.state ~= 'blow' then self.hailT = 0.35 end
    return Storm.updateCustom(self, dt, level)
end

-- Cuánto le tapa a `pa` (0-1)
function Out:cover(pa)
    local k = pa.hasEffect and pa:hasEffect('sight') and Sight.VEIL or 1
    return self.amount * self:edgeK(pa.x) * Out.MAX * k
end

local holes = {}
function Out:render() end
function Out:renderOverlay(camX, camY, viewer)
    if not viewer then return end
    camX, camY = math.floor(camX), math.floor(camY)
    local a = self:cover(viewer)
    if a > 0 then
        local COL = self.L.col
        local hole = holes[self.L.hole]
        if not hole then
            hole = love.graphics.newImage(self.L.hole)
            hole:setFilter('nearest', 'nearest')
            holes[self.L.hole] = hole
        end
        local w, h = hole:getWidth() * 4, hole:getHeight() * 4
        local x, y = math.floor((viewer.x - camX - w / 2) / 4) * 4, math.floor((viewer.y - camY - h / 2) / 4) * 4
        love.graphics.setColor(1, 1, 1, a)
        love.graphics.draw(hole, x, y, 0, 4, 4)
        love.graphics.setColor(COL[1], COL[2], COL[3], a)
        if y > 0 then love.graphics.rectangle('fill', 0, 0, WINDOW_W, y) end
        if y + h < WINDOW_H then love.graphics.rectangle('fill', 0, y + h, WINDOW_W, WINDOW_H - y - h) end
        local y0, y1 = math.max(0, y), math.min(WINDOW_H, y + h)
        if x > 0 then love.graphics.rectangle('fill', 0, y0, x, y1 - y0) end
        if x + w < WINDOW_W then love.graphics.rectangle('fill', x + w, y0, WINDOW_W - x - w, y1 - y0) end
        -- los copos corriendo con el viento, por encima
        self:drawGusts(camX, camY, camX + WINDOW_W, camY + WINDOW_H, camX, camY, self.windT, a * (self.state == 'blow' and 0.9 or 0.35))
    end
    -- su granizo, por encima de la nieve: se le ve venir
    if (self.props.hail or 0) > 0 and self.levelRef then
        for _, n in ipairs(self:minions(self.levelRef)) do n:render(camX, camY) end
    end
    if self.state == 'warn' and self:edgeK(viewer.x) > 0 then
        love.graphics.setColor(1, 1, 1, 1)
        require('src/world/entities/types/mechanisms/blizzard').class.render(self, camX, camY)      -- (las flechas del aviso)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

local props = {}
local DEFAULTS = { warn = 1.0, blowMin = 2.6, blowMax = 2.6, gapMin = 1.6, gapMax = 1.6, firstDelay = 0.4 }
for i, p in ipairs(storm.props) do
    local c = {}
    for k, v in pairs(p) do c[k] = v end
    if DEFAULTS[p.key] ~= nil then c.default = DEFAULTS[p.key] end
    if c.group == 'Tormenta' then c.group = 'Ventisca' end
    props[i] = c
end
props[#props + 1] = { key = 'look', kind = 'enum', label = 'Aspecto', group = 'Ventisca', default = 'snow',
                      options = { { value = 'snow', label = 'Nieve (Tundra)' }, { value = 'spray', label = 'Espuma del mar (Océano)' } } }
props[#props + 1] = { key = 'hail', kind = 'number', label = 'Granizo cada (s; 0 = no)', group = 'Ventisca', default = 0, min = 0, max = 5, step = 0.1 }

return {
    name = 'whiteout', label = 'Ventisca ciega', category = 'Flappy', flappyOnly = true, class = Out, awake = true,
    description = 'Solo niveles Flappy: un área donde, a rachas, la nieve no deja ver más que un círculo alrededor del monstruo y el viento '
               .. 'empuja un poco; con granizo, si quieres. Arrastra la esquina para el tamaño.',
    hide = 'all', defaults = { movement = 'static' }, inBlockOk = true,
    props = props,
    summons = function(pl)
        local out = {}
        if ((pl.props or {}).hail or 0) > 0 then
            for _ = 1, Out.HAIL_POOL do out[#out + 1] = { type = (Out.LOOKS[pl.props.look] or Out.LOOKS.snow).thing, col = pl.col, row = pl.row, summonKey = 'wo' .. pl.col .. ',' .. pl.row } end
        end
        return out
    end,
    editor = storm.editor,
}
