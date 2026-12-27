-- LOS SITIOS: lo que un logro necesita del mundo está en un nivel de las campañas (o en el tutorial). Si un rediseño lo quita,
-- el logro se queda sin poder hacerse: se cambia el logro o se vuelve a poner (docs/gameplay/achievements.md § Can they be done?)
return function(T)
    local json = require 'libs/json'
    local Worlds = require 'src/story/Worlds'
    local levels = {}
    local function add(id) levels[id] = json.decode(love.filesystem.read('assets/levels/' .. id .. '.json')) end
    for w = 1, Worlds.count() do for _, n in ipairs(Worlds.nodes(w)) do add(n.id) end end
    add('tutorial')
    -- → en qué niveles hay un `type` (y, si se dice, que cumpla `ok(props)`)
    local function where(type, ok)
        local out = {}
        for id, L in pairs(levels) do
            for _, e in ipairs(L.entities or {}) do
                if e.type == type and (not ok or ok(e.props or {})) then out[#out + 1] = id; break end
            end
        end
        table.sort(out)
        return out
    end
    local bad, n = {}, 0
    local function need(what, list, level)
        n = n + 1
        local found = #list > 0
        if level then found = false; for _, id in ipairs(list) do found = found or id == level end end
        if not found then bad[#bad + 1] = what .. (level and (' (se espera en ' .. level .. ')') or '') end
        if os.getenv('LOG') then print(('   %-22s %s'):format(what, table.concat(list, ' '))) end
    end
    need('Claudio', where('claudio'), 'tutorial')
    need('el ladrón de banderas', where('flagthief'), 'canon_trampolines')
    need('la Boca de piedra', where('door', function(p) return p.source == 'toll' end), 'caldera_roja')
    need('un casco', where('helmet'), 'caldera_roja')
    need('un pingüino', where('penguin'))
    need('el jefe de la balanza', where('giantbeetle'), 'templo_escarabajo')       -- (el que lanza al jugador contra el techo)
    need('su balanza', where('scale'), 'templo_escarabajo')
    need('una planta carnívora', where('carnivoreplant'))
    need('un trampolín', where('trampoline'))
    -- cada clase de las dos familias (la de hielo, con cualquiera de sus formas)
    local Catalog = require 'src/achievements/Catalog'
    local Rules = require 'src/achievements/Rules'
    for _, family in ipairs({ Rules.GUMMIES, Rules.CRABBIES }) do
        for _, t in ipairs(family) do
            local list = where(t)
            if t == 'crabby_ice' then for _, v in ipairs({ 'crabby_ice_icicle', 'crabby_ice_snow' }) do for _, id in ipairs(where(v)) do list[#list + 1] = id end end end
            need(t, list)
        end
    end
    local function goal(id) return Catalog.get(id).goal end
    local kinds = #Rules.GUMMIES == goal('todos_gummies') and #Rules.CRABBIES == goal('todos_crabbies')
    if not kinds then bad[#bad + 1] = ('las familias tienen %d y %d clases y se piden %s y %s'):format(#Rules.GUMMIES, #Rules.CRABBIES, tostring(goal('todos_gummies')), tostring(goal('todos_crabbies'))) end
    T.check('sitios', #bad == 0, #bad == 0 and (n .. ' cosas, cada una en su nivel') or 'faltan: ' .. table.concat(bad, ' · '))
end
