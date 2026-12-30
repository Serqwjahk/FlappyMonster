-- tools/tests/edge_exam — EL EXAMEN DEL BORDE DE CONTRASTE (src/fx/Edge.lua; docs/art/contrast-edge.md): miles de pantallas de verdad. Recorre todos los
-- niveles, pone al monstruo en sitios al azar (de pie, en el aire, en el agua) y mira a cada personaje como lo ve quien juega.
--   tools/tests/run.sh edge_exam                    LA PRUEBA: los sitios juzgados a ojo (juicio.txt) — el filo tiene que coincidir en 9 de cada 10 — y un
--                                                   paseo por varios niveles — no puede encenderse y apagarse a la carrera —
--   tools/tests/run.sh edge_exam DUMP=1 PART=1/5 SPOTS=36   el examen: guarda <save>/exam_<parte>.bin, el recorte de cada personaje SIN filo, su silueta, su
--                                                   dibujo solo y lo que midió el sombreador (se leen con exam.py; las 5 partes a la vez, 10 s)
--   CENSUS=1 PART=1/5  ¿coinciden los dos modos (shader y simple)? dos personajes de cada tipo de cada nivel, y el monstruo en SPOTS sitios al azar
--   BENCH=1  cuánto tarda un fotograma entero con la gráfica incluida (se lee el lienzo: espera a que acabe), en tres niveles cargados
--   EDGED=1  el recorte, CON su filo (para mirarlo) · LEVELS=a,b  solo esos · SPOTS=n  sitios por nivel · SEED=n
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
love.filesystem.load('game_main.lua')()
local gameLoad = love.load
local T = TILE_PX
local Edge, Settings
local clockT = 1000

local function env(k, d) local v = os.getenv(k); if v == nil or v == '' then return d end return v end

local function open(level)
    math.randomseed(7); love.math.setRandomSeed(7)
    gStateMachine:change('adventure', { level = 'assets/levels/' .. level .. '.json', returnTo = 'free_play' })
    local st = gStateMachine:_top()
    if st.introScene then st.introScene:finish(); st.introScene = nil end
    st.card, st.startCd, st.startGoT, st.afterCardT = nil, nil, nil, nil
    return st
end

