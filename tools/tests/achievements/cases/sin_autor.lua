-- SIN AUTOR: lo que muere solo, o por otro enemigo, no es de nadie (`by` = nil), aunque el jugador esté en la sala; y un
-- arma deja de ser suya cuando vuelve a ser un enemigo cualquiera o a su sitio. Cada tipo de Enemigos por cada manera
local A = require 'arena'
local TileCodec = require 'src/world/tiles/TileCodec'
local PX = TILE_PX
local LAVA = TileCodec.encode(TILE_DANGER)
local function moveTo(e, col, row) e.x, e.y = (col - 0.5) * PX, (row - 0.5) * PX; e.onGround = false end

local WAYS = {
    { 'blast', function(l, pa, e) local b = A.bomb(l, e.x + 20, e.y); A.Core.light(b) end },
    { 'thunder', function(l, pa, e) A.add(l, 'thunder_crate', e.x - 30, e.y).levelRef = l; l.liveEntities[#l.liveEntities]:breakApart() end },
    { 'roll', function(l, pa, e) local b = A.add(l, 'rollbug', e.x - 90, e.y); b:curl(); b:kick(1, nil) end },
    { 'beetle', function(l, pa, e) local b = A.add(l, 'beetle', e.x - 50, e.y); b:flipOver(0); b:onThrow(nil, 430, -100) end },
    { 'plant', function(l, pa, e) A.add(l, 'carnivoreplant', 13.5 * PX, 8 * PX); A.step(l, 2); moveTo(e, 14, 8) end },
    { 'lava', function(l, pa, e) moveTo(e, 14, 8) end, { { 14, 9, LAVA }, { 14, 8, LAVA } } },
    { 'spikes', function(l, pa, e) moveTo(e, 14, 7); if e:canBeLaunched() then e:launch(0, 200) end end,
        { { 13, 9, A.SPIKES }, { 14, 9, A.SPIKES }, { 15, 9, A.SPIKES } } },
    { 'block', function(l, pa, e) l:breakTile(8, 9) end, { { 8, 9, TileCodec.encode(TILE_BREAKABLE) } }, 8 },
}

return function(T)
    local Types = require 'src/world/entities/base/EntityTypes'
    local bad, dead = {}, 0
    math.randomseed(3)
    local function expect(what, log, e, cause)
        if not A.dead(e) then return false end
        dead = dead + 1
        local k = A.kills(log, e)
        if #k ~= 1 or k[1].by ~= nil or k[1].data.cause ~= cause then
            bad[#bad + 1] = ('%s: %d avisos, %s, %s'):format(what, #k, k[1] and tostring(k[1].data.cause) or '-', k[1] and (k[1].by and 'con autor' or 'sin autor') or '-')
        end
        return true
    end
    for _, def in ipairs(Types.list) do
        if def.category == 'Enemigos' and not def.boss then
            for _, w in ipairs(WAYS) do
                local level, es, pa = A.room(18, 10, w[3], { { type = def.name, col = 8, row = w[4] or 9, props = { pauses = false } } })
                pa.invT = 99
                level.players = { pa }
                A.step(level, 25)
                local log = A.listen(function() w[2](level, pa, es[1]); A.step(level, 70, function() return A.dead(es[1]) end) end)
                expect(def.name .. '·' .. w[1], log, es[1], w[1])
            end
            T.frames(1)
        end
    end

    -- lo que FUE suyo y ya no
    local function weapon(what, type, use)
        local level, es, pa = A.room(18, 10, nil, { { type = 'gummy', col = 12, row = 9, props = { pauses = false } } })
        local e = es[1]
        A.step(level, 25)
        local w = A.add(level, type, 6 * PX, 8 * PX)
        local log = A.listen(function() use(level, pa, w, e); A.step(level, 90, function() return A.dead(e) end) end)
        if not expect(what, log, e, ({ beetle = 'beetle', rollbug = 'roll', bombobject = 'blast', thunder_crate = 'thunder' })[type]) then
            bad[#bad + 1] = what .. ': no lo mata'
        end
    end
    weapon('escarabajo que ya se levantó', 'beetle', function(l, pa, w, e)
        w:flipOver(0); A.throw(l, pa, w, 4 * PX, 8 * PX, 1)
        A.step(l, 60 * 12, function() return w.state == 'walk' end)
        w:flipOver(0); w:onThrow(nil, 430, -100); w.x, w.y = e.x - 50, e.y
    end)
    weapon('rodillo que ya se levantó', 'rollbug', function(l, pa, w, e)
        w:curl(); w:kick(-1, pa); w:daze()
        A.step(l, 60 * 12, function() return w.state == 'walk' end)
        w:curl(); w:kick(1, nil); w.x, w.y = e.x - 90, e.y
    end)
    weapon('bomba que reapareció', 'bombobject', function(l, pa, w, e)
        w.props.respawn, w.props.fuseTime = 1, 0.1
        A.throw(l, pa, w, 2 * PX, 8 * PX, 1)
        A.step(l, 60 * 6, function() return w.state == 'rest' end)
        w.x, w.y = e.x + 20, e.y; A.Core.light(w)
    end)
    weapon('trueno que reapareció', 'thunder_crate', function(l, pa, w, e)
        w.props.respawn = 1
        A.throw(l, pa, w, 2 * PX, 8 * PX, 1); w:breakApart()
        A.step(l, 60 * 6, function() return w.state == 'rest' end)
        w.x, w.y = e.x + 30, e.y; w:breakApart()
    end)
    weapon('bomba dejada que enciende un enemigo', 'bombobject', function(l, pa, w, e)
        A.throw(l, pa, w, 2 * PX, 8 * PX, 1); w.state, w.thrown, w.kicked, w.vx, w.vy = 'rest', false, false, 0, 0
        w.props.fuseTime = 0.1
        w.x, w.y = e.x + 30, e.y
    end)
    -- la ESCENA DE ENTRADA (IntroScene: un nivel de verdad en modo demo, encima del nivel que empieza): vence a su enemigo y
    -- no cuenta nada; quien escuchaba sigue escuchando después
    do
        local Facts, IntroScene = A.Facts, require 'src/ui/IntroScene'
        local told = 0
        local sink = function() told = told + 1 end
        Facts.sink = sink
        local level = require('src/world/level/Level').fromData(require('libs/json').decode(love.filesystem.read('assets/levels/valle_soleado.json')))
        local sc = IntroScene.new(level, 'valle_soleado', { seed = 1, outcome = 'stomp' })
        local popped
        for _ = 1, 60 * 12 do sc:update(1 / 60); popped = popped or A.dead(sc.enemy); if sc:gone() then break end end
        if not popped or told > 0 or Facts.sink ~= sink then
            bad[#bad + 1] = ('escena de entrada: pisa=%s, avisos %d, sigue escuchando=%s'):format(tostring(popped), told, tostring(Facts.sink == sink))
        end
        Facts.sink = nil
    end
    local short = #bad > 6 and (table.concat(bad, ' · ', 1, 6) .. (' … y %d más'):format(#bad - 6)) or table.concat(bad, ' · ')
    T.check('sin_autor', #bad == 0 and dead > 0, #bad == 0 and ('%d muertes que no son de nadie'):format(dead) or short)
end
