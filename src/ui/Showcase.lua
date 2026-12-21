-- src/ui/Showcase.lua
-- LA MINICINEMÁTICA (2026-12-18, el usuario: «que la cámara se desplace para enfocar y mostrar el elemento al que hace
-- referencia el cartel»; docs/design/signs-and-switch-order.md § 3): la cámara va a uno o varios puntos, se queda un
-- momento en cada uno y vuelve al jugador; mientras, un texto (una clave de translations.csv, con los botones del aparato)
-- sale ABAJO en la pantalla, como parte del HUD, así se lee esté donde esté la cámara. Saltar o confirmar la acaba antes.
-- Solo cámara y dibujo: quién la para y qué pasa con el mundo lo decide el estado (un jugador: el mundo se para; online:
-- solo la cámara de ese jugador, que queda quieto e intocable — bit IN_READ —). La usan el CARTEL IMPORTANTE
-- (types/items/hint.lua) y lo que se ENSEÑA al pulsar su Activador (prop `reveal`, EntityTypes).
--   local sc = Showcase.new({ points = { { x = px, y = py, hold = 1.8 } }, text = 'tut.x', camX = cx, camY = cy })
--   local cx, cy = sc:update(dt, homeX, homeY)      -- la esquina de la cámara que toca (nil = ya acabó)
--   sc:draw()                                         -- el texto y las bandas (en el HUD)
local Bubble = require 'src/ui/HintBubble'

local Showcase = {}
Showcase.__index = Showcase

Showcase.TRAVEL     = 0.8      -- s de un punto a otro (suave)
Showcase.HOLD       = 1.8      -- s en cada punto (si el punto no dice otra cosa)
Showcase.SKIP_AFTER = 0.35     -- s antes de poder saltarla (que el mismo botón que la abrió no la cierre)
Showcase.BAR        = 26       -- px de las bandas negras de arriba y abajo
Showcase.TEXT_ONLY  = 2.6      -- s que dura una sin puntos (solo el texto)

local function ease(t) t = math.max(0, math.min(1, t)); return t * t * (3 - 2 * t) end

