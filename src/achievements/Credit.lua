-- src/achievements/Credit.lua
-- LO YA HECHO: al abrir el juego, las partidas guardadas (las 3 de la historia y las 3 de Flappy) dan los logros que
-- demuestran — los de Checks.SAVE —, para quien ya jugaba antes de que hubiera logros. UNA vez por logro (`credited` en
-- achievements.dat, se cumpla o no): uno que se añada en otra versión se mira en su primer arranque. Un solo aviso.
local Achievements = require 'src/achievements/Achievements'
local Catalog      = require 'src/achievements/Catalog'
local Checks       = require 'src/achievements/Checks'
local L            = require 'src/core/Lang'

local Credit = {}

-- → cuántos se han dado
function Credit.run()
    local rows = {}
    for _, r in ipairs(Catalog.LIST) do
        if (Checks.SAVE[r.check] or r.id == 'historia_mercader') and not Achievements.isCredited(r.id) then rows[#rows + 1] = r end
    end
    if #rows == 0 then return 0 end
    local runs = {}
    for campaign, saves in pairs({ story = require 'src/story/Save', flappy = require 'src/flappy/FlappySave' }) do
        for i = 1, saves.SLOTS do
            local ok, data = pcall(saves.load, i)
            if ok and data then runs[#runs + 1] = { campaign = campaign, data = data } end
        end
    end
    local n, last = 0, nil
    for _, r in ipairs(rows) do
        -- (los capítulos que el mercader ya contó: de contar, no de cumplir)
        if r.id == 'historia_mercader' then
            for _, ctx in ipairs(runs) do
                for k = 1, math.min(r.goal, tonumber(ctx.data.shopStory) or 0) do Achievements.mark(r.set, 'cap_' .. k, true) end
            end
            if Achievements.has(r.id) then n, last = n + 1, r end
        end
        for _, ctx in ipairs(r.check and runs or {}) do
            -- (con pcall: una partida con datos imposibles no puede dejar el juego sin arrancar)
            local ok, met = pcall(Checks.met, r, ctx)
            if ok and met and Achievements.unlock(r.id, true) then n, last = n + 1, r end
        end
        Achievements.credited(r.id)
    end
    Achievements.save()
    local Banner = require 'src/ui/AchievementBanner'
    if n == 1 then Banner.push(last) elseif n > 1 then Banner.pushText('tab_all', L('ach.credited', { n = n })) end
    return n
end

return Credit
