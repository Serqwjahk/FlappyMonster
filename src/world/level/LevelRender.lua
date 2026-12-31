-- src/world/level/LevelRender.lua
-- PARTE de src/world/level/Level.lua: el dibujo del nivel (tiles, pinchos, agua con su shader) y las decoraciones.
-- La carga Level.lua con require(...)(Level, P): añade sus funciones a la tabla Level. P = lo que
-- antes eran locales del archivo y comparten las partes.
local Floods     = require 'src/world/systems/Floods'
local PointAreas = require 'src/world/systems/PointAreas'
local SubTiles   = require 'src/world/level/SubTiles'
local SpikeSkins = require 'src/world/level/SpikeSkins'
local WaterSurface = require 'src/fx/WaterSurface'
local BackPlane    = require 'src/world/level/BackPlane'
local TileCache    = require 'src/world/level/TileCache'

return function(Level, P)
local TileCodec = require 'src/world/tiles/TileCodec'
local TileTypes, DIR_UP, DIR_DOWN, DIR_LEFT, DIR_RIGHT, decTile = P.TileTypes, P.DIR_UP, P.DIR_DOWN, P.DIR_LEFT, P.DIR_RIGHT, P.decTile
local tileBaseId, liquidOfRaw, hasSpikes, defOfRaw = P.tileBaseId, P.liquidOfRaw, P.hasSpikes, P.defOfRaw

-- ── Shader de agua ────────────────────────────────────────────────────────────
local waterShader = nil
local shaderOk    = false
require('src/fx/Shaders').define('water', 'assets/shaders/water.glsl')
local function loadWaterShader()
    if waterShader ~= nil then return end
    waterShader = require('src/fx/Shaders').get('water') or false
    shaderOk = waterShader ~= false
    if not shaderOk then waterShader = nil end
end

-- ── Render ────────────────────────────────────────────────────────────────────
local HALF_PX = nil

-- Púa de tile: la imagen del aspecto de pinchos del nivel (SpikeSkins: spike.png / spike_ice.png;
-- hacia arriba, del tamaño de media casilla); las otras direcciones son la misma imagen girada o volteada
local function drawMiniSpike(dir, px, py, size, skin)
        local k = size / SpikeSkins.width(skin)
    love.graphics.setColor(1, 1, 1, 1)
    if dir == DIR_UP then
        SpikeSkins.draw(skin, px, py, 0, k, k)
    elseif dir == DIR_DOWN then
        SpikeSkins.draw(skin, px, py + size, 0, k, -k)
    elseif dir == DIR_LEFT then
        SpikeSkins.draw(skin, px, py + size, -math.pi / 2, k, k)
    elseif dir == DIR_RIGHT then
        SpikeSkins.draw(skin, px + size, py, math.pi / 2, k, k)
    end
end

local SUB_OFF = { { 0, 0 }, { TILE_PX / 2, 0 }, { 0, TILE_PX / 2 }, { TILE_PX / 2, TILE_PX / 2 } }
local RENDER_CTX = {}
local REC_CTX = TileCache.recCtx()        -- (el de GRABAR: leer `time` marca la casilla como animada)
local curBlink = nil                       -- (el aviso de los Bloques Beep, este fotograma)

