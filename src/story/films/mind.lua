-- src/story/films/mind.lua
-- AL OTRO LADO DEL CRISTAL: la película de antes de "Dentro de la mente del espejo" (el epílogo de la historia, la
-- primera vez que se entra en su nodo del cráter; el usuario, 2026-12-18: «una animación cinemática bien tuff, mejor que
-- las anteriores, con planos desde distintas perspectivas»). Sin texto. Tiempos: assets/story/films.json (`mind`); su
-- música, montada con la de la mente y la de El Monstruo (tools/music/credits_music.py mind).
-- Los PLANOS (cada escena, otra cámara): las tomas se dibujan en un lienzo y se ponen en pantalla ACERCADAS alrededor
-- de un punto (`shot`: zoom con píxeles duros, nunca giradas) y, desde dentro del espejo, DADAS LA VUELTA y pasadas por
-- la mirada del Espejo (src/fx/MirrorMind.lua: gris, aberración, viñeta).
--   crater  PLANO GENERAL. De noche, el cráter; el espejo, entero, en su pedestal. El monstruo vuelve: entra andando y
--           se para delante. La cámara se acerca despacio. Su reflejo le imita, como debe
--   close   PRIMER PLANO del monstruo y el cristal. Salta: el reflejo salta… TARDE. Vuelve a saltar: el reflejo ya NO;
--           se queda quieto y, poco a poco, se le invierten los colores — es el Reflejo —. El monstruo se acerca
--   inside  CONTRAPLANO desde DENTRO del espejo, por encima del hombro del Reflejo (enorme, de espaldas, en primer
--           término): al otro lado del cristal, la cara del monstruo… y el Espejo se la TAPA con sus cuadros negros.
--           El Reflejo se ríe
--   crack   fuera otra vez, PLANO BAJO y con temblor: el cristal se RAJA (tres golpes, al compás de El Monstruo), el
--           monstruo retrocede; dentro, el Reflejo se ríe
--   dive    la cámara se lanza CONTRA el cristal: atraviesa la grieta, todo se deshace en estática… y empieza el nivel
--           (que entra con su propia estática: src/states/adventure/MirrorIntro.lua)
local Stage = require 'src/story/Stage'
local K = require 'src/story/films/common'
local MirrorMind = require 'src/fx/MirrorMind'
local MirrorMarks = require 'src/fx/MirrorMarks'

local lerp, smooth, easeIn = K.lerp, K.smooth, K.easeIn
local F = {}

local X0, XS, XL = 120, 560, 640           -- el monstruo: de dónde entra, dónde se para, hasta dónde se acerca
local function crater() return Stage.set('crater') end
local function glass() return Stage.glassCenter(K.MX, K.MF) end

-- ── La toma: el decorado en un lienzo, puesto acercado (zoom) alrededor de (fx, fy) de la pantalla ─────────────
local shotCv
local function shot(draw, zoom, fx, fy, o)
    o = o or {}
    if not shotCv or shotCv:getWidth() ~= WINDOW_W or shotCv:getHeight() ~= WINDOW_H then
        shotCv = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
        shotCv:setFilter('nearest', 'nearest')
    end
    local prev = love.graphics.getCanvas()
    love.graphics.push('all')
    love.graphics.setCanvas(shotCv)
    love.graphics.clear(0, 0, 0, 1)
    love.graphics.origin()
    draw()
    love.graphics.pop()
    love.graphics.setCanvas(prev)
    local src = shotCv
    if o.mind then src = MirrorMind.apply(src) end                -- (la mirada del Espejo)
    local sx, sy = o.shake and (math.random() * 2 - 1) * o.shake or 0, o.shake and (math.random() * 2 - 1) * o.shake or 0
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(src, math.floor(WINDOW_W / 2 + sx), math.floor(WINDOW_H / 2 + sy), 0, zoom * (o.flip and -1 or 1), zoom,
                       fx, fy)
end

-- (de mundo — el decorado del cráter — a pantalla, con su cámara de siempre)
local function scr(x, y) return x - K.CAMX, y - K.CAMY end

