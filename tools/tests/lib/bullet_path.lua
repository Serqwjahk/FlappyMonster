-- tools/tests/lib/bullet_path.lua
-- ¿HAY CAMINO entre las balas de un dibujo (src/world/systems/Barrage.lua)? Busca con el vuelo de VERDAD (gravedad, aleteo, velocidad a los
-- lados de PlayerFlight) y un cuerpo `k` veces el del jugador: de todos los sitios de los que se puede salir, a cuáles se llega vivo en cada
-- paso. No basta un hueco que se vea: hay que caber por él aleteando.
--   Path.from(b, box, opts) → alive, worst     alive = de cuántos de los sitios de salida (0..1) se llega al final; worst = lo más estrecho
--                                               que se puso (0..1: qué parte de los sitios seguía viva en el peor momento)
--   box = { x0, x1, y0, y1 } la arena · opts = { k = 1.5, pace = 1, secs = lo que dura, keep = { x, y, r } (él y su viento: ahí no se está) }
local Barrage = require 'src/world/systems/Barrage'
local PA = require 'src/player/PlayerAdventure'
local bit = require 'bit'
local Path = {}
local DT, CX, CY, NV = 1 / 15, 16, 12, 9
local V0, V1 = -450, 520                                 -- (vy, en NV pasos)

function Path.from(b, box, o)
    local k, pace = o.k or 1.5, o.pace or 1
    local nx, ny = math.floor((box.x1 - box.x0) / CX), math.floor((box.y1 - box.y0) / CY)
    local hw, hh = PA.OUTER_W * k / 2, PA.OUTER_W * k / 2                  -- (el cuerpo, casi cuadrado)
    local G, FLAP, SPD, R = PA.FLY_GRAVITY, PA.FLY_FLAP, PA.FLY_SPD, Barrage.R
    local dv = (V1 - V0) / (NV - 1)
    local size = nx * ny
    local block = {}
    local function mark(t)
        for i = 0, size - 1 do block[i] = false end
        local n, X, Y, LIVE = Barrage.fill(b, t * pace)
        for i = 1, n do
            if LIVE[i] then
                local cx0, cx1 = math.floor((X[i] - box.x0 - hw - R) / CX + 0.5), math.floor((X[i] - box.x0 + hw + R) / CX - 0.5)
                local cy0, cy1 = math.floor((Y[i] - box.y0 - hh - R) / CY + 0.5), math.floor((Y[i] - box.y0 + hh + R) / CY - 0.5)
                for cy = math.max(0, cy0), math.min(ny - 1, cy1) do for cx = math.max(0, cx0), math.min(nx - 1, cx1) do block[cy * nx + cx] = true end end
            end
        end
        if o.keep then
            local q = o.keep
            for cy = 0, ny - 1 do for cx = 0, nx - 1 do
                local x, y = box.x0 + (cx + 0.5) * CX, box.y0 + (cy + 0.5) * CY
                if (x - q.x) ^ 2 + (y - q.y) ^ 2 < q.r * q.r then block[cy * nx + cx] = true end
            end end
        end
    end
    -- hacia ATRÁS: vivo[t] = desde dónde se llega al final
    local steps = math.floor((o.secs or Barrage.life(b) / pace) / DT)
    local live = {}
    for i = 0, size * NV - 1 do live[i] = true end
    local worst = 1
    local dx = math.floor(SPD * DT / CX)
    for s = steps, 0, -1 do
        mark(s * DT)
        local now, some, free = {}, 0, 0
        for cy = 0, ny - 1 do
            local y = box.y0 + (cy + 0.5) * CY
            for v = 0, NV - 1 do
                local vy = V0 + v * dv
                -- (sin aletear, o aleteando ahora)
                local va = math.min(V1, vy + G * DT)
                local ya, yb = y + (vy + va) / 2 * DT, y + (FLAP + FLAP + G * DT) / 2 * DT
                local ca, cb = math.floor((ya - box.y0) / CY), math.floor((yb - box.y0) / CY)
                if ca < 0 then ca = 0 end
                if cb < 0 then cb = 0 end                                   -- (el techo no hace daño)
                local ia, ib = math.floor((va - V0) / dv + 0.5), math.floor((G * DT) / dv + 0.5)
                for cx = 0, nx - 1 do
                    local at = (cy * nx + cx) * NV + v
                    local ok = false
                    if not block[cy * nx + cx] then
                        free = free + 1
                        for d = -dx, dx, dx do
                            local tx = math.max(0, math.min(nx - 1, cx + d))
                            if ca < ny and live[(ca * nx + tx) * NV + ia] or live[(cb * nx + tx) * NV + ib] then ok = true break end
                        end
                    end
                    now[at] = ok
                    if ok then some = some + 1 end
                end
            end
        end
        live = now
        if s > 0 then worst = math.min(worst, some / (size * NV)) end
    end
    -- de dónde se puede salir: cualquier casilla libre en el primer momento, quieto en el aire (vy ~ 0)
    local v0 = math.floor((0 - V0) / dv + 0.5)
    local good, all = 0, 0
    for i = 0, size - 1 do if not block[i] then all = all + 1; if live[i * NV + v0] then good = good + 1 end end end
    return good / math.max(1, all), worst
end
return Path
