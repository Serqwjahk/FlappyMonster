-- FOCO del Monstruo Malvado (solo niveles Flappy; docs/design/flappy-zone-5-tundra.md): cuelga del techo o de una piedra (`mount` 'up') o
-- está de pie en su soporte ('down') y BARRE con su haz, siempre al mismo ritmo.
--   'sweep'  va y viene ± `swing` grados alrededor de `tilt` (0 = a plomo; + = hacia la derecha) cada `period` s
--   'lock'   alguien ha estado SPOT s en la luz: el haz lo sigue (como mucho TRACK grados/s y TURN_MORE de más a los lados) y, mientras lo
--            tiene, cada SHOT_EVERY s dispara un TIRO DE HIELO a donde está (avisa AIM_T antes). Si lo pierde LOSE s, vuelve a barrer
-- La luz ATRAVIESA el hielo de los pilares; el tiro no: detrás de uno se está a salvo. Va a por el SEÑUELO si lo hay (systems/Decoy).
-- La ráfaga lo revienta. Lo que se dibuja sale de `ang` (viaja en netPack), state y deadTimer.
-- Arte: assets/images/world/flappy/searchlight-Sheet.png (5 cuadros 24x24, colgando: de mirar a la izquierda a mirar a la derecha), ×4;
-- make_flappy_tundra.py. El haz, a tiras de 8 px.
local Entity = require 'src/world/entities/base/Entity'
local Decoy  = require 'src/world/systems/Decoy'
local Mud    = require 'src/world/systems/FlightMud'

local Light = Entity.extend(Entity, { debugColor = { 1, 0.95, 0.5 },
    hitbox = { outerW = 1, outerH = 1, innerW = 0.8, innerH = 0.8 } })
local rad = math.rad
Light.HALF = rad(9)                    -- media anchura del haz
Light.REACH = 11.5 * TILE_PX
Light.SPOT, Light.LOSE = 0.3, 0.6
Light.AIM_T, Light.SHOT_EVERY = 0.65, 1.1
Light.TRACK, Light.TURN_MORE = rad(75), rad(12)
Light.POOL = 3
Light.LENS = 26                        -- px del eje al cristal

local S, FW = 4, 24
local strip
function Light.loadAssets() strip = strip or require('src/fx/SpriteStrip').load('assets/images/world/flappy/searchlight-Sheet.png', FW) end
function Light.sizePx() return FW * S, FW * S end

function Light:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state, self.deadTimer = 'sweep', 0
    self.clock = self.props.first or 0
    self.seenT, self.lostT, self.shotT = 0, 0, 0
    self.summonKey = 'sl' .. self.col .. ',' .. self.row
    self.ang = self:sweepAngle()
end
function Light:canBeStomped() return false end
function Light:canBeKnocked() return false end
function Light:canFreeze() return false end
function Light:isObstacle() return false end
function Light:interact() return nil end

function Light:down() return self.props.mount ~= 'down' end          -- (cuelga: alumbra hacia abajo)
function Light:lampPos() return (self.col - 0.5) * TILE_PX, (self.row - 0.5) * TILE_PX end
function Light:sweepAngle()
    return rad((self.props.tilt or 0) + (self.props.swing or 30) * math.sin(self.clock * 2 * math.pi / (self.props.period or 5)))
end
function Light:beamAngle() return self.ang end
-- La x del centro del haz a la altura `y`
function Light:beamAt(y)
    local lx, ly = self:lampPos()
    return lx + math.abs(y - ly) * math.tan(self.ang)
end
-- El ángulo con que vería (x, y), y si está a su alcance
function Light:angleTo(x, y)
    local lx, ly = self:lampPos()
    local dx, dy = x - lx, (y - ly) * (self:down() and 1 or -1)
    return math.atan2(dx, dy), dy > 0 and dx * dx + dy * dy < Light.REACH * Light.REACH
end
-- (no se llama `lights`: ese gancho es el de lo que da luz en un nivel a oscuras, src/fx/Darkness.lua)
function Light:sees(o)
    local a, near = self:angleTo(o.x, o.y)
    return near and math.abs(a - self.ang) < Light.HALF + rad(2)
end
-- A quién alumbra (el muñeco, antes que su dueño)
function Light:litTarget(level)
    for _, pa in ipairs(level.players or {}) do
        local o = Decoy.of(pa)
        if not pa.dying and pa.alive ~= false and not pa.frozen and self:sees(o) then return o end
    end
end

function Light:fire(level, o)
    local n = self:freeMinion(level, 'iceshot')
    if not n then return end
    local lx, ly = self:lampPos()
    n:appearAt(lx + math.sin(self.ang) * Light.LENS, ly + math.cos(self.ang) * Light.LENS * (self:down() and 1 or -1))
    n:shoot(o.x, o.y)
    Sound.play('iceShotFire')
end

local function toward(v, to, d) return v < to and math.min(to, v + d) or math.max(to, v - d) end

