-- src/world/entities/base/EvilMonster.lua
-- LA RISA DEL MONSTRUO MALVADO cuando va a cara descubierta en una de sus máquinas (el Redcóptero, el Chupaciénagas y las
-- que vengan): la misma que la del Espejo (types/bosses/mirror.lua), con sus mismas piezas y su mismo ritmo (el usuario,
-- 2026-12-22: "fíjate cómo hace el Mirror para reírse"). El CUERPO y la CABEZA van aparte y al revés uno de otra:
--   cuadro A (LAUGH_FRAME s): cabeza ARRIBA + brazos ABAJO · cuadro B: cabeza ABAJO (medio píxel más) + brazos ARRIBA
-- con los OJOS DE ALEGRÍA «^ ^» sueltos, uno a cada lado, a media densidad; y una carcajada cada vez que baja la cabeza.
--   EvilMonster.LAUGH_FRAME              s por cuadro
--   EvilMonster.laughParts(t)            → cuadro del cuerpo, cuadro de la cabeza (en pilot_laugh-Sheet)
--   EvilMonster.laughSounds(t0, t1)      las carcajadas que tocan entre t0 y t1 (s de risa): las hace sonar
--   EvilMonster.drawLaugh(px, py, S, t)  lo dibuja; px, py = la esquina del cuadro del piloto (9x16), S = su escala
-- Arte: assets/images/bosses/netcopter/pilot_laugh-Sheet.png (9x16 ×4: brazos abajo, brazos arriba, cabeza arriba, cabeza
-- abajo) y joy_eyes.png (6x4: UN ojo, a media densidad), sacados de los del Espejo (tools/art/bosses/make_netcopter.py).
local EvilMonster = {}

EvilMonster.LAUGH_FRAME = 1 / 6
local F = EvilMonster.LAUGH_FRAME
local FW, FH = 9, 16

local sheet, quads, eye
function EvilMonster.loadAssets()
    if sheet then return end
    local D = 'assets/images/bosses/netcopter/'
    sheet, eye = love.graphics.newImage(D .. 'pilot_laugh-Sheet.png'), love.graphics.newImage(D .. 'joy_eyes.png')
    sheet:setFilter('nearest', 'nearest'); eye:setFilter('nearest', 'nearest')
    quads = {}
    for i = 1, 4 do quads[i] = love.graphics.newQuad((i - 1) * FW, 0, FW, FH, sheet:getDimensions()) end
end

local function down(t) return math.floor((t or 0) / F) % 2 == 1 end
function EvilMonster.laughParts(t)
    if down(t) then return 2, 4 end
    return 1, 3
end

function EvilMonster.laughSounds(t0, t1)
    -- (la cabeza baja en F, 3F, 5F…)
    local n0, n1 = math.floor((t0 / F + 1) / 2), math.floor((t1 / F + 1) / 2)
    for _ = n0 + 1, n1 do Sound.play('mirrorLaugh', 0.92 + math.random() * 0.16) end
end

function EvilMonster.drawLaugh(px, py, S, t)
    EvilMonster.loadAssets()
    local body, head = EvilMonster.laughParts(t)
    local bob = (head == 4) and math.floor(S / 2) or 0
    love.graphics.draw(sheet, quads[body], px, py, 0, S, S)
    love.graphics.draw(sheet, quads[head], px, py + bob, 0, S, S)
    -- los ojos, donde los del Espejo: a 1,2 px de arte del centro, 2,5 por encima
    local cell = math.max(1, math.floor(S / 2 + 0.5))
    local ew, eh = eye:getDimensions()
    local cx, cy = px + FW * S / 2, py + FH * S / 2 + bob - 2.5 * S
    for side = -1, 1, 2 do
        love.graphics.draw(eye, math.floor(cx + side * 1.2 * S + 0.5) - math.floor(ew * cell / 2),
            math.floor(cy + 0.5) - math.floor(eh * cell / 2), 0, cell, cell)
    end
end

return EvilMonster
