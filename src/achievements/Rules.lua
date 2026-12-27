-- src/achievements/Rules.lua
-- LAS HAZAÑAS: de los HECHOS que cuenta la simulación (src/core/Facts.lua) a los logros (docs/gameplay/achievements.md).
-- Unas por nivel jugado: AdventureState las hace al entrar en uno que cuenta (`args.counts`) y las tira al salir, así que lo
-- que se recuerda aquí ("sin morir", "la misma explosión") es de ese intento.
--   local r = Rules.new(pa, out)      `out` = { deed(id), count(clave, n), mark(grupo, valor) }: Achievements.out(modo)
--   r:fact(name, by, data)            solo los de SU jugador (los del rival del bonus o los de nadie, no); `gummy_lost` y
--                                     `stolen` no son de nadie y cuentan (esos niveles son de un jugador)
--   r:step(dt, level)                 cada paso jugado: ni en pausa ni en una escena
--   Rules.toGoal(level, pa)           casillas hasta la meta más cercana (nil si no hay a menos de NEAR_GOAL)
local Rules = {}
Rules.__index = Rules

-- vencido de esta manera → su logro
local BY_CAUSE = { thunder = 'caja_trueno', beetle = 'escarabajo_lanzado', plant = 'planta_come',
                   lava = 'a_la_lava', spikes = 'a_los_pinchos', block = 'sin_suelo' }
-- las que son una explosión, y pisar (también lo congelado, que se hace añicos)
local BLAST = { blast = true, thunder = true }
local STOMP = { stomp = true, pound = true, shatter = true }
-- dos con el mismo golpe (el `group` del hecho): qué clase de golpe → su logro
local PAIR = { blast = 'bomba_doble', roll = 'rodillo_strike' }

Rules.TRAMPS = 10                           -- (`boing`: rebotes en trampolines sin tocar el suelo)
Rules.STILL, Rules.COMPANY, Rules.COMPANY_D = 120, 5, 4.5       -- (`quieto`: s sin tocar nada · `claudio`: s a esas casillas de él; está a 4 del suelo y no se puede subir)
Rules.CHECKPOINT, Rules.NEAR_GOAL = 3, 5    -- (morir: s después de tocar un punto de control · a menos casillas de la meta)
Rules.LAST_BREATH, Rules.DUEL, Rules.CHARGE = 1, 0.95, 5        -- (s de aire que quedaban · precisión del duelo · cargas)
Rules.CHAIN, Rules.CROWD = 4, 4             -- (`racha`: pisotones sin tocar el suelo · `traca`: enemigos a la vista en la meta)
-- las clases de cada familia (las de una pose, con la suya; los Crabby trampolín y los jefes no son de ninguna)
local GUMMIES = { 'gummy', 'gummy_cave', 'gummy_fortress', 'gummy_ice', 'gummy_jungle', 'gummy_magma', 'gummy_star' }
local CRABBIES = { 'crabby', 'crabby_cave', 'crabby_fortress', 'crabby_ice', 'crabby_jungle', 'crabby_lava', 'crabby_river', 'crabby_star' }
local FAMILY = {}
for _, t in ipairs(GUMMIES) do FAMILY[t] = { 'gummies', t } end
for _, t in ipairs(CRABBIES) do FAMILY[t] = { 'crabbies', t } end
FAMILY.crabby_ice_icicle, FAMILY.crabby_ice_snow = FAMILY.crabby_ice, FAMILY.crabby_ice
Rules.GUMMIES, Rules.CRABBIES = GUMMIES, CRABBIES

function Rules.new(pa, out)
    return setmetatable({ pa = pa, out = out, deaths = 0, tramps = 0, still = 0, near = 0, groups = setmetatable({}, { __mode = 'k' }) }, Rules)
end

local ON = {}

function ON.kill(self, d)
    local out, cause = self.out, d.cause
    out.count('kills', 1)
    if STOMP[cause] then out.count('stomps', 1) end
    local fam = FAMILY[d.type]
    if fam then out.mark(fam[1], fam[2]) end
    if BLAST[cause] then out.deed('bomba') end
    if BY_CAUSE[cause] then out.deed(BY_CAUSE[cause]) end
    local pair = PAIR[BLAST[cause] and 'blast' or cause]
    if pair and d.group then
        self.groups[d.group] = (self.groups[d.group] or 0) + 1
        if self.groups[d.group] >= 2 then out.deed(pair) end
    end
