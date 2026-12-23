-- tools/tests/touch_layout — controles táctiles (src/ui/TouchControls.lua) en
-- pantallas de móvil y tableta de distintos tamaños y proporciones:
--   dentro     la cruceta y el botón de salto caben enteros en la pantalla
--   separados  no se tocan entre sí
--   hud        no pisan el HUD de arriba (tiempo/puntos, vidas, pausa) ni la
--              antena de ping (abajo en el centro con controles táctiles)
--   grandes    la cruceta mide ≥ 32 % del alto de la pantalla y el salto ≥ 25 % (0.5.352: más grandes)
--   zonas      un dedo en el centro de cada brazo / del botón da esa acción, y
--              una diagonal abajo-izq da agachado + izquierda
--   correr     (0.5.352) la cruceta A FONDO a un lado corre; en el brazo, anda; en los niveles Flappy no corre; a
--              fondo + el salto a la vez, las dos cosas
--   toques     (0.6.16) ningún salto perdido con el dedo: un toque más corto que un fotograma salta, y tocar con otro
--              dedo mientras el primero sigue puesto, también; mantener no repite; fuera del nivel no se guarda
--   pulsadas   (0.6.16) lo mismo con teclas y botones (input.lua: Input.event)
--   teclas     (0.6.16) TECLAS A SU GUSTO (src/core/Bindings.lua): cambiar una, la que ya era de otra se intercambia,
--              ninguna acción sin tecla, las reservadas no, los menús no cambian, el rótulo la sigue, guardar y leer
-- Cada pantalla, con la vista PANORÁMICA de un jugador (src/ui/View.lua: el ancho lógico sigue a la pantalla; los
-- controles van encima del juego) y con la FIJA a 1280×720 (en línea: bandas negras). La rejilla, la panorámica.
-- Guarda <save>/touch_layout.png: una rejilla con cada pantalla (bandas negras,
-- área del juego, HUD de referencia y los controles de verdad).
--
--   tools/tests/run.sh touch_layout
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
Input = { isMobile = true, lastDevice = 'touch', VirtualPad = { down = {}, pressed = {} } }
local TC = require 'src/ui/TouchControls'
local PingIcon = require 'src/ui/PingIcon'

-- (ancho, alto) en píxeles de pantalla
local SCREENS = {
    { 2400, 1080, '20:9' }, { 2340, 1080, '19.5:9' }, { 2160, 1080, '18:9' },
    { 1920, 1080, '16:9' }, { 1280, 720, '16:9 pequeño' }, { 1600, 720, '20:9 pequeño' },
    { 2048, 1536, 'tableta 4:3' }, { 2560, 1600, 'tableta 16:10' },
}

local function adaptiveW(sw, sh) return math.floor(720 * math.max(4 / 3, math.min(21 / 9, sw / sh))) end

