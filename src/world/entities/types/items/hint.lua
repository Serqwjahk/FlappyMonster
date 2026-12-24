-- El CARTEL de ayuda (`hint`, 0.5.190: el nivel tutorial, docs/design/tutorial-level.md): un poste con un «?». Con el
-- jugador de este aparato a menos de `radius` casillas, encima sale un BOCADILLO con su texto: una clave de
-- assets/lang/translations.csv (`text`), en el idioma del jugador y con los botones del aparato que usa ({jump},
-- {run}, {crouch}, {grab}, {light}, {left}, {right}, {special}: Input.label; src/ui/HintBubble.lua). Solo dibujo: no choca, no se pisa, no hace daño,
-- no viaja por la red (cada cliente mira a su jugador). El bocadillo va POR ENCIMA de la oscuridad
-- (Entity:renderOverlay, que los estados dibujan después de Darkness).
-- CARTEL IMPORTANTE (prop `important`, 2026-12-18, el usuario; docs/design/signs-and-switch-order.md § 3): al pasar no
-- dice nada, solo enseña el botón de INTERACTUAR (ARRIBA) y un «!»; al pulsarlo empieza una minicinemática
-- (src/ui/Showcase.lua): la cámara va a los puntos `look` (lo que el cartel quiere que se vea), y el texto sale abajo
-- en la pantalla. La pide el estado (AdventureState / OnlineAdventureState: Hint.readable).
-- Arte: assets/images/items/hint/sign-Sheet.png (12x16 ×2: el «?» encendido y ya leído), de
-- tools/art/items/make_hint_sign.py.
local Entity = require 'src/world/entities/base/Entity'
local Bubble = require 'src/ui/HintBubble'

local Hint = Entity.extend(Entity, { debugColor = { 1, 0.85, 0.4 },
    hitbox = { outerW = 0.6, outerH = 1, innerW = 0.01, innerH = 0.01 } })

local S = GUMMY_SCALE

function Hint.sizePx() return 12 * S, 16 * S end
-- Un cartel está CLAVADO: el soplo de un Soplón (systems/Push) no lo mueve (el usuario, 2026-12-16: se los llevaba)
function Hint:canBePushed() return false end

function Hint:init() self.moving, self.flying, self.vx, self.vy, self.state = false, true, 0, 0, 'idle'; self.show = 0
    self.off = self.props.solo == true                  -- (prop `solo`: solo sale en un jugador — onSoloStart —)
end
function Hint:onSoloStart() self.off = false end
function Hint:isObstacle() return false end
function Hint:canBeStomped() return false end
function Hint:canBeKnocked() return false end
function Hint:canFreeze() return false end
function Hint:canBeEaten() return false end
function Hint:interact() return nil end
function Hint:updateCustom(dt) return true end
function Hint:netAtRest() return true end           -- (nunca cambia: no se envía)
function Hint:netRest() end

local strip
local function art()
    strip = strip or require('src/fx/SpriteStrip').load('assets/images/items/hint/sign-Sheet.png', 12)
    return strip
end

function Hint:render(camX, camY)
    if self.off and not EDITOR_VIEW then return end
    local x = math.floor(self.x - camX + 0.5)
    local y = math.floor(self.y + self.outerH / 2 - camY + 0.5)      -- (los pies del poste en el suelo)
    love.graphics.setColor(1, 1, 1, 1)
    art():draw(self.read and 2 or 1, x, y - 8 * S, 0, S, S)
end

-- Por encima de todo (y de la oscuridad): el bocadillo, si el jugador de este aparato está cerca. `viewer` = ese
-- jugador (lo pasa el estado). El bocadillo y sus botones: src/ui/HintBubble.lua (lo comparten las jaulas Flappy)
function Hint:near(pa)
    if self.off or not pa or pa.dying or pa.alive == false then return false end
    local r = (self.props.radius or 3) * TILE_PX
    return math.abs(pa.x - self.x) < r and math.abs(pa.y - self.y) < r * 1.2
end

-- El cartel importante que `pa` puede leer ahora (el más cercano), de una lista de entidades, o nil
function Hint.readable(list, pa)
    local best, bd
    for _, e in ipairs(list or {}) do
        if e.def and e.def.name == 'hint' and e.props.important and e:near(pa) then
            local d = math.abs(e.x - pa.x)
            if not bd or d < bd then best, bd = e, d end
        end
    end
    return best
end

