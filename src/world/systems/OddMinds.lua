-- src/world/systems/OddMinds.lua
-- LAS RAREZAS de la Mente del Espejo (docs/design/mente-del-espejo.md): cómo actúan "raro" los recuerdos del Espejo.
-- Cualquier enemigo o trampa las lleva con su prop `odd` (Entity.create la copia en `e.odd`); este módulo envuelve su
-- paso en Sim.stepEntities (el paso compartido: un jugador y servidor; regla de oro 2, en la BASE y genérico):
--   'rewind'  DISCO RAYADO: cada REWIND_T s vuelve, con un chasquido, a donde estaba al empezar la vuelta (posición,
--             velocidad, mirando a dónde), como una aguja que salta atrás. Lo que hace entre medias es lo suyo.
--   'watch'   NO LO MIRES: solo se mueve mientras el jugador más cercano le da la ESPALDA; si lo mira (de frente y a
--             menos de WATCH_X / WATCH_Y), se queda congelado en su sitio. Tocarlo sigue haciendo lo de siempre.
--   'stutter' FOTOGRAMAS PERDIDOS: se queda clavado un instante (STUTTER_HOLD s) y luego recupera de golpe todo el
--             tiempo perdido, en pasos pequeños dentro del mismo fotograma (la física no se rompe): se mueve a saltos,
--             como un vídeo al que le faltan cuadros. Luego anda normal un rato (STUTTER_RUN s) y vuelta a empezar.
--   'backwards' ANDA HACIA ATRÁS: se mueve como siempre, pero se DIBUJA mirando al otro lado (solo dibujo:
--             SceneLayers.drawEntity lo da la vuelta alrededor de su centro).
--   'wrongmem' RECUERDO EQUIVOCADO: se mueve como siempre; a ratos, un instante, se DIBUJA como otro enemigo del nivel
--             (solo dibujo: src/fx/MirrorMarks.lua, MirrorMarks.wrong).
-- LAS COMUNES (2026-12-18, el usuario: "fotogramas perdidos y recuerdo equivocado más comunes, casi generales, para
-- CASI todas las entidades"): en un nivel con `mirror`, sin ponerlas a mano, la mayoría de los ENEMIGOS y TRAMPAS (no
-- jefes) tienen fotogramas perdidos (AMBIENT_SHARE.stutter) y la mayoría de los ENEMIGOS, recuerdo equivocado
-- (AMBIENT_SHARE.wrongmem); cada una se elige aparte por su sitio (estable), así que unos tienen las dos, otros una y
-- unos pocos ninguna. No se suman a 'rewind' / 'watch' (ya mueven a su manera). `odd = 'plain'` = ninguna, ni las
-- comunes. OddMinds.ambient(e, level, que) lo dice (también para el dibujo: SceneLayers).
-- ('mimic', el REFLEJO que imitaba al jugador al revés, se quitó el 2026-12-18 — el usuario: "en la práctica no me
--  terminó de convencer" —; un nivel que aún lo lleve se mueve normal.)
-- Sin love.graphics ni Sound: los avisos (el chasquido) van por `level.onOdd(e, que)`, si quien juega lo pone.
local OddMinds = {}

local T = TILE_PX or 64
OddMinds.REWIND_T    = 2.6
OddMinds.WATCH_X     = 13 * T
OddMinds.WATCH_Y     = 7 * T
OddMinds.STUTTER_HOLD = { 0.10, 0.32 }         -- (s clavado: de … a …)
OddMinds.STUTTER_RUN  = { 0.12, 0.55 }         -- (s normal entre una y otra)
OddMinds.STUTTER_STEP = 1 / 60                 -- (al recuperar: pasos de como mucho esto)
OddMinds.AMBIENT_SHARE = { stutter = 0.8, wrongmem = 0.8 }
local AMBIENT_CATS = { stutter = { Enemigos = true, Trampas = true }, wrongmem = { Enemigos = true } }
local SALT = { stutter = 11, wrongmem = 29 }

local function rewind(e, level, dt)
    if not e.mmRec then
        e.mmRec = { x = e.x, y = e.y, vx = e.vx, vy = e.vy, facing = e.facing, baseY = e.baseY, t = 0 }
    end
    e:update(dt, level)
    local r = e.mmRec
    r.t = r.t + dt
    if r.t >= OddMinds.REWIND_T and e.alive and e.state ~= 'dead' and not (e.isGhost and e:isGhost()) then
        e.x, e.y, e.vx, e.vy, e.facing, e.baseY = r.x, r.y, r.vx or 0, r.vy or 0, r.facing, r.baseY
        r.t = 0
        e.mmSkipT = 0.15                                             -- (para el dibujo: un instante de estática)
        if level.onOdd then level.onOdd(e, 'skip') end
    end
    if e.mmSkipT then e.mmSkipT = e.mmSkipT > dt and e.mmSkipT - dt or nil end
end

local function watched(e, level)
    for _, pa in ipairs(level.players or {}) do
        if not pa.dying and not pa.dead then
            local dx, dy = e.x - pa.x, e.y - pa.y
            if math.abs(dx) < OddMinds.WATCH_X and math.abs(dy) < OddMinds.WATCH_Y and dx * (pa.facing or 1) > 0 then
                return true
            end
        end
    end
    return false
end

local function watch(e, level, dt)
    local frozen = e.alive and e.state ~= 'dead' and watched(e, level)
    e.mmFrozen = frozen or nil
    if not frozen then e:update(dt, level) end
end

-- (azar estable sin math.random: el n-ésimo valor de cada entidad, de su sitio — la partida no cambia de una vez a otra —)
local function hash01(e, n)
    local h = ((e.col or 0) * 73856093 + (e.row or 0) * 19349663 + n * 83492791) % 1000003
    return (h % 1000) / 1000
end
local function between(r, e, n) return r[1] + (r[2] - r[1]) * hash01(e, n) end

local function stutter(e, level, dt)
    local s = e.mmSt
    if not s then
        s = { n = 0, hold = false, t = between(OddMinds.STUTTER_RUN, e, 0), owed = 0 }
        e.mmSt = s
    end
    s.t = s.t - dt
    if not s.hold then
        e:update(dt, level)
        if s.t <= 0 and e.alive and e.state ~= 'dead' then
            s.n = s.n + 1
            s.hold, s.t = true, between(OddMinds.STUTTER_HOLD, e, s.n)
        end
        return
    end
    s.owed = s.owed + dt                                             -- (clavado: el tiempo se le debe)
    if s.t > 0 and e.alive and e.state ~= 'dead' then return end
    local owed, h = s.owed, OddMinds.STUTTER_STEP
    local n = math.min(40, math.max(1, math.ceil(owed / h - 1e-6)))
    for _ = 1, n do
        e:update(owed / n, level)
        if not e.alive then break end
    end
    s.owed, s.hold = 0, false
    s.n = s.n + 1
    s.t = between(OddMinds.STUTTER_RUN, e, s.n)
end

local STEP = { rewind = rewind, watch = watch, stutter = stutter }

-- ¿lleva la rareza `kind` ('stutter' | 'wrongmem')? La suya, o la COMÚN de un nivel con `mirror` (arriba)
function OddMinds.ambient(e, level, kind)
    local odd = e.odd
    if odd == kind then return true end
    if not (level and level.mirror) or odd == 'plain' or odd == 'rewind' or odd == 'watch' then return false end
    local c = e._mmAmb
    if not c then c = {}; e._mmAmb = c end
    local v = c[kind]
    if v == nil then
        local def = e.def
        v = def ~= nil and not def.boss and AMBIENT_CATS[kind][def.category] == true
            and hash01(e, SALT[kind]) < OddMinds.AMBIENT_SHARE[kind]
        c[kind] = v
    end
    return v
end

-- El paso de una entidad con rareza (en lugar de e:update); sin rareza conocida, su paso de siempre (o, en un nivel
-- con `mirror`, los fotogramas perdidos comunes)
function OddMinds.update(e, level, dt)
    local f = STEP[e.odd]
    if not f and OddMinds.ambient(e, level, 'stutter') then f = stutter end
    if f then f(e, level, dt) else e:update(dt, level) end
end

return OddMinds
