-- src/world/level/LevelWarm.lua
-- PREPARAR UN NIVEL AL CARGARLO (0.6.91): casi todo el arte se cargaba la PRIMERA VEZ que salía en pantalla — el cielo de la
-- zona siguiente, un bloque nuevo, una puerta, los trozos de lo que se rompe —. En el PC es medio milisegundo; en la
-- Switch 1 eran tirones de 20 a 180 ms en plena partida (docs/testing/performance.md § Hitches). Aquí se hace antes de
-- empezar, con la pantalla de carga delante. Es general: ni un nivel ni un tipo tienen que decir nada.
--   LevelWarm.run(level, ents)     (un jugador: src/ui/LoadingScreen.lua; online: OnlineAdventureState:_buildWorld)
-- Qué hace: los cielos del nivel y de todas sus escenas; los bloques que tiene y en los que se pueden convertir; cada
-- entidad, dibujada una vez sin que se vea, y sus trozos; y sube todo eso al atlas.
-- Solo dibujo: si algo falla se sigue sin ello (se cargará cuando salga, como antes). Nunca en el servidor.
local TileTypes, TileCodec = require 'src/world/tiles/TileTypes', require 'src/world/tiles/TileCodec'
local LevelWarm = { times = {} }

local lastId                         -- (reintentar el mismo nivel: sus imágenes ya están)

-- El estado gráfico vuelve a como estaba, pase lo que pase dentro
local function guarded(f, ...)
    local g = love.graphics
    local depth = g.getStackDepth()
    g.push('all')
    local ok, err = pcall(f, ...)
    while g.getStackDepth() > depth do g.pop() end
    return ok, err
end

-- ── Cielos ────────────────────────────────────────────────────────────────────
local function skies(level)
    local Sky = require 'src/fx/Sky'
    Sky.warm(level)
    for _, sc in ipairs(level.scenes or {}) do Sky.warm(sc) end
end

-- ── Bloques ───────────────────────────────────────────────────────────────────
-- Las imágenes que nombra un tipo de tile (texture, skin…), a la profundidad que estén
local function images(t, seen)
    seen = seen or {}
    if seen[t] then return end
    seen[t] = true
    if type(t.image) == 'string' then TileTypes.warmTexture(t) end
    for k, v in pairs(t) do
        if type(v) == 'table' and k ~= 'mat' then images(v, seen) end
    end
end
LevelWarm.images = images               -- (la precarga del arranque: src/core/Preload.lua)
-- En qué se puede convertir en plena partida
local function nextOf(def)
    local by = TileTypes.byName
    return by[def.toggle or 0], by[def.switchBlock and def.switchBlock.other or 0], by[def.thinIce and def.thinIce.next or 0]
end
local CTX = {}
-- (un tipo con dibujo propio — `draw` — guarda sus imágenes dentro: se dibuja su primera casilla, sin que se vea)
local function drawOnce(level, def, col, row, raw)
    CTX.x, CTX.y, CTX.size, CTX.level, CTX.time = 0, 0, TILE_PX, level, love.timer.getTime()
    CTX.col, CTX.row, CTX.raw = col, row, raw
    guarded(function()
        love.graphics.setScissor(0, 0, 1, 1)
        TileTypes.drawTile(def, CTX)
    end)