-- UNA casilla (bloque, mini bloques y pinchos) con su esquina en (px, py): la usan el bucle de siempre y la caché de
-- bloques (src/world/level/TileCache.lua: graba lo que no cambia y lo dibuja en una llamada por trozo)
local function drawCell(self, ctx, col, row, raw, px, py)
    -- (aire, la mayoría de las celdas: no dibuja nada)
    if raw == 0 then
        if self.subCells then
            ctx.x, ctx.y, ctx.col, ctx.row, ctx.raw = px, py, col, row, raw
            SubTiles.renderCell(self, col, row, px, py, ctx)
        end
        return
    end
    -- Aspecto del tipo (el agua se pinta en renderWaterEffect). Los
    -- bloques cuyo trigger no usa el modo en juego (hiddenTriggers, p. ej.
    -- la meta en Cacería) no se dibujan: no tienen colisión.
    ctx.x, ctx.y, ctx.col, ctx.row, ctx.raw = px, py, col, row, raw
    local def = defOfRaw(raw)                  -- (cacheado por valor: Level.lua)
    if def.fake and self.fakeLook then def = self.fakeLook[row * 65536 + col] or def end   -- (pared falsa: su aspecto, FakeLooks)
    if def.warnLook then                                                -- (Bloque Beep: el aviso del beep)
        TileCache.markLive()
        if curBlink then def = def.warnLook end
    end
    if def.live then TileCache.markLive() end      -- (su dibujo depende de un estado del nivel: no se graba)
    local anim = self.tileAnim and self.tileAnim[row * 65536 + col]
    if anim then
        -- Golpeado: el mismo saltito, hacia arriba con un cabezazo y
        -- hacia abajo con un ground pound (se hunde un poco y vuelve)
        local k = anim.t / anim.dur
        love.graphics.push()
        if anim.kind == 'crack' then
            -- Hielo fino que se agrieta: tiembla de lado y se hunde un pelín
            love.graphics.translate(math.floor(math.sin(anim.t * 70) * 3 * (1 - k) + 0.5),
                                    math.floor(math.sin(k * math.pi) * 3))
        else
            local dir = (anim.kind == 'pound') and 1 or -1
            love.graphics.translate(0, dir * math.floor(math.sin(k * math.pi) * TILE_PX * 0.22))
        end
    end
    if not (def.trigger and self.hiddenTriggers and self.hiddenTriggers[def.trigger]) then
        TileTypes.drawTile(def, ctx)
    end
    if anim then love.graphics.pop() end
    -- Subtiles (bloques de un cuarto de casilla)
    if self.subCells then SubTiles.renderCell(self, col, row, px, py, ctx) end

    -- Pinchos (subceldas)
    -- (la mayoría no tiene: se mira el bit antes de descodificar)
    if hasSpikes(raw) then
        local _, _, spikes = decTile(raw)
        local subOff = SUB_OFF
        for i = 1, 4 do
            if spikes[i].present then
                local ox,oy = subOff[i][1], subOff[i][2]
                drawMiniSpike(spikes[i].dir, px+ox, py+oy, HALF_PX, self.spikeSkin)
            end
        end
    end
end
-- (Bloques ON/OFF y Beep: la misma casilla en su otro estado; false = no va y viene)
local function otherState(raw)
    local sb = defOfRaw(raw).switchBlock
    if not sb then return false end
    local _, water, spikes = decTile(raw)
    return TileCodec.encode(TileTypes.byName[sb.other].id, water, spikes)
end
local function subAt(self, col, row) return self.subCells ~= nil and self.subCells[row * 65536 + col] ~= nil end

-- La FIRMA de lo que vale para todo el nivel y cambia el dibujo (si cambia, la caché graba todo de nuevo)
local SIG = {}
local function signature(self)
    local S = package.loaded['src/core/Settings']
    local cb = (S and S.cbSymbols) and true or false
    local s = SIG[self]
    if not s or s.ht ~= self.hiddenTriggers or s.fl ~= self.fakeLook or s.cb ~= cb
       or s.sc ~= self.subCells then
        s = { ht = self.hiddenTriggers, fl = self.fakeLook, cb = cb, sc = self.subCells }
        SIG[self] = s
    end
    return s
end
setmetatable(SIG, { __mode = 'k' })

-- Los BLOQUES DE JEFE que se unen a los de al lado (level.joinOverlay; types/mechanisms/bosswall.lua) no se mueven: cambian
-- los bordes de sus vecinos solo cuando se vuelven sólidos o dejan de serlo. Ese fotograma se graban otra vez los trozos que
-- tocan (antes, con uno solo en el nivel, TODO el nivel se dibujaba bloque a bloque en cada fotograma, con el jefe a pantallas
-- de distancia: de 5 a 9 millones de instrucciones más — rendimiento en consola, 2026-12-31 —)
local function wallsChanged(tc, overlay)
    local seen = tc.joins
    if not seen then seen = setmetatable({}, { __mode = 'k' }); tc.joins = seen end
    for o in pairs(overlay) do
        local on = o:joinsNow()
        if (seen[o] or false) ~= on then
            seen[o] = on
            TileCache.invalidateRect(tc, o.c0 - 2, o.r0 - 2, o.c1 + 2, o.r1 + 2)
        end
    end
