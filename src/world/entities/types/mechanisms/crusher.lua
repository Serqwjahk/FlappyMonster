-- EL APLASTADOR (el usuario, 2026-12-24; docs/design/puzzle-rooms.md § 5): un cubo de cara feliz, SIN FÍSICA, que el jugador coloca CASILLA A
-- CASILLA a cabezazos, a ground pounds y andando contra él: todo eso es de la base (base/CellBlock.lua, que comparte con el Bloque esquina).
-- Su Activador lo LANZA cada vez que cambia: se enfurece ANGRY_T s y embiste hacia su flecha, casilla a casilla, rompiendo
-- los muros agrietados (Entity:ramInto) y los bloques rompibles, hasta que algo sólido lo para. Embistiendo NO es sólido:
-- quita 1 a cada jugador que toca (una vez; al que estaba de pie encima al salir, no; tampoco si pasa por la fila de encima de la suya: solo le roza las antenas) y lo atraviesa, y despide a los enemigos. Al parar encima de un jugador espera
-- (`settle`) a que salga para volver a ser sólido. Estados: rest → slide → rest; rest → angry → charge → [settle →] rest.
-- Si lo para un ACTIVADOR, lo golpea como un cabezazo (`hitAhead`; idea del usuario, 2026-12-25): una cosa pone en marcha otra.
-- Si lo que tiene delante es OTRO embistiendo, que solo pasa por ahí, lo espera (`waits`) en vez de pararse para siempre (revisión de la 0.6.70:
-- dos que se cruzaban dejaban al segundo de peldaño junto a la salida).
-- Un BLOQUE ESQUINA (corner.lua) lo gira: `run` = hacia dónde va ahora; `dir`, su flecha, no cambia (`cornerAhead`).
-- Al ROMPER UN MURO AGRIETADO explota (`burst`) y desaparece, sin dañar a nadie: así no estorba en el paso que acaba de abrir
-- (el usuario, 2026-12-24). El reinicio de su sala lo vuelve a crear.
-- GEMELOS (prop `twin`; la regla, en la base): llevan gorro y bufanda del color de su pareja; el que no tiene Activador, un copo en vez de flecha.
-- De HIERRO (rasgo `magnetic`; la regla, en la base): un imán encendido lo llama. Lanzarlo puede más que el imán. El que nadie lanza, en una sala con
-- imanes, lleva una tuerca en vez de flecha.
-- En una zona de gravedad va a donde va EL POLVO (rasgo `dusty`; la regla, en la base). El que nadie lanza, en una sala con zonas, lleva una mota en vez de flecha.
-- Arte: assets/images/mechanisms/crusher/ (tools/art/world/make_crusher.py). Sonidos: tools/sounds/crusher.py.
local Entity = require 'src/world/entities/base/Entity'
local CellBlock = require 'src/world/entities/base/CellBlock'
local TileTypes = require 'src/world/tiles/TileTypes'
local SpriteStrip = require 'src/fx/SpriteStrip'
local Rooms = require 'src/world/systems/Rooms'

local Crusher = Entity.extend(CellBlock)
Crusher.magnetic = true              -- (los imanes lo llaman: la regla, en la base)
Crusher.dusty    = true              -- (y el polvo de estrellas se lo lleva: ídem)
Crusher.voices = { pulled = { 'crusherStrain', loop = true, volume = 0.6, when = function(self) return self.pressing end } }      -- (aprieta contra alguien)

local T, S     = TILE_PX, GUMMY_SCALE
local ANGRY_T  = 0.4                 -- s de aviso antes de embestir
local CHARGE_V = 900                 -- px/s embistiendo
local INSET    = CellBlock.INSET
local GRAZE    = CellBlock.GRAZE     -- px de cabeza que puede rozar al pasar por la fila de encima sin que sea un golpe
local CHAIN    = 32                  -- (esquinas pegadas que se miran de una vez)
local DIRS = { right = { 1, 0 }, left = { -1, 0 }, up = { 0, -1 }, down = { 0, 1 } }
local ARROW = { right = 1, left = 2, up = 3, down = 4 }
Crusher.ANGRY_T, Crusher.CHARGE_V = ANGRY_T, CHARGE_V

function Crusher:init()
    CellBlock.init(self)
    self.dir = DIRS[self.props.dir] and self.props.dir or 'right'
    self.run, self.turning, self.seen = self.dir, nil, nil
    self.lastSig, self.swept, self.hitPa = nil, nil, nil
end

function Crusher:isSolidBody() return self.alive and self.state ~= 'charge' and self.state ~= 'settle' end

