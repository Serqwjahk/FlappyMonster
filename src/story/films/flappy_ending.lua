-- src/story/films/flappy_ending.lua
-- EL FINAL de la campaña Flappy (la 1ª vez que se vence al Armatoste; docs/design/flappy-prequel.md): el Monstruo Malvado
-- cayó a la cantera de la isla fortaleza. Sin texto. Tiempos: assets/story/films.json. Guion: docs/story/story.md.
--   fall      el polvo de la caída; trozos y su paraguas bajan a la mina; un último golpe allá abajo... y calma
--   free      llegan los flappies que liberó por el camino: fiesta en el aire, se van a casa y él sigue su camino
--   alive     en el fondo de la cantera, a oscuras, entre los restos: sale una garra, se encienden dos ojos... y es él. Se ríe.
--             (hasta 0.6.49 acababa con el destello del volcán, que la intro de Aventura repetía; el usuario: «un poco redundante»)
local Stage = require 'src/story/Stage'
local K = require 'src/story/films/common'
local Evil = require 'src/story/films/evil'
local Particles = require 'src/fx/Particles'
local Q = require 'src/story/films/quarry'

local lerp, smooth, easeIn, easeOut = K.lerp, K.smooth, K.easeIn, K.easeOut
local F = {}
local PIT_X, PIT_Y = 640, 640                          -- la boca de la mina, en pantalla
local AR = 'assets/images/bosses/armatoste/'

-- ── 1. La caída ─────────────────────────────────────────────────────────────
-- (los trozos: { cuadro de parts, x, cuándo cae (s), giro })
local PARTS = { { 1, 560, -0.5, 3 }, { 2, 720, -0.2, -5 }, { 3, 640, 0.15, 7 }, { 4, 690, 0.5, -4 }, { 1, 600, 0.9, 5 } }
F.fall = {
    events = {
        { beat = 0, fn = function(c) c.sfx('bossExplode', 0.8, 0.7); Particles.emit('shake_big', PIT_X, PIT_Y) end },
        { cue = 'clank', fn = function(c) c.sfx('quarryThud'); c.sfx('plateOff', 0.8, 0.6); Particles.emit('shake_small', PIT_X, PIT_Y) end },
    },
    update = function(c, t, dt) K.flapSfx(c, t, dt, 0.5, c.at('calm'), nil, 1, 0.6) end,
    draw = function(c, t)
        local sx, sy = Particles.shakeOffset()
        love.graphics.push()
        love.graphics.translate(math.floor(sx), math.floor(sy))
        K.ocean(0, 0)
        K.smoke(PIT_X, PIT_Y + 20, t, 1)
        for _, p in ipairs(PARTS) do
            local u = t - p[3]
            local y = 120 + u * 90 + 420 * u * u
            if u > 0 and y < PIT_Y + 60 then
                local im = Stage.img(AR .. 'parts.png')
                Evil.frame(AR .. 'parts.png', 16, 16, p[1], p[2], math.floor(y), math.floor(p[4] * u * 2) * math.pi / 2, 6, 6, 8, 8)
            end
        end
        -- su paraguas, abierto, baja meciéndose detrás de él
        local pu = c.k(c.b(0.5), c.dur)
        local py = lerp(150, PIT_Y + 80, pu)
        if py < PIT_Y + 40 then
            Evil.frame(AR .. 'brolly-Sheet.png', 33, 33, 6 + math.floor(t * 3) % 2, math.floor(PIT_X + 60 + math.sin(t * 2.4) * 60), math.floor(py), 0, 5, 5, 16.5, 16.5)
        end
        K.hero(430, lerp(230, 300, smooth(c.k(c.at('calm'), c.dur))), t, { facing = 1 })
        love.graphics.pop()
        Stage.drawSparks()
    end,
}

-- ── 2. Libres ───────────────────────────────────────────────────────────────
-- Tantos como liberó en esta partida (al menos 3: no se queda solo ni quien pasó de largo); en el FILM TEST, los 8
local function rescued()
    local R = require 'src/flappy/FlappyRun'
    if not (R.active and R.active() and R.data) then return Stage.FLAPPIES end
    local n = 0
    for _, lv in pairs(R.data.rescued or {}) do for _ in pairs(lv) do n = n + 1 end end
    return math.max(3, math.min(Stage.FLAPPIES, n))
