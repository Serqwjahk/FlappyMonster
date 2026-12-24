-- TIRÓN: lo que aspira o sopla (docs/design/flappy-plan-6-swamp-sucker.md). Una entidad declara `pullAt(x, y, who)` →
-- (vx, vy) px/s, o nil; quien vuela (src/player/PlayerFlight.lua) y las burbujas de gas (traps/gasbubble.lua) suman lo
-- de todas a lo que se mueven ese paso: no se acumula en su velocidad, así que en cuanto deja de aspirar se acaba. Es una
-- regla de la BASE: el Chupaciénagas solo la enciende (aspirar: hacia su boquilla; soplar: lejos de ella). Simulación
-- compartida: nada de dibujo aquí.
local Seen = require 'src/world/systems/Seen'
local Pull = {}

function Pull.at(level, x, y, who)
    local vx, vy = 0, 0
    for _, e in ipairs(Seen.having(level, 'pullAt')) do
        if e.alive then
            local a, b = Seen.now(level, e, e.pullAt, x, y, who)         -- (en línea, como lo veía)
            if a then vx, vy = vx + a, vy + (b or 0) end
        end
    end
    return vx, vy
end

-- El tirón típico de una boca en (mx, my) que mira a `face` (−1 izquierda, 1 derecha): `spd` px/s pegado a ella, que
-- baja hasta 0 a `range` px; solo por delante de la boca (y un poco por detrás). sign 1 = hacia la boca, −1 = lejos
function Pull.mouth(x, y, mx, my, face, spd, range, sign)
    local dx, dy = mx - x, my - y
    if (x - mx) * face < -TILE_PX then return nil end
    local d = math.sqrt(dx * dx + dy * dy)
    if d >= range or d < 1 then return nil end
    local k = (1 - d / range)
    local v = spd * math.sqrt(k) * (sign or 1)
    return dx / d * v, dy / d * v
end

return Pull
