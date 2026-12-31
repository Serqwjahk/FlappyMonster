-- src/core/Difficulty.lua
-- DIFICULTAD = un marco GENÉRICO de modificadores del juego. Cada dificultad es una tabla de
-- modificadores CON NOMBRE; el código base pregunta por un modificador (Difficulty.k('airTime'))
-- y nunca por el nombre de la dificultad. Sirve igual al modo historia y al online: la dificultad
-- es una propiedad del NIVEL que se simula (`level.difficulty`, un id de ORDER o nil), igual en un
-- jugador, en el servidor y en la predicción del cliente (el servidor la manda en game_init).
--
--   Difficulty.bind(level)     el nivel que se simula ahora (estados al entrar; el servidor en cada
--                              paso de sala, como Noise.bind). nil = sin dificultad = NEUTRA: todo a 1,
--                              el juego tal como era (juego libre, editor, online sin elegirla, arneses)
--   Difficulty.k(nombre)       el modificador (1 si la dificultad no lo toca)
--   Difficulty.flag(nombre)    un interruptor (false si no lo toca)
--   Difficulty.dt(e, dt)       el paso de tiempo de una entidad: su RITMO. Enemigos, trampas y jefes
--                              van más lentos o más rápidos escalando su tiempo: todo lo suyo a la vez
--                              (andar, caer, avisos, esperas, proyectiles), sin retocar a nadie a mano.
--                              Un tipo puede salirse con `pace = false` en su definición, o elegir
--                              otro modificador con `pace = 'bossPace'`. Por el aire (ni en el suelo ni volador, con
--                              vy) va a tiempo real: la física no cambia con la dificultad (0.5.299).
--
-- Qué significa cada una (el usuario): NORMAL = los niveles como están hoy; DIFÍCIL = los jefes como
-- están hoy; FÁCIL, todo más lento y con más margen; EXTREMO, más rápido y con menos margen;
-- XTRA EXTREMO = extremo + cambios en los jefes: desde 0.5.24 UNO que empieza ENFADADO (`bossFury`); antes, dos a
-- la vez (`bossExtra`, etapa 6: se guarda para más adelante, ninguna dificultad lo pone).
-- Modificadores:
--   enemyPace, trapPace, bossPace   ritmo (× tiempo) de enemigos / trampas / jefes
--   ventDelay                       × lo que tardan los respiraderos en soltar una burbuja de aire
--   bossHp                          × vida de los jefes (0.5.300, docs/design/boss-balance-2026-12.md § 4.7: Normal 1 = el jefe
--                                   tal cual; Xtra 1,3 — antes 1,15, igual que Extremo: misma vida siempre —)
--   bossOrbs                        × cuántas balas llevan los DIBUJOS de balas de un jefe (src/world/systems/Barrage.lua): brazos, ruedas
--   playerHp                        vida del jugador (3)
--   invuln                          × tiempo invulnerable tras un golpe o al reaparecer
--   airTime                         × aire bajo el agua
--   hazardDmg                       vida que quitan los PELIGROS — pinchos, lava, pinchos que caen o llueven, el pincho del
--                                   Crabby, el fuego del mortero, el centro de una explosión — (y te sacan de un bote);
--                                   0 = matan de un toque. Fácil y Normal 1, Difícil y Extremo 2, Xtra extremo 0 (sin
--                                   dificultad, 1). 0.5.190, el usuario: «nunca de un toque, pero que escalen; en Xtra sí
--                                   matan» (antes: matar en todas, salvo Fácil — `hazardHurt` —)
--   bossExtra                       un SEGUNDO jefe en cada arena (src/world/systems/XtraBosses.lua; hoy ninguna)
--   bossFury, bossFuryPace          los jefes empiezan ENFADADOS (rojizos, temblor, símbolos y × ritmo) hasta su
--                                   propia fase enfadada (Boss:furyActive; Xtra extremo)
--   pairHp                          × vida de cada jefe cuando van DOS a la vez (bossExtra)
--   sense                           × alcance con que los enemigos te notan: ver desde el techo, oír ruidos,
--                                   sentirte cerca, alcance de morteros y peces globo (Fácil 0,8; Extremo 1,3)
--   botRest                         (bonus contra el bot) × descanso entre sus ground pounds (1 = Difícil; más = más manso)
--   botChase                        (bonus) casillas a las que te persigue fuera de la zona (7)
--   botCount                        (bonus) cuántos bots (1; Xtra extremo 2)
--   scoreMult                       (historia) × los puntos del nivel al apuntarlos (Fácil 0,8 … Xtra extremo 2)
--   livesStart                      (historia) vidas con las que empieza la aventura: 3; Extremo 4; Xtra extremo 6
--   restartGame                     (historia) un Game Over reinicia el JUEGO entero, no solo el mundo (hoy ninguna;
--                                   Xtra extremo hasta 0.5.25)
--   bossFood, bossLives             s (de media) entre COMIDAS / VIDAS que caen del cielo en una pelea de jefe
--                                   (src/world/entities/types/directors/bossdrops.lua); Extremo solo comida, Xtra las dos
local Difficulty = {}

