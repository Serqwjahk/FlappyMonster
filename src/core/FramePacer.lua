-- src/core/FramePacer.lua
-- 60 FOTOGRAMAS POR SEGUNDO FIJOS EN LAS CONSOLAS. El juego solo pedía vsync, y en la Switch 2 eso no lo sujeta: en cuanto
-- le sobraba tiempo iba a 60, 70, 80… cambiando a cada momento, y un fotograma corto seguido de uno largo se ve como un
-- tirón aunque la media sea alta (el usuario, 2026-12-31). Aquí, dos cosas:
--   · EL RITMO: ningún fotograma empieza antes de 1/60 s desde el anterior (una rejilla, para que los restos no se
--     sumen). Si el vsync de 60 Hz funciona, él ya llega a la hora y esto no espera nada: nunca se pelean.
--   · EL COLCHÓN (0.6.91, idea del usuario: «otros juegos van a 61 y así, si cae, se mantiene en 60»): un fotograma que se
--     pasa por poco no mueve la rejilla: el siguiente sale antes y lo recupera. La pantalla tiene imágenes en cola, así que
--     un pico suelto de 20-30 ms no se ve si los de después lo compensan; empezando de nuevo tras cada retraso (como
--     antes), la cola se quedaba vacía y el siguiente pico ya era un tirón. Nunca más de un fotograma de deuda: no corre.
--   · EL PASO: el dt que recibe el juego es 1/60 justo (o 2/60 si se perdió uno), no lo que midió el reloj, que baila
--     unas décimas: así todo avanza lo mismo en cada fotograma. Lo que se redondea se guarda y se devuelve
--     poco a poco: el juego no se adelanta ni se atrasa. El que se pasó por poco y el que lo recupera dan también 1/60
--     cada uno (en pantalla duran lo mismo).
-- Solo en consola (game.lua lo instala como love.run). PC y Android siguen con su pantalla (hay de 90, 120, 144 Hz).
--   FM_PACER=1 / 0: ponerlo / quitarlo a la fuerza (pruebas). Prueba: `run.sh frame_pacer`.
-- Ver docs/testing/performance.md § The 60 fps pacer.
local FramePacer = { STEP = 1 / 60, on = false }

local STEP   = FramePacer.STEP
local NEAR   = 0.0008      -- (si falta menos que esto no se espera: manda el vsync y la rejilla se apunta a él)
local SPIN   = 0.0012      -- (love.timer.sleep solo sabe de milisegundos enteros: lo último, cediendo el turno)
local SNAP   = 0.0025      -- (cuánto puede bailar el reloj y seguir siendo «un fotograma justo»)
local KEEP, TRIM, MOST = 0.003, 0.0002, 0.006

-- La hora a la que toca el siguiente fotograma → hasta cuándo esperar (nil = ya) y la rejilla nueva
function FramePacer.plan(now, due)
    if not due then return nil, now end
    local left = due - now
    if left <= -STEP or left > STEP * 2 then return nil, now end       -- (muy tarde, o el reloj saltó: se empieza de aquí)
    if left <= NEAR then return nil, due end                           -- (justo, o tarde por poco: ya, y la rejilla se queda)
    return due, due
end

function FramePacer.wait(untilT)
    local timer = love.timer
    local left = untilT - timer.getTime()
    if left > SPIN + 0.001 then timer.sleep(left - SPIN) end
    while timer.getTime() < untilT do timer.sleep(0) end
end

-- El paso que se da al juego. `carry`: lo que ya se le debe (tiempo real − dado) → dt, carry nuevo
local late = false          -- (¿el anterior ya llegó tarde? dos seguidos no son un pico: es que no llega, y manda el reloj)
function FramePacer.step(real, carry)
    local over = real - STEP
    if over > SNAP and over < STEP - SNAP and not late and carry <= MOST then
        late = true
        return STEP, carry + over                                      -- (un pico: se le debe lo que se pasó…)
    end
    late = over > SNAP
    if over < -SNAP and carry + over > -SNAP then return STEP, carry + over end        -- (…y el corto de después lo paga)
    local n = math.floor(real / STEP + 0.5)
    if n >= 1 and n <= 3 and math.abs(real - n * STEP) <= SNAP then
        -- (una pantalla de 59,94 Hz deja 17 µs de más en cada uno: pasado KEEP se devuelven de TRIM en TRIM, sin saltos)
        local c = carry + real - n * STEP
        local back = (c > KEEP and TRIM) or (c < -KEEP and -TRIM) or 0
        -- (si se junta demasiado es que NO va a 60 — 18 ms por fotograma, y siempre 18 —: el tiempo de verdad)
        if math.abs(c) > MOST then return real + back, carry - back end
        return n * STEP + back, c - back
    end
    return math.max(0, real + carry), 0
end

local function wanted()
    local e = os.getenv('FM_PACER')
    if e == '1' then return true elseif e == '0' then return false end
    local s = love.system and love.system.getOS()
    return s == 'NX' or s == 'Horizon'
end

-- El bucle de LÖVE 11 (callbacks.lua) con el ritmo puesto. Se llama antes de que LÖVE lo pida (al cargar game.lua)
function FramePacer.install()
    if not wanted() then return end
    FramePacer.on = true
    function love.run()
        if love.load then love.load(love.arg.parseGameArguments(arg), arg) end
        if love.window.getVSync and love.window.getVSync() == 0 then pcall(love.window.setVSync, 1) end
        love.timer.step()
        local due, carry = nil, 0
        return function()
            love.event.pump()
            for name, a, b, c, d, e, f in love.event.poll() do
                if name == 'quit' then
                    if not love.quit or not love.quit() then return a or 0 end
                end
                love.handlers[name](a, b, c, d, e, f)
            end
            local dt
            dt, carry = FramePacer.step(love.timer.step(), carry)
            if love.update then love.update(dt) end
            if love.graphics.isActive() then
                love.graphics.origin()
                love.graphics.clear(love.graphics.getBackgroundColor())
                if love.draw then love.draw() end
                love.graphics.present()
            end
            local t
            t, due = FramePacer.plan(love.timer.getTime(), due)
            if t then FramePacer.wait(t) end
            due = due + STEP
        end
    end
end

return FramePacer
