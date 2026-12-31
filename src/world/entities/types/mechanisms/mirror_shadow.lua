-- SOMBRA DEL MONSTRUO (la Mente del Espejo, docs/design/mente-del-espejo.md; el usuario, 2026-12-18: "sombras del
-- monstrito real por ahí saltando en el nivel, son intangibles — no reciben daño ni hacen daño — y al tocarlas solo
-- desaparecen ominosamente"). En la mente del Espejo el jugador ES el Espejo (`mirrorPlayer`), y el monstruo de
-- verdad solo está en sus recuerdos: estas sombras.
-- Es el cuerpo del monstruo de verdad (un PlayerAdventure, como el del jefe Espejo) con un mando de mentira que lo
-- lleva de aquí para allá cerca de su sitio: corre, se para y mira a los lados, salta (a veces doble salto), salta las
-- paredes y no se tira a los huecos (da la vuelta). Se dibuja con sus colores de verdad, medio transparente y
-- parpadeando. Nada lo toca ni él toca nada (ni enemigos, ni explosiones, ni trampolines): cuando el jugador lo
-- toca, se deshace en estática ('fading') y no vuelve. Si se cae del mapa o lo mataría el suelo (pinchos, lava),
-- se deshace igual y reaparece en su sitio al rato.
-- Simulación de un jugador (el nivel es de Juego libre, sin online); los avisos van por `level.onOdd(e, 'vanish')`.
local Entity          = require 'src/world/entities/base/Entity'
local PlayerAdventure = require 'src/player/PlayerAdventure'
local PS              = require 'src/player/PlayerSprite'

local Shadow = Entity.extend(Entity, {
    debugColor = { 0.3, 0.3, 0.4 },
    hitbox = { outerW = 0.7, outerH = 0.85, innerW = 0.55, innerH = 0.75 },
})
Shadow.napState = 'roam'              -- (lejos del jugador se queda quieta donde esté: Sim — cada una es un jugador entero —)
Shadow.edge = false                    -- (una sombra: sin el borde de contraste)

local S, T   = PLAYER_SCALE, TILE_PX
local FW, FH = 9, 16
Shadow.ALPHA     = 0.62                -- lo que se ve (parpadea un poco por debajo)
Shadow.FADE_T    = 0.7                 -- s deshaciéndose
Shadow.BACK_T    = 4.0                 -- s hasta reaparecer en su sitio (si no fue el jugador)
Shadow.LOOK_SEE  = 7 * T
Shadow.EDGE_A    = 0.55                -- su filo pálido (lo que se ve)
Shadow.EDGE_C    = { 0.78, 0.78, 0.84 }               -- a esta distancia del jugador, a veces se para y lo mira

Shadow.getOuterBounds = PlayerAdventure.getOuterBounds
Shadow.getInnerBounds = PlayerAdventure.getInnerBounds

function Shadow.loadAssets() PS.clip('idle') end
function Shadow.sizePx() return FW * S, FH * S end

-- (intocable para el resto del mundo)
function Shadow:interact() return nil end
function Shadow:canBeStomped() return false end
function Shadow:canBeLaunched() return false end
function Shadow:canFreeze() return false end
function Shadow:canBeEaten() return false end
function Shadow:isObstacle() return false end
function Shadow:knockback() end
function Shadow:onSpecialHit() return false end
function Shadow:netAtRest() return true end

-- ── El mando de mentira y un Sound mudo (una sombra no suena) ──
local ctl = { left = false, right = false, jumpP = false }
local StubInput = {
    pressed = function(a)
        if a == 'jump' then local v = ctl.jumpP; ctl.jumpP = false; return v end
        return false
    end,
    down = function(a)
        if a == 'move_left' then return ctl.left end
        if a == 'move_right' then return ctl.right end
        return false
    end,
}
local function noop() end
local Mute = setmetatable({}, { __index = function() return noop end })
local function rand(a, b) return a + math.random() * (b - a) end

function Shadow:newBody()
    local b = PlayerAdventure:new(self.x, self.y)
    b.updateDrowning = noop             -- (no se ahoga ni toca la música)
    b.lives = 99
    b.bossBody = true                   -- (ni las cintas lo llevan ni las zonas de gravedad le cambian nada)
    b.solidAgainst = function() return {} end
    self.body = b
    self.w, self.h, self.crouching = b.w, b.h, false
end

function Shadow:init()
    self:newBody()
    self.state = 'roam'
    self.frame, self.puff = 3, 1
    self.facing = self.facing or 1
    self.dir, self.runT, self.restT, self.jumpT, self.dj = self.facing, rand(0.6, 1.8), 0, rand(0.4, 1.4), nil
    self.range = (tonumber(self.props.range) or 6) * T
    self.homeX = self.x
end

-- un paso del cuerpo con el mando de mentira (como el del jefe Espejo)
function Shadow:step(dt, level, mx, jumpP)
    local b = self.body
    ctl.left, ctl.right, ctl.jumpP = mx < 0, mx > 0, jumpP or false
    local rI, rS = Input, Sound
    Input, Sound = StubInput, Mute
    local ok, err = pcall(b.update, b, dt, level)
    Input, Sound = rI, rS
    if not ok then error(err, 0) end
    self.x, self.y, self.vx, self.vy = b.x, b.y, b.vx, b.vy
    self.facing, self.frame, self.puff, self.crouching, self.onGround = b.facing, b.frame, b.puff, b.crouching, b.onGround
end

-- ¿hay suelo delante (como mucho 2 casillas más abajo de los pies)?
local function groundAhead(level, x, feet, dir)
    local ax = x + dir * T * 0.7
    for k = 0, 2 do
        if level:entitySolidAt(ax, feet + 4 + k * T) then return true end
    end
    return false
end

function Shadow:vanish(level, byPlayer)
    self.state, self.deadTimer, self.byPlayer = 'fading', 0, byPlayer
    if level.onOdd then level.onOdd(self, 'vanish') end
end

function Shadow:update(dt, level)
    local st = self.state
    if st == 'fading' then
        self.deadTimer = self.deadTimer + dt
        if self.deadTimer >= Shadow.FADE_T then
            if self.byPlayer then self.alive, self.state = false, 'dead'; return end
            self.state, self.deadTimer = 'away', 0
        end
        return
    elseif st == 'away' then
        self.deadTimer = self.deadTimer + dt
        if self.deadTimer >= Shadow.BACK_T then
            self.x, self.y = self.home.x, self.home.y
            self:newBody()
            self.state, self.deadTimer = 'roam', 0
        end
        return
    elseif st == 'dead' then
        return
    end

    -- el jugador lo toca: se deshace
    local ob = self:getOuterBounds()
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and not pa.dead then
            local p = pa:getOuterBounds()
            if p.x < ob.x + ob.w and ob.x < p.x + p.w and p.y < ob.y + ob.h and ob.y < p.y + p.h then
                self:vanish(level, true)
                return
            end
        end
    end

    -- el mando: corre hacia `dir`, se para a ratos (mirando al jugador si está cerca), salta
    local b = self.body
    local mx, jump = 0, false
    if self.restT > 0 then
        self.restT = self.restT - dt
        local pa = level.players and level.players[1]
        if pa and math.abs(pa.x - self.x) < Shadow.LOOK_SEE then b.facing = pa.x < self.x and -1 or 1 end
        if self.restT <= 0 then self.runT = rand(0.6, 2.0) end
    else
        self.runT = self.runT - dt
        mx = self.dir
        local feet = ob.y + ob.h
        -- (sus límites: no se aleja más de `range` de su sitio)
        if (self.dir > 0 and self.x > self.homeX + self.range) or (self.dir < 0 and self.x < self.homeX - self.range) then
            self.dir = -self.dir
        elseif b.onGround and not groundAhead(level, self.x, feet, self.dir) then
            self.dir = -self.dir                                   -- (un hueco: da la vuelta)
        elseif b.onGround and level:entitySolidAt(self.x + self.dir * T * 0.6, self.y) then
            jump = true                                            -- (una pared: la salta)
        end
        self.jumpT = self.jumpT - dt
        if self.jumpT <= 0 and b.onGround then
            jump, self.jumpT = true, rand(0.8, 2.2)
            self.dj = math.random() < 0.4 and 0.28 or nil          -- (a veces, doble salto)
        end
        if self.runT <= 0 then
            self.restT = rand(0.5, 1.4)
            if math.random() < 0.5 then self.dir = -self.dir end
        end
    end
    if self.dj then
        self.dj = self.dj - dt
        if self.dj <= 0 then jump, self.dj = true, nil end
    end
    self:step(dt, level, mx, jump)
    -- lo que mataría a un monstruo (pinchos, lava) o caerse del mapa: se deshace y vuelve luego a su sitio
    if b.dying or b.y > level.heightPx + T * 2 then
        b.dying = false
        self:vanish(level, false)
    end
end

local tear
function Shadow:render(camX, camY)
    local st = self.state
    if st == 'away' or st == 'dead' then return end
    local x, y = math.floor(self.x - camX), math.floor(self.y - camY)
    local f = self.facing or 1
    local now = love.timer.getTime()
    local a = Shadow.ALPHA * (0.85 + 0.15 * math.sin(now * 9.0 + (self.col or 0)))
    local sx, sy = S * f * (self.puff or 1), S * (self.puff or 1)
    local k = 0
    if st == 'fading' then
        -- se deshace: se estrecha y se estira hacia arriba, perdiendo color, con estática encima
        k = math.min(1, (self.deadTimer or 0) / Shadow.FADE_T)
        sx, sy = sx * (1 - k * 0.85), sy * (1 + k * 0.6)
        a = a * (1 - k)
    elseif math.floor(now * 12 + (self.col or 0)) % 23 == 0 then
        a = a * 0.35                                               -- (un parpadeo de vez en cuando)
    end
    local img = (self.crouching or self.frame == 5) and PS.rec('crouch') or PS.recOf(self, self.frame)
    -- (un filo pálido y tenue: el monstruo es casi negro y en una cueva no se le veía — su filo de lo oscuro, apagado —)
    require('src/fx/Silhouette').draw(img, x, y, 0, sx, sy, a * Shadow.EDGE_A, Shadow.EDGE_C)
    love.graphics.setShader()
    love.graphics.setColor(1, 1, 1, a)
    PS.draw(img, x, y, 0, sx, sy, img.w / 2, img.h / 2)
    if st == 'fading' then
        if tear == nil then
            local ok, s = pcall(require('src/fx/SpriteStrip').load, 'assets/images/fx/mirror/tear_small-Sheet.png', 16)
            tear = ok and s or false
        end
        if tear then
            local fr = math.floor(now * 16) % tear.count + 1
            local w, h = self.w * 1.6, self.h * (1.1 + k * 0.6)
            love.graphics.setColor(1, 1, 1, 0.9 * (1 - k * 0.7))
            love.graphics.draw(tear.images and tear.images[fr] or tear.image, tear.quads[fr],
                math.floor(x - w / 2), math.floor(y - h / 2 - k * h * 0.3), 0, w / tear.w, h / tear.h)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

return {
    name = 'mirror_shadow', label = 'Sombra del monstruo', category = 'Mecanismos', class = Shadow,
    description = 'La Mente del Espejo: el monstruo de verdad, como un recuerdo. Corre y salta cerca de su sitio; no '
        .. 'hace daño ni se le puede hacer nada. Si el jugador lo toca, se deshace en estática y no vuelve.',
    traits = { diesWithBlock = false },
    hide = 'all', defaults = { movement = 'static' },
    props = {
        { key='range', kind='number', label='Distancia (casillas)', group='Sombra', default=6, min=1, max=20, step=1,
          help='Lo más lejos de su sitio que corre, a cada lado' },
    },
    editor = { sprite = 'assets/images/player/monstrito3.png' },
}
