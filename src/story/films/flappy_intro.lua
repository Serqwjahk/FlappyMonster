-- src/story/films/flappy_intro.lua
-- LA APERTURA de la campaña Flappy (al crear una partida; docs/design/flappy-prequel.md). Sin texto.
-- Tiempos: assets/story/films.json. Guion: docs/story/story.md. Decorado: assets/story/sets/valle.json (el Valle de verdad).
--   valley   el Valle de los Pilares: la raza juega a volar entre las columnas; entre ellos, el monstruo
--   envy     el Monstruo Malvado los mira desde un pilar roto: nació sin aleteo. Lo intenta, se cae, se enfada... y ve chatarra
--   build    a martillazos: la góndola, el cañón, la hélice; hincha el globo y despega riéndose
--   raid     cae sobre el Valle: tres redes, tres flappies a la jaula; entonces ve al monstruo... y falla
--   hunt     el monstruo huye y él lo persigue: la campaña empieza
local Stage = require 'src/story/Stage'
local K = require 'src/story/films/common'
local Evil = require 'src/story/films/evil'
local Particles = require 'src/fx/Particles'

local lerp, smooth, easeIn, easeOut = K.lerp, K.smooth, K.easeIn, K.easeOut
local F = {}
local function valley(c) c.v.set = Stage.set('valle') end
local function draw(c, camX, fn, dy) Stage.drawSet(c.v.set, camX, K.VCAMY + (dy or 0), fn) end

-- ── 1. El Valle ─────────────────────────────────────────────────────────────
-- (los que pasan: { variante, x al empezar, px/s, desvío del centro del hueco }; los que se quedan jugando: { variante, x, y })
local PASS = { { 1, -100, 270, -20 }, { 3, -420, 290, 26 }, { 6, 1900, -240, -30 }, { 8, 2350, -260, 18 }, { 2, -900, 300, 0 } }
local STAY = { { 4, 480, 250 }, { 7, 930, 330 }, { 5, 1860, 300 } }
local LOOP_X = 1376                                  -- donde el monstruo hace su pirueta (entre dos pilares)
F.valley = {
    enter = valley,
    update = function(c, t, dt)
        K.flapSfx(c, t, dt, 0.62, 0, nil, 1.25, 0.3)
        K.flapSfx(c, t, dt, 0.5, c.at('hero'), nil, 1, 0.8)
        if t >= c.at('loop') and not c.v.looped then
            c.v.looped = true
            Stage.spark(LOOP_X, 300, 10, 40, 160, { life = 0.7, s = 4 })
        end
    end,
    draw = function(c, t)
        local camX = lerp(0, 740, smooth(c.k(0, c.at('loop'))))
        local loop = c.at('loop')
        draw(c, camX, function()
            for _, p in ipairs(STAY) do K.flock(p[1], p[2] + math.sin(t * 0.9 + p[1]) * 40, p[3], t, { facing = (math.cos(t * 0.9 + p[1]) > 0) and 1 or -1 }) end
            for _, p in ipairs(PASS) do
                local x = p[2] + p[3] * t
                K.flock(p[1], x, K.valleyY(x) + p[4], t, { facing = p[3] > 0 and 1 or -1 })
            end
            if t >= c.at('hero') then
                local u = c.k(c.at('hero'), loop)
                local x = lerp(-80 + 200, LOOP_X, u)
                local y = K.valleyY(x)
                local lu = c.k(loop, loop + c.b(3))
                if lu > 0 and lu < 1 then                        -- la pirueta: una vuelta entera
                    local a = smooth(lu) * math.pi * 2
                    Stage.monster(x + math.sin(a) * 110, y - 110 + math.cos(a) * 110, { frame = 2, angle = -a })
                else K.hero(x, y, t) end
            end
        end)
    end,
}

