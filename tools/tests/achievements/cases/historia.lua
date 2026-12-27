-- LAS HAZAÑAS, EN LA HISTORIA: que se puedan hacer con lo que hay en los niveles de verdad (docs/design/achievements.md § Numbers
-- to check). Se entra desde el mapa, se pone al jugador cerca de donde empieza la jugada y, desde ahí, solo botones. Como una
-- persona: si no sale, se vuelve a intentar (TRIES). ONLY_DEED=id: solo esa · LOG=1: qué va pasando
return function(T)
    local A = require 'src/achievements/Achievements'
    local Run, Save, Worlds = require 'src/story/Run', require 'src/story/Save', require 'src/story/Worlds'
    local Carry = require 'src/world/systems/Carry'
    local R = require('sala')(T)
    local PX, LOG, only = TILE_PX, os.getenv('LOG'), os.getenv('ONLY_DEED')
    local TRIES = tonumber(os.getenv('TRIES')) or 16
    T.fast = 6
    local try = 1
    for i = 1, 3 do Save.delete(i) end
    T.reset()
    local d = Run.open(1, 'normal')
    local at = {}
    for w = 1, Worlds.count() do for k, n in ipairs(Worlds.nodes(w)) do d.done[n.id] = true; at[n.id] = { w, k } end end
    local function enter(id)
        if id == 'tutorial' then
            gStateMachine:change('adventure', require('src/states/story/TutorialOfferState').levelArgs('title'))
            return T.level()
        end
        d.lives = 30
        gStateMachine:change('story_map', { world = at[id][1], node = at[id][2] }); T.frames(2)
        T.top():_start(at[id][1], at[id][2])
        return T.level()
    end
    local function put(st, c, r)
        local pa = st.player
        pa.x, pa.y, pa.vx, pa.vy = (c - 0.5) * PX, (r - 1) * PX, 0, 0
        pa:settle(st.level); pa.spawnX, pa.spawnY = pa.x, pa.y
        local a = st.level.autoScroll                                        -- (con cámara automática: ella también, y sigue andando)
        if a then a.state, a.x = 'run', pa.x - 12 * PX end
        st.camSnap = true; st:updateCamera(0)
        T.wait((try - 1) % 8 * 0.25)                                             -- (cada intento, en otro momento)
        return pa
    end
    local function near(st, type, c, dist)
        local best
        for _, e in ipairs(st.enemies) do
            if e.typeName == type and e.alive and math.abs(e.x / PX + 0.5 - c) <= (dist or 1) and (not best or math.abs(e.x - c * PX) < math.abs(best.x - c * PX)) then best = e end
        end
        return best
    end
    local bad, done = {}, {}
    -- `play(st)` → por qué no ha salido (solo para LOG)
    local function deed(id, level, play)
        if only and only ~= id then return end
        for i = 1, TRIES do
            try = i
            math.randomseed(i); love.math.setRandomSeed(i)                   -- (el mismo azar en cada intento: la batería sale siempre igual)
            T.reset()
            local st = enter(level)
            local why = play(st)
            T.untilTrue(function() return A.has(id) or st.stats.deaths > 0 end, 4)
            R.release()
            local ok = A.has(id)
            if LOG then print(('   %s %d: %s %s'):format(id, try, ok and 'sí' or 'no', tostring(why or ''))) end
            gStateMachine:change('title'); T.frames(3)
            if ok then done[#done + 1] = ('%s (%s, %d)'):format(id, level, try); return end
        end
        bad[#bad + 1] = id .. ' no sale en ' .. level
    end
    -- se acerca, salta desde un par de casillas y cae encima de `e`
    local function stomp(pa, e, secs)
        local function down() return pa.vy < 0 and not pa.onGround and (e.state == 'ball' or e.state == 'onback' or e.state == 'dead') end
        T.hold('run', true)
        local ok = T.untilTrue(function()
            local dx = e.x - pa.x
            local far, s = math.abs(dx) / PX, dx > 0 and 1 or -1
            if pa.onGround then
                T.hold('jump', nil)
                T.hold('move_right', (far > 2 and s > 0) or (far < 1.5 and s < 0)); T.hold('move_left', (far > 2 and s < 0) or (far < 1.5 and s > 0))
                if far >= 1.4 and far <= 2.3 then T.hold('jump', true); T.press('jump') end
            else
                T.hold('move_right', dx > 6); T.hold('move_left', dx < -6)
            end
            if LOG == '2' then print(('      yo %.2f,%.2f v %.0f,%.0f  %s %.2f,%.2f %s'):format(pa.x / PX, pa.y / PX, pa.vx, pa.vy, e.typeName, e.x / PX, e.y / PX, tostring(e.state))) end
            return down() or pa.dying
        end, secs or 6)
        R.release()
        return ok and not pa.dying
    end
    -- lo vuelca, lo coge por el lado al que rebota, lo lleva hasta la columna `to` y lo lanza hacia la derecha
    local function flipAndThrow(st, pa, b, to, brake)
        if not stomp(pa, b) then return 'no lo pisa' end
        local s = pa.vx < 0 and -1 or 1
        T.untilTrue(function()                                                -- (`brake`: frena el rebote, sin volver encima de él)
            T.hold(s < 0 and 'move_right' or 'move_left', brake and pa.vx * s > 30)
            return pa.onGround or pa.dying
        end, 2)
        R.release()
        R.walk(pa, b.x / PX + 0.5 + s * 0.8, nil, 2); R.face(pa, -s)
        T.press('grab'); T.frames(8)
        if not pa.carrying then return ('no lo coge: %s, a %.2f'):format(tostring(b.state), (b.x - pa.x) / PX) end
        R.walk(pa, to); R.face(pa, 1); T.press('grab')
    end

    deed('rodillo_strike', 'cavernas_cristal', function(st)
        local pa = put(st, 16, 28); T.wait(0.3)
        local b = near(st, 'rollbug', 19, 4)
        if not (b and stomp(pa, b)) then return 'no lo pisa' end
        T.untilTrue(function() return pa.onGround and b.state == 'ball' end, 2)
        if b.state ~= 'ball' then return 'no se enrosca: ' .. b.state end
        if pa.x > b.x then R.jump(0.2); T.hold('move_left', true); T.untilTrue(function() return pa.x < b.x - 1.5 * PX end, 2); R.release(); T.frames(10) end
        T.hold('move_right', true); T.wait(0.8)
    end)
    deed('a_los_pinchos', 'la_estampida', function(st)
        local pa = put(st, 77.5, 7); T.wait(0.3)
        local b = near(st, 'beetle', 75, 4)
        if not b then return 'sin escarabajo' end
        return flipAndThrow(st, pa, b, 75.5, true)
    end)
    deed('planta_come', 'la_estampida', function(st)
        local pa = put(st, 105, 8); T.wait(0.3)
        local b = near(st, 'beetle', 107, 4)
        if not b then return 'sin escarabajo' end
        return flipAndThrow(st, pa, b, 107.5)
    end)
    deed('planta_bomba', 'templo_de_los_pesos', function(st)
        local pa = put(st, 68, 7); T.wait(0.2); R.face(pa, 1)
        T.press('grab'); T.frames(8)
        if not pa.carrying then return 'no la coge' end
        R.walk(pa, 68.85); R.face(pa, 1); T.press('grab')
    end)
    deed('caja_trueno', 'cantera_dinamita', function(st)
        local pa = put(st, 73, 25); T.wait(0.2); R.face(pa, 1)
        T.press('grab'); T.frames(8)
        if not pa.carrying then return 'no la coge' end
        local e = near(st, 'crabby_fortress', 79, 6)
        if not e then return 'sin cangrejo' end
        T.untilTrue(function()
            local dx = e.x - pa.x
            T.hold('move_right', dx > 4.5 * PX); T.hold('move_left', dx < 3 * PX)
            return dx <= 4.5 * PX and dx >= 3 * PX
        end, 8)
        R.release(); R.face(pa, 1); T.press('grab')
    end)
    deed('bomba_doble', 'reino_gummy', function(st)
        -- la primera abre el muro (para eso está); la que reaparece es la de la jugada
        local pa = put(st, 47, 12); T.wait(0.2); R.face(pa, 1)
        T.press('grab'); T.frames(8)
        if not pa.carrying then return 'no la coge' end
        R.walk(pa, 45.6); R.face(pa, 1); T.press('grab'); R.walk(pa, 42)
        local b
        T.untilTrue(function() b = near(st, 'bombobject', 48, 1); return b and b.state ~= 'lit' and Carry.canTake(b) and st.level:getTile(50, 12) == 0 or pa.dying end, 20)
        if not (b and Carry.canTake(b)) or pa.dying then return ('no hay otra bomba: %s, muro %s'):format(b and b.state or 'nada', st.level:getTile(50, 12)) end
        R.walk(pa, 46.85); R.face(pa, 1); T.press('grab'); T.frames(8)
        if not pa.carrying then return ('no coge la segunda: a %.2f, %s'):format((b.x - pa.x) / PX, b.state) end
        -- (con ella en las manos: cae a unas 5 casillas y tarda 2 s en explotar, así que se apunta a donde ESTARÁN dos Gummies;
        -- si la rana se acerca, atrás)
        T.dir = nil
        T.untilTrue(function()
            local g, frog = {}, nil
            for _, e in ipairs(st.enemies) do
                if e.alive and e.state ~= 'dead' and e.x > 50 * PX then
                    if e.typeName == 'gummy' and e.onGround then g[#g + 1] = e.x + (e.state == 'walk' and (e.vx or 0) * 2 or 0) end
                    if e.typeName == 'hopper' then frog = e end
                end
            end
            local mid = g[1] and g[2] and math.abs(g[1] - g[2]) < 2.6 * PX and (g[1] + g[2]) / 2
            local goal = mid and mid - 5 * PX or 53 * PX
            if frog and math.abs(goal - frog.x) < 3 * PX then goal, mid = frog.x - 3.5 * PX, nil end
            T.hold('move_right', pa.x < goal - 0.3 * PX); T.hold('move_left', pa.x > goal + 0.3 * PX)
            if mid and math.abs(pa.x - goal) <= 0.5 * PX then T.dir = 1 end
            return T.dir or pa.dying or not pa.carrying
        end, 60)
        R.release()
        if not T.dir then return pa.carrying and 'no se juntan' or 'pierde la bomba' end
        R.face(pa, 1); T.press('grab')
    end)
    deed('a_la_lava', 'carrera01', function(st)
        local pa = put(st, 36, 21)
        local e = near(st, 'hopper', 38, 5)
        if not e then return 'sin rana' end
        for _ = 1, 8 do
            -- a la izquierda de la rana, que tiene el foso detrás: un ground pound a su lado la tira dentro
            T.untilTrue(function()
                local dx = (e.x - pa.x) / PX
                T.hold('move_right', dx > 1.35); T.hold('move_left', dx < 0.75)
                return pa.dying or (dx > 0.6 and dx < 1.4 and e.x > 37 * PX and pa.onGround and e.onGround and e.state == 'idle')
            end, 8)
            R.release()
            if pa.dying or not e.alive then return pa.dying and 'muere' or 'ya no está' end
            local from = e.x / PX + 0.5
            T.hold('jump', true); T.press('jump'); T.wait(0.12); T.hold('jump', nil); T.press('crouch'); T.wait(0.9)
            if LOG == '2' then print(('      rana de %.2f a %.2f %s, yo %.2f'):format(from, e.x / PX + 0.5, e.state, pa.x / PX + 0.5)) end
            if A.has('a_la_lava') then return end
        end
        return 'no cae'
    end)
    deed('racha', 'la_estampida', function(st)
        local pa = put(st, 101, 8); T.wait(0.2)
        local last, best = 0, 0
        T.hold('run', true); R.jump(0.2)
        T.untilTrue(function()
            local t, td
            for _, e in ipairs(st.enemies) do                                 -- (el que pisa: el volcado que tiene al lado, o el siguiente hacia delante)
                local dx = (e.x - pa.x) / PX
                if e.alive and e.def.category == 'Enemigos' and e.state ~= 'dead' and e:canBeStomped() and not (e.isGhost and e:isGhost())
                   and (dx > -1 or (e.state == 'onback' and dx > -3)) and dx < 9 and (not td or math.abs(dx) < td) then t, td = e, math.abs(dx) end
            end
            local dx = t and t.x + (t.vx or 0) * 0.15 - pa.x or PX
            T.hold('move_right', dx > 8); T.hold('move_left', dx < -8)
            local k = pa.stompChain or 0
            if LOG == '2' then print(('      yo %.2f,%.2f v %.0f,%.0f cadena %d saltos %s → %s %.2f,%.2f %s'):format(pa.x / PX + 0.5, pa.y / PX + 1, pa.vx, pa.vy, k, tostring(pa.jumpsLeft), t and t.typeName or '-', t and t.x / PX + 0.5 or 0, t and t.y / PX + 1 or 0, t and t.state or '-')) end
            best = math.max(best, k)
            -- (a punto de tocar el suelo y aún lejos: el salto que queda en el aire)
            if pa.vy > 150 and math.abs(dx) > 0.8 * PX and pa.y > (t and t.y or 8.5 * PX) - 2 * PX and (pa.jumpsLeft or 0) > 0 then T.press('jump') end
            return pa.dying or (pa.onGround and best > 0)
        end, 12)
        return 'la más larga: ' .. best
    end)
    deed('boing', 'cavernas_cristal', function(st)
        local t = near(st, 'trampoline', 149, 1)
        if not t then return 'sin trampolín' end
        local pa = put(st, 149, 38)
        local top = 0
        T.untilTrue(function()
            T.hold('move_right', pa.x < t.x - 8); T.hold('move_left', pa.x > t.x + 8)
            top = math.max(top, st.rules.tramps)
            return A.has('boing') or pa.dying
        end, 30)
        return ('%d rebotes'):format(top)
    end)
    deed('traca', 'taller_trampas', function(st)
        local pa = put(st, 55, 4); T.wait(0.3)
        T.hold('move_right', true); R.jump(0.3)
        T.untilTrue(function() return st.won or pa.dying end, 4)
        return st.won and ('%d a la vista'):format(#st.winFx.queue) or 'no llega'
    end)
    -- Las que dependen de un SITIO del nivel
    deed('pinguino', 'fabrica_criogenica', function(st)
        local pa = put(st, 43, 16)
        local e = near(st, 'penguin', 45, 5)
        if not e then return 'sin pingüino' end
        -- (se le pisa — queda tumbado —, se cae encima otra vez y se aguanta)
        local seen = {}
        T.untilTrue(function()
            local dx = e.x - pa.x
            if not seen[e.state] then seen[e.state] = true; seen[#seen + 1] = e.state end
            if e.state == 'sled' then R.release(); return A.has('pinguino') or pa.dying end
            local far = math.abs(dx) / PX
            if pa.onGround and pa.standBody ~= e then
                T.hold('jump', nil)
                T.hold('move_right', (far > 2 and dx > 0) or (far < 1.4 and dx < 0)); T.hold('move_left', (far > 2 and dx < 0) or (far < 1.4 and dx > 0))
                if far >= 1.3 and far <= 2.3 then T.hold('jump', true); T.press('jump') end
            else
                T.hold('move_right', dx > 6); T.hold('move_left', dx < -6)
            end
            return pa.dying or A.has('pinguino')
        end, 20)
        return table.concat(seen, ' ')
    end)
    deed('sombrero', 'caldera_roja', function(st)
        local pa = put(st, 70, 36); T.wait(0.2); R.face(pa, 1)
        T.press('grab'); T.frames(8)
        if not (pa.carrying and pa.carrying.wearable) then return 'no coge el casco' end
        T.hold('crouch', true); T.untilTrue(function() return pa.helmet end, 3); T.hold('crouch', nil)
        if not pa.helmet then return 'no se lo pone' end
        put(st, 77, 11); T.hold('move_right', true); T.wait(2)
        return tostring(pa.helmet)
    end)
    deed('claudio', 'tutorial', function(st)
        -- (pasea por encima de dos bloques, a cuatro casillas del suelo: no se llega — un doble salto sube tres — y romperlos
        -- lo mata; se le hace compañía desde abajo)
        local pa = put(st, 152, 13)
        local c = near(st, 'claudio', 155, 6)
        R.walk(pa, 155.5); T.wait(5.6)
        return ('yo %.1f,%.1f · él %.1f,%.1f'):format(pa.x / PX + 0.5, pa.y / PX + 1, c.x / PX + 0.5, c.y / PX + 1)
    end)
    for i = 1, 3 do Save.delete(i) end
    Run.close()
    T.check('historia', #bad == 0 and (#done == 13 or only ~= nil), (#bad == 0 and '' or table.concat(bad, ' · ') .. ' · salen: ') .. table.concat(done, ', '))
    T.reset()
end
