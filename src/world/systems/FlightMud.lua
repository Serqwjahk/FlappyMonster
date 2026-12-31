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
-- EL MAR (`"mud": "sea"`, el Océano: docs/design/flappy-zone-6-ocean.md): atrapa como el lodo y tira más hacia abajo (`sink`), y su
-- superficie SE MUEVE: surfaceY(level, x) suma lo que la levantan las entidades con `seaLift(x)` (mechanisms/swell.lua); a quien tiene
-- dentro lo sube y lo baja con ella. Donde una entidad con `drySea(x)` lo diga (mechanisms/quarry.lua) no hay mar: ahí manda el borde de
-- abajo de siempre (Mud.wet). Con el power-up FLOTADOR (`float`), ningún fondo coge a nadie: rebota.
-- Arte: assets/images/world/flappy/sea.png (2 cuadros de 16x64; make_flappy_ocean.py), icesea.png (make_flappy_tundra.py), deepsnow.png (make_flappy_taiga.py), mud.png (tools/art/world/make_flappy_swamp.py) y quicksand.png (make_flappy_desert.py), 2 cuadros de 16x16, ×4.
local Seen = require 'src/world/systems/Seen'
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
    OVER = 40,         -- px por debajo de la superficie a los que una ola coge también a quien sube
}
Mud.LOOKS = {
    mud  = { image = 'mud', below = { 44 / 255, 36 / 255, 30 / 255 }, fx = 'mud_splash', splat = 'mudSplat', pull = 'mudPull', free = 'mudFree' },
    sand = { image = 'quicksand', below = { 158 / 255, 104 / 255, 52 / 255 }, fx = 'sand_splash', splat = 'sandSplat', pull = 'sandPull', free = 'sandFree' },
    snow = { image = 'deepsnow', below = { 150 / 255, 178 / 255, 214 / 255 }, fx = 'snow_puff', splat = 'deepSnowIn', pull = 'deepSnowPull', free = 'deepSnowOut' },
    ice  = { image = 'icesea', below = { 22 / 255, 58 / 255, 96 / 255 }, fx = 'ice_shatter', splat = 'iceSplash', freezes = true },
    sea  = { image = 'sea', tall = 64, below = { 18 / 255, 74 / 255, 128 / 255 }, fx = 'water_splash', splat = 'seaIn', pull = 'seaPull', free = 'seaOut', sink = 30 },
}
-- (`mud` del nivel: true = lodo; si no, el nombre de su aspecto)
function Mud.look(level) return Mud.LOOKS[level.mud] or Mud.LOOKS.mud end
-- Lo que dice un nivel (JSON) → true, el nombre de un aspecto o nil (lo usan Level y el editor)
function Mud.kind(v) return (type(v) == 'string' and Mud.LOOKS[v] and v) or v == true or nil end
local HALF = 48        -- del centro del monstruo a sus pies (px)

-- La y de la superficie; con `x`, la de ese punto (las olas la levantan)
function Mud.surfaceY(level, x)
    local y = level.heightPx - Mud.SURFACE
    if not x then return y end
    local lift = 0
    if not (level.viewer and level.rewind) then              -- (solo el servidor rebobina: Seen.now; aquí, directo)
        local list = Seen.having(level, 'seaLift')
        for i = 1, #list do
            local l = list[i]:seaLift(x)
            if l and l > lift then lift = l end
        end
        return y - lift
    end
    for _, e in ipairs(Seen.having(level, 'seaLift')) do lift = math.max(lift, Seen.now(level, e, e.seaLift, x) or 0) end   -- (en línea, la que veía)
    return y - lift
end
-- ¿Hay fondo de esos en `x`? (nivel con `mud`, menos donde está seco)
function Mud.wet(level, x)
    if not level.mud then return false end
    for _, e in ipairs(Seen.having(level, 'drySea')) do if e:drySea(x) then return false end end
    return true
end
-- La y del centro del jugador a la que el lodo lo atrapa
function Mud.catchY(level, x) return Mud.surfaceY(level, x) - HALF + Mud.FEET end

