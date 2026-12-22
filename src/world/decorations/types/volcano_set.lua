-- Decoraciones de la ISLA VOLCÁNICA (sprites: assets/images/world/decorations/volcano/, generados por
-- tools/art/world/make_biome_art.py). No chocan ni hacen daño.
--   celda:    Árbol calcinado (suelta alguna brasa), Columnas de basalto, Cascada de lava (cuelga del techo,
--             fluye, alumbra y gotea brasas)
--   subcelda: Matorral seco, Piedras de basalto, Montón de ceniza, Respiradero (humo y brasas, alumbra),
--             Obsidiana ardiente (brilla), Aguas termales (corro de piedras que suelta VAPOR: para charcas)
--   de tools/art/world/make_big_trees.py: Árbol muerto (6 casillas; sus grietas brillan y sueltan brasas),
--             Tocón calcinado (humea), Esquirlas de obsidiana, Matorral quemado
local DecoFx = require 'src/world/decorations/DecoFx'

local DIR = 'assets/images/world/decorations/volcano/'
-- (sus animaciones, por nombre: assets/anim/world/decorations/volcano.json)
local function A(n) return DecoFx.anim('world/decorations/volcano', n) end
local CAT = 'Volcán'
local FORE_FIRE = 'assets/images/world/decorations/volcano/fore_fire-Sheet.png'
local foreStrip
local function foreFire()
    if foreStrip == nil then
        local ok, st = pcall(require('src/fx/SpriteStrip').load, FORE_FIRE, 48)
        foreStrip = ok and st or false
    end
    return foreStrip or nil
end
local FIRE = { 1, 0.5, 0.18 }


local function base(def)
    def.category = CAT
    def.update = def.update or function(d, dt) DecoFx.update(d, dt) end
    return def
end

local function static(name, label, placement, file, extra)
    local def = base { name = name, label = label, placement = placement,
        editor = { previewScale = placement == 'sub' and 1.5 or 0.8 },
        draw = function(d, sx, sy) DecoFx.sheet(d, sx, sy, A(file)) end }
    for k, v in pairs(extra or {}) do def[k] = v end
    return def
end

local function ember(d, x, y, up)
    DecoFx.emit(d, { x = x + (math.random() - 0.5) * 10, y = y, vx = (math.random() - 0.5) * 20, vy = -(up or 50) - math.random() * 40,
                     drag = 0.6, life = 0.8 + math.random() * 0.7, sheet = DecoFx.fx('ember'), variant = true,
                     scale = 3, fade = 0.4, wob = 5, add = true })
end
local function puff(d, x, y, col, size)
    DecoFx.emit(d, { x = x + (math.random() - 0.5) * 6, y = y, vx = (math.random() - 0.5) * 10, vy = -26 - math.random() * 16,
                     drag = 0.3, life = 1.8 + math.random() * 0.8, sheet = DecoFx.fx('smoke'),
                     scale = size or 4, fade = 1.0, fadeIn = 0.3, wob = 8, color = col, alpha = 0.55 })
end

-- LA CASCADA DE LAVA cae hasta lo que haya debajo (0.5.315; antes medía siempre una casilla y, puesta en alto, se quedaba a
-- medias flotando): px desde el techo de su casilla hasta el primer bloque, plataforma, lava o agua. nil = sin nivel
local FALL_MAX = 48                                  -- casillas
local FALL_BODY, FALL_N, FALL_FOOT = 4, 10, 3        -- (filas de arte: el tramo que se repite y las del charco del final)
local function fallLength(d)
    local lv = d.level
    if not (lv and lv.getDefAt) then return nil end
    if d._fallT and d.animT - d._fallT < 0.25 and d.animT >= d._fallT then return d._fallLen end   -- (los bloques se rompen)
    local top = d.y - TILE_PX
    local n, wet = 0, false
    for k = 0, FALL_MAX - 1 do
        local y = top + k * TILE_PX
        if y >= lv.heightPx then break end
        local t = lv:getDefAt(d.x, y + TILE_PX / 2)
        wet = t.lava == true or lv:liquidAt(d.x, y + TILE_PX / 2) ~= nil
        if wet or (k > 0 and (t.collision ~= 'none' or lv:getDefAt(d.x, y + 2).collision ~= 'none')) then break end
        n = k + 1
    end
    d._fallT, d._fallLen, d._fallWet = d.animT, math.max(1, n) * TILE_PX, wet
    return d._fallLen
end
local fallQuad
local function fallBand(d, s, f, x, y, r0, n)       -- (filas de arte [r0, r0 + n) del cuadro f)
    local r = s.recs and s.recs[f]
    local img = s.images and s.images[f] or s.image
    local iw, ih = img:getDimensions()
    local fx, fy = r and r.x or (f - 1) * s.w, r and r.y or 0
    if fallQuad then fallQuad:setViewport(fx, fy + r0, s.w, n, iw, ih) else fallQuad = love.graphics.newQuad(fx, fy + r0, s.w, n, iw, ih) end
    local S = DecoFx.SCALE
    love.graphics.draw(img, fallQuad, math.floor(x + (d.flip < 0 and s.w * S or 0)), math.floor(y), 0, S * d.flip, S)
