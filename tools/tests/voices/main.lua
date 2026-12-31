-- tools/tests/voices — LO QUE SUENA MIENTRAS DURA (src/audio/Voices.lua y Sound.hold, 0.6.66; docs/audio/sound.md § Voices), con el
-- módulo de sonido de verdad:
--   sosten    empieza al pedirlo, sigue mientras se pide, se apaga solo al dejar de pedirlo, y una pausa lo congela
--   ajuste    una carga (`fit`) acaba cuando tiene que acabar, dure lo que dure el estado (0,4 a 2,5 s)
--   catalogo  toda voz de toda entidad: su sonido existe, su estado existe en el código, y sus funciones dan números buenos
--   caida     el Escarabajo Gigante cae: el aire suena SOLO mientras cae, más agudo cuanto más rápido, y calla al tocar el suelo
--   tifon     aspira, y si se traga la bomba a mitad, deja de sonar en ese momento
--   tope      veinte iguales a la vez: como mucho tres, y las más cercanas
--   todo      un bucle de `all` sigue sonando, sin volver a empezar, cuando cambia el estado
--   tools/tests/run.sh voices [CASE=…]
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
Sound = require 'src/audio/Sound'
Input = require('src/network/Protocol').newInputStub()
local Voices   = require 'src/audio/Voices'
local Types    = require 'src/world/entities/base/EntityTypes'
local Entities = require 'src/world/entities/Entities'
local Level    = require 'src/world/level/Level'
local json     = require 'libs/json'

