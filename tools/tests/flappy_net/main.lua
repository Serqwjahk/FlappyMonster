-- tools/tests/flappy_net — LO QUE VE EL CLIENTE de una etapa Flappy en línea, comparado con lo que hay (paso 2 de
-- docs/design/flappy-online.md). Sin red: el piloto vuela la etapa entera (con la vida siempre llena); en cada foto, cada
-- entidad se empaqueta como hace el servidor (Entity:netWrite) y se le pone a su pareja del nivel del "cliente"
-- (Entity:netRead / netRest). Luego se comparan los dos lados:
--   dibujo   las LLAMADAS a love.graphics de cada entidad en pantalla (render, renderBack, renderGlow, renderOverlay, luces,
--            plano), con el mismo reloj y el mismo azar: un campo que no viaja y se dibuja sale aquí
--   fisica   lo que usa la predicción en una cuadrícula de la pantalla: viento (Push.at), tirón (Pull.at), superficie y sitio
--            del lodo / el mar (FlightMud) y cuerpos sólidos (Level:bodyAt)
--   CASE=visto  cada tipo de peligro de las etapas, solo, con un jugador que barre la zona: tiene que llegar a tocarle y, si el
--            servidor dice que ese jugador AÚN NO LO VEÍA (level.rewind), nada puede hacerle nada (systems/Seen)
--   CASE=jefes lo mismo con los seis jefes y lo que lanzan (las explosiones no cuentan: son de ahora para todos)
--   BOSS=1      las seis etapas de jefe con su pelea entera ([ZONE=n]; FIGHT_T = s que se deja cada fase a su aire)
--   CASE=otros  los demás te ven congelado, con nieve o pegado a la resina (y a su lado): PlayerFlags → OnlinePlayer
--   CASE=reglas Seen.with deja la entidad como estaba; la reja de salida es de un solo sentido para CADA jugador
--   tools/tests/run.sh flappy_net [STAGE=etapa] [ZONE=1..6] [TYPE=tipo: enseña cada diferencia] [EVERY=pasos entre comparaciones]
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
Sound = setmetatable({}, { __index = function() return function() end end })
local P = require 'src/network/Protocol'
Input = P.newInputStub()
local Level, Entities = require 'src/world/level/Level', require 'src/world/entities/Entities'
local Interactions = Entities.interactions
local PlayerAdventure, AutoScroll = require 'src/player/PlayerAdventure', require 'src/world/systems/AutoScroll'
local Sim, Push, Pull, Mud = require 'src/world/systems/Sim', require 'src/world/systems/Push', require 'src/world/systems/Pull', require 'src/world/systems/FlightMud'
local Seen = require 'src/world/systems/Seen'
local BossZones, Pilot = require 'src/world/systems/BossZones', require 'src/ai/FlappyPilot'
local Zones = require 'src/flappy/Zones'
local Types = require 'src/world/entities/base/EntityTypes'
local bitser = require 'libs/bitser'
local DT, T = 1 / 60, TILE_PX
local TYPE, EVERY = os.getenv('TYPE'), tonumber(os.getenv('EVERY')) or 6
local fails = 0
local function check(ok, name, text)
    if not ok then fails = fails + 1 end
    print(('%s %s: %s'):format(ok and 'OK   ' or 'FALLA', name, text))
end

-- ── Grabar lo que se dibuja ────────────────────────────────────────────────────────────────────────────────
local REC = { 'draw', 'rectangle', 'circle', 'ellipse', 'line', 'polygon', 'arc', 'points', 'print', 'printf', 'setColor', 'push', 'pop',
              'translate', 'scale', 'rotate', 'setShader', 'setBlendMode', 'setScissor', 'intersectScissor' }
