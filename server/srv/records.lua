-- server/srv/records.lua
-- PARTE de server/main.lua: los RÉCORDS y el DESAFÍO DEL DÍA de los dos juegos. En Aventura, por TIEMPO (Carrera); en Flappy, por PUNTOS
-- (Vuelo limpio: más puntos y, a igualdad, menos golpes). Si siguen iguales, delante quien lo hizo antes.
-- La carga server/main.lua con require(...)(S): S = el estado y las funciones que comparten las partes.
--
-- · records.json (carpeta de guardado del servidor): { levels = { [nivel] = { {name, time, date}, … } },
--   daily = { [fecha] = { level, list = { … } } }, flappy = { levels, daily: igual, con {name, score, hits, date} } }. Por nivel, las
--   TOP mejores marcas (una por nombre: la mejor). Se apunta al acabar cada ronda (S.recordRound, desde server/srv/sim.lua) con quien
--   llegó a la meta. En Flappy, lo jugado en FÁCIL no cuenta: los puntos salen de no recibir golpes y ahí todo va más lento.
-- · Desafío del día: un nivel de Carrera / una etapa Flappy SIN jefes por día (UTC), elegido con la fecha. Se juega EN SOLITARIO
--   (`join_daily`: una sala privada de 1, fuera de las listas) o en el CLUB DEL DÍA (`create_room { daily = true }`:
--   salas con su propia lista, `get_rooms { daily = true }`; las normales no salen ahí ni ellas en la normal).
--   Pueden empezar con UN jugador y no se cambian (lobby: room.daily). Sus llegadas van también a la tabla del día.
-- Mensajes: `get_records { level?, game? }` → `records` (sin nivel: el índice — cada nivel con su mejor marca — y el día;
-- con nivel: su lista) · `join_daily { game? }` → el desafío en solitario. Sin `game`, Aventura.

return function(S)
local Lang, PLAYER_COLORS, players, rooms = S.Lang, S.PLAYER_COLORS, S.players, S.rooms
local FILE, TOP, KEEP_DAYS = 'records.json', 10, 7
local Zones = require 'src/flappy/Zones'
-- Qué es una marca en cada juego: su modo, qué se guarda de una entrada de los resultados (nil = no vale) y cuál es mejor
local GAMES = {
    adventure = { mode = 'race',
        mark = function(e) return type(e.time) == 'number' and e.time > 0 and { time = e.time } or nil end,
        better = function(a, b) return a.time < b.time end },
    flappy = { mode = 'flight',
        mark = function(e, room) return room.difficulty ~= 'easy' and type(e.score) == 'number' and { score = e.score, hits = e.hits or 0 } or nil end,
        better = function(a, b) if a.score ~= b.score then return a.score > b.score end; return a.hits < b.hits end },
}
local function gameOf(msg) return type(msg) == 'table' and msg.game == 'flappy' and 'flappy' or 'adventure' end

local data
local function load()
    if data then return data end
    local ok, d = pcall(function() return S.json.decode(love.filesystem.read(FILE)) end)
    data = (ok and type(d) == 'table') and d or {}
    data.levels, data.daily, data.flappy = data.levels or {}, data.daily or {}, data.flappy or {}
    data.flappy.levels, data.flappy.daily = data.flappy.levels or {}, data.flappy.daily or {}
    return data
end
-- (las tablas de un juego: { levels, daily })
local function boards(game) local d = load(); return game == 'flappy' and d.flappy or d end
local function save() pcall(love.filesystem.write, FILE, S.json.encode(data)) end

local function today() return os.date('!%Y-%m-%d') end

-- Una marca en una lista (la mejor por nombre, ordenada, las TOP primeras). ¿Entró?
local function add(list, name, mark, better, date)
    for i, e in ipairs(list) do
        if e.name:lower() == name:lower() then
            if not better(mark, e) then return false end
            table.remove(list, i); break
        end
    end
    local at = 1
    while list[at] and not better(mark, list[at]) do at = at + 1 end
    if at > TOP then return false end
    mark.name, mark.date = name, date
    table.insert(list, at, mark)
    while #list > TOP do table.remove(list) end
    return true
end

