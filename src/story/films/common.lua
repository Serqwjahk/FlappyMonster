-- src/story/films/common.lua
-- Lo que comparten las películas de la historia (intro, final, persecución y guarida): medidas de los decorados
-- (el cráter, la ladera, el Valle, el mar con la cantera), el vuelo de los flappies de la campaña Flappy, los
-- sitios del mapa donde caen los fragmentos, el Reflejo corriendo, los fragmentos que lleva el monstruo y unas
-- cuantas curvas. CUÁNTOS jefes y fragmentos hay y dónde está cada uno NO se escribe aquí: sale del catálogo
-- (assets/story/shards.json, src/story/Shards.lua) y del mapa (Worlds.LIST, overworld.json); las escenas que van
-- uno por uno (y su música) se alargan solas con `plus` en films.json (src/story/Film.lua).
local Stage = require 'src/story/Stage'
local Shards = require 'src/story/Shards'

local C = {}
C.FINAL = tostring(Shards.FINAL)                -- el fragmento del Espejo (el del centro)
local function base(id) return tostring(id):match('^%d+') end

-- ── Curvas ──────────────────────────────────────────────────────────────────
function C.lerp(a, b, k) return a + (b - a) * k end
function C.clamp(v) return math.max(0, math.min(1, v)) end
function C.smooth(k) k = C.clamp(k); return k * k * (3 - 2 * k) end
function C.easeIn(k) k = C.clamp(k); return k * k end
function C.easeOut(k) k = C.clamp(k); return 1 - (1 - k) * (1 - k) end
-- sobrepasa y vuelve (crecer de golpe)
function C.elastic(k)
    k = C.clamp(k)
    if k >= 1 then return 1 end
    return 1 - math.cos(k * math.pi * 2.5) * (1 - k) ^ 2
end
-- el "hinchazo" del aleteo: 1.18 al aletear y vuelve a 1 (como Player.lua)
function C.puff(t, at) return (t >= at) and (1 + 0.18 * math.exp(-(t - at) * 12)) or 1 end

-- ── El monstruo, como en los niveles (PlayerAdventure): quieto = cuadro 3; andar = 3↔2 a 8 por segundo (con su
-- "hinchazo" y su PASO en cada 3); subiendo = 2; cayendo = 1↔3 a 6 por segundo; agachado = 5 (mismo centro: no se hunde)
function C.pose(kind, t)
    t = t or 0
    if kind == 'walk' then
        local k = math.floor(t * 8)
        local on3 = k % 2 == 0
        return { frame = on3 and 3 or 2, puff = on3 and (1 + 0.08 * math.exp(-(t * 8 - k) * 3)) or 1 }
    elseif kind == 'rise' then return { frame = 2 }
    elseif kind == 'fall' then return { frame = (math.floor(t * 6) % 2 == 0) and 1 or 3 }
    elseif kind == 'crouch' then return { frame = 5 }
    end
    return { frame = 3 }
end
-- Un salto: altura (px hacia arriba) en u = 0..1 y la pose que toca (sube / cae / ya en el suelo: quieto al momento)
function C.hop(u, h, t)
    if u <= 0 or u >= 1 then return 0, C.pose('idle') end
    return math.sin(u * math.pi) * h, C.pose(u < 0.5 and 'rise' or 'fall', t)
end
-- Los PASOS de un tramo andando (t0..t1): suenan como en el juego, uno cada dos cuadros. Llamar desde update
function C.steps(c, t, dt, t0, t1)
    if t < t0 or t - dt >= t1 then return end
    local prev = t - dt
    if prev < t0 or math.floor((math.min(t, t1) - t0) * 4) > math.floor((prev - t0) * 4) then c.sfx('step') end
end