-- ── 2. El que no puede volar ────────────────────────────────────────────────
local PERCH_X, PERCH_Y = 41.5 * 64, 384 - 48          -- el pilar roto (la columna 42)
local JUNK_X = 3260
local function junk(k)                                -- el montón de chatarra (k = cuánto queda a la vista)
    if k > 0 then love.graphics.draw(Stage.img('assets/images/story/film/junk.png'), JUNK_X, K.LFLOOR + 48, 0, 6, 6, 22, 20) end
end
F.envy = {
    enter = valley,
    events = {
        { cue = 'try1', fn = function(c) c.sfx('umbrellaClose', 1.4, 0.7) end },
        { cue = 'fall1', fn = function(c) c.sfx('step', 0.8) end },
        { cue = 'try2', fn = function(c) c.sfx('umbrellaClose', 1.2, 0.8) end },
        { cue = 'fall2', fn = function(c) c.sfx('gpImpact', 1.3, 0.5); Particles.emit('shake_small', PERCH_X, PERCH_Y) end },
        { cue = 'idea', fn = function(c) c.sfx('storyGlint'); Stage.spark(JUNK_X, K.LFLOOR - 40, 12, 50, 110, { life = 0.7, s = 4 }) end },
        { cue = 'go', fn = function(c) c.sfx('umbrellaClose', 1.5, 0.6) end },
        { beat = 14.2, fn = function(c) c.sfx('step') end },
    },
    update = function(c, t, dt)
        K.flapSfx(c, t, dt, 0.55, 0, c.at('try2'), 1.25, 0.3)
        -- patalea
        local a, i = c.at('angry'), c.at('idea')
        if t >= a and t < i - c.b(0.5) and math.floor((t - a) / c.b(0.5)) > math.floor((t - dt - a) / c.b(0.5)) then c.sfx('gpImpact', 1.5, 0.35) end
        K.steps(c, t, dt, c.b(14.2), c.dur)
    end,
    draw = function(c, t)
        local try1, fall1, try2, fall2 = c.at('try1'), c.at('fall1'), c.at('try2'), c.at('fall2')
        local angry, idea, go = c.at('angry'), c.at('idea'), c.at('go')
        local camX = lerp(2210, 2380, smooth(c.k(idea, go + c.b(1))))
        local land = go + c.b(1.2)
        local x, y, pose, o = PERCH_X, PERCH_Y, 'idle', { facing = 1 }
        if t < try1 then
            pose = (t > c.b(1.6) and t < c.b(2.6)) and 'sad' or 'idle'
        elseif t < fall1 then y, pose = PERCH_Y - math.sin(c.k(try1, fall1) * math.pi) * 74, 'flail'
        elseif t < try2 then pose = (t < fall1 + c.b(0.4)) and 'crouch' or 'sad'
        elseif t < fall2 then
            -- con todas sus ganas: sube más, patalea arriba... y cae a plomo
            local u = c.k(try2, fall2)
            y, pose = PERCH_Y - ((u < 0.7) and math.sin(u / 0.7 * math.pi / 2) * 130 or 130 * (1 - ((u - 0.7) / 0.3) ^ 2)), 'flail'
        elseif t < angry then pose = 'dizzy'
        elseif t < idea then
            local h = c.b(0.5)
            pose, y = 'angry', PERCH_Y - math.abs(math.sin((t - angry) / h * math.pi)) * 16
            o.facing = (math.floor((t - angry) / c.b(1)) % 2 == 0) and 1 or -1
        elseif t < go then pose = (t < idea + c.b(0.8)) and 'idle' or 'up'
        elseif t < land then
            local u = c.k(go, land)
            x, y, pose = lerp(PERCH_X, 2990, u), lerp(PERCH_Y, K.LFLOOR, u * u) - math.sin(u * math.pi) * 60, 'up'
        else x, y, pose = lerp(2990, 3110, c.k(land, c.dur)), K.LFLOOR, 'walk' end
        local _, sy = Particles.shakeOffset()
        draw(c, camX, function()
            junk(1)
            -- los que pasan volando por encima, tan contentos
            for i, v in ipairs({ 1, 6, 3, 8 }) do
                local fx = 2250 - i * 140 + 330 * t                  -- (ya han pasado cuando él lo intenta en serio)
                K.flock(v, fx, 190 + (i % 2) * 70, t, { facing = 1 })
            end
            Evil.draw(pose, x, y, t, o)
        end, sy)
    end,
}

