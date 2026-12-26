-- TRES SEGUNDOS: empujado por un jugador y muerto en la lava a los 2,9 s, es suyo; a los 3,1 s, de nadie. Los empujones
-- que cuentan: el ground pound cercano, la explosión de su bomba, el pisotón que no mata y el rebote en su casco
local A = require 'arena'
local TileCodec = require 'src/world/tiles/TileCodec'
local PX = TILE_PX
return function(T)
    local PUSH = {
        { 'ground pound', 'gummy', function(l, pa, e) A.poundNear(l, pa, e, -PX) end },
        { 'su bomba', 'gummy', function(l, pa, e)
            A.throw(l, pa, A.bomb(l, 0, 0), e.x + 3 * PX, e.y, 1)
            A.step(l, 30, function() return e.state == 'stunned' end)
        end },
        { 'pisotón que tumba', 'penguin', function(l, pa, e) A.fallOn(l, pa, e) end },
        { 'casco', 'gummy', function(l, pa, e)
            local pb, ib = pa:getOuterBounds(), e:getInnerBounds()
            pa.x, pa.y, pa.vx, pa.vy = e.x, pa.y + ib.y + ib.h - 6 - pb.y, 0, 0; pa.prevY = pa.y
            pa.helmet, e.props.onTouch = 'casco', 'hurt'
            e.vy = 300
            assert(require('src/world/entities/Entities').interactions.check(pa, e) == 'headbonk', 'no le cae en el casco')
            require('src/world/entities/Entities').interactions.run(pa, { e }, {})
        end },
        { 'la Balanza como catapulta', 'gummy', function(l, pa, e)
            local sc = A.add(l, 'scale', 6 * PX, 8 * PX)
            A.step(l, 4)
            local a, b = sc.pans[1], sc.pans[2]
            local bb = b:getOuterBounds()
            e.x, e.y, e.vx, e.vy, e.onGround = bb.x + bb.w / 2, bb.y - e.outerH / 2, 0, 0, true
            pa.standBody, pa.gpLanded, pa.gpZoneDone, pa.onGround, pa.invT = a, true, false, true, 9
            pa.x, pa.y = a:getOuterBounds().x, a:getOuterBounds().y - 30
            require('src/world/entities/Entities').interactions.run(pa, { sc }, {})
            assert(e.state == 'launched', 'la balanza no lo lanza')
        end },
        { 'dejarlo junto a la lava', 'beetle', function(l, pa, e) e:flipOver(0); A.Carry.pickUp(pa, e); A.Carry.putDown(pa, e, l); e.state = 'onback' end },
    }
    local bad = {}
    for _, p in ipairs(PUSH) do
        for _, secs in ipairs({ 2.9, 3.1 }) do
            local lava = TileCodec.encode(TILE_DANGER)
            local level, es, pa = A.room(18, 10, { { 14, 9, lava }, { 14, 8, lava } }, { { type = p[2], col = 7, row = 9, props = { pauses = false } } })
            local e = es[1]
            A.step(level, 6)
            local log = A.listen(function()
                p[3](level, pa, e)
                A.step(level, math.floor(secs * 60) - 2)
                e.x, e.y = 13.5 * PX, 7.5 * PX
                A.step(level, 3, function() return A.dead(e) end)
            end)
            local k = A.kills(log, e)[1]
            local want = secs < 3 and pa or nil
            if not A.dead(e) or not k or k.by ~= want or k.data.cause ~= 'lava' then
                bad[#bad + 1] = ('%s, %.1f s: %s'):format(p[1], secs, not A.dead(e) and 'no muere' or not k and 'sin aviso' or
                    tostring(k.data.cause) .. (k.by and ' con autor' or ' sin autor'))
            end
        end
    end
    T.check('tres_segundos', #bad == 0, #bad == 0 and ('%d empujones: a los 2,9 s suyo, a los 3,1 s de nadie'):format(#PUSH) or table.concat(bad, ' · '))
end
