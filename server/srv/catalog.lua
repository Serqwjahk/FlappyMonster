-- server/srv/catalog.lua
-- PARTE de server/main.lua: el catálogo de niveles del servidor.
-- La carga server/main.lua con require(...)(S): S = el estado y las funciones que comparten las partes (los
-- módulos del juego, que se cargan en love.load, también: S.Level, S.Entities...).

return function(S)
local parentDir, LEVELS_DIR, DEFAULT_LEVEL = S.parentDir, S.LEVELS_DIR, S.DEFAULT_LEVEL
-- ─────────────────────────────────────────────────────────────────────────────
--  Simulación de juego
-- ─────────────────────────────────────────────────────────────────────────────

-- ── Catálogo de niveles del servidor ────────────────────────────────────────
-- Se escanea assets/levels (caché de 10 s: un nivel nuevo aparece sin
-- reiniciar). Para cada nivel se calcula qué modos admite. Los clientes no
-- necesitan tener el archivo: el nivel se les envía al empezar la partida.
local levelCache, levelCacheT = nil, -1e9

local function listLevelFiles()
    local dir = parentDir .. '/' .. LEVELS_DIR
    local cmd = (love.system.getOS() == 'Windows') and ('dir /b "' .. dir:gsub('/', '\\') .. '"')
                or ('ls -1 "' .. dir .. '"')
    -- (una señal del sistema puede cortar la lectura — «Interrupted system call» —: con p:lines() eso era un error que
    --  acababa la partida de la sala. Se intenta otra vez; nil = no hubo manera)
    for _ = 1, 3 do
        local p = io.popen(cmd)
        local text = p and p:read('*a')
        if p then p:close() end
        if text and text ~= '' then
            local out = {}
            for line in text:gmatch('[^\r\n]+') do
                line = line:gsub('%s+$', '')
                if line:match('^[%w%-_%.]+%.json$') and not line:match('^_') then out[#out+1] = line end
            end
            table.sort(out)
            return out
        end
    end
end

-- Ficha de cada nivel (modos, monstruos, miniatura...): src/world/level/LevelCatalog.lua
-- (la misma que usa el Juego libre del cliente)
-- (cada ficha se guarda con la fecha de su archivo: al re-escanear solo se cargan los niveles nuevos o cambiados —
-- antes, cada 10 s, Level.new + miniatura de TODOS, en el hilo de las partidas: tirones en todas las salas)
local infoByFile = {}
S.levelCatalogMsg = {}               -- ([juego] = la lista para `level_catalog`, hecha una vez por escaneo)
local function scanLevels(force)
    local now = love.timer.getTime()
    if levelCache and not force and now - levelCacheT < 10 then return levelCache end
    -- (se carga aquí: necesita Level y los stubs del servidor ya puestos)
    local LevelCatalog = require 'src/world/level/LevelCatalog'
    local list, files = {}, listLevelFiles()
    if not files and levelCache then levelCacheT = now; return levelCache end      -- (no se pudo leer la carpeta: la de antes)
    for _, f in ipairs(files or {}) do
        if LevelCatalog.isListed(f) then
            local path = LEVELS_DIR .. '/' .. f
            local fi = love.filesystem.getInfo(path)
            local mod = fi and fi.modtime or 0
            local c = infoByFile[f]
            if not (c and c.mod == mod) then
                local info, err = LevelCatalog.load(path, f)
                if not info then S.log('Nivel invalido ' .. path .. ': ' .. tostring(err)) end
                c = { mod = mod, info = info }
                infoByFile[f] = c
                S.levelCatalogMsg = {}
            end
            if c.info then list[#list+1] = c.info end
        end
    end
    if levelCache and #list ~= #levelCache then S.levelCatalogMsg = {} end
    levelCache, levelCacheT = list, now
    return list
end

local function levelsForMode(modeId)
    local out = {}
    for _, info in ipairs(scanLevels()) do if info.modes[modeId] then out[#out+1] = info end end
    return out
end

local function levelInfo(path)
    for _, info in ipairs(scanLevels()) do if info.path == path then return info end end
end

-- ¿Puede este jugador ELEGIR ese nivel como anfitrión? Solo los que ya abrió (`hello.unlocked`: src/story/OnlineUnlocks.lua;
-- sin lista, todos). A los invitados no se les mira, y el desafío del día no pasa por aquí.
local OnlineUnlocks = require 'src/story/OnlineUnlocks'
local Zones = require 'src/flappy/Zones'
local function canPick(player, info)
    return OnlineUnlocks.isOpen(OnlineUnlocks.idOf(info.path), player and player.unlocked)
end

-- Los niveles de un modo que puede elegir el anfitrión de la sala
local function hostLevels(room, modeId)
    local c = S.findClientById(room.adminId)
    local host, out = c and S.players[c], {}
    for _, info in ipairs(levelsForMode(modeId)) do if canPick(host, info) then out[#out+1] = info end end
    return out
end

-- Asegura que la sala tenga un nivel válido para su modo (o nil si no hay).
-- (el nivel que ya tenía la sala sigue valiendo aunque cambie de anfitrión)
local function ensureRoomLevel(room)
    local info = room.level and levelInfo(room.level)
    if info and info.modes[room.mode] then return end
    local cands = hostLevels(room, room.mode)
    room.level = nil
    for _, c in ipairs(cands) do if c.path == DEFAULT_LEVEL then room.level = c.path end end
    -- (una sala Flappy: la primera etapa de la campaña que tenga abierta, no la primera por orden alfabético)
    if room.game == 'flappy' then
        local best
        for _, c in ipairs(cands) do
            local z, k = Zones.find(OnlineUnlocks.idOf(c.path))
            local n = z and z * 100 + k
            if n and (not best or n < best) then best, room.level = n, c.path end
        end
    end
    room.level = room.level or (cands[1] and cands[1].path)
end


-- (lo que usan las demás partes)
S.listLevelFiles = listLevelFiles
S.scanLevels = scanLevels
S.levelsForMode = levelsForMode
S.levelInfo = levelInfo
S.ensureRoomLevel = ensureRoomLevel
S.canPick = canPick
end
