-- ZONA DE GRAVEDAD (2026-12-08, el usuario; docs/design/new-objects-2026-12.md § 4, docs/gameplay/gravity.md): un ÁREA
-- (se coloca en su esquina de arriba a la izquierda y se arrastra la de abajo a la derecha) que cambia SOLO LA GRAVEDAD
-- de todo lo que tiene dentro (su centro): jugadores, enemigos, objetos y proyectiles que caen; los jefes no.
--   * Baja  (`low`,  ×0,5): todo cae más despacio y salta más (~3 casillas con un salto), con tope de caída.
--   * Alta  (`high`, ×1,33): un salto sube un bloque, pero justo.
--   * `power` > 0 sustituye al multiplicador de su tipo.
--   * Con un ACTIVADOR conectado (`id`; 0 = ninguno) se da la vuelta mientras esté encendido: la baja pasa a alta y la alta a baja (Gravity.now).
--     Suena desde su centro (`airTurn`).
-- Lo que lleva a los Aplastadores (el polvo): base/CellBlock.lua, rasgo `dusty`.
-- Como la zona de puntos, la entidad solo sirve para colocarla: el nivel construye `level.gravityZones`
-- (systems/Gravity.build) con sus colocaciones, igual en un jugador, en el servidor y en el cliente (nunca se envía).
-- Lo dibuja el nivel (Gravity.render); el sonido de dentro lo pone el cliente (src/audio/GravityAudio.lua).
local Entity  = require 'src/world/entities/base/Entity'
local Gravity = require 'src/world/systems/Gravity'

local GZ = Entity.extend(Entity, { debugColor = { 0.55, 0.6, 1 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })

function GZ.loadAssets() end
function GZ.sizePx() return TILE_PX, TILE_PX end

function GZ:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.state = 'idle'
end

function GZ:canBeStomped() return false end
function GZ:canBeKnocked() return false end
function GZ:canBePushed() return false end
function GZ:canFreeze() return false end
function GZ:isBodyDisabled() return true end
function GZ:isObstacle() return false end
function GZ:isGhost() return true end
function GZ:interact() return nil end
function GZ:updateCustom(_, level)
    if not (level and (tonumber(self.props.id) or 0) ~= 0) then return true end
    self.zone = self.zone or Gravity.fromPlacement({ col = self.col, row = self.row, props = self.props })
    local _, kind = Gravity.now(level, self.zone)
    local was = self.lit
    self.lit = kind
    if was and was ~= kind then                                      -- (el primer paso solo apunta cómo estaba)
        Sound.playAt('airTurn', (self.zone.x0 + self.zone.x1) / 2, (self.zone.y0 + self.zone.y1) / 2)
    end
    return true
end
function GZ:netAtRest() return true end      -- nunca se envía (es un dato del nivel)
function GZ:netRest() end

-- En el editor: el área la dibuja el nivel (como en la partida); aquí solo el icono en su esquina
function GZ:warm() require('src/ui/GravityOverlay').warm() end       -- (el velo de la pantalla: LevelWarm)
function GZ:render(camX, camY)
    if not EDITOR_VIEW then return end
    Gravity.drawIcon(self.props.kind, math.floor(self.x - camX - TILE_PX / 2) + 8, math.floor(self.y - camY - TILE_PX / 2) + 8, TILE_PX - 16)
end

function GZ.drawEditorOverlay(props, cx, cy, zoom, ctx)
    if not ctx then return end
    local T = ctx.t
    local col = math.floor((cx + ctx.camX) / T) + 1
    local row = math.floor((cy + ctx.camY) / T) + 1
    local z = Gravity.fromPlacement({ type = 'gravityzone', col = col, row = row, props = props })
    local x0, y0, x1, y1 = z.x0 - ctx.camX, z.y0 - ctx.camY, z.x1 - ctx.camX, z.y1 - ctx.camY
    local c = z.kind == 'high' and { 1, 0.6, 0.25 } or { 0.55, 0.75, 1 }
    love.graphics.setColor(c[1], c[2], c[3], 0.9)
    love.graphics.setLineWidth(2 / zoom)
    love.graphics.rectangle('line', x0, y0, x1 - x0, y1 - y0)
    love.graphics.push()
    love.graphics.translate(x0, y1 + 4 / zoom); love.graphics.scale(1 / zoom)
    local txt = ('Gravedad %s ×%.2f%s'):format(z.kind == 'high' and 'alta' or 'baja', z.k, z.id ~= 0 and (' · Activador ' .. z.id) or '')
    love.graphics.setColor(0, 0, 0, 0.6); love.graphics.print(txt, 1, 1)
    love.graphics.setColor(c[1], c[2], c[3], 1); love.graphics.print(txt, 0, 0)
    love.graphics.pop()
    love.graphics.setColor(1, 1, 1, 1)
end

local G = 'Gravedad'
return {
    name = 'gravityzone', label = 'Zona de gravedad', category = 'Mecanismos', class = GZ,
    awake = true,       -- (activo desde el inicio, lejos o no: un ÁREA o un ciclo de todo el nivel — Sim.stepEntities)
    description = 'Área que cambia solo la gravedad de todo lo que hay dentro (no a los jefes): baja = se cae despacio '
               .. 'y se salta más; alta = un salto sube un bloque, justo. Dentro, el sonido va más lento y con eco. '
               .. 'Los Aplastadores van a donde va su polvo: arriba en la baja, abajo en la alta. Un Activador conectado le da la vuelta '
               .. '(baja ↔ alta) mientras esté encendido. Arrastra la esquina para el tamaño.',
    inBlockOk = true,          -- (zona: puede cubrir bloques)
    hide = 'all',
    defaults = { movement = 'static' }, activatable = true,
    props = {
        { key = 'corner', kind = 'point', label = 'Esquina inferior derecha', group = 'Área',
          default = function(d) return { col = (d.col or 1) + 6, row = (d.row or 1) + 5 } end,
          help = 'Arrastra la cajita en el mapa. La casilla de la entidad es la esquina superior izquierda' },
        { key = 'kind', kind = 'enum', label = 'Tipo', group = G, default = 'low',
          options = { { value = 'low', label = 'Baja' }, { value = 'high', label = 'Alta' } },
          help = 'Baja: ×0,5 (un salto sube ~3 casillas). Alta: ×1,33 (un salto sube un bloque, justo)' },
        { key = 'power', kind = 'number', label = 'Fuerza (0 = la del tipo)', group = G, default = 0, min = 0, max = 3,
          step = 0.05, help = 'Multiplicador de la gravedad dentro; 0 usa el del tipo (0,5 baja, 1,33 alta)' },
        -- (suyo y con 0 de fábrica: las zonas guardadas sin número obedecerían al 1, como los demás mecanismos)
        { key = 'id', kind = 'int', label = 'Número (id)', group = 'Conexión', default = 0, min = 0, max = 99, step = 1,
          help = 'El Activador conectado a este número le da la vuelta: baja ↔ alta. 0 = ninguno' },
    },
    editor = { draw = function(x, y, s) Gravity.drawIcon('low', x, y, s) end },
}
