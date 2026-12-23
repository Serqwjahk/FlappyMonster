-- src/states/menu/RhythmCalibrateState.lua
-- CALIBRAR EL RITMO (0.6.14, docs/bosses/groovecrab.md): opciones → AUDIO → CALIBRAR EL RITMO. Suenan 20 clics seguidos
-- (tools/sounds/rhythm_calibration.py; los 4 primeros, de entrada) y se toca con cada uno: la diferencia típica es el
-- retardo del aparato (y de la mano) y se guarda en Settings.rhythmOffset. Mismo camino que el duelo: una pista en
-- `stream`, su posición como reloj (RhythmJudge.follow) y las pulsaciones por eventos (RhythmInput).
-- Se sale con Esc / Start o el botón VOLVER (los demás botones son toques); sin acabar, el ajuste no cambia.
local BaseState   = require 'src/core/BaseState'
local Settings    = require 'src/core/Settings'
local RhythmInput = require 'src/ui/RhythmInput'
local RhythmJudge = require 'src/ui/RhythmJudge'
local MenuButton  = require 'src/ui/menu/MenuButton'
local L           = require 'src/core/Lang'

local C = BaseState:new()

local FILE = 'assets/sounds/ui/rhythm_calibration.wav'
local BEAT, LEAD, TAPS, LENGTH = 0.6, 4, 16, 12.6      -- (los de la pista)
local END_WAIT = 0.6                                   -- s sin hacer caso a CONFIRMAR al acabar (el último toque no es una respuesta)

function C:enter()
    Sound.stopMusic()
    self:start()
end

function C:start()
    self:stop()
    RhythmInput.clear()
    self.taps, self.clock, self.t = {}, 0, 0
    if Settings.muted then self.phase = 'muted'; return end
    self.phase = 'play'
    self.src = love.audio.newSource(FILE, 'stream')
    self.src:setVolume(0.8)
    self.src:play()
end

function C:stop()
    if self.src then self.src:stop(); self.src = nil end
end
function C:exit() self:stop(); RhythmInput.clear() end

function C:leave()
    Sound.play('select', 0.85)
    gStateMachine:change('settings', { tab = 'audio', row = 'rhythmCalibrate' })
end

-- Con lo que se haya tocado: guarda el ajuste o dice por qué no vale
function C:finish()
    self:stop()
    self.t = 0
    local ms, why = RhythmJudge.calibrate(self.taps, BEAT)
    if ms then
        self.phase, self.ms = 'done', ms
        Settings.setRhythmOffset(ms)
    else self.phase = why end
end

function C:update(dt)
    self.t = self.t + dt
    require('src/ui/menu/MenuScene').update(dt)
    if Input.pressed('pause') then return self:leave() end
    if self.phase == 'play' then
        local on = self.src:isPlaying()
        self.clock = on and RhythmJudge.follow(self.clock, self.src:tell(), dt) or self.clock + dt
        for _, p in ipairs(RhythmInput.take()) do
            local t = self.clock - p.age - dt / 2
            if t >= (LEAD - 0.5) * BEAT and #self.taps < TAPS then self.taps[#self.taps + 1] = t end
        end
        if #self.taps >= TAPS or self.clock >= LENGTH or (not on and self.t > 1) then self:finish() end
    else
        RhythmInput.clear()
        if self.t > END_WAIT and Input.pressed('confirm') then
            if self.phase == 'done' or self.phase == 'muted' then self:leave() else self:start() end
        end
    end
end

function C:keypressed(k)
    if k == 'space' then RhythmInput.key('left') end
end

-- Lo que se dibuja y se toca (coordenadas lógicas)
function C:layout()
    local w, h = math.min(WINDOW_W - 40, 860), 340
    local P = { x = math.floor((WINDOW_W - w) / 2), y = math.floor((WINDOW_H - h) / 2), w = w, h = h }
    local bw, two = 240, self.phase ~= 'play' and self.phase ~= 'muted'
    local by = P.y + h - 68
    P.back = { x = P.x + math.floor(w / 2) + (two and 12 or -bw / 2), y = by, w = bw, h = 48 }
    if two then P.again = { x = P.x + math.floor(w / 2) - 12 - bw, y = by, w = bw, h = 48 } end
    return P
end
local function inside(r, x, y) return r and x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h end

function C:touchpressed(id, x, y)
    local P = self:layout()
    if inside(P.back, x, y) then return self:leave() end
    if inside(P.again, x, y) and self.t > END_WAIT then Sound.play('select'); return self:start() end
    if id == 'mouse' then RhythmInput.touch(id, x, y) end        -- (los dedos ya entran por game.lua)
end

function C:render()
    local g = love.graphics
    require('src/ui/menu/MenuScene').draw()
    g.setColor(0, 0, 0, 0.45)
    g.rectangle('fill', 0, 0, WINDOW_W, WINDOW_H)
    local P = self:layout()
    MenuButton.panel(P.x, P.y, P.w, P.h, 0.95)
    g.setFont(FONT_MED)
    g.setColor(1, 0.9, 0.45, 1)
    g.printf(L('calib.title'), P.x, P.y + 26, P.w, 'center')
    g.setColor(1, 1, 1, 1)
    local text = self.phase == 'play' and L('calib.tap')
        or L('calib.' .. self.phase, { ms = (self.ms and self.ms > 0 and '+' or '') .. tostring(self.ms or 0) })
    g.printf(text, P.x + 40, P.y + 76, P.w - 80, 'center')
    -- un cuadrado por toque
    if self.phase ~= 'muted' then
        local step = 40
        local x0 = math.floor(P.x + (P.w - TAPS * step) / 2) + 8
        for i = 1, TAPS do
            local hit = i <= #self.taps
            g.setColor(hit and 0.45 or 0.2, hit and 0.9 or 0.22, hit and 0.5 or 0.32, 1)
            g.rectangle('fill', x0 + (i - 1) * step, P.y + 186, 24, 24)
        end
    end
    for _, b in ipairs({ { P.again, 'calib.again' }, { P.back, 'calib.back' } }) do
        local r = b[1]
        if r then
            MenuButton.panel(r.x, r.y, r.w, r.h, 1)
            g.setColor(1, 1, 1, 1)
            g.printf(L(b[2]), r.x, r.y + math.floor((r.h - FONT_MED:getHeight()) / 2), r.w, 'center')
        end
    end
    g.setColor(1, 1, 1, 1)
end

return C
