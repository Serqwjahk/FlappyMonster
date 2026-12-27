-- LAS HAZAÑAS DE COMBATE, la regla sola (src/achievements/Rules.lua): cada una con sus hechos y con lo más parecido que
-- NO la da (dos con dos bombas, 3 pisotones, una bomba que no lanzó nadie, un jefe rival que también mata…)
return function(T)
    local Rules = require 'src/achievements/Rules'
    local ME, OTHER = { name = 'yo' }, { name = 'otro' }
    local bad, n = {}, 0
    local function play(steps)
        local got = { deed = {}, count = {}, mark = {} }
        local r = Rules.new(ME, {
            deed = function(id) got.deed[id] = (got.deed[id] or 0) + 1 end,
            count = function(k, x) got.count[k] = (got.count[k] or 0) + (x or 1) end,
            mark = function(s, v) got.mark[s] = got.mark[s] or {}; got.mark[s][v] = true end })
        for _, f in ipairs(steps) do r:fact(f[1], f[2], f[3]) end
        return got
    end
    local function kill(cause, by, group, type) return { 'kill', by, { type = type or 'gummy', cause = cause, group = group } } end
    -- `yes`: la da; `no`: lo parecido que no
    local function deed(id, yes, no)
        n = n + 1
        if not play(yes).deed[id] then bad[#bad + 1] = id .. ' no sale' end
        for i, s in ipairs(no) do if play(s).deed[id] then bad[#bad + 1] = ('%s sale con lo que no es (%d)'):format(id, i) end end
    end
    local g1, g2 = {}, {}
    deed('bomba', { kill('blast', ME, g1) }, { { kill('blast', nil, g1) }, { kill('blast', OTHER, g1) }, { kill('stomp', ME) }, { kill('block', ME) } })
    deed('bomba', { kill('thunder', ME, g1) }, {})
    deed('bomba_doble', { kill('blast', ME, g1), kill('blast', ME, g1) },
        { { kill('blast', ME, g1), kill('blast', ME, g2) }, { kill('blast', ME, g1) }, { kill('blast', ME, g1), kill('blast', nil, g1) },
          { kill('roll', ME, g1), kill('roll', ME, g1) } })
    deed('bomba_doble', { kill('blast', ME, g1), kill('stomp', ME), kill('blast', ME, g1) }, {})
    deed('caja_trueno', { kill('thunder', ME, g1) }, { { kill('blast', ME, g1) }, { kill('thunder', nil, g1) } })
    deed('escarabajo_lanzado', { kill('beetle', ME) }, { { kill('beetle', nil) }, { kill('roll', ME) }, { kill('stomp', ME, nil, 'beetle') } })
    deed('bola_nieve', { { 'snowball', ME } }, { { { 'snowball', nil } }, { kill('stomp', ME, nil, 'snowball') } })     -- (darle ya vale: no hace falta vencerlo)
    deed('planta_come', { kill('plant', ME) }, { { kill('plant', nil) }, { kill('stomp', ME, nil, 'carnivoreplant') } })
    deed('a_la_lava', { kill('lava', ME) }, { { kill('lava', nil) }, { kill('spikes', ME) } })
    deed('a_los_pinchos', { kill('spikes', ME) }, { { kill('spikes', nil) }, { kill('lava', ME) } })
    deed('sin_suelo', { kill('block', ME) }, { { kill('block', nil) }, { kill('void', ME) } })
    deed('rodillo_strike', { kill('roll', ME, g1), kill('roll', ME, g1) }, { { kill('roll', ME, g1), kill('roll', ME, g2) }, { kill('roll', ME, g1) } })
    deed('racha', { { 'chain', ME, { n = 4 } } }, { { { 'chain', ME, { n = 1 } }, { 'chain', ME, { n = 2 } }, { 'chain', ME, { n = 3 } } }, { { 'chain', OTHER, { n = 4 } } } })
    deed('planta_bomba', { { 'plant_bomb', ME } }, { { { 'plant_bomb', nil } } })
    deed('planta_escape', { { 'plant_escape', ME } }, { { { 'plant_escape', OTHER } } })
    deed('ladron', { { 'stolen', nil }, { 'thief', ME } }, { { { 'stolen', nil }, { 'died', ME, {} }, { 'thief', ME } }, { { 'stolen', nil }, { 'thief', nil } } })
    deed('ladron', { { 'died', ME, {} }, { 'stolen', nil }, { 'thief', ME } }, {})                -- (morir ANTES de que se la lleve no es «en el camino»)
    deed('traca', { { 'celebrate', ME, { n = 4 } } }, { { { 'celebrate', ME, { n = 3 } } } })
    -- las cuentas
    local function same(what, a, b) n = n + 1; if a ~= b then bad[#bad + 1] = ('%s: %s en vez de %s'):format(what, tostring(a), tostring(b)) end end
    local c = play({ kill('stomp', ME), kill('pound', ME), kill('shatter', ME), kill('blast', ME, g1), kill('goal', ME), kill('stomp', OTHER), kill('lava', nil) }).count
    same('pisotones', c.stomps, 3); same('vencidos', c.kills, 5)
    local kinds = {}
    for _, k in ipairs({ 'gummy', 'gummy_cave', 'gummy_fortress', 'gummy_ice', 'gummy_jungle', 'gummy_magma', 'gummy_star', 'gummy_gigante', 'megagummy',
                         'crabby', 'crabby_cave', 'crabby_fortress', 'crabby_ice', 'crabby_ice_icicle', 'crabby_ice_snow', 'crabby_jungle', 'crabby_lava',
                         'crabby_river', 'crabby_star', 'crabbytramp', 'crabbytramp_ice', 'megacrabby', 'hopper' }) do kinds[#kinds + 1] = kill('stomp', ME, nil, k) end
    local m = play(kinds).mark
    local function size(t) local k = 0; for _ in pairs(t or {}) do k = k + 1 end return k end
    same('clases de Gummy', size(m.gummies), 7); same('clases de Crabby', size(m.crabbies), 8)
    same('los de otro no cuentan', size(play({ kill('stomp', OTHER), kill('lava', nil) }).mark.gummies), 0)
    -- todo lo construido de la sección tiene su regla
    local C = require 'src/achievements/Catalog'
    local rows = 0
    for _, r in ipairs(C.LIST) do if r.section == 'combat' then rows = rows + 1 end end
    same('las 19 de combate, en la lista', rows, 19)
    T.check('combate', #bad == 0, #bad == 0 and ('%d comprobaciones'):format(n) or table.concat(bad, ' · '))
end
