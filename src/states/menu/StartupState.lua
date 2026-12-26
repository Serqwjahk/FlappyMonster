-- src/states/menu/StartupState.lua
-- PANTALLA DE INICIO (0.6.0, docs/design/startup-loading-0.6.md; antes: docs/architecture/startup-intro.md).
--  1. Negro → el cielo de noche; el nombre MTVEMO (letras planas) y la BARRA DE CARGA aparecen fundiéndose.
--  2. La barra se llena con trabajo de verdad (src/core/Preload.lua: módulos, shaders, animaciones, fuentes, fichas de
--     Juego Libre), a trozos de LOAD_BUDGET s por fotograma: la pantalla nunca se congela. No se salta.
--  3. Llena → la ENTRADA DEL TRAMPOLÍN (el usuario la eligió entre tres; «vistoso y chistosillo»): el monstruo cae del
--     cielo sobre la barra, que se dobla como un trampolín y lo dispara hacia arriba a través del nombre; las letras
--     salen volando como bolos por arriba y vuelven a caer a su sitio, una por nota de la melodía; el monstruo vuelve a
--     caer en la barra, la mira, la barra se parte en dos y cae; él aterriza de golpe, se levanta y celebra; un brillo
--     cruza el nombre y salen destellos → negro → título.
-- REGLAS (el usuario, 2026-12-22): nada se corta ni desaparece a la vista — todo entra y sale por fuera de la pantalla
-- ENTERA (no solo del cuadro de 320x180: en pantallas más altas o anchas se ve más cielo) — y el monstruo lleva sus
-- ojos y sus expresiones: se dibuja con su sprite de verdad (src/player/PlayerSprite.lua, sus poses con ojos).
-- Todo se compone en un lienzo de píxeles lógicos (escala ENTERA, como el resto del pixel art) y `scene(r)` describe
-- qué hay en cada instante: el dibujo y el arnés (tools/tests/startup_intro) leen lo mismo.
-- Arte: assets/startup/ (letters.png, bar.png, sparkle.png, sky.png, stars.png), tools/art/ui/make_mtvemo_logo.py --apply.
local BaseState    = require 'src/core/BaseState'
local Preload      = require 'src/core/Preload'
local PlayerSprite = require 'src/player/PlayerSprite'
local StartupState = BaseState:new()
StartupState.holdBanner = true          -- (los avisos de logro esperan: src/ui/AchievementBanner.lua)

local DIR = 'assets/startup/'
local SW, SH = 320, 180                  -- el cuadro del diseño (píxeles lógicos; ×4 en 1280x720)
-- Las letras (celdas de letters.png: la letra empieza en (1, 1) de su celda)
local LW, LH, GAP, CW, CH = 21, 27, 4, 24, 30
local X0 = math.floor((SW - (6 * LW + 5 * GAP)) / 2)
local TOP = 67
-- La barra (bar.png: arriba vacía, abajo llena)
local BW, BH = 102, 6
local BX, BY = math.floor((SW - BW) / 2), 119
local MON_X, MON_K = SW / 2, 2            -- el monstruo: en el centro, a ×2 (sus píxeles, 2 lógicos)
local FLOOR = 168                          -- donde aterriza al romperse la barra (sus pies)