-- LO DE DENTRO DEL CRISTAL: el reflejo del monstruo en (x, alto del salto), con los colores INVERTIDOS a `inv` (0..1:
-- de su reflejo a el Reflejo); `laugh` = riéndose (s desde que empezó)
local function inside(x, hop, pose, inv, laugh)
    return function(gx, gy)
        local dist = math.max(0, K.MX - x)
        local k = K.clamp(dist / 560)
        local sc = 5.2 - 2.4 * k
        local floorY = gy + 76 - 30 * k
        local rx, ry = gx - dist * 0.085, floorY - 8 * sc - hop * sc / PLAYER_SCALE
        if laugh then Stage.laugh(rx, ry, laugh, { scale = sc, facing = -1 }); return end
        local q = { frame = pose.frame, puff = pose.puff, scale = sc, facing = -1, outline = false, noLight = true }
        if inv < 1 then
            q.color, q.alpha = { 0.78, 0.9, 1 }, 0.92 * (1 - inv)
            Stage.monster(rx, ry, q)
        end
        if inv > 0 then
            q.color, q.alpha, q.invert = nil, inv, true
            Stage.monster(rx, ry, q)
        end
    end
end

-- La GRIETA del cristal (assets/images/fx/mirror/glass_crack-Sheet.png: 3 cuadros, de poco a mucho)
local crackStrip
local function drawCrack(n, gx, gy, s)
    if n <= 0 then return end
    if crackStrip == nil then
        local ok, st = pcall(require('src/fx/SpriteStrip').load, 'assets/images/fx/mirror/glass_crack-Sheet.png', 32)
        crackStrip = ok and st or false
    end
    if not crackStrip then return end
    local f = math.min(crackStrip.count, n)
    local img = crackStrip.images and crackStrip.images[f] or crackStrip.image
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, crackStrip.quads[f], math.floor(gx - 16 * s), math.floor(gy - 60), 0, s, s)
end

-- ── 1. El cráter (plano general) ────────────────────────────────────────────
F.crater = {
    events = {
        { beat = 0.5, fn = function(c) c.sfx('storyRumble', 0.6, 0.5) end },
        { cue = 'stop', fn = function(c) c.sfx('storyGlint', 0.8, 0.7) end },
    },
    draw = function(c, t)
        local stop = c.at('stop')
        local u = smooth(c.k(0, stop))
        local x = lerp(X0, XS, u)
        local pose = (t < stop) and K.pose('walk', t) or K.pose('idle')
        local gx, gy = glass()
        -- (la cámara se acerca despacio al espejo: de la escena entera a ×1,15 sobre el cristal)
        local z = lerp(1, 1.15, smooth(c.k(0, c.dur)))
        local sgx, sgy = scr(gx, gy)
        shot(function()
            Stage.drawSet(crater(), K.CAMX, K.CAMY, function()
                Stage.mirror(K.MX, K.MF, { whole = true, reflection = K.reflect(x, K.FLOOR, pose) })
                Stage.monster(x, K.FLOOR, pose)
            end, { Stage.mirrorLight(K.MX, K.MF, 0.55, 420) })
        end, z, lerp(WINDOW_W / 2, sgx, 0.35), lerp(WINDOW_H / 2, sgy, 0.25))
        MirrorMind.screenStatic(0.35 * (1 - c.k(0, c.b(2.5))))                 -- (sale de la estática del final)
    end,
}

-- ── 2. El cristal (primer plano): el reflejo llega TARDE… y luego ya no ─────
local HOP_H, HOP_T = 120, 0.55
local function hopAt(t, t0)
    local u = (t - t0) / HOP_T
    if u <= 0 or u >= 1 then return 0, K.pose('idle') end
    return HOP_H * 4 * u * (1 - u), K.pose(u < 0.5 and 'rise' or 'fall', t)
end

