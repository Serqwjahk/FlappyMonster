-- src/states/flappy/AdventureUnlockedState.lua
-- ¡MODO AVENTURA DESBLOQUEADO! El aviso de que la campaña Flappy ha abierto Aventura (src/flappy/Campaign.lua: una sola vez, al
-- abrirse; docs/design/flappy-final-boss-rework.md § "Adventure unlocked"): cae un regalo, tiembla y revienta; detrás está
-- el mapa del mundo de Aventura (el de verdad) bajo un candado, que se rompe; el rótulo y dos botones:
--   EMPEZAR LA AVENTURA → sus partidas (story_slots)     LUEGO → `args.back`
-- Una pulsación salta la animación; la siguiente elige.
--   gStateMachine:change('adventure_unlocked', { back = estado al que vuelve LUEGO, map = sus args, test = true: desde la prueba de películas })
-- Arte: assets/images/ui/unlock/ (tools/art/ui/make_adventure_unlocked.py).
local BaseState   = require 'src/core/BaseState'
local L           = require 'src/core/Lang'
local Campaign    = require 'src/flappy/Campaign'
local Celebration = require 'src/ui/Celebration'
local MenuButton  = require 'src/ui/menu/MenuButton'
local MenuKit     = require 'src/ui/menu/MenuKit'
local PixelFont   = require 'src/ui/PixelFont'
local Stage       = require 'src/story/Stage'
local K           = require 'src/story/films/common'

local AdventureUnlockedState = BaseState:new()
AdventureUnlockedState.holdBanner = true          -- (los avisos de logro esperan a que acabe: src/ui/AchievementBanner.lua)

-- Los tiempos (s)
local LAND, SHAKES, BURST = 0.55, { 1.0, 1.35, 1.65, 1.85, 2.0 }, 2.15       -- toca el suelo · sacudidas · revienta
local LOCK_SHAKE, LOCK_BREAK = 2.75, 3.15                                    -- el candado tiembla · se rompe
local TITLE, LINE, BUTTONS, END = 3.35, 3.9, 4.2, 4.8                         -- (de BUTTONS a END entran los botones y no se elige: guarda contra pulsar deprisa)
local S = 6
local GIFT, LOCK_W, LOCK_H = 40, 26, 32

local art
local function load()
    if art then return end
    art = {}
    for name, w in pairs({ gift = 40, lock = 26, shard = 8 }) do
        local im = love.graphics.newImage('assets/images/ui/unlock/' .. name .. '-Sheet.png')
        im:setFilter('nearest', 'nearest')
        art[name] = { img = im }
        for i = 1, im:getWidth() / w do art[name][i] = love.graphics.newQuad((i - 1) * w, 0, w, im:getHeight(), im:getDimensions()) end
    end
end

local function clamp01(x) return x < 0 and 0 or (x > 1 and 1 or x) end
local function pop(k) k = clamp01(k) - 1; return 1 + k * k * (2.6 * k + 1.6) end      -- (se pasa un poco y vuelve)

function AdventureUnlockedState:enter(args)
    args = args or {}
    load()
    self.back, self.map, self.test = args.back or 'main_menu', args.map, args.test
    self.t, self.step, self.sel, self.left = 0, 0, 1, false
    self.fx, self.bits, self.rocketT = Celebration.new(), {}, 0.6
    -- (el mapa, ya cargado: que no dé un tirón al reventar)
    local world = Stage.map()
    K.setBosses(world, K.before(K.SMALL), 0)
    Sound.stopMusic()
end
function AdventureUnlockedState:exit() Stage.reset() end
function AdventureUnlockedState:ready() return self.t >= END end

-- Los dos botones: juntos y centrados; en pantallas estrechas, uno encima del otro no hace falta (960: 440 + 220)
function AdventureUnlockedState:buttons()
    local gap, h = 28, 64
    local w1 = math.min(560, math.floor((WINDOW_W - 120 - gap) * 0.66))
    local w2 = math.min(280, WINDOW_W - 120 - gap - w1)
    local x, y = math.floor((WINDOW_W - w1 - gap - w2) / 2), WINDOW_H - h - 52
    return { { x = x, y = y, w = w1, h = h }, { x = x + w1 + gap, y = y, w = w2, h = h } }
