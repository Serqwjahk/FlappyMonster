-- EL CRABBY LADRÓN (`flagthief`, 0.5.320-321; el usuario, 2026-12-20; docs/gameplay/flag-thief.md): un Crabby con antifaz y las
-- pinzas del Mega en chiquito que ROBA LA META. Solo en un jugador: AdventureState llama a `onSoloStart(level)`, que quita las
-- casillas de meta del nivel; sin esa llamada (servidor, cliente online, fondo del menú) no existe y la meta sigue en su sitio.
--   guard  escondido debajo de la bandera (la META del nivel: ya la ibas a tocar) → steal  sale, se ríe → run
--   run    va a su siguiente PARADA por el terreno de verdad (base/RoutePlan: anda, salta con gravedad, usa los trampolines).
--          Corre según lo cerca que vayas: pegado, a tope; si te quedas atrás afloja, y lejos se para a burlarse (taunt) a la
--          vista, hasta que te acercas
--   wait   en la parada. Solo ve DE LADO (SEE_X × SEE_Y casillas): te ve → react (un brinco y un «!») → run a otra parada de la
--          etapa, la más lejos de ti (si estás en medio, por encima). HACIA ARRIBA NO MIRA: cayéndole encima se le pilla
--   pisado → dazed (mareado) → la ETAPA siguiente (props stage1..3: sus paradas, en casillas). En la última: drop, la
--          bandera cae ahí mismo y vuelve a ser una casilla de meta de verdad; él sale volando.
-- No hace daño, y nada más que un pisotón le hace nada. Arte: tools/art/enemies/make_flag_thief.py
local Entity = require 'src/world/entities/base/Entity'
local RoutePlan = require 'src/world/entities/base/RoutePlan'
local Facts = require 'src/core/Facts'

local S = 4
local W, H = 64, 92                 -- la caja: él (36) y la bandera encima
local Thief = Entity.extend(Entity, { debugColor = { 0.7, 0.4, 1 }, hitbox = { outerW = 0.9, outerH = 1, innerW = 0.8, innerH = 1 } })
Thief.animId = 'enemies/flagthief'
Thief.NEAR = 4.5                    -- casillas: alguien así de cerca y roba la bandera
Thief.SEE_X, Thief.SEE_Y = 5, 2.5   -- casillas a cada lado, y de alto
Thief.GAP_FAST, Thief.GAP_SLOW = 3, 6      -- casillas de ventaja: hasta aquí, a tope; desde aquí, a medio gas
Thief.GAP_TAUNT, Thief.GAP_JUMP, Thief.GAP_GO = 7, 4.6, 3.8   -- … se para a burlarse (antes, si lo siguiente es un salto:
                                    -- en el aire se aleja más); y vuelve a correr (valores distintos: sin titubear)
Thief.STEAL_T, Thief.REACT_T, Thief.DAZED_T, Thief.DROP_T = 0.7, 0.28, 1.3, 0.75
local SLOW = 0.6                    -- × su velocidad, a medio gas
local ACCEL, TURN = 1500, 2600      -- px/s²: arrancar, y frenar o girar (derrapa)

function Thief.sizePx() return W, H end

function Thief:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.state, self.t, self.caught = 'off', 0, 0
    self.stages = {}
    for i = 1, 3 do
        local list = self.props['stage' .. i]
        if list and #list > 0 then self.stages[#self.stages + 1] = list end
    end
    self.run, self.squash, self.lag = 0, 0, 0             -- (velocidad de carrera; aplastado al caer; la bandera que se retrasa)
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
    return (self.state == 'wait' or self.state == 'react' or self.state == 'run')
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
    self.state = 'drop'
    Facts.tell('thief', self.lastHitter)
end
-- Lo que sale encima al pisarlo (AdventureState): por cuántas va
function Thief:stompNote() return self.caught .. '/' .. #self.stages end

-- ── Paradas y camino ──────────────────────────────────────────────────────────
function Thief:goTo(stop, laugh, avoid)
    self.target, self.state, self.t = stop, 'run', 0
    self.path, self.plan, self.taunt, self.avoid = nil, nil, nil, avoid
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
    if best then
        -- (si está entre él y la parada, no lo atraviesa: le pasa por encima)
        local tx = (best.col - 0.5) * TILE_PX
        local mid = (pa.x - self.x) * (pa.x - tx) < 0 and math.abs(pa.y - self.footY) < 3 * TILE_PX
        self:goTo(best, true, mid and { c = math.floor(pa.x / TILE_PX) + 1, r = math.floor(pa.y / TILE_PX) + 1 } or nil)
    else self.state, self.t = 'wait', 0 end
