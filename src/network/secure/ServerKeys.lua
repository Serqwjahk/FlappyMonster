-- src/network/secure/ServerKeys.lua
-- Las claves PÚBLICAS del servidor que el juego acepta: con ellas sabe que habla con el nuestro y no con otro que lo imita.
--   MAIN    la que usa el servidor          SPARE   la de repuesto: su mitad secreta solo está en el Mac del usuario
--   DEV     la de las pruebas (su mitad secreta está en git: tools/tests/secure_net/dev_key.txt): NUNCA para el de verdad
-- Las secretas no están en el repositorio. MAIN y SPARE las hace tools/server_key.sh.
local function hex(s) return (s:gsub('%x%x', function(h) return string.char(tonumber(h, 16)) end)) end

local SK = {
    REAL_HOST = 'djvemo.net.pe',
    MAIN  = hex('92ed28ca0c8e80f34f36655fd4a3cfe3dac3179eac3d3f82e591da80c5fccb1d'),
    SPARE = hex('8a46ab6d1bbbded79d2991aeec36c71a5c78836c99a27a8b4e3ee330497d5d5b'),
    DEV   = hex('f56ff71b60cb28242cdae7afdef123ec429983ac9c32e6d3bed8b74af43ba976'),
}

-- Las que valen para `host` (el nombre, no su IP). `testing`: por defecto, si FM_SERVER está puesto (los arneses)
function SK.forHost(host, testing)
    if testing == nil then testing = os.getenv('FM_SERVER') ~= nil end
    local name = tostring(host):lower():gsub('%.+$', '')
    local list = {}
    if testing and name ~= SK.REAL_HOST then list[1] = SK.DEV end
    if SK.MAIN then list[#list + 1] = SK.MAIN end
    if SK.SPARE then list[#list + 1] = SK.SPARE end
    return list
end

return SK