-- Tiempos (s). Antes de la entrada:
StartupState.T_IN      = 0.5             -- negro → cielo
StartupState.T_NAME    = 0.5             -- el nombre y la barra aparecen
StartupState.T_MINLOAD = 0.8             -- la barra tarda al menos esto en llenarse (en un PC rápido se vería un parpadeo)
StartupState.T_FULL    = 0.2             -- llena y quieta antes de la entrada
StartupState.T_OUT     = 0.6             -- fundido a negro al final
StartupState.T_SKIP    = 0.25            -- … si se salta
StartupState.LOAD_BUDGET = 0.008         -- s de carga por fotograma
-- La ENTRADA (r = s desde que empieza):
local R = {
    FALL1 = 0.40,      -- el monstruo cae del cielo y toca la barra
    LAUNCH = 0.62,     -- la barra lo dispara
    SCATTER = 0.67,    -- atraviesa el nombre: las letras salen volando
    L0 = 1.55,         -- aterriza la primera letra (y empieza la melodía); las demás cada STEP
    STEP = 0.15,       -- (tools/sounds/startup.py STEP)
    RET = 0.30,        -- lo que tarda una letra en caer desde arriba
    FALL2 = 2.30,      -- el monstruo vuelve a caer…
    ON_BAR = 2.62,     -- … y se queda en la barra, mirándola
    SNAP = 3.00,       -- la barra se parte
    VICTORY = 3.75,    -- celebra
    SHINE = 3.90,      -- el brillo cruza el nombre (0,5 s)
    END = 4.90,        -- y se queda quieto hasta aquí
}
R.CHORD = R.L0 + 0.90                    -- (tools/sounds/startup.py CHORD_AT: el acorde; las letras dan un saltito)
local G_FALL = 900                       -- gravedad de lo que cae (px lógicos/s²)
local LAUNCH_VY = 520                    -- el monstruo disparado
local VX = { -120, -75, -30, 30, 75, 120 } -- las letras, de lado al salir volando
local VY0, G_LET = -700, 600             -- … y hacia arriba: salen por arriba en ~0,15 s y no vuelven solas a la vista
local FLOOR_LAND = R.SNAP + math.sqrt(2 * (FLOOR - BY) / G_FALL)
StartupState.R = R
StartupState.FLOOR_LAND = FLOOR_LAND

local art
local function loadArt()
    if art then return art end
    art = {}
    for _, k in ipairs({ 'letters', 'bar', 'sparkle', 'sky', 'stars' }) do
        art[k] = love.graphics.newImage(DIR .. k .. '.png')
        art[k]:setFilter('nearest', 'nearest')
    end
    art.stars:setWrap('repeat', 'repeat')
    local sw, sh = art.stars:getDimensions()
    art.starQuad = love.graphics.newQuad(0, 0, sw, sh, sw, sh)
    art.quad = love.graphics.newQuad(0, 0, 1, 1, art.letters:getDimensions())    -- (uno, reutilizado)
    art.barQuad = love.graphics.newQuad(0, 0, 1, 1, art.bar:getDimensions())
    art.spQuad = love.graphics.newQuad(0, 0, 7, 7, art.sparkle:getDimensions())
    return art
end

-- ── Encaje en la ventana ─────────────────────────────────────────────────────
-- Escala entera; el cuadro de 320x180 centrado; el lienzo cubre la ventana ENTERA (lo de fuera del cuadro también es
-- cielo: lo que sale volando no se corta en el borde del cuadro, sale por el de la pantalla)
function StartupState.fit(w, h)
    w, h = w or WINDOW_W, h or WINDOW_H
    local sc = math.max(1, math.floor(math.min(w / SW, h / SH)))
    local dox, doy = math.floor((w - SW * sc) / 2), math.floor((h - SH * sc) / 2)     -- (el cuadro, en px de ventana)
    local ox, oy = math.ceil(dox / sc), math.ceil(doy / sc)                           -- (el cuadro, en px del lienzo)
    local cx, cy = dox - ox * sc, doy - oy * sc                                       -- (el lienzo, en px de ventana: ≤ 0)
    return { sc = sc, ox = ox, oy = oy, cx = cx, cy = cy,
             cw = math.ceil((w - cx) / sc), ch = math.ceil((h - cy) / sc),
             -- (los bordes de la VENTANA en coordenadas del diseño)
             left = -dox / sc, top = -doy / sc, right = SW + (w - dox - SW * sc) / sc, bottom = SH + (h - doy - SH * sc) / sc }
end

