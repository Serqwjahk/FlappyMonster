-- src/world/systems/AutoScroll.lua
-- Cámara automática: el nivel avanza solo hacia la derecha. Se configura por
-- nivel (JSON "autoScroll", panel Nivel del editor) y funciona igual en un
-- jugador, en el servidor y en la predicción del cliente online.
--
--  * La "ventana" mide `width` casillas y empieza en la columna `startCol`.
--  * 'wait': hasta que TODOS los jugadores activos estén dentro de la ventana
--    (no se puede salir de ella). Luego 'countdown' (cuenta atrás) y 'run'.
--    Al empezar el nivel ya hubo la cuenta atrás genérica (StartCountdown.lua):
--    si en el primer paso tras ella están todos dentro, se corre ya (`cdSkip`);
--    la propia solo se hace si faltaba alguien por entrar (online).
--  * 'run': avanza `speed` px/s. No se puede adelantar a la cámara (pared a la
--    derecha); quien se queda atrás más de `margin` casillas por la izquierda
--    MUERE y reaparece en el centro de la ventana (respawnPoint).
--  * 'stop': al llegar a `endCol` o cuando alguien toca la meta. Hacia delante, libre; hacia ATRÁS NO SE VUELVE (el
--    usuario, 2026-12-22): el borde izquierdo de la ventana se queda de pared, la cámara no retrocede de ahí
--    (cameraFloor) y quien muere con su punto de reaparición detrás vuelve dentro de la ventana (stopSpawn).
--
-- En el JSON:  "autoScroll": { "startCol":1, "endCol":200, "speed":90,
--               "width":20, "margin":0.6, "countdown":3 }

local AutoScroll = {}

AutoScroll.STATES = { 'wait', 'countdown', 'run', 'stop' }
local CODE = {}
for i, s in ipairs(AutoScroll.STATES) do CODE[s] = i end

AutoScroll.DEFAULTS = { startCol = 1, endCol = 0, speed = 90, width = 20, margin = 0.6, countdown = 3 }

local function num(v, d, lo, hi)
    v = tonumber(v); if not v or v ~= v then v = d end
    if lo and v < lo then v = lo end
    if hi and v > hi then v = hi end
    return v
end

-- Datos del nivel → configuración limpia (nil = nivel sin cámara automática)
function AutoScroll.normalize(d)
    if type(d) ~= 'table' or d.enabled == false then return nil end
    local D = AutoScroll.DEFAULTS
    return {
        startCol  = math.floor(num(d.startCol, D.startCol, 1)),
        endCol    = math.floor(num(d.endCol, D.endCol, 0)),      -- 0 = hasta el final del nivel
        speed     = num(d.speed, D.speed, 5, 2000),
        width     = math.floor(num(d.width, D.width, 6, 200)),
        margin    = num(d.margin, D.margin, 0, 20),
        countdown = num(d.countdown, D.countdown, 0, 10),
    }
end

function AutoScroll.serialize(c)
    if not c then return nil end
    return { startCol = c.startCol, endCol = c.endCol, speed = c.speed, width = c.width,
             margin = c.margin, countdown = c.countdown }
end

-- Estado de juego (Level.fromData)
function AutoScroll.build(d, level)
    local c = AutoScroll.normalize(d)
    if not c then return nil end
    local T = TILE_PX
    local W = c.width * T
    c.W      = W
    c.startX = math.max(0, math.min(level.widthPx - W, (c.startCol - 1) * T))
    local endCol = (c.endCol > 0) and math.min(c.endCol, level.tileW) or level.tileW
    c.endX   = math.max(c.startX, math.min(level.widthPx - W, endCol * T - W))
    c.x      = c.startX
    c.state  = 'wait'
    c.cd     = 0
    c.cdSkip = true          -- (el primer paso: sin cuenta atrás propia, ya la hubo al empezar el nivel)
    return c
end

-- Se empieza más adelante (ya en la arena del jefe: AdventureState `atBoss`): la ventana, con su borde izquierdo en `x` px; si ahí
-- acaba su recorrido, ya parada
function AutoScroll.jumpTo(level, x)
    local a = level.autoScroll
    if not a then return end
    a.x = math.max(a.startX, math.min(a.endX, x))
    if a.x >= a.endX then a.state = 'stop' end
