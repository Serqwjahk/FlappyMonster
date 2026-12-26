-- EL GUMMY DEL CAMINO (docs/design/puzzle-rooms.md § 7): espera en la boca de su madriguera y, cuando cambia el Activador al
-- que está conectado, echa a andar por el camino que el jugador le ha preparado. No es un enemigo: ni hace daño ni lo recibe.
--   * Anda siempre a WALK_V, sin pararse ni darse la vuelta solo: `self.dir` (1 | -1) es lo ÚNICO que dice hacia dónde va
--     (moveAndCollide cambia `vx` y `facing` al chocar). Cae de los bordes y sigue.
--   * Un trampolín lo lanza (LAUNCH_V de lado hasta que se posa), también si llega a él andando, por el costado; uno
--     recogiéndose es una pared. Los de lado le cambian el sentido.
--   * Una Flecha (types/mechanisms/turnarrow) lo manda hacia donde apunta.
--   * EXPLOTA (`boom`) si algo sólido lo para de lado, si toca pinchos, lava o a un enemigo, si se sale del nivel, y si lo
--     alcanzan un Aplastador embistiendo (`onSwept`) o una explosión (`onBlastHit`). No daña ni rompe nada, y BOOM_T s después
--     vuelve a esperar en su madriguera: fallar solo cuesta el paseo.
--   * Llega cuando su centro entra en una Madriguera final de su misma sala (types/mechanisms/burrow).
-- Estados: hidden (dentro de una sala, hasta que un jugador entra en ella) → wait → walk → boom → wait; walk → home.
-- Lo que pulsen mientras no espera se pierde: no sale solo al volver.
-- Arte: assets/images/mechanisms/trailgummy/ (tools/art/world/make_trailgummy.py). Sonidos: tools/sounds/trailgummy.py.
local Entity = require 'src/world/entities/base/Entity'
local Rooms = require 'src/world/systems/Rooms'
local SpriteStrip = require 'src/fx/SpriteStrip'

local TrailGummy = Entity.extend(Entity, { debugColor = { 0.4, 0.9, 0.6 }, walkFps = 8, walkFrames = 2 })
TrailGummy.presses = true            -- (pisa las placas: types/mechanisms/plate)

local T, S     = TILE_PX, GUMMY_SCALE
local WALK_V   = 140                 -- px/s andando
local LAUNCH_V = 220                 -- px/s de lado, lanzado por un trampolín
local BOOM_T   = 0.8                 -- s sin verse tras explotar
local PEEK_T   = 0.4                 -- s asomándose antes de salir del todo (solo dibujo)
TrailGummy.WALK_V, TrailGummy.LAUNCH_V, TrailGummy.BOOM_T = WALK_V, LAUNCH_V, BOOM_T

function TrailGummy.sizePx() return T, T end

function TrailGummy:init()
    self.moving, self.flying, self.speed = false, false, WALK_V
    self.lastSig = nil
    self:goHome('hidden')
end

function TrailGummy:goHome(state)
    self.dir = self.props.dir == 'left' and -1 or 1
    self.x, self.y = (self.col - 0.5) * T, self.row * T - self.outerH / 2
    self.vx, self.vy, self.facing, self.onGround, self.air = 0, 0, self.dir, true, false
    self.lastX = self.x
    self.state, self.deadTimer, self.animT, self.frame = state, 0, 0, 1
end

function TrailGummy:isGhost() return self.state == 'hidden' or self.state == 'boom' or self.state == 'home' end
function TrailGummy:freeOfRoute() return true end
function TrailGummy:interact() return nil end
function TrailGummy:canBeStomped() return false end
function TrailGummy:canBeKnocked() return false end
function TrailGummy:canBeLaunched() return false end                    -- (los trampolines, en touchBody)
function TrailGummy:canBePushed() return false end
function TrailGummy:canRideBelt() return self.state == 'walk' end        -- (el que espera no se va de su madriguera)
function TrailGummy:canFreeze() return false end
function TrailGummy:canBeEaten() return false end
function TrailGummy:onSpecialHit() return false end

-- ── Explotar ────────────────────────────────────────────────────────────────────
function TrailGummy:boom()
    if self:isGhost() then return end
    if self.state == 'walk' then require('src/core/Facts').tell('gummy_lost') end
    self.state, self.deadTimer, self.vx, self.vy = 'boom', 0, 0, 0
    Sound.play('trailBoom')
    Entity.emitFx('enemy_burst', self.x, self.y)
