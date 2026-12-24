-- src/fx/BossFx.lua
-- Efectos de dibujo que COMPARTEN los jefes (sprites en assets/images/bosses/common/): antes cada
-- jefe cargaba los de otro y repetía el código.
--   BossFx.stars(cx, cy, rx, ry, scale[, alpha])   estrellitas de ATURDIDO / MAREADO girando en corro sobre la
--                                                  cabeza (= "ahora es vulnerable", o vencido antes de huir)
--   BossFx.anger(holder, on, x, y[, opts])         símbolos de ENFADO que saltan alrededor de (x, y): vena,
--                                                  vapor, garabato. `holder` guarda los que hay (el jefe);
--                                                  `on` = si salen nuevos. opts: r (radio), kinds, scale
--   BossFx.fury(boss, camX, camY, render)          el ENFADO GENÉRICO (Xtra extremo, Boss:furyActive): lo dibuja
--                                                  con `render` rojizo que late y un temblor leve, y le saca
--                                                  símbolos de enfado sobre la cabeza
--   BossFx.weak(marks, camX, camY)                  la FLECHA de «¡ahora!» que bota sobre lo que se puede golpear (Boss:weakMarks)
--   BossFx.use(marks, camX, camY)                   la marca de «pasa por aquí» bajo lo que lo abre (Boss:useMarks); dorada = ¡ahora!
--   BossFx.sleepZ(t, x, y, scale)    las "z" de DORMIDO que suben (la Planta carnívora tras comer)
--   BossFx.target(t, x, y, sx, sy)    (t = reloj: parpadea a su ritmo)             la DIANA de "voy a caer aquí" (2 cuadros 16x4)
-- Solo dibujo (cada cliente a su aire): nada de esto es simulación.
local Anim = require 'src/fx/Anim'

local BossFx = {}
-- Animaciones compartidas de los jefes (assets/anim/bosses/common.json), por nombre: `stars`, `target` y las marcas
-- de enfado `anger_vein` (late), `anger_steam` (una pasada en lo que dura) y `anger_scribble`.
local function clip(name) return Anim.clip('bosses/common', name) end
local function load() end
-- La marca de enfado `kind` y el paso que le toca a los `age` s de salir (de `life` que dura)
function BossFx.angerClip(kind) return clip('anger_' .. kind) end
function BossFx.angerStep(kind, age, life)
    local c = clip('anger_' .. kind)
    if kind == 'steam' then return c:atProgress(age / life) end        -- (el vapor: una pasada en su vida)
    return c:at(age)
end

