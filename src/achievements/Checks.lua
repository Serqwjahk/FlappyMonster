-- src/achievements/Checks.lua
-- LAS CONDICIONES de los logros de PROGRESO (kind 'P' de Catalog.lua: `check` y `arg`), que se miran al TERMINAR un nivel
-- (Achievements.finished: la regla de oro 7). `ctx`:
--   campaign  'story' | 'flappy' | 'tutorial'      data     la partida (Save / FlappySave), ya con el nivel apuntado
--   level     id del nivel recién terminado        result   AdventureState:result() (o el del BONUS: BonusMatch)
--   summary   Run.complete / FlappyRun.complete    bonus    true en una partida contra el bot
-- Checks.SAVE: las que se ven en la PARTIDA (basta campaign y data: también lo ya hecho antes, src/achievements/Credit.lua).
-- Checks.FINISH: las del nivel que se acaba de terminar. Checks.met(row, ctx): ¿se cumple la de esa fila, en su modo?
-- "Terminado" = `done` O `best`: un Game Over borra `done` (hay que repetir el mundo) pero la nota se queda.
local Catalog    = require 'src/achievements/Catalog'
local Difficulty = require 'src/core/Difficulty'

local Checks = { SAVE = {}, FINISH = {} }
local S, F = Checks.SAVE, Checks.FINISH

local function finished(d, id) return id ~= nil and (d.done[id] == true or d.best[id] ~= nil) end
local function allFinished(d, nodes)
    for _, n in ipairs(nodes) do if not finished(d, n.id) then return false end end
    return #nodes > 0
end
local function rank(id) for i, v in ipairs(Difficulty.ORDER) do if v == id then return i end end; return 0 end
local function areas(ctx) return require(ctx.campaign == 'flappy' and 'src/flappy/Zones' or 'src/story/Worlds') end
local function find(list, id) for i = 1, list.count() do if list.get(i).id == id then return i end end end

-- ── De la partida ───────────────────────────────────────────────────────────
-- Una isla: sus niveles, su jefe y su duelo contra el bot GANADO
function S.world(ctx, id)
    local Worlds = areas(ctx)
    local w = find(Worlds, id)
    if not w or not allFinished(ctx.data, Worlds.nodes(w)) then return false end
    local b = Worlds.bonus(w)
    return b == nil or (ctx.data.bonus[b.id] or {}).won == true
