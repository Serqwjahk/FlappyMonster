-- src/core/BossRecorder.lua — la GRABACIÓN de la prueba de equilibrio de jefes (herramienta de desarrollo:
-- `love . --bosstest`, src/story/BossTest.lua; docs/testing/boss-balance-test.md).
--
-- Un archivo por intento (un jefe en una dificultad): JSON por líneas, cada línea un objeto con `ev` (qué es) y `t`
-- (s de JUEGO: solo cuenta el tiempo en que la simulación avanza — la pausa, la tarjeta, el hit-stop y la espera
-- para reaparecer no graban nada —). Al acabar el intento se comprime (.jsonl.gz) y se escribe su resumen.
--
--   meta      la cabecera: nivel, dificultad, versión, modificadores de la dificultad, vidas, PS del jugador
--   p         el jugador, a SAMPLE_HZ: posición, velocidad, suelo, vida, vidas, invulnerable, ground pound, mando…
--   b         cada jefe, a SAMPLE_HZ: estado, s en el estado, vida, invulnerable, fase, enfadado, ataca, abierto…
--   z         cada zona de jefe, a SAMPLE_HZ: estado, fase, jugadores dentro
--   m         lo demás vivo dentro de la zona (súbditos, proyectiles, trampas, ayudas), a MINION_HZ
--   full      volcado de TODOS los campos simples (números, textos, booleanos) del jugador, los jefes y el director
--             de ayudas, a FULL_HZ (lo que no se sabía que haría falta)
--   in        cada vez que cambia un botón del juego (pulsado / soltado), en su fotograma
--   ev = estado de un jefe o súbdito que cambia (st), aparece (spawn), desaparece (gone); golpe AL jefe (bhit, con
--        su tipo — stomp / pound / special… —, la vida antes y después, y si lo paró la invulnerabilidad); golpe AL
--        jugador (phit / pdie: qué y qué parte, el estado de cada jefe en ese momento, vida antes / después, si lo paró
--        la invulnerabilidad); cura, vida ganada, muerte, reaparecer; el director de ayudas (need: qué cree que hace
--        falta; drop: qué tira y dónde); zona (zone: intro / fight / cleared); pausa; fin del intento (end)
local BossRecorder = {}
BossRecorder.__index = BossRecorder

BossRecorder.SAMPLE_HZ = 30
BossRecorder.MINION_HZ = 15
BossRecorder.FULL_HZ   = 5
BossRecorder.ZONE_PAD  = 3          -- casillas alrededor de la zona en las que lo vivo también se graba
BossRecorder.FLUSH_T   = 1          -- s entre escrituras al disco

-- Los botones del juego que se graban (los de jugar, no los de los menús)
BossRecorder.ACTIONS = { 'move_left', 'move_right', 'jump', 'crouch', 'grab', 'run', 'special', 'light' }

BossRecorder.current = nil          -- la grabación en marcha (la que reciben los ganchos)

-- ── JSON compacto (registros planos: números redondeados, NaN / inf → null) ──
local function num(v)
    if v ~= v or v == math.huge or v == -math.huge then return 'null' end
    if v == math.floor(v) and math.abs(v) < 1e15 then return string.format('%d', v) end
    return (string.format('%.3f', v):gsub('0+$', ''):gsub('%.$', ''))
end
local function str(s)
    return '"' .. s:gsub('[%c"\\]', function(c)
        if c == '"' then return '\\"' elseif c == '\\' then return '\\\\' end
        return string.format('\\u%04x', c:byte())
    end) .. '"'