-- ── 3. Chatarra y martillo ──────────────────────────────────────────────────
local SHOP_X = 3570
local SHOP_Y = K.LFLOOR + 48 - Evil.GONDOLA
local HIT = { 'hit1', 'hit2', 'hit3' }
local function lastHit(c, t)
    local n, at = 0, nil
    for i, h in ipairs(HIT) do if t >= c.at(h) then n, at = i, c.at(h) end end
    return n, at
end
local function hitFx(c, p)
    c.sfx('racketHit', p); c.sfx('logToss', p, 0.5)
    Stage.spark(SHOP_X - 70, K.LFLOOR + 10, 9, 12, 240, { life = 0.45, s = 4, g = 500 })
    Particles.emit('shake_small', SHOP_X, K.LFLOOR)
end
F.build = {
    enter = valley,
    events = {
        { cue = 'hit1', fn = function(c) hitFx(c, 0.9) end },
        { cue = 'hit2', fn = function(c) hitFx(c, 1) end },
        { cue = 'hit3', fn = function(c) hitFx(c, 1.12) end },
        { cue = 'inflate', fn = function(c) c.sfx('gustInhale') end },
        { beat = 7.1, fn = function(c) c.sfx('umbrellaClose', 1.4, 0.6) end },
        { cue = 'rise', fn = function(c) c.sfx('engineStart') end },
        { beat = 8.6, fn = function(c) c.sfx('propWhir') end },
        { beat = 9.6, fn = function(c) c.sfx('propWhir') end },
        { beat = 10.6, fn = function(c) c.sfx('propWhir') end },
    },
    update = function(c, t, dt)
        if not c.film.mute and t >= c.at('laugh') then
            require('src/world/entities/base/EvilMonster').laughSounds(math.max(0, t - dt - c.at('laugh')), t - c.at('laugh'))
        end
    end,
    draw = function(c, t)
        local n, at = lastHit(c, t)
        local infl, rise, laugh = c.at('inflate'), c.at('rise'), c.at('laugh')
        local hop0, hop1 = c.b(7.1), c.b(7.8)
        local up = easeIn(c.k(rise, c.dur)) * 330
        local y = SHOP_Y - up + ((t > rise) and math.sin(t * 5) * 4 or 0)
        local _, sy = Particles.shakeOffset()
        draw(c, 2816, function()
            junk(n < 3 and 1 or 0)
            local aboard = t >= hop1
            if n > 0 then
                Evil.copter(SHOP_X, y, t, { facing = 1, cannon = n >= 2, prop = (n >= 3) and ((t >= rise) and true or 'stop') or false,
                    balloon = c.k(infl, infl + c.b(1.4)), pose = aboard and ((t >= laugh) and 'laugh' or 'pedal') or false })
            end
            if not aboard then
                local x0 = SHOP_X - 150
                if t >= hop0 then                                  -- de un salto, a la góndola
                    local u = c.k(hop0, hop1)
                    Evil.draw('up', lerp(x0, SHOP_X - Evil.SEAT_X, u), lerp(K.LFLOOR, SHOP_Y + Evil.SEAT_Y, u) - math.sin(u * math.pi) * 110, t, { facing = 1 })
                elseif t >= infl then Evil.draw('up', x0, K.LFLOOR - math.abs(math.sin((t - infl) * 9)) * 12, t, { facing = 1 })
                else Evil.draw('hammer', x0, K.LFLOOR, t, { facing = 1, hit = at ~= nil and t < at + c.b(0.6) }) end
            end
        end, sy)
    end,
}

