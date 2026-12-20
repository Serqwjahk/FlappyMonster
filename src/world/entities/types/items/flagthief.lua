-- EL CRABBY LADRÓN (`flagthief`, 0.5.320; el usuario, 2026-12-20; docs/gameplay/flag-thief.md): un Crabby con antifaz y las
-- pinzas del Mega en chiquito que ROBA LA META. Solo en un jugador: AdventureState llama a `onSoloStart(level)`, que quita las
-- casillas de meta del nivel; sin esa llamada (servidor, cliente online, fondo del menú) no existe y la meta sigue en su sitio.
--   guard  escondido debajo de la bandera → alguien se acerca → steal  sale, se ríe → run
--   run    va a su siguiente PARADA corriendo y a saltos, atravesándolo todo (si te quedas muy atrás, te espera burlándose)
--   wait   en la parada. Solo ve DE LADO (SEE_X × SEE_Y casillas): te ve → react (un «!») → run a otra parada de la etapa,
--          la más lejos de ti. HACIA ARRIBA NO MIRA: cayéndole encima se le pilla; corriendo detrás, nunca
--   pisado → dazed (mareado) → la ETAPA siguiente (props stage1..3: sus paradas, en casillas). En la última: drop, la
--          bandera cae ahí mismo y vuelve a ser una casilla de meta de verdad; él sale volando.
-- No hace daño, y nada más que un pisotón le hace nada. Arte: tools/art/enemies/make_flag_thief.py
local Entity = require 'src/world/entities/base/Entity'

local S = 4
local W, H = 64, 92                 -- la caja: él (36) y la bandera encima
local Thief = Entity.extend(Entity, { debugColor = { 0.7, 0.4, 1 }, hitbox = { outerW = 0.9, outerH = 1, innerW = 0.8, innerH = 1 } })
Thief.animId = 'enemies/flagthief'
Thief.NEAR = 7                      -- casillas: alguien así de cerca y roba la bandera
Thief.SEE_X, Thief.SEE_Y = 5, 2.5   -- casillas a cada lado, y de alto
Thief.LAG = 11                      -- casillas: más atrás que esto, espera
Thief.STEAL_T, Thief.REACT_T, Thief.DAZED_T, Thief.DROP_T = 0.7, 0.28, 1.3, 0.75
local HOP_COLS, HOP_ROWS = 16, 9    -- lo que busca suelo por delante de un salto

function Thief.sizePx() return W, H end

function Thief:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.state, self.t, self.caught = 'off', 0, 0
    self.stages = {}
    for i = 1, 3 do
        local list = self.props['stage' .. i]
        if list and #list > 0 then self.stages[#self.stages + 1] = list end
    end
    self:feetAt(self.x, self.row * TILE_PX)
end

function Thief:feetAt(x, fy) self.x, self.footY, self.y = x, fy, fy - H / 2 end
function Thief:cell() return math.floor(self.x / TILE_PX) + 1, math.floor((self.footY - 1) / TILE_PX) + 1 end

-- Empieza el robo (solo un jugador). Sin paradas no hay nada que perseguir: la meta se queda donde está
function Thief:onSoloStart(level)
    if #self.stages == 0 then return end
    for r = 1, level.tileH do
        for c = 1, level.tileW do
            if level:getDef(c, r).trigger == 'finish' then level:setTileRaw(c, r, 0) end
        end
    end
    self.state, self.t = 'guard', 0
end

-- ── Solo un pisotón le hace algo ──────────────────────────────────────────────
function Thief:isObstacle() return false end
function Thief:canBePushed() return false end
function Thief:canBeKnocked() return false end
function Thief:canBeLaunched() return false end
function Thief:canFreeze() return false end
function Thief:canBeEaten() return false end
function Thief:onBlastHit() end
function Thief:onSpecialHit() end
function Thief:onLava() end
function Thief:knockback() end
function Thief:dieBurst() end
function Thief:resetToHome() end
function Thief:dieFling(dir) if self.leaving then Entity.dieFling(self, dir) end end
function Thief:netAtRest() return true end           -- (online nunca sale de 'off')
function Thief:netRest() end
function Thief:canBeStomped()
    return not self.hop and (self.state == 'wait' or self.state == 'react' or self.state == 'run')
