-- src/ai/FlappyPilot.lua
-- EL PILOTO de los niveles Flappy (docs/architecture/menus.md): vuela una etapa como un jugador sencillo — aletea cuando está
-- por debajo del centro del hueco que viene — y mira lo que tiene delante (redes, lianas, faroles, sierras, sopletes, peces…)
-- imaginando el próximo segundo y medio de seguir, correr o esperar. No usa el ataque especial ni necesita grafo.
--   Pilot.new(pa, opts):step(dt, level)   lo lleva «pulsando botones» (como src/ai/Bot.lua): el fondo de los menús.
--       opts.home(level) = a qué x (px del nivel) quiere ir cuando no tiene nada que esquivar
--   Pilot.target / plan / netDanger / buttons   sus decisiones sueltas: las usa tools/tests/flappy_flight, que comprueba con
--       ellas que todas las etapas se pueden pasar
local PlayerAdventure = require 'src/player/PlayerAdventure'
local P = require 'src/network/Protocol'

local T = TILE_PX
local PILLAR_ID = 59
local NONE = {}               -- (el primer paso de un nivel recién cargado aún no tiene entidades vivas)

local Pilot = {}
Pilot.__index = Pilot

-- El hueco de una columna de pilar: el tramo libre (ni pilar ni sólido) que no toca un bloque sólido; si hay varios, el que
-- tiene pilar arriba y abajo (un tocón sobre la piedra de una cornisa —flappy_lib.slalom— deja encima un tramo pegado al
-- techo que no es el hueco) → arriba, abajo (px) o nil
local rawGap
-- El hueco de una columna, menos los goterones de resina que tiene dentro (el piloto los ve; BLIND=1: no)
local function columnGap(level, c)
    local a, b = rawGap(level, c)
    if a and not Pilot.blind then
        for _, e in ipairs(level.liveEntities or NONE) do
            if e.def.name == 'resin' and e.col == c then
                if e.props.side == 'up' then a = math.max(a, (e.row - 1 + e.props.rows) * T) elseif e.props.side == 'down' then b = math.min(b, (e.row - 1) * T) end
            end
        end
    end
    return a, b
end
function rawGap(level, c)
    local H = level.tileH
    local function solid(cc, r) return r >= 1 and r <= H and level:getDef(cc, r).collision == 'solid' end
    local first
    local r = 1
    while r <= H do
        if level:getTile(c, r) ~= PILLAR_ID and not solid(c, r) then
            local top = r
            while r + 1 <= H and level:getTile(c, r + 1) ~= PILLAR_ID and not solid(c, r + 1) do r = r + 1 end
            if not solid(c, top - 1) and not solid(c, r + 1) then
                if top > 1 and r < H then return (top - 1) * T, r * T end
                first = first or { (top - 1) * T, r * T }
            end
        end
        r = r + 1
    end
    if first then return first[1], first[2] end
end

-- El hueco del siguiente pilar por delante de x: arriba y abajo en px (nil = no hay más). El hueco es el tramo de filas
-- libres (ni pilar ni sólido) que no toca un bloque sólido: un túnel de arriba (suelo de bloques: las etapas del Valle)
-- no cuenta como hueco. Sin suelo: los pilares van de la fila 1 a la última (level.tileH)
local function nextGap(level, x)
    local c0, H = math.floor(x / T) + 1, level.tileH
    local function solid(c, r) return r >= 1 and r <= H and level:getDef(c, r).collision == 'solid' end
    for c = c0, level.tileW do
        if level:getTile(c, 1) == PILLAR_ID or level:getTile(c, H) == PILLAR_ID then
            local a, b = columnGap(level, c)
            if a then return a, b, c end
        end
    end
end

-- El hueco de la columna c (si es de pilar), con la misma regla que nextGap → arriba, abajo (px) o nil
local function gapAt(level, c)
    local H = level.tileH
    if c < 1 or c > level.tileW or not (level:getTile(c, 1) == PILLAR_ID or level:getTile(c, H) == PILLAR_ID) then return nil end
    return columnGap(level, c)
end

