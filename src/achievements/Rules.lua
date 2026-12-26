-- src/achievements/Rules.lua
-- LAS HAZAÑAS: de los HECHOS que cuenta la simulación (src/core/Facts.lua) a los logros (docs/gameplay/achievements.md).
-- Unas por nivel jugado: AdventureState las hace al entrar en uno que cuenta (`args.counts`) y las tira al salir, así que lo
-- que se recuerda aquí ("sin morir", "la misma explosión") es de ese intento.
--   local r = Rules.new(pa, out)      `out` = { deed(id), count(clave, n), mark(grupo, valor) }: Achievements.out(modo)
--   r:fact(name, by, data)            solo los de SU jugador (los del rival del bonus o los de nadie, no)
local Rules = {}
Rules.__index = Rules

-- vencido de esta manera → su logro
local BY_CAUSE = { thunder = 'caja_trueno', beetle = 'escarabajo_lanzado', snowball = 'bola_nieve', plant = 'planta_come',
                   lava = 'a_la_lava', spikes = 'a_los_pinchos', block = 'sin_suelo' }
-- las que son una explosión, y pisar (también lo congelado, que se hace añicos)
local BLAST = { blast = true, thunder = true }
local STOMP = { stomp = true, pound = true, shatter = true }
-- dos con el mismo golpe (el `group` del hecho): qué clase de golpe → su logro
local PAIR = { blast = 'bomba_doble', roll = 'rodillo_strike' }

Rules.CHAIN, Rules.CROWD = 4, 4             -- (`racha`: pisotones sin tocar el suelo · `traca`: enemigos a la vista en la meta)
-- las clases de cada familia (las de una pose, con la suya; los Crabby trampolín y los jefes no son de ninguna)
local GUMMIES = { 'gummy', 'gummy_cave', 'gummy_fortress', 'gummy_ice', 'gummy_jungle', 'gummy_magma', 'gummy_star' }
local CRABBIES = { 'crabby', 'crabby_cave', 'crabby_fortress', 'crabby_ice', 'crabby_jungle', 'crabby_lava', 'crabby_river', 'crabby_star' }
local FAMILY = {}
for _, t in ipairs(GUMMIES) do FAMILY[t] = { 'gummies', t } end
for _, t in ipairs(CRABBIES) do FAMILY[t] = { 'crabbies', t } end
FAMILY.crabby_ice_icicle, FAMILY.crabby_ice_snow = FAMILY.crabby_ice, FAMILY.crabby_ice

function Rules.new(pa, out)
    return setmetatable({ pa = pa, out = out, deaths = 0, groups = setmetatable({}, { __mode = 'k' }) }, Rules)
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
function ON.thief(self) if self.deaths == 0 then self.out.deed('ladron') end end
function ON.died(self) self.deaths = self.deaths + 1 end

function Rules:fact(name, by, data)
    if by ~= self.pa or not ON[name] then return end
    ON[name](self, data or {})
end

return Rules
