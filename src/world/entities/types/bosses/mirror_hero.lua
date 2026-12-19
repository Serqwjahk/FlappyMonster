-- El Monstruo (`mirror_hero`): la pelea con el Espejo AL REVÉS, dentro de su mente (docs/design/mente-del-espejo-jefe.md,
-- «Eres el Espejo»; el usuario, 2026-12-17: "para el Espejo él está haciendo lo correcto y eres tú el villano").
--
-- Es el Espejo de siempre (types/bosses/mirror.lua) con los papeles cambiados, nada copiado:
--  * su cuerpo de jugador COPIA lo que hace el jugador con retardo (record / replay, los controles en espejo de vez en
--    cuando, la esquiva desde abajo, los pasos al azar), pero se dibuja con SUS colores: es el monstruo, y el jugador,
--    en este nivel (`mirrorPlayer`), es el que va con los colores invertidos;
--  * NO tiene los ataques de arena: esos los tiene el JUGADOR (src/player/PlayerMirror.lua: romperse en cristales y
--    caer desde el espejo flotante o desde una plataforma);
--  * le hace daño el ground pound del jugador (1 por golpe; ni KO ni pisotón: el pisotón rebota). Si el jugador falla
--    su caída queda aturdido, y El Monstruo aprovecha: rompe la copia, salta hacia él y cae en ground pound (el
--    'perch' → 'leap' → 'dive' del Espejo, desde donde esté) — `punish`;
--  * CAZA desde las plataformas (`platformHunt` del Espejo, aquí encendido; el usuario: "más agresivo y que se pare más
--    sobre las plataformas"): cada pocos segundos deja de copiar, salta a una plataforma y desde ella salta sobre el
--    jugador, 1 / 2 / 3 veces seguidas por fase;
--  * por fases (las del Espejo: con su vida) esquiva más, y el jugador encadena 2 / 3 ataques (`phase().chain`);
--  * con el cristal roto de su zona activo se va a las plataformas de un salto (no se rompe en cristales: no es el
--    Espejo) y desde ellas salta sobre el jugador; si lo toca, 1 y despedido arriba (el `glassEscape` del Espejo);
--  * al caer, el espejo se rompe del todo: se destapan las caras (`level.mmUncovered`, como con El Reflejo).
local Entity = require 'src/world/entities/base/Entity'
local Boss   = require 'src/world/entities/base/Boss'
local MirrorDef = require 'src/world/entities/types/bosses/mirror'
local Mirror = MirrorDef.class

local Hero = Entity.extend(Mirror, {
    ATTACKS = { leap = true, dive = true },
    debugColor = { 0.95, 0.85, 0.4 },
    hitbox = { outerW = 0.72, outerH = 1.0, innerW = 0.43, innerH = 0.5 },
})
Hero.plainColors = true               -- (sin el shader invertido)
Hero.mirrorFoe = true                 -- (el rival de los ataques del Espejo del jugador: PlayerMirror busca este)
Hero.stunnable = false                -- (el ground pound le quita vida; no lo deja KO)
-- (invulnerable tras un golpe lo mismo que el Espejo tras su KO: con 1 s se le encadenaban golpes cada segundo — la
--  prueba de jefes, 2026-12-19, B4 de docs/design/boss-balance-2026-12-r2.md)
Hero.INV_TIME = Boss.STUN_INV
-- (no son los del Espejo: aquí el jugador le cae encima desde su espejo mientras COPIA — es su pelea —; lo que no vale
--  es golpearlo POSADO en una plataforma antes de saltar, de donde salían casi todos los golpes: C4)
Hero.onlyOpenings = false
function Hero:isVulnerable() return Mirror.isVulnerable(self) and self.state ~= 'perch' and not (self.huntHold and self.state == 'fight') end
-- (castigo al jugador aturdido: de Difícil arriba, dos saltos seguidos)
local PUNISH_CHAIN = { hard = 2, extreme = 2, xtra = 2 }

local EVADE = { 0.2, 0.4, 0.6 }       -- esquiva desde abajo por fase
local PUNISH_TELL = 0.3               -- s agachado antes de saltar sobre el jugador aturdido

function Hero:musicOverride() return (self:inFight() or self:inIntro()) and 'mente_espejo_jefe' or nil end

function Hero:phaseIndex()
    local r = (self.hpMax or 1) > 0 and (self.hp or 0) / self.hpMax or 1
    return (r <= 0.33 and 3) or (r <= 0.66 and 2) or 1
end
function Hero:evadeChance() return EVADE[self:phaseIndex()] end

-- El daño, el de la pelea original (el usuario, 2026-12-17): el pisotón quita 1 (Boss:stomp) y el ground pound 2 —sin
-- dejarlo KO—; la caída del Espejo es un ground pound
function Hero:pound(pa)
    if self:damage(2, 'pound') and pa then pa.mmHit = true end
end

-- El jugador falló su caída (aturdido): salta sobre él y cae en ground pound
function Hero:punish(level, pa)
    if self.state ~= 'fight' or not self.body.onGround or self.body.gpPhase then return false end
    self.target, self.targetT = pa, 0
    self.chainLeft = PUNISH_CHAIN[require('src/core/Difficulty').id() or ''] or 1
    self.state, self.deadTimer = 'perch', math.max(0, 0.75 - PUNISH_TELL)   -- (PERCH_T del Espejo: 0,75 s)
    return true
end

-- Cristal roto: no se rompe en cristales como el Espejo; salta a una plataforma (o, ya en una, salta sobre el jugador)
function Hero:toPlatforms(level)
    self.chainLeft = 1
    -- (recién caído de un salto: a OTRA plataforma, nunca posado donde cayó, debajo del jugador; C4)
    local under = self:platformUnder(level)
    if under and not self.justLanded then
        self.state, self.deadTimer = 'perch', 0
        return true
    end
    self.justLanded = nil
    self:leapToPlatform(level, under)
    return true
end

-- Cae: el espejo se rompe del todo (se destapan las caras)
-- (vencido: el Espejo LO DEJA IR — el usuario, 2026-12-18, docs/design/story-integration-review-2026-12.md D2 —: el
--  espejo NO se rompe — antes saltaban cristales —; las caras se destapan y la mente se calma — `mmLetGo`: la estática
--  se va y vuelve el color, src/fx/MirrorMind.lua —; se queda dentro de un espejo entero, ya solo un reflejo)
function Hero:onDefeat()
    Mirror.onDefeat(self)
    local level = self.levelRef
    if level then level.mmUncovered, level.mmLetGo = true, true end
end

return {
    name = 'mirror_hero', label = 'El Monstruo (pelea al revés)', category = 'Jefes',
    description = 'La pelea del Espejo al revés: copia al jugador con retardo y el jugador tiene los ataques del Espejo '
        .. '(el nivel lleva "mirrorPlayer"). Solo le hace daño el ground pound del jugador.',
    class = Hero,
    boss = { title = 'EL MONSTRUO' },
    hide = Boss.HIDE,
    defaults = { points = 25 },
    props = Boss.props({ hp = 18, hpPerPlayer = 2 }, {
        { key='delay', kind='number', label='Retardo de la copia', group='Monstruo', default=1.5,
          min=0.2, max=3, step=0.1, help='Segundos que tarda en repetir lo que hace el jugador (por fases, menos)' },
        { key='flipMin', kind='number', label='Invierte controles (mín. s)', group='Monstruo', default=2,
          min=0.5, max=30, step=0.5 },
        { key='flipMax', kind='number', label='Invierte controles (máx. s)', group='Monstruo', default=5,
          min=0.5, max=30, step=0.5 },
        { key='evade', kind='bool', label='Esquiva desde abajo', group='Monstruo', default=true },
        { key='randomMove', kind='bool', label='Pasos al azar', group='Monstruo', default=true },
        { key='arenaAttacks', kind='bool', label='Ataques de arena', group='Monstruo', default=false,
          help='(los del Espejo: aquí los tiene el jugador)' },
        { key='platformHunt', kind='bool', label='Caza desde las plataformas', group='Monstruo', default=true,
          help='Deja de copiar, salta a una plataforma, espera y salta sobre el jugador (más a menudo por fases)' },
        { key='huntEvery', kind='number', label='Caza cada (s, fase 1)', group='Monstruo', default=1.5,
          min=1, max=30, step=0.5 },
        { key='glassJump', kind='number', label='Salto a una plataforma', group='Monstruo', default=950,
          min=500, max=1600, step=20 },
        { key='recoverTime', kind='number', label='Pausa tras caer (s)', group='Monstruo', default=0.5,
          min=0, max=4, step=0.05 },
    }),
    editor = { sprite = 'assets/images/player/monstrito3.png' },
}
