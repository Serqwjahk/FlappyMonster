-- RODILLO (types/enemies/rollbug.lua): una cochinilla acorazada de TODAS las islas que se convierte en una BOLA QUE SE
-- PATEA (diseño del usuario, 2026-12-22: la primera versión — te veía y te embestía rodando — se parecía demasiado al
-- Escarabajo Rinoceronte; docs/design/general-enemies-2026-12.md, docs/entities/enemies.md § Rodillo).
--   · ANDA despacio por su ruta (lo normal de Entity) y NO ataca: de lado quita 1, como cualquiera.
--   · PISARLA la ENROSCA en una bola ('ball'): inofensiva, quieta. Solo TOCAR la bola DE LADO (Entity:sideToucher) la
--     PATEA, y no en sus primeros CURL_GRACE s (0.6.6, el usuario: al pisarla, el rebote del jugador la pateaba al
--     momento); pisar la bola quieta solo rebota. Al cabo de BALL_T s quieta tiembla (aviso) y se desenrosca.
--   · RODANDO ('roll', ROLL_V) REBOTA en las paredes y es una herramienta: derriba a los enemigos que pilla (los mata
--     despedidos, como el Escarabajo lanzado), patea las bombas, rompe lo que se rompe embistiendo (Entity:ramInto: el
--     muro agrietado). Y es un peligro: de lado quita 1 (no a quien la acaba de patear, `thrownT`).
--   · PISARLA RODANDO, o rodar ROLL_MAX s, la deja MAREADA ('dizzy', DIZZY_T s, patas arriba): inofensiva; pisada
--     mareada, muere; si no, se levanta y sigue andando como si nada (0.6.6, el usuario).
--   · Un GROUND POUND la mata siempre. Cae en lava, en pinchos o al vacío: revienta.
-- Lección: los niveles la ponen donde la bola ayuda (un muro agrietado, una fila de enemigos, un pasillo).
-- Arte: el conjunto `enemies/rollbug` (assets/anim/enemies/rollbug.json: walk ×2, ball, dizzy, dead; mira a la DERECHA),
-- una VARIANTE por isla (tools/art/enemies/make_general_enemies.py --apply). La bola rodando es el cuadro `ball` girado
-- de 90 en 90 grados según la x. Todo lo que se dibuja sale de estado + deadTimer + frame + facing + x (instantáneas).
local Entity       = require 'src/world/entities/base/Entity'
local Interactions = require 'src/world/entities/base/Interactions'
local Anim         = require 'src/fx/Anim'
local Isles        = require 'src/world/level/Isles'
local Blame        = require 'src/world/systems/Blame'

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
local ROLL_V    = 420                  -- px/s rodando (el jugador corre a 240)
local ROLL_MAX  = 4                    -- s rodando como mucho; luego frena y se marea
local BRAKE_T   = 0.6                  -- s frenando
local DIZZY_T   = 2.2                  -- s mareada (patas arriba) antes de levantarse y seguir andando
local CURL_GRACE = 0.6                 -- s recién enroscada en los que tocarla no la patea (el rebote de quien la pisó)
local BALL_T    = 6                    -- s de bola quieta antes de desenroscarse
local WARN_T    = 1.2                  -- s antes, tiembla (el aviso)
local KICK_GRACE = 0.4                 -- s en los que la bola recién pateada no le hace daño a quien la pateó
local KICK_CD   = 0.3                  -- s entre patadas (un empujón no cuenta como varias)
local STEP_PX   = 12 * S * math.pi / 4  -- px rodados por cada cuarto de vuelta
local BALL  = { ball = true, roll = true, brake = true }
local FREE  = { ball = true, roll = true, brake = true, dizzy = true }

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
    self.kickCd = 0
    self.props.stompable, self.props.onTouch = true, 'hurt'
end

-- (al volver a andar deja de ser el arma de quien la pateó)
function Rollbug:startWalk() Blame.own(self, nil); Entity.startWalk(self) end

function Rollbug:isBall() return BALL[self.state] == true end
function Rollbug:freeOfRoute() return FREE[self.state] == true end
-- (rodando no es un obstáculo: los que andan no se dan la vuelta ante una bola que pasa)
function Rollbug:isObstacle() return self.state ~= 'roll' and self.state ~= 'brake' and Entity.isObstacle(self) end

