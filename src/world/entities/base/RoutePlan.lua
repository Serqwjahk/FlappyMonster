-- RUTA POR EL TERRENO para una entidad que corre y salta DE VERDAD (hoy el Crabby ladrón, items/flagthief): de una casilla de
-- pie a otra andando, saltando con gravedad y usando trampolines, sin atravesar nada. No es el bot (src/ai/BotNav.lua juega
-- como el jugador, con su salto doble y su mapa entero): aquí los saltos son los de la entidad y solo se mira lo que hace falta.
--   local co = RoutePlan.start(level, c, r, tc, tr, { speed, avoid })   avoid = { c, r }: no pasar andando por ahí (saltarlo)
--   local done, steps = RoutePlan.step(co, n)      n casillas por llamada (A*: no da tirones); steps = nil si no hay camino
--   pasos: { kind = 'walk' | 'jump', c, r, [x0, y0, x1, y1, vx, vy, T, tramp] }
-- Filas: la casilla donde están los pies (Level:isStandable); sobre un trampolín, la suya, con los pies en su cojín.
local RoutePlan = {}
local HALF, TALL = 20, 84                 -- lo que tiene que caber por el aire (él y la bandera)
local UP, DOWN, FAR = 4, 9, 7             -- casillas: lo que sube y baja de un salto, y a lo ancho
local TRAMP_UP, TRAMP_FAR, TRAMP_VY = 4, 8, 994
RoutePlan.PAD = 28                        -- px: la cara de un trampolín recogido, bajo el borde de su casilla
local VX_MAX, MARGIN = 470, 6

local function key(c, r) return r * 4096 + c end

-- Los trampolines que miran arriba y lo demás macizo que ocupa una casilla
local function bodies(level)
    local tramps, solid = {}, {}
    for _, e in ipairs(level.liveEntities or {}) do
        if e.alive and e.isSolidBody and e:isSolidBody() then
            local k = key(math.floor(e.x / TILE_PX) + 1, math.floor(e.y / TILE_PX) + 1)
            if e.bouncyFace and e.dir == 'up' then tramps[k] = e else solid[k] = true end
        end
    end
    return tramps, solid
end

local function footY(tramps, c, r)
    return r * TILE_PX - (tramps[key(c, r)] and (TILE_PX - RoutePlan.PAD) or 0)
end

-- ¿Pasa el arco sin tocar roca? (las plataformas de un sentido se cruzan subiendo; bajando, solo la de llegada)
local function clear(level, x0, y0, vx, vy, g, T, y1)
    local n = math.max(6, math.ceil(T * 24))
    for i = 1, n - 1 do
        local t = T * i / n
        local x, y = x0 + vx * t, y0 + vy * t + g * t * t / 2
        local down = vy + g * t > 0
        for s = -1, 1, 2 do
            if level:collisionAt(x + s * HALF, y - 3) or level:collisionAt(x + s * HALF, y - TALL / 2)
               or level:collisionAt(x + s * HALF, y - TALL) then return false end
        end
        if down and y < y1 - 6 and level:collisionAt(x, y - 3, true) then return false end
        if level:hasSpikeCellInBox(x - HALF, y - TALL, HALF * 2, TALL - 4) then return false end
    end
    return true
end

-- El salto de (x0, y0) a (x1, y1): el más bajo que cabe, o nil
local HOPS = { 40, 100, 150 }
local function arc(level, x0, y0, x1, y1, tramp, high)
    local g = ADV_GRAVITY
    for i = 1, tramp and 1 or #HOPS do
        local h = tramp and TRAMP_VY * TRAMP_VY / (2 * g) or math.max(0, y0 - y1) + math.max(HOPS[i], high or 0)
        local fall = h + (y1 - y0)
        if fall > 24 then
            local vy = -math.sqrt(2 * g * h)
            local T = -vy / g + math.sqrt(2 * fall / g)
            local vx = (x1 - x0) / T
            if math.abs(vx) <= VX_MAX and clear(level, x0, y0, vx, vy, g, T, y1) then
                return { kind = 'jump', x0 = x0, y0 = y0, x1 = x1, y1 = y1, vx = vx, vy = vy, T = T, tramp = tramp }
            end
        end
    end
end

