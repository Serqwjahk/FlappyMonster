-- SALAS A MEDIDA jugadas con BOTONES: el nivel de siempre (AdventureState), escrito para la prueba, y lo que hacen las manos.
--   local R = require('sala')(T)
--   R.arena(ancho, { col, fila }, colocaciones, { { col, fila, tile }, … }, counts) → estado, jugador, entidades
--   R.walk(pa, col, parar, s)  R.face(pa, ±1)  R.throw(pa) (coge lo que tiene al lado y lo lanza)  R.jump(s)  R.release()
local PX = TILE_PX
return function(T)
    local R = {}
    -- sala de W×12 con suelo (la fila 12) → el estado, el jugador, sus entidades
    function R.arena(W, start, ents, put, counts)
        local tiles = {}
        for r = 1, 12 do tiles[r] = {}; for c = 1, W do tiles[r][c] = (r == 12 or c == 1 or c == W) and 1 or 0 end end
        for _, p in ipairs(put or {}) do tiles[p[2]][p[1]] = p[3] end
        love.filesystem.write('arena_logros.json', require('libs/json').encode({ name = 'arena', width = W, height = 12, playerStart = start, tiles = tiles,
            entities = ents, foliage = {}, vents = {} }))
        gStateMachine:change('adventure', { level = 'arena_logros.json', returnTo = 'title', noCard = true, counts = counts })
        local st = T.level()
        return st, st.player, st.enemies
    end
    function R.release() for _, k in ipairs({ 'move_left', 'move_right', 'run', 'crouch', 'jump' }) do T.hold(k, nil) end end
    -- anda hasta la columna `c` (el centro de la casilla), o hasta `stop()`
    function R.walk(pa, c, stop, secs)
        local x = (c - 0.5) * PX
        local ok = T.untilTrue(function()
            T.hold('move_right', pa.x < x - 5); T.hold('move_left', pa.x > x + 5)
            return math.abs(pa.x - x) <= 6 or (stop and stop())
        end, secs or 6)
        R.release(); T.frames(12)
        return ok
    end
    function R.face(pa, d) T.hold(d > 0 and 'move_right' or 'move_left', true); T.frames(2); R.release(); T.frames(6); return pa.facing == d end
    function R.throw(pa) T.press('grab'); T.frames(8); local ok = pa.carrying ~= nil; T.press('grab'); return ok end
    function R.jump(secs) T.hold('jump', true); T.press('jump'); T.wait(secs or 0.3); T.hold('jump', nil) end
    return R
end