-- ── La escena: qué hay en el instante r de la entrada (r < 0: aún cargando) ──────────────────────────────────────
-- Cada cosa: { k = 'L' letra | 'B' barra | 'M' monstruo | 'S' destello | 'shine', id, …, box = {x0, y0, x1, y1} }
local function letterItem(i, cx, cy, sx, sy)
    local hw, hh = CW * math.abs(sx) / 2, CH * math.abs(sy) / 2
    return { k = 'L', id = 'L' .. i, i = i, cx = cx, cy = cy, sx = sx, sy = sy, box = { cx - hw, cy - hh, cx + hw, cy + hh } }
end
local function slot(i) return X0 + (i - 1) * (LW + GAP) - 1 + CW / 2, TOP - 1 + CH / 2 end
local function landAt(i) return R.L0 + R.STEP * (i - 1) end

local function letterAt(i, r, fit)
    local sx0, sy0 = slot(i)
    local bottom = sy0 + CH / 2
    if r < R.SCATTER then return letterItem(i, sx0, sy0, 1, 1) end
    local L = landAt(i)
    if r < L - R.RET then                                                  -- volando: por arriba, fuera
        local e = r - R.SCATTER
        local fx = ((math.floor(e / 0.07) + i) % 2 == 0) and 1 or -1
        local fy = ((math.floor(e / 0.11) + i) % 2 == 0) and 1 or -1
        return letterItem(i, sx0 + VX[i] * e, sy0 + VY0 * e + 0.5 * G_LET * e * e, fx, fy)
    end
    if r < L then                                                          -- vuelve: cae desde encima de la pantalla
        local k = (r - (L - R.RET)) / R.RET
        local start = fit.top - CH / 2 - 2
        return letterItem(i, sx0, start + (sy0 - start) * k * k, 1, 1)
    end
    local u = r - L
    local sx, sy = 1, 1
    if u < 0.06 then sx, sy = 1.2, 0.8 elseif u < 0.12 then sx, sy = 0.9, 1.1 end
    local hop = (r >= R.CHORD and r < R.CHORD + 0.1) and 3 or 0
    return letterItem(i, sx0, bottom - CH * sy / 2 - hop, sx, sy)
end

-- (la pose del monstruo: nombre de su animación y tiempo dentro de ella)
local function monsterAt(r, fit)
    local feet, pose, t
    local above = fit.top - 2                                              -- (los pies justo encima de la pantalla)
    if r < 0 then return nil end
    if r < R.FALL1 then
        local k = r / R.FALL1
        feet, pose, t = above + (BY - above) * k * k, 'fall', r
    elseif r < R.LAUNCH then
        feet, pose, t = BY, 'act_land', r - R.FALL1
    elseif r < R.FALL2 then
        feet, pose, t = BY - LAUNCH_VY * (r - R.LAUNCH), 'jump', r
    elseif r < R.ON_BAR then
        local k = (r - R.FALL2) / (R.ON_BAR - R.FALL2)
        feet, pose, t = above + (BY - above) * k * k, 'fall', r
    elseif r < R.SNAP then
        feet, pose, t = BY, 'act_crouch_look_down', r
    elseif r < FLOOR_LAND then
        local e = r - R.SNAP
        feet, pose, t = math.min(FLOOR, BY + 0.5 * G_FALL * e * e), 'fall', r
    elseif r < R.VICTORY then
        feet, pose, t = FLOOR, 'act_land', r - FLOOR_LAND
    else
        feet, pose, t = FLOOR, 'act_victory', r - R.VICTORY
    end
    return feet, pose, t
end