-- (cx, cy) = centro del corro, ENCIMA de la cabeza; rx, ry = radios. 5 estrellas repartidas que giran en un corro
-- que se ladea y se bambolea (mareo); las del fondo, un poco más pequeñas y apagadas. (El usuario, 0.5.28: antes 3
-- muy juntas, por detrás y mal puestas.)
-- `part` = 'back' | 'front': el corro da la vuelta a la cabeza en 3D, así que se dibuja en DOS pasadas — 'back' (las
-- que pasan por detrás) ANTES del cuerpo y 'front' DESPUÉS (todo en una pasada encima parecía un halo plano). Sin
-- `part`, las cinco de una vez. La regla y el reloj son los del corro común (src/fx/StunRing.lua): las dos llamadas
-- de un cuadro usan el mismo instante, así que una estrella que cruza el borde nunca sale dos veces ni se pierde.
local StunRing = require 'src/fx/StunRing'
function BossFx.stars(cx, cy, rx, ry, scale, alpha, part)
    load()
    local now = StunRing.now()
    local n = 5
    local tilt = math.sin(now * 2.6) * 0.18                  -- (el corro se ladea a un lado y a otro)
    local bob = math.sin(now * 5.3) * ry * 0.3
    local list = {}
    for i = 0, n - 1 do
        local a = now * 3.6 + i * (math.pi * 2 / n)
        local x, y = math.cos(a) * rx, math.sin(a) * ry
        list[#list + 1] = { x = x, y = y + x * tilt + bob, front = math.sin(a), i = i }
    end
    table.sort(list, function(p, q) return p.front < q.front end)      -- (las de atrás primero)
    for _, p in ipairs(list) do
        if StunRing.wants(part, StunRing.isBack(p.front)) then
            local k = (p.front < -0.3 and scale > 2) and scale - 1 or scale
            love.graphics.setColor(1, 1, 1, (alpha or 1) * (p.front < -0.3 and 0.75 or 1))
            clip('stars'):play(now + p.i / 7, math.floor(cx + p.x + 0.5), math.floor(cy + p.y + 0.5), 0, k, k)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

function BossFx.target(t, x, y, sx, sy)
    clip('target'):play(t, x, y, 0, sx, sy)
end

-- Las "z" de DORMIDO (sprite `sleep_z`): suben desde (x, y) haciendo eses y se apagan, una tras otra; la primera
-- grande y las siguientes más pequeñas. `t` = reloj (lo que lleva dormido: viaja en la instantánea)
local ZZ_EVERY, ZZ_LIFE = 0.6, 1.8
function BossFx.sleepZ(t, x, y, scale)
    local c = clip('sleep_z')
    for k = 0, math.floor(ZZ_LIFE / ZZ_EVERY) - 1 do
        local age = (t - k * ZZ_EVERY) % ZZ_LIFE
        if t >= k * ZZ_EVERY then
            local p = age / ZZ_LIFE
            local s = math.max(1, scale - (k % 3 == 0 and 0 or 1))
            love.graphics.setColor(1, 1, 1, math.min(1, (1 - p) * 2.5))
            c:play(0, math.floor(x + p * 8 * scale + math.sin(p * 7) * 2 * scale + 0.5), math.floor(y - p * 14 * scale + 0.5), 0, s, s)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

local KINDS = { 'vein', 'vein', 'steam', 'scribble', 'vein', 'steam' }
local LIFE = { vein = 0.8, steam = 0.6, scribble = 0.7 }
function BossFx.anger(holder, on, x, y, opts)
    load()
    opts = opts or {}
    local now = love.timer.getTime()
    local list = holder._anger or {}
    holder._anger = list
    if on and now >= (holder._angerNext or 0) and #list < 3 then
        holder._angerNext = now + 0.3 + math.random() * 0.55
        holder._angerSide = -(holder._angerSide or 1)       -- (a un lado y a otro, nunca dos seguidos en el mismo)
        local a = holder._angerSide * (0.35 + math.random() * 0.8)
        local r = (opts.r or 90) * (0.85 + math.random() * 0.3)
        local kinds = opts.kinds or KINDS
        list[#list + 1] = { kind = kinds[math.random(#kinds)], born = now, ox = math.sin(a) * r, oy = -math.cos(a) * r * 0.5 }
    end
    local S = opts.scale or 3
    for i = #list, 1, -1 do
        local q = list[i]
        local age, life = now - q.born, LIFE[q.kind]
        if age >= life then
            table.remove(list, i)
        else
            local px, py = x + q.ox, y + q.oy
            local k, frame = S, BossFx.angerStep(q.kind, age, life)
            local alpha = math.min(1, (life - age) / 0.15)
            if q.kind == 'vein' then
                k = S * ((age < 0.1) and (0.5 + age / 0.1 * 0.75) or 1)          -- aparece de golpe y late
            elseif q.kind == 'steam' then
                py, px = py - age * 60, px + math.sin(age * 12) * 3
            else
                px = px + math.floor(math.sin(age * 40) * 2)
            end
            k = math.floor(k + 0.5)
            px, py = math.floor(px + 0.5), math.floor(py + 0.5)
            love.graphics.setColor(0, 0, 0, 0.5 * alpha)
            BossFx.angerClip(q.kind):draw(frame, px + 3, py + 3, 0, k, k)
            love.graphics.setColor(1, 1, 1, alpha)
            BossFx.angerClip(q.kind):draw(frame, px, py, 0, k, k)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- ── El enfado genérico (Xtra extremo) ────────────────────────────────────────
-- Rojizo: un sombreador que multiplica el color de todo lo que dibuja el jefe (sus setColor siguen valiendo); si el
-- equipo no lo tiene, sin rojizo. Temblor: 1 px de vez en cuando (como el Mega Crabby enfadado: el usuario quitó
-- uno mayor, demasiado).
require('src/fx/Shaders').define('boss_tint', [[
extern vec4 tint;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) { return Texel(tex, uv) * color * tint; }
]])
function BossFx.fury(boss, camX, camY, render)
    local tint = require('src/fx/Shaders').get('boss_tint')
    local now = love.timer.getTime()
    local k = 0.07 + 0.05 * math.sin(now * 9)
    local shx = math.floor(math.sin(now * 41) * 0.9 + 0.5)
    local prev = love.graphics.getShader()
    if tint then
        tint:send('tint', { 1, 1 - k * 1.6, 1 - k * 2, 1 })
        love.graphics.setShader(tint)
    end
    love.graphics.push()
    love.graphics.translate(shx, 0)
    render(boss, camX, camY)
    love.graphics.pop()
    love.graphics.setShader(prev)
    -- los símbolos, sobre la cabeza (lo de arriba de su caja; partido en trozos, sobre cada trozo: Boss:furyAnchors)
    local holders = boss._furyFx or {}
    boss._furyFx = holders
    local anchors = boss:furyAnchors()
    for i, a in ipairs(anchors) do
        holders[i] = holders[i] or {}
        BossFx.anger(holders[i], true, math.floor(a[1] - camX), math.floor(a[2] - camY + 10),
                     { r = math.max(a[3] < 160 and 40 or 60, a[3] * 0.55), scale = a[3] < 160 and 2 or 3 })
    end
    for i = #anchors + 1, #holders do holders[i] = nil end      -- (los de trozos que ya no están)
end

-- DÓNDE VA UNA MARCA que señala una caja (x, arriba, abajo, media anchura; px de PANTALLA): siempre fuera de ella y entera en pantalla. El
-- usuario, 2026-12-23: «a veces la flecha de acción aparece dentro y detrás del sprite». Encima si cabe bajo la barra de vida; si no,
-- debajo; si tampoco, al lado con más sitio. `prev` = el lado de antes: no cambia hasta que ahí falta sitio y en el otro sobra (un jefe que
-- se mece en el límite no la hace saltar). → esquina x, y y lado ('up', 'down', 'left', 'right': dónde está respecto a la caja)
local ARROW_TOP, MARK_EDGE, KEEP = 96, 8, 60
BossFx.MARK_TOP = ARROW_TOP
function BossFx.placeMark(x, y0, y1, half, w, h, gap, bob, prev)
    local up, down = y0 - gap - bob - h, math.max(ARROW_TOP, y1 + gap)
    local roomUp, roomDown = up - ARROW_TOP, WINDOW_H - MARK_EDGE - (down + bob + h)
    local side
    if roomUp >= ((prev and prev ~= 'up') and KEEP or 0) then side = 'up'
    elseif roomDown >= 0 then side = 'down'
    elseif roomUp >= 0 then side = 'up'
    else side = (x > WINDOW_W / 2) and 'left' or 'right' end
    if side == 'up' or side == 'down' then
        return math.floor(math.max(MARK_EDGE, math.min(WINDOW_W - MARK_EDGE - w, x - w / 2))), math.floor(side == 'up' and up or down), side
    end
    local cy = math.max(ARROW_TOP, math.min(WINDOW_H - MARK_EDGE - w, (y0 + y1) / 2 - w / 2))
    return math.floor(side == 'left' and x - half - gap - bob - h or x + half + gap), math.floor(cy), side
end
-- Los dibujos apuntan hacia ABAJO: en los otros lados, girados (el centro no se mueve)
local TURN = { up = 0, down = math.pi, left = -math.pi / 2, right = math.pi / 2 }
local function putMark(im, q, x, y, w, h, s, side)
    local fw, fh = w / s, h / s
    if side == 'left' or side == 'right' then w, h = h, w end
    local cx, cy = x + w / 2, y + h / 2
    for k = 1, 2 do
        local o = k == 1 and 4 or 0
        if k == 1 then love.graphics.setColor(0, 0, 0, 0.4) else love.graphics.setColor(1, 1, 1, 1) end
        if q then love.graphics.draw(im, q, cx + o, cy + o, TURN[side], s, s, fw / 2, fh / 2)
        else love.graphics.draw(im, cx + o, cy + o, TURN[side], s, s, fw / 2, fh / 2) end
    end
end
-- (bota alejándose de lo que señala: nunca se mete dentro)
local function boxMark(im, q, w, h, s, box, gap, bob, camX, camY, mem, key)
    local top, bottom = box[2] - camY, (box[3] or box[2]) - camY
    local x, y, side = BossFx.placeMark(box[1] - camX, top, bottom, box[4] or 0, w, h, gap, 4 * s, mem and mem[key])
    if mem then mem[key] = side end
    if side == 'up' then y = y + 4 * s - bob elseif side == 'down' then y = y + bob
    elseif side == 'left' then x = x + 4 * s - bob else x = x + bob end
    putMark(im, q, x, y, w, h, s, side)
end

-- La flecha dorada de cada caja de `marks` (Boss:weakMarks). Bota despacio: no es un destello. `mem` = la tabla del jefe con el lado de cada una
local ARROW_S, ARROW_GAP = 5, 26
local arrow
function BossFx.weak(marks, camX, camY, mem)
    if #marks == 0 then
        if mem then for k in pairs(mem) do if type(k) == 'number' then mem[k] = nil end end end
        return
    end
    if not arrow then
        arrow = love.graphics.newImage('assets/images/bosses/common/weak_arrow.png')
        arrow:setFilter('nearest', 'nearest')
    end
    local w, h = arrow:getDimensions()
    local bob = math.floor(math.abs(math.sin(love.timer.getTime() * 6)) * 4) * ARROW_S
    for i, m in ipairs(marks) do boxMark(arrow, nil, w * ARROW_S, h * ARROW_S, ARROW_S, m, ARROW_GAP, bob, camX, camY, mem, i) end
    love.graphics.setColor(1, 1, 1, 1)
end

-- La marca de lo que hay que USAR contra él (Boss:useMarks): azul y quieta mientras espera; dorada y botando cuando usarlo ahora sirve.
-- Con `box` señala una cosa (fuera de ella, como la flecha); sin ella cuelga de un sitio (x, y)
local USE_S, USE_GAP = 5, 14
local useImg, useQuads
function BossFx.use(marks, camX, camY, mem)
    if #marks == 0 then return end
    if not useImg then
        useImg = love.graphics.newImage('assets/images/bosses/common/use_mark-Sheet.png')
        useImg:setFilter('nearest', 'nearest')
        useQuads = {}
        for i = 1, 2 do useQuads[i] = love.graphics.newQuad((i - 1) * 13, 0, 13, 13, useImg:getDimensions()) end
    end
    local bob = math.floor(math.abs(math.sin(love.timer.getTime() * 8)) * 4) * USE_S
    local w = 13 * USE_S
    for _, m in ipairs(marks) do
        local q = useQuads[m.now and 2 or 1]
        if m.box then boxMark(useImg, q, w, w, USE_S, m.box, USE_GAP, m.now and bob or 0, camX, camY, mem, 'use' .. (m.key or ''))
        else putMark(useImg, q, math.floor(m.x - camX - w / 2), math.floor(m.y - camY) + (m.now and bob or 0), w, w, USE_S, 'up') end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- (todo esto va SIN el borde de contraste — src/fx/Edge.lua —: estrellas, dianas, zetas y enfados no son el cuerpo; van
-- ENCIMA de los personajes, menos las estrellas de detrás de la cabeza)
local Edge = require 'src/fx/Edge'
local starsRaw = BossFx.stars
for _, k in ipairs({ 'stars', 'target', 'sleepZ', 'anger', 'weak', 'use' }) do
    local f = BossFx[k]
    BossFx[k] = function(...) return Edge.over(f, ...) end
end
BossFx.stars = function(cx, cy, rx, ry, scale, alpha, part)
    local put = (part == 'back') and Edge.direct or Edge.over
    return put(starsRaw, cx, cy, rx, ry, scale, alpha, part)
end

return BossFx
