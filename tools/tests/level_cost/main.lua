-- tools/tests/level_cost — ¿VA A 60 EN UNA CONSOLA? Lo que cuesta cada zona de un nivel, o cada copia de un enemigo, contra un
-- límite (docs/testing/performance.md § The budget). Solo (run.sh changed / release) para cada nivel o entidad que cambia.
--   tools/tests/run.sh level_cost -- assets/levels/x.json [b.json ...]     un nivel, por zonas de 16 casillas
--   tools/tests/run.sh level_cost ENT=mortar[,crabby]                      lo que cuesta CADA copia de un enemigo despierto
--   ZCOL=<columna> INSTR=2                                                 qué funciones pesan en esa zona (GARB=1: su basura)
-- La medida son millones de INSTRUCCIONES por fotograma, como en la Switch: sin el compilador y con el borde simple. No baila
-- con el PC cargado. Donde no hay contador (Mac, Windows) se calcula por tiempo: es aproximado y solo avisa, no falla.
-- Límites: LIMITS, y los niveles que ya se pasaban, en limits.txt.
-- Es la escena `zonas` / `copia` de tools/tests/perf con todo elegido.
love.filesystem.setSymlinksEnabled(true)
local levels = {}
for _, a in ipairs(arg or {}) do
    local id = a:match('([^/]+)%.json$')
    if id then levels[#levels + 1] = id end
end
local real = os.getenv
local ent = real('ENT')
local fixed = { INSTR = '1', JIT = '0', EDGE = 'simple', PROFILE = '0', SEED = '7', BUDGET = '1',
    SCENES = ent and ('copia:' .. ent:gsub(',', '+')) or ('zonas:' .. table.concat(levels, '+')) }
os.getenv = function(k) return real(k) or fixed[k] end
if not ent and not levels[1] then
    print('FALLA  falta el nivel: tools/tests/run.sh level_cost -- assets/levels/x.json   (o ENT=<enemigo>)')
    love.event.quit(1)
    return
end
love.filesystem.load('tools/tests/perf/main.lua')()