end

-- (`noPlane`: el plano de fondo ya se dibujó antes — los estados de nivel lo dibujan detrás de todo: Level:renderBackPlane)
function Level:render(camX, camY, noPlane)
    if not noPlane then self:renderBackPlane(camX, camY) end
    local t = love.timer.getTime()
    HALF_PX = TILE_PX / 2

    local sc2 = math.max(1,          math.floor(camX/TILE_PX)+1)
    local ec2 = math.min(self.tileW, math.ceil((camX+WINDOW_W)/TILE_PX)+1)
    local sr2 = math.max(1,          math.floor(camY/TILE_PX)+1)
    local er2 = math.min(self.tileH, math.ceil((camY+WINDOW_H)/TILE_PX)+1)

    local ctx = RENDER_CTX                 -- (una tabla para todo el fotograma y todos los fotogramas: sin basura)
    ctx.size, ctx.level, ctx.time = TILE_PX, self, t
    REC_CTX.size, REC_CTX.level = TILE_PX, self

    -- (Bloques Beep: en cada beep de aviso se dibujan un momento con su AVISO — una mezcla de los dos estados —; la
    --  colisión no cambia —
    --  src/world/systems/BeatClock.lua —)
    curBlink = self.beat and require('src/world/systems/BeatClock').blink(self)
    if TileCache.usable() then
        local tc = self._tileCache
        if not tc or tc.tiles ~= self.tiles then
            tc = TileCache.new(self.tiles, self.tileW, self.tileH, drawCell, subAt,
                               otherState)
            self._tileCache = tc
        end
        -- (el aspecto de los pinchos cambia con la escena: solo los trozos que tienen)
        if tc.skin ~= self.spikeSkin then
            if tc.made then TileCache.invalidateWith(tc, hasSpikes) end
            tc.skin = self.spikeSkin
        end
        if self.joinOverlay then wallsChanged(tc, self.joinOverlay) end
        TileCache.draw(tc, self, sc2, ec2, sr2, er2, camX, camY, ctx, REC_CTX, signature(self), self.tileAnim, self.tileVersion)
    else
        for row = sr2, er2 do
            local tilesRow = self.tiles[row]
            for col = sc2, ec2 do
                drawCell(self, ctx, col, row, tilesRow[col] or 0, (col-1)*TILE_PX - camX, (row-1)*TILE_PX - camY)
            end
        end
    end

    -- Sin suelo (`openBottom`, los niveles Flappy): la pantalla ve por debajo del nivel (11 filas no llenan el alto), así
    -- que la última fila SIGUE una casilla más (los pilares y los soportes llegan al borde de la pantalla). Se dibuja
    -- como la casilla de debajo (fila tileH + 1): un pilar o un soporte ven el suyo encima y ponen el cuerpo
    if self.openBottom and camY + WINDOW_H > self.heightPx then
        local row, py = self.tileH, self.heightPx - camY
        local tilesRow = self.tiles[row]
        for col = sc2, ec2 do
            local raw = tilesRow[col] or 0
            if raw ~= 0 then
                local def = TileTypes.get(tileBaseId(raw))
                if not (def.trigger and self.hiddenTriggers and self.hiddenTriggers[def.trigger]) then
                    ctx.x, ctx.y, ctx.col, ctx.row, ctx.raw = (col - 1) * TILE_PX - camX, py, col, row + 1, raw
                    TileTypes.drawTile(def, ctx)
                end
            end
        end
    end

    -- Zonas de puntos (detrás de entidades y jugadores)
    PointAreas.render(self, camX, camY)
    -- Zonas de gravedad (velo, borde y partículas: src/world/systems/Gravity.lua)
    require('src/world/systems/Gravity').render(self, camX, camY)
    love.graphics.setColor(1, 1, 1, 1)
end

