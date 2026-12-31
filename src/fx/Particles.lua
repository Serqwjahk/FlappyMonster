-- src/fx/Particles.lua
-- Partículas visuales pixel art (solo cliente; el servidor no dibuja).
--   Particles.emit(kind, x, y, opts)   en coordenadas de mundo
--   Particles.update(dt)  /  Particles.render(camX, camY)  /  Particles.clear()
-- Tipos: 'gp_land', 'gp_start', 'block_break', 'spawn', 'oneup', 'spike_land',
--        'spike_pop', 'boss_hit', 'boss_blast', 'boss_big_blast', 'mortar_blast', 'fire_puff', 'ember',
--        'exhaust', 'smoke', 'sparks', 'mega_step', 'mega_trail', 'mega_debris', 'mega_dirt',
--        'mega_slam', 'mega_land', 'mega_poof', 'mega_roar' (Mega Crabby), 'switch_hit' (bloque ON/OFF),
--        'helmet_break' (casco de Gummy), 'puffer_pop' (pez globo), 'water_splash' (salta del agua), 'cryo_puff' / 'cryo_mist' /
--        'cryo_blast' (congelador), 'ice_freeze' / 'ice_shatter' (bloque de hielo de lo congelado),
--        'snow_burst' (la Bola de Nieve revienta), 'avalanche_dust' (el Alud: polvo de nieve al soltarse y al chocar abajo),
--        'shake_small', 'shake_tick' (0,15 s), 'shake_big', 'shake_roar' (suave y largo) (temblor de pantalla:
--        Particles.shakeOffset() se suma a la cámara al dibujar)
-- (otros nombres no hacen nada)
--
-- Partículas FÍSICAS (`phys`: trozos, tierra, piedrecitas): chocan con el
-- nivel (Particles.setLevel), rebotan, se quedan en el suelo y en el agua
-- caen despacio. Las de impacto toman los colores del bloque golpeado
-- (TileTypes.debris: piedra gris, madera, tierra, césped...): se mira el
-- tile que hay junto al punto, o opts.def si quien las emite lo sabe.

local TileTypes = require 'src/world/tiles/TileTypes'

local Particles = {}
local level                                       -- nivel actual (choques)
function Particles.setLevel(l) level = l end
local list = {}
local shakeT, shakeDur, shakePow = 0, 0.35, 0     -- temblor de pantalla
local MAX  = 600

-- Lleno: la más vieja que quede se marca para irse en el próximo update (antes `table.remove(list, 1)` corría toda la
-- lista en cada partícula nueva: una explosión con la lista llena costaba n²). Tope duro: el doble.
local cull = 0
local function add(p)
    local n = #list
    if n >= MAX * 2 then return end
    if n >= MAX then cull = cull % n + 1; list[cull].life = 0 end
    p.t = 0
    list[n + 1] = p
end

local function rnd(a, b) return a + math.random() * (b - a) end