end
local enc
enc = function(v, depth)
    local tv = type(v)
    if tv == 'number' then return num(v)
    elseif tv == 'string' then return str(v)
    elseif tv == 'boolean' then return v and 'true' or 'false'
    elseif tv == 'table' and (depth or 0) < 8 then
        if #v > 0 or next(v) == nil then
            if next(v) == nil then return '{}' end
            local out = {}
            for i = 1, #v do out[i] = enc(v[i], (depth or 0) + 1) end
            return '[' .. table.concat(out, ',') .. ']'
        end
        local keys = {}
        for k in pairs(v) do if type(k) == 'string' then keys[#keys + 1] = k end end
        table.sort(keys)
        local out = {}
        for _, k in ipairs(keys) do out[#out + 1] = str(k) .. ':' .. enc(v[k], (depth or 0) + 1) end
        return '{' .. table.concat(out, ',') .. '}'
    end
    return 'null'
end
BossRecorder.encode = enc

-- Todos los campos SIMPLES de un objeto (los que no son tablas ni funciones); `_` delante = privados, también
local function scalars(o)
    local out = {}
    for k, v in pairs(o) do
        local tv = type(v)
        if type(k) == 'string' and (tv == 'number' or tv == 'boolean' or tv == 'string') then out[k] = v end
    end
    return out
end
BossRecorder.scalars = scalars

local function r2(v) return v and math.floor(v * 100 + 0.5) / 100 or nil end

-- ── Crear / enganchar / soltar ───────────────────────────────────────────────
-- path: archivo (sin extensión) en la carpeta de guardado; meta: la cabecera
function BossRecorder.new(path, meta)
    local self = setmetatable({ path = path, file = path .. '.jsonl', t = 0, lines = {}, flushT = 0,
                                acc = { p = 0, m = 0, full = 0 }, ids = setmetatable({}, { __mode = 'k' }), nextId = 1,
                                last = setmetatable({}, { __mode = 'k' }), inputs = {}, needs = setmetatable({}, { __mode = 'k' }),
                                zoneSt = {}, tries = 0, stats = { bossHits = 0, bossDmg = 0, playerHits = 0, playerDmg = 0,
                                deaths = 0, food = 0, lives = 0, drops = {} } }, BossRecorder)
    love.filesystem.write(self.file, '')
    self:emit('meta', meta)
    return self
end

-- Un número fijo para cada entidad mientras dura el intento
function BossRecorder:id(e)
    local i = self.ids[e]
    if not i then i = self.nextId; self.ids[e] = i; self.nextId = i + 1 end
    return i
end

function BossRecorder:emit(ev, fields)
    local rec = fields or {}
    rec.ev, rec.t = ev, r2(self.t)
    local ok, line = pcall(enc, rec)
    if ok then self.lines[#self.lines + 1] = line end
end

function BossRecorder:flush()
    if self.done then self.lines = {}; return end        -- (cerrado: el exit del estado llega después del final)
    if #self.lines == 0 then return end
    love.filesystem.append(self.file, table.concat(self.lines, '\n') .. '\n')
    self.lines = {}
end

-- AdventureState:enter (cada intento y cada "reintentar" desde la pausa: el mismo archivo)
function BossRecorder:attach(st)
    self.st, self.tries = st, self.tries + 1
    BossRecorder.current = self
    local pa, lvl = st.player, st.level
    self:emit('attach', { try = self.tries, hp = pa.hp, hpMax = pa.hpMax, lives = pa.lives, x = pa.x, y = pa.y,
                          levelW = lvl.tileW, levelH = lvl.tileH, tile = TILE_PX,
                          zones = self:zonesInfo(lvl) })
    self:flush()
end

function BossRecorder:zonesInfo(lvl)
    local out = {}
    for i, z in ipairs(lvl.bossZones or {}) do
        out[#out + 1] = { i = i, id = z.id, col = z.col, row = z.row, w = z.w, h = z.h, music = z.music }
    end
    return out
end

function BossRecorder:detach(st, why)
    if self.st ~= st then return end
    self:emit('detach', { try = self.tries, why = why })
    self:flush()
    self.st = nil
    if BossRecorder.current == self then BossRecorder.current = nil end
end

function BossRecorder:pause(on) if self.st then self:emit(on and 'pause' or 'resume', {}) end end

-- ── El paso (después de Sim.step, solo cuando la simulación avanza) ──────────
local function inZone(z, x, y, pad)
    local T = TILE_PX
    return x >= (z.col - 1 - pad) * T and x <= (z.col - 1 + z.w + pad) * T
       and y >= (z.row - 1 - pad) * T and y <= (z.row - 1 + z.h + pad) * T
end

local function bossOf(e) return e.def and e.def.boss ~= nil end

function BossRecorder:bossCore(e)
    local o = { id = self:id(e), type = e.def and e.def.name, st = e.state, st_t = r2(e.deadTimer), hp = e.hp, hpMax = e.hpMax,
                inv = r2(e.inv), x = r2(e.x), y = r2(e.y), vx = r2(e.vx), vy = r2(e.vy), alive = e.alive }
    local function try(name, fn) local ok, v = pcall(fn); if ok then o[name] = v end end
    try('phase', function() return e:bossPhase() end)
    try('fury', function() return e.furyActive and e:furyActive() or false end)
    try('atk', function() return e.isAttacking and e:isAttacking() or false end)
    try('open', function() return e.isOpening and e:isOpening() or false end)
    try('stun', function() return e:isStunned() end)
    try('active', function() return e:isActive() end)
    try('vuln', function() return e:isVulnerable() end)
    if e.ghost then o.ghost = true end
    if e.offstage then o.off = true end
    return o
end

function BossRecorder:playerCore(pa)
    return { x = r2(pa.x), y = r2(pa.y), vx = r2(pa.vx), vy = r2(pa.vy), g = pa.onGround and 1 or 0, hp = pa.hp, hpMax = pa.hpMax,
             lives = pa.lives, inv = r2(pa.invT), gp = pa.gpPhase, face = pa.facing, crouch = pa.crouching and 1 or nil,
             water = pa.inWater and 1 or nil, stun = (pa.stunT or 0) > 0 and r2(pa.stunT) or nil,
             lock = (pa.ctrlLockT or 0) > 0 and r2(pa.ctrlLockT) or nil, dying = pa.dying and 1 or nil,
             jumps = pa.jumpsLeft, charge = pa.charge, carry = pa.carrying and 1 or nil, shield = pa.shield and 1 or nil }
end

function BossRecorder:step(dt, st)
    if self.st ~= st or self.done then return end
    self.t = self.t + dt
    local pa, lvl = st.player, st.level
    local H = BossRecorder

    -- el mando: cada cambio, en su fotograma
    for _, a in ipairs(H.ACTIONS) do
        local d = Input.down(a) and true or false
        if d ~= (self.inputs[a] or false) then
            self.inputs[a] = d
            self:emit('in', { a = a, d = d and 1 or 0, x = r2(pa.x), y = r2(pa.y) })
        end
    end

    -- las zonas: cada cambio de estado
    for i, z in ipairs(lvl.bossZones or {}) do
        if z.state ~= self.zoneSt[i] then
            self.zoneSt[i] = z.state
            self:emit('zone', { z = i, st = z.state, phase = z.phase })
        end
    end

    -- el jugador: cura, vida ganada, muerte, reaparecer (sus golpes llegan por los ganchos)
    local L = self.last[pa] or {}
    if L.hp and pa.hp > L.hp and not pa.dying and L.dying == pa.dying then
        self:emit('heal', { from = L.hp, to = pa.hp, x = r2(pa.x), y = r2(pa.y) })
        self.stats.food = self.stats.food + 1
    end
    if L.lives and pa.lives > L.lives then
        self:emit('life', { from = L.lives, to = pa.lives, x = r2(pa.x), y = r2(pa.y) })
        self.stats.lives = self.stats.lives + 1
    end
    if pa.dying and not L.dying then
        local src = pa.lastHit or {}
        self:emit('death', { what = src.what, part = src.part, flags = pa.deathFlags, x = r2(pa.x), y = r2(pa.y),
                             lives = pa.lives, bosses = self:bossStates(lvl) })
        self.stats.deaths = self.stats.deaths + 1
    end
    if not pa.dying and L.dying then self:emit('respawn', { x = r2(pa.x), y = r2(pa.y), lives = pa.lives, hp = pa.hp }) end
    self.last[pa] = { hp = pa.hp, lives = pa.lives, dying = pa.dying }

    -- jefes y lo vivo en la zona: estados, apariciones, desapariciones (cada fotograma)
    local seen = {}
    local zones = lvl.bossZones or {}
    for _, e in ipairs(lvl.liveEntities or st.enemies or {}) do
        local isBoss = bossOf(e)
        local track = isBoss
        if not track and e.alive and e.state ~= 'reserve' and e.state ~= 'buried' and e.def
           and e.def.category ~= 'Directores' then
            if e.summonOf then track = true
            else
                for _, z in ipairs(zones) do if inZone(z, e.x or 0, e.y or 0, H.ZONE_PAD) then track = true; break end end
            end
        end
        if track then
            seen[e] = true
            local id = self:id(e)
            local prev = self.last[e]
            local now = { st = e.state, alive = e.alive }
            if not prev then
                self:emit('spawn', { id = id, type = e.def and e.def.name, cat = e.def and e.def.category, boss = isBoss or nil,
                                     of = e.summonOf, st = e.state, x = r2(e.x), y = r2(e.y), hp = e.hp })
            elseif prev.st ~= now.st or prev.alive ~= now.alive then
                self:emit('st', { id = id, type = e.def and e.def.name, from = prev.st, to = now.st, after = r2(prev.stT),
                                  alive = e.alive, hp = e.hp, x = r2(e.x), y = r2(e.y),
                                  px = r2(pa.x), py = r2(pa.y), dist = r2(math.sqrt(((e.x or 0) - pa.x) ^ 2 + ((e.y or 0) - pa.y) ^ 2) / TILE_PX) })
            end
            now.stT = e.deadTimer
            self.last[e] = now
        end
    end
    for e, prev in pairs(self.last) do
        if e ~= pa and prev.st ~= nil and not seen[e] and not prev.gone then
            prev.gone = true
            self:emit('gone', { id = self:id(e), type = e.def and e.def.name, st = e.state, alive = e.alive })
        end
    end
    for e, prev in pairs(self.last) do if prev.gone and seen[e] then prev.gone = nil end end

    -- muestras
    local acc = self.acc
    acc.p, acc.m, acc.full = acc.p + dt, acc.m + dt, acc.full + dt
    if acc.p >= 1 / H.SAMPLE_HZ then
        acc.p = acc.p % (1 / H.SAMPLE_HZ)
        self:emit('p', self:playerCore(pa))
        for _, e in ipairs(lvl.liveEntities or st.enemies or {}) do
            if bossOf(e) and seen[e] then self:emit('b', self:bossCore(e)) end
        end
        for i, z in ipairs(zones) do
            local inside = 0
            for _, p in ipairs(lvl.players or {}) do if inZone(z, p.x, p.y, 0) then inside = inside + 1 end end
            self:emit('z', { z = i, st = z.state, phase = z.phase, in_ = inside })
        end
    end
    if acc.m >= 1 / H.MINION_HZ then
        acc.m = acc.m % (1 / H.MINION_HZ)
        for e in pairs(seen) do
            if not bossOf(e) then
                self:emit('m', { id = self:id(e), type = e.def and e.def.name, st = e.state, st_t = r2(e.deadTimer),
                                 x = r2(e.x), y = r2(e.y), vx = r2(e.vx), vy = r2(e.vy), hp = e.hp, alive = e.alive,
                                 of = e.summonOf, d = type(e.d) == 'number' and r2(e.d) or nil })   -- (d: el desnivel de una Balanza)
            end
        end
    end
    if acc.full >= 1 / H.FULL_HZ then
        acc.full = acc.full % (1 / H.FULL_HZ)
        self:emit('full', { who = 'player', f = scalars(pa) })
        for e in pairs(seen) do
            if bossOf(e) then self:emit('full', { who = 'boss', id = self:id(e), type = e.def.name, f = scalars(e) }) end
        end
        for _, e in ipairs(lvl.liveEntities or {}) do
            if e.def and e.def.name == 'bossdrops' then
                self:emit('full', { who = 'drops', f = scalars(e), cool = e.cool })
            end
        end
    end

    self.flushT = self.flushT + dt
    if self.flushT >= H.FLUSH_T then self.flushT = 0; self:flush() end
end

-- El estado de cada jefe AHORA (para saber qué ataque pegó)
function BossRecorder:bossStates(lvl)
    local out = {}
    for _, e in ipairs((lvl and lvl.liveEntities) or {}) do
        if bossOf(e) and e.alive then
            out[#out + 1] = { id = self:id(e), type = e.def.name, st = e.state, st_t = r2(e.deadTimer), hp = e.hp,
                              x = r2(e.x), y = r2(e.y) }
        end
    end
    return out
end

-- ── Fin del intento: el resumen, y el archivo comprimido ─────────────────────
function BossRecorder:finish(outcome, extra)
    if self.done then return self.summary end
    local s = self.stats
    self.summary = { outcome = outcome, gameT = r2(self.t), tries = self.tries, bossHits = s.bossHits, bossDmg = s.bossDmg,
                     playerHits = s.playerHits, playerDmg = s.playerDmg, deaths = s.deaths, food = s.food, lives = s.lives,
                     drops = s.drops, result = extra }
    self:emit('end', self.summary)
    self:flush()
    self.done = true
    if BossRecorder.current == self then BossRecorder.current = nil end
    local raw = love.filesystem.read(self.file)
    if raw then
        local ok, gz = pcall(love.data.compress, 'string', 'gzip', raw, 9)
        if ok and gz then
            love.filesystem.write(self.path .. '.jsonl.gz', gz)
            love.filesystem.remove(self.file)
        end
    end
    return self.summary
end

-- ── Los GANCHOS (una vez por arranque): golpes al jefe y al jugador, el director de ayudas ──
local hooked = false
function BossRecorder.installHooks()
    if hooked then return end
    hooked = true
    local Boss = require 'src/world/entities/base/Boss'
    local PA   = require 'src/player/PlayerAdventure'
    local Drops = require('src/world/entities/types/directors/bossdrops').class

    -- golpe AL jefe (también los que para su invulnerabilidad)
    local damage0 = Boss.damage
    Boss.damage = function(self, n, kind, ...)
        local R = BossRecorder.current
        if not R or not R.st then return damage0(self, n, kind, ...) end
        local hp0, st0, stT0, inv0 = self.hp, self.state, self.deadTimer, self.inv
        local vuln = self:isVulnerable()
        local open = self.isOpening and self:isOpening() or false   -- (ANTES del golpe: después ya salió de su ocasión)
        local ok = damage0(self, n, kind, ...)
        local pa = R.st.player
        R:emit('bhit', { id = R:id(self), type = self.def and self.def.name, n = n or 1, kind = kind, ok = ok and 1 or 0,
                         hp0 = hp0, hp1 = self.hp, hpMax = self.hpMax, st = st0, st_t = r2(stT0), inv0 = r2(inv0),
                         vuln = vuln and 1 or 0, open = open and 1 or 0,
                         st_after = self.state, inv1 = r2(self.inv), x = r2(self.x), y = r2(self.y),
                         px = r2(pa.x), py = r2(pa.y), pgp = pa.gpPhase })
        if ok then
            R.stats.bossHits = R.stats.bossHits + 1
            R.stats.bossDmg = R.stats.bossDmg + math.max(0, (hp0 or 0) - (self.hp or 0))
        end
        return ok
    end

    -- golpe AL jugador (hurt: entidades y jefes; die: peligros que matan, ahogarse; hazardHit: pinchos y lava)
    -- (hazardHit llama a hurt o a die, y hurt a die al matar: solo el de FUERA cuenta en el resumen; los de dentro
    --  se graban igual, con `nested`)
    local depth = 0
    local function hitHook(name, orig)
        return function(self, a, b, c, ...)
            local R = BossRecorder.current
            if not R or not R.st or self ~= R.st.player then return orig(self, a, b, c, ...) end
            local hp0, lives0, inv0, dying0 = self.hp, self.lives, self:isInvulnerable(), self.dying
            local shield0, helmet0 = self.shield, self.helmet
            depth = depth + 1
            local okc, r = pcall(orig, self, a, b, c, ...)
            depth = depth - 1
            if not okc then error(r, 0) end
            local nested = depth > 0
            local src = (name == 'hurt' and b) or (name == 'die' and c) or (name == 'hazardHit' and a) or {}
            if type(src) ~= 'table' then src = {} end
            local took = (self.hp ~= hp0) or (self.dying and not dying0)
            R:emit(name == 'hurt' and 'phit' or name == 'die' and 'pdie' or 'phazard', {
                n = name == 'hurt' and (a or 1) or nil, what = src.what, part = src.part, hp0 = hp0, hp1 = self.hp,
                lives = lives0, inv = inv0 and 1 or 0, took = took and 1 or 0, killed = (self.dying and not dying0) and 1 or 0,
                shield = (shield0 and not self.shield) and 1 or nil, helmet = (helmet0 and not self.helmet) and 1 or nil,
                drown = name == 'die' and a == true and 1 or nil, nested = nested and 1 or nil,
                x = r2(self.x), y = r2(self.y), vx = r2(self.vx), vy = r2(self.vy), g = self.onGround and 1 or 0, gp = self.gpPhase,
                bosses = R:bossStates(R.st.level) })
            if took and not dying0 and not nested then
                R.stats.playerHits = R.stats.playerHits + 1
                R.stats.playerDmg = R.stats.playerDmg + math.max(0, (hp0 or 0) - (self.dying and 0 or self.hp or 0))
            end
            return r
        end
    end
    PA.hurt = hitHook('hurt', PA.hurt)
    PA.die = hitHook('die', PA.die)
    PA.hazardHit = hitHook('hazardHit', PA.hazardHit)

    -- rebote en un jefe que no se puede dañar
    local bounce0 = PA.bounce
    PA.bounce = function(self, vy, dirX, soft, ...)
        local R = BossRecorder.current
        if R and R.st and self == R.st.player then
            R:emit('pbounce', { vy = r2(vy), dir = dirX, soft = soft and 1 or nil, x = r2(self.x), y = r2(self.y),
                                bosses = R:bossStates(R.st.level) })
        end
        return bounce0(self, vy, dirX, soft, ...)
    end

    -- el director de ayudas: lo que cree que hace falta (al cambiar) y lo que tira
    local need0 = Drops.needOf
    Drops.needOf = function(self, level, pa, ...)
        local need, last = need0(self, level, pa, ...)
        local R = BossRecorder.current
        if R and R.st and (R.needs[pa] or 'none') ~= (need or 'none') then
            R.needs[pa] = need or 'none'
            R:emit('need', { need = need or 'none', hp = pa.hp, lives = pa.lives, cool_food = r2(self.cool.food),
                             cool_lives = r2(self.cool.lives), hits = #(self.hits[pa] or {}), bossHitT = r2(self.t - self.bossHitT) })
        end
        return need, last
    end
    local drop0 = Drops.drop
    Drops.drop = function(self, level, z, kind, pa, ...)
        local ok = drop0(self, level, z, kind, pa, ...)
        local R = BossRecorder.current
        if R and R.st then
            R:emit('drop', { kind = kind, ok = ok and 1 or 0, hp = pa and pa.hp, lives = pa and pa.lives,
                             px = pa and r2(pa.x), every = Drops.every(level, kind), bosses = R:bossStates(level) })
            if ok then R.stats.drops[kind] = (R.stats.drops[kind] or 0) + 1 end
        end
        return ok
    end
end

return BossRecorder
