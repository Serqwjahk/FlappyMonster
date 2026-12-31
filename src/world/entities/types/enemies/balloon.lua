-- GLOBO (types/enemies/balloon.lua): un globo con cara de TODAS las islas (diseño aprobado por el usuario el 2026-12-22,
-- docs/design/general-enemies-2026-12.md § C; docs/entities/enemies.md § Globo).
--   · Sube y baja despacio por su CARRIL vertical (prop `lane` casillas, un ciclo cada `period` s), sin atravesar nada.
--   · De lado hace daño (1). PISARLO te hace REBOTAR más alto que un salto (BOUNCE_K × el salto) y lo deja más PEQUEÑO;
--     al TERCER pisotón revienta (puntos). Un ground pound lo revienta a la primera.
--   · Es obstáculo y muelle a la vez: un nivel puede hacer que lo uses para subir, nunca para saltarse la mecánica del
--     nivel (docs/levels: no-bypass).
-- Los pisotones que lleva (`hits`) viajan en su netPack: el cliente online predice el rebote con la misma regla
-- (interact no tiene efectos; el conteo lo hace onBounced, en un jugador y en el servidor). Reaparecer lo infla de nuevo.
-- Arte: el conjunto `enemies/balloon` (assets/anim/enemies/balloon.json; tools/art/enemies/make_general_enemies.py
-- --apply), una VARIANTE por isla. Cada tamaño RESPIRA (idle, idle_mid, idle_small: se hincha y los ojos crecen con él;
-- el usuario: «la presión dentro es elevada», «respirar un poco más lento»), su aplastón (squash*) y el estallido (pop).
-- Todos los cuadros tienen el NUDO en el mismo punto: el ancla del dibujo; la cuerda cuelga por debajo.
local Entity       = require 'src/world/entities/base/Entity'
local Interactions = require 'src/world/entities/base/Interactions'
local Anim         = require 'src/fx/Anim'
local Isles        = require 'src/world/level/Isles'

local Balloon = Entity.extend(Entity, {
    debugColor = { 0.9, 0.5, 0.7 },
    hitbox = { outerW = 1, outerH = 1, innerW = 0.8, innerH = 0.8 },   -- (la de verdad la pone setSize según `hits`)
})

local S        = GUMMY_SCALE
local CW, CH, KY = 24, 30, 21           -- celda de la hoja y fila del nudo
local POPS_AT  = 3                      -- pisotones para reventarlo
local BOUNCE_K = 1.45                   -- × la velocidad de salto: el rebote (más alto que un salto)
local SQUASH_T = 0.25                   -- s aplastado tras un pisotón
-- Por tamaño (hits 0, 1, 2): caja en px (ancho, alto), px de arte del centro del cuerpo al nudo, nombres de animación
local SIZES = {
    { w = 60, h = 64, knot = 9, idle = 'idle',       squash = 'squash' },
    { w = 50, h = 54, knot = 7, idle = 'idle_mid',   squash = 'squash_mid' },
    { w = 42, h = 44, knot = 6, idle = 'idle_small', squash = 'squash_small' },
}

Balloon.SKINS = Isles.IDS
Balloon.noWings = true
Balloon.wantsLevel = true

local sheets = {}
function Balloon.loadAssets()
    if sheets.pradera then return end
    for _, id in ipairs(Balloon.SKINS) do sheets[id] = Anim.load('enemies/balloon', id ~= 'pradera' and id or nil) end
end
function Balloon.sizePx() return SIZES[1].w, SIZES[1].h end
function Balloon.skinFor(props, level)
    local id = Isles.of(level, props and props.skin)
    return sheets[id] and id or 'pradera'
end

function Balloon:setSize(hits)
    self.hits = math.max(0, math.min(POPS_AT - 1, hits or 0))
    local z = SIZES[self.hits + 1]
    self.outerW, self.outerH = z.w, z.h
    self.innerW, self.innerH = z.w - 10, z.h - 10
end

function Balloon:init()
    self.props.stompable, self.props.onTouch = true, 'hurt'
    self:setSize(0)
    self.laneT = 0
    self.laneY = self.baseY or self.y
end

-- Sin efectos (el cliente la usa para predecir). Encima: rebota alto (el 3º pisotón, o un ground pound, lo revienta);
-- recién rebotado, mientras sube por dentro de su caja, no cuenta como tocarle de lado.
function Balloon:interact(pa)
    local r, a, b, c = Interactions.defaultCheck(pa, self)
    if r == 'stomp' then
        if pa.gpPhase == 'fall' or (self.hits or 0) >= POPS_AT - 1 then return 'stomp', a, b end
        return 'bounce', -math.abs(ADV_JUMP_VEL) * BOUNCE_K
    end
    if (r == 'hurt' or r == 'kill') and (pa.vy or 0) < 0 then
        local pb = pa:getOuterBounds()
        if pb.y + pb.h < self.y + self.outerH * 0.25 then return nil end
    end
    return r, a, b, c