-- ── 4. La primera captura ───────────────────────────────────────────────────
local RX = 4160                                       -- la cámara: el tramo de pilares bajos
local MX, MY = 400, 270                               -- el Redcóptero, ya colocado (en pantalla)
local HX, HY = 1010, 250                              -- el monstruo
local PREY = { { 1, 700, 430 }, { 6, 790, 190 }, { 3, 900, 430 } }
local FLEE = { { 5, 560, 170 }, { 8, 1120, 400 }, { 2, 930, 130 } }
local MOUTH = -Evil.MOUTH_X
local NET_FLY, NET_BACK = 0.9, 2                      -- pulsos: lo que tarda la red en llegar y en volver a la máquina
F.raid = {
    enter = function(c) valley(c); c.v.caught = 0 end,
    events = {
        { beat = 0.5, fn = function(c) c.sfx('propWhir') end },
        { cue = 'enter', fn = function(c) c.sfx('miniAppear') end },
        { cue = 'net1', fn = function(c) c.sfx('netFire') end },
        { cue = 'net2', fn = function(c) c.sfx('netFire', 1.06) end },
        { cue = 'net3', fn = function(c) c.sfx('netFire', 1.12) end },
        { cue = 'aim', fn = function(c) c.sfx('cannonAim') end },
        { beat = 18.4, fn = function(c) c.sfx('netFire', 1.2) end },
        { cue = 'dodge', fn = function(c) c.sfx('jump', 1.1) end },
        { beat = 21, fn = function(c) c.sfx('pedalSqueak') end },
    },
    update = function(c, t, dt)
        for i = c.v.caught + 1, 3 do
            if t >= c.at('net' .. i) + c.b(NET_FLY) then
                c.v.caught = i
                c.sfx('netSnare')
            end
        end
        for i = 1, 3 do
            local at = c.at('net' .. i) + c.b(NET_FLY + NET_BACK)
            if t >= at and t - dt < at then c.sfx('clawSnap', 1.1) end
        end
        K.flapSfx(c, t, dt, 0.5, 0, nil, 1, 0.5)
    end,
    draw = function(c, t)
        local mx = lerp(-260, MX, easeOut(c.k(c.b(0.5), c.at('enter') + c.b(2.5))))
        local my = MY + math.sin(t * 2.2) * 10
        local look, aim, dodge = c.at('look'), c.at('aim'), c.at('dodge')
        local shot = c.b(18.4)
        local cages = {}
        for i, p in ipairs(PREY) do if t >= c.at('net' .. i) + c.b(NET_FLY + NET_BACK) then cages[#cages + 1] = p[1] end end
        draw(c, RX, function()
            love.graphics.push()
            love.graphics.translate(RX, K.VCAMY)
            local scare = c.at('net1') + c.b(1)
            for i, p in ipairs(FLEE) do                           -- los demás, a volar
                local u = math.max(0, t - scare - i * 0.12)
                K.flock(p[1], p[2] + u * u * 700, p[3] - u * 120, t, { facing = (u > 0) and 1 or -1, per = (u > 0) and 0.3 or nil })
            end
            local pose = 'pedal'
            if t >= look and t < aim then pose = 'idle' elseif t >= c.b(20) then pose = 'angry' end
            for i = 1, 3 do
                local a = c.at('net' .. i) + c.b(NET_FLY + NET_BACK)
                if t >= a and t < a + c.b(1) then pose = 'laugh' end
            end
            local glow = false
            for i = 1, 3 do local a = c.at('net' .. i); if t > a - c.b(1) and t < a then glow = math.floor(t * 12) % 2 == 0 end end
            if t >= aim and t < shot then glow = math.floor(t * 12) % 2 == 0 end
            Evil.copter(mx, my, t, { facing = 1, pose = pose, glow = glow, cages = cages })
            -- cada red: sale abriéndose, envuelve al suyo y se lo lleva a la máquina
            for i, p in ipairs(PREY) do
                local a = c.at('net' .. i)
                local b, e = a + c.b(NET_FLY), a + c.b(NET_FLY + NET_BACK)
                local u = c.k(a, b)
                if t < b then
                    K.flock(p[1], p[2], p[3], t, { facing = -1, per = (t > c.at('enter') + c.b(2)) and 0.34 or nil })
                    if t >= a then Evil.net((u < 0.3) and 1 or ((u < 0.6) and 2 or 3), lerp(mx + MOUTH, p[2], u), lerp(my + Evil.MOUTH_Y, p[3], u)) end
                elseif t < e then
                    local w = c.k(b + c.b(0.7), e)
                    local x, y = lerp(p[2], mx + 60, easeIn(w)), lerp(p[3], my + Evil.GONDOLA + 60, easeIn(w))
                    x = x + math.sin(t * 40) * 3 * (1 - w)
                    Stage.flappy(p[1], x, y, { up = math.floor(t * 10) % 2 == 0, facing = -1 })
                    Evil.net(4 + math.floor(t * 8) % 2, x, y)
                end
            end
            -- el monstruo: mira pasmado; lo ve a él; la red le pasa por debajo
            local back = smooth(c.k(look, look + c.b(1)))
            local du = c.k(dodge - c.b(0.3), dodge + c.b(1.6))
            local x, y = HX + 60 * back, HY - math.sin(du * math.pi) * 170
            if du > 0 and du < 1 then Stage.monster(x, y, { frame = 2, facing = -1, angle = du * math.pi * 2 })
            else K.hero(x, y, t, { facing = (t > c.b(22.5)) and 1 or -1, amp = 26 }) end
            if t >= shot then
                local u = (t - shot) / c.b(1.2)
                if u < 2 then Evil.net((u < 0.3) and 1 or ((u < 0.6) and 2 or 3), lerp(mx + MOUTH, HX + 60, u), lerp(my + Evil.MOUTH_Y, HY + 20, u)) end
            end
            love.graphics.pop()
        end)
    end,
}

-- ── 5. La persecución ───────────────────────────────────────────────────────
F.hunt = {
    enter = valley,
    events = {
        { beat = 0, fn = function(c) c.sfx('cannonAim', 1.2, 0.7) end },
        { cue = 'net', fn = function(c) c.sfx('netFire', 1.1) end },
        { cue = 'escape', fn = function(c) c.sfx('jump', 1.15) end },
        { cue = 'chase', fn = function(c) c.sfx('propWhir', 1.15) end },
        { beat = 8, fn = function(c) c.sfx('propWhir', 1.15) end },
        { beat = 10, fn = function(c) c.sfx('pedalSqueak') end },
        { beat = 11, fn = function(c) c.sfx('propWhir', 1.15) end },
    },
    update = function(c, t, dt) K.flapSfx(c, t, dt, 0.36, 0, nil, 1.05, 0.7) end,
    draw = function(c, t)
        local camX = RX + 300 + 340 * t
        local net, esc, chase = c.at('net'), c.at('escape'), c.at('chase')
        draw(c, camX, function()
            love.graphics.push()
            love.graphics.translate(math.floor(camX), K.VCAMY)
            local mx = lerp(210, 330, smooth(c.k(chase, c.b(10)))) + easeIn(c.k(c.b(11), c.dur)) * 700
            local my = MY + math.sin(t * 3) * 14
            Evil.copter(mx, my, t, { facing = 1, pose = (t > chase and t < c.b(8)) and 'angry' or 'pedal', glow = t < net and math.floor(t * 12) % 2 == 0, cages = { 1, 6, 3 } })
            local hx = lerp(800, 960, smooth(c.k(esc, chase))) + easeIn(c.k(c.b(9), c.b(15))) * 560
            local hy = 270 + math.sin(t * 2.1) * 70 - math.sin(c.k(net, net + c.b(2)) * math.pi) * 90
            K.hero(hx, hy, t, { per = 0.36, amp = 30 })
            if t >= net then
                local u = (t - net) / c.b(1.6)
                if u < 2 then Evil.net((u < 0.3) and 1 or ((u < 0.6) and 2 or 3), lerp(mx + MOUTH, 820, u), my + Evil.MOUTH_Y + u * 40) end
            end
            love.graphics.pop()
        end)
    end,
}

return F