end
function TrailGummy:onSwept() self:boom() end
function TrailGummy:onBlastHit() self:boom() end
function TrailGummy:onVoid() self:boom() end

local B, EB = {}, {}
function TrailGummy:touchesEnemy(level)
    local b = self:getOuterBounds(B)
    for _, e in ipairs(level.liveEntities or {}) do
        if e ~= self and e.alive and e.def and e.def.category == 'Enemigos' and e.state ~= 'dead' and e.state ~= 'reserve'
           and not e:isGhost() then
            local o = e:getOuterBounds(EB)
            if b.x < o.x + o.w and b.x + b.w > o.x and b.y < o.y + o.h and b.y + b.h > o.y then return true end
        end
    end
    return false
end

-- ── Andar ───────────────────────────────────────────────────────────────────────
-- Un trampolín que puede lanzar ahora: por su cara, y el de arriba también por el costado (en un camino llano su cojín
-- sobresale media casilla del suelo). Sin la espera de la base (trampLast): cada intento cuenta
function TrailGummy:touchBody(o, face)
    if not (o.bouncyFace and o.launchVelocity) or (o.canLaunchEntity and not o:canLaunchEntity()) then return false end
    local up = o.face == 'top'
    if face ~= o.face and not (up and (face == 'left' or face == 'right')) then return false end
    local vx, vy = o:launchVelocity()
    if vx ~= 0 then self.dir = vx > 0 and 1 or -1 end
    if o.onLaunch then o:onLaunch(nil) end
    self.vy, self.onGround, self.air, self.thrown = vy, false, true, true
    -- (fuera de su caja, que al estirarse crece hacia él)
    local b, hw, hh = o:getOuterBounds(EB), self.outerW / 2 + 1, self.outerH / 2 + 1
    if up then self.y = math.min(self.y, b.y - hh)
    elseif face == 'bottom' then self.y = math.max(self.y, b.y + b.h + hh)
    elseif face == 'left' then self.x = math.min(self.x, b.x - hw)
    else self.x = math.max(self.x, b.x + b.w + hw) end
    return true
end

-- Un paso del camino → true si algo sólido lo paró de lado
function TrailGummy:advance(dt, level)
    self:applyGravity(level, dt)
    local dx = self.dir * (self.air and LAUNCH_V or WALK_V) * dt
    local want = self.x + dx
    self.thrown = false
    self:moveAndCollide(level, dx, 0)                 -- (de lado y en vertical por separado: el trampolín de delante se nota
    local hit = not self.thrown and math.abs(self.x - want) > 0.01     --  aunque pise otro cuerpo)
    if not self.thrown then
        self:moveAndCollide(level, 0, self.vy * dt)
        if self.onGround then self.air = false end
    end
    self.vx, self.facing = self.dir * (self.air and LAUNCH_V or WALK_V), self.dir
    return hit
end

function TrailGummy:arrived(level)
    local mine = Rooms.of(level, self)
    for _, e in ipairs(level.liveEntities or {}) do
        if e.alive and e.arrive and math.floor(self.x / T) + 1 == e.col and math.floor(self.y / T) + 1 == e.row
           and Rooms.of(level, e) == mine and e:arrive(self, level) then return true end
    end
    return false
end

-- La Flecha (types/mechanisms/turnarrow) cuyo centro ha cruzado desde `x0`, en el suelo: sale de él hacia donde apunta → true
function TrailGummy:turnAt(level, x0)
    if not self.onGround then return false end
    for _, e in ipairs(level.liveEntities or {}) do
        if e.alive and e.dirNow and math.floor(self.y / T) + 1 == e.row and (x0 - e.x) * (self.x - e.x) <= 0 and x0 ~= e.x then
            local d = e:dirNow(level)
            if d ~= self.dir then
                self.dir, self.x = d, e.x
                self.vx, self.facing = d * WALK_V, d
                return true
            end
        end
    end
    return false
end

