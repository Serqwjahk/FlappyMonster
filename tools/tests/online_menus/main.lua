-- tools/tests/online_menus — LAS PANTALLAS DEL MODO ONLINE (docs/architecture/menus.md, "Online screens") con el juego real, contra un
-- servidor LOCAL (run.sh lo arranca; FM_SERVER=localhost) y dos bots (sockets) que crean salas y entran en la nuestra:
--  1. login: el nombre se escribe, ENTER conecta y llega a la lista de salas;
--  2. lista de salas: se ven las salas de los bots (pública y con contraseña);
--  3. crear sala: los 4 pasos del asistente (nombre, privada, contraseña, máximo) y llega a la sala; con mando,
--     el número de jugadores (◀ ▶) y los botones de abajo (ABAJO, ◀ a CANCELAR, confirmar cancela);
--  4. sala: el bot entra; el host CAMBIA LA DIFICULTAD con el selector (a la derecha y a la izquierda, todas las de
--     src/core/Difficulty.lua y "sin dificultad") y la sala del servidor la recibe; el menú de modo de juego;
--     récords tras una carrera de dos bots (`records`, con META), el desafío del día en solitario (`diario`) y el club
--     del día (`club`); las pantallas del desafío: su menú, la sala en solitario, la lista y la sala del club (`d_solo`, `d_club`);
--     entrar a mirar una partida en marcha y volver a ella tras un corte (`mirar`, `volver`);
--     el menú de un jugador (admin); bloquear (el nombre deja de verse) y denunciar (llega y no se repite);
--  5. la partida empieza (los dos listos) con la dificultad elegida; el menú de pausa;
--  6. resultados (datos de prueba) y la pantalla de error;
--  7. contraseña de una sala privada del bot;
--  9. las SALAS FLAPPY (`juego`, `f_*`): FLAPPY o AVENTURA tras el nombre, su lista, su modo, sus etapas por zonas y sus resultados;
--  8. los NIVELES DESBLOQUEADOS (src/story/OnlineUnlocks.lua): qué abre cada partida (`desbloqueos`), el anfitrión solo
--     elige lo que ya abrió y el invitado juega lo que elija (`bloqueo`), y su tarjeta con candado (`candado`).
-- Capturas a 1280 y 960 de ancho: <save>/online_*.png         tools/tests/run.sh online_menus
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
love.filesystem.load('game_main.lua')()
local gameLoad, gameUpdate, gameDraw = love.load, love.update, love.draw
local P      = require 'src/network/Protocol'