-- Debug (F1): hitboxes REALES que usa la física. Pinchos en rojo, tiles con
-- efecto de contacto en rojo intenso y formas de colisión no completas en cian.
function Level:renderDebug(camX, camY)
    local sc = math.max(1, math.floor(camX/TILE_PX))
    local ec = math.min(self.tileW, math.ceil((camX+WINDOW_W)/TILE_PX)+1)
    local sr = math.max(1, math.floor(camY/TILE_PX))
    local er = math.min(self.tileH, math.ceil((camY+WINDOW_H)/TILE_PX)+1)
    for row = sr, er do
        for col = sc, ec do
            local t = self:getDef(col, row)
            local hx, hy, hw, hh = TileTypes.worldHitbox(t, col, row)
            if t.mat.contact then
                love.graphics.setColor(1, 0, 0, 0.4)
                love.graphics.rectangle('line', hx - camX, hy - camY, hw, hh)
            elseif t.collision ~= 'none' and not t.fullHitbox then
                love.graphics.setColor(0.2, 1, 1, 0.6)
                love.graphics.rectangle('line', hx - camX, hy - camY, hw, hh)
            end
            local ss = self.subSolid and self.subSolid[SubTiles.key(col, row)]
            for q = 1, 4 do
                if ss and ss[q] then
                    hx, hy, hw, hh = TileTypes.worldHitbox(ss[q], col, row)
                    love.graphics.setColor(0.2, 1, 1, 0.6)
                    love.graphics.rectangle('line', hx - camX, hy - camY, hw, hh)
                end
            end
        end
    end
    -- Burbujas de oxígeno: su círculo de colisión (cian)
    love.graphics.setColor(0.2, 1, 1, 0.8)
    for _, vent in ipairs(self.vents or {}) do
        for _, b in ipairs(vent.oxyBubbles) do
            if b.alive then
                local cx, cy, r = Level.oxyBubbleCircle(b)
                love.graphics.circle('line', cx - camX, cy - camY, r)
            end
        end
    end
    local x0, y0 = (sc-1)*TILE_PX, (sr-1)*TILE_PX
    for _, sp in ipairs(self:getSpikesInBox(x0, y0, (ec-sc+1)*TILE_PX, (er-sr+1)*TILE_PX)) do
        love.graphics.setColor(1, 0.3, 0.3, 0.5)
        love.graphics.rectangle('line', sp.x - camX, sp.y - camY, sp.w, sp.h)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- ¿Celda de agua con la superficie arriba? (encima hay aire: ni líquido ni
-- un bloque macizo, que sería agua apretada contra un techo). Tampoco si el agua
-- de una INUNDACIÓN le llega por encima (la marea que sube sobre el agua fija):
-- las dos son un solo cuerpo y la superficie es la de arriba (la de la marea).
-- (lo que solo depende de las casillas: se puede guardar — ViewCells —)
local function surfaceTile(self, col, row)
    if row <= 1 then return false end
    local d = self:getDef(col, row)
    if d.collision == 'solid' and d.fullHitbox then return false end
    if liquidOfRaw(self:getRaw(col, row - 1)) then return false end
    local up = self:getDef(col, row - 1)
    return not (up.collision == 'solid' and up.fullHitbox)
end
local function floodOver(fl, col, row)
    return fl and fl[1] and Floods.liquidAt(fl, (col - 0.5) * TILE_PX, (row - 1) * TILE_PX - 0.5)
end
function Level:isWaterSurfaceCell(col, row)
    return surfaceTile(self, col, row) and not floodOver(self.floods, col, row)
end

-- La malla de la distorsión: se rellena en cada fotograma (setVertex: sin crear tablas) y solo se vuelve a crear si
-- hacen falta más vértices que nunca (la pantalla creció)
local distortMesh, distortCap, distortN = nil, 0, 0
local dW, dH = 1, 1
local function beginDistort(rects, cw, ch)
    local need = rects * 6
    if need > distortCap then
        distortCap = need
        distortMesh = love.graphics.newMesh(distortCap, 'triangles', 'stream')
    end
    distortN, dW, dH = 0, cw, ch
end
local function vert(x, y)
    distortN = distortN + 1
    distortMesh:setVertex(distortN, x, y, x / dW, y / dH, 1, 1, 1, 1)
