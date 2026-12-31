-- src/world/level/ViewCells.lua
-- LAS CASILLAS QUE SE VEN Y CUMPLEN ALGO, sin barrer la pantalla en cada fotograma. La lava, el aire caliente, las gotas
-- del hielo y el agua miraban cada uno todas las casillas visibles (~250) en cada fotograma para, casi siempre, no
-- encontrar nada: sin JIT (Switch, Android), del 5 al 8 % del fotograma. Aquí la lista se guarda y se rehace solo si la
-- ventana de casillas cambia (la cámara cruza una), si cambia alguna casilla (`level.tileVersion`: LevelTiles y
-- PhaseBlocks la suben) o, por si un sitio olvida subirla, cada MAX_AGE fotogramas.
--   ViewCells.get(level, key, c0, c1, r0, r1, pred) → lista plana { col, fila, col, fila… } (por filas), cuántos números
--     pred(level, col, fila): solo puede depender de las casillas (nada que se mueva: ni inundaciones ni entidades)
local ViewCells = { MAX_AGE = 30 }

function ViewCells.get(level, key, c0, c1, r0, r1, pred)
    local all = level._viewCells
    if not all then all = {}; level._viewCells = all end
    local v = all[key]
    if not v then v = { n = 0, age = ViewCells.MAX_AGE, list = {} }; all[key] = v end
    v.age = v.age + 1
    local ver = level.tileVersion
    if v.age <= ViewCells.MAX_AGE and v.c0 == c0 and v.c1 == c1 and v.r0 == r0 and v.r1 == r1 and v.ver == ver
       and v.tiles == level.tiles then return v.list, v.n end
    v.age, v.c0, v.c1, v.r0, v.r1, v.ver, v.tiles = 0, c0, c1, r0, r1, ver, level.tiles
    local list, n = v.list, 0
    for r = r0, r1 do
        for c = c0, c1 do
            if pred(level, c, r) then list[n + 1], list[n + 2] = c, r; n = n + 2 end
        end
    end
    v.n = n
    return list, n
end

return ViewCells
