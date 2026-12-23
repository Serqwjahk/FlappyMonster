-- src/states/menu/KeysState.lua
-- TECLAS Y BOTONES (0.6.16, docs/architecture/menus.md): opciones → CONTROLES → TECLAS Y BOTONES. Una fila por acción del
-- nivel y por carril del duelo de ritmo, con su tecla y su botón del mando. Confirmar una fila (o tocarla) la pone a
-- ESPERAR: lo siguiente que se pulse, tecla o botón, es suyo; si era de otra acción, se intercambian y esa fila
-- parpadea. Esc / Start (o tocar) cancela. Se guarda al momento. Las reglas: src/core/Bindings.lua.
local BaseState  = require 'src/core/BaseState'
local Settings   = require 'src/core/Settings'
local Bindings   = require 'src/core/Bindings'
local MenuList   = require 'src/ui/menu/MenuList'
local MenuButton = require 'src/ui/menu/MenuButton'
local RichText   = require 'src/ui/RichText'
local L          = require 'src/core/Lang'

local K = BaseState:new()

local COLS = { {}, {} }                      -- lo que se elige, por columnas
for _, a in ipairs(Bindings.LEVEL) do table.insert(COLS[1], a) end
for _, a in ipairs(Bindings.BEAT) do table.insert(COLS[2], a) end
table.insert(COLS[2], 'reset'); table.insert(COLS[2], 'done')

local ROW, HEAD, PAD = 42, 34, 10
local KEY_W, BTN_W = 124, 80                 -- (las columnas de la tecla y del botón, dentro de la fila)
local ICON = 2                               -- (los iconos, ×2)
local FLASH = 1.2                            -- s que parpadea lo que ha cambiado
local GOLD, TEXT, DIM = { 1, 0.84, 0.38 }, { 0.93, 0.93, 0.97 }, { 0.6, 0.62, 0.74 }

local function isAction(id) return id ~= 'reset' and id ~= 'done' end

function K:enter()
    self.t, self.col, self.row = 0, 1, 1
    self.wait, self.refused, self.block, self.flash = nil, false, false, {}
end

function K:current() return COLS[self.col][self.row] end
function K:select(id)
    for c, list in ipairs(COLS) do for r, x in ipairs(list) do if x == id then self.col, self.row = c, r end end end
end

function K:leave()
    Sound.play('select', 0.85)
    gStateMachine:change('settings', { tab = 'controls', row = 'keys' })
end

-- Lo que tiene cada acción ahora, para ver qué ha cambiado
local function snapshot()
    local s = {}
    for _, list in ipairs({ Bindings.LEVEL, Bindings.BEAT }) do
        for _, a in ipairs(list) do
            s[a] = table.concat(Bindings.get(a, 'key'), ' ') .. '|' .. table.concat(Bindings.get(a, 'button'), ' ')
        end
    end
    return s
end
function K:change(fn)
    local before = snapshot()
    local ok = fn()
    for a, s in pairs(snapshot()) do if s ~= before[a] then self.flash[a] = FLASH end end
    if ok ~= false then Input.rebind(); Settings.save() end
    return ok
end

function K:choose()
    local id = self:current()
    if id == 'done' then return self:leave() end
    Sound.play('select', 1.15)
    if id == 'reset' then return self:change(Bindings.reset) end
    self.wait, self.refused = id, false
end
function K:cancel()
    self.wait, self.refused, self.block = nil, false, true
    Sound.play('select', 0.85)
end

-- Lo que se pulsa mientras espera (`block`: el menú no hace caso a esa misma pulsación)
function K:capture(kind, v)
    self.block = true
    if self:change(function() return Bindings.set(self.wait, kind, v) end) then
        self.wait, self.refused = nil, false
        Sound.play('select', 1.25)
    else
        self.refused = true
        Sound.play('select', 0.7)
    end
end
function K:keypressed(k, isrepeat)
    if not self.wait or isrepeat then return end
    if k == 'escape' then return self:cancel() end
    self:capture('key', k)
