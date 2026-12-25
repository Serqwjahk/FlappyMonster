-- EL INFLADOR (el de los balones de baloncesto; 2026-12-21, el usuario; docs/gameplay/carry-and-push.md § The pump and the
-- balloon fish): se coge y se lanza como la Caja pequeña (hereda de ella), pero NUNCA se rompe. De pie en el suelo, cada
-- GROUND POUND encima mete un golpe de aire en lo que haya a `reach` casillas que lo quiera (`wantsAir` / `pumpUp` /
-- `mouth` / `faceTo`: mechanisms/balloonfish.lua); sin nada que inflar, solo chirría. Cerca de lo que infla se ve la
-- manguera puesta.
-- PERDIDO: en la lava o fuera del nivel vuelve a su sitio; y si se queda `lostTime` s tirado lejos de lo que infla y sin
-- nadie cerca, también (nadie se queda sin él: al otro lado de un muro, en el fondo…).
-- Red: lo de la Caja + golpes dados (el cliente anima al verlo cambiar) y la boca a la que va la manguera.
-- Arte: assets/images/items/pump/ (tools/art/world/make_balloon_fish.py). Sonidos: pumpStroke / pumpEmpty.
local Entity   = require 'src/world/entities/base/Entity'
local SmallBox = require('src/world/entities/types/items/box')[2].class

local Pump = Entity.extend(SmallBox, { debugColor = { 1, 0.5, 0.2 } })

local S, T     = GUMMY_SCALE, TILE_PX
local W, H     = 14, 15          -- px de arte
local STROKE_T = 0.2             -- s con el mango abajo
local NEAR     = 9 * T           -- un jugador a esta distancia: no está perdido
function Pump.sizePx() return 12 * S, H * S end

function Pump:init()
    SmallBox.init(self)
    self.strokes, self.strokeT, self.lostT = self.strokes or 0, 0, 0
    self.hoseX, self.hoseY = nil, nil
end

-- No se rompe: solo lo que lo saca del nivel (lava, caerse) lo devuelve a su sitio
function Pump:breakApart(quiet) if quiet then return SmallBox.breakApart(self, true) end end
function Pump:onBlastHit() end

-- Lo que puede inflar ahora: lo más cercano a su alcance que quiera aire
function Pump:target(level)
    local r = (self.props.reach or 4) * T
    local best, bd
    for _, e in ipairs(level and level.liveEntities or {}) do
        if e.pumpUp and e:wantsAir() then
            local mx, my = e:mouth()
            local dx, dy = math.abs(e.x - self.x), math.abs(my - self.y)
            if dx <= r and dy <= 3 * T and (not bd or dx < bd) then best, bd = e, dx end
        end
    end
    return best
end

function Pump:onPound(pa, z)
    if self.state ~= 'rest' then return false end
    local b = self:getOuterBounds()
    if not (pa.standBody == self or (z.x < b.x + b.w and z.x + z.w > b.x and z.y < b.y + b.h + 4 and z.y + z.h > b.y - 4)) then return false end
    self.pounded = true          -- (el golpe se da en SU paso: online, sus sonidos los oye también quien pisa)
    return true
end

function Pump:updateCustom(dt, level)
    self.strokeT = math.max(0, (self.strokeT or 0) - dt)
    self.hoseX, self.hoseY = nil, nil
    if self.state ~= 'rest' then self.pounded = false end
    if self.state == 'rest' then
        local e = self:target(level)
        if self.pounded then
            self.strokes, self.strokeT = (self.strokes + 1) % 100, STROKE_T
            Sound.playAt(e and e:pumpUp() and 'pumpStroke' or 'pumpEmpty', self.x, self.y)
            Entity.emitFx('air_puff', self.x, self.y - self.outerH / 2)
            self.pounded = false
        end
        if e then
            e:faceTo(self.x)
            self.hoseX, self.hoseY = e:mouth()
        end
        -- ¿perdido?
        local lost = not e and (math.abs(self.x - self.home.x) > T or math.abs(self.y - self.home.y) > T)
        if lost then
            for _, pa in ipairs(level.players or {}) do
                if math.abs(pa.x - self.x) < NEAR and math.abs(pa.y - self.y) < NEAR then lost = false end
            end
            for _, o in ipairs(level.liveEntities or {}) do                -- (el pez está de viaje: se le espera)
                if o.pumpUp and math.abs(o.home.x - self.x) <= (self.props.reach or 4) * T then lost = false end
            end
        end
        self.lostT = lost and self.lostT + dt or 0
        if self.lostT >= (self.props.lostTime or 30) then self.lostT = 0; self:breakApart(true); return true end
    end
    return SmallBox.updateCustom(self, dt, level)