-- La altura a la que apunta el piloto: el hueco que viene y, si hay varias columnas de pilar seguidas (un PASILLO) en lo
-- que toca recorrer enseguida (de 40 px detrás a 110 px delante), lo que tienen en común; si no tienen nada en común, la
-- primera (y luego la siguiente)
local function pilotTarget(level, x, skip)
    local top, bot
    for c = math.floor((x - 40) / T) + 1, math.floor((x + 110) / T) + 1 do
        local a, b
        if not (skip and skip(c)) then a, b = gapAt(level, c) end
        if a then
            if not top then top, bot = a, b
            elseif math.max(top, a) < math.min(bot, b) - 70 then top, bot = math.max(top, a), math.min(bot, b) end
        end
    end
    if not top then top, bot = nextGap(level, x - 40) end
    return top and (top + bot) / 2 + 20 or 5 * T
end

-- ¿Hay algo sólido entre la entidad y el jugador en la columna de ella? (la piedra de una cornisa para las redes)
local function shielded(level, e, pa)
    local c = math.floor(e.x / T) + 1
    local r0, r1 = math.floor(math.min(e.y, pa.y) / T) + 1, math.floor(math.max(e.y, pa.y) / T) + 1
    for r = r0 + 1, r1 - 1 do if level:getDef(c, r).collision == 'solid' then return true end end
    return false
end

-- ¿Una red a punto de dar? Lo que haría un jugador: un lanzarredes que BRILLA muy cerca por delante (menos de 2,6
-- casillas) → 'go' (pasar deprisa antes de que dispare); algo más lejos (hasta 4) → 'wait' (quedarse atrás); una red que
-- ya sube por debajo y por delante (hasta 3,5 casillas) → 'wait'; justo debajo o ya detrás → 'go' / nil
local function netDanger(level, pa)
    for _, e in ipairs(level.liveEntities or NONE) do
        if e.alive and e.def and not shielded(level, e, pa) then
            local dx = e.x - pa.x
            if e.def.name == 'netlauncher' and e.state == 'aim' and dx > -T and dx < 4 * T then
                return dx < 2.6 * T and 'go' or 'wait'
            end
            if e.def.name == 'netshot' and e.state == 'fly' and e.up and e.y > pa.y - T and dx > -T and dx < 3.5 * T then
                return dx < 0.3 * T and 'go' or 'wait'
            end
        end
    end
end

