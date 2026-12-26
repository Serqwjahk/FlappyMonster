-- src/states/menu/AchievementsState.lua
-- LA PANTALLA DE LOGROS (docs/gameplay/achievements.md), desde el TROFEO del menú principal (TitleState). Sobre los cuadros
-- de la configuración: el rótulo, el total (ganados, barra y puntos), las PESTAÑAS (todos + una por sección; solo la
-- elegida lleva su nombre), dos filtros (MODO y VER) y la rejilla de FICHAS: icono, nombre, qué hay que hacer y lo que
-- lleva (`37 / 100`) o la fecha. Lo que falta, apagado; un secreto, "???"; lo ganado desde la última visita, con un punto
-- rojo hasta SALIR. Las filas salen de Catalog.LIST: una sección o un modo sin ninguna construida no tiene pestaña ni opción.
--   Teclado / mando: arriba / abajo pasa de las pestañas a MODO, a VER y a las fichas; izquierda / derecha, lo del elegido;
--   tab_prev / tab_next (Q / E, L / R) cambian de pestaña desde donde sea; atrás vuelve al menú con el trofeo elegido.
--   Ratón / táctil: tocar una pestaña, una mitad de un filtro o una ficha; arrastrar o la rueda desplaza.
-- La geometría se calcula al dibujar (WINDOW_W cambia: 960 / 1280 / 1600…): layout() y card(), las mismas para todo.
local BaseState     = require 'src/core/BaseState'
local Achievements  = require 'src/achievements/Achievements'
local Catalog       = require 'src/achievements/Catalog'
local Banner        = require 'src/ui/AchievementBanner'
local Clip          = require 'src/ui/Clip'
local CornerButtons = require 'src/ui/CornerButtons'
local L             = require 'src/core/Lang'
local MenuAnim      = require 'src/ui/menu/MenuAnim'
local MenuButton    = require 'src/ui/menu/MenuButton'
local MenuKit       = require 'src/ui/menu/MenuKit'
local PixelFont     = require 'src/ui/PixelFont'
local TextUtil      = require 'src/ui/TextUtil'

local AchievementsState = BaseState:new()

local FOCUS = { 'tabs', 'mode', 'show', 'grid' }             -- (de arriba abajo)
local MODES, SHOWS = { 'all', 'adventure', 'flappy', 'online' }, { 'all', 'unlocked', 'missing' }
local TOP, BOTTOM = 234, 48                                 -- dónde empiezan las fichas · hueco de abajo (la ayuda)
local CARD_H, GAP_X, GAP_Y, CARD_MIN_W, MAX_COLS = 98, 20, 12, 420, 3
local ICON, TEXT_X, PAD = 72, 100, 16                       -- recuadro del icono, dónde empieza el texto y margen derecho
local NAME_LH, DESC_LH, NAME_MAX, DESC_MAX = 17, 13, 2, 3   -- alto de línea y líneas del nombre y de qué hacer
local TITLE_S, TAB_S = 5, 3

local GOLD, WHITE, GREEN = { 1, 0.88, 0.4 }, { 0.92, 0.94, 1 }, { 0.6, 1, 0.6 }
local OFF_NAME, OFF_TEXT = { 0.74, 0.76, 0.88 }, { 0.63, 0.67, 0.82 }
local RIM, FACE = { 0.59, 0.69, 0.92 }, { 84 / 255, 104 / 255, 164 / 255 }        -- (el recuadro del aviso)
local OFF_RIM, OFF_FACE, OFF_ICON = { 0.22, 0.25, 0.4 }, { 0.09, 0.1, 0.18 }, { 0.36, 0.38, 0.52 }

local function inMode(row, mode)
    return mode == 'all' or row.mode == mode or (row.mode == 'both' and mode ~= 'online')
end