Difficulty.ORDER = { 'easy', 'normal', 'hard', 'extreme', 'xtra' }
Difficulty.START = { easy = true, normal = true, hard = true }       -- disponibles desde el principio (historia)
Difficulty.DEFAULT = 'normal'

Difficulty.MODS = {
    easy    = { scoreMult = 0.8, enemyPace = 0.9, trapPace = 0.9, bossPace = 0.8, bossHp = 0.75, bossOrbs = 0.75, playerHp = 4, invuln = 1.3, airTime = 1.4, hazardDmg = 1,
                bossTell = 1.4, bossOpen = 1.4, bossRest = 1, bossAttack = 1,
                sense = 0.8, botRest = 3.5, botChase = 3, ventDelay = 0.8 },
    normal  = { bossPace = 0.85, bossHp = 1.0, botRest = 2, botChase = 5, hazardDmg = 1,
                bossTell = 1.15, bossOpen = 1.15, bossRest = 1, bossAttack = 1 },
    hard    = { bossOrbs = 1.25, scoreMult = 1.2, enemyPace = 1.1, trapPace = 1.1, airTime = 0.9, ventDelay = 1.15, hazardDmg = 2 },
    extreme = { bossOrbs = 1.25, scoreMult = 1.5, enemyPace = 1.25, trapPace = 1.3, bossPace = 1.2, bossHp = 1.15, invuln = 0.75, airTime = 0.8, livesStart = 4, hazardDmg = 2,
                bossTell = 0.9, bossOpen = 0.9, bossRest = 1.15, bossAttack = 1.05,
                sense = 1.3, botRest = 0.7, botChase = 10, ventDelay = 1.35, bossFood = 15.12 },   -- (0.5.26: un 25 % menos que 11,34)
    xtra    = { bossOrbs = 1.4, scoreMult = 2, enemyPace = 1.25, trapPace = 1.3, bossPace = 1.2, bossHp = 1.3, invuln = 0.75, airTime = 0.8, livesStart = 6, hazardDmg = 0,
                bossTell = 0.85, bossOpen = 0.85, bossRest = 1.2, bossAttack = 1.1,
                sense = 1.3, botRest = 0.7, botChase = 10, ventDelay = 1.35, botCount = 2, pairHp = 0.65,     -- (restartGame: hasta 0.5.25; ya no, el usuario)
                bossFury = true, bossFuryPace = 1.2,
                bossFood = 13.98, bossLives = 70 },   -- (comida 0.5.26: un 35 % menos que 9,09; vidas 0.5.25: un 54 % menos que 31,9 — salían hasta 8 por jefe, el usuario)
}
-- DESBLOQUEOS (historia, globales): acabar el juego (el jefe del último mundo) en esta dificultad abre esta otra
Difficulty.UNLOCKS = { hard = 'extreme', extreme = 'xtra' }
-- El color de botón de cada una en los menús (src/ui/menu/MenuButton; 'none' = sin dificultad, el juego de siempre)
Difficulty.COLORS = { none = 'teal', easy = 'green', normal = 'yellow', hard = 'orange', extreme = 'red', xtra = 'purple' }
-- Qué ritmo lleva cada categoría de entidad
Difficulty.PACE_OF = { Enemigos = 'enemyPace', Trampas = 'trapPace', Jefes = 'bossPace' }

local bound          -- la tabla de modificadores del nivel en curso (nil = neutra)

function Difficulty.valid(id) return type(id) == 'string' and Difficulty.MODS[id] ~= nil end

local boundId
function Difficulty.bind(level)
    bound = level and Difficulty.MODS[level.difficulty or ''] or nil
    boundId = bound and level.difficulty or nil
end
-- La dificultad del nivel en curso ('easy' … 'xtra'), o nil (sin dificultad: el juego de siempre)
function Difficulty.id() return boundId end

function Difficulty.k(name, default)
    local v = bound and bound[name]
    if type(v) == 'number' then return v end
    return default or 1
end

function Difficulty.flag(name) return bound ~= nil and bound[name] == true end

