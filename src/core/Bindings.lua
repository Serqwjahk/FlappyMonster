-- src/core/Bindings.lua
-- TECLAS Y BOTONES A SU GUSTO (0.6.16, docs/architecture/platforms.md): qué tecla del teclado y qué botón del mando tiene
-- cada acción del NIVEL y cada carril del duelo de ritmo. Solo los datos y sus reglas: input.lua los pone en sus controles
-- (Input.rebind), src/ui/RhythmInput.lua lee los carriles, src/states/menu/KeysState.lua es la pantalla y
-- src/core/Settings.lua los guarda (options.cfg, `bindings`).
-- Los MENÚS no se cambian (flechas, Enter, Esc, y sus botones): siempre se puede llegar a restablecer.
-- La palanca tampoco: mueve siempre. Los botones se guardan SIN la opción A / B al revés (Input.captured).
local B = {}

-- Dos grupos: dentro de uno no se repite tecla; entre los dos sí (el duelo congela el nivel)
B.LEVEL = { 'move_left', 'move_right', 'grab', 'crouch', 'jump', 'run', 'light', 'special', 'wheel' }
B.BEAT  = { 'beat_1', 'beat_2', 'beat_3', 'beat_4' }          -- (izquierda, abajo, arriba, derecha)
B.KINDS = { 'key', 'button' }

local DEFAULT = {
    move_left  = { key = { 'left', 'a' },  button = { 'dpleft' } },
    move_right = { key = { 'right', 'd' }, button = { 'dpright' } },
    -- (ARRIBA ya no salta desde 0.5.68: es COGER / LANZAR — el usuario —; saltar = espacio y el botón de salto)
    grab       = { key = { 'up', 'w' },    button = { 'dpup' } },
    crouch     = { key = { 'down', 's' },  button = { 'dpdown' } },
    jump       = { key = { 'space' },      button = { 'b' } },
    -- CORRER (mantener; 0.5.190, el usuario: «Shift para correr, F la linterna; en el mando el otro botón»)
    run        = { key = { 'lshift', 'rshift' }, button = { 'y' } },
    -- Linterna (niveles a oscuras): encender / apagar
    light      = { key = { 'f' },          button = { 'x' } },
    -- Ataque ESPECIAL (niveles Flappy: gasta la carga de aleteo — src/player/PlayerFlight.lua —)
    special    = { key = { 'x', 'k' },     button = { 'rightshoulder' } },
    -- La RUEDA RÁPIDA de los power-ups (src/states/adventure/WheelState.lua): mantener, apuntar y soltar
    wheel      = { key = { 'q', 'tab' },   button = { 'leftshoulder' } },
    -- El duelo de ritmo: flechas y WASD; cruceta y botones por su POSICIÓN (nombres de SDL: a = el de abajo)
    beat_1     = { key = { 'left', 'a' },  button = { 'dpleft', 'x' } },
    beat_2     = { key = { 'down', 's' },  button = { 'dpdown', 'a' } },
    beat_3     = { key = { 'up', 'w' },    button = { 'dpup', 'y' } },
    beat_4     = { key = { 'right', 'd' }, button = { 'dpright', 'b' } },
}

-- Lo que no se puede elegir: pausa / salir, confirmar, los atajos de la rueda y del juego
local RESERVED = { escape = true, ['return'] = true, kpenter = true, unknown = true, appback = true, menu = true }
for i = 1, 6 do RESERVED[tostring(i)] = true end
for i = 1, 18 do RESERVED['f' .. i] = true end
local PAD = {}
for b in ('a b x y dpup dpdown dpleft dpright leftshoulder rightshoulder leftstick rightstick'):gmatch('%S+') do PAD[b] = true end

local GROUP = {}
for _, g in ipairs({ B.LEVEL, B.BEAT }) do for _, a in ipairs(g) do GROUP[a] = g end end

local custom = {}                 -- [acción] = { key = lista, button = lista }: solo lo cambiado
B.version = 0                     -- (sube con cada cambio: quien guarda algo derivado lo rehace)

function B.get(action, kind)
    local c = custom[action]
    return c and c[kind] or DEFAULT[action][kind]
end

-- ¿Se puede elegir? (una tecla que LÖVE no conoce — un options.cfg tocado a mano — haría fallar isDown)
function B.valid(kind, v)
    if type(v) ~= 'string' then return false end
    if kind == 'button' then return PAD[v] == true end
    if RESERVED[v] or #v > 24 then return false end
    return not (love.keyboard and love.keyboard.getScancodeFromKey) or (pcall(love.keyboard.getScancodeFromKey, v))
