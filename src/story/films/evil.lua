-- src/story/films/evil.lua
-- EL MONSTRUO MALVADO y sus máquinas en las películas (la apertura y el final de la campaña Flappy, la intro y el final de
-- Aventura). Sus poses a pie son SUYAS (story/film/evil-Sheet.png, tools/art/story/make_film_props.py): la cabeza abovedada de
-- siempre en todas, nunca la del monstruo (el usuario, 2026-12-23). Sin alas y sin aleteo: es de lo que va la historia.
--   Evil.draw(pose, x, y, t, o)     x, y = el centro (como Stage.monster). pose: idle | up (brazos arriba) | sad | crouch | land |
--                                   dizzy | flail (agita los brazos) | walk | push | cheer | look_up | angry | laugh |
--                                   hammer (o.hit = golpeando). o: facing (1 = derecha), scale, dark (sin su halo de luz)
--   Evil.eyes(x, y, open)           solo SUS OJOS encendidos, donde y del tamaño que los tiene de pie en (x, y)
--   Evil.copter(x, y, t, o)         el Redcóptero (x, y = el centro de su cuadro, como en su pelea; mira a la izquierda;
--                                   o.facing = 1, en espejo). o: pose (la del piloto; false = sin él), cannon (false = no),
--                                   glow, prop (false = no; 'stop'), balloon 0..1 (cuánto se ha hinchado), cages (flappies)
--   Evil.piece(i, x, y, rot)        un trozo del Armatoste roto (x = su centro; y = el SUELO): 1 bocina · 2 popa con el embudo ·
--                                   3 motor apagado · 4 hélice partida · 5 planchas y sierra
--   Evil.ship(k, x, y, t, o)        la nave PEQUEÑA que hace con ellos (x, y = su centro). k: 1 el fondo · 2 con los costados ·
--                                   3 con la cúpula · 4 la de VERDAD (la de su pelea: miniboss1). o.pose = quien va dentro: 'idle' | 'laugh'
--   Evil.claw(x, y, len, open)      la garra saliendo hacia ARRIBA desde (x, y), len px
local Stage = require 'src/story/Stage'
local EvilMonster = require 'src/world/entities/base/EvilMonster'
local Edge = require 'src/fx/Edge'

local Evil = {}
local floor = math.floor
local S = 6
Evil.S = S
local owner = {}
local NC, MB, FD = 'assets/images/bosses/netcopter/', 'assets/images/bosses/miniboss1/', 'assets/images/story/film/'

local cache = {}
local function quad(path, x, y, w, h)
    local im = Stage.img(path)
    local k = path .. x .. ',' .. y .. ',' .. w .. ',' .. h
    if not cache[k] then cache[k] = love.graphics.newQuad(x, y, w, h, im:getDimensions()) end
    return im, cache[k]
end
local function frame(path, fw, fh, i, x, y, ...)
    local im, q = quad(path, (i - 1) * fw, 0, fw, fh)
    love.graphics.draw(im, q, x, y, ...)
end
Evil.frame = frame

-- Los cuadros de evil-Sheet, de 13x16 (POSES de make_film_props.py, en su orden)
local FRAME = {}
for i, n in ipairs({ 'idle', 'glide', 'jump', 'dead', 'crouch', 'sad', 'land', 'land2', 'push', 'push2', 'throw', 'cheer1', 'cheer2', 'cheer3',
                     'look_up', 'walk1', 'walk2' }) do FRAME[n] = i end
FRAME.up = FRAME.glide
-- él, con la esquina de su CUERPO (9x16) en px, py (los cuadros de 13 llevan 2 columnas de más a cada lado)
local function body(pose, px, py, s, t, o)
    if pose == 'laugh' then return EvilMonster.drawLaugh(px, py, s, t) end
    if pose == 'angry' then
        love.graphics.draw(Stage.img(NC .. 'pilot_angry.png'), px - 2 * s, py + ((floor(t * 8) % 2 == 0) and 0 or s), 0, s, s)
        return
    end
    if pose == 'pedal' then return frame(NC .. 'pilot-Sheet.png', 9, 16, floor(t * 8) % 2 + 1, px, py, 0, s, s) end
    local hit = o and o.hit
    local f = pose
    if pose == 'walk' then f = (floor(t * 8) % 2 == 0) and 'walk1' or 'walk2'
    elseif pose == 'push' then f = (floor(t * 6) % 2 == 0) and 'push' or 'push2'
    elseif pose == 'flail' then f = (floor(t * 14) % 2 == 0) and 'glide' or 'jump'
    elseif pose == 'cheer' then f = 'cheer' .. ({ 1, 2, 3, 2 })[floor(t * 6) % 4 + 1]
    elseif pose == 'hammer' then f = hit and 'push' or 'throw'
    elseif pose == 'dizzy' then f = 'dead' end
    frame(FD .. 'evil-Sheet.png', 13, 16, FRAME[f] or 1, px - 2 * s, py, 0, s, s)
    if pose == 'dizzy' then EvilMonster.drawEyes('dizzy', px, py + s, s, t) end
    if pose == 'hammer' then                                          -- (el mango, en la mano)
        frame(FD .. 'hammer-Sheet.png', 13, 13, hit and 2 or 1, px + (hit and 10 or 5) * s, py + (hit and 2 or -5) * s, 0, s, s)
    end