end

-- ── Red ───────────────────────────────────────────────────────────────────────
function Pump:netPack()
    local p = SmallBox.netPack(self)
    p[3] = self.strokes or 0
    p[4], p[5] = math.floor((self.hoseX or 0) + 0.5), math.floor((self.hoseY or 0) + 0.5)
    return p
end
function Pump:netApply(a, b, f)
    SmallBox.netApply(self, a, b, f)
    self.strokeT = math.max(0, (self.strokeT or 0) - love.timer.getDelta())
    if self.seenStrokes and self.seenStrokes ~= b[3] then self.strokeT = STROKE_T end
    self.seenStrokes = b[3]
    if (b[4] or 0) ~= 0 then self.hoseX, self.hoseY = b[4], b[5] else self.hoseX, self.hoseY = nil, nil end
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
local sheet, hose
function Pump:render(camX, camY)
    if self.state == 'gone' or self.state == 'broken' then return end
    local Strip = require 'src/fx/SpriteStrip'
    sheet = sheet or Strip.load('assets/images/items/pump/pump-Sheet.png', W)
    hose = hose or Strip.load('assets/images/items/pump/hose.png')
    love.graphics.setColor(1, 1, 1, 1)
    if self.hoseX and self.state == 'rest' then
        -- la manguera: trozos en una curva que cuelga, de su pie a la boca
        local dir = self.hoseX > self.x and 1 or -1
        local x0, y0 = self.x + dir * 4 * S, self.y + self.outerH / 2 - 3 * S
        local dx, dy = self.hoseX - x0, self.hoseY - y0
        local n = math.max(3, math.floor((math.abs(dx) + math.abs(dy)) / (2 * S)))
        for i = 0, n do
            local k = i / n
            local hx, hy = x0 + dx * k, y0 + dy * k - math.sin(k * math.pi) * 14
            hose:draw(1, math.floor((hx - camX) / S + 0.5) * S, math.floor((hy - camY) / S + 0.5) * S, 0, S, S)
        end
    end
    sheet:draw((self.strokeT or 0) > 0 and 2 or 1, math.floor(self.x - camX + 0.5), math.floor(self.y - camY + 0.5), 0, S, S)
end

return {
    name = 'pump', label = 'Inflador', category = 'Objetos', class = Pump, debris = { material = 'metal' },
    description = 'Inflador de balones: se coge (ARRIBA) y se lanza; no se rompe. Con el Pez globo que se monta cerca, cada '
               .. 'ground pound encima lo hincha un paso. Perdido lejos, vuelve a su sitio.',
    defaults = { movement = 'static', respawn = 2 },
    props = {
        { key = 'reach', kind = 'number', label = 'Alcance (casillas)', group = 'Inflador', default = 4, min = 1, max = 12, step = 0.5,
          help = 'Lo lejos que llega la manguera' },
        { key = 'lostTime', kind = 'number', label = 'Perdido, vuelve tras (s)', group = 'Inflador', default = 30, min = 5, max = 300, step = 5,
          help = 'Tirado lejos del pez y sin nadie cerca' },
        { key = 'respawn', kind = 'number', label = 'Reaparece tras (s)', group = 'Inflador', default = 2, min = 1, max = 30, step = 0.5 },
    },
    editor = { sprite = 'assets/images/items/pump/pump-Sheet.png', frameW = W },
}
