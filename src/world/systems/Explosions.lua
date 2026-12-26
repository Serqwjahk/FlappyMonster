-- src/world/systems/Explosions.lua
-- Explosiones (bombas; más adelante, las que lance un jefe). UNA función con
-- todo el efecto, autoritativa: la llaman el modo un jugador y el servidor
-- (los clientes online ven el resultado: jugadores corregidos por su estado,
-- tiles por eventos 'tile', entidades por snapshots, fx y sonidos por eventos).
--
-- Radios (en casillas, desde el centro de la explosión hasta lo más cercano de
-- cada cosa; la fuerza baja con la distancia):
--   kill  jugador: muere al instante · enemigos: fuera (salen despedidos girando)
--   hurt  jugador: -1 vida + empujón fuerte · enemigos: fuera ·
--         bloques rompibles: se rompen · activadores ON/OFF: cambian
--   push  jugador: solo un empujón (más flojo cuanto más lejos) ·
--         enemigos: empujados y aturdidos
--   más lejos: nada
-- Otras bombas dentro de `push`: se encienden (mecha corta) → reacción en cadena.
-- La invulnerabilidad del jugador (tras un golpe o al reaparecer) lo protege
-- como de todo lo demás.
--
--   Explosions.blast(level, x, y, radii, source)   radii = { kill, hurt, push } (casillas) y, opcionales:
--     safe    = true  a los JUGADORES no les hace nada (ni daño ni empujón): el Bloque Trueno (el usuario)
--     bossHit = true  a los JEFES dentro de `hurt` les quita UN golpe (Boss:damage: su invulnerabilidad y sus fases)
--     cause   = la causa de las muertes ('blast' si no se dice): systems/Blame, que también dice de quién es (`source`)

local Blame = require 'src/world/systems/Blame'

local Explosions = {}

Explosions.DEFAULT = { kill = 1.2, hurt = 2.3, push = 3.6 }

local PUSH_VX, PUSH_VY = { 300, 680 }, { 240, 560 }    -- empujón: de lejos / de cerca

-- Distancia del punto (x, y) a una caja
local function boxDist(x, y, b)
    local dx = math.max(b.x - x, 0, x - (b.x + b.w))
    local dy = math.max(b.y - y, 0, y - (b.y + b.h))
    return math.sqrt(dx * dx + dy * dy)
end
Explosions.boxDist = boxDist
-- Lo cerca que está una entidad: de su caja o, si tiene `targetBoxes` (varias cajas que el fuego puede tocar — el
-- Chupaciénagas: la máquina y la boquilla —), de la más cercana (lo mismo que mira la ráfaga de PlayerFlight)
local function entDist(x, y, e)
    if e.targetBoxes then
        local d = math.huge
        for _, b in ipairs(e:targetBoxes()) do d = math.min(d, boxDist(x, y, b)) end
        return d
    end
    return boxDist(x, y, e:getOuterBounds())
end
Explosions.entDist = entDist

-- Empuja al jugador lejos de la explosión (k = 0 lejos .. 1 cerca)
local function pushPlayer(pa, x, y, k)
    if pa.dying or pa:isPushProtected() then return end
    local dir = (pa.x >= x) and 1 or -1
    pa:launch(dir * (PUSH_VX[1] + (PUSH_VX[2] - PUSH_VX[1]) * k),
              -(PUSH_VY[1] + (PUSH_VY[2] - PUSH_VY[1]) * k))
end

function Explosions.blast(level, x, y, radii, source)
    local T = TILE_PX
    radii = radii or Explosions.DEFAULT
    local killR = (radii.kill or Explosions.DEFAULT.kill) * T
    local hurtR = (radii.hurt or Explosions.DEFAULT.hurt) * T
    local pushR = (radii.push or Explosions.DEFAULT.push) * T
    local PA = require 'src/player/PlayerAdventure'
    local by = Blame.of(source)
    -- (`author`: quién la puso — morir por la propia bomba es un logro —; no viaja)
    local function hitBy() local s = require('src/player/DamageSource').make('explosion', nil, x); s.author = by; return s end
    local fate = { cause = radii.cause or 'blast', by = by, group = {} }      -- (`group`: lo que muere en ESTA explosión)

    -- Jugadores (`safe`: ninguno)
    for _, pa in ipairs(radii.safe and {} or level.players or {}) do
        if not pa.dying and pa.alive ~= false then
            local d = boxDist(x, y, pa:getOuterBounds())
            local k = 1 - math.min(1, d / pushR)
            if d <= killR then
                PA.asOwner(pa, function() pa:hazardHit(hitBy()) end)      -- (el centro: un peligro, según la dificultad — 0.5.190 —)
            elseif d <= hurtR then
                PA.asOwner(pa, function() pa:hurt(1, hitBy()) end)
                pushPlayer(pa, x, y, k)
            elseif d <= pushR then
                pushPlayer(pa, x, y, k)
            end
        end
    end

    -- Entidades: bombas (se encienden), enemigos (fuera / aturdidos)
    for _, e in ipairs(level.liveEntities or {}) do
        -- (lo que una explosión ABRE aunque no se toque como un enemigo: el tronco podrido — crackwall, breakBy = 'blast' —)
        if e.alive and e.onBlastOpen and entDist(x, y, e) <= hurtR then e:onBlastOpen() end
        if e ~= source and e.alive and not (e.isGhost and e:isGhost()) then
            local d = entDist(x, y, e)
            local dir = (e.x >= x) and 1 or -1
            if radii.bossHit and e.def and e.def.boss and e.damage then
                if d <= hurtR then e:damage(1, 'blast') end
            elseif e.onBlast then
                if d <= pushR then e:onBlast(x, y, d, pushR, by) end
            elseif e.onBlastHit then
                -- (jefes a los que les afectan las bombas: la Gran Bola de Nieve se marea)
                if d <= hurtR then e:onBlastHit(x, y, d, by) end
            elseif e.def and e.def.category == 'Enemigos' and not e.def.boss and e.state ~= 'dead' then
                if d <= hurtR and e.dieFling then
                    Blame.kill(e, fate, 'dieFling', dir)
                elseif d <= pushR and e:canBeKnocked() then
                    Blame.mark(e, by)
                    e:knockback(dir)
                end
            end
        end
    end

    -- Bloques: los rompibles se rompen y los activadores ON/OFF cambian (una vez)
    local c0, c1 = math.floor((x - hurtR) / T) + 1, math.floor((x + hurtR) / T) + 1
    local r0, r1 = math.floor((y - hurtR) / T) + 1, math.floor((y + hurtR) / T) + 1
    for r = r0, r1 do
        for c = c0, c1 do
            local cx, cy = (c - 0.5) * T, (r - 0.5) * T
            if math.sqrt((cx - x) ^ 2 + (cy - y) ^ 2) <= hurtR then
                local def = level:getDef(c, r)
                if def.thinIce then
                    level:crackIce(c, r, 4, 'blast')                 -- (el hielo fino se rompe)
                elseif def.breakable then
                    if level:breakTile(c, r, by) then
                        local Entity = require 'src/world/entities/base/Entity'
                        Entity.emitFx('block_break', (c - 1) * T, (r - 1) * T)
                    end
                elseif def.toggle then
                    if level:hitTile(c, r, 'pound', by) == 'toggle' then
                        local Entity = require 'src/world/entities/base/Entity'
                        Entity.emitFx('switch_hit', (c - 1) * T, (r - 1) * T)
                        Sound.play(level:getDef(c, r).name == 'switch_on' and 'switchOn' or 'switchOff')
                    end
                end
            end
        end
    end
end

return Explosions