function Light:updateCustom(dt, level)
    if not level then return true end
    self.deadTimer = self.deadTimer + dt
    local o = self:litTarget(level)
    if self.state == 'sweep' then
        self.clock = self.clock + dt
        self.ang = toward(self.ang, self:sweepAngle(), Light.TRACK * dt)
        self.seenT = o and self.seenT + dt or 0
        if self.seenT >= Light.SPOT then
            self.state, self.deadTimer, self.seenT, self.lostT, self.shotT = 'lock', 0, 0, 0, Light.AIM_T
            Sound.play('lightLock')
        end
    elseif self.state == 'lock' then
        self.lostT = o and 0 or self.lostT + dt
        if o then
            local mid, max = rad(self.props.tilt or 0), rad(self.props.swing or 30) + Light.TURN_MORE
            local a = math.max(mid - max, math.min(mid + max, (self:angleTo(o.x, o.y))))
            self.ang = toward(self.ang, a, Light.TRACK * dt)
            self.shotT = self.shotT - dt
            if self.shotT <= 0 then self.shotT = Light.SHOT_EVERY; self:fire(level, o) end
        elseif self.lostT >= Light.LOSE then
            self.state, self.deadTimer, self.seenT = 'sweep', 0, 0
        end
    end
    return true
end

function Light:netPack() return { math.floor(math.deg(self.ang) * 100 + 0.5), math.floor(math.max(0, self.shotT) * 100 + 0.5) } end
function Light:netApply(a, b, f)
    if not b or type(b[1]) ~= 'number' then return end
    self.ang = rad((a[1] + (b[1] - a[1]) * (f or 1)) / 100)          -- (30 fotos por segundo: el haz, seguido)
    self.shotT = (b[2] or 0) / 100
end

-- El HAZ, a tiras de 8 px, de (lx, ly) hacia abajo o arriba: lo usan el foco y el Rompehielos (que lo gira a cualquier lado: `beam`)
local beam
function Light.drawBeam(lx, ly, ang, down, reach, y1, r, g, b, a)
    local tl, tr = math.tan(ang - Light.HALF), math.tan(ang + Light.HALF)
    -- (75 franjas por foco: en un lote — src/fx/RectBatch.lua —)
    beam = beam or require('src/fx/RectBatch').new(nil, 512)
    beam:begin()
    for d = 24, reach, 8 do
        local y = down and ly + d or ly - d - 8
        if down and y >= y1 or not down and y < -8 then break end
        local x0, x1 = math.floor((lx + d * tl) / 4) * 4, math.floor((lx + d * tr) / 4) * 4
        beam:color(r, g, b, a * math.min(1, (reach - d) / 200))
        if x1 > x0 then beam:rect(x0, y, x1 - x0, 8) end
        if x1 - x0 > 24 then beam:rect(x0 + 12, y, x1 - x0 - 24, 8) end
    end
    beam:draw()
end

function Light:render(camX, camY)
    if not self.alive or Entity.SPECIAL_DEATH[self.state] then return end
    local wx, wy = self:lampPos()
    local lx, ly = math.floor(wx - camX), math.floor(wy - camY)
    if lx < -Light.REACH or lx > WINDOW_W + Light.REACH then return end
    Light.loadAssets()
    local lock = self.state == 'lock'
    local aim = lock and self.shotT < 0.3 and math.floor(love.timer.getTime() * 20) % 2 == 0
    local lv = self.levelRef
    local y1 = lv and lv.mud and math.floor(Mud.surfaceY(lv) - camY) or WINDOW_H
    Light.drawBeam(lx, ly, self.ang, self:down(), Light.REACH, y1, 1, lock and 0.62 or 0.95, lock and 0.4 or 0.66, aim and 0.34 or lock and 0.24 or 0.15)
    love.graphics.setColor(1, 1, 1, 1)
    local f = math.max(1, math.min(5, math.floor(math.deg(self.ang) / 18 + 3.5)))
    local dn = self:down()
    strip:draw(f, lx, ly, 0, S, dn and S or -S)
end
Light.wantsLevel = true

return {
    name = 'searchlight', label = 'Foco', category = 'Flappy', flappyOnly = true, pace = 'trapPace',
    diesToSpecial = true,
    description = 'Solo niveles Flappy: barre con su luz; si te encuentra, te sigue y te dispara hielo. La luz atraviesa los pilares, los tiros '
               .. 'no. La ráfaga lo revienta. Cuelga del techo o va de pie sobre un soporte.',
    class = Light, debris = { material = 'metal' },
    defaults = { movement = 'static' }, hide = 'all', inBlockOk = true,
    props = {
        { key = 'mount', kind = 'enum', label = 'Va', group = 'Foco', default = 'up',
          options = { { value = 'up', label = 'Colgado (alumbra abajo)' }, { value = 'down', label = 'De pie (alumbra arriba)' } } },
        { key = 'swing', kind = 'number', label = 'Barre (grados a cada lado)', group = 'Foco', default = 30, min = 0, max = 60, step = 1 },
        { key = 'tilt', kind = 'number', label = 'Centro del barrido (grados)', group = 'Foco', default = 0, min = -50, max = 50, step = 1,
          help = '0 = a plomo; más, hacia la derecha' },
        { key = 'period', kind = 'number', label = 'Ida y vuelta (s)', group = 'Foco', default = 5, min = 2, max = 20, step = 0.5 },
        { key = 'first', kind = 'number', label = 'Adelantado (s)', group = 'Foco', default = 0, min = 0, max = 20, step = 0.1 },
    },
    summons = function(pl)
        local key, out = 'sl' .. pl.col .. ',' .. pl.row, {}
        for _ = 1, Light.POOL do out[#out + 1] = { type = 'iceshot', col = pl.col, row = pl.row, summonKey = key } end
        return out
    end,
    editor = { sprite = 'assets/images/world/flappy/searchlight-Sheet.png', frameW = FW },
}
