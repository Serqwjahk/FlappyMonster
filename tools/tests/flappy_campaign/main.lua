-- tools/tests/flappy_campaign — la CAMPAÑA FLAPPY a nivel de módulos (docs/design/flappy-plan-3-campaign-frame.md):
--   archivo    SaveFile: escribir y leer una tabla; un archivo roto se lee como nil + dañado y NO se sobrescribe
--   progreso   RunCore con un catálogo de mentira (2 mundos x 2 nodos): orden de los nodos, el mundo siguiente tras el
--              jefe, frontier, score (mejor nota, puntos), restartWorld (borra lo superado del mundo y guarda los récords)
--   zonas      cada etapa de src/flappy/Zones.lua existe, es un nivel Flappy con meta y sin errores del editor, con al
--              menos 1 jaula, 3 cargas y 1 comida (la de su zona); cada muro agrietado TAPA algo (lo de detrás no se
--              alcanza desde delante sin romperlo); la etapa del JEFE, sin jaula pero con su zona de jefe y un jefe dentro;
--              SIN SUELO (Plan 5d): ni césped ni tierra, ningún pilar flota (cuelga del techo o sube desde el borde de
--              abajo), cada lanzarredes sobre su soporte hasta el borde y todas las etapas de la zona con su fondo;
--              el MAPA de cada zona: su arte existe, cada nodo (y la tienda, si vende algo) tiene su sitio y no se pisan
--   premios    las RUTAS OPCIONALES con premio no son más fáciles que la principal (el usuario, 2026-12-21): en cada tramo
--              de piedra (cornisa, túnel, galería de arriba o de abajo) la banda SIN los huecos de los pilares, si guarda
--              una jaula, una carga o comida, tiene al menos tantos obstáculos como la de los huecos (columnas con pilar
--              —tocón, estalactita— y faroles, lianas, respiraderos, lanzarredes) y alguno
--   motas      las MOTAS (puntos: types/items/mote.lua) de cada etapa: 10-12 (6 en las de jefe), en casillas libres y sin pisar
--              nada, al FINAL de la lista de entidades (las partidas guardan el índice de cada jaula) y no cuentan para la nota
--   nota       la NOTA de la campaña (Score.flight): golpes, vidas, jaulas y lo recogido en las etapas; golpes, vidas y
--              tiempo en las de jefe; las líneas de los resultados suman la nota; las notas de antes se rehacen al repetir
--   premio     el premio de la nota (S: +1 vida; A: +500 puntos) se DA y se guarda, no solo sale en los resultados
--   partida    FlappyRun: abrir un hueco escribe flappy<n>.sav (no story<n>.sav), las etapas se abren en orden, vidas de
--              Fácil al empezar, gameOver vuelve al principio de la zona
--   monedero   el MONEDERO sube con los puntos de cada etapa TERMINADA; salir a medias y el game over no lo tocan;
--              comprar no baja el récord de puntos
--   tienda     FlappyRun.buy: ok / poor / full / type_full (solo ok gasta y guarda); los datos de src/flappy/Shops.lua
--   migrar     una partida v3 carga con el monedero a 0 y lo demás igual
--   (los casos de pantallas — mapa, partidas, CONTINUAR — van en menu_flow, que corre el juego de verdad)
--
--   tools/tests/run.sh flappy_campaign   (CASE=nombre: solo ese)
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
Sound = setmetatable({ play = function() end }, { __index = function() return function() end end })

