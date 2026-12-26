-- src/editor/EditorModel.lua
-- Datos del nivel que se está editando + operaciones, guardado y validación.
-- El formato de salida es el mismo que carga el juego (Level.fromData).

local json     = require 'libs/json'
local Tiles    = require 'src/world/tiles/Tiles'
local Entities = require 'src/world/entities/Entities'
local Level    = require 'src/world/level/Level'
local DT       = require('src/world/decorations/Decorations').types
local BossZones = require 'src/world/systems/BossZones'
local Rooms = require 'src/world/systems/Rooms'
local AutoScroll = require 'src/world/systems/AutoScroll'
local SubTiles  = require 'src/world/level/SubTiles'
local BackPlane = require 'src/world/level/BackPlane'

local Codec = Tiles.codec
local ET    = Entities.types

local Model = {}
Model.__index = Model

local function deepcopy(v)
    if type(v) ~= 'table' then return v end
    local o = {}
    for k, x in pairs(v) do o[k] = deepcopy(x) end
    return o
end
Model.deepcopy = deepcopy

-- ── Crear / cargar ────────────────────────────────────────────────────────────
-- Rejilla vacía (el plano de fondo sin bloques)
function Model.emptyGrid(w, h)
    local g = {}
    for r = 1, h do
        g[r] = {}
        for c = 1, w do g[r][c] = 0 end
    end
    return g
end

function Model.new(w, h, name)
    local m = setmetatable({}, Model)
    m.name, m.width, m.height = name or 'nuevo', w, h
    m.tiles = {}
    for r = 1, h do
        m.tiles[r] = {}
        for c = 1, w do
            local edge = (r == 1 or c == 1 or r == h or c == w)
            m.tiles[r][c] = edge and TILE_BORDER or TILE_EMPTY
        end
    end
    m.bgTiles = Model.emptyGrid(w, h)
    m.playerStart = { 3, h - 2 }
    m.extra = {}
    m.entities, m.foliage, m.vents, m.subtiles, m.links, m.blockLinks, m.fakeLooks = {}, {}, {}, {}, {}, {}, {}
    m.bossZones, m.rooms = {}, {}
    m.autoScroll = nil
    m.path = nil
    return m
end

-- Lo que el editor LEE y ESCRIBE él mismo; cualquier otra clave del nivel (las escenas del Mega Mashup `scenes`, su
-- `event`, lo que traiga un nivel en el futuro) se guarda tal cual en `extra` y se vuelve a escribir al guardar y al
-- probar (el usuario, 2026-10-29: probando el Mashup desde el editor la arena de la Gloomy no se ponía a oscuras —
-- el editor tiraba `scenes` — y guardarlo las habría borrado del archivo)
local KNOWN = {}
for k in ('name name_en parTime width height playerStart tiles bgTiles entities foliage vents bossZones rooms subtiles links '
          .. 'blockLinks fakeLooks autoScroll modes matchTime music snow mirror mirrorPlayer peaceful flappy mud dark coldWater openTop echo light spikeSkin '
          .. 'background time clouds depth surfaceRow'):gmatch('%S+') do KNOWN[k] = true end
Model.KNOWN = KNOWN