end
-- La historia / la campaña Flappy entera, en esa dificultad o más
local function ended(ctx, difficulty)
    local list = areas(ctx)
    local nodes = list.nodes(list.count())
    return finished(ctx.data, nodes[#nodes].id) and rank(ctx.data.difficulty) >= rank(difficulty)
end
S.story, S.flight = ended, ended
function S.level(ctx, id) return finished(ctx.data, id) end
-- Cualquier jefe en esa dificultad (los niveles con jefe: los de los logros `check = 'level'`)
function S.bossOn(ctx, difficulty)
    if ctx.data.difficulty ~= difficulty then return false end
    for _, r in ipairs(Catalog.ALL) do if r.check == 'level' and finished(ctx.data, r.arg) then return true end end
    return false
end
function S.grades(ctx, n)
    local k = 0
    for _, b in pairs(ctx.data.best) do if b.grade == 'S' then k = k + 1 end end
    return k >= n
end
-- Una isla o una zona entera con una A de media
function S.average(ctx)
    local Score, list = require 'src/story/Score', areas(ctx)
    for i = 1, list.count() do
        local nodes, ratings = list.nodes(i), {}
        if allFinished(ctx.data, nodes) then
            for _, n in ipairs(nodes) do ratings[#ratings + 1] = (ctx.data.best[n.id] or {}).rating or 0 end
            local avg = Score.average(ratings, #nodes)
            if avg >= Score.GRADES[2][2] then return true end
        end
    end
    return false
end
-- Salidas secretas usadas (los secretos que se abren de otra manera no cuentan)
function S.exits(ctx, n)
    local k = 0
    for _, e in ipairs(require('src/story/Worlds').allSecrets()) do
        if e.exit and (ctx.data.found or {})[e.level] then k = k + 1 end
    end
    return k >= n
end
function S.picture(ctx, world)
    local Collect = require 'src/story/Collect'
    for _, p in ipairs(Collect.puzzles()) do if p.world == world then return Collect.pictureDone(ctx.data, p.pieces) end end
    return false
end
function S.museum(ctx)
    local have, total = require('src/story/Collect').museum(ctx.data)
    return total > 0 and have >= total
end
-- Una zona: sus etapas, su jefe y todos sus enjaulados libres
function S.zone(ctx, id)
    local Zones = areas(ctx)
    local z = find(Zones, id)
    if not z or not allFinished(ctx.data, Zones.nodes(z)) then return false end
    for _, n in ipairs(Zones.nodes(z)) do
        local freed, cages = require('src/flappy/FlappyRun').rescuedCount(n.id, ctx.data)
        if freed < cages then return false end
    end
    return true
end
function S.cage(ctx)
    for _, t in pairs(ctx.data.rescued or {}) do if type(t) == 'table' and next(t) ~= nil then return true end end
    return false
end

-- ── Del nivel recién terminado ──────────────────────────────────────────────
-- (con jefe: la arena en su mapa, o el nivel de un logro de jefe — la Mente del Espejo pelea en su segundo tramo —)
local function hasBoss(ctx)
    if ctx.result.boss then return true end
    for _, r in ipairs(Catalog.ALL) do if r.check == 'level' and r.arg == ctx.level then return true end end
    return false
end
-- Sin un golpe ni una muerte. `kind`: 'plain' (un nivel sin jefe), 'boss' (uno con jefe), nil (cualquiera)
function F.clean(ctx, kind)
    if ctx.bonus or (kind and hasBoss(ctx) ~= (kind == 'boss')) then return false end
    local r = ctx.result
    return (r.allHits or r.hits or 0) == 0 and (r.allDeaths or r.deaths or 0) == 0
end
function F.all(ctx, what)
    -- (las estrellas, las de los dos tramos: AdventureState `carried`)
    local r, stars = ctx.result, what == 'stars'
    local total = stars and r.allStarsTotal or r[what .. 'Total'] or 0
    return not ctx.bonus and total > 0 and (stars and r.allStars or r[what] or 0) >= total
end
function F.thread(ctx) return not ctx.bonus and ctx.result.lives == 1 and ctx.result.hp == 1 end
function F.blind(ctx) return not ctx.bonus and ctx.result.dark == true and not ctx.result.lit end
function F.firstTry(ctx)
    local r = ctx.result
    return not ctx.bonus and r.rooms == true and (r.resets or 0) == 0 and (r.deaths or 0) == 0
end
function F.rival(ctx, k)
    local r = ctx.result
    return ctx.bonus == true and r.won == true and (r.score or 0) >= k * (r.botScore or 0)
end
-- Las muertes de las visitas que no lo terminaron (`fails`: RunCore) y las de esta
function F.stubborn(ctx, n) return not ctx.bonus and ((ctx.summary or {}).fails or 0) + (ctx.result.deaths or 0) >= n end
function F.drama(ctx, limit) return not ctx.bonus and ((ctx.summary or {}).rating or 100) < limit end
function F.tutorial() return true end

-- (el tutorial solo da lo suyo, y ninguna otra partida da lo del tutorial)
local MODES = { story = { adventure = true, both = true }, flappy = { flappy = true, both = true }, tutorial = { adventure = true } }
function Checks.met(row, ctx)
    if not MODES[ctx.campaign][row.mode] or (ctx.campaign == 'tutorial') ~= (row.check == 'tutorial') then return false end
    if S[row.check] then return S[row.check](ctx, row.arg) == true end
    return ctx.result ~= nil and F[row.check] ~= nil and F[row.check](ctx, row.arg) == true
end

return Checks
