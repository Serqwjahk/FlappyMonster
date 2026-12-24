-- src/world/systems/Seen.lua
-- LO QUE VEÍA CADA JUGADOR. En línea, cada uno ve lo que se mueve un poco en el pasado (lo que tarda la red) y a sí mismo en el presente.
-- Los choques normales (Interactions.run) ya se juzgan con lo que veía; pero lo de los niveles Flappy pega, agarra y empuja desde su
-- propio paso, con la posición de AHORA: a 200 ms, una liana daba a 70 px de donde se la veía (0.6.53, docs/architecture/netcode.md).
-- Aquí está la regla para eso: TODO lo que una entidad Flappy le hace a un jugador se PREGUNTA por aquí.
--   Seen.by(level, pa, e, fn, ...)   fn(e, ...) con `e` (y el mar, que también se mueve) como los veía `pa`
--   Seen.now(level, e, fn, ...)      lo mismo para `level.viewer`: el jugador que da su paso ahora (lo pone el servidor)
-- Solo PREGUNTAR: después de fn la entidad vuelve a su estado de ahora, así que lo que cambie dentro se pierde.
-- `level.rewind(pa, e)` → el estado guardado (números, textos…) de `e` que veía, o nil. Solo lo tiene el servidor
-- (server/srv/sim.lua): un jugador y la predicción del cliente ya preguntan por lo que se ve, y aquí no cuesta nada.
local Seen = {}

-- Los campos simples de `e`, en `into` (vaciada antes)
function Seen.copy(e, into)
    local st = into or {}
    for k in pairs(st) do st[k] = nil end
    for k, v in pairs(e) do
        local tv = type(v)
        if tv ~= 'table' and tv ~= 'function' then st[k] = v end
    end
    return st
end
local stack, depth = {}, 0           -- (el estado de ahora mientras se pregunta; dentro de una pregunta puede ir otra: el mar)

local function back(e, old, now, ...)
    for k, v in pairs(now) do e[k] = v end
    for k in pairs(old) do if now[k] == nil then e[k] = nil end end       -- (lo que ahora es nil vuelve a nil)
    depth = depth - 1
    return ...
end
function Seen.with(e, old, fn, ...)
    if old.alive == false then return nil end                              -- (entonces no estaba: no toca)
    depth = depth + 1
    local now = Seen.copy(e, stack[depth])
    stack[depth] = now
    for k, v in pairs(old) do e[k] = v end
    return back(e, old, now, fn(e, ...))
end

function Seen.by(level, pa, e, fn, ...)
    local old = level and level.rewind and level.rewind(pa, e)
    if not old then return fn(e, ...) end
    local was = level.viewer
    level.viewer = pa
    local a, b, c, d = Seen.with(e, old, fn, ...)
    level.viewer = was
    return a, b, c, d
end
function Seen.now(level, e, fn, ...)
    local old = level.viewer and level.rewind and level.rewind(level.viewer, e)
    if not old then return fn(e, ...) end
    return Seen.with(e, old, fn, ...)
end

-- Las entidades del nivel que tienen el método `name`, en una lista guardada (se rehace si cambia la de vivas)
local NONE = {}
function Seen.having(level, name)
    local live = level and level.liveEntities
    if not live then return NONE end
    local all = level._having
    if not all or all.live ~= live or all.n ~= #live then all = { live = live, n = #live }; level._having = all end
    local c = all[name]
    if not c then
        c = {}
        for _, e in ipairs(live) do if e[name] then c[#c + 1] = e end end
        all[name] = c
    end
    return c
end

return Seen