end

function Thief:sees(pa)
    local dx, dy = math.abs(pa.x - self.x), math.abs(pa.y - (self.footY - 30))
    return dx <= Thief.SEE_X * TILE_PX and dy <= Thief.SEE_Y * TILE_PX and dx > dy
end

local function dust(self) Entity.emitFx('land_dust', self.x, self.footY) end

-- Un paso de salto de la ruta: despega de donde está (el centro de la casilla, o el cojín del trampolín)
function Thief:startHop(st)
    self.hop = { x0 = st.x0, y0 = st.y0, x1 = st.x1, y1 = st.y1, vx = st.vx, vy = st.vy, T = st.T, t = 0, c = st.c, r = st.r }
    self.facing = st.vx < 0 and -1 or 1
    self.squash = -0.18                                       -- (se estira al saltar)
    if st.tramp then if st.tramp.onLaunch then st.tramp:onLaunch(nil) end
    else Sound.play('hopJump', 1.3); dust(self) end
end

-- Sin camino (no debería: las paradas se prueban en `ladron_canon`): un salto directo, que la persecución no se corte
function Thief:directHop(c, r)
    local x1, y1 = (c - 0.5) * TILE_PX, r * TILE_PX
    local h = math.max(0, self.footY - y1) + 90
    local g = ADV_GRAVITY
    local vy = -math.sqrt(2 * g * h)
    local T = -vy / g + math.sqrt(2 * (h + y1 - self.footY) / g)
    self:startHop({ x0 = self.x, y0 = self.footY, x1 = x1, y1 = y1, vx = (x1 - self.x) / T, vy = vy, T = T, c = c, r = r })
end

function Thief:stepHop(dt)
    local h = self.hop
    h.t = math.min(h.T, h.t + dt)
    self:feetAt(h.x0 + h.vx * h.t, h.y0 + h.vy * h.t + ADV_GRAVITY * h.t * h.t / 2)
    if h.t >= h.T then
        self.hop = nil
        self:feetAt(h.x1, h.y1)
        self.run = math.max(-self.props.flee, math.min(self.props.flee, h.vx))      -- (cae corriendo)
        self.squash = 0.22
        Sound.play('hopLand', 1.3); dust(self)
    end
end

-- Su velocidad según la ventaja que lleva (casillas): cerca, a tope; lejos, afloja
function Thief:pace(gap)
    local k = math.max(0, math.min(1, (gap - Thief.GAP_FAST) / (Thief.GAP_SLOW - Thief.GAP_FAST)))
    return self.props.flee * (1 + (SLOW - 1) * k)
end

-- Frena en seco hasta pararse (derrapando un poco)
function Thief:brake(dt)
    local s = self.run > 0 and 1 or -1
    self.run = s * math.max(0, math.abs(self.run) - TURN * dt)
end

-- ¿Puede pararse aquí a burlarse? En suelo firme, con sitio a los dos lados (no en un canto)
function Thief:roomy(level)
    local c, r = self:cell()
    return level:isStandable(c, r) and level:isStandable(c - 1, r) and level:isStandable(c + 1, r) and not RoutePlan.trampAt(level, c, r)
end