end
function K:gamepadpressed(b)
    if not self.wait then return end
    if b == 'start' then return self:cancel() end
    -- (los del duelo van por su posición: la opción A / B al revés no los toca)
    self:capture('button', self.wait:find('^beat_') and b or Input.captured(b))
end

function K:update(dt)
    self.t = self.t + dt
    require('src/ui/menu/MenuScene').update(dt)
    for a, t in pairs(self.flash) do self.flash[a] = t > dt and t - dt or nil end
    if self.block then self.block = false; return end
    if self.wait then return end
    if Input.pressed('back') or Input.pressed('pause') then return self:leave() end
    local d = (Input.pressed('nav_down') and 1 or 0) - (Input.pressed('nav_up') and 1 or 0)
    if d ~= 0 then self.row = (self.row - 1 + d) % #COLS[self.col] + 1; Sound.play('select') end
    if Input.pressed('nav_left') or Input.pressed('nav_right') then
        self.col = 3 - self.col
        self.row = math.min(self.row, #COLS[self.col])
        Sound.play('select')
    end
    if Input.pressed('confirm') or Input.pressed('flap') then self:choose() end
end

-- ── Colocación (una para dibujar y tocar, con el ancho de ahora) ──────────────
function K:layout()
    local w = math.min(WINDOW_W - 48, 1120)
    local x = math.floor((WINDOW_W - w) / 2)
    local y = MenuList.headerBottom(L('binds.title'), 5) + 12
    local lw = math.floor((w - 12) * 0.555)
    local h = HEAD + #COLS[1] * ROW + PAD
    local P = { rows = {}, left = { x = x, y = y, w = lw, h = h, title = 'binds.level' },
                right = { x = x + lw + 12, y = y, w = w - lw - 12, h = HEAD + #Bindings.BEAT * ROW + PAD, title = 'binds.duel' } }
    for c, box in ipairs({ P.left, P.right }) do
        for i, id in ipairs(COLS[c]) do
            if isAction(id) then P.rows[id] = { x = box.x + PAD, y = box.y + HEAD + (i - 1) * ROW, w = box.w - 2 * PAD, h = ROW - 4 } end
        end
    end
    local R = P.right
    P.rows.done  = { x = R.x, y = y + h - 52, w = R.w, h = 52 }
    P.rows.reset = { x = R.x, y = y + h - 52 - 60, w = R.w, h = 52 }
    return P
end

-- Las teclas de una acción: iconos, o el nombre si la tecla no tiene. `draw` = false: solo el ancho
local function caps(action, kind, x, cy, draw, alpha)
    local seen, w = {}, 0
    local font = FONT_SMALL
    for _, v in ipairs(Bindings.get(action, kind)) do
        local name = Bindings.name(kind, v):sub(2, -2)
        if not seen[name] then
            seen[name] = true
            if w > 0 then w = w + 8 end
            local icons = RichText.iconsOf(kind == 'button', name)
            if icons then
                for _, im in ipairs(icons) do
                    if draw then
                        love.graphics.setColor(1, 1, 1, alpha)
                        love.graphics.draw(im, x + w, cy - math.floor(im:getHeight() * ICON / 2), 0, ICON, ICON)
                    end
                    w = w + im:getWidth() * ICON
                end
            else
                if draw then
                    love.graphics.setFont(font); love.graphics.setColor(GOLD[1], GOLD[2], GOLD[3], alpha)
                    love.graphics.print(name, x + w, cy - math.floor(font:getHeight() / 2))
                end
                w = w + font:getWidth(name)
            end
        end
    end
    return w
end

function K:footerText()
    if self.refused then return L('binds.refused') end
    if self.wait then return L('binds.press', { name = L('binds.' .. self.wait) }) end
    local id = self:current()
    return L(isAction(id) and 'binds.help' or 'binds.help_' .. id)
end

-- ¿Algo no cabe? (los arneses: anchos e idiomas) → texto o nil
function K:overflow()
    local P = self:layout()
    for id, r in pairs(P.rows) do
        local lw = FONT_MED:getWidth(L('binds.' .. id))
        if r.x < 0 or r.x + r.w > WINDOW_W then return id .. ' fuera' end
        if isAction(id) then
            if 12 + lw + 8 > r.w - KEY_W - BTN_W then return id .. ' rótulo' end
            if caps(id, 'key', 0, 0, false) > KEY_W - 8 then return id .. ' teclas' end
            if caps(id, 'button', 0, 0, false) > BTN_W then return id .. ' botones' end
        elseif lw > r.w - 40 then return id .. ' rótulo' end
    end
    local _, fy = MenuList.footerRect(L('binds.help'))
    if P.left.y + P.left.h > fy then return 'el panel pisa el pie' end
end

function K:render()
    local g = love.graphics
    require('src/ui/menu/MenuScene').draw()
    g.setColor(0, 0, 0, 0.45)
    g.rectangle('fill', 0, 0, WINDOW_W, WINDOW_H)
    MenuList.header(L('binds.title'), 'blue', nil, 1, 5)
    local P = self:layout()
    for _, box in ipairs({ P.left, P.right }) do
        MenuButton.panel(box.x, box.y, box.w, box.h, 0.96)
        g.setFont(FONT_SMALL); g.setColor(DIM[1], DIM[2], DIM[3], 1)
        local r = box.x + box.w - PAD
        g.print(L(box.title), box.x + PAD + 12, box.y + 15)
        g.print(L('binds.col_key'), r - KEY_W - BTN_W, box.y + 15)
        g.print(L('binds.col_pad'), r - BTN_W, box.y + 15)
    end
    local cur = self:current()
    for id, r in pairs(P.rows) do
        local sel = id == cur
        if isAction(id) then
            local fl = self.flash[id] and math.floor(self.flash[id] * 8) % 2 == 0
            if sel then g.setColor(0.26, 0.26, 0.42, 1) elseif fl then g.setColor(0.42, 0.36, 0.16, 1) else g.setColor(0.16, 0.16, 0.27, 0.9) end
            g.rectangle('fill', r.x, r.y, r.w, r.h)
            if sel then
                g.setColor(GOLD[1], GOLD[2], GOLD[3], 1)
                g.rectangle('fill', r.x, r.y, r.w, 3); g.rectangle('fill', r.x, r.y + r.h - 3, r.w, 3)
                g.rectangle('fill', r.x, r.y, 3, r.h); g.rectangle('fill', r.x + r.w - 3, r.y, 3, r.h)
            end
            local cy = r.y + math.floor(r.h / 2)
            g.setFont(FONT_MED)
            local c = sel and { 1, 1, 1 } or TEXT
            g.setColor(c[1], c[2], c[3], 1)
            g.print(L('binds.' .. id), r.x + 12, cy - math.floor(FONT_MED:getHeight() / 2))
            local kx = r.x + r.w - KEY_W - BTN_W
            if self.wait == id then
                if self.t % 0.7 < 0.45 then
                    g.setColor(GOLD[1], GOLD[2], GOLD[3], 1)
                    g.print('...', kx, cy - math.floor(FONT_MED:getHeight() / 2))
                end
            else
                caps(id, 'key', kx, cy, true, 1)
                caps(id, 'button', kx + KEY_W, cy, true, 1)
            end
        else
            local txt = L('binds.' .. id)
            MenuButton.draw(txt, r.x, r.y, r.w, r.h, id == 'done' and 'yellow' or 'blue', sel,
                            { scale = MenuButton.textScale(txt, r.w - 40, 4) })
        end
    end
    MenuList.footer(self:footerText(), nil, 1)
    g.setColor(1, 1, 1, 1)
end

-- ── Ratón y táctil ──────────────────────────────────────────────────────────
function K:touchpressed(id, x, y)
    if self.wait then self:cancel(); self.block = false; return end        -- (el dedo no es una pulsación del menú)
    for a, r in pairs(self:layout().rows) do
        if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then
            self:select(a)
            return self:choose()
        end
    end
end
function K:mousemoved(x, y)
    if self.wait then return end
    for a, r in pairs(self:layout().rows) do
        if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then self:select(a) end
    end
end

return K