local function search(level, c0, r0, tc, tr, opt)
    local speed, av = opt.speed or 340, opt.avoid
    local tramps, solid = bodies(level)
    local lo, hi = math.min(c0, tc) - 8, math.max(c0, tc) + 8
    local function stand(c, r)
        if c < math.max(1, lo) or c > math.min(level.tileW, hi) or r < 2 or r > level.tileH then return false end
        local k = key(c, r)
        return not solid[k] and not solid[key(c, r - 1)] and level:isStandable(c, r)
    end
    local function walkable(c, r)
        if tramps[key(c, r)] or not stand(c, r) then return false end
        return not (av and av.r and math.abs(r - av.r) <= 1 and math.abs(c - av.c) <= 1)
    end
    local X = function(c) return (c - 0.5) * TILE_PX end
    local cost, from, shut, open = { [key(c0, r0)] = 0 }, {}, {}, { { c0, r0 } }
    local function relax(c, r, pc, pr, w, st)
        local k = key(c, r)
        local g = cost[key(pc, pr)] + w
        if shut[k] or (cost[k] and cost[k] <= g) then return end
        if not cost[k] then open[#open + 1] = { c, r } end
        cost[k] = g
        st.c, st.r, st.pc, st.pr = c, r, pc, pr
        from[k] = st
    end
    local count = 0
    while #open > 0 do
        local bi, bf
        for i, q in ipairs(open) do
            local f = cost[key(q[1], q[2])] + math.abs(q[1] - tc) * TILE_PX / VX_MAX
            if not bf or f < bf then bi, bf = i, f end
        end
        local c, r = open[bi][1], open[bi][2]
        table.remove(open, bi)
        local k = key(c, r)
        shut[k] = true
        if c == tc and r == tr then
            local out = {}
            while from[k] do local s = from[k]; table.insert(out, 1, s); k = key(s.pc, s.pr) end
            return out
        end
        local tramp = tramps[k]
        local y0 = footY(tramps, c, r)
        for d = -1, 1, 2 do
            local flat = not tramp and walkable(c + d, r)
            if flat then relax(c + d, r, c, r, TILE_PX / speed, { kind = 'walk' }) end
            local run = flat                                       -- (¿se llega andando? entonces no hace falta saltar ahí)
            for n = 1, tramp and TRAMP_FAR or FAR do
                local cc = c + d * n
                run = run and walkable(cc, r)
                for rr = r - (tramp and TRAMP_UP or UP), r + DOWN do
                    if not (rr == r and run) and not (flat and rr == r and n < 3 and not av) and stand(cc, rr)
                       and not (av and av.r and math.abs(rr - av.r) <= 1 and math.abs(cc - av.c) <= 1) then
                        local high = av and av.r and (av.c - c) * (av.c - cc) < 0 and 150 or nil     -- (por encima del jugador)
                        local s = arc(level, X(c), y0, X(cc), footY(tramps, cc, rr), tramp, high)
                        if s then
                            -- (caer en el borde o en un trampolín cuesta un poco más: prefiere suelo firme)
                            local edge = (stand(cc - 1, rr) and stand(cc + 1, rr)) and 0 or 0.12
                            relax(cc, rr, c, r, s.T + 0.18 + edge, s)
                        end
                    end
                end
            end
        end
        count = count + 1
        if count % 4 == 0 then coroutine.yield() end
        if count > 900 then return nil end
    end
    return nil
end

function RoutePlan.start(level, c, r, tc, tr, opt)
    return coroutine.create(function() return search(level, c, r, tc, tr, opt or {}) end)
end

-- → hecho, pasos (nil = no hay camino). `n` = tandas de 4 casillas en esta llamada
function RoutePlan.step(co, n)
    for _ = 1, n or 3 do
        local ok, res = coroutine.resume(co)
        if not ok then error(res) end
        if coroutine.status(co) == 'dead' then return true, res end
    end
    return false
end

-- Todo de una vez (pruebas)
function RoutePlan.now(...) local _, s = RoutePlan.step(RoutePlan.start(...), 1e6); return s end

-- El trampolín listo que hay en esa casilla, si lo hay
function RoutePlan.trampAt(level, c, r) return bodies(level)[key(c, r)] end

return RoutePlan