end
local function addDistortRect(x, y, w, h)
    if w <= 0 or h <= 0 or distortN + 6 > distortCap then return end
    vert(x, y); vert(x + w, y); vert(x + w, y + h)
    vert(x, y); vert(x + w, y + h); vert(x, y + h)
end

-- Franja de tinte [ya, yb) (px de mundo) entre las x de pantalla x0 y x1
local function tintBand(tint, x0, x1, ya, yb, camY)
    local y0 = math.floor(ya - camY)
    local h = math.floor(yb - camY) - y0
    if h > 0 then love.graphics.setColor(tint); love.graphics.rectangle('fill', x0, y0, x1 - x0, h) end
end

local ViewCells = require 'src/world/level/ViewCells'
local function isLiquidCell(level, c, r) return liquidOfRaw(level.tiles[r][c] or 0) ~= nil end
local function isTopCell(level, c, r) return isLiquidCell(level, c, r) and surfaceTile(level, c, r) end

-- Efecto de los líquidos: distorsión (shader) y tinte según su material.
function Level:renderWaterEffect(camX, camY, sceneCanvas)
    local t = love.timer.getTime()

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(sceneCanvas, 0, 0)

    local sc2 = math.max(1,          math.floor(camX/TILE_PX)+1)
    local ec2 = math.min(self.tileW, math.ceil((camX+WINDOW_W)/TILE_PX)+1)
    local sr2 = math.max(1,          math.floor(camY/TILE_PX)+1)
    local er2 = math.min(self.tileH, math.ceil((camY+WINDOW_H)/TILE_PX)+1)

    -- Distorsión: la escena se vuelve a dibujar con shader, SOLO en las celdas líquidas (tile completo, también el
    -- hueco bajo una plataforma). Todas las celdas van en UNA malla (un rectángulo por celda, con las coordenadas de
    -- la escena como textura) y se dibujan de una vez: antes era un dibujo de pantalla entera por celda, recortado.
    -- (sin una casilla líquida a la vista ni inundaciones, no hay nada que hacer: src/world/level/ViewCells.lua)
    -- (las celdas líquidas, por filas, y cuáles tienen la superficie arriba: guardadas; antes, dos barridos de la pantalla)
    local cells, wet = ViewCells.get(self, 'liquid', sc2, ec2, sr2, er2, isLiquidCell)
    local tops, nTops = ViewCells.get(self, 'waterTop', sc2, ec2, sr2, er2, isTopCell)
    local floods = self.floods
    if floods and not floods[1] then floods = nil end
    if wet == 0 and not (self.floods and self.floods[1]) then return end
    local cw, ch = sceneCanvas:getDimensions()
    beginDistort(((ec2 - sc2 + 1) * (er2 - sr2 + 1)) * 2 + 64, cw, ch)
    -- (las celdas seguidas de una fila, un solo rectángulo: cada vértice es una llamada a setVertex)
    local runX, runW, runCut, runY, runRow
    local j = 1
    for i = 1, wet, 2 do
        local col, row = cells[i], cells[i + 1]
        local top = tops[j] == col and tops[j + 1] == row and j <= nTops
        if top then j = j + 2 end
        if liquidOfRaw(self.tiles[row][col] or 0).distort then
            local px = math.floor((col-1)*TILE_PX - camX)
            -- (en la superficie, sin distorsión justo bajo la ola)
            local cut = top and not floodOver(floods, col, row) and WaterSurface.MARGIN or 0
            if runX and runRow == row and runCut == cut and px == runX + runW then
                runW = runW + TILE_PX
            else
                if runX then addDistortRect(runX, runY + runCut, runW, TILE_PX - runCut) end
                runX, runW, runCut, runRow, runY = px, TILE_PX, cut, row, math.floor((row-1)*TILE_PX - camY)
            end
        end
    end
    if runX then addDistortRect(runX, runY + runCut, runW, TILE_PX - runCut) end
    Floods.renderDistort(self, camX, camY, addDistortRect, Level.liquidOfCell)
    if distortN > 0 then
        if shaderOk and waterShader then
            waterShader:send('time',     t)
            waterShader:send('strength', 0.001)
            waterShader:send('speed',    1.2)
            love.graphics.setShader(waterShader)
        end
        distortMesh:setTexture(sceneCanvas)
        distortMesh:setDrawRange(1, distortN)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(distortMesh, 0, 0)
        if shaderOk and waterShader then love.graphics.setShader() end
    end

    -- Tinte: una sola pasada, color uniforme por material (sin acumulación). Lo que el agua de una inundación
    -- cubre de la celda lleva el tinte de la inundación (la física le da a ella ese trozo: Level:liquidAt / coldAt),
    -- así el agua fija y la marea que la tapa se ven como un solo cuerpo, sin dos tintes.
    j = 1
    for i = 1, wet, 2 do
        local col, row = cells[i], cells[i + 1]
        local top = tops[j] == col and tops[j + 1] == row and j <= nTops
        if top then j = j + 2 end
        do
            local m = liquidOfRaw(self.tiles[row][col] or 0)
            if m.tint then
                local tint = (self.coldWater and m.coldTint) or m.tint          -- (agua helada: Level:coldAt)
                local cT, cB = (row-1)*TILE_PX, row*TILE_PX
                -- Alineado al píxel igual que la franja de la superficie (si
                -- no, con la cámara en posiciones fraccionarias quedaba una
                -- rendija de 1 px entre la superficie y el agua de debajo)
                local x0, x1 = math.floor((col-1)*TILE_PX - camX), math.floor(col*TILE_PX - camX)
                local f, fa, fb
                if floods then f, fa, fb = Floods.coverIn(floods, col, cT, cB) end
                local ownB = f and fa or cB                  -- (lo de la celda que es solo agua fija, desde arriba)
                if ownB > cT then
                    if top and not floodOver(floods, col, row) then
                        -- Superficie con olas (el tinte sigue a la ola: sin borde plano detrás)
                        WaterSurface.draw((col-1)*TILE_PX, col*TILE_PX, cT, ownB, camX, camY, tint, 2, t)
                    else
                        tintBand(tint, x0, x1, cT, ownB, camY)
                    end
                end
                if f then
                    tintBand(Floods.tintOf(f), x0, x1, fa, fb, camY)
                    if fb < cB then tintBand(tint, x0, x1, fb, cB, camY) end
                end
            end
        end
    end

    Floods.renderTint(self, camX, camY, Level.liquidOfCell)

    -- (Los pinchos de celdas con agua ya están en la escena: reciben la
    -- distorsión y el tinte igual que el resto de lo que hay bajo el agua.)

    love.graphics.setColor(1, 1, 1, 1)
