-- src/ui/AchievementBanner.lua
-- EL AVISO DE LOGRO (docs/gameplay/achievements.md): un cuadro negro con borde dorado que baja desde arriba, [icono] | nombre,
-- por encima de TODO (game.lua lo dibuja después de los controles táctiles). Varios a la vez: uno detrás de otro.
-- No para el juego, no usa la entrada (un toque encima llega a lo de debajo) y va en tiempo real.
--   Banner.push(row)             un logro (Achievements.onUnlock)
--   Banner.pushText(icon, text)  con otro texto (los que ya tenías: src/achievements/Credit.lua); icon = nombre del PNG
--   Banner.update(dt, hold)      hold: no sale ninguno nuevo (el estado de arriba tiene `holdBanner`: películas, el logo)
--   Banner.render()              en coordenadas lógicas
--   Banner.current() · Banner.rect() · Banner.textRect() · Banner.clear()
local L = require 'src/core/Lang'

local Banner = {}

Banner.IN, Banner.STAY, Banner.OUT = 0.25, 2.5, 0.25
Banner.MAX_DT = 0.1             -- (un tirón — cargar un nivel — no se come el aviso)
local PAD, BOX, K = 12, 80, 4   -- margen, recuadro del icono y zoom del icono (16 px)
local TEXT_X = PAD + BOX + 40   -- (icono, línea, texto)
local RIGHT = 28
local H = BOX + PAD * 2
local TOP = 10

local GOLD, BLACK = { 0.96, 0.72, 0.18 }, { 0.03, 0.03, 0.05 }
local RIM, FACE = { 0.59, 0.69, 0.92 }, { 84 / 255, 104 / 255, 164 / 255 }
local LINE, TEXT = { 0.35, 0.37, 0.47 }, { 1.00, 0.94, 0.75 }

local queue, cur, t = {}, nil, 0
local images = {}

function Banner.push(row) queue[#queue + 1] = { id = row.id, icon = row.id, key = 'ach.' .. row.id .. '.name' } end
function Banner.pushText(icon, text) queue[#queue + 1] = { icon = icon, text = text } end
function Banner.current() return cur end
function Banner.clear() queue, cur, t = {}, nil, 0 end

function Banner.icon(name)
    if images[name] == nil then
        local ok, img = pcall(love.graphics.newImage, 'assets/images/ui/achievements/' .. name .. '.png')
        images[name] = ok and img or false
    end
    return images[name]
end

function Banner.update(dt, hold)
    dt = math.min(dt, Banner.MAX_DT)
    if cur then
        t = t + dt
        if t >= Banner.IN + Banner.STAY + Banner.OUT - 1e-6 then cur = nil end
    end
    if not cur and not hold and queue[1] then
        cur, t = table.remove(queue, 1), 0
        Sound.play('achievement')
    end
end

local function text() return cur.text or L(cur.key) end

-- El sitio de ahora (con la bajada y la subida); el ancho, el del nombre (dos líneas si no cabe en la pantalla)
local function layout()
    local maxW = WINDOW_W - 32 - TEXT_X - RIGHT
    local s = text()
    local w, lines = FONT_MED:getWidth(s), { s }
    if w > maxW then w, lines = FONT_MED:getWrap(s, maxW) end
    local W = TEXT_X + w + RIGHT
    local k = math.min(t / Banner.IN, (Banner.IN + Banner.STAY + Banner.OUT - t) / Banner.OUT, 1)
    k = 1 - (1 - math.max(0, k)) ^ 2
    return math.floor((WINDOW_W - W) / 2), math.floor(TOP - (1 - k) * (H + TOP + 8)), W, w, lines
end

function Banner.rect()
    if not cur then return nil end
    local x, y, W = layout()
    return x, y, W, H
end
function Banner.textRect()
    if not cur then return nil end
    local x, _, _, w = layout()
    return x + TEXT_X, w
end

function Banner.render()
    if not cur then return end
    local g = love.graphics
    local x, y, W, w, lines = layout()
    g.setColor(GOLD); g.rectangle('fill', x - 4, y - 4, W + 8, H + 8)
    g.setColor(BLACK); g.rectangle('fill', x, y, W, H)
    g.setColor(RIM); g.rectangle('fill', x + PAD, y + PAD, BOX, BOX)
    g.setColor(FACE); g.rectangle('fill', x + PAD + 4, y + PAD + 4, BOX - 8, BOX - 8)
    local img = Banner.icon(cur.icon)
    g.setColor(1, 1, 1)
    if img then g.draw(img, x + PAD + 8, y + PAD + 8, 0, K, K) end
    g.setColor(LINE); g.rectangle('fill', x + PAD + BOX + 16, y + 16, 4, H - 32)
    local lh = FONT_MED:getHeight() + 8
    local ty = y + math.floor((H - (#lines * lh - 8)) / 2)
    g.setFont(FONT_MED)
    for i, s in ipairs(lines) do
        g.setColor(0, 0, 0); g.print(s, x + TEXT_X + 2, ty + (i - 1) * lh + 2)
        g.setColor(TEXT); g.print(s, x + TEXT_X, ty + (i - 1) * lh)
    end
    g.setColor(1, 1, 1)
end

return Banner
