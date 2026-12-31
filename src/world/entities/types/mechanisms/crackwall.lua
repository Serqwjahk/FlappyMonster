-- MURO AGRIETADO (docs/design/flappy-plan-4-attack-and-cages.md; en Aventura desde 0.5.323, docs/design/progression-ideas.md § 6):
-- un obstáculo ESPECIAL. Lo que lo rompe, prop `breakBy`: 'special' (los niveles Flappy) o 'ram' (Aventura: SOLO algo que
-- EMBISTE contra él — el Escarabajo, el Aplastador, un `ram` de los datos: Entity:ramInto —; saltos, pisotones, ground pounds y bombas no
-- le hacen nada; el Templo de los Pesos) o 'blast' (Flappy, el Pantano: un TRONCO PODRIDO; SOLO una explosión — la de una
-- burbuja de gas —: Explosions → onBlastOpen; la ráfaga se para en él). Sólido
-- (como la Puerta: solidFull + isSolidBody) de `rows` casillas de alto hacia arriba desde su casilla y `cols` de ancho hacia
-- la derecha (un tabique de suelo o de techo: el Aplastador lo rompe por arriba o por abajo); el ATAQUE ESPECIAL
-- con al menos `minCharge` de potencia lo rompe (si no llega, aguanta y para la ráfaga). Tapa atajos y premios: la ruta
-- principal de una etapa nunca depende de romperlo (el piloto de flappy_flight pasa las etapas sin carga).
-- Arte: assets/images/world/flappy/crackwall.png (tools/art/items/make_flappy_items.py), una casilla que se repite.
local Entity = require 'src/world/entities/base/Entity'

