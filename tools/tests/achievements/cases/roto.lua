-- ARCHIVO DAÑADO (el juego cerrado a mitad de una escritura, otra versión): nada ganado se pierde
return function(T)
    local A = require 'src/achievements/Achievements'
    local SaveFile = require 'src/core/SaveFile'
    local fs, F = love.filesystem, T.FILE
    T.reset()
    A.unlock('isla_costa')
    local onDisk = SaveFile.read(F)
    T.check('al_momento', onDisk and onDisk.got.isla_costa ~= nil, 'ganado → ya está en el disco, sin salir del nivel')
    fs.write(F, 'return { got = { isla_co')
    A.load()
    T.check('copia', A.has('isla_costa'), 'el archivo roto → vale la copia')
    fs.write(F, 'return { got = { isla_co'); fs.write(F .. '.bak', 'nada')
    local ok, err = pcall(A.load)
    T.check('los_dos', ok and not A.has('isla_costa') and fs.getInfo(F .. '.damaged') ~= nil, ok and 'los dos rotos → lista vacía y el roto apartado' or tostring(err))
    T.check('sigue', A.unlock('isla_costa') and SaveFile.read(F).got.isla_costa ~= nil, 'y se puede seguir ganando')
    -- cosas raras dentro: no rompen nada
    SaveFile.write(F, { version = 1, got = 'x', count = { a = 'b' }, set = 7 })
    ok, err = pcall(function() A.load(); A.count('stomps'); A.unlock('isla_jungla'); A.anyNew(); A.save() end)
    T.check('raro', ok and A.has('isla_jungla'), ok and 'campos de otro tipo → como si no estuvieran' or tostring(err))
    -- un logro de una versión más nueva: se guarda aunque esta no lo conozca
    SaveFile.write(F, { version = 9, got = { del_futuro = { t = 5, new = true } }, count = { futura = 7 }, set = { otro = { x = true } }, credited = { del_futuro = true }, cosa = { 1 } })
    A.load(); A.unlock('isla_nieve'); A.load(); A.save()
    local d = SaveFile.read(F)
    T.check('futuro', d.got.del_futuro and d.got.del_futuro.t == 5 and d.count.futura == 7 and d.set.otro.x and d.credited.del_futuro and d.cosa and not A.has('del_futuro'),
        'lo de una versión más nueva sigue en el archivo')
    A.seen()
    T.check('punto', not A.anyNew(), 'y no deja encendido el punto de «sin ver»: aquí no se puede ver')
    T.reset()
end