-- Señal de un Activador ON/OFF (x, y = esquina de su casilla): un reguero de chispas
-- corre hasta todo lo que controla (sus Bloques ON/OFF y los objetos conectados:
-- congeladores, inundaciones...), para que se vea qué hace cada Activador. Solo dibujo.
local SIGNAL_SPEED = 900
function Particles.signal(x, y)
    if not level then return end
    local T = TILE_PX
    local c, r = math.floor(x / T + 0.5) + 1, math.floor(y / T + 0.5) + 1
    local sx, sy = (c - 0.5) * T, (r - 0.5) * T
    local targets = {}
    for _, b in ipairs(level.switchBlocks or {}) do
        if b.src and b.src[1] == c and b.src[2] == r then targets[#targets + 1] = { (b.c - 0.5) * T, (b.r - 0.5) * T } end
    end
    for _, l in ipairs(level.links or {}) do
        if l.col == c and l.row == r then
            for _, e in ipairs(level.entities or {}) do
                local pr = e.props
                -- (solo lo que escucha a su Activador: congelador en modo Activador, inundación 'switch'...)
                if pr and pr.id == l.to and (pr.mode == nil or pr.mode == 'switch')
                   and (pr.control == nil or pr.control == 'switch') then
                    targets[#targets + 1] = { (e.col - 0.5) * T, (e.row - 0.5) * T }
                end
            end
        end
    end
    for _, tg in ipairs(targets) do
        local d = math.sqrt((tg[1] - sx) ^ 2 + (tg[2] - sy) ^ 2)
        if d > 1 then
            for i = 1, 9 do
                local v = SIGNAL_SPEED * (0.55 + i * 0.05)
                add({ implode = true, sx = sx, sy = sy, tx = tg[1], ty = tg[2], x = sx, y = sy,
                      life = d / v, size = (i % 3 == 0) and 6 or 4,
                      col = (i % 2 == 0) and { 1, 0.95, 0.45 } or { 1, 1, 0.9 } })
            end
        end
    end
end

-- ── Colores del material golpeado ────────────────────────────────────────────
local FALLBACK = { { 0.45, 0.33, 0.22 }, { 0.6, 0.45, 0.3 }, { 0.35, 0.25, 0.17 } }   -- tierra
-- Dónde buscar el bloque: debajo (suelo), encima (techo) y a los lados (paredes)
local PROBES = { { 0, 6 }, { 0, 16 }, { 0, -6 }, { -10, 0 }, { 10, 0 }, { 0, -16 }, { -20, 6 }, { 20, 6 } }
local function surfaceDef(x, y)
    if not level then return nil end
    for _, d in ipairs(PROBES) do
        local t = level:getDefAt(x + d[1], y + d[2])
        if t.collision ~= 'none' then return t end
    end
    return nil
end
-- Sólido (tile) en el punto, o nil
local function solidDef(x, y)
    local t = level:getDefAt(x, y)
    return t.collision ~= 'none' and t or nil
end
-- Superficie conocida su normal (nx, ny: hacia fuera): se busca el bloque
-- hacia dentro; si no hay (el borde invisible de una zona de jefe), el suelo
-- que haya debajo (lo más parecido a "de qué está hecho esto")
local function surfaceDefN(x, y, nx, ny)
    if not level then return nil end
    for d = 4, 48, 8 do
        local t = solidDef(x - nx * d, y - ny * d)
        if t then return t end
    end
    local t = surfaceDef(x, y)
    if t then return t end
    for d = 16, 20 * TILE_PX, 16 do
        t = solidDef(x, y + d)
        if t then return t end
    end
    return nil
end
local function paletteAt(x, y, opts)
    local t = opts.def or (opts.nx and surfaceDefN(x, y, opts.nx, opts.ny)) or surfaceDef(x, y)
    return t and TileTypes.debris(t) or FALLBACK
end
Particles.paletteAt = function(x, y, def) return paletteAt(x, y, { def = def }) end
local function pick(pal, k)
    local c = pal[math.random(#pal)]
    k = k or 1
    return { math.min(1, c[1] * k), math.min(1, c[2] * k), math.min(1, c[3] * k) }
end
-- Polvo: el color del material, muy aclarado
local function dustOf(pal)
    local c = pal[1]
    return { 0.5 + c[1] * 0.42, 0.48 + c[2] * 0.42, 0.44 + c[3] * 0.42 }
end

local NoiseMarks = require 'src/fx/NoiseMarks'
-- CADA TIPO DE PARTÍCULA es una función de esta tabla (antes, un `elseif` por tipo dentro de emit): un tipo nuevo
-- es una entrada más, sin tocar emit. Firma: EMIT.tipo(kind, x, y, opts) — `kind` sirve a las que comparten función.
local EMIT = {}
local NO_OPTS = {}
local WHITE = { 1, 1, 1 }

EMIT['gp_land'] = function(kind, x, y, opts)
    local pal = paletteAt(x, y, opts)
    local dust = dustOf(pal)
    for i = 1, 16 do                 -- polvo hacia los lados (del color del suelo)
        local dir = (i % 2 == 0) and 1 or -1
        add({ x = x + dir * rnd(4, 20), y = y - rnd(0, 6), vx = dir * rnd(120, 380), vy = -rnd(40, 220),
              g = 700, life = rnd(0.35, 0.6), size = math.random(2, 3) * 3, col = dust, drag = 3 })
    end
    for i = 1, 5 do                  -- migas del suelo
        add({ x = x + rnd(-14, 14), y = y - 3, vx = rnd(-200, 200), vy = -rnd(160, 340), g = 1400,
              life = rnd(0.6, 1.0), size = 3, col = pick(pal), phys = true, fadeLast = 0.3 })
    end
    for i = 1, 6 do                  -- estrellitas
        local a = rnd(-math.pi, 0)
        add({ x = x, y = y - 10, vx = math.cos(a) * rnd(150, 300), vy = math.sin(a) * rnd(150, 300),
              g = 500, life = rnd(0.4, 0.7), size = 6, col = {1, 0.9, 0.3}, star = true })
    end
end

EMIT['gp_start'] = function(kind, x, y, opts)
    for i = 1, 10 do
        local a = (i / 10) * math.pi * 2
        add({ x = x + math.cos(a) * 14, y = y + math.sin(a) * 14, vx = math.cos(a) * 140, vy = math.sin(a) * 140,
              life = 0.25, size = 4, col = {1, 1, 1}, drag = 6 })
    end
end

local DebrisArt = require 'src/fx/DebrisArt'
local PLAIN = {}
-- Un pedazo del dibujo de `art` (DebrisArt) puesto en la partícula p; sin recortes, se queda el cuadro liso (`from`: de qué recortes)
local function dress(p, art, from)
    local bits = from or (art and art.bits[math.random(math.max(1, #art.bits))])
    if not bits then return p end
    local q = bits[math.random(#bits)]
    local _, _, qw, qh = q:getViewport()
    p.img, p.quad, p.scale, p.qw, p.qh = art.img, q, art.scale, qw, qh
    p.size, p.col = math.min(qw, qh) * art.scale, WHITE
    return p
end

EMIT['block_break'] = function(kind, x, y, opts)
    -- LO QUE SE ROMPE, en pedazos de sí mismo (src/fx/DebrisArt.lua): trozos recortados de su dibujo, migas y polvo de sus
    -- colores; cuántos y cómo, su material (`shatter`: la arena se deshace, la madera salta en astillas…).
    -- (x, y) = esquina de la casilla. Qué se rompió: opts.look (una entidad), opts.def / opts.tile (un tile) o, sin
    -- nada, el bloque que había en esa casilla.
    -- (chunk_break: igual, para lo que no es un bloque del nivel — online no lo filtra como los bloques rotos —)
    local T = TILE_PX
    local art, def
    if opts.look then art = DebrisArt.ofLook(opts.look)
    else
        def = opts.def or (level and level.previousDef and level:previousDef(math.floor(x / T) + 1, math.floor(y / T) + 1))
              or TileTypes.byName.breakable
        art = DebrisArt.ofTile(def)
    end
    local pal = art and art.pal or TileTypes.debris(def or TileTypes.byName.solid)
    local mat = art and art.mat or (def and def.mat)
    local how = mat and mat.shatter or PLAIN
    -- (lo pequeño: menos trozos, y nacen dentro de su dibujo)
    local w, h = T, T
    if art and opts.look then w, h = math.max(16, math.min(T * 1.5, art.w)), math.max(16, math.min(T * 1.5, art.h)) end
    local k = math.max(0.4, math.min(1.4, w * h / (T * T)))
    local x0, y0 = x + (T - w) / 2, y + (T - h) / 2
    local function count(a, b, m) return math.floor(math.random(a, b) * k * (m or 1) + 0.5) end
    for i = 1, math.max(2, count(9, 13, how.chunks)) do
        local px, py = rnd(4, w - 4), rnd(4, h - 4)
        local dir = (px < w / 2) and -1 or 1
        local p = { x = x0 + px, y = y0 + py, vx = dir * rnd(40, 260) + rnd(-60, 60), vy = -rnd(180, 620),
                    g = rnd(1200, 1700), life = rnd(1.6, 2.6), size = math.random(3, 7) * 2,
                    col = pick(pal, rnd(0.8, 1.1)), spin = rnd(-12, 12), chunk = true, fadeLast = 0.35,
                    phys = true, bounce = 0.3 }
        add(dress(p, art, art and how.splinters and i % 3 ~= 0 and #art.long > 0 and art.long))
    end
    for i = 1, count(14, 20, how.crumbs) do  -- migas
        add({ x = x0 + rnd(0, w), y = y0 + rnd(0, h), vx = rnd(-220, 220), vy = -rnd(80, 420),
              g = rnd(1000, 1500), life = rnd(0.9, 1.7), size = math.random(1, 2) * 3,
              col = pick(pal, rnd(0.7, 1.15)), phys = true, fadeLast = 0.3 })
    end
    for i = 1, count(10, 16, how.dust) do  -- polvo que se queda flotando
        add({ x = x0 + rnd(0, w), y = y0 + rnd(0, h), vx = rnd(-70, 70), vy = -rnd(10, 90), g = -rnd(0, 30),
              life = rnd(0.8, 1.6), size = math.random(2, 4) * 3, col = dustOf(pal), drag = 1.5,
              dust = true })
    end
    if how.glint then                      -- destellos
        for i = 1, count(6, 9) do
            local a = rnd(0, math.pi * 2)
            add({ x = x0 + w / 2, y = y0 + h / 2, vx = math.cos(a) * rnd(80, 260), vy = math.sin(a) * rnd(80, 260),
                  g = 300, life = rnd(0.25, 0.5), size = 8, star = true, col = { 1, 1, 0.95 } })
        end
    end
end
EMIT['chunk_break'] = EMIT['block_break']

EMIT['points'] = function(kind, x, y, opts)
    -- Puntos de una zona: monedas doradas que saltan y chispas que suben
    for i = 1, 7 do
        local a = rnd(-math.pi * 0.85, -math.pi * 0.15)
        add({ x = x + rnd(-10, 10), y = y - 20, vx = math.cos(a) * rnd(60, 180), vy = math.sin(a) * rnd(160, 320),
              g = 900, life = rnd(0.45, 0.7), size = 6, col = {1, 0.82, 0.22}, fadeLast = 0.3 })
    end
    for i = 1, 6 do
        add({ x = x + rnd(-22, 22), y = y + rnd(-10, 30), vx = rnd(-20, 20), vy = -rnd(90, 170),
              life = rnd(0.4, 0.7), size = 4, col = {1, 0.95, 0.6}, star = (i % 2 == 0), drag = 1 })
    end
end

EMIT['oneup'] = function(kind, x, y, opts)
    local col = {0.4, 1, 0.5}
    for i = 1, 14 do
        local a = (i / 14) * math.pi * 2
        add({ x = x, y = y, vx = math.cos(a) * rnd(100, 220), vy = math.sin(a) * rnd(100, 220),
              life = rnd(0.4, 0.7), size = 5, col = col, drag = 4, star = (i % 2 == 0) })
    end
end

-- Coger una estrella y activar un punto de control NO sueltan nada, A PROPÓSITO («sin destellos en estrellas y
-- checkpoints», 2026-09-26): los nombres se piden en muchos sitios y aquí quedan vacíos. No es un olvido.
EMIT['collect'] = function() end
EMIT['checkpoint'] = EMIT['collect']
-- Curarse: cruces verdes que suben y motas rosas
EMIT['heal'] = function(kind, x, y, opts)
    for i = 1, 6 do
        add({ x = x + rnd(-26, 26), y = y + rnd(-10, 20), vx = rnd(-15, 15), vy = -rnd(70, 150), life = rnd(0.5, 0.8),
              size = 16, star = true, col = { 0.4, 1, 0.5 }, drag = 1 })
    end
    for i = 1, 8 do
        local a = (i / 8) * math.pi * 2
        add({ x = x, y = y, vx = math.cos(a) * rnd(90, 170), vy = math.sin(a) * rnd(90, 170), life = rnd(0.3, 0.45),
              size = 6, col = (i % 2 == 0) and { 1, 0.55, 0.65 } or { 1, 1, 1 }, drag = 4 })
    end
end
EMIT['spawn'] = function(kind, x, y, opts)
    for i = 1, 18 do
        local a = rnd(0, math.pi * 2)
        local r = rnd(30, 60)
        add({ x = x + math.cos(a) * r, y = y + math.sin(a) * r, tx = x, ty = y, life = 0.5,
              size = 4, col = {1, 1, 1}, implode = true, sx = x + math.cos(a) * r, sy = y + math.sin(a) * r })
    end
end

EMIT['spike_land'] = function(kind, x, y, opts)
    -- Se clava: trozos del suelo saltando a los lados, chispas y un poco de polvo
    local pal = paletteAt(x, y, opts)
    for i = 1, math.random(10, 14) do
        local dir = (i % 2 == 0) and 1 or -1
        add({ x = x + dir * rnd(2, 12), y = y - rnd(0, 4), vx = dir * rnd(60, 260), vy = -rnd(120, 380),
              g = rnd(1100, 1500), life = rnd(0.6, 1.1), size = math.random(1, 2) * 3,
              col = pick(pal), phys = true, fadeLast = 0.3 })
    end
    for i = 1, 5 do
        local a = rnd(-math.pi * 0.9, -math.pi * 0.1)
        add({ x = x, y = y - 4, vx = math.cos(a) * rnd(160, 320), vy = math.sin(a) * rnd(160, 320),
              g = 600, life = rnd(0.2, 0.35), size = 5, col = {1, 1, 0.85}, star = true })
    end
    for i = 1, 6 do
        add({ x = x + rnd(-18, 18), y = y - rnd(0, 6), vx = rnd(-50, 50), vy = -rnd(10, 60), g = -20,
              life = rnd(0.5, 0.9), size = math.random(2, 3) * 3, col = dustOf(pal), drag = 2, dust = true })
    end
end

EMIT['boss_hit'] = function(kind, x, y, opts)
    -- Golpe al jefe: estallido de chispas blancas y rojas
    for i = 1, 14 do
        local ang = (i / 14) * math.pi * 2
        add({ x = x, y = y, vx = math.cos(ang) * rnd(160, 320), vy = math.sin(ang) * rnd(160, 320),
              life = rnd(0.25, 0.45), size = 6, drag = 5, star = (i % 2 == 0),
              col = (i % 3 == 0) and {1, 0.25, 0.25} or {1, 1, 1} })
    end
end

EMIT['boss_block'] = function(kind, x, y, opts)
    -- Un golpe que no le hace nada a un jefe: el escudo salta y se va, con esquirlas de acero
    add({ x = x, y = y - 26, vx = 0, vy = -70, drag = 3, life = 0.6, size = 0, col = {1, 1, 1}, fadeLast = 0.2,
          sprite = 'assets/images/bosses/common/shield.png', sw = 11, sh = 13, scale = 5 })
    for i = 1, 10 do
        local ang = -math.pi * i / 11
        add({ x = x, y = y, vx = math.cos(ang) * rnd(180, 320), vy = math.sin(ang) * rnd(140, 260), drag = 5,
              life = rnd(0.2, 0.4), size = 6, star = (i % 2 == 0), col = (i % 3 == 0) and {1, 1, 1} or {0.6, 0.68, 0.8} })
    end
end

EMIT['boss_blast'] = function(kind, x, y, opts)
    -- Explosión (secuencia de muerte de un jefe): bloques naranjas y humo
    for i = 1, 20 do
        local ang = rnd(0, math.pi * 2)
        add({ x = x, y = y, vx = math.cos(ang) * rnd(80, 340), vy = math.sin(ang) * rnd(80, 340) - 60,
              life = rnd(0.4, 0.8), size = math.random(2, 5) * 3, drag = 3,
              col = ({ {1, 0.9, 0.3}, {1, 0.55, 0.1}, {1, 0.25, 0.15} })[math.random(3)] })
    end
    for i = 1, 5 do
        add({ x = x + rnd(-12, 12), y = y + rnd(-12, 12), vx = rnd(-40, 40), vy = -rnd(20, 80), g = -30,
              life = rnd(0.5, 0.9), size = math.random(3, 5) * 3, col = {0.35, 0.35, 0.4}, drag = 2, dust = true })
    end
end

EMIT['shake_small'] = function(kind, x, y, opts)
    -- Temblor de pantalla (se nota menos cuanto más lejos, como el sonido)
    local k = (Sound and Sound.falloff) and Sound.falloff(x, y) or 1
    local pow = (kind == 'shake_big' and 16 or kind == 'shake_tick' and 5 or 7) * k
    if pow > shakePow * (shakeT / shakeDur) then
        shakePow, shakeDur = pow, (kind == 'shake_big') and 0.7 or (kind == 'shake_tick' and 0.15 or 0.3)
        shakeT = shakeDur
        -- (el mando tiembla con la pantalla, igual de lejos: src/core/Rumble.lua; los tics, no)
        if kind ~= 'shake_tick' then require('src/core/Rumble').play(pow / 16, math.min(0.35, shakeDur * 0.6)) end
    end
end
EMIT['shake_big'] = EMIT['shake_small']
EMIT['shake_tick'] = EMIT['shake_small']

EMIT['exhaust'] = function(kind, x, y, opts)
    -- Humo del motor de una nave: bocanada pálida que cae y se deshace
    add({ x = x + rnd(-6, 6), y = y, vx = rnd(-20, 20), vy = rnd(60, 140), life = rnd(0.25, 0.45),
          size = math.random(2, 3) * 3, col = {0.9, 0.9, 0.93}, drag = 3, dust = true })
end

EMIT['air_puff'] = function(kind, x, y, opts)
    -- Bocanada de aire (el pez globo que se desinfla): blanca, sale a un lado cualquiera y se deshace
    add({ x = x + rnd(-8, 8), y = y + rnd(-8, 8), vx = rnd(-110, 110), vy = rnd(-60, 110), life = rnd(0.35, 0.7),
          size = math.random(2, 4) * 4, col = {1, 1, 1}, drag = 3, dust = true })
end

EMIT['gas_puff'] = function(kind, x, y, opts)
    -- Una burbuja de gas del Pantano que revienta: gotas verdosas hacia todos lados
    local a = rnd(0, math.pi * 2)
    add({ x = x + math.cos(a) * 36, y = y + math.sin(a) * 36, vx = math.cos(a) * rnd(60, 150), vy = math.sin(a) * rnd(60, 150),
          g = 200, life = rnd(0.25, 0.5), size = math.random(2, 3) * 4, col = {0.72, 0.88, 0.42}, drag = 3 })
end

EMIT['mud_splash'] = function(kind, x, y, opts)
    -- Salpicón de lodo al caer dentro o al salir (Flappy)
    for _ = 1, 12 do
        add({ x = x + rnd(-34, 34), y = y, vx = rnd(-170, 170), vy = -rnd(120, 380), g = 1100, life = rnd(0.35, 0.65),
              size = math.random(2, 4) * 4, col = ({ {0.35, 0.27, 0.2}, {0.47, 0.37, 0.26} })[math.random(2)] })
    end
end

EMIT['sand_splash'] = function(kind, x, y, opts)
    -- Salpicón de arena: las arenas movedizas y una columna falsa que se deshace (Flappy, el Desierto)
    for _ = 1, 12 do
        add({ x = x + rnd(-34, 34), y = y, vx = rnd(-150, 150), vy = -rnd(90, 320), g = 1000, life = rnd(0.35, 0.65),
              size = math.random(1, 3) * 4, col = ({ {0.93, 0.78, 0.47}, {0.79, 0.58, 0.31} })[math.random(2)] })
    end
end

EMIT['resin_drops'] = function(kind, x, y, opts)
    -- Gotas de resina al despegarse (Flappy, la Taiga)
    for _ = 1, 9 do
        add({ x = x + rnd(-24, 24), y = y + rnd(-20, 20), vx = rnd(-160, 160), vy = -rnd(40, 220), g = 900, life = rnd(0.35, 0.6),
              size = math.random(1, 2) * 4, col = ({ {1.0, 0.72, 0.2}, {0.82, 0.45, 0.1} })[math.random(2)] })
    end
end

EMIT['log_chips'] = function(kind, x, y, opts)
    -- Astillas de un tronco que se parte (Flappy, la Taiga)
    for _ = 1, 12 do
        add({ x = x + rnd(-44, 44), y = y + rnd(-10, 10), vx = rnd(-220, 220), vy = -rnd(80, 320), g = 1100, life = rnd(0.35, 0.65),
              size = math.random(1, 3) * 4, col = ({ {0.86, 0.68, 0.42}, {0.52, 0.34, 0.2} })[math.random(2)] })
    end
end

EMIT['smoke'] = function(kind, x, y, opts)
    -- Humo negro de algo dañado
    add({ x = x + rnd(-10, 10), y = y, vx = rnd(-25, 25), vy = -rnd(40, 90), g = -20, life = rnd(0.6, 1.1),
          size = math.random(3, 5) * 3, col = {0.2, 0.2, 0.22}, drag = 1.5, dust = true })
end

EMIT['switch_hit'] = function(kind, x, y, opts)
    -- Bloque ON/OFF golpeado (x, y = esquina de la casilla): chispitas
    -- desde arriba y abajo del bloque y un aro blanco
    local T = TILE_PX
    for i = 1, 12 do
        local top = i % 2 == 0
        add({ x = x + rnd(6, T - 6), y = y + (top and 0 or T), vx = rnd(-160, 160),
              vy = top and -rnd(120, 320) or rnd(60, 200), g = 900, life = rnd(0.25, 0.45),
              size = math.random(1, 2) * 3, col = ({ {1, 1, 0.85}, {1, 0.9, 0.4} })[math.random(2)] })
    end
    for i = 1, 12 do
        local a = (i / 12) * math.pi * 2
        add({ x = x + T / 2 + math.cos(a) * 20, y = y + T / 2 + math.sin(a) * 20,
              vx = math.cos(a) * 180, vy = math.sin(a) * 180, life = 0.2, size = 4, col = {1, 1, 1}, drag = 6 })
    end
    Particles.signal(x, y)
end

-- (una fuente que no es un Activador: la placa de presión. x, y = la esquina de su casilla)
EMIT['signal'] = function(kind, x, y) Particles.signal(x, y) end

EMIT['puffer_pop'] = function(kind, x, y, opts)
    -- Pez globo que se hincha del todo: aro de burbujas que sale
    for i = 1, 14 do
        local a = (i / 14) * math.pi * 2
        add({ x = x + math.cos(a) * 26, y = y + math.sin(a) * 26, vx = math.cos(a) * rnd(90, 170),
              vy = math.sin(a) * rnd(90, 170) - 30, life = rnd(0.35, 0.6), size = math.random(1, 2) * 3,
              col = { 0.8, 0.95, 1 }, drag = 4 })
    end
end

EMIT['water_splash'] = function(kind, x, y, opts)
    -- Algo que salta del agua o cae en ella (la piraña): gotas que suben en abanico y caen
    for i = 1, 12 do
        local a = -math.pi / 2 + rnd(-0.9, 0.9)
        local sp = rnd(160, 380)
        add({ x = x + rnd(-14, 14), y = y, vx = math.cos(a) * sp, vy = math.sin(a) * sp, g = 1300,
              life = rnd(0.35, 0.6), size = math.random(1, 2) * 3, col = (i % 3 == 0) and { 1, 1, 1 } or { 0.62, 0.86, 0.96 } })
    end
end

EMIT['helmet_break'] = function(kind, x, y, opts)
    -- Casco de Gummy que se rompe: trozos negros y grises que saltan
    for i = 1, 9 do
        local dir = (i % 2 == 0) and 1 or -1
        add({ x = x + rnd(-20, 20), y = y + rnd(-6, 6), vx = dir * rnd(80, 280), vy = -rnd(200, 460),
              g = 1500, life = rnd(0.6, 1.0), size = math.random(2, 4) * 3,
              col = ({ {0.08, 0.08, 0.08}, {0.17, 0.17, 0.17}, {1, 1, 1} })[math.random(3)],
              spin = rnd(-12, 12), chunk = true, fadeLast = 0.3, phys = true, bounce = 0.4 })
    end
end

EMIT['sparks'] = function(kind, x, y, opts)
    -- Chispas metálicas (salen los pinchos de la nave, choques...)
    for i = 1, 10 do
        local ang = rnd(0, math.pi)
        add({ x = x + rnd(-40, 40), y = y, vx = math.cos(ang) * rnd(80, 260), vy = math.sin(ang) * rnd(40, 200),
              g = 900, life = rnd(0.2, 0.4), size = 3, col = ({ {1, 1, 0.8}, {1, 0.85, 0.3} })[math.random(2)] })
    end
end

EMIT['boss_big_blast'] = function(kind, x, y, opts)
    -- Explosión final de una nave: gran estallido, trozos y humo
    for i = 1, 40 do
        local ang = rnd(0, math.pi * 2)
        add({ x = x, y = y, vx = math.cos(ang) * rnd(120, 620), vy = math.sin(ang) * rnd(120, 620) - 120,
              g = 500, life = rnd(0.5, 1.1), size = math.random(2, 6) * 3, drag = 2,
              col = ({ {1, 1, 0.6}, {1, 0.8, 0.2}, {1, 0.45, 0.1}, {1, 0.2, 0.1} })[math.random(4)] })
    end
    for i = 1, 14 do
        local ang = rnd(0, math.pi * 2)
        add({ x = x, y = y, vx = math.cos(ang) * rnd(150, 450), vy = math.sin(ang) * rnd(150, 450) - 250,
              g = rnd(1200, 1600), life = rnd(1.0, 1.8), size = math.random(3, 6) * 2,
              col = ({ {0.25, 0.25, 0.28}, {0.5, 0.5, 0.52}, {0.9, 0.9, 0.92} })[math.random(3)],
              spin = rnd(-12, 12), chunk = true, fadeLast = 0.3, phys = true, bounce = 0.35 })
    end
    for i = 1, 16 do
        add({ x = x + rnd(-40, 40), y = y + rnd(-30, 30), vx = rnd(-60, 60), vy = -rnd(30, 120), g = -30,
              life = rnd(1.0, 1.8), size = math.random(4, 7) * 3, col = {0.3, 0.3, 0.34}, drag = 1.5, dust = true })
    end
end

EMIT['mortar_blast'] = function(kind, x, y, opts)
    -- Disparo del mortero: fogonazo hacia arriba y humo
    for i = 1, 10 do
        local ang = rnd(-math.pi * 0.85, -math.pi * 0.15)
        add({ x = x, y = y, vx = math.cos(ang) * rnd(80, 260), vy = math.sin(ang) * rnd(80, 260),
              g = 300, life = rnd(0.2, 0.4), size = math.random(1, 2) * 3, drag = 3,
              col = ({ {1, 0.9, 0.3}, {1, 0.5, 0.1} })[math.random(2)] })
    end
    for i = 1, 8 do
        add({ x = x + rnd(-10, 10), y = y - rnd(0, 8), vx = rnd(-40, 40), vy = -rnd(40, 120), g = -40,
              life = rnd(0.5, 1.0), size = math.random(3, 5) * 3, col = {0.3, 0.3, 0.32}, drag = 2, dust = true })
    end
end

EMIT['fire_puff'] = function(kind, x, y, opts)
    -- Fuego que se apaga: humo gris y alguna chispa
    for i = 1, 7 do
        add({ x = x + rnd(-8, 8), y = y + rnd(-6, 4), vx = rnd(-30, 30), vy = -rnd(30, 90), g = -30,
              life = rnd(0.4, 0.8), size = math.random(2, 4) * 3, col = {0.55, 0.55, 0.58}, drag = 2, dust = true })
    end
    for i = 1, 4 do
        add({ x = x, y = y, vx = rnd(-120, 120), vy = -rnd(60, 200), g = 700, life = rnd(0.2, 0.4),
              size = 3, col = {1, 0.6, 0.1} })
    end
end

EMIT['ember'] = function(kind, x, y, opts)
    -- Chispa que suelta la bola de fuego al volar
    add({ x = x + rnd(-6, 6), y = y + rnd(-6, 6), vx = rnd(-20, 20), vy = -rnd(10, 50), g = -60,
          life = rnd(0.25, 0.5), size = 3, col = ({ {1, 0.85, 0.2}, {1, 0.45, 0.05} })[math.random(2)] })
end

-- ── Mega Crabby (un cangrejo colosal: polvo y tierra a lo grande) ─────────
EMIT['mega_step'] = function(kind, x, y, opts)
    -- Pisada: polvo bajo y alguna piedrecita (del suelo que pisa)
    local pal = paletteAt(x, y, opts)
    for i = 1, 5 do
        add({ x = x + rnd(-14, 14), y = y - rnd(0, 4), vx = rnd(-130, 130), vy = -rnd(20, 70), g = -10,
              life = rnd(0.35, 0.6), size = math.random(3, 5) * 3, col = dustOf(pal), drag = 4, dust = true })
    end
    for i = 1, 3 do
        add({ x = x + rnd(-10, 10), y = y - 2, vx = rnd(-120, 120), vy = -rnd(120, 260), g = 1300,
              life = rnd(0.5, 0.8), size = 3, col = pick(pal), phys = true, fadeLast = 0.25 })
    end
end

EMIT['mega_trail'] = function(kind, x, y, opts)
    -- Estela de la embestida (opts.dir = hacia dónde va): polvo del suelo
    local dir = opts.dir or 1
    local dust = dustOf(paletteAt(x, y, opts))
    for i = 1, 2 do
        add({ x = x + rnd(-8, 8), y = y - rnd(0, 8), vx = -dir * rnd(40, 140), vy = -rnd(20, 70), g = -10,
              life = rnd(0.3, 0.55), size = math.random(2, 4) * 3, col = dust, drag = 3, dust = true })
    end
end

EMIT['mega_debris'] = function(kind, x, y, opts)
    -- Piedrecitas que suelta al trepar por paredes y techo (de lo que pisa).
    -- opts.nx, ny = normal de la superficie: nacen fuera del bloque,
    -- repartidas a lo largo de ella, y se despegan hacia fuera
    local pal = paletteAt(x, y, opts)
    local nx, ny = opts.nx or 0, opts.ny or -1
    for i = 1, 3 do
        local k, out = rnd(-16, 16), rnd(8, 14)
        add({ x = x + nx * out - ny * k, y = y + ny * out + nx * k,
              vx = nx * rnd(40, 120) + rnd(-40, 40), vy = ny * rnd(20, 80) + rnd(0, 60), g = 1200,
              life = rnd(0.9, 1.4), size = math.random(1, 2) * 3,
              col = pick(pal), phys = true, fadeLast = 0.3 })
    end
end

EMIT['crab_dig'] = function(kind, x, y, opts)
    -- Un Crabby se mete en el suelo (o sale): piedrecitas del bloque que tiene debajo,
    -- pequeñas, con física; salen hacia fuera de la superficie (opts.nx, ny)
    local nx, ny = opts.nx or 0, opts.ny or -1
    local pal = paletteAt(x, y, opts)
    for i = 1, (opts.n or 2) do
        local sp, side = rnd(90, 240), rnd(-1, 1)
        add({ x = x + rnd(-14, 14) * math.abs(ny) + nx * 2, y = y + rnd(-14, 14) * math.abs(nx) + ny * 2,
              vx = nx * sp + side * 120 * math.abs(ny) + rnd(-30, 30),
              vy = ny * sp + side * 120 * math.abs(nx) + rnd(-60, 0),
              g = 1300, life = rnd(0.5, 0.9), size = math.random(1, 2) * 2,
              col = pick(pal), phys = true, fadeLast = 0.25 })
    end
end

EMIT['mega_dirt'] = function(kind, x, y, opts)
    -- Forcejeando clavado: trozos del suelo que saltan del agujero
    local pal = paletteAt(x, y, opts)
    for i = 1, 4 do
        add({ x = x + rnd(-12, 12), y = y - 2, vx = rnd(-170, 170), vy = -rnd(160, 380), g = 1400,
              life = rnd(0.6, 1.0), size = math.random(1, 2) * 3,
              col = pick(pal), phys = true, fadeLast = 0.3 })
    end
end

EMIT['mega_slam'] = function(kind, x, y, opts)
    -- Se clava cayendo del techo: trozos del suelo, un muro de polvo y estrellas
    local pal = paletteAt(x, y, opts)
    for i = 1, math.random(16, 22) do
        local dir = (i % 2 == 0) and 1 or -1
        add({ x = x + dir * rnd(4, 30), y = y - rnd(2, 10), vx = dir * rnd(90, 480), vy = -rnd(260, 720),
              g = rnd(1300, 1700), life = rnd(1.4, 2.2), size = math.random(2, 5) * 3,
              col = pick(pal, rnd(0.85, 1.1)), spin = rnd(-12, 12), chunk = true, fadeLast = 0.3,
              phys = true, bounce = 0.3 })
    end
    for i = 1, 18 do
        local dir = (i % 2 == 0) and 1 or -1
        add({ x = x + dir * rnd(0, 40), y = y - rnd(0, 14), vx = dir * rnd(150, 520), vy = -rnd(20, 140), g = -15,
              life = rnd(0.6, 1.1), size = math.random(4, 7) * 3, col = dustOf(pal), drag = 3, dust = true })
    end
    for i = 1, 8 do
        local a = rnd(-math.pi * 0.95, -math.pi * 0.05)
        add({ x = x, y = y - 10, vx = math.cos(a) * rnd(200, 420), vy = math.sin(a) * rnd(200, 420),
              g = 600, life = rnd(0.35, 0.6), size = 7, col = {1, 0.95, 0.5}, star = true })
    end
end

EMIT['mega_land'] = function(kind, x, y, opts)
    -- Aterriza tras el salto: onda de polvo que barre el suelo a los lados
    local pal = paletteAt(x, y, opts)
    local dust = dustOf(pal)
    for i = 1, 28 do
        local dir = (i % 2 == 0) and 1 or -1
        add({ x = x + dir * rnd(0, 40), y = y - rnd(0, 8), vx = dir * rnd(260, 720), vy = -rnd(10, 90), g = -10,
              life = rnd(0.4, 0.8), size = math.random(3, 6) * 3, col = dust, drag = 4, dust = true })
    end
    for i = 1, 10 do
        add({ x = x + rnd(-40, 40), y = y - 3, vx = rnd(-260, 260), vy = -rnd(160, 380), g = 1300,
              life = rnd(0.7, 1.1), size = math.random(1, 2) * 3, col = pick(pal), phys = true, fadeLast = 0.3 })
    end
end

EMIT['mega_poof'] = function(kind, x, y, opts)
    -- Se desinfla: nube grande de humo claro y destellos
    for i = 1, 26 do
        local a = rnd(0, math.pi * 2)
        add({ x = x + math.cos(a) * rnd(0, 40), y = y + math.sin(a) * rnd(0, 30),
              vx = math.cos(a) * rnd(80, 300), vy = math.sin(a) * rnd(80, 300) - 40, g = -20,
              life = rnd(0.7, 1.2), size = math.random(4, 8) * 3,
              col = ({ {0.95, 0.95, 0.97}, {0.8, 0.8, 0.84}, {0.65, 0.65, 0.7} })[math.random(3)], drag = 3, dust = true })
    end
    for i = 1, 10 do
        local a = rnd(0, math.pi * 2)
        add({ x = x, y = y, vx = math.cos(a) * rnd(150, 340), vy = math.sin(a) * rnd(150, 340),
              g = 300, life = rnd(0.4, 0.7), size = 6, col = {1, 1, 0.8}, star = true })
    end
end

EMIT['mega_roar'] = function(kind, x, y, opts)
    -- Rugido: ondas de choque de píxeles que se abren (achatadas) y rayos
    -- en zigzag que saltan alrededor, parpadeando; unas gotas de espuma
    for ring = 1, 2 do
        add({ x = x, y = y, vx = 0, vy = 0, shock = true, r0 = 60 + ring * 10, r1 = 230 + ring * 90,
              ph1 = rnd(0, 6.3), ph2 = rnd(0, 6.3), wob = rnd(0.05, 0.09),
              life = 0.32 + ring * 0.1 + (ring - 1) * 0.08, delay = (ring - 1) * 0.08, size = (ring == 1) and 10 or 8,
              col = (ring == 1) and {1, 0.97, 0.8} or {1, 0.78, 0.35} })
    end
    local nb = math.random(5, 7)
    for i = 1, nb do
        local a = (i + rnd(-0.3, 0.3)) / nb * math.pi * 2
        -- Onda de choque en zigzag IRREGULAR: pocos tramos largos con
        -- quiebros bruscos y desiguales (a veces dos hacia el mismo lado),
        -- gruesa en la raíz y afilada en la punta; a veces una grieta
        -- lateral. (Antes: muchos zigzags pequeños iguales = parecían curvas)
        local ca, sa = math.cos(a), math.sin(a)
        local qx, qy = -sa, ca                               -- (perpendicular)
        local function P(r, lat) return x + ca * r + qx * lat, y + (sa * r + qy * lat) * 0.75 end
        local pts, r, lat = {}, rnd(78, 96), rnd(-4, 4)
        local ax, ay = P(r, lat)
        pts[1], pts[2] = ax, ay
        local side = (math.random() < 0.5) and 1 or -1
        for s = 1, math.random(3, 5) do
            r = r + rnd(22, 46)
            if math.random() < 0.75 then side = -side end
            lat = side * rnd(6, 30)
            local bx, by = P(r, lat)
            pts[#pts + 1], pts[#pts + 2] = bx, by
        end
        local forks
        if math.random() < 0.6 and #pts >= 6 then
            -- (grieta: sale de un quiebro intermedio, en ángulo, 1-2 tramos)
            local k = math.random(2, #pts / 2 - 1) * 2 - 1
            local fa = a + ((math.random() < 0.5) and -1 or 1) * rnd(0.5, 0.9)
            local fx, fy = pts[k], pts[k + 1]
            local f = { fx, fy }
            for _ = 1, math.random(1, 2) do
                local l = rnd(16, 30)
                fx, fy = fx + math.cos(fa) * l, fy + math.sin(fa) * l * 0.75
                fa = fa + rnd(-0.6, 0.6)
                f[#f + 1], f[#f + 2] = fx, fy
            end
            forks = { f }
        end
        local delay = rnd(0, 0.12)
        add({ x = x, y = y, vx = 0, vy = 0, bolt = pts, forks = forks, life = delay + rnd(0.16, 0.3), delay = delay,
              size = 6, col = ({ {0.96, 0.91, 0.8}, {0.85, 0.74, 0.57}, {0.9, 0.82, 0.68} })[math.random(3)],
              edge = {0.24, 0.16, 0.1, 0.85} })          -- (hueso / arena: nada de "eléctrico")
    end
    for i = 1, 6 do
        add({ x = x + rnd(-20, 20), y = y + rnd(-10, 10), vx = rnd(-200, 200), vy = -rnd(60, 240), g = 900,
              life = rnd(0.4, 0.7), size = 3, col = {0.85, 0.95, 1} })
    end
end

EMIT['ice_crack'] = function(kind, x, y, opts)
    -- Hielo fino que se agrieta: esquirlas pequeñas y un destello
    for i = 1, 8 do
        add({ x = x + rnd(-24, 24), y = y + rnd(-6, 6), vx = rnd(-120, 120), vy = -rnd(60, 220), g = 1100,
              life = rnd(0.35, 0.6), size = math.random(1, 2) * 2, chunk = true, spin = rnd(-12, 12), fadeLast = 0.3,
              col = ({ {0.9, 0.96, 1}, {0.7, 0.82, 1}, {1, 1, 1} })[math.random(3)] })
    end
    for i = 1, 3 do
        add({ x = x + rnd(-20, 20), y = y + rnd(-8, 8), vx = 0, vy = 0, life = rnd(0.15, 0.3), size = 8,
              star = true, col = {1, 1, 1} })
    end
end

EMIT['ice_break'] = function(kind, x, y, opts)
    -- Hielo fino que se rompe: trozos de hielo que caen y rebotan (físicos),
    -- polvo de escarcha y destellos
    for i = 1, 22 do
        add({ x = x + rnd(-30, 30), y = y + rnd(-10, 10), vx = rnd(-200, 200), vy = rnd(-320, 40), g = 1300,
              life = rnd(0.7, 1.2), size = math.random(2, 4) * 2, chunk = true, spin = rnd(-16, 16), fadeLast = 0.35,
              phys = true, col = ({ {0.9, 0.96, 1}, {0.68, 0.8, 1}, {0.55, 0.7, 0.98}, {1, 1, 1} })[math.random(4)] })
    end
    for i = 1, 10 do
        add({ x = x + rnd(-30, 30), y = y + rnd(-8, 8), vx = rnd(-40, 40), vy = rnd(-60, 10), g = -20,
              life = rnd(0.5, 0.9), size = math.random(2, 4) * 2, col = {0.92, 0.96, 1}, drag = 2, dust = true })
    end
    for i = 1, 5 do
        add({ x = x + rnd(-28, 28), y = y + rnd(-10, 10), vx = 0, vy = 0, life = rnd(0.2, 0.4), size = 10,
              star = true, col = {1, 1, 1} })
    end
end

EMIT['snow_puff'] = function(kind, x, y, opts)
    -- Nieve que salta (aterrizajes, bolas que se estampan): polvo blanco y grumos
    for i = 1, 10 do
        add({ x = x + rnd(-20, 20), y = y - rnd(0, 10), vx = rnd(-220, 220), vy = -rnd(60, 260), g = 700, drag = 3,
              life = rnd(0.35, 0.7), size = math.random(2, 4) * 2, dust = true,
              col = ({ {1, 1, 1}, {0.88, 0.92, 1}, {0.78, 0.84, 0.96} })[math.random(3)] })
    end
    for i = 1, 5 do
        add({ x = x + rnd(-14, 14), y = y - 4, vx = rnd(-240, 240), vy = -rnd(160, 380), g = 1400,
              life = rnd(0.5, 0.9), size = math.random(1, 2) * 3, chunk = true, phys = true, fadeLast = 0.3,
              col = ({ {0.96, 0.98, 1}, {0.82, 0.88, 0.98} })[math.random(2)] })
    end
end

EMIT['snow_trail'] = function(kind, x, y, opts)
    -- Rodando: polvo de nieve que levanta
    for i = 1, 2 do
        add({ x = x + rnd(-10, 10), y = y - rnd(0, 6), vx = rnd(-60, 60), vy = -rnd(30, 140), g = 500, drag = 2.5,
              life = rnd(0.3, 0.6), size = math.random(2, 3) * 2, dust = true,
              col = ({ {1, 1, 1}, {0.86, 0.9, 1} })[math.random(2)] })
    end
end

EMIT['snow_slam'] = function(kind, x, y, opts)
    -- El gran golpe de la Bola de Nieve: anillo, nube ancha y grumos
    add({ x = x, y = y - 10, vx = 0, vy = 0, shock = true, r0 = 30, r1 = 230, life = 0.4, size = 10,
          col = {0.95, 0.98, 1} })
    for i = 1, 26 do
        local dir = (i % 2 == 0) and 1 or -1
        add({ x = x + dir * rnd(10, 60), y = y - rnd(0, 14), vx = dir * rnd(160, 520), vy = -rnd(60, 300), g = 600,
              drag = 2.5, life = rnd(0.5, 1.0), size = math.random(2, 5) * 2, dust = true,
              col = ({ {1, 1, 1}, {0.88, 0.92, 1}, {0.76, 0.82, 0.96} })[math.random(3)] })
    end
    for i = 1, 12 do
        add({ x = x + rnd(-40, 40), y = y - 6, vx = rnd(-320, 320), vy = -rnd(200, 520), g = 1400,
              life = rnd(0.6, 1.1), size = math.random(2, 3) * 3, chunk = true, phys = true, fadeLast = 0.3,
              spin = rnd(-10, 10), col = ({ {0.96, 0.98, 1}, {0.8, 0.86, 0.98} })[math.random(2)] })
    end
end

EMIT['snow_crash'] = function(kind, x, y, opts)
    -- Choca rodando contra algo: nieve y esquirlas de hielo hacia atrás
    for i = 1, 14 do
        add({ x = x + rnd(-8, 8), y = y + rnd(-40, 40), vx = rnd(-300, 300), vy = -rnd(80, 360), g = 1100, drag = 1.5,
              life = rnd(0.4, 0.8), size = math.random(2, 4) * 2, chunk = (i % 3 == 0), phys = (i % 3 == 0), fadeLast = 0.3,
              dust = (i % 3 ~= 0), col = ({ {1, 1, 1}, {0.7, 0.85, 1}, {0.88, 0.92, 1} })[math.random(3)] })
    end
    for i = 1, 3 do
        add({ x = x + rnd(-10, 10), y = y + rnd(-30, 30), vx = 0, vy = 0, life = rnd(0.15, 0.3), size = 10,
              star = true, col = {1, 1, 1} })
    end
end

EMIT['snow_burst'] = function(kind, x, y, opts)
    -- La Bola de Nieve revienta: gran nube, grumos que se quedan en el suelo
    add({ x = x, y = y, vx = 0, vy = 0, shock = true, r0 = 40, r1 = 260, life = 0.45, size = 12,
          col = {1, 1, 1} })
    for i = 1, 40 do
        local a = rnd(0, math.pi * 2)
        local s = rnd(80, 520)
        add({ x = x + math.cos(a) * 30, y = y + math.sin(a) * 30, vx = math.cos(a) * s, vy = math.sin(a) * s - 120,
              g = 500, drag = 2, life = rnd(0.6, 1.3), size = math.random(3, 6) * 2, dust = true,
              col = ({ {1, 1, 1}, {0.9, 0.93, 1}, {0.78, 0.84, 0.96} })[math.random(3)] })
    end
    for i = 1, 24 do
        add({ x = x + rnd(-50, 50), y = y + rnd(-50, 40), vx = rnd(-420, 420), vy = -rnd(200, 640), g = 1400,
              life = rnd(1.2, 2.2), size = math.random(2, 4) * 3, chunk = true, phys = true, fadeLast = 0.4,
              spin = rnd(-10, 10), col = ({ {0.97, 0.98, 1}, {0.84, 0.89, 0.98}, {0.7, 0.78, 0.94} })[math.random(3)] })
    end
end

EMIT['snow_drip'] = function(kind, x, y, opts)
    -- Bola de Nieve empapada: gotas de agua que caen de ella
    add({ x = x + rnd(-4, 4), y = y, vx = rnd(-20, 20), vy = rnd(20, 80), g = 1200,
          life = rnd(0.35, 0.6), size = math.random(1, 2) * 2,
          col = ({ {0.55, 0.78, 1}, {0.75, 0.9, 1} })[math.random(2)] })
end

EMIT['snow_shed'] = function(kind, x, y, opts)
    -- Bola de Nieve encogiendo (cambio de fase): se le caen trozos de nieve
    for i = 1, 16 do
        local a = rnd(0, math.pi * 2)
        add({ x = x + math.cos(a) * rnd(30, 70), y = y + math.sin(a) * rnd(30, 70), vx = math.cos(a) * rnd(80, 300),
              vy = -rnd(120, 420), g = 1400, life = rnd(0.7, 1.3), size = math.random(2, 4) * 3, chunk = true,
              phys = true, fadeLast = 0.4, spin = rnd(-10, 10),
              col = ({ {0.97, 0.98, 1}, {0.84, 0.89, 0.98}, {0.72, 0.8, 0.95} })[math.random(3)] })
    end
    for i = 1, 10 do
        add({ x = x + rnd(-50, 50), y = y + rnd(-40, 40), vx = rnd(-80, 80), vy = -rnd(20, 120), g = 200, drag = 2,
              life = rnd(0.4, 0.8), size = math.random(2, 4) * 2, dust = true, col = {1, 1, 1} })
    end
end

EMIT['undertow_foam'] = function(kind, x, y, opts)
    -- Resaca: una raya de espuma que corre hacia donde arrastra el agua al bajar (opts.dir = px/s con signo)
    local d = (opts.dir or 1) >= 0 and 1 or -1
    local v = math.abs(opts.dir or 120) * 1.6 + rnd(40, 120)
    for i = 0, 2 do
        add({ x = x - d * i * 9, y = y + rnd(-1, 1), vx = d * v, vy = rnd(-6, 6), life = rnd(0.45, 0.8),
              size = 3, col = (i == 0) and { 1, 1, 1 } or { 0.82, 0.93, 1 }, fadeLast = 0.3 })
    end
end

EMIT['king_splat'] = function(kind, x, y, opts)
    -- Rey Gummy: panzazo / aterrizaje — goterones de gelatina hacia los lados + polvo del suelo
    local pal = paletteAt(x, y, opts)
    local jelly = { {1, 1, 1}, {0.95, 0.95, 0.97}, {0.77, 0.78, 0.84} }
    for i = 1, 22 do
        local dir = (i % 2 == 0) and 1 or -1
        add({ x = x + dir * rnd(10, 60), y = y - rnd(2, 20), vx = dir * rnd(160, 520), vy = -rnd(160, 560),
              g = 1500, life = rnd(0.6, 1.1), size = math.random(2, 4) * 3, col = jelly[math.random(3)],
              phys = true, bounce = 0.2, fadeLast = 0.35 })
    end
    local dust = dustOf(pal)
    for i = 1, 18 do
        local dir = (i % 2 == 0) and 1 or -1
        add({ x = x + dir * rnd(20, 70), y = y - rnd(0, 8), vx = dir * rnd(200, 520), vy = -rnd(30, 160),
              g = 500, life = rnd(0.4, 0.8), size = math.random(2, 4) * 3, col = dust, drag = 3, dust = true })
    end
end

EMIT['king_wave'] = function(kind, x, y, opts)
    -- Ola de gelatina corriendo: salpicaduras pequeñas detrás (opts.nx = hacia dónde va)
    local nx = (opts and opts.nx) or 1
    for i = 1, 2 do
        add({ x = x - nx * rnd(10, 20), y = y - rnd(4, 16), vx = -nx * rnd(20, 90), vy = -rnd(80, 220), g = 1300,
              life = rnd(0.3, 0.5), size = math.random(1, 2) * 3,
              col = ({ {1, 1, 1}, {0.85, 0.86, 0.9} })[math.random(2)], fadeLast = 0.2 })
    end
end

EMIT['king_sparkle'] = function(kind, x, y, opts)
    -- Destellos dorados (la corona, la fanfarria)
    for i = 1, 8 do
        local a = rnd(0, math.pi * 2)
        add({ x = x + math.cos(a) * rnd(4, 24), y = y + math.sin(a) * rnd(4, 18), vx = math.cos(a) * rnd(30, 120),
              vy = math.sin(a) * rnd(30, 120) - 40, drag = 2, life = rnd(0.35, 0.7), size = 6, star = (i % 2 == 0),
              col = ({ {1, 0.86, 0.3}, {1, 0.96, 0.7} })[math.random(2)] })
    end
end

EMIT['king_confetti'] = function(kind, x, y, opts)
    -- Revienta un trozo de gelatina / el rey: confeti de colores que cae girando + gotas de gelatina
    local cols = { {1, 0.35, 0.4}, {1, 0.82, 0.25}, {0.4, 0.85, 0.45}, {0.35, 0.65, 1}, {0.85, 0.45, 1}, {1, 1, 1} }
    local big = kind == 'king_confetti_big'
    local n = big and 70 or 30
    local sp = big and 1.5 or 1
    for i = 1, n do
        local a = rnd(-math.pi * 0.95, -math.pi * 0.05)
        local s = rnd(220, 640) * sp
        add({ x = x + rnd(-14, 14), y = y + rnd(-14, 14), vx = math.cos(a) * s, vy = math.sin(a) * s, g = 700,
              drag = 2.2, life = rnd(1.0, 2.0), size = math.random(2, 3) * 3, col = cols[math.random(#cols)],
              chunk = true, spin = rnd(-14, 14), fadeLast = 0.5 })
    end
    for i = 1, math.floor(n / 3) do
        local a = rnd(0, math.pi * 2)
        add({ x = x, y = y, vx = math.cos(a) * rnd(120, 420), vy = math.sin(a) * rnd(120, 420) - 150, g = 1400,
              life = rnd(0.5, 0.9), size = math.random(2, 3) * 3, col = {0.95, 0.95, 0.97}, phys = true,
              fadeLast = 0.3 })
    end
end
EMIT['king_confetti_big'] = EMIT['king_confetti']

EMIT['groove_tramp'] = function(kind, x, y, opts)
    -- EL TRAMPOLÍN DE EL GROOVE REVIENTA (le devolvieron la nota dorada): trozos del cojín amarillo y del muelle
    -- gris que salen por los aires y rebotan en el suelo, y chispas
    local cols = { {1, 0.82, 0.25}, {0.95, 0.65, 0.15}, {0.62, 0.62, 0.68}, {0.4, 0.4, 0.46} }
    for i = 1, 26 do
        local a = rnd(-math.pi * 0.95, -math.pi * 0.05)
        local s = rnd(260, 720)
        add({ x = x + rnd(-40, 40), y = y + rnd(-10, 10), vx = math.cos(a) * s, vy = math.sin(a) * s, g = 1500,
              life = rnd(0.9, 1.6), size = math.random(2, 4) * 4, col = cols[math.random(#cols)], chunk = true,
              spin = rnd(-16, 16), phys = true, bounce = 0.4, fadeLast = 0.4 })
    end
    for i = 1, 12 do
        local a = rnd(0, math.pi * 2)
        add({ x = x, y = y, vx = math.cos(a) * rnd(100, 300), vy = math.sin(a) * rnd(100, 300), drag = 3,
              life = rnd(0.3, 0.6), size = 6, star = true, col = {1, 0.96, 0.6} })
    end
end

EMIT['frost_breath'] = function(kind, x, y, opts)
    -- Aliento helado (cambio de fase): nube fría alrededor
    for i = 1, 24 do
        local a = rnd(0, math.pi * 2)
        local s = rnd(60, 260)
        add({ x = x, y = y, vx = math.cos(a) * s, vy = math.sin(a) * s * 0.5, g = -20, drag = 2,
              life = rnd(0.6, 1.1), size = math.random(2, 4) * 2, dust = true,
              col = ({ {0.9, 0.97, 1}, {0.7, 0.88, 1} })[math.random(2)] })
    end
end

-- (era un segundo `elseif kind == 'snow_burst'` que nunca se ejecutaba: el Alud sacaba la nube de la Bola de Nieve.
-- Desde 0.5.184 el Alud emite la suya: el usuario)
EMIT['avalanche_dust'] = function(kind, x, y, opts)
    -- El Alud: nube de polvo de nieve (al soltarse la cornisa y al chocar el frente abajo): se abre a los lados y cae
    for i = 1, 14 do
        local dir = (i % 2 == 0) and 1 or -1
        add({ x = x + rnd(-20, 20), y = y + rnd(-6, 6), vx = dir * rnd(40, 220), vy = -rnd(20, 160), g = 260, drag = 2.5,
              life = rnd(0.45, 0.9), size = math.random(2, 4) * 2, dust = true,
              col = ({ {1, 1, 1}, {0.88, 0.95, 1}, {0.72, 0.86, 0.98} })[math.random(3)] })
    end
end

EMIT['cryo_puff'] = function(kind, x, y, opts)
    -- Congelador cargando: bocanadas de escarcha por la boquilla (opts.nx, ny = hacia dónde mira)
    local nx, ny = (opts and opts.nx) or 1, (opts and opts.ny) or 0
    for i = 1, 2 do
        add({ x = x + rnd(-4, 4), y = y + rnd(-4, 4), vx = nx * rnd(20, 70) + rnd(-25, 25), vy = ny * rnd(20, 70) - rnd(10, 40),
              g = -30, drag = 2.5, life = rnd(0.35, 0.6), size = math.random(2, 3) * 2, dust = true,
              col = ({ {0.9, 0.97, 1}, {0.75, 0.9, 1} })[math.random(2)] })
    end
end

EMIT['cryo_mist'] = function(kind, x, y, opts)
    -- Bruma helada que suelta el chorro al pasar (cae y se deshace)
    add({ x = x + rnd(-6, 6), y = y + rnd(-6, 6), vx = rnd(-30, 30), vy = rnd(10, 60), g = 40, drag = 1.5,
          life = rnd(0.4, 0.8), size = math.random(2, 4) * 2, dust = true,
          col = ({ {0.92, 0.98, 1}, {0.7, 0.88, 1}, {1, 1, 1} })[math.random(3)] })
    if math.random() < 0.3 then
        add({ x = x + rnd(-8, 8), y = y + rnd(-8, 8), vx = 0, vy = 0, life = rnd(0.12, 0.25), size = 6,
              star = true, col = {1, 1, 1} })
    end
end

EMIT['cryo_blast'] = function(kind, x, y, opts)
    -- Disparo del congelador: nube de vapor helado en la boquilla
    local nx, ny = (opts and opts.nx) or 1, (opts and opts.ny) or 0
    for i = 1, 12 do
        local s = rnd(60, 260)
        add({ x = x, y = y, vx = nx * s + rnd(-80, 80), vy = ny * s + rnd(-80, 80), drag = 4, g = -20,
              life = rnd(0.35, 0.7), size = math.random(2, 4) * 2, dust = true,
              col = ({ {0.95, 0.99, 1}, {0.75, 0.9, 1} })[math.random(2)] })
    end
end

EMIT['ice_freeze'] = function(kind, x, y, opts)
    -- Algo queda congelado: esquirlas que se cierran hacia el centro, destellos
    for i = 1, 14 do
        local a = rnd(0, math.pi * 2)
        local r = rnd(40, 70)
        add({ x = x + math.cos(a) * r, y = y + math.sin(a) * r, vx = -math.cos(a) * r * 4, vy = -math.sin(a) * r * 4,
              life = 0.25, size = math.random(1, 2) * 2, fadeLast = 0.1,
              col = ({ {0.9, 0.97, 1}, {0.65, 0.85, 1}, {1, 1, 1} })[math.random(3)] })
    end
    for i = 1, 4 do
        add({ x = x + rnd(-30, 30), y = y + rnd(-30, 30), vx = 0, vy = 0, life = rnd(0.2, 0.45), size = 10,
              star = true, col = {1, 1, 1} })
    end
    for i = 1, 6 do
        add({ x = x + rnd(-30, 30), y = y + rnd(-20, 20), vx = rnd(-30, 30), vy = rnd(-40, 0), g = -10, drag = 2,
              life = rnd(0.4, 0.7), size = math.random(2, 3) * 2, dust = true, col = {0.9, 0.97, 1} })
    end
end

EMIT['ice_shatter'] = function(kind, x, y, opts)
    -- Se rompe el bloque de hielo de algo congelado: trozos que rebotan (físicos),
    -- escarcha y destellos
    for i = 1, 20 do
        add({ x = x + rnd(-30, 30), y = y + rnd(-34, 30), vx = rnd(-260, 260), vy = rnd(-420, -60), g = 1300,
              life = rnd(0.6, 1.1), size = math.random(2, 4) * 2, chunk = true, spin = rnd(-16, 16), fadeLast = 0.35,
              phys = true, col = ({ {0.9, 0.96, 1}, {0.68, 0.84, 1}, {0.55, 0.75, 1}, {1, 1, 1} })[math.random(4)] })
    end
    for i = 1, 10 do
        add({ x = x + rnd(-30, 30), y = y + rnd(-30, 30), vx = rnd(-60, 60), vy = rnd(-80, 0), g = -20, drag = 2,
              life = rnd(0.5, 0.9), size = math.random(2, 4) * 2, col = {0.92, 0.97, 1}, dust = true })
    end
    for i = 1, 5 do
        add({ x = x + rnd(-30, 30), y = y + rnd(-30, 30), vx = 0, vy = 0, life = rnd(0.2, 0.4), size = 10,
              star = true, col = {1, 1, 1} })
    end
end

EMIT['fuse_spark'] = function(kind, x, y, opts)
    -- Chispas de la mecha encendida (saltan hacia arriba y se apagan)
    for i = 1, 2 do
        add({ x = x, y = y, vx = rnd(-80, 80), vy = -rnd(60, 200), g = 500, life = rnd(0.15, 0.35),
              size = math.random(1, 2) * 2, col = ({ {1, 0.95, 0.6}, {1, 0.7, 0.2}, {1, 0.4, 0.1} })[math.random(3)] })
    end
end

EMIT['bomb_blast'] = function(kind, x, y, opts)
    -- Explosión de una bomba (el sprite lo dibuja la bomba): onda, cascotes
    -- ardientes, chispas y humo
    add({ x = x, y = y, vx = 0, vy = 0, shock = true, r0 = 20, r1 = 190, life = 0.35, size = 10,
          col = {1, 0.92, 0.7} })
    for i = 1, 26 do
        local a = rnd(0, math.pi * 2)
        local sp = rnd(200, 650)
        add({ x = x, y = y, vx = math.cos(a) * sp, vy = math.sin(a) * sp - 200, g = 1300,
              life = rnd(0.5, 1.0), size = math.random(1, 3) * 3, chunk = true, fadeLast = 0.3, spin = rnd(-16, 16),
              col = ({ {1, 0.85, 0.3}, {1, 0.5, 0.15}, {0.25, 0.2, 0.2}, {0.95, 0.95, 0.95} })[math.random(4)] })
    end
    for i = 1, 14 do
        local a = rnd(0, math.pi * 2)
        add({ x = x, y = y, vx = math.cos(a) * rnd(250, 600), vy = math.sin(a) * rnd(250, 600),
              g = 500, life = rnd(0.2, 0.45), size = 8, star = true, col = {1, 0.9, 0.5} })
    end
    for i = 1, 12 do
        add({ x = x + rnd(-30, 30), y = y + rnd(-30, 30), vx = rnd(-50, 50), vy = -rnd(30, 110), g = -40,
              life = rnd(0.8, 1.4), size = math.random(4, 6) * 3, col = {0.3, 0.28, 0.3}, drag = 2, dust = true })
    end
end

-- Pisado (0.6.65; antes un pisotón no soltaba nada): una bocanada baja a los dos lados, motas de SUS colores y unas
-- estrellitas. (x, y) = sus pies; pequeño: el aplastado sigue a la vista
EMIT['enemy_pop'] = function(kind, x, y, opts)
    local art = opts.look and DebrisArt.ofLook(opts.look)
    local pal = art and #art.pal > 0 and art.pal or FALLBACK
    for i = 1, 8 do
        local dir = (i % 2 == 0) and 1 or -1
        add({ x = x + dir * rnd(8, 22), y = y - rnd(2, 10), vx = dir * rnd(90, 230), vy = -rnd(10, 90),
              g = 200, life = rnd(0.28, 0.45), size = math.random(2, 3) * 3, col = dustOf(pal), drag = 4, dust = true })
    end
    for i = 1, 9 do
        local dir = (i % 2 == 0) and 1 or -1
        add({ x = x + dir * rnd(4, 20), y = y - rnd(6, 22), vx = dir * rnd(60, 260), vy = -rnd(160, 420), g = 1300,
              life = rnd(0.5, 0.9), size = math.random(1, 2) * 4, col = pick(pal, rnd(0.85, 1.1)), phys = true, fadeLast = 0.3 })
    end
    for i = 1, 5 do
        local a = -math.pi * (0.12 + 0.19 * (i - 1))
        add({ x = x + math.cos(a) * 14, y = y - 14, vx = math.cos(a) * rnd(180, 280), vy = math.sin(a) * rnd(160, 260),
              g = 500, life = rnd(0.25, 0.4), size = 8, star = true, col = { 1, 0.92, 0.55 } })
    end
end

EMIT['enemy_burst'] = function(kind, x, y, opts)
    -- ¡Revienta! (enemigo lanzado que cae en pinchos): destello, muchos
    -- pedazos SUYOS (opts.look; sin él, los del Crabby de siempre) que giran y lo atraviesan todo, humo y chispas
    local art = opts.look and DebrisArt.ofLook(opts.look)
    local pal = art and #art.pal > 0 and art.pal or { {0.9, 0.25, 0.2}, {1, 0.45, 0.3}, {0.95, 0.9, 0.85}, {0.25, 0.12, 0.1}, {0.8, 0.8, 0.82} }
    add({ x = x, y = y, vx = 0, vy = 0, shock = true, r0 = 10, r1 = 120, life = 0.3, size = 10,
          col = {1, 0.95, 0.85} })
    for i = 1, 34 do
        local a = rnd(0, math.pi * 2)
        local sp = rnd(220, 720)
        local p = { x = x + rnd(-10, 10), y = y + rnd(-10, 10), vx = math.cos(a) * sp, vy = math.sin(a) * sp - 260,
                    g = 1500, life = rnd(0.7, 1.2), size = math.random(2, 4) * 3, chunk = true, fadeLast = 0.3,
                    spin = rnd(-20, 20), col = pick(pal) }
        add(i % 2 == 0 and dress(p, art) or p)
    end
    for i = 1, 10 do
        add({ x = x + rnd(-16, 16), y = y + rnd(-16, 16), vx = rnd(-60, 60), vy = -rnd(40, 120), g = -30,
              life = rnd(0.5, 0.9), size = math.random(3, 5) * 3, col = {0.25, 0.23, 0.26}, drag = 2, dust = true })
    end
    for i = 1, 12 do
        local a = rnd(0, math.pi * 2)
        add({ x = x, y = y, vx = math.cos(a) * rnd(200, 500), vy = math.sin(a) * rnd(200, 500),
              g = 600, life = rnd(0.25, 0.5), size = 8, star = true, col = {1, 0.85, 0.4} })
    end
end

EMIT['crusher_burst'] = function(kind, x, y, opts)
    -- El Aplastador, roto el muro: destello, trozos de sus colores (dorado, rojo, marrón) y polvo
    add({ x = x, y = y, vx = 0, vy = 0, shock = true, r0 = 12, r1 = 130, life = 0.3, size = 10, col = {1, 0.95, 0.75} })
    for i = 1, 26 do
        local a = rnd(0, math.pi * 2)
        local sp = rnd(180, 620)
        add({ x = x + rnd(-24, 24), y = y + rnd(-24, 24), vx = math.cos(a) * sp, vy = math.sin(a) * sp - 240,
              g = 1500, life = rnd(0.6, 1.0), size = math.random(2, 4) * 4, chunk = true, fadeLast = 0.3, spin = rnd(-16, 16),
              col = ({ {0.94, 0.72, 0.26}, {1, 0.87, 0.48}, {0.87, 0.29, 0.23}, {0.46, 0.26, 0.16}, {0.2, 0.13, 0.17} })[math.random(5)] })
    end
    for i = 1, 12 do
        add({ x = x + rnd(-24, 24), y = y + rnd(-24, 24), vx = rnd(-70, 70), vy = -rnd(30, 110), g = -30,
              life = rnd(0.5, 0.9), size = math.random(3, 5) * 4, col = {0.62, 0.55, 0.48}, drag = 2, dust = true })
    end
end

EMIT['mirror_shards'] = function(kind, x, y, opts)
    -- El Espejo se rompe: trozos de cristal (blanco / celeste) en todas
    -- direcciones que giran y caen, y un destello
    for i = 1, 22 do
        local a = rnd(0, math.pi * 2)
        local sp = rnd(140, 420)
        add({ x = x + rnd(-14, 14), y = y + rnd(-30, 30), vx = math.cos(a) * sp, vy = math.sin(a) * sp - 120,
              g = 1100, life = rnd(0.45, 0.8), size = math.random(1, 3) * 3, chunk = true, fadeLast = 0.4,
              spin = rnd(-14, 14), col = ({ {0.95, 0.98, 1}, {0.7, 0.9, 1}, {0.55, 0.75, 0.95} })[math.random(3)] })
    end
    for i = 1, 6 do
        local a = rnd(0, math.pi * 2)
        add({ x = x, y = y, vx = math.cos(a) * rnd(60, 200), vy = math.sin(a) * rnd(60, 200),
              life = rnd(0.25, 0.45), size = 10, col = {1, 1, 1}, star = true, drag = 3 })
    end
end

EMIT['mirror_glint'] = function(kind, x, y, opts)
    -- Reaparece: brillos que se juntan hacia él
    for i = 1, 12 do
        local a = (i / 12) * math.pi * 2
        local r = rnd(60, 90)
        add({ x = x + math.cos(a) * r, y = y + math.sin(a) * r, vx = -math.cos(a) * r / 0.3,
              vy = -math.sin(a) * r / 0.3, life = 0.3, size = 8, star = true,
              col = ({ {1, 1, 1}, {0.7, 0.9, 1} })[math.random(2)] })
    end
end

EMIT['shake_roar'] = function(kind, x, y, opts)
    -- Temblor suave y largo (rugidos): se nota sin marear
    local k = (Sound and Sound.falloff) and Sound.falloff(x, y) or 1
    local pow = 4 * k
    if pow > shakePow * (shakeT / shakeDur) then
        shakePow, shakeDur = pow, 0.9
        shakeT = shakeDur
        require('src/core/Rumble').play(0.25 * k, 0.5)       -- (un rugido: vibración suave y larga)
    end
end

-- POLVO del jugador (0.5.188, solo dibujo): al aterrizar fuerte, una bocanada baja a los dos lados, del color del suelo;
-- al derrapar dando la vuelta, unas motas que se quedan atrás
EMIT['land_dust'] = function(kind, x, y, opts)
    local dust = dustOf(paletteAt(x, y, opts))
    for i = 1, 8 do
        local dir = (i % 2 == 0) and 1 or -1
        add({ x = x + dir * rnd(6, 16), y = y - rnd(0, 4), vx = dir * rnd(60, 170), vy = -rnd(20, 90),
              g = 300, life = rnd(0.25, 0.42), size = math.random(1, 2) * 3, col = dust, drag = 4, dust = true })
    end
end
-- (corriendo: una mota pequeña detrás de los pies, que se queda atrás y se desvanece — 0.5.190 —)
-- (más visible desde la primera prueba del usuario — «no lo noto» —: 2-3 motas más grandes, enteras, que se apagan solas)
EMIT['run_dust'] = function(kind, x, y, opts)
    local dust = dustOf(paletteAt(x, y, opts))
    for _ = 1, math.random(2, 3) do
        add({ x = x + rnd(-6, 6), y = y - rnd(0, 4), vx = rnd(-50, 50), vy = -rnd(40, 110), g = 260,
              life = rnd(0.3, 0.45), size = math.random(2, 3) * 3, col = dust, drag = 3, fadeLast = 0.6, alpha = 0.7 })
    end
end
EMIT['skid_dust'] = function(kind, x, y, opts)
    local dust = dustOf(paletteAt(x, y, opts))
    for _ = 1, 2 do
        add({ x = x + rnd(-6, 6), y = y - rnd(0, 4), vx = rnd(-40, 40), vy = -rnd(30, 90), g = 260,
              life = rnd(0.2, 0.35), size = 3, col = dust, drag = 3, dust = true })
    end
end

-- ── Lo que hace y le pasa al JUGADOR (0.6.65; antes solo se oía) ──
-- Saltar del suelo: dos bocanadas bajas, más pequeñas que al aterrizar (también lo que salta o sale del suelo)
EMIT['jump_dust'] = function(kind, x, y, opts)
    local dust = dustOf(paletteAt(x, y, opts))
    for i = 1, 6 do
        local dir = (i % 2 == 0) and 1 or -1
        add({ x = x + dir * rnd(4, 12), y = y - rnd(0, 4), vx = dir * rnd(50, 130), vy = -rnd(5, 45), g = 160,
              life = rnd(0.2, 0.34), size = math.random(1, 2) * 3, col = dust, drag = 4, dust = true })
    end
end
-- Saltar en el AIRE (el monstruo aletea por magia, sin alas): motas de luz que se quedan debajo y un soplo hacia abajo
EMIT['flap_puff'] = function(kind, x, y, opts)
    for i = 1, 5 do
        local dir = (i % 2 == 0) and 1 or -1
        add({ x = x + dir * rnd(4, 18), y = y + rnd(10, 20), vx = dir * rnd(30, 90), vy = rnd(60, 150), life = rnd(0.2, 0.32),
              size = math.random(2, 3) * 3, col = { 1, 1, 1 }, drag = 4, dust = true })
    end
    for i = 1, 4 do
        add({ x = x + rnd(-20, 20), y = y + rnd(8, 24), vx = rnd(-30, 30), vy = rnd(20, 70), life = rnd(0.3, 0.5),
              size = 8, star = true, col = (i % 2 == 0) and { 0.75, 0.9, 1 } or { 1, 0.95, 0.6 }, drag = 2 })
    end
end
-- Un golpe seco contra algo duro (la cabeza en el techo, un enemigo rodando en la pared): migas de ESO y estrellitas
EMIT['bump'] = function(kind, x, y, opts)
    local pal = paletteAt(x, y, opts)
    for i = 1, 6 do
        add({ x = x + rnd(-14, 14), y = y + rnd(-2, 6), vx = rnd(-120, 120), vy = rnd(-60, 60), g = 1100,
              life = rnd(0.4, 0.7), size = math.random(1, 2) * 3, col = pick(pal), phys = true, fadeLast = 0.3 })
    end
    for i = 1, 3 do
        local a = rnd(0, math.pi * 2)
        add({ x = x, y = y, vx = math.cos(a) * rnd(110, 200), vy = math.sin(a) * rnd(110, 200), life = rnd(0.16, 0.26),
              size = 8, star = true, col = { 1, 1, 0.85 }, drag = 3 })
    end
end
-- Recibir un golpe: una estrella que se abre y chispas rojas y blancas
EMIT['player_hit'] = function(kind, x, y, opts)
    add({ x = x, y = y, vx = 0, vy = 0, shock = true, r0 = 8, r1 = 56, life = 0.18, size = 7, col = { 1, 1, 1 } })
    for i = 1, 12 do
        local a = (i / 12) * math.pi * 2 + rnd(-0.2, 0.2)
        local v = rnd(170, 340)
        add({ x = x + math.cos(a) * 14, y = y + math.sin(a) * 14, vx = math.cos(a) * v, vy = math.sin(a) * v, g = 300,
              life = rnd(0.22, 0.4), size = (i % 3 == 0) and 16 or 8, star = i % 3 == 0, drag = 3,
              col = (i % 2 == 0) and { 1, 0.32, 0.26 } or { 1, 1, 1 } })
    end
end
-- Morir: onda, estrellas a todos lados y humo
EMIT['player_die'] = function(kind, x, y, opts)
    add({ x = x, y = y, vx = 0, vy = 0, shock = true, r0 = 12, r1 = 130, life = 0.35, size = 10, col = { 1, 1, 1 } })
    for i = 1, 16 do
        local a = (i / 16) * math.pi * 2
        local v = (i % 2 == 0) and 330 or 210
        add({ x = x, y = y, vx = math.cos(a) * v, vy = math.sin(a) * v, life = rnd(0.45, 0.65), size = (i % 2 == 0) and 20 or 12,
              star = true, col = (i % 2 == 0) and { 1, 0.9, 0.4 } or { 1, 0.4, 0.32 }, drag = 2 })
    end
    for i = 1, 8 do
        add({ x = x + rnd(-14, 14), y = y + rnd(-14, 14), vx = rnd(-70, 70), vy = -rnd(20, 90), g = -30, life = rnd(0.5, 0.8),
              size = math.random(3, 4) * 3, col = { 0.85, 0.85, 0.9 }, drag = 2, dust = true })
    end
end
-- El escudo se rompe: su burbuja estalla en esquirlas azules
EMIT['shield_pop'] = function(kind, x, y, opts)
    add({ x = x, y = y, vx = 0, vy = 0, shock = true, r0 = 30, r1 = 90, life = 0.25, size = 8, col = { 0.6, 0.9, 1 } })
    for i = 1, 16 do
        local a = (i / 16) * math.pi * 2
        add({ x = x + math.cos(a) * 34, y = y + math.sin(a) * 34, vx = math.cos(a) * rnd(120, 280), vy = math.sin(a) * rnd(120, 280) - 60,
              g = 900, life = rnd(0.4, 0.7), size = math.random(2, 3) * 3, chunk = i % 2 == 0, spin = rnd(-12, 12), fadeLast = 0.4,
              col = (i % 3 == 0) and { 1, 1, 1 } or { 0.5, 0.82, 1 } })
    end
end

EMIT['spike_pop'] = function(kind, x, y, opts)
    -- El Crabby arranca su pincho del suelo: trozos del suelo hacia arriba
    local pal = paletteAt(x, y, opts)
    for i = 1, 12 do
        add({ x = x + rnd(-10, 10), y = y, vx = rnd(-160, 160), vy = -rnd(200, 460), g = 1300,
              life = rnd(0.7, 1.1), size = math.random(1, 2) * 3,
              col = pick(pal), phys = true, fadeLast = 0.3 })
    end
end

local HeatHaze = require 'src/fx/HeatHaze'
function Particles.emit(kind, x, y, opts)
    -- (`opts.tile` = id de un tile → su material: `opts.def`; lo mandan las entidades — Entity.emitFx — y viaja online)
    if opts and opts.tile and not opts.def then opts = { tile = opts.tile, def = TileTypes.get(opts.tile) } end
    opts = opts or NO_OPTS                -- (solo lectura: ningún tipo escribe en opts)
    if NoiseMarks.is(kind) then return NoiseMarks.add(kind, x, y) end     -- (marcas de ruido: no son partículas)
    if HeatHaze.BURSTS[kind] then HeatHaze.burst(kind, x, y) end          -- (una explosión: el aire ondula un momento)
    local f = EMIT[kind]
    if f then f(kind, x, y, opts) end
end

-- Desplazamiento de cámara del temblor actual (sumar a camX/camY al dibujar)
function Particles.shakeOffset()
    if shakeT <= 0 then return 0, 0 end
    local S = package.loaded['src/core/Settings']
    if S and S.shake == false then return 0, 0 end          -- (ACCESIBILIDAD: sin temblor de pantalla)
    local k = shakePow * (shakeT / shakeDur)
    return math.floor((math.random() * 2 - 1) * k + 0.5), math.floor((math.random() * 2 - 1) * k + 0.5)
end

-- Un paso de una partícula física: gravedad (poca en el agua, donde además
-- frena y se hunde despacio), choque con paredes y techos (rebota), aterriza
-- en suelos y plataformas (rebota si viene rápida; si no, se queda y resbala
-- hasta pararse) y vuelve a caer si pierde el apoyo
local WATER_G, WATER_DRAG, WATER_SINK = 0.2, 5, 70
function Particles.physStep(p, dt)
    local r = (p.size or 3) / 2
    if p.inside == nil then
        -- (nacida dentro de un bloque: sin choques, como antes)
        p.inside = level:collisionAt(p.x, p.y) ~= nil
        if p.inside then p.phys = false; return end
    end
    -- (posada y parada: solo hay que ver, de vez en cuando, si le quitan el suelo; tras una explosión hay cientos así)
    if p.ground and p.vx < 2 and p.vx > -2 then
        p.restN = (p.restN or 0) + 1
        if p.restN % 8 ~= 0 then return end
    end
    local water = level:liquidAt(p.x, p.y) ~= nil
    local drag = (p.drag or 0) + (water and WATER_DRAG or 0)
    if drag > 0 then
        local k = math.max(0, 1 - drag * dt)
        p.vx, p.vy = p.vx * k, p.vy * k
    end
    if p.ground then
        -- En el suelo: resbala frenando; si ya no hay nada debajo, cae
        p.vx = p.vx * math.max(0, 1 - 9 * dt)
        if not level:landingCross(p.x, p.y + r - 1, p.y + r + 2) then p.ground = false end
    end
    if not p.ground then
        p.vy = p.vy + (p.g or 0) * (water and WATER_G or 1) * dt
        if water and p.vy > WATER_SINK then p.vy = WATER_SINK end
    end
    local spin = p.spin or 0
    -- X: una pared la hace rebotar
    local nx = p.x + p.vx * dt
    if level:collisionAt(nx + (p.vx > 0 and r or -r), p.y) then
        nx, p.vx, spin = p.x, -p.vx * 0.35, -spin * 0.5
    end
    p.x = nx
    -- Y
    if not p.ground then
        local ny = p.y + p.vy * dt
        if p.vy > 0 then
            local t, top = level:landingCross(p.x, p.y + r, ny + r)
            if t then
                ny = top - r
                if p.vy > 150 then
                    p.vy, p.vx, spin = -p.vy * (p.bounce or 0.35), p.vx * 0.7, spin * 0.6
                else
                    p.vy, p.ground, spin = 0, true, 0
                end
            end
        elseif p.vy < 0 and level:collisionAt(p.x, ny - r) then
            ny, p.vy = p.y, -p.vy * 0.25
        end
        p.y = ny
    end
    p.spin = spin
    p.ang = (p.ang or 0) + spin * dt
end

local FAR, seenX, seenY = 192, nil, nil          -- (la cámara del último dibujo)
function Particles.update(dt)
    if shakeT > 0 then shakeT = math.max(0, shakeT - dt) end
    -- (las que acaban se quitan compactando la lista en una pasada, en el mismo orden de dibujo)
    local n, j = #list, 0
    for i = 1, n do
        local p = list[i]
        p.t = p.t + dt
        if p.t < p.life then j = j + 1; list[j] = p end
    end
    for i = n, j + 1, -1 do list[i] = nil end
    cull = 0
    for i = 1, j do
        local p = list[i]
        if p.implode then
            local k = p.t / p.life
            p.x = p.sx + (p.tx - p.sx) * k
            p.y = p.sy + (p.ty - p.sy) * k
        elseif p.phys and level then
            -- (lejos de lo que se ve, no choca con nada: se queda donde está hasta que se le acabe el tiempo)
            if not seenX or (p.x > seenX - FAR and p.x < seenX + WINDOW_W + FAR and p.y > seenY - FAR and p.y < seenY + WINDOW_H + FAR) then
                Particles.physStep(p, dt)
            end
        else
            if p.drag then p.vx = p.vx * (1 - p.drag * dt); p.vy = p.vy * (1 - p.drag * dt) end
            p.vy = p.vy + (p.g or 0) * dt
            p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
            if p.spin then p.ang = (p.ang or 0) + p.spin * dt end
        end
    end
end

-- Onda de choque (elipse de trazos duros que se abre y adelgaza) y rayo
-- (zigzag que parpadea: borde oscuro + núcleo claro). Líneas 'rough' = sin
-- suavizado, bordes de píxel.
local function renderSpecial(p, camX, camY)
    local lt = p.t - (p.delay or 0)
    if lt < 0 then return end
    local k = lt / (p.life - (p.delay or 0))
    local c = p.col
    love.graphics.setLineStyle('rough')
    love.graphics.setLineJoin('none')
    if p.shock then
        local r = p.r0 + (p.r1 - p.r0) * (1 - (1 - k) ^ 2)
        local w = math.max(2, math.floor(p.size * (1 - k * 0.7)))
        local n = 40
        love.graphics.setLineWidth(w)
        love.graphics.setColor(c[1], c[2], c[3], 0.55 * (1 - k))
        local cx, cy = math.floor(p.x - camX), math.floor(p.y - camY)
        -- (deformada: ondulaciones suaves que se mueven mientras se abre)
        local function pt(a)
            local w = p.wob or 0
            local rr = r * (1 + w * math.sin(3 * a + (p.ph1 or 0) + lt * 9) + w * 0.6 * math.sin(5 * a + (p.ph2 or 0) - lt * 7))
            return math.floor(cx + math.cos(a) * rr), math.floor(cy + math.sin(a) * rr * 0.62)
        end
        for i = 0, n - 1 do
            if i % 5 ~= 4 then                                   -- (a trazos)
                local x0, y0 = pt(i / n * math.pi * 2)
                local x1, y1 = pt((i + 1) / n * math.pi * 2)
                love.graphics.line(x0, y0, x1, y1)
            end
        end
    elseif math.floor(lt * 30) % 3 ~= 2 then                     -- (parpadeo)
        -- Tramo a tramo, cada vez más fino (afilado en la punta): borde oscuro
        -- y núcleo claro
        local function jag(pts, w0)
            local n = #pts / 2 - 1
            for pass = 1, 2 do
                if pass == 1 then love.graphics.setColor(p.edge or {0.3, 0.15, 0.05, 0.85})
                else love.graphics.setColor(c[1], c[2], c[3], 1) end
                for i = 1, n do
                    local w = math.max(1, math.floor(w0 * (1 - 0.65 * (i - 1) / n) + 0.5))
                    love.graphics.setLineWidth(pass == 1 and w + 3 or w)
                    love.graphics.line(math.floor(pts[2 * i - 1] - camX), math.floor(pts[2 * i] - camY),
                                       math.floor(pts[2 * i + 1] - camX), math.floor(pts[2 * i + 2] - camY))
                end
            end
        end
        if #p.bolt >= 4 then jag(p.bolt, p.size) end
        for _, f in ipairs(p.forks or {}) do jag(f, math.max(2, p.size - 3)) end
    end
    love.graphics.setLineWidth(1)
    love.graphics.setLineStyle('smooth')
    love.graphics.setLineJoin('miter')
end

-- (una partícula con dibujo: `sprite` = la imagen; `sw`, `sh` = su primer cuadro; `scale`)
local sprites = {}
local function renderSprite(p, x, y)
    local sp = sprites[p.sprite]
    if not sp then
        local im = love.graphics.newImage(p.sprite)
        im:setFilter('nearest', 'nearest')
        sp = { im, love.graphics.newQuad(0, 0, p.sw, p.sh, im:getDimensions()) }
        sprites[p.sprite] = sp
    end
    love.graphics.draw(sp[1], sp[2], math.floor(x - p.sw * p.scale / 2), math.floor(y - p.sh * p.scale / 2), 0, p.scale, p.scale)
end

local function renderOne(p, camX, camY)
    local a = 1 - p.t / p.life
    local c = p.col
    local x, y = math.floor(p.x - camX), math.floor(p.y - camY)
    local s = p.size
    if p.chunk then
        -- Los trozos se ven enteros y se desvanecen solo al final
        local f = p.fadeLast or 0
        a = (f > 0) and math.min(1, (1 - p.t / p.life) / f) or 1
    elseif p.dust then
        a = a * 0.55
    elseif p.fadeLast then
        a = math.min(1, (1 - p.t / p.life) / p.fadeLast)
    end
    love.graphics.setColor(c[1], c[2], c[3], a * (p.alpha or 1))      -- (`alpha`: una partícula más transparente)
    if p.sprite then renderSprite(p, x, y)
    elseif p.star then
        local w = (s >= 12) and 4 or 2                 -- (las grandes, brazos de un píxel de arte entero)
        love.graphics.rectangle('fill', x - s / 2, y - w / 2, s, w)
        love.graphics.rectangle('fill', x - w / 2, y - s / 2, w, s)
    elseif p.chunk then
        love.graphics.push()
        love.graphics.translate(x, y)
        love.graphics.rotate(p.ang or 0)
        if p.quad then                     -- (un pedazo del dibujo de lo que se rompió: DebrisArt)
            love.graphics.draw(p.img, p.quad, 0, 0, 0, p.scale, p.scale, p.qw / 2, p.qh / 2)
        else
            love.graphics.rectangle('fill', -s / 2, -s / 2, s, s)
            love.graphics.setColor(0, 0, 0, 0.35)
            love.graphics.rectangle('line', -s / 2, -s / 2, s, s)
        end
        love.graphics.pop()
    else
        love.graphics.rectangle('fill', x - s / 2, y - s / 2, s, s)
    end
end

-- LAS LISAS (un cuadrado o una estrella: casi todas) van seguidas en un solo lote, en su orden (sin JIT, cada
-- rectángulo suelto cuesta como cinco del lote), y las que no se ven, ni se apuntan. Con pocas no compensa.
local BATCH_MIN = 12
local batch
local function plain(p) return not (p.sprite or (p.chunk and p.quad) or p.shock or p.bolt) end
-- un TROZO liso, girado: su cuadrado y su filo de 1 px (cuatro tiras alrededor del borde)
local function addChunk(p, x, y, s)
    local f, c, r = p.fadeLast or 0, p.col, p.ang or 0
    local a = ((f > 0) and math.min(1, (1 - p.t / p.life) / f) or 1) * (p.alpha or 1)
    batch:color(c[1], c[2], c[3], a)
    batch:add(x, y, r, s, s, 0.5, 0.5)
    batch:color(0, 0, 0, 0.35)
    local o = 0.5 + s / 2                              -- (origen, en la imagen de 1 px, de la tira de arriba y la de la izquierda)
    batch:add(x, y, r, s + 1, 1, 0.5, o)
    batch:add(x, y, r, s + 1, 1, 0.5, 1 - o)
    batch:add(x, y, r, 1, s - 1, o, 0.5)
    batch:add(x, y, r, 1, s - 1, 1 - o, 0.5)
end
function Particles.warm() batch = batch or require('src/fx/RectBatch').new(nil, 512) end      -- (al cargar: LevelWarm)
function Particles.render(camX, camY)
    seenX, seenY = camX, camY
    local n = #list
    if n < BATCH_MIN then
        for i = 1, n do
            local p = list[i]
            if p.shock or p.bolt then renderSpecial(p, camX, camY) else renderOne(p, camX, camY) end
        end
        love.graphics.setColor(1, 1, 1, 1)
        return
    end
    Particles.warm()
    local floor, W, H = math.floor, WINDOW_W, WINDOW_H
    local open = false
    for i = 1, n do
        local p = list[i]
        if plain(p) then
            local s = p.size
            local x, y = floor(p.x - camX), floor(p.y - camY)
            if x + s > 0 and x - s < W and y + s > 0 and y - s < H then
                if not open then batch:begin(); open = true end
                if p.chunk then addChunk(p, x, y, s) else
                local c, a = p.col, 1 - p.t / p.life
                if p.dust then a = a * 0.55
                elseif p.fadeLast then a = math.min(1, a / p.fadeLast) end
                batch:color(c[1], c[2], c[3], a * (p.alpha or 1))
                if p.star then
                    local w = (s >= 12) and 4 or 2
                    batch:rect(x - s / 2, y - w / 2, s, w)
                    batch:rect(x - w / 2, y - s / 2, w, s)
                else batch:rect(x - s / 2, y - s / 2, s, s) end
                end
            end
        else
            if open then batch:draw(); open = false end
            if p.shock or p.bolt then renderSpecial(p, camX, camY) else renderOne(p, camX, camY) end
        end
    end
    if open then batch:draw() end
    love.graphics.setColor(1, 1, 1, 1)
end

-- ¿Existe ese efecto? (un nombre mal escrito no hace nada y no avisa: lo mira el arnés break_fx)
function Particles.has(kind) return EMIT[kind] ~= nil or NoiseMarks.is(kind) or HeatHaze.BURSTS[kind] ~= nil end
function Particles.clear() list = {}; shakeT = 0; seenX = nil end
function Particles.debugList() return list end      -- (pruebas: tools/tests/subtiles)

return Particles