function TrailGummy:stepWalk(dt, level)
    local x0 = self.lastX                                   -- (desde el paso anterior: una cinta también lo mueve, en el suyo)
    local hit = self:advance(dt, level)
    if self:arrived(level) then
        self.state, self.deadTimer, self.vx, self.vy = 'home', 0, 0, 0
        return
    end
    if self:turnAt(level, x0) then hit = false end          -- (pegada a un muro: se da la vuelta antes de tocarlo)
    self.lastX = self.x
    local b = self:getOuterBounds(B)
    if hit or self:inVoid(level) or self:fellOut(level) or self:feetInLava(level) or self:spikesAt(level, b.x, b.y, b.w, b.h)
       or self:touchesEnemy(level) then return self:boom() end
    self:animateWalk(dt)
end

-- ¿Ha entrado ya algún jugador en su sala? (sin sala: siempre)
function TrailGummy:seen(level)
    local rm = Rooms.of(level, self)
    if not rm then return true end
    for _, pa in ipairs(level.players or {}) do if pa.room == rm then return true end end
    return false
end

function TrailGummy:updateCustom(dt, level)
    if level.canBreak == false then return true end
    self.deadTimer = self.deadTimer + dt
    local sig, was = level:signal(self.props.id or 1), self.lastSig
    self.lastSig = sig                                -- (en todos los estados: lo pulsado mientras no espera, se pierde)
    if self.state == 'hidden' then
        if self:seen(level) then self:goHome('wait') end
    elseif self.state == 'wait' then
        if was ~= nil and was ~= sig then
            self.state, self.deadTimer = 'walk', 0
            Sound.play('trailGo')
        end
    elseif self.state == 'walk' then self:stepWalk(dt, level)
    elseif self.state == 'boom' and self.deadTimer >= BOOM_T - 1e-6 then self:goHome('wait') end
    return true
end

-- ── Dibujo ──────────────────────────────────────────────────────────────────────
local body, holes
function TrailGummy.loadAssets()
    if body then return end
    body = SpriteStrip.load('assets/images/mechanisms/trailgummy/trailgummy-Sheet.png', 16)
    holes = SpriteStrip.load('assets/images/mechanisms/trailgummy/burrow-Sheet.png', 16)
end

-- (cuadros: 1 asomado, 2 y 3 esperando, 4 y 5 andando)
function TrailGummy:frameNow()
    if self.state == 'walk' then return self.air and 4 or 3 + self.frame end
    if self.deadTimer < PEEK_T then return 1 end
    return math.floor(self.deadTimer * 3) % 4 == 3 and 3 or 2                -- (de vez en cuando da un golpecito con el pie)
end

function TrailGummy:renderBack(camX, camY)
    love.graphics.setColor(1, 1, 1, 1)
    holes:draw(1, math.floor((self.col - 0.5) * T - camX), math.floor((self.row - 0.5) * T - camY), 0, S, S)
end

function TrailGummy:render(camX, camY)
    if EDITOR_VIEW then self:renderBack(camX, camY)                       -- (el editor solo dibuja `render`, y él aún no ha salido)
    elseif self:isGhost() then return end
    love.graphics.setColor(1, 1, 1, 1)
    body:draw(EDITOR_VIEW and 2 or self:frameNow(), math.floor(self.x - camX), math.floor(self.y + self.outerH / 2 - T / 2 - camY), 0, S * self.facing, S)
end

return {
    name = 'trailgummy', label = 'Gummy del camino', category = 'Mecanismos', class = TrailGummy, pace = false,
    description = 'Espera en su madriguera hasta que cambia su Activador (herramienta Conectar) y entonces anda recto por el camino que le '
               .. 'hayas preparado. Si choca, toca pinchos, lava o un enemigo, explota y vuelve a empezar. Tiene que llegar a una '
               .. 'Madriguera final de su misma sala.',
    defaults = { movement = 'static' }, hide = 'all',
    activatable = true, needsLink = true,
    props = {
        { key = 'dir', kind = 'enum', label = 'Sale hacia', group = 'Gummy del camino', default = 'right',
          options = { { value = 'right', label = 'Derecha' }, { value = 'left', label = 'Izquierda' } } },
    },
    editor = { draw = function(x, y, s)
        TrailGummy.loadAssets()
        love.graphics.setColor(1, 1, 1, 1)
        holes:draw(1, x + s / 2, y + s / 2, 0, s / 16, s / 16)
        body:draw(2, x + s / 2, y + s / 2, 0, s / 16, s / 16)
    end },
}
