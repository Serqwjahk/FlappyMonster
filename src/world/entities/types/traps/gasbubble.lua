-- BURBUJAS DE GAS (solo niveles Flappy con lodo: docs/design/flappy-zone-2-swamp.md). Dos tipos:
--   gasvent    el RESPIRADERO, en la superficie del lodo de su columna: cada `every` s (× `trapPace`), con algún jugador a
--              menos de T.RANGE casillas, hincha una burbuja y la suelta (de su reserva: def.summons, como el lanzarredes)
--   gasbubble  sube a T.RISE px/s meneándose. Estados:
--     'grow'      hinchándose sobre el lodo (T.GROW_T s: aviso; aún no coge a nadie, pero el fuego sí la enciende)
--     'rise'      sube sola; tocarla ENVUELVE al jugador
--     'carry'     lo lleva hacia arriba a T.LIFT px/s, sin control a los lados (va con la ventana); hay que
--                 MACHACAR T.HOLD pulsaciones para reventarla (como el hielo o la Planta: PlayerAdventure:mashPresses, con la
--                 misma ayuda encima; el usuario, 2026-12-21: con un solo botón era "casi ignorable"). También se deshace arriba del todo, contra un sólido o un
--                 pilar y si le hacen daño a quien lleva
--     'fuse'      le ha llegado el fuego de otra: explota T.FUSE_T s después (la cadena se ve)
--     'exploding' fogonazo
--   Lo que ASPIRA (src/world/systems/Pull.lua, el Chupaciénagas) también la lleva mientras sube; `swallow()` se la traga.
--   La RÁFAGA del ataque especial (onSpecialHit) o cualquier explosión (onBlast) la hacen EXPLOTAR: Explosions.blast a
--   T.BLAST casillas: quita 1 al que esté cerca (quien va DENTRO también), enciende las burbujas vecinas y abre los
--   troncos podridos (crackwall con breakBy = 'blast').
-- Arte: assets/images/world/flappy/gasbubble-Sheet.png (3 cuadros 24x24, ×4) y gasvent.png (16x8, ×4);
-- tools/art/world/make_flappy_swamp.py.
local Entity     = require 'src/world/entities/base/Entity'
local Explosions = require 'src/world/systems/Explosions'
local Mud        = require 'src/world/systems/FlightMud'
local Seen       = require 'src/world/systems/Seen'

local T = {
    RISE = 110, LIFT = 190,       -- px/s sola y llevando a alguien
    WOBBLE = 10,                  -- px a cada lado
    R = 40,                       -- px del radio (tocar, techo, sólidos)
    GROW_T = 0.6, FUSE_T = 0.12, BLAST_T = 0.35,
    HOLD = 8,                     -- pulsaciones para salir
    BLAST = 1.8,                  -- casillas de la explosión
    AGAIN = 0.45,                 -- s que quien acaba de salir de una no entra en otra
    EVERY = 2.4, RANGE = 20, POOL = 4,
}
local SCALE, FW = 4, 24

local Bubble = Entity.extend(Entity, { debugColor = { 0.6, 0.9, 0.3 },
    hitbox = { outerW = 1.2, outerH = 1.2, innerW = 1, innerH = 1 } })
Bubble.T = T
local img, quads, ventImg
function Bubble.loadAssets()
    if img then return end
    img = love.graphics.newImage('assets/images/world/flappy/gasbubble-Sheet.png')
    img:setFilter('nearest', 'nearest')
    quads = {}
    for i = 1, 3 do quads[i] = love.graphics.newQuad((i - 1) * FW, 0, FW, FW, img:getDimensions()) end
    ventImg = love.graphics.newImage('assets/images/world/flappy/gasvent.png')
    ventImg:setFilter('nearest', 'nearest')
end
function Bubble.sizePx() return FW * SCALE, FW * SCALE end

function Bubble:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state, self.deadTimer, self.lifeT = 'grow', 0, 0
    self.baseX, self.rider = self.x, nil
end
function Bubble:canBeStomped() return false end
function Bubble:canBeKnocked() return false end
function Bubble:isObstacle() return false end
function Bubble:isGhost() return self.state == 'exploding' end
function Bubble:interact() return nil end

function Bubble:release()
    local pa = self.rider
    if pa and pa.gasBubble == self then pa.gasBubble, pa.gasT = nil, T.AGAIN end
    self.rider = nil
end

-- Revienta sin más (sin fuego)
-- (`popped`: el cliente en línea la reventó en su predicción; las fotos aún la traen un momento — afterNet —)
function Bubble:pop()
    self:release()
    self.alive, self.popped = false, true
    Sound.play('gasPop')
    for _ = 1, 5 do Entity.emitFx('gas_puff', self.x, self.y) end
end