end


-- ── Decoraciones: animación y dibujo ────────────────────────────────────────
-- LAS DECORACIONES SE CAEN CON SU BLOQUE (2026-12-17, el usuario: «al romper la nieve, sus decoraciones se quedan
-- flotando en el aire»). Cada decoración del nivel (no las del plano de fondo) busca al cargar el bloque que la SOSTIENE:
-- las que cuelgan (`hang` en su tipo: carámbanos, estalactitas, raíces…) el de ARRIBA; las demás el de ABAJO; si no hay,
-- una pared al lado. Si ese bloque deja de estar (roto, hielo fino partido, un Bloque ON/OFF que se apaga), la
-- decoración desaparece con una nubecilla; si vuelve, vuelve. Solo dibujo: el estado de los bloques ya viaja online.
-- (`level.decoSupport = false`: el editor, que las enseña siempre; un tipo con `floats` — las roturas de estática de la
-- Mente del Espejo — no se apoya en nada)
local function present(level, c, r)
    local col = level:getDef(c, r).collision
    return col == 'solid' or col == 'oneway'
end
local function findSupports(level)
    for _, d in ipairs(level.decorations) do
        if not (d.plane == 'bg' or d.def.plane == 'bg' or d.def.floats) then   -- (`floats`: no se apoya en nada)
            local c, r = d.col, d.row
            local top = not d.sub or d.sub <= 2                 -- (su borde de arriba es el de la casilla)
            local bottom = not d.sub or d.sub >= 3              -- (su borde de abajo es el de la casilla)
            local cand
            if d.def.hang then cand = top and { { c, r - 1 } } or {}
            elseif bottom then cand = { { c, r + 1 } } else cand = {} end
            if #cand == 0 or not present(level, cand[1][1], cand[1][2]) then
                cand = d.sub and { { c + ((d.sub % 2 == 1) and -1 or 1), r } } or { { c - 1, r }, { c + 1, r } }
            end
            for _, k in ipairs(cand) do
                if present(level, k[1], k[2]) then d.support = k; break end
            end
        end
    end
