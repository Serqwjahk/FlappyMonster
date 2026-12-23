-- src/ui/RhythmInput.lua
-- La COLA DE PULSACIONES del duelo de ritmo (docs/bosses/groovecrab.md): los eventos de LÖVE (game.lua) entran aquí, una
-- pulsación por tecla, botón o dedo, esté lo que esté ya pulsado. Con Input.pressed un carril con varias teclas contaba
-- como un solo botón (una mantenida se comía las demás) y un toque más corto que un fotograma se perdía.
-- Carriles: 1 izquierda, 2 abajo, 3 arriba, 4 derecha. Teclado: flechas y WASD, o las elegidas (src/core/Bindings.lua, lo
-- mismo los botones). Mando: cruceta, botones por su POSICIÓN
-- (la opción A / B no los cambia) y palanca izquierda. Táctil: un cuarto de la pantalla por carril, en toda la altura.
local I = {}

I.STALE = 0.1                                   -- s: lo más viejo se tira (una pausa, un duelo que no estaba)
local Bindings = require 'src/core/Bindings'
local lanes, lanesV = {}, nil                   -- { key = { [tecla] = carril }, button = … }, de las opciones
local function laneOf(kind, v)
    if lanesV ~= Bindings.version then
        lanesV = Bindings.version
        for _, k in ipairs(Bindings.KINDS) do
            lanes[k] = {}
            for lane, a in ipairs(Bindings.BEAT) do for _, x in ipairs(Bindings.get(a, k)) do lanes[k][x] = lane end end
        end
    end
    return lanes[kind][v]
end
local AXES = { leftx = { 1, 4 }, lefty = { 3, 2 } }   -- { carril en negativo, en positivo }
local AXIS_ON, AXIS_OFF = 0.5, 0.3              -- (pulsa al pasar de ON; no vuelve a pulsar hasta bajar de OFF)

local queue = {}
local axisNow = { leftx = 0, lefty = 0 }        -- lo último de cada eje
local held = {}                                 -- carriles que la palanca tiene pulsados

local function dropStale(now)
    while queue[1] and now - queue[1].at > I.STALE do table.remove(queue, 1) end
end
local function push(lane, touch)
    if not lane then return end
    local now = love.timer.getTime()
    dropStale(now)                              -- (fuera del duelo nadie la vacía: que no crezca)
    queue[#queue + 1] = { lane = lane, at = now, touch = touch }
end

function I.key(k) push(laneOf('key', k)) end
function I.button(joystick, b)
    if Input.isPad(joystick) then push(laneOf('button', b)) end
end
-- (en diagonal solo cuenta el eje que más se inclina: la otra flecha sería una pulsación suelta, que cuesta)
function I.axis(joystick, axis, value)
    if not (AXES[axis] and Input.isPad(joystick)) then return end
    axisNow[axis] = value
    local other = axis == 'leftx' and 'lefty' or 'leftx'
    if joystick.getGamepadAxis then axisNow[other] = joystick:getGamepadAxis(other) end     -- (su evento puede venir detrás)
    for ax, lanes in pairs(AXES) do
        local rival = math.abs(axisNow[ax == 'leftx' and 'lefty' or 'leftx'])
        for i, lane in ipairs(lanes) do
            local v = (i == 1) and -axisNow[ax] or axisNow[ax]
            if v < AXIS_OFF then held[lane] = nil
            elseif v >= AXIS_ON and v > rival and not held[lane] then held[lane] = true; push(lane) end
        end
    end
end
-- (coordenadas lógicas; en las bandas de los lados, el carril de ese lado)
function I.touch(id, lx, ly)
    push(math.max(1, math.min(4, math.floor(lx / WINDOW_W * 4) + 1)), true)
end

-- Las pulsaciones pendientes, en orden { lane, age = s desde el evento, touch = con el dedo }, y vacía la cola
function I.take()
    local now = love.timer.getTime()
    dropStale(now)
    local out = {}
    for i, p in ipairs(queue) do out[i] = { lane = p.lane, age = now - p.at, touch = p.touch } end
    queue = {}
    return out
end
function I.clear() queue = {} end

return I
