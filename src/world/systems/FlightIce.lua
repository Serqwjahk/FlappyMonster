-- src/world/systems/FlightIce.lua
-- CONGELADO EN VUELO (niveles Flappy; la Tundra: docs/design/flappy-zone-5-tundra.md): lo que hiela a quien vuela — el mar helado
-- (`"mud": "ice"`, FlightMud), el chorro de frío (traps/frostjet.lua), las bolas de nieve del Rompehielos — lo mete en un BLOQUE de
-- hielo (`pa.iceBlock` = s que lleva dentro). No hay control: cae a plomo, y en el mar flota; la ventana de la cámara sigue. Se rompe
-- MACHACANDO HOLD pulsaciones (PlayerAdventure:mashPresses, con la ayuda encima). A los TIME s (avisa desde WARN: tiembla y suena), al
-- alcanzarlo el borde izquierdo de la ventana o al darse con algo que haga daño, se rompe solo con -1, una vez. Recién salido (SAFE s) o
-- invulnerable, nada lo congela: nunca una cadena. El JABÓN: a la primera pulsación.
-- Simulación compartida (lo llama PlayerFlight.lua); el bloque lo dibuja PlayerRender (el de siempre: fx/IceEncase).
local Ice = {
    HOLD = 6, TIME = 2.4, WARN = 1.3, SAFE = 1.0,
    GRAVITY = 1350, MAX_FALL = 760,
    DIP = 34,                -- px que queda el centro por encima de la superficie flotando
    LIFT = 22, DRAG = 5,     -- lo que tira el agua hacia arriba (1/s² por px) y lo que frena (1/s)
    OUT_VY = -520,
}

function Ice.danger(pa) return pa.iceBlock ~= nil and pa.iceBlock >= Ice.WARN end

-- Lo congela. → false si ahora no se puede (invulnerable, recién salido, ya dentro, agarrado por otra cosa)
function Ice.freeze(pa)
    if pa.iceBlock or not pa.flight or pa.dying or pa.alive == false or pa.frozen or pa:isInvulnerable() or (pa.iceSafeT or 0) > 0
       or pa.gasBubble or pa.resin or pa.inMud then return false end
    pa.iceBlock, pa.iceMash, pa.iceHurt = 0, 0, pa.hurtT or 0
    pa.snowLoad = nil                                       -- (la nieve de encima se queda en el bloque)
    pa:mashPresses(false)                                   -- (lo que ya estaba pulsado no cuenta)
    pa.vx, pa.vy = 0, math.max(0, pa.vy or 0)
    Sound.play('iceFreeze')
    return true
end

function Ice.release(pa, vy)
    pa.iceBlock, pa.iceMash, pa.iceSafeT = nil, nil, Ice.SAFE
    pa.vy = vy or pa.vy
    Sound.play('iceBreak')
    require('src/world/entities/base/Entity').emitFx('ice_shatter', pa.x, pa.y)
end

local function hurt(pa)
    Ice.release(pa, Ice.OUT_VY)
    if not pa:isInvulnerable() then pa:hurt(1, require('src/player/DamageSource').make('cold')) end
end

-- Un paso dentro del bloque: `n` = pulsaciones de este paso, `minX` = el borde de la ventana. true = sigue dentro
function Ice.step(pa, level, dt, n, minX)
    if n > 0 then
        pa.iceMash = pa:lathered() and Ice.HOLD or (pa.iceMash or 0) + n
        if pa.iceMash >= Ice.HOLD then Ice.release(pa, Ice.OUT_VY); return false end
        Sound.play('iceCrack')
    end
    local t0 = pa.iceBlock
    pa.iceBlock = t0 + dt
    if t0 < Ice.WARN and pa.iceBlock >= Ice.WARN then Sound.play('waterWarning') end
    if pa.iceBlock >= Ice.TIME then hurt(pa); return false end
    -- cae; en el agua, flota
    local top = level and level.mud and require('src/world/systems/FlightMud').surfaceY(level) - Ice.DIP
    if top and pa.y > top then pa.vy = pa.vy + ((top - pa.y) * Ice.LIFT - pa.vy * Ice.DRAG) * dt
    else pa.vy = math.min(Ice.MAX_FALL, pa.vy + Ice.GRAVITY * dt) end
    pa.vx = 0
    pa:moveSteps(level, 0, pa.vy * dt)
    if pa.dying or not pa.iceBlock then return true end
    -- (un golpe — un pilar, un tiro — lo rompe)
    if (pa.hurtT or 0) > (pa.iceHurt or 0) then Ice.release(pa, Ice.OUT_VY); return false end
    pa.iceHurt = pa.hurtT or 0
    if minX and pa.x <= minX then pa.x = minX; hurt(pa); return false end
    -- (sin mar debajo, o posado en algo sólido: el borde de abajo de siempre)
    if pa.onGround or (level and not level.mud and level.openBottom and pa.y >= pa.flightEdgeDepth(level)) then
        pa.onGround = false
        hurt(pa)
        return false
    end
    return true
end

return Ice
