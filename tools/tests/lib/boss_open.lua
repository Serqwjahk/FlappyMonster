-- tools/tests/lib/boss_open.lua
-- ABRIR A UN JEFE FLAPPY: casi todos tienen una VENTANA (solo se les hace daño después de lo que sea que los abre). Aquí, para las
-- pruebas, cómo se abre la de cada uno y un golpe que siempre cuenta. Lo usan flappy_net (BOSS=1) y el servidor de pruebas
-- (FM_TEST_BOSSDMG en una etapa Flappy: server/srv/sim.lua).
local B = {}
local OPEN = {
    swampsucker = function(b) b.gas = 1; b:damage(1, 'special') end,
    pinechopper = function(b) b.umb = false; b:jam() end,
    icebreaker = function(b) b:dazzle() end,
    -- (el Armatoste: con bombas, parado; en su segunda mitad, un arma al rojo; en el duelo, mareado)
    armatoste = function(b) if b.raging and not b.duel then b:heat(b:nextWeapon()) else b:stall() end end,
}
-- (lo que no es «un tercio menos»: la máquina del Armatoste no baja de la mitad de un golpe, y después cada golpe es un arma)
local HIT = {
    armatoste = function(b)
        if b.duel then return nil end
        if b.raging then b:damage(b.wmax, 'special') return true end
        b.hp = math.max(b:halfHp() + 1, b.hp - math.ceil(b.hpMax / 3) + 1)
        b:damage(1, 'special')
        return true
    end,
}
-- Se intenta abrir (si ya lo está, nada)
function B.open(b)
    if not b:canHurt() and OPEN[b.def.name] and b.inv <= 0 then OPEN[b.def.name](b) end
end
-- Le deja la vida como tras un tercio de la pelea y le da el golpe → true si ha entrado
function B.hit(b)
    if HIT[b.def.name] and HIT[b.def.name](b) then return true end
    b.hp = math.max(1, b.hp - math.ceil(b.hpMax / 3) + 1)
    return b:damage(1, 'special')
end
-- Un turno de la prueba en línea: abierto, le pega; cerrado, lo abre
function B.turn(b)
    if not b:isActive() then return end
    if b:canHurt() then B.hit(b) else B.open(b) end
end
return B