-- EL REFLEJO del monstruo en el espejo: su imagen de verdad — misma pose, vuelta, más pequeña cuanto más lejos
-- está del cristal, con los pies en el suelo de "dentro" y moviéndose al revés. (x, y, o) = lo mismo que se le
-- pasa a Stage.monster para el de fuera
function C.reflect(x, y, o)
    return function(gx, gy)
        local dist = math.max(0, C.MX - x)
        local k = C.clamp(dist / 560)
        local sc = 5.2 - 2.4 * k                                  -- cerca, casi a su tamaño; lejos, pequeño
        local q = {}
        for key, v in pairs(o or {}) do q[key] = v end
        q.scale, q.facing = sc, -(o and o.facing or 1)
        q.angle = o and o.angle and -o.angle or nil
        q.color, q.alpha, q.outline, q.noLight = { 0.78, 0.9, 1 }, 0.92, false, true
        local floorY = gy + 76 - 30 * k                           -- el suelo de dentro sube al alejarse (perspectiva)
        Stage.monster(gx - dist * 0.085, floorY - 8 * sc + (y - C.FLOOR) * sc / PLAYER_SCALE, q)
    end
end

-- ── El cráter (assets/story/sets/crater.json; tools/levelgen/make_sets.py) ──────
C.CAMX, C.CAMY = 64, 112            -- la cámara del decorado (22x13 casillas: se ven 20 x 11,25)
C.FLOOR = 592                       -- y del centro del monstruo de pie en el suelo (suelo en y = 640)
C.MX, C.MF = 928, 576               -- el espejo: x de su centro, y de sus pies (sobre el pedestal)
C.HOLE_X = 352                      -- la chimenea del cráter (por donde se entra y se sale)

-- Dónde flota cada fragmento alrededor del marco cuando el espejo se rompe (el del centro, arriba)
function C.hover(id, t)
    local n = tonumber(base(id))
    local final = base(id) == C.FINAL
    local sx, sy = Stage.shardSlot(id, C.MX, C.MF)
    local gx, gy = Stage.glassCenter(C.MX, C.MF)
    local dx, dy = sx - gx, sy - gy
    local d = math.sqrt(dx * dx + dy * dy)
    if final or d < 8 then dx, dy, d = 0, -1, 1 end
    local out = final and 190 or 120
    local bob = math.sin((t or 0) * 2 + n * 1.3) * 8
    return sx + dx / d * out, sy + dy / d * out + bob
end

-- ── La ladera del volcán (assets/story/sets/ladera.json y ladera_noche.json; make_sets.py) ──────
C.LCAMY = 48                        -- la cámara, en y (12 filas: se ven 11,25)
C.LFLOOR = 528                      -- y del centro del monstruo de pie (suelo en y = 576)
C.DITCH = { 1728, 1856 }            -- la zanja de lava (columnas 28-29), en x del mundo
C.LAKE = { 2688, 2880 }             -- el lago de lava (columnas 43-45: con un salto no llega; con el doble, sí)

