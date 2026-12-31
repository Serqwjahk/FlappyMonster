-- src/world/systems/Racket.lua
-- La RAQUETA (power-up `racket`; docs/design/flappy-powerups-zones-3-6.md): durante 12 s, quien vuela devuelve CUALQUIER disparo de
-- máquina dándole mientras SUBE (como la bomba luminosa); caer encima de uno sigue doliendo. El disparo vuelve en línea recta a quien lo
-- lanzó (el dueño de su reserva: `summonOf`) o, si ya no está, por donde vino. A un jefe le quita 1 (`damage(1, 'racket')`: cada uno decide
-- si en ese momento se le puede hacer daño); a una máquina de las que revienta la ráfaga, lo mismo que la ráfaga.
-- Dónde le da: `racketBoxes`, si un jefe tiene otras para la raqueta (el Armatoste), o `targetBoxes`, las de la ráfaga.
-- Lo usan los disparos de reserva que vuelan con vx, vy: Racket.takes(self, pa, level) antes de golpear y Racket.step mientras
-- `returned`; los limpian al volver a lanzarse. Lo que cae a plomo (base/Dropper) solo se deshace. Simulación compartida.
local Boss = require 'src/world/entities/base/Boss'
local Facts = require 'src/core/Facts'
local Racket = { SPD = 700 }

function Racket.ready(pa) return pa.flight and (pa.vy or 0) < 0 and pa.hasEffect ~= nil and pa:hasEffect('racket') end

function Racket.ownerOf(level, e)
    if not e.summonOf then return nil end
    for _, o in ipairs(level.liveEntities or {}) do
        if o.alive and o.summonKey == e.summonOf and o ~= e and o.state ~= 'dead' then return o end
    end
end

-- ¿Lo devuelve `pa`? (entonces ya va de vuelta y no hace daño)
function Racket.takes(e, pa, level)
    if not Racket.ready(pa) then return false end
    local o = Racket.ownerOf(level, e)
    local dx, dy = -(e.vx or 0), -(e.vy or 0)
    if o then
        local tx, ty = o.x, o.y
        if o.aimPoint then tx, ty = o:aimPoint() end
        dx, dy = tx - e.x, ty - e.y
    end
    local d = math.sqrt(dx * dx + dy * dy)
    if d < 1 then dx, dy, d = 1, 0, 1 end
    e.vx, e.vy = dx / d * Racket.SPD, dy / d * Racket.SPD
    e.returned = pa
    pa.racketT = 0.25                                            -- (el gesto: solo dibujo)
    Sound.play('racketHit')
    require('src/world/entities/base/Entity').emitFx('sparks', e.x, e.y)
    return true
end

-- Un paso de vuelta. El disparo acaba con su propio final (`splat` o `snag`)
local function finish(e) if e.splat then e:splat() elseif e.snag then e:snag() else e:spend() end end
function Racket.step(e, dt, level)
    e.x, e.y = e.x + e.vx * dt, e.y + e.vy * dt
    local b = e:getOuterBounds()
    for _, o in ipairs(level.liveEntities or {}) do
        local machine = o ~= e and o.alive and o.state ~= 'dead' and o.def and (o.def.boss or o.def.diesToSpecial)
        if machine then
            for _, c in ipairs(o.racketBoxes and o:racketBoxes() or o.targetBoxes and o:targetBoxes() or { o:getOuterBounds() }) do
                if Boss.overlap(b, c) then
                    if o.def.boss then
                        if o.isActive and o:isActive() then o:damage(1, 'racket') end
                    else o:onSpecialHit(1, e.returned, e.vx < 0 and -1 or 1) end
                    if not o.alive or o.state == 'dead' or o.SPECIAL_DEATH[o.state] or (o.def.boss and o.hp <= 0) then Facts.tell('racket', e.returned) end
                    finish(e)
                    return true
                end
            end
        end
    end
    if e.y > 0 and level:isEnemySolidAt(e.x, e.y) then finish(e)
    elseif e.x < -TILE_PX or e.x > level.widthPx + TILE_PX or e.y < -TILE_PX * 2 or e.y > level.heightPx + TILE_PX then e:spend() end
    return true
end

return Racket
