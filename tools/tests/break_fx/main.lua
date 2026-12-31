-- tools/tests/break_fx — ROMPERSE Y MORIR, visto y oído (0.6.65, docs/art/fx-and-particles.md § Romperse):
--   tiles       cada bloque rompible: sus trozos son recortes de SU textura y su sonido, el de su material
--   entidades   todo lo que se rompe (cajas, llave, muros agrietados…) emite 'chunk_break' con SU dibujo, una vez, y suena
--               a su material; nunca 'block_break' (el cliente online lo filtra: no se vería nada)
--   enemigos    TODO tipo de la categoría Enemigos (y las trampas que revientan) tiene dibujo del que sacar trozos y colores
--   muertes     pisado: 'enemy_pop'; reventado: 'enemy_burst'; los dos con su dibujo
--   islas       todo enemigo con aspecto por isla revienta con el dibujo de SU isla (forzada y la del nivel), nunca el de la pradera
--   una_vez     romper un bloque que esconde algo suelta los trozos una sola vez
--   superficie  Entity.surfaceBurst: el material del suelo o del techo que se atraviesa, y sin nada cerca, el del suelo
--   sonidos     todo breakSound y todo sonido de romperse existe en el catálogo
--   jugador     saltar, aletear en el aire, un golpe, morir, el escudo roto y el cabezazo sueltan su efecto
--   nombres     todo efecto pedido por su nombre en src/ existe en Particles
--   SHOT=1      guarda <save>/break_fx_{1,2}.png: rejillas con cada cosa a medio romper, con su nombre
--   tools/tests/run.sh break_fx     (CASE=nombre: solo ese)
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
local played = {}
local function note(n) played[#played + 1] = n end
Sound = setmetatable({ play = note, playAt = note }, { __index = function() return function() end end })
Input = require('src/network/Protocol').newInputStub()
local Level     = require 'src/world/level/Level'
local Entities  = require 'src/world/entities/Entities'
local Entity    = require 'src/world/entities/base/Entity'
local Particles = require 'src/fx/Particles'
local DebrisArt = require 'src/fx/DebrisArt'
local TileBreak = require 'src/fx/TileBreak'
local TileTypes = require 'src/world/tiles/TileTypes'
local Materials = require 'src/world/tiles/Materials'
local enc = require('src/world/tiles/TileCodec').encode
local T = TILE_PX

-- (el reloj se pone al EMPEZAR cada caso: el modo rápido de la batería cambia getTime después de cargar este archivo)
local clock = 100
local function ownClock() love.timer.getTime = function() return clock end end

local fails = 0
local function check(case, ok, msg)
    print(('%-12s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

local function room(ents, blocks)
    local tiles = {}
    for r = 1, 12 do
        tiles[r] = {}
        for c = 1, 20 do tiles[r][c] = (r == 12) and enc(TILE_DIRT) or 0 end
    end
    for _, b in ipairs(blocks or {}) do tiles[b[2]][b[1]] = enc(b[3]) end
    local level = Level.fromData({ name = 't', width = 20, height = 12, playerStart = { 2, 11 }, tiles = tiles, entities = ents or {} })
    Particles.setLevel(level); Particles.clear()
    return level
end
local fx
local function listen() fx = {}; played = {}; Entity.fx = function(k, x, y, o) fx[#fx + 1] = { k = k, x = x, y = y, o = o or {} } end end
local function of(kind) local n, l = 0, nil; for _, f in ipairs(fx) do if f.k == kind then n = n + 1; l = l or f end end return n, l end
local function heard(name) local n = 0; for _, p in ipairs(played) do if p == name then n = n + 1 end end return n end
local function make(name, props)
    local e = Entities.create({ type = name, col = 8, row = 11, props = props or {} })
    e.levelRef = room()
    return e
end

local cases = {}
function cases.tiles()
    ownClock()
    for _, def in ipairs(TileTypes.list) do
        if def.breakable and not def.fake then
            local level = room(nil, { { 5, 6, def.id } })
            played = {}
            level:breakTile(5, 6)
            clock = clock + 1                              -- (TileBreak calla lo que suena a la vez)
            TileBreak.play(level, 4 * T, 5 * T)
            local art, own, loose = DebrisArt.ofTile(def), 0, 0
            for _, p in ipairs(Particles.debugList()) do
                if p.chunk then if art and p.img == art.img then own = own + 1 else loose = loose + 1 end end
            end
            check('tiles', own >= 3 and loose == 0 and #played == 1 and played[1] == def.mat.breakSound,
                  ('%s: %d trozos suyos, %d de otro; suena %s'):format(def.name, own, loose, table.concat(played, ',')))
        end
    end
end

local BREAKS = {
    { 'box', 'breakApart', 'boxBreak' }, { 'smallbox', 'breakApart', 'boxBreak' }, { 'thunder_crate', 'breakApart', false },
    { 'spikebox', 'breakApart', 'breakMetal' }, { 'key', 'useUp', false }, { 'helmet', 'eaten', false }, { 'powerup', 'eaten', false },
    { 'crackwall', 'shatter', 'boxBreak', { breakBy = 'blast', rows = 1 } }, { 'crackwall', 'shatter', 'blockBreak', { breakBy = 'ram', rows = 1 } },
    { 'crackwall', 'shatter', 'blockBreak', { breakBy = 'special', rows = 1 } },
}
function cases.entidades()
    for _, b in ipairs(BREAKS) do
        local e = make(b[1], b[4])
        listen()
        e[b[2]](e)
        local n, f = of('chunk_break')
        local art = f and f.o.look and DebrisArt.ofLook(f.o.look)
        local cx = f and f.x + T / 2
        check('entidades', n == 1 and of('block_break') == 0 and art and #art.bits > 0 and math.abs(cx - e.x) <= 1
              and (not b[3] or (heard(b[3]) == 1 and #played == 1)),
              ('%s: %d vez, dibujo %s, centrado %s, suena %s'):format(b[1], n, f and tostring(f.o.look) or '-',
                  tostring(cx and math.abs(cx - e.x) <= 1), table.concat(played, ',')))
    end
    local e = make('crackwall', { breakBy = 'ram', rows = 9, cols = 20 })
    listen(); e:shatter()
    check('entidades', of('chunk_break') <= 12, ('un muro de 9x20: %d estallidos (tope 12)'):format((of('chunk_break'))))
    local e2 = make('box', { isle = 'nieve' })
    check('entidades', e2:debrisKey() == 'box:nieve' and DebrisArt.ofLook('box:nieve').img ~= DebrisArt.ofLook('box:costa').img, 'la caja de cada isla, sus trozos')
end

local function burstable(def)
    return def.category == 'Enemigos' or def.diesToSpecial
end
function cases.enemigos()
    local n, bad = 0, {}
    for name, def in pairs(Entities.types.byName) do
        if burstable(def) then
            n = n + 1
            local ok, e = pcall(make, name)
            local art = ok and DebrisArt.ofLook(e:debrisKey())
            if not (art and #art.bits > 0 and #art.pal > 0) then bad[#bad + 1] = name end
        end
    end
    table.sort(bad)
    check('enemigos', #bad == 0 and n > 30, ('%d tipos; sin dibujo: %s'):format(n, #bad > 0 and table.concat(bad, ', ') or 'ninguno'))
end

function cases.muertes()
    for _, name in ipairs({ 'gummy_jungle', 'crabby_lava', 'mole', 'pufferfish' }) do
        local e = make(name)
        listen(); e:dieBurst()
        local n, f = of('enemy_burst')
        check('muertes', n == 1 and f.o.look == e:debrisKey() and heard('blockBreak') == 0 and heard('enemyBurst') == 1, name .. ' revienta en pedazos suyos')
    end
    local e = make('gummy_ice')
    listen(); Entity.stomp(e)
    local n, f = of('enemy_pop')
    check('muertes', n == 1 and f.o.look == 'gummy_ice', 'pisado: suelta motas de sus colores')
end

-- El aspecto por isla (prop `isle` o `skin`): los trozos salen de la hoja que se DIBUJA en esa isla, también sin las hojas
-- cargadas (el servidor es quien manda la clave)
function cases.islas()
    local Isles = require 'src/world/level/Isles'
    local BG = {}
    for bg, isle in pairs(Isles.BY_BACKGROUND) do BG[isle] = BG[isle] or bg end
    local n = 0
    for name, def in pairs(Entities.types.byName) do
        local key
        for _, s in ipairs(def.category == 'Enemigos' and def.schema or {}) do
            if (s.key == 'isle' or s.key == 'skin') and not Isles.familyOf(name) then
                for _, o in ipairs(s.options or {}) do if o.value == 'volcan' then key = s.key end end
            end
        end
        if key then
            n = n + 1
            local bad, seen = {}, {}
            for _, isle in ipairs(Isles.IDS) do
                local e = make(name, { [key] = isle })
                local forced = e:debrisKey()
                e = make(name, { [key] = 'auto' })
                e.levelRef.background, e.levelRef.snow, e.levelRef.spikeSkin = BG[isle], nil, nil
                local art = DebrisArt.ofLook(forced)
                if e:debrisKey() ~= forced or not art or seen[art.path] then bad[#bad + 1] = isle end
                if art then seen[art.path] = true end
            end
            check('islas', #bad == 0, ('%s (%s): sin su dibujo en %s'):format(name, key, #bad > 0 and table.concat(bad, ', ') or 'ninguna'))
        end
    end
    check('islas', n >= 6, n .. ' enemigos con aspecto por isla')
end

function cases.una_vez()
    local level = room({ { type = 'key', col = 5, row = 6, props = {} } }, { { 5, 6, TILE_SUS_SAND } })
    level.liveEntities = { { buried = true, col = 5, row = 6 } }
    listen(); level:breakTile(5, 6)
    check('una_vez', of('block_break') == 0 and level.liveEntities[1].alive == true, 'lo enterrado sale sin repetir los trozos')
end

function cases.superficie()
    local level = room(nil, { { 5, 2, TILE_ICE } })
    listen(); Entity.surfaceBurst(level, 10.5 * T, 11 * T)
    local _, f = of('chunk_break')
    check('superficie', f and f.o.tile == TILE_DIRT and played[1] == 'breakDirt', 'el suelo: tierra')
    listen(); Entity.surfaceBurst(level, 4.5 * T, 2 * T, true)
    _, f = of('chunk_break')
    check('superficie', f and f.o.tile == TILE_ICE and played[1] == 'iceBreak', 'el techo: hielo')
    listen(); Entity.surfaceBurst(level, 10.5 * T, 2 * T, true)
    _, f = of('chunk_break')
    check('superficie', f and f.o.tile == TILE_DIRT, 'sin techo: el suelo de debajo')
end

function cases.sonidos()
    local ids = {}
    for _, s in ipairs(require('libs/json').decode(love.filesystem.read('assets/sounds/index.json')).sounds) do ids[s.id] = true end
    for name, m in pairs(Materials.byName) do if not ids[m.breakSound] then check('sonidos', false, name .. ': no existe ' .. m.breakSound) end end
    check('sonidos', ids.enemyBurst, 'los de todos los materiales están en el catálogo')
end

function cases.jugador()
    local PA = require 'src/player/PlayerAdventure'
    local level = room()
    local got
    PA.fx = function(k) got[#got + 1] = k end
    local function run(name, want, fn)
        local pa = PA:new(5 * T, 9 * T)
        pa:settle(level)
        got = {}
        fn(pa)
        local s = table.concat(got, ',')
        check('jugador', s:find(want, 1, true) ~= nil, name .. ': ' .. s)
    end
    run('salta del suelo', 'jump_dust', function(pa) pa.onGround = true; pa:jump() end)
    run('salta en el aire', 'flap_puff', function(pa) pa.onGround = false; pa:jump() end)
    run('un golpe', 'player_hit', function(pa) pa.hpMax, pa.hp = 5, 5; pa:hurt(1) end)
    run('muere', 'player_die', function(pa) pa:die() end)
    run('se le rompe el escudo', 'shield_pop', function(pa) pa.shield = true; pa:hurt(1) end)
    run('cabezazo', 'bump', function(pa) PA.headBump(pa) end)
    PA.fx = nil
end

-- Todo efecto que se pide por su nombre en el código existe (uno mal escrito no hace nada, en silencio)
function cases.nombres()
    local bad, n = {}, 0
    local p = io.popen('grep -rnoE "(emitFx|footFx|Particles\\.emit|[^a-zA-Z.]fx)\\((self, )?\'[a-z_0-9]+\'" src --include=*.lua')
    for line in p:lines() do
        local kind = line:match("'([a-z_0-9]+)'$")
        if kind and not line:match('DecoFx') then
            n = n + 1
            if not Particles.has(kind) then bad[#bad + 1] = line end
        end
    end
    p:close()
    check('nombres', #bad == 0 and n > 100, n .. ' usos; sin efecto: ' .. (#bad > 0 and table.concat(bad, ' | ') or 'ninguno'))
end

local shot
local function sheet(page)
    local items = {}
    for _, k in ipairs({ 'box:pradera', 'box:nieve', 'smallbox:volcan', 'key', 'helmet', 'spikebox', 'thunder_crate', 'crackwall:temple', 'crackwall:trunk' }) do
        items[#items + 1] = { k, 'chunk_break', { look = k } }
    end
    for _, k in ipairs({ 'crabby', 'gummy', 'gummy_jungle', 'mole:pradera', 'penguin' }) do items[#items + 1] = { k, 'enemy_burst', { look = k } } end
    for _, k in ipairs({ 'gummy_ice', 'balloon', 'hopper:volcan', 'hopper:nieve' }) do items[#items + 1] = { k .. ' (pisado)', 'enemy_pop', { look = k } } end
    for _, k in ipairs({ 'jump_dust', 'flap_puff', 'bump', 'player_hit', 'player_die', 'shield_pop', 'heal' }) do items[#items + 1] = { k, k } end
    for _, d in ipairs(TileTypes.list) do if d.breakable and not d.fake then items[#items + 1] = { d.name, 'block_break', { def = d } } end end
    Particles.clear(); Particles.setLevel(nil)
    local half = {}
    for i, it in ipairs(items) do if (i > #items / 2) == (page == 2) then half[#half + 1] = it end end
    items = half                                               -- (dos páginas: las partículas tienen un tope)
    for i, it in ipairs(items) do
        local cx, cy = ((i - 1) % 6) * 210 + 105, math.floor((i - 1) / 6) * 170 + 90
        it.x, it.y = cx, cy
        local corner = it[2]:match('break') ~= nil
        Particles.emit(it[2], corner and cx - T / 2 or cx, corner and cy - T / 2 or cy, it[3])
    end
    for _ = 1, 12 do Particles.update(1 / 60) end
    return items
end

function love.load()
    love.graphics.setDefaultFilter('nearest', 'nearest')
    local only = os.getenv('CASE')
    for _, n in ipairs({ 'tiles', 'entidades', 'enemigos', 'muertes', 'islas', 'una_vez', 'superficie', 'sonidos', 'jugador', 'nombres' }) do
        if not only or only == n then cases[n]() end
    end
    print(fails == 0 and 'TODO OK' or (fails .. ' FALLOS'))
    if os.getenv('SHOT') then shot = { items = sheet(1), n = 0, page = 1 } else love.event.quit(fails == 0 and 0 or 1) end
end

function love.draw()
    if not shot then return end
    love.graphics.clear(0.35, 0.55, 0.8)
    Particles.render(0, 0)
    for _, it in ipairs(shot.items) do love.graphics.print(it[1], it.x - 60, it.y + 62) end
    shot.n = shot.n + 1
    if shot.n == 3 then love.graphics.captureScreenshot(('break_fx_%d.png'):format(shot.page)) end
    if shot.n > 6 then
        if shot.page == 1 then shot = { items = sheet(2), n = 0, page = 2 }; return end
        print('capturas: ' .. love.filesystem.getSaveDirectory() .. '/break_fx_{1,2}.png')
        love.event.quit(fails == 0 and 0 or 1)
    end
end
