-- RODILLO (types/enemies/rollbug.lua): una cochinilla acorazada de TODAS las islas (diseño aprobado por el usuario el
-- 2026-12-22, docs/design/general-enemies-2026-12.md § A; docs/entities/enemies.md § Rodillo).
--   · Anda despacio y gira en paredes y bordes, como cualquiera (lo normal de Entity).
--   · Si ve a un jugador DELANTE y a su altura (Entity:seesAhead), se ENROSCA un instante (el aviso, CURL_T) y RUEDA
--     hacia él muy deprisa. Rodando es una bola: cae por los bordes, arrolla a los enemigos que pilla (Entity:sweepAhead)
--     y rompe lo que se rompe embistiendo (Entity:ramInto).
--   · Contra la primera PARED rebota un poco y se queda MAREADO patas arriba (DIZZY_T s); luego se da la vuelta y sigue
--     andando. Si rueda ROLL_MAX s sin chocar, frena y se desenrosca.
--   · Reglas con el jugador: enroscado o rodando, un pisotón solo REBOTA (está acorazado; un ground pound sí lo mata) y
--     de lado quita 1. Andando o mareado, las normales: se le pisa (Interactions.defaultCheck).
--   · Cae en LAVA, en PINCHOS o al VACÍO: REVIENTA.
-- Lección: salta por encima de la carga y castígalo mientras está mareado.
-- Arte: el conjunto `enemies/rollbug` (assets/anim/enemies/rollbug.json: walk ×2, ball, dizzy, dead; mira a la DERECHA),
-- una VARIANTE por isla (assets/images/enemies/rollbug/<isla>-Sheet.png, de tools/art/enemies/make_general_enemies.py
-- --apply). La bola rodando es el cuadro `ball` girado de 90 en 90 grados según la x (pixel art sin rotaciones raras).
-- Todo lo que se dibuja sale de estado + deadTimer + frame + facing + x (lo que viaja en las instantáneas).
local Entity       = require 'src/world/entities/base/Entity'
local Interactions = require 'src/world/entities/base/Interactions'
local Anim         = require 'src/fx/Anim'
local Isles        = require 'src/world/level/Isles'

local Rollbug = Entity.extend(Entity, {
    walkFps = 6, walkFrames = 2,
    idleEvery = { 3.0, 6.0 }, idleFor = { 0.6, 1.2 },
    debugColor = { 0.6, 0.6, 0.7 },
    -- (el cuerpo andando: 16x10 px del dibujo; la bola, 12x12)
    hitbox = { outerW = 0.72, outerH = 0.66, innerW = 0.6, innerH = 0.5 },
})

local S         = GUMMY_SCALE
local FW, FH    = 16, 14
local BALL_CY   = 8                    -- px del cuadro: el centro de la bola (gira alrededor de él)
local SEE       = 6                    -- casillas: ve a un jugador delante hasta aquí
local CURL_T    = 0.35                 -- s enroscándose (el aviso)
local ROLL_V    = 380                  -- px/s rodando (anda a 40; el jugador, 240)
local ROLL_MAX  = 2.5                  -- s como mucho rodando
local BRAKE_T   = 0.5                  -- s frenando al acabar sin chocar
local DIZZY_T   = 1.6                  -- s mareado tras chocar con una pared
local REBOUND_VX, REBOUND_VY = 130, 260 -- px/s: el rebote contra la pared
local COOLDOWN  = 1.0                  -- s sin volver a rodar
local SWEEP_VX, SWEEP_VY = 420, -260    -- px/s: lo ligero que arrolla sale despedido así
local STEP_PX   = 12 * S * math.pi / 4  -- px rodados por cada cuarto de vuelta
local ARMOR = { curl = true, roll = true, brake = true }
local FREE  = { curl = true, roll = true, brake = true, dizzy = true }

Rollbug.SKINS = Isles.IDS
Rollbug.wantsLevel = true
Rollbug.edible = true                  -- (la Planta carnívora se lo come)

local sheets = {}
function Rollbug.loadAssets()
    if sheets.pradera then return end
    for _, id in ipairs(Rollbug.SKINS) do sheets[id] = Anim.load('enemies/rollbug', id ~= 'pradera' and id or nil) end