-- EL PANTANO: qué haría un jugador con lianas, faroles y burbujas a la vista. Prueba a seguir igual, correr o esperar, y a
-- pasar más arriba o más abajo, imaginando 1,4 s de cada cosa; se queda con la que menos golpes se lleva → dirección, altura
function Pilot.plan(level, pa, target, hunting)
    local a = level.autoScroll
    local ws = a.state == 'run' and a.speed or 0
    local vines, lamps, bubbles, saws, drops, spurts, lights, shots, fish, spouts, boats, swells = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
    for _, e in ipairs(level.liveEntities or NONE) do
        if e.alive and math.abs(e.x - pa.x) < 13 * T then
            local k = e.def.name
            if k == 'vine' and e.state == 'swing' then vines[#vines + 1] = e
            elseif k == 'sawblade' then saws[#saws + 1] = e
            elseif k == 'logchute' then drops[#drops + 1] = e
            elseif k == 'icespike' or k == 'frostjet' then spurts[#spurts + 1] = e
            elseif k == 'searchlight' then lights[#lights + 1] = e
            elseif k == 'iceshot' and e.state == 'fly' then shots[#shots + 1] = e
            elseif k == 'cannonball' and e.state == 'fly' then shots[#shots + 1] = e
            elseif k == 'leapfish' then fish[#fish + 1] = e
            elseif k == 'waterspout' then spouts[#spouts + 1] = e
            elseif k == 'gunboat' then boats[#boats + 1] = e
            elseif k == 'sparklamp' then lamps[#lamps + 1] = e
            elseif k == 'gasbubble' and (e.state == 'rise' or e.state == 'grow') then bubbles[#bubbles + 1] = e end
        end
    end
    for _, e in ipairs(level.liveEntities or NONE) do if e.def and e.def.name == 'swell' then swells[#swells + 1] = e end end
    -- (el Océano: hasta dónde llega el mar en x dentro de t s; se vuela por encima, aunque el hueco siga más abajo)
    local sea0 = level.heightPx - 30
    local function seaAt(x, t)
        local up = 0
        for _, s in ipairs(swells) do up = math.max(up, s:seaLift(x, t)) end
        return sea0 - up
    end
    local function dry(y, x, t)
        if #swells == 0 then return y end
        return math.min(y, math.min(seaAt(x, t), seaAt(x + 40, t + 0.25)) - 62)
    end
    if #vines + #lamps + #bubbles + #saws + #drops + #spurts + #lights + #shots + #fish + #spouts + #boats + #swells == 0 then return 0, target end
    local LT = #lamps > 0 and lamps[1].T
    -- (¿el farol chispea dentro de t segundos? con su reloj, ±0,1 s)
    local function sparks(l, t)
        local s0
        if l.state == 'spark' then s0 = -l.deadTimer elseif l.state == 'aim' then s0 = LT.AIM_T - l.deadTimer
        else s0 = l.waitT + LT.AIM_T end
        return t > s0 - 0.1 and t < s0 + LT.SPARK_T + 0.1
    end
    -- (con un tronco encima o a menos de tres columnas, la altura es la de su hueco: solo correr o esperar)
    local near = false
    for c = math.floor((pa.x - 50) / T) + 1, math.floor((pa.x + 180) / T) + 1 do if gapAt(level, c) then near = true end end
    local best, bd, bt, key = math.huge, 0, target, nil
    for _, dir in ipairs({ 0, 1, -1 }) do
        for _, dy in ipairs(near and { 0 } or { 0, -1.5 * T, 1.5 * T, -3 * T, 3 * T }) do
            local x, y, ax = pa.x, pa.y, a.x
            local soon = {}                                             -- (las balas que aún no han salido: { t, x, y, vx, vy })
            local tgt = math.max(1.2 * T, math.min(8.8 * T, target + dy))
            local cost = math.abs(dir) * 0.05 + math.abs(dy) / T * 0.04
            for i = 1, #spurts + #fish + #spouts + #swells > 0 and not hunting and 26 or 14 do      -- (el ritmo de una boca que muerde se ve desde lejos)
                local t = i * 0.1
                ax = ax + ws * 0.1
                x = x + (ws + dir * PlayerAdventure.FLY_SPD - (dir < 0 and ws or 0)) * 0.1
                x = math.max(ax + 40, math.min(ax + a.W - 40, x))
                -- (cerca del tronco siguiente ya vuelve a la altura de su hueco)
                local c1 = math.floor(x / T) + 1
                local aim = (gapAt(level, c1) or gapAt(level, c1 + 1) or gapAt(level, c1 + 2)) and target or tgt
                aim = dry(aim, x, t)
                y = y + math.max(-32, math.min(36, aim - 32 - y))      -- (aletea al bajar de tgt: vuela de tgt - 75 a tgt)
                local gt, gb = gapAt(level, math.floor((x + 30) / T) + 1)
                if gt and (y < gt + 45 or y > gb - 68) then cost = cost + 1.2 end
                for _, v in ipairs(vines) do
                    local vx, vy = v:swingAt(v.t + t)
                    if math.abs(vx - x) < 60 and math.abs(vy - y - 10) < 88 then cost = cost + 2 end
                end
                -- (la Taiga: la sierra, con su reloj; el tronco que avisa o cae, dónde estará)
                for _, s in ipairs(saws) do
                    local t0 = s.deadTimer
                    s.deadTimer = t0 + t
                    local bx, by = s:bladePos()
                    s.deadTimer = t0
                    if math.abs(bx - x) < 72 and math.abs(by - y) < 84 then cost = cost + 2 end
                end
                for _, d in ipairs(drops) do
                    local ft = d.state == 'fall' and d.deadTimer + t or d.state == 'warn' and d.deadTimer + t - d.WARN_T
                               or d.state == 'ready' and d.deadTimer + t - d.props.rest - d.WARN_T or -1
                    if ft > 0 and math.abs(d.x0 - x) < 85 and math.abs(d.y0 + d.V0 * ft + d.G * ft * ft / 2 - y) < 100 then cost = cost + 2 end
                end
                -- (la Tundra: lo que saldrá de un pilar, con su reloj; un tiro, dónde estará; la luz, dónde dará)
                for _, s in ipairs(spurts) do
                    if s:outIn(t) or s:outIn(t - 0.1) then
                        local ux, uy = s:dir()
                        local cx, cy, L = (s.col - 0.5) * T - ux * T / 2, (s.row - 0.5) * T - uy * T / 2, s:full()
                        local x0, x1 = math.min(cx, cx + ux * L) - (uy ~= 0 and s.HW or 0), math.max(cx, cx + ux * L) + (uy ~= 0 and s.HW or 0)
                        local y0, y1 = math.min(cy, cy + uy * L) - (ux ~= 0 and s.HW or 0), math.max(cy, cy + uy * L) + (ux ~= 0 and s.HW or 0)
                        if x > x0 - 40 and x < x1 + 40 and y > y0 - 38 and y < y1 + 48 then cost = cost + 2 end
                    end
                end
                for _, s in ipairs(shots) do
                    if math.abs(s.x + s.vx * t - x) < 62 and math.abs(s.y + s.vy * t + (s.g or 0) * t * t / 2 - y) < 66 then cost = cost + 2 end
                end
                for _, l in ipairs(lights) do
                    local a0, near2 = l:angleTo(x, y)
                    local c0, ang = l.clock, l.ang
                    if l.state == 'sweep' then l.clock = c0 + t; ang = l:sweepAngle(); l.clock = c0 end
                    if near2 and math.abs(a0 - ang) < l.HALF + 0.12 then cost = cost + 0.25 end
                end
                -- (el Océano: el pez y la tromba, con su reloj; el casco de un barco; el agua)
                for _, s in ipairs(fish) do
                    local k = s:outIn(t)
                    if k then
                        local fx, fy = s:arc(math.max(0, math.min(1, k)))
                        if math.abs(fx - x) < 62 and math.abs(fy - y) < 72 then cost = cost + 2 end
                    end
                end
                for _, s in ipairs(spouts) do
                    local k = s:outIn(t)
                    local L = s:full()
                    if k then
                        local fx = (s.col - 0.5) * T + (s.props.range or 0) * T * math.max(0, math.min(1, k))
                        local pd = math.abs(fx - x)
                        if pd < s.REACH then x = x + (fx > x and 1 or -1) * s.PULL * (1 - pd / s.REACH) * 0.1 end
                        if math.abs(fx - x) < 78 and y + 48 > seaAt(fx, t) - L then cost = cost + 2
                        elseif math.abs(fx - x) < 200 and y + 48 > seaAt(fx, t) - L - 40 then cost = cost + 0.15 end
                    end
                end
                for _, s in ipairs(boats) do if math.abs(s.x - x) < 90 and y > seaAt(s.x, t) - 100 then cost = cost + 2 end end
                -- (un barco que ya apunta tirará a donde estés entonces: no quedarse ahí)
                for _, s in ipairs(boats) do
                    local ft = s.state == 'aim' and s.AIM_T - s.deadTimer or math.max(0, s.waitT) + s.AIM_T
                    if s.props.gun ~= 'lob' and t >= ft and t < ft + 0.1 and s.x - x < s.AHEAD * T and s.x - x > -s.BEHIND * T then
                        local mx, my = s:muzzle()
                        local a0 = math.atan2(y - my, x - mx)
                        for i = s.props.gun == 'fan' and -1 or 0, s.props.gun == 'fan' and 1 or 0 do
                            soon[#soon + 1] = { t, mx, my, math.cos(a0 + i * s.SPREAD) * s.SPD, math.sin(a0 + i * s.SPREAD) * s.SPD }
                        end
                    end
                end
                for _, q in ipairs(soon) do
                    local dt2 = t - q[1]
                    if math.abs(q[2] + q[4] * dt2 - x) < 58 and math.abs(q[3] + q[5] * dt2 - y) < 62 then cost = cost + 1.5 end
                end
                if #swells > 0 and y + 40 > seaAt(x, t) then cost = cost + 1.5 end
                for _, l in ipairs(lamps) do
                    if (l.x - x) ^ 2 + (l.y - y) ^ 2 < (1.7 * T) ^ 2 and sparks(l, t) then cost = cost + 2 end
                end
                for _, b in ipairs(bubbles) do
                    local by = b.y - (b.state == 'rise' and 110 * t or 0)
                    local d2 = (b.x - x) ^ 2 + (by - y - 10) ^ 2
                    if d2 < 85 ^ 2 then cost = cost + 0.5 end
                    for _, l in ipairs(lamps) do
                        if d2 < (2.6 * T) ^ 2 and (l.x - b.x) ^ 2 + (l.y - by) ^ 2 < (1.9 * T) ^ 2 and sparks(l, t) then cost = cost + 1.5 end
                    end
                end
            end
            if pa.planKey == dir .. ',' .. dy then cost = cost - 0.4 end          -- (no cambiar de idea a cada paso)
            if cost < best then best, bd, bt, key = cost, dir, tgt, dir .. ',' .. dy end
        end
    end
    pa.planKey = key
    return bd, dry(bt, pa.x, 0.1)
end

-- LOS BOTONES de este paso → aletear, izquierda, derecha. target = la altura a la que va; plan = -1 / 0 / 1 (esperar, seguir,
-- correr); t = reloj (s) de las pulsaciones seguidas; ledge = va a ras de una cornisa
function Pilot.buttons(level, pa, t, target, plan, ledge)
    local mash = math.floor(t * 60) % 8 == 0              -- (machacar: 7-8 pulsaciones por segundo)
    local flap
    -- (dentro de una burbuja de gas: machaca, para salir a la altura del hueco)
    if pa.gasBubble then flap = pa.y <= target + 160 and mash
    elseif pa.resin or pa.inMud or pa.iceBlock then flap = mash
    -- (con nieve encima, sobre la piedra de una cornisa: se la sacude ya, que pesa)
    elseif ledge and (pa.snowLoad or 0) > 0 then flap = mash
    else flap = pa.y > target and pa.vy > -60 end
    local danger = Pilot.netDanger(level, pa)
    local stopped = level.autoScroll.state == 'stop'        -- (la cámara se para al final: a la meta volando)
    if stopped then plan = 0 end
    return flap, danger == 'wait' or plan < 0, danger == 'go' or plan > 0 or stopped
end

Pilot.gapAt, Pilot.target, Pilot.netDanger, Pilot.shielded = gapAt, pilotTarget, netDanger, shielded

-- ── Como bot: lleva a un jugador ────────────────────────────────────────────────────────────────────────────
Pilot.EDGE = 90               -- px desde el borde de la izquierda de la ventana en los que ya no espera más
Pilot.HOME_SLACK = 24         -- px alrededor de su sitio en los que ya no lo corrige

function Pilot.new(pa, opts)
    return setmetatable({ pa = pa, opts = opts or {}, t = 0, stub = P.newInputStub() }, Pilot)
end

function Pilot:step(dt, level)
    local pa, stub = self.pa, self.stub
    self.t = self.t + dt
    local target, plan = pilotTarget(level, pa.x), 0
    if level.mud then plan, target = Pilot.plan(level, pa, target) end
    local flap, left, right = Pilot.buttons(level, pa, self.t, target, plan)
    -- (sin nada que esquivar, a su sitio de la pantalla)
    local home = self.opts.home and level.autoScroll.state == 'run' and self.opts.home(level)
    if home and not left and not right then
        left, right = pa.x > home + Pilot.HOME_SLACK, pa.x < home - Pilot.HOME_SLACK
    end
    -- (a la vista: esperando no se queda pegado al borde de la izquierda)
    if left and self.opts.home and pa.x < level.autoScroll.x + Pilot.EDGE then left = false end
    local st = stub.state
    st.jump_pressed, st.left, st.right = flap, left, right
    local real = Input
    Input = stub
    local ok, err = pcall(pa.update, pa, dt, level)
    Input = real
    if not ok then error(err, 0) end
end

return Pilot
