-- LOS ICONOS: uno por logro (los 132, también los que aún no se construyen), distintos entre sí y que se vean sobre
-- el recuadro de la ficha y del aviso (el monstruo negro se perdía sobre un recuadro oscuro en la maqueta)
return function(T)
    local C = require 'src/achievements/Catalog'
    local DIR, BOX = 'assets/images/ui/achievements/', { 84, 104, 164 }
    local names, bad, seen = {}, {}, {}
    for _, r in ipairs(C.ALL) do names[#names + 1] = r.id end
    for _, n in ipairs({ 'hidden', 'tab_all', 'tab_story', 'tab_bosses', 'tab_secrets', 'tab_flappy', 'tab_online', 'tab_combat', 'tab_jokes' }) do names[#names + 1] = n end
    for _, n in ipairs(names) do
        local p = DIR .. n .. '.png'
        if not love.filesystem.getInfo(p) then bad[#bad + 1] = n .. ' (no está)'
        else
            local im = love.image.newImageData(p)
            local count, key = 0, {}
            if im:getWidth() ~= 16 or im:getHeight() ~= 16 then bad[#bad + 1] = n .. ' (no es 16×16)'
            else
                for y = 0, 15 do for x = 0, 15 do
                    local r, g, b, a = im:getPixel(x, y)
                    r, g, b = r * 255, g * 255, b * 255
                    if a > 0.5 and math.abs(r - BOX[1]) + math.abs(g - BOX[2]) + math.abs(b - BOX[3]) > 90 then count = count + 1 end
                    key[#key + 1] = a > 0.5 and ('%02x%02x%02x'):format(r, g, b) or '-'
                end end
                key = table.concat(key)
                if count < 40 then bad[#bad + 1] = ('%s (solo %d píxeles se ven)'):format(n, count) end
                if seen[key] then bad[#bad + 1] = n .. ' = ' .. seen[key] end
                seen[key] = n
            end
        end
    end
    T.check('iconos', #bad == 0, #bad == 0 and ('%d, distintos y visibles'):format(#names) or (#bad .. ': ' .. table.concat(bad, ', ', 1, math.min(8, #bad))))
    local t = love.filesystem.getInfo(DIR .. 'trophy-Sheet.png') and love.image.newImageData(DIR .. 'trophy-Sheet.png')
    T.check('trofeo', t and t:getWidth() == 40 and t:getHeight() == 20, 'normal y elegido, 20×20 cada uno')
    local src = Sound.source('achievement')
    T.check('sonido', src and src:getDuration() < 1.1, src and ('achievement, %.2f s'):format(src:getDuration()) or 'achievement no está en index.json')
end