-- Los fragmentos que LLEVA el monstruo (los de los jefes, todos menos el del Espejo; Xtra: sus mitades)
function C.carryIds(xtra)
    local out = {}
    for _, id in ipairs(Stage.shardIds(xtra)) do if base(id) ~= C.FINAL then out[#out + 1] = id end end
    return out
end

-- El BRILLO de un fragmento: su propia forma, más clara y sumada (un filo de luz de un píxel del dibujo alrededor y
-- otro más tenue a dos), y alguna chispa suelta. Pixel art: nada de cuadrados ni degradados
function C.shardGlow(id, x, y, s, rot, k, t)
    if not k or k <= 0 then return end
    love.graphics.setBlendMode('add')
    for ring = 2, 1, -1 do
        local d, a = s * ring, k * (ring == 1 and 0.55 or 0.22)
        for _, o in ipairs({ { d, 0 }, { -d, 0 }, { 0, d }, { 0, -d } }) do
            Stage.shard(id, x + o[1], y + o[2], { s = s, rot = rot, alpha = a, color = { 0.55, 0.85, 1 } })
        end
    end
    Stage.shard(id, x, y, { s = s, rot = rot, alpha = 0.35 * k * (0.7 + 0.3 * math.sin(t * 9)) })
    love.graphics.setBlendMode('alpha')
    love.graphics.setColor(1, 1, 1, 1)
end

-- Dónde va cada fragmento que lleva: en ARCO por encima de la cabeza (como una corona que flota), separados y
-- balanceándose cada uno a su aire. (Probado y descartado: un corro a la altura de los hombros y un corro estrecho
-- sobre la cabeza — de tres en tres se juntaban y parecían ALAS, y el monstruo NO tiene alas.) Con `lead`, en fila
-- por DELANTE de él, señalando hacia (dx, dy) (hacia el séptimo)
local function slot(i, n, x, y, t, lead, dx, dy)
    local a = math.pi * (1.1 + 0.8 * (i - 0.5) / n)          -- de 198° a 342°: el arco de arriba
    local rx = x + math.cos(a) * 82 + math.sin(t * 1.3 + i * 1.7) * 3
    local ry = y - 62 + math.sin(a) * 40 + math.sin(t * 2.6 + i * 2.1) * 4
    if not lead or lead <= 0 then return rx, ry, 1 end
    local d = 90 + (i - 1) * 38
    local lx = x + dx * d + math.sin(t * 4 + i) * 4
    local ly = y - 60 + dy * d + math.cos(t * 3 + i) * 5
    return C.lerp(rx, lx, C.smooth(lead)), C.lerp(ry, ly, C.smooth(lead)), 1
end

-- Los fragmentos que lleva. o: out 0..1 (cuánto los ha SACADO: cada uno sale de su cuerpo por turno; 0 = guardados,
-- no se ven), glow 0..1, shake (px), lead 0..1 + dx, dy (dirección, normalizada) = en fila por delante señalando
function C.carry(x, y, t, ids, o)
    o = o or {}
    local n = #ids
    local out = o.out == nil and 1 or o.out
    if out <= 0 then return end
    for i, id in ipairs(ids) do
        local k = C.clamp((out * n - (i - 1) * 0.6) / 1.6)  -- (cada uno sale un poco después del anterior)
        if k > 0 then
            local sx, sy, depth = slot(i, n, x, y, t, o.lead, o.dx or 1, o.dy or 0)
            local e = C.easeOut(k)
            sx, sy = C.lerp(x, sx, e), C.lerp(y - 8, sy, e)
            if o.shake and o.shake > 0 then sx = sx + (math.random() * 2 - 1) * o.shake end
            sx, sy = math.floor(sx), math.floor(sy)
            local rot = math.sin(t * 1.5 + i * 2.3) * 0.15
            local s = (k < 0.5) and 1 or 2                     -- (sale pequeño de su cuerpo)
            C.shardGlow(id, sx, sy, s, rot, (o.glow or 0) * (0.75 + 0.25 * math.sin(t * 6 + i)), t)
            Stage.shard(id, sx, sy, { s = s, rot = rot, alpha = (depth < -0.3 and not (o.lead and o.lead > 0.5)) and 0.8 or 1 })
            if (o.glow or 0) > 0.3 and math.random() < 0.02 * o.glow then
                Stage.spark(sx, sy, 1, 10, 30, { life = 0.5, s = 2 })
            end
        end
    end
end

-- EL REFLEJO a la carrera (como el Espejo perseguidor del nivel: colores invertidos y estela). o = lo de
-- Stage.monster; trail = cuántas copias detrás (0 = sin estela); (tx, ty) = hacia dónde queda la estela por
-- cada copia (por defecto, detrás de él: -14 px en su sentido)
function C.reflex(x, y, o, trail, tx, ty)
    o = o or {}
    local f = o.facing or 1
    tx, ty = tx or -f * 14, ty or 0
    for i = (trail or 0), 1, -1 do
        local q = {}
        for k, v in pairs(o) do q[k] = v end
        q.invert, q.alpha = true, 0.14 * (4 - i)
        Stage.monster(x + tx * i, y + ty * i, q)
    end
    local q = {}
    for k, v in pairs(o) do q[k] = v end
    q.invert = true
    Stage.monster(x, y, q)
end

-- El espejo flotante del jefe (types/bosses/mirror.lua: drawPortal), k 0..1 = cuánto se ha abierto
function C.portal(x, y, k, t)
    if k <= 0 then return end
    require('src/world/entities/types/bosses/mirror').class.drawPortal(math.floor(x), math.floor(y), k, t)
    love.graphics.setColor(1, 1, 1, 1)
end

-- La marca en el suelo de donde caerá el Reflejo (la del jefe: drawMark)
function C.mark(x, y, t)
    require('src/world/entities/types/bosses/mirror').class.drawMark(math.floor(x), math.floor(y), t)
    love.graphics.setColor(1, 1, 1, 1)
end

-- ── La campaña Flappy: volar por los niveles de verdad (sus dos películas, la intro y el final de Aventura) ──────
-- El vuelo de un flappy sin física: cada `per` s un aleteo que sube y cae `amp` px. → dy, ¿recién aleteado?, hinchazo
function C.flutter(t, per, amp, ph)
    local u = (t / per + (ph or 0)) % 1
    return amp * (0.6 - 4 * u * (1 - u)), u < 0.45, 1 + 0.18 * math.exp(-u * per * 12)
end
-- El monstruo volando en el sitio: la pose que toca en cada momento de su aleteo
function C.hero(x, y, t, o)
    local q = {}
    for k, v in pairs(o or {}) do q[k] = v end
    local dy, up, puff = C.flutter(t, q.per or 0.5, q.amp or 34)
    q.frame, q.puff = q.frame or (up and 2 or C.pose('fall', t).frame), puff
    Stage.monster(x, y + dy, q)
end
function C.flock(v, x, y, t, o)
    o = o or {}
    local dy, up, puff = C.flutter(t, o.per or (0.44 + v % 3 * 0.05), o.amp or 30, v * 0.37)
    Stage.flappy(v, x, y + dy, { up = up, puff = puff, facing = o.facing, scale = o.scale, alpha = o.alpha, angle = o.angle })
end
-- Los aleteos que SUENAN en una escena: uno cada `per` s entre t0 y t1 (llamar desde update)
function C.flapSfx(c, t, dt, per, t0, t1, pitch, vol)
    if t < (t0 or 0) or t > (t1 or c.dur) then return end
    if math.floor(t / per) > math.floor((t - dt) / per) then c.sfx('jump', pitch or 1, vol or 0.6) end
end

-- EL VALLE (assets/story/sets/valle.json): la cámara y por dónde se pasa — el centro del hueco de cada pilar, leído del
-- propio nivel, y entre dos pilares, de uno a otro
C.VCAMY = 24
local gaps
function C.valleyY(x)
    if not gaps then
        gaps = {}
        local lv = Stage.set('valle').level
        local id = 393227
        for col = 1, lv.width or #lv.tiles[1] do
            local first = lv.tiles[#lv.tiles][col]
            if first == id then
                local r1, r0 = #lv.tiles, 0
                while r1 > 1 and lv.tiles[r1 - 1][col] == id do r1 = r1 - 1 end
                while lv.tiles[r0 + 1][col] == id and r0 + 1 < r1 do r0 = r0 + 1 end
                local bottom = (r1 - 1) * TILE_PX
                gaps[#gaps + 1] = { (col - 0.5) * TILE_PX, r0 > 0 and (r0 * TILE_PX + bottom) / 2 or bottom - 190 }
            end
        end
    end
    if x <= gaps[1][1] then return gaps[1][2] end
    for i = 2, #gaps do
        local a, b = gaps[i - 1], gaps[i]
        if x <= b[1] then return C.lerp(a[2], b[2], C.smooth((x - a[1]) / (b[1] - a[1]))) end
    end
    return gaps[#gaps][2]
end

-- EL MAR y LA CANTERA de la isla fortaleza, vistos desde el aire (los de la zona 6). `qx` = la x en pantalla de la
-- izquierda de la cantera (una pantalla de ancho); nil = solo mar
C.SEA_Y = 560
C.QUARRY_Y = 520                                   -- (arriba de su dibujo; el borde de la mina, unas 9 filas más abajo)
local seaQ
function C.ocean(camX, qx, time)
    Stage.sky({ background = 'ocean', time = time }, camX, 0)
    local sea = Stage.img('assets/images/world/flappy/sea.png')
    seaQ = seaQ or { love.graphics.newQuad(0, 0, 16, 64, sea:getDimensions()), love.graphics.newQuad(16, 0, 16, 64, sea:getDimensions()) }
    local q = seaQ[math.floor(love.timer.getTime() * 1.5) % 2 + 1]
    for x = -(math.floor(camX) % 64), WINDOW_W, 64 do love.graphics.draw(sea, q, x, C.SEA_Y, 0, 4, 4) end
    if qx and qx > -1280 and qx < WINDOW_W then
        local im = Stage.img('assets/images/world/flappy/quarry.png')
        love.graphics.draw(im, math.floor(qx), C.QUARRY_Y, 0, 4, 4)
        love.graphics.setColor(0.15, 0.11, 0.17, 1)
        love.graphics.rectangle('fill', math.floor(qx), C.QUARRY_Y + 176, 1280, WINDOW_H)
        love.graphics.setColor(1, 1, 1, 1)
    end
end
-- EL HUMO que sale de la mina: bocanadas que suben, crecen y se deshacen (k 0..1 = cuánto)
function C.smoke(x, y, t, k)
    local im = Stage.img('assets/images/bosses/netcopter/puff-Sheet.png')
    for i = 0, 6 do
        local u = (t * 0.35 + i / 7) % 1
        local fr = math.min(2, math.floor(u * 3))
        C.puffQ = C.puffQ or {}
        C.puffQ[fr] = C.puffQ[fr] or love.graphics.newQuad(fr * 8, 0, 8, 8, im:getDimensions())
        love.graphics.setColor(1, 1, 1, k * (1 - u * u))
        love.graphics.draw(im, C.puffQ[fr], math.floor(x + math.sin(u * 5 + i * 2) * 26 + u * 40), math.floor(y - u * 260), 0, 8, 8, 4, 4)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- La cima del volcán en el horizonte del Océano (su capa se mueve poco con la cámara): ahí brilla el destello
function C.peak(camX) return 858 - (camX or 0) * 0.055, 380 end
-- El destello lejano (el del volcán: siempre el mismo dibujo)
function C.glint(x, y, t, t0)
    if t < t0 then return end
    local tw = 0.5 + 0.5 * math.sin((t - t0) * 9)
    Stage.rays(x, y, t * 3, 4, 26 + 22 * tw, 0.6, { 0.8, 0.95, 1 })
end
-- Dos fondos con un borde duro entre ellos: `draw` solo se ve a la izquierda de `edge` (el nuevo entra por ahí)
function C.wipe(edge, draw)
    if edge <= 0 then return end
    local Clip = require 'src/ui/Clip'
    Clip.push(0, 0, math.min(WINDOW_W, edge), WINDOW_H)
    draw()
    Clip.pop()
    if edge < WINDOW_W then
        love.graphics.setColor(0, 0, 0, 1)
        love.graphics.rectangle('fill', math.floor(edge), 0, 8, WINDOW_H)
        love.graphics.setColor(1, 1, 1, 1)
    end
end

-- ── El mapa: dónde cae cada fragmento (y crece cada jefe), en el orden de la historia ─────────────────
-- Uno por jefe del catálogo (Shards.BOSSES): el de un castillo, junto a él (`castle`: lo dibuja el mapa, filmBoss); uno
-- de MITAD de isla (un nivel normal con jefe: la Gran Bola de Nieve), junto a su nodo con su arte del mapa (`art`:
-- `nodeBoss` del overworld.json, lo dibuja C.drawExtras). `normal` = su enemigo normal de antes del fragmento.
local TARGETS
function C.targets()
    if TARGETS then return TARGETS end
    local _, SM = Stage.map()
    local Worlds = require 'src/story/Worlds'
    local map = SM.loadMap()
    TARGETS = {}
    for _, s in ipairs(Shards.BOSSES) do
        for w = 1, Worlds.count() do
            for k, n in ipairs(Worlds.nodes(w)) do
                if n.id == s.level then
                    local tg = { w = w, normal = s.normal, shard = tostring(s.id), powers = s.powers, tint = s.tint }
                    if n.boss then
                        tg.x, tg.y = SM.bossXY(w)
                        tg.castle = true
                    else
                        local nx, ny = SM.nodeXY(w, k)
                        tg.x, tg.y = nx + 44, ny + 14
                        tg.art = (map.worlds[w].def.nodeBoss or {})[n.id]
                    end
                    TARGETS[#TARGETS + 1] = tg
                end
            end
        end
    end
    return TARGETS
end
-- Cuántos jefes con fragmento (sin el Espejo) y una lista con `v` para cada uno (tamaños para setBosses)
function C.count() return #C.targets() end
function C.all(v)
    local out = {}
    for i = 1, C.count() do out[i] = v end
    return out
end
-- Lo mismo, pero la máquina del Monstruo Malvado (`powers`) aún no existe: 0 (en la intro, hasta que él la arranca)
function C.before(v)
    local out = C.all(v)
    for i, tg in ipairs(C.targets()) do if tg.powers then out[i] = 0 end end
    return out
end
-- Su isla, la de la fortaleza (y la cantera)
function C.fortressXY()
    for _, tg in ipairs(C.targets()) do if tg.powers then return tg.x, tg.y end end
    local _, SM = Stage.map()
    return SM.nodeXY(1, 1)
end
-- El mundo del Espejo (el volcán: el del nivel del fragmento final) y dónde está su jefe en el mapa
function C.mirrorWorld()
    local Worlds = require 'src/story/Worlds'
    for w = 1, Worlds.count() do
        if Shards.LEVEL[Worlds.get(w).boss] == Shards.FINAL then return w end
    end
    return Worlds.count()
end
function C.volcanoXY()
    local _, SM = Stage.map()
    return SM.bossXY(C.mirrorWorld())
end
-- La cámara de los planos GENERALES del mapa: TODAS las islas (la caja de la tierra del overworld.json, con una
-- casilla de margen), centradas entre las franjas de cine, con el zoom que las deja enteras (como mucho 0,5: el de
-- siempre; con más islas — una expansión — se aleja solo). → x, y, zoom
local LANDBOX
function C.far()
    local _, SM = Stage.map()
    if not LANDBOX then
        local M = SM.loadMap()
        local x0, y0, x1, y1 = math.huge, math.huge, -1, -1
        for y, row in ipairs(M.d.rows) do
            for x = 1, #row do
                if row:sub(x, x) ~= '~' then
                    x0, x1, y0, y1 = math.min(x0, x), math.max(x1, x), math.min(y0, y), math.max(y1, y)
                end
            end
        end
        LANDBOX = { (x0 - 2) * M.C, (y0 - 2) * M.C, (x1 + 1) * M.C, (y1 + 1) * M.C }
    end
    local b = LANDBOX
    local bw, bh = b[3] - b[1], b[4] - b[2]
    local z = math.min(0.5, WINDOW_W / bw, (WINDOW_H - 2 * Stage.BAR_H) / bh)
    return (b[1] + b[3]) / 2 - WINDOW_W / z / 2, (b[2] + b[4]) / 2 - WINDOW_H / z / 2, z
end

-- La nota (semitonos sobre la tónica) del fragmento i de n al encajar: SUBEN la escala mayor y el último (el del
-- Espejo) cae en la tónica de arriba — 7: 0 2 4 5 7 9 12; 8: 0 2 4 5 7 9 11 12 (= tools/music/story_music.py rise)
local MAJOR = { 0, 2, 4, 5, 7, 9, 11 }
function C.note(i, n)
    local function deg(k) return MAJOR[(k - 1) % 7 + 1] + 12 * math.floor((k - 1) / 7) end
    if i < n then return deg(i) end
    return 12 * (math.floor(deg(math.max(1, n - 1)) / 12) + 1)
end

C.SMALL = 0.42          -- un enemigo normal, al lado de su versión gigante

local function isSmall(size) return size and size <= C.SMALL + 0.005 end

-- Tamaño de los jefes en el mapa: `sizes[i]` para cada uno de C.targets() (C.SMALL = todavía su enemigo normal);
-- `mirror` = el del volcán. Los de mitad de isla y los enemigos normales los dibuja C.drawExtras
-- (un fragmento que ALIMENTA una máquina — shards.json `powers`: la nave del Monstruo Malvado — no la hace crecer: la
--  máquina se ve siempre a su tamaño y el `size` es su ENERGÍA — C.SMALL apagada, 1 encendida —: C.drawExtras)
function C.setBosses(map, sizes, mirror)
    for i, tg in ipairs(C.targets()) do
        if tg.castle then
            local size = sizes[i] or 0
            if tg.powers then map.filmBoss[tg.w] = size > 0 and 1 or 0
            else map.filmBoss[tg.w] = (isSmall(size) and tg.normal) and 0 or size end
        end
    end
    map.filmBoss[C.mirrorWorld()] = mirror or 0
end

-- Lo que el mapa no dibuja solo (dentro de `extra` de filmDraw, en coordenadas del mapa): los jefes de mitad de isla
-- (no tienen castillo) y los enemigos normales de antes del fragmento
-- La ENERGÍA de una máquina alimentada (0 apagada .. 1 encendida) con el tamaño que le toca
function C.power(size) return math.max(0, math.min(1, ((size or 0) - C.SMALL) / (1 - C.SMALL))) end
local halo
local function hex(h)
    h = (h or '#ffffff'):gsub('#', '')
    return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255
end
-- (encendida: un halo del color de su isla que late detrás y encima de ella — assets/images/fx/light_halo.png —)
local function drawPower(tg, p, map)
    if p <= 0 then return end
    halo = halo or love.graphics.newImage('assets/images/fx/light_halo.png')
    local r, g, b = hex(tg.tint)
    local t = love.timer.getTime()
    local k = (90 + 10 * math.sin(t * 7)) / halo:getWidth()
    love.graphics.setBlendMode('add')
    love.graphics.setColor(r, g, b, 0.55 * p)
    love.graphics.draw(halo, math.floor(tg.x), math.floor(tg.y - 34), 0, k, k, halo:getWidth() / 2, halo:getHeight() / 2)
    love.graphics.setBlendMode('alpha')
    love.graphics.setColor(1, 1, 1, 1)
end

function C.drawExtras(map, sizes)
    love.graphics.setColor(1, 1, 1, 1)
    for i, tg in ipairs(C.targets()) do
        local size = sizes[i] or 0
        if tg.powers then
            drawPower(tg, C.power(size), map)
        elseif isSmall(size) and tg.normal then
            map:_drawBossArt(tg.normal, tg.x, tg.y, tg.w, 0.62)          -- (su sprite, al tamaño de un enemigo del mapa)
        elseif tg.art and size > 0 then
            map:_drawBossArt(tg.art, tg.x, tg.y, tg.w, size)
        end
    end
end

return C
