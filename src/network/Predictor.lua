-- src/network/Predictor.lua
-- Predicción del jugador local con reconciliación contra el servidor.
--
-- Cada tick fijo el cliente simula su jugador con el input del tick (sin
-- esperar al servidor) y guarda ese input numerado. Cuando llega un snapshot
-- con "último input procesado = N" y el estado autoritativo tras N, el
-- predictor restaura ese estado y re-simula los inputs > N. Si predicción y
-- servidor coinciden no hay corrección visible; si difieren (colisión con
-- enemigos, burbujas de aire, pérdida de paquetes) el error resultante se
-- absorbe suavemente en unos frames en vez de teletransportar al jugador.

local Protocol = require 'src/network/Protocol'
local PlayerAdventure = require 'src/player/PlayerAdventure'
local Entity = require 'src/world/entities/base/Entity'

local Predictor = {}
Predictor.__index = Predictor

local ERR_DECAY     = 12     -- 1/s: velocidad con la que se absorbe el error visual
local SNAP_DIST     = 128    -- px: por encima de esto se corrige sin suavizar
local HISTORY_MAX   = 240    -- ticks de inputs guardados (4 s)
local BOUNCE_WINDOW = 20     -- ticks: rebote local ≈ rebote del servidor
local GRAB_WINDOW   = 6      -- ticks: lo que se espera a que el servidor diga también que algo lo agarró (`grab`: PlayerFlight)

-- Campos puramente visuales de PlayerAdventure (no afectan a la física)
local VISUAL_FIELDS = { 'animT', 'frame', 'puff', 'airBarAlpha', 'airBarBobT', 'airBarBobOn', 'airBarShakeX',
                        'splashSt', 'splashCD', 'gpLanded', 'stepVis' }   -- (stepVis: el escalón bajo que se ve subir)

local function noop() end
local MUTED_SOUND = setmetatable({}, { __index = function() return noop end })

function Predictor.new(pa, level)
    return setmetatable({
        pa        = pa,
        level     = level,
        seq       = 0,        -- último input generado
        ackSeq    = 0,        -- último input confirmado por el servidor
        history   = {},       -- [seq] = { bits, bounceVy }
        inputStub = Protocol.newInputStub(),
        prevX     = pa.x, prevY = pa.y,   -- posición al inicio del tick (interpolación de render)
        errX      = 0,    errY  = 0,      -- error visual pendiente de absorber
        serverBounceSeq = 0,
        localBounces    = {},             -- seqs de rebotes predichos (para sonido)
        corrections     = 0,              -- estadística: correcciones con error > 1px
        lastError       = 0,
    }, Predictor)
end

-- Un paso fijo de física con `bits` como input. `silent` = re-simulación
-- (no debe volver a sonar nada).
-- `seq` = su número de input; `h` = su entrada en la historia (volando, dónde estaba la ventana de la cámara en ese tick: el
-- borde izquierdo lleva al jugador, y repetido con la ventana de ahora saldría más adelante de lo que está)
function Predictor:_step(bits, silent, seq, h)
    local realInput, realSound, realFx, realEfx = Input, Sound, PlayerAdventure.fx, Entity.fx
    local pa, a = self.pa, self.level and self.level.flappy and self.level.autoScroll or nil
    local ax, ast = a and a.x, a and a.state
    if a and silent and h and h.winX then a.x, a.state = h.winX, h.winSt end
    if a and h then
        if not silent then h.seen = require('src/world/entities/Entities').rememberMovers(self.level, pa.x, h.seen) end
        self.level.viewer = pa
    end
    pa.resim, pa.stepSeq, pa.stepH = silent or nil, seq, h     -- (stepSeq: también la entrada de un jefe, BossZones.frozenAt; h.grab: lo que lo agarró en ese tick — PlayerFlight —)
    Protocol.decodeInput(bits, self.inputStub.state)
    self.pa.reading = self.inputStub.state.reading or nil     -- (como el servidor: server/srv/sim.lua)
    Input = self.inputStub
    if silent then Sound = MUTED_SOUND; PlayerAdventure.fx = nil end   -- re-simulación: ni sonidos ni partículas
    Entity.fx = PlayerAdventure.fx          -- (lo que salpica el jugador al moverse — el lodo, el hielo… —: aquí también lo hace él)
    local ok, err = pcall(pa.update, pa, Protocol.TICK_DT, self.level)
    Input, Sound, PlayerAdventure.fx, Entity.fx = realInput, realSound, realFx, realEfx
    pa.resim, pa.stepH = nil, nil
    if a then
        if silent then a.x, a.state = ax, ast elseif h then h.winX, h.winSt = ax, ast end
    end
    if not ok then error(err, 0) end
