-- LA PANTALLA DE LOGROS (src/states/menu/AchievementsState.lua): qué fichas salen con cada pestaña y cada filtro, qué
-- dice cada una, el cursor, el dedo y que todo quepa. Se prueba con la lista completa (los tres pasos) y con la de ahora
return function(T)
    local C = require 'src/achievements/Catalog'
    local A = require 'src/achievements/Achievements'
    local L = require 'src/core/Lang'
    local STEP, LANG = C.STEP, L.current()
    local function open()
        gStateMachine:change('achievements'); T.wait(0.8)
        return T.top()
    end
    T.reset()
    T.device('kbd')

    -- lo que aún no está construido no sale: ni sus fichas, ni una pestaña o un modo donde no habría ninguna
    do
        local st = open()
        local has, modes = { all = true }, { all = true }
        for _, r in ipairs(C.LIST) do
            has[r.section] = true
            for _, m in ipairs(r.mode == 'both' and { 'adventure', 'flappy' } or { r.mode }) do modes[m] = true end
        end
        local bad = {}
        for _, id in ipairs(st:tabs()) do if not has[id] then bad[#bad + 1] = id end; has[id] = nil end
        for _, id in ipairs(st:modes()) do if not modes[id] then bad[#bad + 1] = id end; modes[id] = nil end
        T.check('por_paso', #bad == 0 and next(has) == nil and next(modes) == nil and #st.list == #C.LIST,
            ('paso %d: %d pestañas, %d modos, %d fichas; sobran: %s'):format(C.STEP, #st:tabs(), #st:modes(), #st.list, table.concat(bad, ' ')))
    end

    C.STEP = 3; C.build()
    for _, id in ipairs({ 'isla_pradera', 'fin_easy', 'jefe_megagummy', 'jefe_tifon', 'zona_valle', 'bomba', 'sombrero', 'online_1', 'puzle_estelar', 'vencidos_1000' }) do A.unlock(id, true) end
    A.count('stomps', 37)
    for _, m in ipairs({ 'hunt', 'race' }) do A.mark('modes', m) end

    -- cada pestaña × MODO × VER, con las teclas: justo las filas que dice la lista, en su orden
    do
        local st = open()
        local function expect(tab, mode, show)
            local ids = {}
            for _, r in ipairs(C.LIST) do
                if (tab == 'all' or r.section == tab) and (mode == 'all' or r.mode == mode or (r.mode == 'both' and mode ~= 'online'))
                    and (show == 'all' or (show == 'unlocked') == A.has(r.id)) then ids[#ids + 1] = r.id end
            end
            return ids
        end
        local seen, n, empty, bad = {}, 0, 0, {}
        local function toFocus(f) for _ = 1, 40 do if st.focus == f then return true end; T.press('nav_up') end; return st.focus == f end
        for _ = 1, 8 do
            for _ = 1, 4 do
                for _ = 1, 3 do
                    local key = st.tab .. '/' .. st.mode .. '/' .. st.show
                    if not seen[key] then n = n + 1; seen[key] = true end
                    local want, got = expect(st.tab, st.mode, st.show), {}
                    for i, r in ipairs(st.list) do got[i] = r.id end
                    if table.concat(want, ' ') ~= table.concat(got, ' ') then bad[#bad + 1] = ('%s: %d y son %d'):format(key, #got, #want) end
                    if #want == 0 then
                        empty = empty + 1
                        if not T.texts():find(L('ach.empty'), 1, true) then bad[#bad + 1] = key .. ' vacía y no lo dice' end
                    end
                    if not toFocus('show') and st.focus ~= 'show' then
                        -- (desde las pestañas se baja)
                        T.press('nav_down'); T.press('nav_down')
                    end
                    if st.focus ~= 'show' then bad[#bad + 1] = key .. ' no se llega a VER (' .. tostring(st.focus) .. ')' end
                    T.press('nav_right')
                end
                T.press('nav_up')
                if st.focus ~= 'mode' then bad[#bad + 1] = 'no se llega a MODO (' .. tostring(st.focus) .. ')' end
                T.press('nav_right'); T.press('nav_down')
            end
            T.press('tab_next')
        end
        T.check('filtros', #bad == 0 and n == 96, ('%d combinaciones, %d vacías%s'):format(n, empty, #bad > 0 and ' · mal: ' .. table.concat(bad, ' · ', 1, math.min(5, #bad)) or ''))
    end

    -- el cursor: pestañas ↕ MODO ↕ VER ↕ fichas; llega a la última; de una lista vacía se sale
    do
        local st = open()
        local path = { st.focus .. st.sel }
        for _ = 1, 3 do T.press('nav_up'); path[#path + 1] = st.focus end
        T.press('nav_left'); local wrap = st.tab == 'jokes'
        T.press('nav_right'); local first = st.tab == 'all'
        for _ = 1, 3 do T.press('nav_down') end
        local again = st.focus == 'grid' and st.sel == 1
        T.press('nav_right'); local right = st.sel == 2
        for _ = 1, 80 do T.press('nav_down') end
        T.wait(0.6)
        local ly = st:layout()
        local last = ly.cards[st.sel]
        local inView = last and last.y - st.scroll >= ly.view.y - 1 and last.y + last.h - st.scroll <= ly.view.y + ly.view.h + 1
        local reach = st.sel > #st.list - ly.cols
        T.check('cursor', table.concat(path, ' ') == 'grid1 show mode tabs' and wrap and first and again and right and reach and inView,
            ('%s · vuelta=%s · ▶=%s · abajo del todo: %d de %d, a la vista=%s'):format(table.concat(path, ' → '), tostring(wrap and first), tostring(right), st.sel, #st.list, tostring(inView)))
        -- con la rejilla elegida se cambia a una combinación vacía (Q / E): el cursor no se queda dentro
        T.press('tab_next')
        st = open()
        for _ = 1, 2 do T.press('nav_up') end
        for _ = 1, 3 do T.press('nav_right') end                       -- (MODO: en línea)
        T.press('nav_down'); T.press('nav_down')
        local inGrid = st.focus
        T.press('tab_next')                                            -- (HISTORIA: ninguna en línea)
        local f0, n0 = st.focus, #st.list
        T.press('nav_down')
        local f1 = st.focus
        T.press('nav_up'); T.press('nav_up')
        T.check('vacia', inGrid == 'grid' and n0 == 0 and f0 == 'show' and f1 == 'show' and st.focus == 'tabs',
            ('%d fichas: %s → %s; abajo: %s; arriba dos veces: %s'):format(n0, inGrid, f0, f1, st.focus))
        T.shot('vacia')
    end

    -- lo que dice cada ficha: el secreto, "???"; el ganado, su nombre y su fecha; el que cuenta, lo que lleva
    do
        local st = open()
        local function see(id)
            for i, r in ipairs(st.list) do if r.id == id then st:select(i) end end
            T.wait(0.8)
            local t = T.texts()
            return function(s) return t:find(s, 1, true) ~= nil end
        end
        local s = see('jefe_groovecrab')
        local hid = s('???') and s(L('ach.hidden')) and not s(L('ach.jefe_groovecrab.name'))
        local o = see('jefe_tifon')
        local d = os.date('%d/%m/%Y', A.date('jefe_tifon'))
        local owned = o(L('ach.jefe_tifon.name')) and o(d)
        local p = see('pisotones_100')
        local prog = p(L('ach.pisotones_100.name')) and p('37 / 100')
        local q = see('vencidos_1000')
        local done = not q('1000 / 1000')
        local all = T.texts()
        local n, pts = A.sum()
        local tn = C.total()
        local total = all:find(n .. ' / ' .. tn, 1, true) and all:find(L('ach.points', { n = pts }), 1, true)
        T.check('fichas', hid and owned and prog and done and total, ('secreto=%s · ganado con fecha=%s · cuenta=%s · ganado sin cuenta=%s · total %d / %d y %d puntos=%s'):format(
            tostring(hid), tostring(owned), tostring(prog), tostring(done), n, tn, pts, tostring(total ~= nil)))
        -- los puntos rojos: hasta SALIR de la pantalla
        A.unlock('raqueta', true); T.wait(0.2)
        local before = A.anyNew()
        T.press('back'); T.wait(0.8)
        T.check('vistos', before and not A.anyNew() and T.top().trophySel == true, 'dentro siguen, al salir no: ' .. tostring(before) .. ' → ' .. tostring(A.anyNew()))
    end

    -- el dedo y el ratón: pestaña, filtros (cada mitad), ficha y arrastrar
    do
        local st = open()
        local ly = st:layout()
        local function tap(r, k) st:touchpressed('d', r.x + r.w * (k or 0.5), r.y + r.h / 2); if st.touchreleased then st:touchreleased('d', r.x + r.w * (k or 0.5), r.y + r.h / 2) end; T.frames(2) end
        tap(ly.tabs[3]); local tab = st.tab == st:tabs()[3]
        ly = st:layout(); tap(ly.tabs[1])
        ly = st:layout(); tap(ly.mode, 0.9); local m1 = st.mode; tap(ly.mode, 0.1); local m2 = st.mode
        tap(ly.show, 0.9); local s1 = st.show; tap(ly.show, 0.1)
        ly = st:layout(); tap(ly.cards[3]); local card = st.sel == 3 and st.focus == 'grid'
        local r = ly.cards[1]
        st:touchpressed('d', r.x + 50, r.y + 200); st:touchmoved('d', r.x + 50, r.y + 20); st:touchreleased('d', r.x + 50, r.y + 20)
        T.frames(2); local drag = st.scroll > 100 and st.sel == 3
        st:wheelmoved(0, 1); T.wait(0.5); local wheel = st.scrollTarget < 180
        T.check('dedo', tab and m1 == 'adventure' and m2 == 'all' and s1 == 'unlocked' and st.show == 'all' and card and drag and wheel,
            ('pestaña=%s · modo %s, %s · ver %s, %s · ficha=%s · arrastrar=%s · rueda=%s'):format(tostring(tab), m1, m2, s1, st.show, tostring(card), tostring(drag), tostring(wheel)))
    end

    -- que quepa TODO: las 132 fichas en los dos idiomas a tres anchos (sin cortar textos ni pisarse), pestañas y filtros
    do
        local bad, cols = {}, {}
        local function over(a, b) return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h end
        local function within(a, b) return a.x >= b.x and a.y >= b.y and a.x + a.w <= b.x + b.w and a.y + a.h <= b.y + b.h end
        for _, w in ipairs({ 960, 1280, 1600 }) do
            T.resize(w, 720)
            for _, lg in ipairs(L.LANGUAGES) do
                L.set(lg.id)
                local st = open()
                local ly = st:layout()
                cols[w] = ly.cols
                local tag = w .. lg.id
                for i, r in ipairs(C.LIST) do
                    for _, own in ipairs({ true, false }) do
                        local box = ly.cards[i]
                        local c = st:card(r, box, own)
                        if c.cut then bad[#bad + 1] = ('%s %s cortado'):format(tag, r.id) end
                        for a = 1, #c.rects do
                            if not within(c.rects[a], box) then bad[#bad + 1] = ('%s %s se sale'):format(tag, r.id) end
                            for b = a + 1, #c.rects do if over(c.rects[a], c.rects[b]) then bad[#bad + 1] = ('%s %s se pisa'):format(tag, r.id) end end
                        end
                    end
                end
                local all = { ly.title, ly.total, ly.mode, ly.show, ly.view }
                for _, id in ipairs(st:tabs()) do
                    st:setTab(id)
                    for i, t in ipairs(st:layout().tabs) do
                        all[5 + i] = t
                        if t.x < 8 or t.x + t.w > WINDOW_W - 8 then bad[#bad + 1] = tag .. ' pestañas fuera con ' .. id end
                    end
                    for a = 1, #all do for b = a + 1, #all do if over(all[a], all[b]) then bad[#bad + 1] = ('%s se pisan %d y %d'):format(tag, a, b) end end end
                end
                st:setTab('all'); st:select(5); T.wait(0.6)
                T.shot(w .. '_' .. lg.id)
            end
        end
        T.check('cabe', #bad == 0 and cols[960] == 2 and cols[1280] == 2 and cols[1600] == 3,
            ('columnas %d / %d / %d%s'):format(cols[960], cols[1280], cols[1600], #bad > 0 and (' · ' .. #bad .. ' mal: ' .. table.concat(bad, ', ', 1, math.min(6, #bad))) or ''))
        T.resize(1280, 720)
        L.set(LANG)
    end
    -- la de ahora
    C.STEP = STEP; C.build()
    open(); A.unlock('puzle_estelar', true); A.unlock('isla_pradera', true); A.unlock('isla_costa', true); T.shot('ahora')
end