-- El nivel del desafío de `date`: uno sin jefes, siempre el mismo para esa fecha. En Flappy, en el orden de la campaña y a saltos de
-- FLAPPY_STEP (primo con las 18 etapas): cada día, otra zona
local FLAPPY_STEP = 7
function S.dailyLevel(date, game)
    game = game == 'flappy' and 'flappy' or 'adventure'
    local list, at = {}, {}
    for _, info in ipairs(S.levelsForMode(GAMES[game].mode)) do
        -- (zz_tmp_*: copias temporales de las pruebas — tools/tests/run.sh —; con la batería en paralelo van y vienen y
        -- cambiaban el nivel del día entre dos peticiones)
        local z, k
        if game == 'flappy' then z, k = Zones.find(tostring(info.path):match('([^/]+)%.json$')) end
        if (info.bosses or 0) == 0 and not tostring(info.path):match('zz_tmp_') and (game ~= 'flappy' or z) then
            list[#list + 1] = info
            at[info] = z and z * 100 + k or info.path
        end
    end
    if #list == 0 then return nil end
    table.sort(list, function(a, b) return at[a] < at[b] end)
    if game == 'flappy' then
        local y, m, d = date:match('(%d+)-(%d+)-(%d+)')
        local days = math.floor(os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 }) / 86400)
        return list[days * FLAPPY_STEP % #list + 1]
    end
    local h = 0
    for i = 1, #date do h = (h * 31 + date:byte(i)) % 1000003 end
    return list[h % #list + 1]
end

-- Fin de una ronda (sim.lua, con el evento round_end): las llegadas, a las tablas de su juego
function S.recordRound(room, ev)
    local game = ev.mode == GAMES.flappy.mode and 'flappy' or ev.mode == GAMES.adventure.mode and 'adventure'
    if not game or not room.level then return end
    local G, d, date = GAMES[game], boards(game), today()
    local any = false
    for _, e in ipairs(ev.entries or {}) do
        if e.finished and G.mark(e, room) then
            d.levels[room.level] = d.levels[room.level] or {}
            if add(d.levels[room.level], e.name, G.mark(e, room), G.better, date) then any = true end
            if room.daily == date then
                d.daily[date] = d.daily[date] or { level = room.level, list = {} }
                if add(d.daily[date].list, e.name, G.mark(e, room), G.better, date) then any = true end
            end
        end
    end
    -- (los días viejos se van: solo los últimos KEEP_DAYS)
    local days = {}
    for k in pairs(d.daily) do days[#days + 1] = k end
    table.sort(days)
    for i = 1, #days - KEEP_DAYS do d.daily[days[i]] = nil end
    if any then save() end
end

S.on("get_records", function(msg, client)
    local game = gameOf(msg)
    local d = boards(game)
    local date = today()
    local dl = S.dailyLevel(date, game)
    local daily = { date = date, level = dl and dl.path, name = dl and dl.name, name_en = dl and dl.name_en,
                    list = (d.daily[date] and d.daily[date].list) or {} }
    if type(msg) == 'table' and type(msg.level) == 'string' then
        local info = S.levelInfo(msg.level)
        client:send("records", { game = game, level = msg.level, name = info and info.name, name_en = info and info.name_en,
                                 list = d.levels[msg.level] or {}, daily = daily })
        return
    end
    local index = {}
    for path, list in pairs(d.levels) do
        local info = S.levelInfo(path)
        if info and list[1] then
            index[#index + 1] = { level = path, name = info.name, name_en = info.name_en, best = list[1] }
        end
    end
    -- (Flappy, en el orden de la campaña; Aventura, por nombre)
    local function at(e) local z, k = Zones.find(e.level:match('([^/]+)%.json$')); return z and z * 100 + k or 1e6 end
    table.sort(index, function(a, b)
        if game == 'flappy' and at(a) ~= at(b) then return at(a) < at(b) end
        return a.name:lower() < b.name:lower()
    end)
    client:send("records", { game = game, index = index, daily = daily })
end)

-- DESAFÍO EN SOLITARIO: una sala solo tuya (privada, de 1, fuera de todas las listas) con el nivel del día
S.on("join_daily", function(msg, client, player)
    if player.roomId then client:send("room_error", Lang.message('srv.already_in_room')); return end
    local date, game = today(), gameOf(msg)
    local dl = S.dailyLevel(date, game)
    if not dl then client:send("room_error", Lang.message('srv.no_map')); return end
    local roomId = S.newRoomId()
    local room = { id = roomId, name = Lang('srv.daily_room', { date = date }), isPublic = false, password = '',
                   maxPlayers = 1, playerIds = { player.id }, adminId = player.id, state = "WAITING",
                   bannedNames = {}, bannedIPs = {}, sim = nil, game = game, mode = GAMES[game].mode, level = dl.path, daily = date, solo = true }
    rooms[roomId] = room
    player.roomId, player.isReady, player.color = roomId, false, PLAYER_COLORS[1]
    S.log("Desafío del día en solitario (" .. date .. ", " .. dl.path .. ") de " .. player.name)
    S.broadcastRoomUpdate(room)
end)

-- Una sala del CLUB DEL DÍA (create_room con daily = true, server/srv/lobby.lua): el nivel de hoy de su juego (room.game).
-- false si hoy no hay nivel.
function S.makeDaily(room)
    local date, game = today(), gameOf(room)
    local dl = S.dailyLevel(date, game)
    if not dl then return false end
    room.mode, room.level, room.daily, room.difficulty = GAMES[game].mode, dl.path, date, nil
    return true
end

-- ¿Sale esta sala en la lista pedida? (las del club, solo las de hoy; las normales, sin desafío; las de un jugador, nunca)
function S.roomListed(room, daily, game)
    if room.solo then return false end
    if room.game ~= (game == 'flappy' and 'flappy' or 'adventure') then return false end
    if daily then return room.daily == today() end
    return room.daily == nil
end


end