end

return {
    base {
        name = 'charred_tree', label = 'Árbol calcinado', placement = 'cell', layer = 'back',
        editor = { previewScale = 0.6 },
        update = function(d, dt)
            if DecoFx.every(d, 'ember', dt, 1.5, 4) then ember(d, (math.random() - 0.5) * 30, -70, 20) end
            DecoFx.update(d, dt)
        end,
        draw = function(d, sx, sy)
            DecoFx.seen(d)
            DecoFx.sheet(d, sx, sy, A('charred_tree'))
            DecoFx.draw(d, sx, sy)
        end,
    },
    base {
        name = 'dead_tree', plane = 'bg', label = 'Árbol muerto', placement = 'cell', layer = 'back', cullMargin = 8,
        light = { r = 110, color = FIRE, a = 0.14, dy = -90, pulse = 1.3 },
        editor = { previewScale = 0.15 },
        update = function(d, dt)
            -- (grietas del tronco: de 50 a 150 px sobre el suelo)
            if DecoFx.every(d, 'ember', dt, 0.8, 2.2) then ember(d, (math.random() - 0.5) * 30, -50 - math.random() * 100, 25) end
            DecoFx.update(d, dt)
        end,
        draw = function(d, sx, sy)
            DecoFx.seen(d)
            DecoFx.glow(sx, sy - 100, 44, FIRE, 0.12 + 0.05 * math.sin(d.animT * 1.3 + d.phase * 6))
            DecoFx.sheet(d, sx, sy, A('dead_tree'))
            DecoFx.draw(d, sx, sy)
        end,
    },
    base {
        name = 'charred_stump', label = 'Tocón calcinado', placement = 'cell', layer = 'back',
        editor = { previewScale = 0.68 },
        update = function(d, dt)
            if DecoFx.every(d, 'smoke', dt, 1.2, 3) then puff(d, (math.random() - 0.5) * 20, -50, { 0.4, 0.38, 0.4 }, 3) end
            if DecoFx.every(d, 'ember', dt, 2, 5) then ember(d, 0, -48, 20) end
            DecoFx.update(d, dt)
        end,
        draw = function(d, sx, sy)
            DecoFx.seen(d)
            DecoFx.sheet(d, sx, sy, A('charred_stump'))
            DecoFx.draw(d, sx, sy)
        end,
    },
    static('obsidian_shards', 'Esquirlas de obsidiana', 'cell', 'obsidian_shards.png', { layer = 'back', editor = { previewScale = 0.75 } }),
    static('burnt_shrub', 'Matorral quemado', 'cell', 'burnt_shrub.png', { layer = 'back', editor = { previewScale = 0.62 } }),
    static('basalt_rock', 'Columnas de basalto', 'cell', 'basalt_rock.png', { layer = 'back' }),
    static('dead_bush', 'Matorral seco', 'sub', 'dead_bush.png'),
    static('basalt_pebbles', 'Piedras de basalto', 'sub', 'basalt_pebbles.png'),
    static('ash_pile', 'Montón de ceniza', 'sub', 'ash_pile.png'),
    base {
        name = 'lava_vent', label = 'Respiradero', placement = 'sub',
        light = { r = 90, color = FIRE, a = 0.2, dy = -10, pulse = 3 },
        heat = { r = 60, a = 0.6, dy = -36 },
        editor = { previewScale = 1.5 },
        update = function(d, dt)
            if DecoFx.every(d, 'smoke', dt, 0.35, 0.8) then puff(d, 0, -18, { 0.45, 0.42, 0.44 }) end
            if DecoFx.every(d, 'ember', dt, 0.6, 1.6) then ember(d, 0, -14) end
            DecoFx.update(d, dt)
        end,
        draw = function(d, sx, sy)
            DecoFx.seen(d)
            DecoFx.glow(sx, sy - 12, 22, FIRE, 0.18 + 0.06 * math.sin(d.animT * 3))
            DecoFx.sheet(d, sx, sy, A('lava_vent'))
            DecoFx.draw(d, sx, sy)
        end,
    },
    base {
        name = 'glow_rock', label = 'Obsidiana ardiente', placement = 'sub',
        light = { r = 70, color = FIRE, a = 0.16, dy = -12, pulse = 1.4 },
        editor = { previewScale = 1.5 },
        draw = function(d, sx, sy)
            DecoFx.glow(sx, sy - 12, 18, FIRE, 0.14 + 0.06 * math.sin(d.animT * 1.4 + d.phase * 6))
            DecoFx.sheet(d, sx, sy, A('glow_rock'))
        end,
    },
    base {
        name = 'lava_fall', label = 'Cascada de lava', placement = 'cell', hang = true,
        cullMargin = FALL_MAX,
        description = 'Cuelga del techo de su casilla: lava que cae hasta lo que haya debajo, alumbra y suelta brasas (solo se ve: no hace daño).',
        light = { r = 140, color = FIRE, a = 0.26, dy = 34, pulse = 2.5 },
        heat = { r = 56, a = 0.45, dy = -40, len = function(d) return (d._fallLen or TILE_PX) - 20 end },
        editor = { previewScale = 0.8 },
        update = function(d, dt)
            if DecoFx.every(d, 'ember', dt, 0.4, 1.0) then ember(d, 0, (d._fallLen or TILE_PX) - TILE_PX - 8, 30) end
            DecoFx.update(d, dt)
        end,
        draw = function(d, sx, sy)
            DecoFx.seen(d)
            local s = A('lava_fall')
            DecoFx.glow(sx, sy - TILE_PX / 2, 40, FIRE, 0.22)
            local len = fallLength(d)
            if s and len and len > TILE_PX then
                local S = DecoFx.SCALE
                local x, top, f = sx - s.w * S / 2, sy - TILE_PX, DecoFx.stepOf(d, s)
                local y, foot = top + (FALL_BODY + FALL_N) * S, d._fallWet and 0 or FALL_FOOT
                local stop = top + len - foot * S + (d._fallWet and 0 or S)      -- (la última fila del cuadro es transparente)
                love.graphics.setColor(1, 1, 1, 1)
                fallBand(d, s, f, x, top, 0, FALL_BODY + FALL_N)                 -- el caño y el primer tramo
                while y < stop do                                                -- el chorro, hasta abajo
                    local n = math.min(FALL_N, math.ceil((stop - y) / S))
                    fallBand(d, s, f, x, y, FALL_BODY, n)
                    y = y + n * S
                end
                if foot > 0 then fallBand(d, s, f, x, stop, s.h - FALL_FOOT, FALL_FOOT) end
                DecoFx.glow(sx, top + len - 12, 34, FIRE, 0.2)
            else
                DecoFx.sheet(d, sx, sy, s, nil, { hang = true })
            end
            DecoFx.draw(d, sx, sy)
        end,
    },
    -- EL FUEGO EN PRIMER PLANO (tools/art/world/make_fore_fire.py; la arena de cristal de la fase 2 del Espejo): llamas
    -- sobre escombro en la capa Delante, abajo del todo, para que la pelea se vea detrás del fuego. Varias seguidas, cada
    -- 3 casillas, casan sin corte (van a la par: todas con el mismo reloj). Calor (HeatHaze), brillo y brasas que suben
    -- por delante de todo. Flota: no se apoya en nada
    base {
        name = 'fore_fire', label = 'Fuego en primer plano', placement = 'cell', layer = 'front', floats = true,
        cullMargin = 3,
        description = 'Llamas sobre escombro, en la capa Delante: ponlas cada 3 casillas en una fila (casan sin corte). Solo se ven: no hacen daño.',
        light = { r = 160, color = FIRE, a = 0.22, dy = -60, pulse = 2 },
        heat = { r = 72, a = 0.85, dy = -96 },
        editor = { previewScale = 0.5 },
        loadAssets = function() foreFire() end,
        update = function(d, dt)
            if DecoFx.every(d, 'ember', dt, 0.12, 0.35) then
                DecoFx.emit(d, { x = (math.random() - 0.5) * 180, y = -70, vx = (math.random() - 0.5) * 40, vy = -90 - math.random() * 110,
                                 drag = 0.25, life = 1.4 + math.random() * 1.2, sheet = DecoFx.fx('ember'), variant = true,
                                 scale = 4, fade = 0.5, wob = 10, add = true })
            end
            DecoFx.update(d, dt)
        end,
        draw = function(d, sx, sy)
            DecoFx.seen(d)
            local s = foreFire()
            DecoFx.glow(sx, sy - 70, 110, FIRE, 0.2 + 0.05 * math.sin(d.animT * 2.3))
            if s then DecoFx.sheet(d, sx, sy, s, math.floor(love.timer.getTime() * 10) % s.count + 1) end
            DecoFx.draw(d, sx, sy)
        end,
    },
    base {
        name = 'steam_stones', label = 'Aguas termales (vapor)', placement = 'sub',
        description = 'Corro de piedras que suelta vapor: junto a una charca, la vuelve "aguas termales" (solo se ve).',
        editor = { previewScale = 1.5 },
        update = function(d, dt)
            if DecoFx.every(d, 'steam', dt, 0.3, 0.7) then puff(d, (math.random() - 0.5) * 24, -8, { 0.95, 0.95, 1 }, 5) end
            DecoFx.update(d, dt)
        end,
        draw = function(d, sx, sy)
            DecoFx.seen(d)
            DecoFx.sheet(d, sx, sy, A('steam_stones'))
            DecoFx.draw(d, sx, sy)
        end,
    },
}