end
local function tiles(level)
    local defs, order, drawn = {}, {}, {}
    local function want(def)
        if not def or defs[def] then return end
        defs[def] = true
        order[#order + 1] = def
        local a, b, c = nextOf(def)
        want(a); want(b); want(c)
    end
    -- (los del nivel y los de su PLANO DE FONDO: `lv` = el nivel o su BackPlane)
    local function scan(lv)
        local raws = {}
        for r = 1, lv.tileH do
            local row = lv.tiles[r]
            for c = 1, lv.tileW do
                local raw = row[c]
                if raw and raw ~= 0 then
                    local def = raws[raw]
                    if not def then
                        def = TileTypes.get(TileCodec.id(raw))
                        raws[raw] = def
                        want(def)
                    end
                    if def.draw then
                        -- (una con aire encima y otra sin él: la hierba, la nieve… llevan algo más arriba)
                        local open = r > 1 and lv.tiles[r - 1][c] == 0
                        local k = drawn[def] or 0
                        if k < 3 and k ~= (open and 1 or 2) then
                            drawn[def] = k + (open and 1 or 2)
                            drawOnce(lv, def, c, r, raw)
                        end
                    end
                end
            end
        end
    end
    scan(level)
    if level.bg then scan(level.bg) end
    local seen, DebrisArt = {}, require 'src/fx/DebrisArt'
    for _, def in ipairs(order) do
        pcall(images, def, seen)
        if def.breakable then pcall(DebrisArt.ofTile, def) end
    end
end

-- ── Entidades ─────────────────────────────────────────────────────────────────
-- Lo que un tipo solo enseña a media partida (un alud que cae, el público de un duelo) no sale al dibujarlo ahora: ese tipo
-- puede tener `warm()` (opcional), que lo carga. Los JEFES no lo necesitan: se carga su conjunto de animación entero
local function entities(ents, level)
    local DebrisArt, Anim = require 'src/fx/DebrisArt', require 'src/fx/Anim'
    local g, kinds = love.graphics, {}
    for _, e in pairs(ents or {}) do
        local def = e.def
        if def and not kinds[def] then
            kinds[def] = true
            if e.warm then pcall(e.warm, e) end
            if def.category == 'Jefes' then
                local dir = def.editor and (def.editor.sprite or ''):match('^assets/images/(.+)/[^/]+$')
                if dir and Anim.peek(dir) then pcall(Anim.load, dir) end
                pcall(Anim.load, 'bosses/common')
            end
        end
        if e.render then
            -- (una COPIA: al dibujarse por primera vez apuntan cosas suyas — la hora de su primer cuadro, a dónde miran… — y la
            --  partida salía distinta: tools/tests/achievements, caso `nota`)
            local src = e
            e = {}
            for k, v in pairs(src) do e[k] = v end
            setmetatable(e, getmetatable(src))
            local camX, camY = math.floor((e.x or 0) - WINDOW_W / 2), math.floor((e.y or 0) - WINDOW_H / 2)
            guarded(function()
                g.setScissor(0, 0, 1, 1)
                if e.renderBack then e:renderBack(camX, camY) end
                e:render(camX, camY)
            end)
        end
        if level.mirror then guarded(function() require('src/fx/MirrorMarks').warm(e) end) end
        if e.debrisKey then
            local ok, key = pcall(e.debrisKey, e)
            if ok and key then pcall(DebrisArt.ofLook, key) end
        end
    end
end

-- ── Decoraciones ──────────────────────────────────────────────────────────────
local function decorations(level)
    local seen = {}
    for _, list in ipairs({ level.decorations or {}, level.bgDecorations or {} }) do for _, d in ipairs(list) do
        if d.def and d.def.draw and not seen[d.def] then
            seen[d.def] = true
            -- (sobre una COPIA: al dibujarse por primera vez ponen en marcha sus gotas, chispas y hojas)
            local copy = setmetatable({}, { __index = d })
            guarded(function()
                love.graphics.setScissor(0, 0, 1, 1)
                d.def.draw(copy, 0, 0)
            end)
        end
    end end
end

-- ── Todo ──────────────────────────────────────────────────────────────────────
local function step(name, f, ...)
    local t0 = love.timer.getTime()
    local ok, err = guarded(f, ...)
    LevelWarm.times[name] = love.timer.getTime() - t0
    if not ok then print(('[carga] %s: %s'):format(name, tostring(err))) end
    LevelWarm.errors = (LevelWarm.errors or 0) + (ok and 0 or 1)
end

local function prepare(level, ents)
    LevelWarm.times, LevelWarm.errors = {}, 0
    step('cielos', skies, level)
    step('bloques', tiles, level)
    if not (lastId and lastId == level.id) then step('entidades', entities, ents, level) end
    lastId = level.id
    step('decoraciones', decorations, level)
    step('sueltos', function()
        require('src/fx/Darkness').warm(level)
        require('src/player/PlayerSprite').warm()                -- (los ojos de las poses)
        require('src/fx/Particles').warm()                       -- (el lote de las motas)
        require('src/ui/CollectHud').warm()                      -- (los iconos del marcador)
        require('src/ui/FlappyHud').warmEffects()
    end)
    step('atlas', function()
        local Atlas = require 'src/fx/Atlas'
        Atlas.begin(level)                       -- (sube lo que espera en la cola)
        Atlas.finish()
    end)
end

-- Sin gastar AZAR: es el mismo del juego, y con la misma semilla la partida saldría distinta (las comparaciones de perf DUMP=)
local function noRandom(a, b)
    if not a then return 0.5 end
    return b and a or 1
end
function LevelWarm.run(level, ents)
    if not (level and level.tiles and love.graphics and love.graphics.isActive and love.graphics.isActive()) then return end
    local r, lr = math.random, love.math.random
    math.random, love.math.random = noRandom, noRandom
    local ok, err = pcall(prepare, level, ents)
    math.random, love.math.random = r, lr
    if not ok then print('[carga] ' .. tostring(err)) end
end

return LevelWarm