end

-- (`viewer` = el jugador de este aparato, o nil: hay adornos que se abren cuando entra — DecoFx.opened —)
function Level:updateFoliage(dt, viewer)
    if self.decoSupport ~= false and not self._decoSupports then self._decoSupports = true; findSupports(self) end
    -- (el bloque que sostiene a cada una solo se mira si cambió alguna casilla — tileVersion — o cada 30 fotogramas)
    local age = (self._decoAge or 30) + 1
    local look = self.decoSupport ~= false and (age > 30 or self._decoVer ~= self.tileVersion)
    if look then age, self._decoVer = 0, self.tileVersion end
    self._decoAge = age
    for _, d in ipairs(self.decorations) do
        d.animT = d.animT + dt
        if d.def.update then d.def.update(d, dt, viewer) end
        local sp = look and d.support
        if sp then
            local gone = not present(self, sp[1], sp[2])
            if gone and not d.fallen then
                require('src/fx/Particles').emit('smoke', d.x, d.y - TILE_PX / 4)
            end
            d.fallen = gone or nil
        end
    end
end

-- Dibuja las decoraciones de una capa: 'front' (por encima de jugador y
-- enemigos) o 'back' (detrás de ellos, justo después del nivel).
-- Un nivel tiene de cientos a miles y se ven unas decenas: las de cerca (con DECO_SLACK px de más) se guardan en una lista,
-- en su orden, que se rehace cuando la cámara se ha movido eso, cambia la lista o el tamaño, o cada 30 fotogramas.
local DECO_SLACK = 192
local function nearDecorations(self, camX, camY, layer)
    local all, decos = self._decoNear, self.decorations
    if not all then all = {}; self._decoNear = all end
    local v = all[layer]
    if not v then v = { n = 0, age = 30 }; all[layer] = v end
    v.age = v.age + 1
    if v.age <= 30 and v.of == decos and v.total == #decos and v.w == WINDOW_W and v.h == WINDOW_H
       and math.abs(camX - v.x) < DECO_SLACK and math.abs(camY - v.y) < DECO_SLACK then return v, v.n end
    v.age, v.of, v.total, v.w, v.h, v.x, v.y = 0, decos, #decos, WINDOW_W, WINDOW_H, camX, camY
    local n = 0
    for i = 1, #decos do
        local d = decos[i]
        if d.layer == layer then
            local def = d.def
            local m = TILE_PX * def.cullMargin + DECO_SLACK + 1
            local dx, dy = d.x - camX, d.y - camY
            if dx > -m and dx < WINDOW_W + m and dy > -m and dy < WINDOW_H + m and not (d.plane == 'bg' or def.plane == 'bg') then
                n = n + 1; v[n] = d
            end
        end
    end
    for i = n + 1, v.n do v[i] = nil end
    v.n = n
    return v, n
end

function Level:renderDecorations(camX, camY, layer)
    local near, n = nearDecorations(self, camX, camY, layer)
    for i = 1, n do
        local d = near[i]
        if not d.fallen then
            local sx = math.floor(d.x - camX)
            local sy = math.floor(d.y - camY)
            local m  = TILE_PX * d.def.cullMargin
            if sx > -m and sx < WINDOW_W + m and sy > -m and sy < WINDOW_H + m then
                d.def.draw(d, sx, sy)
            end
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- El plano de fondo (src/world/level/BackPlane.lua): después del cielo, antes de todo lo demás
function Level:renderBackPlane(camX, camY) BackPlane.render(self, camX, camY) end

function Level:renderFoliage(camX, camY)     self:renderDecorations(camX, camY, 'front') end
function Level:renderFoliageBack(camX, camY) self:renderDecorations(camX, camY, 'back')  end

P.loadWaterShader = loadWaterShader
end