end

-- Simula un tick nuevo con el input local. Devuelve su número de secuencia.
-- `frozen` = el servidor lo procesará en la cuenta atrás del principio (StartCountdown): se numera y se envía,
-- pero el jugador no se mueve (tampoco al re-simular)
function Predictor:tick(bits, frozen)
    self.seq = self.seq + 1
    self.prevX, self.prevY = self.pa.x, self.pa.y
    -- (la entrada que sale de la historia se reutiliza para la nueva: sin crear una tabla por tick)
    local h = self.history[self.seq - HISTORY_MAX]
    self.history[self.seq - HISTORY_MAX] = nil
    local seen = h and h.seen
    if h then for k in pairs(h) do h[k] = nil end else h = {} end
    h.seen = seen                -- (sus tablas también se reutilizan)
    h.bits, h.frozen = bits, frozen or nil
    self.history[self.seq] = h
    if not frozen then self:_step(bits, false, self.seq, h) end
    return self.seq
end

-- La ventana de la cámara automática en los niveles Flappy (AutoScroll.netApply): cuánto le faltaba a la que usó la predicción
-- en el tick `ack` para ser la del servidor (`x`); nil = ese tick ya no está o aún no corría
function Predictor:windowError(ack, x)
    local h = self.history[ack]
    return h and h.winSt == 'run' and h.winX and x - h.winX or nil
end
-- …y lo que se corrige vale también para los ticks pendientes (si no, se corregiría otra vez con cada foto que llega)
function Predictor:shiftWindow(d)
    if d == 0 then return end
    for s = self.ackSeq + 1, self.seq do
        local h = self.history[s]
        if h and h.winX then h.winX = h.winX + d end
    end
end

-- Registra que en el tick actual se aplicó un rebote predicho sobre un enemigo.
function Predictor:recordBounce(vy, dirX, soft)
    local h = self.history[self.seq]
    if h then h.bounceVy, h.bounceDir, h.bounceSoft = vy, dirX, soft end
    table.insert(self.localBounces, self.seq)
    if #self.localBounces > 16 then table.remove(self.localBounces, 1) end
end

-- Lanzamiento predicho (trampolín): se reaplica en las re-simulaciones
function Predictor:recordLaunch(vx, vy, jumps)
    local h = self.history[self.seq]
    if h then h.launchVx, h.launchVy, h.launchJumps = vx, vy, jumps end
end