local log
local realLg = {}
for _, k in ipairs(REC) do
    realLg[k] = love.graphics[k]
    love.graphics[k] = function(...)
        if not log then return realLg[k](...) end
        local c = { k, ... }
        for i = 2, select('#', ...) + 1 do
            if type(c[i]) == 'table' then for j, v in ipairs(c[i]) do c[#c + 1] = v end c[i] = 'tabla' end
            if type(c[i]) == 'userdata' and c[i].typeOf and c[i]:typeOf('Quad') then
                local x, y, w, h = c[i]:getViewport(); c[i] = ('q%d,%d,%d,%d'):format(x, y, w, h)
            end
        end
        log[#log + 1] = c
    end
end
local clock = 0
love.timer.getTime = function() return clock end
local function record(fn)
    log = {}
    math.randomseed(7); love.math.setRandomSeed(7)
    local ok, err = pcall(fn)
    local out = log
    log = nil
    if not ok then out[#out + 1] = { 'ERROR', tostring(err) } end
    return out
end
local function same(a, b, px)
    if a == b then return true end
    if type(a) == 'number' and type(b) == 'number' then
        return math.abs(a - b) <= (math.max(math.abs(a), math.abs(b)) <= 2 and 0.12 or px or 2)
    end
    return false
end
local SNAP = { rectangle = 4, intersectScissor = 4 }        -- (lo que se ajusta a píxeles de arte: un redondeo salta 4)
local TOL                                                  -- (un jefe se dibuja a ×6: un píxel suyo)
local function diff(a, b)
    for i = 1, math.max(#a, #b) do
        local p, q = a[i], b[i]
        if not p or not q then return ('%d llamadas contra %d (la %d: %s)'):format(#a, #b, i, tostring((p or q)[1] .. ' ' .. tostring((p or q)[2]))) end
        for j = 1, math.max(#p, #q) do
            if not same(p[j], q[j], math.max(SNAP[p[1]] or 2, TOL or 0)) then return ('%s [%d]: %s contra %s'):format(p[1], j, tostring(p[j]), tostring(q[j])) end
        end
    end
end
local function drawAll(e, camX, camY, viewer)
    return record(function()
        if not e.alive then return end
        love.graphics.print(e:drawsInFront() and 'delante' or 'detras')
        if e.renderBack then e:renderBack(camX, camY) end
        ;(e.renderLive or e.render)(e, camX, camY)
        if e.renderGlow then e:renderGlow(camX, camY) end
        if e.renderOverlay then e:renderOverlay(camX, camY, viewer, DT) end
        for _, L in ipairs(e.lights and e:lights() or {}) do love.graphics.circle('luz', L.x or L[1], L.y or L[2], L.r or L[3]) end
    end)
end

-- ── Una etapa ──────────────────────────────────────────────────────────────────────────────────────────────
local function create(level)
    local es = {}
    for i, pl in ipairs(level.entities) do es[i] = Entities.create(pl) end
    return es
end
-- Lo que empuja en (x, y) según el cliente; en un borde decide el redondeo de la foto, así que también vale 8 px a cada lado
local function near(sys, cl, x, y, me, ax, ay, bx, by, tol)
    if math.abs(ax - bx) + math.abs(ay - by) <= tol then return bx, by end
    for _, q in ipairs({ { -8, 0 }, { 8, 0 }, { 0, -8 }, { 0, 8 } }) do
        local cx, cy = sys.at(cl, x + q[1], y + q[2], me)
        if math.abs(ax - cx) + math.abs(ay - cy) <= tol then return cx, cy end
    end
    return bx, by
end
-- Lo que el servidor le manda a `pa` de cerca (server/srv/broadcast.lua: Protocol.NEAR_X / NEAR_Y, o el área que diga la entidad)
local function near2(e, pa)
    local b = e.netBounds and { e:netBounds() }
    if b and b[1] then return pa.x > b[1] - P.NEAR_X and pa.x < b[3] + P.NEAR_X end
    return math.abs(e.x - pa.x) < P.NEAR_X and math.abs(e.y - pa.y) < P.NEAR_Y
end
-- LA PELEA DE UN JEFE: cada fase se deja FIGHT_T s a su aire (sus ataques en orden) y luego se le abre su ventana, como lo haría un
-- jugador, y se le deja la vida de la fase siguiente; el último golpe lo tira (o empieza su segunda parte)
local FIGHT_T = tonumber(os.getenv('FIGHT_T')) or 24
local BossOpen = require 'tools/tests/lib/boss_open'
local function fight(b, f)
    f.states[b.state] = true
    if not b:isActive() then f.t = 0; return end
    f.t = f.t + DT
    if f.t < ((b.raging and not b.duel) and FIGHT_T / 2 or FIGHT_T) then return end          -- (las seis armas del Armatoste: la mitad para cada una)
    if not b:canHurt() then
        if not f.opened and b.inv <= 0 then f.opened = true; BossOpen.open(b) end
        return
    end
    f.openT = (f.openT or 0) + DT
    if f.openT < 1 and b:hasWindow() then return end           -- (un rato a la vista, abierto)
    BossOpen.hit(b)
    f.t, f.opened, f.openT, f.hits = 0, nil, nil, f.hits + 1
end
local function fly(id)
    local big = 0
    math.randomseed(3)
    local path = 'assets/levels/' .. id .. '.json'
    local lv, cl = Level.new(path), Level.new(path)
    local es, cs = create(lv), create(cl)
    local ctl, boss, bf = BossZones.newController(lv, es), nil, { t = 0, hits = 0, states = {} }
    for i, e in ipairs(es) do e.netIdx = i; if e.wantsLevel then e.levelRef = lv end; if e.def.boss then boss = e end end
    cl.canBreak, cl.predicted, cl.disableOxySpawn = false, true, true
    BossZones.link(cl, cs)
    Entities.linkClient(cl, cs)
    local sx, sy = lv:getSpawnPx()
    local pa, me = PlayerAdventure:new(sx, sy), PlayerAdventure:new(sx, sy)
    pa.flight, me.flight, me.netEnts = true, true, cs
    pa.spawnX, pa.spawnY, lv.players = sx, sy, { pa }
    local st, n, done, t = {}, 0, false, 0
    local phys, seen, was = {}, {}, {}
    local function note(where, key, text, state)
        local r = where[key] or { n = 0, first = text, states = {} }
        where[key] = r
        r.n = r.n + 1
        r.states[state or '-'] = (r.states[state or '-'] or 0) + 1
        if TYPE == key then print(('  %.1f s %s [%s] %s'):format(t, key, tostring(state), text)) end
    end
    local entry, spT = {}, 0
    local secs = lv.tileW * T / lv.autoScroll.speed + 20 + (boss and (id == 'oceano_armatoste' and 13 or 9) * FIGHT_T or 0)
    while t < secs and not done do
        t = t + DT; clock = clock + DT; n = n + 1
        -- un paso, como el servidor
        Sim.bodies(lv, es)
        pa.hp = pa.hpMax
        local target, plan = Pilot.target(lv, pa.x), 0
        if lv.mud then plan, target = Pilot.plan(lv, pa, target) end
        local s = Input.state
        s.jump_pressed, s.left, s.right = Pilot.buttons(lv, pa, t, target, plan)
        s.special_pressed = (pa.charge or 0) > 0 and t - spT > 2
        if boss and boss.zone and boss.zone.state == 'fight' then      -- (por toda la arena: no siempre a la misma altura)
            s.jump_pressed = pa.y > (5.5 + 3 * math.sin(t * 0.7)) * T and pa.vy > -60
            s.left, s.right = math.sin(t * 0.23) < -0.3, math.sin(t * 0.23) > 0.3
        end
        if s.special_pressed then spT = t end
        pa:update(DT, lv)
        lv:update(DT)
        Sim.stepEntities(lv, es, DT)
        AutoScroll.update(lv, DT)
        ctl:update(DT)
        if boss then
            if boss.zone and boss.zone.state == 'fight' then fight(boss, bf) end
            BossZones.netApply(cl, BossZones.netPack(lv))
        end
        Interactions.run(pa, es, {})
        if pa.dying then pa.dying = false; pa.x, pa.y = AutoScroll.windowSpot(lv); pa.hp = pa.hpMax end
        local ob = pa:getOuterBounds()
        if lv:triggerInBox(ob.x, ob.y, ob.w, ob.h, 'finish') then done = true end
        P.applyOwnState(P.packOwnState(pa), me)
        Entities.clientStep(cl, cs, me, DT)
        -- la foto
        local a, b = lv.autoScroll, cl.autoScroll
        b.x, b.state = a.x, a.state
        cl:update(DT)
        local sent = {}
        for i, e in ipairs(es) do
            local c = cs[i]
            if e:netAtRest() then c:netRest()
            else
                e:netWrite(entry)
                if n % EVERY == 0 and near2(e, pa) then local q = {}; for k = 1, #entry do q[k] = entry[k] end; sent[i] = q end
                if #entry > 9 then for k = 1, #entry do assert(entry[k] ~= nil) end end
                c:netRead(entry, entry, 1)
            end
        end
        cl._solidBuf = Entities.solidBodies(cs, cl._solidBuf)
        cl._pushBuf = Push.collect(cs, cl._pushBuf)
        cl.solidBodies, cl.pushers, cl.bodiesGen = cl._solidBuf, cl._pushBuf, (cl.bodiesGen or 0) + 1
        if n % EVERY == 0 then
            big = math.max(big, #bitser.dumps(sent))
            local camX, camY = math.floor(AutoScroll.cameraX(lv)), 0
            -- (los de verdad, con el redondeo que tienen en la foto: un cuadro que cambia 0,01 s antes no es un fallo)
            for i, e in ipairs(es) do
                local w = was[i] or {}
                was[i], w[1], w[2], w[3] = w, e.x, e.y, e.deadTimer
                e.x, e.y, e.deadTimer = math.floor(e.x + 0.5), math.floor(e.y + 0.5), e.deadTimer and math.floor(e.deadTimer * 100 + 0.5) / 100
            end
            for i, e in ipairs(es) do
                if e.x > camX - 300 and e.x < camX + WINDOW_W + 300 then
                    local name = e.def.name
                    if e.alive or cs[i].alive then
                        seen[name] = (seen[name] or 0) + 1
                        TOL = e.def.boss and 6 or nil
                        local ref = drawAll(e, camX, camY, pa)
                        local mine = drawAll(cs[i], camX, camY, me)
                        local d = diff(ref, mine)
                        if d then                      -- (un paso antes o después en sus relojes: eso no es un fallo)
                            local clocks = { false }
                            for f, v in pairs(e) do if type(v) == 'number' and (f:match('T$') or f == 'deadTimer' or f == 'inv') then clocks[#clocks + 1] = f end end
                            for _, k in ipairs({ -DT, DT, -0.005, 0.005 }) do
                                for _, one in ipairs(clocks) do            -- (todos a la vez, o uno solo)
                                    local old = {}
                                    for _, f in ipairs(clocks) do if f and (not one or f == one) then old[f] = e[f] + k end end
                                    if d and not diff(Seen.with(e, old, drawAll, camX, camY, pa), mine) then d = nil end
                                end
                            end
                        end
                        if d then note(st, name, d, e.state) end
                    end
                end
            end
            for i, e in ipairs(es) do e.x, e.y, e.deadTimer = was[i][1], was[i][2], was[i][3] end
            Sim.bodies(lv, es); lv.bodiesGen = (lv.bodiesGen or 0) + 1
            for gx = 0, 8 do
                local x = camX + 20 + gx * 155
                local w1, w2 = lv.mud and Mud.wet(lv, x), cl.mud and Mud.wet(cl, x)
                if w1 ~= w2 then note(phys, 'seco', ('x=%d'):format(x)) end
                if lv.mud then
                    local y1, y2 = Mud.surfaceY(lv, x), Mud.surfaceY(cl, x)
                    if math.abs(y1 - y2) > 2 then note(phys, 'superficie', ('x=%d: %.0f contra %.0f'):format(x, y1, y2)) end
                end
                for gy = 0, 5 do
                    local y = 40 + gy * 120
                    local ax, ay = Push.at(lv, x, y, pa); local bx, by = Push.at(cl, x, y, me)
                    bx, by = near(Push, cl, x, y, me, ax, ay, bx, by, 20)
                    if math.abs(ax - bx) + math.abs(ay - by) > 20 then note(phys, 'viento', ('(%d,%d): %.0f,%.0f contra %.0f,%.0f'):format(x, y, ax, ay, bx, by)) end
                    ax, ay = Pull.at(lv, x, y, pa); bx, by = Pull.at(cl, x, y, me)
                    bx, by = near(Pull, cl, x, y, me, ax, ay, bx, by, 14)          -- (14 px/s: junto a una boca que se mueve, medio píxel de redondeo ya gira el tirón)
                    if math.abs(ax - bx) + math.abs(ay - by) > 14 then note(phys, 'tiron', ('(%d,%d): %.0f,%.0f contra %.0f,%.0f'):format(x, y, ax, ay, bx, by)) end
                end
            end
            for _, o in ipairs(lv.solidBodies or {}) do
                local bb = o:getOuterBounds()
                local x, y = bb.x + bb.w / 2, bb.y + bb.h / 2
                if (lv:bodyAt(x, y) ~= nil) ~= (cl:bodyAt(x, y) ~= nil) then note(phys, 'cuerpo', o.def and o.def.name or '?') end
            end
        end
    end
    local function list(w, tot)
        local ks, out = {}, {}
        for k in pairs(w) do ks[#ks + 1] = k end
        table.sort(ks)
        for _, k in ipairs(ks) do
            local ss = {}
            for s, c in pairs(w[k].states) do ss[#ss + 1] = s .. ' ' .. c end
            out[#out + 1] = ('\n        %s %d%s (%s): %s'):format(k, w[k].n, tot and ('/' .. (tot[k] or 0)) or '', table.concat(ss, ', '), w[k].first)
        end
        return #ks == 0 and 'igual' or table.concat(out)
    end
    local types = {}
    for k in pairs(seen) do types[#types + 1] = k end
    table.sort(types)
    if boss then
        local ss = {}
        for k in pairs(bf.states) do ss[#ss + 1] = k end
        table.sort(ss)
        check((boss.state == 'dead' or boss.state == 'fleeing') and boss.zone.state == 'cleared', id .. ' pelea', ('%d golpes; %s'):format(bf.hits, table.concat(ss, ' ')))
    end
    check(done, id .. ' meta', ('en %.0f s; tipos vistos: %s'):format(t, table.concat(types, ' ')))
    -- (algo que aparece o se va un paso antes: hasta dos veces por etapa no cuenta)
    for k, w in pairs(st) do if w.n <= math.max(2, (seen[k] or 0) / 200) then st[k] = nil end end
    check(next(st) == nil, id .. ' dibujo', list(st, seen))
    check(big <= 900, id .. ' foto', ('las entidades de una foto: %d bytes como mucho (límite 900: con 8 jugadores y lo demás, menos de 1200)'):format(big))
    check(next(phys) == nil, id .. ' fisica', list(phys))
end

-- ── CASE=visto ─────────────────────────────────────────────────────────────────────────────────────────────
local HARMLESS = { flapcharge = 1, mote = 1, apple = 1, cage = 1, crackwall = 1, exitgate = 1, mirage = 1 }
-- El tipo `name` del nivel `id`, solo (con lo que suelta). Lo que le hace al jugador en `secs`: { hurt = n, … }
local function sweep(id, name, unseen)
    math.randomseed(5); love.math.setRandomSeed(5)
    local lv = Level.new('assets/levels/' .. id .. '.json')
    local keep = { [name] = true }
    for _, pl in ipairs(lv.entities) do
        if pl.type == name then for _, k in ipairs(Types.get(name).summons and Types.get(name).summons(pl) or {}) do keep[k.type] = true end end
    end
    local list = {}
    for _, pl in ipairs(lv.entities) do if keep[pl.type] then list[#list + 1] = pl end end
    lv.entities = list
    local es = create(lv)
    BossZones.link(lv, es)
    local all = {}
    for i, e in ipairs(es) do e.netIdx = i; if e.wantsLevel then e.levelRef = lv end; if e.def.name == name then all[#all + 1] = e end end
    local got = {}
    local function did(k) got[k] = (got[k] or 0) + 1 end
    local pa = PlayerAdventure:new(all[1].x, all[1].y)
    pa.flight, pa.netId = true, 1
    pa.isInvulnerable = function() return false end
    pa.hurt = function() did('golpe'); return false end
    pa.die = function() did('muerte'); return false end
    pa.hazardHit = function() did('golpe'); return false end
    lv.players, lv.viewer = { pa }, pa
    if unseen then lv.rewind = function() return { alive = false } end end
    local flat = lv.mud and Mud.SURFACE and lv.heightPx - Mud.SURFACE
    for n = 1, 40 * 60 do
        clock = clock + DT
        local t = n * DT
        -- (10 s en cada una de las cuatro primeras: barriendo cerca y despacio, y luego más ancho; en las que cubren un área, dentro)
        local e = all[math.floor(t / 10) % math.min(4, #all) + 1]
        local cx = e.x0 and e.x1 and (e.x0 + e.x1) / 2 or e.x
        pa.x = cx + math.sin(t * 0.9) * (t % 10 < 6 and 1 or 5) * T
        pa.y = lv.heightPx / 2 + math.sin(t * 2.1) * (lv.heightPx / 2 - 20)
        pa.vx, pa.vy = 0, 0
        Sim.bodies(lv, es)
        Sim.stepEntities(lv, es, DT)
        for _, e in ipairs(Seen.having(lv, 'grab')) do if e.alive then e:grab(pa, lv) end end
        Interactions.run(pa, es, {}, unseen and function() return nil end or nil)
        for _, k in ipairs({ 'resin', 'gasBubble', 'iceBlock' }) do if pa[k] then did(k); if k == 'gasBubble' then pa.gasBubble:release() end; pa[k] = nil end end
        for _, k in ipairs({ 'snowLoad', 'heavyT', 'ctrlLock', 'resinT', 'gasT', 'iceSafeT' }) do
            if (tonumber(pa[k]) or 0) > 0 then if not k:match('^[rgi]') then did(k) end; pa[k] = nil end
        end
        for sys, S in pairs({ viento = Push, tiron = Pull }) do local a, b = S.at(lv, pa.x, pa.y, pa); if math.abs(a) + math.abs(b) > 1 then did(sys) end end
        if flat and math.abs(Mud.surfaceY(lv, pa.x) - flat) > 2 then did('mar') end
    end
    local out = {}
    for k, v in pairs(got) do out[#out + 1] = k .. ' ' .. v end
    table.sort(out)
    return table.concat(out, ', ')
end
-- Un JEFE y lo que lanza, con un jugador pegado a él toda la pelea: qué le pega → { ['tipo/parte'] = veces }. Las explosiones no
-- cuentan: son de ahora para todos (systems/Explosions, como en Aventura)
local function bossHits(id, unseen)
    math.randomseed(5); love.math.setRandomSeed(5)
    local lv = Level.new('assets/levels/' .. id .. '.json')
    local list = {}
    for _, pl in ipairs(lv.entities) do if pl.summonKey or Types.get(pl.type).boss then list[#list + 1] = pl end end
    lv.entities = list
    local es, boss = create(lv), nil
    for i, e in ipairs(es) do e.netIdx = i; if e.wantsLevel then e.levelRef = lv end; if e.def.boss then boss = e end end
    local ctl = BossZones.newController(lv, es)
    BossZones.link(lv, es)
    local got, bf = {}, { t = 0, hits = 0, states = {} }
    local z = lv.bossZones[1]
    local pa = PlayerAdventure:new((z.col + z.w / 2) * T, (z.row + z.h / 2) * T)
    pa.flight, pa.netId = true, 1
    pa.isInvulnerable = function() return false end
    local function did(src) if src and src.what ~= 'explosion' then local k = src.what .. '/' .. tostring(src.part); got[k] = (got[k] or 0) + 1 end; return true end
    pa.hurt = function(_, _, src) return did(src) end
    pa.hazardHit = function(_, src) return did(src) end
    pa.die = function() return false end
    lv.players, lv.viewer = { pa }, pa
    if unseen then lv.rewind = function() return { alive = false } end end
    for n = 1, 9 * FIGHT_T * 60 do
        clock = clock + DT
        if boss.zone and boss.zone.state == 'fight' then
            fight(boss, bf)
            local t, x, y = n * DT, boss.x, boss.y
            if math.floor(t / 6) % 3 == 2 then x, y = (z.col + z.w * (0.5 + 0.4 * math.sin(t))) * T, (z.row + z.h * (0.5 + 0.4 * math.sin(t * 1.7))) * T end   -- (a ratos por la arena: lo que lanza)
            pa.x, pa.y = x + math.sin(t * 2.3) * 130, y + math.sin(t * 3.1) * 90
        elseif boss.state == 'dead' then break end
        pa.vx, pa.vy, pa.ctrlLock, pa.gasBubble, pa.resin, pa.iceBlock = 0, 0, 0, nil, nil, nil
        Sim.bodies(lv, es)
        Sim.stepEntities(lv, es, DT)
        ctl:update(DT)
    end
    return got, bf
end
local function caseJefes()
    for z = 1, Zones.count() do
        local id = Zones.get(z).boss
        local a, b = bossHits(id), bossHits(id, true)
        local function text(w) local o = {}; for k, v in pairs(w) do o[#o + 1] = k .. ' ' .. v end; table.sort(o); return #o == 0 and 'nada' or table.concat(o, ', ') end
        check(next(a) ~= nil and next(b) == nil, 'visto ' .. id, ('viéndolo: %s; sin haberlo visto: %s'):format(text(a), text(b)))
    end
end
local function caseVisto()
    local where, names = {}, {}
    for z = 1, Zones.count() do for _, id in ipairs(Zones.get(z).stages) do if id:match('_%d$') then
        for _, pl in ipairs(Level.new('assets/levels/' .. id .. '.json').entities) do
            if not where[pl.type] and not HARMLESS[pl.type] and not pl.summonKey then where[pl.type] = id; names[#names + 1] = pl.type end
        end
    end end end
    table.sort(names)
    for _, name in ipairs(names) do
        local a, b = sweep(where[name], name), sweep(where[name], name, true)
        check(a ~= '' and b == '', 'visto ' .. name, ('viéndolo: %s; sin haberlo visto: %s'):format(a == '' and 'NADA' or a, b == '' and 'nada' or b))
    end
end
local function caseReglas()
    -- Seen.with: dentro, como estaba entonces; fuera, como está ahora, también lo que era nil a un lado o al otro; y una dentro de otra
    local a, b = { x = 10, state = 'now', nowOnly = 1, box = {} }, { x = 1 }
    local box = a.box
    local in1, in2, r = nil, nil, Seen.with(a, { x = 5, state = 'old', oldOnly = 2 }, function(e)
        return Seen.with(b, { x = 7 }, function(o) return e.x + o.x end)
    end)
    Seen.with(a, { x = 5, state = 'old', oldOnly = 2 }, function(e) in1, in2 = e.state, e.oldOnly end)
    check(r == 12 and in1 == 'old' and in2 == 2 and a.x == 10 and a.state == 'now' and a.nowOnly == 1 and a.oldOnly == nil and a.box == box and b.x == 1,
          'visto_estado', 'lo de entonces dentro, lo de ahora después')
    -- la reja: el primero la abre por dentro; el segundo, por fuera, la sigue teniendo cerrada (él y su ráfaga) hasta entrar
    local lv = Level.new('assets/levels/valle_pilares_2.json')
    local g
    for _, e in ipairs(create(lv)) do if e.def.name == 'exitgate' then g = g or e end end
    if not g then return check(false, 'reja', 'esa etapa no tiene') end
    local function who(x) local pa = PlayerAdventure:new(x, g.y); pa.flight = true; return pa end
    local one, two = who(g.x0 - T), who(g.x1 + T)
    lv.players, lv.solidBodies = { one, two }, { g }
    g:updateCustom(DT, lv)
    local function solid(pa) return lv:bodyAt(g.x, g.y, pa) ~= nil end
    local ok = g.state == 'open' and not solid(one) and solid(two) and not g:onSpecialHit(5, one) and g:onSpecialHit(5, two)
    two.x = g.x0 - T
    g:updateCustom(DT, lv)
    check(ok and not solid(two) and not g:onSpecialHit(5, two), 'reja', ('abierta para quien entró y cerrada para el otro=%s; al entrar él, también para él=%s'):format(tostring(ok), tostring(not solid(two))))
end

local function caseOtros()
    local Flags, OnlinePlayer = require 'src/network/PlayerFlags', require 'src/player/OnlinePlayer'
    local function shown(set)
        local pa = PlayerAdventure:new(400, 300)
        pa.flight = true
        set(pa)
        local rp = OnlinePlayer:new({ id = 2, idx = 2, name = 'x', color = { 1, 1, 1 }, x = 400, y = 300 })
        rp:applyData(Flags.read(Flags.pack({}, pa), { x = 400, y = 300, facing = 1, frame = 1 }))
        return rp, record(function() rp:_renderBody(0, 0) end)
    end
    local _, plain = shown(function() end)
    local function extra(calls)              -- las imágenes de más que con él normal, con su escala en x
        local n, sx = 0
        for _, c in ipairs(calls) do if c[1] == 'draw' then n = n + 1; sx = c[#c >= 8 and 7 or 6] end end
        for _, c in ipairs(plain) do if c[1] == 'draw' then n = n - 1 end end
        return n, sx
    end
    local ice, c1 = shown(function(pa) pa.iceBlock = 0 end)
    local snow, c2 = shown(function(pa) pa.snowLoad = 2 end)
    local right, c3 = shown(function(pa) pa.resin = { props = { side = 'right' } } end)
    local left, c4 = shown(function(pa) pa.resin = { props = { side = 'left' } } end)
    local dead = shown(function(pa) pa.iceBlock, pa.snowLoad, pa.dying = 0, 2, true end)
    check(ice.iced and #c1 > #plain, 'otros hielo', 'el bloque de hielo de quien vuela')
    check(snow.snowed and extra(c2) == 1, 'otros nieve', 'la nieve encima')
    local n3, s3 = extra(c3); local n4, s4 = extra(c4)
    check(right.stuck == 1 and left.stuck == -1 and n3 == 1 and n4 == 1, 'otros resina', ('las hebras, a su lado (%s / %s)'):format(tostring(right.stuck), tostring(left.stuck)))
    if os.getenv('SHOT') then                -- (<save>/otros.png: normal, hielo, nieve, resina a la derecha y a la izquierda)
        local c = love.graphics.newCanvas(900, 220)
        love.graphics.setCanvas(c); love.graphics.clear(0.55, 0.65, 0.75)
        for i, rp in ipairs({ (shown(function() end)), ice, snow, right, left }) do rp:_renderBody(400 - 170 * i + 70, 190) end
        love.graphics.setCanvas()
        c:newImageData():encode('png', 'otros.png')
        print('captura en ' .. love.filesystem.getSaveDirectory())
    end
    check(dead.dying and not dead.iced and not dead.snowed, 'otros muriendo', 'nada de eso')
end

function love.load()
    if os.getenv('CASE') then
        local ok, err = xpcall(({ visto = caseVisto, jefes = caseJefes, otros = caseOtros, reglas = caseReglas })[os.getenv('CASE')], debug.traceback)
        if not ok then log = nil; check(false, 'error', tostring(err)) end
        print(fails == 0 and 'TODO OK' or ('FALLOS: ' .. fails))
        return love.event.quit(fails == 0 and 0 or 1)
    end
    local ids, zone, boss = {}, tonumber(os.getenv('ZONE')), os.getenv('BOSS')
    for z = 1, Zones.count() do
        if not zone or zone == z then for _, id in ipairs(Zones.get(z).stages) do
            if not boss and (id == os.getenv('STAGE') or (not os.getenv('STAGE') and id:match('_%d$'))) then ids[#ids + 1] = id end
        end
        if boss or Zones.get(z).boss == os.getenv('STAGE') then ids[#ids + 1] = Zones.get(z).boss end end
    end
    if #ids == 0 then check(false, 'etapas', 'ninguna') end
    for _, id in ipairs(ids) do
        local ok, err = xpcall(function() fly(id) end, debug.traceback)
        if not ok then log = nil; check(false, id, tostring(err)) end
    end
    print(fails == 0 and 'TODO OK' or ('FALLOS: ' .. fails))
    love.event.quit(fails == 0 and 0 or 1)
end
