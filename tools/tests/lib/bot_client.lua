-- tools/tests/lib/bot_client.lua
-- EL CLIENTE DE UN BOT en los arneses online: un cliente de sock con su conexión cifrada, como el del juego
-- (src/network/NetworkClient.lua). Lo primero (`hello`) se manda cuando `isConnected()` diga que sí, o con el evento
-- `secure`: hasta que la conexión se abre no sale nada.
--   local c = dofile('tools/tests/lib/bot_client.lua').new(puerto?)      (puerto: el del servidor de la prueba)
--   .open(puerto?)      sin cifrar, como un juego viejo
local sock, bitser, P = require 'libs/sock', require 'libs/bitser', require 'src/network/Protocol'
local BotClient = {}

function BotClient.open(port)
    local c = sock.newClient('localhost', port or tonumber(os.getenv('FM_PORT')) or 22122, P.CHANNELS)
    c:setSerialization(bitser.dumps, bitser.loads)
    return c
end

function BotClient.new(port)
    local c = BotClient.open(port)
    c.link = require('src/network/secure/SecureLink').client('localhost')
    function c:isConnected() return getmetatable(self).__index.isConnected(self) and self.link.state == 'open' end
    c:on('secure_failed', function(err) error('Error: la conexión cifrada de un bot falla: ' .. tostring(err)) end)
    return c
end

return BotClient
