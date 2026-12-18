-- LA TUBERÍA DISPENSADORA (2026-12-16, el usuario: «las cajas y la bomba de la cinta salen de la nada; en una fábrica
-- conviene una tubería de donde salgan»): un tubo que baja del techo y cada `every` s SUELTA un objeto (`item`: caja,
-- caja pequeña, bomba, Pincho suelto o Bloque Trueno) por su boca, hacia abajo — p. ej. sobre una cinta —. Los
-- objetos son de RESERVA (def.summons: `max` de ellos, creados con el nivel: mismos índices en el servidor y en los
-- clientes, como los súbditos de un jefe); suelta uno libre (Entity:freeMinion) y, cuando se rompe o se va del nivel,
-- vuelve a estar libre (su `respawn` es 0). Si están todos fuera, espera. Duerme hasta que alguien se acerca (como todo).
-- Estados: 'idle' → 'drop' (la boca se abre un momento); lo que se dibuja sale de state + deadTimer.
-- VIDA (`life` s, 2026-12-18, la prensa de hielo de la Fábrica Criogénica): lo que suelta se GASTA a los `life` s
-- (Entity:expire: desaparece y vuelve a la reserva); 0 = no se gasta (lo de siempre). Hace falta para lo que no se
-- rompe ni se va (el ICEBERG: `item` = iceberg, de `iceW` casillas de ancho), si no la reserva se acabaría.
-- Arte: assets/images/mechanisms/dispenser/dispenser-Sheet.png (tools/art/items/make_factory_items.py).
local Entity = require 'src/world/entities/base/Entity'

local D = Entity.extend(Entity, { debugColor = { 0.5, 0.55, 0.65 },
    hitbox = { outerW = 0.75, outerH = 1, innerW = 0.75, innerH = 1 } })

local S, DROP_T = GUMMY_SCALE, 0.35
local ITEMS = { box = true, smallbox = true, bombobject = true, spikebox = true, thunder_crate = true, iceberg = true }
local function itemOf(p) return ITEMS[p.item] and p.item or 'smallbox' end

function D.sizePx() return 16 * S, 16 * S end

function D:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.state, self.deadTimer = 'idle', 0
    self.summonKey = 'disp' .. self.col .. ',' .. self.row
    self.waitT = (self.props.first or 1)
end
function D:canBeStomped() return false end
function D:canBeKnocked() return false end
function D:canFreeze() return false end
function D:isObstacle() return false end
function D:isGhost() return true end
function D:interact() return nil end

function D:release(level)
    local m = self:freeMinion(level, itemOf(self.props))
    if not m then return false end
    m:appearAt(self.x, self.y + TILE_PX * 0.75)          -- (la boca: debajo del tubo)
    m.vy = 120
    local life = self.props.life or 0
    m.dispLife = (life > 0) and life or nil
    Sound.play('doorThud', 0.7)
    Entity.emitFx('smoke', self.x, self.y + TILE_PX * 0.5)
    return true
end

function D:updateCustom(dt, level)
    self.deadTimer = self.deadTimer + dt
    if (self.props.life or 0) > 0 then                   -- (lo que soltó se gasta: vuelve a la reserva)
        for _, m in ipairs(self:minions(level)) do
            if m.alive and m.dispLife then
                m.dispLife = m.dispLife - dt
                if m.dispLife <= 0 then m.dispLife = nil; m:expire(level) end
            end
        end
    end
    if self.state == 'drop' then
        if self.deadTimer >= DROP_T then self.state, self.deadTimer = 'idle', 0 end
        return true
    end
    self.waitT = self.waitT - dt
    if self.waitT <= 0 then
        self.waitT = math.max(0.5, self.props.every or 3)
        if self:release(level) then self.state, self.deadTimer = 'drop', 0 end
    end
    return true
end

local sheet
function D:render(camX, camY)
    sheet = sheet or require('src/fx/SpriteStrip').load('assets/images/mechanisms/dispenser/dispenser-Sheet.png', 16)
    love.graphics.setColor(1, 1, 1, 1)
    sheet:draw(self.state == 'drop' and 2 or 1, math.floor(self.x - camX + 0.5), math.floor(self.y - camY + 0.5), 0, S, S)
end

return {
    name = 'dispenser', label = 'Tubería dispensadora', category = 'Mecanismos', class = D,
    description = 'Un tubo que baja del techo y cada pocos segundos suelta un objeto (caja, bomba, Pincho suelto...) '
               .. 'por debajo: p. ej. sobre una cinta. Tiene unos cuantos de reserva; los que se rompen vuelven a salir.',
    defaults = { movement = 'static' }, hide = 'all',
    props = {
        { key = 'item', kind = 'enum', label = 'Suelta', group = 'Tubería', default = 'smallbox',
          options = { { value = 'smallbox', label = 'Caja pequeña' }, { value = 'box', label = 'Caja grande' },
                      { value = 'spikebox', label = 'Pincho suelto' }, { value = 'bombobject', label = 'Bomba' },
                      { value = 'thunder_crate', label = 'Bloque Trueno' }, { value = 'iceberg', label = 'Iceberg' } } },
        { key = 'every', kind = 'number', label = 'Cada (s)', group = 'Tubería', default = 3, min = 0.5, max = 30, step = 0.5 },
        { key = 'first', kind = 'number', label = 'El primero a los (s)', group = 'Tubería', default = 1, min = 0, max = 30, step = 0.5 },
        { key = 'max', kind = 'int', label = 'Como mucho a la vez', group = 'Tubería', default = 3, min = 1, max = 8, step = 1,
          help = 'Los que tiene de reserva: si están todos fuera, espera a que se rompa uno' },
        { key = 'life', kind = 'number', label = 'Se gastan a los (s)', group = 'Tubería', default = 0, min = 0, max = 120, step = 1,
          help = '0 = no se gastan. Si no, lo que suelta desaparece a ese tiempo y vuelve a la reserva (hace falta con los '
              .. 'icebergs: no se rompen nunca)' },
        { key = 'iceW', kind = 'int', label = 'Ancho del iceberg', group = 'Tubería', default = 2, min = 1, max = 6, step = 1 },
    },
    summons = function(pl)
        local p = pl.props or {}
        local key, out = 'disp' .. pl.col .. ',' .. pl.row, {}
        for _ = 1, math.max(1, math.min(8, math.floor(p.max or 3))) do
            local ip = { respawn = 0 }
            if itemOf(p) == 'iceberg' then ip.width = math.max(1, math.floor(p.iceW or 2)) end
            out[#out + 1] = { type = itemOf(p), col = pl.col, row = pl.row, summonKey = key, props = ip }
        end
        return out
    end,
    editor = { sprite = 'assets/images/mechanisms/dispenser/dispenser-Sheet.png', frameW = 16 },
}