local function overlap(a, b) return a.x < b.x + b.w and a.x + a.w > b.x and a.y < b.y + b.h and a.y + a.h > b.y end
local EB, PB = {}, {}
-- (una consulta sin efectos: el golpe se apunta en onHurtPlayer)
function Crusher:interact(pa)
    if self.state ~= 'charge' or (self.hitPa and self.hitPa[pa]) then return nil end
    local b, p = self:getOuterBounds(EB), pa:getOuterBounds(PB)
    if not overlap(b, p) or (DIRS[self.run][1] ~= 0 and b.y + b.h - p.y < GRAZE) then return nil end      -- (por la fila de encima solo le roza las antenas)
    return 'hurt', 1, 'hazard', { part = 'dash' }
end
function Crusher:onHurtPlayer(pa) self.hitPa = self.hitPa or {}; self.hitPa[pa] = true end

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

-- ¿Podría seguir por la casilla (c, r) yendo hacia `run`? Libre, algo que rompe, otro que solo pasa, o una esquina que a su vez tenga salida
function Crusher:canGo(level, c, r, run, n)
    local free, who = self:cellFree(level, c, r, self.swept)
    if free or TileTypes.hitBreaks(level:getDef(c, r)) then return true end
    if not who then return false end
    if who.turn then return n < CHAIN and self:wayOut(level, who, run, n + 1) ~= nil end
    return passingBy(who, self) or (who.givesToRam ~= nil and who:givesToRam())
end

-- Por dónde saldría de la esquina `who` yendo hacia `run`; nil = es una pared: por detrás, moviéndose, con la salida tapada, o ya pasó por ella
-- hacia ahí en este viaje (un corro)
function Crusher:wayOut(level, who, run, n)
    local out = who.state == 'rest' and who:turn(run)
    if not out or self.seen[who.cc .. ',' .. who.cr .. out] then return nil end
    return self:canGo(level, who.cc + DIRS[out][1], who.cr + DIRS[out][2], out, n) and out or nil
end

-- Lo que tiene delante es una esquina: hacia dónde girará dentro; true = espera (otro la está cruzando); nil = lo para
function Crusher:cornerAhead(level, who)
    if not (who and who.turn) then return nil end
    for _, e in ipairs(level.liveEntities or {}) do
        if e ~= self and e ~= who and e.alive and e.cc == who.cc and e.cr == who.cr then
            if passingBy(e, self) then self.waits = e; return true end
            return nil
        end
    end
    local out = self:wayOut(level, who, self.run, 1)
    if out then self.seen[who.cc .. ',' .. who.cr .. out] = true end
    return out
end

function Crusher:stepCharge(dt, level)
    local dx, dy = DIRS[self.run][1], DIRS[self.run][2]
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
        if self.turning then
            self.run, self.turning, self.inside = self.turning, nil, true
            dx, dy = DIRS[self.run][1], DIRS[self.run][2]
            Sound.play('cornerTurn')
        end
        local free, who = self:breakAhead(level, dx, dy)
        if not free then
            if not self.alive then return end
            if passingBy(who, self) then self.waits = who; return end
            local out = self:cornerAhead(level, who)
            if out == true then return end
            self.turning = out
        end
        if not free and not self.turning then
            -- (se cerró la salida con él dentro de la esquina: espera ahí; si es otro que lo espera a él, ese se para: `waits`)
            if self.inside then self.waits = who; return end
            self:hitAhead(level, dx, dy)
            self.state, self.deadTimer = 'settle', 0
            Sound.play('crusherSlam')
            Entity.emitFx('shake_small', self.x, self.y)
            return
        end
        self.cc, self.cr, self.ran, self.inside = self.cc + dx, self.cr + dy, true, false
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
    local hit, was = self:fired(level), self.state
    self.busy = hit                                          -- (lanzado en el mismo paso en que un imán se lo iba a llevar: sale lanzado)
    self:updateBlock(dt, level)
    if hit and was == 'rest' and self.state == 'rest' then
        self.state, self.deadTimer = 'angry', 0
        self.holder = nil                                    -- (se suelta: al parar, el imán que lo vea se lo vuelve a llevar)
        Sound.play('crusherAngry')
    elseif hit and was == 'pulled' then self:shiver('crusherStuck')      -- (de camino a un imán no se deja lanzar: se queja)
    elseif self.state == 'angry' then
        if self.deadTimer >= ANGRY_T - 1e-6 then
            self.state, self.deadTimer, self.swept, self.hitPa, self.ran = 'charge', 0, {}, nil, false
            self.run, self.turning, self.inside, self.seen = self.dir, nil, false, {}
            -- (quien estaba de pie encima se queda sin suelo, pero no recibe el golpe: su sitio es ese después de bajarlo a culetazos)
            for _, pa in ipairs(level.players or {}) do if pa.onGround and pa.standBody == self then self:onHurtPlayer(pa) end end
        end
    elseif self.state == 'charge' then self:stepCharge(dt, level)
    elseif self.state == 'settle' then self:stepSettle(level) end
    return true
end

