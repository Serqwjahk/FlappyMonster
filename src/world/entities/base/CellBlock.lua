-- LO QUE SE COLOCA CASILLA A CASILLA (el Aplastador — crusher.lua — y el Bloque esquina — corner.lua —; docs/gameplay/puzzle-rooms.md): un cubo
-- de una casilla, SIN FÍSICA (ni gravedad, ni viento, ni cintas), que el jugador mueve de una en una:
--   * un cabezazo desde abajo lo sube una casilla (`onHeadBump`, PlayerCollision), y con él a quien esté de pie encima, si le cabe la cabeza
--     (`riderUp`; el eco de la Campana te sube así: docs/design/puzzle-rooms-caves.md);
--   * un ground pound encima lo baja una, con el jugador montado (`onPound`, Interactions);
--   * andar contra su costado PUSH_T s, con los pies en algo A SU ALTURA, lo mueve una de lado (`pushBy`, PlayerCollision):
--     una casilla más alto que el suelo del jugador es una pared (el usuario, 2026-12-24).
-- Atraviesa las plataformas que se cruzan; lo para todo lo sólido (`cellFree`). Si no puede moverse, tiembla y suena sordo.
-- `cc`, `cr` = la casilla en la que está (o a la que va): dos nunca van a la misma. Solo se mueve donde se decide la partida (`level.canBreak`):
-- los niveles de puzles son de un jugador. Estados de la base: rest → slide → rest; rest → pulled → rest.
-- GEMELOS (docs/design/puzzle-rooms-mountains.md): dos del mismo tipo con el mismo número en `twin`, en la misma sala, son hermanos (`brother`): cada
-- casilla que mueves uno la hace el otro con izquierda y derecha cambiadas. Si él no puede, tiembla y el tuyo se mueve solo; si no puede el tuyo, no se
-- mueve ninguno; si él está a medias de algo, ninguno (así nunca cambian de distancia sin querer). Lanzados, cada uno va por su cuenta.
-- LOS IMANES (types/mechanisms/magnet.lua; docs/design/puzzle-rooms-frozen-coast.md), solo para quien tenga el rasgo `magnetic`: uno encendido, en línea y sin
-- muros en medio (`seenBy`) lo llama: PULL_T s de aviso y casilla a casilla hacia él (estado `pulled`). Una vez en marcha, llega, aunque se apague; se para
-- ante cualquiera (ante un jugador, también a mitad de casilla: nunca empuja ni hace daño), detrás de otro al que llama el mismo solo espera (`behind`), y se lleva a quien va encima. Mientras lo tiene uno (`holder`) no se deja mover. Con dos, se queda con el que
-- ya lo tenía; si no lo tenía ninguno, con el más cercano (a la misma distancia, el primero de la lista).
-- Un tipo nuevo: `updateBlock(dt, level)` en cada paso, y `canMove(level)` si a ratos no se deja mover.
local Entity = require 'src/world/entities/base/Entity'
local Rooms = require 'src/world/systems/Rooms'

