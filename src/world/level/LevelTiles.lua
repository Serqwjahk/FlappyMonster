-- src/world/level/LevelTiles.lua
-- PARTE de src/world/level/Level.lua: los tiles que CAMBIAN durante la partida — bloques rompibles, bloques ON/OFF, hielo fino, bloques invisibles.
-- La carga Level.lua con require(...)(Level, P): añade sus funciones a la tabla Level. P = lo que
-- antes eran locales del archivo y comparten las partes.

local Blame = require 'src/world/systems/Blame'

return function(Level, P)
local TileCodec, TileTypes, decTile, tileBaseId, hasSpikes, spikeHitbox = P.TileCodec, P.TileTypes, P.decTile, P.tileBaseId, P.hasSpikes, P.spikeHitbox

-- ── Tiles que cambian durante la partida (bloques rompibles) ────────────────
-- canBreak = false en el cliente online: allí solo se rompen cuando lo dice
-- el servidor (evento), para no romper nada por una predicción equivocada.
-- Los bloques rotos se apuntan en self.brokenQueue para que el servidor los
-- difunda (col, row, nuevo valor).
-- `by` = el jugador que lo rompe (o de quien es la explosión): lo que muere con él es suyo (systems/Blame)
function Level:breakTile(col, row, by)
    if self.canBreak == false then return false end
    local raw = self:getRaw(col, row)
    if not TileTypes.get(tileBaseId(raw)).breakable then return false end
    if not (self.tiles[row] and self.tiles[row][col]) then return false end
    local new = TileCodec.isWaterlogged(raw) and TILE_WATER or TILE_EMPTY
    self:rememberTile(col, row, raw)
    self.tiles[row][col] = new
    self.tileVersion = (self.tileVersion or 0) + 1      -- (la caché de bloques lo mira: TileCache)
    self.brokenQueue = self.brokenQueue or {}
    table.insert(self.brokenQueue, { col, row, new })
    self.brokeBy = self.brokeBy or {}
    self.brokeBy[row * 65536 + col] = by                    -- (la planta colgada de él muere en su paso: carnivoreplant)
    self:unbury(col, row)                                   -- (lo que estaba enterrado en ella sale: Sim.buryPlaced)
    local Noise = require 'src/world/systems/Noise'
    Noise.emit((col - 0.5) * TILE_PX, (row - 0.5) * TILE_PX, Noise.R.tile)       -- (romper un bloque se oye)
    -- Enemigos de pie encima: mueren despedidos girando (no se quedan flotando)
    self:forStanders(col, row, function(e)
        local cx = (col - 0.5) * TILE_PX
        Blame.kill(e, { cause = 'block', by = by }, 'dieFling', (e.x >= cx) and 1 or -1)
    end)
    return true
end

-- Lo ENTERRADO en la casilla (col, row) sale: vuelve al juego con un saltito hacia arriba (la arena sospechosa
-- revienta y deja ver lo que tenía dentro). Solo donde se deciden los tiles (un jugador / servidor)
function Level:unbury(col, row)
    for _, e in ipairs(self.liveEntities or {}) do
        if e.buried and e.col == col and e.row == row then
            e.buried, e.alive, e.state = nil, true, e.buriedState or 'idle'
            e.vy, e.onGround = -380, false
            Sound.play('seedPickup')                         -- (algo ha salido de la arena)
        end
    end
end

-- Entidades de suelo (enemigos: Crabby, Gummy...) de pie sobre la casilla
-- (col, row). Solo donde se deciden los tiles (un jugador / servidor).
function Level:forStanders(col, row, fn)
    for _, e in ipairs(self.liveEntities or {}) do
        -- (por defecto los enemigos que no son jefes ni bloques; un tipo lo cambia con el rasgo
        -- `diesWithBlock = true / false`. Los trepadores: el bloque al que se agarran)
        local on = e.diesWithBlock
        if on == nil then on = e.def and e.def.category == 'Enemigos' and not e.def.boss and not e.solidFull end
        if on and e.standingOnCell and e:standingOnCell(col, row) then
            fn(e)
        end
    end
end

-- Golpe a un tile (cabezazo desde abajo o ground pound encima): rompe los
-- rompibles y cambia los ON/OFF (`toggle`: nombre del tile en que se
-- convierte, conservando agua y pinchos). Devuelve 'break', 'toggle' o nil.
-- Igual que breakTile: en el cliente online (canBreak = false) no hace nada
-- (lo decide el servidor) y los cambios van a brokenQueue con su tipo.
-- `from` = 'head' (cabezazo desde abajo) o 'pound' (ground pound encima):
-- decide la animación del bloque (saltito / aplastarse, ver tileBump).
-- El golpe de un JUGADOR (cabezazo / ground pound). Mientras la Campana del Eco escucha (`echoEar`, solo en un jugador;
-- types/mechanisms/echobell) se graba, y un Activador SOLO se apunta el golpe (salta, sin cambiar): lo pulsará el eco
-- (el usuario, 2026-12-20: pulsado de verdad, la puerta seguía abierta al volver a la campana y se pasaba sin el eco).
-- → lo de hitTile, o 'held' (el Activador apuntado)
function Level:playerHitTile(col, row, from, pa)
    local ear = self.echoEar
    if not ear then return self:hitTile(col, row, from, pa) end
    ear(col, row, from)
    if self:getDef(col, row).toggle and self.canBreak ~= false then
        self:tileBump(col, row, from)
        return 'held'
    end
    return self:hitTile(col, row, from, pa)
