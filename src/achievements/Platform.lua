-- src/achievements/Platform.lua
-- La PLATAFORMA (Google Play, cuando toque: docs/design/achievements.md, paso 4). Hoy no hace nada. El puente de Android
-- llenará estas dos funciones; el resto del juego no se entera.
--   Platform.unlock(row)   se acaba de ganar (row.playId: su id allí)
--   Platform.sync(rows)    todos los ya ganados, al iniciar sesión: nadie pierde los de antes
local Platform = {}
function Platform.unlock(row) end
function Platform.sync(rows) end
return Platform
