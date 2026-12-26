-- PARTIDAS DE VERDAD (solo con SAVES=<carpeta>, p. ej. la del juego): copia las 6 partidas al sitio de la prueba (las de la
-- carpeta solo se LEEN) y dice qué logros darían al abrir el juego
return function(T)
    local dir = os.getenv('SAVES')
    if not dir then print('  (sin SAVES=<carpeta>: nada que mirar)'); return end
    local A, C = require 'src/achievements/Achievements', require 'src/achievements/Catalog'
    local names = {}
    for i = 1, 3 do names[#names + 1] = 'story' .. i .. '.sav'; names[#names + 1] = 'flappy' .. i .. '.sav' end
    local found = 0
    for _, n in ipairs(names) do
        love.filesystem.remove(n); love.filesystem.remove(n .. '.bak')
        local f = io.open(dir .. '/' .. n, 'rb')
        if f then love.filesystem.write(n, f:read('*a')); f:close(); found = found + 1 end
    end
    T.reset()
    local n = require('src/achievements/Credit').run()
    local out = {}
    for _, r in ipairs(C.LIST) do if A.has(r.id) then out[#out + 1] = r.id end end
    local _, pts = A.sum()
    T.check('partidas', found > 0 and n == #out, ('%d partidas: %d logros, %d puntos: %s'):format(found, n, pts, table.concat(out, ' ')))
    for _, f in ipairs(names) do love.filesystem.remove(f); love.filesystem.remove(f .. '.bak') end
    T.reset()
end