local Wall = Entity.extend(Entity, { debugColor = { 0.7, 0.6, 0.5 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })
Wall.solidFull = true

local T = TILE_PX
local MAX_BURSTS = 12
local img, stone, stoneQ, rotten, slab, slabQ = nil, nil, {}, nil, nil, {}
function Wall.loadAssets()
    if img then return end
    img = love.graphics.newImage('assets/images/world/flappy/crackwall.png')
    img:setFilter('nearest', 'nearest')
    rotten = love.graphics.newImage('assets/images/world/flappy/rottentrunk.png')
    rotten:setFilter('nearest', 'nearest')
    stone = love.graphics.newImage('assets/images/world/crackwall_temple.png')      -- (16x48: arriba, medio, abajo)
    stone:setFilter('nearest', 'nearest')
    for i = 1, 3 do stoneQ[i] = love.graphics.newQuad(0, (i - 1) * 16, 16, 16, 16, 48) end
    slab = love.graphics.newImage('assets/images/world/crackwall_temple_h.png')     -- (48x16: izquierda, medio, derecha)
    slab:setFilter('nearest', 'nearest')
    for i = 1, 3 do slabQ[i] = love.graphics.newQuad((i - 1) * 16, 0, 16, 16, 48, 16) end
end
function Wall.sizePx() return T, T end

function Wall:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    local rows = math.max(1, math.floor(tonumber(self.props.rows) or 3))
    local cols = math.max(1, math.floor(tonumber(self.props.cols) or 1))
    self.x0, self.x1 = (self.col - 1) * T, (self.col - 1 + cols) * T
    self.y0, self.y1 = (self.row - rows) * T, self.row * T
    self.x, self.y = (self.x0 + self.x1) / 2, (self.y0 + self.y1) / 2
    self.outerW, self.outerH = self.x1 - self.x0, self.y1 - self.y0
    self.innerW, self.innerH = self.outerW, self.outerH
    self.state = 'intact'
end

function Wall:getOuterBounds(into) return Entity.box(into, self.x0, self.y0, self.x1 - self.x0, self.y1 - self.y0) end
function Wall:getInnerBounds(into) return self:getOuterBounds(into) end
function Wall:isSolidBody() return self.alive and self.state == 'intact' end
function Wall:isObstacle() return self:isSolidBody() end
function Wall:canBeStomped() return false end
function Wall:isGhost() return true end            -- (no se toca como un enemigo: solo choca)
function Wall:updateCustom(dt) return true end

-- Red: entero = en reposo (no se envía); roto, sí (el cliente lo ve caer aunque llegue después)
function Wall:netAtRest() return self.state == 'intact' end
function Wall:netRest() self.state = 'intact' end
function Wall:canBeKnocked() return false end
function Wall:canFreeze() return false end

function Wall:shatter()
    self.state = 'broken'
    Entity.emitFx('shake_small', self.x, self.y)
    -- (trozos en sus casillas; un muro enorme, en unas cuantas repartidas: las partículas tienen un tope)
    local cols = math.floor((self.x1 - self.x0) / T + 0.5)
    local n = cols * math.floor((self.y1 - self.y0) / T + 0.5)
    local each = math.ceil(n / MAX_BURSTS)
    for i = 0, n - 1, each do
        self:breakFx(i > 0, self.x0 + (i % cols + 0.5) * T, self.y0 + (math.floor(i / cols) + 0.5) * T)
    end
end
function Wall:debrisVariant()
    local by = self.props.breakBy
    return by == 'ram' and 'temple' or by == 'blast' and 'trunk' or 'flappy'
end

-- ¿Se rompería con una embestida? (sin romperlo: el Aplastador lo mira antes de entrar en un Bloque esquina)
function Wall:givesToRam() return self.state == 'intact' and self.props.breakBy == 'ram' end
-- Algo que EMBISTE choca con él (Entity:ramInto): con `breakBy = ram`, se rompe. true = se rompió (el que embiste sigue)
function Wall:onRam(by)
    if not self:givesToRam() then return false end
    self:shatter()
    return true
end

-- Una explosión cerca (Explosions.blast)
function Wall:onBlastOpen()
    if self.state == 'intact' and self.props.breakBy == 'blast' then self:shatter() end
end

Wall.ownChargeOnly = true                              -- (como la jaula)
function Wall:onSpecialHit(power)
    if self.props.breakBy == 'ram' then return false end
    if self.state ~= 'intact' then return false end
    if self.props.breakBy == 'blast' then Sound.play('headBump') return true end
    if power >= (self.props.minCharge or 2) then
        self:shatter()
    else
        Sound.play('headBump')
    end
    return true
end

function Wall:render(camX, camY)
    if self.state ~= 'intact' then return end
    love.graphics.setColor(1, 1, 1, 1)
    if self.props.breakBy == 'ram' then
        -- (piedra agrietada: arriba, el medio las veces que haga falta, abajo)
        local n, m = math.floor((self.y1 - self.y0) / T + 0.5), math.floor((self.x1 - self.x0) / T + 0.5)
        local x0, y0 = math.floor(self.x0 - camX), math.floor(self.y0 - camY)
        if n == 1 and m > 1 then                                     -- (un tabique tumbado: su propio dibujo)
            for i = 0, m - 1 do
                love.graphics.draw(slab, slabQ[i == 0 and 1 or (i == m - 1) and 3 or 2], x0 + i * T, y0, 0, T / 16, T / 16)
            end
            return
        end
        for i = 0, n - 1 do
            local q = (i == 0 and n > 1) and 1 or (i == n - 1) and 3 or 2
            for c = 0, m - 1 do love.graphics.draw(stone, stoneQ[q], x0 + c * T, y0 + i * T, 0, T / 16, T / 16) end
        end
        return
    end
    local blast = self.props.breakBy == 'blast'
    for y = self.y0, self.y1 - 1, T do
        for x = self.x0, self.x1 - 1, T do
            love.graphics.draw(blast and rotten or img, math.floor(x - camX), math.floor(y - camY), 0, T / 16, T / 16)
        end
    end
    if blast then return end
    -- la carga que pide (puntitos)
    local n = self.props.minCharge or 2
    for i = 1, n do
        love.graphics.setColor(0.43, 0.82, 1, 1)
        love.graphics.rectangle('fill', math.floor(self.x - camX) - n * 6 + (i - 1) * 12 + 2, math.floor(self.y0 - camY) - 14, 8, 8)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

return {
    name = 'crackwall', near = true, label = 'Muro agrietado', category = 'Mecanismos',
    description = 'Muro sólido. En Flappy lo rompe el ataque especial (carga mínima); en Aventura (Se rompe con: embestida), SOLO '
               .. 'algo que embiste contra él: el Escarabajo o el Aplastador. Para atajos, premios y caminos que abre un enemigo.',
    class = Wall,
    debris = { image = 'assets/images/world/flappy/crackwall.png', variants = {
        temple = { image = 'assets/images/world/crackwall_temple.png', w = 16, h = 16, material = 'temple_stone' },
        trunk  = { image = 'assets/images/world/flappy/rottentrunk.png', material = 'wood' } } },
    defaults = { movement = 'static' }, hide = 'all',
    props = {
        { key = 'breakBy', kind = 'enum', label = 'Se rompe con', group = 'Muro', default = 'special',
          options = { { value = 'special', label = 'Ataque especial (Flappy)' }, { value = 'ram', label = 'Embestida (Escarabajo, Aplastador)' },
                      { value = 'blast', label = 'Explosión (tronco podrido)' } },
          help = 'Embestida: nada del jugador lo rompe, solo algo que embiste contra él, por cualquier lado. Explosión: solo una explosión cerca (las burbujas de gas del Pantano)' },
        { key = 'minCharge', kind = 'int', label = 'Carga mínima', group = 'Muro', default = 2, min = 1, max = 5, step = 1,
          help = 'Potencia del ataque especial que hace falta para romperlo (1..5)',
          showIf = function(p) return p.breakBy == nil or p.breakBy == 'special' end },
        { key = 'rows', kind = 'int', label = 'Alto (casillas)', group = 'Muro', default = 3, min = 1, max = 9, step = 1,
          help = 'Desde la casilla de la entidad hacia arriba' },
        { key = 'cols', kind = 'int', label = 'Ancho (casillas)', group = 'Muro', default = 1, min = 1, max = 20, step = 1,
          help = 'Hacia la derecha. Con 1 de alto es un tabique de suelo o de techo' },
    },
    editor = { draw = function(x, y, s)
        Wall.loadAssets()
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, x, y, 0, s / 16, s / 16)
    end },
}
