-- src/world/systems/FlightMud.lua
-- El LODO de los niveles Flappy (nivel con `"mud": true`; docs/design/flappy-zone-2-swamp.md): ocupa el sitio del borde
-- de abajo. Caer en él no quita vida: ATRAPA. Dentro no se avanza (la ventana de la cámara sí, así que se va quedando
-- atrás) y se hunde despacio; cada aleteo tira hacia arriba PULL px y al sacar los pies sale de un bote. Si el borde
-- izquierdo de la ventana llega con el jugador dentro, lo escupe hacia arriba y le quita 1 (por la vía de siempre: nunca
-- una cadena). HUNDIRSE DEL TODO, lo mismo (el usuario, 2026-12-23: «que no sea solo un retraso»): hay ~1,4 s para
-- reaccionar, y desde WARN el monstruo tiembla y parpadea en rojo y suena un aviso (`pa.mudK`, 0-1: PlayerRender). Una burbuja de gas (traps/gasbubble.lua) también lo saca. Lo usa PlayerFlight.lua (la misma simulación
-- en todas partes); aquí, las medidas, el paso dentro del lodo y el dibujo (delante del jugador).
-- ARENAS MOVEDIZAS (`"mud": "sand"`, el Desierto: docs/design/flappy-zone-3-desert.md): la misma regla con otro aspecto y otro
-- sonido (Mud.LOOKS); los pilares de esos niveles son columnas en ruinas (tiles/types/pillar.lua).
-- NIEVE HONDA (`"mud": "snow"`, la Taiga: docs/design/flappy-zone-4-taiga.md): lo mismo; los pilares, pinos. El JABÓN saca al primer aleteo.
-- MAR HELADO (`"mud": "ice"`, la Tundra: docs/design/flappy-zone-5-tundra.md): otra regla (`freezes`): no atrapa, CONGELA (systems/FlightIce.lua);
-- los pilares, de hielo.
-- Arte: assets/images/world/flappy/icesea.png (make_flappy_tundra.py), deepsnow.png (make_flappy_taiga.py), mud.png (tools/art/world/make_flappy_swamp.py) y quicksand.png (make_flappy_desert.py), 2 cuadros de 16x16, ×4.
local Mud = {
    SURFACE = 48,      -- px de la superficie por encima del borde de abajo del nivel
    FEET = 12,         -- px que se meten los pies antes de quedarse atrapado
    DEPTH = 56,        -- px que se hunde como mucho desde ahí (la cabeza siempre se ve): al llegar, -1
    WARN = 0.6,        -- parte de DEPTH desde la que avisa
    SINK = 18,         -- px/s que se hunde solo
    PULL = 14,         -- px que sube cada aleteo
    ENTRY = 0.05,      -- px de más que se hunde al entrar por cada px/s de caída…
    ENTRY_MAX = 30,    -- …y como mucho (caer de lo más alto no puede dejar sin tiempo de reaccionar)
    OUT_VY = -520,     -- px/s del bote al salir
}
Mud.LOOKS = {
    mud  = { image = 'mud', below = { 44 / 255, 36 / 255, 30 / 255 }, fx = 'mud_splash', splat = 'mudSplat', pull = 'mudPull', free = 'mudFree' },
    sand = { image = 'quicksand', below = { 158 / 255, 104 / 255, 52 / 255 }, fx = 'sand_splash', splat = 'sandSplat', pull = 'sandPull', free = 'sandFree' },
    snow = { image = 'deepsnow', below = { 150 / 255, 178 / 255, 214 / 255 }, fx = 'snow_puff', splat = 'deepSnowIn', pull = 'deepSnowPull', free = 'deepSnowOut' },
    ice  = { image = 'icesea', below = { 22 / 255, 58 / 255, 96 / 255 }, fx = 'ice_shatter', splat = 'iceSplash', freezes = true },
}
-- (`mud` del nivel: true = lodo; si no, el nombre de su aspecto)
function Mud.look(level) return Mud.LOOKS[level.mud] or Mud.LOOKS.mud end
-- Lo que dice un nivel (JSON) → true, el nombre de un aspecto o nil (lo usan Level y el editor)
function Mud.kind(v) return (type(v) == 'string' and Mud.LOOKS[v] and v) or v == true or nil end
local HALF = 48        -- del centro del monstruo a sus pies (px)