-- `o.points` = { { x, y, hold } } en px del mundo (el CENTRO de lo que se mira); `o.text` = clave de texto o nil;
-- `o.camX, o.camY` = la esquina de la cámara al empezar
function Showcase.new(o)
    local s = setmetatable({}, Showcase)
    s.points = o.points or {}
    s.text = o.text
    s.i, s.phase, s.t, s.age, s.show = 1, (#s.points > 0) and 'go' or 'text', 0, 0, 0
    s.fromX, s.fromY = o.camX or 0, o.camY or 0
    s.x, s.y = s.fromX, s.fromY
    s.done = false
    return s
end

local function corner(p) return p.x - WINDOW_W / 2, p.y - WINDOW_H / 2 end

function Showcase:skip()
    if self.phase == 'back' or self.done then return end
    self.phase, self.t, self.fromX, self.fromY = 'back', 0, self.x, self.y
end

-- Un paso: devuelve la esquina de la cámara (`homeX, homeY` = donde iría siguiendo al jugador) o nil al acabar
function Showcase:update(dt, homeX, homeY)
    if self.done then return nil end
    self.t, self.age = self.t + dt, self.age + dt
    if self.age > Showcase.SKIP_AFTER and Input and Input.pressed
       and (Input.pressed('jump') or Input.pressed('confirm')) then
        self:skip()
    end
    local ph = self.phase
    if ph == 'text' then
        self.x, self.y = homeX, homeY
        if self.t >= Showcase.TEXT_ONLY then self.phase, self.t, self.fromX, self.fromY = 'back', Showcase.TRAVEL, homeX, homeY end
    elseif ph == 'go' then
        local tx, ty = corner(self.points[self.i])
        local k = ease(self.t / Showcase.TRAVEL)
        self.x, self.y = self.fromX + (tx - self.fromX) * k, self.fromY + (ty - self.fromY) * k
        if self.t >= Showcase.TRAVEL then self.phase, self.t = 'hold', 0 end
    elseif ph == 'hold' then
        self.x, self.y = corner(self.points[self.i])
        if self.t >= (self.points[self.i].hold or Showcase.HOLD) then
            self.fromX, self.fromY, self.t = self.x, self.y, 0
            if self.i < #self.points then self.i, self.phase = self.i + 1, 'go' else self.phase = 'back' end
        end
    elseif ph == 'back' then
        local k = ease(self.t / Showcase.TRAVEL)
        self.x, self.y = self.fromX + (homeX - self.fromX) * k, self.fromY + (homeY - self.fromY) * k
        if self.t >= Showcase.TRAVEL then self.done = true; return nil end
    end
    -- (el texto aparece al empezar y se va al volver)
    local want = self.phase ~= 'back'
    self.show = math.max(0, math.min(1, self.show + (want and 1 or -1) * 4 * dt))
    return self.x, self.y
end

-- En el HUD: las bandas de cine y el texto abajo, centrado (el bocadillo de los carteles: src/ui/HintBubble.lua)
function Showcase:draw()
    local a = math.max(self.show, self.done and 0 or 0.0001)
    local bar = math.floor(Showcase.BAR * self.show + 0.5)
    if bar > 0 then
        love.graphics.setColor(0, 0, 0, 1)
        love.graphics.rectangle('fill', 0, 0, WINDOW_W, bar)
        love.graphics.rectangle('fill', 0, WINDOW_H - bar, WINDOW_W, bar)
    end
    if self.text and a > 0 then
        local y = WINDOW_H - Showcase.BAR - 10
        Bubble.draw(self, self.text, nil, nil, WINDOW_W / 2, y, y, self.show, true)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- Lo que enseña un Activador pulsado en (col, row): las entidades CONECTADAS a él (su `id` en los enlaces del nivel) con
-- `reveal` y FUERA de la pantalla (`camX, camY`), que no se enseñaron ya (`seen`, una tabla del estado), de la lista de
-- entidades `list` (un jugador: las del nivel; el cliente online: las que dibuja). Devuelve la lista de puntos (vacía =
-- nada que enseñar)
function Showcase.revealPoints(level, list, col, row, camX, camY, seen)
    local ids = {}
    for _, l in ipairs(level.links or {}) do
        if l.col == col and l.row == row and l.to then ids[l.to] = true end
    end
    local pts = {}
    for _, e in pairs(list or {}) do
        local p = e.props
        -- (una puerta que CUENTA — `need` — se enseña una vez por Activador: cada uno enciende un cristal)
        local sk = p and (p.need or 0) > 0 and (tostring(e) .. col .. ',' .. row) or e
        if p and p.reveal == true and e.def and e.def.activatable and ids[p.id or 1] and not seen[sk] then
            local x, y = e.x, e.y
            if e.revealPoint then x, y = e:revealPoint() end        -- (un tipo con zona — la inundación — dice dónde mirar)
            local onScreen = x > camX and x < camX + WINDOW_W and y > camY and y < camY + WINDOW_H
            seen[sk] = true
            -- (la puerta que CUENTA, siempre: aunque asome por el borde — detrás de la roca —, lo que se enseña es el cristal
            --  que se enciende; el usuario, 2026-12-21: el Activador de la derecha de la geoda no la enfocaba)
            if not onScreen or (p.need or 0) > 0 then pts[#pts + 1] = { x = x, y = y } end
        end
    end
    -- sus BLOQUES ON/OFF (el Activador está en `level.revealBlocks`): el centro de los conectados a él, si ninguno se ve
    local k = row * 65536 + col
    if level.revealBlocks and level.revealBlocks[k] and not seen[k] then
        seen[k] = true
        local n, sx, sy, any = 0, 0, 0, false
        for bk, f in pairs(level.blockLinks or {}) do
            if f[1] == col and f[2] == row then
                local bc, br = bk % 65536, math.floor(bk / 65536)
                local x, y = (bc - 0.5) * TILE_PX, (br - 0.5) * TILE_PX
                n, sx, sy = n + 1, sx + x, sy + y
                if x > camX and x < camX + WINDOW_W and y > camY and y < camY + WINDOW_H then any = true end
            end
        end
        if n > 0 and not any then pts[#pts + 1] = { x = sx / n, y = sy / n } end
    end
    return pts
end

return Showcase
