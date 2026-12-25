-- src/fx/TileBreak.lua
-- UN BLOQUE DEL NIVEL SE ROMPE, visto y oído (solo cliente; un jugador y online, la misma regla): trozos de ESE bloque y
-- el sonido de SU material (Materials.breakSound), desde donde está. (x, y) = la esquina de su casilla; se llama con el
-- bloque ya quitado (Level:previousDef sabe cuál era).
local Particles = require 'src/fx/Particles'
local TileTypes = require 'src/world/tiles/TileTypes'

local TileBreak = {}
local GAP = 0.04                      -- s: varios a la vez (una explosión) suenan una vez por material, no todos encima
local last = {}

function TileBreak.play(level, x, y)
    local T = TILE_PX
    local def = level:previousDef(math.floor(x / T) + 1, math.floor(y / T) + 1) or TileTypes.byName.breakable
    Particles.emit('block_break', x, y, { def = def })
    local name, now = def.mat.breakSound, love.timer.getTime()
    if last[name] and now >= last[name] and now - last[name] < GAP then return end
    last[name] = now
    Sound.playAt(name, x + T / 2, y + T / 2, 0.94 + math.random() * 0.12)
end

return TileBreak