end
function Rollbug.sizePx() return FW * S, 10 * S end
function Rollbug.skinFor(props, level)
    local id = Isles.of(level, props and props.skin)
    return sheets[id] and id or 'pradera'
end

function Rollbug:init()
    self.cd = 0
    self.props.stompable, self.props.onTouch = true, 'hurt'
end

function Rollbug:armored() return ARMOR[self.state] == true end
function Rollbug:freeOfRoute() return FREE[self.state] == true end
-- (rodando no es un obstáculo: los que andan no se dan la vuelta ante una bola que pasa)
function Rollbug:isObstacle() return not self:armored() and Entity.isObstacle(self) end

-- Sin efectos (el cliente la usa para predecir): acorazado, el pisotón rebota
function Rollbug:interact(pa)
    local r, a, b, c = Interactions.defaultCheck(pa, self)
    if r == 'stomp' and self:armored() and pa.gpPhase ~= 'fall' then return 'bounce', a end
    -- (recién rebotado, mientras sale de su caja subiendo, no cuenta como tocarlo de lado)
    if r == 'hurt' and self:armored() and (pa.vy or 0) < 0 then
        local pb = pa:getOuterBounds()
        if pb.y + pb.h < self.y then return nil end
    end
    return r, a, b, c
end

local function fallBurst(self, level)
    if self:onDeadlyGround(level) or self:fellOut(level) or self:inVoid(level) then self:dieBurst(); return true end
    return false
end

function Rollbug:updateCustom(dt, level)
    local st = self.state
    if self.cd > 0 then self.cd = math.max(0, self.cd - dt) end
    self.levelRef = level

    if st == 'walk' or st == 'idle' then
        if self.onGround and self.cd <= 0 and self.props.movement ~= 'static'
           and self:seesAhead(level, self.props.range or SEE, 0.9) then
            self.state, self.deadTimer, self.vx = 'curl', 0, 0
            Sound.play('hopWind', 1.2, 0.8)
            return true
        end
        if self:fellOut(level) or self:inVoid(level) then self:dieBurst(); return true end
        return false                                                   -- (andar: lo normal de Entity)
    end

    self.deadTimer = self.deadTimer + dt
    local t = self.deadTimer
    local f = self.facing or 1

    if st == 'curl' then
        self.vx = 0
        self:fall(level, dt)
        if t >= CURL_T then
            self.state, self.deadTimer, self.swept = 'roll', 0, {}
            self.vx = f * ROLL_V
            Sound.play('snowballLaunch', 1.15, 0.8)
        end
        return fallBurst(self, level) or true

    elseif st == 'roll' then
        local x0 = self.x
        self:ramInto(level, f, ROLL_V * dt + 4)
        self.vx = f * ROLL_V
        self:applyGravity(level, dt)
        self:moveAndCollide(level, self.vx * dt, self.vy * dt)
        self.facing = f
        if self.state ~= 'roll' then return true end                  -- (un trampolín lo lanzó)
        local ob = self:getOuterBounds()
        local box = { x = (f > 0) and ob.x + ob.w * 0.5 or ob.x - 8, y = ob.y, w = ob.w * 0.5 + 8, h = ob.h }
        self:sweepAhead(level, box, f, self.swept, SWEEP_VX, SWEEP_VY)
        if fallBurst(self, level) then return true end
        if math.abs(self.x - x0) < ROLL_V * dt * 0.5 then              -- (contra una pared: rebota y se marea)
            self.state, self.deadTimer, self.cd = 'dizzy', 0, COOLDOWN
            self.vx, self.vy, self.onGround = -f * REBOUND_VX, -REBOUND_VY, false
            Sound.play('snowballBonk', 1.1, 0.8)
            Entity.emitFx('shake_small', self.x, self.y)
            return true
        end
        if t >= ROLL_MAX then self.state, self.deadTimer = 'brake', 0 end
        return true

    elseif st == 'brake' then
        self.vx = self.vx * math.max(0, 1 - 6 * dt)
        local vx0 = self.vx
        self:applyGravity(level, dt)
        self:moveAndCollide(level, self.vx * dt, self.vy * dt)
        self.facing = f
        if self.vx ~= vx0 then self.vx = 0 end
        if fallBurst(self, level) then return true end
        if t >= BRAKE_T and self.onGround then
            self.vx, self.cd = f * (self.speed or 40), COOLDOWN
            self:startWalk()
        end
        return true

    elseif st == 'dizzy' then
        if self.onGround then self.vx = self.vx * math.max(0, 1 - 8 * dt) end
        local vx0 = self.vx
        self:applyGravity(level, dt)
        self:moveAndCollide(level, self.vx * dt, self.vy * dt)
        self.facing = f                                                -- (sigue mirando a la pared)
        if self.vx ~= vx0 then self.vx = 0 end
        if fallBurst(self, level) then return true end
        if t >= DIZZY_T and self.onGround then
            self.facing = -f
            self.vx = self.facing * (self.speed or 40)
            self:startWalk()
        end
        return true
    end
    return false
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
function Rollbug:render(camX, camY)
    if self.state == 'reserve' then return end
    local sh = sheets[Rollbug.skinFor(self.props, self.levelRef)]
    if not sh then return end
    local st, t = self.state, self.deadTimer or 0
    local f = self.facing or 1
    local x = math.floor(self.x - camX)
    local feet = math.floor(self.y + self.outerH / 2 - camY)
    local a = 1
    if st == 'dead' then a = math.max(0, 1 - t / self.tuning.deadDuration) end
    love.graphics.setColor(1, 1, 1, a)
    if st == 'curl' or st == 'roll' or st == 'brake' or st == 'dead_fling' then
        -- la bola: gira de 90 en 90 grados según lo que ha rodado (la x); enroscándose, tiembla
        local q = 0
        if st ~= 'curl' then q = math.floor(self.x / STEP_PX) % 4 end
        local ox = 0
        if st == 'curl' then ox = (math.floor(t * 30) % 2 == 0) and S or 0 end
        sh:drawFrame(sh:frameN('ball', 1), x + ox, feet - (FH - BALL_CY) * S, q * math.pi / 2, S * f, S, 0.5, BALL_CY / FH)
    elseif st == 'dizzy' then
        local ox = (math.floor(t * 8) % 2 == 0) and S or 0             -- (patalea)
        sh:drawFrame(sh:frameN('dizzy', 1), x + ox, feet, 0, S * f, S, 0.5, 1)
    elseif st == 'dead' then
        sh:drawFrame(sh:frameN('dead', 1), x, feet, 0, S * f, S, 0.5, 1)
    else
        local k = (st == 'walk') and (self.frame or 1) or 1
        sh:drawFrame(sh:frameN('walk', k), x, feet, 0, S * f, S, 0.5, 1)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

