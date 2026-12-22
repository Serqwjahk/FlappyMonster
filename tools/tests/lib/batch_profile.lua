-- tools/tests/lib/batch_profile.lua — QUIÉN CORTA LOS LOTES DE DIBUJO (docs/testing/performance.md): LÖVE junta en un
-- lote los dibujos seguidos con la misma textura y el mismo estado; cada cambio (otra imagen, setShader, setCanvas,
-- setScissor, setBlendMode, una figura sin textura…) cierra el lote y cuesta una llamada de dibujo (en la Switch 2,
-- con Zink, unos 20 µs cada una). Envuelve las funciones de love.graphics y apunta a la línea del juego que hizo la
-- llamada en la que subió el contador de llamadas de dibujo. Lo usa el arnés perf (BATCH=1).
--   local B = require 'tools/tests/lib/batch_profile'
--   B.wrap()               envuelve (una vez)
--   B.reset() / B.on(v)    pone a cero / mide o no
--   B.top(n, per)          → { {sitio, llamadas / per}, ... } los n sitios que más cortan
local B = {}
local cuts, measuring, wrapped = {}, false, false

-- (lo que no dibuja ni cambia estado: no hace falta mirarlo)
-- (setShader y setCanvas sí se miran: también cortan)
local SKIP = { getStats = true, getWidth = true, getHeight = true, getDimensions = true, getColor = true,
               getFont = true, getCanvas = true, getShader = true, getScissor = true, getBlendMode = true,
               push = true, pop = true, translate = true, scale = true, rotate = true, origin = true, shear = true,
               setColor = true, getDPIScale = true, transformPoint = true, inverseTransformPoint = true,
               applyTransform = true, replaceTransform = true, isActive = true, getStackDepth = true }

-- La primera línea fuera de love.graphics y de este archivo, con el nombre de la función de love.graphics, y la de quien
-- la llamó (← …: un dibujo genérico — Anim, SpriteStrip — dice así de quién es)
local function site(fname)
    for lvl = 3, 12 do
        local i = debug.getinfo(lvl, 'Sl')
        if not i then break end
        local src = i.short_src or '?'
        if not src:match('batch_profile') and not src:match('fx/Atlas') and i.what ~= 'C' then
            local from = ''
            for k = 1, 2 do                                  -- (dos niveles hacia arriba)
                local up = debug.getinfo(lvl + k, 'Sl')
                if not up or up.what == 'C' then break end
                from = from .. '  ← ' .. up.short_src:gsub('^src/', '') .. ':' .. (up.currentline or 0)
            end
            return src .. ':' .. (i.currentline or 0) .. ' ' .. fname .. from
        end
    end
    return '? ' .. fname
end

function B.wrap()
    if wrapped then return end
    wrapped = true
    local g = love.graphics
    local getStats = g.getStats
    local st = {}
    for name, f in pairs(g) do
        if type(f) == 'function' and not SKIP[name] and not name:match('^new') then
            g[name] = function(...)
                if not measuring then return f(...) end
                local c0 = getStats(st).drawcalls
                local a, b, c, d = f(...)
                local dc = getStats(st).drawcalls - c0
                if dc > 0 then
                    local k = site(name)
                    cuts[k] = (cuts[k] or 0) + dc
                end
                return a, b, c, d
            end
        end
    end
end

function B.reset() cuts = {} end
function B.on(v) measuring = v and true or false end

function B.top(n, per)
    local l = {}
    for k, v in pairs(cuts) do l[#l + 1] = { k, v / (per or 1) } end
    table.sort(l, function(a, b) return a[2] > b[2] end)
    local out = {}
    for i = 1, math.min(n, #l) do out[i] = l[i] end
    return out
end

return B
