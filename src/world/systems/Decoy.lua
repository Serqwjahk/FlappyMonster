-- src/world/systems/Decoy.lua
-- El SEÑUELO (power-up `decoy`; docs/design/flappy-powerups-zones-3-6.md): un muñeco de nieve que se parece a quien lo deja. Mientras
-- está (`pa.decoy`), las MÁQUINAS van a por él: lo que apunta pregunta por Decoy.of(pa) (lo hace ya Entity:nearestPlayer) y lo que
-- pega de lejos mira Decoy.struck. Se deshace con un golpe, o al acabarse su tiempo (`pa.effects.decoy`). Uno a la vez.
-- El muñeco es una tabla con su sitio y su caja que, para lo demás, contesta como su jugador (así quien apunta no distingue); lo que se
-- le escriba se queda en él: al jugador nunca le llega nada. Va con la ventana de la cámara y se mece.
-- Arte: assets/images/fx/decoy-Sheet.png (2 cuadros de 16x16, ×6), tools/art/ui/make_powerups.py.
local Decoy = { HALF_W = 36, HALF_H = 42 }

function Decoy.of(pa) return pa.decoy or pa end

function Decoy.place(pa)
    local d = { x = pa.x, y = pa.y, homeY = pa.y, vx = 0, vy = 0, t = 0, isDecoy = true, hurtT = 0, facing = pa.facing }
    function d:getOuterBounds() return { x = self.x - Decoy.HALF_W, y = self.y - Decoy.HALF_H, w = Decoy.HALF_W * 2, h = Decoy.HALF_H * 2 } end
    d.getInnerBounds = d.getOuterBounds
    pa.decoy = setmetatable(d, { __index = pa })
end

function Decoy.pop(pa)
    local d = pa.decoy
    if not d then return end
    pa.decoy = nil
    if pa.effects then pa.effects.decoy = nil end
    Sound.play('decoyPop')
    require('src/world/entities/base/Entity').emitFx('snow_puff', d.x, d.y)
end

-- ¿Le da a algún muñeco lo que ocupa `box`? Entonces lo deshace → true (quien pega se gasta en él)
function Decoy.struck(level, box)
    for _, pa in ipairs(level and level.players or {}) do
        local d = pa.decoy
        if d and box.x < d.x + Decoy.HALF_W and d.x - Decoy.HALF_W < box.x + box.w and box.y < d.y + Decoy.HALF_H and d.y - Decoy.HALF_H < box.y + box.h then
            Decoy.pop(pa)
            return true
        end
    end
    return false
end

-- Cada paso de su jugador (PlayerPowerups.tickEffects)
function Decoy.update(pa, dt, level)
    local d = pa.decoy
    if not d then return end
    if not pa:hasEffect('decoy') or pa.dying then return Decoy.pop(pa) end
    d.t = d.t + dt
    local a = level and level.autoScroll
    if a and a.state == 'run' then d.x = math.max(d.x + a.speed * dt, a.x + Decoy.HALF_W) end
    d.y = d.homeY + math.floor(math.sin(d.t * 3) * 8)
    -- (el cuerpo de una máquina que hace daño también lo deshace)
    for _, e in ipairs(level and level.liveEntities or {}) do
        if e.alive and e.contactBoxes and e.harmful and e:harmful() then
            for _, b in ipairs(e:contactBoxes()) do if Decoy.struck(level, b) then return end end
        end
    end
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
local strip
function Decoy.render(pa, camX, camY)
    local d = pa.decoy
    if not d then return end
    strip = strip or require('src/fx/SpriteStrip').load('assets/images/fx/decoy-Sheet.png', 16)
    local left = pa.effects and pa.effects.decoy or 9
    love.graphics.setColor(1, 1, 1, (left < 2 and not require('src/fx/Flash').blink(6)) and 0.45 or 1)
    strip:draw(math.floor(d.t * 3) % 2 + 1, math.floor(d.x - camX), math.floor(d.y - camY), 0, 6 * ((d.facing or 1) < 0 and -1 or 1), 6)
    love.graphics.setColor(1, 1, 1, 1)
end

return Decoy