F.close = {
    events = {
        { cue = 'hop', fn = function(c) c.sfx('jump') end },
        { cue = 'late', fn = function(c) c.sfx('jump', 0.8, 0.6) end },
        { cue = 'hop2', fn = function(c) c.sfx('jump') end },
        { cue = 'still', fn = function(c) c.sfx('mirrorSkip', 0.7) end },
        { cue = 'turn', fn = function(c) c.sfx('mirrorAppear', 0.8); c.sfx('storyLaughFar', 0.8, 0.5) end },
    },
    draw = function(c, t)
        local hop, late, hop2, lean, turn = c.at('hop'), c.at('late'), c.at('hop2'), c.at('lean'), c.at('turn')
        local x = lerp(XS, XL, smooth(c.k(lean, lean + c.b(2))))
        local h, pose = hopAt(t, hop)
        if h == 0 then h, pose = hopAt(t, hop2) end
        -- el reflejo: el primer salto, tarde; el segundo, no lo da
        local rh, rpose = hopAt(t, late)
        local inv = smooth(c.k(c.at('still'), turn))
        local gx, gy = glass()
        local sgx, sgy = scr(gx, gy)
        local smx = scr(x, 0)
        shot(function()
            Stage.drawSet(crater(), K.CAMX, K.CAMY, function()
                Stage.mirror(K.MX, K.MF, { whole = true, reflection = inside(x, rh, rpose, inv) })
                Stage.monster(x, K.FLOOR - h, pose)
            end, { Stage.mirrorLight(K.MX, K.MF, 0.5 + 0.3 * inv, 380) })
        end, lerp(2.0, 2.25, smooth(c.k(0, c.dur))), (smx + sgx) / 2, (sgy + K.FLOOR - K.CAMY) / 2 + 10)
        if t >= turn then Stage.flash(0.35 * (1 - (t - turn) / 0.25), 0.8, 0.9, 1) end
    end,
}

-- ── 3. Desde dentro (contraplano por encima del hombro del Reflejo) ─────────
F.inside = {
    events = {
        { beat = 0.2, fn = function(c) c.sfx('mirrorWarp', 0.6, 0.6) end },
        { cue = 'boxes', fn = function(c) c.sfx('mirrorFake', 0.7) end },
        { cue = 'laugh', fn = function(c) c.sfx('mirrorLaugh', 0.85) end },
        { beat = 12.4, fn = function(c) c.sfx('mirrorLaugh', 0.8) end },
    },
    draw = function(c, t)
        local face, boxes, laugh = c.at('face'), c.at('boxes'), c.at('laugh')
        local sx, sy = scr(XL, K.FLOOR - 14)                         -- (su CARA, en el centro de la toma)
        -- EL OTRO LADO, visto A TRAVÉS del cristal (estamos dentro del espejo: su marco, enorme, alrededor de la toma; la
        -- toma va DENTRO del cristal, recortada con su forma — Stage.mirror `reflection` —; el marco lleva un fondo
        -- oscuro, así que no vale ponerlo encima): el cráter DADO LA VUELTA, muy cerca de la cara del monstruo, que se
        -- asoma, pasado por la mirada del Espejo; y la cara, TAPADA con sus cuadros negros a partir de `boxes`
        local s = 34
        local feet = math.floor(WINDOW_H / 2 + (Stage.MIRROR_H - 27.5) * s)
        Stage.mirror(WINDOW_W / 2, feet, { s = s, reflection = function()
            shot(function()
                Stage.drawSet(crater(), K.CAMX, K.CAMY, function()
                    Stage.monster(XL, K.FLOOR, K.pose('idle'))
                end, { Stage.light(XL, K.FLOOR - 70, 640, 1.0, { 1, 0.96, 0.9 }), Stage.mirrorLight(K.MX, K.MF, 1.0, 700) })
            end, lerp(3.4, 3.8, smooth(c.k(0, c.dur))), sx, sy, { flip = true, mind = true })
            if t >= boxes then
                local k = smooth(c.k(boxes, boxes + c.b(2)))
                MirrorMarks.cluster(WINDOW_W / 2, WINDOW_H / 2 + 20, 120 + 120 * k, 80 + 70 * k, 3, 8)
            end
        end })
        -- POR ENCIMA DEL HOMBRO: el Reflejo, enorme, de espaldas a nosotros mirándole (abajo a la izquierda)
        local lt = t - laugh
        local ry = math.floor(WINDOW_H * 0.97)
        if lt >= 0 then Stage.laugh(210, ry, lt, { scale = 30, facing = 1 })
        else Stage.monster(210, ry, { invert = true, scale = 30, frame = 3, facing = 1, outline = false, noLight = true }) end
        if t < face then Stage.flash(0.9 * (1 - c.k(0, face)), 1, 1, 1) end
        -- estática que va y viene
        if math.floor(t * 7) % 9 == 0 then MirrorMind.screenStatic(0.25) end
    end,
}

