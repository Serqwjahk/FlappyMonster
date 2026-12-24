-- tools/tests/lib/boss_open.lua
-- ABRIR A UN JEFE FLAPPY: casi todos tienen una VENTANA (solo se les hace daño después de lo que sea que los abre). Aquí, para las
-- pruebas, cómo se abre la de cada uno y un golpe que siempre cuenta. Lo usan flappy_net (BOSS=1) y el servidor de pruebas
-- (FM_TEST_BOSSDMG en una etapa Flappy: server/srv/sim.lua).
local B = {}
local OPEN = {
    swampsucker = function(b) b.gas = 1; b:damage(1, 'special') end,
    pinechopper = function(b) b.umb = false; b:jam() end,
    icebreaker = function(b) b:dazzle() end,
    armatoste = function(b) b:stall() end,
}
-- Se intenta abrir (si ya lo está, nada)
function B.open(b)
    if not b:canHurt() and OPEN[b.def.name] and b.inv <= 0 then OPEN[b.def.name](b) end
end
-- Le deja la vida como tras un tercio de la pelea y le da el golpe → true si ha entrado
function B.hit(b)
    b.hp = math.max(1, b.hp - math.ceil(b.hpMax / 3) + 1)
    return b:damage(1, 'special')
end
-- Un turno de la prueba en línea: abierto, le pega; cerrado, lo abre
function B.turn(b)
    if not b:isActive() then return end
    if b:canHurt() then B.hit(b) else B.open(b) end
end
return B
