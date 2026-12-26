-- EL AVISO: uno a uno y por encima de todo, pase lo que pase debajo (Review Focus 3); no para el juego ni come toques
return function(T)
    local C = require 'src/achievements/Catalog'
    local A = require 'src/achievements/Achievements'
    local B = require 'src/ui/AchievementBanner'
    local L = require 'src/core/Lang'
    T.untilTrue(function() return not T.top().holdBanner end, 20)
    T.reset(); B.clear()
    -- seis de golpe (terminar la historia en Xtra Extremo da más), cambiando de pantalla y de tamaño por el medio
    local WANT = { 'fin_easy', 'fin_normal', 'fin_hard', 'fin_extreme', 'fin_xtra', 'isla_final' }
    local sounds, play = 0, Sound.play
    Sound.play = function(n, ...) if n == 'achievement' then sounds = sounds + 1 end; return play(n, ...) end
    for _, id in ipairs(WANT) do A.unlock(id) end
    local seen, frames, last, k = {}, {}, nil, 0
    for i = 1, 60 * 20 do
        T.frames(1)
        local now = B.current()
        local id = now and now.id
        if id and id ~= last then seen[#seen + 1] = id; frames[#seen] = 0 end
        if id then frames[#seen] = frames[#seen] + 1 end
        last = id
        if i == 100 then gStateMachine:change('settings') elseif i == 220 then T.resize(960, 720)
        elseif i == 420 then gStateMachine:change('title') elseif i == 600 then T.resize(1280, 720) end
        k = i
        if #seen == 6 and not id then break end
    end
    local each = true
    for _, n in ipairs(frames) do if math.abs(n / 60 - 3) > 0.1 then each = false end end
    T.check('cola', table.concat(seen, ' ') == table.concat(WANT, ' ') and each and sounds == 6 and not B.current(),
        ('%d avisos en orden, %s fotogramas cada uno, %d sonidos'):format(#seen, table.concat(frames, ' '), sounds))
    -- mientras hay una película espera; el que ya estaba fuera termina
    B.push(C.get('tutorial')); T.frames(2)
    B.push(C.get('drama'))
    local top = T.top()
    top.holdBanner = true
    T.wait(4)
    local during = B.current()
    top.holdBanner = nil
    T.frames(3)
    T.check('espera', during == nil and B.current() and B.current().id == 'drama', 'en una película no sale ninguno nuevo; al acabar, sí')
    local film = require 'src/states/story/StoryFilmState'
    T.check('peliculas', film.holdBanner and require('src/states/menu/StartupState').holdBanner and require('src/states/menu/UpdateState').holdBanner,
        'las cinemáticas, el logo y la búsqueda de actualizaciones esperan')
    -- encima de una pausa del juego (dt normal) sigue; un tirón de carga no se lo salta
    B.clear(); B.push(C.get('tutorial')); T.frames(1)
    B.update(30)
    T.check('tiron', B.current() ~= nil, 'un fotograma de 30 s (cargar un nivel) no se come el aviso')
    -- un toque encima llega a lo de debajo
    T.wait(0.5)
    local x, y, w, h = B.rect()
    local got
    top = T.top()
    local keep = rawget(top, 'touchpressed')
    top.touchpressed = function(_, _, tx, ty) got = { tx, ty } end
    local sw, sh = love.graphics.getDimensions()
    local s = math.min(sw / WINDOW_W, sh / WINDOW_H)
    love.touchpressed('t', (x + w / 2) * s + (sw - WINDOW_W * s) / 2, (y + h / 2) * s + (sh - WINDOW_H * s) / 2, 0, 0, 1)
    top.touchpressed = keep
    T.check('toque', got ~= nil and math.abs(got[1] - (x + w / 2)) < 2, 'el toque pasa a la pantalla de debajo')
    T.device('keyboard')
    -- las letras de los textos existen en las fuentes (los puntos suspensivos, las tildes, ¿ ¡)
    local glyphs = {}
    for _, lg in ipairs(L.LANGUAGES) do
        for k, v in pairs(L.keys(lg.id)) do
            if k:find('^ach%.') and not FONT_MED:hasGlyphs(v) then glyphs[#glyphs + 1] = lg.id .. ':' .. k end
        end
    end
    T.check('letras', #glyphs == 0, #glyphs == 0 and 'todas están en la fuente' or table.concat(glyphs, ' '))
    -- todos los nombres, en todos los idiomas y anchos: dentro y sin tocar el icono
    local bad, longest = {}, 0
    local lang = L.current and L.current() or 'es'
    for _, width in ipairs({ 960, 1280, 1600 }) do
        T.resize(width, 720)
        for _, lg in ipairs(L.LANGUAGES) do
            L.set(lg.id)
            for _, r in ipairs(C.ALL) do
                B.clear(); B.push(r); B.update(0.05); B.update(0.1); B.update(0.1); B.update(0.1)
                local bx, by, bw, bh = B.rect()
                local tx, tw = B.textRect()
                longest = math.max(longest, bw)
                if bx < 0 or by < 0 or bx + bw > WINDOW_W or tx < bx + 12 + 80 or tx + tw > bx + bw - 12 then
                    bad[#bad + 1] = ('%s/%s a %d'):format(lg.id, r.id, width)
                end
            end
        end
    end
    L.set(lang)
    T.check('avisos_texto', #bad == 0, #bad == 0 and ('%d nombres × idiomas × anchos; el más ancho, %d px'):format(#C.ALL, longest) or table.concat(bad, ', ', 1, math.min(5, #bad)))
    B.clear(); T.resize(960, 720)
    B.push(C.get('salida_1')); T.wait(0.5); T.shot('aviso_960')
    B.clear(); B.pushText('tab_all', L('ach.credited', { n = 24 })); T.wait(0.5); T.shot('aviso_ya_tenias')
    B.clear(); T.resize(1280, 720)
    -- sobre un nivel de verdad: con los controles táctiles, en pausa y con una transición a medias
    gStateMachine:change('adventure', { level = 'assets/levels/valle_soleado.json' })
    T.untilTrue(function() return not T.top().card and not T.top().introScene and not T.top().startCd end, 15); T.wait(0.8); T.device('touch')
    B.push(C.get('todas_estrellas')); T.wait(0.6); T.shot('aviso_nivel_tactil')
    T.device('keyboard'); T.press('pause'); T.wait(0.5); T.shot('aviso_pausa')
    require('src/ui/menu/Transition').go('title'); T.wait(0.35); T.shot('aviso_transicion')
    T.wait(1.5)
    B.clear()
    Sound.play = play
    T.reset()
end
