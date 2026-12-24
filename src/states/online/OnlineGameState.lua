-- src/states/online/OnlineGameState.lua
-- FLAPPY o AVENTURA (docs/design/flappy-online.md): lo primero tras entrar con el nombre. Cada juego tiene sus salas:
--   · FLAPPY   → su lista de salas (el desafío del día y los récords de Flappy llegarán con el paso 5: entonces, un menú
--                como el de Aventura)
--   · AVENTURA → el menú online de siempre (OnlineMenuState: salas, desafío del día, récords)
--                Con Aventura bloqueada (src/flappy/Campaign.lua), gris y con su aviso, como en el menú principal
-- ATRÁS cierra la conexión y vuelve al nombre.
local BaseState     = require 'src/core/BaseState'
local MenuScene     = require 'src/ui/menu/MenuScene'
local MenuAnim      = require 'src/ui/menu/MenuAnim'
local MenuList      = require 'src/ui/menu/MenuList'
local CornerButtons = require 'src/ui/CornerButtons'
local NC            = require 'src/network/NetworkClient'
local L             = require 'src/core/Lang'

local OnlineGameState = BaseState:new()

function OnlineGameState:enter(args)
    self.anim = MenuAnim.new({ n = 4 })
    local go = function(state, a) return function() self.anim:leave(function() gStateMachine:change(state, a) end, 4) end end
    local locked = require('src/flappy/Campaign').adventureLocked()
    self.list = MenuList.new({ anim = self.anim, first = 2, top = 0.38, selected = (args and args.selected) or 1, items = {
        { id = 'flappy', text = 'onlinegame.flappy', color = 'yellow', desc = 'onlinegame.desc_flappy', go = go('online_hub', { game = 'flappy' }) },
        locked and { id = 'adventure', text = 'onlinegame.adventure', color = 'grey', desc = 'menu.desc_adventure_locked', locked = true,
                     go = function() Sound.play('headBump') end }
            or { id = 'adventure', text = 'onlinegame.adventure', color = 'green', desc = 'onlinegame.desc_adventure', go = go('online_menu') },
    } })
    -- (volver a la partida tras un corte: el login trae aquí y el servidor manda la sala en marcha → la sala → la partida)
    NC:on("room_update", function(data) gStateMachine:change('online_room', { room = data }) end)
    NC:on("room_error", function(data) Notify.toast(L.fromServer(type(data) == 'table' and data or {}, 'hub.error'), 'error') end)
    NC:on("connection_lost", function(data)
        gStateMachine:change('online_error', { code = "ERR_CONNECTION_LOST", msg = data.msg or L('err.lost') })
    end)
    Sound.playMusic('menus')
end

function OnlineGameState:_back()
    if self.anim:busy() then return end
    Sound.play('select', 0.85)
    NC:disconnect()
    self.anim:leave(function() gStateMachine:change('online_login') end, 4)
end

function OnlineGameState:update(dt)
    MenuScene.update(dt)
    self.anim:update(dt)
    if self.anim:busy() then return end
    if Input.pressed('back') then return self:_back() end
    self.list:update(dt)
end

function OnlineGameState:render()
    MenuScene.backdrop('online')
    MenuList.header(L('onlinegame.title'), 'purple', self.anim, 1)
    self.list:draw()
    MenuList.footer(self.list:desc(), self.anim, 4)
    CornerButtons.drawBack(self.backHover)
end

function OnlineGameState:mousemoved(x, y)
    self.backHover = CornerButtons.hitBack(x, y)
    if not self.backHover then self.list:mousemoved(x, y) end
end

function OnlineGameState:touchpressed(id, x, y)
    if self.anim:busy() then return end
    if CornerButtons.hitBack(x, y) then return self:_back() end
    self.list:touchpressed(x, y)
end

return OnlineGameState