local CellBlock = Entity.extend(Entity, { debugColor = { 1, 0.8, 0.3 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
CellBlock.solidFull  = true
CellBlock.takesCell  = true          -- (`flying` — no cae — pero ocupa su sitio: nada reaparece dentro — Level:boxTaken)
CellBlock.moves      = true          -- (quien va encima se mueve con él: Entities.solidBodies)
CellBlock.wantsLevel = true

local T        = TILE_PX
local PUSH_T   = 0.2                 -- s empujando de lado para que se mueva
local SLIDE_T  = 0.15                -- s que tarda una casilla
local STUCK_T  = 0.25                -- s de temblor cuando no puede
local PULL_T   = 0.5                 -- s de aviso antes de irse hacia un imán
local PULL_V   = 320                 -- px/s hacia él
local FLOOR    = 4                   -- px: su base y los pies de quien lo empuja, a la misma altura
local INSET    = 4                   -- px: las muestras de una casilla no tocan las de al lado
local NUDGE    = { 0, 8, -8, 16, -16, 24, -24, 32, -32, 40, -40 }      -- px que se corre a quien va encima para que quepa por un hueco de una casilla
CellBlock.PUSH_T, CellBlock.SLIDE_T, CellBlock.INSET, CellBlock.PULL_T, CellBlock.PULL_V = PUSH_T, SLIDE_T, INSET, PULL_T, PULL_V

function CellBlock.sizePx() return T, T end

function CellBlock:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.outerW, self.outerH, self.innerW, self.innerH = T, T, T, T
    self.cc, self.cr = self.col, self.row
    self.x, self.y = (self.cc - 0.5) * T, (self.cr - 0.5) * T
    self.state, self.deadTimer = 'rest', 0
    self.pushT, self.stuckT = 0, 0
    self.holder, self.warm, self.called = nil, 0, false
end

function CellBlock:getOuterBounds(into) return Entity.box(into, self.x - T / 2, self.y - T / 2, T, T) end
function CellBlock:getInnerBounds(into) return self:getOuterBounds(into) end
function CellBlock:isSolidBody() return self.alive end
function CellBlock:canBeStomped() return false end
function CellBlock:canBeKnocked() return false end
function CellBlock:canBeLaunched() return false end
function CellBlock:canFreeze() return false end
function CellBlock:canBeEaten() return false end
function CellBlock:isBodyDisabled() return true end
function CellBlock:collect() return false end
function CellBlock:interact() return nil end
function CellBlock:canMove() return not self.holder end

local EB, PB = {}, {}

-- ── Dónde cabe ──────────────────────────────────────────────────────────────────
-- ¿Hay algo sólido en la casilla? Tiles (los de un solo sentido no), cuerpos sólidos, otro Aplastador que esté o vaya
-- a ella, el borde de su sala y, colocándolo (no embistiendo), jugadores y enemigos: no se mete encima de nadie
-- (`swept` = embistiendo: lo que ya ha despedido no lo para; `gone` = quien se está yendo de ella: su hermano, o el jugador que sube con él).
-- Si lo tapa una entidad, la 2.ª respuesta es cuál
function CellBlock:cellFree(level, c, r, swept, gone)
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
            if o and o ~= gone and not o.oneway and not (swept and swept[o]) and not (o.isSolidBody and not o:isSolidBody()) then return false, o end
        end
    end
    for _, e in ipairs(level.liveEntities or {}) do
        if e ~= self and e.alive and e.cc == c and e.cr == r then return false, e end
    end
    return swept ~= nil or not level:boxTaken(x0 + INSET, y0 + INSET, T - 2 * INSET, T - 2 * INSET, self, gone)
end

-- Su hermano: el ÚNICO otro de su tipo con su número en su sala. Con uno explotado, o con tres iguales, no hay hermanos: es uno cualquiera
function CellBlock:brother(level)
    local n = self.props.twin or 0
    if n == 0 then return nil end
    local rm, found = Rooms.of(level, self), nil
    for _, e in ipairs(level.liveEntities or {}) do
        if e ~= self and e.alive and e.def == self.def and e.props.twin == n and Rooms.of(level, e) == rm then
            if found then return nil end
            found = e
        end
    end
    return found
end

function CellBlock:shiver(sound)
    self.stuckT = STUCK_T
    Sound.play(sound)
end

function CellBlock:slideBy(dc, dr)
    self.fromX, self.fromY = self.x, self.y
    self.cc, self.cr = self.cc + dc, self.cr + dr
    self.state, self.deadTimer, self.stuckT = 'slide', 0, 0
end

-- Subiendo: el jugador que está de pie encima y los px que hay que correrlo para que quepa una casilla más arriba. nil = nadie; false = no cabe
function CellBlock:riderUp(level)
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false and pa.onGround and pa.standBody == self then
            local b = pa:getOuterBounds(PB)
            for _, off in ipairs(NUDGE) do
                local ok = true
                for i = 0, 2 do
                    local x = b.x + off + 1 + i * (b.w - 2) / 2
                    -- (la cabeza, donde acabará; y el cuerpo, por donde se le corre)
                    if level:collisionAt(x, b.y - T + 2) or level:bodyAt(x, b.y - T + 2, self) or level:collisionAt(x, b.y - 2)
                       or level:bodyAt(x, b.y - 2, self) or level:collisionAt(x, b.y + b.h / 2) or level:bodyAt(x, b.y + b.h / 2, self) then ok = false; break end
                end
                if ok then return pa, off end
            end
            return false
        end
    end
    return nil
end

-- Una casilla hacia (dc, dr), y su hermano la suya en espejo. false = no cabe (tiembla); nil = su hermano está a medias: aún no
function CellBlock:tryMove(level, dc, dr)
    if self.state ~= 'rest' or not level or level.canBreak == false then return false end
    local bro = self:brother(level)
    if bro and bro.state ~= 'rest' then return nil end
    local rider, off
    if dr < 0 then rider, off = self:riderUp(level) end
    if rider == false or not self:canMove(level) or not self:cellFree(level, self.cc + dc, self.cr + dr, nil, rider) then
        self:shiver('crusherStuck')
        return false
    end
    if rider then rider.x = rider.x + off end
    self:slideBy(dc, dr)
    Sound.play('crusherPush')
    if bro then
        if bro:canMove(level) and bro:cellFree(level, bro.cc - dc, bro.cr + dr, nil, self) then bro:slideBy(-dc, dr)
        else bro:shiver('twinStuck') end
    end
    return true
end

-- ── Lo que le hace el jugador ───────────────────────────────────────────────────
-- (`echoHear`: la Campana del Eco escucha; su eco hará lo mismo con el que haya en esa casilla — types/mechanisms/echobell)
local function heard(self, level, how) if level and level.echoHear then level.echoHear(how, self) end end
function CellBlock:onHeadBump(pa, level)
    if pa then heard(self, level, 'bump') end
    self:tryMove(level, 0, -1)
end

-- Dos juntos: solo el que está bajo el centro del jugador; con el centro en el aire, el que lo sostiene
function CellBlock:onPound(pa)
    local level = self.levelRef
    local b, ob = self:getOuterBounds(), pa:getOuterBounds()
    if math.abs(ob.y + ob.h - b.y) > 4 or ob.x + ob.w <= b.x or ob.x >= b.x + b.w then return false end
    if not (pa.x >= b.x and pa.x < b.x + b.w) then
        if pa.standBody ~= self then return true end
        local under = level and level:bodyAt(pa.x, b.y + 8, self)
        if under and under.onPound then return true end
    end
    heard(self, level, 'pound')
    self:tryMove(level, 0, 1)
    return true
end

-- Andando contra su costado (cada paso): apunta hacia dónde; se decide en updateCustom. 0 = el jugador se queda en su cara
function CellBlock:pushBy(pa, dx)
    local b, ob = self:getOuterBounds(EB), pa:getOuterBounds(PB)
    if math.abs(ob.y + ob.h - (b.y + b.h)) > FLOOR then return 0 end
    self.pushDir = dx > 0 and 1 or -1
    if self.state == 'rest' then pa.pushPoseT = 0.15 end
    return 0
end

function CellBlock:stepPush(dt, level)
    local dir = self.pushDir
    self.pushDir = nil
    if not dir or dir ~= self.lastPush then self.pushT, self.pushDone = 0, false end
    self.lastPush = dir
    if not dir or self.state ~= 'rest' or self.pushDone then return end
    self.pushT = self.pushT + dt
    if self.pushT >= PUSH_T - 1e-6 then
        self.pushT = 0
        heard(self, level, dir > 0 and 'right' or 'left')
        if self:tryMove(level, dir, 0) == false then self.pushDone = true end      -- (un golpe sordo por empujón)
    end
end

-- ── Los imanes ──────────────────────────────────────────────────────────────────
-- ¿Lo ve ese imán, encendido? A cuántas casillas; nil = no: otra sala, fuera de su línea, o algo sólido en medio (otro que se deja llamar no tapa)
function CellBlock:seenBy(level, m)
    if not (m.alive and m.pulls) then return nil end
    local dc, dr = self.cc - m.col, self.cr - m.row
    local n = dc * m.dx + dr * m.dy
    if n < 1 or dc ~= m.dx * n or dr ~= m.dy * n then return nil end
    if not m:pulls(level) or Rooms.of(level, m) ~= Rooms.of(level, self) then return nil end
    for i = 1, n - 1 do
        local x, y = (m.col + m.dx * i - 0.5) * T, (m.row + m.dy * i - 0.5) * T
        if level:collisionAt(x, y) then return nil end
        local o = level:bodyAt(x, y, self)
        if o and not o.oneway and not o.magnetic then return nil end
    end
    return n
end

-- El imán que lo tiene
function CellBlock:magnetNow(level)
    if self.holder and self:seenBy(level, self.holder) then return self.holder end
    local best, bn
    for _, m in ipairs(level.liveEntities or {}) do
        local n = m.pulls and self:seenBy(level, m)
        if n and (not bn or n < bn) then best, bn = m, n end
    end
    return best
end

-- ¿Hay un jugador en los `d` px que va a recorrer hacia (dx, dy)? (se le ha metido delante a mitad de casilla)
function CellBlock:playerAhead(level, dx, dy, d)
    local x0, y0 = self.x - T / 2 + math.min(0, dx * d) + math.abs(dy) * 2, self.y - T / 2 + math.min(0, dy * d) + math.abs(dx) * 2
    local w, h = T + math.abs(dx) * d - math.abs(dy) * 4, T + math.abs(dy) * d - math.abs(dx) * 4
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false then
            local q = pa:getOuterBounds(PB)
            if q.x < x0 + w and q.x + q.w > x0 and q.y < y0 + h and q.y + q.h > y0 then return true end
        end
    end
    return false
end

function CellBlock:beside(m) return math.abs(self.cc - m.col) + math.abs(self.cr - m.row) <= 1 end

-- ¿Lo que tapa la casilla de delante es otro que va hacia el mismo imán?
function CellBlock:behind(who) return who ~= nil and who.state == 'pulled' and who.to == self.to end

function CellBlock:stepMagnet(dt, level)
    self.called = false
    -- (de camino cede ante los jugadores: el hueco que deja con una pared se cierra poco a poco, y a quien cae en él justo cuando casi no cabe,
    --  PlayerCollision lo daba por aplastado)
    self.yieldsToPlayers = self.state == 'pulled'
    if self.state == 'rest' then
        local m = self:magnetNow(level)
        if m ~= self.holder then self.holder, self.warm = m, m and PULL_T or 0 end
        if not m then return end
        self.warm = math.max(0, self.warm - dt)              -- (aunque aún no quepa: dos en fila salen casi a la vez)
        if self:beside(m) or not self:cellFree(level, self.cc - m.dx, self.cr - m.dy) then return end
        m:calling()
        if self.warm > 1e-6 then self.called = true; return end
        self.state, self.deadTimer, self.stuckT, self.to, self.cut = 'pulled', 0, 0, m, false
        self.cc, self.cr = self.cc - m.dx, self.cr - m.dy
        Sound.play('crusherPush')
    elseif self.state ~= 'pulled' then return end
    local m, left = self.to, PULL_V * dt
    m:calling()
    while true do
        local tx, ty = (self.cc - 0.5) * T, (self.cr - 0.5) * T
        local d = math.abs(tx - self.x) + math.abs(ty - self.y)
        -- (alguien se le pone delante a mitad de casilla: espera ahí, y luego solo acaba esa: si el imán sigue encendido, lo vuelve a llamar)
        if self:playerAhead(level, -m.dx, -m.dy, math.min(d, left) + 1) then self.called, self.cut = true, true; return end
        if d > left then self.x, self.y = self.x - m.dx * left, self.y - m.dy * left; return end
        self.x, self.y, left = tx, ty, left - d
        if self.cut then self.state, self.deadTimer = 'rest', 0; return end
        local free, who = self:cellFree(level, self.cc - m.dx, self.cr - m.dy)
        -- (el de delante aún no ha salido del todo de esa casilla: van en fila, y pararse sería arrancar otra vez en cada una)
        if not free and self:behind(who) then return end
        if self:beside(m) or not free then
            self.state, self.deadTimer = 'rest', 0
            Sound.play(self:beside(m) and 'magnetClank' or 'crusherStuck')
            return
        end
        self.cc, self.cr = self.cc - m.dx, self.cr - m.dy
    end
end

-- Cada paso: el imán que lo llame, lo que empujan de lado y, moviéndose, el deslizarse hasta su casilla
function CellBlock:updateBlock(dt, level)
    self.levelRef = level
    self.deadTimer = self.deadTimer + dt
    self.stuckT = math.max(0, self.stuckT - dt)
    if self.magnetic and not self.busy and level.canBreak ~= false then self:stepMagnet(dt, level) end
    self:stepPush(dt, level)
    if self.state ~= 'slide' then return end
    local tx, ty = (self.cc - 0.5) * T, (self.cr - 0.5) * T
    local k = math.min(1, self.deadTimer / SLIDE_T)
    self.x = self.fromX + (tx - self.fromX) * k
    self.y = self.fromY + (ty - self.fromY) * k
    if k >= 1 then self.x, self.y, self.state, self.deadTimer = tx, ty, 'rest', 0 end
end
function CellBlock:updateCustom(dt, level) self:updateBlock(dt, level); return true end

-- (lo que tiembla al dibujarse, en px)
function CellBlock:shakeX() return (self.stuckT > 0 or self.called) and ((math.floor(self.deadTimer * 30) % 2 == 0) and -2 or 2) or 0 end

-- ── Red ─────────────────────────────────────────────────────────────────────────
function CellBlock:netAtRest() return self.state == 'rest' and self.cc == self.col and self.cr == self.row end
function CellBlock:netRest() self:init() end

return CellBlock