-- ── 4. El cristal se raja (plano bajo, con temblor) ─────────────────────────
F.crack = {
    enter = function(c) c.v.n, c.v.shake = 0, 0 end,
    events = {
        { cue = 'c1', fn = function(c) c.v.n, c.v.shake = 1, 10; c.sfx('glassHit', 0.9) end },
        { cue = 'c2', fn = function(c) c.v.n, c.v.shake = 2, 14; c.sfx('glassHit', 0.8); c.sfx('storyRumble', 0.9, 0.6) end },
        { cue = 'c3', fn = function(c) c.v.n, c.v.shake = 3, 18; c.sfx('iceBreak', 0.7); c.sfx('glassWarn', 0.8) end },
        { cue = 'grin', fn = function(c) c.sfx('mirrorLaugh', 0.95) end },
    },
    update = function(c, t, dt) c.v.shake = math.max(0, c.v.shake - dt * 40) end,
    draw = function(c, t)
        local back, grin = c.at('back'), c.at('grin')
        local x = lerp(XL, 470, smooth(c.k(back, back + c.b(2))))
        local pose = (t >= back and t < back + c.b(2)) and K.pose('walk', t) or K.pose('idle')
        local gx, gy = glass()
        local sgx, sgy = scr(gx, gy)
        local lt = (t >= grin) and (t - grin) or nil
        shot(function()
            Stage.drawSet(crater(), K.CAMX, K.CAMY, function()
                Stage.mirror(K.MX, K.MF, { whole = true, reflection = inside(XL, 0, K.pose('idle'), 1, lt) })
                Stage.monster(x, K.FLOOR, pose)
            end, { Stage.mirrorLight(K.MX, K.MF, 0.4 + 0.4 * math.abs(math.sin(t * 9)), 380) }, function()
                drawCrack(c.v.n, gx, gy, 5)
            end)
        end, 1.7, sgx - 220, sgy + 90, { shake = c.v.shake })
        if c.v.shake > 9 then Stage.flash(0.12, 1, 1, 1) end
        MirrorMind.screenStatic(0.05 + 0.1 * c.k(0, c.dur))
    end,
}

-- ── 5. Dentro (la cámara atraviesa el cristal) ──────────────────────────────
local CA0, WAVE0 = MirrorMind.CA, MirrorMind.WAVE
F.dive = {
    events = {
        { cue = 'push', fn = function(c) c.sfx('mirrorPortal', 0.8) end },
        { cue = 'through', fn = function(c) c.sfx('mirrorWarp', 0.7); c.sfx('glassHit', 0.6) end },
        { cue = 'static', fn = function(c) c.sfx('mirrorFake', 0.5) end },
    },
    draw = function(c, t)
        local push, through, st = c.at('push'), c.at('through'), c.at('static')
        local u = easeIn(c.k(push, through))
        local gx, gy = glass()
        local sgx, sgy = scr(gx, gy)
        -- (la mirada del Espejo se lo traga todo: más aberración y más onda según se acerca)
        MirrorMind.CA, MirrorMind.WAVE = CA0 + 14 * u, WAVE0 + 6 * u
        shot(function()
            Stage.drawSet(crater(), K.CAMX, K.CAMY, function()
                Stage.mirror(K.MX, K.MF, { whole = true, reflection = inside(XL, 0, K.pose('idle'), 1, t) })
                Stage.monster(470, K.FLOOR, K.pose('idle'))
            end, { Stage.mirrorLight(K.MX, K.MF, 0.8, 420) }, function()
                drawCrack(3, gx, gy, 5)
            end)
        end, lerp(1.7, 16, u), lerp(sgx - 220, sgx, smooth(c.k(push, push + c.b(4)))), lerp(sgy + 90, sgy, smooth(c.k(push, push + c.b(4)))),
        { mind = u > 0.15, shake = 2 + 6 * u })
        MirrorMind.CA, MirrorMind.WAVE = CA0, WAVE0
        if t >= through then Stage.flash(1 - c.k(through, through + c.b(1)), 1, 1, 1) end
        MirrorMind.screenStatic(math.max(0.08 * u, c.k(through, st)))
    end,
}

return F
