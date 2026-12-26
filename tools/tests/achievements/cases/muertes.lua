-- QUIÉN MATÓ A QUIÉN (src/core/Facts.lua, src/world/systems/Blame.lua). CADA tipo de la categoría Enemigos por CADA manera de
-- morir, con las reglas de la partida: si muere, UN hecho `kill` con su causa y su autor; si aguanta (rebota, se vuelca,
-- no le afecta), ninguno. TYPE=gummy · WAY=lava: solo eso · LOG=1: qué pasa con cada uno
local A = require 'arena'
local TileCodec = require 'src/world/tiles/TileCodec'
local PX = TILE_PX

local W, H = 18, 10
local LAVA = TileCodec.encode(TILE_DANGER)
-- (lo empuja el ground pound de un jugador a su lado: si no se le puede empujar, no hay autor)
local function push(level, pa, e)
    local can = e:canBeKnocked()
    return A.poundNear(level, pa, e, -PX) and can
end
local function moveTo(e, col, row) e.x, e.y = (col - 0.5) * PX, (row - 0.5) * PX; e.onGround = false end

-- cada manera: la sala que necesita y cómo muere → la causa que se espera y si hay autor
local WAYS = {
    stomp   = { run = function(l, pa, e) A.fallOn(l, pa, e); return 'stomp', true end },
    pound   = { run = function(l, pa, e) A.fallOn(l, pa, e, 'fall'); return 'pound', true end },
    impact  = { run = function(l, pa, e) A.poundNear(l, pa, e, 0); return 'pound', true end },
    blast   = { run = function(l, pa, e) A.throw(l, pa, A.bomb(l, 0, 0), e.x + 20, e.y, 1); return 'blast', true end },
    thunder = { run = function(l, pa, e) A.throw(l, pa, A.add(l, 'thunder_crate', 0, 0), e.x - 30, e.y, 1); return 'thunder', true end },
    roll    = { run = function(l, pa, e)
        local ball = A.add(l, 'rollbug', e.x - 90, e.y)
        ball:curl(); ball.kickCd = 0
        ball:kick(1, pa)
        return 'roll', true
    end },
    beetle  = { run = function(l, pa, e)
        local b = A.add(l, 'beetle', 0, 0)
        b:flipOver(0); b.invT = 0
        A.throw(l, pa, b, e.x - 50, e.y, 1)
        return 'beetle', true
    end },
    snowball = { run = function(l, pa, e) A.throw(l, pa, A.add(l, 'snowball_ball', 0, 0), e.x - 40, e.y, 1); return 'snowball', true end },
    plant   = { run = function(l, pa, e)
        local by = push(l, pa, e)
        A.add(l, 'carnivoreplant', 13.5 * PX, 8 * PX)
        A.step(l, 2)
        moveTo(e, 14, 8)
        return 'plant', by
    end },
    lava    = { put = { { 14, 9, LAVA }, { 14, 8, LAVA } }, run = function(l, pa, e) local by = push(l, pa, e); moveTo(e, 14, 8); return 'lava', by end },
    spikes  = { put = { { 13, 9, A.SPIKES }, { 14, 9, A.SPIKES }, { 15, 9, A.SPIKES } }, run = function(l, pa, e)
        local by = push(l, pa, e)
        moveTo(e, 14, 7)
        if e:canBeLaunched() then e:launch(0, 200) end
        return 'spikes', by
    end },
    void    = { run = function(l, pa, e)
        local by = push(l, pa, e)
        A.add(l, 'void', 14 * PX, 5 * PX, { areaLeft = 1, areaRight = 1, areaUp = 1, areaDown = 1 })
        l.liveEntities[#l.liveEntities].x0, l.liveEntities[#l.liveEntities].x1 = 13 * PX, 15 * PX
        l.liveEntities[#l.liveEntities].y0, l.liveEntities[#l.liveEntities].y1 = 1 * PX, 9 * PX
        moveTo(e, 14, 6)
        return 'void', by
    end },
    block   = { put = { { 8, 9, TileCodec.encode(TILE_BREAKABLE) } }, row = 8, run = function(l, pa, e) l:playerHitTile(8, 9, 'pound', pa); return 'block', true end },
    special = { run = function(l, pa, e) if e.onSpecialHit then e:onSpecialHit(1, pa, 1) end; return 'special', true end },
    frozen  = { run = function(l, pa, e) if e:freeze(5) then A.fallOn(l, pa, e) end; return 'shatter', true end },
    frozen_impact = { run = function(l, pa, e) if e:freeze(5) then A.poundNear(l, pa, e, 0) end; return 'shatter', true end },
}
local ORDER = { 'stomp', 'pound', 'impact', 'blast', 'thunder', 'roll', 'beetle', 'snowball', 'plant', 'lava', 'spikes', 'void',
                'block', 'special', 'frozen', 'frozen_impact' }

return function(T)
    local Types = require 'src/world/entities/base/EntityTypes'
    local bad, n, dead, byCause = {}, 0, 0, {}
    math.randomseed(3)
    for _, def in ipairs(Types.list) do
        local id = def.name
        if def.category == 'Enemigos' and not def.boss and (not os.getenv('TYPE') or os.getenv('TYPE') == id) then
            for _, way in ipairs(ORDER) do
                if not os.getenv('WAY') or os.getenv('WAY') == way then
                    local w = WAYS[way]
                    local level, es, pa = A.room(W, H, w.put, { { type = id, col = 8, row = w.row or 9, props = { pauses = false } } })
                    local e = es[1]
                    A.step(level, 25)
                    local cause, authored
                    local log = A.listen(function()
                        cause, authored = w.run(level, pa, e)
                        A.step(level, 70, function() return A.dead(e) and not e.shotsLive end)
                    end)
                    local died, kills = A.dead(e), A.kills(log, e)
                    n = n + 1
                    local good
                    if died then
                        dead = dead + 1
                        byCause[cause] = (byCause[cause] or 0) + 1
                        local k = kills[1]
                        good = #kills == 1 and k.data.cause == cause and k.by == (authored and pa or nil)
                    else good = #kills == 0 end
                    if os.getenv('LOG') or not good then
                        local s = {}
                        for _, k in ipairs(kills) do s[#s + 1] = ('%s/%s'):format(tostring(k.data.cause), k.by == pa and 'él' or k.by and 'otro' or 'nadie') end
                        local line = ('%s·%s: %s (%s), avisos: %s; se espera %s/%s'):format(id, way, died and 'muere' or 'aguanta', tostring(e.state),
                            #s > 0 and table.concat(s, ' ') or 'ninguno', cause, authored and 'él' or 'nadie')
                        if os.getenv('LOG') then print('   ' .. (good and '' or '✗ ') .. line) end
                        if not good then bad[#bad + 1] = line end
                    end
                end
            end
            T.frames(1)
        end
    end
    local seen = {}
    for c, k in pairs(byCause) do seen[#seen + 1] = c .. ' ' .. k end
    table.sort(seen)
    local short = #bad > 6 and (table.concat(bad, ' · ', 1, 6) .. (' … y %d más'):format(#bad - 6)) or table.concat(bad, ' · ')
    T.check('muertes', #bad == 0 and dead > 0, #bad == 0 and ('%d pruebas, %d muertes: %s'):format(n, dead, table.concat(seen, ', ')) or short)
end
