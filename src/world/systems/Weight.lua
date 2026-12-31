-- src/world/systems/Weight.lua
-- EL PESO de lo que está encima de algo, APILADO incluido (el usuario: una caja con algo encima pesa las dos cosas).
-- Una sola regla para todo lo que pesa cosas: el platillo de la Balanza, lo que levanta el chorro del Géiser…
--   * un jugador pesa 1 (+ lo que lleva en las manos); una entidad, su `weight` (1 si no dice nada: la Caja grande 2,
--     la pequeña 1, la Semilla 0,5); lo que VUELA, lo que va en las manos de alguien, los jefes y los fantasmas, nada
--     — salvo el jefe que va en la Balanza (`ridesScale`): pesa su `weight` (0.5.84, el usuario: de pie en un platillo
--     no lo bajaba) —.
--   * encima de X = jugadores de pie en X (`standBody`) y entidades con los pies en su cara de arriba; y lo que esté
--     encima de esas, y así hacia arriba.
-- Simulación (un jugador / servidor): mira level.players y level.liveEntities.
local Weight = {}

local ON_TOP = 4                 -- px: "apoyado" en una cara
local B, EB = {}, {}

function Weight.ofPlayer(pa)
    local c = pa.carrying
    return 1 + ((c and (c.weight or 1)) or 0)
end
function Weight.ofEntity(e) return e.weight or 1 end

-- ¿Cuenta como peso? (`except` = quien pesa: no se pesa a sí mismo)
function Weight.counts(e, except)
    return e ~= except and e.alive and not e.flying and e.state ~= 'carried' and not (e.isGhost and e:isGhost())
           and not (e.def and e.def.boss and not e.ridesScale)
end

local function restsOn(e, x0, x1, y0, y1)
    local eb = e:getOuterBounds(EB)
    local foot = eb.y + eb.h
    return foot >= y0 and foot <= y1 and eb.x + eb.w > x0 and eb.x < x1
end

-- ¿Hay alguna entidad encima de esta cara? Por franjas (Entity.capCols): casi nunca hay nada, y 15 icebergs recorrían todas las
-- del nivel cada uno. Solo dice sí o no: con algo, se hace la cuenta entera, en su orden.
local Entity
local function anyIn(list, base, except, bx0, bx1, by0, by1)
    for i = 1, #list do
        local e = list[i]
        local hw = e.plainBox and e.outerW / 2 + 1
        if (not hw or (e.x + hw > bx0 and e.x - hw < bx1)) and e ~= base
           and Weight.counts(e, except) and restsOn(e, bx0, bx1, by0, by1) then return true end
    end
    return false
end
local function anyOnTop(base, level, except, bx0, bx1, by0, by1)
    Entity = Entity or require 'src/world/entities/base/Entity'
    local cols, rest = Entity.capCols(level, 'weighs')
    if cols then
        for k = math.floor(bx0 / Entity.CAP_COL), math.floor(bx1 / Entity.CAP_COL) do
            local col = cols[k]
            if col and anyIn(col, base, except, bx0, bx1, by0, by1) then return true end
        end
    end
    return anyIn(rest, base, except, bx0, bx1, by0, by1)
end

-- Lo que hay ENCIMA de `base` (un cuerpo, una entidad o un jugador: algo con getOuterBounds), apilado incluido →
-- jugadores, entidades, peso total de todo eso (sin contar `base`)
function Weight.stack(base, level, except)
    local players, ents, w = {}, {}, 0
    local live = level.liveEntities or {}
    local seen, frontier                                     -- (solo si hay algo encima: casi nunca)
    local cur = base
    while cur do
        local b = cur:getOuterBounds(B)
        local bx0, bx1, by0, by1 = b.x, b.x + b.w, b.y - ON_TOP, b.y + ON_TOP
        for _, pa in ipairs(level.players or {}) do
            if pa.standBody == cur and not pa.dying and pa ~= base and not (seen and seen[pa]) then
                players[#players + 1] = pa
                w = w + Weight.ofPlayer(pa)
                seen, frontier = seen or { [base] = true }, frontier or {}
                seen[pa] = true; frontier[#frontier + 1] = pa        -- (una caja apoyada en su cabeza también pesa)
            end
        end
        -- (el ECO de la Campana — types/mechanisms/echobell —: pesa como un jugador, de pie donde lo estuvo él)
        for _, ec in ipairs(level.echoes or {}) do
            if ec.standBody == cur and not (seen and seen[ec]) then
                seen = seen or { [base] = true }
                seen[ec] = true; w = w + 1
            end
        end
        for i = 1, anyOnTop(cur, level, except, bx0, bx1, by0, by1) and #live or 0 do
            local e = live[i]
            -- (`plainBox`: su caja es la normal, centrada en su x: lejos de lado, fuera sin mirar nada más; con 1 px
            --  de margen: en el límite justo decide restsOn, con sus mismos decimales)
            local hw = e.plainBox and e.outerW / 2 + 1
            if (not hw or (e.x + hw > bx0 and e.x - hw < bx1)) and e ~= base and not (seen and seen[e])
               and Weight.counts(e, except) and restsOn(e, bx0, bx1, by0, by1) then
                ents[#ents + 1] = e
                w = w + Weight.ofEntity(e)
                seen, frontier = seen or { [base] = true }, frontier or {}
                seen[e] = true; frontier[#frontier + 1] = e
            end
        end
        cur = frontier and table.remove(frontier)
    end
    return players, ents, w
end

-- Peso de `o` (jugador si `isPlayer`, si no entidad) con todo lo que lleva encima
function Weight.total(o, level, isPlayer, except)
    local own = isPlayer and Weight.ofPlayer(o) or Weight.ofEntity(o)
    local _, _, w = Weight.stack(o, level, except)
    return own + w
end

return Weight