end
function ON.chain(self, d) if d.n >= Rules.CHAIN then self.out.deed('racha') end end
function ON.celebrate(self, d) if d.n >= Rules.CROWD then self.out.deed('traca') end end
function ON.plant_bomb(self) self.out.deed('planta_bomba') end
function ON.plant_escape(self) self.out.deed('planta_escape') end
-- («sin morir en el camino»: desde que se lleva la bandera)
function ON.stolen(self) self.deaths = 0 end
function ON.thief(self) if self.deaths == 0 then self.out.deed('ladron') end end
-- (darle basta: hay quien aguanta la bola)
function ON.snowball(self) self.out.deed('bola_nieve') end
function ON.died(self, d)
    local out = self.out
    self.deaths, self.tramps, self.still, self.near = self.deaths + 1, 0, 0, 0
    out.count('deaths', 1)
    if d.kind and d.kind ~= 'hit' then out.mark('causes', d.kind) end                    -- ('hit': no se sabe de qué)
    if d.sinceCheckpoint and d.sinceCheckpoint < Rules.CHECKPOINT then out.deed('checkpoint') end
    if d.toGoal and d.toGoal < Rules.NEAR_GOAL then out.deed('tan_cerca') end
    if d.author == self.pa then out.deed('fuego_amigo') end
end
function ON.ceiling(self) self.out.deed('techo') end
function ON.penguin(self) self.out.deed('pinguino') end
function ON.toll_helmet(self) self.out.deed('sombrero') end
function ON.gasp(self, d) if d.left < Rules.LAST_BREATH then self.out.deed('aire') end end
function ON.gummy_lost(self) self.out.count('gummies_lost', 1) end
function ON.tramp(self)
    if self.sprung then return end                       -- (los choques se miran dos veces por paso: es el mismo rebote)
    self.sprung = true
    self.tramps = self.tramps + 1
    if self.tramps >= Rules.TRAMPS then self.out.deed('boing') end
end
function ON.duel(self, d) if d.won and d.acc >= Rules.DUEL then self.out.deed('duelo_ritmo') end end
function ON.special(self, d) if d.power >= Rules.CHARGE then self.out.deed('carga_plena') end end
function ON.racket(self) self.out.deed('raqueta') end
function ON.powerup(self, d) self.out.mark('powerups', d.id) end

local NOBODYS = { gummy_lost = true, stolen = true }
function Rules:fact(name, by, data)
    if (by ~= self.pa and not NOBODYS[name]) or not ON[name] then return end
    ON[name](self, data or {})
end

-- ¿No toca nada? (los botones del nivel: teclas, mando y dedo)
local function idle()
    for _, a in ipairs(require('src/core/Bindings').LEVEL) do if Input.down(a) then return false end end
    return true
end
local function company(self, level)
    if self.claudio == nil then
        self.claudio = false
        for _, e in ipairs(level.entities or {}) do if e.type == 'claudio' then self.claudio = true end end
    end
    if not self.claudio then return false end
    for _, e in ipairs(level.liveEntities or {}) do
        if e.typeName == 'claudio' and e.alive and (e.x - self.pa.x) ^ 2 + (e.y - self.pa.y) ^ 2 <= (Rules.COMPANY_D * TILE_PX) ^ 2 then return true end
    end
    return false
end

function Rules:step(dt, level)
    self.sprung = false
    if self.pa.onGround then self.tramps = 0 end
    self.still = idle() and self.still + dt or 0
    if self.still >= Rules.STILL then self.out.deed('quieto') end
    self.near = company(self, level) and self.near + dt or 0
    if self.near >= Rules.COMPANY then self.out.deed('claudio') end
end
-- (abrir la pausa es tocar algo)
function Rules:paused() self.still = 0 end

function Rules.toGoal(level, pa)
    local c0, r0, n, best = math.floor(pa.x / TILE_PX) + 1, math.floor(pa.y / TILE_PX) + 1, Rules.NEAR_GOAL + 1, nil
    for r = math.max(1, r0 - n), math.min(level.tileH, r0 + n) do
        for c = math.max(1, c0 - n), math.min(level.tileW, c0 + n) do
            if level:getDef(c, r).trigger == 'finish' then
                local d = math.sqrt(((c - 0.5) * TILE_PX - pa.x) ^ 2 + ((r - 0.5) * TILE_PX - pa.y) ^ 2) / TILE_PX
                if not best or d < best then best = d end
            end
        end
    end
    return best
end

return Rules