end

local function has(list, v) for _, x in ipairs(list) do if x == v then return true end end return false end
local function put(action, kind, list)
    custom[action] = custom[action] or {}
    custom[action][kind] = list
end

-- La acción pasa a tener solo esa tecla / botón. Si era de otra de su grupo, esa la pierde; si era la única que tenía,
-- se queda con las de esta (nunca hay una acción sin nada). → true, o false si no se puede elegir
function B.set(action, kind, v)
    if not B.valid(kind, v) then return false end
    local old = B.get(action, kind)
    for _, o in ipairs(GROUP[action]) do
        local list = B.get(o, kind)
        if o ~= action and has(list, v) then
            local rest = {}
            for _, x in ipairs(list) do if x ~= v then rest[#rest + 1] = x end end
            put(o, kind, #rest > 0 and rest or old)
        end
    end
    put(action, kind, { v })
    B.version = B.version + 1
    return true
end

function B.reset()
    custom = {}
    B.version = B.version + 1
end

-- Lo guardado: entero o nada (una tecla rara, repetida o una lista vacía = las de siempre)
function B.load(t)
    B.reset()
    if type(t) ~= 'table' then return end
    local out = {}
    for a in pairs(DEFAULT) do
        for _, kind in ipairs(B.KINDS) do
            local list = type(t[a]) == 'table' and t[a][kind]
            if type(list) == 'table' and #list > 0 then
                local c = {}
                for _, v in ipairs(list) do
                    if not B.valid(kind, v) then return end
                    c[#c + 1] = v
                end
                out[a] = out[a] or {}; out[a][kind] = c
            end
        end
    end
    custom = out
    for _, group in ipairs({ B.LEVEL, B.BEAT }) do
        for _, kind in ipairs(B.KINDS) do
            local seen = {}
            for _, a in ipairs(group) do
                for _, v in ipairs(B.get(a, kind)) do
                    if seen[v] then custom = {}; return end
                    seen[v] = true
                end
            end
        end
    end
end

-- Para options.cfg
function B.string()
    local parts = {}
    for _, group in ipairs({ B.LEVEL, B.BEAT }) do
        for _, a in ipairs(group) do
            local kinds = {}
            for _, kind in ipairs(B.KINDS) do
                local list = custom[a] and custom[a][kind]
                if list then
                    local q = {}
                    for i, v in ipairs(list) do q[i] = string.format('%q', v) end
                    kinds[#kinds + 1] = kind .. ' = { ' .. table.concat(q, ', ') .. ' }'
                end
            end
            if #kinds > 0 then parts[#parts + 1] = a .. ' = { ' .. table.concat(kinds, ', ') .. ' }' end
        end
    end
    return '{ ' .. table.concat(parts, ', ') .. ' }'
end

-- ── Rótulos ───────────────────────────────────────────────────────────────────
-- El nombre entre corchetes de una tecla o un botón, el que RichText dibuja como icono. Los signos que ya significan una
-- flecha en los textos ([<], [>], [^], [v]) o rompen el corchete llevan su nombre
local KEY_NAME = { left = '<', right = '>', up = 'Up', down = 'Down', space = 'Space', lshift = 'Shift', rshift = 'Shift',
    tab = 'Tab', delete = 'Del', lctrl = 'Ctrl', rctrl = 'Ctrl', lalt = 'Alt', ralt = 'AltGr', lgui = 'Cmd', rgui = 'Cmd',
    backspace = 'Back', capslock = 'Caps', pageup = 'PgUp', pagedown = 'PgDn', insert = 'Ins',
    ['<'] = '<>', ['>'] = '<>', ['^'] = 'Circ', ['['] = 'BrL', [']'] = 'BrR', ['ñ'] = 'Ñ', ['ç'] = 'Ç' }
-- (mando, distribución Nintendo: `a` de SDL es el de abajo = B)
local PAD_NAME = { a = 'B', b = 'A', x = 'Y', y = 'X', leftshoulder = 'L', rightshoulder = 'R', leftstick = 'L3', rightstick = 'R3',
    dpup = '^', dpdown = 'v', dpleft = '<', dpright = '>' }
function B.name(kind, v)
    local n = (kind == 'button' and PAD_NAME or KEY_NAME)[v]
    if not n then n = v:gsub('^kp(.)', 'Num %1'):upper() end
    return '[' .. n .. ']'
end

return B