-- las pestañas y los modos en los que hay alguna fila
function AchievementsState:tabs()
    local has, out = {}, { 'all' }
    for _, r in ipairs(Catalog.LIST) do has[r.section] = true end
    for _, s in ipairs(Catalog.SECTIONS) do if has[s] then out[#out + 1] = s end end
    return out
end
function AchievementsState:modes()
    local out = {}
    for _, m in ipairs(MODES) do
        for _, r in ipairs(Catalog.LIST) do if inMode(r, m) then out[#out + 1] = m; break end end
    end
    return out
end

function AchievementsState:enter()
    self.t = 0
    Achievements.count('opened')
    self.anim = MenuAnim.new({ n = 5 })
    self.tab, self.mode, self.show, self.focus = 'all', 'all', 'all', 'grid'
    self:_filter()
    Sound.playMusic('menus')
end

-- (al salir por donde sea: lo nuevo ya se ha visto)
function AchievementsState:exit() Achievements.seen() end

function AchievementsState:_filter()
    self.list = {}
    for _, r in ipairs(Catalog.LIST) do
        if (self.tab == 'all' or r.section == self.tab) and inMode(r, self.mode)
            and (self.show == 'all' or (self.show == 'unlocked') == Achievements.has(r.id)) then
            self.list[#self.list + 1] = r
        end
    end
    self.sel, self.scroll, self.scrollTarget = 1, 0, 0
    if #self.list == 0 and self.focus == 'grid' then self.focus = 'show' end    -- (sin fichas: a los filtros)
end

function AchievementsState:setTab(id)
    if id == self.tab then return end
    self.tab = id
    self:_filter()
    Sound.play('select')
end

-- Pasa al siguiente (d = 1) o al anterior de una lista, dando la vuelta
local function step(list, cur, d)
    for i, v in ipairs(list) do if v == cur then return list[(i - 1 + d) % #list + 1] end end
    return list[1]
end
function AchievementsState:_stepTab(d) self:setTab(step(self:tabs(), self.tab, d)) end
function AchievementsState:_stepFilter(which, d)
    self[which] = step(which == 'mode' and self:modes() or SHOWS, self[which], d)
    self:_filter()
    Sound.play('select', d > 0 and 1.08 or 0.94)
end

-- ── Geometría ───────────────────────────────────────────────────────────────
function AchievementsState:layout()
    local cx = math.floor(WINDOW_W / 2)
    local out = { tabs = {}, cards = {} }
    local tw = PixelFont.width(L('ach.title'), TITLE_S) + 64
    out.title = { x = cx - math.floor(tw / 2), y = 12, w = tw, h = 60 }
    out.total = { x = cx - 400, y = 86, w = 800, h = 18 }
    -- (la elegida se ensancha para su nombre)
    local x, ids = 0, self:tabs()
    for i, id in ipairs(ids) do
        local w = 64
        if id == self.tab then w = w + PixelFont.width(L('ach.section.' .. id), TAB_S) + 20 end
        out.tabs[i] = { x = x, y = 116, w = w, h = 52, id = id }
        x = x + w + 10
    end
    local x0 = math.floor((WINDOW_W - (x - 10)) / 2)
    for _, r in ipairs(out.tabs) do r.x = r.x + x0 end
    local sw = 360
    out.mode = { x = cx - sw - 10, y = 180, w = sw, h = 40 }
    out.show = { x = cx + 10, y = 180, w = sw, h = 40 }
    local v = { x = 40, y = TOP, w = WINDOW_W - 80, h = WINDOW_H - TOP - BOTTOM }
    local cols = math.max(1, math.min(MAX_COLS, math.floor((v.w + GAP_X) / (CARD_MIN_W + GAP_X))))
    local cw = math.floor((v.w - GAP_X * (cols - 1)) / cols)
    for i = 1, #self.list do
        out.cards[i] = { x = v.x + (i - 1) % cols * (cw + GAP_X), y = TOP + math.floor((i - 1) / cols) * (CARD_H + GAP_Y), w = cw, h = CARD_H }
    end
    out.view, out.cols = v, cols
    out.maxScroll = math.max(0, math.ceil(#self.list / cols) * (CARD_H + GAP_Y) - GAP_Y - v.h)
    return out
end

-- Texto en `max` líneas de ancho w → líneas, y si hubo que cortarlo
local function wrap(font, text, w, max)
    local _, lines = font:getWrap(text, w)
    local cut = #lines > max
    if cut then
        lines = { unpack(lines, 1, max) }
        lines[max] = TextUtil.fit(font, lines[max] .. '...', w)
    end
    for i, l in ipairs(lines) do lines[i] = l:gsub('%s+$', '') end
    return lines, cut
end

-- Lo que dice la ficha de `row` en la caja `r`: sus líneas ({ font, text, x, y, color }), el recuadro del icono, la barra
-- de lo que lleva, y los rectángulos de todo ello (`rects`: la prueba mira que ninguno se pise)
function AchievementsState:card(row, r, owned)
    if owned == nil then owned = Achievements.has(row.id) end
    local secret = row.hidden and not owned
    local tx, tw = r.x + TEXT_X, r.w - TEXT_X - PAD
    local c = { owned = owned, icon = secret and 'hidden' or row.id, lines = {}, rects = {},
                box = { x = r.x + 14, y = r.y + 13, w = ICON, h = ICON } }
    c.rects[1] = c.box
    local function put(font, text, x, y, color)
        c.lines[#c.lines + 1] = { font = font, text = text, x = x, y = y, color = color }
        c.rects[#c.rects + 1] = { x = x, y = y, w = font:getWidth(text), h = font:getHeight() }
    end
    local names, cut1 = wrap(FONT_MED, secret and '???' or L('ach.' .. row.id .. '.name'), tw, NAME_MAX)
    local y = r.y + 11
    for _, l in ipairs(names) do put(FONT_MED, l, tx, y, owned and GOLD or OFF_NAME); y = y + NAME_LH end
    local descs, cut2 = wrap(FONT_SMALL, secret and L('ach.hidden') or L('ach.' .. row.id .. '.desc'), tw, DESC_MAX)
    y = y + (#names + #descs > 4 and 4 or 6)
    for _, l in ipairs(descs) do put(FONT_SMALL, l, tx, y, owned and WHITE or OFF_TEXT); y = y + DESC_LH end
    c.cut = cut1 or cut2
    local fy = r.y + r.h - 22
    if owned then
        local d = os.date('%d/%m/%Y', Achievements.date(row.id))
        put(FONT_SMALL, d, r.x + r.w - PAD - FONT_SMALL:getWidth(d), fy, GREEN)
    elseif row.goal and not secret then
        local n, goal = Achievements.progress(row.id)
        c.bar = { x = tx, y = fy - 2, w = tw - 116, h = 14, k = n / goal }
        c.rects[#c.rects + 1] = c.bar
        put(FONT_SMALL, n .. ' / ' .. goal, tx + tw - 104, fy, WHITE)
    end
    return c
end

-- ── El cursor ───────────────────────────────────────────────────────────────
function AchievementsState:_follow()
    local ly = self:layout()
    local r = ly.cards[self.sel]
    if not r then return end
    local top = r.y - TOP
    if top < self.scrollTarget then self.scrollTarget = top end
    if top + r.h > self.scrollTarget + ly.view.h then self.scrollTarget = top + r.h - ly.view.h end
    self.scrollTarget = math.max(0, math.min(ly.maxScroll, self.scrollTarget))
end
function AchievementsState:select(i)
    if not self.list[i] then return end
    self.focus, self.sel = 'grid', i
    self:_follow()
end
function AchievementsState:_moveFocus(d)
    local k = 1
    for i, f in ipairs(FOCUS) do if f == self.focus then k = i end end
    local to = FOCUS[k + d]
    if not to or (to == 'grid' and #self.list == 0) then return end
    self.focus = to
    if to == 'grid' then self:_follow() end
    Sound.play('select', d > 0 and 1.08 or 0.94)
end
function AchievementsState:_move(d)
    local n, cols = #self.list, self:layout().cols
    local to = self.sel + d
    -- (hacia abajo, a una última fila incompleta: a su última ficha)
    if d == cols and to > n and math.ceil(self.sel / cols) < math.ceil(n / cols) then to = n end
    if to < 1 or to > n then return end
    self.sel = to
    self:_follow()
    Sound.play('select')
end

function AchievementsState:_back()
    if self.anim:busy() then return end
    Sound.play('select', 0.85)
    self.anim:leave(function() gStateMachine:change('main_menu', { select = 'achievements' }) end, 5)
end

function AchievementsState:update(dt)
    self.t = self.t + dt
    self.anim:update(dt)
    -- (la ventana puede cambiar de tamaño con la pantalla abierta)
    self.scrollTarget = math.max(0, math.min(self:layout().maxScroll, self.scrollTarget))
    self.scroll = self.scroll + (self.scrollTarget - self.scroll) * math.min(1, dt * 12)
    if math.abs(self.scroll - self.scrollTarget) < 0.5 then self.scroll = self.scrollTarget end
    if self.anim:busy() then return end
    if Input.pressed('back') then return self:_back() end
    if Input.pressed('tab_prev') then self:_stepTab(-1) end
    if Input.pressed('tab_next') then self:_stepTab(1) end
    local side = (Input.pressed('nav_right') and 1 or 0) - (Input.pressed('nav_left') and 1 or 0)
    if self.focus == 'grid' then
        if side ~= 0 then self:_move(side) end
        local cols = self:layout().cols
        if Input.pressed('nav_up') then
            if self.sel <= cols then self:_moveFocus(-1) else self:_move(-cols) end
        elseif Input.pressed('nav_down') then self:_move(cols) end
        return
    end
    if side ~= 0 then
        if self.focus == 'tabs' then self:_stepTab(side) else self:_stepFilter(self.focus, side) end
    end
    if Input.pressed('nav_up') then self:_moveFocus(-1)
    elseif Input.pressed('nav_down') then self:_moveFocus(1)
    elseif Input.pressed('confirm') then
        if self.focus == 'tabs' then self:_moveFocus(1) else self:_stepFilter(self.focus, 1) end
    end
end

-- ── Ratón y táctil ──────────────────────────────────────────────────────────
local function inside(r, x, y) return x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h end

function AchievementsState:mousemoved(x, y) self.backHover = CornerButtons.hitBack(x, y) end

function AchievementsState:touchpressed(id, x, y)
    if self.anim:busy() then return end
    if CornerButtons.hitBack(x, y) then return self:_back() end
    local ly = self:layout()
    for _, r in ipairs(ly.tabs) do if inside(r, x, y) then self.focus = 'tabs'; return self:setTab(r.id) end end
    for _, f in ipairs({ 'mode', 'show' }) do
        if inside(ly[f], x, y) then self.focus = f; return self:_stepFilter(f, MenuKit.stepperSide(ly[f], x)) end
    end
    self.drag = { id = id, y = y, y0 = y }
end
function AchievementsState:touchmoved(id, x, y)
    local d = self.drag
    if not d or d.id ~= id then return end
    if math.abs(y - d.y0) > 12 then d.moved = true end
    if d.moved then
        self.scrollTarget = math.max(0, math.min(self:layout().maxScroll, self.scrollTarget - (y - d.y)))
        self.scroll = self.scrollTarget
    end
    d.y = y
end
function AchievementsState:touchreleased(id, x, y)
    local d = self.drag
    self.drag = nil
    if not d or d.moved then return end
    local ly = self:layout()
    if not inside(ly.view, x, y) then return end
    for i, r in ipairs(ly.cards) do
        if inside(r, x, y + self.scroll) then
            if i ~= self.sel or self.focus ~= 'grid' then Sound.play('select') end
            return self:select(i)
        end
    end
end
function AchievementsState:wheelmoved(_, dy)
    self.scrollTarget = math.max(0, math.min(self:layout().maxScroll, self.scrollTarget - dy * 80))
end

-- ── Dibujo ──────────────────────────────────────────────────────────────────
local function rect(c, a, x, y, w, h)
    love.graphics.setColor(c[1], c[2], c[3], a)
    love.graphics.rectangle('fill', x, y, w, h)
end
local function drawIcon(name, x, y, s, a, tint)
    local img = Banner.icon(name)
    if not img then return end
    local c = tint or { 1, 1, 1 }
    love.graphics.setColor(c[1], c[2], c[3], a)
    love.graphics.draw(img, x, y, 0, s, s)
    love.graphics.setColor(1, 1, 1, 1)
end

-- El punto rojo de "nuevo" (también lo pone el trofeo del menú)
function AchievementsState.dot(x, y, a)
    rect({ 0.1, 0.11, 0.17 }, a, x, y, 16, 16)
    rect({ 0.9, 0.24, 0.2 }, a, x + 2, y + 2, 12, 12)
    rect({ 1, 0.55, 0.5 }, a, x + 2, y + 2, 12, 2)
    love.graphics.setColor(1, 1, 1, 1)
end

function AchievementsState:_drawCard(row, r, sel, a)
    local bob = (sel and math.floor(self.t * 3) % 2 == 0) and -4 or 0
    r = { x = r.x, y = r.y + bob, w = r.w, h = r.h }
    local c = self:card(row, r)
    MenuKit.box(sel and 'card_sel' or c.owned and 'card' or 'well', r.x, r.y, r.w, r.h, a)
    local b = c.box
    rect(c.owned and RIM or OFF_RIM, a, b.x, b.y, b.w, b.h)
    rect(c.owned and FACE or OFF_FACE, a, b.x + 4, b.y + 4, b.w - 8, b.h - 8)
    drawIcon(c.icon, b.x + 4, b.y + 4, 4, a, not c.owned and OFF_ICON or nil)
    for _, l in ipairs(c.lines) do MenuKit.text(l.font, l.text, l.x, l.y, r.w, 'left', l.color, a) end
    if c.bar then
        rect({ 0.04, 0.05, 0.1 }, a, c.bar.x, c.bar.y, c.bar.w, c.bar.h)
        rect({ 0.36, 0.76, 0.4 }, a, c.bar.x + 2, c.bar.y + 2, math.floor((c.bar.w - 4) * c.bar.k), c.bar.h - 4)
    end
    if Achievements.isNew(row.id) then AchievementsState.dot(r.x + r.w - 10, r.y - 4, a) end
    if sel then MenuKit.marker(r.x, r.y, r.w, r.h, self.t, a) end
end

function AchievementsState:render()
    MenuKit.checker()
    local A, ly = self.anim, self:layout()
    local r = ly.title
    local _, oy, a = A:slide(1, 0, -200, 0, -200)
    MenuButton.draw(L('ach.title'), r.x, r.y + oy, r.w, r.h, 'yellow', false, { alpha = a, scale = TITLE_S })
    -- el total
    r = ly.total
    _, oy, a = A:slide(2, 0, -160, 0, -160)
    local n, pts = Achievements.sum()
    local total = Catalog.total()
    MenuKit.text(FONT_MED, n .. ' / ' .. total, r.x, r.y + oy + 1, 200, 'right', GOLD, a)
    rect({ 0.07, 0.08, 0.14 }, a, r.x + 220, r.y + oy, 360, r.h)
    local bw = math.floor(354 * (total > 0 and n / total or 0))
    rect({ 0.96, 0.72, 0.18 }, a, r.x + 223, r.y + oy + 3, bw, r.h - 6)
    rect({ 1, 0.88, 0.4 }, a, r.x + 223, r.y + oy + 3, bw, 4)
    MenuKit.text(FONT_MED, L('ach.points', { n = pts }), r.x + 600, r.y + oy + 1, 200, 'left', RIM, a)
    -- las pestañas
    for _, t in ipairs(ly.tabs) do
        local on = t.id == self.tab
        local y = t.y + oy + (on and -4 or 0)
        local lit = on and self.focus == 'tabs'
        MenuButton.draw('', t.x, y, t.w, t.h, on and 'purple' or 'blue', lit, { alpha = a })
        drawIcon('tab_' .. t.id, t.x + 16, y + 8, 2, a)
        if on then PixelFont.shadow(L('ach.section.' .. t.id), t.x + 60, y + math.floor((t.h - 8 - PixelFont.height(TAB_S)) / 2), TAB_S, a) end
        if lit then MenuKit.marker(t.x, y, t.w, t.h, self.t, a) end
    end
    -- los filtros
    _, oy, a = A:slide(3, 0, 160, 0, 160)
    for _, f in ipairs({ 'mode', 'show' }) do
        r = ly[f]
        local v = self[f]
        local value = L((v == 'all' or f == 'show') and 'ach.' .. v or 'ach.mode.' .. v)
        MenuKit.stepper(L('ach.' .. f) .. ':', value, { x = r.x, y = r.y + oy, w = r.w, h = r.h }, 'blue', self.focus == f, { alpha = a, scale = 3 })
        if self.focus == f then MenuKit.marker(r.x, r.y + oy, r.w, r.h, self.t, a) end
    end
    -- las fichas
    _, oy, a = A:slide(4, 0, 220, 0, 220)
    local v = ly.view
    Clip.push(v.x - 8, v.y - 8 + oy, v.w + 24, v.h + 10)
    local scroll = math.floor(self.scroll)
    for i, c in ipairs(ly.cards) do
        local y = c.y - scroll
        if y + c.h > v.y - 8 and y < v.y + v.h + 8 then
            self:_drawCard(self.list[i], { x = c.x, y = y + oy, w = c.w, h = c.h }, self.focus == 'grid' and i == self.sel, a)
        end
    end
    Clip.pop()
    if #self.list == 0 then
        local w = math.min(v.w, FONT_MED:getWidth(L('ach.empty')) + 64)
        local x, y = math.floor((WINDOW_W - w) / 2), v.y + 120 + oy
        MenuKit.box('window', x, y, w, 64, a)
        MenuKit.text(FONT_MED, L('ach.empty'), x, y + 24, w, 'center', WHITE, a)
    end
    if ly.maxScroll > 0 then
        local bx, k = WINDOW_W - 22, v.h / (v.h + ly.maxScroll)
        local th = math.max(28, math.floor(v.h * k))
        rect({ 0.08, 0.1, 0.18 }, 0.8 * a, bx, v.y + oy, 8, v.h)
        rect(RIM, a, bx, v.y + oy + math.floor((v.h - th) * self.scroll / ly.maxScroll), 8, th)
    end
    local grid = self.focus == 'grid'
    MenuKit.hint(L(grid and 'ach.hint' or 'settings.hint_tabs', {
        move = Input.label('nav_up') .. Input.label('nav_down') .. Input.label('nav_left') .. Input.label('nav_right'),
        change = Input.label('nav_left') .. Input.label('nav_right'),
        tabs = Input.label('tab_prev') .. Input.label('tab_next'), back = Input.label('back') }), A, 5)
    love.graphics.setColor(1, 1, 1, 1)
    CornerButtons.drawBack(self.backHover)
end

return AchievementsState