end
local HX, HY = 640, 330
local function ring(i, n, t) local a = t * 1.1 + i / n * math.pi * 2; return HX + math.cos(a) * 330, HY + math.sin(a) * 120 end
F.free = {
    enter = function(c) c.shared.n = c.shared.n or rescued(); c.v.cheer = 0 end,
    events = {
        { cue = 'arrive', fn = function(c) c.sfx('oneUp', 1, 0.7) end },
        { cue = 'party', fn = function(c) c.sfx('storyRestore', 1.4, 0.5); Stage.spark(HX, HY, 26, 60, 320, { life = 0.9, s = 5 }) end },
    },
    update = function(c, t, dt)
        K.flapSfx(c, t, dt, 0.3, c.at('arrive'), c.at('leave') + c.b(3), 1.25, 0.3)
        local a, b = c.at('party'), c.at('leave')
        if t > a and t < b and math.floor((t - a) / c.b(2)) > c.v.cheer then
            c.v.cheer = c.v.cheer + 1
            Stage.spark(HX + (c.v.cheer % 2 * 2 - 1) * 220, HY - 40, 12, 30, 220, { life = 0.7, s = 4 })
        end
    end,
    draw = function(c, t)
        K.ocean(0, 0)
        K.smoke(PIT_X, PIT_Y + 20, t + 6, 1 - c.k(0, c.dur) * 0.7)
        local n = c.shared.n
        local party, leave = c.at('party'), c.at('leave')
        for i = 1, n do
            local x1, y1 = ring(i, n, t)
            local t0 = c.at('arrive') + c.b(i * 0.45)
            local u = easeOut(c.k(t0, t0 + c.b(3)))
            local x, y = lerp(-120 - i * 40, x1, u), lerp(120 + i * 50, y1, u)
            local out = math.max(0, t - leave - i * 0.13)
            x, y = x - out * out * 420 - out * 60, y - out * 50
            local face = (out > 0) and -1 or ((u < 0.95) and 1 or ((x < HX) and 1 or -1))
            -- en la fiesta, cada uno da su voltereta por turno
            local pu = c.k(party + c.b((i - 1) % 4 * 1.4), party + c.b((i - 1) % 4 * 1.4 + 1.2))
            if t < c.b(1) then x = -200 end
            K.flock(i, x, y, t, { facing = face, angle = (pu > 0 and pu < 1) and pu * math.pi * 2 or 0 })
        end
        local hu = c.k(party, party + c.b(2))
        local x, y = lerp(430, HX, smooth(c.k(0, c.at('arrive') + c.b(3)))), lerp(300, HY, smooth(c.k(0, party)))
        if hu > 0 and hu < 1 then
            Stage.monster(x, y - math.sin(hu * math.pi) * 110, { frame = 2, angle = hu * math.pi * 4 })
        elseif t > leave + c.b(3.4) then                          -- (y él, a lo suyo: hacia el horizonte)
            local u = t - leave - c.b(3.4)
            K.hero(x + u * 120 + u * u * 620, y - u * 60, t, { facing = 1, per = 0.4 })
        elseif t > leave + c.b(1) then
            K.hero(x, y, t, { facing = -1, frame = (math.floor(t * 6) % 2 == 0) and 1 or 3 })         -- (les dice adiós con los brazos)
        else K.hero(x, y, t, { facing = (t < c.at('arrive') + c.b(4)) and -1 or 1 }) end
        Stage.drawSparks()
    end,
}

-- ── 3. Sigue vivo ───────────────────────────────────────────────────────────
-- (los OJOS se encienden donde los tiene, de su tamaño; al volver la luz, está ahí mismo)
F.alive = {
    enter = function(c) c.v.set = Stage.set('cantera') end,
    events = {
        { beat = 1, fn = function(c) c.sfx('quarryThud', 1.2, 0.35) end },
        { cue = 'claw', fn = function(c)
            c.sfx('plateOff'); c.sfx('clawOpen', 0.85)
            Particles.emit('shake_small', Q.CLAW_X, Q.GROUND)
            Stage.spark(Q.CLAW_X, Q.GROUND - 20, 12, 20, 260, { life = 0.45, s = 4, vy = -120 })
        end },
        { cue = 'grab', fn = function(c) c.sfx('clawSnap', 0.85); Particles.emit('shake_small', Q.CLAW_X, Q.GROUND) end },
        { cue = 'eyes', fn = function(c) c.sfx('lampOn', 0.7) end },
        { cue = 'show', fn = function(c) c.sfx('lampOn', 1.1) end },
    },
    update = function(c, t, dt)
        local l = c.at('laugh')
        if not c.film.mute and t >= l then require('src/world/entities/base/EvilMonster').laughSounds(math.max(0, t - dt - l), t - l) end
    end,
    draw = function(c, t)
        local claw, grab, eyes, show, laugh = c.at('claw'), c.at('grab'), c.at('eyes'), c.at('show'), c.at('laugh')
        local sx, sy = Particles.shakeOffset()
        local len = (t >= claw) and (150 * K.elastic(c.k(claw, claw + c.b(1))) + math.floor(math.sin(t * 3)) * 6) or 0
        local open = (t >= grab) and ((t < grab + 0.08) and 2 or 1) or 3
        local on = t >= show
        local blink = t < eyes + c.b(0.25) or (t >= eyes + c.b(1.3) and t < eyes + c.b(1.55))
        Q.draw(c.v.set, sx, sy, {
            lights = { Stage.light(Q.CLAW_X, Q.GROUND - 90, 240, (t >= claw) and 0.6 or 0.1, { 1, 0.85, 0.7 }),
                       Stage.light(1130, Q.GROUND - 120, 220, 0.3, { 0.8, 0.86, 1 }),
                       Stage.light(Q.EVIL_X, Q.EVIL_Y, 70, (t >= eyes and not on) and 0.25 or 0, { 1, 0.6, 0.3 }),
                       Stage.light(Q.EVIL_X, Q.EVIL_Y - 30, 330, on and 0.85 or 0, { 1, 0.86, 0.66 }) },
            front = function()
                Evil.claw(Q.CLAW_X, Q.GROUND, len, open)
                if on then Evil.draw((t >= laugh) and 'laugh' or 'idle', Q.EVIL_X, Q.EVIL_Y, (t >= laugh) and t - laugh or t, { facing = -1 }) end
            end,
            glow = function() if t >= eyes and not on then Evil.eyes(Q.EVIL_X, Q.EVIL_Y, not blink) end end,
        })
    end,
}

return F
