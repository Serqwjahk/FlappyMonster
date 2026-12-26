-- EL ALMACÉN: cada logro una sola vez, cuentas y conjuntos, y todo sigue ahí al volver a abrir el juego
return function(T)
    local C = require 'src/achievements/Catalog'
    local A = require 'src/achievements/Achievements'
    local P = require 'src/achievements/Platform'
    T.reset()
    local keepU, keepP, told, sent = A.onUnlock, P.unlock, {}, {}
    A.onUnlock = function(row) told[#told + 1] = row.id end
    P.unlock = function(row) sent[#sent + 1] = row.id end
    local a, b = A.unlock('isla_pradera'), A.unlock('isla_pradera')
    T.check('una_vez', a == true and b == false and #told == 1 and told[1] == 'isla_pradera' and #sent == 1 and A.has('isla_pradera'),
        ('la primera %s, la segunda %s, avisos %d, plataforma %d'):format(tostring(a), tostring(b), #told, #sent))
    T.check('desconocido', A.unlock('no_existe') == false and not A.has('no_existe') and #told == 1, 'un id que no existe no hace nada')
    local d = A.date('isla_pradera')
    A.load()
    T.check('guardado', A.has('isla_pradera') and A.date('isla_pradera') == d and math.abs(os.time() - d) < 60, 'al volver a abrir, con su fecha')
    T.check('nuevos', A.isNew('isla_pradera') and A.anyNew(), 'sin ver todavía')
    A.seen(); A.load()
    T.check('vistos', not A.isNew('isla_pradera') and not A.anyNew() and A.has('isla_pradera'), 'ya vistos, y siguen ganados')
    -- cuentas y conjuntos: con filas de prueba (las de verdad llegan en el paso 2)
    local rows = { { id = 'zz_cuenta', section = 'combat', mode = 'adventure', points = 5, kind = 'N', goal = 100, key = 'zz_c', step = 1 },
                   { id = 'zz_grupo', section = 'combat', mode = 'adventure', points = 5, kind = 'N', goal = 3, set = 'zz_s', step = 1 } }
    for _, r in ipairs(rows) do table.insert(C.ALL, r) end; C.build()
    A.count('zz_c', 99)
    local h, g = A.progress('zz_cuenta')
    local before = A.has('zz_cuenta')
    A.save(); A.load()
    local h2 = A.progress('zz_cuenta')
    A.count('zz_c')
    T.check('cuenta', h == 99 and g == 100 and not before and h2 == 99 and A.has('zz_cuenta'), ('99 / 100 %s → 100 %s'):format(tostring(before), tostring(A.has('zz_cuenta'))))
    A.count('zz_c', 5)
    T.check('tope', A.progress('zz_cuenta') == 100, 'no pasa de su meta en la pantalla')
    A.mark('zz_s', 'a'); A.mark('zz_s', 'a'); A.mark('zz_s', 'b')
    local s2, no = A.progress('zz_grupo'), A.has('zz_grupo')
    A.save(); A.load()
    A.mark('zz_s', 'b'); A.mark('zz_s', 'c')
    T.check('conjunto', s2 == 2 and not no and A.has('zz_grupo'), ('a a b = %d; al volver, b c lo completa'):format(s2))
    T.check('sin_cuenta', select('#', A.progress('isla_pradera')) == 0 or A.progress('isla_pradera') == nil, 'los que no cuentan no tienen progreso')
    for _ = 1, #rows do table.remove(C.ALL) end; C.build()
    A.onUnlock, P.unlock = keepU, keepP
    T.reset()
end