function Thief:travel(dt, level, pa)
    if self.hop then self:stepHop(dt); return end
    local c, r = self:cell()
    local tc, tr = self.target.col, self.target.row
    if not self.path then
        if not self.plan then self.plan = RoutePlan.start(level, c, r, tc, tr, { speed = self.props.flee, avoid = self.avoid }) end
        self:brake(dt)
        local done, steps = RoutePlan.step(self.plan, 3)
        if not done then return end
        self.plan = nil
        if not steps and self.avoid then self.avoid = nil; return end            -- (por encima no cabe: por el camino normal)
        if not steps then self:directHop(tc, tr); self.path, self.at = {}, 1; return end
        self.path, self.at = steps, 1
    end
    local st = self.path[self.at]
    -- LA VENTAJA: si te quedas atrás de verdad (él delante, alejándose), se para a la vista y se burla
    local dir = (tc - 0.5) * TILE_PX >= self.x and 1 or -1
    local gap = pa and (self.x - pa.x) * dir / TILE_PX or 0
    if self.taunt then
        if gap < Thief.GAP_GO then self.taunt = nil; self:laugh()
        else
            self:brake(dt)
            if self.run == 0 then self.facing = -dir end
            return
        end
    elseif st and gap > Thief.GAP_JUMP and self:roomy(level) then
        local near = gap > Thief.GAP_TAUNT
        for i = self.at, math.min(#self.path, self.at + 3) do near = near or self.path[i].kind == 'jump' end
        if near then self.taunt = true; return end
    end
    if not st then                                             -- (ha llegado)
        self:feetAt((c - 0.5) * TILE_PX, self.footY)
        self.state, self.t, self.run, self.path = 'wait', 0, 0, nil
        return
    end
    local cx = (st.pc - 0.5) * TILE_PX                         -- (el centro de la casilla de la que sale el paso)
    if st.kind == 'jump' then
        local d = cx - self.x
        if math.abs(d) <= math.max(6, math.abs(self.run) * dt * 1.5) then
            self:feetAt(cx, st.y0)
            self.at = self.at + 1
            self:startHop(st)
            return
        end
        self:runTo(d > 0 and 1 or -1, gap, dt, math.abs(d))
        return
    end
    -- andando: hasta el centro de la casilla de llegada (la última, frenando)
    local d = (st.c - 0.5) * TILE_PX - self.x
    local s = d > 0 and 1 or -1
    if math.abs(d) < 5 then self.at = self.at + 1; return end
    local left
    if self.at == #self.path then left = math.abs(d) end
    self:runTo(s, gap, dt, math.abs(d), left)
end

-- Corre hacia `s` acelerando; `max` px como mucho en este paso; `left` = px que quedan hasta pararse
function Thief:runTo(s, gap, dt, max, left)
    local want = self:pace(gap)
    if left then want = math.min(want, math.max(60, math.sqrt(2 * 900 * left))) end
    local v = self.run * s                                     -- (hacia donde va: negativo = viene derrapando del otro lado)
    self.dustT = (self.dustT or 0) - dt
    if self.dustT <= 0 and math.abs(v) > 200 then
        self.dustT = 0.07
        Entity.emitFx(v < 0 and 'skid_dust' or 'run_dust', self.x - s * 14, self.footY)
    end
    if v < want then v = math.min(want, v + (v < 0 and TURN or ACCEL) * dt) else v = math.max(want, v - TURN * dt) end
    self.run = v * s
    self.facing = s
    self:feetAt(self.x + math.max(-max, math.min(max, self.run * dt)), self.footY)
end

-- ── Cada paso ─────────────────────────────────────────────────────────────────
function Thief:update(dt, level)
    local st = self.state
    if st == 'off' then return end
    if Entity.SPECIAL_DEATH[st] then return Entity.update(self, dt, level) end
    self.t = self.t + dt
    self.squash = self.squash * math.max(0, 1 - 9 * dt)
    local vx = self.hop and self.hop.vx or self.run
    self.lag = self.lag + (vx * 0.022 - self.lag) * math.min(1, 8 * dt)
    local pa = self:nearestPlayer(level)
    if st == 'guard' then
        if pa and math.abs(pa.x - self.x) < Thief.NEAR * TILE_PX and math.abs(pa.y - self.y) < 2.5 * TILE_PX then
            self.state, self.t = 'steal', 0
            Facts.tell('stolen', nil)
            self.facing = pa.x > self.x and 1 or -1
            self:laugh()
        end
    elseif st == 'steal' then
        if self.t >= Thief.STEAL_T then self:goTo(self:stage()[1]) end
    elseif st == 'run' then
        self:travel(dt, level, pa)
        self.animT = self.animT + dt * math.max(0.5, math.abs(self.run) / 260)
    elseif st == 'wait' then
        if pa then self.facing = pa.x > self.x and 1 or -1 end
        if pa and self:sees(pa) then self.state, self.t = 'react', 0; Sound.play('megaClack', 1.7) end
    elseif st == 'react' then
        if self.t >= Thief.REACT_T then if pa then self:flee(pa) else self.state = 'wait' end end
    elseif st == 'dazed' then
        if self.hop then self:stepHop(dt); self.t = math.min(self.t, 0.3); return end      -- (pillado en el aire: cae donde iba)
        self.run = 0
        if self.t >= Thief.DAZED_T then self:goTo(self:stage()[1], true) end
    elseif st == 'drop' then
        if self.hop then self:stepHop(dt); self.t = 0; return end
        self.run = 0
        if not self.dropC then self:_dropCell(level) end
        if self.t >= Thief.DROP_T then self:_land(level) end
    end
end

-- Dónde cae la bandera: su casilla, o la de pie más cercana sin trampolín ni nada puesto
function Thief:_dropCell(level)
    local c, r = self:cell()
    for d = 0, 6 do
        for s = 1, -1, -2 do
            if level:isStandable(c + d * s, r) and not RoutePlan.trampAt(level, c + d * s, r) then
                self.dropC, self.dropR = c + d * s, r
                return
            end
        end
    end
    self.dropC, self.dropR = c, r
end

-- LA CÁMARA se abre un poco hacia él mientras dura la persecución (AdventureState:updateCamera): casillas, o nil
function Thief:cameraPull(pa)
    local st = self.state
    if st == 'off' or st == 'guard' or st == 'drop' or Entity.SPECIAL_DEATH[st] then return nil end
    local dx = self.x - pa.x
    if math.abs(dx) > 14 * TILE_PX then return nil end
    return math.max(-3, math.min(3, dx / TILE_PX * 0.45))
end

function Thief:_land(level)
    level:setTileRaw(self.dropC, self.dropR, TILE_FINISH)
    Sound.play('checkpoint', 1.2)
    Entity.emitFx('collect', (self.dropC - 0.5) * TILE_PX, (self.dropR - 0.5) * TILE_PX)
    self.leaving = true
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
        -- (despedida: él con sus pinzas, sin la bandera — ya es una casilla —; la base lo hace girar alrededor del centro de su
        --  dibujo: EntityTypes.spinPivot)
        set:draw('idle', 0, x, fy, 0, S * f, S)
        for _, side in ipairs({ -1, 1 }) do set:draw('claw_open', 0, x + side * 34, fy - 27, 0, S * -side, S) end
        return
    elseif st == 'dazed' or st == 'drop' then
        -- (aplastado; la bandera salta por los aires y vuelve a caerle encima — en la última, a su casilla —)
        set:draw('dead', 0, x, fy, 0, S * f, S)
        local k = math.min(1, self.t / (st == 'drop' and Thief.DROP_T or 0.8))
        local rest = st == 'drop' and TILE_PX or TILE_PX + 16
        local fx = st == 'drop' and self.dropC and (self.dropC - 0.5) * TILE_PX - camX or x
        drawFlag(fx, fy - rest - 4 * 90 * k * (1 - k))
        return
    end
    -- de pie: corre, espera dando saltitos de burla, o da un brinco del susto
    local up = 0
    local moving = st == 'run' and (self.hop ~= nil or math.abs(self.run) > 20)
    if st == 'react' then up = math.floor(math.sin(math.min(1, self.t / Thief.REACT_T) * math.pi) * 22)
    elseif not moving and st ~= 'steal' then up = math.floor(math.abs(math.sin(now * 5)) * 8) end
    local q = self.squash
    local sx, sy = S * (1 + q), S * (1 - q)
    local lift = 34 * (1 - q)
    if st == 'steal' then
        set:draw('unhide', self.t, x, fy, 0, S * f, S)
        lift = 34 * math.min(1, self.t / 0.45)
    else
        set:draw(moving and 'walk' or 'idle', moving and not self.hop and self.animT or 0, x, fy - up, 0, sx * f, sy)
    end
    local lag = math.floor(self.lag + 0.5)                     -- (la bandera se retrasa al correr: pesa)
    drawFlag(x - lag, fy - up - lift - TILE_PX)
    love.graphics.setColor(1, 1, 1, 1)
    if st == 'steal' and self.t < 0.35 then return end
    for i, side in ipairs({ -1, 1 }) do
        local snap = not moving and math.floor(now * 4 + i * 0.5) % 2 == 0
        set:draw(snap and 'claw_snap' or 'claw_open', 0, x - math.floor(lag / 2) + side * 34, fy - up - math.floor(lift) + 7, 0, S * -side, S)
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
        { key = 'flee', kind = 'int', label = 'Velocidad al huir', group = G, default = 350, min = 280, max = 700, step = 10 },
    },
    editor = { sprite = 'assets/images/enemies/flagthief/crab2.png' },
}
