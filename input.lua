-- input.lua
local baton = require 'libs/baton'
local Bindings = require 'src/core/Bindings'
local Input = {}

local osName   = love.system.getOS()
Input.isSwitch = (osName == "Horizon") or (osName == "NX")
Input.isMobile = (osName == "Android") or (osName == "iOS")
Input.isPC     = not (Input.isSwitch or Input.isMobile)

local controls = {
    -- Flappy: solo space y button:b (NO dpup ni key:w para no chocar con nav_up)
    flap      = {'key:space', 'button:b'},
    pause     = {'key:escape', 'button:start'},
    -- resume y confirm separados: resume solo en pausa, confirm solo en menús
    resume    = {'key:return', 'button:a'},
    back      = {'key:escape', 'button:back', 'button:a'},
    -- Menús
    nav_up    = {'key:up',    'button:dpup',    'axis:lefty-'},
    nav_down  = {'key:down',  'button:dpdown',  'axis:lefty+'},
    nav_left  = {'key:left',  'button:dpleft',  'axis:leftx-'},
    nav_right = {'key:right', 'button:dpright', 'axis:leftx+'},
    confirm   = {'key:return', 'button:b'},
    -- El botón SECUNDARIO de los menús ({alt} / {diff} / {del} en las ayudas): fijo, aunque la linterna cambie de tecla
    alt       = {'key:f', 'button:x'},
    -- El NIVEL: aquí solo la palanca; las teclas y los botones, de src/core/Bindings.lua (Input.rebind los pone)
    move_left  = {'axis:leftx-'},
    move_right = {'axis:leftx+'},
    grab       = {'axis:lefty-'},
    crouch     = {'axis:lefty+'},
    jump = {}, run = {}, light = {}, special = {}, wheel = {},
    -- 1–6 = el tipo de esa posición de la rueda directamente
    -- PESTAÑAS de la configuración (src/states/menu/SettingsState.lua): usan teclas del juego, pero en un menú no chocan
    tab_prev   = {'key:q', 'button:leftshoulder'},
    tab_next   = {'key:e', 'key:tab', 'button:rightshoulder'},
    wheel_1 = {'key:1'}, wheel_2 = {'key:2'}, wheel_3 = {'key:3'}, wheel_4 = {'key:4'}, wheel_5 = {'key:5'}, wheel_6 = {'key:6'},
    -- (el duelo de ritmo no pasa por aquí: src/ui/RhythmInput.lua)
}

-- (mando, distribución Nintendo: confirmar = A, a la derecha; volver = B, abajo — `button:a` de SDL)
local labelsConsole = {
    flap       = "[A]",    pause     = "[+]",     resume    = "[B]",
    back       = "[B]",    nav_up    = "[^]",     nav_down  = "[v]",
    nav_left   = "[<]",    nav_right = "[>]",     confirm   = "[A]",
    alt        = "[Y]",    tab_prev  = "[L]",     tab_next  = "[R]",
}
local labelsPC = {
    flap       = "[Space]", pause  = "[Esc]",   resume = "[Enter]",
    back       = "[Esc]",   nav_up  = "[^]",    nav_down  = "[v]",
    nav_left   = "[<]",     nav_right= "[>]",   confirm   = "[Enter]",
    alt        = "[F]",     tab_prev   = "[Q]",     tab_next = "[E]",
}

local LEVEL = {}
for _, a in ipairs(Bindings.LEVEL) do LEVEL[a] = true end

-- ¿Se está usando un mando? (el último aparato tocado; en la Switch, siempre que no sea el táctil)
function Input.usingPad()
    if Input.lastDevice == 'gamepad' then return true end
    if Input.lastDevice == 'keyboard' or Input.lastDevice == 'mouse' then return false end
    return not Input.isPC and not Input.isMobile
end

-- La tecla / el botón de una acción, según el aparato que se está usando (antes solo según la plataforma: un PC con
-- mando veía [Enter] y la Switch o Android veían las teclas del PC en las ayudas)
function Input.label(action)
    -- (en un móvil con el dedo: el nombre del botón de la pantalla, traducido — `keys.touch_<acción>` —)
    if Input.lastDevice == 'touch' then
        local L = require 'src/core/Lang'
        if L.has('keys.touch_' .. action) then return L('keys.touch_' .. action) end
    end
    local pad = Input.usingPad()
    if LEVEL[action] then                       -- (las del nivel, las que tenga puestas: la primera)
        local kind = pad and 'button' or 'key'
        return Bindings.name(kind, Bindings.get(action, kind)[1])
    end
    local t = pad and labelsConsole or labelsPC
    return t[action] or ("[" .. action .. "]")
