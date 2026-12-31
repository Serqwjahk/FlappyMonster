-- tools/tests/achievements — LOS LOGROS (src/achievements/, src/ui/AchievementBanner.lua, src/states/menu/AchievementsState.lua)
-- con el juego real. Cada CASO es un archivo de cases/ que devuelve una función (corrutina) y recibe T:
--   T.check(nombre, ok, texto)   una comprobación            T.wait(s) / T.frames(n)   deja correr el juego
--   T.press(acción)              una pulsación (un fotograma) T.hold(acción, bool)      mantenerla
--   T.shot(nombre)               captura <save>/achievements_<nombre>.png (y a ~/FlappyMonster_pruebas/logros/ si existe)
--   T.level()                    espera a que un nivel esté en marcha (sin su cuenta atrás) → su estado, o nil
--   T.name()                     el nombre del estado de arriba
--   T.texts()                    lo que se escribe en un fotograma, todo seguido
--   T.resize(w, h)  T.top()  T.reset() (sin logros guardados)  T.untilTrue(f, s)
--   tools/tests/run.sh achievements [CASE=catalogo,almacen]
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
love.filesystem.load('game_main.lua')()
local gameLoad, gameUpdate, gameDraw = love.load, love.update, love.draw

local CASES = { 'catalogo', 'almacen', 'roto', 'iconos', 'aviso', 'pantalla', 'reglas', 'final', 'no_cuenta', 'credito', 'nota', 'muertes', 'sin_autor', 'tres_segundos', 'cadena', 'combate', 'real', 'bromas', 'flappy', 'menus', 'posible', 'historia', 'sitios', 'partidas' }
local press, held, realInput = {}, {}, nil
local fails, shotQ, co, current, waitT = 0, {}, nil, nil, 0
local PREV = os.getenv('HOME') .. '/FlappyMonster_pruebas/logros/'
local only
if os.getenv('CASE') then only = {}; for c in os.getenv('CASE'):gmatch('[%w_]+') do only[c] = true end end

local T = {}
function T.check(name, ok, msg)
    print(('%-13s %s  %s'):format(name, ok and 'OK   ' or 'FALLA', msg or ''))
    if not ok then fails = fails + 1 end
    return ok
end
function T.wait(s) waitT = s; coroutine.yield() end
function T.frames(n) for _ = 1, n or 1 do waitT = 0; coroutine.yield() end end
-- (segundos DEL JUEGO, a 60 por segundo: el arnés va sin vsync, tan deprisa como puede)
function T.untilTrue(f, s)
    for _ = 1, (s or 5) * 60 do if f() then return true end; T.frames(1) end
    return f()
end
function T.press(a) press[a] = true; T.frames(2) end
function T.hold(a, on) held[a] = on or nil end
function T.shot(name) shotQ[#shotQ + 1] = name; T.frames(3) end
function T.texts()
    local out, real = {}, { print = love.graphics.print, printf = love.graphics.printf }
    for k, f in pairs(real) do
        love.graphics[k] = function(text, ...)
            if type(text) == 'table' then for _, p in ipairs(text) do if type(p) == 'string' then out[#out + 1] = p end end
            else out[#out + 1] = tostring(text) end
            return f(text, ...)
        end
    end
    T.frames(2)
    love.graphics.print, love.graphics.printf = real.print, real.printf
    return table.concat(out, ' | ')
end
function T.resize(w, h) love.window.setMode(w, h, { resizable = true, vsync = 0 }); love.resize(w, h); T.frames(3) end
function T.top() return gStateMachine:_top() end
function T.name()
    for k, v in pairs(package.loaded) do if type(k) == 'string' and k:match('^src/states/') and v == getmetatable(T.top()) then return k:match('[^/]+$') end end
    return '?'
end
function T.level()
    local Transition = require 'src/ui/menu/Transition'
    if not T.untilTrue(function() return T.name() == 'AdventureState' and not Transition.active() end, 12) then return nil end
    local st = T.top()
    st.card, st.introScene, st.mirrorIntro, st.startCd = nil, nil, nil, nil          -- (sin tarjeta ni cuenta atrás)
    T.frames(3)
    return T.top() == st and st or nil
end
function T.device(d) realInput.lastDevice = d end
T.input = function() return realInput end
T.FILE = 'achievements.dat'
function T.reset()
    for _, s in ipairs({ '', '.bak', '.damaged' }) do love.filesystem.remove(T.FILE .. s) end
    require('src/achievements/Achievements').load()
end

function love.load(a)
    gameLoad(a)
    love.audio.setVolume(0)
    love.window.setVSync(0)
    realInput = Input
    -- (la hora del aparato, fija: probando a las 3 de la madrugada, todo nivel terminado daría `madrugada`)
    local A = require 'src/achievements/Achievements'
    T.hour, A.hour = A.hour, function() return 12 end
    T.gameUpdate = gameUpdate
end

local function nextCase()
    while #CASES > 0 do
        local c = table.remove(CASES, 1)
        if not only or only[c] then
            current = c
            print('— ' .. c)
            T.fast = nil
            local ok, f = pcall(require, 'cases/' .. c)
            if ok then co = coroutine.create(function() f(T) end); return end
            T.check(c, false, tostring(f):match('^[^\n]*'))
        end
    end
    print(fails == 0 and 'RESULTADO: OK' or ('RESULTADO: %d FALLOS'):format(fails))
    love.event.quit(fails == 0 and 0 or 1)
    co = false
end

-- (T.fast = n: n pasos del juego por cada cuadro dibujado, para los casos que juegan niveles enteros)
local function tick()
    local dt = 1 / 60
    T.clock = (T.clock or 0) + dt                     -- (s de juego: un caso que tenga que dar siempre lo mismo lo usa de reloj)
    -- (la entrada de la prueba, encima de la real: solo lo que el caso pulsa)
    local now = press; press = {}
    Input = setmetatable({
        pressed = function(a) return now[a] or false end,
        down = function(a) return now[a] or held[a] or false end,
        update = function() end,
    }, { __index = realInput, __newindex = realInput })
    gameUpdate(dt)
    Input = realInput
    if co == false then return end
    waitT = waitT - dt
    if waitT > 0 then return end
    if not co or coroutine.status(co) == 'dead' then nextCase(); return end
    local ok, err = coroutine.resume(co)
    if not ok then T.check(current, false, tostring(err)); print(debug.traceback(co)) end
end

function love.update()
    for _ = 1, T.fast or 1 do tick() end
end

function love.draw()
    gameDraw()
    if #shotQ > 0 then
        local name = table.remove(shotQ, 1)
        love.graphics.captureScreenshot(function(img)
            local data = img:encode('png', ('achievements_%s.png'):format(name))
            local f = io.open(PREV .. ('juego_%s.png'):format(name), 'wb')
            if f then f:write(data:getString()); f:close() end
        end)
    end
end