end

function Balloon:onBounced(pa)
    self:setSize((self.hits or 0) + 1)
    self.state, self.deadTimer = 'squash', 0
    Sound.play('trampoline', 1.25 + 0.15 * self.hits, 0.8)
    Entity.emitFx('air_puff', self.x, self.y)
end

function Balloon:onStomp() Sound.play('balloonPop') end

-- (sube y baja a propósito: no está atascado — tools/tests/flyers —)
function Balloon:holdsStill() return true end

function Balloon:updateCustom(dt, level)
    local st = self.state
    if st ~= 'walk' and st ~= 'idle' and st ~= 'squash' then return false end
    self.levelRef = level
    self.vx, self.vy = 0, 0
    if st == 'squash' then
        self.deadTimer = self.deadTimer + dt
        if self.deadTimer >= SQUASH_T then self.state, self.deadTimer = 'walk', 0 end
    end
    -- el carril: un seno de `lane` casillas de alto alrededor de donde se colocó (empieza en el medio, subiendo)
    self.laneT = (self.laneT or 0) + dt
    local period = math.max(0.5, self.props.period or 4)
    local ty = (self.laneY or self.y) - math.sin(self.laneT * 2 * math.pi / period) * (self.props.lane or 3) * TILE_PX / 2
    if ty ~= self.y then self:moveAndCollide(level, 0, ty - self.y) end
    return true
end

-- ── Red: los pisotones que lleva (su tamaño) ─────────────────────────────────
function Balloon:netPack() return { self.hits or 0 } end
function Balloon:netApply(a, b, f)
    if b and b[1] ~= self.hits then self:setSize(b[1]) end
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
function Balloon:render(camX, camY)
    if self.state == 'reserve' then return end
    local sh = sheets[Balloon.skinFor(self.props, self.levelRef)]
    if not sh then return end
    local st, t = self.state, self.deadTimer or 0
    local z = SIZES[(self.hits or 0) + 1]
    local x = math.floor(self.x - camX)
    local y = math.floor(self.y - camY) + z.knot * S
    local fr
    if st == 'dead' then
        if t > 0.18 then return end                                    -- (el estallido: un instante y nada)
        fr = sh:frameN('pop', 1)
        y = math.floor(self.y - camY) + 9 * S
    elseif st == 'squash' then
        fr = sh:frameN(z.squash, 1)
    else
        -- respira: su propio reloj (desfasado por su casa, para que no respiren todos a la vez)
        local ph = (love.timer.getTime() + (self.home and self.home.x or 0) * 0.013)
        fr = sh:frameAt(z.idle, ph)
    end
    love.graphics.setColor(1, 1, 1, 1)
    sh:drawFrame(fr, x, y, 0, S, S, 0.5, KY / CH)
end

local G = 'Globo'
local skinOpts = { { value = 'auto', label = 'Auto' }, { value = 'pradera', label = 'Pradera' }, { value = 'costa', label = 'Costa' },
                   { value = 'fortaleza', label = 'Fortaleza' }, { value = 'nieve', label = 'Nieve' },
                   { value = 'cueva', label = 'Cueva' }, { value = 'volcan', label = 'Volcán' }, { value = 'jungla', label = 'Jungla' }, { value = 'estelar', label = 'Estelar' } }

return {
    name = 'balloon', label = 'Globo', category = 'Enemigos', class = Balloon,
    description = 'Globo con cara de todas las islas. Sube y baja por su carril. De lado hace daño; pisarlo te hace '
               .. 'REBOTAR más alto que un salto y lo deja más pequeño: al tercer pisotón revienta (un ground pound, a la primera).',
    traits = { wantsLevel = true, isleSkin = true },
    defaults = { movement = 'fly', speed = 0, bobAmp = 0, points = 20, onTouch = 'hurt', stompable = true },
    hide = { 'movement', 'attach', 'speed', 'startDir', 'turnAtEdges', 'flyMode', 'flyRange', 'bobAmp', 'pauses',
             'dropOnSight', 'detectRange', 'stompable', 'onTouch' },
    props = {
        { key = 'skin', kind = 'enum', label = 'Aspecto', group = G, default = 'auto', options = skinOpts,
          help = 'Auto: el de la isla, según el fondo del nivel' },
        { key = 'lane', kind = 'number', label = 'Recorrido vertical (casillas)', group = G, default = 3, min = 0, max = 10, step = 0.5,
          help = 'Cuánto sube y baja alrededor de donde se coloca. 0 = quieto' },
        { key = 'period', kind = 'number', label = 'Un ciclo cada (s)', group = G, default = 4, min = 1, max = 12, step = 0.5 },
    },
    editor = { sprite = 'assets/images/enemies/balloon/pradera-Sheet.png', frameW = CW },
}