-- Un sitio al azar: una columna, uno de sus suelos con sitio encima; a veces unas casillas más arriba
local function spot(st, rng, i, n)
    local lv = st.level
    local free = function(c, r) local d = lv:getDef(c, r); return not d or d.collision == 'none' end
    for _ = 1, 40 do
        local c = math.max(2, math.min(lv.tileW - 1, math.floor((i - 1 + rng:random()) / n * (lv.tileW - 2)) + 2))
        local floors = {}
        for r = 3, lv.tileH do if not free(c, r) and free(c, r - 1) and free(c, r - 2) then floors[#floors + 1] = r end end
        if #floors > 0 then
            local r, up = floors[rng:random(#floors)], 0
            if rng:random() < 0.35 then while up < 5 and r - 3 - up > 1 and free(c, r - 3 - up) and rng:random() < 0.75 do up = up + 1 end end
            return (c - 0.5) * T, (r - 1 - up) * T - 40
        end
        i = rng:random(n)
    end
    return (rng:random(lv.tileW - 2) + 0.5) * T, (rng:random(math.max(1, lv.tileH - 4)) + 1) * T
end

local grab = {}                       -- (lo que se coge de Edge.finish: siluetas y zonas)
local function hook()
    local finish = Edge.finish
    Edge.finish = function(light)
        local f = Edge._top()
        if f and grab.on then
            love.graphics.push('all'); love.graphics.setCanvas()
            grab.ids, grab.actor, grab.scene = f.ids:newImageData(), f.actor:newImageData(), f.scene:newImageData()
            grab.light = light and light:newImageData() or nil
            grab.boxes = {}
            for i = 1, f.nSlots do local b = f.boxes[i]; grab.boxes[b.slot] = { b[1], b[2], b[3], b[4], tint = b.tint, waterY = b.waterY, whole = b.whole } end
            love.graphics.pop()
        end
        return finish(light)
    end
end
local function render(st, cv)
    clockT = clockT + 0.2
    love.graphics.setCanvas(cv); love.graphics.clear(0, 0, 0, 1)
    st.demo = {}                      -- (sin HUD)
    st:render()
    st.demo = false
    love.graphics.setCanvas()
end
local function u16(v) return string.char(v % 256, math.floor(v / 256)) end

-- LA PRUEBA -----------------------------------------------------------------------------------------------------------
local function calm(p) p.hp, p.invT, p.hurtT, p.vx, p.vy = p.hpMax, 0, 0, 0, 0 end
local function fail(why) print('FALLO: ' .. why); return 1 end
local function check()
    local spots, bad, walks = {}, 0, { 'gruta_lugubre', 'carrera01', 'cantera_real', 'santuario_del_compas', 'escenario_estelar', 'lago_helado', 'rio_revuelto', 'safari_gummy' }
    for line in love.filesystem.lines('juicio.txt') do
        local n, x, y, v = line:match('^([^#|]+)|(%-?%d+)|(%-?%d+)|([01])')
        if n then spots[#spots + 1] = { n, tonumber(x), tonumber(y), v == '1' } end
    end
    love.update = nil
    local co = coroutine.create(function()
        local cv = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
        for _, mode in ipairs({ 'shader', 'simple' }) do
        Settings.edge = mode
        local st, last, ok = nil, nil, 0
        local missed, extra = 0, 0
        for _, s in ipairs(spots) do
            if s[1] ~= last or st.won or st.dead or gStateMachine:_top() ~= st then st = open(s[1]); last = s[1]; for _ = 1, 20 do st:update(1 / 60) end end
            local p = st.player
            calm(p); p.x, p.y = s[2], s[3]
            st.camSnap = true; st:update(1 / 60); calm(p); p.x, p.y = s[2], s[3]
            st.camSnap = true; st:update(1 / 60); calm(p); p.x, p.y = s[2], s[3]
            for _ = 1, mode == 'simple' and 9 or 4 do render(st, cv) end
            local on = Edge.wantOf(p)
            if on == s[4] then ok = ok + 1 else
                if on then extra = extra + 1 else missed = missed + 1 end
                local _, lost, _, see = Edge.measureOf(p)
                if mode == 'simple' then lost, see = Edge.behind(p, p.x, p.y, Edge.BEHIND_WHOLE[1]) or -1, -1 end
                print(('  distinto: %s (%d, %d) a ojo %s · contorno perdido %.2f, figura que se ve %.2f'):format(s[1], s[2], s[3], s[4] and 'LO NECESITA' or 'no', lost, see))
            end
            coroutine.yield()
        end
        print((mode:upper() .. ' A OJO: %d de %d (sin él y hacía falta: %d; con él y sobraba: %d)'):format(ok, #spots, missed, extra))
        if ok < (mode == 'simple' and 0.85 or 0.9) * #spots then bad = bad + fail('el filo no coincide con lo juzgado a ojo') end
        -- El paseo: a su paso por el nivel, 6 s por nivel a 20 fotos por segundo; un cambio que se deshace antes de 0,5 s es un parpadeo
        local flick, changes, secs = 0, 0, 0
        for li, name in ipairs(walks) do
            st = open(name); local p = st.player
            local x, y, on, since = p.x, p.y, nil, 9
            for i = 1, 120 do
                calm(p); x = x + ADV_MOVE_SPD / 20; p.x, p.y = x, y + math.sin(i / 9) * 40
                st.camSnap = true; st:update(1 / 60); calm(p); p.x, p.y = x, y + math.sin(i / 9) * 40
                clockT = clockT - 0.2 + 1 / 20            -- (render suma 0,2)
                render(st, cv)
                if st.dead or gStateMachine:_top() ~= st then break end
                local now = Edge.wantOf(p)
                since = since + 1 / 20
                if on ~= nil and now ~= on then changes = changes + 1; if since < 0.5 then flick = flick + 1 end; since = 0 end
                on = now; secs = secs + 1 / 20
                if i % 20 == 0 then coroutine.yield() end
            end
        end
        print((mode:upper() .. ' PASEO: %.0f s, %d cambios, %d deshechos antes de medio segundo'):format(secs, changes, flick))
        if flick > secs / 8 then bad = bad + fail('el filo parpadea al andar') end
        end
        print(bad == 0 and 'TODO OK' or ('FALLOS: ' .. bad))
        love.event.quit(bad == 0 and 0 or 1)
    end)
    love.update = function() local ok, err = coroutine.resume(co); if not ok then print('ERROR ' .. tostring(err)); love.event.quit(1) end end
    love.draw = function() end
end

-- CENSUS=1: cada personaje de cada nivel (hasta 2 de cada tipo) y el monstruo en sitios al azar, en los DOS modos: ¿coinciden?
local function census()
    local part, parts = env('PART', '1/1'):match('(%d+)/(%d+)'); part, parts = tonumber(part), tonumber(parts)
    local all = {}
    for _, f in ipairs(love.filesystem.getDirectoryItems('assets/levels/.')) do local n = f:match('^([^_].*)%.json$'); if n and (not env('LEVELS') or (',' .. env('LEVELS') .. ','):find(',' .. n .. ',', 1, true)) then all[#all + 1] = n end end
    table.sort(all)
    love.update = nil
    local cv = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
    local function both(st, o, who, skin)
        Settings.edge = 'shader'; for _ = 1, 3 do render(st, cv) end
        local sh = Edge.wantOf(o); local n, lost, _, see = Edge.measureOf(o)
        Settings.edge = 'simple'; for _ = 1, 9 do render(st, cv) end
        local si, L = Edge.wantOf(o), Edge.behind(o, o.x, o.y, Edge.BEHIND_WHOLE[1])
        if n > 50 and L then print(('CENSO|%s|%s|%s|%d|%d|%d|%d|%.3f|%.2f|%.2f'):format(who, skin, st.level._name or '?', math.floor(o.x), math.floor(o.y), sh and 1 or 0, si and 1 or 0, L, lost, see)) end
    end
    for i, name in ipairs(all) do if i % parts == part % parts then
        local ok, err = pcall(function()
            local rng = love.math.newRandomGenerator(tonumber(env('SEED', '1')) * 1000 + i)
            local st = open(name); st.level._name = name
            for _ = 1, 20 do st:update(1 / 60) end
            local spots = tonumber(env('SPOTS', '8'))
            for k = 1, spots do
                local p = st.player
                calm(p); p.x, p.y = spot(st, rng, k, spots); st.camSnap = true; st:update(1 / 60); st.camSnap = true; st:update(1 / 60); calm(p)
                if st.won or st.dead or gStateMachine:_top() ~= st then st = open(name); st.level._name = name elseif not p.dying then both(st, p, 'monstruo', '-') end
            end
            local seen, list = {}, {}
            for _, e in pairs(st.enemies) do if e.alive and e.edge and (seen[e.def.name] or 0) < 2 then seen[e.def.name] = (seen[e.def.name] or 0) + 1; list[#list + 1] = e end end
            for _, e in ipairs(list) do if e.alive and gStateMachine:_top() == st then
                local lv = st.level
                st.camX = math.max(0, math.min(math.max(0, lv.widthPx - WINDOW_W), math.floor(e.x - WINDOW_W / 2)))
                st.camY = math.max(0, math.min(math.max(0, lv.heightPx - WINDOW_H), math.floor(e.y - WINDOW_H / 2)))
                both(st, e, e.def.name, e.def.category)
            end end
        end)
        if not ok then print('ERROR ' .. name .. ': ' .. tostring(err)) end
    end end
    love.event.quit(0)
end

local function bench()
    love.update = nil
    for _, name in ipairs({ 'laberinto_submarino', 'fortaleza_malvada', 'gruta_lugubre' }) do
        for _, mode in ipairs({ 'shader', 'simple' }) do
            Settings.edge = mode
            local st, cv, t = open(name), love.graphics.newCanvas(WINDOW_W, WINDOW_H), {}
            for i = 1, 260 do
                calm(st.player); st:update(1 / 60)
                local t0 = love.timer.getTime()
                render(st, cv); cv:newImageData()
                if i > 60 then t[#t + 1] = (love.timer.getTime() - t0) * 1000 end
            end
            table.sort(t)
            print(('BENCH %-20s %-7s mediana %.2f ms · p95 %.2f ms'):format(name, mode, t[#t / 2], t[math.floor(#t * 0.95)]))
        end
    end
    love.event.quit(0)
end

function love.load(a)
    gameLoad(a)
    for _, cb in ipairs({ 'mousemoved', 'mousepressed', 'mousereleased', 'wheelmoved', 'touchpressed', 'touchmoved', 'touchreleased', 'focus' }) do love[cb] = function() end end
    love.audio.setVolume(0)
    Edge, Settings = require 'src/fx/Edge', require 'src/core/Settings'
    Settings.edge = 'shader'
    Edge.clock = function() return clockT end
    hook()
    if env('CENSUS') then return census() end
    if env('BENCH') then return bench() end
    if not env('DUMP') then return check() end
    local part, parts = env('PART', '1/1'):match('(%d+)/(%d+)'); part, parts = tonumber(part), tonumber(parts)
    local list, all = {}, {}
    if env('LEVELS') then for n in env('LEVELS'):gmatch('[^,]+') do all[#all + 1] = n end
    else for _, f in ipairs(love.filesystem.getDirectoryItems('assets/levels/.')) do local n = f:match('^([^_].*)%.json$'); if n then all[#all + 1] = n end end end
    table.sort(all)
    for i, n in ipairs(all) do if i % parts == part % parts then list[#list + 1] = n end end
    local spots = tonumber(env('SPOTS', '24'))
    local out = love.filesystem.newFile('exam_' .. part .. '.bin', 'w')
    local maxA = Edge.MAX_A
    local screens, chars = 0, 0
    love.update = nil
    local co = coroutine.create(function()
        local cv = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
        for li, name in ipairs(list) do
            local ok, err = pcall(function()
                local rng = love.math.newRandomGenerator(tonumber(env('SEED', '1')) * 1000 + li * parts + part)
                local st = open(name)
                for _ = 1, 20 do st:update(1 / 60) end
                for i = 1, spots do
                    if st.won or st.dead or gStateMachine:_top() ~= st then st = open(name) end
                    local p = st.player
                    p.x, p.y = spot(st, rng, i, spots); p.vx, p.vy, p.hp, p.invT, p.hurtT = 0, 0, p.hpMax, 0, 0
                    p.facing = rng:random() < 0.5 and 1 or -1
                    st.camSnap = true
                    st:update(1 / 60); st.camSnap = true; st:update(1 / 60)
                    p.hp, p.invT, p.hurtT = p.hpMax, 0, 0
                    if not p.dying and p.alive ~= false then
                        Edge.MAX_A, grab.on = 0, true
                        render(st, cv)
                        Edge.MAX_A, grab.on = maxA, false
                        -- (EDGED=1: la imagen, con el filo de verdad ya fundido)
                        if env('EDGED') then for _ = 1, 3 do render(st, cv) end end
                        local img = cv:newImageData()
                        screens = screens + 1
                        local who = { p }
                        local near = {}
                        for _, e in pairs(st.enemies) do if e.alive and e.edge and Edge._slotFor then
                            local sx, sy = e.x - st.camX, e.y - st.camY
                            if sx > 60 and sx < WINDOW_W - 60 and sy > 60 and sy < WINDOW_H - 60 then near[#near + 1] = e end end end
                        for _ = 1, 2 do if #near > 0 then who[#who + 1] = table.remove(near, rng:random(#near)) end end
                        for k, o in ipairs(who) do
                            local slot = Edge._slotFor(o)
                            local b = grab.boxes[slot]
                            if b then
                                local x0, y0 = math.max(0, math.floor(b[1]) - 24), math.max(0, math.floor(b[2]) - 24)
                                local x1, y1 = math.min(WINDOW_W, math.ceil(b[3]) + 24), math.min(WINDOW_H, math.ceil(b[4]) + 24)
                                local w, h = x1 - x0, y1 - y0
                                if w > 40 and h > 40 and w <= 420 and h <= 420 then
                                    local c, m, s, bg = love.image.newImageData(w, h), love.image.newImageData(w, h), love.image.newImageData(w, h), love.image.newImageData(w, h)
                                    c:paste(img, 0, 0, x0, y0, w, h); m:paste(grab.ids, 0, 0, x0, y0, w, h); s:paste(grab.actor, 0, 0, x0, y0, w, h); bg:paste(grab.scene, 0, 0, x0, y0, w, h)
                                    -- (la luz, a un cuarto: su trozo entero, con dónde empieza)
                                    local lx, ly, lw, lh, lt = 0, 0, 0, 0, ''
                                    if grab.light then lx, ly = math.floor(x0 / 4), math.floor(y0 / 4); lw, lh = math.min(grab.light:getWidth(), math.ceil(x1 / 4)) - lx, math.min(grab.light:getHeight(), math.ceil(y1 / 4)) - ly
                                        local l = love.image.newImageData(lw, lh); l:paste(grab.light, 0, 0, lx, ly, lw, lh); lt = l:getString() end
                                    local n, lost, dk, see = Edge.measureOf(o)
                                    local tn = b.tint or { 0, 0, 0, 0 }
                                    local meta = ('%s|%s|%d|%d|%d|%.4f|%.4f|%d|%d|%d|%d|%d|%s|%.4f|%d|%.3f|%.3f|%.3f|%.3f|%d|%.3f'):format(name, k == 1 and 'monstruo' or o.def.name, math.floor(o.x), math.floor(o.y), n, lost, dk, slot, x0, y0, lw, lh, st.level.light or '-',
                                        see, b.whole and 1 or 0, tn[1], tn[2], tn[3], tn[4] or 0, b.tint and math.floor(b.waterY - y0 + 0.5) or 9999, (Edge.stateOf(o)))
                                    local z = love.data.compress('string', 'zlib', c:getString() .. m:getString() .. s:getString() .. bg:getString() .. lt, 1)
                                    out:write(u16(#meta) .. meta .. u16(w) .. u16(h) .. u16(#z % 65536) .. u16(math.floor(#z / 65536)) .. z)
                                    chars = chars + 1
                                end
                            end
                        end
                    end
                    if i % 8 == 0 then coroutine.yield() end
                end
            end)
            if not ok then print('ERROR ' .. name .. ': ' .. tostring(err)) end
            coroutine.yield()
        end
        out:close()
        print(('RESULTADO: %d pantallas, %d personajes, %d niveles'):format(screens, chars, #list))
        love.event.quit(0)
    end)
    love.update = function() local ok, err = coroutine.resume(co); if not ok then print('ERROR ' .. tostring(err)); love.event.quit(1) end end
    love.draw = function() end
end