function Model.fromData(lvl, path)
    local m = setmetatable({}, Model)
    m.extra = {}
    for k, v in pairs(lvl) do if type(k) == 'string' and not KNOWN[k] then m.extra[k] = deepcopy(v) end end
    m.name   = lvl.name or 'nivel'
    m.name_en = lvl.name_en                                -- (nombre en inglés)
    m.parTime = tonumber(lvl.parTime)                      -- (tiempo objetivo, s; nil = automático por el ancho)
    m.width  = lvl.width
    m.height = lvl.height
    m.tiles  = {}
    for r = 1, m.height do
        m.tiles[r] = {}
        for c = 1, m.width do
            m.tiles[r][c] = math.floor(tonumber(lvl.tiles[r] and lvl.tiles[r][c]) or 0)
        end
    end
    -- El PLANO DE FONDO (src/world/level/BackPlane.lua): siempre una rejilla en el editor; se guarda solo si tiene algo
    m.bgTiles = Model.emptyGrid(m.width, m.height)
    if type(lvl.bgTiles) == 'table' then
        for r = 1, m.height do
            for c = 1, m.width do
                m.bgTiles[r][c] = math.floor(tonumber(lvl.bgTiles[r] and lvl.bgTiles[r][c]) or 0)
            end
        end
    end
    m.playerStart = deepcopy(lvl.playerStart or { 2, 2 })
    m.entities = {}
    for _, ed in ipairs(lvl.entities or lvl.enemies or {}) do
        local n = ET.normalize(ed)
        if n then table.insert(m.entities, n) end
    end
    m.foliage = {}
    for _, fd in ipairs(lvl.foliage or {}) do
        local n = DT.normalize(fd)
        if n then table.insert(m.foliage, n) end
    end
    m.vents   = deepcopy(lvl.vents or {})
    m.links = {}
    for _, l in ipairs(lvl.links or {}) do
        local c, r, id = tonumber(l.col), tonumber(l.row), tonumber(l.to or l.flood)   -- (flood: nombre antiguo)
        if c and r and id then m.links[#m.links + 1] = { col = c, row = r, to = id } end
    end
    m.blockLinks = {}
    for _, l in ipairs(lvl.blockLinks or {}) do
        local c, r, f = tonumber(l.col), tonumber(l.row), l.from
        if c and r and type(f) == 'table' and tonumber(f[1]) and tonumber(f[2]) then
            m.blockLinks[#m.blockLinks + 1] = { col = c, row = r, from = { tonumber(f[1]), tonumber(f[2]) } }
        end
    end
    -- (el aspecto elegido de las paredes falsas: src/world/level/FakeLooks.lua)
    m.fakeLooks = {}
    for _, e in ipairs(lvl.fakeLooks or {}) do
        local c, r = tonumber(e.col), tonumber(e.row)
        if c and r and type(e.look) == 'string' then m.fakeLooks[#m.fakeLooks + 1] = { col = c, row = r, look = e.look } end
    end
    m.subtiles = {}
    for _, o in ipairs(lvl.subtiles or {}) do
        local n = SubTiles.normalize(o)
        if n then table.insert(m.subtiles, n) end
    end
    m.bossZones = {}
    for i, z in ipairs(lvl.bossZones or {}) do
        local n = BossZones.normalize(z, i, lvl.openTop == true)
        if n then table.insert(m.bossZones, n) end
    end
    -- (salas de puzle: src/world/systems/Rooms.lua; la entrada, siempre a la vista en el editor)
    m.rooms = {}
    for i, rm in ipairs(lvl.rooms or {}) do
        local n = Rooms.normalize(rm, i)
        if n then n.entry = n.entry or m:defaultEntry(n); table.insert(m.rooms, n) end
    end
    m.autoScroll = AutoScroll.normalize(lvl.autoScroll)
    -- Modos en los que se ofrece (nil = todos los que admitan el nivel) y
    -- duración de las partidas con tiempo
    m.modes     = type(lvl.modes) == 'table' and deepcopy(lvl.modes) or nil      -- (vacía: en ningún modo)
    m.matchTime = tonumber(lvl.matchTime)
    m.music     = type(lvl.music) == 'string' and lvl.music or nil
    m.snow      = lvl.snow == true or nil                 -- (nieve cayendo: solo visual)
    m.mirror    = lvl.mirror == true or nil               -- (la mente del espejo: efecto de pantalla y de sonido)
    m.mirrorPlayer = lvl.mirrorPlayer == true or nil      -- (la pelea al revés: el jugador tiene los ataques del Espejo)
    m.peaceful  = lvl.peaceful == true or nil             -- (enemigos inofensivos: niveles de prueba)
    m.flappy    = lvl.flappy == true or nil               -- (nivel FLAPPY: se vuela; docs/design/flappy-prequel.md)
    m.mud       = require('src/world/systems/FlightMud').kind(lvl.mud)                  -- (LODO en el fondo de un nivel Flappy: systems/FlightMud)
    m.dark      = lvl.dark == true or nil                 -- (nivel a oscuras, con linterna)
    m.coldWater = (tonumber(lvl.coldWater) or 0) > 0 and tonumber(lvl.coldWater) or nil   -- (agua helada: s hasta congelarse)
    m.openTop   = lvl.openTop == true or nil              -- (sin techo encima del nivel: escenarios de los créditos)
    m.echo      = lvl.echo                                 -- (eco: nil = como 'dark')
    m.light     = lvl.light                                -- (luz ambiente: nil = automática, Level.lightMood)
    m.spikeSkin = (lvl.spikeSkin ~= 'normal') and lvl.spikeSkin or nil   -- (aspecto de los pinchos: solo visual)
    m.background = lvl.background                          -- (fondo: bioma de src/fx/Sky.lua)
    m.time      = lvl.time                                 -- (hora: day/dusk/night)
    m.clouds    = (lvl.clouds == false) and false or nil
    m.depth     = lvl.depth                                -- (fondo de profundidad)
    m.surfaceRow = tonumber(lvl.surfaceRow)               -- (fila de la línea de superficie; nil = auto)
    m.path    = path
    m:fixActivatableIds()
    m:pruneLinks()
    return m
end

function Model.load(path)
    local data = love.filesystem.read(path)
    if not data then return nil, 'No se pudo leer ' .. tostring(path) end
    local ok, lvl = pcall(json.decode, data)
    if not ok or type(lvl) ~= 'table' or not lvl.tiles then return nil, 'JSON inválido: ' .. tostring(path) end
    return Model.fromData(lvl, path)
end

-- ── Serializar ────────────────────────────────────────────────────────────────
function Model:toData()
    local ents = {}
    for _, e in ipairs(self.entities) do table.insert(ents, ET.serialize(e)) end
    local decos = {}
    for _, d in ipairs(self.foliage) do table.insert(decos, DT.serialize(d)) end
    local zones = {}
    for _, z in ipairs(self.bossZones) do table.insert(zones, BossZones.serialize(z)) end
    local rooms = {}
    for _, rm in ipairs(self.rooms) do table.insert(rooms, Rooms.serialize(rm)) end
    -- (solo se guarda `solid` cuando es false: por defecto son sólidos)
    local subs = {}
    for _, o in ipairs(self.subtiles or {}) do
        local d = { col = o.col, row = o.row, sub = o.sub, kind = o.kind }
        if o.solid == false then d.solid = false end
        subs[#subs+1] = d
    end
    local d = {
        name = self.name, name_en = self.name_en, parTime = self.parTime, width = self.width, height = self.height,
        playerStart = self.playerStart, tiles = self.tiles, bgTiles = self:hasBgTiles() and self.bgTiles or nil,
        entities = ents, foliage = decos, vents = self.vents, bossZones = zones, rooms = rooms, subtiles = subs, links = self.links or {}, blockLinks = self.blockLinks or {}, fakeLooks = self.fakeLooks or {},
        autoScroll = AutoScroll.serialize(self.autoScroll),
        modes = self.modes, matchTime = self.matchTime, music = self.music, snow = self.snow, mirror = self.mirror, mirrorPlayer = self.mirrorPlayer, peaceful = self.peaceful, flappy = self.flappy, mud = self.mud, dark = self.dark, openTop = self.openTop, echo = self.echo, light = self.light, spikeSkin = self.spikeSkin,
        coldWater = self.coldWater,
        background = self.background, time = self.time, clouds = self.clouds,
        depth = self.depth, surfaceRow = self.surfaceRow,
    }
    for k, v in pairs(self.extra or {}) do if d[k] == nil then d[k] = deepcopy(v) end end
    return d
end

-- JSON estable y legible: claves ordenadas, una fila de tiles por línea.
local function enc(v, ind)
    if type(v) ~= 'table' then return json.encode(v) end
    if #v > 0 or next(v) == nil then
        local parts = {}
        for i = 1, #v do parts[i] = enc(v[i], ind) end
        return '[' .. table.concat(parts, ',') .. ']'
    end
    local keys = {}
    for k in pairs(v) do keys[#keys+1] = k end
    table.sort(keys)
    local parts = {}
    for _, k in ipairs(keys) do parts[#parts+1] = json.encode(k) .. ':' .. enc(v[k], ind) end
    return '{' .. table.concat(parts, ',') .. '}'
end

function Model:encode()
    local d = self:toData()
    local out = { '{' }
    local function line(s, last) out[#out+1] = '  ' .. s .. (last and '' or ',') end
    line('"name": ' .. json.encode(d.name))
    if d.name_en and d.name_en ~= '' then line('"name_en": ' .. json.encode(d.name_en)) end
    if d.parTime then line('"parTime": ' .. json.encode(d.parTime)) end
    line('"width": ' .. d.width)
    line('"height": ' .. d.height)
    line('"playerStart": ' .. enc(d.playerStart))
    local rows = {}
    for r = 1, d.height do rows[r] = '    ' .. enc(d.tiles[r]) end
    out[#out+1] = '  "tiles": [\n' .. table.concat(rows, ',\n') .. '\n  ],'
    -- (el plano de fondo, con el mismo formato: solo si tiene algún bloque)
    if d.bgTiles then
        local brows = {}
        for r = 1, d.height do brows[r] = '    ' .. enc(d.bgTiles[r]) end
        out[#out+1] = '  "bgTiles": [\n' .. table.concat(brows, ',\n') .. '\n  ],'
    end
    local function list(name, items, last)
        if #items == 0 then line('"' .. name .. '": []', last); return end
        local l = {}
        for i, it in ipairs(items) do l[i] = '    ' .. enc(it) end
        out[#out+1] = '  "' .. name .. '": [\n' .. table.concat(l, ',\n') .. '\n  ]' .. (last and '' or ',')
    end
    list('entities', d.entities)
    list('foliage', d.foliage)
    -- Campos opcionales al final (solo si existen)
    local tail = {}
    if #d.subtiles > 0 then tail[#tail+1] = function(last) list('subtiles', d.subtiles, last) end end
    if #d.links > 0 then tail[#tail+1] = function(last) list('links', d.links, last) end end
    if #d.blockLinks > 0 then tail[#tail+1] = function(last) list('blockLinks', d.blockLinks, last) end end
    if #d.fakeLooks > 0 then tail[#tail+1] = function(last) list('fakeLooks', d.fakeLooks, last) end end
    if #d.bossZones > 0 then tail[#tail+1] = function(last) list('bossZones', d.bossZones, last) end end
    if #d.rooms > 0 then tail[#tail+1] = function(last) list('rooms', d.rooms, last) end end
    if d.autoScroll then tail[#tail+1] = function(last) line('"autoScroll": ' .. enc(d.autoScroll), last) end end
    if d.modes then tail[#tail+1] = function(last) line('"modes": ' .. enc(d.modes), last) end end
    if d.matchTime then tail[#tail+1] = function(last) line('"matchTime": ' .. json.encode(d.matchTime), last) end end
    if d.music then tail[#tail+1] = function(last) line('"music": ' .. json.encode(d.music), last) end end
    if d.snow then tail[#tail+1] = function(last) line('"snow": true', last) end end
    if d.mirror then tail[#tail+1] = function(last) line('"mirror": true', last) end end
    if d.mirrorPlayer then tail[#tail+1] = function(last) line('"mirrorPlayer": true', last) end end
    if d.peaceful then tail[#tail+1] = function(last) line('"peaceful": true', last) end end
    if d.flappy then tail[#tail+1] = function(last) line('"flappy": true', last) end end
    if d.mud then tail[#tail+1] = function(last) line('"mud": ' .. (type(d.mud) == 'string' and json.encode(d.mud) or 'true'), last) end end
    if d.dark then tail[#tail+1] = function(last) line('"dark": true', last) end end
    if d.coldWater then tail[#tail+1] = function(last) line('"coldWater": ' .. json.encode(d.coldWater), last) end end
    if d.openTop then tail[#tail+1] = function(last) line('"openTop": true', last) end end
    if d.echo ~= nil then tail[#tail+1] = function(last) line('"echo": ' .. tostring(d.echo == true), last) end end
    if d.light then tail[#tail+1] = function(last) line('"light": "' .. d.light .. '"', last) end end
    if d.spikeSkin then tail[#tail+1] = function(last) line('"spikeSkin": "' .. d.spikeSkin .. '"', last) end end
    if d.background then tail[#tail+1] = function(last) line('"background": ' .. json.encode(d.background), last) end end
    if d.time then tail[#tail+1] = function(last) line('"time": ' .. json.encode(d.time), last) end end
    if d.clouds == false then tail[#tail+1] = function(last) line('"clouds": false', last) end end
    if d.depth then tail[#tail+1] = function(last) line('"depth": ' .. json.encode(d.depth), last) end end
    if d.surfaceRow then tail[#tail+1] = function(last) line('"surfaceRow": ' .. json.encode(d.surfaceRow), last) end end
    -- (lo que el editor no conoce, tal cual — `extra` —; en orden, para que guardar dos veces dé lo mismo)
    local ek = {}
    for k in pairs(self.extra or {}) do if not KNOWN[k] then ek[#ek+1] = k end end
    table.sort(ek)
    for _, k in ipairs(ek) do
        local v = d[k]
        if type(v) == 'table' and #v > 0 then tail[#tail+1] = function(last) list(k, v, last) end
        elseif v ~= nil then tail[#tail+1] = function(last) line(json.encode(k) .. ': ' .. enc(v), last) end end
    end
    list('vents', d.vents, #tail == 0)
    for i, f in ipairs(tail) do f(i == #tail) end
    out[#out+1] = '}'
    return table.concat(out, '\n') .. '\n'
end

-- Guarda en la carpeta del juego (assets/levels/...). Requiere ejecutar el
-- juego desde su carpeta (no empaquetado en .love).
function Model:save(relPath)
    local src = love.filesystem.getSource()
    local info = love.filesystem.getInfo('main.lua')
    if not src or not info or src:match('%.love$') then
        return false, 'Solo se puede guardar ejecutando el juego desde su carpeta'
    end
    local ok, err = require('src/editor/ToolShell').writeSafe(src .. '/' .. relPath, self:encode())
    if not ok then return false, err end
    self.path = relPath
    return true
end

-- Nivel del juego (para dibujar) a partir de estos datos
function Model:buildLevel()
    local d = deepcopy(self:toData())
    d._editor = true                  -- (los bloques de fase se ven tal cual: PhaseBlocks)
    return Level.fromData(d)
end

-- ── Copias (deshacer) ─────────────────────────────────────────────────────────
-- TODO lo del modelo menos dónde está guardado. (Antes era una lista de claves a mano y faltaban `fakeLooks` y `extra`:
-- deshacer no devolvía el aspecto de una pared falsa ni «Enseñar sus bloques»; así, una clave nueva entra sola.)
local NOT_IN_SNAPSHOT = { path = true }
function Model:snapshot()
    local s = {}
    for k, v in pairs(self) do if not NOT_IN_SNAPSHOT[k] and type(v) ~= 'function' then s[k] = deepcopy(v) end end
    return s
end

function Model:restore(s)
    for k, v in pairs(self) do if not NOT_IN_SNAPSHOT[k] and type(v) ~= 'function' then self[k] = nil end end
    for k, v in pairs(s) do self[k] = deepcopy(v) end
end

-- ── Celdas ────────────────────────────────────────────────────────────────────
function Model:inBounds(c, r) return c >= 1 and r >= 1 and c <= self.width and r <= self.height end
function Model:get(c, r) return self:inBounds(c, r) and self.tiles[r][c] or nil end

-- ── El plano de fondo (bgTiles: solo bloques, sin agua ni pinchos) ────────────
function Model:hasBgTiles()
    for _, row in ipairs(self.bgTiles or {}) do
        for _, v in ipairs(row) do if v ~= 0 then return true end end
    end
    return false
end
function Model:getBg(c, r) return self:inBounds(c, r) and self.bgTiles[r][c] or nil end

-- ¿Por qué no puede ir el bloque `id` al plano? (nil = sí puede; TILE_EMPTY = quitar, siempre)
function Model:bgRefuses(id)
    if id == TILE_EMPTY then return nil end
    local def = Tiles.get(id)
    if BackPlane.allows(def) then return nil end
    return (def and def.label or tostring(id)) .. ': no puede ir en el plano de fondo (solo bloques que se ven sólidos)'
end

-- Pone el bloque `id` en el plano (TILE_EMPTY = quitarlo). Devuelve si cambió y, si no se puede, el motivo
function Model:setBg(c, r, id)
    if not self:inBounds(c, r) then return false end
    local why = self:bgRefuses(id)
    if why then return false, why end
    local raw = (id == TILE_EMPTY) and 0 or Codec.encode(id, false, nil)
    if self.bgTiles[r][c] == raw then return false end
    self.bgTiles[r][c] = raw
    return true
end

function Model:set(c, r, raw)
    if not self:inBounds(c, r) or self.tiles[r][c] == raw then return false end
    -- (el aspecto elegido de un grupo de paredes falsas lo guarda UNA de sus casillas: si es esta la que se va, pasa a
    -- las que quedan)
    local look = #(self.fakeLooks or {}) > 0 and self:isFakeWall(c, r) and self:fakeLookAt(c, r) or nil
    self.tiles[r][c] = raw
    if look and not self:isFakeWall(c, r) then
        for i = #self.fakeLooks, 1, -1 do
            if self.fakeLooks[i].col == c and self.fakeLooks[i].row == r then table.remove(self.fakeLooks, i) end
        end
        for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
            if self:isFakeWall(c + d[1], r + d[2]) and not self:fakeLookAt(c + d[1], r + d[2]) then
                self:setFakeLook(c + d[1], r + d[2], look)
            end
        end
    end
    -- (si deja de ser un activador ON/OFF, sus conexiones desaparecen con él;
    -- si deja de ser un Bloque ON/OFF, la suya también)
    if self.blockLinks and #self.blockLinks > 0 and not self:isSwitchBlock(c, r) then self:setBlockLink(c, r, nil) end
    self:dropSource(c, r)
    return true
end

-- Cambia el tipo conservando agua y pinchos de la celda
function Model:setId(c, r, id)
    local raw = self:get(c, r); if not raw then return false end
    local _, wl, sp = Codec.decode(raw)
    return self:set(c, r, Codec.encode(id, wl, sp))
end

-- Relleno por inundación: todas las celdas conectadas con la misma "clave" (`grid`: otra rejilla, la del plano de fondo)
function Model:flood(c, r, keyFn, apply, grid)
    grid = grid or self.tiles
    local start = self:inBounds(c, r) and grid[r][c]; if not start then return 0 end
    local key = keyFn(start)
    local seen, q, n = {}, { { c, r } }, 0
    seen[r * 100000 + c] = true
    local head = 1
    while head <= #q do
        local cc, rr = q[head][1], q[head][2]; head = head + 1
        if apply(cc, rr) then n = n + 1 end
        for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
            local nc, nr = cc + d[1], rr + d[2]
            local k = nr * 100000 + nc
            if not seen[k] and self:inBounds(nc, nr) and keyFn(grid[nr][nc]) == key then
                seen[k] = true; q[#q+1] = { nc, nr }
            end
        end
    end
    return n
end

-- Redimensionar. Por defecto crece / encoge por la derecha y por abajo; `fromLeft` / `fromTop`: por la izquierda / por
-- arriba (todo lo del nivel se corre con él). Lo que queda fuera se descarta.
function Model:resize(w, h, fromLeft, fromTop)
    local dc, dr = fromLeft and (w - self.width) or 0, fromTop and (h - self.height) or 0
    local function grid(old)
        local t = {}
        for r = 1, h do
            t[r] = {}
            for c = 1, w do t[r][c] = (old and old[r - dr] and old[r - dr][c - dc]) or 0 end
        end
        return t
    end
    self.tiles, self.bgTiles, self.width, self.height = grid(self.tiles), grid(self.bgTiles), w, h
    if dc ~= 0 or dr ~= 0 then self:shiftObjects(dc, dr) end
    local function keep(list)
        local o = {}
        for _, x in ipairs(list or {}) do if self:inBounds(x.col, x.row) then o[#o+1] = x end end
        return o
    end
    self.entities, self.foliage, self.vents = keep(self.entities), keep(self.foliage), keep(self.vents)
    self.subtiles, self.links, self.blockLinks = keep(self.subtiles), keep(self.links), keep(self.blockLinks)
    self.fakeLooks = keep(self.fakeLooks)
    if self.extra and self.extra.revealBlocks then self.extra.revealBlocks = keep(self.extra.revealBlocks) end
    local function crop(list, minW, minH)
        local out = {}
        for _, z in ipairs(list) do
            -- (la que asoma por la izquierda o por arriba se recorta; la que se queda fuera del todo, fuera)
            if z.col < 1 then z.w = z.w + z.col - 1; z.col = 1 end
            if z.row < 1 then z.h = z.h + z.row - 1; z.row = 1 end
            if z.w > 0 and z.h > 0 and z.col <= w and z.row <= h then
                z.w = math.max(minW, math.min(z.w, w - z.col + 1)); z.h = math.max(minH, math.min(z.h, h - z.row + 1))
                out[#out + 1] = z
            end
        end
        return out
    end
    self.bossZones, self.rooms = crop(self.bossZones, 4, 3), crop(self.rooms, 3, 3)
    self.playerStart[1] = math.max(1, math.min(self.playerStart[1], w))
    self.playerStart[2] = math.max(1, math.min(self.playerStart[2], h))
    self:pruneLinks(true)
end

-- Corre las propiedades que son POSICIONES (rutas, puntos, esquinas) de una entidad
function Model.shiftProps(e, dc, dr)
    local t = ET.get(e.type)
    if not t or (dc == 0 and dr == 0) then return end
    for _, p in ipairs(t.schema) do
        local v = e.props[p.key]
        if type(v) == 'table' then
            if p.kind == 'patrol' then e.props[p.key] = { left = v.left + dc, right = v.right + dc }
            elseif p.kind == 'point' then e.props[p.key] = { col = v.col + dc, row = v.row + dr }
            elseif p.kind == 'points' then
                local o = {}
                for i, q in ipairs(v) do o[i] = { col = q.col + dc, row = q.row + dr } end
                e.props[p.key] = o
            end
        end
    end
end

-- La entrada de una sala de puzle va con ella
function Model.shiftEntry(rm, dc, dr)
    if rm.entry then rm.entry = { rm.entry[1] + dc, rm.entry[2] + dr } end
end

-- Corre TODO lo que no es rejilla (crecer por la izquierda o por arriba)
function Model:shiftObjects(dc, dr)
    local function mv(o) o.col, o.row = o.col + dc, o.row + dr end
    for _, e in ipairs(self.entities) do mv(e); Model.shiftProps(e, dc, dr) end
    for _, list in ipairs({ self.foliage, self.vents, self.subtiles, self.links, self.fakeLooks, self.bossZones, self.rooms,
                            self.extra and self.extra.revealBlocks or {} }) do
        for _, o in ipairs(list) do mv(o) end
    end
    for _, rm in ipairs(self.rooms) do Model.shiftEntry(rm, dc, dr) end
    for _, l in ipairs(self.blockLinks) do mv(l); l.from = { l.from[1] + dc, l.from[2] + dr } end
    self.playerStart = { self.playerStart[1] + dc, self.playerStart[2] + dr }
    if self.surfaceRow then self.surfaceRow = math.max(1, self.surfaceRow + dr) end
    local a = self.autoScroll
    if a then
        a.startCol = math.max(1, a.startCol + dc)
        if a.endCol > 0 then a.endCol = math.max(1, a.endCol + dc) end
    end
end

-- ── Lo que hay en una casilla, por capas independientes ───────────────────────
-- El JSON guarda un solo número por casilla (bloque + bit de agua + pinchos), pero para el editor son TRES cosas: se
-- mueven, copian y borran por separado (mover una plataforma sumergida deja el agua en su sitio).
-- AGUA: el bloque 9 y el bit de agua son lo MISMO para el juego (Level:liquidOfCell); aquí también.
Model.FAKE_SPIKE_BASE = Tiles.types.byName.fake_spikes.id
function Model:cell(c, r, plane)
    if not self:inBounds(c, r) then return nil end
    if plane == 'bg' then
        local id = Codec.id(self.bgTiles[r][c])
        return { block = id ~= TILE_EMPTY and id or nil, water = false, spikes = {} }
    end
    local id, wl, sp = Codec.decode(self.tiles[r][c])
    local out = { block = (id ~= TILE_EMPTY and id ~= TILE_WATER) and id or nil, water = wl or id == TILE_WATER, spikes = {} }
    for i = 1, 4 do if sp[i].present then out.spikes[i] = sp[i].dir end end
    return out
end

function Model.rawOf(cell)
    local sp = {}
    for i = 1, 4 do sp[i] = { present = cell.spikes[i] ~= nil, dir = cell.spikes[i] or 0 } end
    local id = cell.block or (cell.water and TILE_WATER or TILE_EMPTY)
    return Codec.encode(id, cell.water and cell.block ~= nil, sp)
end

function Model:setCell(c, r, cell, plane)
    if plane == 'bg' then return self:setBg(c, r, cell.block or TILE_EMPTY) end
    return self:set(c, r, Model.rawOf(cell))
end

-- Pone (id) o quita (nil) el BLOQUE; el agua y los pinchos de la casilla se quedan. Un bloque macizo sobre agua la
-- tapa (como siempre); uno que no lo es (plataforma, meta…) queda sumergido
function Model:placeBlock(c, r, id, plane)
    if id == TILE_EMPTY then id = nil end
    if id == TILE_WATER then return self:paintWater(c, r, true) end
    if plane == 'bg' then return self:setBg(c, r, id or TILE_EMPTY) end
    local cell = self:cell(c, r)
    if not cell then return false end
    if id == cell.block then return false end
    local d = id and Tiles.get(id)
    if d and (d.collision == 'solid' or d.mat.liquid) and Codec.id(self.tiles[r][c]) == TILE_WATER then cell.water = false end
    cell.block = id
    return self:setCell(c, r, cell)
end

function Model:paintWater(c, r, on)
    local cell = self:cell(c, r)
    if not cell or cell.water == on then return false end
    cell.water = on
    return self:setCell(c, r, cell)
end

-- Pincho (dir) o nada (nil) en ese cuarto. `fake`: de mentira — su casilla lleva la base de pinchos falsos, que se va
-- con el último —
function Model:placeSpike(c, r, sub, dir, fake)
    local cell = self:cell(c, r)
    if not cell then return false end
    cell.spikes[sub] = dir
    if dir and fake and not cell.block then cell.block = Model.FAKE_SPIKE_BASE end
    if dir and not fake and cell.block == Model.FAKE_SPIKE_BASE then cell.block = nil end
    if cell.block == Model.FAKE_SPIKE_BASE and next(cell.spikes) == nil then cell.block = nil end
    return self:setCell(c, r, cell)
end

-- ── Bloques falsos ────────────────────────────────────────────────────────────
local FAKE_WALL = Tiles.types.byName.fake_solid.id
function Model:isFakeWall(c, r)
    local raw = self:get(c, r)
    return raw ~= nil and Codec.id(raw) == FAKE_WALL
end
-- Las paredes falsas que se tocan forman un GRUPO y comparten aspecto: lista de { c, r } y el conjunto de claves
function Model:fakeGroup(c, r)
    if not self:isFakeWall(c, r) then return {}, {} end
    local cells, seen = { { c, r } }, { [r * 65536 + c] = true }
    local head = 1
    while cells[head] do
        local cc, rr = cells[head][1], cells[head][2]; head = head + 1
        for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
            local nc, nr = cc + d[1], rr + d[2]
            local k = nr * 65536 + nc
            if not seen[k] and self:isFakeWall(nc, nr) then seen[k] = true; cells[#cells + 1] = { nc, nr } end
        end
    end
    return cells, seen
end
-- Aspecto ELEGIDO del grupo (nombre del bloque) o nil = automático
function Model:fakeLookAt(c, r)
    local _, inGroup = self:fakeGroup(c, r)
    local look
    for _, e in ipairs(self.fakeLooks or {}) do if inGroup[e.row * 65536 + e.col] then look = e.look end end
    return look
end
function Model:setFakeLook(c, r, look)
    local _, inGroup = self:fakeGroup(c, r)
    local keep = {}
    for _, e in ipairs(self.fakeLooks or {}) do if not inGroup[e.row * 65536 + e.col] then keep[#keep + 1] = e end end
    if look then keep[#keep + 1] = { col = c, row = r, look = look } end
    self.fakeLooks = keep
end

-- La versión FALSA de un bloque: { id, look } o nil si no la tiene. Los que tienen la suya (plataforma, lava…), esa;
-- cualquier otro bloque macizo del catálogo, una pared falsa con su aspecto (src/world/level/FakeLooks.lua)
local fakeOf
function Model.fakeVersion(id)
    if not fakeOf then
        fakeOf = {}
        for _, t in ipairs(Tiles.types.list) do
            if t.fake and t.id ~= FAKE_WALL and t.id ~= Model.FAKE_SPIKE_BASE then
                fakeOf[Tiles.types.byName[t.mimics].id] = { id = t.id }
            end
        end
        for _, n in ipairs(require('src/world/level/FakeLooks').choices()) do
            local tid = Tiles.types.byName[n].id
            fakeOf[tid] = fakeOf[tid] or { id = FAKE_WALL, look = n }
        end
    end
    return fakeOf[id]
end
-- El bloque de verdad al que imita el falso de esa casilla (id), o nil si ahí no hay un falso
function Model:realVersion(c, r)
    local raw = self:get(c, r)
    local d = raw and Tiles.get(Codec.id(raw))
    if not (d and d.fake) or d.id == Model.FAKE_SPIKE_BASE then return nil end
    local look = d.id == FAKE_WALL and self:fakeLookAt(c, r)
    return Tiles.types.byName[look or d.mimics].id
end

-- Rodear el mapa con el tile de borde
function Model:frame(id)
    for c = 1, self.width do self:setId(c, 1, id); self:setId(c, self.height, id) end
    for r = 1, self.height do self:setId(1, r, id); self:setId(self.width, r, id) end
end

-- ── Objetos ───────────────────────────────────────────────────────────────────
-- Entidad en la celda (las de subcelda solo si coincide la subcelda)
function Model:entityAt(c, r, sub)
    for i = #self.entities, 1, -1 do
        local e = self.entities[i]
        if e.col == c and e.row == r and (sub == nil or e.sub == nil or e.sub == sub) then return e, i end
    end
end

-- ¿Hay un bloque sólido justo encima de esa subcelda (techo)?
function Model:ceilingAbove(c, r, sub)
    local rr = (sub and sub <= 2 or not sub) and r - 1 or r
    local raw = (rr >= 1) and self:get(c, rr) or TILE_SOLID
    if not raw then return false end
    local def = Tiles.get(Codec.id(raw))
    return def ~= nil and def.collision == 'solid' and not def.fake
end

-- Devuelve la entidad nueva, o nil y el motivo si no se puede colocar ahí
function Model:addEntity(typeName, c, r, sub)
    local def = ET.get(typeName)
    if def and def.ceilingOnly and not self:ceilingAbove(c, r, def.placement == 'sub' and sub or nil) then
        return nil, def.label .. ': solo se puede colocar justo debajo de un bloque sólido (techo)'
    end
    local n = ET.normalize({ type = typeName, col = c, row = r, sub = sub })
    if n then table.insert(self.entities, n) end
    if n and def and def.activatable then self:fixActivatableIds() end
    return n
end

-- ── Conexiones: bloques ON/OFF → objetos activables ──────────────────────────
-- (entidades cuyo tipo tiene `activatable`: inundaciones...)
function Model:activatables()
    local out = {}
    for _, e in ipairs(self.entities) do
        local t = ET.get(e.type)
        if t and t.activatable then out[#out + 1] = e end
    end
    return out
end
function Model:floods()
    local out = {}
    for _, e in ipairs(self.entities) do if e.type == 'flood' then out[#out + 1] = e end end
    return out
end
function Model:activatableById(id)
    for _, e in ipairs(self:activatables()) do if (tonumber(e.props.id) or 1) == id then return e end end
end

-- Cada objeto activable con un número (id) distinto: los repetidos (o los
-- antiguos, que no lo tenían: todos valen 1) reciben el siguiente libre
function Model:fixActivatableIds()
    local used, maxId = {}, 0
    for _, e in ipairs(self:activatables()) do maxId = math.max(maxId, tonumber(e.props.id) or 1) end
    for _, e in ipairs(self:activatables()) do
        local id = tonumber(e.props.id) or 1
        if used[id] then maxId = maxId + 1; id = maxId end
        e.props.id, used[id] = id, true
    end
end

function Model:isSwitch(c, r)
    local raw = self:get(c, r)
    local n = raw and Tiles.get(Codec.id(raw)).name
    return n == 'switch_on' or n == 'switch_off'
end

-- Una FUENTE que es un objeto (campo `source` de su tipo: la placa de presión, la madriguera): también se conecta, por su
-- CASILLA, como un Activador
function Model:sourceAt(c, r)
    for _, e in ipairs(self.entities) do
        if e.col == c and e.row == r then
            local t = ET.get(e.type)
            if t and t.source then return e end
        end
    end
end
function Model:isSource(c, r) return self:isSwitch(c, r) or self:sourceAt(c, r) ~= nil end
-- Si en (c, r) ya no hay nada que encienda, sus conexiones desaparecen con ello
function Model:dropSource(c, r)
    if #(self.links or {}) + #(self.blockLinks or {}) == 0 or self:isSource(c, r) then return end
    self:setLink(c, r, nil)
    for i = #(self.blockLinks or {}), 1, -1 do
        local l = self.blockLinks[i]
        if l.from[1] == c and l.from[2] == r then table.remove(self.blockLinks, i) end
    end
end

function Model:linkAt(c, r)
    for i, l in ipairs(self.links or {}) do if l.col == c and l.row == r then return l, i end end
end

-- Un activador puede mover VARIOS objetos (una fila de `links` por cada uno)
function Model:linksAt(c, r)
    local out = {}
    for _, l in ipairs(self.links or {}) do if l.col == c and l.row == r then out[#out + 1] = l end end
    return out
end
function Model:hasLink(c, r, id)
    for _, l in ipairs(self:linksAt(c, r)) do if l.to == id then return true end end
    return false
end
-- Conecta / desconecta el objeto `id`, sin tocar los demás. Devuelve true si queda conectado
function Model:toggleLink(c, r, id)
    self.links = self.links or {}
    for i, l in ipairs(self.links) do
        if l.col == c and l.row == r and l.to == id then table.remove(self.links, i); return false end
    end
    self.links[#self.links + 1] = { col = c, row = r, to = id }
    return true
end

-- Deja el bloque (c, r) conectado SOLO al objeto `id` (nil = quitar todas sus conexiones)
function Model:setLink(c, r, id)
    self.links = self.links or {}
    local changed = false
    for i = #self.links, 1, -1 do
        local l = self.links[i]
        if l.col == c and l.row == r and l.to ~= id then table.remove(self.links, i); changed = true end
    end
    if id and not self:hasLink(c, r, id) then self.links[#self.links + 1] = { col = c, row = r, to = id }; changed = true end
    return changed
end

-- ── Bloques ON/OFF → su activador ────────────────────────────────────────────
function Model:isSwitchBlock(c, r)
    local raw = self:get(c, r)
    local sb = raw ~= nil and Tiles.get(Codec.id(raw)).switchBlock
    return sb ~= nil and sb ~= false and not sb.beat          -- (los Bloques Beep no tienen activador: su reloj)
end
function Model:blockLinkAt(c, r)
    for i, l in ipairs(self.blockLinks or {}) do if l.col == c and l.row == r then return l, i end end
end
-- Conecta el Bloque ON/OFF (c, r) al activador src = {c, r} (nil = desconectar)
function Model:setBlockLink(c, r, src)
    self.blockLinks = self.blockLinks or {}
    local l, i = self:blockLinkAt(c, r)
    if not src then if l then table.remove(self.blockLinks, i); return true end return false end
    if l then l.from = { src[1], src[2] }; return true end
    self.blockLinks[#self.blockLinks + 1] = { col = c, row = r, from = { src[1], src[2] } }
    return true
end
-- De qué depende el bloque: lo conectado (un Activador o una fuente) o el ACTIVADOR más cercano (y si es implícito), como en el juego
function Model:blockSource(c, r)
    local l = self:blockLinkAt(c, r)
    if l and self:isSource(l.from[1], l.from[2]) then return l.from, false end
    local best, bd
    for rr = 1, self.height do
        for cc = 1, self.width do
            if self:isSwitch(cc, rr) then
                local d = (cc - c) ^ 2 + (rr - r) ^ 2
                if not bd or d < bd then best, bd = { cc, rr }, d end
            end
        end
    end
    return best, true
end

-- Quita las conexiones de casillas que ya no son un bloque ON/OFF (devuelve cuántas). `all`: también los aspectos de
-- paredes falsas y los «Enseñar sus bloques» huérfanos (al editar; al ABRIR un nivel no: ahí no se toca nada suyo)
function Model:pruneLinks(all)
    local n = 0
    for i = #(self.blockLinks or {}), 1, -1 do
        local l = self.blockLinks[i]
        if not self:isSwitchBlock(l.col, l.row) or not self:isSource(l.from[1], l.from[2]) then
            table.remove(self.blockLinks, i); n = n + 1
        end
    end
    for i = #(self.links or {}), 1, -1 do
        local l = self.links[i]
        if not self:isSource(l.col, l.row) then table.remove(self.links, i); n = n + 1 end
    end
    if not all then return n end
    for i = #(self.fakeLooks or {}), 1, -1 do
        local l = self.fakeLooks[i]
        if not self:isFakeWall(l.col, l.row) then table.remove(self.fakeLooks, i); n = n + 1 end
    end
    local rb = self.extra and self.extra.revealBlocks
    if rb then
        for i = #rb, 1, -1 do
            if not self:isSource(rb[i].col, rb[i].row) then table.remove(rb, i); n = n + 1 end
        end
        if #rb == 0 then self.extra.revealBlocks = nil end
    end
    return n
end

function Model:findObject(list, c, r, sub)
    for i = #list, 1, -1 do
        local o = list[i]
        if o.col == c and o.row == r and (sub == nil or o.sub == sub) then return o, i end
    end
end

-- Decoración en la celda, solo de ese plano ('bg' = el plano de fondo; nil = delante). Devuelve también su índice
function Model:decoAt(c, r, sub, plane)
    local bg = plane == 'bg'
    for i = #self.foliage, 1, -1 do
        local o = self.foliage[i]
        if o.col == c and o.row == r and (sub == nil or o.sub == sub) and (o.plane == 'bg') == bg then return o, i end
    end
end

-- ── Subtiles (bloques de un cuarto de casilla, src/world/level/SubTiles.lua) ───────
function Model:subtileAt(c, r, sub)
    return self:findObject(self.subtiles, c, r, sub)
end

-- Pone (kind = nombre de tile) o quita (kind = nil) la subtile de esa
-- subcelda. Devuelve true si cambió algo.
function Model:setSubtile(c, r, sub, kind, solid)
    if not self:inBounds(c, r) then return false end
    local o, i = self:subtileAt(c, r, sub)
    if not kind then
        if o then table.remove(self.subtiles, i); return true end
        return false
    end
    solid = solid ~= false
    if o then
        if o.kind == kind and o.solid == solid then return false end
        o.kind, o.solid = kind, solid
        return true
    end
    table.insert(self.subtiles, { col = c, row = r, sub = sub, kind = kind, solid = solid })
    return true
end

-- ── Zonas de jefe ─────────────────────────────────────────────────────────────
function Model:zoneAt(c, r)
    for i = #self.bossZones, 1, -1 do
        local z = self.bossZones[i]
        if BossZones.containsCell(z, c, r) then return z, i end
    end
end

function Model:zoneById(id)
    for _, z in ipairs(self.bossZones) do if z.id == id then return z end end
end

-- Nueva zona entre dos celdas (id libre más bajo)
function Model:addZone(c0, r0, c1, r1)
    local id = 1
    while self:zoneById(id) do id = id + 1 end
    local z = BossZones.normalize({ id = id, col = math.min(c0, c1), row = math.min(r0, r1),
                                    w = math.abs(c1 - c0) + 1, h = math.abs(r1 - r0) + 1 }, id)
    z.w = math.min(z.w, self.width - z.col + 1)
    z.h = math.min(z.h, self.height - z.row + 1)
    table.insert(self.bossZones, z)
    return z
end

-- ── Salas de puzle (src/world/systems/Rooms.lua) ───────────────────────────────
function Model:roomAt(c, r)
    for i = #self.rooms, 1, -1 do
        if Rooms.containsCell(self.rooms[i], c, r) then return self.rooms[i], i end
    end
end

function Model:roomById(id)
    for _, rm in ipairs(self.rooms) do if rm.id == id then return rm end end
end

-- Lo que hay en una casilla, como lo ve el juego (Level:getDef)
local function defAt(m) return function(c, r) return Tiles.get(m:inBounds(c, r) and Codec.id(m.tiles[r][c]) or TILE_EMPTY) end end
function Model:defaultEntry(rm) return Rooms.defaultEntry(rm, defAt(self)) end

-- Nueva sala entre dos celdas (id libre más bajo), con su entrada en el primer sitio firme desde la izquierda
function Model:addRoom(c0, r0, c1, r1)
    local id = 1
    while self:roomById(id) do id = id + 1 end
    local rm = Rooms.normalize({ id = id, col = math.min(c0, c1), row = math.min(r0, r1),
                                 w = math.abs(c1 - c0) + 1, h = math.abs(r1 - r0) + 1 }, id)
    rm.w = math.min(rm.w, self.width - rm.col + 1)
    rm.h = math.min(rm.h, self.height - rm.row + 1)
    rm.entry = self:defaultEntry(rm)
    table.insert(self.rooms, rm)
    return rm
end

-- Avisos de las fuentes que son objetos: una por casilla, y conectada a algo
function Model:validateSources(w)
    local seen = {}
    for _, e in ipairs(self.entities) do
        local t = ET.get(e.type)
        if t and t.source then
            local c, r = e.col, e.row
            local k = r * 65536 + c
            if seen[k] or self:isSwitch(c, r) then w[#w+1] = { 'error', 'Dos activadores en la casilla (' .. c .. ',' .. r .. ')', e } end
            seen[k] = true
            local moves = self:linkAt(c, r) ~= nil
            for _, l in ipairs(self.blockLinks or {}) do if l.from[1] == c and l.from[2] == r then moves = true end end
            if not moves then w[#w+1] = { 'warn', t.label .. ' (' .. c .. ',' .. r .. '): no mueve nada (herramienta Conectar, K)', e } end
        end
    end
end

-- Avisos de las salas (y de lo que las necesita)
function Model:validateRooms(w)
    local at = defAt(self)
    local pads = {}
    for i, a in ipairs(self.rooms) do
        for j = i + 1, #self.rooms do
            local b = self.rooms[j]
            if a.col < b.col + b.w and b.col < a.col + a.w and a.row < b.row + b.h and b.row < a.row + a.h then
                w[#w+1] = { 'error', 'La sala #' .. a.id .. ' se solapa con la sala #' .. b.id, { cell = { b.col, b.row } } }
            end
        end
        local en = a.entry
        if not en or not Rooms.containsCell(a, en[1], en[2]) or not Rooms.standable(at, en[1], en[2]) then
            w[#w+1] = { 'error', 'La entrada de la sala #' .. a.id .. ' no es un sitio donde se pueda estar de pie', { cell = en or { a.col, a.row } } }
        end
    end
    local unrestored, walker, goal, twins = {}, {}, {}, {}
    for _, e in ipairs(self.entities) do
        local t, rm = ET.get(e.type), self:roomAt(e.col, e.row)
        local where = '(' .. e.col .. ',' .. e.row .. ')'
        if e.type == 'roomreset' then
            if rm then pads[rm] = true else w[#w+1] = { 'error', 'Botón de reinicio ' .. where .. ' fuera de toda sala', e } end
        elseif (e.type == 'crusher' or e.type == 'corner') and not rm then
            w[#w+1] = { 'warn', (e.type == 'corner' and 'Bloque esquina ' or 'Aplastador ') .. where .. ' fuera de toda sala: no se podrá recolocar', e }
        elseif e.type == 'crusher' and (tonumber(e.props.twin) or 0) > 0 then
            local k = rm.id .. ':' .. e.props.twin
            twins[k] = twins[k] or { n = 0, e = e }
            twins[k].n = twins[k].n + 1
        elseif e.type == 'trailgummy' then
            if rm then walker[rm] = walker[rm] or e
            else w[#w+1] = { 'warn', 'Gummy del camino ' .. where .. ' fuera de toda sala: no se podrá reiniciar', e } end
        elseif e.type == 'burrow' and rm then goal[rm] = true
        elseif rm and t and (t.boss or e.type == 'flood') and not unrestored[rm] then
            unrestored[rm] = true
            w[#w+1] = { 'warn', 'La sala #' .. rm.id .. ' tiene un jefe o una inundación dentro: el reinicio no los restaura', e }
        end
    end
    for _, rm in ipairs(self.rooms) do
        if not pads[rm] then w[#w+1] = { 'warn', 'La sala #' .. rm.id .. ' no tiene botón de reinicio', { cell = { rm.col, rm.row } } } end
        if walker[rm] and not goal[rm] then
            w[#w+1] = { 'warn', 'La sala #' .. rm.id .. ' tiene un Gummy del camino y ninguna madriguera final', walker[rm] }
        end
        for n = 1, 9 do
            local tw = twins[rm.id .. ':' .. n]
            if tw and tw.n ~= 2 then
                w[#w+1] = { 'warn', ('La sala #%d tiene %d Aplastador%s de la pareja %d: los gemelos son dos'):format(rm.id, tw.n, tw.n == 1 and '' or 'es', n), tw.e }
            end
        end
    end
    -- (una conexión que cruza de una sala a otra: reiniciar una dejaría la otra a medias. Una vez por Activador y sala)
    local said = {}
    local function link(sc, sr, c, r)
        local a, b = self:roomAt(sc, sr), self:roomAt(c, r)
        local k = a and b and a ~= b and (sc .. ',' .. sr .. '>' .. b.id)
        if k and not said[k] then
            said[k] = true
            w[#w+1] = { 'warn', 'Conexión entre salas: el Activador (' .. sc .. ',' .. sr .. ') está en la sala #' .. a.id
                                 .. ' y mueve algo de la sala #' .. b.id, { cell = { sc, sr } } }
        end
    end
    for _, l in ipairs(self.links or {}) do
        local e = self:activatableById(l.to)
        if e then link(l.col, l.row, e.col, e.row) end
    end
    for _, l in ipairs(self.blockLinks or {}) do link(l.from[1], l.from[2], l.col, l.row) end
    -- (un Bloque ON/OFF sin conectar obedece al Activador más cercano, como en el juego: Level:initSwitchBlocks)
    if #self.rooms == 0 then return end
    local acts, loose = {}, {}
    for r = 1, self.height do
        for c = 1, self.width do
            if self:isSwitch(c, r) then acts[#acts+1] = { c, r }
            elseif self:isSwitchBlock(c, r) and not self:blockLinkAt(c, r) then loose[#loose+1] = { c, r } end
        end
    end
    for _, b in ipairs(loose) do
        local src, bd
        for _, a in ipairs(acts) do
            local d = (a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2
            if not bd or d < bd then src, bd = a, d end
        end
        if src then link(src[1], src[2], b[1], b[2]) end
    end
end

-- Zona a la que pertenece un jefe (su prop `zone`, o la que lo contiene)
function Model:zoneOfBoss(e)
    local want = e.props.zone or 0
    if want > 0 then return self:zoneById(want) end
    return self:zoneAt(e.col, e.row)
end

-- Jefes de una zona
function Model:bossesOf(z)
    local out = {}
    for _, e in ipairs(self.entities) do
        local t = ET.get(e.type)
        if t and t.boss and self:zoneOfBoss(e) == z then out[#out+1] = e end
    end
    return out
end

-- ── Validación ────────────────────────────────────────────────────────────────
function Model:validate()
    local w = {}
    local ps = self.playerStart
    if not ps or not self:inBounds(ps[1], ps[2]) then
        w[#w+1] = { 'error', 'El punto de inicio está fuera del mapa' }
    elseif Tiles.get(Codec.id(self.tiles[ps[2]][ps[1]])).collision == 'solid' then
        w[#w+1] = { 'error', 'El punto de inicio está dentro de un bloque sólido', { cell = ps } }
    end
    for _, e in ipairs(self.entities) do
        local t = ET.get(e.type)
        local where = (t and t.label or e.type) .. ' (' .. e.col .. ',' .. e.row .. ')'
        if not self:inBounds(e.col, e.row) then
            w[#w+1] = { 'error', where .. ' está fuera del mapa', e }
        elseif Tiles.get(Codec.id(self.tiles[e.row][e.col])).collision == 'solid' and not (t and t.inBlockOk)
               and not Tiles.get(Codec.id(self.tiles[e.row][e.col])).buries then      -- (enterrada en arena sospechosa: a propósito)
            w[#w+1] = { 'warn', where .. ' está dentro de un bloque', e }
        elseif t and t.ceilingOnly and not self:ceilingAbove(e.col, e.row, e.sub) then
            w[#w+1] = { 'warn', where .. ' no cuelga de un techo sólido', e }
        end
        local p = e.props
        if p.patrol and (e.col < p.patrol.left or e.col > p.patrol.right) then
            w[#w+1] = { 'warn', where .. ': su ruta no la contiene', e }
        end
    end
    -- Lo exclusivo de Flappy (`flappyOnly`: los pilares…) solo en los niveles Flappy (docs/design/flappy-prequel.md)
    if not self.flappy then
        local bad, first = 0, nil
        for r = 1, self.height do
            for c = 1, self.width do
                local t = Tiles.get(Codec.id(self.tiles[r][c]))
                if t.flappyOnly then bad = bad + 1; first = first or { c, r, t.label } end
            end
        end
        if bad > 0 then
            w[#w+1] = { 'error', ('%s (%d,%d) y %d casillas más son exclusivas de Flappy: este nivel no es Flappy (Nivel → Nivel Flappy)'):format(first[3], first[1], first[2], bad - 1) }
        end
        for _, e in ipairs(self.entities) do
            local t = ET.get(e.type)
            if t and t.flappyOnly then
                w[#w+1] = { 'error', ('%s (%d,%d) es exclusiva de Flappy: este nivel no es Flappy (Nivel → Nivel Flappy)'):format(t.label or e.type, e.col, e.row), e }
            end
        end
    end
    -- Conexiones ON/OFF → objetos activables
    local linked = {}
    for _, l in ipairs(self.links or {}) do
        local e = self:activatableById(l.to)
        if not self:isSource(l.col, l.row) then
            w[#w+1] = { 'warn', 'Conexión en (' .. l.col .. ',' .. l.row .. '): ahí ya no hay un bloque ON/OFF', { cell = { l.col, l.row } } }
        elseif not e then
            w[#w+1] = { 'error', 'Bloque ON/OFF (' .. l.col .. ',' .. l.row .. ') conectado al #' .. l.to .. ', que no existe (herramienta Conectar para cambiarlo)', { cell = { l.col, l.row } } }
        elseif e.type == 'flood' and e.props.control ~= 'switch' then
            w[#w+1] = { 'warn', 'Bloque ON/OFF (' .. l.col .. ',' .. l.row .. ') conectado a la inundación #' .. l.to
                                 .. ', pero esta no se mueve con bloques ON/OFF (propiedad "Se mueve")', e }
        end
        linked[l.to] = true
    end
    local floodById = {}
    for _, e in ipairs(self:floods()) do floodById[tonumber(e.props.id) or 1] = e end
    for id, f in pairs(floodById) do
        if f.props.control == 'switch' and not linked[id] then
            w[#w+1] = { 'warn', 'Inundación #' .. id .. ': se mueve con bloques ON/OFF pero no tiene ninguno conectado (herramienta Conectar, K)', f }
        elseif f.props.control == 'boss' and #self.bossZones == 0 then
            w[#w+1] = { 'warn', 'Inundación #' .. id .. ': se mueve con la pelea de jefe pero no hay zonas de jefe', f }
        end
    end
    -- (los tipos que no hacen nada sin un Activador: `needsLink` — la Puerta —)
    for _, e in ipairs(self:activatables()) do
        local t = ET.get(e.type)
        local need = t.needsLink
        if type(need) == 'function' then                      -- (`mates(tipo)`: ¿hay alguno en su misma sala?)
            need = need(e.props, function(typ)
                local rm = self:roomAt(e.col, e.row)
                for _, o in ipairs(self.entities) do if o.type == typ and self:roomAt(o.col, o.row) == rm then return true end end
                return false
            end)
        end
        local id = tonumber(e.props.id) or 1
        if need and not linked[id] then
            w[#w+1] = { 'warn', t.label .. ' #' .. id .. ' (' .. e.col .. ',' .. e.row .. '): no tiene ningún Activador ON/OFF conectado (herramienta Conectar, K)', e }
        end
    end
    -- (un mini bloque dentro de un bloque no es un aviso: el bloque grande manda y
    -- puede quedarse ahí para cuando el bloque se rompa o se cambie)
    for _, o in ipairs(self.subtiles or {}) do
        if ps and o.col == ps[1] and (o.row == ps[2] or o.row == ps[2] - 1) and o.solid then
            w[#w+1] = { 'warn', 'Mini bloque sólido en el punto de inicio (' .. o.col .. ',' .. o.row .. ')', { cell = { o.col, o.row } } }
        end
    end
    -- Jefes y zonas de jefe
    for _, e in ipairs(self.entities) do
        local t = ET.get(e.type)
        if t and t.boss then
            local where = t.label .. ' (' .. e.col .. ',' .. e.row .. ')'
            local z = self:zoneOfBoss(e)
            if (e.props.zone or 0) > 0 and not z then
                w[#w+1] = { 'error', where .. ': no existe la zona de jefe #' .. e.props.zone, e }
            elseif not z then
                w[#w+1] = { 'error', where .. ' no está dentro de una zona de jefe (Jefes › Zona de jefe)', e }
            elseif not BossZones.containsCell(z, e.col, e.row) then
                w[#w+1] = { 'warn', where .. ' está fuera de su zona #' .. z.id, e }
            end
        end
    end
    local ids = {}
    for _, z in ipairs(self.bossZones) do
        if ids[z.id] then w[#w+1] = { 'error', 'Hay dos zonas de jefe con el id #' .. z.id } end
        ids[z.id] = true
        if #self:bossesOf(z) == 0 then
            w[#w+1] = { 'warn', 'La zona de jefe #' .. z.id .. ' no tiene jefe (no bloqueará nada)', { cell = { z.col, z.row } } }
        end
        if ps and BossZones.containsCell(z, ps[1], ps[2]) then
            w[#w+1] = { 'warn', 'El inicio del jugador está dentro de la zona de jefe #' .. z.id }
        end
    end
    self:validateSources(w)
    self:validateRooms(w)
    -- Cámara automática
    local a = self.autoScroll
    if a then
        if ps and (ps[1] < a.startCol or ps[1] >= a.startCol + a.width) then
            w[#w+1] = { 'error', 'Cámara automática: el inicio del jugador debe estar dentro de la ventana inicial (columnas '
                        .. a.startCol .. '-' .. (a.startCol + a.width - 1) .. ')' }
        end
        local fin = 0
        for r = 1, self.height do for c = 1, self.width do
            if Tiles.get(Codec.id(self.tiles[r][c])).trigger == 'finish' then fin = fin + 1 end
        end end
        if fin == 0 then w[#w+1] = { 'warn', 'Cámara automática sin meta: la cámara solo parará al final' } end
        if a.width > self.width then w[#w+1] = { 'warn', 'Cámara automática: la ventana es más ancha que el nivel' } end
        if self.height * TILE_PX > 720 then
            w[#w+1] = { 'warn', 'Cámara automática: el nivel mide más de 11 filas; la cámara no enseñará todo el alto (p. ej. un techo de pinchos)' }
        end
    end
    if #self.entities == 0 then w[#w+1] = { 'info', 'El nivel no tiene entidades' } end
    local Music = require 'src/audio/Music'
    if self.music and not (Music.get(self.music) and Music.get(self.music).level) then
        w[#w+1] = { 'warn', 'La música "' .. self.music .. '" no está en assets/music/index.json: sonará la de siempre' }
    end
    -- Rey de la Colina sin zonas de puntos
    local zones = 0
    for _, e in ipairs(self.entities) do if e.type == 'pointarea' then zones = zones + 1 end end
    local wantsKoth = false
    for _, id in ipairs(self.modes or {}) do if id == 'koth' then wantsKoth = true end end
    if wantsKoth and zones == 0 then
        w[#w+1] = { 'warn', 'Solo para Rey de la Colina, pero no tiene ninguna Zona de puntos (Mecanismos): no saldrá en ningún modo' }
    end
    return w
end

return Model