-- Un modificador de una dificultad concreta, sin nivel (menús, partidas guardadas)
function Difficulty.of(id, name, default)
    local v = Difficulty.MODS[id or ''] and Difficulty.MODS[id][name]
    if v == nil then return default end
    return v
end

function Difficulty.dt(e, dt)
    if not bound then return dt end
    local def = e.def
    local pace = def and def.pace
    if pace == false then return dt end
    local key = pace or (def and Difficulty.PACE_OF[def.category])
    local k = key and bound[key]
    -- (jefe ENFADADO de Xtra extremo — Boss:furyActive —: más rápido en todo; el tipo puede pedir otro `FURY_PACE`)
    if bound.bossFury and e.furyActive and e:furyActive() then
        k = (k or 1) * ((e.tuning and e.tuning.FURY_PACE) or bound.bossFuryPace or 1)
    end
    if not k then return dt end
    -- LA FÍSICA ES LA MISMA EN TODAS (el usuario, 2026-12-19: «que Fácil sea más accesible, no que la física vaya en
    -- cámara lenta»): lo que va POR EL AIRE con gravedad (saltando, cayendo: ni en el suelo ni volador) sube y cae a
    -- tiempo real; el ritmo solo estira o encoge lo que decide en el suelo (andar, avisos, esperas, ataques)
    if not e.onGround and not e.flying and (e.vy or 0) ~= 0 then return dt end
    -- (las ENTRADAS de los jefes — su zona en 'intro' — van a tiempo real: son cine, no pelea; en Fácil la del Mega
    -- Crabby del Mashup acababa después de que la música empezara la pelea: 2026-12-19)
    if e.zone and e.zone.state == 'intro' then return dt end
    -- PERFIL POR JEFE (2026-12-19, D1 de docs/design/boss-balance-2026-12-r2.md; el usuario: «que la dificultad cambie
    -- el desafío, los avisos, las ocasiones… sin destruir el ritmo ni la física»): un jefe con perfil (`Boss.profile`)
    -- no va más lento ni más rápido entero: sus AVISOS duran `bossTell` veces (Fácil 1,4: más tiempo para leerlos), sus
    -- OCASIONES `bossOpen` veces, sus ATAQUES van a `bossAttack` y lo demás — andar, esperas — a `bossRest` (1 en
    -- Fácil y Normal: nada de cámara lenta; Extremo / Xtra, más deprisa). Cada jefe puede cambiar un valor por
    -- dificultad (`tuning.DIFF`: lo que ya escala él mismo, p. ej. su propio tiempo tumbado por dificultad)
    local tn = e.tuning
    if tn and tn.PROFILE then
        local own = tn.DIFF and tn.DIFF[boundId or '']
        local st = e.state
        local m
        if tn.TELLS and tn.TELLS[st] then m = 1 / ((own and own.tell) or bound.bossTell or 1)
        elseif (tn.OPEN_STATES or tn.OPENINGS) and (tn.OPEN_STATES or tn.OPENINGS)[st] then m = 1 / ((own and own.open) or bound.bossOpen or 1)
        elseif tn.ATTACKS and tn.ATTACKS[st] then m = (own and own.attack) or bound.bossAttack or 1
        else m = (own and own.rest) or bound.bossRest or 1 end
        if bound.bossFury and e.furyActive and e:furyActive() then
            m = m * ((e.tuning and e.tuning.FURY_PACE) or bound.bossFuryPace or 1)
        end
        return dt * m
    end
    return dt * k
end
-- Un paso `dt` ya escalado (el de arriba) de un jefe con perfil, como si estuviera ATACANDO: para lo que sigue en el aire mientras él cambia de
-- estado (sus dibujos de balas: systems/Barrage) y no debe ir más deprisa ni más despacio por eso
function Difficulty.even(e, dt)
    local tn = e.tuning
    if not bound or not tn or not tn.PROFILE then return dt end
    local own, st, m = tn.DIFF and tn.DIFF[boundId or ''], e.state, nil
    local attack = (own and own.attack) or bound.bossAttack or 1
    local open = tn.OPEN_STATES or tn.OPENINGS
    if tn.TELLS and tn.TELLS[st] then m = 1 / ((own and own.tell) or bound.bossTell or 1)
    elseif open and open[st] then m = 1 / ((own and own.open) or bound.bossOpen or 1)
    elseif tn.ATTACKS and tn.ATTACKS[st] then m = attack
    else m = (own and own.rest) or bound.bossRest or 1 end
    return dt * attack / m
end

return Difficulty
