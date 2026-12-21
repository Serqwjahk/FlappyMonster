-- tools/tests/spike_walls — LOS PINCHOS SON PAREDES para toda entidad (el usuario, 2026-12-21: «vi varios crabbies
-- metidos dentro de pinchos moviéndose como si nada; asegúrate de que esto NO pase nunca»). Simula TODOS los niveles sin
-- jugadores, con todo despierto, y falla si el cuerpo de un enemigo vivo (no jefe) se mete en un pincho: de casilla o
-- «que cae» (colgado). También dice cuáles no se mueven nunca (encerrados: aviso, no fallo).
--   tools/tests/run.sh spike_walls   (ONLY=patrón de nivel; SECS=30; SHARD=1/4 una parte de los niveles; WHY=1 cada uno)
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
Sound = setmetatable({}, { __index = function() return function() end end })
Input = require('src/network/Protocol').newInputStub()
local Level = require 'src/world/level/Level'
local Entities = require 'src/world/entities/Entities'
local SECS, WHY = tonumber(os.getenv('SECS')) or 30, os.getenv('WHY') == '1'
local EPS = 3                                    -- px de roce que no cuentan
local QUIET = { dead = true, dead_fling = true, gone = true, launched = true }     -- (lanzado por un trampolín: no va él; ahí revienta)

local function hanging(ents)
    local out = {}
    for _, e in ipairs(ents) do if e.def.name == 'spikefall' then out[#out + 1] = e end end
    return out
end

local function sim(path)
    local level = Level.new(path)
    local ents = {}
    for _, pl in ipairs(level.entities) do local e = Entities.create(pl); if e then ents[#ents + 1] = e; if e.wantsLevel then e.levelRef = level end end end
    level.liveEntities, level.players = ents, {}
    local spikes, bad, n = hanging(ents), {}, 0
    for step = 1, SECS * 60 do
        level.solidBodies = Entities.solidBodies(ents)
        if level.update then level:update(1 / 60) end
        for _, e in ipairs(ents) do if e.alive then e:update(1 / 60, level) end end
        for i, e in ipairs(ents) do
            if step > 2 and e.alive and not QUIET[e.state] and e.def.category == 'Enemigos' and not (e.isGhost and e:isGhost()) then
                local b = e:getOuterBounds()
                local x, y, w, h = b.x + EPS, b.y + EPS, b.w - 2 * EPS, b.h - 2 * EPS
                local hit = level:hasSpikeCellInBox(x, y, w, h) and 'pincho' or nil
                if not hit then
                    for _, s in ipairs(spikes) do
                        if s.state == 'armed' then
                            local o = s:getOuterBounds()
                            if x < o.x + o.w and x + w > o.x and y < o.y + o.h and y + h > o.y then hit = 'pincho que cae' break end
                        end
                    end
                end
                if hit then
                    if not bad[i] then
                        bad[i] = { e = e, t = step / 60, k = hit, x = e.x, y = e.y, n = 0, st = e.state }
                        n = n + 1
                    end
                    bad[i].n = bad[i].n + 1
                end
            end
        end
    end
    return n, bad, level
end

function love.load()
    math.randomseed(tonumber(os.getenv('SEED')) or 7)
    local k, of = (os.getenv('SHARD') or '1/1'):match('(%d+)/(%d+)')
    k, of = tonumber(k), tonumber(of)
    local files, total, idx = love.filesystem.getDirectoryItems('assets/levels'), 0, 0
    table.sort(files)
    for _, f in ipairs(files) do
        if f:match('%.json$') and not f:match('^zz_tmp_') and not f:match('^_') and f:match(os.getenv('ONLY') or '.') then
            idx = idx + 1
            if idx % of == k % of then
                local n, bad, level = sim('assets/levels/' .. f)
                if n > 0 then
                    print(('%-28s %d dentro de pinchos%s'):format(f, n, level.mirror and '  (espejo: no cuenta)' or ''))
                    if not level.mirror then total = total + n end
                    for _, b in pairs(bad) do
                        print(('    %s (%d,%d)%s: %s en (%.1f,%.1f) a los %.1f s, %d pasos, estado %s'):format(b.e.def.name, b.e.col, b.e.row,
                            b.e.crawl and ' trepador' or '', b.k, b.x / TILE_PX + 1, b.y / TILE_PX + 1, b.t, b.n, b.st))
                    end
                end
            end
        end
    end
    print(total == 0 and 'TODO OK' or (total .. ' FALLOS'))
    love.event.quit(total == 0 and 0 or 1)
end