-- Tras mover al jugador: ¿acaba de caer dentro? (cayendo: al salir de un bote no lo vuelve a coger)
function Mud.catch(pa, level)
    local top = Mud.catchY(level, pa.x)
    -- (subiendo no lo coge, salvo que una ola lo tape)
    if pa.inMud or pa.y < top or (pa.vy < 0 and pa.y < top + Mud.OVER) then return end
    if pa.hasEffect and pa:hasEffect('float') then              -- (FLOTADOR: rebota, en cualquier fondo)
        pa.y, pa.vy = top, Mud.OUT_VY
        Sound.play('floatBoing')
        require('src/world/entities/base/Entity').emitFx(Mud.look(level).fx, pa.x, Mud.surfaceY(level, pa.x))
        return
    end
    if Mud.look(level).freezes then
        -- (recién salido del hielo, o invulnerable: el agua lo devuelve de un bote, sin más)
        Sound.play('iceSplash')
        require('src/world/entities/base/Entity').emitFx('water_splash', pa.x, Mud.surfaceY(level))
        if not require('src/world/systems/FlightIce').freeze(pa) then pa.y, pa.vy = top, Mud.OUT_VY end
        return
    end
    pa.inMud, pa.mudTop = true, top
    pa.y = top + math.min(Mud.ENTRY_MAX, 4 + pa.vy * Mud.ENTRY)
    pa.mudK = (pa.y - top) / Mud.DEPTH
    pa.vx, pa.vy = 0, 0
    Sound.play(Mud.look(level).splat)
    require('src/world/entities/base/Entity').emitFx(Mud.look(level).fx, pa.x, Mud.surfaceY(level, pa.x))
end

local function free(pa, level)
    pa.inMud, pa.mudK = nil, nil
    pa.y, pa.vy = math.min(pa.y, Mud.catchY(level, pa.x)), Mud.OUT_VY
    Sound.play(Mud.look(level).free)
    require('src/world/entities/base/Entity').emitFx(Mud.look(level).fx, pa.x, Mud.surfaceY(level, pa.x))
end

-- Un paso atrapado. `flap` = ha aleteado; `minX` = el borde izquierdo de la ventana (nil: la cámara no corre)
function Mud.step(pa, level, dt, flap, minX)
    local top = Mud.catchY(level, pa.x)
    pa.y, pa.mudTop = pa.y + top - (pa.mudTop or top), top        -- (la ola lo sube y lo baja)
    pa.vx, pa.vy = 0, 0
    if flap then
        pa.y = pa:lathered() and top or pa.y - Mud.PULL            -- (JABÓN: al primero)
        if pa.y > top then Sound.play(Mud.look(level).pull) end
    else
        pa.y = math.min(top + Mud.DEPTH, pa.y + (Mud.look(level).sink or Mud.SINK) * dt)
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
-- El mar: columnas de 8 px (2 de arte) a la altura de la ola en cada una, cortadas de su imagen (alta: la espuma arriba, el fondo abajo)
-- (rendimiento en consola: 160-240 columnas por fotograma y 10 olas en el nivel. Las olas de fuera de la pantalla no se preguntan
--  — las que dicen dónde están: `range()` —, y las columnas van en un lote: src/fx/RectBatch.lua)
local cuts, sea, fill, near = {}, nil, nil, {}
local function renderSea(level, img, look, camX, camY)
    camX, camY = math.floor(camX), math.floor(camY)
    if not sea then
        local RectBatch = require 'src/fx/RectBatch'
        sea, fill = RectBatch.new(img, 512), RectBatch.new(nil, 512)
        for f = 0, 1 do for k = 0, 7 do cuts[f * 8 + k] = love.graphics.newQuad(f * 16 + k * 2, 0, 2, look.tall, img:getDimensions()) end end
    end
    local f = math.floor(love.timer.getTime() * 1.5) % 2
    local h, H, floor = look.tall * 4, WINDOW_H, math.floor
    local base, n = level.heightPx - Mud.SURFACE, 0
    for _, e in ipairs(Seen.having(level, 'seaLift')) do
        local x0, x1
        if e.range then x0, x1 = e:range() end
        if not x0 or (x1 > camX - 8 and x0 < camX + WINDOW_W + 8) then n = n + 1; near[n] = e end
    end
    local dry = #Seen.having(level, 'drySea') > 0
    sea:begin(); fill:begin()
    fill:color(look.below[1], look.below[2], look.below[3], 1)
    for i = floor(camX / 8), floor((camX + WINDOW_W) / 8) do
        local wx = i * 8
        if not dry or Mud.wet(level, wx + 4) then
            local lift = 0
            for k = 1, n do
                local l = near[k]:seaLift(wx + 4)
                if l and l > lift then lift = l end
            end
            local y = floor((base - lift - camY) / 4) * 4
            sea:add(cuts[f * 8 + i % 8], wx - camX, y, 0, 4, 4)
            if y + h < H then fill:rect(wx - camX, y + h, 8, H - y - h) end
        end
    end
    for k = #near, 1, -1 do near[k] = nil end
    sea:draw(); fill:draw()
    love.graphics.setColor(1, 1, 1, 1)
end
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
    if look.tall then return renderSea(level, img, look, camX, camY) end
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
