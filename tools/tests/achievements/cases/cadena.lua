-- EN CADENA: la bomba lanzada enciende otra; lo que mata cada una es del mismo jugador, pero son DOS explosiones (dos
-- `group`); lo que mata una sola, uno. Igual con un Bloque Trueno, y lo que rompe la explosión de su suelo es suyo
local A = require 'arena'
local TileCodec = require 'src/world/tiles/TileCodec'
local PX = TILE_PX
return function(T)
    local bad = {}
    local function run(what, chain, cause2)
        local P = { pauses = false }
        local level, es, pa = A.room(30, 10, nil, { { type = 'gummy', col = 5, row = 9, props = P }, { type = 'gummy', col = 6, row = 9, props = P },
                                                    { type = 'crabby', col = 14, row = 9, props = P } })
        A.step(level, 6)
        local log = A.listen(function()
            local first = A.bomb(level, 0, 0)
            local second = A.add(level, chain, first.x, first.y)
            second.x, second.y, second.onGround = 7 * PX, es[1].y, true
            A.throw(level, pa, first, 5.1 * PX, es[1].y, 1); first.vx = 0
            -- (la segunda sale pateada: el Crabby va a donde esté, cuando ya arde)
            A.step(level, 120, function()
                if not A.dead(es[3]) and (second.state == 'lit' or second.chainT) then es[3].x, es[3].y = second.x + 30, second.y end
                return A.dead(es[3])
            end)
        end)
        local g, c = A.kills(log, es[1]), A.kills(log, es[3])
        local ok = #g == 2 and #c == 1 and g[1].by == pa and g[2].by == pa and c[1].by == pa
            and g[1].data.group ~= nil and g[1].data.group == g[2].data.group and c[1].data.group ~= nil and c[1].data.group ~= g[1].data.group
            and g[1].data.cause == 'blast' and c[1].data.cause == cause2
        if not ok then bad[#bad + 1] = ('%s: %d + %d avisos, %s'):format(what, #g, #c, c[1] and tostring(c[1].data.cause) .. (c[1].by and ' con autor' or ' sin autor') or '-') end
    end
    run('bomba → bomba', 'bombobject', 'blast')
    run('bomba → Bomba viva', 'bomb', 'blast')
    run('bomba → Bloque Trueno', 'thunder_crate', 'thunder')
    -- el bloque que rompe su explosión, con un enemigo de pie encima y fuera del radio de la explosión
    do
        local level, es, pa = A.room(18, 14, { { 9, 8, TileCodec.encode(TILE_BREAKABLE) } }, { { type = 'gummy', col = 9, row = 7, props = { pauses = false, movement = 'static' } } })
        A.step(level, 6)
        local log = A.listen(function()
            A.throw(level, pa, A.bomb(level, 0, 0, 0.02), 8.5 * PX, 9.4 * PX, 1)
            level.liveEntities[2].vx, level.liveEntities[2].vy = 0, 0
            level.liveEntities[2].props.hurtRadius, level.liveEntities[2].props.pushRadius = 2, 2       -- (que no lo empuje antes)
            A.step(level, 10)
        end)
        local k = A.kills(log, es[1])
        if #k ~= 1 or k[1].by ~= pa or k[1].data.cause ~= 'block' then
            bad[#bad + 1] = ('bloque roto por la bomba: %d avisos, %s'):format(#k, k[1] and tostring(k[1].data.cause) .. (k[1].by and ' con autor' or ' sin autor') or '-')
        end
    end
    T.check('cadena', #bad == 0, #bad == 0 and 'la segunda explosión es del mismo jugador, y es otra explosión' or table.concat(bad, ' · '))
end