local fails = 0
local function check(case, ok, msg)
    print(('%-10s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end
local function deepEq(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= 'table' then return a == b end
    for k, v in pairs(a) do if not deepEq(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

local cases = {}

function cases.archivo()
    local SaveFile = require 'src/core/SaveFile'
    local data = { a = 1, t = { 'x' }, s = 'hola "q"' }
    local wrote = SaveFile.write('prueba.sav', data)
    local back, dmg = SaveFile.read('prueba.sav')
    local roundOk = wrote and deepEq(back, data) and not dmg
    local garbage = 'esto no es Lua {{{'
    love.filesystem.write('flappy9.sav', garbage)
    love.filesystem.remove('flappy9.sav.bak')
    local d2, dmg2 = SaveFile.read('flappy9.sav')
    local kept = love.filesystem.read('flappy9.sav') == garbage
    local mt = SaveFile.modtime('prueba.sav')
    SaveFile.remove('prueba.sav')
    local gone = love.filesystem.getInfo('prueba.sav') == nil and love.filesystem.getInfo('prueba.sav.bak') == nil
    love.filesystem.remove('flappy9.sav'); love.filesystem.remove('flappy9.sav.damaged')
    check('archivo', roundOk and d2 == nil and dmg2 == true and kept and type(mt) == 'number' and gone,
          ('ida y vuelta=%s; roto → nil=%s, dañado=%s, intacto=%s; modtime=%s; borrar=%s'):format(
           tostring(roundOk), tostring(d2 == nil), tostring(dmg2), tostring(kept), tostring(mt), tostring(gone)))
end

function cases.progreso()
    local RunCore = require 'src/story/RunCore'
    local store = {}
    local saves = { SLOTS = 3,
        new = function(diff) return { difficulty = diff or 'normal', world = 1, node = 1, lives = 3, done = {}, best = {},
                                      playTime = 0, points = 0, gameOvers = 0 } end,
        load = function(i) return store[i] end,
        write = function(i, d) store[i] = d; return true end }
    local W = { { id = 'a', levels = { 'a1' }, boss = 'a2' }, { id = 'b', levels = { 'b1' }, boss = 'b2' } }
    local worlds = { count = function() return #W end, get = function(w) return W[w] end,
        nodes = function(w) local n = {}; for _, id in ipairs(W[w].levels) do n[#n + 1] = { id = id } end
                            n[#n + 1] = { id = W[w].boss }; return n end }
    local R = {}
    RunCore.install(R, saves, worlds)
    R.open(1, 'normal')
    local s0 = R.state(1, 1) == 'open' and R.state(1, 2) == 'locked' and not R.worldOpen(2)
    local sum = R.score('a1', { time = 10, width = 40, score = 500 })
    local s1 = R.state(1, 2) == 'open' and sum and sum.grade ~= nil and R.data.best.a1 ~= nil and R.data.points > 0
    R.score('a2', { time = 10, width = 40 })
    local s2 = R.worldOpen(2) and R.state(2, 1) == 'open'
    local fw, fk = R.frontier()
    local done, total = R.progress()
    R.restartWorld(1)
    local s3 = not R.isDone('a1') and not R.isDone('a2') and R.data.best.a1 ~= nil and store[1] == R.data
    R.setLives(0)
    check('progreso', s0 and s1 and s2 and fw == 2 and fk == 1 and done == 2 and total == 4 and s3 and R.data.lives == 1,
          ('al empezar=%s; tras a1=%s; tras el jefe, mundo 2=%s; frontier %s,%s; progreso %d/%d; reiniciar el mundo 1=%s; vidas mínimas %d'):format(
           tostring(s0), tostring(s1), tostring(s2), tostring(fw), tostring(fk), done, total, tostring(s3), R.data.lives))
end

function cases.zonas()
    local Zones = require 'src/flappy/Zones'
    local Level = require 'src/world/level/Level'
    local Model = require 'src/editor/EditorModel'
    local n, bad, zoneBg = 0, {}, {}
    -- (la zona EN OBRAS — Zones.PENDING — pasa las mismas reglas, también la comida de su zona: Zones.zoneOf)
    local lists = {}
    for z = 1, Zones.count() do lists[z] = Zones.nodes(z) end
    if Zones.PENDING then
        local l = {}
        for _, id in ipairs(Zones.PENDING.stages) do l[#l + 1] = { id = id } end
        if Zones.PENDING.boss then l[#l + 1] = { id = Zones.PENDING.boss, boss = true } end
        lists[#lists + 1] = l
    end
    for z = 1, #lists do
        for _, node in ipairs(lists[z]) do
            n = n + 1
            local path = Zones.path(node.id)
            if not love.filesystem.getInfo(path) then bad[#bad + 1] = node.id .. ' (no existe)'
            else
                local lv = Level.new(path)
                local errs = 0
                for _, w in ipairs(Model.load(path):validate()) do if w[1] == 'error' then errs = errs + 1 end end
                if not lv.flappy then bad[#bad + 1] = node.id .. ' (no es Flappy)' end
                if lv:countTrigger('finish') == 0 then bad[#bad + 1] = node.id .. ' (sin meta)' end
                if errs > 0 then bad[#bad + 1] = node.id .. ' (' .. errs .. ' errores)' end
                -- (contenido del Plan 4: al menos 1 jaula y 3 cargas; la comida es la de su zona)
                local cages, charges, food = 0, 0, 0
                for _, e in ipairs(lv.entities) do
                    if e.type == 'cage' then cages = cages + 1 end
                    if e.type == 'flapcharge' then charges = charges + 1 end
                    if e.type == 'apple' then
                        food = food + 1
                        local skin = require('src/world/entities/types/items/apple').class.skinFor(e.props, lv)
                        local ZZ = Zones.zoneOf(node.id)
                        if ZZ and skin ~= ZZ.food then bad[#bad + 1] = node.id .. ' (comida ' .. tostring(skin) .. ')' end
                    end
                end
                -- (el muro TAPA algo: la casilla de detrás de su fila de arriba no se alcanza desde delante del muro
                --  sin romperlo — un escondite o la entrada de un túnel —: se busca un camino por casillas sin bloques
                --  sólidos ni muros —los pilares se atraviesan— sin pasar de dos columnas detrás del muro)
                local walls = {}
                for _, e in ipairs(lv.entities) do
                    if e.type == 'crackwall' then
                        local rows = e.props and e.props.rows or 3
                        for r = e.row - rows + 1, e.row do walls[e.col .. ',' .. r] = true end
                    end
                end
                for _, e in ipairs(lv.entities) do
                    if e.type == 'crackwall' then
                        local c, top = e.col, e.row - (e.props and e.props.rows or 3) + 1
                        local function free(cc, r)
                            return cc >= 1 and r >= 1 and r <= lv.tileH and not walls[cc .. ',' .. r]
                                   and lv:getDef(cc, r).collision ~= 'solid'
                        end
                        local seen, queue, reached = { [(c - 1) .. ',' .. top] = true }, { { c - 1, top } }, false
                        while #queue > 0 and not reached do
                            local p = table.remove(queue)
                            for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
                                local cc, r = p[1] + d[1], p[2] + d[2]
                                local k = cc .. ',' .. r
                                if cc <= c + 2 and not seen[k] and free(cc, r) then
                                    if cc == c + 1 and r == top then reached = true end
                                    seen[k] = true; queue[#queue + 1] = { cc, r }
                                end
                            end
                        end
                        if reached then bad[#bad + 1] = node.id .. ' (el muro de la columna ' .. c .. ' no encierra nada)' end
                    end
                end
                -- (SIN SUELO, Plan 5d: ni césped ni tierra; en la última fila solo pilares, soportes y la meta; cada tramo de
                --  pilar cuelga del techo o sube desde el borde de abajo —o de un bloque sólido: el suelo de un túnel—,
                --  nunca flota; cada lanzarredes, sobre su soporte hasta el borde de abajo; todas las etapas de la zona
                --  con el mismo fondo, puesto: el de la zona, no el prado por defecto)
                local H = lv.tileH
                local function nameAt(c, r) return lv:getDef(c, r).name end
                local ground
                for c = 1, lv.tileW do
                    for r = 1, H do
                        local nm = nameAt(c, r)
                        if (nm == 'grass' or nm == 'dirt') and not ground then
                            ground = true
                            bad[#bad + 1] = ('%s (suelo: %s en %d,%d)'):format(node.id, nm, c, r)
                        end
                        if r == H and nm ~= 'empty' and nm ~= 'pillar' and nm ~= 'mount' and nm ~= 'finish' and not ground then
                            bad[#bad + 1] = ('%s (fila de abajo: %s en la columna %d)'):format(node.id, nm, c)
                        end
                    end
                    local r = 1
                    while r <= H do
                        if nameAt(c, r) == 'pillar' then
                            local top = r
                            while r + 1 <= H and nameAt(c, r + 1) == 'pillar' do r = r + 1 end
                            local up = top == 1 or lv:getDef(c, top - 1).collision == 'solid'
                            local down = r == H or lv:getDef(c, r + 1).collision == 'solid'
                            if not (up or down) then
                                bad[#bad + 1] = ('%s (pilar flotando: columna %d, filas %d-%d)'):format(node.id, c, top, r)
                            end
                        end
                        r = r + 1
                    end
                end
                for _, e in ipairs(lv.entities) do
                    if e.type == 'netlauncher' then
                        for r = e.row + 1, H do
                            if nameAt(e.col, r) ~= 'mount' then
                                bad[#bad + 1] = ('%s (lanzarredes %d,%d sin soporte en la fila %d)'):format(node.id, e.col, e.row, r)
                                break
                            end
                        end
                    end
                end
                zoneBg[z] = zoneBg[z] or lv.background
                if not lv.background or lv.background ~= zoneBg[z] then
                    bad[#bad + 1] = ('%s (fondo %s, el de la zona %s)'):format(node.id, tostring(lv.background), tostring(zoneBg[z]))
                end
                -- (la etapa del jefe: sin jaula, pero con su zona de jefe y un jefe dentro)
                if node.boss then
                    local bosses = 0
                    for _, e in ipairs(lv.entities) do
                        local d = require('src/world/entities/base/EntityTypes').get(e.type)
                        if d and d.boss then
                            for _, bz in ipairs(lv.bossZones or {}) do
                                if require('src/world/systems/BossZones').containsCell(bz, e.col, e.row) then bosses = bosses + 1 end
                            end
                        end
                    end
                    if #(lv.bossZones or {}) < 1 or bosses < 1 then
                        bad[#bad + 1] = ('%s (jefe: %d zonas, %d jefes dentro)'):format(node.id, #(lv.bossZones or {}), bosses)
                    end
                    cages = math.max(cages, 1)
                end
                if cages < 1 or charges < 3 or food < 1 then
                    bad[#bad + 1] = ('%s (%d jaulas, %d cargas, %d comidas)'):format(node.id, cages, charges, food)
                end
            end
        end
    end
    -- (el MAPA de cada zona: su arte existe, cada nodo tiene su sitio dentro de la pantalla y, si la zona vende algo,
    --  el nido del mercader también; ningún par de sitios se pisa —a 1280 de ancho, cajas de 96 px—)
    --  (también la zona EN OBRAS, si ya tiene mapa)
    local maps = {}
    for z = 1, Zones.count() do maps[#maps + 1] = { Z = Zones.get(z), nodes = Zones.nodes(z), sells = #require('src/flappy/Shops').forZone(z) > 0 } end
    local PZ = Zones.PENDING
    -- (a la zona en obras, el mapa se le mira cuando lo tiene: llega después de que el usuario juegue a su jefe)
    if PZ and PZ.map then
        local nodes = {}
        for _, id in ipairs(PZ.stages) do nodes[#nodes + 1] = { id = id } end
        if PZ.boss then nodes[#nodes + 1] = { id = PZ.boss, boss = true } end
        maps[#maps + 1] = { Z = PZ, nodes = nodes, pending = true, sells = #(require('src/flappy/Shops').LIST[PZ.id] or {}) > 0 }
    end
    -- (la MÚSICA: cada zona tiene la suya, en todas sus etapas — también la de su jefe, antes de la pelea — y en su
    --  mapa; están en el catálogo y ninguna zona suena como otra. La zona EN OBRAS puede llevarla prestada: se le pide al
    --  pasar a LIST)
    local musicOf, own = {}, {}
    for _, mz in ipairs(maps) do if not mz.pending then own[#own + 1] = mz end end
    for _, mz in ipairs(own) do
        local ids = { mz.Z.map and mz.Z.map.music or '?' }
        for _, node in ipairs(mz.nodes) do ids[#ids + 1] = Level.new(Zones.path(node.id)).music or '?' end
        for i, id in ipairs(ids) do
            local where = mz.Z.id .. (i == 1 and ' (mapa)' or '/' .. mz.nodes[i - 1].id)
            if not require('src/audio/Music').get(id) then bad[#bad + 1] = where .. ': la música ' .. id .. ' no está en el catálogo' end
            if i > 2 and id ~= ids[2] then bad[#bad + 1] = where .. ': música ' .. id .. ', no la de su zona (' .. ids[2] .. ')' end
            if musicOf[id] and musicOf[id] ~= mz.Z.id then bad[#bad + 1] = where .. ': suena como la zona ' .. musicOf[id] .. ' (' .. id .. ')' end
            musicOf[id] = musicOf[id] or mz.Z.id
        end
    end
    -- (la de cada JEFE: suya, de nadie más y del catálogo de jefes; `tuffi` es solo del jefe FINAL de la campaña)
    local bossOf = {}
    for _, mz in ipairs(own) do
        for _, node in ipairs(mz.nodes) do
            for _, z in ipairs(node.boss and Level.new(Zones.path(node.id)).bossZones or {}) do
                if (z.music == 'tuffi') ~= (mz == own[#own]) or z.music == require('src/world/systems/BossZones').DEFAULT_MUSIC or z.music == 'level' then
                    bad[#bad + 1] = node.id .. ': la pelea sin música propia (o `tuffi` donde no toca) (' .. z.music .. ')'
                elseif bossOf[z.music] then bad[#bad + 1] = node.id .. ': la pelea suena como ' .. bossOf[z.music] end
                bossOf[z.music] = node.id
            end
        end
    end
    for _, mz in ipairs(maps) do
        local M, Z = mz.Z.map, mz.Z
        if not M then bad[#bad + 1] = Z.id .. ' (sin mapa)'
        else
            local files = { '_bg', '_pillar', '_nest-Sheet', '_boss-Sheet', '_shop-Sheet' }
            if M.shop then files[#files + 1] = '_sign' end
            for _, f in ipairs(files) do
                local path = 'assets/images/flappy/map/' .. M.art .. f .. '.png'
                if not love.filesystem.getInfo(path) then bad[#bad + 1] = path .. ' (no existe)' end
            end
            local pts = {}
            local function at(name, p)
                if not p or p[1] < 0.03 or p[1] > 0.97 or p[2] < 0.25 or p[2] > 0.7 then
                    bad[#bad + 1] = ('%s: el sitio de %s (%s)'):format(Z.id, name, p and (p[1] .. ',' .. p[2]) or 'falta')
                else pts[#pts + 1] = { name, p } end
            end
            for _, node in ipairs(mz.nodes) do at(node.id, M.at and M.at[node.id]) end
            if mz.sells then at('la tienda', M.shop) end
            for i = 1, #pts do
                for j = i + 1, #pts do
                    if math.abs(pts[i][2][1] - pts[j][2][1]) * 1280 < 96 then
                        bad[#bad + 1] = ('%s: %s y %s se pisan'):format(Z.id, pts[i][1], pts[j][1])
                    end
                end
            end
        end
    end
    check('zonas', n >= 3 and #bad == 0 and Zones.get(1).id == 'valle',
          ('%d etapas en %d zonas; problemas: %s'):format(n, Zones.count(), #bad > 0 and table.concat(bad, ', ') or 'ninguno'))
end

-- Los obstáculos de las dos bandas de cada tramo de piedra de una etapa → { {c0, c1, row, opt = {n, prize}, main = {n}} }
local HAZARD = { sparklamp = true, vine = true, gasvent = true, netlauncher = true, gasbubble = true, sandfall = true,
                 snowbranch = true, resin = true, logchute = true, sawblade = true,
                 icespike = true, frostjet = true, searchlight = true,
                 leapfish = true, waterspout = true, gunboat = true }
local PRIZE = { cage = true, flapcharge = true, apple = true }
local function routeBands(lv)
    local H = lv.tileH
    local function solid(c, r) return r >= 1 and r <= H and lv:getDef(c, r).collision == 'solid' end
    local function pillar(c, r) return lv:getDef(c, r).name == 'pillar' end
    -- (la fila de la piedra en la columna c: un bloque sólido de la fila 4 a la H-2 sin nada sólido encima, como el piloto)
    local function stoneRow(c)
        for r = 4, H - 2 do
            if solid(c, r) then
                for rr = 1, r - 1 do if solid(c, rr) then return nil end end
                return r
            end
        end
    end
    local runs, cur = {}, nil
    for c = 1, lv.tileW do
        local R = stoneRow(c)
        if R and cur and cur.row == R and cur.c1 == c - 1 then cur.c1 = c
        elseif R then cur = { c0 = c, c1 = c, row = R }; runs[#runs + 1] = cur
        else cur = nil end
    end
    local out = {}
    for _, L in ipairs(runs) do
        if L.c1 - L.c0 >= 5 then
            -- (la banda principal: la del hueco de los pilares —tramo libre que no toca nada sólido—)
            local mainUp
            for c = L.c0, L.c1 do
                if pillar(c, 1) or pillar(c, H) then
                    local r = 1
                    while r <= H do
                        if not pillar(c, r) and not solid(c, r) then
                            local top = r
                            while r + 1 <= H and not pillar(c, r + 1) and not solid(c, r + 1) do r = r + 1 end
                            if not solid(c, top - 1) and not solid(c, r + 1) then mainUp = top < L.row end
                        end
                        r = r + 1
                    end
                end
            end
            if mainUp ~= nil then
                local bands = { up = { r0 = 1, r1 = L.row - 1, n = 0, prize = 0 }, down = { r0 = L.row + 1, r1 = H, n = 0, prize = 0 } }
                local main, opt = bands[mainUp and 'up' or 'down'], bands[mainUp and 'down' or 'up']
                for c = L.c0, L.c1 do
                    for _, b in pairs(bands) do
                        for r = b.r0, b.r1 do if pillar(c, r) then b.n = b.n + 1; break end end
                    end
                end
                for _, e in ipairs(lv.entities) do
                    if e.col >= L.c0 and e.col <= L.c1 then
                        for _, b in pairs(bands) do
                            if e.row >= b.r0 and e.row <= b.r1 then
                                if HAZARD[e.type] then b.n = b.n + 1 end
                                if PRIZE[e.type] then b.prize = b.prize + 1 end
                            end
                        end
                    end
                end
                out[#out + 1] = { c0 = L.c0, c1 = L.c1, row = L.row, main = main, opt = opt }
            end
        end
    end
    return out
end

function cases.premios()
    local Zones = require 'src/flappy/Zones'
    local Level = require 'src/world/level/Level'
    local ids = {}
    for z = 1, Zones.count() do for _, node in ipairs(Zones.nodes(z)) do ids[#ids + 1] = node.id end end
    if Zones.PENDING then
        for _, id in ipairs(Zones.PENDING.stages) do ids[#ids + 1] = id end
        if Zones.PENDING.boss then ids[#ids + 1] = Zones.PENDING.boss end
    end
    local bad, seen, msgs = {}, 0, {}
    for _, id in ipairs(ids) do
        local lv = Level.new(Zones.path(id))
        for _, B in ipairs(routeBands(lv)) do
            if B.opt.prize > 0 then
                seen = seen + 1
                local ok = B.opt.n >= B.main.n and B.opt.n > 0
                local m = ('%s %d-%d (piedra fila %d): opcional %d obstáculos / principal %d'):format(id, B.c0, B.c1, B.row, B.opt.n, B.main.n)
                msgs[#msgs + 1] = m
                if not ok then bad[#bad + 1] = m end
            end
        end
    end
    check('premios', seen >= 6 and #bad == 0,
          ('%d rutas opcionales con premio; más fáciles que la principal: %s%s'):format(seen, #bad > 0 and table.concat(bad, ' · ') or 'ninguna',
           os.getenv('VERBOSE') and ('\n  ' .. table.concat(msgs, '\n  ')) or ''))
end

-- LAS REJAS (el usuario, 2026-12-23: por el camino fácil se llegaba detrás de la jaula y se abría desde fuera): donde una piedra larga parte
-- la pantalla en dos y la jaula va en una de las dos rutas, desde detrás de la piedra no se llega a la jaula sin cruzar una reja cerrada
function cases.rejas()
    local Zones, Level = require 'src/flappy/Zones', require 'src/world/level/Level'
    local bad, seen, gates = {}, 0, 0
    for z = 1, Zones.count() do
        for _, node in ipairs(Zones.nodes(z)) do
            local lv = Level.new(Zones.path(node.id))
            local shut, H = {}, lv.tileH
            local function solid(c, r) return lv:getDef(c, r).collision == 'solid' end
            for _, e in ipairs(lv.entities) do
                if e.type == 'exitgate' then
                    gates = gates + 1
                    for r = e.row - (e.props.rows or 4) + 1, e.row do
                        shut[e.col .. ',' .. r] = true
                        if lv:getDef(e.col, r).name ~= 'empty' then bad[#bad + 1] = ('%s: la reja %d pisa algo en la fila %d'):format(node.id, e.col, r) end
                    end
                    local top, bot = e.row - (e.props.rows or 4), e.row + 1
                    if not ((top == 0 or solid(e.col, top)) and (bot > H or solid(e.col, bot))) then bad[#bad + 1] = ('%s: la reja %d no llega de piedra a borde'):format(node.id, e.col) end
                end
            end
            for _, e in ipairs(lv.entities) do
                if e.type == 'cage' then
                    for r = 3, H - 1 do
                        if solid(e.col, r) and ((r <= 5 and e.row < r) or (r >= 7 and e.row > r)) then
                            local c0, c1 = e.col, e.col
                            while solid(c0 - 1, r) do c0 = c0 - 1 end
                            while solid(c1 + 1, r) do c1 = c1 + 1 end
                            if c1 - c0 >= 8 then
                                seen = seen + 1
                                local stack, was, reached = {}, {}, false
                                for rr = 1, H do stack[#stack + 1] = { c1 + 1, rr } end
                                while #stack > 0 do
                                    local p = table.remove(stack)
                                    local c, rr = p[1], p[2]
                                    local k = c .. ',' .. rr
                                    if not was[k] and c >= c0 and c <= c1 + 1 and rr >= 1 and rr <= H and not solid(c, rr) and not shut[k] then
                                        was[k] = true
                                        if c == e.col and rr == e.row then reached = true break end
                                        for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do stack[#stack + 1] = { c + d[1], rr + d[2] } end
                                    end
                                end
                                if reached then bad[#bad + 1] = ('%s: a la jaula %d,%d se llega por detrás'):format(node.id, e.col, e.row) end
                            end
                        end
                    end
                end
            end
        end
    end
    check('rejas', seen >= 20 and #bad == 0, ('%d jaulas en una ruta partida, %d rejas; fallos: %s'):format(seen, gates, #bad > 0 and table.concat(bad, ' · ') or 'ninguno'))
end

-- LA TUNDRA (docs/design/flappy-zone-5-tundra.md): nada flota — pinchos y chorros salen de su pilar y nada les tapa el paso, los focos cuelgan
-- o están de pie en algo —, cada etapa trae lo suyo y un solo regalo, el de la jaula que más carga pide
function cases.tundra()
    local J, Zones = require 'libs/json', require 'src/flappy/Zones'
    local Level = require 'src/world/level/Level'
    local bad, msgs = {}, {}
    local want = { tundra_1 = { { icespike = 40, frostjet = 11 }, 'anchor' }, tundra_2 = { { whiteout = 10, icespike = 25 }, 'decoy' }, tundra_3 = { { searchlight = 20, icespike = 22 }, 'full_charge' } }
    local ROOT = { up = { 0, 1 }, down = { 0, -1 }, left = { 1, 0 }, right = { -1, 0 } }
    for _, id in ipairs({ 'tundra_1', 'tundra_2', 'tundra_3' }) do
        local Z = Zones.zoneOf(id)
        if not (Z and Z.id == 'tundra') then bad[#bad + 1] = id .. ' no está en su zona' end
        local lv = Level.new(Zones.path(id))
        local placed = J.decode(love.filesystem.read(Zones.path(id))).entities
        local function at(c, r) return lv:getDef(c, r).name end
        local function say(e, what) bad[#bad + 1] = ('%s: %s %d,%d %s'):format(id, e.type, e.col, e.row, what) end
        local n, gifts, top, giftCharge = {}, {}, 0, 0
        for _, e in ipairs(placed) do
            n[e.type] = (n[e.type] or 0) + 1
            local p = e.props or {}
            if e.type == 'cage' then
                top = math.max(top, p.minCharge or 1)
                if (p.gift or 'none') ~= 'none' then gifts[#gifts + 1] = p.gift; giftCharge = p.minCharge or 1 end
            elseif e.type == 'icespike' or e.type == 'frostjet' then
                local d = ROOT[p.side]
                if at(e.col + d[1], e.row + d[2]) ~= 'pillar' then say(e, 'sin pilar') end
                for i = 0, p.len - 1 do
                    local c, r = e.col - d[1] * i, e.row - d[2] * i
                    if r < 1 or r > lv.tileH or at(c, r) ~= 'empty' then say(e, ('choca con %d,%d'):format(c, r)); break end
                end
            elseif e.type == 'searchlight' then
                local r = p.mount == 'down' and e.row + 1 or e.row - 1
                if at(e.col, e.row) ~= 'empty' then say(e, 'dentro de algo') end
                if r >= 1 and at(e.col, r) == 'empty' then say(e, 'no cuelga de nada') end
            end
        end
        if lv.timeOfDay ~= 'night' or lv.light ~= 'none' then bad[#bad + 1] = ('%s: hora %s, luz %s (noche clara: el monstruo es negro)'):format(id, tostring(lv.timeOfDay), tostring(lv.light)) end
        if lv.mud ~= 'ice' then bad[#bad + 1] = id .. ' sin mar helado' end
        for t, k in pairs(want[id][1]) do if (n[t] or 0) < k then bad[#bad + 1] = ('%s: %d de %s'):format(id, n[t] or 0, t) end end
        if (n.cage or 0) ~= 3 then bad[#bad + 1] = ('%s: %d jaulas'):format(id, n.cage or 0) end
        if #gifts ~= 1 or gifts[1] ~= want[id][2] or giftCharge < top then bad[#bad + 1] = ('%s: regalos %s (jaula de %d, la que más pide %d)'):format(id, table.concat(gifts, ','), giftCharge, top) end
        msgs[#msgs + 1] = ('%s: %d jaulas, %d pinchos, %d chorros, %d ventiscas, %d focos'):format(id, n.cage or 0, n.icespike or 0, n.frostjet or 0, n.whiteout or 0, n.searchlight or 0)
    end
    check('tundra', #bad == 0, #bad == 0 and table.concat(msgs, ' · ') or table.concat(bad, ' · '))
end

-- EL OCÉANO (docs/design/flappy-zone-6-ocean.md): nada flota ni cruza la piedra — peces y trombas salen del agua por donde no hay pilar, los
-- barcos caben en su claro, las sierras tienen el raíl libre y los focos están de pie en algo —; un solo regalo, el de la jaula que más pide
function cases.oceano()
    local J, Zones = require 'libs/json', require 'src/flappy/Zones'
    local Level = require 'src/world/level/Level'
    local bad, msgs = {}, {}
    local want = { oceano_1 = { { swell = 9, leapfish = 28, sawblade = 3 }, 'float' }, oceano_2 = { { waterspout = 17, whiteout = 3, leapfish = 18 }, 'heart' },
                   oceano_3 = { { gunboat = 20, leapfish = 18, waterspout = 2 }, 'racket' } }
    for _, id in ipairs({ 'oceano_1', 'oceano_2', 'oceano_3', 'oceano_armatoste' }) do
        local Z = Zones.zoneOf(id)
        if not (Z and Z.id == 'oceano') then bad[#bad + 1] = id .. ' no está en su zona' end
        local lv = Level.new(Zones.path(id))
        local function at(c, r) return lv:getDef(c, r).name end
        local function say(e, what) bad[#bad + 1] = ('%s: %s %d,%d %s'):format(id, e.type, e.col, e.row, what) end
        local n, gifts, top, giftCharge = {}, {}, 0, 0
        -- (¿libre la columna c desde la fila r hasta el mar?)
        local function free(e, c, r)
            for rr = math.max(1, r), lv.tileH do if at(c, rr) ~= 'empty' then say(e, ('choca con %d,%d'):format(c, rr)); return false end end
            return true
        end
        for _, e in ipairs(J.decode(love.filesystem.read(Zones.path(id))).entities) do
            n[e.type] = (n[e.type] or 0) + 1
            local p = e.props or {}
            if e.type == 'cage' then
                top = math.max(top, p.minCharge or 1)
                if (p.gift or 'none') ~= 'none' then gifts[#gifts + 1] = p.gift; giftCharge = p.minCharge or 1 end
            elseif e.type == 'leapfish' then
                for k = 0, 10 do
                    local c = math.floor(e.col + p.span * k / 10 + 0.5)
                    if not free(e, c, math.ceil(lv.tileH - p.len * 4 * k / 10 * (1 - k / 10))) then break end
                end
            elseif e.type == 'waterspout' then
                local a, b = math.min(e.col, e.col + p.range) - 1, math.max(e.col, e.col + p.range) + 1
                for c = a, b do if not free(e, c, lv.tileH - p.len + 1) then break end end
            elseif e.type == 'gunboat' then
                for c = e.col - 1, e.col + 1 do if not free(e, c, lv.tileH - 2) then break end end
            elseif e.type == 'sawblade' then
                for i = 0, p.tiles - 1 do if at(e.col, e.row + i) ~= 'empty' then say(e, 'raíl tapado en la fila ' .. e.row + i) end end
            elseif e.type == 'searchlight' then
                local r = p.mount == 'down' and e.row + 1 or e.row - 1
                if at(e.col, e.row) ~= 'empty' or r >= 1 and at(e.col, r) == 'empty' then say(e, 'sin apoyo') end
            end
        end
        if lv.mud ~= 'sea' then bad[#bad + 1] = id .. ' sin mar' end
        if want[id] then
            for t, k in pairs(want[id][1]) do if (n[t] or 0) < k then bad[#bad + 1] = ('%s: %d de %s'):format(id, n[t] or 0, t) end end
            if (n.cage or 0) ~= 3 then bad[#bad + 1] = ('%s: %d jaulas'):format(id, n.cage or 0) end
            if #gifts ~= 1 or gifts[1] ~= want[id][2] or giftCharge < top then bad[#bad + 1] = ('%s: regalos %s (jaula de %d, la que más pide %d)'):format(id, table.concat(gifts, ','), giftCharge, top) end
            msgs[#msgs + 1] = ('%s: %d mareas y olas, %d peces, %d trombas, %d espumas, %d barcos, %d sierras'):format(id, n.swell or 0, n.leapfish or 0, n.waterspout or 0, n.whiteout or 0, n.gunboat or 0, n.sawblade or 0)
        end
    end
    check('oceano', #bad == 0, #bad == 0 and table.concat(msgs, ' · ') or table.concat(bad, ' · '))
end

-- LA DIFICULTAD SUBE (el usuario, 2026-12-23, de la Tundra: «ya está bastante avanzado y la dificultad no parece estar escalando tanto»): cada
-- etapa de la Tundra va más deprisa que la misma de la Taiga (y la del Océano, que la de la Tundra), con más bocas de 3 filas y con algo que evitar en más pilares
function cases.escala()
    local J, Zones, Level = require 'libs/json', require 'src/flappy/Zones', require 'src/world/level/Level'
    local SAFE = { flapcharge = true, apple = true, cage = true, mote = true, crackwall = true, extralife = true, whiteout = true, exitgate = true }
    -- (cuenta el camino PRINCIPAL: el usuario, 2026-12-23, quiso más suaves las rutas de las jaulas del Océano; de ellas cuida `premios`)
    local function measure(id)
        local d = J.decode(love.filesystem.read(Zones.path(id)))
        local lv, n, narrow = Level.new(Zones.path(id)), 0, 0
        local prize = {}
        for _, B in ipairs(routeBands(lv)) do if B.opt.prize > 0 then prize[#prize + 1] = B end end
        local function aside(e)
            for _, B in ipairs(prize) do if e.col >= B.c0 and e.col <= B.c1 and e.row >= B.opt.r0 and e.row <= B.opt.r1 then return true end end
        end
        for _, e in ipairs(d.entities) do
            if not SAFE[e.type] and not aside(e) then n = n + 1 end
            -- (un barco dispara unas dos veces mientras se le pasa: su casco y un disparo de más; las olas, una por cada 11 columnas)
            if e.type == 'gunboat' then n = n + 1 elseif e.type == 'swell' then n = n - 1 + (e.props.corner.col - e.col) / 11 end
            -- (el granizo de una ventisca: los que caen mientras se cruza, que sopla la mitad del tiempo)
            local hail = e.type == 'whiteout' and e.props.hail or 0
            if hail > 0 then n = n + (e.props.corner.col - e.col) * 64 / d.autoScroll.speed / 2 / hail end
        end
        for c = 2, lv.tileW do
            if lv:getDef(c, 1).name == 'pillar' and lv:getDef(c - 1, 1).name ~= 'pillar' then
                local best, cur = 0, 0
                for r = 1, lv.tileH do cur = lv:getDef(c, r).name == 'empty' and cur + 1 or 0; best = math.max(best, cur) end
                if best <= 3 then narrow = narrow + 1 end
            end
        end
        return d.autoScroll.speed, n / lv.tileW * 100, narrow
    end
    local bad, msgs = {}, {}
    for i = 1, 3 do
        local s0, n0, g0 = measure('taiga_' .. i)
        local s1, n1, g1 = measure('tundra_' .. i)
        msgs[#msgs + 1] = ('%d: %d>%d px/s, %.0f>%.0f peligros por 100 columnas, %d>%d bocas de 3'):format(i, s0, s1, n0, n1, g0, g1)
        -- (la 2 de la Taiga son casi todo manchas de resina, que no quitan vida: cuenta como las otras, 9,5)
        if s1 <= s0 or n1 < math.min(n0, 9.5) * 1.25 or g1 < g0 then bad[#bad + 1] = 'tundra_' .. i end
        -- (y el Océano, la última, más que la Tundra)
        local s2, n2, g2 = measure('oceano_' .. i)
        msgs[#msgs] = msgs[#msgs] .. (' → el Océano %d px/s, %.1f, %d'):format(s2, n2, g2)
        if s2 <= s1 or n2 < n1 * 1.05 or g2 < g1 then bad[#bad + 1] = 'oceano_' .. i end
    end
    check('escala', #bad == 0, table.concat(msgs, ' · ') .. (#bad > 0 and ' · NO SUBE: ' .. table.concat(bad, ' ') or ''))
end

function cases.partida()
    local FlappyRun = require 'src/flappy/FlappyRun'
    local FlappySave = require 'src/flappy/FlappySave'
    for i = 1, FlappySave.SLOTS do FlappySave.delete(i) end
    love.filesystem.remove('story2.sav')
    FlappyRun.open(2, 'easy')
    local files = love.filesystem.getInfo('flappy2.sav') ~= nil and love.filesystem.getInfo('story2.sav') == nil
    local lives0 = FlappyRun.data.lives
    local o0 = FlappyRun.state(1, 1) == 'open' and FlappyRun.state(1, 2) == 'locked'
    local sum = FlappyRun.complete('valle_pilares_1', { time = 20, width = 150, score = 100 })
    local o1 = sum ~= nil and FlappyRun.state(1, 2) == 'open' and FlappySave.load(2).done.valle_pilares_1 == true
    FlappyRun.data.world, FlappyRun.data.node = 1, 2
    local z = FlappyRun.gameOver()
    local back = z == 1 and FlappyRun.data.node == 1 and not FlappyRun.isDone('valle_pilares_1') and FlappyRun.data.lives == lives0
    -- (el candado: una etapa cualquiera no abre Aventura; la última de la última zona, sí y para siempre. Y quien la terminó
    --  antes de que hubiera candado — sin la marca global, pero con la etapa en su partida — tampoco se queda fuera)
    local Campaign = require 'src/flappy/Campaign'
    local Save = require 'src/story/Save'
    local g = Save.global(); g.adventure = nil; Save.writeGlobal(g)
    FlappyRun.complete('valle_pilares_1', { time = 20, width = 150 })
    local lock0 = Campaign.adventureLocked()
    local nodes = require('src/flappy/Zones').nodes(require('src/flappy/Zones').count())
    FlappyRun.complete(nodes[#nodes].id, { time = 20, width = 150 })
    local opens = lock0 and Save.global().adventure == true and not Campaign.adventureLocked()
    FlappyRun.close()
    g = Save.global(); g.adventure = nil; Save.writeGlobal(g)
    local before = not Campaign.adventureLocked() and Save.global().adventure == true
    FlappySave.delete(2)
    local kept = not Campaign.adventureLocked()
    g = Save.global(); g.adventure = nil; Save.writeGlobal(g)
    local notYet = opens and before and kept and Campaign.adventureLocked()
    check('partida', files and lives0 == 3 and o0 and o1 and back and notYet,
          ('flappy2.sav sí y story2.sav no=%s; vidas al empezar %d; orden al empezar=%s; tras la 1ª etapa=%s; game over → zona %s, nodo 1, vidas de nuevo=%s; el candado de Aventura se abre al terminarla, también si se terminó antes del candado, y no se cierra=%s'):format(
           tostring(files), lives0, tostring(o0), tostring(o1), tostring(z), tostring(back), tostring(notYet)))
end

-- LA TAIGA (docs/design/flappy-zone-4-taiga.md): nada flota — cada rama y cada resina toca su tronco, cada rampa cuelga de algo —, el raíl de
-- cada sierra está libre, cada etapa trae lo suyo y un solo regalo, el de la jaula que más carga pide
function cases.taiga()
    local J, Zones = require 'libs/json', require 'src/flappy/Zones'
    local Level = require 'src/world/level/Level'
    local bad, msgs = {}, {}
    local want = { taiga_1 = { { snowbranch = 16 }, 'soap' }, taiga_2 = { { resin = 18 }, 'umbrella' }, taiga_3 = { { logchute = 9, sawblade = 9 }, 'strength' } }
    for _, id in ipairs({ 'taiga_1', 'taiga_2', 'taiga_3' }) do
        local Z = Zones.zoneOf(id)
        if not (Z and Z.id == 'taiga') then bad[#bad + 1] = id .. ' no está en su zona' end
        if love.filesystem.getInfo(Zones.path(id)) then
            local lv = Level.new(Zones.path(id))
            local placed = J.decode(love.filesystem.read(Zones.path(id))).entities
            local function at(c, r) return lv:getDef(c, r) end
            local function say(e, what) bad[#bad + 1] = ('%s: %s %d,%d %s'):format(id, e.type, e.col, e.row, what) end
            local function free(e, c0, r0, c1, r1)
                for c = c0, c1 do for r = r0, r1 do
                    if r < 1 or r > lv.tileH or at(c, r).name ~= 'empty' then say(e, ('tapa la casilla %d,%d'):format(c, r)); return end
                end end
            end
            local n, gifts, top, giftCharge = {}, {}, 0, 0
            for _, e in ipairs(placed) do
                n[e.type] = (n[e.type] or 0) + 1
                local p = e.props or {}
                if e.type == 'cage' then
                    top = math.max(top, p.minCharge or 1)
                    if (p.gift or 'none') ~= 'none' then gifts[#gifts + 1] = p.gift; giftCharge = p.minCharge or 1 end
                elseif e.type == 'snowbranch' then
                    free(e, e.col, e.row, e.col + 1, e.row)
                    if at(p.side == 'left' and e.col - 1 or e.col + 2, e.row).name ~= 'pillar' then say(e, 'sin tronco') end
                elseif e.type == 'resin' then
                    free(e, e.col, e.row, e.col, e.row + p.rows - 1)
                    if p.side == 'up' or p.side == 'down' then
                        if at(e.col, p.side == 'up' and e.row - 1 or e.row + p.rows).name ~= 'pillar' then say(e, 'gotea sin tronco') end
                    else for r = e.row, e.row + p.rows - 1 do
                        if at(p.side == 'left' and e.col - 1 or e.col + 1, r).name ~= 'pillar' then say(e, 'sin tronco en la fila ' .. r) end
                    end end
                elseif e.type == 'logchute' then
                    free(e, e.col, e.row, e.col + 1, e.row)
                    for c = e.col, e.col + 1 do if e.row > 1 and at(c, e.row - 1).name == 'empty' then say(e, 'no cuelga de nada') end end
                elseif e.type == 'sawblade' then
                    local k = p.tiles - 1
                    free(e, e.col, e.row, e.col + (p.axis == 'h' and k or 0), e.row + (p.axis == 'h' and 0 or k))
                end
            end
            if lv.mud ~= 'snow' then bad[#bad + 1] = id .. ' sin nieve honda' end
            for t, k in pairs(want[id][1]) do if (n[t] or 0) < k then bad[#bad + 1] = ('%s: %d de %s'):format(id, n[t] or 0, t) end end
            if #gifts ~= 1 or gifts[1] ~= want[id][2] or giftCharge < top then bad[#bad + 1] = ('%s: regalos %s (jaula de %d, la que más pide %d)'):format(id, table.concat(gifts, ','), giftCharge, top) end
            msgs[#msgs + 1] = ('%s: %d jaulas, %d ramas, %d resinas, %d rampas, %d sierras'):format(id, n.cage or 0, n.snowbranch or 0, n.resin or 0, n.logchute or 0, n.sawblade or 0)
        else bad[#bad + 1] = id .. ' no existe' end
    end
    check('taiga', #bad == 0, #bad == 0 and table.concat(msgs, ' · ') or table.concat(bad, ' · '))
end

-- LA NOTA de la campaña Flappy (Score.flight; el usuario, 2026-12-22: "casi siempre se saca pura S"): la cámara
-- automática no da tiempo que ganar y en las etapas no hay enemigos ni estrellas → cuentan los golpes, las vidas, los
-- flappies liberados y lo recogido; en la del jefe, golpes, vidas y tiempo
-- EL DESIERTO (docs/design/flappy-zone-3-desert.md): los espejismos son justos (ninguno tapa ni toca algo que hace daño: si tiembla, no
-- está), cada etapa trae lo suyo, un solo regalo por etapa —el de la jaula que más carga pide— y cada una enseña lo de la siguiente
function cases.desierto()
    local J, Zones = require 'libs/json', require 'src/flappy/Zones'
    local Level = require 'src/world/level/Level'
    local bad, msgs = {}, {}
    local want = { desierto_1 = { 'sandfall', 8, 'sight' }, desierto_2 = { 'mirage', 20, 'anchor' }, desierto_3 = { 'sandstorm', 5, 'shield' } }
    for _, id in ipairs({ 'desierto_1', 'desierto_2', 'desierto_3' }) do
        local Z = Zones.zoneOf(id)
        if not (Z and Z.id == 'desierto') then bad[#bad + 1] = id .. ' no está en su zona' end
        local lv = Level.new(Zones.path(id))
        local placed = J.decode(love.filesystem.read(Zones.path(id))).entities
        local n, gifts, top, giftCharge = {}, {}, 0, 0
        for _, e in ipairs(placed) do
            n[e.type] = (n[e.type] or 0) + 1
            local p = e.props or {}
            if e.type == 'cage' then
                top = math.max(top, p.minCharge or 1)
                if (p.gift or 'none') ~= 'none' then gifts[#gifts + 1] = p.gift; giftCharge = p.minCharge or 1 end
            elseif e.type == 'mirage' then
                for r = e.row, e.row + (p.look == 'charge' and 1 or p.rows) - 1 do
                    if lv:getDef(e.col, r).name ~= 'empty' then bad[#bad + 1] = ('%s: el espejismo de la columna %d tapa algo de verdad en la fila %d'):format(id, e.col, r) end
                end
            end
        end
        if lv.mud ~= 'sand' then bad[#bad + 1] = id .. ' sin arenas movedizas' end
        if (n[want[id][1]] or 0) < want[id][2] then bad[#bad + 1] = ('%s: %d de %s'):format(id, n[want[id][1]] or 0, want[id][1]) end
        if #gifts ~= 1 or gifts[1] ~= want[id][3] or giftCharge < top then bad[#bad + 1] = ('%s: regalos %s (jaula de %d, la que más pide %d)'):format(id, table.concat(gifts, ','), giftCharge, top) end
        msgs[#msgs + 1] = ('%s: %d jaulas, %d cortinas, %d espejismos, %d tormentas'):format(id, n.cage or 0, n.sandfall or 0, n.mirage or 0, n.sandstorm or 0)
    end
    check('desierto', #bad == 0, #bad == 0 and table.concat(msgs, ' · ') or table.concat(bad, ' · '))
end

-- Cada zona (también la EN OBRAS) con SU comida: ninguna repetida, con su dibujo, y es la que sale en sus etapas
function cases.comida()
    local Zones, Apple = require 'src/flappy/Zones', require('src/world/entities/types/items/apple').class
    local bad, msgs, seen, lists = {}, {}, {}, {}
    for z = 1, Zones.count() do lists[z] = Zones.get(z) end
    lists[#lists + 1] = Zones.PENDING
    for _, Z in ipairs(lists) do
        if seen[Z.food] then bad[#bad + 1] = ('%s come lo de %s (%s)'):format(Z.id, seen[Z.food], Z.food) end
        seen[Z.food] = Z.id
        if not love.filesystem.getInfo('assets/images/items/food_' .. Z.food .. '.png') then bad[#bad + 1] = Z.food .. ': sin dibujo' end
        for _, id in ipairs(Z.stages) do
            local got = Apple.skinFor({ skin = 'auto' }, { flappy = true, id = id })
            if got ~= Z.food then bad[#bad + 1] = ('%s: sale %s'):format(id, tostring(got)) end
        end
        msgs[#msgs + 1] = Z.id .. '=' .. Z.food
    end
    check('comida', #bad == 0, table.concat(#bad == 0 and msgs or bad, ' · '))
end

-- Cada zona (también la EN OBRAS) con SU música: la de sus etapas, la de su mapa y la de su jefe; ninguna repetida, todas en el catálogo
function cases.musica()
    local Zones, json = require 'src/flappy/Zones', require 'libs/json'
    local known, bad, msgs, seen, lists = {}, {}, {}, {}, {}
    for _, t in ipairs(json.decode(love.filesystem.read('assets/music/index.json')).tracks) do known[t.id] = true end
    for z = 1, Zones.count() do lists[z] = Zones.get(z) end
    lists[#lists + 1] = Zones.PENDING
    for _, Z in ipairs(lists) do
        local function own(id, what)
            if not known[id] then bad[#bad + 1] = ('%s, %s: %s no existe'):format(Z.id, what, tostring(id)) end
            if seen[id] then bad[#bad + 1] = ('%s, %s: %s ya es de %s'):format(Z.id, what, tostring(id), seen[id]) end
            seen[id] = Z.id
        end
        local function file(id) return json.decode(love.filesystem.read(Zones.path(id))) end
        local stage = file(Z.stages[1]).music
        for _, id in ipairs(Z.stages) do if file(id).music ~= stage then bad[#bad + 1] = id .. ': otra música que su zona' end end
        own(stage, 'etapas'); own(Z.map.music, 'mapa')
        local B = file(Z.boss)
        if B.music ~= stage then bad[#bad + 1] = Z.boss .. ': de camino, otra música que su zona' end
        own(B.bossZones[1].music, 'jefe')
        msgs[#msgs + 1] = ('%s: %s, %s, %s'):format(Z.id, stage, Z.map.music, B.bossZones[1].music)
    end
    check('musica', #bad == 0, table.concat(#bad == 0 and msgs or bad, ' · '))
end

function cases.motas()
    local Zones, Level = require 'src/flappy/Zones', require 'src/world/level/Level'
    local EntityTypes = require 'src/world/entities/Entities'.types
    local bad, counts = {}, {}
    -- (también la zona EN OBRAS)
    local lists = {}
    for z = 1, Zones.count() do lists[z] = Zones.nodes(z) end
    if Zones.PENDING then
        local l = {}
        for _, id in ipairs(Zones.PENDING.stages) do l[#l + 1] = { id = id } end
        if Zones.PENDING.boss then l[#l + 1] = { id = Zones.PENDING.boss, boss = true } end
        lists[#lists + 1] = l
    end
    for z = 1, #lists do
        for _, node in ipairs(lists[z]) do
            local lv, n, at = Level.new(Zones.path(node.id)), 0, {}
            -- (el archivo, no lv.entities: el nivel añade detrás las de reserva — redes, burbujas —)
            local placed = require('libs/json').decode(love.filesystem.read(Zones.path(node.id))).entities
            for _, e in ipairs(placed) do if e.type ~= 'mote' then at[e.col .. ',' .. e.row] = true end end
            for _, e in ipairs(placed) do
                if e.type == 'mote' then
                    n = n + 1
                    local k = e.col .. ',' .. e.row
                    if at[k] or lv:getDef(e.col, e.row).name ~= 'empty' then bad[#bad + 1] = ('%s: la mota de %s pisa algo'):format(node.id, k) end
                    at[k] = true
                elseif n > 0 then bad[#bad + 1] = node.id .. ': algo detrás de las motas (' .. e.type .. ')'; break end
            end
            if (node.boss and n ~= 6) or (not node.boss and (n < 10 or n > 12)) then bad[#bad + 1] = ('%s: %d motas'):format(node.id, n) end
            counts[#counts + 1] = n
        end
    end
    local g = EntityTypes.graded
    if not g or g('mote') or not (g('flapcharge') and g('apple')) or g('cage') then bad[#bad + 1] = 'la nota: cuentan cargas y comida, no las motas' end
    check('motas', #bad == 0, #bad == 0 and ('por etapa: ' .. table.concat(counts, ' ')) or table.concat(bad, ' · '))
end

function cases.nota()
    local Score = require 'src/story/Score'
    local function stage(hits, deaths, freed, items) return Score.flight({ hits = hits, deaths = deaths, freed = freed, cages = 3, items = items, itemsTotal = 12, time = 80 }) end
    local perfect, oneHit, twoCages = stage(0, 0, 3, 12), stage(1, 0, 3, 12), stage(0, 0, 2, 12)
    local lazy, rough = stage(0, 0, 0, 0), stage(3, 1, 1, 6)
    check('nota', perfect.rating == 100 and perfect.grade == 'S' and oneHit.grade == 'S' and twoCages.grade == 'A',
        ('perfecto %d %s · un golpe %d %s · una jaula sin abrir %d %s'):format(perfect.rating, perfect.grade, oneHit.rating, oneHit.grade, twoCages.rating, twoCages.grade))
    check('nota', (lazy.grade == 'C' or lazy.grade == 'D') and (rough.grade == 'C' or rough.grade == 'D'),
        ('sin abrir ni recoger nada %d %s · 3 golpes, 1 vida, 1 jaula, media recogida %d %s'):format(lazy.rating, lazy.grade, rough.rating, rough.grade))
    check('nota', stage(0, 0, 3, 9).rating == 100 and stage(0, 0, 3, 5).rating < 95,
        ('lo recogido: con 9 de 12 ya entero (%d); con 5, %d'):format(stage(0, 0, 3, 9).rating, stage(0, 0, 3, 5).rating))
    local fast = Score.flight({ boss = true, hits = 0, deaths = 0, time = 70, par = 80 })
    local slow = Score.flight({ boss = true, hits = 2, deaths = 0, time = 130, par = 80 })
    check('nota', fast.rating == 100 and slow.rating < 85 and slow.parts.time < fast.parts.time and not slow.parts.cages,
        ('jefe: rápido y limpio %d · lento y con 2 golpes %d %s'):format(fast.rating, slow.rating, slow.grade))
    -- en la campaña de verdad: la etapa y el jefe usan la suya; cada parte sale en los resultados
    local FlappyRun, FlappySave = require 'src/flappy/FlappyRun', require 'src/flappy/FlappySave'
    local Zones = require 'src/flappy/Zones'
    FlappySave.delete(3); FlappyRun.open(3, 'normal')
    local r1 = { time = 79, width = 260, hits = 3, deaths = 1, items = 5, itemsTotal = 12, freed = 0, cages = 3, killable = 0, starsTotal = 0, lives = 3 }
    local s1 = FlappyRun.complete('valle_pilares_1', r1)
    local pars, partsOk = true, s1.parts.cages ~= nil and s1.parts.time == nil
    for z = 1, Zones.count() do if (Zones.get(z).bossPar or 0) < 40 then pars = false end end
    local rows = FlappyRun.resultRows('valle_pilares_1', r1, s1)
    local sum, max = 0, 0
    for _, r in ipairs(rows) do sum, max = sum + r[3], max + r[4]; if type(r[2](1)) ~= 'string' then partsOk = false end end
    check('nota', s1.grade ~= 'S' and s1.grade ~= 'A' and partsOk and pars and math.abs(sum - s1.rating) <= 0.5 and max == 100,
        ('una etapa floja en la campaña: %d %s; las líneas suman %.1f de %d; cada jefe con su tiempo=%s'):format(s1.rating, s1.grade, sum, max, tostring(pars)))
    -- una nota de ANTES (con el reparto de los niveles de plataformas) se cambia por la nueva al repetir la etapa, aunque baje
    FlappyRun.data.best.valle_pilares_2 = { rating = 100, grade = 'S', score = 150 }
    FlappyRun.data.done.valle_pilares_2 = true
    r1.lives = FlappyRun.data.lives
    local lives = r1.lives
    local s2 = FlappyRun.complete('valle_pilares_2', r1)
    local b = FlappyRun.data.best.valle_pilares_2
    local r2, g2 = b.rating, b.grade
    local down = r2 == s2.rating and g2 == s2.grade and r2 < 100
    local s3 = FlappyRun.complete('valle_pilares_2', { time = 90, hits = 6, deaths = 2, items = 0, itemsTotal = 12, freed = 0, cages = 3, lives = lives })
    check('nota', down and s3.rating < s2.rating and FlappyRun.data.best.valle_pilares_2.rating == r2 and FlappyRun.data.lives == lives,
        ('la nota de antes (100) pasa a %d; luego solo mejora (%d no la baja); sin premio repetido=%s'):format(r2, s3.rating, tostring(FlappyRun.data.lives == lives)))
    FlappyRun.close(); FlappySave.delete(3)
end

-- El premio de la nota (Score.LEVEL_REWARD: S +1 vida, A +500 puntos), la primera vez: se DA, no solo se enseña
function cases.premio()
    local FlappyRun, FlappySave = require 'src/flappy/FlappyRun', require 'src/flappy/FlappySave'
    local Score = require 'src/story/Score'
    FlappySave.delete(3)
    FlappyRun.open(3, 'normal')
    local l0, p0 = FlappyRun.data.lives, FlappyRun.data.points
    local out = FlappyRun.complete('valle_pilares_1', { time = 80, width = 260, deaths = 0, hits = 0, score = 0, lives = l0,
        items = 12, itemsTotal = 12, freed = 3, cages = 3 })
    local rw = out and out.reward
    local given = rw ~= nil and ((rw.lives and FlappyRun.data.lives == l0 + rw.lives) or (rw.points and FlappyRun.data.points == p0 + (out.gain or 0) + rw.points))
    local saved = FlappySave.load(3)
    local kept = saved and saved.lives == FlappyRun.data.lives and saved.points == FlappyRun.data.points
    FlappyRun.close(); FlappySave.delete(3)
    check('premio', out and out.grade == 'S' and given and kept,
          ('nota %s; premio %s; vidas %d → %d; puntos %d → %d; guardado=%s'):format(out and out.grade or '-',
           rw and (rw.lives and ('+' .. rw.lives .. ' vida') or ('+' .. tostring(rw.points) .. ' puntos')) or 'ninguno',
           l0, FlappyRun.data and FlappyRun.data.lives or -1, p0, FlappyRun.data and FlappyRun.data.points or -1, tostring(kept)))
end

-- Los flappies liberados se guardan SOLO al terminar la etapa (golden rule 7): con `result.rescued`
function cases.jaulas()
    local FlappyRun, FlappySave = require 'src/flappy/FlappyRun', require 'src/flappy/FlappySave'
    FlappySave.delete(3)
    FlappyRun.open(3, 'normal')
    FlappyRun.setLives(FlappyRun.data.lives - 1)                         -- (salir a medias: solo vidas)
    local none = next(FlappySave.load(3).rescued or {}) == nil
    -- (el índice de colocación de la jaula de verdad de la etapa)
    local cageIdx
    for i, e in ipairs(require('libs/json').decode(love.filesystem.read('assets/levels/valle_pilares_1.json')).entities) do
        if e.type == 'cage' then cageIdx = i end
    end
    FlappyRun.complete('valle_pilares_1', { time = 20, width = 120, rescued = { cageIdx } })
    local d = FlappySave.load(3)
    local saved = cageIdx and d.rescued and d.rescued.valle_pilares_1 and d.rescued.valle_pilares_1[cageIdx] == true
    local freed, total = FlappyRun.rescuedCount('valle_pilares_1')
    FlappyRun.close(); FlappySave.delete(3)
    check('jaulas', none and saved and freed == 1 and FlappySave.VERSION >= 2,
          ('salir a medias no guarda nada=%s; terminar guarda la 1=%s; cuenta %s/%s; versión de las partidas %d'):format(
           tostring(none), tostring(saved), tostring(freed), tostring(total), FlappySave.VERSION))
end

-- Inventario de POWER-UPS por partida (docs/design/powerups.md): 6 en total, 3 por tipo; gastar escribe ya la partida
function cases.inventario()
    local FlappyRun, FlappySave = require 'src/flappy/FlappyRun', require 'src/flappy/FlappySave'
    local Powerups = require 'src/world/powerups/Powerups'
    FlappySave.delete(3)
    FlappyRun.open(3, 'normal')
    local r = {}
    for i = 1, 4 do r[#r + 1] = FlappyRun.addPowerup('shield') end
    for i = 1, 3 do r[#r + 1] = FlappyRun.addPowerup('heart') end
    r[#r + 1] = FlappyRun.addPowerup('strength')
    local codes = table.concat(r, ',')
    local spent = FlappyRun.spendPowerup('shield')
    local inFile = (FlappySave.load(3).inventory or {}).shield
    local missing = FlappyRun.spendPowerup('ghost')
    local total = FlappyRun.inventoryCount()
    FlappyRun.close(); FlappySave.delete(3)
    -- una partida de la versión 2 (sin inventario) carga con el inventario vacío
    local SaveFile = require 'src/core/SaveFile'
    SaveFile.write('flappy3.sav', { version = 2, difficulty = 'normal', world = 1, node = 1, lives = 3, done = {}, best = {} })
    local old = FlappySave.load(3)
    FlappySave.delete(3)
    local ids = {}
    for _, p in ipairs(Powerups.forMode('flappy')) do ids[#ids + 1] = p.id end
    check('inventario', codes == 'ok,ok,ok,type_full,ok,ok,ok,full' and spent and inFile == 2 and not missing and total == 5
          and old and type(old.inventory) == 'table' and next(old.inventory) == nil and FlappySave.VERSION >= 3
          and table.concat(ids, ',') == 'shield,heart,strength,magnet_points,magnet_items,magnet_all,small,ghost,sight,anchor,umbrella,soap,decoy,full_charge,racket,float',
          ('añadir: %s; gastar un escudo=%s (en el archivo: %s); gastar uno que no hay=%s; total %d; v2 → inventario vacío=%s; catálogo Flappy: %s'):format(
           codes, tostring(spent), tostring(inFile), tostring(missing), total, tostring(old and old.inventory and next(old.inventory) == nil), table.concat(ids, ',')))
end

-- Cada jaula REGALA su power-up (`gift`) al terminar la etapa; una vez por partida; con el inventario lleno se pierde
-- (y se avisa) pero la jaula cuenta como liberada
function cases.regalos()
    local FlappyRun, FlappySave = require 'src/flappy/FlappyRun', require 'src/flappy/FlappySave'
    local ents = require('libs/json').decode(love.filesystem.read('assets/levels/valle_pilares_1.json')).entities
    local cageIdx, gift
    local plain
    for i, e in ipairs(ents) do
        if e.type == 'cage' then
            local g = (e.props or {}).gift
            if g and g ~= 'none' then cageIdx, gift = i, g else plain = i end
        end
    end
    FlappySave.delete(3)
    FlappyRun.open(3, 'normal')
    local s1 = FlappyRun.complete('valle_pilares_1', { time = 20, width = 120, rescued = { cageIdx } })
    local got = (FlappyRun.data.inventory[gift] or 0) == 1 and s1.gifts and s1.gifts[1] == gift
    FlappyRun.complete('valle_pilares_1', { time = 20, width = 120, rescued = { cageIdx } })   -- (otra vez: ya liberada)
    local once = (FlappyRun.data.inventory[gift] or 0) == 1
    -- lleno: 6 en total → se pierde, con aviso; la jaula cuenta como liberada
    FlappyRun.data.rescued = {}
    FlappyRun.data.inventory = { heart = 3, strength = 3 }
    local s3 = FlappyRun.complete('valle_pilares_1', { time = 20, width = 120, rescued = { cageIdx } })
    local lost = s3.lostGifts and s3.lostGifts[1] == gift and FlappyRun.inventoryCount() == 6
                 and FlappySave.load(3).rescued.valle_pilares_1[cageIdx] == true
    FlappyRun.close(); FlappySave.delete(3)
    check('regalos', cageIdx and got and once and lost,
          ('la jaula %s regala %s=%s; una sola vez=%s; con el inventario lleno se pierde y se avisa=%s'):format(
           tostring(cageIdx), tostring(gift), tostring(got), tostring(once), tostring(lost)))
    -- NO todos regalan (el usuario, 2026-12-22: "estaría demasiado roto"): UNO por etapa, el de la jaula que más carga pide
    FlappyRun.open(3, 'normal')
    local sp = plain and FlappyRun.complete('valle_pilares_1', { time = 20, width = 120, rescued = { plain } })
    local none = sp and not sp.gifts and not sp.lostGifts and FlappyRun.inventoryCount() == 0 and FlappyRun.rescuedCount('valle_pilares_1') == 1
    FlappyRun.close(); FlappySave.delete(3)
    check('regalos', none, ('la jaula %s se libera sin regalo=%s'):format(tostring(plain), tostring(none)))
    local Zones, bad, list = require 'src/flappy/Zones', {}, {}
    for z = 1, Zones.count() do
        for _, id in ipairs(Zones.get(z).stages) do
            local n, top, best, what = 0, 0, 0, '-'
            for _, e in ipairs(require('libs/json').decode(love.filesystem.read(Zones.path(id))).entities) do
                if e.type == 'cage' then
                    local pr = e.props or {}
                    top = math.max(top, pr.minCharge or 1)
                    if pr.gift and pr.gift ~= 'none' then n, best, what = n + 1, pr.minCharge or 1, pr.gift end
                end
            end
            list[#list + 1] = what
            if n ~= 1 or best ~= top then bad[#bad + 1] = id end
        end
    end
    check('regalos', #bad == 0, ('un regalo por etapa, en la jaula más difícil: %s; mal: %s'):format(table.concat(list, ' '), table.concat(bad, ' ')))
end

-- El MONEDERO (docs/design/powerups.md § Shops): se llena con los puntos de cada etapa TERMINADA (golden rule 7); salir
-- a medias o el game over no lo tocan; comprar lo gasta pero el récord de puntos (`points`, `best`) no baja
function cases.monedero()
    local FlappyRun, FlappySave = require 'src/flappy/FlappyRun', require 'src/flappy/FlappySave'
    FlappySave.delete(3)
    FlappyRun.open(3, 'normal')
    local w0 = FlappyRun.data.wallet
    FlappyRun.setLives(FlappyRun.data.lives - 1)                         -- (salir a medias: solo las vidas)
    local leftOk = FlappyRun.data.wallet == w0 and FlappySave.load(3).wallet == w0
    local out = FlappyRun.complete('valle_pilares_1', { time = 20, width = 150, score = 200 })
    local earned = (out and out.points or 0) + (out and out.reward and out.reward.points or 0)
    local w1 = FlappyRun.data.wallet
    local finOk = out and out.points > 0 and w1 == w0 + earned and FlappySave.load(3).wallet == w1
    -- el game over de la zona no quita ni da nada al monedero
    FlappyRun.gameOver()
    local goOk = FlappyRun.data.wallet == w1 and FlappySave.load(3).wallet == w1
    -- comprar: baja el monedero, NO el récord
    local p0, b0 = FlappyRun.data.points, FlappyRun.data.best.valle_pilares_1.score
    FlappyRun.data.wallet = 1000
    local r = FlappyRun.buy('shield', 300)
    local recOk = r == 'ok' and FlappyRun.data.wallet == 700 and FlappyRun.data.points == p0
                  and FlappyRun.data.best.valle_pilares_1.score == b0 and FlappySave.load(3).points == p0
    FlappyRun.close(); FlappySave.delete(3)
    check('monedero', type(w0) == 'number' and w0 == 0 and leftOk and finOk and goOk and recOk,
          ('al empezar %s; salir a medias no lo toca=%s; terminar la etapa +%d → %s (guardado)=%s; game over no lo toca=%s; comprar baja el monedero y no el récord=%s (%s)'):format(
           tostring(w0), tostring(leftOk), earned, tostring(w1), tostring(finOk), tostring(goOk), tostring(recOk), tostring(r)))
end

-- La TIENDA: FlappyRun.buy(id, precio) → 'ok' | 'poor' | 'full' | 'type_full'; solo 'ok' gasta y guarda; los datos de
-- la tienda del Valle (src/flappy/Shops.lua)
function cases.tienda()
    local FlappyRun, FlappySave = require 'src/flappy/FlappyRun', require 'src/flappy/FlappySave'
    local Shops, Powerups = require 'src/flappy/Shops', require 'src/world/powerups/Powerups'
    -- LO QUE VENDE cada tienda: su ESPECIAL (solo ahí, siempre) y lo que ROTA (de su lista, con cada etapa terminada)
    local Zs, bad, specials, sets = require 'src/flappy/Zones', {}, {}, {}
    local function ids(z, turn)
        local t = {}
        for _, it in ipairs(Shops.forZone(z, turn)) do t[#t + 1] = it.id end
        return t
    end
    -- (la zona EN OBRAS, como si ya estuviera en la campaña: se quita al acabar)
    local PZ = Zs.PENDING
    -- (la tienda llega con su mapa: hasta entonces no se le pide)
    if PZ and (PZ.map or Shops.LIST[PZ.id]) then
        if Shops.LIST[PZ.id] then Zs.LIST[#Zs.LIST + 1] = PZ else bad[#bad + 1] = PZ.id .. ': en obras, sin tienda' end
    end
    for z = 1, Zs.count() do
        local zid, seen, n = Zs.get(z).id, {}, #Shops.LIST[Zs.get(z).id].pool
        for _, it in ipairs({ Shops.LIST[zid].special, unpack(Shops.LIST[zid].pool) }) do
            if not Powerups.get(it.id) then bad[#bad + 1] = zid .. ': no existe ' .. it.id end
        end
        for turn = 0, n do
            local list, dup = Shops.forZone(z, turn), {}
            if #list ~= 3 then bad[#bad + 1] = zid .. ': ' .. #list .. ' artículos' end
            if not (list[1] and list[1].special) then bad[#bad + 1] = zid .. ': sin su especial en la vuelta ' .. turn end
            for i, it in ipairs(list) do
                if dup[it.id] then bad[#bad + 1] = zid .. ': repite ' .. it.id end
                if i > 1 and it.special then bad[#bad + 1] = zid .. ': dos especiales' end
                dup[it.id], seen[it.id] = true, true
            end
            if table.concat(ids(z, turn), ',') ~= table.concat(ids(z, turn), ',') then bad[#bad + 1] = zid .. ': cambia sola' end
            local a, b = ids(z, turn), ids(z, turn + 1)
            table.sort(a); table.sort(b)
            if table.concat(a, ',') == table.concat(b, ',') then bad[#bad + 1] = zid .. ': no rota tras la vuelta ' .. turn end
        end
        for _, it in ipairs(Shops.LIST[zid].pool) do if not seen[it.id] then bad[#bad + 1] = zid .. ': nunca sale ' .. it.id end end
        local sp = Shops.LIST[zid].special.id
        for oz, other in pairs(Shops.LIST) do
            if oz ~= zid then
                if other.special.id == sp then bad[#bad + 1] = zid .. ' y ' .. oz .. ': el mismo especial' end
                for _, it in ipairs(other.pool) do if it.id == sp then bad[#bad + 1] = oz .. ' vende el especial de ' .. zid end end
            end
        end
    end
    if PZ and Zs.LIST[#Zs.LIST] == PZ then Zs.LIST[#Zs.LIST] = nil end
    local list = Shops.forZone(1, 0)
    local items = {}
    for _, it in ipairs(list) do
        local def = Powerups.get(it.id)
        local flappy = false
        for _, m in ipairs(def and def.modes or {}) do if m == 'flappy' then flappy = true end end
        items[#items + 1] = it.id .. '=' .. tostring(it.price) .. (flappy and '' or '(?)')
    end
    local dataOk = table.concat(items, ',') == 'shield=300,heart=400,magnet_points=150'
                   and #bad == 0
    FlappySave.delete(3)
    FlappyRun.open(3, 'normal')
    local d = FlappyRun.data
    d.wallet = 1000
    local r1 = FlappyRun.buy('shield', 300)
    local f1 = FlappySave.load(3)
    local okBuy = r1 == 'ok' and d.wallet == 700 and d.inventory.shield == 1 and f1.wallet == 700 and f1.inventory.shield == 1
    d.wallet = 100
    local r2 = FlappyRun.buy('heart', 400)
    local poor = r2 == 'poor' and d.wallet == 100 and d.inventory.heart == nil and FlappySave.load(3).wallet == 700
    d.wallet = 5000
    d.inventory = { shield = 3 }
    local r3 = FlappyRun.buy('shield', 300)
    local tfull = r3 == 'type_full' and d.wallet == 5000 and d.inventory.shield == 3
    d.inventory = { heart = 3, strength = 3 }
    local r4 = FlappyRun.buy('magnet_points', 150)
    local full = r4 == 'full' and d.wallet == 5000 and d.inventory.magnet_points == nil and FlappyRun.inventoryCount() == 6
    -- (terminar una etapa pasa la vuelta del género, y se guarda; salir a medias no)
    local t0 = d.shopTurn or 0
    FlappyRun.complete('valle_pilares_1', { time = 60, score = 10, lives = 3, deaths = 0, hits = 0 })
    local turned = (d.shopTurn or 0) == t0 + 1 and FlappySave.load(3).shopTurn == t0 + 1
    if not turned then bad[#bad + 1] = 'terminar una etapa no rota el género' end
    dataOk = dataOk and turned
    FlappyRun.close(); FlappySave.delete(3)
    if #bad > 0 then print('   género: ' .. table.concat(bad, ' · ')) end
    check('tienda', dataOk and okBuy and poor and tfull and full,
          ('Valle: %s; comprar=%s (%s); sin puntos=%s (%s); 3 de ese tipo=%s (%s); inventario lleno=%s (%s)'):format(
           table.concat(items, ','), tostring(okBuy), tostring(r1), tostring(poor), tostring(r2), tostring(tfull), tostring(r3),
           tostring(full), tostring(r4)))
end

-- Una partida de la versión 3 (sin monedero) carga con el monedero a 0 y todo lo demás igual; una v4 conserva el suyo
function cases.migrar()
    local FlappySave = require 'src/flappy/FlappySave'
    local SaveFile = require 'src/core/SaveFile'
    SaveFile.write('flappy3.sav', { version = 3, difficulty = 'hard', world = 1, node = 2, lives = 4, done = { valle_pilares_1 = true },
                                    best = { valle_pilares_1 = { score = 300, grade = 'A' } }, playTime = 50, points = 1234,
                                    gameOvers = 1, rescued = { valle_pilares_1 = { [7] = true } }, inventory = { shield = 2 } })
    local d = FlappySave.load(3)
    local kept = d and d.wallet == 0 and d.version == FlappySave.VERSION and FlappySave.VERSION == 4 and d.difficulty == 'hard'
                 and d.node == 2 and d.lives == 4 and d.done.valle_pilares_1 == true and d.best.valle_pilares_1.score == 300
                 and d.points == 1234 and d.gameOvers == 1 and d.rescued.valle_pilares_1[7] == true and d.inventory.shield == 2
    SaveFile.write('flappy3.sav', { version = 4, difficulty = 'normal', world = 1, node = 1, lives = 3, done = {}, best = {}, wallet = 55 })
    local d4 = FlappySave.load(3)
    local fresh = FlappySave.new('easy').wallet
    FlappySave.delete(3)
    check('migrar', kept and d4 and d4.wallet == 55 and fresh == 0,
          ('v3 → monedero %s, versión %s, lo demás igual=%s; v4 conserva el suyo (%s); partida nueva %s'):format(
           tostring(d and d.wallet), tostring(d and d.version), tostring(kept), tostring(d4 and d4.wallet), tostring(fresh)))
end

local ORDER = { 'archivo', 'progreso', 'zonas', 'premios', 'rejas', 'desierto', 'taiga', 'tundra', 'oceano', 'escala', 'comida', 'musica', 'partida', 'motas', 'nota', 'premio', 'jaulas', 'inventario', 'regalos', 'monedero', 'tienda', 'migrar' }
function love.load()
    local only = os.getenv('CASE')
    for _, name in ipairs(ORDER) do
        if not only or only == name then
            local ok, err = pcall(cases[name])
            if not ok then check(name, false, 'error de Lua: ' .. tostring(err)) end
        end
    end
    print(fails == 0 and 'TODO OK' or ('FALLOS: ' .. fails))
    love.event.quit(fails == 0 and 0 or 1)
end
