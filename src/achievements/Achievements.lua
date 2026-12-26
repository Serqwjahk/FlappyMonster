-- src/achievements/Achievements.lua
-- EL ALMACÉN DE LOGROS: qué se ha ganado y cuándo, las cuentas y lo que falta por ver (docs/gameplay/achievements.md).
-- Uno para todo el juego, no uno por partida: borrar una partida o un Game Over no quita nada.
-- `achievements.dat` por SaveFile (con su copia `.bak`):
--   { version, got = { [id] = { t = fecha, new = true si no se ha visto } }, count = { [clave] = n },
--     set = { [grupo] = { [valor] = true } }, credited = { [id] = true } }   (credited: src/achievements/Credit.lua)
-- Lo que no conoce (de una versión más nueva) se conserva tal cual.
-- Solo el juego de cada uno: la simulación compartida no lo toca (el servidor no lo carga).
local Catalog  = require 'src/achievements/Catalog'
local Platform = require 'src/achievements/Platform'
local SaveFile = require 'src/core/SaveFile'

local A = { FILE = 'achievements.dat', onUnlock = nil }    -- (onUnlock(row): el aviso, src/ui/AchievementBanner.lua)
local data, dirty = nil, false

local function tab(v) return type(v) == 'table' and v or {} end

function A.load()
    data = tab(SaveFile.read(A.FILE))
    data.version = type(data.version) == 'number' and data.version or 1
    data.got, data.count, data.set, data.credited = tab(data.got), tab(data.count), tab(data.set), tab(data.credited)
    dirty = false
end
local function D() if not data then A.load() end; return data end

-- Escribe si hay algo por escribir (al ganar uno, en el acto; las cuentas: al terminar o dejar un nivel y al cerrar)
function A.save()
    if data and dirty and SaveFile.write(A.FILE, data) then dirty = false end
end

local function entry(id) local e = Catalog.get(id) and D().got[id]; return type(e) == 'table' and e or nil end
function A.has(id) return entry(id) ~= nil end
function A.date(id) local e = entry(id); return e and tonumber(e.t) or nil end

-- true si es nuevo. `quiet`: sin aviso (lo ya hecho en las partidas guardadas: Credit)
function A.unlock(id, quiet)
    local row = Catalog.get(id)
    if not row or A.has(id) then return false end
    D().got[id] = { t = os.time(), new = true }
    dirty = true
    if not quiet then A.save() end                       -- (los de Credit: los guarda él, todos de una vez)
    Platform.unlock(row)
    if A.onUnlock and not quiet then A.onUnlock(row) end
    return true
end

local function size(t) local n = 0; for _ in pairs(tab(t)) do n = n + 1 end; return n end
local function have(row)
    if row.key then return tonumber(D().count[row.key]) or 0 end
    return size(D().set[row.set])
end
local function reach(field, name, quiet)
    for _, r in ipairs(Catalog.LIST) do
        if r[field] == name and have(r) >= r.goal then A.unlock(r.id, quiet) end
    end
end

function A.count(key, n)
    local c = D().count
    c[key] = (tonumber(c[key]) or 0) + (n or 1)
    dirty = true
    reach('key', key)
end
-- (`quiet`: como en unlock)
function A.mark(set, value, quiet)
    local s = D().set
    s[set] = tab(s[set])
    if s[set][value] then return end
    s[set][value] = true
    dirty = true
    reach('set', set, quiet)
end

-- La hora del aparato (0-23)
function A.hour() return tonumber(os.date('%H')) end

-- NIVEL TERMINADO (los mapas de la historia y de Flappy, el tutorial): los de progreso que ya se cumplen. `ctx`: Checks.lua
function A.finished(ctx)
    local Checks = require 'src/achievements/Checks'
    for _, r in ipairs(Catalog.LIST) do
        if r.kind == 'P' and not A.has(r.id) then
            -- (con pcall: una partida con datos imposibles no puede dejar al jugador sin sus resultados)
            local ok, met = pcall(Checks.met, r, ctx)
            if ok and met then A.unlock(r.id) end
        end
    end
    -- (dos que no salen de la partida: perder contra el bot, y la hora a la que se termina)
    if ctx.bonus and ctx.result and ctx.result.won == false then A.unlock('tostadora') end
    local h = A.hour()
    if h and h >= 2 and h < 5 then A.unlock('madrugada') end
    A.save()
end

-- LO QUE APUNTAN las hazañas (src/achievements/Rules.lua) jugando a `mode` ('story' | 'tutorial' | 'flappy'): solo lo que es
-- de ese modo (un enemigo vencido volando no es de los de Aventura)
function A.out(mode)
    local here = mode == 'flappy' and 'flappy' or 'adventure'
    local function mine(r) return r.mode == 'both' or r.mode == here end
    local function any(field, name)
        for _, r in ipairs(Catalog.LIST) do if r[field] == name and mine(r) then return true end end
        return false
    end
    return {
        deed  = function(id) local r = Catalog.get(id); if r and mine(r) then A.unlock(id) end end,
        count = function(key, n) if any('key', key) then A.count(key, n) end end,
        mark  = function(set, v) if any('set', set) then A.mark(set, v) end end,
    }
end

-- lo que lleva y su meta (nil si no es de contar)
function A.progress(id)
    local row = Catalog.get(id)
    if not row or not row.goal then return nil end
    return A.has(id) and row.goal or math.min(have(row), row.goal), row.goal
end

-- ganados y puntos: de una lista de filas (o de todas)
function A.sum(rows)
    local n, pts = 0, 0
    for _, r in ipairs(rows or Catalog.LIST) do if A.has(r.id) then n, pts = n + 1, pts + r.points end end
    return n, pts
end

-- LOS QUE NO SE HAN VISTO en la pantalla (el punto del trofeo y el de cada ficha)
function A.isNew(id) local e = entry(id); return e ~= nil and e.new == true end
function A.anyNew()
    for _, r in ipairs(Catalog.LIST) do if A.isNew(r.id) then return true end end
    return false
end
function A.seen()
    for _, r in ipairs(Catalog.LIST) do
        if A.isNew(r.id) then D().got[r.id].new = nil; dirty = true end
    end
    A.save()
end

function A.isCredited(id) return D().credited[id] == true end
function A.credited(id) if not A.isCredited(id) then D().credited[id] = true; dirty = true end end

return A
