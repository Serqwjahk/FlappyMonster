-- LAS DE COMBATE DE VERDAD: el nivel de siempre (AdventureState) con una sala hecha a medida para cada una, jugada con
-- BOTONES (andar, saltar, coger y lanzar, ground pound). Y lo que no debe darla: el mismo golpe en un nivel que no cuenta
-- ONLY_DEED=bomba: solo esa
local TileCodec = require 'src/world/tiles/TileCodec'
local PX = TILE_PX
return function(T)
    local A = require 'src/achievements/Achievements'
    local C = require 'src/achievements/Catalog'
    local UP = { present = true, dir = TileCodec.DIR_UP }
    local SPIKES = TileCodec.encode(0, false, { nil, nil, UP, UP })
    local function code(id) return TileCodec.encode(id) end
    local still = { movement = 'static', pauses = false }
    local bad, done = {}, {}
    T.fast = 4

    -- sala de W×12 con suelo (la fila 12) → el estado, el jugador, sus entidades
    local function arena(W, start, ents, put, counts)
        local tiles = {}
        for r = 1, 12 do tiles[r] = {}; for c = 1, W do tiles[r][c] = (r == 12 or c == 1 or c == W) and 1 or 0 end end
        for _, p in ipairs(put or {}) do tiles[p[2]][p[1]] = p[3] end
        love.filesystem.write('arena_logros.json', require('libs/json').encode({ name = 'arena', width = W, height = 12, playerStart = start, tiles = tiles,
            entities = ents, foliage = {}, vents = {} }))
        gStateMachine:change('adventure', { level = 'arena_logros.json', returnTo = 'title', noCard = true, counts = counts })
        local st = T.level()
        return st, st.player, st.enemies
    end
    local function release() for _, k in ipairs({ 'move_left', 'move_right', 'run', 'crouch', 'jump' }) do T.hold(k, nil) end end
    -- anda hasta la columna `c` (el centro de la casilla), o hasta `stop()`
    local function walk(pa, c, stop, secs)
        local x = (c - 0.5) * PX
        local ok = T.untilTrue(function()
            T.hold('move_right', pa.x < x - 5); T.hold('move_left', pa.x > x + 5)
            return math.abs(pa.x - x) <= 6 or (stop and stop())
        end, secs or 6)
        release(); T.frames(12)
        return ok
    end
    local function face(pa, d) T.hold(d > 0 and 'move_right' or 'move_left', true); T.frames(2); release(); T.frames(6); return pa.facing == d end
    local function throw(pa) T.press('grab'); T.frames(8); local ok = pa.carrying ~= nil; T.press('grab'); return ok end
    local function jump(secs) T.hold('jump', true); T.press('jump'); T.wait(secs or 0.3); T.hold('jump', nil) end

    local function deed(id, play, more)
        if os.getenv('ONLY_DEED') and os.getenv('ONLY_DEED') ~= id then return end
        T.reset()
        local why = play('story')
        local lastLog = 0
        T.untilTrue(function()
            if os.getenv('LOG') and T.level() then
                lastLog = lastLog + 1
                if lastLog % 10 == 0 then
                    local st, o = T.level(), {}
                    for _, e in ipairs(st.enemies) do o[#o + 1] = ('%s %.1f,%.1f %s'):format(e.typeName, e.x / PX + 0.5, e.y / PX + 0.5, tostring(e.state)) end
                    print(id, ('yo %.1f,%.1f'):format(st.player.x / PX + 0.5, st.player.y / PX + 0.5), table.concat(o, ' | '))
                end
            end
            for _, m in ipairs(more or {}) do if not A.has(m) then return false end end
            return A.has(id)
        end, 6)
        release()
        if not A.has(id) then bad[#bad + 1] = id .. ' no sale' .. (why and ' (' .. tostring(why) .. ')' or '')
        else done[#done + 1] = id end
        for _, m in ipairs(more or {}) do if not A.has(m) then bad[#bad + 1] = m .. ' no sale con ' .. id end end
        -- (lo mismo donde no cuenta)
        T.reset()
        play(nil); T.wait(2); release()
        if A.sum() > 0 then bad[#bad + 1] = id .. ' sale en un nivel que no cuenta' end
        gStateMachine:change('title'); T.frames(3)
    end
    local function gummy(c, r, props) return { type = 'gummy', col = c, row = r or 11, props = props or still } end

    deed('bomba_doble', function(n)
        local st, pa = arena(20, { 3, 11 }, { { type = 'bombobject', col = 5, row = 11, props = { fuseTime = 1.2 } }, gummy(8), gummy(9) }, nil, n)
        walk(pa, 4); face(pa, 1)
        return not throw(pa) and 'no la coge'
    end, { 'bomba' })
    deed('caja_trueno', function(n)
        local st, pa = arena(20, { 3, 11 }, { { type = 'thunder_crate', col = 5, row = 11 }, gummy(8) }, nil, n)
        walk(pa, 4); face(pa, 1)
        return not throw(pa) and 'no la coge'
    end)
    deed('escarabajo_lanzado', function(n)
        local st, pa, es = arena(20, { 4, 6 }, { { type = 'beetle', col = 4, row = 11, props = { movement = 'static' } }, gummy(8) }, nil, n)
        T.untilTrue(function() return es[1].state == 'onback' and pa.onGround end, 4)
        walk(pa, es[1].x / PX + 0.5 - 0.6); face(pa, 1)
        return not throw(pa) and 'no lo coge'
    end)
    deed('bola_nieve', function(n)
        local st, pa, es = arena(20, { 4, 6 }, { { type = 'snowball', col = 4, row = 11, props = { movement = 'static', leaves = 'always' } }, gummy(7) }, nil, n)
        local ball
        T.untilTrue(function() for _, e in ipairs(st.enemies) do if e.typeName == 'snowball_ball' and e.alive then ball = e end end return ball and pa.onGround end, 4)
        if not ball then return 'no deja bola' end
        walk(pa, ball.x / PX + 0.5 - 0.6); face(pa, 1)
        return not throw(pa) and 'no la coge'
    end)
    local function beetleTo(ents, put) return function(n)
        local list = { { type = 'beetle', col = 4, row = 11, props = { movement = 'static' } } }
        for _, e in ipairs(ents) do list[#list + 1] = e end
        local st, pa, es = arena(20, { 4, 6 }, list, put, n)
        T.untilTrue(function() return es[1].state == 'onback' and pa.onGround end, 4)
        walk(pa, es[1].x / PX + 0.5 - 0.6); face(pa, 1)
        return not throw(pa) and 'no lo coge'
    end end
    deed('a_la_lava', beetleTo({}, { { 8, 12, code(TILE_DANGER) }, { 9, 12, code(TILE_DANGER) }, { 10, 12, code(TILE_DANGER) }, { 11, 12, code(TILE_DANGER) } }))
    deed('a_los_pinchos', beetleTo({}, { { 8, 11, SPIKES }, { 9, 11, SPIKES }, { 10, 11, SPIKES }, { 11, 11, SPIKES } }))
    deed('planta_come', beetleTo({ { type = 'carnivoreplant', col = 9, row = 11 } }))
    deed('planta_bomba', function(n)
        local st, pa = arena(20, { 3, 11 }, { { type = 'bombobject', col = 5, row = 11 }, { type = 'carnivoreplant', col = 9, row = 11 } }, nil, n)
        walk(pa, 4); face(pa, 1)
        return not throw(pa) and 'no la coge'
    end, { 'bomba' })
    deed('planta_escape', function(n)
        local st, pa = arena(20, { 3, 11 }, { { type = 'carnivoreplant', col = 8, row = 11 } }, nil, n)
        walk(pa, 7.4, function() return pa.gulped end)
        if not T.untilTrue(function() return pa.gulped end, 4) then return 'no se lo traga' end
        for _ = 1, 14 do T.press('jump') end
    end)
    deed('rodillo_strike', function(n)
        local st, pa, es = arena(22, { 4, 6 }, { { type = 'rollbug', col = 4, row = 11, props = { movement = 'static' } }, gummy(11), gummy(13) }, nil, n)
        T.untilTrue(function() return es[1].state == 'ball' and pa.onGround end, 4)
        if es[1].state ~= 'ball' then return 'no se enrosca' end
        walk(pa, pa.x > es[1].x and 3 or 3)                             -- (a su izquierda; si pasa por él, ya la patea)
        T.hold('move_right', true); T.wait(1)
    end)
    deed('sin_suelo', function(n)
        local st, pa = arena(14, { 6, 11 }, { gummy(6, 8) }, { { 6, 9, code(TILE_BREAKABLE) }, { 5, 9, 1 }, { 7, 9, 1 } }, n)
        T.wait(0.3); jump(0.4)
    end)
    deed('racha', function(n)
        -- (cuatro en fila: tras el rebote de cada uno, un salto en el aire hasta el siguiente)
        local st, pa = arena(20, { 4, 6 }, { gummy(4), gummy(6), gummy(8), gummy(10) }, nil, n)
        local last = 0
        T.untilTrue(function()
            local target
            for _, e in ipairs(st.enemies) do if e.typeName == 'gummy' and e.state ~= 'dead' and e.alive and (not target or e.x < target.x) then target = e end end
            if not target or pa.dying then return true end
            T.hold('move_right', pa.x < target.x - 6); T.hold('move_left', pa.x > target.x + 6)
            local k = pa.stompChain or 0
            T.hold('jump', k > 0)
            if k > last then last = k; T.press('jump') end
        end, 6)
    end)
    deed('traca', function(n)
        local st, pa = arena(20, { 4, 11 }, { gummy(10), gummy(11), gummy(12), gummy(13) }, { { 6, 11, code(TILE_FINISH) } }, n)
        T.hold('move_right', true); T.untilTrue(function() return st.won end, 4)
        T.hold('move_right', nil)
    end)
    -- el ladrón, en su nivel de verdad: los tres pisotones, uno por etapa (hasta él se le lleva)
    local function thief(die) return function(n)
        gStateMachine:change('adventure', { level = 'assets/levels/canon_trampolines.json', returnTo = 'title', noCard = true, counts = n })
        local st = T.level()
        local pa, th = st.player
        for _, e in ipairs(st.enemies) do if e.typeName == 'flagthief' then th = e end end
        if not th then return 'no hay ladrón' end
        T.frames(5)
        pa.x, pa.y = th.x - 4 * PX, th.y; pa.vx, pa.vy = 0, 0         -- (delante de la meta: se la lleva)
        T.untilTrue(function() return th.state ~= 'guard' end, 4)
        if die then pa.invT = 0; pa:die(nil, true); T.untilTrue(function() return not pa.dying and not st.respawning end, 8) end
        T.untilTrue(function()
            th.dormant = nil
            pa.invT = 3
            if th:canBeStomped() and th.state ~= 'dazed' then pa.x, pa.y, pa.vx, pa.vy = th.x, th.y - th.outerH / 2 - 40, 0, 300 end
            return th.state == 'drop' or th.leaving
        end, 40)
        return not (th.state == 'drop' or th.leaving) and ('va por ' .. tostring(th.caught) .. ', ' .. tostring(th.state))
    end end
    deed('ladron', thief(false))
    if not os.getenv('ONLY_DEED') or os.getenv('ONLY_DEED') == 'ladron' then
        T.reset(); thief(true)('story'); T.wait(1)
        if A.has('ladron') then bad[#bad + 1] = 'ladron sale habiendo muerto' end
        gStateMachine:change('title'); T.frames(3)
    end
    -- dos bombas, dos enemigos: `bomba`, pero no la doble
    if not os.getenv('ONLY_DEED') then
        T.reset()
        local B = { fuseTime = 1.2, killRadius = 1, hurtRadius = 1.2, pushRadius = 1.2 }
        local st, pa = arena(30, { 3, 11 }, { { type = 'bombobject', col = 5, row = 11, props = B }, gummy(12), { type = 'bombobject', col = 20, row = 11, props = B }, gummy(27) }, nil, 'story')
        walk(pa, 4); face(pa, 1); throw(pa); T.wait(2.5)
        st.player.x = 19 * PX - 40; T.frames(20); face(pa, 1); throw(pa); T.wait(2.5)
        local k = 0
        for _, e in ipairs(st.enemies) do if e.typeName == 'gummy' then k = k + 1 end end
        if A.has('bomba_doble') or (k == 0 and not A.has('bomba')) then bad[#bad + 1] = 'dos bombas dan la doble' end
        -- las cuentas: se guardan al dejar el nivel, también sin terminarlo
        local before = A.progress('vencidos_1000')
        gStateMachine:change('title'); T.frames(3)
        A.load()
        if A.progress('vencidos_1000') ~= before or (2 - k) ~= before then bad[#bad + 1] = ('vencidos: %d al salir, %d guardados, %d muertos'):format(before, A.progress('vencidos_1000') or -1, 2 - k) end
    end
    love.filesystem.remove('arena_logros.json')
    T.check('real', #bad == 0 and (#done >= 13 or os.getenv('ONLY_DEED') ~= nil), #bad == 0 and (#done .. ' jugadas con botones: ' .. table.concat(done, ', ')) or table.concat(bad, ' · '))
    T.reset()
end