local fails = 0
local function check(name, ok, msg)
    print(('%-10s %s  %s'):format(name, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end
local function overlap(a, b) return a.x < b.x + b.w and a.x + a.w > b.x and a.y < b.y + b.h and a.y + a.h > b.y end

-- Rectángulos del HUD (lógicos 1280x720) que no se pueden tapar
local function hudRects()
    return {
        { x = 16, y = 12, w = 520, h = 170, n = 'tiempo/puntos' },
        { x = WINDOW_W - 280, y = 12, w = 264, h = 80, n = 'vidas' },
        { x = WINDOW_W - 76, y = 76, w = 56, h = 56, n = 'pausa' },
        { x = WINDOW_W / 2 - 110, y = WINDOW_H - 60, w = 220, h = 50, n = 'ping' },
    }
end

function love.load()
    FONT_SMALL = love.graphics.newFont('assets/fonts/PressStart2P.ttf', 10)
    local ok = { dentro = true, separados = true, hud = true, grandes = true, zonas = true, especial = true }
    local notes = {}
    local COLS, CW, CH = 4, 480, 300
    local canvas = love.graphics.newCanvas(COLS * CW, math.ceil(#SCREENS / COLS) * CH)
    love.graphics.setCanvas(canvas); love.graphics.clear(0.1, 0.1, 0.12, 1); love.graphics.setCanvas()
    local runs = {}
    for i, S in ipairs(SCREENS) do runs[#runs + 1] = { i, S, true } end           -- (panorámica: se dibuja)
    for i, S in ipairs(SCREENS) do runs[#runs + 1] = { i, S, false } end          -- (fija 1280×720)
    for _, R in ipairs(runs) do
        local i, S, wide = R[1], R[2], R[3]
        local sw, sh = S[1], S[2]
        WINDOW_W = wide and adaptiveW(sw, sh) or 1280
        S = { sw, sh, S[3] .. (wide and '' or ' (16:9)') }
        local L = TC.layout(sw, sh)
        local pad = { x = L.padX - L.padW / 2, y = L.padY - L.padW / 2, w = L.padW, h = L.padW }
        local jmp = { x = L.jumpX - L.jumpW / 2, y = L.jumpY - L.jumpW / 2, w = L.jumpW, h = L.jumpW }
        local gx, gy, gw, gh, gs = TC.gameRect(sw, sh)
        local function toScreen(r) return { x = gx + r.x * gs, y = gy + r.y * gs, w = r.w * gs, h = r.h * gs, n = r.n } end
        -- dentro
        for _, r in ipairs({ pad, jmp }) do
            if r.x < 0 or r.y < 0 or r.x + r.w > sw or r.y + r.h > sh then ok.dentro = false; notes[#notes + 1] = S[3] .. ' fuera' end
        end
        if overlap(pad, jmp) then ok.separados = false; notes[#notes + 1] = S[3] .. ' se tocan' end
        for _, h in ipairs(hudRects()) do
            local hs = toScreen(h)
            for _, r in ipairs({ pad, jmp }) do
                if overlap(r, hs) then ok.hud = false; notes[#notes + 1] = S[3] .. ' pisa ' .. h.n end
            end
        end
        if L.padW < 0.32 * sh or L.jumpW < 0.25 * sh then ok.grandes = false; notes[#notes + 1] = S[3] .. ' pequeños' end
        -- zonas: dedos en los brazos, el botón y la diagonal
        local armOff = L.padW * 0.36
        local function rd(x, y) return TC.read(L, { { x, y } }) end
        local a, b, c, d, e = rd(L.padX - armOff, L.padY), rd(L.padX + armOff, L.padY), rd(L.padX, L.padY + armOff),
                              rd(L.jumpX, L.jumpY), rd(L.padX - armOff * 0.8, L.padY + armOff * 0.8)
        if not (a.l and not a.d and b.r and c.d and not c.l and d.j and e.d and e.l) then
            ok.zonas = false; notes[#notes + 1] = S[3] .. ' zonas'
        end
        -- el botón EXTRA (linterna en niveles a oscuras, ATAQUE ESPECIAL en niveles Flappy): dentro, sin tocar la
        -- cruceta ni el salto, y tocarlo dispara el especial (no salta)
        local ex = { x = L.lightX - L.lightW / 2, y = L.lightY - L.lightW / 2, w = L.lightW, h = L.lightW }
        local tap = TC.read(L, { { L.lightX, L.lightY } }, 'special')
        local jumpTap = TC.read(L, { { L.jumpX, L.jumpY } }, 'special')
        if ex.x < 0 or ex.y < 0 or ex.x + ex.w > sw or ex.y + ex.h > sh or overlap(ex, pad) or overlap(ex, jmp)
           or not tap.x or tap.j or not jumpTap.j or jumpTap.x then
            ok.especial = false; notes[#notes + 1] = S[3] .. ' especial'
        end
        -- CORRER (0.5.352): la cruceta a fondo a un lado corre (y va hacia allí); en el brazo anda; sin correr en los
        -- niveles Flappy; a fondo y el salto a la vez, las dos cosas (cada pulgar lo suyo)
        local far = L.padW * 0.55
        local fl, fr = TC.read(L, { { L.padX - far, L.padY } }, nil, true), TC.read(L, { { L.padX + far, L.padY } }, nil, true)
        local walk = TC.read(L, { { L.padX + armOff, L.padY } }, nil, true)
        local flap = TC.read(L, { { L.padX + far, L.padY } }, nil, false)
        local both = TC.read(L, { { L.padX + far, L.padY }, { L.jumpX, L.jumpY } }, nil, true)
        if not (fl.l and fl.rn and fr.r and fr.rn and not fr.j) or not (walk.r and not walk.rn)
           or not (flap.r and not flap.rn) or not (both.r and both.rn and both.j) then
            ok.correr = false; notes[#notes + 1] = S[3] .. ' correr'
        end
        -- dibujo (reducido) para la rejilla
        if wide then
        local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
        local k = math.min((CW - 10) / sw, (CH - 24) / sh)
        love.graphics.setCanvas(canvas)
        love.graphics.push()
        love.graphics.translate(col * CW + 5, row * CH + 20)
        love.graphics.scale(k, k)
        love.graphics.setColor(0, 0, 0, 1); love.graphics.rectangle('fill', 0, 0, sw, sh)
        love.graphics.setColor(0.45, 0.62, 0.8, 1); love.graphics.rectangle('fill', gx, gy, gw, gh)
        for _, h in ipairs(hudRects()) do
            local hs = toScreen(h)
            love.graphics.setColor(1, 0.9, 0.2, 0.5); love.graphics.rectangle('fill', hs.x, hs.y, hs.w, hs.h)
        end
        TC.draw(L, { l = false, r = (i % 2 == 1), d = (i % 2 == 0), j = (i % 3 == 0), rn = (i % 2 == 1) }, nil,
                (i % 2 == 0) and 'special' or 'light', i % 2 == 1)
        love.graphics.pop()
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.setFont(FONT_SMALL)
        love.graphics.print(('%s %dx%d'):format(S[3], sw, sh), col * CW + 5, row * CH + 4)
        love.graphics.setCanvas()
        end
    end
    WINDOW_W = 1280
    check('dentro', ok.dentro, #SCREENS .. ' pantallas')
    check('separados', ok.separados, 'cruceta y salto no se tocan')
    check('correr', ok.correr ~= false, 'la cruceta a fondo corre, en el brazo anda, en Flappy no corre; a fondo + salto, las dos')
    check('hud', ok.hud, 'no pisan tiempo/puntos, vidas, pausa ni ping' .. (#notes > 0 and (': ' .. table.concat(notes, ', ')) or ''))
    check('grandes', ok.grandes, 'cruceta ≥ 32 % del alto, salto ≥ 25 %')
    check('zonas', ok.zonas, 'brazos, botón y diagonal abajo-izq')
    check('especial', ok.especial, 'el botón extra (linterna / ataque especial) dentro, sin tocar cruceta ni salto, y tocarlo dispara el especial')
    -- DISPOSICIÓN PROPIA (0.5.207, docs/design/touch-editor.md: el editor de los controles táctiles): sitio y tamaño de cada
    -- botón como fracciones de la pantalla; cada uno responde ALLÍ (y no donde estaba); la cruceta se desliza; colocarla
    -- la deja dentro, bajo la franja del HUD y sin pisarse
    do
        local okC, okZ, okL, okA, why = true, true, true, true, {}
        local custom = { pad = { 0.75, 0.72, 1.2 }, jump = { 0.18, 0.78, 0.8 }, extra = { 0.52, 0.62, 1 }, alpha = 0.5, moved = true }
        for _, S in ipairs({ { 2400, 1080 }, { 1280, 720 }, { 2048, 1536 } }) do
            local sw, sh = S[1], S[2]
            local D = TC.layout(sw, sh)
            local L = TC.layout(sw, sh, custom)
            if not (L.custom and math.abs(L.padX - 0.75 * sw) < 2 and math.abs(L.jumpY - 0.78 * sh) < 2 and L.padPx > D.padPx and L.jumpPx < D.jumpPx) then
                okC = false; why[#why + 1] = sw .. ' sitio/tamaño'
            end
            if L.alpha ~= 0.5 then okA = false end
            local arm = L.padW * 0.36
            local function rd(x, y) return TC.read(L, { { x, y } }, 'light', true) end
            local r1, r2, j1, old = rd(L.padX + arm, L.padY), rd(L.padX - arm, L.padY), rd(L.jumpX, L.jumpY), rd(D.padX - D.padW * 0.36, D.padY)
            local ru, ex = rd(L.padX + L.padW * 0.55, L.padY), rd(L.lightX, L.lightY)
            if not (r1.r and r2.l and not r1.rn and j1.j and not j1.l and ru.rn and ru.r and ex.f and not old.l) then okZ = false; why[#why + 1] = sw .. ' zonas' end
            -- colocar: fuera de la pantalla, en la franja del HUD y unos encima de otros → dentro, debajo y separados
            local bad = { pad = { -0.5, 0.0, 1.6 }, jump = { 1.4, 0.75, 1.6 }, extra = { 1.4, 0.75, 1 } }
            local C = TC.layout(sw, sh, TC.clampLayout(bad, sw, sh))
            local list = TC.buttons(C, 'light')
            for i, a in ipairs(list) do
                if a.x - a.r < 0 or a.x + a.r > sw or a.y + a.r > sh or a.y - a.r < sh * TC.TOP_FRAC - 1 then okL = false; why[#why + 1] = sw .. ' ' .. a.key .. ' fuera' end
                for j = i + 1, #list do
                    local b = list[j]
                    if (a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 < (a.r + b.r) ^ 2 - 1 then okL = false; why[#why + 1] = sw .. ' ' .. a.key .. '/' .. b.key end
                end
            end
        end
        check('propia', okC and okA, 'la disposición propia pone cada botón en su sitio, con su tamaño y la opacidad' .. (#why > 0 and (': ' .. table.concat(why, ', ')) or ''))
        check('propia_zonas', okZ, 'cada botón responde donde está ahora (no donde estaba); la cruceta a los dos lados')
        check('colocar', okL, 'colocados: dentro, bajo la franja del HUD y sin pisarse')
    end
    -- TOQUES: los eventos (TC.tap) y los dedos puestos (love.touch), como en el juego
    do
        local fingers = {}
        local realG, realP, realD = love.touch.getTouches, love.touch.getPosition, love.graphics.getDimensions
        love.touch.getTouches = function() local l = {}; for id in pairs(fingers) do l[#l + 1] = id end; return l end
        love.touch.getPosition = function(id) return fingers[id][1], fingers[id][2] end
        love.graphics.getDimensions = function() return 1280, 720 end
        local L = TC.layout(1280, 720)
        local VP = Input.VirtualPad
        local function frame(on) VP.pressed = {}; TC.update(on ~= false, nil, true); return VP.pressed.jump == true end
        frame()
        TC.tap(L.jumpX, L.jumpY)                                   -- (tocó y soltó entre dos fotogramas: ya no hay dedo)
        check('toques', frame() and not frame(), 'un toque más corto que un fotograma salta, una vez')
        fingers.a = { L.jumpX, L.jumpY }; TC.tap(L.jumpX, L.jumpY)
        local one, held = frame(), frame()
        fingers.b = { L.jumpX + 20, L.jumpY }; TC.tap(L.jumpX + 20, L.jumpY)
        check('toques', one and not held and frame() and not frame(), 'otro dedo con el primero puesto salta; mantener no repite')
        fingers = {}
        frame(); TC.tap(L.padX, L.padY + L.padW * 0.36); frame()
        check('toques', VP.pressed.crouch == true and not VP.pressed.jump, 'un toque corto en ABAJO de la cruceta: abajo')
        TC.tap(L.jumpX, L.jumpY); frame(false)
        check('toques', not frame(), 'tocar con los controles apagados no salta después')
        love.touch.getTouches, love.touch.getPosition, love.graphics.getDimensions = realG, realP, realD
    end
    -- PULSADAS: input.lua de verdad, con un teclado simulado
    do
        local I = require 'input'
        local down = {}
        local realK = love.keyboard.isDown
        love.keyboard.isDown = function(k) return down[k] == true end
        I.load(); I.update(1 / 60)
        I.event('key:space'); I.update(1 / 60)
        local short = I.pressed('jump') and I.pressed('flap')
        I.update(1 / 60)
        check('pulsadas', short and not I.pressed('jump'), 'una tecla pulsada y soltada en el mismo fotograma cuenta, una vez')
        down.space = true; I.event('key:space'); I.update(1 / 60)
        local a = I.pressed('jump'); I.update(1 / 60)
        check('pulsadas', a and not I.pressed('jump'), 'mantenida no repite')
        down.space = nil; down.down = true; I.event('key:down'); I.update(1 / 60); I.update(1 / 60)
        I.event('key:s'); down.s = true; I.update(1 / 60)
        check('pulsadas', I.pressed('crouch'), 'otra tecla de la misma acción con la primera puesta cuenta')
        I.update(1 / 60); I.event('key:return'); I.update(1 / 60)
        check('pulsadas', not I.pressed('confirm'), 'los menús, como siempre')
        I.setSwapAB(true); I.event('button:a'); I.update(1 / 60)
        local sw = I.pressed('jump')
        I.setSwapAB(false); I.update(1 / 60)
        check('pulsadas', sw, 'con A / B al revés, el botón que salta es el otro')
        -- TECLAS A SU GUSTO
        local B = require 'src/core/Bindings'
        local had = Input
        Input = I; I.lastDevice = 'keyboard'
        local function hit(src) I.event(src); I.update(1 / 60) end
        local function list(a, k) return table.concat(B.get(a, k), ' ') end
        for k in pairs(down) do down[k] = nil end
        I.update(1 / 60); I.update(1 / 60)
        local okJ = B.set('jump', 'key', 'j'); I.rebind()
        hit('key:j'); local j = I.pressed('jump')
        hit('key:space'); local sp, menu = I.pressed('jump'), I.pressed('flap')
        check('teclas', okJ and j and not sp and menu and I.label('jump') == '[J]', 'saltar con J: J salta, espacio ya no (en los menús, sí), rótulo ' .. I.label('jump'))
        down.k = true; I.update(1 / 60); local kOld = I.down('special'); down.k = nil
        B.set('run', 'key', 'k'); I.rebind()
        check('teclas', kOld and list('run', 'key') == 'k' and list('special', 'key') == 'x', 'una tecla de otra acción que tiene más: se la quita')
        B.set('light', 'key', 'j'); I.rebind()
        check('teclas', list('light', 'key') == 'j' and list('jump', 'key') == 'f', 'la única de otra acción: se intercambian (' .. list('jump', 'key') .. ')')
        B.set('move_left', 'key', 'v'); I.rebind()
        down.v = true; I.update(1 / 60); local vl = I.down('move_left'); down.v = nil
        down.left = true; I.update(1 / 60); local nav, walk = I.down('nav_left'), I.down('move_left'); down.left = nil; I.update(1 / 60)
        check('teclas', vl and nav and not walk, 'moverse con V: la flecha sigue mandando en los menús, no en el nivel')
        local r1, r2, r3, r4 = B.set('jump', 'key', 'escape'), B.set('jump', 'key', 'unknown'), B.set('jump', 'button', 'start'), B.set('jump', 'key', '3')
        check('teclas', not (r1 or r2 or r3 or r4) and list('jump', 'key') == 'f', 'Esc, Start, 1-6 y las teclas sin nombre no se pueden elegir')
        -- (mando, con A / B al revés: se guarda lo que se ha pulsado de verdad y la opción le da la vuelta a todo)
        B.set('jump', 'button', 'x'); I.rebind()
        hit('button:x'); local px = I.pressed('jump'); hit('button:b'); local pb = I.pressed('light')
        I.lastDevice = 'gamepad'
        check('teclas', px and pb and I.label('jump') == '[Y]' and I.label('light') == '[A]', 'mando: saltar con el botón de la linterna, y al revés')
        I.setSwapAB(true)
        hit('button:a'); local sa = I.pressed('light'); hit('button:x'); local sx = I.pressed('jump')
        I.setSwapAB(false)
        check('teclas', sa and sx and I.captured('b') == 'b', 'con A / B al revés, sigue')
        I.setSwapAB(true); local cap = I.captured('a'); I.setSwapAB(false)
        check('teclas', cap == 'b', 'elegir con A / B al revés')
        -- (los carriles del duelo, aparte: DFJK no le quita nada a nadie)
        for i, k in ipairs({ 'd', 'f', 'j', 'k' }) do B.set('beat_' .. i, 'key', k) end
        local RI = require 'src/ui/RhythmInput'
        RI.clear(); for _, k in ipairs({ 'd', 'f', 'j', 'k', 'left' }) do RI.key(k) end
        local t, lanes = RI.take(), ''
        for _, p in ipairs(t) do lanes = lanes .. p.lane end
        check('teclas', lanes == '1234' and list('light', 'key') == 'j', 'el duelo con DFJK: carriles ' .. lanes)
        -- (guardar y leer; lo raro se descarta)
        local s = B.string(); B.reset(); I.rebind()
        local back = list('jump', 'key') == 'space' and list('beat_1', 'key') == 'left a'
        B.load(loadstring('return ' .. s)()); I.rebind()
        local again = list('jump', 'key') == 'f' and list('jump', 'button') == 'x' and list('beat_4', 'key') == 'k' and B.string() == s
        B.load({ jump = { key = { 'noexiste' } } }); local bad1 = list('jump', 'key') == 'space'
        B.load({ jump = { key = { 'x' } } }); local bad2 = list('jump', 'key') == 'space' and list('special', 'key') == 'x k'
        B.load({ jump = 3, run = { key = 7, button = {} }, otra = { key = { 'j' } } }); local bad3 = B.string() == '{  }'
        B.load('hola'); B.load(nil)
        check('teclas', back and again and bad1 and bad2 and bad3, ('restablecer=%s · guardar y leer=%s · raro=%s %s %s'):format(tostring(back), tostring(again), tostring(bad1), tostring(bad2), tostring(bad3)))
        -- (los rótulos que se confundían con flechas o rompían el corchete)
        B.set('jump', 'key', 'v'); local lv = I.label('jump'); B.set('jump', 'key', '<'); local ll = I.label('jump'); B.set('jump', 'key', ']'); local lb = I.label('jump')
        I.lastDevice = 'keyboard'
        B.set('jump', 'key', 'v'); lv = I.label('jump'); B.set('jump', 'key', '<'); ll = I.label('jump'); B.set('jump', 'key', ']'); lb = I.label('jump')
        check('teclas', lv == '[V]' and ll ~= '[<]' and not lb:sub(2, -2):find('[%[%]]'), 'rótulos: ' .. lv .. ' ' .. ll .. ' ' .. lb)
        B.reset(); I.rebind(); Input = had
        love.keyboard.isDown = realK
    end
    canvas:newImageData():encode('png', 'touch_layout.png')
    print('captura: ' .. love.filesystem.getSaveDirectory() .. '/touch_layout.png')
    print(fails == 0 and 'TODO OK' or (fails .. ' FALLOS'))
    love.event.quit(fails == 0 and 0 or 1)
end