-- Sin efectos (el cliente la usa para predecir). Pisarla: andando se enrosca, bola quieta solo rebota, rodando se
-- marea (onBounced); mareada, muere (pisotón normal, con puntos); un ground pound la mata siempre. Bola quieta,
-- frenando o mareada: de lado no hace nada (la bola se patea en el update). Rodando: de lado quita 1.
function Rollbug:interact(pa)
    local r, a, b, c = Interactions.defaultCheck(pa, self)
    if r == 'stomp' then
        if pa.gpPhase == 'fall' then return 'pound', a, b end
        if self.state == 'dizzy' then return r, a, b end
        return 'bounce', a
    end
    if r == 'hurt' then
        if self.state == 'ball' or self.state == 'brake' or self.state == 'dizzy' then return nil end
        -- (recién rebotado, mientras sale de su caja subiendo, no cuenta como tocarla de lado)
        if (pa.vy or 0) < 0 then
            local pb = pa:getOuterBounds()
            if pb.y + pb.h < self.y then return nil end
        end
    end
    return r, a, b, c
end

function Rollbug:pound(pa) Entity.stomp(self) end

-- Enroscarse en bola (un momento sin poder patearse: el rebote de quien la pisó no la patea)
function Rollbug:curl()
    self.state, self.deadTimer, self.vx = 'ball', 0, 0
    self.kickCd = CURL_GRACE
    Sound.play('hopWind', 1.3, 0.7)
end

-- Mareada, patas arriba (pisada rodando o cansada de rodar)
function Rollbug:daze()
    self.state, self.deadTimer = 'dizzy', 0
    self.vy, self.onGround = -200, false
    Sound.play('stunned')
end

-- Patada hacia `dir` (por `pa`, si fue un jugador)
function Rollbug:kick(dir, pa)
    self.state, self.deadTimer, self.swept = 'roll', 0, {}
    self.facing, self.vx, self.kickCd = dir, dir * ROLL_V, KICK_CD
    self.thrownBy, self.thrownT = pa, pa and KICK_GRACE or 0
    self.kickId = {}                                                   -- (lo que derriba ESTA patada: Blame, `group`)
    Blame.own(self, pa)
    Sound.play('snowballLaunch', 1.2, 0.8)
end

function Rollbug:onBounced(pa)
    local st = self.state
    if st == 'roll' or st == 'brake' then
        self.vx = self.vx * 0.3
        self:daze()                                                    -- (pisada rodando: mareada)
        Sound.play('snowballBonk', 1.3, 0.6)
    elseif st == 'ball' then
        Sound.play('snowballBonk', 1.4, 0.4)                           -- (quieta: solo rebota; se patea de lado)
    elseif st ~= 'dizzy' then
        self:curl()
    end
end

-- El empujón de un ground pound cercano (o lo que embiste): andando, se enrosca y sale rodando; bola, rueda
function Rollbug:knockback(dirX)
    if self.state == 'roll' then return end
    local by = Blame.of(self)
    self:kick(dirX, nil)
    Blame.own(self, by)                                                -- (de quien la empujó)
end

-- Rodando: derriba a los enemigos que toca (despedidos, como el Escarabajo lanzado), patea las bombas y lo ligero
local function overlap(a, b) return a.x < b.x + b.w and a.x + a.w > b.x and a.y < b.y + b.h and a.y + a.h > b.y end
function Rollbug:rollHits(level, dir)
    local ob = self:getOuterBounds()
    local box = { x = ob.x - 4, y = ob.y + 4, w = ob.w + 8, h = ob.h - 8 }
    for _, e in ipairs(level.liveEntities or {}) do
        if e ~= self and e.alive and not self.swept[e] and e.state ~= 'dead' and e.state ~= 'carried'
           and not (e.isGhost and e:isGhost()) and not (e.def and e.def.boss) and overlap(box, e:getOuterBounds()) then
            local cat = e.def and e.def.category
            if e.kicked ~= nil and e.knockback then                       -- (una bomba: la patea)
                self.swept[e] = true
                Blame.own(e, Blame.of(self))
                e:knockback(dir)
            elseif cat == 'Enemigos' and e.dieFling and not Entity.SPECIAL_DEATH[e.state] then
                self.swept[e] = true
                Blame.kill(e, { cause = 'roll', by = Blame.of(self), group = self.kickId }, 'dieFling', dir)
                Sound.play('crabPop')
            elseif e.carryable and e.canBeCarried and e:canBeCarried() and e.onThrow then
                self.swept[e] = true
                Blame.own(e, Blame.of(self))
                e:onThrow(nil, dir * 420, -260)
                Sound.play('boxLand', 1.2, 0.8)
            end
        end
    end
end

local function fallBurst(self, level)
    if self:onDeadlyGround(level) or self:fellOut(level) or self:inVoid(level) then self:dieBurst(); return true end
    return false
end