-- La minicinemática del cartel (src/ui/Showcase.lua): sus puntos `look` (casillas) y su texto
function Hint:showcase(camX, camY)
    local pts = {}
    for _, q in ipairs(self.props.look or {}) do
        pts[#pts + 1] = { x = (q.col - 0.5) * TILE_PX, y = (q.row - 0.5) * TILE_PX, hold = self.props.lookTime }
    end
    self.read = true
    return require('src/ui/Showcase').new({ points = pts, text = self.props.text or 'tut.missing', camX = camX, camY = camY })
end

local Glyphs
function Hint:renderOverlay(camX, camY, viewer, dt)
    local near = self:near(viewer)
    if self.props.important then
        -- (importante: solo una ETIQUETA que late — el botón de interactuar grande y un «!» — encima del cartel, clara y a
        --  la vista: el usuario pidió que no se pase por alto; el texto, en la minicinemática)
        self.show = Bubble.fade(self.show, near, dt)
        if self.show <= 0 then return end
        Glyphs = Glyphs or require 'src/ui/InputGlyphs'
        local img = Glyphs.get('grab')
        local a = self.show
        local t = love.timer.getTime()
        local bob = math.floor(math.sin(t * 5) * 3 + 0.5)
        local font = Bubble.font()
        love.graphics.setFont(font)
        local bang = '!'
        local iw, ih, sc = 0, 0, 1
        if img then
            sc = math.max(1, math.floor(40 / img:getHeight()))
            iw, ih = img:getWidth() * sc, img:getHeight() * sc
        else
            local lbl = Input.label and Input.label('grab') or '^'
            iw, ih = font:getWidth(lbl), font:getHeight()
        end
        local bw = iw + font:getWidth(bang) * 2 + 24
        local bh = math.max(ih, font:getHeight() * 2) + 12
        local cx = math.floor(self.x - camX + 0.5)
        local bx = cx - math.floor(bw / 2)
        local by = math.floor(self.y - self.outerH / 2 - camY + 0.5) - 14 - bh + bob
        love.graphics.setColor(0.07, 0.07, 0.11, 0.88 * a)                  -- (rectángulo duro, como los bocadillos)
        love.graphics.rectangle('fill', bx, by, bw, bh)
        love.graphics.setColor(1, 0.85, 0.4, a)
        love.graphics.rectangle('fill', bx, by, bw, 2)
        love.graphics.rectangle('fill', cx - 4, by + bh, 8, 6)               -- (la punta, hacia el cartel)
        -- el «!» grande (doble tamaño) y el botón
        local fx = bx + 8
        love.graphics.setColor(0, 0, 0, 0.75 * a)
        love.graphics.print(bang, fx + 2, by + math.floor((bh - font:getHeight() * 2) / 2) + 2, 0, 2, 2)
        love.graphics.setColor(1, 0.85, 0.4, a)
        love.graphics.print(bang, fx, by + math.floor((bh - font:getHeight() * 2) / 2), 0, 2, 2)
        local gx = fx + font:getWidth(bang) * 2 + 8
        love.graphics.setColor(1, 1, 1, a)
        if img then love.graphics.draw(img, gx, by + math.floor((bh - ih) / 2), 0, sc, sc)
        else love.graphics.print(Input.label and Input.label('grab') or '^', gx, by + math.floor((bh - ih) / 2)) end
        love.graphics.setColor(1, 1, 1, 1)
        return
    end
    if near then self.read = true end
    self.show = Bubble.fade(self.show, near, dt)
    Bubble.draw(self, self.props.text or 'tut.missing', nil, nil, self.x - camX,
        self.y - self.outerH / 2 - camY, self.y + self.outerH / 2 - camY, self.show, near)
end

local function drawIcon(x, y, s)
    art():draw(1, x + s / 2, y + s / 2, 0, s / 16, s / 16)
end

return {
    name = 'hint', label = 'Cartel de ayuda', category = 'Objetos', class = Hint,
    description = 'Un poste con un «?»: cerca del jugador muestra un texto (una clave de translations.csv) con los '
               .. 'botones del aparato que usa ({jump}, {run}, {crouch}, {grab}, {light}).',
    defaults = { movement = 'static' },
    hide = 'all',
    props = {
        { key = 'text', kind = 'text', lang = true, label = 'Texto (clave de traducción)', group = 'Cartel', default = 'tut.missing',
          -- (`lang`: el editor de niveles lo elige y lo escribe en la hoja — src/editor/EditorTexts.lua —)
          help = 'Una fila de assets/lang/translations.csv (p. ej. tut.run); {jump}, {run}, {crouch}, {grab}, {light} = los botones' },
        { key = 'radius', kind = 'int', label = 'Se lee a (casillas)', group = 'Cartel', default = 3, min = 1, max = 10, step = 1 },
        { key = 'solo', kind = 'bool', label = 'Solo en un jugador', group = 'Cartel', default = false,
          help = 'No sale online (p. ej. habla del Crabby ladrón, que online no existe)' },
        { key = 'important', kind = 'bool', label = 'Importante (se lee con ARRIBA)', group = 'Cartel', default = false,
          help = 'Al pasar solo enseña el botón de interactuar; al pulsarlo, la cámara va a los puntos de abajo (lo que el '
              .. 'cartel quiere que se vea: la puerta cerrada, no dónde está la bomba) y el texto sale abajo en la pantalla' },
        { key = 'look', kind = 'points', label = 'La cámara enseña', group = 'Cartel', min = 1, max = 4,
          default = function(d) return { { col = (d.col or 1) + 8, row = d.row or 1 } } end,
          showIf = function(p) return p.important end },
        { key = 'lookTime', kind = 'number', label = 'Tiempo en cada punto (s)', group = 'Cartel', default = 1.8,
          min = 0.5, max = 6, step = 0.1, showIf = function(p) return p.important end },
    },
    editor = { sprite = 'assets/images/items/hint/sign-Sheet.png', frameW = 12, draw = drawIcon },
}
