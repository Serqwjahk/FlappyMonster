-- LA LISTA: los números aprobados por el usuario (docs/design/achievements.md) y los textos de cada logro
return function(T)
    local C = require 'src/achievements/Catalog'
    local L = require 'src/core/Lang'
    local WANT = { story = 22, bosses = 26, secrets = 12, flappy = 19, online = 13, combat = 19, jokes = 21 }
    local n, pts, hidden, kinds, secs, seen, bad, steps = 0, 0, 0, {}, {}, {}, {}, {}
    for _, r in ipairs(C.ALL) do
        n, pts, hidden = n + 1, pts + r.points, hidden + (r.hidden and 1 or 0)
        kinds[r.kind], secs[r.section], steps[r.step] = (kinds[r.kind] or 0) + 1, (secs[r.section] or 0) + 1, (steps[r.step] or 0) + 1
        if seen[r.id] then bad[#bad + 1] = r.id .. ' repetido' end
        seen[r.id] = true
        if r.points % 5 ~= 0 or r.points <= 0 or r.points > 200 then bad[#bad + 1] = r.id .. ' puntos' end
        if not ({ adventure = 1, flappy = 1, online = 1, both = 1 })[r.mode] then bad[#bad + 1] = r.id .. ' modo' end
        if r.kind == 'P' and r.id ~= 'platino' and not r.check then bad[#bad + 1] = r.id .. ' sin condición' end
        if r.kind == 'N' and not (r.goal and (r.key or r.set)) then bad[#bad + 1] = r.id .. ' sin cuenta' end
    end
    T.check('totales', n == 132 and pts == 1500 and hidden == 20, ('%d logros, %d puntos, %d secretos'):format(n, pts, hidden))
    T.check('tipos', kinds.P == 75 and kinds.D == 43 and kinds.N == 14, ('P %s, D %s, N %s'):format(kinds.P, kinds.D, kinds.N))
    T.check('pasos', steps[1] == 74 and steps[3] == 14 and steps[1] + steps[2] + steps[3] == 132, ('paso 1: %s, 2: %s, 3: %s'):format(steps[1], steps[2], steps[3]))
    local okS, order = true, {}
    for i, s in ipairs(C.SECTIONS) do order[i] = s; if secs[s] ~= WANT[s] then okS = false end end
    T.check('secciones', okS and #C.SECTIONS == 7, table.concat(order, ' '))
    T.check('filas', #bad == 0, #bad == 0 and 'ids únicos, puntos, modos y condiciones' or table.concat(bad, ', '))
    -- los textos, en todos los idiomas; los nombres caben en el aviso
    local miss, long = {}, {}
    local utf8 = require 'utf8'
    for _, lg in ipairs(L.LANGUAGES) do
        local k = L.keys(lg.id)
        for _, r in ipairs(C.ALL) do
            for _, f in ipairs({ 'name', 'desc' }) do
                local v = k['ach.' .. r.id .. '.' .. f]
                if not v or v == '' then miss[#miss + 1] = lg.id .. ':' .. r.id .. '.' .. f
                elseif f == 'name' and utf8.len(v) > 30 then long[#long + 1] = v end
            end
        end
        for _, s in ipairs(C.SECTIONS) do if not k['ach.section.' .. s] then miss[#miss + 1] = lg.id .. ':section.' .. s end end
        for _, key in ipairs({ 'title', 'points', 'mode', 'show', 'all', 'unlocked', 'missing', 'hidden', 'empty', 'credited', 'hint',
                               'section.all', 'mode.adventure', 'mode.flappy', 'mode.online' }) do
            if not k['ach.' .. key] then miss[#miss + 1] = lg.id .. ':' .. key end
        end
        if not k['menu.desc_achievements'] then miss[#miss + 1] = lg.id .. ':menu.desc_achievements' end
    end
    T.check('textos', #miss == 0, #miss == 0 and 'nombre y qué hacer en todos los idiomas' or (#miss .. ' faltan: ' .. table.concat(miss, ' ', 1, math.min(8, #miss))))
    T.check('nombres', #long == 0, #long == 0 and 'ninguno pasa de 30 letras' or table.concat(long, ' · '))
    -- lo que aún no está construido no existe para nadie
    local listed, tn, tp = 0, C.total()
    for _, r in ipairs(C.LIST) do listed = listed + 1; if r.step > C.STEP then bad[#bad + 1] = r.id end end
    T.check('construidos', #bad == 0 and listed == tn and tn > 0 and (C.STEP < 3) == (tn < 132) and (C.get('platino') ~= nil) == (C.STEP == 3)
        and C.get('no_existe') == nil and C.get('isla_pradera').points == 10,
        ('paso %d: %d logros, %d puntos en la lista'):format(C.STEP, tn, tp))
end