-- ── Dibujo ──────────────────────────────────────────────────────────────────────
local body, arrows, wool
local badges = {}                    -- (lo que lleva en la barriga quien no tiene flecha)
function Crusher.loadAssets()
    if body then return end
    body = SpriteStrip.load('assets/images/mechanisms/crusher/crusher-Sheet.png', 16)
    arrows = SpriteStrip.load('assets/images/mechanisms/crusher/arrow-Sheet.png', 8)
    wool = SpriteStrip.load('assets/images/mechanisms/crusher/twin-Sheet.png', 16)
    for _, b in ipairs({ 'flake', 'iron', 'mote' }) do badges[b] = SpriteStrip.load('assets/images/mechanisms/crusher/' .. b .. '.png', 8) end
end

local LOOK = { slide = 2, pulled = 2, charge = 4 }
-- (cuadros: 1 feliz, 2 empujado, 3 y 4 furioso, 5 atascado, 6 apretando)
function Crusher:frameNow()
    if self.stuckT > 0 then return 5 end
    if self.pressing then return 6 end
    if self.state == 'angry' then return math.floor(self.deadTimer * 16) % 2 == 0 and 3 or 4 end
    return LOOK[self.state] or 1
end

-- ¿Lo mueve algún Activador? (un gemelo puede estar solo para imitar a su hermano)
function Crusher:hasSwitch(level)
    if self.linked == nil and level then
        self.linked = false
        for _, l in ipairs(level.links or {}) do if l.to == (self.props.id or 1) then self.linked = true end end
    end
    return self.linked ~= false
end

-- Lo que lo mueve en su sala, si no lo lanza nadie: 'iron' (hay imanes), 'mote' (hay zonas de gravedad) o false
local MOVES = { magnet = 'iron', gravityzone = 'mote' }
function Crusher:badge(level)
    if self.mark == nil and level then
        self.mark = false
        local rm = Rooms.of(level, self)
        for _, pl in ipairs(level.entities or {}) do
            local b = MOVES[pl.type]
            if b and self.mark ~= 'iron' and Rooms.of(level, pl) == rm then self.mark = b end
        end
    end
    return self.mark or false
end

-- (`twin` = su pareja, 0 = ninguna; sin `dir`, el copo de los gemelos o su `badge`)
local function drawAt(frame, dir, x, y, k, twin, badge)
    Crusher.loadAssets()
    love.graphics.setColor(1, 1, 1, 1)
    body:draw(frame, x, y, 0, k, k)
    if dir then arrows:draw(ARROW[dir] or 1, x, y + 3 * k, 0, k, k)  -- (hacia dónde sale lanzado, en la barriga)
    else badges[(twin or 0) > 0 and 'flake' or badge or 'iron']:draw(1, x, y + 3 * k, 0, k, k) end
    if (twin or 0) > 0 then wool:draw((twin - 1) % 3 + 1, x, y - 2 * k, 0, k, k) end
end

function Crusher:render(camX, camY)
    local dx = self:shakeX()
    if self.state == 'angry' then dx = (math.floor(self.deadTimer * 30) % 2 == 0) and -2 or 2 end
    local twin = self.props.twin or 0
    local badge = self:badge(self.levelRef)
    local arrow = self:hasSwitch(self.levelRef) or (twin == 0 and not badge)
    drawAt(self:frameNow(), arrow and self.dir or nil, math.floor(self.x - camX) + dx, math.floor(self.y - camY), S, twin, badge)
end

return {
    name = 'crusher', label = 'Aplastador', category = 'Mecanismos', class = Crusher,
    description = 'Cubo sin gravedad que el jugador empuja casilla a casilla (cabezazo: sube; ground pound: baja; andando: de '
               .. 'lado). Su Activador conectado lo LANZA hacia su flecha: rompe bloques rompibles y, al romper un muro agrietado, explota. '
               .. 'Ponlo dentro de una Sala de puzle para que se pueda recolocar.',
    defaults = { movement = 'static' }, hide = 'all',
    activatable = true, needsLink = function(p, mates) return (tonumber(p.twin) or 0) == 0 and not (mates and mates('magnet')) end,
    props = {
        { key = 'dir', kind = 'enum', label = 'Sale hacia', group = 'Aplastador', default = 'right',
          options = { { value = 'right', label = 'Derecha' }, { value = 'left', label = 'Izquierda' },
                      { value = 'up', label = 'Arriba' }, { value = 'down', label = 'Abajo' } },
          help = 'Al lanzarlo su Activador. La flecha de su barriga lo enseña' },
        { key = 'twin', kind = 'number', label = 'Pareja', group = 'Aplastador', default = 0, min = 0, max = 9, step = 1,
          help = 'Dos con el mismo número en la misma sala son GEMELOS: lo que le haces a uno lo hace el otro en espejo. 0 = ninguno' },
    },
    editor = { draw = function(x, y, s)
        drawAt(1, 'right', x + s / 2, y + s / 2, s / 16)
    end },
}
