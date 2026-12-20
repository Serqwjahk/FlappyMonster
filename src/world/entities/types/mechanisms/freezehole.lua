-- EL AGUJERO QUE SE CONGELA (`freezehole`, 2026-12-20; Bajo el Hielo, docs/design/progression-ideas.md § 9: «el camino se
-- cierra detrás»; el usuario: congelado PARA SIEMPRE). Se pone en la casilla de la izquierda de un agujero en el hielo
-- (la fila de la superficie del agua) y abarca `width` casillas a la derecha.
--   * Un jugador que se TIRA por él (su centro pasa de encima de la superficie a debajo, dentro del agujero) lo arma: a
--     los FREEZE_T s una costra de hielo lo cierra y queda HIELO para siempre (las casillas copian el hielo de al lado, o
--     Hielo si no hay). Ya bajo el hielo no se vuelve a subir por donde se entró: hay que buscar otro agujero DELANTE.
--   * Nunca deja a nadie encerrado: si al cerrarse fuera la ÚLTIMA salida abierta de su agua (relleno de las casillas
--     de agua conectadas: ninguna otra con aire encima), no se cierra y vuelve a estar abierto. Tampoco se cierra con
--     alguien (jugador, enemigo, algo que se mueve) en sus casillas: espera.
--   * Salir hacia ARRIBA por él no lo cierra (solo tirarse).
-- Lo decide quien manda (un jugador, el servidor): las casillas nuevas van por brokenQueue ('set') a los clientes.
-- Estados: open → crust → sealed (sealed se envía; open está en reposo). Sonido iceFreeze; partículas ice_crack /
-- ice_freeze (sin imagen propia: el hielo que queda son las casillas del nivel).
local Entity     = require 'src/world/entities/base/Entity'
local TileCodec  = require 'src/world/tiles/TileCodec'

