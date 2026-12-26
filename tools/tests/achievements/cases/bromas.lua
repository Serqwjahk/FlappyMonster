-- LAS DE BROMA DE AVENTURA: la regla sola, con sus límites, y cada una de verdad en una sala a medida o en su nivel, con lo
-- más parecido que no la da. ONLY_DEED=id: solo esa (de las jugadas)
local PX = TILE_PX
local TileCodec = require 'src/world/tiles/TileCodec'
return function(T)
    local A = require 'src/achievements/Achievements'
    local Rules = require 'src/achievements/Rules'
    local PA = require 'src/player/PlayerAdventure'
    local R = require('sala')(T)
    local bad, n, done = {}, 0, {}
    local function same(what, a, b) n = n + 1; if a ~= b then bad[#bad + 1] = ('%s: %s en vez de %s'):format(what, tostring(a), tostring(b)) end end

    -- ── La regla sola ──
    local pa, other
    local function rules()
        local got = { deed = {}, count = {}, mark = {} }
        pa, other = { x = 0, y = 0, onGround = false }, {}
        local r = Rules.new(pa, {
            deed = function(id) got.deed[id] = true end,
            count = function(k, x) got.count[k] = (got.count[k] or 0) + (x or 1) end,
            mark = function(s, v) got.mark[s] = got.mark[s] or {}; got.mark[s][v] = true end })
        return r, got
    end
    local function died(d) local r, g = rules(); r:fact('died', pa, d); return g end
    same('punto de control a 2,9 s', died({ kind = 'fall', sinceCheckpoint = 2.9 }).deed.checkpoint, true)
    same('punto de control a 3,1 s', died({ kind = 'fall', sinceCheckpoint = 3.1 }).deed.checkpoint, nil)
    same('sin punto de control', died({ kind = 'fall' }).deed.checkpoint, nil)
    same('a 4,9 casillas', died({ kind = 'fall', toGoal = 4.9 }).deed.tan_cerca, true)
    same('a 5 casillas', died({ kind = 'fall', toGoal = 5 }).deed.tan_cerca, nil)
    do
        local r, g = rules()
        r:fact('died', pa, { kind = 'explosion', author = other })
        same('la bomba de otro', g.deed.fuego_amigo, nil)
        r:fact('died', pa, { kind = 'explosion' })
        same('la bomba de nadie', g.deed.fuego_amigo, nil)
        r:fact('died', pa, { kind = 'explosion', author = pa })
        same('su bomba', g.deed.fuego_amigo, true)
        r:fact('died', other, { kind = 'fall' }); r:fact('died', pa, { kind = 'hit' })
        same('muertes', g.count.deaths, 4)
        local k = 0
        for _ in pairs(g.mark.causes or {}) do k = k + 1 end
        same('formas (la desconocida no es una)', k, 1)
    end
    do
        local r, g = rules()
        for _ = 1, 9 do r:fact('tramp', pa); r:step(1 / 60, {}) end
        pa.onGround = true; r:step(1 / 60, {}); pa.onGround = false
        for _ = 1, 9 do r:fact('tramp', pa); r:step(1 / 60, {}) end
        same('9 rebotes, el suelo y 9 más', g.deed.boing, nil)
        r:fact('died', pa, { kind = 'fall' })
        local function up(k) for _ = 1, k do r:fact('tramp', pa); r:fact('tramp', pa); r:step(1 / 60, {}) end end   -- (dos pasadas de choques en un paso: un rebote)
        up(9)
        same('9, morir y 9', g.deed.boing, nil)
        up(1)
        same('10 seguidos', g.deed.boing, true)
    end
    do
        local r, g = rules()
        for _ = 1, 24 do r:fact('gummy_lost', nil) end
        same('24 Gummies del camino', g.count.gummies_lost, 24)
    end
    do
        local r, g = rules()
        r:fact('gasp', pa, { left = 1 }); same('respirar con 1 s', g.deed.aire, nil)
        r:fact('gasp', pa, { left = 0.9 }); same('respirar con 0,9 s', g.deed.aire, true)
        r:fact('duel', pa, { acc = 0.949, won = true }); r:fact('duel', pa, { acc = 0.97, won = false }); r:fact('duel', other, { acc = 1, won = true })
        same('duelo al 94,9 %, o perdido', g.deed.duelo_ritmo, nil)
        r:fact('duel', pa, { acc = 0.95, won = true }); same('duelo al 95 %', g.deed.duelo_ritmo, true)
    end
    do
        local r, g = rules()
        local c = { typeName = 'claudio', alive = true, x = 1.9 * PX, y = 0 }
        local lv = { entities = { { type = 'claudio' } }, liveEntities = { c } }
        local function near(s, d) c.x = d * PX; for _ = 1, s * 60 do r:step(1 / 60, lv) end end
        near(4.8, 1.9); near(0.1, 2.2); near(4.8, 1.9)
        same('Claudio, 4,8 s dos veces', g.deed.claudio, nil)
        near(1, 1.9); same('Claudio, 5 s', g.deed.claudio, true)
    end

    -- ── De verdad ──
    T.fast = 4
    local only = os.getenv('ONLY_DEED')
    -- (`miss`: lo parecido; se juega antes y no la da)
    local function deed(id, play, miss)
        if only and only ~= id then return end
        T.reset()
        if miss then
            local why = miss('story'); T.wait(0.5); R.release()
            if A.has(id) then bad[#bad + 1] = id .. ' sale con lo que no es' end
            if why then bad[#bad + 1] = id .. ', lo parecido: ' .. tostring(why) end
        end
        T.reset()
        local why = play('story')
        T.untilTrue(function() return A.has(id) end, 5)
        R.release()
        if A.has(id) then done[#done + 1] = id else bad[#bad + 1] = id .. ' no sale' .. (why and ' (' .. tostring(why) .. ')' or '') end
        gStateMachine:change('title'); T.frames(3)
    end
    local UP = { present = true, dir = TileCodec.DIR_UP }
    local SPIKES = TileCodec.encode(0, false, { nil, nil, UP, UP })
    local function dead(st, s) return not T.untilTrue(function() return st.stats.deaths > 0 end, s or 6) and 'no muere' or nil end
    local function spikesAt(c) return { c, 11, SPIKES } end

    -- lanzado por una catapulta (Scale la marca así: HardLaunch.mark) contra un techo; un trampolín, no
    local HL = require 'src/world/systems/HardLaunch'
    local function ceiling(mark) return function(m)
        local put = {}
        for c = 2, 11 do put[#put + 1] = { c, 7, 1 } end
        local st, p = R.arena(12, { 5, 11 }, {}, put, m)
        T.wait(0.3); p:launch(0, -1100); if mark then HL.mark(p) end
        T.wait(0.6)
    end end
    deed('techo', ceiling(true), ceiling(false))

    deed('pinguino', function(m)
        local st, p, es = R.arena(40, { 6, 8 }, { { type = 'penguin', col = 6, row = 11, props = { speed = 0, movement = 'static' } } }, nil, m)
        if not T.untilTrue(function() return es[1].state == 'dazed' end, 3) then return 'no lo tumba: ' .. tostring(es[1].state) end
        if not T.untilTrue(function() return es[1].state == 'sled' end, 3) then return 'no se monta: ' .. tostring(es[1].state) end
    end, function(m)
        local st, p, es = R.arena(40, { 6, 8 }, { { type = 'penguin', col = 6, row = 11, props = { speed = 0, movement = 'static' } } }, nil, m)
        if not T.untilTrue(function() return es[1].state == 'sled' end, 5) then return 'no se monta' end
        T.wait(2); T.hold('move_left', true); R.jump(0.3); T.wait(4)          -- (se baja a medias)
    end)

    local toll = { type = 'door', col = 8, row = 11, props = { source = 'toll', width = 1, height = 3 } }
    deed('sombrero', function(m)
        local st, p = R.arena(14, { 4, 11 }, { toll }, nil, m)
        p:wearHelmet(); T.hold('move_right', true); T.wait(1.5)
    end, function(m)
        local st, p = R.arena(14, { 4, 11 }, { toll, { type = 'helmet', col = 5, row = 11 } }, nil, m)     -- (en las manos)
        T.wait(0.3); T.press('grab'); T.frames(8)
        if not p.carrying then return 'no coge el casco' end
        T.hold('move_right', true); T.wait(1.5)
    end)

    local function breath(left) return function(m)
        local put = {}
        for r = 8, 11 do for c = 2, 11 do put[#put + 1] = { c, r, TILE_WATER } end end
        local st, p = R.arena(12, { 5, 11 }, {}, put, m)
        T.wait(0.3)
        if p.drownPhase == 'none' then return 'no está bajo el agua' end
        p.drownPhase, p.drownAudT = 'drowning', PA.DROWN_AUDIO_DUR - left
        p.y = 7 * PX - 20; p.vy = -300                                       -- (sale a respirar)
        T.untilTrue(function() return p.drownPhase == 'none' end, 1)
    end end
    deed('aire', breath(0.6), breath(1.6))

    local check = { type = 'checkpoint', col = 6, row = 11 }
    deed('checkpoint', function(m)
        local st, p = R.arena(16, { 4, 11 }, { check }, { spikesAt(9), spikesAt(10) }, m)
        p.hp = 1; T.hold('move_right', true); return dead(st)
    end, function(m)
        local st, p = R.arena(16, { 4, 11 }, { check }, { spikesAt(9), spikesAt(10) }, m)
        p.hp = 1; R.walk(p, 7); T.wait(3.2); T.hold('move_right', true); return dead(st)
    end)
    local function goalAt(c) return function(m)
        local st, p = R.arena(24, { 4, 11 }, {}, { spikesAt(7), spikesAt(8), { c, 11, TileCodec.encode(TILE_FINISH) } }, m)
        p.hp = 1; T.hold('move_right', true); return dead(st)
    end end
    deed('tan_cerca', goalAt(10), goalAt(14))

    -- (la lanza contra la pared de al lado y se queda ahí)
    local function ownBomb(p)
        p.hp = 1; T.wait(0.2)
        if not R.throw(p) then return 'no la coge' end
        T.hold('move_right', true)
    end
    deed('fuego_amigo', function(m)
        local st, p = R.arena(12, { 7, 11 }, { { type = 'bombobject', col = 8, row = 11, props = { fuseTime = 1.2 } } }, nil, m)
        return ownBomb(p) or dead(st)
    end, function(m)
        -- (la enciende una caja que cae: no es de nadie)
        local st, p, es = R.arena(14, { 8, 11 }, { { type = 'bombobject', col = 9, row = 11, props = { fuseTime = 1 } } }, nil, m)
        p.hp = 1; T.wait(0.2); require('src/world/entities/base/BombCore').light(es[1], 1); return dead(st)
    end)

    deed('causas', function(m)
        local ways = {
            { 'spikes', {}, { spikesAt(7), spikesAt(8) } },
            { 'lava', {}, { { 7, 12, TileCodec.encode(TILE_DANGER) }, { 8, 12, TileCodec.encode(TILE_DANGER) }, { 9, 12, TileCodec.encode(TILE_DANGER) } } },
            { 'fall', { { type = 'void', col = 7, row = 11, props = { corner = { col = 9, row = 12 } } } }, { { 7, 12, 0 }, { 8, 12, 0 }, { 9, 12, 0 } } },
            { 'enemy', { { type = 'gummy', col = 8, row = 11, props = { movement = 'static' } } } },
            { 'explosion', { { type = 'bombobject', col = 5, row = 11, props = { fuseTime = 1.2 } } }, nil, ownBomb },
        }
        for _, w in ipairs(ways) do
            local st, p = R.arena(14, { 4, 11 }, w[2], w[3], m)
            p.hp = 1
            if w[4] then w[4](p) else T.hold('move_right', true) end
            if dead(st) then return 'no muere de ' .. w[1] end
            R.release()
            if st.deathCause.kind ~= w[1] then return ('de %s en vez de %s'):format(st.deathCause.kind, w[1]) end
            gStateMachine:change('title'); T.frames(3)
        end
        if A.has('causas') then return 'sale con 5' end
        local st, p = R.arena(14, { 4, 11 }, {}, nil, m)
        st.levelTime = 1e6; return dead(st)                                  -- (la 6.ª: el tiempo)
    end)

    deed('perdon_gummy', function(m)
        A.count('gummies_lost', 24)
        local st, p, es = R.arena(16, { 14, 11 }, { { type = 'trailgummy', col = 4, row = 11, props = { dir = 'right', id = 1 } } }, { spikesAt(8) }, m)
        T.wait(0.3); es[1].state = 'walk'                                    -- (como al cambiar su Activador)
        if not T.untilTrue(function() return es[1].state == 'boom' end, 6) then return 'no explota: ' .. tostring(es[1].state) end
    end, function(m)
        A.count('gummies_lost', 24)
        local st, p, es = R.arena(16, { 14, 11 }, { { type = 'trailgummy', col = 4, row = 11, props = { dir = 'right', id = 1 } } }, nil, m)
        T.wait(0.3); es[1]:boom()                                            -- (esperando en su madriguera: no se ha perdido)
    end)

    -- rebotar en el sitio, en un trampolín; al 9.º se aparta (lo parecido)
    local function bounces(k) return function(m)
        local st, p, es = R.arena(16, { 6, 6 }, { { type = 'trampoline', col = 6, row = 11, props = { dir = 'up' } } }, nil, m)
        local c, wasUp = 0, false
        T.untilTrue(function()
            if p.vy < -200 and not wasUp then c = c + 1 end
            wasUp = p.vy < -200
            if c < k then return false end
            T.hold('move_right', true)
            return p.onGround
        end, 40)
        R.release(); T.wait(0.5)
        return c ~= k and (c .. ' rebotes') or nil
    end end
    deed('boing', bounces(10), bounces(9))

    T.fast = 30
    deed('quieto', function(m)
        local st, p = R.arena(14, { 5, 11 }, {}, nil, m)
        T.wait(119)
        if A.has('quieto') then return 'sale antes' end
        T.wait(3)
    end, function(m)
        local st, p = R.arena(14, { 5, 11 }, {}, nil, m)
        T.wait(70); gStateMachine:push('pause'); T.wait(60); gStateMachine:pop(); T.wait(40)      -- (con la pausa en medio)
        if T.top() ~= st then return 'no vuelve de la pausa' end
        T.press('jump'); T.wait(100)                                         -- (y pulsar algo empieza de nuevo)
    end)
    T.fast = 4
    deed('claudio', function(m)
        gStateMachine:change('adventure', { level = 'assets/levels/tutorial.json', returnTo = 'title', noCard = true, counts = m })
        local st = T.level()
        local c
        for _, e in ipairs(st.enemies) do if e.typeName == 'claudio' then c = e end end
        if not c then return 'no está' end
        st.player.x, st.player.y = 155 * PX, 9 * PX - 40; st.player:settle(st.level); st:updateCamera(0)      -- (subido a su plataforma)
        T.wait(4)
        if A.has('claudio') then return 'sale antes' end
    end)
    love.filesystem.remove('arena_logros.json')
    T.check('bromas', #bad == 0 and (#done == 12 or only ~= nil), #bad == 0 and ('%d reglas; jugadas: %s'):format(n, table.concat(done, ', ')) or table.concat(bad, ' · '))
    T.reset()
end
