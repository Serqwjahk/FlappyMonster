-- VACÍO (2026-12-19, el usuario, tras la prueba de equilibrio de jefes): un ÁREA (se coloca en su esquina de arriba a la
-- izquierda y se arrastra la de abajo a la derecha) que MATA AL INSTANTE a un jugador que entra en ella (su centro),
-- en TODAS las dificultades y aunque lleve escudo, casco o esté invulnerable: es caerse fuera del mapa. Sirve para
-- los fosos de una arena (la Fortaleza Malvada: lo que hay bajo el suelo que rompe la nave) y para cualquier nivel
-- donde no se deba poder salir del mapa ni llegar a sitios no pensados.
-- Como la zona de gravedad, no se ve en la partida (es un foso: lo que hay debajo ya lo dibuja el nivel) y nunca se
-- envía: lo simula quien manda (un jugador, el servidor); la muerte llega al cliente con el estado del jugador.
local Entity = require 'src/world/entities/base/Entity'

local Void = Entity.extend(Entity, { debugColor = { 0.1, 0.1, 0.1 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })

function Void.loadAssets() end
function Void.sizePx() return TILE_PX, TILE_PX end

-- El área en px: la casilla de la entidad es la esquina de arriba a la izquierda; `corner`, la de abajo a la derecha
local function area(col, row, p)
    local T = TILE_PX
    local c = p.corner or {}
    local c1, r1 = math.max(col, c.col or col), math.max(row, c.row or row)
    return (col - 1) * T, (row - 1) * T, c1 * T, r1 * T
end

function Void:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.state = 'idle'
    local col, row = math.floor(self.x / TILE_PX) + 1, math.floor(self.y / TILE_PX) + 1     -- (aún sin `home`: va después)
    self.x0, self.y0, self.x1, self.y1 = area(col, row, self.props)
end

function Void:canBeStomped() return false end
function Void:canBeKnocked() return false end
function Void:canBePushed() return false end
function Void:canFreeze() return false end
function Void:isBodyDisabled() return true end
function Void:isObstacle() return false end
function Void:isGhost() return true end
function Void:onVoid() end
function Void:interact() return nil end
function Void:netAtRest() return true end      -- nunca se envía (es un dato del nivel)
function Void:netRest() end

function Void:updateCustom(dt, level)
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and pa.alive ~= false and pa.x >= self.x0 and pa.x < self.x1 and pa.y >= self.y0 and pa.y < self.y1 then
            pa:die(nil, true, require('src/player/DamageSource').make('fall'))   -- (forzada: ni escudo ni invulnerable)
        end
    end
    -- LAS ENTIDADES también (el usuario, 2026-12-20: los Crabbies caían al foso y seguían): la que entra con su centro
    -- oye `onVoid` (Entity: un enemigo revienta; lo que se rompe y vuelve — cajas, la semilla — vuelve a su sitio)
    for _, e in ipairs(level.liveEntities or {}) do
        if e ~= self and e.alive and e.onVoid and e.state ~= 'carried' and not Entity.SPECIAL_DEATH[e.state]
           and e.state ~= 'dead' and e.x >= self.x0 and e.x < self.x1 and e.y >= self.y0 and e.y < self.y1 then
            e:onVoid(level)
        end
    end
    return true
end

-- En la partida no se ve; en el editor, su área
function Void:render(camX, camY) end

local function drawIcon(x, y, s)
    love.graphics.setColor(0.05, 0.05, 0.08, 0.9)
    love.graphics.rectangle('fill', x, y, s, s)
    love.graphics.setColor(0.85, 0.2, 0.25, 1)
    love.graphics.rectangle('line', x + 1, y + 1, s - 2, s - 2)
    love.graphics.line(x + 4, y + 4, x + s - 4, y + s - 4)
    love.graphics.line(x + s - 4, y + 4, x + 4, y + s - 4)
    love.graphics.setColor(1, 1, 1, 1)
end

function Void.drawEditorOverlay(props, cx, cy, zoom, ctx)
    if not ctx then return end
    local T = ctx.t
    local col = math.floor((cx + ctx.camX) / T) + 1
    local row = math.floor((cy + ctx.camY) / T) + 1
    local x0, y0, x1, y1 = area(col, row, props)
    x0, y0, x1, y1 = x0 - ctx.camX, y0 - ctx.camY, x1 - ctx.camX, y1 - ctx.camY
    love.graphics.setColor(0.05, 0.05, 0.08, 0.35)
    love.graphics.rectangle('fill', x0, y0, x1 - x0, y1 - y0)
    love.graphics.setColor(0.85, 0.2, 0.25, 0.9)
    love.graphics.setLineWidth(2 / zoom)
    love.graphics.rectangle('line', x0, y0, x1 - x0, y1 - y0)
    love.graphics.push()
    love.graphics.translate(x0, y1 + 4 / zoom); love.graphics.scale(1 / zoom)
    love.graphics.setColor(0, 0, 0, 0.6); love.graphics.print('Vacío: muerte al instante', 1, 1)
    love.graphics.setColor(0.95, 0.35, 0.4, 1); love.graphics.print('Vacío: muerte al instante', 0, 0)
    love.graphics.pop()
    love.graphics.setColor(1, 1, 1, 1)
end

return {
    name = 'void', label = 'Vacío', category = 'Mecanismos', class = Void,
    awake = true,              -- (activo desde el inicio, lejos o no: Sim.stepEntities)
    description = 'Área invisible: un jugador que entra en ella muere al instante (caerse fuera del mapa), en todas las '
               .. 'dificultades y aunque lleve escudo o casco. Para fosos y para que no se pueda salir del mapa. '
               .. 'Arrastra la esquina para el tamaño.',
    inBlockOk = true,          -- (zona: puede cubrir bloques)
    hide = 'all',
    defaults = { movement = 'static' },
    props = {
        { key = 'corner', kind = 'point', label = 'Esquina inferior derecha', group = 'Área',
          default = function(d) return { col = (d.col or 1) + 6, row = (d.row or 1) + 1 } end,
          help = 'Arrastra la cajita en el mapa. La casilla de la entidad es la esquina superior izquierda' },
    },
    editor = { draw = drawIcon },
}