end
function AdventureUnlockedState:_title()
    local lines, s = {}, 13
    for l in (L('unlock.title') .. '\n'):gmatch('(.-)\n') do lines[#lines + 1] = l end
    for _, l in ipairs(lines) do while s > 4 and PixelFont.width(l, s) > WINDOW_W - 120 do s = s - 1 end end
    return lines, s, 66
end
function AdventureUnlockedState:_lineRect()
    local w = math.min(WINDOW_W - 80, FONT_MED:getWidth(L('unlock.line')) + 64)
    local _, wrapped = FONT_MED:getWrap(L('unlock.line'), w - 40)
    local h = #wrapped * FONT_MED:getHeight() + 28
    return { x = math.floor((WINDOW_W - w) / 2), y = self:buttons()[1].y - h - 28, w = w, h = h }
end
-- (lo que ocupa cada cosa, para la prueba)
function AdventureUnlockedState:boxes()
    local out, b = {}, self:buttons()
    local lines, s, y = self:_title()
    for i, l in ipairs(lines) do
        local w = PixelFont.width(l, s)
        out[#out + 1] = { id = 'titulo' .. i, x = (WINDOW_W - w) / 2, y = y + (i - 1) * s * 8, w = w, h = PixelFont.height(s) }
    end
    local r = self:_lineRect()
    out[#out + 1] = { id = 'frase', x = r.x, y = r.y, w = r.w, h = r.h }
    for i, q in ipairs(b) do out[#out + 1] = { id = 'boton' .. i, x = q.x, y = q.y, w = q.w, h = q.h } end
    return out
end

-- ── Paso a paso ─────────────────────────────────────────────────────────────
function AdventureUnlockedState:_lockXY() return math.floor(WINDOW_W / 2), math.floor(WINDOW_H / 2) end
function AdventureUnlockedState:_burst()
    if not self.test then Campaign.newsSeen() end
    Sound.play('storyBlast', 1.1, 0.8)
    Sound.play('fwBlastLarge')
    Sound.playMusic('menus')
    self.fx:burst(WINDOW_W / 2, WINDOW_H * 0.6, 120, 1.5)
end
function AdventureUnlockedState:_unlock()
    Sound.play('golemShatter', 1.4, 0.7)
    Sound.play('fanfare')
    local x, y = self:_lockXY()
    for i = 1, 16 do
        local a = i / 16 * math.pi * 2 + math.random() * 0.3
        local v = 260 + math.random() * 300
        self.bits[i] = { x = x, y = y, vx = math.cos(a) * v, vy = math.sin(a) * v - 220, f = i % 3 + 1, rot = i % 4 }
    end
    self.fx:burst(x, y, 60, 3)
end
function AdventureUnlockedState:_advance()
    local n = self.step
    if n == 0 and self.t >= LAND then Sound.play('boxLand')
    elseif n >= 1 and n <= #SHAKES and self.t >= SHAKES[n] then Sound.play('boxPush', 0.9 + n * 0.12, 0.6 + n * 0.08)
    elseif n == #SHAKES + 1 and self.t >= BURST then self:_burst()
    elseif n == #SHAKES + 2 and self.t >= LOCK_SHAKE then Sound.play('doorClick'); Sound.play('clang', 1.2, 0.6)
    elseif n == #SHAKES + 3 and self.t >= LOCK_BREAK then self:_unlock()
    else return false end
    self.step = n + 1
    return true
end
function AdventureUnlockedState:_skip()
    if self.t >= BUTTONS then return end
    self.t = BUTTONS
    if self.step <= #SHAKES + 1 then self.step = #SHAKES + 1; self:_advance() end      -- (el regalo, reventado; el candado, roto)
    if self.step <= #SHAKES + 3 then self.step = #SHAKES + 3; self:_advance() end
end

function AdventureUnlockedState:update(dt)
    self.t = self.t + dt
    while self:_advance() do end
    self.fx:update(dt)
    for _, b in ipairs(self.bits) do b.vy = b.vy + 1100 * dt; b.x, b.y = b.x + b.vx * dt, b.y + b.vy * dt end
    if self.t >= LOCK_BREAK then
        self.fx:rain(dt)
        self.rocketT = self.rocketT - dt
        if self.rocketT <= 0 then self.rocketT = 1.3 + math.random(); self.fx:rocket() end
    end
    if self.left then return end
    local ok = Input.pressed('confirm') or Input.pressed('flap')
    if not self:ready() then
        if ok or Input.pressed('back') then self:_skip() end
        return
    end
    if Input.pressed('nav_left') or Input.pressed('nav_right') or Input.pressed('nav_up') or Input.pressed('nav_down') then
        self.sel = 3 - self.sel; Sound.play('select')
    end
    if Input.pressed('back') then return self:_choose(2) end
    if ok then self:_choose(self.sel) end
end

function AdventureUnlockedState:_choose(i)
    if self.left then return end
    self.left, self.sel = true, i
    Sound.play('select', 1.2)
    local Transition = require 'src/ui/menu/Transition'
    if self.test then return gStateMachine:change(self.back) end
    if i == 1 then
        Campaign.entered()
        return Transition.go('story_slots', { campaign = 'story' })
    end
    Transition.go(self.back, self.map)
end

local function hit(r, x, y) return x >= r.x - 8 and x <= r.x + r.w + 8 and y >= r.y - 8 and y <= r.y + r.h + 8 end
function AdventureUnlockedState:mousemoved(x, y)
    if not self:ready() or self.left then return end
    for i, r in ipairs(self:buttons()) do if hit(r, x, y) and self.sel ~= i then self.sel = i; Sound.play('select') end end
end
function AdventureUnlockedState:touchpressed(_, x, y)
    if self.left then return end
    if not self:ready() then return self:_skip() end
    for i, r in ipairs(self:buttons()) do if hit(r, x, y) then return self:_choose(i) end end
end

-- ── Dibujo ──────────────────────────────────────────────────────────────────
-- El regalo: cae botando, tiembla cada vez más (y se le escapa luz por la tapa) y, al reventar, la tapa sale volando
function AdventureUnlockedState:_drawGift()
    local t = self.t
    local cx, floorY = math.floor(WINDOW_W / 2), math.floor(WINDOW_H * 0.72)
    local x, y, lift = cx - GIFT * S / 2, floorY - GIFT * S, 0
    if t < LAND then y = y - math.floor((1 - (t / LAND) ^ 2) * (floorY + 60) / S) * S
    else
        local hop = t - LAND
        if hop < 0.3 then y = y - math.floor(math.sin(hop / 0.3 * math.pi) * 5) * S end
        for i, at in ipairs(SHAKES) do
            local k = t - at
            if k >= 0 and k < 0.2 then
                x = x + (math.floor(k * 40) % 2 == 0 and S or -S) * (i > 3 and 2 or 1)
                lift = math.floor(math.sin(k / 0.2 * math.pi) * (1 + i)) * S
            end
        end
    end
    love.graphics.setColor(0, 0, 0, 0.35)
    local sw = math.floor(GIFT * S * (t < LAND and 0.4 + 0.5 * t / LAND or 0.9))
    love.graphics.rectangle('fill', cx - math.floor(sw / 2), floorY - S, sw, 2 * S)
    if lift > 0 then Stage.rays(cx, y + 20 * S, t * 2, 9, 420, 0.35 + lift / S * 0.07, { 1, 0.95, 0.6 }) end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(art.gift.img, art.gift[1], x, y, 0, S, S)
    if lift > 0 then
        love.graphics.setColor(1, 0.97, 0.7, 1)
        love.graphics.rectangle('fill', x + 6 * S, y + 21 * S - lift, 28 * S, lift)
        love.graphics.setColor(1, 1, 1, 1)
    end
    love.graphics.draw(art.gift.img, art.gift[2], x, y - lift, 0, S, S)
end
function AdventureUnlockedState:_drawLid()
    local k = self.t - BURST
    if k > 1.2 then return end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(art.gift.img, art.gift[2], math.floor(WINDOW_W / 2 + 260 * k), math.floor(WINDOW_H * 0.6 - 900 * k + 700 * k * k),
        math.floor(k * 9) * math.pi / 2, S, S, GIFT / 2, GIFT / 2)
end
-- El candado sobre el mapa: sale de un bote, tiembla y se parte (el grillete salta, el cuerpo cae)
function AdventureUnlockedState:_drawLock()
    local t = self.t
    local cx, cy = self:_lockXY()
    if t < LOCK_BREAK then
        local s = math.max(1, math.floor(S * pop((t - BURST - 0.1) / 0.35) + 0.5))
        if t < BURST + 0.1 then return end
        if t >= LOCK_SHAKE then cx = cx + (math.floor(t * 40) % 2 == 0 and 6 or -6) end
        love.graphics.setColor(1, 1, 1, 1)
        for i = 2, 1, -1 do love.graphics.draw(art.lock.img, art.lock[i], cx, cy, 0, s, s, LOCK_W / 2, LOCK_H / 2) end
        return
    end
    local k = t - LOCK_BREAK
    if k > 1.5 then return end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(art.lock.img, art.lock[2], math.floor(cx + 170 * k), math.floor(cy - 620 * k + 800 * k * k), math.floor(k * 10) * math.pi / 2, S, S, LOCK_W / 2, 10)
    love.graphics.draw(art.lock.img, art.lock[1], math.floor(cx - 60 * k), math.floor(cy - 160 * k + 900 * k * k), -math.floor(k * 5) * math.pi / 2, S, S, LOCK_W / 2, 22)
    for _, b in ipairs(self.bits) do
        love.graphics.draw(art.shard.img, art.shard[b.f], math.floor(b.x), math.floor(b.y), (b.rot + math.floor(k * 12)) % 4 * math.pi / 2, S / 2, S / 2, 4, 4)
    end
end

function AdventureUnlockedState:render()
    local t = self.t
    if t < BURST then
        MenuKit.checker()
        self:_drawGift()
        return
    end
    -- el mundo de Aventura: el mapa de verdad, a oscuras hasta que se rompe el candado
    local world = Stage.map()
    world.t = t
    local x, y, z = K.far()
    world:filmDraw(x, y, z, { extra = function(ox, oy)
        love.graphics.push(); love.graphics.translate(-ox, -oy)
        K.drawExtras(world, K.before(K.SMALL))
        love.graphics.pop()
    end })
    local lit = clamp01((t - LOCK_BREAK) / 0.4)
    love.graphics.setColor(0.03, 0.04, 0.12, 0.62 - 0.4 * lit)
    love.graphics.rectangle('fill', 0, 0, WINDOW_W, WINDOW_H)
    love.graphics.setColor(1, 1, 1, 1)
    self.fx:drawBack()
    if lit > 0 then
        local cx, cy = self:_lockXY()
        Stage.rays(cx, cy, t, 12, 900, 0.16 * lit, { 1, 0.95, 0.7 })
        -- el monstruo, dando botes de alegría
        local hop = math.abs(math.sin((t - LOCK_BREAK) * 4.4))
        Stage.monster(cx, math.floor(cy + 20 - hop * 46), { frame = hop > 0.35 and 2 or 1, scale = math.max(1, math.floor(8 * pop((t - LOCK_BREAK) / 0.35))), noLight = true })
    end
    self:_drawLid()
    self:_drawLock()
    if t >= TITLE then
        local lines, s, ty = self:_title()
        for i, l in ipairs(lines) do
            local k = clamp01((t - TITLE - (i - 1) * 0.15) / 0.35)
            local dy = math.floor((1 - pop(k)) * -160 / 4) * 4
            if k > 0 then
                local lx, ly = math.floor((WINDOW_W - PixelFont.width(l, s)) / 2), ty + (i - 1) * s * 8 + dy
                for _, d in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 }, { 1, 1 } }) do
                    PixelFont.draw(l, lx + d[1] * 6, ly + d[2] * 6, s, 1, { 0.1, 0.09, 0.22 })
                end
                PixelFont.draw(l, lx, ly, s, 1, math.floor(t * 3) % 4 == 0 and { 1, 1, 0.75 } or { 1, 0.86, 0.3 })
            end
        end
    end
    local a = clamp01((t - LINE) / 0.3)
    if a > 0 then
        local r = self:_lineRect()
        MenuButton.panel(r.x, r.y, r.w, r.h, 0.92 * a)
        MenuKit.text(FONT_MED, L('unlock.line'), r.x + 20, r.y + 14, r.w - 40, 'center', { 0.92, 0.94, 1 }, a)
    end
    if t >= BUTTONS then
        local oy = math.floor((1 - pop((t - BUTTONS) / 0.35)) * 200 / 4) * 4
        for i, r in ipairs(self:buttons()) do
            local on = i == self.sel
            local by = r.y + oy + ((on and math.floor(t * 3) % 2 == 0) and -4 or 0)
            MenuButton.draw(L(i == 1 and 'unlock.start' or 'unlock.later'), r.x, by, r.w, r.h, i == 1 and 'green' or 'blue', on)
            if on then MenuKit.marker(r.x, by, r.w, r.h, t, 1) end
        end
    end
    self.fx:drawFront()
    Stage.flash(1 - (t - BURST) / 0.45)
    love.graphics.setColor(1, 1, 1, 1)
end

return AdventureUnlockedState