end

function Level:hitTile(col, row, from, by)
    local def = self:getDef(col, row)
    if def.breakable then
        if def.blastOnly then return nil end                    -- (la roca agrietada: solo explosiones)
        return self:breakTile(col, row, by) and 'break' or nil
    end
    -- Hielo fino: un ground pound encima avanza 3 estados; un cabezazo, 1 — y como mucho uno cada HEAD_ICE_GAP s en la
    -- misma casilla (2026-12-18, el usuario: empujado hacia arriba por una columna de burbujas o el viento, la cabeza lo
    -- tocaba en cada paso y lo rompía al instante)
    if def.thinIce then
        if from == 'head' then
            local k = row * 65536 + col
            self.iceHeadAt = self.iceHeadAt or {}
            local now = self.iceClock or 0
            if self.iceHeadAt[k] and now - self.iceHeadAt[k] < Level.HEAD_ICE_GAP then return nil end
            self.iceHeadAt[k] = now
        end
        return self:crackIce(col, row, (from == 'pound') and 3 or 1, from)
    end
    if not def.toggle or self.canBreak == false then return nil end
    if not (self.tiles[row] and self.tiles[row][col]) then return nil end
    local to = TileTypes.byName[def.toggle]
    if not to then return nil end
    -- (el de una puerta que cuenta, ya en ON: suena el golpe y nada más — nada de lo que encendió se apaga)
    if def.name == 'switch_on' and self.fixedSwitches and self.fixedSwitches[row * 65536 + col] then
        self:tileBump(col, row, from)
        return 'held'
    end
    local _, water, spikes = decTile(self:getRaw(col, row))
    local new = TileCodec.encode(to.id, water, spikes)
    self.tiles[row][col] = new
    self.tileVersion = (self.tileVersion or 0) + 1      -- (la caché de bloques lo mira: TileCache)
    self.brokenQueue = self.brokenQueue or {}
    table.insert(self.brokenQueue, { col, row, new, 'toggle', from })
    -- (un jugador lo pide — AdventureState —: los Activadores pulsados, para enseñar lo que cambian: src/ui/Showcase.lua)
    if self.toggleLog then self.toggleLog[#self.toggleLog + 1] = { col, row } end
    self:tileBump(col, row, from)
    require('src/world/systems/Noise').emit((col - 0.5) * TILE_PX, (row - 0.5) * TILE_PX, require('src/world/systems/Noise').R.switch)
    -- Enemigos encima del activador: un saltito con el golpe (no mueren)
    self:forStanders(col, row, function(e)
        if e.releaseCrawl then e:releaseCrawl() end
        Blame.mark(e, by)
        e.vy, e.onGround = -380, false
    end)
    self:updateSwitchBlocks()
    return 'toggle'
end

-- ── Bloques ON/OFF (tiles con `switchBlock`) ─────────────────────────────────
-- Cada uno depende de un activador (switch_on / switch_off): el conectado en
-- el editor (JSON "blockLinks": [{col, row, from = {c, r}}]) o, si no, el más
-- cercano. Activo = sólido (Bloque ON con el activador en ON; Bloque OFF con
-- él en OFF); inactivo = se atraviesa. El cambio es un cambio de tile: en el
-- servidor va a brokenQueue ('set': sin efectos) y los clientes lo aplican.
local function isActivator(def) return def.name == 'switch_on' or def.name == 'switch_off' end

-- FUENTES: lo que puede encender algo (`links`, `blockLinks`): un Activador ON/OFF o la casilla de una entidad cuyo tipo
-- lleva `source` (la placa de presión, la madriguera final). Todo lo que pregunta si algo está encendido, pregunta aquí.
function Level:isSource(c, r)
    return (self.sources ~= nil and self.sources[r * 65536 + c] ~= nil) or isActivator(self:getDef(c, r))
end
function Level:sourceOn(c, r)
    local s = self.sources and self.sources[r * 65536 + c]
    if s ~= nil then return s end
    return self:getDef(c, r).name == 'switch_on'
end
-- La enciende o la apaga quien la lleva. `show`: que la cámara enseñe lo que ha encendido, como un Activador (Showcase)
function Level:setSource(c, r, on, show)
    local k = r * 65536 + c
    on = on == true
    if not self.sources or self.sources[k] == nil or self.sources[k] == on then return end
    self.sources[k] = on
    if show and on and self.toggleLog then self.toggleLog[#self.toggleLog + 1] = { c, r } end
    self:updateSwitchBlocks()
end

function Level:initSwitchBlocks()
    self.switchBlocks = nil
    local acts, blocks = {}, {}
    for r = 1, self.tileH do
        for c = 1, self.tileW do
            local d = self:getDef(c, r)
            if isActivator(d) then acts[#acts + 1] = { c, r }
            elseif d.switchBlock then blocks[#blocks + 1] = { c, r } end
        end
    end
    if #blocks == 0 then return end
    self.switchBlocks = {}
    for _, b in ipairs(blocks) do
        local src
        if not self:getDef(b[1], b[2]).switchBlock.beat then      -- (un Bloque Beep no tiene activador: su reloj)
            src = self.blockLinks and self.blockLinks[b[2] * 65536 + b[1]]
            if src and not self:isSource(src[1], src[2]) then src = nil end
            if not src then
                local bd
                for _, a in ipairs(acts) do
                    local d = (a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2
                    if not bd or d < bd then src, bd = a, d end
                end
            end
        end
        self.switchBlocks[#self.switchBlocks + 1] = { c = b[1], r = b[2], src = src }
    end
    self:updateSwitchBlocks(true)
end

-- ¿Hay un jugador o una entidad sólida dentro de la celda?
function Level:cellOccupied(c, r)
    local T = TILE_PX
    local x0, y0 = (c - 1) * T, (r - 1) * T
    local function hit(b) return b.x < x0 + T and b.x + b.w > x0 and b.y < y0 + T and b.y + b.h > y0 end
    for _, pa in ipairs(self.players or {}) do
        if pa.alive ~= false and not pa.dying and hit(pa:getOuterBounds()) then return true end
    end
    for _, e in ipairs(self.liveEntities or {}) do
        if e.alive and e.isObstacle and e:isObstacle() and hit(e:getOuterBounds()) then return true end
    end
    return false
end

-- EMPUJAR FUERA de una celda que se acaba de volver sólida a quien esté dentro (jugadores y entidades que se mueven: un
-- Bloque ON/OFF o Beep que se activa NUNCA espera — el usuario, 2026-11-14: «debe activarse da igual si hay una entidad;
-- si hay alguien dentro, se le empuja fuera» —). A cada uno se le mueve lo MENOS posible hacia el lado que tenga sitio
-- (arriba gana los empates: queda de pie encima). Igual en un jugador, el servidor y el cliente online (al recibir el
-- cambio de tile: OnlineAdventureNet), así la predicción no se separa.
local PUSH_PAD = 0.5                       -- px de holgura al sacarlo (que no quede rozando la cara)
-- (`me` = a quien se saca. Tampoco vale un sitio con un CUERPO sólido: agachado encima de un Aplastador, dentro de un Bloque Beep que se enciende, lo más corto era
--  hacia abajo, dentro de él, y contaba como aplastado — 0.6.77 —)
local function boxFree(level, x, y, w, h, me)
    local xs = { x + 1, x + w / 2, x + w - 1 }
    local ys = { y + 1, y + h / 2, y + h - 1 }
    for _, px in ipairs(xs) do
        for _, py in ipairs(ys) do
            local d = level:getDefAt(px, py)
            if d.collision == 'solid' or level:bodyAt(px, py, me) then return false end
        end
    end
    return y + h <= level.tileH * TILE_PX and y >= -TILE_PX and x >= 0 and x + w <= level.tileW * TILE_PX
end
-- `players` = a quién mirar (por defecto level.players; el cliente pasa su jugador predicho)
-- (2026-12-22, la auditoría: cada Bloque Beep que se volvía sólido recorría TODAS las entidades creando su caja y cuatro
--  tablas de movimientos — miles de tablas en un solo paso con cada cambio de frase en la Vía Estelar: un tirón —; ahora
--  las lejanas se descartan por la x antes de pedir su caja, la caja es una de trabajo y los movimientos, fijos)
local PUSH_MOVES = { { 0, -1, 0.8 }, { 0, 1, 1 }, { -1, 0, 1 }, { 1, 0, 1 } }     -- (arriba, abajo, izquierda, derecha)
local PUSH_B = {}
local function pushOut(self, o, b, x0, y0)
    local T = TILE_PX
    if not (b.x < x0 + T and b.x + b.w > x0 and b.y < y0 + T and b.y + b.h > y0) then return end
    local best, bdx, bdy
    for i = 1, 4 do
        local mv = PUSH_MOVES[i]
        local dx, dy = 0, 0
        if mv[2] < 0 then dy = y0 - (b.y + b.h) - PUSH_PAD
        elseif mv[2] > 0 then dy = y0 + T - b.y + PUSH_PAD
        elseif mv[1] < 0 then dx = x0 - (b.x + b.w) - PUSH_PAD
        else dx = x0 + T - b.x + PUSH_PAD end
        local cost = (math.abs(dx) + math.abs(dy)) * mv[3]
        if (not best or cost < best) and boxFree(self, b.x + dx, b.y + dy, b.w, b.h, o) then best, bdx, bdy = cost, dx, dy end
    end
    if not best then bdx, bdy = 0, y0 - (b.y + b.h) - PUSH_PAD end      -- (sin sitio: arriba, encima del bloque)
    o.x, o.y = o.x + bdx, o.y + bdy
    if bdy < 0 and (o.vy or 0) > 0 then o.vy = 0 end
    if bdy > 0 and (o.vy or 0) < 0 then o.vy = 0 end
    if bdx ~= 0 then o.vx = 0 end
end
-- (cambian MUCHOS a la vez — un compás de Bloques Beep: 150 —: las entidades, repartidas por tramos de PUSH_W px de ancho, y cada
--  bloque mira solo las de su tramo, en el orden de siempre. Recorrerlas todas por bloque eran 9 M de instrucciones. Si a
--  alguna la empujan, se reparten otra vez)
local PUSH_W = TILE_PX * 8
local NOBODY = {}
local function pushIndex(level)
    local idx = {}
    for _, e in ipairs(level.liveEntities or {}) do
        local reach = (e.outerW or TILE_PX) / 2 + 2 * TILE_PX
        for b = math.floor((e.x - reach) / PUSH_W), math.floor((e.x + reach) / PUSH_W) do
            local l = idx[b]
            if not l then l = {}; idx[b] = l end
            l[#l + 1] = e
        end
    end
    return idx
end
-- `index` (opcional): el de pushIndex → true si empujó a alguna entidad de lado (hay que repartirlas otra vez)
function Level:pushOutOfCell(c, r, players, index)
    local T = TILE_PX
    local x0, y0 = (c - 1) * T, (r - 1) * T
    for _, pa in ipairs(players or self.players or {}) do
        if pa.alive ~= false and not pa.dying then pushOut(self, pa, pa:getOuterBounds(PUSH_B), x0, y0) end
    end
    if players then return end                                     -- (el cliente: solo su jugador)
    local cx = x0 + T / 2
    local moved = false
    for _, e in ipairs(index and (index[math.floor(cx / PUSH_W)] or NOBODY) or self.liveEntities or {}) do
        -- (lejos en x — con holgura: una caja propia puede pasar de su outerW —: ni se mira)
        if e.alive and math.abs(e.x - cx) <= (e.outerW or T) / 2 + 2 * T
           and not e.solidFull and not (e.isGhost and e:isGhost()) and e.state ~= 'reserve' then
            local x = e.x
            pushOut(self, e, e:getOuterBounds(PUSH_B), x0, y0)
            if e.x ~= x then moved = true end
        end
    end
    return moved
end

-- Pone cada Bloque ON/OFF en su estado según su activador (y cada Bloque Beep según el reloj de compás). `silent` = al cargar
-- (sin cola: todos parten igual). Cambia SIEMPRE: quien esté dentro de uno que se vuelve sólido sale empujado.
function Level:updateSwitchBlocks(silent)
    local index
    for _, b in ipairs(self.switchBlocks or {}) do
        local def = self:getDef(b.c, b.r)
        local sb = def.switchBlock
        if sb then
            local want
            if sb.beat then
                want = require('src/world/systems/BeatClock').wants(self, sb.kind)    -- (Bloque Beep: el reloj de compás)
            else
                local on = b.src and self:sourceOn(b.src[1], b.src[2]) or false
                want = (sb.kind == 'on') == on
            end
            b.pending = nil
            if want ~= sb.active then
                local to = TileTypes.byName[sb.other]
                local _, water, spikes = decTile(self:getRaw(b.c, b.r))
                local new = TileCodec.encode(to.id, water, spikes)
                self.tiles[b.r][b.c] = new
                self.tileVersion = (self.tileVersion or 0) + 1      -- (la caché de bloques lo mira: TileCache)
                if not silent then
                    self.brokenQueue = self.brokenQueue or {}
                    table.insert(self.brokenQueue, { b.c, b.r, new, 'set' })
                    if want then                                       -- (se volvió sólido: fuera quien esté dentro)
                        index = index or pushIndex(self)
                        if self:pushOutOfCell(b.c, b.r, nil, index) then index = nil end
                    end
                end
            end
        end
    end
end

-- ── Hielo fino (tiles con `thinIce`, ver tiles/types/thin_ice.lua) ──────────
-- Avanza `n` estados; del último se rompe. Solo donde se deciden los tiles (un
-- jugador / servidor): el cambio va a brokenQueue con su tipo ('crack' /
-- 'icebreak') y los clientes ponen el tile, la animación, partículas y sonido.
-- En un jugador, `self.tileFx(kind, c, r)` (lo pone AdventureState) hace esos
-- efectos. Devuelve 'crack' | 'break' | nil.
Level.THIN_ICE_WEAR = 0.4          -- s de pie encima por estado (0.8 hasta 0.5.185: el usuario, «más fácil de romper»)
local ICE_B = {}                   -- (la caja de cada jugador al mirar sus pies: reutilizada)
function Level:crackIce(col, row, n, from)
    if self.canBreak == false then return nil end
    local def = self:getDef(col, row)
    if not def.thinIce or not (self.tiles[row] and self.tiles[row][col]) then return nil end
    local raw = self:getRaw(col, row)
    local _, water, spikes = decTile(raw)
    local stage = def.thinIce.stage + (n or 1)
    local kind, new
    if stage >= 4 then
        self:rememberTile(col, row, raw)
        new = water and TILE_WATER or TILE_EMPTY
        kind = 'icebreak'                                      -- (los de encima simplemente caen)
        -- (vuelve a helarse sola: Level:updateIceRegrow; las del lago de un jefe las rehace él; el agua que heló un
        -- Congelador vuelve a ser la de antes y no se rehace: Level:freezeWater)
        local k = row * 65536 + col
        self.iceBrokeAt = self.iceBrokeAt or {}
        self.iceBrokeAt[k] = self.iceClock or 0                  -- (Level:freezeWater espera un poco antes de helarla otra vez)
        local melt = self.iceMelt and self.iceMelt[k]
        if melt then
            self.iceMelt[k] = nil
            new = melt[4]
        elseif not (self.iceManaged and self.iceManaged[k]) then
            self.iceRegrow = self.iceRegrow or {}
            self.iceRegrow[k] = { col, row, 0, TileCodec.encode(TileTypes.byName.thin_ice.id, water, spikes) }
        end
    else
        local name = ({ 'thin_ice', 'thin_ice_1', 'thin_ice_2', 'thin_ice_3' })[stage + 1]
        new = TileCodec.encode(TileTypes.byName[name].id, water, spikes)
        kind = 'crack'
    end
    self.tiles[row][col] = new
    self.tileVersion = (self.tileVersion or 0) + 1      -- (la caché de bloques lo mira: TileCache)
    if self.iceWear then self.iceWear[row * 65536 + col] = nil end
    self.brokenQueue = self.brokenQueue or {}
    table.insert(self.brokenQueue, { col, row, new, kind, from })
    if from ~= 'wear' and from ~= 'melt' then          -- (el hielo que cruje / se rompe se oye; el desgaste y el deshielo, no)
        local Noise = require 'src/world/systems/Noise'
        Noise.emit((col - 0.5) * TILE_PX, (row - 0.5) * TILE_PX, (kind == 'icebreak') and Noise.R.icebreak or Noise.R.crack)
    end
    if kind == 'crack' then self:tileBump(col, row, 'crack') end
    if self.tileFx then self.tileFx(kind, col, row, from) end
    return (kind == 'icebreak') and 'break' or 'crack'
end

-- Desgaste: cada jugador de pie encima de hielo fino lo va agrietando
-- (0.5.186, el usuario: «al caer sobre ellos, e incluso quedándote un rato, no se agrietan»): ATERRIZAR encima tras
-- un salto o una caída (`THIN_ICE_LAND_AIR` s en el aire o más) ya lo agrieta un estado; el desgaste de estar encima,
-- más rápido. Un ground pound tiene su propia regla (3 estados): no suma también el aterrizaje.
Level.THIN_ICE_LAND_AIR = 0.2
local ICE_FEET = { 0, 0, 0 }
function Level:updateThinIce(dt)
    if self.canBreak == false or not self.players then return end
    local T = TILE_PX
    local touched, landed
    for _, pa in ipairs(self.players) do
        local live = not pa.dying and pa.alive ~= false and pa.getOuterBounds
        if live and not pa.onGround then pa._iceAirT = (pa._iceAirT or 0) + dt end
        if pa.onGround and live then
            local lands = (pa._iceAirT or 0) >= Level.THIN_ICE_LAND_AIR and not pa.gpLanded and pa.gpPhase == nil
            pa._iceAirT = 0
            local b = pa:getOuterBounds(ICE_B)
            local fy = b.y + b.h + 2
            ICE_FEET[1], ICE_FEET[2], ICE_FEET[3] = b.x + 3, b.x + b.w / 2, b.x + b.w - 3
            for i = 1, 3 do
                local c, r = math.floor(ICE_FEET[i] / T) + 1, math.floor(fy / T) + 1
                local d = self:getDef(c, r)
                if d.thinIce and math.abs(fy - 2 - (r - 1) * T) <= 4 then
                    touched = touched or {}
                    touched[r * 65536 + c] = { c, r }
                    if lands then landed = landed or {}; landed[r * 65536 + c] = true end
                end
            end
        elseif not live then
            pa._iceAirT = 0
        end
    end
    if not touched then return end
    for k, cr in pairs(touched) do
        if landed and landed[k] then
            self:crackIce(cr[1], cr[2], 1, 'land')              -- (el golpe de caer encima: cruje y se oye)
        else
            self.iceWear = self.iceWear or {}
            self.iceWear[k] = (self.iceWear[k] or 0) + dt
            if self.iceWear[k] >= Level.THIN_ICE_WEAR then self:crackIce(cr[1], cr[2], 1, 'wear') end
        end
    end
end

-- EL HIELO FINO ROTO VUELVE (0.5.186, el usuario: «así como se rompen, todos deben poder reaparecer, como en la pelea
-- de la Gran Bola de Nieve»): a los THIN_ICE_REGROW s se hiela otra vez entero, si no hay nadie en la casilla (un
-- jugador o una entidad con cuerpo: espera a que se aparte). Solo quien decide los tiles (un jugador, el servidor);
-- a los clientes les llega como cualquier tile cambiado ('set'). Las celdas del lago de un jefe (`iceManaged`, la
-- Gran Bola de Nieve) no: tienen sus propias reglas.
Level.THIN_ICE_REGROW = 4
-- ¿HAY ALGUIEN en la caja (x, y, w, h)? Un jugador vivo, o una entidad con cuerpo (un obstáculo o un sólido) que no
-- sea `except` (ni `except2`). LA regla de "¿está libre este sitio?" (0.5.188): el hielo fino que vuelve, el lago de la Gran Bola de
-- Nieve, el sitio de salida de una caja que reaparece (antes cada uno con la suya)
local TAKEN_B = {}
function Level:boxTaken(x, y, w, h, except, except2, noPlayers)
    local b = TAKEN_B
    for _, pa in ipairs(not noPlayers and self.players or {}) do
        if pa ~= except and pa ~= except2 and not pa.dying and pa.alive ~= false and pa.getOuterBounds then
            pa:getOuterBounds(b)
            if b.x < x + w and b.x + b.w > x and b.y < y + h and b.y + b.h > y then return true end
        end
    end
    for _, e in ipairs(self.liveEntities or {}) do
        if e ~= except and e ~= except2 and e.alive and (not e.flying or e.takesCell) and e.getOuterBounds and e.state ~= 'carried'
           and (e.solidFull or (e.isObstacle and e:isObstacle())) then
            e:getOuterBounds(b)
            if b.x < x + w and b.x + b.w > x and b.y < y + h and b.y + b.h > y then return true end
        end
    end
    return false
end
function Level:cellTaken(c, r, except)
    return self:boxTaken((c - 1) * TILE_PX, (r - 1) * TILE_PX, TILE_PX, TILE_PX, except)
end
function Level:updateIceRegrow(dt)
    if self.canBreak == false or not self.iceRegrow then return end
    for k, e in pairs(self.iceRegrow) do
        local d = self:getDef(e[1], e[2])
        if d.thinIce or d.collision ~= 'none' then
            self.iceRegrow[k] = nil                              -- (otra cosa ocupó la casilla: ya no se rehace)
        else
            e[3] = e[3] + dt
            if e[3] >= Level.THIN_ICE_REGROW and not self:cellTaken(e[1], e[2]) then
                self.iceRegrow[k] = nil
                self:setTileRaw(e[1], e[2], e[4])
                self.brokenQueue = self.brokenQueue or {}
                table.insert(self.brokenQueue, { e[1], e[2], e[4], 'set' })
                require('src/world/entities/base/Entity').emitFx('ice_freeze', (e[1] - 0.5) * TILE_PX, (e[2] - 0.5) * TILE_PX)
            end
        end
    end
end

-- EL AGUA QUE HIELA UN CONGELADOR (2026-12-18, el rework del mundo 6: «la fábrica que congela el mar»): el chorro de
-- un Congelador con `iceTime` > 0 convierte la SUPERFICIE del agua que toca (la casilla de agua con aire encima) en
-- HIELO FINO que guarda su agua: se pisa, se agrieta y se rompe como cualquier hielo fino. A los `time` s se derrite:
-- el último ICE_MELT_WARN s se agrieta solo un estado tras otro (el aviso) y luego vuelve a ser el agua de antes (no
-- se rehace como el hielo fino roto: Level:updateIceRegrow). Otro chorro antes de derretirse lo deja entero y le
-- renueva el tiempo. Solo quien decide los tiles (un jugador, el servidor); a los clientes les llega como cualquier
-- tile cambiado ('set'). No hiela: el agua de una inundación, una casilla con alguien dentro (jugador, cuerpo sólido,
-- enemigo que se puede congelar) ni las del lago de un jefe (`iceManaged`).
Level.ICE_MELT_WARN = 1.2
Level.ICE_REFREEZE  = 0.8          -- s que espera una casilla rota antes de que un chorro la vuelva a helar
Level.HEAD_ICE_GAP  = 0.3          -- s entre dos cabezazos que agrietan la misma casilla de hielo fino
local function waterCell(raw, def)
    return def.collision == 'none' and not hasSpikes(raw) and (def.name == 'water' or TileCodec.isWaterlogged(raw))
end
local MELT_B = {}
function Level:freezeWater(col, row, time)
    if self.canBreak == false or not time or time <= 0 then return false end
    if not (self.tiles[row] and self.tiles[row][col]) then return false end
    local k = row * 65536 + col
    local m = self.iceMelt and self.iceMelt[k]
    if m then                                                     -- (ya helada por un chorro: entera otra vez y más tiempo)
        m[3] = math.max(m[3], time)
        if self:getDef(col, row).thinIce and self:getDef(col, row).thinIce.stage > 0 then
            local _, _, spikes = decTile(self:getRaw(col, row))
            local new = TileCodec.encode(TileTypes.byName.thin_ice.id, true, spikes)
            self:setTileRaw(col, row, new)
            self.brokenQueue = self.brokenQueue or {}
            table.insert(self.brokenQueue, { col, row, new, 'set' })
        end
        return true
    end
    if self.iceManaged and self.iceManaged[k] then return false end
    -- (recién rota: espera ICE_REFREEZE s — si no, bajo el chorro se rompía y se volvía a helar muchas veces por segundo,
    --  con su sonido cada vez: el usuario, 2026-12-18 —)
    if self.iceBrokeAt and self.iceBrokeAt[k] and (self.iceClock or 0) - self.iceBrokeAt[k] < Level.ICE_REFREEZE then return false end
    local raw = self:getRaw(col, row)
    if not waterCell(raw, self:getDef(col, row)) then return false end
    local upRaw = self:getRaw(col, row - 1)
    if upRaw and waterCell(upRaw, self:getDef(col, row - 1)) then return false end      -- (solo la superficie)
    if self:cellTaken(col, row) then return false end
    local x, y = (col - 1) * TILE_PX, (row - 1) * TILE_PX
    for _, e in ipairs(self.liveEntities or {}) do
        if e.alive and e.canFreeze and e:canFreeze() and e.getOuterBounds then
            local b = e:getOuterBounds(MELT_B)
            if b.x < x + TILE_PX and b.x + b.w > x and b.y < y + TILE_PX and b.y + b.h > y then return false end
        end
    end
    local new = TileCodec.encode(TileTypes.byName.thin_ice.id, true, select(3, decTile(raw)))
    self.iceMelt = self.iceMelt or {}
    self.iceMelt[k] = { col, row, time, raw }
    self:setTileRaw(col, row, new)
    self.brokenQueue = self.brokenQueue or {}
    table.insert(self.brokenQueue, { col, row, new, 'set' })
    require('src/world/entities/base/Entity').emitFx('ice_freeze', (col - 0.5) * TILE_PX, (row - 0.5) * TILE_PX)
    return true
end
function Level:updateIceMelt(dt)
    self.iceClock = (self.iceClock or 0) + dt                 -- (el reloj del hielo: cabezazos y casillas recién rotas)
    if self.canBreak == false or not self.iceMelt then return end
    local step = Level.ICE_MELT_WARN / 4
    for k, m in pairs(self.iceMelt) do
        local d = self:getDef(m[1], m[2])
        if not d.thinIce then
            self.iceMelt[k] = nil                                -- (otra cosa ocupó la casilla)
        else
            m[3] = m[3] - dt
            -- el aviso: un estado más cada `step` s del último ICE_MELT_WARN s; al acabar, se rompe (vuelve el agua)
            local want = (m[3] <= 0) and 4 or math.max(0, math.min(3, math.floor((Level.ICE_MELT_WARN - m[3]) / step)))
            if want > d.thinIce.stage then self:crackIce(m[1], m[2], want - d.thinIce.stage, 'melt') end
        end
    end
end

-- Animación de un bloque golpeado (solo dibujo): 'head' = saltito hacia arriba,
-- 'pound' = el mismo hacia abajo. La pone quien golpea (un jugador) o el
-- evento del servidor (online); Level:update la hace avanzar.
local BUMP_T = { head = 0.22, pound = 0.22, crack = 0.35 }     -- (crack: el hielo fino tiembla)
function Level:tileBump(col, row, from)
    if not BUMP_T[from] then return end
    self.tileAnim = self.tileAnim or {}
    self.tileAnim[row * 65536 + col] = { kind = from, t = 0, dur = BUMP_T[from] }
end

-- Bloques invisibles (tile `hidden`): cuáles se ven. Solo dibujo; cada juego
-- lo llama con las cajas de SUS jugadores (un jugador: el suyo; online: el
-- propio predicho + los remotos). Un bloque aparece al tocarlo (caja del
-- jugador ampliada 1 px: estar de pie encima cuenta), sigue visible mientras
-- alguien lo toca y, sin contacto, espera `hold` s, parpadea `blink` s y se va.
local HIDDEN_HOLD, HIDDEN_BLINK = 0.25, 0.9
function Level:updateHiddenBlocks(dt, boxes)
    if self.hasHidden == nil then
        self.hasHidden = false
        for r = 1, self.tileH do for c = 1, self.tileW do
            if self:getDef(c, r).hidden then self.hasHidden = true end
        end end
    end
    if not self.hasHidden then return end
    local vis = self.hiddenVis or {}
    self.hiddenVis = vis
    local T = TILE_PX
    local touched = self._hiddenTouched or {}      -- (se reutiliza: sin basura por fotograma)
    self._hiddenTouched = touched
    for k in pairs(touched) do touched[k] = nil end
    for _, b in ipairs(boxes) do
        local c0, c1 = math.floor((b.x - 1) / T) + 1, math.floor((b.x + b.w + 1) / T) + 1
        local r0, r1 = math.floor((b.y - 1) / T) + 1, math.floor((b.y + b.h + 1) / T) + 1
        for r = r0, r1 do
            for c = c0, c1 do
                if self:getDef(c, r).hidden then touched[r * 65536 + c] = true end
            end
        end
    end
    for k in pairs(touched) do
        local st = vis[k]
        if not st then
            vis[k] = { age = 0, left = 0, hold = HIDDEN_HOLD, blink = HIDDEN_BLINK }
        else
            st.left = 0
        end
    end
    for k, st in pairs(vis) do
        st.age = st.age + dt
        if not touched[k] then
            st.left = st.left + dt
            if st.left >= st.hold + st.blink then vis[k] = nil end
        end
    end
end

-- Aplica un cambio de tile recibido del servidor
function Level:setTileRaw(col, row, raw)
    if self.tiles[row] and self.tiles[row][col] ~= nil then
        if self.tiles[row][col] ~= raw then self:rememberTile(col, row, self.tiles[row][col]) end
        self.tiles[row][col] = raw
        self.tileVersion = (self.tileVersion or 0) + 1      -- (la caché de bloques lo mira: TileCache)
    end
end

-- Lo que había en una celda antes de cambiarla (solo dibujo: de qué color
-- salen los trozos de un bloque roto; ver Particles 'block_break')
function Level:rememberTile(col, row, raw)
    self.prevTiles = self.prevTiles or {}
    self.prevTiles[row * 65536 + col] = raw
end
function Level:previousDef(col, row)
    local raw = self.prevTiles and self.prevTiles[row * 65536 + col]
    return raw and TileTypes.get(tileBaseId(raw)) or nil
end

-- Devuelve lista de {dir, x, y, w, h} de pinchos que intersectan la hitbox.
-- Hitbox = BASE del pincho (la misma que dibuja Level:renderDebug).
-- `into` (opcional): la lista que se vacía, rellena y devuelve (quien pregunta en cada paso pasa una suya: sin basura;
-- los pinchos que toca sí son tablas nuevas, pero solo cuando toca alguno)
local SUB_OFFSETS                               -- (esquinas de las 4 subceldas: constante, se calcula una vez)
function Level:getSpikesInBox(bx, by, bw, bh, into)
    local HALF = TILE_PX / 2
    local result = into or {}
    for i = #result, 1, -1 do result[i] = nil end

    local sc = math.max(1, math.floor(bx / TILE_PX))
    local ec = math.min(self.tileW, math.ceil((bx+bw) / TILE_PX) + 1)
    local sr = math.max(1, math.floor(by / TILE_PX))
    local er = math.min(self.tileH, math.ceil((by+bh) / TILE_PX) + 1)

    SUB_OFFSETS = SUB_OFFSETS or {
        {0,    0   },  -- TL
        {HALF, 0   },  -- TR
        {0,    HALF},  -- BL
        {HALF, HALF},  -- BR
    }
    local subOffsets = SUB_OFFSETS

    for row = sr, er do
        for col = sc, ec do
            local raw = self:getRaw(col, row)
            -- Los pinchos sobre un tile trampa son de mentira
            if hasSpikes(raw) and not TileTypes.get(tileBaseId(raw)).fake then
                local _, _, spikes = decTile(raw)
                local tx = (col-1) * TILE_PX
                local ty = (row-1) * TILE_PX
                for i = 1, 4 do
                    local sp = spikes[i]
                    if sp.present then
                        local ox  = subOffsets[i][1]
                        local oy  = subOffsets[i][2]
                        local hx, hy, hw, hh = spikeHitbox(tx+ox, ty+oy, HALF, sp.dir)
                        if bx < hx+hw and bx+bw > hx and
                           by < hy+hh and by+bh > hy then
                            result[#result+1] = {
                                dir = sp.dir,
                                x=hx, y=hy, w=hw, h=hh,
                            }
                        end
                    end
                end
            end
        end
    end
    return result
end

-- ¿Hay alguna subcelda con pincho (real) tocando la caja? Para que las
-- entidades que caminan los traten como obstáculo.
-- (cada andador lo pregunta varias veces por paso y casi siempre es una casilla sin pinchos: los de cada valor de casilla, vistos
-- una vez — false = ninguno —)
local floor = math.floor
local SPIKES_OF = {}
local function spikesOf(raw)
    local sp = false
    if hasSpikes(raw) and not TileTypes.get(tileBaseId(raw)).fake then sp = select(3, decTile(raw)) end
    SPIKES_OF[raw] = sp
    return sp
end
function Level:hasSpikeCellInBox(bx, by, bw, bh)
    local T = TILE_PX
    local sc, ec = floor(bx / T) + 1, floor((bx + bw) / T) + 1
    local sr, er = floor(by / T) + 1, floor((by + bh) / T) + 1
    if sc < 1 then sc = 1 end
    if sr < 1 then sr = 1 end
    if ec > self.tileW then ec = self.tileW end
    if er > self.tileH then er = self.tileH end
    local tiles = self.tiles
    for row = sr, er do
        local line = tiles[row]
        for col = sc, ec do
            local raw = line[col] or 0
            local spikes = SPIKES_OF[raw]
            if spikes == nil then spikes = spikesOf(raw) end
            if spikes then
                local HALF = T / 2
                for i = 1, 4 do
                    if spikes[i].present then
                        local x = (col - 1) * T + ((i - 1) % 2) * HALF
                        local y = (row - 1) * T + floor((i - 1) / 2) * HALF
                        if bx < x + HALF and bx + bw > x and by < y + HALF and by + bh > y then return true end
                    end
                end
            end
        end
    end
    return false
end
end
