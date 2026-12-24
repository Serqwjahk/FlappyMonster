-- src/states/online/OnlineFlight.lua
-- PARTE de src/states/online/OnlineAdventureState.lua: el VUELO en línea (docs/design/flappy-online.md). Lo del jugador propio lo
-- predice PlayerFlight como el resto; aquí, lo que llega del servidor:
--   · RÁFAGAS (`burst`, `burst_end`): las de los demás se mueven aquí con lo que dice el evento; las propias ya salieron con la
--     predicción (se reconocen por el número de su input, `s`) y el servidor solo dice cuándo dan en algo.
--   · COPIAS PROPIAS (evento `pickup` con `own` = índice de la entidad): cargas y comida que cada jugador coge por su cuenta; la
--     mía desaparece solo en mi pantalla (las fotos la siguen trayendo, para los demás).
-- La carga OnlineAdventureState.lua con require(...)(OnlineAdventureState, P).
local PlayerAdventure = require 'src/player/PlayerAdventure'
local Entities        = require 'src/world/entities/Entities'
local NC              = require 'src/network/NetworkClient'
local L               = require 'src/core/Lang'

return function(OnlineAdventureState, P)
local SEQ_SLACK = 20       -- inputs: el servidor junta pulsaciones al recortar su cola, y la ráfaga sale unos ticks después
local TAKEN_T   = 0.35     -- s que tarda en irse lo que se coge

function OnlineAdventureState:_flightInit(data)
    self.remoteBursts, self.firedSeqs, self.mine = {}, {}, {}
    self.crownView = self.mode and self.mode.ownCrown and require('src/fx/CrownView').new() or nil
    Entities.interactions.ownCopies(self.level, self.enemyRenderers)
    for _, i in ipairs(type(data.got) == 'table' and data.got or {}) do self.mine[i] = TAKEN_T end
end

local function near(a, b) return type(a) == 'number' and type(b) == 'number' and math.abs(a - b) <= SEQ_SLACK end

-- → true si era suyo
function OnlineAdventureState:_flightEvent(ev)
    if ev.type == 'burst' then
        local x, y = tonumber(ev.x), tonumber(ev.y)
        if not x or not y or not self.remoteBursts then return true end
        local b = { x = x, y = y, dir = ev.dir == -1 and -1 or 1, power = tonumber(ev.power) or 1, dist = 0, seq = tonumber(ev.s), by = ev.playerId }
        if ev.playerId == NC.myId then
            for i, s in ipairs(self.firedSeqs) do
                if near(s, b.seq) then table.remove(self.firedSeqs, i); return true end       -- (la que ya predije)
            end
            -- (no la predije: el servidor tenía ya una carga que aquí aún no había llegado)
        end
        self.remoteBursts[#self.remoteBursts + 1] = b
        if ev.playerId ~= NC.myId then Sound.playAt('gpStart', x, y, 1.3) else Sound.play('gpStart', 1.3) end
        return true
    elseif ev.type == 'burst_end' then
        local s = tonumber(ev.s)
        for _, list in ipairs({ self.remoteBursts or {}, ev.playerId == NC.myId and self.localPa.bursts or {} }) do
            for i, b in ipairs(list) do
                if (b.by or NC.myId) == ev.playerId and near(b.seq, s) then table.remove(list, i); return true end
            end
        end
        return true
    elseif ev.type == 'crown' then
        -- La corona cambia de cabeza (modes/crown.lua): sonido y destello para todos; el aviso, a quien la gana o la pierde
        local x, y = tonumber(ev.x) or 0, tonumber(ev.y) or 0
        local lost = ev.from == NC.myId
        if ev.how ~= 'drop' then require('src/fx/Particles').emit('collect', x, y - 50) end
        if ev.playerId == NC.myId then Sound.play('crownTake') elseif lost then Sound.play('crownLose')
        else Sound.playAt(ev.how == 'drop' and 'crownLose' or 'crownTake', x, y, nil, 0.6) end
        if ev.playerId == NC.myId then self:_spawnPopup(L('mode.crown.got'), x, y - 90)
        elseif lost then self:_spawnPopup(L(ev.how == 'drop' and 'mode.crown.dropped' or 'mode.crown.stolen'), self.localPa.x, self.localPa.y - 70, { 1, 0.35, 0.3 }) end
        return true
    elseif ev.type == 'pickup' and ev.own then
        if ev.playerId ~= NC.myId then return true end           -- (la copia de otro: aquí no pasa nada)
        self.mine[ev.own] = self.mine[ev.own] or 0
        return false                                             -- (el sonido, el destello y los puntos, como siempre)
    end
    return false
end

function OnlineAdventureState:_updateFlight(dt)
    if not self.mine then return end
    if self.crownView then self.crownView:update(self, dt) end
    -- las ráfagas que acaba de lanzar el jugador propio: sus números, para reconocer su evento
    for _, b in ipairs(self.localPa.bursts or {}) do
        if b.seq and not b.noted then
            b.noted = true
            self.firedSeqs[#self.firedSeqs + 1] = b.seq
            if #self.firedSeqs > 8 then table.remove(self.firedSeqs, 1) end
        end
    end
    for i = #self.remoteBursts, 1, -1 do
        if PlayerAdventure.moveBurst(self.remoteBursts[i], dt, self.level) then table.remove(self.remoteBursts, i) end
    end
    -- mis copias ya cogidas (tras la foto, que las trae enteras)
    for i, t in pairs(self.mine) do
        local er = self.enemyRenderers[i]
        if er and er.summonOf and er.state == 'reserve' then self.mine[i] = nil        -- (la ayuda de un jefe: se fue; la próxima es otra)
        else self.mine[i] = math.min(TAKEN_T, t + dt)
            if er then er.state, er.deadTimer, er.alive = 'dead', self.mine[i], self.mine[i] < TAKEN_T end
        end
    end
end

function OnlineAdventureState:_renderFlight(camX, camY)
    require('src/fx/Edge').over(PlayerAdventure.drawBursts, self.remoteBursts, camX, camY)
    if self.crownView then require('src/fx/Edge').over(self.crownView.draw, self.crownView, self, camX, camY) end
    if self.level.mud then require('src/world/systems/FlightMud').render(self.level, camX, camY) end   -- (el lodo, delante)
end
end
