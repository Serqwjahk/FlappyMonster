-- src/network/secure/HandshakeThread.lua
-- Las cuentas pesadas del saludo del cliente (dos o tres X25519), en un HILO: sin compilador son décimas de segundo y el
-- menú se congelaría. Empieza a la vez que el DNS: al conectar, el saludo ya está hecho. Dos caras:
--   love.thread.newThread('src/network/secure/HandshakeThread.lua'):start(entrada, salida, claves)   el hilo
--   require(…)(claves, pide, da)          lo mismo sin hilo (SecureLink lo lleva en una corrutina)
-- pide() espera una orden:  { no = true } el servidor no tiene esa clave · { m = respuesta } · { stop = true }
-- da(t):                    { m, key } un saludo que mandar · { send, recv } abierto · { fail = 'server_key' }
local function greet(keys, ask, tell)
    local Noise = require 'src/network/secure/Noise'
    for _, key in ipairs(keys) do
        local hs = Noise.initiator(key)
        tell({ m = hs:write(''), key = key:sub(1, 8) })
        local a = ask()
        if not a or a.stop then return end
        if not a.no then
            if not hs:read(a.m) then break end                       -- (dice tenerla y no la tiene: un impostor)
            local k = hs:split()
            return tell({ send = k.send, recv = k.recv })
        end
    end
    tell({ fail = 'server_key' })
end

local inp, out, keys = ...
if type(inp) ~= 'userdata' then return greet end

-- (nadie contesta en medio minuto: fuera, que no se queden hilos esperando para siempre)
greet(keys, function() return inp:demand(30) end, function(t) out:push(t) end)