end
function Thief:isBodyDisabled() return not self:canBeStomped() end

function Thief:stomp()
    if not self:canBeStomped() then return end
    self.caught = self.caught + 1
    self.t = 0
    Sound.play('crabPop', 1.3); Sound.play('megaHurt', 1.8)
    Entity.emitFx('gp_start', self.x, self.footY)
    if self.caught < #self.stages then self.state = 'dazed'; return end
    -- LA ÚLTIMA: suelta la bandera (cae en su casilla: _land) y sale volando
    self.dropC, self.dropR = self:cell()
    self.state = 'drop'
end
-- Lo que sale encima al pisarlo (AdventureState): por cuántas va
function Thief:stompNote() return self.caught .. '/' .. #self.stages end

-- ── Paradas y camino ──────────────────────────────────────────────────────────
function Thief:goTo(stop, laugh)
    self.target, self.hop, self.state, self.t = stop, nil, 'run', 0
    if laugh then self:laugh() end
end
function Thief:laugh() Sound.play('snowLaugh', 1.8) end
function Thief:stage() return self.stages[math.min(#self.stages, self.caught + 1)] end

-- A qué parada huye: la más lejos de `pa` de las otras de su etapa
function Thief:flee(pa)
    local c = self:cell()
    local best, bd
    for _, q in ipairs(self:stage()) do
        local d = math.abs((q.col - 0.5) * TILE_PX - pa.x)
        if q.col ~= c and (not bd or d > bd) then best, bd = q, d end
    end
    if best then self:goTo(best, true) else self.state, self.t = 'wait', 0 end
end

function Thief:sees(pa)
    local dx, dy = math.abs(pa.x - self.x), math.abs(pa.y - (self.footY - 30))
    return dx <= Thief.SEE_X * TILE_PX and dy <= Thief.SEE_Y * TILE_PX and dx > dy
end

-- La casilla donde pone los pies en la columna `c`: la de pie más cercana a la fila `r`, o nil (pinchos, vacío)
local function footing(level, c, r)
    for d = 0, HOP_ROWS do
        if level:isStandable(c, r - d) then return r - d end
        if d > 0 and level:isStandable(c, r + d) then return r + d end
    end
end

function Thief:startHop(c, r)
    local x1, y1 = (c - 0.5) * TILE_PX, r * TILE_PX
    local dx, dy = x1 - self.x, y1 - self.footY
    local dist = math.sqrt(dx * dx + dy * dy)
    self.hop = { x0 = self.x, y0 = self.footY, x1 = x1, y1 = y1, t = 0, T = math.max(0.3, dist / (self.props.flee * 1.15)),
                 h = 44 + 0.12 * dist + 0.2 * math.abs(dy) }
    Sound.play('hopJump', 1.3)
end

function Thief:stepHop(dt)
    local h = self.hop
    h.t = math.min(h.T, h.t + dt)
    local k = h.t / h.T
    self:feetAt(h.x0 + (h.x1 - h.x0) * k, h.y0 + (h.y1 - h.y0) * k - 4 * h.h * k * (1 - k))
    if k >= 1 then self.hop = nil; self:feetAt(h.x1, h.y1) end
end

function Thief:travel(dt, level)
    if self.hop then self:stepHop(dt); return end
    local tc, tr = self.target.col, self.target.row
    local tx = (tc - 0.5) * TILE_PX
    local c, r = self:cell()
    local dx = tx - self.x
    if math.abs(dx) < 1 then
        if r ~= tr then self:startHop(tc, tr); return end
        self.state, self.t = 'wait', 0
        return
    end
    local dir = dx > 0 and 1 or -1
    self.facing = dir
    local step = math.min(math.abs(dx), self.props.flee * dt)
    local mid = (c - 0.5) * TILE_PX
    -- (hasta el centro de su casilla siempre; más allá, solo si la siguiente tiene el mismo suelo)
    if (mid - self.x) * dir > 0.5 then step = math.min(step, (mid - self.x) * dir)
    elseif not level:isStandable(c + dir, r) and c ~= tc then
        for n = 1, HOP_COLS do
            local cc = c + dir * n
            if cc == tc then self:startHop(tc, tr); return end
            local rr = footing(level, cc, r)
            if rr then self:startHop(cc, rr); return end
        end
        self:startHop(tc, tr)
        return
    end
    self:feetAt(self.x + dir * step, self.footY)
end

-- ── Cada paso ─────────────────────────────────────────────────────────────────
function Thief:update(dt, level)
    local st = self.state
    if st == 'off' then return end
    if Entity.SPECIAL_DEATH[st] then return Entity.update(self, dt, level) end
    self.t = self.t + dt
    local pa, pd = self:nearestPlayer(level)
    if st == 'guard' then
        if pa and math.abs(pa.x - self.x) < Thief.NEAR * TILE_PX and math.abs(pa.y - self.y) < Thief.NEAR * TILE_PX then
            self.state, self.t = 'steal', 0
            self.facing = pa.x > self.x and 1 or -1
            self:laugh()
        end
    elseif st == 'steal' then
        if self.t >= Thief.STEAL_T then self:goTo(self:stage()[1]) end
    elseif st == 'run' then
        -- (te quedaste muy atrás: te espera en suelo firme, burlándose. Solo si de verdad vas POR DETRÁS de él)
        local dir = self.target.col * TILE_PX > self.x and 1 or -1
        if pa and not self.hop and (self.x - pa.x) * dir > Thief.LAG * TILE_PX then
            self.facing, self.taunt = -dir, true
        else
            self.taunt = nil
            self:travel(dt, level)
        end
        self.animT = self.taunt and 0 or self.animT + dt
    elseif st == 'wait' then
        if pa then self.facing = pa.x > self.x and 1 or -1 end
        if pa and self:sees(pa) then self.state, self.t = 'react', 0; Sound.play('megaClack', 1.7) end
    elseif st == 'react' then
        if self.t >= Thief.REACT_T then if pa then self:flee(pa) else self.state = 'wait' end end
    elseif st == 'dazed' then
        if self.t >= Thief.DAZED_T then self:goTo(self:stage()[1], true) end
    elseif st == 'drop' then
        if self.t >= Thief.DROP_T then self:_land(level) end
    end
end

function Thief:_land(level)
    level:setTileRaw(self.dropC, self.dropR, TILE_FINISH)
    Sound.play('checkpoint', 1.2)
    Entity.emitFx('collect', (self.dropC - 0.5) * TILE_PX, (self.dropR - 0.5) * TILE_PX)
    self.leaving, self.flagGone = true, true
    self:dieFling(self.facing)
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
local flagDef
local function drawFlag(cx, top)
    flagDef = flagDef or require('src/world/tiles/TileTypes').get(TILE_FINISH)
    flagDef.draw(flagDef, { x = math.floor(cx - TILE_PX / 2 + 0.5), y = math.floor(top + 0.5), size = TILE_PX, time = love.timer.getTime(), col = 0 })
end

function Thief:render(camX, camY)
    local st = self.state
    if st == 'off' then
        if not EDITOR_VIEW then return end
        st = 'wait'
    end
    local set = self:anims()
    local x, fy = math.floor(self.x - camX + 0.5), math.floor(self.footY - camY + 0.5)
    local now = love.timer.getTime()
    local f = self.facing or 1
    love.graphics.setColor(1, 1, 1, 1)
    if st == 'guard' then
        set:draw('hidden', 0, x, fy, 0, S * f, S)
        drawFlag(x, fy - TILE_PX)
        return
    elseif Entity.SPECIAL_DEATH[st] then
        set:draw('idle', 0, x, math.floor(self.y - camY), self.deadTimer * Entity.FLING_SPIN * f, S * f, S, 8, 5)
        return
    elseif st == 'dazed' or st == 'drop' then
        -- (aplastado; la bandera salta por los aires y vuelve a caerle encima — en la última, a su casilla —)
        set:draw('dead', 0, x, fy, 0, S * f, S)
        local k = math.min(1, self.t / (st == 'drop' and Thief.DROP_T or 0.8))
        local rest = st == 'drop' and TILE_PX or TILE_PX + 16
        local fx = st == 'drop' and (self.dropC - 0.5) * TILE_PX - camX or x
        drawFlag(fx, fy - rest - 4 * 90 * k * (1 - k))
        return
    end
    -- de pie: anda, espera dando saltitos de burla, o se sobresalta
    local up, jit = 0, 0
    local moving = st == 'run' and not self.taunt
    if not moving and st ~= 'steal' and st ~= 'react' then up = math.floor(math.abs(math.sin(now * 9)) * 8) end
    if st == 'react' then jit = (math.floor(now * 40) % 2) * 4 - 2 end
    local lift = 34
    if st == 'steal' then
        set:draw('unhide', self.t, x, fy, 0, S * f, S)
        lift = 34 * math.min(1, self.t / 0.45)
    else
        set:draw(moving and 'walk' or 'idle', moving and (self.hop and 0 or self.animT) or 0, x + jit, fy - up, 0, S * f, S)
    end
    drawFlag(x + jit, fy - up - lift - TILE_PX)
    love.graphics.setColor(1, 1, 1, 1)
    if st == 'steal' and self.t < 0.35 then return end
    for i, side in ipairs({ -1, 1 }) do
        local snap = not moving and math.floor(now * 6 + i * 0.5) % 2 == 0
        set:draw(snap and 'claw_snap' or 'claw_open', 0, x + jit + side * 34, fy - up - 27, 0, S * -side, S)
    end
end

-- (el «!» cuando te ve)
function Thief:renderOverlay(camX, camY)
    if self.state ~= 'react' then return end
    love.graphics.setFont(FONT_MED)
    local x, y = math.floor(self.x - camX), math.floor(self.footY - camY - 148)
    local w = FONT_MED:getWidth('!')
    love.graphics.setColor(0, 0, 0, 1); love.graphics.print('!', x - w / 2 + 3, y + 3)
    love.graphics.setColor(1, 0.85, 0.3, 1); love.graphics.print('!', x - w / 2, y)
    love.graphics.setColor(1, 1, 1, 1)
end

local G = 'Ladrón'
local function stageProp(i, help)
    return { key = 'stage' .. i, kind = 'points', label = 'Etapa ' .. i .. ': paradas', group = G, min = 0, max = 6,
             default = function() return {} end, help = help }
end
return {
    name = 'flagthief', label = 'Crabby ladrón', category = 'Objetos', class = Thief, awake = true, edge = true,
    description = 'Roba la meta del nivel (solo en un jugador; online no sale y la meta se queda en su sitio). Huye entre las '
               .. 'paradas de cada etapa: ve de lado, no hacia arriba. Un pisotón por etapa; en la última suelta la bandera ahí.',
    defaults = { movement = 'static', onTouch = 'none', stompable = true, points = 50 },
    hide = { 'movement', 'attach', 'speed', 'startDir', 'patrol', 'turnAtEdges', 'bobAmp', 'pauses', 'dropOnSight', 'detectRange' },
    props = {
        stageProp(1, 'Casillas donde se para (de pie en el suelo). Va primero a la 1ª; al verte, a la más lejos de ti. Pon 2 o más, con algo alto cerca desde donde caerle encima'),
        stageProp(2, 'Tras el primer pisotón'),
        stageProp(3, 'Tras el segundo. Las etapas vacías no cuentan'),
        { key = 'flee', kind = 'int', label = 'Velocidad al huir', group = G, default = 420, min = 280, max = 700, step = 10 },
    },
    editor = { sprite = 'assets/images/enemies/flagthief/crab2.png' },
}
