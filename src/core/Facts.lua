-- src/core/Facts.lua
-- LOS HECHOS de la partida (docs/gameplay/achievements.md): la simulación CUENTA lo que pasa — «este jugador venció a ese
-- enemigo con una bomba» — y no sabe quién escucha. No guarda, no dibuja, no suena: sin nadie escuchando (el servidor,
-- el editor, la demo del menú, un nivel que no cuenta) no hace nada.
--   Facts.sink             function(name, by, data): la pone un nivel que cuenta y la quita al irse
--   Facts.tell(name, by, data)   by = el PlayerAdventure que lo hizo, o nil (nadie)
local Facts = { sink = nil }

function Facts.tell(name, by, data)
    if Facts.sink then Facts.sink(name, by, data or {}) end
end

return Facts