local G = 'Rodillo'
local skinOpts = { { value = 'auto', label = 'Auto' }, { value = 'pradera', label = 'Pradera' }, { value = 'costa', label = 'Costa' },
                   { value = 'fortaleza', label = 'Fortaleza' }, { value = 'nieve', label = 'Nieve' },
                   { value = 'cueva', label = 'Cueva' }, { value = 'volcan', label = 'Volcán' }, { value = 'jungla', label = 'Jungla' }, { value = 'estelar', label = 'Estelar' } }

return {
    name = 'rollbug', label = 'Rodillo', category = 'Enemigos', class = Rollbug,
    description = 'Cochinilla acorazada de todas las islas. Anda despacio; si te ve delante se enrosca (aviso) y RUEDA '
               .. 'hacia ti. Rodando, pisarla solo rebota (un ground pound sí la mata) y de lado quita 1. Contra una pared '
               .. 'rebota y se queda MAREADA un momento: entonces se la pisa.',
    traits = { wantsLevel = true },
    defaults = { movement = 'walk', speed = 40, points = 20, onTouch = 'hurt', stompable = true },
    hide = { 'attach', 'dropOnSight', 'detectRange', 'flyMode', 'flyRange', 'bobAmp', 'stompable', 'onTouch' },
    props = {
        { key = 'skin', kind = 'enum', label = 'Aspecto', group = G, default = 'auto', options = skinOpts,
          help = 'Auto: el de la isla, según el fondo del nivel' },
        { key = 'range', kind = 'number', label = 'Ve al jugador a (casillas)', group = G, default = SEE, min = 1, max = 20, step = 0.5 },
    },
    editor = { sprite = 'assets/images/enemies/rollbug/pradera-Sheet.png', frameW = FW },
}
