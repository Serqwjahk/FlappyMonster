-- src/network/NetworkClient.lua
-- Singleton que gestiona la conexión con el servidor de FlappyMonster Online.
-- Los estados registran callbacks via NC:on(event, fn).
-- Cuando el estado cambia, simplemente sobreescribe los callbacks que necesita.

local sock     = require 'libs/sock'
local bitser   = require 'libs/bitser'
local Protocol = require 'src/network/Protocol'
local Resolver = require 'src/network/Resolver'
local OnlineUnlocks = require 'src/story/OnlineUnlocks'
local Lang = require 'src/core/Lang'
local SecureLink = require 'src/network/secure/SecureLink'

-- Nunca reconstruir metatablas desde datos de red.
bitser.includeMetatables(false)

local CONNECT_TIMEOUT = 5   -- segundos hasta considerar que el servidor no responde (el saludo cifrado, aparte, tiene los suyos: SecureLink)

local NC = {
    client         = nil,
    connected      = false,
    myId           = nil,
    myName         = nil,
    _handlers      = {},
    _connectTimer  = nil,   -- nil = no hay intento en curso; número = segundos transcurridos
    _resolving     = nil,   -- { job, port, name } mientras se resuelve el nombre del servidor
    pendingGameInit = nil,  -- último game_init recibido (por si llega antes del estado)
    rejoin = nil,           -- { token, name } de la partida en marcha: para volver a entrar si se corta
    lobby = nil,            -- { estado, args } adonde se vuelve al salir de una sala (lo pone quien entra: NC:toLobby)
}

-- ── API pública ───────────────────────────────────────────────────────────────

function NC:on(event, fn)
    self._handlers[event] = fn
end

function NC:off(event)
    self._handlers[event] = nil
end

function NC:send(event, data)
    if self.client then
        self.client:send(event, data or {})
    end
end

-- Envío no fiable por el canal de estado (inputs): si se pierde, el siguiente
-- paquete ya lo repite, y no bloquea a los mensajes que vienen detrás.
function NC:sendState(event, data)
    if self.client then
        self.client:setSendChannel(Protocol.CH_STATE)
        self.client:setSendMode("unreliable")
        self.client:send(event, data or {})
    end
end

-- RTT en milisegundos (0 si no hay conexión).
function NC:getPing()
    if not self.client then return 0 end
    local ok, rtt = pcall(function() return self.client:getRoundTripTime() end)
    return (ok and type(rtt) == "number") and rtt or 0
end

