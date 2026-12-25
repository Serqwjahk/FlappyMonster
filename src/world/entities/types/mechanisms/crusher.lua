-- EL APLASTADOR (el usuario, 2026-12-24; docs/design/puzzle-rooms.md § 5): un cubo de cara feliz, SIN FÍSICA (ni gravedad,
-- ni viento, ni cintas), que el jugador coloca CASILLA A CASILLA:
--   * un cabezazo desde abajo lo sube una casilla (`onHeadBump`, PlayerCollision);
--   * un ground pound encima lo baja una, con el jugador montado (`onPound`, Interactions);
--   * andar contra su costado PUSH_T s, con los pies en algo A SU ALTURA, lo mueve una de lado (`pushBy`, PlayerCollision):
--     una casilla más alto que el suelo del jugador es una pared (el usuario, 2026-12-24).
-- Atraviesa las plataformas que se cruzan; lo para todo lo sólido (`cellFree`). Si no puede moverse, tiembla y suena sordo.
-- Su Activador lo LANZA cada vez que cambia: se enfurece ANGRY_T s y embiste hacia su flecha, casilla a casilla, rompiendo
-- los muros agrietados (Entity:ramInto) y los bloques rompibles, hasta que algo sólido lo para. Embistiendo NO es sólido:
-- quita 1 a cada jugador que toca (una vez) y lo atraviesa, y despide a los enemigos. Al parar encima de un jugador espera
-- (`settle`) a que salga para volver a ser sólido. Estados: rest → slide → rest; rest → angry → charge → [settle →] rest.
-- Si lo para un ACTIVADOR, lo golpea como un cabezazo (`hitAhead`; idea del usuario, 2026-12-25): una cosa pone en marcha otra.
-- Si lo que tiene delante es OTRO embistiendo, que solo pasa por ahí, lo espera (`waits`) en vez de pararse para siempre (revisión de la 0.6.70:
-- dos que se cruzaban dejaban al segundo de peldaño junto a la salida).
-- Al ROMPER UN MURO AGRIETADO explota (`burst`) y desaparece, sin dañar a nadie: así no estorba en el paso que acaba de abrir
-- (el usuario, 2026-12-24). El reinicio de su sala lo vuelve a crear.
-- `cc`, `cr` = la casilla en la que está (o a la que va): dos Aplastadores nunca van a la misma. Solo se mueve donde se
-- decide la partida (`level.canBreak`): los niveles de puzles son de un jugador.
-- Arte: assets/images/mechanisms/crusher/ (tools/art/world/make_crusher.py). Sonidos: tools/sounds/crusher.py.
local Entity = require 'src/world/entities/base/Entity'
local TileTypes = require 'src/world/tiles/TileTypes'
local SpriteStrip = require 'src/fx/SpriteStrip'
local Rooms = require 'src/world/systems/Rooms'