local fails = 0
local function check(case, ok, msg)
    print(('%-10s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end
local DT = 1 / 60
local function count(name)
    local n, one = 0, nil
    for _, h in pairs(Sound.heldList()) do if (not name or h.name == name) and not h.out then n, one = n + 1, h end end
    return n, one
end
local function quiet() for _ = 1, 30 do Sound.update(DT) end end

local cases = {}
function cases.sosten()
    Sound.setListener(0, 0)
    local key = {}
    for _ = 1, 30 do Sound.hold(key, 'beetleWings', 0, 0, true, 1, 1); Sound.update(DT) end
    local on, h = count('beetleWings')
    local playing = h and h.src:isPlaying() and h.src:isLooping()
    Sound.pauseAll()
    for _ = 1, 30 do Sound.update(DT) end
    local frozen = h and not h.src:isPlaying() and count('beetleWings') == 1
    Sound.resumeAll()
    local again = h and h.src:isPlaying()
    local n = 0
    while next(Sound.heldList()) and n < 60 do Sound.update(DT); n = n + 1 end
    check('sosten', on == 1 and playing and frozen and again and not h.src:isPlaying() and n > 2 and n * DT < 0.2,
          ('suena=%s, en pausa se congela=%s y sigue=%s; al dejar de pedirlo calla en %.2f s'):format(tostring(playing), tostring(frozen), tostring(again), n * DT))
end

-- (sin esperar de verdad: cuándo empieza, desde dónde y a qué tono → cuándo acaba)
function cases.ajuste()
    for _, name in ipairs({ 'megaWindup', 'tifonInhale', 'golemWind', 'beetleWindup' }) do
        for _, len in ipairs({ 0.4, 0.8, 1.2, 2.5 }) do
            local key = {}
            Sound.hold(key, name, nil, nil, false, 1, 1, len)
            local h = Sound.heldList()[key]
            local pitch, wait, from = h.src:getPitch(), math.max(0, h.wait), h.src:tell()
            local stop = wait + (Sound.audibleEnd(name) - from) / pitch
            if math.abs(stop - len) > 0.06 then check('ajuste', false, ('%s en %.1f s: acaba a los %.2f'):format(name, len, stop)) end
            quiet()
        end
    end
    check('ajuste', true, 'cargas de 0,4 a 2,5 s: medidas')
end

local function class_of(def) return def.class end
function cases.catalogo()
    local ids, n, types = {}, 0, 0
    for _, e in ipairs(Sound.CATALOG) do ids[e.id] = e end
    local src = {}
    local function walk(dir)
        for _, f in ipairs(love.filesystem.getDirectoryItems(dir)) do
            local p = dir .. '/' .. f
            if love.filesystem.getInfo(p, 'directory') then walk(p) elseif f:match('%.lua$') then src[#src + 1] = love.filesystem.read(p) end
        end
    end
    walk('src/world/entities')
    src = table.concat(src)
    for _, def in ipairs(Types.list) do
        local vs = class_of(def).voices
        if vs then
            types = types + 1
            local e
            local ok, err = pcall(function() e = Entities.create({ type = def.name, col = 8, row = 8, props = {} }) end)
            if not ok then check('catalogo', false, def.name .. ': no se crea: ' .. tostring(err)) end
            for st, v in pairs(vs) do
                if st ~= 'all' and not src:find("'" .. st .. "'", 1, true) then check('catalogo', false, def.name .. ': el estado «' .. st .. '» no existe') end
                for _, one in ipairs(type(v[1]) == 'table' and v or { v }) do
                    n = n + 1
                    local s = ids[one[1]]
                    if not s then check('catalogo', false, def.name .. '.' .. st .. ': no hay sonido ' .. tostring(one[1])) end
                    if s and (one.loop == true) ~= (s.file:find('_loop%.wav$') ~= nil or s.id == 'snowRoll') then
                        check('catalogo', false, def.name .. '.' .. st .. ': ' .. s.id .. ' no es un bucle, o lo es y suena una vez') end
                    if e then
                        e.state = st
                        for _, t in ipairs({ 0, 0.1, 0.7, 1.5, 3 }) do
                            e.deadTimer = t
                            for _, k in ipairs({ 'fit', 'level', 'tone' }) do
                                if one[k] and (not one.when or one.when(e, t)) then
                                    local fine, x = pcall(one[k], e, t)
                                    if not fine or type(x) ~= 'number' or x ~= x or x < 0 or x > 30 or (k == 'fit' and x <= 0) then
                                        check('catalogo', false, ('%s.%s: %s(%.1f) = %s'):format(def.name, st, k, t, tostring(x))) end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    check('catalogo', types > 15, ('%d voces de %d tipos'):format(n, types))
end

local function arena(file)
    local level = Level.fromData(json.decode(love.filesystem.read('assets/levels/' .. file .. '.json')))
    local boss
    for _, pl in ipairs(level.entities) do
        local e = Entities.create(pl)
        if e.def.boss then boss = e end
    end
    level.liveEntities, level.players, level.solidBodies = { boss }, {}, {}
    return level, boss
end
local function levelOf(name)
    for _, f in ipairs(love.filesystem.getDirectoryItems('assets/levels')) do
        local s = f:match('%.json$') and love.filesystem.read('assets/levels/' .. f)
        if s and s:find('"' .. name .. '"', 1, true) then return (f:gsub('%.json$', '')) end
    end
end

function cases.caida()
    local level, b = arena(levelOf('giantbeetle'))
    b.zone = b.zone or (level.bossZones or {})[1]
    if b.zone then b.zone.state = 'fight' end
    b.levelRef = level
    Sound.setListener(b.x, b.y)
    b.y, b.vy, b.onGround = b.y - 8 * TILE_PX, 0, false
    b:enter('tumble')
    local heardAir, tones, landed, after = 0, {}, nil, 0
    for i = 1, 240 do
        b:update(DT, level)
        Voices.step({ b })
        Sound.update(DT)
        local n, h = count('fallAir')
        if b.state == 'tumble' and n == 1 then heardAir = heardAir + 1; tones[#tones + 1] = h.pitch end
        if b.state == 'flipped' then
            landed = landed or i
            if next(Sound.heldList()) and count('fallAir') > 0 then after = after + 1 end
        end
        if landed and i > landed + 30 then break end
    end
    local flail = count('beetleFlail')
    check('caida', landed and heardAir > 10 and after <= 1 and tones[#tones] > tones[1] + 0.1 and flail == 1,
          ('cae %.2f s y se oye %.2f s; tono de %.2f a %.2f; pedido ya en el suelo: %d fotogramas; pataleando=%d')
          :format((landed or 0) * DT, heardAir * DT, tones[1] or 0, tones[#tones] or 0, after, flail))
end

function cases.tifon()
    local e = Entities.create({ type = 'tifon', col = 8, row = 8, props = {} })
    Sound.setListener(e.x, e.y)
    e.state, e.deadTimer = 'inhale', 0
    for _ = 1, 40 do e.deadTimer = e.deadTimer + DT; Voices.step({ e }); Sound.update(DT) end
    local during = count('tifonInhale')
    e.state, e.deadTimer = 'bomb', 0
    local n = 0
    for _ = 1, 30 do
        Voices.step({ e }); Sound.update(DT)
        if next(Sound.heldList()) then n = n + 1 end
    end
    check('tifon', during == 1 and n * DT < 0.15, ('aspirando suena=%d; al tragarse la bomba calla en %.2f s'):format(during, n * DT))
end

function cases.tope()
    Sound.setListener(0, 0)
    local list = {}
    for i = 1, 20 do list[i] = { alive = true, state = 'out', deadTimer = 0, x = (21 - i) * 60, y = 0, voices = { out = { 'steamLoop', loop = true } } } end
    for _ = 1, 20 do Voices.step(list); Sound.update(DT) end
    local n = count('steamLoop')
    local far = 0
    for _, h in pairs(Sound.heldList()) do if not h.out and h.vol < 0.9 then far = far + 1 end end
    check('tope', n == 3 and far == 0, ('20 a la vez: suenan %d, lejanas %d'):format(n, far))
end

-- Un bucle de `all` (el vendaval del Armatoste, encima de otros ataques) es uno solo aunque cambie el estado
function cases.todo()
    Sound.setListener(0, 0)
    local e = { alive = true, state = 'a', deadTimer = 0, x = 0, y = 0, voices = { all = { 'windLoop', loop = true }, a = { 'steamLoop', loop = true } } }
    local seen, n = {}, 0
    for i = 1, 90 do
        if i % 30 == 0 then e.state, e.deadTimer = e.state == 'a' and 'b' or 'a', 0 end
        e.deadTimer = e.deadTimer + DT
        Voices.step({ e }); Sound.update(DT)
        for k, h in pairs(Sound.heldList()) do if h.name == 'windLoop' and not seen[k] then seen[k] = true; n = n + 1 end end
    end
    check('todo', n == 1 and count('windLoop') == 1, ('en 3 cambios de estado, el viento empieza %d vez'):format(n))
end

local ORDER = { 'sosten', 'ajuste', 'catalogo', 'caida', 'tifon', 'tope', 'todo' }
function love.load()
    math.randomseed(5)
    Sound.load()
    local only = os.getenv('CASE')
    if only and not cases[only] then print('no existe el caso ' .. only); love.event.quit(1); return end
    for _, c in ipairs(ORDER) do if not only or only == c then cases[c](); quiet() end end
    print(fails == 0 and 'TODO OK' or (fails .. ' FALLOS'))
    love.event.quit(fails == 0 and 0 or 1)
end
