-- src/core/Preload.lua
-- LA CARGA DEL ARRANQUE (0.6.0, docs/design/startup-loading-0.6.md; el usuario: «una barra de carga que haga cosas que
-- sirvan muchísimo para el rendimiento: precargar todo lo necesario, miniaturas de niveles…»). Lo que antes se hacía la
-- primera vez que hacía falta — en un menú o en plena partida, un tirón; en la Switch, sin compilador de Lua, de
-- cientos de ms — se hace aquí, a trozos, mientras la pantalla de inicio enseña la barra (StartupState).
--   Preload.new()            → una carga nueva (sus pasos, en orden)
--   load:step(budget)        trabaja como mucho `budget` s (siempre al menos una cosa) → ¿terminó?
--   load:progress()          0..1, para la barra (cada paso pesa lo suyo: WEIGHT)
--   load.times[id]           s reales que tardó cada paso (desde que empezó hasta que acabó; los arneses lo enseñan)
--   Preload.runAll()         todo de una vez (los paquetes sin logo, `make … NO_INTRO=1`: game.lua)
-- Los PASOS son datos: { id, weight, init = function(self) → lista de cosas, run = function(self, cosa) } o, para lo que
-- trabaja en otro hilo, { id, weight, poll = function(self, budget) → hecho, fracción }. Para añadir uno: una fila
-- en STEPS. Nada de lo que hacen cambia el juego: solo adelanta trabajo (si un paso falla, se sigue con el siguiente).
local Preload = {}
Preload.__index = Preload

-- Lo que el juego carga más tarde con require (los estados de game.lua que se piden al entrar en ellos)
local MODULES = {
    'src/states/story/StorySlotState', 'src/states/story/StoryMapState', 'src/states/story/StoryResultsState',
    'src/states/story/StoryCollectionState', 'src/states/story/StoryFilmState', 'src/states/story/TutorialOfferState',
    'src/states/flappy/FlappyCampaignState', 'src/states/flappy/FlappyMapState', 'src/states/flappy/FlappyShopState',
    'src/states/online/OnlineMenuState', 'src/states/online/OnlineDailyState', 'src/states/online/OnlineRecordsState',
    'src/states/adventure/WheelState', 'src/ui/ModeSelectMenu',
}
-- Conjuntos de animación que NO se adelantan: los jefes y las películas (mucha memoria; en la Switch no sobra) — se
-- cargan al entrar en su nivel, como antes
local SKIP_ANIM = { '^bosses/', '^story/' }
-- Espera máxima a las FICHAS de Juego Libre (el hilo): lo que falte lo sigue el hilo después, sin bloquear el título
Preload.CARDS_MAX = 6

local STEPS = {
    { id = 'modules', weight = 2,
      init = function() return MODULES end,
      run = function(_, m) require(m) end },
    { id = 'shaders', weight = 1,
      init = function() return require('src/fx/Shaders').pending() end,
      run = function(_, name) require('src/fx/Shaders').get(name) end },
    { id = 'anims', weight = 4,
      init = function()
          local out = {}
          for _, id in ipairs(require('src/fx/Anim').list()) do
              local skip = false
              for _, pat in ipairs(SKIP_ANIM) do if id:match(pat) then skip = true end end
              if not skip then out[#out + 1] = id end
          end
          return out
      end,
      run = function(_, id) require('src/fx/Anim').load(id) end },
    -- (las texturas de los bloques: los que crea un jefe o una entidad en plena partida no están en el nivel al cargarlo; los
    --  que sí, los prepara src/world/level/LevelWarm.lua)
    { id = 'tiles', weight = 1,
      init = function() return require('src/world/tiles/TileTypes').list end,
      run = function(_, def) require('src/fx/Atlas').hold(require('src/world/level/LevelWarm').images, def) end },
    { id = 'fonts', weight = 1,
      init = function()
          local chars = require('src/core/Lang').charset()
          local out = {}
          for _, f in ipairs({ FONT_SMALL, FONT_MED, FONT_BIG }) do if f then out[#out + 1] = { f, chars } end end
          return out
      end,
      run = function(_, it) it[1]:getWidth(it[2]) end },          -- (medir rasteriza cada letra en la fuente)
    { id = 'cards', weight = 3,
      poll = function(self, budget)
          self.t0 = self.t0 or love.timer.getTime()
          local done, frac = require('src/states/adventure/FreePlayState').warmCards(budget)
          if love.timer.getTime() - self.t0 > Preload.CARDS_MAX then done = true end
          return done, frac
      end },
}
Preload.STEPS = STEPS

function Preload.new()
    local self = setmetatable({ i = 1, k = 0, items = nil, frac = 0, done = false, total = 0, log = {} }, Preload)
    for _, s in ipairs(STEPS) do self.total = self.total + s.weight end
    return self
end

-- (un paso que falla no para la carga: se apunta y se sigue)
local function safe(self, s, fn, ...)
    local ok, a, b = pcall(fn, ...)
    if not ok then
        print('[Preload] ' .. s.id .. ': ' .. tostring(a))
        self.log[#self.log + 1] = s.id
        return nil
    end
    return a, b
end

function Preload:step(budget)
    local t0 = love.timer.getTime()
    repeat
        local s = STEPS[self.i]
        if not s then self.done = true; return true end
        local finished = false
        if s.poll then
            local d, f = safe(self, s, s.poll, s, budget)
            self.frac = f or 1
            finished = d ~= false
        else
            if not self.items then self.items, self.k = safe(self, s, s.init, s) or {}, 0 end
            if self.k < #self.items then
                self.k = self.k + 1
                safe(self, s, s.run, s, self.items[self.k])
            end
            self.frac = (#self.items > 0) and (self.k / #self.items) or 1
            finished = self.k >= #self.items
        end
        self.times = self.times or {}
        if finished then
            self.times[s.id] = love.timer.getTime() - (self.stepT0 or t0)
            self.i, self.items, self.k, self.frac, self.stepT0 = self.i + 1, nil, 0, 0, nil
        else
            self.stepT0 = self.stepT0 or t0
        end
    until love.timer.getTime() - t0 >= budget or (s.poll and not finished)
    return self.done
end

function Preload:progress()
    if self.done then return 1 end
    local w = 0
    for j = 1, self.i - 1 do w = w + STEPS[j].weight end
    local s = STEPS[self.i]
    if s then w = w + s.weight * math.max(0, math.min(1, self.frac)) end
    return w / self.total
end

function Preload:current() local s = STEPS[self.i]; return s and s.id end

function Preload.runAll()
    local p = Preload.new()
    -- (sin pantalla: las fichas no se esperan — el hilo sigue solo —; lo demás, entero)
    while not p.done do
        if STEPS[p.i] and STEPS[p.i].poll then p.i = p.i + 1 else p:step(1) end
        if not STEPS[p.i] then p.done = true end
    end
    return p
end

return Preload
