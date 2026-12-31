-- LA NOTA NO CAMBIA: diez niveles de verdad jugados siempre igual — el mismo cazador, la misma semilla — dan los mismos
-- vencidos (stats.kills), los mismos puntos y la misma nota que ANTES de que el juego supiera quién mató a quién (las
-- cifras de abajo se apuntaron con la 0.6.79). El cazador va de enemigo en enemigo y a cada uno le toca una manera:
-- pisotón, ground pound, explosión, ráfaga, bloque roto y congelado y pisado.
--   RECORD=1   escribe la tabla de cifras de ahora (solo si la nota cambia a propósito)
local BEFORE = {
    valle_soleado = { 12, 14, 105, 78 },
    jardin_gummies = { 25, 36, 245, 78 },
    ladera_del_alud = { 9, 17, 95, 73 },
    pradera_explosiva = { 10, 12, 100, 80 },
    cavernas_cristal = { 19, 32, 210, 74 },
    caldera_roja = { 10, 14, 105, 76 },
    cumbres_escarcha = { 14, 23, 125, 74 },
    fabrica_morteros = { 5, 19, 40, 69 },
    jungla_colgante = { 14, 33, 120, 71 },
    observatorio_estelar = { 4, 24, 16, 68 },
}
return function(T)
    local Score, Explosions = require 'src/story/Score', require 'src/world/systems/Explosions'
    local LEVELS = { 'valle_soleado', 'jardin_gummies', 'ladera_del_alud', 'pradera_explosiva', 'cavernas_cristal', 'caldera_roja',
                     'cumbres_escarcha', 'fabrica_morteros', 'jungla_colgante', 'observatorio_estelar' }
    local PX = TILE_PX
    local WAYS = {
        function(e, pa) pa.x, pa.y, pa.vx, pa.vy = e.x, e.y - e.outerH / 2 - PX, 0, 420 end,
        function(e, pa) pa.x, pa.y, pa.vx, pa.vy = e.x, e.y - e.outerH / 2 - PX, 0, 420; pa.gpPhase, pa.gpT = 'fall', 0 end,
        function(e, pa, level) Explosions.blast(level, e.x, e.y, { kill = 1, hurt = 2, push = 3, safe = true }) end,
        function(e, pa) e:onSpecialHit(1, pa, 1) end,
        function(e, pa, level)
            local c, r = math.floor(e.x / PX) + 1, math.floor((e.y + e.outerH / 2 + 4) / PX) + 1
            if level:getDef(c, r).solid ~= false and c > 1 and r <= level.tileH then
                level:setTileRaw(c, r, require('src/world/tiles/TileCodec').encode(TILE_BREAKABLE))
                level:playerHitTile(c, r, 'pound', pa)
            end
        end,
        function(e, pa) if e.freeze then e:freeze(4) end; pa.x, pa.y, pa.vx, pa.vy = e.x, e.y - e.outerH / 2 - PX, 0, 420 end,
    }
    T.fast = 8
    -- (el reloj, el de la prueba: con el de verdad, la máquina ocupada daba 11, 12 o 13 vencidos en Valle Soleado)
    -- (y sin que nadie se vuelva a dormir — Sim, NAP_EVERY —: el cazador salta de una punta a otra del nivel, cosa que no hace
    --  nadie jugando, y los que deja lejos se quedaban quietos: un vencido más en Valle Soleado)
    local Sim = require 'src/world/systems/Sim'
    local naps = Sim.NAP_EVERY
    Sim.NAP_EVERY = math.huge
    local clock = love.timer.getTime
    love.timer.getTime = function() return T.clock end
    local bad, out = {}, {}
    for _, id in ipairs(LEVELS) do
        math.randomseed(7); love.math.setRandomSeed(7)
        gStateMachine:change('adventure', { level = 'assets/levels/' .. id .. '.json', noCard = true, returnTo = 'title' })
        local st = T.level()
        if not st then bad[#bad + 1] = id .. ' no entra'; break end
        math.randomseed(7); love.math.setRandomSeed(7)
        local pa, n = st.player, 0
        for _, e in ipairs({ unpack(st.enemies) }) do
            if e.def.category == 'Enemigos' and e.alive and not e.def.boss and T.top() == st and not st.won then
                n = n + 1
                e.dormant = nil
                pa.hp, pa.gpPhase = pa.hpMax, nil
                pa:grantInvulnerability(1.5)
                WAYS[(n - 1) % #WAYS + 1](e, pa, st.level)
                T.frames(40)
                if n >= 24 then break end
            end
        end
        st:win('finish'); T.frames(80)                        -- (y la traca de la meta: también suma vencidos)
        local r = st:result()
        local s = Score.level(r)
        local now = { r.kills, r.killable, st.score, s.rating }
        out[#out + 1] = ("    %s = { %d, %d, %d, %d },"):format(id, unpack(now))
        local was = BEFORE[id]
        if not was or table.concat(was, ' ') ~= table.concat(now, ' ') then
            bad[#bad + 1] = ('%s %s (antes %s)'):format(id, table.concat(now, ' '), was and table.concat(was, ' ') or '?')
        end
        gStateMachine:change('title'); T.frames(4)
    end
    love.timer.getTime, Sim.NAP_EVERY = clock, naps
    if os.getenv('RECORD') then print(table.concat(out, '\n')) end
    T.check('nota', #bad == 0, #bad == 0 and '10 niveles: los mismos vencidos, los mismos puntos, la misma nota' or table.concat(bad, ' · '))
end