end

-- Ventana actual (px de mundo)
function AutoScroll.window(level)
    local a = level.autoScroll
    if not a then return nil end
    return a.x, a.x + a.W
end

-- Paredes que ve la física del jugador (Level:arenaAt); wx = dónde está
function AutoScroll.arena(level, wx)
    local a = level.autoScroll
    if not a then return nil end
    local box = a._box or {}
    a._box = box
    if a.state == 'stop' then
        -- (a quien se quedó un poco atrás al pararse — menos de `margin`: más, y habría muerto — no se le mete de golpe,
        --  quizá en un bloque: su pared es donde está)
        box.x0 = math.min(a.x, math.max(a.x - a.margin * TILE_PX, (wx or a.x + a.W) - require('src/player/PlayerAdventure').OUTER_W / 2))
        box.x1, box.y0 = math.huge, -math.huge
        return box
    end
    box.x0 = (a.state == 'run') and -math.huge or a.x    -- corriendo: atrás no hay pared (se muere)
    box.x1 = a.x + a.W
    box.y0 = -math.huge
    return box
end

local function isFinished(level, pa)
    local ob = pa:getOuterBounds()
    return level:triggerInBox(ob.x, ob.y, ob.w, ob.h, 'finish')
end

-- Paso autoritativo (un jugador y servidor). Devuelve eventos.
-- `killFn(pa)` opcional: cómo matar (el servidor atribuye el sonido).
function AutoScroll.update(level, dt, killFn)
    local a = level.autoScroll
    if not a or a.state == 'stop' then return {} end
    local events = {}
    local players = {}
    for _, pa in ipairs(level.players or {}) do
        if pa.alive ~= false then players[#players+1] = pa end
    end
    -- Alguien llegó a la meta: la cámara se para
    local finished = level.finishReached
    for _, pa in ipairs(players) do
        if not pa.dying and isFinished(level, pa) then finished = true end
    end
    if finished then
        a.state = 'stop'
        events[#events+1] = { type = 'scroll_end' }
        return events
    end

    if a.state == 'wait' then
        local inside = 0
        for _, pa in ipairs(players) do
            if not pa.dying and pa.x >= a.x and pa.x <= a.x + a.W then inside = inside + 1 end
        end
        a.arrived, a.needed = inside, #players
        if #players > 0 and inside == #players then
            if a.cdSkip then
                a.state, a.cd = 'run', 0
                events[#events+1] = { type = 'scroll_start', quiet = true }   -- (sin cartel: ya salió el ¡YA!)
            else
                a.state, a.cd = 'countdown', a.countdown
                events[#events+1] = { type = 'scroll_countdown' }
            end
        end
        a.cdSkip = nil
    end
    if a.state == 'countdown' then
        a.cd = a.cd - dt
        if a.cd <= 0 then
            a.state, a.cd = 'run', 0
            events[#events+1] = { type = 'scroll_start' }
        end
    elseif a.state == 'run' then
        a.x = math.min(a.endX, a.x + a.speed * dt)
        -- Quien se queda atrás, muere
        local limit = a.x - a.margin * TILE_PX
        for _, pa in ipairs(players) do
            if not pa.dying and pa.x < limit then
                if killFn then killFn(pa) else pa:die(nil, true, require('src/player/DamageSource').make('crush')) end
            end
        end
        if a.x >= a.endX then
            a.state = 'stop'
            events[#events+1] = { type = 'scroll_end' }
        end
    end
    return events
end

-- Cliente online: avanza la ventana entre snapshots (el servidor la corrige)
function AutoScroll.clientUpdate(level, dt)
    local a = level.autoScroll
    if a and a.state == 'run' then a.x = math.min(a.endX, a.x + a.speed * dt) end
end

-- ── Reaparecer: en el centro de la ventana, sobre suelo firme ────────────────
function AutoScroll.respawnPoint(level)
    local a = level.autoScroll
    if not a or a.state == 'stop' then return nil end
    return AutoScroll.windowSpot(level)
end
function AutoScroll.windowSpot(level)
    local a, T = level.autoScroll, TILE_PX
    -- Nivel FLAPPY (se vuela: src/player/PlayerFlight.lua): en el aire, a un tercio de la ventana (Level:flightSpot)
    if level.flappy then return level:flightSpot(a.x + a.W / 3) end
    local cc = math.floor((a.x + a.W / 2) / T) + 1
    local x, y = level:findGround(cc, math.floor(a.x / T) + 1, math.floor((a.x + a.W) / T), 2, level.tileH - 1)
    if x then return x, y end
    return a.x + a.W / 2, T * 2
end

-- Con la cámara ya PARADA: quien reaparecería detrás de la ventana (el principio del nivel, un punto de control que
-- quedó atrás) vuelve dentro de ella. nil = donde le tocaba
function AutoScroll.stopSpawn(level, sx)
    local a = level.autoScroll
    if not a or a.state ~= 'stop' or (sx or 0) >= a.x then return nil end
    return AutoScroll.windowSpot(level)
end

-- ── Red ───────────────────────────────────────────────────────────────────────
function AutoScroll.netPack(level)
    local a = level.autoScroll
    if not a then return nil end
    return { CODE[a.state] or 1, math.floor(a.x + 0.5), math.floor((a.cd or 0) * 100 + 0.5),
             a.arrived or 0, a.needed or 0 }
end

-- `lead` = s que van de la foto al paso en que el servidor procesará lo que se pulsa ahora (el ping): en los niveles FLAPPY la
-- ventana LLEVA al jugador, así que la de la predicción tiene que ser la de ese paso; `started` = para entonces ya se juega.
-- `pred`, `ack`: la foto trae también el último input procesado → lo que se equivocó la ventana de AQUEL tick se sabe exacto
-- (Predictor:windowError), sin fiarse del ping; el ping solo pone la primera
function AutoScroll.netApply(level, d, lead, started, pred, ack)
    local a = level.autoScroll
    if not a or type(d) ~= 'table' then return end
    a.state = AutoScroll.STATES[d[1]] or a.state
    local x = tonumber(d[2]) or a.x
    if lead and level.flappy then
        if a.state == 'wait' and started and a.cdSkip then a.state = 'run'
            x = math.max(x, a.x)                         -- (el servidor aún no la mueve en esta foto: sigue la nuestra)
        elseif a.state == 'run' then
            a.cdSkip = nil
            local err = pred and pred:windowError(ack, x - a.speed / 60)     -- (la mueve DESPUÉS de los jugadores)
            x = math.min(a.endX, err and a.x + err or x + a.speed * lead)
            if x >= a.endX then a.state = 'stop' end
        end
    end
    -- Pequeñas diferencias se absorben (la ventana ya avanza sola en el cliente)
    local was = a.x
    if math.abs(x - a.x) > 48 or a.state ~= 'run' then a.x = x else a.x = a.x + (x - a.x) * 0.3 end
    if pred and level.flappy and a.state == 'run' then pred:shiftWindow(a.x - was) end
    a.cd      = (tonumber(d[3]) or 0) / 100
    a.arrived = tonumber(d[4]) or 0
    a.needed  = tonumber(d[5]) or 0
end

-- ── Cámara ────────────────────────────────────────────────────────────────────
-- X de la cámara con la ventana activa (nil = cámara normal). La controla
-- SOLO el nivel: siempre centrada en la ventana, pase lo que pase con el
-- jugador. En pantallas más estrechas que la ventana (16:10, 4:3, o el
-- editor) se recorta lo mismo por los dos lados.
function AutoScroll.cameraX(level)
    local a = level.autoScroll
    if not a then return nil end
    local t = a.x + a.W / 2 - WINDOW_W / 2
    return math.max(0, math.min(level.widthPx - WINDOW_W, t))
end
-- Con la ventana PARADA, lo más a la izquierda que puede ponerse la cámara (que vuelve a seguir al jugador); 0 = sin tope
function AutoScroll.cameraFloor(level)
    local a = level.autoScroll
    if not a or a.state ~= 'stop' then return 0 end
    return AutoScroll.cameraX(level)
end

return AutoScroll