local DT = 1 / 60
local fails = 0
local function check(name, ok, msg)
    print(('%-12s %s  %s'):format(name, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

local realInput, pressed, co, wantShot = nil, {}, nil, nil
local NC, Difficulty
local bots = {}

local function top() return gStateMachine:_top() end
local function name(st)
    for k, v in pairs(package.loaded) do if v == getmetatable(st) then return (k:match('[^/]+$')) end end
    return tostring(st)
end
local function botsUpdate()
    for _, b in ipairs(bots) do
        -- (un bot que CORRE: a la derecha, un input por paso — para llegar a la meta de los récords —)
        -- (al ritmo del reloj de verdad, 60 por segundo: el arnés va más rápido y el servidor lo echaba por flood)
        local now = love.timer.getTime()
        if b.run and b.inGame and now - (b.lastIn or 0) >= 1 / 60 then
            b.lastIn, b.seq = now, (b.seq or 0) + 1
            b.c:send('in', { s = b.seq, b = { P.encodeInput(false, true, false, false, false, false) } })
        end
        b.c:update()
    end
end
local function tick()
    local cur = pressed; pressed = {}
    Input = setmetatable({ pressed = function(x) return cur[x] == true end, down = function() return false end },
                         { __index = realInput })
    gameUpdate(DT)
    Input = realInput
    botsUpdate()
end
local function wait(s) for i = 1, math.floor(s / DT + 0.5) do tick(); if i % 8 == 0 then coroutine.yield() end end end
local function waitFor(fn, s) local n = 0; while not fn() and n < s / DT do tick(); n = n + 1; if n % 8 == 0 then coroutine.yield() end end; return fn() end
local function press(a, s) pressed[a] = true; wait(s or 0.08) end
local function key(k, s) top():keypressed(k); wait(s or 0.05) end
local function type_(text) for ch in text:gmatch('.') do top():textinput(ch) end; wait(0.05) end
local function shot(n) wantShot = n; coroutine.yield('shot') end
local function resize(w, h) love.window.setMode(w, h, { resizable = true }); love.resize(w, h) end
local function shots(n) shot(n); resize(960, 720); wait(0.1); shot(n .. '_960'); resize(1280, 720); wait(0.1) end

-- Un bot: un cliente de sockets con su nombre (`unlocked`: los niveles que dice tener abiertos; sin ella, todos)
local function newBot(nm, unlocked)
    local b = { name = nm }
    b.c = dofile('tools/tests/lib/bot_client.lua').new(SERVER_PORT)
    b.c:on('secure', function() b.c:send('hello', { v = P.VERSION, name = nm, unlocked = unlocked }) end)
    b.c:on('login_success', function(d) b.logged, b.id = true, d.id end)
    b.c:on('room_update', function(d) b.room = d; if d.state == 'WAITING' and b.inGame then b.ended = true end end)
    b.c:on('room_error', function(d) b.err = d end)
    b.c:on('room_list', function(d) b.list = d end)
    b.c:on('game_init', function(d) b.inGame, b.init = true, d; b.c:send('level_loaded', {}) end)   -- (cargado: el servidor espera a todos)
    b.c:connect()
    bots[#bots + 1] = b
    return b
end

-- ── 8a. qué niveles abre cada partida de Aventura (sin red ni archivos: partidas de mentira) ──
local function unlockRules()
    -- (con su copia .bak: borrar solo el archivo deja que se lea la copia, con lo que abrió la prueba)
    local function putBack(src)
        for _, f in ipairs({ 'story.sav', 'story.sav.bak' }) do
            if src then love.filesystem.write(f, src) else love.filesystem.remove(f) end
        end
    end
    local U, Worlds, Save = require 'src/story/OnlineUnlocks', require 'src/story/Worlds', require 'src/story/Save'
    local function count(t) local n = 0; for _ in pairs(t) do n = n + 1 end; return n end
    local W1, W2 = Worlds.get(1), Worlds.get(2)
    -- sin partidas: el primer nivel y los de fuera de la historia de su isla; lo que no es de ninguna isla (pruebas) no lleva candado
    local none = U.compute({})
    local fresh = none[W1.levels[1]] and not none[W1.levels[2]] and not none[W1.boss] and none.jardin_gummies and not none.marea_alta
    local free = U.isOpen('EnemyTest', none) and U.isOpen('tutorial', none) and not U.isOpen('mashup_cangrejos', none) and U.isOpen('un_nivel_nuevo', none)
                 and not U.isOpen(W1.boss, none) and U.isOpen(W1.boss, nil)
    -- la Pradera entera: sus niveles, su jefe, su bonus, los suyos de fuera de la historia y el primero de la Costa
    local d = Save.new('normal')
    for _, n in ipairs(Worlds.nodes(1)) do d.done[n.id] = true end
    local one = U.compute({ d })
    local world = one[W1.boss] and one[W1.bonus] and one.jardin_gummies and one[W2.levels[1]] and one.marea_alta
                  and not one[W2.levels[2]] and not one[W2.boss] and not one[W2.bonus] and not one.coliseo_pinchos
    -- varias partidas: la unión; nunca se cierra lo que ya se abrió (borrar la partida, game over)
    local e = Save.new('normal'); e.done[W1.levels[1]] = true
    local both = U.compute({ e, d })
    local g0 = love.filesystem.read('story.sav')
    U.note({ d })
    local kept = U.current()
    putBack(g0)
    fresh = fresh and table.concat(U.toList(none), ',') == 'ciudadela_cangrejos,jardin_gummies,valle_pilares_1,valle_soleado'
    -- las etapas FLAPPY salen de las partidas Flappy, no de las de Aventura (y al revés)
    do
        local FS, Z = require 'src/flappy/FlappySave', require 'src/flappy/Zones'
        local f = FS.new('normal')
        for _, n in ipairs(Z.nodes(1)) do f.done[n.id] = true end
        local got = U.compute({}, { f })
        check('desbloqueos_f', none.valle_pilares_1 and not none.valle_pilares_2 and not one.valle_pilares_2 and got.valle_pilares_3 and got.pantano_1
            and not got.pantano_2 and not got[W1.boss] and not U.isOpen('pantano_2', got) and U.isOpen('pantano_2', nil),
            'la primera etapa, siempre; una zona terminada abre la primera de la siguiente')
        -- lo que abrió una partida Flappy sigue abierto aunque se borre, y se apunta al terminar cada etapa (un game over
        -- la devuelve al principio de la zona); con los archivos de verdad de la prueba, que quedan como estaban
        local FR = require 'src/flappy/FlappyRun'
        local slot, g0 = FS.SLOTS, love.filesystem.read('story.sav')
        local s0, d0 = FS.load(slot), FR.data
        FS.write(slot, f); FS.delete(slot)
        local afterDelete = U.current()
        putBack(g0)
        local save0, note0, noted = FR.save, U.note, nil
        FR.save = function() end
        U.note = function(a, b) noted = b and b[1]; return {} end
        FR.data = FS.new('normal')
        FR.complete('valle_pilares_1', { points = 0, time = 60 })
        FR.save, U.note = save0, note0
        local open = noted and U.compute({}, { noted }) or {}
        FR.data = d0
        if s0 then FS.write(slot, s0) end
        check('desbloqueos_f_borrar', afterDelete.pantano_1 == true and open.valle_pilares_2 == true,
            ('borrar la partida Flappy no cierra sus etapas=%s · terminar una etapa apunta la siguiente=%s'):format(
            tostring(afterDelete.pantano_1 == true), tostring(open.valle_pilares_2 == true)))
    end
    check('desbloqueos', fresh and free and world and count(both) == count(one) and kept[W1.boss] == true and kept[W2.levels[1]] == true,
        ('sin partidas, solo el principio=%s · lo que no es de ninguna isla, libre=%s · un mundo terminado abre lo suyo=%s · la unión: %d y %d · se recuerda=%s'):format(
        tostring(fresh), tostring(free), tostring(world), count(both), count(one), tostring(kept[W1.boss] == true)))
end

local function run()
    unlockRules()
    require('src/flappy/Campaign').unlockAdventure()      -- (dentro de ONLINE, Aventura lleva el candado de la campaña: menu_flow `candado onl`)
    -- dos bots con sus salas (una pública esperando, otra con contraseña)
    local b1, b2 = newBot('Gummy'), newBot('Crabby')
    -- (hasta 60 s, pero sigue en cuanto entran: el PRIMER arranque del servidor con una versión nueva publica la
    -- actualización entera — 176 MB — y con la batería en paralelo pasaba de los 10 s)
    waitFor(function() return b1.logged and b2.logged end, 60)
    b1.c:send('create_room', { name = 'Sala de Gummy', isPublic = true, password = '', maxPlayers = 4 })
    b2.c:send('create_room', { name = 'Secreta', isPublic = false, password = 'abc', maxPlayers = 6 })
    waitFor(function() return b1.room and b2.room end, 60)
    check('bots', b1.room ~= nil and b2.room ~= nil, 'los bots crearon sus salas')

    -- ── 1. login ─────────────────────────────────────────────────────────
    gStateMachine:change('online_login')
    wait(0.6)
    local st = top()
    while #(st.fields[1] or '') > 0 do key('backspace', 0) end
    type_('Prueba')
    shots('login')
    press('confirm', 0)                       -- (Enter = la acción confirm, como en el juego)
    waitFor(function() return name(top()) == 'OnlineGameState' end, 6)
    -- lo primero, FLAPPY o AVENTURA: los dos abren el mismo menú, cada uno con lo suyo, y VOLVER trae aquí
    local atGame = name(top()) == 'OnlineGameState'
    wait(0.6)
    shots('game_choice')
    press('confirm', 0.1)
    waitFor(function() return name(top()) == 'OnlineMenuState' end, 4)
    local fMenu = name(top()) == 'OnlineMenuState' and top().game == 'flappy'
    wait(0.6)
    shots('flappy_menu')
    press('confirm', 0.1)
    waitFor(function() return name(top()) == 'OnlineHubState' end, 4)
    local fHub = fMenu and name(top()) == 'OnlineHubState' and top().game == 'flappy'
    wait(0.8)
    local noMix = #top().roomList == 0                                -- (las de los bots son de Aventura)
    shots('flappy_hub')
    top():_leave(); wait(0.6)
    local fBack = name(top()) == 'OnlineMenuState' and top().game == 'flappy'
    top():_back(); wait(0.6)
    fBack = fBack and name(top()) == 'OnlineGameState' and top().list.selected == 1 and NC:isConnected()
    press('nav_down', 0.1); press('confirm', 0.1)
    waitFor(function() return name(top()) == 'OnlineMenuState' end, 6)
    check('juego', atGame and fHub and noMix and fBack and name(top()) == 'OnlineMenuState' and top().game == 'adventure',
        ('el nombre lleva a elegir=%s · FLAPPY → su menú → su lista=%s, sin las de Aventura=%s · VOLVER → elegir=%s · AVENTURA → su menú=%s'):format(
        tostring(atGame), tostring(fHub), tostring(noMix), tostring(fBack), tostring(name(top()) == 'OnlineMenuState')))
    local atMenu = name(top()) == 'OnlineMenuState'
    wait(0.6)
    shots('menu')
    -- el menú online: SALAS (el hub), DESAFÍO DEL DÍA, RÉCORDS; SALAS abre la lista y su VOLVER vuelve al menú
    press('confirm', 0.1)
    waitFor(function() return name(top()) == 'OnlineHubState' end, 4)
    local hubOk = name(top()) == 'OnlineHubState'
    wait(0.4)
    top():_leave(); wait(0.6)
    local backOk = name(top()) == 'OnlineMenuState' and NC:isConnected()
    press('confirm', 0.1)
    waitFor(function() return name(top()) == 'OnlineHubState' end, 4)
    check('login', atMenu and hubOk and backOk, ('el nombre conecta y abre el menú online=%s · SALAS → lista=%s · VOLVER → menú, sigue conectado=%s'):format(
        tostring(atMenu), tostring(hubOk), tostring(backOk)))

    -- ── 2. lista ─────────────────────────────────────────────────────────
    st = top()
    waitFor(function() return #st.roomList >= 2 end, 4)
    wait(0.6)
    check('lista', #st.roomList >= 2, ('salas en la lista: %d'):format(#st.roomList))
    shots('hub')
    -- con el DEDO: tocar una sala que no es la elegida solo la elige (no entra); arrastrar desplaza la elección
    do
        local Ly = st:_layout()
        local r2 = Ly.rows[2]
        st.selectedIdx, st.listFocus = 1, 'rooms'
        st:touchpressed('f1', r2.x + 20, r2.y + 10); st:touchreleased('f1', r2.x + 20, r2.y + 10)
        local tapSel, tapSub = st.selectedIdx, st.sub
        st:touchpressed('f2', r2.x + 20, r2.y + 10); st:touchmoved('f2', r2.x + 20, r2.y + 90); st:touchreleased('f2', r2.x + 20, r2.y + 90)
        check('lista_dedo', tapSel == 2 and tapSub == 'LIST' and st.selectedIdx == 1 and st.sub == 'LIST',
            ('tocar la 2ª: elegida %d, sigue en %s; arrastrar hacia abajo (la lista baja): elegida %d, %s'):format(tapSel, tapSub, st.selectedIdx, st.sub))
    end

    -- ── 7. contraseña (la sala del bot 2) ────────────────────────────────
    for i, r in ipairs(st.roomList) do if r.hasPassword then st.selectedIdx = i end end
    st.listFocus = 'rooms'
    press('confirm', 0.3)
    check('clave', st.sub == 'PASSWORD', 'una sala con contraseña la pide: ' .. tostring(st.sub))
    type_('abc')
    shots('password')
    press('back', 0.3)

    -- ── 3b. crear sala con MANDO: en el número de jugadores ▶ suma y ◀ resta, ABAJO baja a los botones, ◀ va a
    --        CANCELAR y confirmar cancela (antes el mando no llegaba a CANCELAR y arriba restaba)
    st:_resetCreate(); st.sub = 'CREATE'
    wait(0.2)
    type_('Mando')
    press('confirm', 0.2); press('confirm', 0.2)                 -- (nombre → pública → número)
    local m0 = st.maxValue
    press('nav_right', 0.1); press('nav_right', 0.1)
    local m1 = st.maxValue
    press('nav_left', 0.1)
    local m2 = st.maxValue
    press('nav_down', 0.1)
    local navNext = st.hoveredCreateNav
    press('nav_left', 0.1)
    local navCancel = st.hoveredCreateNav
    press('confirm', 0.3)
    check('crear_mando', st.createStep == 1 and st.sub == 'LIST' and m1 == m0 + 2 and m2 == m0 + 1 and navNext == 2 and navCancel == 1,
        ('jugadores %d → ▶▶ %d → ◀ %d; abajo → botón %s, ◀ → botón %s; confirmar → %s'):format(m0, m1, m2,
         tostring(navNext), tostring(navCancel), tostring(st.sub)))

    -- ── 3c. una sala PRIVADA sin contraseña no se crea: se queda en el paso de la contraseña ──
    st:_resetCreate(); st.sub = 'CREATE'
    st.createData.name, st.privacySel, st.createStep, st.inputBuffer = 'Privada', 2, 3, ''
    st:_createNext()
    local stays = st.createStep == 3 and st.sub == 'CREATE'
    st.inputBuffer = 'abc'; st:_createNext()
    check('privada', stays and st.createStep == 4, ('privada sin contraseña: sigue en el paso %s; con contraseña pasa al %d'):format(
        stays and '3' or 'otro', st.createStep))

    -- ── 3. crear sala ────────────────────────────────────────────────────
    st:_resetCreate(); st.sub = 'CREATE'
    wait(0.3)
    type_('Mi sala')
    shots('create_1')
    press('confirm', 0.3)
    press('nav_right', 0.2)
    shots('create_2')
    press('confirm', 0.3)
    type_('1234')
    shots('create_3')
    press('confirm', 0.3)
    press('nav_right', 0.2)
    shots('create_4')
    press('confirm', 0.1)
    waitFor(function() return name(top()) == 'OnlineRoomState' end, 6)
    check('crear', name(top()) == 'OnlineRoomState', 'el asistente crea la sala y entra → ' .. name(top()))

    -- ── 4. sala ──────────────────────────────────────────────────────────
    st = top()
    local myRoom = st.currentRoom.id
    b1.c:send('leave_room', {})
    wait(0.3)
    b1.c:send('join_room', { id = myRoom, password = '1234' })
    waitFor(function() return #(st.currentRoom.players or {}) >= 2 end, 4)
    wait(0.8)
    check('entra', #(st.currentRoom.players or {}) >= 2, 'el bot entra en la sala')
    -- VOLVER en la sala lleva el foco a SALIR (no sale todavía)
    do
        local f0, a0 = st.focus, st.actionSel
        press('back', 0.15)
        local acts = st:_buildActions()
        local onLeave = acts[st.actionSel] and acts[st.actionSel].id == 'leave'
        check('sala_volver', onLeave and name(top()) == 'OnlineRoomState', ('VOLVER → foco en %s, sigue en %s'):format(
            tostring(acts[st.actionSel] and acts[st.actionSel].id), name(top())))
        st.focus, st.actionSel = f0, a0
    end
    shots('room')
    -- la DIFICULTAD: todas, con el selector, y el servidor la guarda
    local function diffId() return st.currentRoom.difficulty or 'none' end
    local seen, order = {}, { 'none' }
    for _, d in ipairs(Difficulty.ORDER) do order[#order + 1] = d end
    local ok = st.focusDifficulty and st:focusDifficulty()
    check('selector', ok == true, 'la sala tiene el selector de dificultad del host')
    for _ = 1, #order do
        -- (se espera la RESPUESTA del servidor, no un rato fijo: con la máquina cargada llegaba después)
        local was = diffId()
        press('nav_right', 0.1)
        waitFor(function() return diffId() ~= was and b1.room and (b1.room.difficulty or 'none') == diffId() end, 4)
        seen[diffId()] = true
    end
    local all = true
    for _, d in ipairs(order) do if not seen[d] then all = false end end
    check('dificultad', all, 'el host pasa por todas: ' .. table.concat(order, ', ') .. ' (el bot ve la misma)')
    local before = diffId()
    press('nav_left', 0.1)
    waitFor(function() return diffId() ~= before end, 4)
    check('izquierda', diffId() ~= before, ('a la izquierda vuelve atrás: %s → %s'):format(before, diffId()))
    for _ = 1, 8 do
        if diffId() == 'hard' then break end
        local was = diffId()
        press('nav_right', 0.1)
        waitFor(function() return diffId() ~= was end, 4)
    end
    shots('room_difficulty')
    -- menú de modo de juego
    st:_executeAction('gamemode'); wait(0.5)
    -- (la partida de esta prueba es nueva: solo el Valle Soleado; los demás, detrás y con candado)
    do
        local menu, P1 = st.modeMenu, 'assets/levels/valle_soleado.json'
        waitFor(function() return menu.catalog ~= nil end, 5)
        for i, m in ipairs(require('src/world/modes/Modes').list) do if m.id == 'race' then menu:_setTab(i) end end
        menu.focus = 'levels'
        local list = menu:levels()
        local sorted, wasLocked = true, false
        for _, l in ipairs(list) do
            local lk = menu:isLocked(l)
            if wasLocked and not lk then sorted = false end
            wasLocked = wasLocked or lk
        end
        local nLocked = 0
        for i, l in ipairs(list) do if menu:isLocked(l) then nLocked = nLocked + 1; if nLocked == 1 then menu.sel = i end end end
        local target = list[menu.sel]
        wait(0.4); shots('room_modes')
        local level0 = st.currentRoom.level
        press('confirm', 0.6)
        local stays = st.modeMenu == menu and st.currentRoom.level == level0
        for i, l in ipairs(list) do if l.path == P1 then menu.sel = i end end
        press('confirm', 0.3)
        waitFor(function() return st.currentRoom.level == P1 and st.currentRoom.mode == 'race' end, 4)
        check('candado', nLocked > 5 and sorted and menu:isLocked(target) and stays and st.modeMenu == nil and st.currentRoom.level == P1,
            ('%d de %d con candado, detrás de los abiertos=%s · confirmar uno cerrado (%s) no lo elige=%s · el abierto, sí: %s'):format(
            nLocked, #list, tostring(sorted), tostring(target and target.name), tostring(stays), tostring(st.currentRoom.level)))
        if st.modeMenu then st:_closeModeMenu() end
        wait(0.2)
    end
    -- menú de un jugador
    st.focus, st.playerSel = 'players', 2
    press('confirm', 0.3)
    check('jugador', st.sub == 'pmenu', 'el admin abre el menú de un jugador')
    shots('room_player')
    -- BLOQUEAR y DENUNCIAR (todos, no solo el admin): el nombre deja de verse; la denuncia llega y la segunda, "otra vez"
    do
        local Blocks = require 'src/network/Blocks'
        local target = st.currentRoom.players[2]
        local function pick(act)
            for i, it in ipairs(st.pmenu) do if it[3] == act then st.pmenuSel = i end end
            press('confirm', 0.4)
        end
        local hasItems = false
        for _, it in ipairs(st.pmenu) do if it[3] == 'block' then hasItems = true end end
        pick('block')
        local blocked = Blocks.has(target.name) and Blocks.show(target.name) ~= target.name
        local toasts = {}
        local realToast = Notify.toast
        Notify.toast = function(m, k) toasts[#toasts + 1] = m; return realToast(m, k) end
        press('confirm', 0.3); pick('report_player'); wait(0.5)
        press('confirm', 0.3); pick('report_player'); wait(0.5)
        Notify.toast = realToast
        local L = require 'src/core/Lang'
        local repOk = toasts[1] == L('room.reported') and toasts[2] == L('room.report_again')
        press('confirm', 0.3); pick('block')                        -- (desbloquear)
        local unblocked = not Blocks.has(target.name)
        check('bloquear', hasItems and blocked and repOk and unblocked, ('opciones=%s · bloqueado (se ve "%s")=%s · denuncia + "otra vez"=%s (%s) · desbloqueado=%s'):format(
            tostring(hasItems), tostring(Blocks.show(target.name)), tostring(blocked), tostring(repOk), table.concat(toasts, ' | '), tostring(unblocked)))
    end

    -- ── 5. la partida ────────────────────────────────────────────────────
    b1.c:send('set_ready', { ready = true })
    st:_executeAction('ready')
    waitFor(function() return st:_startBlocker() == nil end, 4)
    st:_executeAction('start')
    waitFor(function() return name(top()) == 'OnlineAdventureState' and top().localPaInit end, 8)
    check('partida', name(top()) == 'OnlineAdventureState', 'empieza la partida → ' .. name(top()))
    wait(1.5)
    local lv = top().level
    check('dific_part', lv and lv.difficulty == 'hard', 'la partida usa la dificultad elegida: ' .. tostring(lv and lv.difficulty))
    shots('game')
    -- el medidor de rendimiento, con la línea de la conexión cifrada (src/ui/PerfOverlay.lua)
    do
        local Settings = require 'src/core/Settings'
        Settings.showPerf = true; wait(1.5); shot('perf'); Settings.showPerf = false
        check('medidor', tostring(NC:secureLine()):match('^SEC %d+ ms · [%d.]+ ms/s$') ~= nil, tostring(NC:secureLine()))
    end
    press('pause', 0.4)
    shots('pause')
    press('pause', 0.3)

    -- ── 5b. ENTRAR A MIRAR una partida en marcha y VOLVER A ENTRAR tras un corte ──
    do
        local roomId = b1.room and b1.room.id
        local b3 = newBot('Bolita')
        waitFor(function() return b3.logged end, 4)
        b3.c:send('join_room', { id = roomId, password = '1234' })
        waitFor(function() return b3.init ~= nil end, 4)
        check('mirar', b3.init and b3.init.late == true and type(b3.init.rejoin) == 'string',
            ('entra con la partida en marcha: game_init=%s, mirando=%s %s'):format(tostring(b3.init ~= nil), tostring(b3.init and b3.init.late),
            b3.err and ('(error: ' .. tostring(b3.err.key or b3.err.msg) .. ')') or ''))
        local myIdx, token = top().myIdx, NC.rejoin and NC.rejoin.token
        NC:disconnect()                                              -- (se corta)
        wait(0.6)
        gStateMachine:change('online_error', { code = 'ERR_CONNECTION_LOST', msg = 'corte' })
        wait(0.3)
        local offered = top().canRejoin == true
        shots('rejoin_offer')
        press('confirm', 0.2)
        for k = 1, 10 do
            wait(0.5)
            if os.getenv('DBG') then print('  volver:', name(top()), top().connecting, top().auto, NC.rejoin and NC.rejoin.name, NC.connected, top().errorMsg) end
            if name(top()) == 'OnlineAdventureState' and top().localPaInit then break end
        end
        local back = name(top()) == 'OnlineAdventureState' and top().myIdx == myIdx and NC.rejoin and NC.rejoin.token == token
        check('volver', offered and back, ('ofrece volver=%s · de vuelta en la partida con su jugador (%s → %s)=%s'):format(
            tostring(offered), tostring(myIdx), tostring(top().myIdx), tostring(back)))
        -- (sale de la partida: dentro, el arnés manda entradas más rápido que el reloj y el servidor lo echa por flood
        -- mientras corren los bots de los récords; vuelve a la lista de donde entró — NC:toLobby —)
        NC:send('leave_room', {})
        waitFor(function() return name(top()) == 'OnlineHubState' end, 4)
    end

    -- ── 8b. EL ANFITRIÓN SOLO ELIGE LO QUE YA ABRIÓ; el invitado juega lo que elija (y el desafío del día, para todos) ──
    do
        for _, b in ipairs(bots) do b.c:disconnect() end
        wait(1)
        bots = {}
        local VALLE, PRADERA = 'assets/levels/valle_soleado.json', 'assets/levels/pradera_explosiva.json'
        local NEW = { 'ciudadela_cangrejos', 'jardin_gummies', 'valle_soleado' }       -- (lo que manda una partida nueva)
        local h, g = newBot('Novato', NEW), newBot('Veterano', { 'valle_soleado', 'pradera_explosiva' })
        waitFor(function() return h.logged and g.logged end, 4)
        h.c:send('create_room', { name = 'Novatos', isPublic = true, password = '', maxPlayers = 4 })
        waitFor(function() return h.room end, 3)
        -- (la sala nace con un nivel que puede elegir)
        local U = require 'src/story/OnlineUnlocks'
        local born = h.room and h.room.level ~= nil and U.isOpen(U.idOf(h.room.level), U.fromList(NEW))
        h.c:send('set_mode', { mode = 'race' })                        -- (sin nivel: el servidor pone uno suyo)
        waitFor(function() return h.room.mode == 'race' end, 3)
        born = born and h.room.level ~= nil and U.isOpen(U.idOf(h.room.level), U.fromList(NEW))
        h.c:send('set_mode', { mode = 'race', level = VALLE })
        waitFor(function() return h.room.level == VALLE end, 3)
        local function refused(ev, msg)
            h.err = nil; h.c:send(ev, msg); waitFor(function() return h.err ~= nil end, 3)
            return h.err ~= nil and h.err.key == 'srv.level_locked' and h.room.level == VALLE and h.room.mode == 'race'
        end
        local no1 = refused('set_mode', { mode = 'hunt', level = PRADERA })
        local no2 = refused('set_level', { level = PRADERA })
        g.c:send('join_room', { id = h.room.id })
        waitFor(function() return g.room end, 3)
        h.c:send('give_admin', { playerId = g.id })
        waitFor(function() return g.room and g.room.adminId == g.id end, 3)
        g.c:send('set_mode', { mode = 'hunt', level = PRADERA })
        waitFor(function() return h.room.level == PRADERA end, 3)
        local yes = h.room.level == PRADERA and h.room.mode == 'hunt'
        h.c:send('set_ready', { ready = true }); g.c:send('set_ready', { ready = true })
        waitFor(function() local n = 0; for _, p in ipairs(g.room.players) do if p.isReady then n = n + 1 end end; return n == 2 end, 3)
        g.c:send('start_game', {})
        waitFor(function() return h.inGame and g.inGame end, 5)
        local guest = h.inGame == true and h.room.level == PRADERA
        -- (ceder el admin no cambia el nivel ya elegido)
        g.c:send('give_admin', { playerId = h.id })
        waitFor(function() return h.room.adminId == h.id end, 3)
        local stays = h.room.adminId == h.id and h.room.level == PRADERA
        h.c:send('leave_room', {}); g.c:send('leave_room', {}); wait(0.4)
        h.room, h.inGame = nil, nil
        h.c:send('join_daily', {})
        waitFor(function() return h.room ~= nil end, 3)
        h.c:send('set_ready', { ready = true }); wait(0.2)
        h.c:send('start_game', {})
        waitFor(function() return h.inGame end, 4)
        check('bloqueo', born and no1 and no2 and yes and guest and stays and h.inGame == true,
            ('la sala nace con un nivel suyo=%s · uno cerrado: set_mode no=%s, set_level no=%s · quien lo abrió, sí=%s · el invitado lo juega=%s · sigue al ceder el admin=%s · el desafío del día=%s'):format(
            tostring(born), tostring(no1), tostring(no2), tostring(yes), tostring(guest), tostring(stays), tostring(h.inGame == true)))
    end

    -- ── 9. SALAS FLAPPY: una sala es de un juego; su lista, sus niveles y su modo, aparte ──
    do
        for _, b in ipairs(bots) do b.c:disconnect() end
        wait(1)
        bots = {}
        local V1, V2, P1 = 'assets/levels/valle_pilares_1.json', 'assets/levels/valle_pilares_2.json', 'assets/levels/pantano_1.json'
        local h, g = newBot('Volador', { 'valle_pilares_1', 'valle_pilares_2', 'valle_soleado' }), newBot('Aventurero')
        waitFor(function() return h.logged and g.logged end, 4)
        h.c:send('create_room', { name = 'Vuelos', isPublic = true, password = '', maxPlayers = 4, game = 'flappy' })
        g.c:send('create_room', { name = 'Aventuras', isPublic = true, password = '', maxPlayers = 4 })
        waitFor(function() return h.room and g.room end, 3)
        local R = h.room or {}
        check('f_sala', R.game == 'flappy' and R.mode == 'flight' and R.level == V1 and g.room.game == 'adventure' and g.room.mode == 'hunt',
            ('la Flappy: %s, %s en %s · la otra: %s, %s'):format(tostring(R.game), tostring(R.mode), tostring(R.level), tostring(g.room.game), tostring(g.room.mode)))
        local function list(game)
            h.list = nil; h.c:send('get_rooms', { game = game }); waitFor(function() return h.list end, 3)
            local n = {}
            for _, x in ipairs(h.list or {}) do n[#n + 1] = x.name end
            table.sort(n); return table.concat(n, ',')
        end
        local lf, la = list('flappy'), list('adventure')
        check('f_listas', lf == 'Vuelos' and la == 'Aventuras', ('cada una en su lista: «%s» y «%s»'):format(lf, la))
        local function refused(b, ev, msg, key)
            b.err = nil; b.c:send(ev, msg); waitFor(function() return b.err ~= nil end, 2)
            return b.err ~= nil and (not key or b.err.key == key)
        end
        h.c:send('set_mode', { mode = 'flight', level = V2 })
        waitFor(function() return h.room.level == V2 end, 3)
        local ok = h.room.level == V2
        local no1 = refused(h, 'set_mode', { mode = 'flight', level = P1 }, 'srv.stage_locked')
        h.c:send('set_mode', { mode = 'race', level = 'assets/levels/valle_soleado.json' })
        g.c:send('set_mode', { mode = 'flight', level = V1 })
        wait(0.6)
        check('f_elegir', ok and no1 and h.room.mode == 'flight' and h.room.level == V2 and g.room.mode == 'hunt' and g.room.level ~= V1,
            ('etapa abierta=%s · cerrada, no=%s · un modo del otro juego, no: %s / %s'):format(tostring(ok), tostring(no1), h.room.mode, g.room.mode))
        local function catalog(b)
            b.cat = nil; b.c:on('level_catalog', function(d) b.cat = d end)
            b.c:send('get_levels', {}); waitFor(function() return b.cat end, 4)
            local f, a = 0, 0
            for _, l in ipairs(b.cat and b.cat.levels or {}) do
                if require('src/flappy/Zones').find((l.path:match('([^/]+)%.json$'))) then f = f + 1 else a = a + 1 end
            end
            return f, a
        end
        local f1, a1 = catalog(h)
        local f2, a2 = catalog(g)
        check('f_catalogo', f1 == 24 and a1 == 0 and f2 == 0 and a2 > 10, ('Flappy: %d etapas y %d ajenos · Aventura: %d etapas y %d niveles'):format(f1, a1, f2, a2))
    end

    -- ── 5c. RÉCORDS y DESAFÍO DEL DÍA ────────────────────────────────────
    do
        local META = os.getenv('META')                                  -- (un nivel con la meta a 5 casillas)
        -- (la carrera TIENE que acabar: hasta 2026-12-07 pasaba con un récord viejo del disco y la carrera colgada — un bot
        -- nacía dentro de la pared, PlayerAdventure:unstickSides —)
        for _, b in ipairs(bots) do b.c:disconnect() end                -- (el servidor admite 4 conexiones por IP)
        wait(1)                                                         -- (siguen actualizándose: que la desconexión salga)
        bots = {}
        local b4, b5, b6 = newBot('Corre1'), newBot('Corre2'), newBot('Diario')
        waitFor(function() return b4.logged and b5.logged and b6.logged end, 4)
        b4.c:send('create_room', { name = 'Carrera', isPublic = true, password = '', maxPlayers = 4 })
        waitFor(function() return b4.room end, 3)
        b4.c:send('set_mode', { mode = 'race', level = META })
        b5.c:send('join_room', { id = b4.room.id })
        wait(0.5)
        b4.c:send('set_ready', { ready = true }); b5.c:send('set_ready', { ready = true })
        wait(0.3)
        b4.c:send('start_game', {})
        waitFor(function() return b4.inGame and b5.inGame end, 4)
        b4.run, b5.run = true, true
        -- (en segundos de VERDAD: el servidor simula a su ritmo — cuenta atrás y la carrera —, el arnés va más rápido)
        local t0 = love.timer.getTime()
        while not b4.ended and love.timer.getTime() - t0 < 20 do tick(); coroutine.yield() end
        b4.run, b5.run = false, false
        local got
        NC:on('records', function(d) got = d end)
        NC:send('get_records', {})
        waitFor(function() return got ~= nil end, 3)
        local entry
        for _, e in ipairs(got and got.index or {}) do if e.level == META then entry = e end end
        got = nil
        NC:send('get_records', { level = META })
        waitFor(function() return got ~= nil end, 3)
        local list = got and got.list or {}
        check('records', b4.ended and entry and entry.best and (entry.best.name == 'Corre1' or entry.best.name == 'Corre2') and #list >= 1 and list[1].name == entry.best.name,
            ('carrera terminada=%s · en el índice=%s (mejor %s %s) · top del nivel: %d marcas'):format(tostring(b4.ended), tostring(entry ~= nil),
            entry and entry.best and entry.best.name or '-', entry and entry.best and tostring(entry.best.time) or '-', #list))
        -- la pantalla de récords con lo que llegó (captura)
        do
            local index = { index = { { level = META, name = 'Prueba de récords', best = list[1] or { name = '?', time = 0 } },
                                      { level = 'x', name = 'Valle Soleado', best = { name = 'Gummy', time = 74.31 } } },
                            daily = { date = '2026-11-03', level = 'assets/levels/torre_viento.json', name = 'Torre del Viento',
                                      list = { { name = 'Diario', time = 95.2 }, { name = 'Prueba', time = 101.75 } } } }
            gStateMachine:change('online_records'); wait(0.6)          -- (desde el menú online)
            top():_onRecords(index); wait(0.3)
            shots('records')
            -- los de FLAPPY, por puntos (y lo que llegue de Aventura no se mezcla)
            local pts = {}
            for i = 1, 10 do pts[i] = { name = i == 3 and NC.myName or (i == 4 and 'MonstruoLargo16' or 'Piloto' .. i), score = 2475 - i * 137, hits = i } end
            gStateMachine:change('online_records', { game = 'flappy' }); wait(0.6)
            top():_onRecords(index)
            local clean = #(top().items or {}) == 0 or top().items[1].level ~= index.daily.level
            top():_onRecords({ game = 'flappy', index = { { level = 'v', name = 'Valle de los Pilares 1', best = pts[1] }, { level = 'o', name = 'El Armatoste', best = pts[2] } },
                daily = { date = '2026-12-24', level = 'p', name = 'El Pantano 1', list = pts } })
            wait(0.3)
            shots('flappy_records')
            local rs = top()
            rs:_back(); wait(0.6)
            check('f_records', clean and rs.game == 'flappy' and name(top()) == 'OnlineMenuState' and top().game == 'flappy' and top().list.selected == 3,
                ('no se mezclan con los de Aventura=%s · VOLVER → el menú de Flappy=%s'):format(tostring(clean), tostring(name(top()) == 'OnlineMenuState' and top().game)))
        end
        -- el desafío EN SOLITARIO: una sala de uno, privada y fuera de las listas, con el nivel del día; no se cambia
        -- y se empieza solo
        b6.c:send('join_daily', {})
        waitFor(function() return b6.room ~= nil end, 3)
        local r = b6.room or {}
        b6.err = nil
        b6.c:send('set_mode', { mode = 'koth' })
        waitFor(function() return b6.err ~= nil end, 4)
        local fixed = b6.err and b6.err.key == 'srv.daily_fixed'
        b5.list = nil; b5.c:send('get_rooms', { daily = true })
        waitFor(function() return b5.list ~= nil end, 3)
        local hidden = true
        for _, x in ipairs(b5.list or {}) do if x.id == r.id then hidden = false end end
        b6.c:send('set_ready', { ready = true }); wait(0.2)
        b6.c:send('start_game', {})
        waitFor(function() return b6.inGame end, 4)
        check('diario', r.daily ~= nil and r.solo == true and r.maxPlayers == 1 and r.isPublic == false and r.level ~= nil
            and r.mode == 'race' and fixed and hidden and b6.inGame == true,
            ('solitario %s en %s (%s) · de %s, privada=%s · fuera de las listas=%s · no se cambia=%s · empieza solo=%s'):format(
            tostring(r.daily), tostring(r.level), tostring(r.mode), tostring(r.maxPlayers), tostring(r.isPublic == false),
            tostring(hidden), tostring(fixed), tostring(b6.inGame)))
        -- el CLUB DEL DÍA: create_room { daily } → Carrera en el nivel de hoy; sale en SU lista y no en la normal
        b6.c:send('leave_room', {}); wait(0.4)
        b6.room = nil
        b6.c:send('create_room', { name = 'Club de Diario', isPublic = true, password = '', maxPlayers = 4, daily = true })
        waitFor(function() return b6.room ~= nil end, 3)
        local c = b6.room or {}
        local inClub, inNormal = false, false
        b5.list = nil; b5.c:send('get_rooms', { daily = true }); waitFor(function() return b5.list ~= nil end, 3)
        for _, x in ipairs(b5.list or {}) do if x.id == c.id then inClub = true elseif not x.daily then inNormal = true end end
        local clubOnlyDaily = not inNormal
        b5.list = nil; b5.c:send('get_rooms', {}); waitFor(function() return b5.list ~= nil end, 3)
        local leaked = false
        for _, x in ipairs(b5.list or {}) do if x.daily then leaked = true end end
        check('club', c.daily ~= nil and c.mode == 'race' and c.level == r.level and not c.solo and inClub and clubOnlyDaily and not leaked,
            ('sala del club %s en %s (%s) · en la lista del club=%s (solo del club=%s) · se cuela en la normal=%s'):format(
            tostring(c.daily), tostring(c.level), tostring(c.mode), tostring(inClub), tostring(clubOnlyDaily), tostring(leaked)))
        -- el desafío de FLAPPY: una etapa de la campaña, en Vuelo limpio; empieza solo aunque no la haya abierto; su club, en su lista
        local FZ = require 'src/flappy/Zones'
        local function stageOf(room) local z, k = FZ.find((tostring(room.level):match('([^/]+)%.json$'))); return z and k <= 3 end
        b5.c:send('leave_room', {}); wait(0.4); b5.room, b5.inGame = nil, nil
        b5.c:send('join_daily', { game = 'flappy' })
        waitFor(function() return b5.room ~= nil end, 3)
        local fr = b5.room or {}
        b5.c:send('set_ready', { ready = true }); wait(0.2); b5.c:send('start_game', {})
        waitFor(function() return b5.inGame end, 5)
        check('f_diario', fr.game == 'flappy' and fr.mode == 'flight' and fr.solo == true and fr.daily == r.daily and stageOf(fr) and b5.inGame == true,
            ('solitario en %s (%s), empieza solo=%s'):format(tostring(fr.level), tostring(fr.mode), tostring(b5.inGame)))
        b5.c:send('leave_room', {}); wait(0.4); b5.room = nil
        b5.c:send('create_room', { name = 'Club volador', isPublic = true, password = '', maxPlayers = 4, daily = true, game = 'flappy' })
        waitFor(function() return b5.room ~= nil end, 3)
        local fc = b5.room or {}
        local function has(q) b4.list = nil; b4.c:send('get_rooms', q); waitFor(function() return b4.list ~= nil end, 3)
            for _, x in ipairs(b4.list or {}) do if x.id == fc.id then return true end end return false end
        local l1, l2, l3 = has({ daily = true, game = 'flappy' }), has({ daily = true }), has({ game = 'flappy' })
        check('f_club', fc.game == 'flappy' and fc.mode == 'flight' and fc.level == fr.level and not fc.solo and l1 and not l2 and not l3,
            ('en %s · en su lista=%s · en la del club de Aventura=%s · en la normal=%s'):format(tostring(fc.level), tostring(l1), tostring(l2), tostring(l3)))
    end

    -- ── 5d. LAS PANTALLAS DEL DESAFÍO: su menú (solitario · club), la lista del club y sus salas (solo LISTO / EMPEZAR /
    --        SALIR); al salir se vuelve de donde se entró ──
    do
        if os.getenv('DBG') then print('  5d: conectado', NC:isConnected()) end
        gStateMachine:change('online_daily'); wait(0.8)
        local atDaily = name(top()) == 'OnlineDailyState'
        shots('daily')
        local function ids()
            local out = {}
            for _, a in ipairs(top():_buildActions()) do out[#out + 1] = a.id end
            return table.concat(out, ',')
        end
        -- en solitario
        top().list.selected = 1
        press('confirm', 0.1)
        waitFor(function() return name(top()) == 'OnlineRoomState' and top().currentRoom.solo end, 4)
        if os.getenv('DBG') then print('  5d: solitario', name(top())) end
        local st = top()
        if name(st) ~= 'OnlineRoomState' then error('d_solo: no llega a la sala en solitario (' .. name(st) .. ')') end
        wait(0.8)
        local soloIds = ids()
        st:_executeAction('ready')
        waitFor(function() return st:_startBlocker() == nil end, 4)      -- (la respuesta del servidor)
        local blocker = st:_startBlocker()
        shots('daily_solo')
        st:_executeAction('leave')
        waitFor(function() return name(top()) == 'OnlineDailyState' end, 4)
        local backSolo = name(top()) == 'OnlineDailyState'
        check('d_solo', atDaily and soloIds == 'ready,start,leave' and blocker == nil and backSolo,
            ('menú del desafío=%s · botones: %s · se puede empezar solo=%s · SALIR → menú del desafío=%s'):format(
            tostring(atDaily), soloIds, tostring(blocker == nil), tostring(backSolo)))
        -- el club: su lista (con la sala del bot), crear una y su sala
        wait(0.6)
        top().list.selected = 2
        press('confirm', 0.1)
        waitFor(function() return name(top()) == 'OnlineHubState' end, 4)
        local hub = top()
        waitFor(function() return #hub.roomList >= 1 end, 4)
        wait(0.6)
        local onlyClub = hub.daily == true and #hub.roomList >= 1
        for _, x in ipairs(hub.roomList) do if not x.daily then onlyClub = false end end
        shots('daily_hub')
        NC:send('create_room', { name = 'Mi club', isPublic = true, password = '', maxPlayers = 4, daily = true })
        waitFor(function() return name(top()) == 'OnlineRoomState' end, 4)
        st = top(); wait(0.8)
        local clubIds = ids()
        shots('daily_room')
        st:_executeAction('leave')
        waitFor(function() return name(top()) == 'OnlineHubState' end, 4)
        local backClub = name(top()) == 'OnlineHubState' and top().daily == true
        wait(0.6)
        top():_leave(); wait(0.8)
        local backMenu = name(top()) == 'OnlineDailyState'
        check('d_club', onlyClub and clubIds == 'ready,start,leave' and backClub and backMenu,
            ('lista del club (solo sus salas: %d)=%s · botones: %s · SALIR → lista del club=%s · VOLVER → menú del desafío=%s'):format(
            #hub.roomList, tostring(onlyClub), clubIds, tostring(backClub), tostring(backMenu)))
        -- lo mismo en FLAPPY: solitario y club, y al salir se vuelve al desafío y a la lista de Flappy
        gStateMachine:change('online_daily', { game = 'flappy' }); wait(0.8)
        shots('flappy_daily')
        press('confirm', 0.1)
        waitFor(function() return name(top()) == 'OnlineRoomState' end, 4)
        st = top(); wait(0.6)
        local fSolo = name(st) == 'OnlineRoomState' and st.currentRoom.solo and st.currentRoom.game == 'flappy' and ids() == 'ready,start,leave'
        shots('flappy_daily_solo')
        st:_executeAction('leave')
        waitFor(function() return name(top()) == 'OnlineDailyState' end, 4)
        local fb = name(top()) == 'OnlineDailyState' and top().game == 'flappy'
        wait(0.6); top().list.selected = 2; press('confirm', 0.1)
        waitFor(function() return name(top()) == 'OnlineHubState' end, 4)
        waitFor(function() return #top().roomList >= 1 end, 4)
        wait(0.4)
        local fh = top().daily and top().game == 'flappy' and #top().roomList == 1 and top().roomList[1].name == 'Club volador'
        shots('flappy_daily_hub')
        top():_leave(); wait(0.8)
        local fm = name(top()) == 'OnlineDailyState' and top().game == 'flappy'
        top():_back(); wait(0.8)
        fm = fm and name(top()) == 'OnlineMenuState' and top().game == 'flappy' and top().list.selected == 2
        check('f_desafio', fSolo and fb and fh and fm, ('sala en solitario=%s · SALIR → su menú=%s · lista de su club=%s · VOLVER, dos veces → el menú de Flappy=%s'):format(
            tostring(fSolo), tostring(fb), tostring(fh), tostring(fm)))
    end

    -- ── 9b. LA SALA FLAPPY EN PANTALLA: elegir la etapa por zonas, con candado lo que no se abrió ──
    do
        wait(0.6)
        gStateMachine:change('online_hub', { game = 'flappy' }); wait(0.6)
        NC:send('create_room', { name = 'Mis vuelos', isPublic = true, password = '', maxPlayers = 4, game = 'flappy' })
        waitFor(function() return name(top()) == 'OnlineRoomState' end, 4)
        st = top()
        -- (en segundos de VERDAD: el servidor no repite el catálogo antes de 2 s)
        do local t0 = love.timer.getTime(); while not st.catalog and love.timer.getTime() - t0 < 6 do tick(); coroutine.yield() end end
        local catalog = st.catalog ~= nil
        wait(0.8)
        local born = st.currentRoom.level
        shots('flappy_room')
        st:_executeAction('gamemode'); wait(0.4)
        local menu, U, Z = st.modeMenu, require 'src/story/OnlineUnlocks', require 'src/flappy/Zones'
        waitFor(function() return #menu:levels() > 0 end, 5)
        local good, open, total = #menu.tabs == Z.count(), 0, 0
        for z = 1, Z.count() do
            menu:_setTab(z)
            local ids = {}
            for _, l in ipairs(menu:levels()) do
                ids[#ids + 1] = U.idOf(l.path); total = total + 1
                if not menu:isLocked(l) then open = open + 1 end
            end
            if table.concat(ids, ',') ~= table.concat(Z.get(z).stages, ',') .. ',' .. Z.get(z).boss then good = false end
            local last = menu:levels()[#ids]
            if not last or menu:_cardName(last) ~= require('src/core/Lang').bossName(last.bossTypes[1], {}) then good = false end   -- (el jefe, por su nombre)
        end
        menu:_setTab(2); menu.focus = 'levels'; wait(0.6); shots('flappy_stages')
        press('confirm', 0.4)                                            -- (El Pantano 1: con candado)
        local stays = st.modeMenu == menu and st.currentRoom.level == born
        -- EL MODO, en el panel de debajo: abajo desde las zonas, izquierda y derecha; la etapa del jefe solo sale en el suyo
        menu:_setTab(1); menu.focus = 'tabs'; press('nav_down', 0.2)
        local f1, m1 = menu.focus, menu:mode().id
        press('nav_right', 0.4); shots('flappy_mode')
        local m2, n2 = menu:mode().id, #menu:levels()
        press('nav_down', 0.2); press('confirm', 0.4)
        local r2 = st.currentRoom.mode
        shots('flappy_room_last')
        st:_executeAction('gamemode'); wait(0.4)
        local again = st.modeMenu
        waitFor(function() return #again:levels() > 0 end, 5)
        local m3 = again:mode().id
        again:touch(WINDOW_W / 2 + 110, 220)                              -- (con el dedo: la flecha izquierda del botón)
        local m4, still = again:mode().id, st.modeMenu == again
        menu = again
        check('f_modo', f1 == 'mode' and m1 == 'flight' and m2 == 'last' and n2 == 3 and r2 == 'last' and m3 == 'last' and m4 == 'flight' and still,
            ('foco %s: %s → %s (%d etapas) · la sala: %s · al volver a abrir: %s · con el dedo: %s'):format(f1, m1, m2, n2, r2, m3, m4))
        menu:_setTab(1); menu.focus, menu.sel = 'levels', 4; wait(0.4); shots('flappy_stages_boss'); menu.sel = 1; wait(0.4); shots('flappy_stages_1')
        press('confirm', 0.3)
        check('f_etapas', catalog and good and total == 24 and open == 1 and stays and st.modeMenu == nil and born == 'assets/levels/valle_pilares_1.json',
            ('una pestaña por zona con sus etapas en orden=%s · %d etapas, %d abierta con una partida nueva · con candado no se elige=%s · la sala nace en %s'):format(
            tostring(good), total, open, tostring(stays), tostring(born)))
        st:_executeAction('leave')
        waitFor(function() return name(top()) == 'OnlineHubState' end, 4)
        check('f_salir', name(top()) == 'OnlineHubState' and top().game == 'flappy', 'SALIR vuelve a la lista de salas Flappy')
    end

    -- ── 6. resultados y error ────────────────────────────────────────────
    NC:disconnect()
    for _, b in ipairs(bots) do b.c:disconnect() end
    wait(0.3)
    gStateMachine:change('online_results', { room = { name = 'Mi sala' }, results = { mode = 'race', reason = 'all_finished',
        entries = {
            { id = 1, name = 'Prueba', color = { 1, 0.85, 0.2 }, score = 1200, finished = true, place = 1, time = 61.2, winner = true },
            { id = 2, name = 'Gummy', color = { 0.3, 0.8, 1 }, score = 800, finished = true, place = 2, time = 70.5 },
            { id = 3, name = 'Crabby', color = { 1, 0.4, 0.4 }, score = 300, place = 3 },
            { id = 4, name = 'Bolita', color = { 0.5, 1, 0.5 }, score = 0, place = 4, out = true } } } })
    wait(4)
    shots('results')
    gStateMachine:change('online_results', { room = { name = 'Mis vuelos' }, results = { mode = 'flight', reason = 'all_finished',
        entries = {
            { id = 1, name = 'Prueba', color = { 1, 0.85, 0.2 }, score = 1225, finished = true, hits = 0, cages = 2, winner = true },
            { id = 2, name = 'MonstruoLargo16', color = { 0.3, 0.8, 1 }, score = 800, finished = true, hits = 3, cages = 1 },
            { id = 3, name = 'Crabby', color = { 1, 0.4, 0.4 }, score = 300, finished = true, hits = 5, cages = 0 },
            { id = 4, name = 'Bolita', color = { 0.5, 1, 0.5 }, score = 450, out = true, hits = 12, cages = 1 } } } })
    wait(4)
    shots('flappy_results')
    gStateMachine:change('online_results', { room = { name = 'Mis vuelos' }, results = { mode = 'last', reason = 'last_standing',
        entries = {
            { id = 1, name = 'Prueba', color = { 1, 0.85, 0.2 }, score = 60, hits = 1, hp = 2, winner = true },
            { id = 2, name = 'MonstruoLargo16', color = { 0.3, 0.8, 1 }, score = 20, out = true, hits = 3, hp = 0, air = 48.4 },
            { id = 3, name = 'Crabby', color = { 1, 0.4, 0.4 }, score = 0, out = true, hits = 1, hp = 0, air = 12.1 } } } })
    wait(4)
    shots('last_results')
    gStateMachine:change('online_results', { room = { name = 'Mis vuelos' }, results = { mode = 'crown', reason = 'all_finished',
        entries = {
            { id = 1, name = 'Prueba', color = { 1, 0.85, 0.2 }, score = 645, finished = true, hits = 1, crown = 41.3, winner = true },
            { id = 2, name = 'MonstruoLargo16', color = { 0.3, 0.8, 1 }, score = 380, finished = true, hits = 3, crown = 22 },
            { id = 3, name = 'Crabby', color = { 1, 0.4, 0.4 }, score = 25, out = true, hits = 6, crown = 0 } } } })
    wait(4)
    shots('crown_results')
    gStateMachine:change('online_error', { code = 'ERR_SERVER_UNREACHABLE', msg = require('src/core/Lang')('err.unreachable') })
    wait(0.6)
    shots('error')

    print(fails == 0 and 'TODO OK' or ('FALLAN %d'):format(fails))
    print('capturas: ' .. love.filesystem.getSaveDirectory() .. '/online_*.png')
    love.event.quit(fails == 0 and 0 or 1)
end

function love.load(a)
    gameLoad(a)
    for _, cb in ipairs({ 'mousemoved', 'mousepressed', 'mousereleased', 'wheelmoved', 'touchpressed', 'touchmoved', 'touchreleased', 'focus' }) do love[cb] = function() end end
    love.audio.setVolume(0)
    realInput = Input
    NC = require 'src/network/NetworkClient'
    Difficulty = require 'src/core/Difficulty'
    co = coroutine.create(run)
end

function love.update()
    if wantShot or not co or coroutine.status(co) == 'dead' then return end
    local ok, err = coroutine.resume(co)
    if not ok then print('Error: ' .. tostring(err)); print(debug.traceback(co)); love.event.quit(1) end
end

function love.draw()
    gameDraw()
    if wantShot then
        local n = wantShot
        love.graphics.captureScreenshot(function(img) img:encode('png', 'online_' .. n .. '.png'); wantShot = nil end)
        wantShot = false
    end
end