function Rollbug:updateCustom(dt, level)
    local st = self.state
    self.levelRef = level
    if self.kickCd > 0 then self.kickCd = math.max(0, self.kickCd - dt) end
    if st == 'walk' or st == 'idle' then
        if self:fellOut(level) or self:inVoid(level) then self:dieBurst(); return true end
        return false                                                   -- (andar: lo normal de Entity)
    end
    if st == 'dizzy' then
        self.deadTimer = self.deadTimer + dt
        if self.onGround then self.vx = self.vx * math.max(0, 1 - 8 * dt) end
        local vx0, f = self.vx, self.facing or 1
        self:applyGravity(level, dt)
        self:moveAndCollide(level, self.vx * dt, self.vy * dt)
        self.facing = f
        if self.vx ~= vx0 then self.vx = 0 end
        if fallBurst(self, level) then return true end
        if self.deadTimer >= DIZZY_T and self.onGround then
            self.vx = f * (self.speed or 40)
            Sound.play('hopWind', 1.1, 0.6)
            self:startWalk()
        end
        return true
    end
    if not BALL[st] then return false end
    self.deadTimer = self.deadTimer + dt
    local t = self.deadTimer
    local f = self.facing or 1

    if st == 'ball' then
        self.vx = 0
        self:fall(level, dt)
        if fallBurst(self, level) then return true end
        if self.kickCd <= 0 and self.onGround then
            local pa, dir = self:sideToucher(level)
            if pa then self:kick(dir, pa); return true end
        end
        if t >= BALL_T and self.onGround then
            self.vx = f * (self.speed or 40)
            Sound.play('hopWind', 1.1, 0.6)
            self:startWalk()
        end
        return true

    elseif st == 'roll' then
        self:ramInto(level, f, ROLL_V * dt + 4)
        self.vx = f * ROLL_V
        local x0 = self.x
        self:applyGravity(level, dt)
        self:moveAndCollide(level, self.vx * dt, self.vy * dt)
        self.facing = f
        if self.state ~= 'roll' then return true end                  -- (un trampolín lo lanzó)
        if fallBurst(self, level) then return true end
        self:rollHits(level, f)
        self:slideFx(dt)
        if math.abs(self.x - x0) < ROLL_V * dt * 0.5 then              -- (una pared: rebota y sigue al otro lado)
            self.facing, self.vx, self.swept = -f, -f * ROLL_V, {}
            Sound.play('snowballBonk', 1.1, 0.7)
            self:wallBonk(level, f, true)
        end
        if t >= ROLL_MAX then self.state, self.deadTimer = 'brake', 0 end    -- (cansada: frena y se marea)
        return true

    elseif st == 'brake' then
        self.vx = self.vx * math.max(0, 1 - 5 * dt)
        local vx0 = self.vx
        self:applyGravity(level, dt)
        self:moveAndCollide(level, self.vx * dt, self.vy * dt)
        self.facing = f
        if self.vx ~= vx0 then self.vx = 0 end
        if fallBurst(self, level) then return true end
        if t >= BRAKE_T and self.onGround then self.vx = 0; self:daze() end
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
    if BALL[st] or st == 'dead_fling' then
        -- la bola: gira de 90 en 90 grados según lo que ha rodado (la x); a punto de desenroscarse, tiembla
        local q = math.floor(self.x / STEP_PX) % 4
        local ox = 0
        if st == 'ball' and t >= BALL_T - WARN_T then ox = (math.floor(t * 24) % 2 == 0) and S or -S end
        sh:drawFrame(sh:frameN('ball', 1), x + ox, feet - (FH - BALL_CY) * S, q * math.pi / 2, S * f, S, 0.5, BALL_CY / FH)
    elseif st == 'stunned' or st == 'dizzy' then
        local ox = (st == 'dizzy' and math.floor(t * 8) % 2 == 0) and S or 0       -- (patalea)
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
    description = 'Cochinilla acorazada de todas las islas. Anda; de lado quita 1. Pisarla la enrosca en una BOLA '
               .. 'inofensiva; tocarla de lado la PATEA: rueda y rebota en las paredes, derriba enemigos, patea bombas y '
               .. 'rompe muros agrietados (y de lado te quita 1). Pisarla rodando (o al rato de rodar) la deja MAREADA: '
               .. 'pisada entonces muere; si no, se levanta y sigue andando. Un ground pound la mata.',
    traits = { wantsLevel = true, isleSkin = true },
    defaults = { movement = 'walk', speed = 40, points = 20, onTouch = 'hurt', stompable = true },
    hide = { 'attach', 'dropOnSight', 'detectRange', 'flyMode', 'flyRange', 'bobAmp', 'stompable', 'onTouch' },
    props = {
        { key = 'skin', kind = 'enum', label = 'Aspecto', group = G, default = 'auto', options = skinOpts,
          help = 'Auto: el de la isla, según el fondo del nivel' },
    },
    editor = { sprite = 'assets/images/enemies/rollbug/pradera-Sheet.png', frameW = FW },
}
