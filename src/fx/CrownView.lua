-- src/fx/CrownView.lua
-- El DIBUJO de «La corona» en línea (reglas: src/world/modes/crown.lua; llega en el hud del modo: `cr` quién la lleva, o `ox`, `y`
-- suelta). PUESTA la dibuja el propio jugador, sobre su cabeza en cada pose (`crowned`: PlayerRender, OnlinePlayer); suelta y al pasar
-- de una cabeza a otra (vuela FLY s) la dibuja esto. Solo cliente.
local Strip = require 'src/fx/SpriteStrip'

local V = {}
V.__index = V
local FLY = 0.22
local HEAD = 58                    -- px del centro del jugador al centro de la corona puesta (hacia dónde vuela)
local strip
function V.strip() strip = strip or Strip.load('assets/images/items/crown/crown-Sheet.png', 13); return strip end
-- El cuadro de ahora: quieta casi siempre, y el brillo que pasa cada 1,6 s
function V.frame() return math.max(1, math.floor((love.timer.getTime() % 1.6) * 10) - 11) end

function V.new() return setmetatable({ t = FLY }, V) end

-- st = OnlineAdventureState. Después de aplicar las fotos: decide dónde está y quién la lleva puesta
function V:update(st, dt)
    local md = st.modeHud or {}
    local mine = md.cr and md.cr == st.myIdx
    local rp = md.cr and not mine and st.remotePlayers[md.cr]
    local who, wx, wy
    if mine and st.ownData.finished then who = st.selfGhost
    elseif mine then who, wx, wy = st.localPa, st.renderX, st.renderY
    else who = rp end
    if who then wx, wy = wx or who.renderX, wy or who.renderY end
    local key = md.cr or (md.ox and 'loose') or 'none'
    if key ~= self.key then
        self.t = self.key and self.sx and 0 or FLY
        self.key, self.fx, self.fy = key, self.sx, self.sy
    end
    self.t = math.min(FLY, self.t + dt)
    -- a dónde va, en px de la ventana de la cámara (que avanza: así el vuelo no se queda atrás)
    local wx0 = st.level.autoScroll and st.level.autoScroll.x or 0
    local tx, ty
    if who and wx then tx, ty = wx - wx0, wy - HEAD
    elseif md.ox then
        self.y = (key == self.was and self.y) and self.y + (md.y - self.y) * math.min(1, dt * 10) or md.y
        tx, ty = md.ox, self.y + math.floor(math.sin(love.timer.getTime() * 3) * 5 + 0.5)
    end
    self.was = key
    self.free = false
    if tx then
        local k = self.t / FLY
        if k < 1 and self.fx then tx, ty = self.fx + (tx - self.fx) * k, self.fy + (ty - self.fy) * k - math.sin(k * math.pi) * 30 end
        self.sx, self.sy = tx, ty
        self.free = not who or k < 1
    end
    -- (puesta: la dibuja quien la lleva)
    st.localPa.crowned = nil
    if st.selfGhost then st.selfGhost.crowned = nil end
    for _, p in pairs(st.remotePlayers) do p.crowned = nil end
    if who and not self.free then who.crowned = md.sf and 'safe' or true end
end

function V:draw(st, camX, camY)
    if not self.free or not self.sx then return end
    local wx0 = st.level.autoScroll and st.level.autoScroll.x or 0
    -- (los primeros segundos no se puede coger: medio transparente, y parpadea)
    local shut = st.modeHud and st.modeHud.wt
    love.graphics.setColor(1, 1, 1, shut and (math.floor(love.timer.getTime() * 6) % 2 == 0 and 0.35 or 0.6) or 1)
    V.strip():draw(V.frame(), math.floor(self.sx + wx0 - camX), math.floor(self.sy - camY), 0, 4, 4)
    love.graphics.setColor(1, 1, 1, 1)
end

return V
