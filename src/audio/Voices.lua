-- src/audio/Voices.lua
-- LAS VOCES DE LAS ENTIDADES (0.6.66; docs/audio/sound.md § Voices): los sonidos que duran lo que dura LO QUE LAS CAUSA. El usuario,
-- 2026-12-24: «cuando se revienta contra el suelo y cae, el sonido de caída suena más tiempo del que realmente cae… hacer que los
-- sonidos duren tanto como sea necesario sin hacer una cifra o cálculo fijo».
-- Un tipo dice qué suena en cada ESTADO y nadie escribe cuánto dura: empieza al entrar en él, sigue a la entidad y calla al salir (lo
-- aturden, muere, desaparece…). Solo en el cliente y a partir del estado que se VE, así que vale igual en un jugador y en línea y no
-- viaja nada por la red. (Un golpe, un paso, una explosión: siguen siendo Sound.play en la simulación.)
--
--   Clase.voices = { [estado] = voz  o  { voz, voz… } }          (`all`: en cualquier estado)
--   voz = { 'idDelSonido',
--     loop = true          bucle: suena mientras dure el estado (archivos *_loop.wav: tools/sounds/loops.py)
--     fit = function(self, t) return s end
--                          una carga: se estira o se encoge para acabar JUSTO al acabar el estado; la función dice lo que dura (la
--                          MISMA constante que usa la simulación), y lo que dura el sonido se mide en su archivo
--                          (sin loop ni fit: suena una vez, y si el estado acaba antes, se corta)
--     when = function(self, t) return bool end       solo mientras se cumpla (t = s en el estado)
--     level = function(self, t) return 0..1 end      el volumen sigue a la fuerza de verdad (el viento que sube y baja)
--     tone = function(self, t) return k end          el tono sigue a algo (la velocidad de una caída)
--     area = true          es una zona (x0, y0, x1, y1): suena desde su punto más cercano a quien escucha
--     at = function(self, lx, ly) return x, y end    …o desde donde diga
--     pitch, volume }
local Voices = {}

local live = setmetatable({}, { __mode = 'k' })
local LATE = 0.25                      -- s: un sonido de una vez no empieza a mitad (entrar en una partida ya empezada)

local function each(e, rec, v, t, lx, ly)
    if v.when and not v.when(e, t) then rec[v] = nil; return end
    local h = rec[v]
    if not h then
        h = { late = not v.loop and not v.when and t > LATE }
        if v.fit then h.fit = v.fit(e, t) end
        if h.fit then h.fit = h.fit - t end
        rec[v] = h
    end
    if h.late then return end
    local x, y = e.x, e.y
    if v.at then x, y = v.at(e, lx, ly)
    elseif v.area and lx then x, y = math.max(e.x0, math.min(e.x1, lx)), math.max(e.y0, math.min(e.y1, ly)) end
    Sound.hold(h, v[1], x, y, v.loop, (v.pitch or 1) * (v.tone and v.tone(e, t) or 1),
               (v.volume or 1) * (v.level and v.level(e, t) or 1), h.fit)
end

-- Un fotograma: `list` = las entidades (un jugador) o sus dibujos (en línea)
function Voices.step(list)
    if not Sound.hold then return end
    local lx, ly = Sound.getListener()
    for _, e in pairs(list or {}) do
        local vs = e.voices
        if vs and e.alive ~= false then
            local st, t = e.state, e.deadTimer or 0
            local rec = live[e]
            -- (estado nuevo, o el mismo que vuelve a empezar: otra carga)
            if not rec or rec.st ~= st or t < rec.t - LATE then
                local old, all = rec, vs.all
                rec = { st = st }; live[e] = rec
                -- (un bucle de `all` no es de un estado: sigue sonando al cambiar, sin volver a empezar)
                for _, one in ipairs(old and all and (type(all[1]) == 'table' and all or { all }) or {}) do
                    if one.loop then rec[one] = old[one] end
                end
            end
            rec.t = t
            for i = 1, 2 do
              local v = vs[i == 1 and st or 'all']
              if v then
                if type(v[1]) == 'table' then for _, one in ipairs(v) do each(e, rec, one, t, lx, ly) end
                else each(e, rec, v, t, lx, ly) end
              end
            end
        end
    end
end

-- Los sonidos que nombra una clase (project_check / sounds: que existan)
function Voices.names(class)
    local out = {}
    for _, v in pairs(class.voices or {}) do
        for _, one in ipairs(type(v[1]) == 'table' and v or { v }) do out[#out + 1] = one[1] end
    end
    return out
end

return Voices