local Hole = Entity.extend(Entity, { debugColor = { 0.6, 0.9, 1 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })

local T = TILE_PX
local FREEZE_T = 1.5             -- s desde que alguien se tira hasta que se cierra
local MAX_FILL = 6000            -- casillas como mucho en el relleno del agua
Hole.FREEZE_T = FREEZE_T

function Hole.loadAssets() end
function Hole.sizePx() return T, T end

function Hole:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.c0 = self.col
    self.c1 = self.col + math.max(1, math.floor(tonumber(self.props.width) or 2)) - 1
    self.r = self.row
    self.x0, self.x1 = (self.c0 - 1) * T, self.c1 * T
    self.y0, self.y1 = (self.r - 1) * T, self.r * T
    self.x, self.y = (self.x0 + self.x1) / 2, (self.y0 + self.y1) / 2
    self.state, self.deadTimer = 'open', 0
    self.above = setmetatable({}, { __mode = 'k' })
end

function Hole:getOuterBounds(into) return Entity.box(into, self.x0, self.y0, self.x1 - self.x0, T) end
function Hole:getInnerBounds(into) return self:getOuterBounds(into) end
function Hole:isObstacle() return false end
function Hole:isGhost() return true end
function Hole:canBeStomped() return false end
function Hole:canBeKnocked() return false end
function Hole:canBePushed() return false end
function Hole:canFreeze() return false end
function Hole:canBeEaten() return false end
function Hole:canBeLaunched() return false end
function Hole:isBodyDisabled() return true end
function Hole:interact() return nil end
function Hole:collect() return false end
function Hole:onBlastHit() end
function Hole:onVoid() end
function Hole:netAtRest() return self.state == 'open' end
function Hole:netRest() self.state, self.deadTimer = 'open', 0 end
function Hole:render() end

-- ¿Agua en la casilla? / ¿aire (ni agua ni sólido)?
local function wet(level, c, r) return level:liquidOfCell(c, r) ~= nil end
local function air(level, c, r)
    return not wet(level, c, r) and level:getDef(c, r).collision ~= 'solid' and r >= 1
end

-- ¿Le queda a su agua OTRA salida (una casilla de agua con aire encima, fuera de este agujero)?
function Hole:otherExit(level)
    local seen, stack, n = {}, {}, 0
    for c = self.c0, self.c1 do stack[#stack + 1] = { c, self.r + 1 } end
    local W, H = level.tileW or 0, level.tileH or 0
    while #stack > 0 and n < MAX_FILL do
        local p = table.remove(stack)
        local c, r = p[1], p[2]
        local k = r * 65536 + c
        if not seen[k] and c >= 1 and c <= W and r >= 1 and r <= H and wet(level, c, r) then
            seen[k], n = true, n + 1
            local mine = r == self.r and c >= self.c0 and c <= self.c1
            if not mine and air(level, c, r - 1) then return true end
            stack[#stack + 1] = { c + 1, r }; stack[#stack + 1] = { c - 1, r }
            stack[#stack + 1] = { c, r + 1 }; stack[#stack + 1] = { c, r - 1 }
        end
    end
    return n >= MAX_FILL                   -- (agua enorme sin acabar de mirar: se da por buena)
end

local function overlap(a, b) return a.x < b.x + b.w and a.x + a.w > b.x and a.y < b.y + b.h and a.y + a.h > b.y end
local BB = {}
function Hole:occupied(level)
    local box = { x = self.x0, y = self.y0, w = self.x1 - self.x0, h = T }
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false and overlap(pa:getOuterBounds(), box) then return true end
    end
    for _, e in ipairs(level.liveEntities or {}) do
        if e ~= self and e.alive and not (e.isGhost and e:isGhost()) and overlap(e:getOuterBounds(BB), box) then return true end
    end
    return false
end

-- El hielo que lo cierra: el de al lado (izquierda, si no derecha), o Hielo
function Hole:iceRaw(level)
    for _, c in ipairs({ self.c0 - 1, self.c1 + 1 }) do
        local raw = level:getRaw(c, self.r)
        if raw and level:getDef(c, self.r).collision == 'solid' then return TileCodec.encode(TileCodec.id(raw), false) end
    end
    return TileCodec.encode(TILE_ICE, false)
end

function Hole:close(level)
    local raw = self:iceRaw(level)
    level.brokenQueue = level.brokenQueue or {}
    for c = self.c0, self.c1 do
        level:setTileRaw(c, self.r, raw)
        table.insert(level.brokenQueue, { c, self.r, raw, 'set' })
        Entity.emitFx('ice_freeze', (c - 0.5) * T, self.y0 + T / 2)
    end
    Sound.playAt('iceFreeze', self.x, self.y)
    self.state, self.deadTimer = 'sealed', 0
end

-- ¿Alguien se ha TIRADO por él este paso? (su centro, dentro de sus columnas: antes encima de la superficie, ahora debajo)
function Hole:dived(level)
    local hit = false
    for _, pa in ipairs(level.players or {}) do
        local inside = pa.x >= self.x0 - T * 0.25 and pa.x <= self.x1 + T * 0.25 and not pa.dying
        if inside and pa.y < self.y0 + T * 0.4 then
            self.above[pa] = true
        elseif inside and pa.y > self.y1 and self.above[pa] then
            self.above[pa] = nil
            hit = true
        elseif not inside or pa.y > self.y1 + T then
            self.above[pa] = nil
        end
    end
    return hit
end

function Hole:updateCustom(dt, level)
    self.deadTimer = self.deadTimer + dt
    local st = self.state
    if st == 'open' then
        if self:dived(level) then
            self.state, self.deadTimer = 'crust', 0
            Sound.playAt('iceCrack', self.x, self.y)
        end
    elseif st == 'crust' then
        if math.random() < dt * 6 then
            Entity.emitFx('ice_crack', self.x0 + math.random() * (self.x1 - self.x0), self.y0 + T * 0.3)
        end
        if self.deadTimer >= FREEZE_T and not self:occupied(level) then
            if self:otherExit(level) then self:close(level)
            else self.state, self.deadTimer = 'open', 0 end         -- (la última salida: no se cierra)
        end
    end
    return true
end

-- Editor: el agujero, en celeste
function Hole.drawEditorOverlay(props, cx, cy, zoom, ctx)
    if not ctx then return end
    local s = ctx.t
    local col = math.floor((cx + ctx.camX) / s) + 1
    local row = math.floor((cy + ctx.camY) / s) + 1
    local w = math.max(1, math.floor(tonumber(props.width) or 2))
    local x0, y0 = (col - 1) * s - ctx.camX, (row - 1) * s - ctx.camY
    love.graphics.setColor(0.6, 0.9, 1, 0.3); love.graphics.rectangle('fill', x0, y0, w * s, s)
    love.graphics.setColor(0.6, 0.9, 1, 0.95)
    love.graphics.setLineWidth(2 / zoom)
    love.graphics.rectangle('line', x0, y0, w * s, s)
    love.graphics.push()
    love.graphics.translate(x0, y0 - 18 / zoom); love.graphics.scale(1 / zoom)
    love.graphics.setColor(0, 0, 0, 0.6); love.graphics.print('Se congela al tirarse', 1, 1)
    love.graphics.setColor(0.7, 0.95, 1, 1); love.graphics.print('Se congela al tirarse', 0, 0)
    love.graphics.pop()
    love.graphics.setColor(1, 1, 1, 1)
end

local function drawIcon(x, y, s)
    love.graphics.setColor(0.2, 0.45, 0.8, 1); love.graphics.rectangle('fill', x + 2, y + s / 2, s - 4, s / 2 - 2)
    love.graphics.setColor(0.75, 0.95, 1, 1); love.graphics.rectangle('fill', x + 2, y + s / 2 - 4, s - 4, 4)
    love.graphics.setColor(1, 1, 1, 1)
end

return {
    name = 'freezehole', label = 'Agujero que se congela', category = 'Mecanismos', class = Hole, awake = true,
    description = 'Un agujero en el hielo (en la fila de la superficie del agua): cuando un jugador se TIRA por él, a los '
               .. '1,5 s se congela PARA SIEMPRE. Nunca si es la última salida de su agua, ni con alguien dentro.',
    defaults = { movement = 'static' }, hide = 'all',
    inBlockOk = true,
    props = {
        { key = 'width', kind = 'int', label = 'Ancho (casillas)', group = 'Agujero', default = 2, min = 1, max = 12, step = 1,
          help = 'Hacia la derecha desde su casilla' },
    },
    editor = { draw = drawIcon },
}