-- Se la traga algo (la boquilla del Chupaciénagas): desaparece sin fuego; si llevaba a alguien, lo suelta
function Bubble:swallow()
    self:release()
    self.alive = false
    for _ = 1, 3 do Entity.emitFx('gas_puff', self.x, self.y) end
end

function Bubble:explode(level)
    if self.state == 'exploding' then return end
    self:release()
    self.state, self.deadTimer = 'exploding', 0
    Sound.play('bombBlast')
    Entity.emitFx('bomb_blast', self.x, self.y)
    Explosions.blast(level, self.x, self.y, { kill = -1, hurt = T.BLAST, push = T.BLAST }, self)
end

function Bubble:ignite()
    if self.state == 'exploding' or self.state == 'fuse' then return end
    self:release()
    self.state, self.deadTimer = 'fuse', 0
end
function Bubble:onBlast() self:ignite() end
function Bubble:onSpecialHit()
    if self.state == 'exploding' then return false end
    self:ignite()
    self.deadTimer = T.FUSE_T          -- (la ráfaga la enciende ya: explota en su paso siguiente)
    return true
end

-- Coge a quien la toca: en el paso del JUGADOR (PlayerFlight), para que el cliente en línea también lo prediga (`again`: repite un paso
-- en el que ya lo cogió). true = lo ha cogido
local function touches(self, pa)
    local dx, dy = pa.x - self.x, pa.y + 10 - self.y
    return self.state == 'rise' and dx * dx + dy * dy <= (T.R + 24) ^ 2
end
function Bubble:grab(pa, level, again)
    if pa.gasBubble or (pa.gasT or 0) > 0 then return end
    if not again and (self.state ~= 'rise' or not Seen.now(level, self, touches, pa)) then return end
    pa.gasBubble, pa.inMud, pa.gasMash = self, nil, 0
    pa:mashPresses(false)                                   -- (lo que ya estaba pulsado no cuenta)
    self.rider, self.hurt0 = pa, pa.hurtT or 0
    self.state, self.deadTimer = 'carry', 0
    Sound.play('gasWrap')
    return true
end

local function blocked(level, x, y)
    return level:isEnemySolidAt(x, y) or level:bodyAt(x, y) ~= nil
end

function Bubble:updateCustom(dt, level)
    if not level or not self.alive then return true end       -- (Sim también da el paso a las de la reserva)
    local st = self.state
    self.deadTimer = self.deadTimer + dt
    if (self.shakeT or 0) > 0 then self.shakeT = self.shakeT - dt end
    if st == 'exploding' then
        if self.deadTimer >= T.BLAST_T then self.alive = false end
        return true
    elseif st == 'fuse' then
        if self.deadTimer >= T.FUSE_T then self:explode(level) end
        return true
    elseif st == 'grow' then
        if self.deadTimer >= T.GROW_T then self.state, self.deadTimer = 'rise', 0 end
        return true
    elseif st == 'carry' then
        local pa = self.rider
        if not pa or pa.gasBubble ~= self or pa.dying or pa.alive == false or pa.frozen or (pa.hurtT or 0) > self.hurt0 then
            self:pop()
            return true
        end
        self.hurt0 = pa.hurtT or 0
        self.x, self.y = pa.x, pa.y + 10                        -- (el centro de lo que se ve del monstruo)
    else
        self.lifeT = self.lifeT + dt
        -- (lo que aspira también se la lleva: src/world/systems/Pull.lua)
        local pvx, pvy = require('src/world/systems/Pull').at(level, self.x, self.y, self)
        self.baseX = self.baseX + pvx * dt
        self.y = self.y - T.RISE * dt + pvy * dt
        self.x = self.baseX + math.sin(self.lifeT * 2.4) * T.WOBBLE
    end
    if self.y - T.R <= 0 or blocked(level, self.x, self.y - T.R) or blocked(level, self.x + T.R, self.y)
       or blocked(level, self.x - T.R, self.y) then self:pop() end
    return true
end

-- Red: el tirón (la sacude)
function Bubble:netPack() return { math.ceil(math.max(0, self.shakeT or 0) * 100) } end
function Bubble:netApply(a, b) self.shakeT = (b and b[1] or 0) / 100 end
-- Cliente en línea, tras poner lo que trae la foto (OnlineAdventureNet)
function Bubble:afterNet()
    if not self.popped then return end
    if self.alive and self.state == 'carry' then self.alive = false else self.popped = nil end
end
-- Cliente en línea: lleva al jugador de este aparato → va con él, no donde la foto (que va por detrás)
function Bubble:clientCarry(x, y)
    self.x, self.y, self.state, self.alive, self.popped = x, y + 10, 'carry', true, nil
end

