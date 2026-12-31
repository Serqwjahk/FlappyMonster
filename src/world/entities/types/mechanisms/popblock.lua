-- EL BLOQUE SORPRESA (docs/design/puzzle-rooms.md § 7): una casilla sólida que guarda UN objeto. Un cabezazo desde abajo lo saca
-- encima, de pie en el bloque; si no hay sitio, tiembla y suena sordo.
--   * El trampolín es del bloque: otro cabezazo lo recoge (si no hay nadie en él).
--   * Una caja o una bomba se la lleva el jugador: mientras exista, el bloque no hace nada; destruida, da otra (así nunca hay
--     una sala sin salida por haber gastado la bomba).
-- No se rompe con nada. El objeto es de RESERVA (`summons`, como lo de la Tubería dispensadora: Entity:freeMinion).
-- Arte: assets/images/mechanisms/popblock/ (tools/art/world/make_trailgummy.py). Sonidos: tools/sounds/trailgummy.py.
local Entity = require 'src/world/entities/base/Entity'

local Pop = Entity.extend(Entity, { debugColor = { 1, 0.85, 0.3 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
Pop.solidFull = true
Pop.takesCell = true

local T, S    = TILE_PX, GUMMY_SCALE
local STUCK_T = 0.25                 -- s de temblor cuando no cabe
local BUMP_T  = 0.15                 -- s del saltito del cabezazo
local INSET   = 4                    -- px: no se mira la casilla de al lado
local ITEMS = { trampoline = true, box = true, smallbox = true, bombobject = true }
local function itemOf(p) return ITEMS[p.item] and p.item or 'trampoline' end
local function keyOf(col, row) return 'pop' .. col .. ',' .. row end

function Pop.sizePx() return T, T end
function Pop:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.state, self.deadTimer, self.stuckT, self.bumpT = 'full', 0, 0, 0
    self.summonKey = keyOf(self.col, self.row)
end
function Pop:isSolidBody() return self.alive end
function Pop:interact() return nil end
function Pop:canBeStomped() return false end
function Pop:canBeKnocked() return false end
function Pop:canBeLaunched() return false end
function Pop:canFreeze() return false end
function Pop:canBeEaten() return false end
function Pop:onSpecialHit() return false end

-- El que está fuera (nil: lo tiene dentro)
function Pop:outNow(level)
    for _, m in ipairs(self:minions(level)) do if m.alive then return m end end
end

function Pop:roomAbove(level)
    local x0, y0, w = (self.col - 1) * T + INSET, (self.row - 2) * T + INSET, T - 2 * INSET
    for i = 0, 2 do
        for j = 0, 2 do
            local x, y = x0 + i * w / 2, y0 + j * w / 2
            if level:collisionAt(x, y) or level:bodyAt(x, y, self) then return false end
        end
    end
    return not level:boxTaken(x0, y0, w, w, self)
end

function Pop:stuck() self.stuckT = STUCK_T; Sound.play('crusherStuck') end

function Pop:onHeadBump(pa, level)
    if not level or level.canBreak == false then return end
    if pa and level.echoHear then level.echoHear('bump', self) end
    local m = self:outNow(level)
    if not m then
        m = self:freeMinion(level, itemOf(self.props))
        if not m or not self:roomAbove(level) then return self:stuck() end
        m:appearAt(self.x, (self.row - 1) * T - m.outerH / 2)
        self.bumpT = BUMP_T
        Sound.play('popOut')
    elseif m.def.name == 'trampoline' then
        local b = m:getOuterBounds()
        if level:boxTaken(b.x, b.y - INSET, b.w, b.h, m) then return self:stuck() end
        m.alive, m.state = false, 'reserve'
        self.bumpT = BUMP_T
        Sound.play('popIn')
    else return end
    Entity.emitFx('smoke', self.x, self.y - T)
end

function Pop:updateCustom(dt, level)
    self.deadTimer = self.deadTimer + dt
    self.stuckT, self.bumpT = math.max(0, self.stuckT - dt), math.max(0, self.bumpT - dt)
    self.state = self:outNow(level) and 'empty' or 'full'
    return true
end

function Pop:netAtRest() return self.state == 'full' end
function Pop:netRest() self.state = 'full' end

-- ── Dibujo ──────────────────────────────────────────────────────────────────────
local sheet
local function drawAt(frame, x, y, k)
    sheet = sheet or require('src/fx/SpriteStrip').load('assets/images/mechanisms/popblock/popblock-Sheet.png', 16)
    love.graphics.setColor(1, 1, 1, 1)
    sheet:draw(frame, x, y, 0, k, k)
end
function Pop:render(camX, camY)
    local dx = self.stuckT > 0 and ((math.floor(self.deadTimer * 30) % 2 == 0) and -2 or 2) or 0
    local dy = self.bumpT > 0 and -math.floor(math.sin(math.pi * self.bumpT / BUMP_T) * 2 + 0.5) * S or 0
    drawAt(self.state == 'empty' and 2 or 1, math.floor(self.x - camX) + dx, math.floor(self.y - camY) + dy, S)
end

return {
    name = 'popblock', near = true, label = 'Bloque sorpresa', category = 'Mecanismos', class = Pop,
    description = 'Un cabezazo desde abajo saca un objeto encima (necesita la casilla de arriba libre). El trampolín se recoge con otro '
               .. 'cabezazo; una caja o una bomba se la lleva el jugador, y cuando se destruye el bloque da otra.',
    defaults = { movement = 'static' }, hide = 'all',
    props = {
        { key = 'item', kind = 'enum', label = 'Guarda', group = 'Bloque sorpresa', default = 'trampoline',
          options = { { value = 'trampoline', label = 'Trampolín' }, { value = 'box', label = 'Caja grande' },
                      { value = 'smallbox', label = 'Caja pequeña' }, { value = 'bombobject', label = 'Bomba' } } },
        { key = 'power', kind = 'number', label = 'Potencia del trampolín', group = 'Bloque sorpresa', default = 1.5, min = 0.5, max = 4, step = 0.05,
          help = 'Solo si guarda un trampolín. A 1.5, el Gummy del camino cae 3 casillas más allá' },
    },
    summons = function(pl)
        local p = pl.props or {}
        local item = itemOf(p)
        return { { type = item, col = pl.col, row = pl.row, summonKey = keyOf(pl.col, pl.row),
                   props = item == 'trampoline' and { power = tonumber(p.power) or 1.5 } or { respawn = 0 } } }
    end,
    editor = { draw = function(x, y, s) drawAt(1, x + s / 2, y + s / 2, s / 16) end },
}