-- Cierra de verdad un cliente (y su socket ENet). Sin esto, cada intento
-- fallido dejaba un socket abierto; en consola se acaban.
-- (El socket se destruye en el siguiente NC:update: puede que estemos dentro
-- del propio bucle de red de ese cliente, p. ej. al recibir login_error.)
local graveyard = {}
local function dropClient(c)
    if not c then return end
    pcall(function() if c.connection then c:disconnectNow() end end)
    graveyard[#graveyard + 1] = c
end
local function buryClients()
    for i = #graveyard, 1, -1 do
        local c = graveyard[i]
        graveyard[i] = nil
        pcall(function() if c.host then c.host:flush(); c.host:destroy() end end)
    end
end

-- Conecta al servidor y registra el nickname. El nombre del servidor se
-- resuelve en otro hilo (ver Resolver): nunca congela el juego.
function NC:connect(host, port, name)
    if self.client or self._resolving then return end
    self.myName       = name
    self._connectTimer = 0   -- iniciar contador de timeout (cuenta también el DNS)
    local job = Resolver.start(host)
    if job then
        self._resolving = { job = job, host = host, port = port, name = name }
    else
        self:_open(host, port, name, host)
    end
end

-- `hostName`: el nombre del servidor (de él salen las claves que se aceptan: ServerKeys); `open`: sin cifrar
function NC:_open(host, port, name, hostName, open)
    local link = not open and SecureLink.client(hostName) or nil
    if link and link.state == 'failed' then                      -- (ninguna clave que aceptar: ni se intenta)
        if not link:mayGoOpen() then return self:_fail(Lang('err.insecure')) end
        self.insecureWhy, link = link.err, nil
    end
    self.client = sock.newClient(host, port, Protocol.CHANNELS)
    self.client:setSerialization(bitser.dumps, bitser.loads)
    self.client.link = link

    -- Conectado y cifrado (o sin cifrar, si no hay otra): versión de protocolo + nickname
    local function hello()
        self._connectTimer = 0
        -- (`rejoin`: el de la última partida, por si se cortó en medio — server/srv/lobby.lua S.findAway —)
        -- (`unlocked`: los niveles que ya abrió, los únicos que puede elegir como anfitrión — src/story/OnlineUnlocks.lua —)
        self.unlocked = OnlineUnlocks.current()
        self.client:send("hello", { v = Protocol.VERSION, name = name, rejoin = self.rejoin and self.rejoin.token,
                                    unlocked = OnlineUnlocks.toList(self.unlocked) })
    end
    local me = self.client
    self.client:on("connect", function() if not link then hello() end end)
    self.client:on("secure", function() self.insecureWhy = nil; hello() end)
    -- No se pudo cifrar, o alguien ha tocado un paquete: se corta. Solo si el servidor no sabe saludar (versión A) se
    -- vuelve a conectar sin cifrar; con una clave que no es la suya, nunca: no es un fallo, es otro servidor
    self.client:on("secure_failed", function(err)
        if self.client ~= me then return end
        print('[red] conexión cifrada: ' .. tostring(err))
        if self.connected or not link:mayGoOpen() then
            return self:_fail(Lang(err == 'server_key' and 'err.server_key' or 'err.insecure'))
        end
        self.insecureWhy, self.client, self._connectTimer = err, nil, 0
        dropClient(me)
        self:_open(host, port, name, hostName, true)
    end)

    -- El servidor cerró la conexión (evento ENet DISCONNECT)
    self.client:on("disconnect", function()
        if self.client ~= me then return end   -- ya fue procesado por disconnect() intencional
        self.connected     = false
        self.client        = nil
        dropClient(me)
        self._connectTimer = nil
        NC:_fire("connection_lost", { msg = Lang('err.server_closed') })
    end)

    -- Login exitoso: ya estamos dentro
    self.client:on("login_success", function(data)
        self.myId          = data.id
        self.myName        = data.name
        self.connected     = true
        self._connectTimer = nil   -- conexión establecida, cancelar timeout
        NC:_fire("login_success", data)
    end)

    -- Login rechazado (versión, nombre en uso...): cerrar y avisar
    self.client:on("login_error", function(data)
        NC:disconnect()
        NC:_fire("login_error", data)
    end)

    self.client:on("game_init", function(data)
        NC.pendingGameInit = data
        NC:_fire("game_init", data)
    end)
    -- (el principio de la partida: se GUARDA como game_init — puede llegar antes de que el estado escuche —; el estado lo
    -- recoge mientras espera)
    self.client:on("round_start", function(data)
        NC.pendingRoundStart = data
        NC:_fire("round_start", data)
    end)

    -- Dispatchers estáticos para el resto de eventos del juego
    local events = {
        "room_list", "room_update", "room_announce",
        "room_left", "kicked", "banned", "room_closed", "reported", "records",
        "room_error", "level_catalog", "s", "ev",
        "rhythm_pose",                              -- (la pose de otro jugador en el duelo de ritmo)
    }
    for _, evt in ipairs(events) do
        local e = evt
        self.client:on(e, function(data)
            NC:_fire(e, data)
        end)
    end

    self.client:connect()
    -- Si el servidor deja de responder (se cae, se va la red), darlo por
    -- perdido en ≤10 s en vez de los 30 s de ENet por defecto
    pcall(function() self.client:setTimeout(32, 3000, 10000) end)
end

-- Al salir de una sala (salir, expulsado, cerrada): a la lista de donde se entró — las salas, el club del día — o
-- al menú del desafío (en solitario). Sin nada apuntado, la lista de salas.
function NC:toLobby()
    local l = self.lobby or { 'online_hub' }
    gStateMachine:change(l[1], l[2])
end

-- Desconecta limpiando el estado (desconexión intencional — no dispara connection_lost).
function NC:disconnect()
    local c = self.client
    self.client        = nil   -- nil ANTES de que ENet pueda disparar disconnect
    self.connected     = false
    self.myId          = nil
    self._connectTimer = nil
    self._resolving    = nil   -- (si el DNS responde luego, se ignora)
    self.pendingGameInit = nil
    self.pendingRoundStart = nil
    -- Avisar al servidor para que libere el slot al instante (no esperar timeout)
    -- y cerrar el socket
    dropClient(c)
end

-- Fallo de red: limpiar TODO (cliente, socket, DNS pendiente) y avisar
function NC:_fail(msg)
    local c = self.client
    self._connectTimer = nil
    self._resolving    = nil
    self.connected     = false
    self.client        = nil
    dropClient(c)
    NC:_fire("connection_lost", { msg = msg })
end

-- Debe llamarse cada frame con dt. Gestiona timeout y errores de red.
function NC:update(dt)
    if graveyard[1] then buryClients() end
    if not self.client and not self._resolving then return end

    -- Timeout de conexión: si login_success no llega en CONNECT_TIMEOUT segundos
    -- (incluye resolver el nombre del servidor)
    if self._connectTimer ~= nil then
        local link = self.client and self.client.link
        if not (link and link.t0 and link.state == 'hello') then      -- (saludando: lo cuenta el propio saludo)
            self._connectTimer = self._connectTimer + (dt or 0.016)
        end
        if self._connectTimer >= CONNECT_TIMEOUT then
            return self:_fail(Lang('err.connect_timeout'))
        end
    end

    -- Nombre del servidor resuelto (en otro hilo): ahora sí, conectar
    local r = self._resolving
    if r then
        local ip = r.job:poll()
        if ip == nil then return end                       -- aún no
        self._resolving = nil
        if not ip then return self:_fail(Lang('err.not_found')) end
        local ok, err = pcall(function() self:_open(ip, r.port, r.name, r.host) end)
        if not ok then print('[red] ' .. tostring(err)); return self:_fail(Lang('err.unreachable')) end
    end

    -- (el error de ENet / Lua va a la consola; al jugador, un texto suyo — antes le salía el error crudo)
    local ok, err = pcall(function() self.client:update() end)
    if not ok then print('[red] ' .. tostring(err)); self:_fail(Lang('err.lost')) end
end

function NC:isConnected()
    return self.connected and self.client ~= nil
end

-- ¿Va cifrada?
function NC:isSecure()
    local link = self.client and self.client.link
    return link ~= nil and link.state == 'open'
end

-- Para el medidor de rendimiento: lo que tardó el saludo y los ms por segundo que cuesta sellar y abrir. nil = sin conexión
local meter = {}
function NC:secureLine()
    if not self.client then return nil end
    if not self:isSecure() then return 'SEC no' end
    local link, now = self.client.link, love.timer.getTime()
    if meter.link ~= link then meter.link, meter.t, meter.spent, meter.rate = link, now, 0, 0 end
    if now - meter.t >= 0.5 then
        meter.rate = (link.spent - meter.spent) / (now - meter.t) * 1000
        meter.t, meter.spent = now, link.spent
    end
    return ('SEC %.0f ms · %.1f ms/s'):format(link.ms or 0, meter.rate)
end

-- ── Dispatch interno ─────────────────────────────────────────────────────────

-- Cada manejador, protegido: un error en uno (un fallo del juego, no de la red) se apunta y la conexión sigue;
-- antes cortaba la conexión ("conexión perdida") y se perdía el resto de mensajes de ese lote
function NC:_fire(event, data)
    local h = self._handlers[event]
    if not h then return end
    local ok, err = xpcall(h, debug.traceback, data)
    if not ok then print('Error: [red] al atender "' .. tostring(event) .. '": ' .. tostring(err)) end
end

return NC
