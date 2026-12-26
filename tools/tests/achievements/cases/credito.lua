-- LO YA HECHO antes de que hubiera logros (src/achievements/Credit.lua): al abrir el juego, las partidas guardadas dan lo
-- que demuestran, una vez por logro y con un solo aviso
return function(T)
    local A, C = require 'src/achievements/Achievements', require 'src/achievements/Catalog'
    local Banner = require 'src/ui/AchievementBanner'
    local Save, FlappySave, Worlds = require 'src/story/Save', require 'src/flappy/FlappySave', require 'src/story/Worlds'
    local L = require 'src/core/Lang'
    local Credit = require 'src/achievements/Credit'
    local function clean()
        for _, f in ipairs({ 'story', 'story1', 'story2', 'story3', 'flappy1', 'flappy2', 'flappy3' }) do
            for _, e in ipairs({ '.sav', '.sav.bak', '.sav.damaged' }) do love.filesystem.remove(f .. e) end
        end
        T.reset(); Banner.clear()
    end
    local function got()
        local out = {}
        for _, r in ipairs(C.LIST) do if A.has(r.id) then out[#out + 1] = r.id end end
        return table.concat(out, ' ')
    end
    -- (los avisos que salen, uno tras otro)
    local function banners()
        local out = {}
        for _ = 1, 4 do
            T.wait(0.1)
            local b = Banner.current()
            if not b then break end
            out[#out + 1] = b.text or L(b.key)
            T.untilTrue(function() return Banner.current() ~= b end, 5)
        end
        return table.concat(out, ' / ')
    end
    gStateMachine:change('main_menu'); T.wait(0.3)

    clean()
    local n0 = Credit.run()
    T.check('nuevo', n0 == 0 and banners() == '' and got() == '', 'una partida nueva: ' .. n0 .. ' y sin aviso')

    clean()
    local d = Save.new('normal')
    for w = 1, 2 do
        for _, k in ipairs(Worlds.nodes(w)) do d.done[k.id] = true; d.best[k.id] = { rating = 60, grade = 'C', score = 1 } end
        d.bonus[Worlds.get(w).bonus] = { won = true }
    end
    d.best.templo_escarabajo = { rating = 40, grade = 'D', score = 1 }          -- (tras un Game Over: sin `done`)
    Save.write(1, d)
    love.filesystem.write('story2.sav', 'return { done = { esto no se lee')      -- (una partida estropeada)
    local f = FlappySave.new('easy')
    f.rescued.pantano_1 = { [7] = true }
    FlappySave.write(3, f)
    local n1 = Credit.run()
    local WANT = 'isla_pradera isla_costa jefe_megagummy jefe_giantpuffer jefe_giantbeetle primera_jaula'
    local g1, b1 = got(), banners()
    local n2 = Credit.run()
    A.load()                                                   -- (otro arranque)
    local n3 = Credit.run()
    T.check('ya_hecho', n1 == 6 and g1 == WANT and b1 == L('ach.credited', { n = 6 }) and n2 == 0 and n3 == 0 and banners() == '' and A.isNew('isla_costa'),
        ('%d: %s · aviso: «%s» · otra vez: %d, %d'):format(n1, g1, b1, n2, n3))

    -- borrar la partida no quita nada; un logro nuevo de otra versión se da en el arranque siguiente (uno: su aviso normal)
    local row = { id = 'prueba_nueva', points = 5, kind = 'P', section = 'story', mode = 'adventure', step = 1, check = 'level', arg = 'valle_soleado' }
    C.ALL[#C.ALL + 1] = row; C.build()
    local n4 = Credit.run()
    local b4 = banners()
    Save.delete(1)
    local keep = A.has('isla_costa') and A.has('prueba_nueva')
    C.ALL[#C.ALL] = nil; C.build()
    T.check('logro_nuevo', n4 == 1 and b4 == L('ach.prueba_nueva.name') and keep, ('%d, con el aviso «%s»; sin la partida siguen=%s'):format(n4, b4, tostring(keep)))

    -- datos imposibles dentro de una partida que sí se lee: el juego arranca igual y lo demás se da
    clean()
    d = Save.new('normal')
    d.done.valle_soleado, d.best.valle_soleado = true, 7
    d.done.reino_gummy = true
    d.bonus.isla_flotante = 3
    d.found = { corral_aplastador = true }
    Save.write(1, d)
    local ok, n5 = pcall(Credit.run)
    T.check('datos_raros', ok and A.has('jefe_megagummy') and A.has('salida_1'), ok and ('%d: %s'):format(n5, got()) or tostring(n5))
    -- con esos mismos datos, terminar un nivel no da un error en vez de los resultados, y lo demás se da
    T.reset()
    local ok2, err = pcall(A.finished, { campaign = 'story', data = d, level = 'valle_soleado', summary = {},
        result = { hits = 0, deaths = 0, lives = 3, hp = 3, stars = 0, starsTotal = 0 } })
    T.check('datos_raros_fin', ok2 and A.has('jefe_megagummy') and A.has('sin_rasguno'), ok2 and got() or tostring(err))

    -- un solo guardado, sean los que sean (en la tarjeta de una Switch cada escritura se nota)
    clean()
    d = Save.new('normal')
    for _, id in ipairs({ 'valle_soleado', 'reino_gummy', 'cala_resaca' }) do d.done[id] = true end
    d.found = { corral_aplastador = true }
    Save.write(1, d)
    local SaveFile = require 'src/core/SaveFile'
    local write, writes = SaveFile.write, 0
    SaveFile.write = function(name, ...) if name == A.FILE then writes = writes + 1 end; return write(name, ...) end
    local n6 = Credit.run()
    SaveFile.write = write
    local before = got()
    A.load()
    T.check('un_guardado', n6 >= 2 and writes == 1 and got() == before, ('%d logros, %d escrituras; al volver a abrir: %s'):format(n6, writes, got()))
    clean()
end