-- (cuánto se dobla la barra: al caerle encima, y crujiendo con él encima la segunda vez)
local function barSag(r)
    if r >= R.FALL1 and r < R.LAUNCH then return 10 * math.sin(math.pi * (r - R.FALL1) / (R.LAUNCH - R.FALL1)) end
    if r >= R.LAUNCH and r < R.LAUNCH + 0.4 then return -3 * math.sin((r - R.LAUNCH) * 30) * (1 - (r - R.LAUNCH) / 0.4) end
    if r >= R.ON_BAR and r < R.SNAP then
        local u = r - R.ON_BAR
        return 2 + 2 * u / (R.SNAP - R.ON_BAR) + ((math.floor(u / 0.06) % 2 == 0) and 0 or 1)   -- (cruje)
    end
    return 0
end

function StartupState.scene(r, progress, fit)
    fit = fit or StartupState.fit()
    local out = {}
    for i = 1, 6 do out[#out + 1] = letterAt(i, r or 0, fit) end
    -- la barra: llenándose, doblada o rota en dos mitades que caen girando (fuera por abajo)
    if not r or r < R.SNAP then
        local sag = r and barSag(r) or 0
        out[#out + 1] = { k = 'B', id = 'bar', fill = r and 1 or (progress or 0), sag = sag,
                          box = { BX, BY + math.min(0, sag), BX + BW, BY + BH + math.max(0, sag) } }
    else
        local e = r - R.SNAP
        local dy = 0.5 * G_FALL * e * e
        for side = -1, 1, 2 do
            local px = BX + BW / 2 + side * 2 * e * 20                    -- (se separan un poco)
            local ang = side * e * 3
            out[#out + 1] = { k = 'B', id = 'bar' .. side, from = 'bar', half = side, x = px, y = BY + BH / 2 + dy, ang = ang,
                              box = { px - BW / 2, BY + dy - BW / 2, px + BW / 2, BY + dy + BW / 2 } }
        end
    end
    local feet, pose, t = monsterAt(r or -1, fit)
    if feet then
        out[#out + 1] = { k = 'M', id = 'monster', pose = pose, t = t, x = MON_X, feet = feet,
                          box = { MON_X - 9 * MON_K, feet - 18 * MON_K, MON_X + 9 * MON_K, feet } }
    end
    if r and r >= R.SHINE and r < R.SHINE + 0.5 then
        out[#out + 1] = { k = 'shine', id = 'shine', p = X0 - 20 + (r - R.SHINE) / 0.5 * (6 * LW + 5 * GAP + 40) }
    end
    if r then
        local sx0 = X0 + 6 * (LW + GAP) + 4
        for n, s in ipairs({ { sx0, TOP - 4, R.SHINE + 0.1 }, { X0 - 8, TOP + 6, R.SHINE + 0.2 }, { X0 + 60, TOP + LH + 10, R.SHINE + 0.3 } }) do
            local u = r - s[3]
            if u >= 0 and u < 0.6 then
                local size = ({ 1, 2, 3, 2, 1, 0 })[math.floor(u / 0.1) + 1]
                out[#out + 1] = { k = 'S', id = 'S' .. n, x = s[1], y = s[2], size = size }
            end
        end
    end
    return out
end

-- ── Ciclo ────────────────────────────────────────────────────────────────────
function StartupState:enter(args)
    self.after = (args and args.after) or 'title'
    self.t, self.outAt, self.outDur, self.played = 0, nil, StartupState.T_OUT, false
    self.load = Preload.new()
    self.shown = 0                                 -- (lo que enseña la barra: sigue a la carga, no más deprisa que T_MINLOAD)
    self.revealAt, self.skipAsked, self.cues = nil, false, {}
    loadArt()
end

function StartupState:exit()
    if art then for _, k in ipairs({ 'letters', 'bar', 'sparkle', 'sky', 'stars' }) do art[k]:release() end end
    if self.canvas then self.canvas:release(); self.canvas = nil end
    art = nil
end

-- r: s de la entrada (nil: aún no empieza)
function StartupState:revealT() return self.revealAt and (self.t - self.revealAt) or nil end

function StartupState:skip()
    if self.outAt then return end
    if not self.revealAt then self.skipAsked = true; return end      -- (cargando: no se salta; la entrada, sí, al acabar)
    self.outAt, self.outDur = self.t, StartupState.T_SKIP
    if self.played then Sound.stopTracked('startup') end
    self.played = true
end

-- Los sonidos de la entrada, una vez cada uno al pasar por su momento (NO escuchados: solo verificados por números)
local CUES = {
    { R.FALL1, 'trampoline' }, { R.SCATTER, 'scaleLaunch' }, { R.ON_BAR, 'boxLand' }, { R.ON_BAR + 0.15, 'iceCrack' },
    { R.SNAP, 'boxBreak' }, { FLOOR_LAND, 'landHard' },
}

function StartupState:update(dt)
    self.t = self.t + dt
    if Input.pressed('confirm') or Input.pressed('flap') or Input.pressed('back') then self:skip() end
    if not self.revealAt then
        if not self.load.done then self.load:step(StartupState.LOAD_BUDGET) end
        local cap = math.max(0, self.t) / StartupState.T_MINLOAD
        self.shown = math.min(self.load:progress(), cap)
        if self.load.done and self.shown >= 1 and self.t >= StartupState.T_IN + StartupState.T_NAME then
            self.fullAt = self.fullAt or self.t
            if self.t >= self.fullAt + StartupState.T_FULL then
                self.revealAt = self.t
                if self.skipAsked then self.outAt, self.outDur, self.played = self.t, StartupState.T_SKIP, true end
            end
        end
    else
        local r = self:revealT()
        if not self.played and r >= R.L0 then
            self.played = true
            Sound.playTracked('startup')
        end
        if not self.outAt then
            for n, c in ipairs(CUES) do
                if not self.cues[n] and r >= c[1] then self.cues[n] = true; Sound.play(c[2]) end
            end
            if r >= R.END then self.outAt = self.t end
        end
    end
    if self.outAt and self.t >= self.outAt + self.outDur then gStateMachine:change(self.after) end
end

function StartupState:touchpressed() self:skip() end

-- ── Dibujo ───────────────────────────────────────────────────────────────────
local function poseRec(name, t)
    local c = PlayerSprite.clip(name)
    if not c.seq.loop and c.seq.next and t >= c.seq.length then
        local n = PlayerSprite.clip(c.seq.next)
        return n:rec(n:at(t - c.seq.length))
    end
    return c:rec(c:at(t))
end

local function drawItem(a, it, alpha)
    local g = love.graphics
    if it.k == 'L' then
        a.quad:setViewport((it.i - 1) * CW, 0, CW, CH)
        g.setColor(1, 1, 1, alpha)
        g.draw(a.letters, a.quad, math.floor(it.cx + 0.5), math.floor(it.cy + 0.5), 0, it.sx, it.sy, CW / 2, CH / 2)
    elseif it.k == 'B' then
        g.setColor(1, 1, 1, alpha)
        if it.half then
            a.barQuad:setViewport(it.half < 0 and 0 or BW / 2, BH, BW / 2, BH)
            g.draw(a.bar, a.barQuad, math.floor(it.x + 0.5), math.floor(it.y + 0.5), it.ang, 1, 1, it.half < 0 and BW / 2 or 0, BH / 2)
        elseif it.sag ~= 0 then
            for x = 0, BW - 1 do                                       -- (doblada: columna a columna)
                local off = math.floor(it.sag * math.sin(math.pi * x / (BW - 1)) + 0.5)
                a.barQuad:setViewport(x, BH, 1, BH)
                g.draw(a.bar, a.barQuad, BX + x, BY + off)
            end
        else
            a.barQuad:setViewport(0, 0, BW, BH)
            g.draw(a.bar, a.barQuad, BX, BY)
            local w = math.floor(BW * math.max(0, math.min(1, it.fill)) + 0.5)
            if w > 0 then
                a.barQuad:setViewport(0, BH, w, BH)
                g.draw(a.bar, a.barQuad, BX, BY)
            end
        end
    elseif it.k == 'M' then
        local f = poseRec(it.pose, it.t)
        g.setColor(1, 1, 1, alpha)
        PlayerSprite.draw(f, math.floor(it.x + 0.5), math.floor(it.feet + 0.5), 0, MON_K, MON_K, f.w / 2, f.h)
    elseif it.k == 'S' then
        if it.size > 0 then
            a.spQuad:setViewport(it.size * 7, 0, 7, 7)
            g.setColor(1, 1, 1, alpha)
            g.draw(a.sparkle, a.spQuad, it.x - 3, it.y - 3)
        end
    elseif it.k == 'shine' then
        -- (en diagonal, fila a fila: la copia blanca de cada letra, solo en su franja de 4 px)
        g.setColor(1, 1, 1, alpha)
        for i = 1, 6 do
            local lx = X0 + (i - 1) * (LW + GAP)
            for row = 0, LH - 1 do
                local x = math.floor(it.p - row * 0.6 - lx)
                local x0, x1 = math.max(0, x), math.min(LW, x + 4)
                if x1 > x0 then
                    a.quad:setViewport((i - 1) * CW + 1 + x0, CH + 1 + row, x1 - x0, 1)
                    g.draw(a.letters, a.quad, lx + x0, TOP + row)
                end
            end
        end
    end
end

function StartupState:render()
    local a, t, g = loadArt(), self.t, love.graphics
    local fit = StartupState.fit()
    local sc = fit.sc
    -- el cielo (franjas estiradas a toda la pantalla) y las estrellas, repetidas
    g.setColor(1, 1, 1, 1)
    g.draw(a.sky, 0, 0, 0, WINDOW_W, WINDOW_H / SH)
    local dox, doy = fit.cx + fit.ox * sc, fit.cy + fit.oy * sc
    local tx = dox - math.ceil(dox / (SW * sc)) * SW * sc
    local ty = doy - math.ceil(doy / (SH * sc)) * SH * sc
    a.starQuad:setViewport(0, 0, math.ceil((WINDOW_W - tx) / sc), math.ceil((WINDOW_H - ty) / sc))
    g.draw(a.stars, a.starQuad, tx, ty, 0, sc, sc)
    -- la escena, en su lienzo de píxeles lógicos
    if not self.canvas or self.canvas:getWidth() ~= fit.cw or self.canvas:getHeight() ~= fit.ch then
        if self.canvas then self.canvas:release() end
        self.canvas = g.newCanvas(fit.cw, fit.ch)
        self.canvas:setFilter('nearest', 'nearest')
    end
    local nameA = math.max(0, math.min(1, (t - StartupState.T_IN) / StartupState.T_NAME))
    g.push('all')
    g.setCanvas(self.canvas)
    g.origin()
    g.clear(0, 0, 0, 0)
    g.translate(fit.ox, fit.oy)
    -- (orden: barra, letras, monstruo delante, brillo y destellos encima)
    local items = StartupState.scene(self:revealT(), self.shown, fit)
    for _, k in ipairs({ 'B', 'L', 'M', 'shine', 'S' }) do
        for _, it in ipairs(items) do if it.k == k then drawItem(a, it, nameA) end end
    end
    g.pop()
    g.setColor(1, 1, 1, 1)
    g.draw(self.canvas, fit.cx, fit.cy, 0, sc, sc)
    -- fundidos: desde negro al empezar, a negro al acabar
    local black = math.max(0, 1 - t / StartupState.T_IN)
    if self.outAt then black = math.max(black, math.min(1, (t - self.outAt) / self.outDur)) end
    if black > 0 then
        g.setColor(0, 0, 0, black)
        g.rectangle('fill', 0, 0, WINDOW_W, WINDOW_H)
    end
    g.setColor(1, 1, 1, 1)
end

return StartupState