local Crusher = Entity.extend(Entity, { debugColor = { 1, 0.8, 0.3 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
Crusher.solidFull  = true
Crusher.takesCell  = true            -- (`flying` — no cae — pero ocupa su sitio: nada reaparece dentro — Level:boxTaken)
Crusher.moves      = true            -- (quien va encima se mueve con él: Entities.solidBodies)
Crusher.wantsLevel = true

local T, S     = TILE_PX, GUMMY_SCALE
local PUSH_T   = 0.2                 -- s empujando de lado para que se mueva
local SLIDE_T  = 0.15                -- s que tarda una casilla
local STUCK_T  = 0.25                -- s de temblor cuando no puede
local ANGRY_T  = 0.4                 -- s de aviso antes de embestir
local CHARGE_V = 900                 -- px/s embistiendo
local FLOOR    = 4                   -- px: su base y los pies de quien lo empuja, a la misma altura
local INSET    = 4                   -- px: las muestras de una casilla no tocan las de al lado
local DIRS = { right = { 1, 0 }, left = { -1, 0 }, up = { 0, -1 }, down = { 0, 1 } }
local ARROW = { right = 1, left = 2, up = 3, down = 4 }
Crusher.PUSH_T, Crusher.SLIDE_T, Crusher.ANGRY_T, Crusher.CHARGE_V = PUSH_T, SLIDE_T, ANGRY_T, CHARGE_V

function Crusher.sizePx() return T, T end

function Crusher:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.outerW, self.outerH, self.innerW, self.innerH = T, T, T, T
    self.dir = DIRS[self.props.dir] and self.props.dir or 'right'
    self.cc, self.cr = self.col, self.row
    self.x, self.y = (self.cc - 0.5) * T, (self.cr - 0.5) * T
    self.state, self.deadTimer = 'rest', 0
    self.pushT, self.stuckT = 0, 0
    self.lastSig, self.swept, self.hitPa = nil, nil, nil
end

function Crusher:getOuterBounds(into) return Entity.box(into, self.x - T / 2, self.y - T / 2, T, T) end
function Crusher:getInnerBounds(into) return self:getOuterBounds(into) end
function Crusher:isSolidBody() return self.alive and self.state ~= 'charge' and self.state ~= 'settle' end
function Crusher:canBeStomped() return false end
function Crusher:canBeKnocked() return false end
function Crusher:canBeLaunched() return false end
function Crusher:canFreeze() return false end
function Crusher:canBeEaten() return false end
function Crusher:isBodyDisabled() return true end
function Crusher:collect() return false end

local function overlap(a, b) return a.x < b.x + b.w and a.x + a.w > b.x and a.y < b.y + b.h and a.y + a.h > b.y end
local EB, PB = {}, {}
-- (una consulta sin efectos: el golpe se apunta en onHurtPlayer)
function Crusher:interact(pa)
    if self.state ~= 'charge' or (self.hitPa and self.hitPa[pa]) then return nil end
    if overlap(self:getOuterBounds(EB), pa:getOuterBounds(PB)) then return 'hurt', 1, 'hazard', { part = 'dash' } end
end
function Crusher:onHurtPlayer(pa) self.hitPa = self.hitPa or {}; self.hitPa[pa] = true end

-- ── Dónde cabe ──────────────────────────────────────────────────────────────────
-- ¿Hay algo sólido en la casilla? Tiles (los de un solo sentido no), cuerpos sólidos, otro Aplastador que esté o vaya
-- a ella, el borde de su sala y, colocándolo (no embistiendo), jugadores y enemigos: no se mete encima de nadie
-- (`swept` = embistiendo: lo que ya ha despedido no lo para). Si es una entidad con casilla, la 2.ª respuesta es cuál
function Crusher:cellFree(level, c, r, swept)
    if c < 1 or r < 1 or c > level.tileW or r > level.tileH then return false end
    local rm = Rooms.of(level, self)                          -- (nunca sale de su sala)
    if rm and not Rooms.containsCell(rm, c, r) then return false end
    local x0, y0 = (c - 1) * T, (r - 1) * T
    for i = 0, 2 do
        for j = 0, 2 do
            local x, y = x0 + INSET + i * (T / 2 - INSET), y0 + INSET + j * (T / 2 - INSET)
            if level:collisionAt(x, y) then return false end
            local o = level:bodyAt(x, y, self)
            -- (la lista de cuerpos es del principio del paso: lo que acaba de romper aún está en ella)
            if o and not o.oneway and not (swept and swept[o]) and not (o.isSolidBody and not o:isSolidBody()) then return false end
        end
    end
    for _, e in ipairs(level.liveEntities or {}) do
        if e ~= self and e.alive and e.cc == c and e.cr == r then return false, e end
    end
    return swept ~= nil or not level:boxTaken(x0 + INSET, y0 + INSET, T - 2 * INSET, T - 2 * INSET, self)
end

-- Una casilla hacia (dc, dr). false = no cabe (tiembla)
function Crusher:tryMove(level, dc, dr)
    if self.state ~= 'rest' or not level or level.canBreak == false then return false end
    if not self:cellFree(level, self.cc + dc, self.cr + dr) then
        self.stuckT = STUCK_T
        Sound.play('crusherStuck')
        return false
    end
    self.fromX, self.fromY = self.x, self.y
    self.cc, self.cr = self.cc + dc, self.cr + dr
    self.state, self.deadTimer, self.stuckT = 'slide', 0, 0
    Sound.play('crusherPush')
    return true
end

-- ── Lo que le hace el jugador ───────────────────────────────────────────────────
function Crusher:onHeadBump(pa, level) self:tryMove(level, 0, -1) end

-- Dos juntos: solo el que está bajo el centro del jugador; con el centro en el aire, el que lo sostiene
function Crusher:onPound(pa)
    local level = self.levelRef
    local b, ob = self:getOuterBounds(), pa:getOuterBounds()
    if math.abs(ob.y + ob.h - b.y) > 4 or ob.x + ob.w <= b.x or ob.x >= b.x + b.w then return false end
    if not (pa.x >= b.x and pa.x < b.x + b.w) then
        if pa.standBody ~= self then return true end
        local under = level and level:bodyAt(pa.x, b.y + 8, self)
        if under and under.onPound then return true end
    end
    self:tryMove(level, 0, 1)
    return true
end

-- Andando contra su costado (cada paso): apunta hacia dónde; se decide en updateCustom. 0 = el jugador se queda en su cara
function Crusher:pushBy(pa, dx)
    local b, ob = self:getOuterBounds(EB), pa:getOuterBounds(PB)
    if math.abs(ob.y + ob.h - (b.y + b.h)) > FLOOR then return 0 end
    self.pushDir = dx > 0 and 1 or -1
    if self.state == 'rest' then pa.pushPoseT = 0.15 end
    return 0
end

function Crusher:stepPush(dt, level)
    local dir = self.pushDir
    self.pushDir = nil
    if not dir or dir ~= self.lastPush then self.pushT, self.pushDone = 0, false end
    self.lastPush = dir
    if not dir or self.state ~= 'rest' or self.pushDone then return end
    self.pushT = self.pushT + dt
    if self.pushT >= PUSH_T - 1e-6 then
        self.pushT = 0
        if not self:tryMove(level, dir, 0) then self.pushDone = true end      -- (un golpe sordo por empujón)
    end
end

-- ── Lanzado ─────────────────────────────────────────────────────────────────────
-- ¿Cambió su Activador? El primer paso solo apunta cómo estaba (recolocado con él en ON no sale solo)
function Crusher:fired(level)
    local sig = level:signal(self.props.id or 1)
    local was = self.lastSig
    self.lastSig = sig
    return was ~= nil and sig ~= was and level.canBreak ~= false
end

-- Roto el muro: explota (solo se ve: ni daña ni rompe nada más)
function Crusher:burst()
    self.alive, self.state, self.deadTimer = false, 'burst', 0
    Sound.play('crusherBoom')
    Entity.emitFx('crusher_burst', self.x, self.y)
    Entity.emitFx('shake_small', self.x, self.y)
end

-- Lo que rompe en la casilla de delante, y si puede entrar en ella
function Crusher:breakAhead(level, dx, dy)
    local c, r = self.cc + dx, self.cr + dy
    if self:ramInto(level, dx ~= 0 and dx or dy, INSET * 2, dy ~= 0 and 'y' or nil) then self:burst(); return false end
    if TileTypes.hitBreaks(level:getDef(c, r)) and level:breakTile(c, r) then
        Entity.emitFx('block_break', (c - 1) * T, (r - 1) * T)
    end
    return self:cellFree(level, c, r, self.swept)
end

-- ¿`who` es otro que también embiste (y no me está esperando a mí, él o a quien él espera: de frente o en corro se paran)?
local function passingBy(who, me)
    if not who or who.def ~= me.def or who.state ~= 'charge' then return false end
    local w = who
    for _ = 1, 64 do
        w = w.waits
        if w == me then return false end
        if not w then return true end
    end
    return false
end

function Crusher:stepCharge(dt, level)
    local dx, dy = DIRS[self.dir][1], DIRS[self.dir][2]
    local left = CHARGE_V * dt
    self.waits = nil
    while true do
        -- (despide a los enemigos y a lo ligero que tiene delante)
        local b = self:getOuterBounds(EB)
        local ahead = left + INSET
        self:sweepAhead(level, { x = b.x + math.min(0, dx * ahead), y = b.y + math.min(0, dy * ahead) + 2,
                                 w = b.w + math.abs(dx) * ahead, h = b.h + math.abs(dy) * ahead - 4 },
                        dx ~= 0 and dx or 1, self.swept, 380, -260)
        local tx, ty = (self.cc - 0.5) * T, (self.cr - 0.5) * T
        local d = math.abs(tx - self.x) + math.abs(ty - self.y)
        if d > left then
            self.x, self.y = self.x + dx * left, self.y + dy * left
            return
        end
        self.x, self.y, left = tx, ty, left - d
        local free, who = self:breakAhead(level, dx, dy)
        if not free then
            if not self.alive then return end
            if passingBy(who, self) then self.waits = who; return end
            self:hitAhead(level, dx, dy)
            self.state, self.deadTimer = 'settle', 0
            Sound.play('crusherSlam')
            Entity.emitFx('shake_small', self.x, self.y)
            return
        end
        self.cc, self.cr, self.ran = self.cc + dx, self.cr + dy, true
    end
end

-- Lo que lo ha parado: un Activador de SU sala se golpea. Solo si ha cogido carrera (`ran`: una casilla al menos): así dos, cada uno contra
-- el Activador del otro, no se lanzan sin fin. El suyo propio tampoco lo relanza: el cambio le llega parándose (`settle`)
function Crusher:hitAhead(level, dx, dy)
    local c, r = self.cc + dx, self.cr + dy
    local rm = Rooms.of(level, self)
    if self.ran and level:getDef(c, r).toggle and (not rm or Rooms.containsCell(rm, c, r)) then level:hitTile(c, r, 'head') end
end

-- Parado: vuelve a ser sólido cuando no tiene a ningún jugador dentro (nunca lo aplasta ni lo mueve de sitio)
function Crusher:stepSettle(level)
    local b = self:getOuterBounds(EB)
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false and overlap(b, pa:getOuterBounds(PB)) then return end
    end
    self.state, self.deadTimer, self.swept, self.hitPa = 'rest', 0, nil, nil
end

function Crusher:updateCustom(dt, level)
    self.levelRef = level
    self.deadTimer = self.deadTimer + dt
    self.stuckT = math.max(0, self.stuckT - dt)
    self:stepPush(dt, level)
    if self:fired(level) and self.state == 'rest' then
        self.state, self.deadTimer = 'angry', 0
        Sound.play('crusherAngry')
    elseif self.state == 'angry' then
        if self.deadTimer >= ANGRY_T - 1e-6 then self.state, self.deadTimer, self.swept, self.hitPa, self.ran = 'charge', 0, {}, nil, false end
    elseif self.state == 'charge' then self:stepCharge(dt, level)
    elseif self.state == 'settle' then self:stepSettle(level)
    elseif self.state == 'slide' then
        local tx, ty = (self.cc - 0.5) * T, (self.cr - 0.5) * T
        local k = math.min(1, self.deadTimer / SLIDE_T)
        self.x = self.fromX + (tx - self.fromX) * k
        self.y = self.fromY + (ty - self.fromY) * k
        if k >= 1 then self.x, self.y, self.state, self.deadTimer = tx, ty, 'rest', 0 end
    end
    return true
end

-- ── Red ─────────────────────────────────────────────────────────────────────────
function Crusher:netAtRest() return self.state == 'rest' and self.cc == self.col and self.cr == self.row end
function Crusher:netRest() self:init() end

-- ── Dibujo ──────────────────────────────────────────────────────────────────────
local body, arrows
function Crusher.loadAssets()
    if body then return end
    body = SpriteStrip.load('assets/images/mechanisms/crusher/crusher-Sheet.png', 16)
    arrows = SpriteStrip.load('assets/images/mechanisms/crusher/arrow-Sheet.png', 8)
end

local LOOK = { slide = 2, charge = 4 }
-- (cuadros: 1 feliz, 2 empujado, 3 y 4 furioso, 5 atascado)
function Crusher:frameNow()
    if self.stuckT > 0 then return 5 end
    if self.state == 'angry' then return math.floor(self.deadTimer * 16) % 2 == 0 and 3 or 4 end
    return LOOK[self.state] or 1
end

local function drawAt(frame, dir, x, y, k)
    Crusher.loadAssets()
    love.graphics.setColor(1, 1, 1, 1)
    body:draw(frame, x, y, 0, k, k)
    arrows:draw(ARROW[dir] or 1, x, y + 3 * k, 0, k, k)              -- (hacia dónde sale lanzado, en la barriga)
end

function Crusher:render(camX, camY)
    local dx = 0
    if self.stuckT > 0 or self.state == 'angry' then dx = (math.floor(self.deadTimer * 30) % 2 == 0) and -2 or 2 end
    drawAt(self:frameNow(), self.dir, math.floor(self.x - camX) + dx, math.floor(self.y - camY), S)
end

return {
    name = 'crusher', label = 'Aplastador', category = 'Mecanismos', class = Crusher,
    description = 'Cubo sin gravedad que el jugador empuja casilla a casilla (cabezazo: sube; ground pound: baja; andando: de '
               .. 'lado). Su Activador conectado lo LANZA hacia su flecha: rompe bloques rompibles y, al romper un muro agrietado, explota. '
               .. 'Ponlo dentro de una Sala de puzle para que se pueda recolocar.',
    defaults = { movement = 'static' }, hide = 'all',
    activatable = true, needsLink = true,
    props = {
        { key = 'dir', kind = 'enum', label = 'Sale hacia', group = 'Aplastador', default = 'right',
          options = { { value = 'right', label = 'Derecha' }, { value = 'left', label = 'Izquierda' },
                      { value = 'up', label = 'Arriba' }, { value = 'down', label = 'Abajo' } },
          help = 'Al lanzarlo su Activador. La flecha de su barriga lo enseña' },
    },
    editor = { draw = function(x, y, s)
        drawAt(1, 'right', x + s / 2, y + s / 2, s / 16)
    end },
}