end

-- Las teclas de las AYUDAS de los menús ({ok}, {back}, {arrows}...: src/core/Lang.lua las rellena solas; {alt} = el
-- botón secundario de los menús, el de la linterna: p. ej. la Colección en el mapa). Se rehace
-- solo al cambiar de aparato o de idioma (se dibuja cada fotograma: sin basura)
local hintCache, hintPad, hintLang
function Input.hints()
    local L = require 'src/core/Lang'
    local pad, lang = Input.usingPad(), L.current()
    if hintCache and hintPad == pad and hintLang == lang then return hintCache end
    hintPad, hintLang = pad, lang
    if pad then
        hintCache = { pause = labelsConsole.pause, ok = labelsConsole.confirm, back = labelsConsole.back, arrows = L('keys.dpad'), lr = '[<][>]',
                      ud = '[^][v]', up = '[^]', down = '[v]', diff = labelsConsole.alt, del = labelsConsole.alt,
                      alt = labelsConsole.alt, left = '[<]', right = '[>]' }
    else
        hintCache = { pause = labelsPC.pause, ok = '[ENTER]', back = '[ESC]', arrows = L('keys.arrows'), lr = L('keys.lr'), ud = L('keys.ud'),
                      up = L('keys.up'), down = L('keys.down'), diff = labelsPC.alt, del = L('keys.del'),
                      alt = labelsPC.alt, left = L('keys.left'), right = L('keys.right') }
    end
    return hintCache
end

Input.VirtualPad = { pressed = {}, down = {}, _pressedThisFrame = {} }

local player

-- REPETICIÓN de las flechas de los menús al mantenerlas (antes, una pulsación por paso: 44 niveles del Juego libre
-- eran 44 toques): tras REPEAT_DELAY s, una cada REPEAT_EVERY s
local REPEAT_DELAY, REPEAT_EVERY = 0.38, 0.09
local NAV = { 'nav_up', 'nav_down', 'nav_left', 'nav_right' }
local heldT, nextT, repeatNow = {}, {}, {}
-- STICK en los menús: en diagonal solo cuenta el eje que más se inclina (en una rejilla saltaba en los dos) y un stick
-- que tiembla junto al umbral no da pulsaciones seguidas (se ignora volver a pulsar < STICK_DEBOUNCE s tras soltar
-- mientras el stick sigue inclinado hacia ese lado)
local STICK_DEBOUNCE = 0.15
local AXIS_OF = { nav_left = { 'leftx', -1 }, nav_right = { 'leftx', 1 }, nav_up = { 'lefty', -1 }, nav_down = { 'lefty', 1 } }
local suppress, releasedAt, clock = {}, {}, 0

-- PULSACIONES POR EVENTOS (0.6.16): lo que manda en el nivel también cuenta por el evento de LÖVE (game.lua →
-- Input.event), no solo por cómo está la tecla en cada fotograma: un toque más corto que un fotograma (aparatos lentos)
-- se perdía, y otra tecla de la misma acción con la primera puesta no contaba. Los menús y las palancas, como siempre
local FAST = { jump = true, flap = true, crouch = true, grab = true, light = true, special = true }
local queued, fresh = {}, {}            -- acciones pulsadas: desde el último Input.update / en este fotograma
function Input.event(source)            -- 'key:space', 'button:b'
    for action in pairs(FAST) do
        for _, c in ipairs(controls[action]) do
            if c == source then queued[action] = true end
        end
    end
end

-- A / B al revés (opción, mandos de Xbox: el de abajo confirma y salta). Los rótulos no cambian: en esos mandos ya dicen A y B
local swapped = false
function Input.setSwapAB(on)
    if on == swapped then return end
    swapped = on
    for _, list in pairs(controls) do
        for i, c in ipairs(list) do
            if c == 'button:a' then list[i] = 'button:b' elseif c == 'button:b' then list[i] = 'button:a' end
        end
    end
end

-- Un botón que se acaba de pulsar, como se guarda (sin la opción A / B al revés)
function Input.captured(button)
    if swapped then
        if button == 'a' then return 'b' elseif button == 'b' then return 'a' end
    end
    return button
end