function Mud.surfaceY(level) return level.heightPx - Mud.SURFACE end
-- La y del centro del jugador a la que el lodo lo atrapa
function Mud.catchY(level) return Mud.surfaceY(level) - HALF + Mud.FEET end

-- Tras mover al jugador: ¿acaba de caer dentro? (cayendo: al salir de un bote no lo vuelve a coger)
function Mud.catch(pa, level)
    local top = Mud.catchY(level)
    if pa.inMud or pa.vy < 0 or pa.y < top then return end
    if Mud.look(level).freezes then
        -- (recién salido del hielo, o invulnerable: el agua lo devuelve de un bote, sin más)
        Sound.play('iceSplash')
        require('src/world/entities/base/Entity').emitFx('water_splash', pa.x, Mud.surfaceY(level))
        if not require('src/world/systems/FlightIce').freeze(pa) then pa.y, pa.vy = top, Mud.OUT_VY end
        return
    end
    pa.inMud = true
    pa.y = top + math.min(Mud.ENTRY_MAX, 4 + pa.vy * Mud.ENTRY)
    pa.mudK = (pa.y - top) / Mud.DEPTH
    pa.vx, pa.vy = 0, 0
    Sound.play(Mud.look(level).splat)
    require('src/world/entities/base/Entity').emitFx(Mud.look(level).fx, pa.x, Mud.surfaceY(level))
end

local function free(pa, level)
    pa.inMud, pa.mudK = nil, nil
    pa.y, pa.vy = math.min(pa.y, Mud.catchY(level)), Mud.OUT_VY
    Sound.play(Mud.look(level).free)
    require('src/world/entities/base/Entity').emitFx(Mud.look(level).fx, pa.x, Mud.surfaceY(level))
end

-- Un paso atrapado. `flap` = ha aleteado; `minX` = el borde izquierdo de la ventana (nil: la cámara no corre)
function Mud.step(pa, level, dt, flap, minX)
    local top = Mud.catchY(level)
    pa.vx, pa.vy = 0, 0
    if flap then
        pa.y = pa:lathered() and top or pa.y - Mud.PULL            -- (JABÓN: al primero)
        if pa.y > top then Sound.play(Mud.look(level).pull) end
    else
        pa.y = math.min(top + Mud.DEPTH, pa.y + Mud.SINK * dt)
    end
    if pa.y <= top then return free(pa, level) end
    local k0 = pa.mudK or 0
    pa.mudK = (pa.y - top) / Mud.DEPTH
    if k0 < Mud.WARN and pa.mudK >= Mud.WARN then Sound.play('waterWarning') end
    local edge = minX and pa.x <= minX
    if edge then pa.x = minX end
    -- (hundido del todo e invulnerable: espera en el fondo; aún puede salir aleteando)
    if edge or (pa.mudK >= 1 and not pa:isInvulnerable()) then
        free(pa, level)
        if not pa:isInvulnerable() then pa:hurt(1, require('src/player/DamageSource').make('sink')) end
    end
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
local imgs, quads = {}, nil
function Mud.render(level, camX, camY)
    if not level.mud then return end
    local look = Mud.look(level)
    local img = imgs[look.image]
    if not img then
        img = love.graphics.newImage('assets/images/world/flappy/' .. look.image .. '.png')
        img:setFilter('nearest', 'nearest')
        imgs[look.image], quads = img, {}
        for i = 1, 2 do quads[i] = love.graphics.newQuad((i - 1) * 16, 0, 16, 16, img:getDimensions()) end
    end
    local T = TILE_PX
    local y = math.floor(Mud.surfaceY(level) - camY)
    if y >= WINDOW_H then return end
    local q = quads[math.floor(love.timer.getTime() * 1.5) % 2 + 1]
    love.graphics.setColor(1, 1, 1, 1)
    for c = math.floor(camX / T), math.floor((camX + WINDOW_W) / T) do
        love.graphics.draw(img, q, math.floor(c * T - camX), y, 0, 4, 4)
    end
    -- (por debajo de la imagen, si la pantalla ve más abajo: el mismo color del fondo)
    local below = y + T
    if below < WINDOW_H then
        love.graphics.setColor(look.below[1], look.below[2], look.below[3], 1)
        love.graphics.rectangle('fill', 0, below, WINDOW_W, WINDOW_H - below)
        love.graphics.setColor(1, 1, 1, 1)
    end
end

return Mud
