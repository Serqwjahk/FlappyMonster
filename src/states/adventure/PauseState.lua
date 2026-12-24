-- src/states/adventure/PauseState.lua
local BaseState  = require 'src/core/BaseState'
local L = require 'src/core/Lang'
local MenuKit = require 'src/ui/menu/MenuKit'
local PauseState = BaseState:new()

-- (REINTENTAR, si el nivel de debajo lo permite: AdventureState:canRetry)
-- (REINICIAR SALA, dentro de una sala de puzle: AdventureState:canResetRoom)
local COLOR_OF = { ['common.resume'] = 'green', ['pause.reset_room'] = 'blue', ['common.retry'] = 'yellow', ['common.menu'] = 'red' }

-- Salir: al estado del que vino el juego pausado (p. ej. un nivel del Juego
-- libre vuelve al Juego libre); si no dice nada, al menú principal
local function exitTarget()
    local st = gStateMachine.stack
    local under = st[#st - 1]
    return (under and under.returnTo) or 'main_menu'
end

local function under()
    local st = gStateMachine.stack
    return st[#st - 1]
end

function PauseState:enter(args)
    local st = gStateMachine.stack
    local u = st[#st]                             -- (al entrar la pausa aún no está en la pila: el nivel es el de arriba)
    self.retry = u and u.canRetry and u:canRetry() or false
    self.options = { 'common.resume' }            -- (claves de idioma; la última es salir: los arneses cuentan con ello)
    if u and u.canResetRoom and u:canResetRoom() then table.insert(self.options, 'pause.reset_room') end
    if self.retry then table.insert(self.options, 'common.retry') end
    table.insert(self.options, 'common.menu')
    self.colors = {}
    for i, k in ipairs(self.options) do self.colors[i] = COLOR_OF[k] end
    self.selected = 1
    self.confirm = false                          -- (la pregunta de reintentar: SÍ / NO)
    self.a = 0
    Sound.pauseAll()
end

function PauseState:update(dt)
    self.a = math.min(1, self.a + dt * 6)
    if Input.pressed('nav_up') then
        self.selected = self.selected - 1
        if self.selected < 1 then self.selected = #self:_options() end
        Sound.play('select')
    end
    if Input.pressed('nav_down') then
        self.selected = self.selected + 1
        if self.selected > #self:_options() then self.selected = 1 end
        Sound.play('select')
    end

    -- (cancelar —Esc, Start, el botón de volver— SIEMPRE reanuda; antes ejecutaba lo elegido y con MENÚ salía del nivel)
    if Input.pressed('pause') or Input.pressed('back') then
        if self.confirm then self:_unask(); Sound.play('select', 0.85); return end
        gStateMachine:pop()
        return
    end
    if Input.pressed('confirm') then self:_choose(self.selected) end
end

local CONFIRM_OPTIONS, CONFIRM_COLORS = { 'pause.retry_yes', 'common.cancel' }, { 'yellow', 'green' }
-- (cancelar la pregunta vuelve a la opción que la abrió — REINTENTAR —, esté donde esté en la lista)
function PauseState:_unask() self.confirm, self.selected = false, self.asked or 1 end
function PauseState:_options() return self.confirm and CONFIRM_OPTIONS or self.options end

function PauseState:_choose(i)
    if self.confirm then
        if CONFIRM_OPTIONS[i] == 'pause.retry_yes' then
            local u = under()
            Sound.play('select')
            Sound.resumeAll(); Sound.stopMusic(); Sound.stopTracked('drowning')
            gStateMachine:pop()
            u:retryNow()
        else
            Sound.play('select', 0.85)
            self:_unask()
        end
        return
    end
    local key = self.options[i]
    if key == 'common.resume' then gStateMachine:pop(); return end
    if key == 'pause.reset_room' then                        -- (gratis y sin preguntar; la música sigue)
        local u = under()
        gStateMachine:pop()
        u:resetRoom()
        return
    end
    Sound.play('select')
    Sound.resumeAll(); Sound.stopMusic(); Sound.stopTracked('drowning')
    if key == 'common.retry' then
        local u = under()
        -- (si cuesta una vida, antes se pregunta: la ventana cambia a SÍ / NO con el aviso)
        if u.retryCostsLife and u:retryCostsLife() and not self.confirm then
            self.asked = i
            self.confirm, self.selected = true, 2
            return
        end
        gStateMachine:pop()
        u:retryNow()
    else
        gStateMachine:change(exitTarget())
    end
end

local function labels(list)
    local l = {}
    for i, k in ipairs(list) do l[i] = L(k):upper() end
    return l
end

function PauseState:render()
    if self.confirm then
        local u = under()
        local left = u and u.player and (u.player.lives - 1) or 0
        MenuKit.optionsWindow(L('pause.retry_title'), labels(CONFIRM_OPTIONS), CONFIRM_COLORS, self.selected, self.a,
                              { note = L('pause.retry_note', { n = left }) })
        love.graphics.setColor(COLOR_WHITE)
        return
    end
    MenuKit.optionsWindow(L('pause.title'), labels(self.options), self.colors, self.selected, self.a)
    love.graphics.setColor(COLOR_WHITE)
end

-- Hover del mouse: mueve la selección real al botón bajo el cursor
function PauseState:mousemoved(tx, ty)
    local i = MenuKit.optionAt(#self:_options(), tx, ty, self.confirm and { note = true } or nil)
    if i and self.selected ~= i then self.selected = i; Sound.play('select') end
end

-- Táctil Switch: tap en el botón
function PauseState:touchpressed(id, tx, ty, dx, dy, pressure)
    local i = MenuKit.optionAt(#self:_options(), tx, ty, self.confirm and { note = true } or nil)
    if not i then return end
    self:_choose(i)
end

return PauseState