-- LAS TECLAS DEL NIVEL (src/core/Bindings.lua) a los controles: las mismas listas, que baton guarda (al cargar las opciones,
-- src/core/Settings.lua, y al cambiar una, src/states/menu/KeysState.lua)
function Input.rebind()
    for action in pairs(LEVEL) do
        local list = controls[action]
        local axis
        for _, c in ipairs(list) do if c:find('^axis:') then axis = c end end
        for i = #list, 1, -1 do list[i] = nil end
        for _, k in ipairs(Bindings.get(action, 'key')) do list[#list + 1] = 'key:' .. k end
        for _, b in ipairs(Bindings.get(action, 'button')) do list[#list + 1] = 'button:' .. Input.captured(b) end
        list[#list + 1] = axis
    end
end
Input.rebind()

function Input.load()
    player = baton.new({
        controls = controls,
        joystick = Input.firstPad()
    })
end

function Input.update(dt)
    if not player.joystick or not player.joystick:isConnected() then player.joystick = Input.firstPad() end
    player:update()
    clock = clock + (dt or 0)
    fresh, queued = queued, {}
    local js = player.joystick
    local ax, ay = 0, 0
    if js and js:isConnected() and js:isGamepad() then ax, ay = js:getGamepadAxis('leftx'), js:getGamepadAxis('lefty') end
    for _, a in ipairs(NAV) do
        suppress[a] = false
        local axis, sign = AXIS_OF[a][1], AXIS_OF[a][2]
        local v = (axis == 'leftx' and ax or ay) * sign
        local other = axis == 'leftx' and math.abs(ay) or math.abs(ax)
        if player:pressed(a) and v > 0.3 then
            if other > math.abs(v) then suppress[a] = true end                                  -- (diagonal: el otro eje)
            if releasedAt[a] and clock - releasedAt[a] < STICK_DEBOUNCE then suppress[a] = true end   -- (temblor)
        end
        if player:released(a) then releasedAt[a] = clock end
    end
    for _, a in ipairs(NAV) do
        repeatNow[a] = false
        if player:down(a) then
            if player:pressed(a) or not heldT[a] then heldT[a], nextT[a] = 0, REPEAT_DELAY
            else
                heldT[a] = heldT[a] + (dt or 0)
                if heldT[a] >= nextT[a] then repeatNow[a] = true; nextT[a] = nextT[a] + REPEAT_EVERY end
            end
        else
            heldT[a] = nil
        end
    end

    -- Procesar toques virtuales del frame actual. Duran SOLO este frame: si
    -- nadie los consume no deben quedar pendientes (un clic suelto disparaba
    -- un CONFIRMAR segundos después en otra pantalla).
    Input.VirtualPad.pressed = {}
    for action, _ in pairs(Input.VirtualPad._pressedThisFrame) do
        Input.VirtualPad.pressed[action] = true
    end
    Input.VirtualPad._pressedThisFrame = {}
end

-- Mandos que se conectan / desconectan: el nuevo se usa si no hay ninguno (o el de antes ya no está); el que se
-- desconecta se suelta (antes el objeto viejo se quedaba y un mando vuelto a enchufar no hacía nada)
-- ¿Es un MANDO? (en Android el acelerómetro aparece como joystick: ese no)
function Input.isPad(js)
    return js ~= nil and js:isConnected() and js:isGamepad()
end
function Input.firstPad(except)
    for _, js in ipairs(love.joystick.getJoysticks()) do
        if js ~= except and Input.isPad(js) then return js end
    end
end
function Input.joystickadded(joystick)
    if Input.isPad(joystick) and not Input.isPad(player.joystick) then player.joystick = joystick end
end
function Input.joystickremoved(joystick)
    if player.joystick == joystick then player.joystick = Input.firstPad(joystick) end
end

function Input.pressed(action)
    if Input.VirtualPad.pressed[action] then
        Input.VirtualPad.pressed[action] = false -- consumir
        return true
    end
    if suppress[action] then return false end
    return player:pressed(action) or repeatNow[action] == true or fresh[action] == true
end

function Input.down(action)
    return Input.VirtualPad.down[action] or player:down(action)
end

-- La palanca del mando que se está usando (la izquierda; si está quieta, la derecha) → x, y en -1..1 (0, 0 sin mando)
function Input.stick()
    local js = player and player.joystick
    if not (js and js.isConnected and js:isConnected() and js:isGamepad()) then return 0, 0 end
    local x, y = js:getGamepadAxis('leftx'), js:getGamepadAxis('lefty')
    if x * x + y * y < 0.09 then x, y = js:getGamepadAxis('rightx'), js:getGamepadAxis('righty') end
    return x, y
end

return Input