function Bubble:_draw(camX, camY)
    local x, y = math.floor(self.x - camX), math.floor(self.y - camY)
    local f = math.floor(love.timer.getTime() * 5) % 2 + 1
    local s = SCALE
    if self.state == 'carry' and (self.shakeT or 0) > 0 then x = x + (math.floor(self.shakeT * 40) % 2 == 0 and 4 or -4) end   -- (cada tirón la sacude)
    if self.state == 'grow' then s = math.max(1, math.ceil(SCALE * self.deadTimer / T.GROW_T)) end
    if self.state == 'fuse' then f = 3 end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, quads[f], x, y, 0, s, s, FW / 2, FW / 2)
end
function Bubble:render(camX, camY)
    if not self.alive then return end
    if self.state == 'exploding' then
        local k = math.min(1, self.deadTimer / T.BLAST_T)
        local r = math.floor(TILE_PX * T.BLAST * (0.4 + 0.6 * k))
        love.graphics.setColor(0.8, 1, 0.35, 0.8 * (1 - k))
        love.graphics.rectangle('fill', math.floor(self.x - camX) - r, math.floor(self.y - camY) - r, r * 2, r * 2)
        love.graphics.setColor(1, 1, 1, 1)
    else
        self:_draw(camX, camY)
    end
end
function Bubble:drawsInFront() return self.state == 'carry' end      -- (con alguien dentro: por delante de él)

-- ── El respiradero ────────────────────────────────────────────────────────────
local Vent = Entity.extend(Entity, { debugColor = { 0.5, 0.6, 0.2 },
    hitbox = { outerW = 0.8, outerH = 0.4, innerW = 0.8, innerH = 0.4 } })
Vent.loadAssets = Bubble.loadAssets
function Vent.sizePx() return 64, 32 end
function Vent:init()
    self.moving, self.flying = false, true
    self.vx, self.vy = 0, 0
    self.state, self.deadTimer = 'idle', 0
    self.summonKey = 'gv' .. self.col .. ',' .. self.row
    self.waitT = tonumber(self.props.first) or 0
end
function Vent:canBeStomped() return false end
function Vent:isObstacle() return false end
function Vent:isGhost() return true end
function Vent:interact() return nil end

function Vent:updateCustom(dt, level)
    if not level then return true end
    self.y = Mud.surfaceY(level)
    local near = false
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and math.abs(pa.x - self.x) <= T.RANGE * TILE_PX then near = true end
    end
    if not near then return true end
    self.waitT = self.waitT - dt
    if self.waitT <= 0 then
        self.waitT = self.waitT + math.max(1, tonumber(self.props.every) or T.EVERY)
        local b = self:freeMinion(level, 'gasbubble')
        if b then
            b:appearAt(self.x, self.y - 20)
        end
    end
    return true
end
function Vent:render(camX, camY)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(ventImg, math.floor(self.x - camX) - 32, math.floor(self.y - camY) - 20, 0, 4, 4)
end

return {
    {
        name = 'gasvent', label = 'Respiradero de gas', category = 'Flappy', flappyOnly = true, pace = 'trapPace',
        description = 'Solo niveles Flappy con lodo: suelta burbujas de gas que suben. Meterse en una te lleva hacia arriba (machaca los botones '
                   .. 'para reventarla); la ráfaga o una explosión la hacen explotar, y eso abre los troncos podridos.',
        class = Vent,
        defaults = { movement = 'static' }, hide = 'all',
        props = {
            { key = 'every', kind = 'number', label = 'Cada (s)', group = 'Gas', default = T.EVERY, min = 1.6, max = 10, step = 0.2,
              help = 'Segundos entre burbujas' },
            { key = 'first', kind = 'number', label = 'Primera (s)', group = 'Gas', default = 0, min = 0, max = 10, step = 0.2,
              help = 'Segundos hasta la primera cuando el jugador se acerca (para desfasar varios)' },
        },
        summons = function(pl)
            local key, out = 'gv' .. pl.col .. ',' .. pl.row, {}
            for _ = 1, T.POOL do out[#out + 1] = { type = 'gasbubble', col = pl.col, row = pl.row, summonKey = key } end
            return out
        end,
        editor = { draw = function(x, y, s)
            Bubble.loadAssets()
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.draw(ventImg, x, y + s / 2, 0, s / 16, s / 16)
        end },
    },
    {
        name = 'gasbubble', label = 'Burbuja de gas', category = 'Flappy', flappyOnly = true, editorHide = true,
        description = 'Solo niveles Flappy: la suelta el Respiradero de gas.',
        class = Bubble,
        defaults = { movement = 'static' }, hide = 'all',
        props = {},
        editor = { sprite = 'assets/images/world/flappy/gasbubble-Sheet.png', frameW = FW },
    },
}