end
function Evil.eyes(x, y, open)
    love.graphics.setColor(1, 1, 1, 1)
    frame(FD .. 'eyes-Sheet.png', 6, 2, open and 2 or 1, floor(floor(x) - 4.5 * S) + 3 * S, floor(y) - 3 * S, 0, S / 2, S / 2)
end

local function mirrored(x, on, fn, ...)
    if not on then return fn(...) end
    love.graphics.push()
    love.graphics.translate(x, 0); love.graphics.scale(-1, 1); love.graphics.translate(-x, 0)
    fn(...)
    love.graphics.pop()
end

-- (la cara enfadada levanta el puño a la izquierda; el martillo, a la derecha: `facing` los vuelve)
local function shifted(dx, dy, pose, x, y, t, o)
    local s = o.scale or S
    love.graphics.setColor(1, 1, 1, 1)
    local native = (pose == 'angry') and -1 or 1
    x, y = floor(x) + dx, floor(y) + dy
    mirrored(x, (o.facing or native) ~= native, body, pose, floor(x - 4.5 * s), y - 8 * s, s, t, o)
end
local NONE = {}
function Evil.draw(pose, x, y, t, o)
    o = o or NONE
    Edge.draw(owner, x, y, shifted, pose, x, y, t, o)
    if Stage._lit and not o.dark then Stage._lit[#Stage._lit + 1] = { x = x, y = y } end
    love.graphics.setColor(1, 1, 1, 1)
end

-- ── El Redcóptero ───────────────────────────────────────────────────────────
local CX, CY = 22, 27                                -- (el centro de su cuadro de 44x54: types/bosses/netcopter.lua)
Evil.GONDOLA = (53 - CY) * S                         -- del centro al fondo de la góndola
Evil.SEAT_X, Evil.SEAT_Y = (18 + 4.5 - CX) * S, (27 + 8 - CY) * S            -- el centro del piloto, de pie en ella
Evil.MOUTH_X, Evil.MOUTH_Y = (-12 - CX) * S, (48 - CY) * S                   -- la boca del cañón (mirando a la izquierda)

function Evil.cage(v, x, y, t, s)
    s = s or 4
    local D = 'assets/images/items/cage/'
    Stage.flappy(v, x, y - 8 * s + 12, { up = floor(t * 4 + v) % 2 == 0, scale = s })
    frame(D .. 'cage-Sheet.png', 23, 24, 1, floor(x - 11.5 * s), floor(y - 20 * s), 0, s, s)
end

local function copter(x, y, t, o)
    local ox, oy = x - CX * S, y - CY * S
    local k = o.balloon or 1
    love.graphics.setColor(1, 1, 1, 1)
    if o.cannon ~= false then
        local C2 = NC .. 'cannon_arm-Sheet.png'
        frame(NC .. 'cannon-Sheet.png', 18, 12, o.glow and 2 or 1, ox - 12 * S, oy + 42 * S, 0, S, S)
        for ax = 3, 8 do local im, q = quad(C2, 3, 0, 1, 12); love.graphics.draw(im, q, ox + ax * S, oy + 42 * S, 0, S, S) end
        frame(C2, 3, 12, 1, ox, oy + 42 * S, 0, S, S)
        frame(C2, 3, 12, 3, ox + 9 * S, oy + 42 * S, 0, S, S)
    end
    local M = NC .. 'machine-Sheet.png'
    if k >= 1 then
        local v = math.sin(t * 1.7)
        frame(M, 44, 54, (v > 0.6) and 2 or ((v < -0.6) and 3 or 1), ox, oy, 0, S, S)
    else
        local im, q = quad(M, 0, 38, 44, 16)                                          -- la góndola sola
        love.graphics.draw(im, q, ox, oy + 38 * S, 0, S, S)
        if k > 0 then                                                                 -- el globo, hinchándose (escala entera)
            local s = math.max(1, math.min(S, floor(k * S) + 1))
            local bi, bq = quad(M, 0, 0, 44, 26)
            love.graphics.draw(bi, bq, floor(x - CX * s), floor(oy + 38 * S - (26 + (s - 1) * 2) * s), 0, s, s)
        end
    end
    if o.prop ~= false then
        frame(NC .. 'propeller-Sheet.png', 12, 18, (o.prop == 'stop') and 1 or floor(t * 14) % 4 + 1, ox + 32 * S, oy + 37 * S, 0, S, S)
    end
    if o.pose ~= false then
        -- (la cara enfadada, con el puño hacia delante)
        body(o.pose or 'pedal', ox + 18 * S, oy + 27 * S, S, t, o)
    end
end
function Evil.copter(x, y, t, o)
    o = o or NONE
    x, y = floor(x), floor(y)
    -- las jaulas, colgando de la góndola (cada una con su cadena)
    local n = #(o.cages or NONE)
    for i = 1, n do
        local cx = x + floor((i - (n + 1) / 2) * 96) + floor(math.sin(t * 2.2 + i) * 4)
        local top = y + Evil.GONDOLA
        love.graphics.setColor(0.1, 0.1, 0.14, 1)
        love.graphics.rectangle('fill', cx - 4, top - 30, 8, 50)
        love.graphics.setColor(1, 1, 1, 1)
        Evil.cage(o.cages[i], cx, top + 92, t)
    end
    mirrored(x, o.facing == 1, copter, x, y, t, o)
    love.graphics.setColor(1, 1, 1, 1)
end

-- ── Los restos del Armatoste y la nave pequeña ──────────────────────────────
function Evil.piece(i, x, y, rot)
    love.graphics.setColor(1, 1, 1, 1)
    frame(FD .. 'wreck-Sheet.png', 40, 36, i, floor(x), floor(y), rot or 0, S, S, 20, rot and 18 or 36)
end

local CX2, CY2 = 13, 10.5                            -- (el centro de su lienzo de 26x21, como en miniboss1.lua)
Evil.SHIP_FOOT = CY2 * S                             -- de su centro al suelo
Evil.SHIP_SEAT = -5 * S                              -- de su centro a la cara de quien va dentro
function Evil.ship(k, x, y, t, o)
    o = o or NONE
    x, y = floor(x), floor(y)
    love.graphics.setColor(1, 1, 1, 1)
    if k < 4 then return frame(FD .. 'ship_build-Sheet.png', 26, 21, k, x - CX2 * S, y - CY2 * S, 0, S, S) end
    local function img(n, fx) love.graphics.draw(Stage.img(MB .. n .. '.png'), x, y, 0, S * (fx or 1), S, CX2, CY2) end
    if o.pose == 'laugh' then
        local down = floor(t / EvilMonster.LAUGH_FRAME) % 2 == 1
        love.graphics.push(); love.graphics.translate(0, down and S / 2 or 0)
        img('monster/hurt')
        EvilMonster.drawJoyEyes(x, y - 5 * S, S)
        love.graphics.pop()
    elseif o.pose then img((floor(t * 3) % 2 == 0) and 'monster/Idle1' or 'monster/idle2_forflipping') end
    img('ship')
    love.graphics.setColor(1, 1, 1, 1)
end
-- Los escombros que tapan sus bajos (delante de todo)
function Evil.rubble(x, y, n)
    for i = 0, n - 1 do frame(FD .. 'rubble-Sheet.png', 32, 10, i % 2 + 1, floor(x + i * 28 * S), y - 8 * S, 0, S, S) end
end

function Evil.claw(x, y, len, open)
    if len <= 0 then return end
    local im = Stage.img(NC .. 'claw-Sheet.png')
    local w = math.min(54, math.ceil(len / S))
    local q = love.graphics.newQuad((open - 1) * 54, 0, w, 14, im:getDimensions())
    love.graphics.draw(im, q, floor(x), floor(y - len), math.pi / 2, S, S, 0, 7)        -- (la cabeza, a la izquierda del dibujo: arriba)
end

-- Una red (24x24): 1-3 abriéndose, 4-5 enredada
function Evil.net(i, x, y, s) frame(NC .. 'net-Sheet.png', 24, 24, i, floor(x), floor(y), 0, s or S, s or S, 12, 12) end

return Evil