-- Inputs aún no confirmados (máx. `maxN`, los más recientes) para reenviar.
function Predictor:unacked(maxN)
    local first = math.max(self.ackSeq + 1, self.seq - maxN + 1)
    -- (la misma lista cada vez: se serializa al enviarla, nadie la guarda)
    local list = self._unackedList or {}
    self._unackedList = list
    for i = #list, 1, -1 do list[i] = nil end
    for s = first, self.seq do
        local h = self.history[s]
        list[#list + 1] = h and h.bits or 0
    end
    return first, list
end

-- Aplica el estado autoritativo tras el input `ack` y re-simula lo pendiente.
-- Devuelve info para que el estado de juego reaccione (sonidos, etc.).
function Predictor:reconcile(ack, own, bounceSeq)
    if type(ack) ~= 'number' or ack < self.ackSeq or not Protocol.isValidOwnState(own) then
        return nil
    end
    if ack > self.seq then ack = self.seq end
    for s = self.ackSeq + 1, ack do
        local h = self.history[s]
        if h and h.grab then self.lateGrab, self.lateSeq = h.grab, s end
        self.history[s] = nil
    end
    self.ackSeq = ack

    -- ¿El servidor registró un rebote que no predijimos? (para su sonido)
    local missedBounce = false
    if type(bounceSeq) == 'number' and bounceSeq > self.serverBounceSeq then
        self.serverBounceSeq = bounceSeq
        missedBounce = true
        for _, s in ipairs(self.localBounces) do
            if math.abs(s - bounceSeq) <= BOUNCE_WINDOW then missedBounce = false; break end
        end
    end

    local pa = self.pa
    local oldX, oldY   = pa.x, pa.y
    local wasDying     = pa.dying
    local oldHp        = pa.hp

    -- El estado VISUAL (animación, "puff", barra de aire) no debe avanzar en
    -- la re-simulación: son ticks que ya se mostraron. Sin esto la animación
    -- corría 1,5-4 veces más rápido según el ping.
    local vis = self._vis or {}
    self._vis = vis
    for i, k in ipairs(VISUAL_FIELDS) do vis[i] = pa[k] end

    Protocol.applyOwnState(own, pa)
    -- Lo que lo agarró aquí y el servidor, por un paso o dos, aún no: no se suelta (si no, todo lo de los ticks pendientes saltaba
    -- hacia atrás y otra vez hacia delante en la foto siguiente); pasado ese margen, vale lo que diga él
    if self.lateGrab then
        if ack - self.lateSeq <= GRAB_WINDOW and not pa.dying then self.lateGrab:grab(pa, self.level, true)
        else self.lateGrab = nil end
    end
    for s = ack + 1, self.seq do
        local h = self.history[s]
        if h and not h.frozen then
            self:_step(h.bits, true, s, h)
            -- Re-aplicar rebotes predichos que el servidor aún no ha simulado
            if h.bounceVy and not pa.dying
               and math.abs(s - self.serverBounceSeq) > BOUNCE_WINDOW then
                pa:bounce(h.bounceVy, h.bounceDir, h.bounceSoft)
            end
            if h.launchVy and not pa.dying then
                pa:launch(h.launchVx, h.launchVy, h.launchJumps)
            end
        end
    end

    for i, k in ipairs(VISUAL_FIELDS) do pa[k] = vis[i] end
    -- Si la corrección cambió la postura, el cuadro de agachado debe seguirla
    if pa.crouching and pa.frame ~= 5 then pa.frame = 5
    elseif not pa.crouching and pa.frame == 5 then pa.frame = 3 end

    -- Mantener la posición en pantalla continua: el salto se convierte en un
    -- error visual que decae, salvo teletransportes (respawn) o muerte.
    local dx, dy = oldX - pa.x, oldY - pa.y
    local dist2  = dx * dx + dy * dy
    self.lastError = math.sqrt(dist2)
    if dist2 > 1 then self.corrections = self.corrections + 1 end
    if dist2 > SNAP_DIST * SNAP_DIST or pa.dying ~= wasDying then
        self.errX, self.errY = 0, 0
        self.prevX, self.prevY = pa.x, pa.y
    else
        self.prevX, self.prevY = self.prevX - dx, self.prevY - dy
        self.errX,  self.errY  = self.errX + dx,  self.errY + dy
    end

    -- Daño que no predijimos (p. ej. un jefe nos cayó encima)
    local hpDrop = not pa.dying and pa.hp < oldHp
    local res = self._res or {}
    self._res = res
    res.wasDying, res.missedBounce, res.hpDrop = wasDying, missedBounce, hpDrop
    return res
end

-- Absorbe el error visual con decaimiento exponencial (independiente de FPS).
function Predictor:decay(dt)
    local k = math.exp(-ERR_DECAY * dt)
    self.errX, self.errY = self.errX * k, self.errY * k
    if math.abs(self.errX) < 0.05 then self.errX = 0 end
    if math.abs(self.errY) < 0.05 then self.errY = 0 end
end

-- Posición de render: interpolada dentro del tick (alpha 0..1) + error visual.
function Predictor:renderPos(alpha)
    local pa = self.pa
    return self.prevX + (pa.x - self.prevX) * alpha + self.errX,
           self.prevY + (pa.y - self.prevY) * alpha + self.errY
end

return Predictor
